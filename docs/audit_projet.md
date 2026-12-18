# Audit du projet « Tale of a Shadow »

Rapport d'analyse en lecture seule de l'existant (décembre 2026). But : comprendre le projet avant de le faire évoluer pas à pas, sans refonte globale.

## 1. Architecture du projet

**Moteur** : Godot 4.7.2, rendu Forward+, physique Jolt, pilote D3D12. Le rendu est réduit à 75 %. Scène de démarrage : `scenes/levels/chambre.tscn`.

| Dossier | Contenu |
|---|---|
| `scenes/levels/` | Une scène jouable par pièce : `chambre`, `couloir`, `cuisine`, `cave`, `jardin`. S'y ajoutent des salles de test anciennes : `test_room` 1 à 4, `test_lumiere`, `test_couloir`. |
| `scenes/pieces/` | Le contenu de chaque pièce (décor, caméras, zones), instancié par la scène de niveau. |
| `scenes/player/shadow.tscn` | Le personnage. |
| `scenes/hosts/`, `scenes/props/`, `scenes/ui/`, `scenes/fx/` | Hôtes à posséder (chat, gardien), objets, HUD et menu pause, explosion d'encre. |
| `scripts/` | Environ 9 900 lignes de GDScript, rangées par thème : `player`, `pieces`, `levels`, `camera`, `interaction`, `import`, `monde`, `fx`, `ui`, `audio`, `hosts`, `ombre`, `debug`. |
| `shaders/` | 10 shaders : encre, goutte, halo, silhouette, mirage de chaleur, esprit, trace d'hôte, tapis, tempête, dissolution. |
| `assets/levels/<piece>/` | Les `.glb` des pièces exportés de Blender, avec leurs textures. |
| `assets/models/` | Personnage (`shadow_blob`, `shadow_spirit`), hôtes, objets, salles de test. |
| `assets/audio/` | Rangé en `ambiance/`, `effets/`, `musique/`. |
| `blender/` | Les `.blend` (environ 42 Mo) et les scripts qui fabriquent le personnage (`build_shadow_blob.py`, `build_shadow_spirit.py`). |
| `tools/blender/` | Un script « builder » par pièce et deux scripts d'export. |
| `tools/textures/`, `tools/audio/` | Textures générées et sons provisoires synthétisés. |
| `tests/` | 14 suites lancées en headless. |
| `docs/`, `A_FAIRE.md`, `CLAUDE.md`, `CREDITS.md` | Conception, avancement, règles du projet, licences. |

**Les pièces sont séparées.** Chaque pièce est une scène à part, dans son propre repère, et on passe de l'une à l'autre en changeant de scène. Une scène de niveau contient :
- le niveau (`niveau_piece.gd`, qui hérite de `test_level.gd`) ;
- la pièce (`Piece`) ;
- l'ombre (`Shadow`) ;
- le HUD.

## 2. Fonctionnement des systèmes principaux

### Flux d'une pièce
1. `test_level.gd` gère tout ce qui est commun aux niveaux :
   - les touches de debug (F1 à F4, R, H, et 1 à 9 pour charger une pièce) ;
   - la mort et le retour au point de départ ;
   - le fondu d'arrivée ;
   - les sorties de pièce, qui passent par `ExitZone`.
2. `niveau_piece.gd` trouve la `Piece` et appelle sa méthode `preparer()`.
3. `Piece` (`scripts/pieces/piece.gd`) porte ce qui décrit une pièce :
   - son volume (`etendue`), son entrée, son ambiance (`Environment`) ;
   - le choix de la caméra selon la position de l'ombre ;
   - des outils : `poser_interrupteur`, `poser_morceau`, `separer_fantomes`.
4. Chaque pièce ajoute son jeu propre dans `_preparer`, `_entrer` et `_sortir` (`cuisine.gd`, `cave.gd`, `jardin.gd`…).

### L'état du monde : `Monde`
- `scripts/monde/monde.gd` est une classe statique, pas un autoload.
- Elle garde l'état de la partie dans `user://monde.cfg` :
  - les capacités retrouvées (`a()`, `recuperer()`) ;
  - les clés libres (`noter()`, `lire()`), par exemple le futur fusible ;
  - les passages de pièce (`passer()`, `arriver()`).
- Sa liste `PIECES` fixe l'ordre du voyage et sert à la progression de la tempête.

### La lumière : le cœur du gameplay
- `LightSensor` (`scripts/player/light_sensor.gd`) mesure l'intensité reçue par l'ombre :
  - il lance des rayons vers chaque lumière du groupe `shadow_light`, depuis 5 points (le centre et 4 coins), ou 3 points le long d'un trait quand l'ombre est étirée ;
  - pour chaque lumière, il calcule l'apport : portée, cône, atténuation et incidence sur la surface, comme le rendu de Godot.
