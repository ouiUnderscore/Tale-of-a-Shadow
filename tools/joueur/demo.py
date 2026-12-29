"""L'essai complet : l'agent joue toute la démo depuis le menu, puis remplit la fiche.
    python tools/joueur/demo.py <dossier> [modèle] [actions au plus] [étape où finir]
(lancé par essai.sh demo, ou essai.sh debut : la chambre seule, depuis le menu)

Il ne sait rien de plus que quelqu'un qui lance le jeu (consigne_demo.md). Au bout de
TOUR actions, il fait une pause : il note ce qu'il veut retenir, et reprend avec ses seules
notes, là où il s'était arrêté. Toutes les POINT actions, on lui rappelle de regarder toute la pièce.
Bloqué trop longtemps sur une étape, on ne lui souffle rien : on l'emmène au début de la
suivante, et c'est noté. Les questions de la fiche ne lui arrivent qu'à la fin.
"""
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time

DOSSIER = os.path.abspath(sys.argv[1])
MODELE = sys.argv[2] if len(sys.argv) > 2 else "opus"
ACTIONS = int(sys.argv[3]) if len(sys.argv) > 3 else 600
JUSQUA = sys.argv[4] if len(sys.argv) > 4 else ""      # la dernière étape jouée ("" : tout)
ICI = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], "demo", DOSSIER, str(ACTIONS)]
sys.path.insert(0, ICI)
import serveur  # noqa: E402

TOUR = 75                      # au-delà, trop d'images à garder : une pause, et ses notes
POINT = 12
REGARDER = "(Avant de continuer, regarde de nouveau toute l'image, pas seulement là où tu es : il reste peut-être un endroit où tu n'es pas allé, ou une chose que tu n'as pas essayée.)"
PATIENCE = 50                  # actions sur une même étape avant de passer à la suivante
PATIENCES = {"chambre": 120}   # avec le menu et l'histoire du début ; à 75, il arrivait juste au bureau
ETAPES = ["chambre", "hall", "bain", "cuisine_frigo", "cuisine_seau", "cave", "salon", "antenne", "sortie", "jardin"]
FICHE = {
    "chambre": "Chambre : la personne évite la lumière d'elle-même ? se redresse dans le noir ? fait tomber les livres sur la lampe exprès ?",
    "hall": "Hall, première visite : va voir la porte d'entrée ? remarque l'eau, et remonte l'escalier pour la suivre ?",
    "bain": "Salle de bain : fait le lien entre l'eau chaude, la buée et le reflet du miroir ? comprend qu'on sort par le lavabo ?",
    "cuisine_frigo": "Cuisine, le frigo : voit le morceau d'ombre sur le buffet ? pousse le banc pour monter ? revient ensuite au frigo ?",
    "cuisine_seau": "Cuisine, le seau : trouve comment s'étirer, et où ? comprend que déplacer le seau déplace son ombre ?",
    "cave": "Cave : comprend ce que le fusible allume et éteint ? s'étire jusqu'au verrou ? sait pourquoi elle redescend ?",
    "salon": "Salon, la porte : voit l'écharpe pendue à la poignée ? attend le noir pour se redresser et monter sur le pouf ?",
    "antenne": "Salon, l'antenne : voit l'antenne ? choisit une chaîne pour une raison, ou au hasard ? rapproche le fauteuil de la télé ?",
    "sortie": "Hall, la sortie : comprend que l'antenne a changé la lumière ? suit l'ombre du portemanteau jusqu'à la porte ?",
    "jardin": "Jardin : sait où aller ? attend le bon moment pour bouger ? déplace la brouette, puis le chariot, pour leur ombre ?",
}
QUESTIONS = ["Raconte-moi ce qui se passe dans ce jeu.", "Qu'est-ce que la lumière te fait, et comment tu le voyais ?",
             "S'étirer, ça sert à quoi ? Quand est-ce que ça marche ?", "À quel moment tu as eu envie d'arrêter ? Et le meilleur moment ?"]
NOTES = ("C'est la pause. Écris le carnet de la partie, pour la reprendre plus tard avec ce seul carnet : "
         "à quoi sert chaque touche, les lieux et les objets rencontrés, ce qui a marché et ce qui n'a rien donné, où en est la partie, ce qu'il reste à essayer, ce qui n'est pas clair dans le jeu.")


