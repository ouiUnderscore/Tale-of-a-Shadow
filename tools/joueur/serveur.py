"""Le jeu, servi à un agent comme à un joueur (MCP par l'entrée et la sortie standard).

    python tools/joueur/serveur.py <morceau> <dossier du journal> [actions au plus]

Il ouvre le jeu (joueur.gd) sur la carte graphique logicielle, hors de l'écran, avec la
moitié des cœurs. L'agent a deux outils : `jouer` et `attendre`. Il reçoit l'image et les
bruits, rien d'autre. Tout est noté dans le dossier : journal.jsonl (ce qu'il pense, ce
qu'il fait, où il est vraiment) et les images qu'il a vues.
"""
import base64
import ctypes
import json
import os
import socket
import subprocess
import sys
import time

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = os.environ.get("GODOT", "C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe")
MORCEAU, DOSSIER = sys.argv[1], os.path.abspath(sys.argv[2])
ACTIONS = int(sys.argv[3]) if len(sys.argv) > 3 else 70
TOUCHES = {"espace", "maj", "entrée", "échap", "haut", "bas", "gauche", "droite"}
# Ce qu'une oreille entendrait, sans dire ce que c'est.
BRUITS = {
    "accroche": "un petit claquement mou", "atterrissage_flaque": "un floc", "atterrissage_humain": "un petit choc de pieds", "balancoire": "un grincement de balançoire",
    "brulure": "un grésillement", "chute_metal": "du métal qui tombe", "disparition": "un souffle qui s'éteint", "elan": "un froissement", "etirer": "un son élastique",
    "frigo": "une porte lourde qui s'ouvre, des bouteilles", "fusible": "un clac", "glisse_flaque": "un glissement humide", "meuble": "un meuble qu'on traîne",
    "morceau": "un tintement", "placard": "une petite porte", "porte_grince": "une porte qui grince", "projecteur": "un gros clac", "rafale": "une rafale de vent",
    "refus": "un petit son sourd", "robinet": "un couinement de métal", "roule": "des roues qui couinent", "seau": "du métal qu'on traîne", "separation": "un grand souffle",
    "tele_zapping": "un clic, puis un souffle", "tonnerre": "un coup de tonnerre", "tonnerre_loin": "le tonnerre au loin", "transformation_monte": "un petit son qui monte",
    "transformation_retombe": "un petit son qui retombe", "verrou": "un déclic",
}
MUETS = {"pas", "saut_flaque", "saut_humain", "menu_choix", "menu_valide"}

VU = {"type": "string", "description": "Ce que montre la dernière image : où tu es, ce qui a changé depuis la précédente, ce que tu n'avais pas encore remarqué."}
BUT = {"type": "string", "description": "Ce que tu essaies de faire dans le jeu avec cette action, en une phrase."}
IMAGES = {"type": "integer", "minimum": 1, "maximum": 4, "description": "Combien d'images recevoir, réparties sur la durée. 1 : seulement la fin. Plus : pour voir un mouvement. Après un appui sur une touche autre qu'une direction, tu en reçois deux de plus : ce que ça fait ensuite."}
OUTILS = [
    {"name": "jouer", "description": "Appuie sur des touches du clavier, puis montre l'écran. Les gestes se suivent ; dans un geste, les touches sont tenues ensemble. "
     "Entre deux appels, le jeu est figé : prends ton temps. Touches : une lettre, Espace, Maj, Entrée, Échap, Haut, Bas, Gauche, Droite.",
     "inputSchema": {"type": "object", "required": ["vu", "but", "gestes"], "properties": {
         "vu": VU, "but": BUT,
         "gestes": {"type": "array", "minItems": 1, "maxItems": 6, "items": {"type": "object", "required": ["touches", "duree"], "properties": {
             "touches": {"type": "array", "items": {"type": "string"}, "description": "Les touches tenues ensemble. Vide : ne rien toucher."},
             "duree": {"type": "number", "minimum": 0.1, "maximum": 4, "description": "En secondes. 0.1 : un petit appui."}}}},
         "images": IMAGES}}},
    {"name": "attendre", "description": "Ne touche à rien et regarde ce qui se passe.",
     "inputSchema": {"type": "object", "required": ["vu", "but", "duree"], "properties": {
         "vu": VU, "but": BUT, "duree": {"type": "number", "minimum": 0.2, "maximum": 20}, "images": IMAGES}}},
]