- `ShadowController` applique deux seuils :
  - sous `seuil_ombre_totale` (0,02), c'est le noir total : on peut se transformer ;
  - au-dessus de `seuil_brulure` (0,1), l'encre fond, d'autant plus vite que la lumière est forte. La vitesse se règle par rapport à `lumiere_reference` (1,5) et `light_death_time`.
- C'est une règle du projet : tout dépend d'une intensité continue, jamais d'une zone posée à la main.

### « S'étirer »
- `CheminOmbre` (`scripts/player/chemin_ombre.gd`) explore le sol en grille, en s'éloignant toujours de la lumière dominante.
- Il suit l'ombre portée et enchaîne les ombres qui se touchent.
- Le calcul est étalé sur plusieurs images (6 ms par image au plus).

### Autres systèmes
- **Interactions** : `Interactable` est la base, avec `LightSwitch`, `Grabbable`, `LockedDoor`, `Shutter` et `TapisSouple`. E sert à activer, A à déplacer en forme humaine.
- **Possession** : `PossessableHost` (chat, gardien). Elle est surtout utilisée dans les salles de test ; `A_FAIRE.md` la met de côté pour plus tard.
- **Morceaux de soi** : `Morceau` est une goutte qui fuit dans le noir ; la récupérer rend une capacité (`mur`, `etirer`).
- **Prologue** : `prologue_eclair.gd` (1 168 lignes) joue la cinématique d'ouverture de la chambre.
- **Son** : `Son` choisit le fichier `.wav`, `.ogg` ou `.mp3` qui porte le nom attendu ; `sons_ombre.gd` gère les sons du personnage.

## 3. Le personnage principal

**Scène** `scenes/player/shadow.tscn` : un `CharacterBody3D` qui porte le script `ShadowController` (1 524 lignes). Ses enfants :

| Nœud | Rôle |
|---|---|
| `Collision` | Un cylindre dont la taille passe du disque plat au corps debout pendant la transformation. |
| `Visual/Blob` | La flaque (`shadow_blob.glb`, shader `ink_blob`). |
| `Spirit/Model` | La forme bipède encapuchonnée (`shadow_spirit.glb`), animée par `spirit_animator.gd`. |
| `LightSensor` | La mesure de la lumière. |
| `InteractArea` | Détecte les objets à portée d'interaction. |
| `Halo`, `Silhouette`, `HeatHaze`, `AirDrop`, `InkTrail`, `Absorb` | La lisibilité et les effets : halo sur sol sombre, contour à travers le décor, air qui tremble quand elle brûle, goutte en vol, traînée, aspiration de l'obscurité. |

**Deux formes** (`enum Form { FLAT, HUMAN }`) :
- **Flaque** : elle se déplace, saute en goutte et active (E). Elle franchit seule les petites marches (`max_step_height`).
  - Avec la capacité `mur`, elle se plaque aux murs dans le noir, s'ils ne sont pas marqués `non_adherent`.
  - Avec la capacité `etirer`, elle se fond dans une ombre portée.
- **Humanoïde** : elle saute plus haut, sprinte et déplace les objets (A).
  - **Se transformer** demande le noir total, de la place au-dessus pour se redresser, d'être au sol et de ne rien tenir. Le refus passe par `get_transform_block_reason()`.
  - **Retour forcé** : elle redevient flaque dès qu'elle brûle. Certaines couches de collision (`human_only_layers`) ne bloquent que cette forme.
- **La transformation** est un tween sur `morph` (de 0 à 1). `_apply_morph()` agrandit la collision et fait pousser l'esprit hors de la flaque. Se redresser prend plus de temps que redevenir flaque.

**L'échelle** (`echelle`, 0,2 dans la maison) :
- elle s'applique aux rayons, aux hauteurs de marche et à la taille du capteur ;
- les vitesses et les sauts suivent sa racine carrée (`_scale_by`) ;
- `grandir()` fait grossir l'ombre à mesure qu'elle retrouve des morceaux.

**L'animation de l'esprit** (`spirit_animator.gd`) est procédurale :
- les os du squelette tournent selon la vitesse et la phase du saut : respiration, regard, clignement, marche, sprint, réception ;
- la capuche suit avec un ressort ;
- des actions par-dessus, comme « pousser » (`jouer_action`). Le contrôleur les déclenche avec `play_action`, `geste_vers` et `tendre_vers`, et bloque les commandes pendant ce temps.

**Les commandes suivent la caméra active.** La référence de direction est gardée tant que le stick reste tenu après un changement de plan (`_refresh_input_basis`).

