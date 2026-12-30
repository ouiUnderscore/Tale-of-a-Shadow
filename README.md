# Tale-of-a-Shadow

Prototype Godot 4.7 (Forward+, Jolt). On incarne une ombre séparée de son corps.

## Lancer

Ouvrir le dossier dans Godot 4.7.2 puis F5 : le jeu joue son ouverture
(`scenes/ui/demarrage.tscn`), puis montre le menu du début, dans la chambre.

La salle de test, `scenes/levels/test_room.tscn`, se lance à part (F6) :

- Pièce 1 : noir total, déplacement et plans de caméra. Aucune lumière : on peut se transformer (F).
- Deux formes : la flaque (se déplace, saute en goutte, active avec E) et l'esprit d'encre
  humanoïde (1,6 m, saute plus haut, sprinte avec Maj, déplace les objets avec A). La transformation
  n'est possible que si AUCUNE source de lumière de la pièce n'est allumée ; si une lumière s'allume
  ou éclaire l'ombre, elle redevient flaque. En se redressant, l'ombre aspire l'obscurité alentour.
- Pièce 2 : une lampe éclaire le centre. Dans la lumière, l'ombre rétrécit et disparaît en
  `light_death_time` (1 s par défaut, réglable sur le nœud Shadow) ; game over, R pour recommencer.
  Elle reprend sa taille dans le noir en `regen_time`. Les meubles protègent de la lumière.
  Au game over, l'ombre éclate en mini-ombres qui volent, retombent et se dissolvent.
- Pièce 3 : interactions. E (les deux formes) : interrupteur de la lampe suspendue, volet de la
  fenêtre (lumière du jour), marche/arrêt du projecteur. A (humanoïde) : déplacer la caisse ou le
  projecteur. Tout éteindre et fermer le volet permet de se transformer.
  HUD : icônes E / A au-dessus du décor, « F » en bas quand la transformation est possible
  (ou la raison du refus), commandes affichables avec H.
- Pièce 4 : possession. P en flaque dans l'ombre d'un hôte : l'encre noircit son ombre depuis le
  point de contact (0,8 s, il faut y rester) puis l'hôte est possédé et son ombre reste noire. P pour en sortir : l'ombre ressort à l'endroit le moins éclairé autour de lui. Pendant
  la possession, l'encre se vide (`possession_time`, 8 s) avec une jauge dans le HUD ; encre épuisée,
  l'ombre est éjectée affaiblie, sans mourir. Dans un hôte, la lumière ne blesse pas. Le chat (qui
  dort) saute par-dessus le grand buffet ; le gardien (qui fait sa ronde) touche la lumière et a la
  clé de la porte du fond. Derrière la porte : la sortie (« Sortie atteinte ! »).
  L'ombre d'un hôte est projetée par la lampe (étirée à l'opposé) et protège de la lumière. Libéré, le
  chat rentre seul à sa place (en resautant le buffet). Lampe éteinte, deux caisses à pousser contre le
  buffet permettent de revenir côté chat en forme humanoïde. La flaque gravit seule les petites
  hauteurs (`max_step_height`, 30 cm), comme le coussin du chat.
- Menu Échap : le jeu se met en pause. Reprendre, Options, Quitter ; Charger et Sauvegarder sont
  grisés (pas encore de sauvegarde). Options > Commandes : cliquer sur une touche puis appuyer
  sur la nouvelle (échange si la touche est déjà prise, Échap annule, enregistré dans
  user://controls.cfg). Onglets Sons et Graphisme grisés pour l'instant.
| Action | Clavier | Manette |
|---|---|---|
| Se déplacer | ZQSD (AZERTY) / WASD (QWERTY) / flèches | stick gauche, croix |
| Sauter | Espace | A / Croix |
| Revenir au début de la pièce | R | Select |
| Lumière de debug + capteur de lumière | F1 | |
| Activer / désactiver | E | X / Carré |
| Déplacer un objet (humanoïde) | A (AZERTY) / Q (QWERTY) | Y / Triangle |
| Se transformer (pièce sans lumière) | F | B / Rond |
| S'étirer le long d'une ombre | C | RT / R2 |
| Sprinter (humanoïde) | Maj | LB / L1 |
| Posséder / quitter un hôte (sur sa trace) | P | RB / R1 |
| Afficher / masquer les commandes | H | |
| Menu pause (Reprendre, Options, Quitter) | Échap | Start |
| Charger la pièce 1 à 4 | 1 à 4 | |

## Organisation

- `blender/build_test_room.py` : génère la salle et la flaque d'ombre, exporte les `.glb`.
  `blender --background --factory-startup --python blender/build_test_room.py`
- `assets/models/` : modèles exportés (suffixe `-col` = collision générée à l'import).
- `scenes/` : scènes Godot (`levels/`, `player/`).
- `shaders/` : encre liquide de l'ombre (`ink_blob`), mirage quand elle est éclairée (`heat_haze`), corps de l'esprit (`spirit_ink`).
- `scripts/` : GDScript (`player/shadow_controller.gd`, `player/spirit_animator.gd`, `fx/darkness_absorb.gd`, `camera/fixed_camera.gd`, `levels/`).
- `tests/test_movement.gd` : test du déplacement sans fenêtre.
  `godot --headless --path . -s res://tests/test_movement.gd`
- `tests/test_light.gd` : test de la lumière et du game over (pièce 2).
- `tests/test_interactions.gd` : test des interactions et du HUD (pièce 3).
- `tests/test_menu.gd` : test du menu pause et de la réaffectation des touches.
- `tests/test_possession.gd` : test de la possession (pièce 4).
