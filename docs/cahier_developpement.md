# Tale of a Shadow : cahier de développement

MABILEAU Clément · TAMBON Kévin · ZAMMIT Émilie

Version du 18 décembre 2026.

---

## 1. Pitch et concept

*Tale of a Shadow* est un jeu de réflexion en 3D, à caméras fixes, où l'on incarne une ombre arrachée à son corps. Une seule règle, comprise en quelques secondes : **la lumière tue**. Pour retrouver son corps, l'ombre traverse des lieux éclairés en jouant avec la lumière : elle éteint, détourne, trouble ou masque les sources pour ouvrir des chemins d'ombre.

Le cœur du jeu est la lumière. On ne la contourne pas : on la lit, puis on la change. Le déplacement dans l'ombre et les pouvoirs gagnés en chemin sont au service de cette idée.

---

## 2. Gameplay et mécaniques

### 2.1 La règle de la lumière

Le jeu mesure, à chaque image, **la quantité de lumière que l'ombre reçoit vraiment** (le capteur de lumière, `LightSensor`). Il n'y a pas de zone dangereuse dessinée à la main : si une lampe bouge ou s'éteint, le danger bouge ou disparaît avec elle. Cette intensité continue donne trois états :

| État | Ce qui se passe |
|---|---|
| **Noir total** | L'ombre peut se redresser et prendre forme humaine. |
| **Pénombre** | Elle avance en flaque, sans rien perdre. |
| **Lumière** | Elle se vide de son encre, d'autant plus vite que la lumière est forte (deux fois plus de lumière au-delà du seuil : elle fond deux fois plus vite). Encre vide : elle meurt. |

On peut donc traverser une lumière faible, très vite. Une lumière vive tue presque aussitôt. L'encre revient dans l'ombre.

**Lisibilité.** L'ombre est une tache d'encre : dans la lumière, elle rétrécit à vue d'œil, et sa taille montre le temps qui reste. Il n'y a pas de barre de vie.

**Une règle de cohérence.** Chaque lumière a une source visible et expliquée dans le décor : une lampe, la lune, une télé, la lampe du perron. Le joueur peut toujours comprendre pourquoi il brûle. Une même lumière fait les mêmes dégâts partout dans le jeu.

**Mort.** Fondu au noir et retour à l'entrée de la pièce : mourir coûte peu.

### 2.2 Deux formes

| Forme | Où | Ce qu'elle fait |
|---|---|---|
| **La flaque** | partout où elle survit | se déplace, saute en goutte, passe sous les portes et sous les meubles, coule dans les tuyaux, actionne un interrupteur en tendant un pseudopode |
| **Debout** (forme humaine) | seulement dans le noir total | court, saute plus haut, pousse et tire des objets, actionne |

Se redresser n'est possible que dans le noir total ; dès que la lumière la touche, l'ombre retombe en flaque. Debout, elle est trop grande pour passer sous une porte (un son de refus le dit).

**La tension centrale :** pour agir, l'ombre doit plonger un coin dans le noir ; pour avancer, elle profite des ombres que crée la lumière.

### 2.3 Les pouvoirs

L'ombre retrouve des **morceaux d'elle-même** en chemin. Chaque morceau donne un pouvoir.

| Pouvoir | Où | État |
|---|---|---|
| **S'étirer** | la maison (cuisine) | fait. Au bord de l'ombre portée d'un objet, la flaque s'y fond et file jusqu'au bout de cette ombre ; deux ombres qui se touchent s'enchaînent. Plus la lumière est rasante, plus l'ombre est longue, plus on va loin. Une lumière dangereuse crée donc aussi des chemins. |
| **Monter aux murs** | après la maison | prototype. En flaque, dans le noir, l'ombre grimpe en poussant contre un mur. |
| **Posséder** | après la maison | prototype. L'ombre entre dans un être vivant par son ombre : le chat saute par-dessus un buffet, le gardien a la clé d'une porte. Dans un hôte, la lumière ne blesse pas, mais posséder vide l'encre (environ 8 s), avec une jauge. Encre épuisée, l'ombre est éjectée, affaiblie. |
| **Grandir** | après la maison | décidé. Dans la maison, l'ombre garde sa petite taille ; elle grandit une fois dehors. |

