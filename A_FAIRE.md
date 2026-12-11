# Où on en est, ce qui reste à faire

Mis à jour le 11 décembre 2026, branche `feat-monde`.

## Où on en est

**On repart vers des pièces séparées** (voir `docs/maison_tutoriel.md`) : la scène principale est de nouveau la chambre (`scenes/levels/chambre.tscn`). Passer sous une porte charge la pièce suivante (`ExitZone` → `Monde.passer`), avec un fondu au noir à la sortie et à l'arrivée ; on n'y voit donc jamais une pièce à travers une autre.

L'ancienne maison d'un seul bloc, en L (`scenes/levels/maison.tscn`), reste accessible par la touche 4. Elle hérite de la chambre ; les autres pièces y sont des `Piece` (`scenes/pieces/`) posées à leur vraie place. Ce qui suit la décrit.

| Pièce | Où | Ce qu'on y fait |
|---|---|---|
| Chambre | étage, x 0–5 | inchangée, sauf le mur droit, de nouveau visible (seuls le mur avant et le plafond, côté caméra, restent des murs « fantômes » qui ne font que de l'ombre) ; sa fenêtre donne sur le jardin latéral |
| Couloir + escalier | aile arrière, x 2,22–3,5 | éteindre la veilleuse à la multiprise, ce qui libère la goutte du mur ; passer la barrière par le mur droit ; descendre l'escalier jusqu'au hall |
| Cuisine | rez-de-chaussée de l'aile | entrer dans le coin abrité par la porte du frigo ; refermer le frigo (forme humaine, pousser) ; monter sur le plan de travail par la façade des meubles ; éteindre la hotte et récupérer le morceau « s'étirer » ; glisser sous la porte du jardin |
| Jardin | derrière la maison (pièce tournée de 90°) | suivre la traînée lumineuse d'abri en abri sous les éclairs ; la pluie et les éclairs faiblissent vers la lisière ; sortir sous le portillon vers la forêt |

**La coque** (`tools/blender/coque.py`) apporte :
- les façades et les toits ;
- la salle à manger, d'où filme la caméra de la cuisine ;
- le mur de la chambre des parents ;
- le jardin latéral (pelouse, haie, lilas).

Les caméras de l'escalier et de la cuisine voient à travers le mur extérieur grâce à l'extra Blender `coupe` : le mur passe sur une couche visuelle que la caméra exclut, mais il garde son ombre et sa collision.

**Socle technique (fait) :**
- **L'état de la maison** se garde d'une pièce à l'autre : `Monde.noter("piece/chose", valeur)` et `Monde.lire("piece/chose", défaut)`, sauvegardés avec le reste dans `user://monde.cfg` (fusible, lampes, portes…).
- **Fondu d'arrivée** dans chaque pièce (`test_level.duree_arrivee`, 0,8 s).
- **« S'étirer »** (touche C, bouton RB ; pouvoir `etirer` du Monde, `ShadowController.peut_etirer`) :
  - au bord de l'ombre portée de la lumière qui domine (la plus forte là où est la flaque, obstacles ignorés), la flaque s'y fond et glisse jusqu'au point de l'ombre le plus loin de la lumière ;
  - l'exploration (`scripts/player/chemin_ombre.gd`) avance toujours en s'éloignant de la lumière, droit ou en diagonale : les ombres qui se touchent s'enchaînent ;
  - étirée, la flaque n'est plus qu'un trait : la lumière est mesurée en ligne, dans le sens de l'ombre (`LightSensor.ligne`), donc une ombre fine la protège ;
  - si l'ombre bouge pendant le glissement et que le pas suivant est éclairé, elle s'arrête là (le dernier point sûr) ;
  - touche maintenue : elle se laisse porter par une ombre qui bouge ; relâchée, elle reste étirée là où elle est ;
  - bouger, sauter, se transformer ou agir lui rend sa forme de flaque ;
  - l'exploration d'une grande ombre est étalée sur plusieurs images (6 ms par image au plus).

**Mécaniques en place :**
- mur façon Splatoon : en flaque, dans le noir, pousser contre un mur suffit pour y monter (mis de côté pour la maison) ;
- s'étirer (voir ci-dessus) ;
- chaque lancement repart à neuf ;
- pas de possession pour l'instant.

**Animations d'action :**
- « pousser » (porte du frigo) ;
- « appuyer » sur un interrupteur : debout, l'esprit tend le bras ; en flaque, elle tend un pseudopode. La lumière bascule au contact.

**Tests :** les 14 suites de `tests/` passent (`test_etirer` est la nouvelle).

## Ce qui reste à faire

### Suite du socle
- [ ] L'ombre qui se penche vers la suite (l'aide au joueur, voir `docs/maison_tutoriel.md`), et vers une ombre portée qu'on peut suivre.
- [ ] Un son et une petite onde quand la flaque se fond dans l'ombre et quand elle se reforme (signal `etirement`).
- [ ] Essayer « s'étirer » à la main dans une vraie pièce : vitesse du glissement (`vitesse_etirement`), portée du contact.

