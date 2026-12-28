#!/usr/bin/env bash
# Un agent qui ne connaît pas le jeu joue une pièce et dit ce qu'il comprend :
#     bash tools/joueur/essai.sh cuisine [actions au plus] [modèle]
#     bash tools/joueur/essai.sh demo      toute la démo depuis le menu, puis la fiche d'essai
#     bash tools/joueur/essai.sh debut     le menu et la chambre seulement, sans rien lui dire
# Pièces : chambre, etage, bain, cuisine, cave, salon, jardin. Voir LISEZMOI.md.
set -u
cd "$(dirname "$0")/../.."
PIECE="${1:-cuisine}"; ACTIONS="${2:-70}"; MODELE="${3:-opus}"
if tasklist | grep -qi "godot_v4\|blender.exe"; then echo "Godot ou Blender est ouvert : on ne lance pas l'essai."; exit 2; fi
ICI="$(pwd -W 2>/dev/null || pwd)"
DOSSIER="$ICI/docs/video/joueur/$(date +%Y-%m-%d_%Hh%M)_$PIECE"
mkdir -p "$DOSSIER"
if [ "$PIECE" = demo ]; then      # toute la démo, depuis le menu, sans rien lui dire ; puis la fiche
	python -B tools/joueur/demo.py "$DOSSIER" "$MODELE" "${2:-600}"
	echo "code $?"
	exit
fi
if [ "$PIECE" = debut ]; then
	python -B tools/joueur/demo.py "$DOSSIER" "$MODELE" "${2:-100}" chambre
	echo "code $?"
	python -B tools/joueur/page.py "$DOSSIER"
	exit
fi
# Ce qu'une personne aurait appris dans les pièces d'avant.
ACQUIS="Tu diriges une ombre qui a perdu son corps. Tu te déplaces avec Z, Q, S, D ; Espace saute, Maj accélère."
if [ "$PIECE" != chambre ]; then
	ACQUIS="$ACQUIS Tu ressembles à une flaque noire avec deux yeux clairs ; debout, à une petite silhouette noire avec des oreilles."
	ACQUIS="$ACQUIS Dans les pièces d'avant, tu as appris que la lumière te brûle, que tu glisses en flaque, que F te redresse quand il fait assez noir (et te remet en flaque), que E agit sur une chose et que A l'attrape, quand le jeu montre ces touches."
fi
case "$PIECE" in
	etage) ACQUIS="$ACQUIS Tu sors de la chambre en glissant sous la porte." ;;
	bain) ACQUIS="$ACQUIS Tu arrives du couloir en glissant sous la porte." ;;
	cuisine) ACQUIS="$ACQUIS Tu viens de descendre par le tuyau du lavabo : tu ressors dans l'évier de la pièce d'en dessous." ;;
	cave) ACQUIS="$ACQUIS Tu sors de la cuisine en glissant sous la porte." ;;
	salon) ACQUIS="$ACQUIS Tu remontes de la cave." ;;
	jardin) ACQUIS="$ACQUIS Tu viens de sortir de la maison par la porte d'entrée." ;;
esac
case "$PIECE" in cave|salon|jardin) ACQUIS="$ACQUIS Tu as aussi retrouvé un morceau de toi : la touche C t'étire." ;; esac
cat > "$DOSSIER/mcp.json" <<J
{"mcpServers": {"jeu": {"command": "python", "args": ["$ICI/tools/joueur/serveur.py", "$PIECE", "$DOSSIER", "$ACTIONS"]}}}
J
# D'un dossier vide, sans aucun outil que le jeu : il ne peut pas aller lire la solution.
VIDE="$(mktemp -d)"
(cd "$VIDE" && python "$ICI/tools/joueur/partie.py" "$DOSSIER" "$ACTIONS" "$MODELE" "$ACQUIS" < /dev/null)
echo "code $?"
rmdir "$VIDE" 2>/dev/null
python tools/joueur/page.py "$DOSSIER"
