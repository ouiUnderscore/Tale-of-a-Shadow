# Audit de la démo de Tale of a Shadow

Ce rapport réunit deux audits faits le 22/12/2026 :
- celui de Claude Code, à partir de la vidéo, des scripts, des scènes et des builders Blender ;
- celui de ChatGPT, à partir de la vidéo seule.

Chaque problème dit d'où il vient (**[C]** Claude, **[G]** ChatGPT, **[C+G]** les deux). Les points incertains sont marqués **non confirmé**.

## Sources
- **Vidéo :** `docs/video/2026-12-22_demo_complete.mp4` (6 min 42, 1152×648, avec le son), aussi en ligne sur YouTube.
  - La partie est jouée par un pilote automatique qui connaît la solution. La vidéo ne montre donc ni l'hésitation, ni ce qu'un joueur trouverait seul.
- **Son :** les niveaux sont mesurés par séquence, et le code dit ce qui joue. Personne n'a écouté pour cet audit.
- **Projet :** lecture de `docs/maison_tutoriel.md`, de `A_FAIRE.md`, des scripts et des builders. Rien n'a été modifié pendant l'audit.

## L'essentiel : quatre problèmes de progression avant tout le reste
Les défauts visuels (fenêtres, vélo, surexposition, jardin…) restent dans ce rapport et devront être corrigés. Mais ils se voient tout de suite à l'image, et ils ne doivent pas cacher ce qui empêche vraiment de jouer. Un joueur peut finir une démo moche ; il ne peut pas finir une démo où il est bloqué.

**Ces quatre problèmes passent avant toute correction visuelle :**

