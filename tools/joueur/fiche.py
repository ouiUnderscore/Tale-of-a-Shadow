"""Remplit la fiche d'essai avec une partie de l'agent joueur :
    python tools/joueur/fiche.py <dossier de l'essai> <sortie sans extension>
Prend fiche.json (ses réponses), journal.jsonl (les heures, les morts) et, s'il existe,
observateur.json : {"plus_long": …, "jamais_vu": …, "a_corriger": …, "etapes": {étape: note},
"faussees": [étapes que l'outil a rendues infaisables]}.
Écrit le .html et le .pdf (par Edge). La fiche vierge, docs/fiche_essai.html, ne change pas."""
import html
import json
import os
import re
import subprocess
import sys

D, SORTIE = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
ETAPES = ["chambre", "hall", "bain", "cuisine_frigo", "cuisine_seau", "cave", "salon", "antenne", "sortie", "jardin"]
e = html.escape
lire = lambda n, d: json.load(open(os.path.join(D, n), encoding="utf8")) if os.path.exists(os.path.join(D, n)) else d
fiche, vu = lire("fiche.json", {"apres": {}, "etapes": {}, "passees": []}), lire("observateur.json", {})
J = [json.loads(l) for l in open(os.path.join(D, "journal.jsonl"), encoding="utf8")]
passees = {p["etape"] for p in fiche["passees"]}


def heure(s):
    return f"{int(s) // 60} min {int(s) % 60:02d}"


arrivee, morts, actions = {}, {}, {}
loin = 0
for l in J:
    i = ETAPES.index(l["vrai"]["etape"]) if (l.get("vrai") or {}).get("etape") in ETAPES else loin
    loin = max(loin, i)
    k = ETAPES[loin]
    arrivee.setdefault(k, l["temps"])
    morts[k] = morts.get(k, 0) + l["morts"]
    actions[k] = actions.get(k, 0) + 1

t = open(os.path.join(REPO, "docs", "fiche_essai.html"), encoding="utf8").read()
t = t.replace("<title>Tale of a Shadow : fiche d'essai</title>", "<title>Tale of a Shadow : fiche d'essai, agent joueur</title>")
t = t.replace("</style>", "td { height: auto; }\n.regles { display: none; }\ntr { break-inside: avoid; }\ntd:nth-child(3) { white-space: nowrap; }\n.r { font-weight: normal; }\n.fin p { height: auto; min-height: 9mm; }\n.fin b { font-weight: 600; }\n</style>")
jour = re.search(r"(\d{4})-(\d\d)-(\d\d)", os.path.basename(D))
t = t.replace("<div>Une fiche par personne, qui n'a jamais vu le jeu</div>", "<div>Remplie par l'agent joueur (une IA), qui n'a jamais vu le jeu</div>")
t = t.replace("<span>Personne n° </span>", "<span>Personne : agent (IA)</span>").replace("<span>Date </span>", f"<span>Date {jour[3]}/{jour[2]}/{jour[1]}</span>" if jour else "<span>Date </span>")
t = t.replace("☐ au clavier", "☒ au clavier")
t = t.replace("width:59mm", "width:44mm").replace("width:15mm", "width:18mm")      # la place va au texte
lignes = iter(ETAPES)


def ligne(m):
    k = next(lignes)
    codes = [f"M ×{morts[k]}" if morts.get(k) else "", "faussée par l'outil, à ne pas compter" if k in vu.get("faussees", []) else "pas trouvé, emmenée à la suite" if k in passees else ""]
    codes = " · ".join(c for c in codes if c)
    quand = heure(arrivee[k]) + f"<br>{actions[k]} actions" if k in arrivee else "pas vue"
    texte = " ".join(x for x in (f"<b>{codes}.</b>" if codes else "", e(str(fiche["etapes"].get(k, ""))), f"<br><i>Vu de l'extérieur : {e(vu['etapes'][k])}</i>" if vu.get("etapes", {}).get(k) else "") if x)
    return m[1] + f"<td>{quand}</td><td>{texte}</td></tr>"


t = re.sub(r"(<tr><td>.*?</td><td>.*?</td>)<td></td><td></td></tr>", ligne, t)
i = t.index('<div class="fin">')
fin = t[i:]
for k in "1234":
    fin = re.sub(r"<p>([^<]*)</p>", lambda m: f"<p><b>{m[1]}</b><br>{e(str(fiche['apres'].get(k, '')))}\u200b</p>", fin, count=1)
finie = bool(J and J[-1].get("fin")) and not passees
bilan = [("Finie en" if finie else "Arrêtée à", heure(J[-1]["temps"]) + f" de jeu, {len(J)} actions" + ("" if finie else f", étape « {ETAPES[loin]} »" + (f", dont {len(passees)} étape(s) sautée(s)" if passees else ""))),
         ("Blocage le plus long", vu.get("plus_long", "")), ("Jamais remarqué", vu.get("jamais_vu", "")), ("À corriger en premier", vu.get("a_corriger", ""))]
j = fin.index("<h2>À remplir")
fin = fin[:j] + "<h2>À remplir juste après, entre nous</h2>\n" + "\n".join(f"    <p><b>{a} :</b> {e(b)}</p>" for a, b in bilan) + "\n  </div>\n</div>\n\n</body>\n</html>\n"
open(SORTIE + ".html", "w", encoding="utf8", newline="\n").write(t[:i] + fin)
subprocess.run([EDGE, "--headless", "--disable-gpu", "--no-pdf-header-footer", f"--print-to-pdf={SORTIE}.pdf", "file:///" + (SORTIE + ".html").replace("\\", "/")], timeout=60,
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(SORTIE + ".pdf", os.path.exists(SORTIE + ".pdf"))
