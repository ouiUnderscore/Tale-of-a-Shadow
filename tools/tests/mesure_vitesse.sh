#!/bin/bash
# Mesure ce que coûte une pièce, avant et après une amélioration de vitesse :
#   bash tools/tests/mesure_vitesse.sh maison          le code, puis l'affichage
#   bash tools/tests/mesure_vitesse.sh maison code     le code seulement (sans fenêtre)
#   bash tools/tests/mesure_vitesse.sh maison image    l'affichage seulement
#   bash tools/tests/mesure_vitesse.sh maison image salon cave     ces endroits seulement
#   bash tools/tests/mesure_vitesse.sh chambre carte   ce que coûte chaque effet (vraie carte)
# L'affichage passe par la carte logicielle de Windows (CARTE=1) : on y compte ce qui
# est dessiné, son temps ne vaut rien. CARTE=0 : la vraie carte.
# Un seul Godot à la fois : refuse de partir si l'éditeur ou un jeu est ouvert.
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
journal="${TMPDIR:-/tmp}/mesure_vitesse.log"

mesurer() {
	if tasklist 2>/dev/null | grep -qi "godot_v4"; then
		echo "Godot est déjà ouvert : ferme-le d'abord."
		exit 2
	fi
	timeout -k 2 "${LIMITE:-120}" "$GODOT" --path . --audio-driver Dummy --fixed-fps 60 "$@" > "$journal" 2>&1
	[ $? = 124 ] && echo "(coupé au bout de ${LIMITE:-120} s)"
	grep -E "^MESURE|^      " "$journal"
	grep -E "SCRIPT ERROR|Parse Error" -A2 "$journal" | sort | uniq -c | sort -rn | head -6
}

outil="res://tools/tests/mesure_vitesse.gd"
if [ "$2" = "carte" ]; then
	mesurer --gpu-index "${CARTE:-0}" --max-fps 60 --position -6000,-6000 --resolution "${TAILLE:-1920x1080}" -s "$outil" -- "$1" carte "${@:3}"
	exit 0
fi
[ "$2" != "image" ] && mesurer --headless -s "$outil" -- "$1" "${@:3}"
[ "$2" != "code" ] && mesurer --gpu-index "${CARTE:-1}" --disable-vsync --position -6000,-6000 --resolution 640x360 -s "$outil" -- "$1" "${@:3}"
exit 0