### 2.4 Agir sur la lumière

Deux façons, toutes deux par l'ombre :
- **l'action physique** : pousser un tabouret, tirer une botte, faire tomber une pile de livres, appuyer sur un interrupteur, déplacer un fusible, tourner ou débrancher une lampe ;
- **la possession** (après la maison) : faire faire à un être vivant ce que l'ombre ne peut pas faire.

**Les outils de lumière déjà en jeu, dans la maison :**

| Pièce | La lumière | Ce que le joueur en fait |
|---|---|---|
| Chambre | une lampe de chevet | la faire tomber avec une pile de livres |
| Salle de bain | la lune renvoyée par un miroir | ouvrir la douche : la buée ternit le miroir et le reflet pâlit |
| Cuisine | la hotte, la suspension, le frigo | éteindre la hotte, pousser un tabouret, s'étirer dans son ombre |
| Cave | le perron, l'ampoule, la cuisine, le salon | un seul fusible pour trois circuits : allumer l'un, c'est éteindre les autres |
| Salon | un lustre sous un ventilateur, la télé | lire des ombres qui tournent ; changer de chaîne change toute la lumière |
| Hall | une lampe de secours posée au sol | trois solutions : la tourner vers le mur, la débrancher, ou cacher la porte derrière l'ombre d'une botte |
| Jardin | un projecteur, les éclairs | avancer au rythme des éclairs |

**Idées gardées pour la suite :** déplacer des miroirs pour diriger la lumière ; une bougie qui vacille ; des objets transparents ou colorés.

### 2.5 Boucle de jeu d'une pièce