class JeuDemo(serveur.Jeu):
    """Le même jeu, qui survit aux pauses de l'agent."""
    dans_le_tour = 0
    loin = depuis = 0              # l'étape la plus loin, et depuis quelle action

    def pause(self):
        return self.dans_le_tour >= TOUR or self.trop_long()

    def trop_long(self):
        e = ETAPES[self.loin]
        return self.n - self.depuis >= PATIENCES.get(e, PATIENCE)

    def situer(self):
        l = journal()[-1]
        e = (l.get("vrai") or {}).get("etape")
        if e in ETAPES and ETAPES.index(e) > self.loin:
            self.loin, self.depuis = ETAPES.index(e), self.n
        if JUSQUA and self.loin > ETAPES.index(JUSQUA) and not self.fin:
            self.fin = "fini"

    def jouer(self, pensee, gestes, images):
        if self.pause() and not self.fin:
            return [serveur.texte("C'est la pause : ne joue plus, écris tes notes.")]
        n = self.n
        r = super().jouer(pensee, gestes, min(images, 3))
        self.dans_le_tour += self.n - n
        if self.n > n:
            self.situer()
        if self.fin:
            arret = os.path.exists(os.path.join(DOSSIER, "arret.json"))
            self.fin = "Le jeu s'est fermé. " if arret else "La partie est finie. "
            return [x for x in r if x["type"] == "image"] + [serveur.texte(self.fin + NOTES)]
        if self.pause():
            r.append(serveur.texte(NOTES))
        elif self.dans_le_tour % POINT == 0 and self.n > n:
            r.append(serveur.texte(REGARDER))
        return r

    def rouvrir(self, etape):
        """Le jeu s'est fermé (plantage, ou « Quitter ») : on le rouvre au début de l'étape."""
        self.fermer()
        self.p, self.tampon, self.fin = None, b"", ""
        self.ouvrir()
        if etape != ETAPES[0]:
            self.ordre({"passer": etape})

    def ordre(self, o):
        self.lien.sendall((json.dumps(o) + "\n").encode())
        return self.recevoir()


def noter(fichier, o):
    with open(os.path.join(DOSSIER, fichier), "a", encoding="utf8") as f:
        f.write(json.dumps(o, ensure_ascii=False) + "\n")


def journal():
    try:
        return [json.loads(l) for l in open(os.path.join(DOSSIER, "journal.jsonl"), encoding="utf8")]
    except FileNotFoundError:
        return []


def servir(jeu, ecoute):
    while True:
        try:
            lien, _ = ecoute.accept()
        except OSError:
            return
        flux = lien.makefile("rw", encoding="utf8", newline="\n")
        try:
            for ligne in flux:
                m = json.loads(ligne)
                r = json.dumps({"jsonrpc": "2.0", "id": m["id"], "result": serveur.repondre(m, jeu)}, ensure_ascii=False) if "id" in m and "method" in m else ""
                flux.write(r + "\n")
                flux.flush()
        except (OSError, ValueError):
            pass


class Agent:
    """Une séance de l'agent, dans un dossier vide, sans aucun outil que le jeu."""
    def __init__(self, port):
        self.vide = tempfile.mkdtemp()
        mcp = os.path.join(DOSSIER, "mcp.json")
        json.dump({"mcpServers": {"jeu": {"command": "python", "args": [os.path.join(ICI, "relais.py"), str(port)]}} if port else {}}, open(mcp, "w"))
        consigne = open(os.path.join(ICI, "consigne_demo.md"), encoding="utf8").read()
        self.p = subprocess.Popen([shutil.which("claude"), "-p", "--input-format", "stream-json", "--output-format", "stream-json", "--verbose", "--system-prompt", consigne,
                                   "--mcp-config", mcp, "--strict-mcp-config", "--tools", "", "--setting-sources", "", "--allowedTools", "mcp__jeu__jouer,mcp__jeu__attendre",
                                   "--model", MODELE, "--effort", "high", "--no-session-persistence"], cwd=self.vide, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=open(os.path.join(DOSSIER, "erreurs.txt"), "ab"))

    def dire(self, texte):
        self.p.stdin.write((json.dumps({"type": "user", "message": {"role": "user", "content": [{"type": "text", "text": texte}]}}) + "\n").encode())
        self.p.stdin.flush()
        for ligne in self.p.stdout:
            m = json.loads(ligne)
            if m.get("type") == "result":
                if m.get("is_error"):
                    raise SystemExit("L'agent s'est arrêté : " + str(m.get("result"))[:300])
                return m.get("result", "")
        raise SystemExit("L'agent s'est arrêté : voir erreurs.txt")

    def fermer(self):
        self.p.stdin.close()
        try:
            self.p.wait(30)
        except subprocess.TimeoutExpired:
            self.p.kill()
        shutil.rmtree(self.vide, ignore_errors=True)