## 4. Caméras et transitions
- **`FixedCamera`** : des plans fixes à la Resident Evil 1996. Le regard suit un peu l'ombre (`look_follow`) et la caméra peut dériver légèrement ; une option la fait glisser sur rail.
- **`CameraZone`** : quand le centre de l'ombre entre dans la zone (une boîte), sa caméra devient active.
  - Les zones ne se chevauchent jamais.
  - Un couloir neutre d'environ 1,5 m sépare deux zones voisines : la caméra en cours y est gardée, ce qui évite que l'image saute.
- **Pièces récentes** : une caméra par pièce, plus une zone. Les murs côté caméra sont « fantômes » : invisibles, mais ils projettent leur ombre.
- **Transitions** : fondu au noir au passage d'une pièce (`duree_passage` 1,2 s) et fondu d'arrivée de 0,8 s.

## 5. Matériaux, éclairage, effets
- **Les lumières viennent de Blender.**
  - Une lumière marquée `lumiere=1` entre dans le groupe `shadow_light`.
  - Ses propriétés `energie`, `portee`, `attenuation` et `brouillard` sont appliquées à l'import.
- **Chaque pièce a son `Environment`** (exposition, glow, brouillard volumétrique). La cuisine et la cave ont une exposition de 3,0 et un glow de 0,25.
- **Les murs fantômes** sont sur la couche de rendu 4. `separer_fantomes()` les exclut des ombres de certaines lumières, comme le « renvoi », et du capteur.
- **Un matériau émissif n'éclaire rien dans Godot.** Une fenêtre peinte lumineuse est donc permise par les règles.
- **Textures** : Poly Haven (CC0) et quelques textures générées par `tools/textures/`. Les licences sont tenues dans `CREDITS.md`.

## 6. De Blender à Godot
1. `blender --background --factory-startup --python tools/blender/<piece>.py` reconstruit `blender/Shadow_<Piece>.blend` à partir de rien.
   - Ces builders partagent une bibliothèque : `couloir.py`, qui charge aussi `detail_chambre.py`.
   - Ils reprennent les matériaux de `Shadow_Chambre.blend`.
2. `PIECE=<piece> blender … --python tools/blender/export_piece.py` exporte `assets/levels/<piece>/<piece>.glb`.
3. `godot --headless --path . --import` réimporte. Le post-import `piece_post_import.gd` (ou `chambre_post_import.gd` pour la chambre) lit les propriétés personnalisées des objets Blender :

| Propriété ou préfixe | Effet dans Godot |
|---|---|
| `fantome` | Mur invisible à la caméra, qui garde son ombre. |
| `sans_ombre` | Ne projette pas d'ombre. |
| `sans_collision` | Décor seulement. |
| `non_adherent` | L'ombre ne peut pas s'y plaquer. |
| `coupe` | Rendu sur une couche de coupe, pour qu'une caméra voie à travers. |
| `hors_maison` | Doublon d'une pièce voisine. |
| `lumiere` | Lumière du jeu (voir section 5). |
| `ZONE_*`, `scene_suivante`, `entree` | Les plans au sol deviennent des `Area3D` ; une sortie reçoit `ExitZone`. |
| `OBJ_` / `SET_` / `LUM_` | Objet interactif / décor / lumière. |

Repères : une position Godot vaut (x, z, −y) de Blender.

Le personnage, les hôtes et les objets viennent de `blender/build_*.py` et `assets/models/*.glb`.

## 7. Fichiers importants à connaître

| Fichier | Pourquoi |
|---|---|
| `CLAUDE.md`, `docs/maison_tutoriel.md`, `A_FAIRE.md` | Règles, conception de la maison, avancement. |
| `scripts/player/shadow_controller.gd` | Tout le personnage. |
| `scripts/player/light_sensor.gd` | La mesure de la lumière, donc tout l'équilibrage. |
| `scripts/player/chemin_ombre.gd` | « S'étirer ». |
| `scripts/player/spirit_animator.gd` | L'animation de la forme humaine. |
| `scripts/pieces/piece.gd`, `scripts/levels/test_level.gd`, `scripts/levels/niveau_piece.gd` | Le cadre des pièces. |
| `scripts/monde/monde.gd` | La progression et l'état sauvegardé. |
| `scripts/import/piece_post_import.gd` | Le contrat entre Blender et Godot. |
| `tools/blender/couloir.py` | La bibliothèque des builders. |
| `tools/blender/export_piece.py` | L'export des pièces. |
| `scenes/player/shadow.tscn` | La composition du personnage. |

