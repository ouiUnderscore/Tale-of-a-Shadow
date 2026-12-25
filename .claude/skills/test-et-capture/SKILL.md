---
name: test-et-capture
description: Lance toutes les suites de tests du jeu en une commande et fait des captures d'écran des pièces avec le vrai rendu. À utiliser avant de dire qu'un changement est fini, quand une pièce ou une mécanique est terminée (capture pour docs/screens/), ou pour vérifier à l'œil un éclairage.
---

# Tests et captures

Godot n'est pas dans le PATH. L'exe console :
`C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe`
(variable `GODOT` pour en prendre un autre).

## Lancer les tests

Avec l'outil Bash, depuis la racine du projet :

```bash
bash tools/tests/lancer_tests.sh            # toutes les suites, une par une : plusieurs minutes
bash tools/tests/lancer_tests.sh cave etirer   # seulement test_cave.gd et test_etirer.gd
```

- Une ligne `OK` ou `ÉCHEC` par suite, puis `BILAN : …`. Code de sortie 0 si tout passe.
- En cas d'échec, les premières lignes d'erreur s'affichent ; le journal complet est dans le dossier donné à la fin.
- **Un seul Godot à la fois** : le PC a planté le 23/12 avec plusieurs Godot ouverts. Les suites passent donc une par une (ne pas monter `JOBS`), à temps fixe, plus vite que le temps réel. Pour ne pas dépasser le `timeout`, lancer les suites par petits groupes, l'un après l'autre. `TEMPS_REEL=1` revient au temps réel, si un échec semble venir de là (prévoir alors un `timeout` plus long).
- Pendant le travail, lancer seulement la suite de la pièce touchée ; avant de dire que c'est fini, lancer tout (règle de `CLAUDE.md`).
- Ne jamais dire qu'un changement est fini si le bilan n'est pas « toutes OK » ; rapporter les suites en échec telles quelles.

## Essayer de casser le jeu

Le singe, la gruge, le relou, moufles, l'insomnie et la belle-mère : voir `tools/tests/LISEZMOI.md`. À lancer après un changement de pièce ou de déplacement, un à la fois. Demander avant l'insomnie (longue) et la belle-mère (elle ouvre une fenêtre).

## Faire une capture

**Une seule prise de vue à la fois, jamais en même temps que des tests**, avec `--max-fps 30` et un `timeout` : sans limite, le rendu pousse la carte graphique à fond. Demander avant, tant que la cause du plantage du 23/12 n'est pas trouvée.

Toujours sans son (`--audio-driver Dummy`) et la fenêtre hors de l'écran (`--position -6000,-6000`) : l'utilisateur travaille à côté, rien ne doit surgir ni faire de bruit. Le rendu se fait quand même. Pareil pour toute sonde lancée avec une fenêtre ; sans besoin de rendu, `--headless`.

Avec une fenêtre (pas `--headless` : sans rendu, pas de lumière) :

```bash
G="C:/Users/cleme/Documents/ProjetJeux/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
timeout 60 "$G" --path . --max-fps 30 --audio-driver Dummy --position -6000,-6000 --resolution 1920x1080 -s res://scripts/debug/capture.gd -- cave docs/screens/2026-12-16_cave_lumieres.png 3
```

- Scène : nom court (`chambre`, `cuisine`, `cave`… dans `scenes/levels/`) ou chemin `res://`.
- Sortie : relative au projet ou absolue. Le dossier est créé s'il manque.
- Le dernier nombre est l'attente en secondes avant la capture (2 par défaut) : laisser passer le fondu d'arrivée ; plus long pour la chambre si une intro joue.
- L'interface (commandes, HUD, fondus) est masquée ; ajouter `--interface` à la fin pour la garder.
- La ligne `CAPTURE: <chemin> (LxH)` confirme l'écriture. Ouvrir ensuite l'image avec Read pour la regarder vraiment avant d'en parler.
- La sauvegarde du monde utilisée est `user://capture.cfg` : celle du joueur n'est pas touchée. La pièce démarre donc dans son état initial (fusible, lampes…).

## Captures de documentation

- Nom : `docs/screens/AAAA-MM-JJ_<piece>_<sujet>.png`, avec la date du jour (ex. `2026-12-16_cave_lumieres.png`).
- Une capture quand une pièce ou une étape de pièce (plan, lumières, jeu, embellissement) est finie.
- Pour une vérification ponctuelle, écrire dans le dossier temporaire de la session, pas dans `docs/screens/`.
