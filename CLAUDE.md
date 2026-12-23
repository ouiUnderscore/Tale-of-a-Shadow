# Tale of a Shadow : règles du projet

Jeu Godot 4.7.2 (Forward+, Jolt). On incarne une ombre séparée de son corps.
On écrit en français : code, commentaires, documents, messages de commit.

## Où lire
- `A_FAIRE.md` : où en est le projet, ce qui reste à faire.
- `docs/maison_tutoriel.md` : la conception de la maison (démo et tutoriel), avec ce qui est décidé et ce qui reste à valider. À relire avant de toucher à une pièce de la maison, et à tenir à jour quand une décision change.

## Lumière et gameplay
- Tout dépend de l'intensité lumineuse continue reçue par l'ombre (`LightSensor`, seuils de `ShadowController`), jamais d'un vrai/faux ni d'une zone posée à la main.
- Chaque lumière a une source visible et expliquée dans la pièce. Une lumière du groupe `shadow_light` compte pour ce qu'elle éclaire à l'écran, sans pondération. Une lumière hors du groupe ne doit pas éclairer le sol.
- Une même lumière fait les mêmes dégâts dans toutes les pièces : une seule `lumiere_reference`, pas de réglage par niveau.
- Les états (pénombre, noir total) se lisent par le vrai éclairage, pas par des marqueurs peints.

## Assets : licences et crédits
- Projet scolaire, non commercial : tout asset **gratuit** est accepté (CC0, CC-BY, CC-BY-NC, CC-BY-SA, licence Pixabay, « usage personnel », modèles générés par IA sur une offre gratuite : Meshy, Tripo, `generate_3d` du MCP Blender…). Refuser seulement ce qui est payant.
- Préférer CC0 ou CC-BY quand on a le choix : ce sont les seules licences qui resteraient valables si le jeu était un jour diffusé.
- Chaque asset externe (son, musique, modèle, texture) est noté dans `CREDITS.md` au moment où il entre dans le dépôt : fichier, auteur (ou service pour une génération IA), lien, licence exacte. Pas d'asset sans ligne dans `CREDITS.md`.
- Poly Haven, Kenney, Quaternius, ambientCG sont CC0. Sur Sketchfab, Freesound, OpenGameArt et itch.io, la licence change d'un asset à l'autre : la vérifier et la noter à chaque fois.
- Textures en 1K ou 2K, pas plus.
- Les clés d'API (Freesound, Sketchfab…) ne sont jamais commitées.

## Sons
- Rangement : `assets/audio/ambiance/`, `assets/audio/effets/`, `assets/audio/musique/`.
- Formats : `.wav` pour les effets courts, `.ogg` pour la musique et les ambiances longues.
- Le jeu prend le fichier qui porte le nom attendu (`.wav`, `.ogg` ou `.mp3`), voir `scripts/audio/son.gd`. `tools/audio/generer_sons.py` synthétise des sons provisoires pour ce qui n'a pas encore de vrai fichier.
- Avant de proposer un son téléchargé, l'analyser (durée, niveau, attaques, tempo pour une musique) avec `librosa` en Python, et vérifier qu'il convient à son usage.

## Blender
- Fichiers `.blend` dans `blender/`, textures dans `blender/textures/` en chemins relatifs.
- Builders `tools/blender/<piece>.py` : lancer le builder, puis `export_piece.py` dans un appel séparé, puis `godot --headless --path . --import`.
- Pour un nouveau `.glb`, régler `import_script/path` sur `res://scripts/import/piece_post_import.gd` dans son `.import`.
- Repères : Godot = (x, z, -y) de Blender.

## Tests
- Lancer une suite : `godot --headless --path . -s res://tests/test_<nom>.gd`. Elle se termine par `RESULT: OK (0 échec(s))`.
- Lancer toutes les suites avant de dire qu'un changement est fini : `bash tools/tests/lancer_tests.sh` (skill `test-et-capture`, qui fait aussi les captures d'écran).

## Documentation
- Quand une pièce ou une mécanique est finie : une capture dans `docs/screens/AAAA-MM-JJ_<piece>_<sujet>.png`.
- `docs/journal.md` : à chaque étape notable, noter la demande, ce que l'IA a mal fait et la correction. Sert à la présentation.

## Git
- Un commit par fonctionnalité ou par étape de pièce (plan, lumières, jeu, embellissement).
- Ne jamais commiter :
  - `scenes/levels/chambre.tscn` (réglage local) ;
  - les `.import` des sons ;
  - les `.import` existants modifiés par la réimportation.
- Ne commiter et pousser que sur demande.
