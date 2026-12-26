#!/usr/bin/env bash
# Filme un morceau de la démo, joué par tools/video/pilote_demo.gd, avec le son.
#     bash tools/video/filmer.sh cuisine
# Morceaux, dans l'ordre : chambre, etage, cuisine, cave (jusqu'au jardin), jardin.
# Puis : python tools/video/assembler.py docs/video/ma_video.mp4
#    et : python tools/video/bande_annonce.py docs/video/ma_bande_annonce.mp4
# Un seul plan, sans la vraie carte graphique : tools/video/prise.ps1.
#
# Un seul Godot à la fois, petite fenêtre hors de l'écran.
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
if tasklist | grep -qi "godot_v4"; then echo "Godot est déjà ouvert : on ne filme pas."; exit 2; fi
mkdir -p docs/video/morceaux
"$GODOT" --path . --write-movie "docs/video/morceaux/$1.ogv" --fixed-fps 30 --disable-vsync \
	--position -6000,-6000 --resolution "${TAILLE:-960x540}" \
	-s res://tools/video/pilote_demo.gd -- "$1" > "docs/video/morceaux/$1.log" 2>&1
echo "code $?"
grep -E "MORTE|ABANDON|FIN|SCRIPT ERROR" "docs/video/morceaux/$1.log" | head
ls -la "docs/video/morceaux/$1.ogv"
