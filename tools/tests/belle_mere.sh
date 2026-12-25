#!/bin/bash
# Photographie une pièce et compare aux références : bash tools/tests/belle_mere.sh maison
# Ouvre une petite fenêtre hors de l'écran, une seule à la fois, 45 s au plus.
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
if tasklist 2>/dev/null | grep -qi "godot_v4"; then
	echo "Godot est déjà ouvert : ferme-le d'abord."
	exit 2
fi
dossier="$(cygpath -m "${TMPDIR:-/tmp}")/belle_mere"
mkdir -p "$dossier"
rm -f "$dossier/$1"_*.png "$dossier/ecart_$1"_*.jpg
timeout -k 2 45 "$GODOT" --path . --max-fps 30 --audio-driver Dummy --position -6000,-6000 --resolution 640x360 \
	-s res://tools/tests/belle_mere.gd -- "$1" "$dossier" > "$dossier/journal.log" 2>&1
grep -E "SCRIPT ERROR|Parse Error" -A2 "$dossier/journal.log" | head
python -X utf8 tools/tests/belle_mere.py "$dossier" tools/tests/photos "$1"