| # | Problème | Ce qui arrive au joueur |
|---|---|---|
| 1 | **« S'étirer » n'est pas enseigné** (pas d'absorption, pas de touche C, premier usage contourné à pied) | Il reste bloqué à la cuisine sans savoir qu'il a un nouveau pouvoir |
| 2 | **Rien ne pousse à remonter à la salle de bain** (pas de glouglou, tuyau invisible, pas d'ambiance dans le hall) | Il erre dans le hall après la fausse piste du salon |
| 3 | **Le fusible se résout par accident**, sur un tableau illisible | Il gagne sans comprendre la règle, ou il ne sait pas quoi lire |
| 4 | **Godot plante** (signal 11, intermittent) | La partie s'arrête net, parfois en pleine démonstration |

Le détail de chacun est en partie 1.2.

## Repères dans la vidéo

| Temps | Séquence |
|---|---|
| 0:00–0:20 | Prologue (l'œil, l'enfant qui dort, l'ombre au pied du lit) |
| 0:20–1:04 | Chambre (le bureau, la pile de livres, la lampe qui tombe) |
| 1:04–1:14 | Cinématique du palier |
| 1:14–1:44 | Hall, premier passage |
| 1:44–1:52 | Salon, fausse piste |
| 1:52–2:24 | Hall, deuxième passage (l'escalier) |
| 2:24–2:48 | Salle de bain |
| 2:48–3:02 | Canalisations |
| 3:02–3:38 | Cuisine (le robinet vers 3:05) |
| 3:38–4:30 | Cave (le fusible vers 4:00) |
| 4:30–4:42 | Cuisine éteinte |
| 4:42–5:12 | Salon (télécommande vers 5:00, neige vers 5:08) |
| 5:12–5:48 | Hall, troisième passage (la lampe de secours) |
| 5:48–6:08 | Jardin |
| 6:08–6:26 | Fin de la démo |
| 6:26 | Retour au prologue |

## Les deux audits, comparés

**D'accord sur :**
- les fenêtres qui font « image collée » ;
- le vélo de la cave ;
- la surexposition ;
- le personnage trop petit dans le hall ;
- les pièces qui flottent sur du noir ;
- le jardin trop pauvre ;
- la fin qui repart sur le prologue ;
- ce qu'il faut garder.

**Seul ChatGPT l'a vu, et c'est confirmé :**
- le titre affiché à 0:31 ;
- la répétition du carrelage et des briques ;
- les bandes de lumière de la cave trop nettes.

**Rectifié :**
- La salle de bain n'est pas surexposée. Seules la bande du miroir et la fenêtre sont blanches, et la pièce reste lisible (images à 2:25 et 2:28).
- Il n'y a pas de chauffe-eau dans la cave : l'objet vu vers 4:07 est le tableau électrique.

**Questions laissées ouvertes par ChatGPT, tranchées par le code :**

| Question | Réponse |
|---|---|
| La télé sert-elle ? | Oui : la neige est obligatoire. Mais la chaîne météo n'est jamais vue. |
| Chaque fusible a-t-il un effet ? | Le premier appui donne déjà la solution. Le choix qui apprend la règle n'arrive jamais. |
| Le salon bloqué est-il compris ? | C'est une fausse piste voulue. Le vrai trou est la remontée vers la salle de bain. |
| Les objets de la cuisine servent-ils ? | Oui, tous. Mais « s'étirer » n'est jamais enseigné. |
| Les canalisations : peut-on se tromper ? | Oui, il y a plusieurs sorties. Le filet de lumière chaude et le ronron du frigo désignent la bonne. |

**Seul Claude l'a vu (invisible à l'image) :**
- le plantage de Godot ;
- l'éclair qui remet l'ombre à plat ;
- le ventilateur décoratif ;
- la musique de la chambre jouée partout ;
- le glouglou qui manque ;
- le tabouret qui pourrait bloquer la partie.

---

# 1. Gameplay

## 1.1 Le parcours

| Étape | Ce qui y mène | Verdict |
|---|---|---|
| Chambre → palier | La seule porte, avec un jour dessous | Clair |
| Palier → hall | La cinématique cadre la porte d'entrée | Clair |
| Hall → salon | La seule porte ouverte, un fil de lumière | Clair (fausse piste voulue) |
| Salon → hall → salle de bain | Prévu : le glouglou et l'ombre qui se penche. **Aucun des deux n'existe** | **Faible** |
| Salle de bain → canalisations | La bonde, seul trou | Clair |
| Canalisations → cuisine | Le filet chaud, le ronron du frigo | Clair |
| Cuisine → cave | Le câble du perron en haut des murs | Clair |
| Cave : le fusible | Les pictogrammes | Résolu en un appui |
| Cave → cuisine → salon | La cuisine éteinte rend l'arche praticable | Clair |
| Salon → hall | L'ombre du canapé avec la neige | Clair |
| Hall : la lampe de secours | Elle barre la sortie | La cause ne se voit pas |
| Hall → jardin → fin | La sortie | Clair |

**Aucune action ne se débloque sans raison :**
- tous les retours (hall trois fois, cuisine et salon deux fois) sont motivés ;
- le seul vrai trou est la remontée vers la salle de bain.

## 1.2 Problèmes

### Problème : « s'étirer » n'est jamais enseigné [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine, la goutte et ce qui suit.
- **Timestamp :** 3:15–3:38.
- **Constat :**
  - Pas d'animation d'absorption.
  - La touche C n'est jamais à l'écran (seulement dans le menu pause, `controls_config.gd:26`).
  - L'ombre qui se penche vers une ombre portée n'est pas faite.
- **Pourquoi c'est un problème :** c'est le seul pouvoir gagné de la démo, et il sert ensuite au salon et au jardin. Sans lui, le joueur reste bloqué à la cuisine.
- **Gravité :** critique.
- **Correction proposée :** une courte absorption, puis la touche C affichée au bord d'une ombre portée, la première fois seulement.
- **Fichiers concernés :** `scripts/pieces/cuisine.gd`, `scripts/ombre/morceau.gd`, `scripts/ui/hud.gd`.
- **Risque de correction :** faible.

### Problème : le premier étirement sans risque se contourne à pied [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine, entre le pied du plan et le dessous de la table.
- **Timestamp :** vers 3:22.
- **Constat :** le pilote est allé sous la table à pied, avec au plus 0,05 de lumière. C'est la chaise ajoutée le 22/12 qui crée ce passage à l'ombre.
- **Pourquoi c'est un problème :** le premier étirement obligatoire devient le tabouret. Il demande d'un coup la forme humaine, la saisie, la poussée, l'étirement et l'enchaînement.
- **Gravité :** haute.
- **Correction proposée :** éclairer le sol entre la chaise et la table, en déplaçant la chaise ou en orientant la suspension.
- **Fichiers concernés :** `tools/blender/cuisine.py` (`CHAISE_PLAN`), `tests/test_cuisine.gd`.
- **Risque de correction :** moyen.

### Problème : rien ne pousse à remonter à la salle de bain [C]
- **Catégorie :** Gameplay et son.
- **Localisation :** hall.
- **Timestamp :** 1:52–2:24.
- **Constat :**
  - Pas de glouglou (aucun fichier).
  - Le tuyau apparent est invisible dans le noir.
  - Pas d'ambiance dans le hall (`Son.ambiance(&"")`).
  - L'ombre qui se penche n'est pas faite.
- **Pourquoi c'est un problème :** c'est le seul endroit où le joueur ne sait pas pourquoi il va quelque part, et il risque d'errer dans la plus grande pièce de la maison.
- **Gravité :** haute.
- **Correction proposée :** un glouglou spatialisé, choisi à l'écoute, et un reflet de lune sur le tuyau.
- **Fichiers concernés :** `scripts/pieces/hall.gd`, `tools/blender/hall.py`.
- **Risque de correction :** faible.

### Problème : le fusible se résout par accident [C, question de G]
- **Catégorie :** Gameplay.
- **Localisation :** cave.
- **Timestamp :** vers 4:00.
- **Constat :** le cycle va cuisine → salon → cave (`cave.gd:106`). Le premier appui donne le salon, la solution. On ne rencontre jamais l'erreur sans danger (« cave »).
- **Pourquoi c'est un problème :** l'idée « choisir, c'est renoncer » n'est pas vécue.
- **Gravité :** haute.
- **Correction proposée :** l'ordre cuisine → cave → salon.
- **Fichiers concernés :** `scripts/pieces/cave.gd`, `tests/test_cave.gd`, `tests/test_demo.gd`.
- **Risque de correction :** faible.

### Problème : le tableau électrique est illisible [C+G]
- **Catégorie :** Gameplay et graphisme.
- **Localisation :** cave.
- **Timestamp :** 3:56–4:04.
- **Constat :** de loin, pictogrammes et voyants ne font que quelques pixels. ChatGPT le dit aussi : le joueur doit comprendre ce qu'il change et quelle pièce est concernée.
- **Pourquoi c'est un problème :** toute l'énigme repose sur cette lecture.
- **Gravité :** haute.
- **Correction proposée :** une caméra rapprochée en haut du marchepied, comme dans l'alcôve de la salle de bain.
- **Fichiers concernés :** `scenes/levels/cave.tscn`.
- **Risque de correction :** faible.

### Problème : l'éclair de la cuisine remet l'ombre humaine à plat [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine, la poussée du tabouret.
- **Timestamp :** vers 3:30. L'incident n'est pas dans la vidéo : le pilote attend la fin de l'éclair.
- **Constat :** toutes les 7 s, l'éclair dépasse un instant le seuil de brûlure. L'ombre debout redevient flaque (`shadow_controller.gd:375`) et lâche le tabouret.
- **Pourquoi c'est un problème :** la cause est invisible, et la sanction tombe pendant l'action la plus délicate.
- **Gravité :** haute.
- **Correction proposée :** l'éclair de la vitre ne compte plus pour le capteur (c'est un indice visuel), ou il ne défait plus la forme humaine.
- **Fichiers concernés :** `scripts/pieces/cuisine.gd`.
- **Risque de correction :** faible.

### Problème : la règle de l'éclair change d'une pièce à l'autre [C]
- **Catégorie :** Gameplay et cohérence.
- **Localisation :** cuisine, jardin.
- **Timestamp :** cuisine ; jardin 5:48–6:08.
- **Constat :**
  - À la cuisine, l'éclair est inoffensif mais défait la forme humaine.
  - Au jardin, il tue.
  - Ailleurs, ce n'est qu'une image dans la vitre.
- **Pourquoi c'est un problème :** le joueur apprend une règle fausse. Cela contredit aussi la règle « même lumière, mêmes dégâts ».
- **Gravité :** moyenne.
- **Correction proposée :** à l'intérieur, une image sans lumière réelle ; dehors, un danger.
- **Fichiers concernés :** `scripts/pieces/cuisine.gd`, `scripts/pieces/jardin.gd`.
- **Risque de correction :** faible.

### Problème : la chaîne météo n'est jamais vue [C, question de G]
- **Catégorie :** Gameplay et narration.
- **Localisation :** salon.
- **Timestamp :** 5:00–5:08.
- **Constat :** l'ordre est film → dessin animé → neige → météo (`salon.gd:37`). On s'arrête à la neige, avant la seule chaîne qui montre l'œil.
- **Pourquoi c'est un problème :** le seul rappel du but en cours de route est perdu.
- **Gravité :** moyenne.
- **Correction proposée :** film → météo → dessin animé → neige.
- **Fichiers concernés :** `scripts/pieces/salon.gd`, `tests/test_salon.gd`.
- **Risque de correction :** faible.

### Problème : le ventilateur est décoratif [C]
- **Catégorie :** Gameplay.
- **Localisation :** salon.
- **Timestamp :** 4:44–5:12.
- **Constat :** « se laisser porter par une pale » a disparu avec le plan refait le 16/12. La capacité « maintenir C » est codée, mais rien dans la démo ne s'en sert.
- **Pourquoi c'est un problème :** c'est l'élément le plus spectaculaire du salon, et il ne sert à rien.
- **Gravité :** moyenne.
- **Correction proposée :** un court passage obligatoire porté par une pale (à valider : cela change le plan).
- **Fichiers concernés :** `tools/blender/salon.py`, `scripts/pieces/salon.gd`.
- **Risque de correction :** élevé.

### Problème : saisir et pousser (A) arrive sans apprentissage [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine, le tabouret.
- **Timestamp :** vers 3:32.
- **Constat :** A sert pour la première fois au tabouret. Dans la chambre, les livres se poussent avec E.
- **Pourquoi c'est un problème :** on apprend A en même temps que tout le reste de l'énigme.
- **Gravité :** moyenne.
- **Correction proposée :** un objet à pousser sans enjeu dans la chambre (un cube ou le coffre).
- **Fichiers concernés :** `scripts/levels/chambre.gd`, `scenes/levels/chambre.tscn` (réglage local).
- **Risque de correction :** moyen.

### Problème : la bonne place du tabouret ne se devine pas [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine.
- **Timestamp :** 3:30–3:34.
- **Constat :** rien ne signale que son ombre rejoint celle du buffet. On ne le sait qu'en essayant de s'étirer. **Non confirmé** avec un vrai joueur.
- **Pourquoi c'est un problème :** des allers-retours entre debout et à plat, aggravés par l'éclair.
- **Gravité :** moyenne.
- **Correction proposée :** un léger son quand les deux ombres se touchent.
- **Fichiers concernés :** `scripts/pieces/cuisine.gd`.
- **Risque de correction :** faible.

### Problème : une mort renvoie au début de la cuisine [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine.
- **Timestamp :** —
- **Constat :** il faut refaire le plan, la chaise et la descente (environ 30 s) à chaque essai raté. `ShadowController.noter_depart()` existe pour déplacer le point de retour.
- **Pourquoi c'est un problème :** la répétition sanctionne l'expérimentation.
- **Gravité :** moyenne.
- **Correction proposée :** un point de reprise sous la table une fois la goutte prise.
- **Fichiers concernés :** `scripts/pieces/cuisine.gd`.
- **Risque de correction :** faible.

### Problème : peut-on se bloquer avec le tabouret ? [C]
- **Catégorie :** Gameplay.
- **Localisation :** cuisine.
- **Timestamp :** —
- **Constat :** **non vérifié.** La mort ne recharge pas la pièce : le tabouret reste où on l'a laissé. S'il est poussé hors de l'ombre ou contre un mur, peut-on encore le saisir ? Remet-on la pièce à zéro avec R ?
- **Pourquoi c'est un problème :** si c'est le cas, la partie est bloquée.
- **Gravité :** à déterminer (critique si confirmé).
- **Correction proposée :** remettre le tabouret en place à la mort ou avec R.
- **Fichiers concernés :** `scripts/levels/test_level.gd`, `scripts/pieces/cuisine.gd`.
- **Risque de correction :** faible.

### Problème : la lampe de secours s'allume sans cause visible [C+G]
- **Catégorie :** Gameplay et narration.
- **Localisation :** hall, troisième passage.
- **Timestamp :** 5:12–5:32.
- **Constat :** le lien entre la coupure et la lampe n'est jamais montré. ChatGPT le dit aussi : le changement doit se voir pour que le joueur comprenne que ses actions ont eu un effet.
- **Pourquoi c'est un problème :** l'obstacle paraît tombé du ciel.
- **Gravité :** moyenne.
- **Correction proposée :** au moment du fusible, un court plan de coupe sur la lampe qui s'allume.
- **Fichiers concernés :** `scripts/pieces/cave.gd`.
- **Risque de correction :** faible.

### Problème : le jardin ne combine presque rien [C+G]
- **Catégorie :** Gameplay.
- **Localisation :** jardin.
- **Timestamp :** 5:48–6:08.
- **Constat :** deux étirements et deux attentes, sans forme humaine ni objet. ChatGPT y voit « une simple zone de promenade ».
- **Pourquoi c'est un problème :** la fin est plus facile que le milieu.
- **Gravité :** moyenne.
- **Correction proposée :** une action de plus, par exemple pousser la brouette debout dans le noir.
- **Fichiers concernés :** `tools/blender/jardin.py`, `scripts/pieces/jardin.gd`.
- **Risque de correction :** moyen.

### Problème : marches et traversées répétitives [C]
- **Catégorie :** Gameplay (rythme).
- **Localisation :** hall, cave.
- **Timestamp :** 1:14–2:24, 4:12–4:30.
- **Constat :** une trentaine de sauts de marche sur la démo. Le hall est traversé trois fois sous le même cadrage.
- **Pourquoi c'est un problème :** ce sont les moments les plus ennuyeux de la vidéo.
- **Gravité :** moyenne.
- **Correction proposée :** une petite montée automatique des marches basses (à rediscuter).
- **Fichiers concernés :** `scripts/player/shadow_controller.gd`.
- **Risque de correction :** élevé.

### Problème : un plantage de Godot [C]
- **Trouvé le 25/12 :** il venait du pilote de la vidéo, pas du jeu (voir `docs/journal.md`).
- **Catégorie :** Technique.
- **Localisation :** sous le canapé du salon, ou en s'étirant juste après le tabouret.
- **Timestamp :** absent de la vidéo.
- **Constat :** signal 11, intermittent, sans symboles. Il a fait échouer une prise d'enregistrement sur trois. Avant, on voit l'avertissement « Interpolated Camera3D triggered from outside physics process », mais le lien est **non confirmé**.
- **Pourquoi c'est un problème :** un plantage en démonstration est rédhibitoire.
- **Gravité :** critique.
- **Correction proposée :** le reproduire avec un Godot compilé avec les symboles de débogage.
- **Fichiers concernés :** inconnus.
- **Risque de correction :** inconnu.

### Problème : du texte à l'écran [C+G]
- **Catégorie :** Gameplay (règle du « zéro texte »).
- **Localisation :** prologue, puis arrivée dans la chambre.
- **Timestamp :** 0:20–0:36, puis 6:28–6:36.
- **Constat :**
  - « Espace : passer » (`prologue_eclair.gd:1150`).
  - Surtout, à 0:31, un titre « **La chambre** — *Il faut retrouver son corps…* » en gros sur l'image (vu par ChatGPT, confirmé).
- **Pourquoi c'est un problème :** cela contredit la règle du projet, et c'est la première chose que voit le joueur.
- **Gravité :** haute.
- **Correction proposée :** retirer le titre et ne garder que la touche pour passer.
- **Fichiers concernés :** `scripts/levels/prologue_eclair.gd`, script du titre de pièce (à localiser).
- **Risque de correction :** faible.

### Problème : la touche F est presque toujours affichée [C]
- **Catégorie :** Interface.
- **Localisation :** toute la maison.
- **Timestamp :** 1:16–6:04.
- **Constat :** le noir total couvre une grande partie des pièces, donc F s'affiche presque en permanence (`hud.gd:130`). Les états « disponible » et « refusé » se distinguent mal.
- **Pourquoi c'est un problème :** un signal permanent ne signale plus rien.
- **Gravité :** faible.
- **Correction proposée :** l'afficher un instant quand la transformation devient possible, avec deux états bien distincts.
- **Fichiers concernés :** `scripts/ui/hud.gd`.
- **Risque de correction :** faible.

### Problème : le menu pause liste « posséder » [C]
- **Catégorie :** Interface.
- **Localisation :** menu pause.
- **Timestamp :** —
- **Constat :** la possession est désactivée, mais encore listée (`controls_config.gd:25`).
- **Gravité :** faible.
- **Correction proposée :** retirer la ligne.
- **Fichiers concernés :** `scripts/ui/controls_config.gd`.
- **Risque de correction :** faible.

## 1.3 Les capacités

| Capacité | Acquise | Découverte | Réutilisée | Verdict |
|---|---|---|---|---|
| Flaque : marcher, sauter | Au départ | Chambre | Partout | Bien |
| Forme humaine (F, noir total) | Au départ | Chambre (la porte refuse) | Salle de bain, cuisine, cave, hall | Bien |
| Passer sous les portes | Au départ | Chambre | Partout | Bien |
| Appuyer (E) | Au départ | Chambre | Hotte, mitigeur, télé, fusible, lampe | Bien |
| Saisir et pousser (A) | Au départ | Au tabouret | Botte (optionnelle) | Trop tard |
| Forme tuyau | Canalisations | Sur place | Non | Bien |
| S'étirer (C) | Cuisine | **Jamais expliquée** | Salon, jardin, hall | Mal enseignée |
| Se laisser porter (maintenir C) | Cuisine | — | **Jamais** | Abandonnée |
| Possession | Désactivée | Menu pause | — | À retirer du menu |

## 1.4 Les objets et mécaniques

| Élément | Rôle | Verdict |
|---|---|---|
| Pile de livres et lampe (chambre) | Ouvrir le chemin | Bien (à garder, selon ChatGPT aussi) |
| Câble du perron | Guider vers le tableau | Invisible dans le hall |
| Tuyau du hall | Guider vers l'étage | Invisible, sans son |
| Miroir, buée, douche | Atténuer une lumière | Bien. ChatGPT demande de vérifier qu'on comprend la cause et l'effet |
| Robinet de la cuisine | Cinématique d'arrivée | Bien |
| Hotte | Révéler la goutte | Bien |
| Goutte qui fuit | Pouvoir, petite poursuite | Une seule fois |
| Chaise (frigo) | Premier étirement | **Contournée** |
| Tabouret | Créer une ombre | Trop chargé |
| Fusible, 3 circuits | Choisir | **Un seul appui** |
| Télé, 4 chaînes | Choisir une intensité | **Seule la neige sert** ; météo jamais vue |
| Ventilateur | — | **Décoratif** |
| Lampe de secours | 3 solutions | Très bien |
| Projecteur, brouette, niche, balançoire | Rythme du jardin | Bien |

---

# 2. Direction artistique

### Problème : l'ombre est un petit anneau blanc [C+G]
- **Catégorie :** Graphisme.
- **Localisation :** hall surtout, puis cave, cuisine, jardin.
- **Timestamp :** 1:16–1:40, 4:12, 5:16, 6:04.
- **Constat :** en flaque, vue de loin, le personnage fait quelques pixels et ressemble à un curseur. ChatGPT met en garde : il ne faut pas pour autant le rendre lumineux.
- **Pourquoi c'est un problème :** on cherche son personnage, et on ne s'y attache pas.
- **Gravité :** haute.
- **Correction proposée :** une caméra plus proche dans les grandes pièces, les yeux visibles, un liseré moins « interface ».
- **Fichiers concernés :** caméras des scènes, visuel de la flaque.
- **Risque de correction :** moyen.

### Problème : le hall est presque noir, vaste et vide [C+G]
- **Catégorie :** Graphisme et lumière.
- **Localisation :** hall.
- **Timestamp :** 1:16–2:20, 5:16–5:40.
- **Constat :** un grand sol sombre et uni, des murs nus, un cadrage lointain. Câble, tuyau et photos ne se lisent pas.
- **Pourquoi c'est un problème :** c'est la pièce où l'on revient trois fois, et elle paraît la plus pauvre.
- **Gravité :** haute.
- **Correction proposée :**
  - une exposition propre à la pièce ;
  - de la lune sur les murs, mais pas sur le sol ;
  - un meuble hors du chemin ;
  - un second cadrage pour l'escalier.
- **Fichiers concernés :** `scenes/levels/hall.tscn`, `tools/blender/hall.py`.
- **Risque de correction :** moyen.

### Problème : l'œil de la tempête, plat et saturé [C]
- **Catégorie :** Graphisme.
- **Localisation :** palier, hall, prologue, fin.
- **Timestamp :** 0:04, 1:10, 6:16.
- **Constat :** une spirale violette saturée, sans profondeur. Dans le hall, c'est l'élément le plus vif de l'écran ; en gros plan à la fin, elle fait clip-art.
- **Pourquoi c'est un problème :** c'est l'image-symbole du jeu, et le dernier plan de la démo.
- **Gravité :** haute.
- **Correction proposée :** désaturer, superposer des couches de nuages qui tournent à des vitesses différentes, ajouter des éclairs internes et un bord flou.
- **Fichiers concernés :** `shaders/tempete_vitre.gdshader`, `scripts/levels/fin_demo.gd`.
- **Risque de correction :** faible.

### Problème : les fenêtres font « image collée » [C+G]
- **Catégorie :** Graphisme.
- **Localisation :** baie du salon, fenêtre du palier, soupirail de la cave.
- **Timestamp :** 1:48, 4:43–5:05.
- **Constat :** des images fixes, sans parallaxe. Seule la cuisine a été refaite (`vue_fenetre.gdshader`). ChatGPT propose plusieurs plans d'arbres plutôt qu'un paysage 3D complet.
- **Pourquoi c'est un problème :** l'immersion casse, et la différence avec la cuisine se voit.
- **Gravité :** haute.
- **Correction proposée :** réutiliser `vue_fenetre.gdshader`, avec plusieurs plans, de la pluie et des gouttes.
- **Fichiers concernés :** `tools/blender/salon.py`, `hall.py`, `cave.py`.
- **Risque de correction :** faible.

### Problème : le vélo de la cave, un dessin en fil de fer [C+G]
- **Catégorie :** Graphisme.
- **Localisation :** cave.
- **Timestamp :** 3:36–4:07.
- **Constat :** des tubes de 1,5 cm et des tores fins en métal bleu clair (`cave.py:452-465`). Vu de loin, c'est un trait au néon.
- **Pourquoi c'est un problème :** il attire l'œil sans rien apporter.
- **Gravité :** moyenne.
- **Correction proposée :** au choix :
  - des tubes épais, des pneus noirs, un métal rouillé ;
  - un modèle CC0 ;
  - ou le placer moins en vue.
- **Fichiers concernés :** `tools/blender/cave.py`, `CREDITS.md` si l'asset est externe.
- **Risque de correction :** faible.

### Problème : surexposition de la cuisine, du salon (neige) et de la lampe du hall [C+G]
- **Catégorie :** Lumière (visuel).
- **Localisation :** cuisine allumée, salon en neige, cinématique du robinet, lampe de secours.
- **Timestamp :** 3:05, 3:08–3:32, 5:08, 5:16–5:40.
- **Constat :**
  - Table, plan de travail et murs sont saturés de blanc.
  - Le frigo fait une tache blanche.
  - Le fond de la cinématique est tout blanc.
  - Le faisceau de la lampe de secours est brûlé.
  - La salle de bain, citée par ChatGPT, est en fait lisible.
- **Pourquoi c'est un problème :** on ne voit plus la matière, et le danger paraît une erreur de réglage.
- **Gravité :** haute.
- **Correction proposée :** baisser l'exposition par pièce, sans toucher à l'énergie des lumières. Le capteur de lumière semble calculé indépendamment du rendu (0,047 avec et sans rendu) : **à confirmer avant de toucher.**
- **Fichiers concernés :** Environment de `cuisine.tscn`, `salon.tscn`, `hall.tscn`.
- **Risque de correction :** faible à moyen.

### Problème : des zones trop sombres pour être lues [C]
- **Catégorie :** Lumière (visuel).
- **Localisation :** canalisations, cave après le fusible.
- **Timestamp :** 3:02, 4:12–4:28.
- **Constat :** on devine à peine la pièce.
- **Pourquoi c'est un problème :** le noir est voulu pour le jeu, mais l'écran doit rester lisible.
- **Gravité :** moyenne.
- **Correction proposée :** un éclairage de lecture hors du groupe `shadow_light`, qui n'éclaire pas le sol, ou un réglage d'exposition.
- **Fichiers concernés :** scènes concernées.
- **Risque de correction :** faible.

### Problème : pièces sur fond noir et triangles de murs coupés [C+G]
- **Catégorie :** Graphisme.
- **Localisation :** cuisine (bord droit), salon, hall.
- **Timestamp :** 1:16, 1:42, 3:08, 3:20, 4:43.
- **Constat :** de grands polygones noirs traversent l'image, et les pièces flottent dans le vide.
- **Pourquoi c'est un problème :** on dirait un bug d'affichage.
- **Gravité :** moyenne.
- **Correction proposée :** recadrer, ou donner une tranche propre aux murs coupés.
- **Fichiers concernés :** caméras et builders.
- **Risque de correction :** faible.

### Problème : textures répétitives [G, complété par C]
- **Catégorie :** Graphisme.
- **Localisation :** sols de la cuisine et de la salle de bain, briques de la cave.
- **Timestamp :** 2:25, 3:08, 3:40.
- **Constat :**
  - Le motif du carrelage se répète très visiblement (confirmé à 2:25).
  - La cuisine et la salle de bain ont le même sol `carreaux_ciment` (`salle_de_bain.py:112`, `cuisine.py:91`).
  - Les briques de la cave sont uniformes : pas de salissure, d'humidité ni de plinthe.
- **Pourquoi c'est un problème :** cela fait « asset réutilisé ».
- **Gravité :** moyenne.
- **Correction proposée :**
  - un autre sol pour la salle de bain ;
  - une variation par mélange de textures ou par décalcomanies ;
  - de la saleté et de l'humidité en bas des murs de la cave.
- **Fichiers concernés :** `tools/blender/salle_de_bain.py`, `cuisine.py`, `cave.py`.
- **Risque de correction :** faible.

### Problème : bords de lumière « projecteur de scène » dans la cave [G]
- **Catégorie :** Lumière (visuel).
- **Localisation :** cave, bandes du soupirail.
- **Timestamp :** 3:38–4:10.
- **Constat :** le passage entre lumière et ombre est très net.
- **Pourquoi c'est un problème :** la lumière paraît artificielle.
- **Gravité :** faible.
- **Correction proposée :** une pénombre plus douce (taille de la source ou flou d'ombre), en gardant la difficulté. À contrôler avec `test_cave` : le bord compte pour le jeu.
- **Fichiers concernés :** `scenes/levels/cave.tscn`.
- **Risque de correction :** moyen.

### Problème : des meubles-boîtes sans matière [C]
- **Catégorie :** Graphisme.
- **Localisation :** salon (placards, fauteuil, télé), cuisine (buffet, chaises).
- **Timestamp :** 4:44–5:08, 3:08–3:32.
- **Constat :** des dalles et des cubes unis, sans poignées, chanfreins ni texture.
- **Pourquoi c'est un problème :** à côté de la chambre, cela paraît provisoire.
- **Gravité :** moyenne.
- **Correction proposée :** chanfreins, poignées, plinthes, textures. Les silhouettes ne changent pas, pour garder les mêmes ombres.
- **Fichiers concernés :** `tools/blender/salon.py`, `cuisine.py`.
- **Risque de correction :** faible à moyen.

### Problème : le salon manque de relief [C+G]
- **Catégorie :** Graphisme.
- **Localisation :** salon.
- **Timestamp :** 4:44–5:04.
- **Constat :** des murs beiges unis, peu d'ombres de contact, un ventilateur qui flotte. ChatGPT trouve aussi la lumière sur le tapis trop forte.
- **Gravité :** moyenne.
- **Correction proposée :** occlusion ambiante (SSAO), une texture de mur, des cadres, un pied pour le ventilateur.
- **Fichiers concernés :** `scenes/levels/salon.tscn`, `tools/blender/salon.py`.
- **Risque de correction :** faible.

### Problème : le jardin et la fin [C+G]
- **Catégorie :** Graphisme et narration.
- **Localisation :** jardin, fin.
- **Timestamp :** 5:56–6:26.
- **Constat :**
  - Un brouillard laiteux quand le projecteur s'allume.
  - Une pluie en traits droits et uniformes.
  - Une haie en sphères et des arbres en boules.
  - Une pelouse en aplat.
  - Un plan final sombre sur l'œil plat, puis un retour au prologue sans transition (6:26).
  - ChatGPT ne sait pas dire si la boucle est voulue : un spectateur ne le saura pas non plus.
- **Pourquoi c'est un problème :** c'est le souvenir que garde le spectateur.
- **Gravité :** haute.
- **Correction proposée :**
  - moins de brouillard dans le faisceau ;
  - une pluie fine, variée et inclinée ;
  - des arbres CC0 ;
  - de l'herbe en touffes ;
  - un vrai point d'orgue : l'œil retravaillé, le tonnerre puis le silence, un noir ou un écran de titre avant la boucle.
- **Fichiers concernés :** `tools/blender/jardin.py`, `scenes/levels/jardin.tscn`, `scripts/levels/fin_demo.gd`.
- **Risque de correction :** moyen.

### Problème : les canalisations ressemblent à un schéma [C+G]
- **Catégorie :** Graphisme.
- **Localisation :** canalisations.
- **Timestamp :** 2:50–3:04.
- **Constat :** des bandes plates sur un fond sombre. ChatGPT y voit une rupture visuelle forte, qui doit paraître voulue.
- **Gravité :** moyenne.
- **Correction proposée :** des tuyaux flous au premier plan, des briques sur les bords de la coupe, des reflets sur l'eau.
- **Fichiers concernés :** `tools/blender/canalisations.py`.
- **Risque de correction :** faible.

### Problème : crénelage des ombres et des contours [C+G]
- **Catégorie :** Rendu.
- **Localisation :** couverture de la chambre, contours dans la cuisine.
- **Timestamp :** 0:28, 0:36, 3:10–3:35.
- **Constat :** des dents de scie sur l'ombre de la frange, et des contours qui scintillent.
- **Gravité :** faible.
- **Correction proposée :** une meilleure résolution et un filtrage plus doux des ombres ; un anticrénelage (TAA ou MSAA).
- **Fichiers concernés :** `project.godot` (rendu), scènes.
- **Risque de correction :** faible.

### Problème : une tache rouge dans la cave [C]
- **Catégorie :** Graphisme.
- **Localisation :** cave, en bas à gauche.
- **Timestamp :** 3:35.
- **Constat :** **non confirmé** : un objet, une lumière ou un artefact de compression.
- **Gravité :** à déterminer.
- **Correction proposée :** vérifier dans la scène.
- **Fichiers concernés :** `scenes/levels/cave.tscn`.
- **Risque de correction :** —

**Animations :**
- **Réussies :**
  - le bras du robinet ;
  - la forme humaine ;
  - la vapeur ;
  - la séparation du prologue, avec ses particules (relevée par ChatGPT).
- **Manquent :**
  - l'absorption ;
  - le passage sous une porte ;
  - l'onde quand la flaque se fond dans une ombre ;
  - le geste de saisie ;
  - la montée des marches.

---

# 3. Ambiance et son

### Problème : la musique de la chambre joue dans toute la maison [C]
- **Catégorie :** Son.
- **Localisation :** toutes les pièces.
- **Timestamp :** 0:20–6:08.
- **Constat :** seuls la chambre et le prologue lancent la musique, et aucune pièce ne l'arrête. Le niveau reste stable, de −25 à −28 dB. **Probable, pas écouté.**
- **Pourquoi c'est un problème :** une berceuse dans la cave aplatit toutes les ambiances.
- **Gravité :** moyenne.
- **Correction proposée :** couper la musique hors de la chambre, ou une musique par moment, choisie à l'écoute.
- **Fichiers concernés :** `scripts/audio/son.gd`, `scripts/pieces/*.gd`.
- **Risque de correction :** faible.

### Problème : des pièces sans ambiance et des sons manquants [C]
- **Catégorie :** Son.
- **Localisation :** hall, cave, canalisations.
- **Timestamp :** —
- **Constat :** ces trois pièces n'ont aucune ambiance. Manquent :
  - le glouglou ;
  - l'eau qui coule ;
  - le bourdonnement du tableau ;
  - l'absorption ;
  - l'étirement ;
  - le passage sous une porte.
- **Pourquoi c'est un problème :** le son devait guider, et il ne guide pas.
- **Gravité :** haute pour le glouglou, moyenne pour le reste.
- **Correction proposée :** les choisir à l'écoute et les noter dans `CREDITS.md`.
- **Fichiers concernés :** `assets/audio/`, `CREDITS.md`.
- **Risque de correction :** faible.

### Problème : saturation possible au prologue et à la fin [C]
- **Catégorie :** Son.
- **Localisation :** prologue, jardin, fin.
- **Timestamp :** 0:00–0:30, 5:48–6:26.
- **Constat :** des crêtes à 0 dB. **À écouter.**
- **Gravité :** faible.
- **Correction proposée :** un limiteur sur le bus principal.
- **Fichiers concernés :** `default_bus_layout.tres`.
- **Risque de correction :** faible.

---

# 4. Narration
- **Ce qui marche :**
  - le prologue pose le but (ChatGPT : la séparation est compréhensible, la brûlure à 0:26 annonce le danger) ;
  - la cinématique du palier ;
  - la maison vide ;
  - les photos sans personne.
- **Ce qui est faible :**
  - L'œil, toujours sous la même image saturée, perd son mystère.
  - La météo, seul rappel du but, n'est pas vue.
  - Le lien entre l'enfant et l'ombre n'est pas relancé après la chambre. ChatGPT juge qu'il pourrait être plus lisible dès 0:14–0:20.
  - La fin boucle sans transition.
  - **Non vérifié :** les traces de l'enfant prévues (dessin sur le frigo).

# 5. Écarts entre le jeu, les tests et la vidéo
- `test_cuisine` téléporte le tabouret au lieu de vérifier qu'on peut le pousser. Avant le 22/12, il cachait aussi l'impossibilité de descendre du plan de travail.
- La lumière lue par le capteur est la même avec et sans rendu.
- Le prologue est noté « en pause », mais il joue dans la démo, avec du texte.
- La possession est désactivée, mais le menu pause la liste encore.

---

# 6. Bilan

## Les défauts principaux
Deux listes séparées, pour que les défauts visuels, très voyants, ne passent pas devant ceux qui empêchent de jouer.

**Progression et jeu (à traiter d'abord) :**
1. « S'étirer » n'est pas enseigné, et son premier usage se contourne.
2. Rien ne guide vers la salle de bain.
3. Le fusible résolu en un appui, et le tableau illisible.
4. Le plantage de Godot.
5. L'éclair de la cuisine qui remet l'ombre à plat.
6. Le tabouret qui pourrait bloquer la partie (à vérifier).
7. Le texte à l'écran (titre à 0:31, « Espace : passer »).

**Visuel (à traiter ensuite, sans l'oublier) :**
1. Le personnage minuscule, et le hall sombre et vide.
2. La surexposition de la cuisine, du salon et de la lampe.
3. Le jardin et la fin : brouillard, arbres en boules, œil plat, boucle abrupte.
4. Les fenêtres qui font « image collée ».
5. Le vélo en fil de fer.
6. Les textures répétitives et les meubles-boîtes.

## Ce qui peut bloquer le joueur
- Ne pas découvrir « s'étirer ».
- Ne pas savoir qu'il faut remonter à l'étage.
- Ne pas lire le tableau.
- Le tabouret perdu (si c'est confirmé).
- Le plantage.

## Ce qui nuit le plus à la qualité perçue
- L'œil.
- Le jardin et la fin.
- Les fenêtres.
- Le hall.
- La surexposition.
- Le vélo.
- Les meubles-boîtes.
- Les textures répétitives.

## Mécaniques sous-exploitées
- Le ventilateur, et « se laisser porter ».
- Le fusible.
- Les chaînes de télé.
- Saisir et pousser.
- La goutte.
- Le jardin.

## Meilleur rapport gain / temps
- L'ordre du fusible et l'ordre des chaînes (une ligne chacun).
- L'éclair de la cuisine.
- La touche C.
- Le texte retiré.
- La musique coupée hors de la chambre.
- Le point de reprise à la cuisine.
- L'exposition par pièce.
- La caméra du tableau.

## Ce qu'il faut garder (les deux audits sont d'accord)
- La silhouette de l'ombre.
- Le contraste entre l'ombre noire et la lumière dangereuse.
- La chambre et le prologue.
- La cinématique du robinet.
- La buée de la salle de bain.
- La forme tuyau.
- Les trois solutions de la lampe.
- La neige qui allonge l'ombre du canapé.
- Le rythme du jardin.
- Le mystère de l'œil.
- La règle des lumières continues et expliquées.

Avis commun : le plus gros gain ne viendra pas d'ajouter du contenu, mais de rendre lisible, cohérent et fini ce qui existe déjà.

## Ordre de correction

**Priorité 1 : la progression, avant de montrer la démo**
1. Enseigner « s'étirer » (absorption, touche C, premier usage obligatoire).
2. Le glouglou et la visibilité du tuyau du hall, pour la remontée vers la salle de bain.
3. L'ordre du fusible et la caméra du tableau.
4. Le plantage de Godot.
5. L'éclair de la cuisine.
6. Vérifier le blocage du tabouret.
7. Le texte à l'écran.

Aucune correction visuelle ne passe avant ces sept points.

**Priorité 2 : qualité générale (dont les défauts visuels)**
1. L'exposition par pièce (trop clair et trop sombre).
2. La lisibilité de la flaque.
3. L'œil de la tempête et la fin de la démo.
4. Les fenêtres.
5. Le jardin.
6. La musique et les ambiances.
7. L'ordre des chaînes.
8. Le point de reprise.
9. Le vélo.
10. Les textures répétitives.
11. Les meubles-boîtes.
12. Apprendre « saisir et pousser » dans la chambre.

**Priorité 3 : polissage**
1. Le ventilateur.
2. Le jardin combiné.
3. Les marches.
4. Les bords de lumière de la cave.
5. Le crénelage.
6. Les triangles noirs.
7. Les canalisations.
8. Les animations manquantes.
9. La touche F.
10. Le menu pause.

---

# Suivi des corrections (22/12)

**Corrigé :**
- l'apprentissage de l'étirement (le morceau de soi, la cinématique, les emplacements de capacités) ;
- la remontée vers la salle de bain (le tuyau le long de l'escalier ; le son du glouglou reste à choisir) ;
- le fusible : l'ordre cuisine → cave → salon, et un plan rapproché sur le tableau ;
- la télé : la météo avant la neige ;
- l'éclair qui défaisait la forme humaine (délai de 0,35 s) ;
- R remet les objets poussés ; la musique s'arrête entre deux pièces ; la touche F s'efface ; le prologue sans texte ; la fin avec le tonnerre et un noir plus long ;
- l'exposition par pièce ; la brume dans les faisceaux ;
- l'œil de la tempête ; les fenêtres du salon, du palier et du soupirail ; le vélo ; le sol de la salle de bain ; la pluie du jardin ; le crénelage (MSAA 2×, ombres plus douces) ; l'occlusion ambiante au salon.

**Reste :** le plantage de Godot (il faut un Godot avec symboles de débogage), la taille de la flaque à l'écran, le hall, les meubles, les arbres du jardin, les murs de la cave, les triangles noirs, les canalisations, les animations manquantes, les sons à choisir à l'écoute.