## 8. Dépendances et risques de régression
1. **Les réglages de lumière sont liés à l'équilibrage.** Toucher à `LightSensor`, aux seuils, à `lumiere_reference`, à l'échelle ou à l'énergie d'une lumière Blender change ce qui est mortel ou sûr dans toutes les pièces. Les tests mesurent des valeurs précises : bande qui brûle, couloir d'ombre, noir total.
2. **Le contrat de post-import.** Renommer un objet Blender casse le code qui le cherche par son nom, par exemple `find_child("LUM_Ampoule_Cave")`. Les tests attrapent une partie de ces cassures, pas toutes.
3. **`ShadowController` est gros et central** (1 524 lignes). Formes, mur, étirement, possession, saut et effets partagent des drapeaux : `etiree`, `sur_mur`, `held`, `possessed`, `under_cover`, `is_in_action`. Changer l'ordre dans `_physics_process` peut ouvrir des combinaisons interdites.
4. **L'échelle.** Beaucoup de constantes sont données pour une échelle de 1 et multipliées par `echelle`. Une valeur codée en dur sans ce facteur casse à l'échelle 0,2.
5. **Physique ou rayons ?** « S'étirer » pose directement la position et teste avec des rayons à hauteur de marche, alors que la marche normale passe par `move_and_slide`. Une géométrie peut donc être franchissable pour l'un et pas pour l'autre.
6. **La réimportation modifie beaucoup de `.import` existants.** Environ 115 fichiers apparaissent modifiés dans `git status`. La règle du projet est de ne pas les commiter, avec ceux des sons et `scenes/levels/chambre.tscn` (réglage local).
7. **Les liens entre pièces.** Les noms d'entrée (`Entree_Cave`, `Entree_Cuisine`…) doivent exister des deux côtés, et la pièce doit figurer dans `Monde.PIECES`.

## 9. Problèmes techniques repérés
- **Le README est en retard.** Il annonce `test_room.tscn` comme scène principale, alors que c'est `chambre.tscn`. Il dit aussi que la transformation exige « AUCUNE source allumée », alors qu'elle dépend aujourd'hui de l'intensité mesurée (`is_room_dark()` n'est plus qu'indicatif).
- **Un commentaire contredit le code des hôtes.** `possessable_host.gd` dit que les hôtes « ne bloquent pas la lumière du capteur ». Or ils sont sur la couche 7 (`1 << 6`), que `LightSensor.occluder_mask` inclut : ils bloquent donc la lumière.
- **Une référence morte.** Le docstring de `coque.py` parle de `maison.tscn`, qui n'existe plus depuis le passage aux pièces séparées.
- **Du texte à l'écran.** Le HUD affiche des invites, les raisons d'un refus de transformation, des bannières de titre et « Encre : dans … ». C'est à confronter à la règle « aucun texte dans le jeu » de la conception.
- **Les scènes de test anciennes sont toujours chargeables** (touches 1 à 6 de `test_level.gd`). Le script de base des vraies pièces s'appelle encore `test_level.gd`.
- **Les repères ne concordent pas d'une pièce à l'autre.** Par exemple, la porte de la cave est sur le mur droit de la cuisine, mais l'escalier de la cave est sur son mur gauche. C'est sans effet en jeu, puisque les pièces sont séparées, mais à surveiller si on les assemble un jour.
- **Deux scripts très longs** (`shadow_controller.gd`, `prologue_eclair.gd`) : chaque modification y est plus coûteuse.

## 10. Recommandations pour travailler proprement
- **Lire `CLAUDE.md` et la section de la pièce dans `docs/maison_tutoriel.md`** avant de toucher à une pièce, et ne travailler que sur une pièce à la fois.
- **Ne jamais modifier un `.glb` à la main.** Corriger le builder Python, puis relancer la chaîne en trois appels séparés : builder, export, import.
- **Régler la lumière avec des mesures**, pas seulement à l'œil : `LightSensor.measure_at`, `CheminOmbre.tient`, des cartes au sol. Puis ajouter le cas au test de la pièce.
- **Lancer les 14 suites** (`godot --headless --path . -s res://tests/test_<nom>.gd`) avant de considérer un changement fini ; chacune doit finir sur `RESULT: OK`.
- **Dans `ShadowController`, ajouter plutôt qu'insérer** : de petites fonctions, appelées à un seul endroit de `_physics_process`, chacune avec son test (comme `test_mur`, `test_etirer`).
- **Commiter seulement ce qu'on a voulu changer** : pas les `.import` réimportés, ni ceux des sons, ni `chambre.tscn`.
- **Assets** : seulement du CC0 ou du CC-BY, chacun noté dans `CREDITS.md` au moment de l'ajout.
- **Corriger au fil de l'eau** les commentaires et documents en retard listés en section 9 ; pas besoin d'un grand chantier.
