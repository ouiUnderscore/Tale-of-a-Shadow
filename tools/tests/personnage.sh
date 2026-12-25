#!/bin/bash
# Lance un des personnages qui testent le jeu, sans fenêtre ni son :
#   bash tools/tests/personnage.sh relou 0 4
# Un seul Godot à la fois : refuse de partir si l'éditeur ou un jeu est ouvert.
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
if tasklist 2>/dev/null | grep -qi "godot_v4"; then
	echo "Godot est déjà ouvert : ferme-le d'abord."
	exit 2
fi
nom="$1"; shift
journal="${TMPDIR:-/tmp}/personnage_$nom.log"
timeout -k 2 "${LIMITE:-280}" "$GODOT" --headless --fixed-fps 60 --audio-driver Dummy --path . -s "res://tools/tests/$nom.gd" -- "$@" > "$journal" 2>&1
[ $? = 124 ] && echo "(coupé au bout de ${LIMITE:-280} s)"
grep -E "^(OK|ÉCHEC|CASSE|TRICHE|[A-Z]{4,} )|^      " "$journal"
grep -E "SCRIPT ERROR|Parse Error" -A2 "$journal" | sort | uniq -c | sort -rn | head -8
echo "(journal : $journal)"