### Pièce par pièce : énigmes, animations, embellissement
Le principe validé : des énigmes **un peu plus dures à chaque pièce**, des **animations pour chaque action clé**, et **plus joli**, avec des captures à chaque étape.

**Couloir (en cours) :**
- [x] Animation « appuyer » (interrupteur, debout et en flaque).
- [ ] Animation pour glisser sous une porte : la flaque s'aplatit et s'étire, avec un son.
- [ ] Animation pour se plaquer au mur : une petite onde quand la flaque monte.
- [ ] Absorption d'un morceau : la flaque qui pulse ou grandit, un son, un court arrêt sur image.
- [ ] Énigme un cran au-dessus de la chambre, par exemple la lune du hall en bandes à franchir au rythme des nuages, ou la goutte qui fuit plus loin.
- [ ] Embellir : papier peint, cadres, lumière sous la porte des parents, poussière dans la lune, tapis.

**Escalier / hall :**
- [ ] Descendre au mur dans l'ombre de la rampe (bandes de lune).
- [ ] Embellir le hall : portemanteau, bottes, paillasson.

**Cuisine :**
- [ ] Rythme des éclairs par la porte vitrée devant la sortie.
- [ ] Embellir : vaisselle, horloge du four, reflets.

**Jardin :**
- [ ] Combiner tout ce qui a été appris (abris, rythme des éclairs, mur, s'étirer).
- [ ] Embellir la pelouse : herbe, flaques d'eau, gouttes sur les objets.

### Maison
- [ ] L'extérieur du bloc de la chambre : façade avant et façade droite. La caméra de la chambre est de ce côté, on les a donc laissées ouvertes.
- [ ] Voir à l'œil que la tache de lune entre toujours dans la chambre (les tests de lumière passent).
- [ ] La caméra de l'escalier montre beaucoup de pelouse en bas de l'écran : la recadrer.

### Plus tard
- [ ] Remettre la possession (le chat) quand le moment sera venu.
- [ ] Écrire `docs/raccord_foret.md` pour Émilie :
  - l'échelle ;
  - les capacités à l'arrivée : mur et étirement ;
  - les conventions de noms ;
  - `ZONE_Entree_Jardin` ;
  - la forêt sous l'œil calme de la tempête, sans pluie.
- [ ] Le menu « Continuer » (la sauvegarde existe déjà : `Monde.reprendre()`).

## Mémo technique
- **Plan complet :** `C:\Users\cleme\.claude\plans\wise-stirring-kite.md`, section 6 pour la maison en L.
- **Fichiers Blender** : dans `blender/` du dépôt (`Shadow_Chambre.blend`, la source des matériaux, et les `.blend` des pièces), textures dans `blender/textures/` en chemins relatifs. L'ancien dossier `ubojeu/blender/` (avec les sauvegardes `Shadow_Chambre_avant_*`) n'est plus utilisé par les scripts.
- **Builders Blender** (`tools/blender/<piece>.py`) : lancer le builder, puis `export_piece.py` dans un appel séparé. Ensuite :

  ```
  godot --headless --path . --import
  ```

  Pour un nouveau glb, régler `import_script/path` sur `res://scripts/import/piece_post_import.gd` dans son `.import`.
- **Repères :** Godot = (x, z, -y) de Blender. Le jardin est construit dans son propre repère, puis tourné dans la maison (`Transform3D(0,0,1, 0,1,0, -1,0,0, 10.3,0,3.7)`). Ses positions de script sont locales.
- **Tests :**

  ```
  godot --headless --path . -s res://tests/test_<nom>.gd
  ```

- **Ne jamais commiter** :
  - `scenes/levels/chambre.tscn` (réglage local) ;
  - les `.import` des sons ;
  - les `.import` existants modifiés par la réimportation.