class Jeu:
    def __init__(self):
        self.p = self.lien = None
        self.tampon = b""
        self.n = 0
        self.fin = ""

    def ouvrir(self):
        ouverts = subprocess.run(["tasklist"], capture_output=True, text=True, errors="ignore").stdout.lower()
        if "godot_v4" in ouverts or "blender.exe" in ouverts:
            raise RuntimeError("Godot ou Blender est déjà ouvert : l'essai ne peut pas commencer. Arrête-toi là.")
        os.makedirs(DOSSIER, exist_ok=True)
        ecoute = socket.create_server(("127.0.0.1", 0))
        ecoute.settimeout(60)
        journal = os.path.join(DOSSIER, "godot.log")
        self.p = subprocess.Popen([GODOT, "--path", REPO, "--audio-driver", "Dummy", "--log-file", journal, "--fixed-fps", "30", "--gpu-index", "1", "--disable-vsync",
                                   "--position", "-6000,-6000", "--resolution", "160x90", "-s", "res://tools/joueur/joueur.gd", "--", str(ecoute.getsockname()[1]), MORCEAU],
                                  stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.lien, _ = ecoute.accept()
        self.lien.settimeout(110)
        self.menager()
        return self.recevoir()

    def menager(self):
        """Priorité normale et la moitié des cœurs : le PC reste utilisable."""
        k = ctypes.windll.kernel32
        k.SetThreadExecutionState(0x80000001)      # pas de mise en veille pendant l'essai
        k.SetProcessAffinityMask(ctypes.c_void_p(int(self.p._handle)), ctypes.c_size_t(0x3F))
        k.SetPriorityClass(ctypes.c_void_p(int(self.p._handle)), 0x4000)

    def recevoir(self):
        while b"\n" not in self.tampon:
            d = self.lien.recv(1 << 20)
            if not d:
                raise RuntimeError("Le jeu s'est arrêté.")
            self.tampon += d
        ligne, self.tampon = self.tampon.split(b"\n", 1)
        return json.loads(ligne)

    def jouer(self, pensee, gestes, images):
        if self.fin:
            return [texte(self.fin)]
        debut = time.time()
        for g in gestes:
            for t in g["touches"]:
                if t.lower() not in TOUCHES and not (len(t) == 1 and t.isalpha()):
                    return [texte(f"La touche « {t} » n'existe pas. Une lettre, ou : Espace, Maj, Entrée, Échap, Haut, Bas, Gauche, Droite.")]
        avant = None
        if self.p is None:
            avant = self.ouvrir()
        self.menager()
        try:
            self.lien.sendall((json.dumps({"gestes": gestes, "images": images}) + "\n").encode())
            r = self.recevoir()
        except (OSError, RuntimeError) as e:
            # On garde l'action en cause : `n` reste celui de la dernière réussie.
            try:
                code = self.p.wait(5)
            except subprocess.TimeoutExpired:
                code = None
            with open(os.path.join(DOSSIER, "arret.json"), "w", encoding="utf8") as f:
                json.dump({"apres": self.n, "pensee": pensee, "gestes": gestes, "erreur": f"{type(e).__name__} : {e}", "code": code, "reel": round(time.time() - debut, 1)}, f, ensure_ascii=False)
            self.fin = "Le jeu s'est arrêté tout seul : l'essai finit là. Réponds maintenant aux questions, avec ce que tu as vu."
            return [texte(self.fin)]
        self.n += 1
        noms = []
        for k, v in enumerate(r["vues"]):
            noms.append(f"{self.n:03d}_{k}.jpg")
            with open(os.path.join(DOSSIER, noms[-1]), "wb") as f:
                f.write(base64.b64decode(v))
        entendus = [BRUITS.get(b, "un bruit") for b in (x.rstrip("_0123456789") for x in r["bruits"]) if b not in MUETS]
        mots = ["Tu entends : " + ", ".join(dict.fromkeys(entendus)) + "."] if entendus else []
        if r["fini"]:
            self.fin = "Tu viens de passer dans une autre pièce : l'essai s'arrête là. Réponds maintenant aux questions."
        elif self.n >= ACTIONS:
            self.fin = "Le temps de l'essai est écoulé. Réponds maintenant aux questions."
        elif ACTIONS - self.n in (20, 5):
            mots.append(f"(Encore {ACTIONS - self.n} actions avant la fin de l'essai.)")
        with open(os.path.join(DOSSIER, "journal.jsonl"), "a", encoding="utf8") as f:
            f.write(json.dumps({"n": self.n, "pensee": pensee, "gestes": gestes, "temps": round(r["temps"], 1), "bruits": r["bruits"], "morts": r["morts"], "ici": r["ici"],
                                "vrai": r.get("secret"), "images": noms, "reel": round(time.time() - debut, 1), "depart": bool(avant), "fin": bool(self.fin)}, ensure_ascii=False) + "\n")
        if self.fin:
            mots.append(self.fin)
        return [{"type": "image", "data": v, "mimeType": "image/jpeg"} for v in r["vues"]] + ([texte(" ".join(mots))] if mots else [])

    def fermer(self):
        if self.lien:
            self.lien.close()
        if self.p:
            try:
                self.p.wait(8)
            except subprocess.TimeoutExpired:
                self.p.kill()


def texte(t):
    return {"type": "text", "text": t}


def repondre(m, jeu):
    q, a = m["method"], m.get("params", {})
    if q == "initialize":
        return {"protocolVersion": a.get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}}, "serverInfo": {"name": "jeu", "version": "1"}}
    if q == "tools/list":
        return {"tools": OUTILS}
    if q == "tools/call":
        o = a.get("arguments", {})
        try:
            gestes = o["gestes"] if a["name"] == "jouer" else [{"touches": [], "duree": min(float(o["duree"]), 20.0)}]
            gestes = [{"touches": [str(t) for t in g.get("touches", [])], "duree": min(max(float(g["duree"]), 0.07), 20.0)} for g in gestes[:6]]
            return {"content": jeu.jouer(" → ".join(str(o[k]).strip() for k in ("vu", "but") if o.get(k)), gestes, min(max(int(o.get("images", 1)), 1), 4))}
        except Exception as e:
            return {"content": [texte(f"{type(e).__name__} : {e}")], "isError": True}
    return {}


def main():
    sys.stdin.reconfigure(encoding="utf8")
    sys.stdout.reconfigure(encoding="utf8", newline="\n")
    jeu = Jeu()
    try:
        for ligne in sys.stdin:
            if not ligne.strip():
                continue
            m = json.loads(ligne)
            if "id" in m and "method" in m:
                print(json.dumps({"jsonrpc": "2.0", "id": m["id"], "result": repondre(m, jeu)}), flush=True)
    finally:
        jeu.fermer()


if __name__ == "__main__":
    main()
