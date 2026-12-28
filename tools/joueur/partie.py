"""Fait jouer l'agent jusqu'au bout de l'essai (lancé par essai.sh, depuis un dossier vide) :
s'il s'arrête avant la fin, on lui dit que ce n'est pas fini.
    partie.py <dossier de l'essai> <actions> <modèle> <ce qu'il sait déjà>"""
import json
import os
import shutil
import subprocess
import sys

DOSSIER, ACTIONS, MODELE, ACQUIS = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
ICI = os.path.dirname(os.path.abspath(__file__))
RELANCES = 5


def journal():
    try:
        return [json.loads(l) for l in open(os.path.join(DOSSIER, "journal.jsonl"), encoding="utf8")]
    except FileNotFoundError:
        return []


p = subprocess.Popen([shutil.which("claude"), "-p", "--input-format", "stream-json", "--output-format", "stream-json", "--verbose",
                      "--system-prompt", open(os.path.join(ICI, "consigne.md"), encoding="utf8").read(),
                      "--mcp-config", os.path.join(DOSSIER, "mcp.json"), "--strict-mcp-config", "--tools", "", "--setting-sources", "",
                      "--allowedTools", "mcp__jeu__jouer,mcp__jeu__attendre", "--model", MODELE, "--no-session-persistence"],
                     stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=open(os.path.join(DOSSIER, "erreurs.txt"), "wb"))


def dire(texte):
    p.stdin.write((json.dumps({"type": "user", "message": {"role": "user", "content": [{"type": "text", "text": texte}]}}) + "\n").encode())
    p.stdin.flush()
    for ligne in p.stdout:
        m = json.loads(ligne)
        if m.get("type") == "result":
            return m
    raise SystemExit("L'agent s'est arrêté : voir erreurs.txt")


r = dire(ACQUIS + " Tu arrives dans une nouvelle pièce. À toi de jouer.")
arrets = []
for k in range(RELANCES):
    j = journal()
    if not j or j[-1].get("fin") or r.get("is_error") or os.path.exists(os.path.join(DOSSIER, "arret.json")):
        break
    arrets.append({"apres": j[-1]["n"], "dit": r.get("result", "")})
    r = dire(f"L'essai n'est pas fini : il te reste {ACTIONS - j[-1]['n']} actions. Continue à jouer. Si tu es coincé, regarde de nouveau la pièce et essaie autre chose.")
r["arrets"] = arrets
json.dump(r, open(os.path.join(DOSSIER, "reponse.json"), "w", encoding="utf8"), ensure_ascii=False)
p.stdin.close()
p.wait(30)