1. **Observer** : les sources de lumière, les ombres, la sortie.
2. **Comprendre** pourquoi le chemin est barré (quelle lumière, d'où elle vient).
3. **Changer la lumière** : éteindre, détourner, troubler, masquer.
4. **Voir les ombres changer** en temps réel.
5. **Traverser** par le nouveau chemin d'ombre.

Les énigmes sont **un peu plus dures à chaque pièce**, et chaque pièce apporte **une idée neuve**.

### 2.6 Vue et caméra

3D avec **caméras fixes**, qui changent d'une zone à l'autre (comme les plans fixes de Resident Evil, 1996) ; au jardin, la caméra suit l'ombre en travelling. Chaque énigme se lit en un seul plan.

### 2.7 Interface : presque zéro texte

**Décidé.** Ni tutoriel écrit, ni dialogue, ni pensée de l'ombre, ni flèche au sol. Tout passe par l'image, le son, la caméra et l'ombre elle-même.
- Au-dessus d'un objet qu'on peut utiliser : la **touche et le mot de son action** (« E Ouvrir », « A Déplacer », puis « A Lâcher »), grisés si l'action n'est pas possible. Au début, la touche était seule ; l'essai de l'agent joueur a montré qu'on appuyait sans savoir ce qu'elle faisait (28/12).
- Une action refusée : touche grisée et **son de refus**.
- Pas de barre de vie (la taille de la tache suffit), pas d'écran de game over, pas de mini-carte.
- **Le reste du texte est dans les menus** (début, pause, réglages, crédits), écrits à la craie dans une écriture d'enfant. Le menu du début est posé sur la vraie chambre, et l'ombre de son titre est vivante.
- La liste des commandes est dans Réglages, onglet Touches, au menu du début comme dans la pause.
- La qualité de l'image s'adapte toute seule au PC du joueur (Réglages, onglet Image, « Auto »). Seule l'image change, jamais la lumière qui la brûle.
- La jauge d'encre n'apparaît que pendant une possession.

**L'aide au joueur (à faire) :** l'ombre sent la chose dont elle a besoin et se penche vers elle. Après un long moment sans progrès, elle tend un filament d'encre dans cette direction. Elle montre une direction, jamais le chemin.

### 2.8 Commandes

| Action | Clavier | Manette |
|---|---|---|
| Se déplacer | ZQSD / WASD / flèches | stick gauche |
| Sauter | Espace | A / Croix |
| Activer (interrupteur, objet) | E | X / Carré |
| Pousser ou tirer un objet (debout) | A (AZERTY) / Q (QWERTY) | Y / Triangle |
| Se redresser / redevenir flaque | F | B / Rond |
| S'étirer | C | RB / R1 |
| Sprinter (debout) | Maj | LB / L1 |
| Recommencer la pièce | R | Select |
| Menu pause | Échap | Start |

Les touches se changent dans Réglages, onglet Touches.

---

## 3. Structure du jeu

| Partie | Contenu | État |
|---|---|---|
| **Prologue** | l'orage, l'ombre qui retient l'enfant, l'éclair qui les sépare | refait le 26/12, à essayer |
| **Chapitre 1 : la maison** | sept pièces ; démo et tutoriel, environ 15 minutes (18 au plus) | pièces construites, pas encore jouable d'un bout à l'autre |
| **Chapitre 2 : la forêt** | sous l'œil calme de la tempête ; l'ombre grandit, nouveaux pouvoirs | en conception (Émilie) |
| **Ensuite** | vers l'œil de la tempête | à écrire |

**La maison sert de tutoriel :** elle apprend au joueur tout ce qu'il saura faire en entrant dans la forêt. Le parcours de la démo, en douze étapes :

> Prologue → Chambre → Palier → Hall → Salon (fausse piste) → Hall → Salle de bain → Canalisations → Cuisine → Cave → Salon → Hall → Jardin

On repasse trois fois par le hall, et chaque fois il a changé. Le but naît de lui-même : la porte d'entrée est barrée par la lumière du perron ; un câble mène vers la cuisine, sous laquelle est la cave et son tableau électrique.

---

## 4. Univers et narration

### 4.1 L'histoire

Une nuit d'orage, un éclair réveille l'ombre d'un enfant endormi. La tempête le soulève ; l'ombre saute du mur et lui prend la main, mais l'éclair tranche le lien qui les unit : il se défait en poussière et part, par la fenêtre que l'orage a ouverte, vers la tempête, où luit une forme qui ressemble à un œil. L'ombre reste seule et doit traverser la maison endormie, puis la forêt, pour rejoindre son corps.

**L'œil reste ambigu** : monstre ou phare ? On ne le dit jamais. Il se voit par les fenêtres et rappelle le but sans rien afficher ; un tableau de phare, au salon, nourrit le doute.

Cette histoire explique pourquoi la lumière est à la fois l'ennemie et l'outil de l'ombre : c'est une lumière, l'éclair, qui l'a séparée de son corps.

**Les pistes laissées de côté :** l'accident (explosion, machine) ; le corps endormi dans un château ; l'ombre oubliée par son corps. **Question de fond, ouverte :** à la fin, l'ombre veut-elle vraiment retrouver son corps ?

### 4.2 Le monde

Une **vraie maison**, cohérente, la nuit, vide : pas de parents, pas de personnage. L'étrangeté vient de l'échelle (l'ombre est minuscule face aux meubles) et de la tempête, pas de pièces impossibles : chaque lumière a une explication, sinon le joueur ne pourrait pas raisonner.

---

## 5. Direction artistique et audio

- **Ambiance :** sombre et inquiétante, avec une touche de conte (inspiration : l'ambiance de Little Nightmares, sans en reprendre les personnages ni les lieux).
- **Échelle :** l'ombre paraît minuscule face aux meubles.
- **Couleurs :** une nuit bleutée ; les lumières artificielles sont chaudes, la lune et les éclairs sont froids.
- **Décor :** textures réalistes (Poly Haven), objets du quotidien, détails qui racontent la famille absente (photos, bottes, manteaux, jouets).
- **Le son** compense le noir : ambiance de pluie, robinet, douche, refus, brûlure. Les sons sont **choisis à l'écoute**, sur Freesound, de préférence en CC0, et analysés avant d'entrer dans le jeu (durée, niveau, attaques). Chaque lieu a sa musique, chaque chaîne de la télé a son ambiance, et l'oreille est près de l'ombre : on entend ses gestes même quand la caméra est loin.

---

## 6. Technique et production

### 6.1 Cadre du projet

Projet d'école, en équipe de trois. Livrable : ce cahier et un jeu court, sur PC, mis à disposition sur itch.io. Nous visons la démo complète de la maison, environ 15 minutes.

| Membre | Rôle |
|---|---|
| Clément | *à compléter* |
| Kévin | *à compléter* |
| Émilie | la forêt (chapitre 2), *à compléter* |

### 6.2 Outils

| Outil | Usage |
|---|---|
| **Godot 4.7.2** (Forward+, physique Jolt) | moteur, lumière en temps réel |
| **Blender** | les pièces, construites **par scripts Python** (`tools/blender/<pièce>.py`) : chaque pièce se reconstruit en une commande, puis s'exporte vers Godot |
| **Python** | textures dessinées par script (tapis, vues par les fenêtres, chaînes de télé), analyse des sons (`librosa`) |
| **Sweet Home 3D** | esquisses de plans |
| **Claude Code** (IA) | coéquipier de développement (voir section 10) |

### 6.3 Tests automatiques

Seize suites de tests (`tests/test_<nom>.gd`) vérifient que chaque pièce reste jouable : qu'un chemin passe, qu'une lumière tue bien, qu'on ne peut pas sauter une étape. Exemple : un test a montré que la flaque pouvait traverser la lumière de l'arche du salon et atteindre la cuisine sans passer par la cave. La lumière a été renforcée. Toutes les suites passent avant chaque commit.

### 6.4 Chiffres (18/12)

| | |
|---|---|
| Pièces construites | 7 (chambre, hall, salle de bain, cuisine, cave, salon, jardin) |
| Lignes de GDScript | environ 11 000 |
| Suites de tests | 16 |

### 6.5 Assets, licences et crédits

- Projet non commercial : tout asset **gratuit** est accepté ; rien de payant.
- On préfère **CC0 ou CC-BY**, les seules licences qui resteraient valables si le jeu était un jour diffusé plus largement.
- Chaque asset externe est noté dans `CREDITS.md` dès son arrivée : fichier, auteur, lien, licence.
- Textures en 1K ou 2K au plus.
- **À régler avant itch.io :** quelques sons de la chambre ont une origine inconnue (voir `CREDITS.md`) ; retrouver leur source ou les remplacer.

---

## 7. Gestion du git

- Une branche de travail (`feat-monde`), fusionnée dans `main`.
- **Un commit par fonctionnalité ou par étape de pièce** (plan, lumières, jeu, embellissement), avec un message en français. Exemple : « Salle de bain : plan, lumières, jeu et embellissement ».
- Les tests passent avant chaque commit.
- Ne sont jamais commités : les réglages locaux, les fichiers régénérés à chaque import, les clés d'API (Freesound, Sketchfab).
- On ne commite et on ne pousse que sur décision de l'équipe.

---

## 8. Maquettes

- **Le plan de la maison** : `docs/plan_maison.sh3d` (Sweet Home 3D).
- **Les captures** de chaque étape, datées : `docs/screens/AAAA-MM-JJ_<pièce>_<sujet>.png`.
- **Le storyboard** de la démo : pour chaque étape, ce que le joueur voit, ce qu'il comprend, ce qui le pousse à la suite (`docs/maison_tutoriel.md`).

*Ajouter ici quelques captures : la chambre, la cuisine, le salon et ses chaînes, la cinématique du palier.*

---

## 9. Level design

Le détail pièce par pièce est dans `docs/maison_tutoriel.md`. Les principes :

- **Des pièces séparées** : passer sous une porte charge la pièce suivante, avec un fondu au noir.
- **Une pièce, une idée** neuve dans l'usage de la lumière et dans le déplacement.
- **Les énigmes demandent plusieurs actions**, et sont un peu plus dures à chaque pièce.
- **Le but se voit avant de se comprendre** : la porte d'entrée barrée par le perron, montrée par une courte cinématique en arrivant sur le palier.
- **Les réseaux de la maison guident** : câbles, tuyaux, lumière sous les portes, qui change quand on coupe un circuit au loin.
- **Une fausse piste** : le salon, où l'on voit la cuisine allumée sans pouvoir y entrer.
- **Revenir sur ses pas** : on revoit les pièces avec un nouvel œil, et la maison paraît plus grande.

**Ce que le joueur apprend, dans l'ordre :**
- *avec la lumière* : se cacher, troubler une lumière réfléchie, suivre la lumière pour s'orienter, jouer d'une lumière rasante, déplacer le courant et en payer le prix, lire une lumière qui bouge, neutraliser une lumière de plusieurs façons ;
- *en se déplaçant* : marcher, sauter, se glisser sous une porte, appuyer, pousser, couler dans les tuyaux, s'étirer, enchaîner les ombres.

**Budget de temps** (joueur qui découvre) : environ 18 minutes, du prologue (1 min) au jardin (2 min). Si c'est trop long, on coupe dans l'ordre : l'énigme du frigo, le jardin, un îlot d'ombre de la chambre.

---

## 10. Développement avec Claude

Nous développons avec **Claude Code**, une IA de code, comme coéquipier. La méthode complète est dans `docs/strategie_ia.md` (et une version valable pour n'importe quel jeu : `docs/strategie_ia_generique.md`).

- **Un cadre lu à chaque session** : `CLAUDE.md` (les règles du projet), `A_FAIRE.md` (où on en est), le document de conception.
- **De petites étapes** : une pièce à la fois, finie avant la suivante ; chaque pièce en quatre étapes (plan, lumières, jeu, embellissement).
- **Tout reconstructible par script** : l'IA écrit les scripts Blender, jamais de retouche à la main qui serait perdue.
- **Faire prouver, ne pas croire** : tests automatiques, mesures, captures d'écran regardées à chaque fois.
- **Des serveurs MCP** branchent l'IA sur Blender, Godot et Sweet Home 3D, pour explorer et regarder ; le résultat final est toujours un script dans le dépôt.
- **Le journal des erreurs** (`docs/journal.md`) : à chaque étape, la demande, ce que l'IA a mal fait et la correction. Les erreurs qui reviennent : affirmer sans vérifier, une valeur « raisonnable » qui ne marche pas, un test qui ne teste rien, oublier un cas de bord.
- **Les décisions restent les nôtres** : le choix des sons à l'écoute, l'histoire, le level design.

---

## 11. Décisions prises

| Question | Décision |
|---|---|
| 2D ou 3D ? | 3D, caméras fixes |
| La lumière blesse-t-elle ou bloque-t-elle ? | Elle blesse, selon son intensité ; la pénombre ne coûte rien |
| Comment le joueur agit-il sur la lumière ? | Par l'action physique de l'ombre, puis par la possession |
| Que peut faire la forme humaine ? | Courir, sauter, pousser, tirer, actionner ; seulement dans le noir total |
| Après une mort ? | Retour à l'entrée de la pièce |
| Comment voit-on le temps qui reste ? | La tache d'encre rétrécit |
| Comment l'encre se regagne-t-elle ? | Dans l'ombre |
| Quelle histoire ? | L'éclair qui arrache l'ombre d'un enfant ; l'œil de la tempête, ambigu |
| Du texte à l'écran ? | Aucun |
| Le rôle de la maison ? | Démo et tutoriel, environ 15 minutes |
| Quand vient la possession ? | Après la maison |
| Livrable ? | Ce cahier, et un jeu court sur itch.io |

## 12. Questions ouvertes

- La fin : l'ombre veut-elle vraiment retrouver son corps ?
- La forêt : ses énigmes, et comment elle utilise monter aux murs et posséder.
- Les durées de l'aide au joueur (environ 45 s et 2 min sans progrès), à régler en jouant.
- La durée réelle de la démo, jamais mesurée ; la faire jouer à des personnes qui ne la connaissent pas.
