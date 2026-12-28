"""La partie de l'agent joueur en une page : python tools/joueur/page.py <dossier de l'essai>"""
import html
import json
import os
import sys

D = sys.argv[1]
e = html.escape
lignes = [json.loads(l) for l in open(os.path.join(D, "journal.jsonl"), encoding="utf8")] if os.path.exists(os.path.join(D, "journal.jsonl")) else []
try:
    r = json.load(open(os.path.join(D, "reponse.json"), encoding="utf8"))
except (OSError, ValueError):
    r = {}
if os.path.exists(os.path.join(D, "fiche.json")):      # toute la démo : ses réponses à la fiche
    f = json.load(open(os.path.join(D, "fiche.json"), encoding="utf8"))
    r["result"] = "\n\n".join(f"{k} : {v}" for k, v in [*f["apres"].items(), *f["etapes"].items()])
morts = sum(l["morts"] for l in lignes)
bilan = f"{len(lignes)} actions, {lignes[-1]['temps'] if lignes else 0:.0f} s de jeu, {morts} mort(s), {sum(l['reel'] for l in lignes) / 60:.0f} min en vrai"
corps = []
for l in lignes:
    gestes = " puis ".join(("+".join(g["touches"]) or "rien") + f" {g['duree']:g} s" for g in l["gestes"])
    v = l.get("vrai") or {}
    corps.append(f'<section><div class="i">' + "".join(f'<img src="{i}" loading="lazy" alt="">' for i in l["images"]) + f'</div><div><h2>{l["n"]} <small>{l["temps"]:.0f} s</small>'
                 + (' <b class="m">morte</b>' if l["morts"] else "") + f'</h2><p>{e(l["pensee"])}</p><p class="g">{e(gestes)}</p><p class="v">{e(v.get("forme", ""))}{" étirée" if v.get("etiree") else ""} en {v.get("place")} {e(v.get("devant", ""))} · {e(", ".join(l["bruits"]))}</p></div></section>')
arrets = "".join(f"<p>Il a voulu s'arrêter après l'action {a['apres']}.</p>" for a in r.get("arrets", []))
page = f"""<!DOCTYPE html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>L'agent joueur</title>
<style>body{{margin:0;background:#12141f;color:#eee6d2;font:16px/1.5 system-ui}}main{{max-width:70rem;margin:auto;padding:1.5rem}}section{{display:grid;grid-template-columns:minmax(0,3fr) minmax(0,2fr);gap:1rem;border-top:1px solid #333850;padding:1rem 0}}
.i{{display:grid;grid-template-columns:repeat(auto-fit,minmax(14rem,1fr));gap:.4rem}}img{{width:100%;border-radius:6px}}h2{{margin:0;font-size:1.1rem}}small,.v{{color:#9aa0b8}}.v{{font-size:.82rem}}.g{{color:#f4c56a}}.m{{color:#ff8a75}}pre{{white-space:pre-wrap;font:inherit;background:#1b1e2e;padding:1rem;border-radius:8px}}
@media(max-width:700px){{section{{grid-template-columns:1fr}}}}</style>
<main><h1>L'agent joueur</h1><p>{e(bilan)}</p>{arrets}<h2>Ses réponses</h2><pre>{e(r.get("result", "(pas de réponse)"))}</pre>{"".join(corps)}</main></html>"""
open(os.path.join(D, "partie.html"), "w", encoding="utf8").write(page)
print(bilan)
print(os.path.join(D, "partie.html"))