def jouer(jeu, port):
    """Joue de pause en pause ; rend toutes ses notes."""
    notes, passees, fermes, coupures = [], [], 0, 0
    dit = "Le jeu vient de s'ouvrir. À toi."
    while not jeu.fin:
        jeu.dans_le_tour = 0
        agent = Agent(port)
        try:
            r = agent.dire(dit)
            for _ in range(3):
                if jeu.fin or jeu.pause():
                    break
                r = agent.dire("Ce n'est pas fini : continue à jouer.")
        except SystemExit as e:      # une coupure : on réessaie un peu plus tard, avec les notes d'avant
            coupures += 1
            print(e, flush=True)
            if "safeguards" in str(e):      # un refus du service : redemander la même chose ne sert à rien
                raise
            if coupures > 4:
                break
            time.sleep(60)
            continue
        finally:
            agent.fermer()
        ici = ETAPES[jeu.loin]
        notes.append(r)
        noter("notes.jsonl", {"apres": jeu.n, "etape": ici, "notes": r})
        print(f"{jeu.n} actions, étape {ici}, depuis l'action {jeu.depuis}", flush=True)
        arret = os.path.join(DOSSIER, "arret.json")
        if os.path.exists(arret) and fermes < 4:
            fermes += 1
            os.replace(arret, os.path.join(DOSSIER, f"arret_{fermes}.json"))
            jeu.rouvrir(ici)
            dit = "Tu as déjà commencé à jouer. Voici tes notes :\n\n" + r + "\n\nLe jeu s'était fermé : on vient de le rouvrir. Continue."
            continue
        if jeu.fin:
            break
        dit = "Tu as déjà commencé à jouer. Voici tes notes :\n\n" + r + "\n\nLe jeu est resté où tu l'avais laissé. Continue."
        if jeu.trop_long():
            passees.append({"etape": ici, "apres": jeu.n})
            noter("passees.jsonl", passees[-1])
            if ici == JUSQUA or jeu.loin + 1 >= len(ETAPES):
                break
            jeu.loin, jeu.depuis = jeu.loin + 1, jeu.n
            jeu.ordre({"passer": ETAPES[jeu.loin]})
            dit = ("Tu as déjà commencé à jouer. Voici tes notes :\n\n" + r + "\n\nTu étais au même endroit depuis longtemps : pendant la pause, on t'a emmené un peu plus loin dans le jeu. Continue.")
    return notes, passees


def remplir(notes, passees):
    """La fiche : d'abord les questions à haute voix, puis les étapes."""
    agent = Agent(0)
    try:
        tout = "\n\n".join(f"--- Pause {k + 1} ---\n{n}" for k, n in enumerate(notes))
        vues = ETAPES[:ETAPES.index(JUSQUA) + 1] if JUSQUA else ETAPES
        poses = {k + 1: t for k, t in enumerate(QUESTIONS) if "cuisine_seau" in vues or "étirer" not in t}
        q = "\n".join(f"{k}. {t}" for k, t in poses.items())
        apres = agent.dire("La partie est finie. Voici toutes les notes que tu avais prises, dans l'ordre :\n\n" + tout + "\n\nRéponds à ces questions, une ou deux phrases chacune, sans enjoliver. "
                           "Si tu ne sais pas, dis-le.\n" + q + '\nRéponds en JSON, rien autour : {"1": "…", "2": "…"} et ainsi de suite, avec ces numéros.')
        lignes = "\n".join(f'"{e}" : {t}' for e, t in FICHE.items() if e in vues)
        saut = ", ".join(p["etape"] for p in passees) or "aucune"
        etapes = agent.dire("Remplis maintenant la fiche d'essai, étape par étape, d'après tes notes seulement : où tu as bloqué, ce que tu as essayé, ce que tu n'as pas vu, et la réponse aux questions de l'étape. "
                            "Trois phrases courtes au plus par étape. Les questions te montrent maintenant ce qu'il y avait à voir : dis franchement ce que tu n'avais pas remarqué. "
                            f"Étapes où l'on t'a emmené plus loin sans que tu aies trouvé : {saut}.\n{lignes}\nRéponds en JSON, rien autour, avec ces clés.")
    finally:
        agent.fermer()
    lire = lambda t: json.loads(t[t.index("{"):t.rindex("}") + 1])
    json.dump({"apres": lire(apres), "etapes": lire(etapes), "passees": passees}, open(os.path.join(DOSSIER, "fiche.json"), "w", encoding="utf8"), ensure_ascii=False, indent=1)


def main():
    os.makedirs(DOSSIER, exist_ok=True)
    jeu = JeuDemo()
    ecoute = socket.create_server(("127.0.0.1", 0))
    threading.Thread(target=servir, args=(jeu, ecoute), daemon=True).start()
    try:
        notes, passees = jouer(jeu, ecoute.getsockname()[1])
    finally:
        ecoute.close()
        jeu.fermer()
    remplir(notes, passees)
    print("fiche.json écrite")


if __name__ == "__main__":
    main()
