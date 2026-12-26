#!/usr/bin/env bash
# Lance toutes les suites tests/test_*.gd sans fenêtre et fait le bilan.
# Usage : bash tools/tests/lancer_tests.sh [nom ...]
#   sans argument : toutes les suites ; avec : test_<nom>.gd seulement.
# Une seule suite à la fois : le PC a planté le 23/12 avec plusieurs Godot
# ouverts. JOBS=n en lance n ensemble (à éviter sur cette machine). Temps fixe
# (--fixed-fps) : plus vite que le temps réel, sans dépendre de la charge. TEMPS_REEL=1 pour l'ancien mode.
# Godot : variable GODOT, sinon `godot` dans le PATH, sinon l'exe de ProjetJeux.

cd "$(dirname "$0")/../.." || exit 1

if [ -z "$GODOT" ]; then
	if command -v godot >/dev/null 2>&1; then
		GODOT=godot
	else
		GODOT="C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
	fi
fi

if [ $# -gt 0 ]; then
	suites=()
	for nom in "$@"; do suites+=("tests/test_${nom}.gd"); done
else
	suites=(tests/test_*.gd)
fi

# Nettoyage avant de lancer :
# - les tests Godot restés ouverts d'un lancement précédent (ils chargent la
#   machine et font rater les tests qui dépendent du temps). Seulement ceux
#   lancés en `-s res://tests/` ou `res://scripts/debug/` : l'éditeur ouvert
#   n'est pas touché ;
# - les sondes provisoires scripts/debug/_*.gd ;
# - les journaux du lancement précédent.
if command -v powershell >/dev/null 2>&1; then
	powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | Where-Object { \$_.CommandLine -match 'res://(tests|scripts/debug)/' } | ForEach-Object { Write-Output ('Arrêt d''un test resté ouvert : ' + \$_.ProcessId); Stop-Process -Id \$_.ProcessId -Force }" 2>/dev/null
fi
rm -f scripts/debug/_*.gd scripts/debug/_*.gd.uid

journaux="${TMPDIR:-/tmp}/tests_ombre"
rm -rf "$journaux"
mkdir -p "$journaux"
echecs=()

temps=(--fixed-fps 60)
# Le chemin de l'étirement se calcule en jeu par tranches de temps réel ; ici,
# par nombre de cases, pour ne pas dépendre de la charge (chemin_ombre.gd).
export OMBRE_CASES="${OMBRE_CASES:-40}"
[ -n "$TEMPS_REEL" ] && temps=() && export OMBRE_CASES=0
for suite in "${suites[@]}"; do
	while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-1}" ]; do sleep 0.2; done
	# Un test qui plante en route ne se ferme pas tout seul : au bout de 5 minutes, on l'arrête.
	timeout -k 5 "${DELAI:-300}" "$GODOT" --headless "${temps[@]}" --audio-driver Dummy --path . -s "res://$suite" \
		>"$journaux/$(basename "$suite" .gd).log" 2>&1 &
done
wait

for suite in "${suites[@]}"; do
	nom=$(basename "$suite" .gd)
	journal="$journaux/$nom.log"
	ligne=$(grep -a "RESULT:" "$journal" | tail -1)
	if echo "$ligne" | grep -q "RESULT: OK"; then
		echo "OK     $nom"
	else
		echo "ÉCHEC  $nom   ${ligne:-(pas de ligne RESULT, voir $journal)}"
		grep -a -E "FAIL|ÉCHEC|SCRIPT ERROR|ERROR:" "$journal" | head -8 | sed 's/^/         /'
		echecs+=("$nom")
	fi
done

echo
if [ ${#echecs[@]} -eq 0 ]; then
	echo "BILAN : ${#suites[@]} suite(s), toutes OK"
	exit 0
fi
echo "BILAN : ${#echecs[@]} suite(s) en échec sur ${#suites[@]} : ${echecs[*]}"
echo "Journaux complets : $journaux"
exit 1
