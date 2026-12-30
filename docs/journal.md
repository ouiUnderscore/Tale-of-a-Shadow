# Journal du projet

Pour la présentation : à chaque étape notable, la demande, ce que l'IA a mal
fait, et la correction.

## 2026-12-16 : prologue, améliorations 1 et 2

### Amélioration 1 : faire comprendre que la créature est l'ombre du garçon

- **Demande** : avant l'éclair, l'ombre portée du garçon est visible sur le
  mur ; au flash, elle disparaît pendant que la créature se dresse.
- **Erreur de l'IA** : dans son analyse, elle avait affirmé que la masse sombre
  sur le mur était l'ombre « du lapin et de l'enfant ». En coupant l'ombre de
  chaque objet un à un, il s'est avéré que l'enfant n'en projette qu'une
  petite bosse (sa tête) ; le reste vient de la couverture et du lapin.
  Elle a aussi vérifié que, dans les plans d'origine, cette bosse n'était
  jamais à l'image au moment du flash : couper l'ombre seule n'aurait rien
  montré.
- **Correction** : `cast_shadow` du garçon coupé au flash et rendu à la fin,
  plus deux cadrages revus (fin du vol sur le mur, plan large après le flash).
  Le premier plan large coupait la tête de la créature quand elle se dressait ;
  il a été reculé et relevé après captures.

### Amélioration 2, étape 1 : les filaments relient la créature au garçon

- **Demande** : les filaments doivent aller de la créature au garçon, pas vers
  la fenêtre.
- **Constat** : les attaches côté garçon glissaient vers la fenêtre (jusqu'à
  passer derrière la créature), et la créature était tournée vers la fenêtre
  alors que sa pose `arrache` est écrite pour tendre les bras vers le corps.
- **Correction** : créature tournée vers le corps, attaches fixes sur le
  garçon. Simulé hors du projet avant d'être appliqué.
- **Défaut relevé** : le lapin est dans la zone d'attache ; une fois le garçon
  dissous, les filaments semblent finir sur lui (étape suivante).

### Amélioration 2, étape 2 : lisibilité des filaments

- **Demande** : un cœur noir avec un liseré lavande, lisible sans faire câble.
- **Erreur de l'IA** : les valeurs qu'elle avait proposées dans son analyse
  (`rim_power` 1,5, encre brillante) donnaient en réalité des fils blancs :
  sur un tube si fin, l'effet de bord couvre toute la largeur.
- **Correction** : six réglages comparés par captures ; retenu v4 (rayon 0,03,
  milieu 0,45, liseré lavande, `rim_power` 3, encre mate).

### Amélioration 2, étape 3 : le lapin dans la zone d'attache

- **Demande** : que les filaments ne semblent plus s'accrocher au lapin en
  peluche, sans le supprimer.
- **Erreur de l'IA** : sa première mesure reconstruisait la caméra à la main
  et donnait des distances fausses (aucun chevauchement). Refaite avec la vraie
  caméra du prologue et le contour réel du lapin : trois attaches tombaient
  pile dessus (0 px), dont celle de la dernière rupture.
- **Constat** : le lapin ne touche pas les attaches dans l'espace ; il est
  juste derrière elles dans l'axe de la caméra. Le déplacer (simulé) ne
  servait à rien, voire empirait.
- **Correction** : quatre attaches déplacées de 5 à 15 cm vers le corps
  (deux sur le flanc côté pièce) ; toutes à 17 px ou plus du lapin.

### Amélioration 3 : la créature découvre le lit vide (en pause)

- **Demande** : après la chute, la créature cherche le garçon (pied du lit,
  puis oreiller) et constate qu'il a disparu ; plan de dos qui révèle le lit
  vide, l'oreiller et le lapin, sans texte.
- **Constat de l'IA** : `_lacher` la tournait déjà vers le lit, mais aucun plan
  ne le montrait ; elle semblait juste s'éloigner.
- **Fait** : deux plans insérés dans le temps 4 (coupe de dos en hauteur, puis
  avancée lente), deux regards ; +2,2 s ; cadrages choisis par captures sur le
  vrai prologue, simulés hors du projet avant d'être appliqués. Raccord final,
  passage avec Espace et 14 suites : OK.
- **Erreur de l'IA** : le cadrage validé sur une seule simulation supposait un
  point d'atterrissage fixe ; il varie de 6 cm d'une exécution à l'autre, et
  la tête cache alors la moitié de l'oreiller à la fin du plan.
- **Piste, non appliquée** : placer les caméras par rapport au point
  d'atterrissage réel. Prologue mis en pause à ce stade.

## 2026-12-16 : cave, le tableau et le fusible

- **Demande** : le tableau électrique de la cave et son fusible (et, pour la
  maison, ne pas hésiter à faire des pièces plus grandes et des couloirs).
- **Ce que l'IA a relevé avant de coder** : la conception mettait le tableau
  « en hauteur », à 1,35–1,75 m, mais dans la cave l'ombre ne mesure que
  32 cm en forme humaine et saute 43 cm : le tableau était hors d'atteinte,
  et la montée au mur est mise de côté pour la maison. Question posée ;
  réponse : un escabeau.
- **Mesures avant de construire** : le noir du coin ne tient que contre le mur
  (40 cm de profondeur) ; devant, le faisceau du perron brûle dès 27 cm de
  haut. D'où un marchepied compact, collé au mur, et le tableau descendu à
  1,15–1,55 m (atteignable seulement de la dernière marche).
- **Fait** : pictogrammes dessinés par script, voyants, fusible qui change
  d'emplacement, état gardé par le monde ; la cuisine s'éteint quand le
  fusible la quitte. Les tests montent vraiment le marchepied, en trois
  sauts, puis font les trois tours du fusible.
- **Erreur de l'IA** : sa première capture de contrôle visait le tableau à
  travers le ballon d'eau chaude, et le panneau des commandes recouvrait les
  vues de la pièce ; refaites depuis le mur droit, sans le HUD.

## 2026-12-16 : cave, remonter l'escalier

- **Demande** : pouvoir remonter l'escalier de la cave.
- **Ce que l'IA a fait avant de toucher au jeu** : mesuré la lumière sur les
  onze marches dans les trois états du fusible, puis essayé la montée en vrai
  (flaque et forme humaine). Résultat : tout marchait déjà, d'un saut par
  marche, même en flaque (saut de 0,204 m pour des contremarches de 0,2 m) ;
  l'ampoule allumée brûle le milieu de l'escalier, comme le veut la
  conception. Rien à construire : la montée et le passage sous la porte sont
  entrés dans les tests.
- **Erreur de l'IA** : sa première sonde allait droit vers le palier au ras
  du sol : la flaque est passée sous l'escalier (ouvert de ce côté) au lieu
  de le monter, et la sonde ne vérifiait pas qu'elle avait bien pris forme
  humaine. Refaite marche par marche.

## 2026-12-16 : cave, embellissement

- **Demande** : embellir la cave.
- **Ce que l'IA a fait** : trois textures Poly Haven CC0 (enduit écaillé sur
  briques pour les murs, béton taché pour le sol, bois brut pour l'escalier
  et les rangements) ; une vue peinte derrière le soupirail (dalles
  mouillées du perron, pluie, lueur de la lampe), en deux versions : quand
  le fusible quitte la cuisine, la vitre perd la lueur, comme celle de la
  cuisine. Détails : tuyaux de cuivre, câble du tableau à l'ampoule, grille
  d'évacuation, seau, balai, pots de peinture, valise. Les objets qui font
  de l'ombre restent hors des chemins ; deux contrôles de plus dans les
  tests (la vitre suit le fusible).
- **Erreurs de l'IA** : le rebord du seau était couché (tore sur le mauvais
  axe) ; dans la vue du soupirail, le sol hors de la lueur était trop clair
  et la lueur trop faible ; après le premier passage, le bois restait uni et
  presque beige sous la bande du perron, d'où la texture de bois brut.
  Enfin, l'ancien matériau de mur et ses trois textures exportées étaient
  restés dans le dépôt sans servir : retirés.

## 2026-12-16 : salon, plan et lumières

- **Demande** : passer au salon.
- **Ce que l'IA a fait** : un builder Blender (`tools/blender/salon.py`) sur
  le modèle de la cave. La disposition suit la conception : ventilateur au
  milieu, lustre juste au-dessus des pales, télé au ras du sol, canapé entre
  la télé et la porte du hall. Pour qu'une ombre de pale balaie toute la
  pièce, l'IA a calculé l'agrandissement (lampe à 20 cm des pales et à
  2,2 m du sol : onze fois). Le canapé a une jupe devant, parce que la
  lumière rasante de la télé serait entrée dessous. La cuisine mène
  maintenant au salon par l'arche.
- **Erreurs de l'IA** : au premier jet, le lustre était trop fort (2,1 sous
  le ventilateur, au-dessus de la lumière de référence) ; baissé à 1,2. Sa
  première sonde de mesure ne mesurait rien : elle attendait (`await`) dans
  une fonction qui ne peut pas attendre ; refaite.

## 2026-12-16 : salon, la télécommande et les chaînes

- **Demande** : la télécommande et les chaînes de la télé.
- **Ce que l'IA a fait** : la flaque zappe de dessous le canapé, contre
  l'accoudoir (un pseudopode monte jusqu'à la télécommande) : elle reste
  dans le noir total. Quatre images de chaîne dessinées par un script, sans
  texte, et une lumière par chaîne. L'IA a mesuré, pour chaque chaîne,
  quelle lumière domine derrière le canapé (ce que suivra « s'étirer »).
- **Erreurs de l'IA** : la neige était d'abord réglée trop bas (12) : la
  télé ne dominait le lustre que d'un cheveu, et plus du tout devant la
  porte ; montée à 18. Les images d'écran étaient brûlées puis voilées de
  gris (l'écran reflétait la pièce) : l'écran montre maintenant l'image
  sans ombrage. Enfin, un contrôle exigeait une énergie exacte alors que
  l'outil de débogage des lumières l'arrondit à sa construction.

## 2026-12-16 : salon, le jeu (plan refait, nouvelle règle de « s'étirer »)

- **Demande** : le jeu du salon (la neige ouvre la porte du hall), puis,
  après les simulations, refaire le plan et changer la règle de « s'étirer ».
- **Ce que l'IA a fait** : des simulations avant de construire. Elles ont
  montré qu'on atteignait la porte sans la neige, par l'ombre des pales.
  L'IA a cherché pourquoi : une lumière ne fait qu'ajouter de la clarté, et
  la glissade n'allait que sur un sol sombre ; tout chemin qu'elle prenait,
  on pouvait donc le faire à pied. Nouvelle règle : seule la lumière qui
  domine arrête le glissement ; on traverse les autres en brûlant, mais vite.
  Plan refait : ventilateur entre le canapé et la porte, porte au fond d'un
  renfoncement entre deux placards, dans le cercle que les pales n'atteignent
  pas. Avec la neige seulement, la flaque s'étire jusque sous la porte (0,56
  d'encre à l'arrivée) ; à pied, elle meurt. L'IA a aussi trouvé que
  l'exploration de l'ombre s'arrêtait à 6 m² pour une petite flaque :
  elle couvre maintenant 25,6 m² quelle que soit la taille.
- **Erreurs de l'IA** : deux recommandations fausses avant de trouver la
  cause (« bloquer le tour » des pales, puis « la télé remplit les
  pales ») ; aucune ne rendait la neige obligatoire. Puis une idée de
  couloir d'ombre très fin, abandonnée : la grille de la glissade (4 cm) est
  plus large que le capteur de la flaque (3 cm). Au premier essai du
  nouveau plan, la glissade arrivait presque sans encre : lustre baissé de
  2 à 1,5, et la sortie déborde dans le renfoncement.

## 2026-12-16 : salon, embellissement

- **Demande** : l'embellissement du salon.
- **Ce que l'IA a fait** : des gros plans pour trouver ce qui faisait
  « cheap » : des bords d'ombre grenus, un canapé en pavés, des pointillés
  au bord du tapis. Velours et plaid de laine (Poly Haven, CC0), coussins
  arrondis ; trois images dessinées par script (le tapis, la nuit d'orage
  par la baie, un phare sous l'orage au-dessus de la télé) ; rideaux sur
  tringle. Rien de neuf au sol sur le chemin du jeu, et le test du salon
  le vérifie toujours.
- **Erreurs de l'IA** : les pointillés venaient de la tranche de 8 mm du
  tapis (un pavé) ; c'est maintenant un simple plan. Les bords grenus
  venaient de la taille de l'ampoule (2 cm, agrandie onze fois par les
  pales) : ombres nettes pour le lustre. Une texture téléchargée en trop
  (un jacquard rouge uni, inutile pour le tapis) a été supprimée. Les
  premiers rideaux, plissés trop serré, ressemblaient à un store à lamelles.

## 2026-12-16 : hall, plan et lumières

- **Demande** : passer au hall (palier, escalier et hall, une seule pièce
  sur deux niveaux), en commençant par le plan et les lumières.
- **Ce que l'IA a fait** : le hall dans Blender, avec le palier en
  mezzanine, l'escalier et son placard, la porte d'entrée vitrée, la lune
  par la fenêtre du palier, le perron, la lampe de secours et les fils de
  lumière sous les portes ; chaque lumière suit le fusible. Un test du hall
  mesure l'éclairage aux endroits du jeu et fait passer la flaque sous les
  deux portes.
- **Erreurs de l'IA** :
  - un voile gris sur toute l'image : la lune éclairait le brouillard
    au-delà du mur fantôme ; elle n'éclaire plus le brouillard ;
  - les barreaux de la rampe ne faisaient pas d'ombre : le flou des
    lumières directionnelles (réglé à l'import) les effaçait ; ombres nettes
    pour la lune, et barreaux plats, plus larges que la flaque ;
  - la lune tombait sur le mur au lieu des marches : son trajet était
    presque parallèle à la pente de l'escalier ; fenêtre et direction
    déplacées ;
  - le perron n'entrait pas par la vitre de la porte : la collision de la
    porte avait été remplacée par une boîte pleine ; la porte est maintenant
    percée dès Blender ;
  - la lampe de secours, trop rasante, n'éclairait presque pas le sol :
    visée plus bas et plus forte ; les bottes, qui étaient dans le faisceau,
    ont été déplacées ;
  - la flaque ne passait pas sous la porte d'entrée : le jour (5 cm) était
    plus bas que celui des autres portes (6,2 cm), et le paillasson (6 mm)
    la surélevait encore ; jour aligné et paillasson arrêté avant la porte ;
  - les tests du salon restaient bloqués : maintenant que le hall existe, la
    sortie du salon y passait pour de vrai. Les tests coupent le passage de
    pièce et vérifient seulement que la sortie se déclenche.

## 2026-12-16 : hall, le jeu (troisième passage)

- **Demande** : le jeu du hall.
- **Ce que l'IA a fait** : le passage jouable aujourd'hui, le troisième (on
  arrive du salon, la lampe de secours allumée), avec ses trois solutions :
  tourner la lampe, la rebrancher sur le circuit du salon, tirer une botte
  dans le faisceau et s'étirer dans son ombre. Le test du hall joue les
  trois avec les vraies touches (forme humaine, E, saisir, s'étirer).
  Premier et deuxième passages laissés pour quand le palier mènera
  quelque part.
- **Erreurs de l'IA** :
  - la lampe ne tuait pas : par la gauche de la porte, on la traversait avec
    de l'encre à revendre ; plus forte, et visée plus à gauche ;
  - la prise de l'escalier était dans une bande de lune : l'ombre debout qui
    portait la fiche y redevenait flaque ; prise déplacée dans le noir ;
  - la botte saisie ne bougeait pas : les deux bottes se chevauchaient, la
    seconde la bloquait ; bottes écartées ;
  - l'étirement depuis la botte passait sous la porte mais s'arrêtait sur le
    perron, hors de la sortie (trop étroite) ; la sortie couvre le perron ;
  - placée trop au milieu du hall, l'ombre de la botte longeait le mur à côté
    de la porte : il faut la tirer jusque contre le mur du fond (calculé
    avant d'être testé).

## 2026-12-16 : hall, embellissement

- **Demande** : l'embellissement du hall.
- **Ce que l'IA a fait** : des gros plans pour trouver ce qui faisait
  « cheap » (bottes en pavés, manteaux en ovales plats, paillasson blanc
  uni, fenêtre noire, murs nus). Bottes de pluie, manteaux, chapeau,
  paillasson en coco, la nuit par la fenêtre du palier, photos le long de
  l'escalier, console et miroir ; trois images dessinées par script.
- **Erreurs de l'IA** :
  - les nouvelles bottes, arrondies, protégeaient moins bien celui qui les
    tire dans le faisceau : l'ombre debout s'allumait et lâchait la botte.
    Pied rendu plein, et le test tire en deux fois, en se replaçant
    derrière la botte vue de la lampe (ce qu'un joueur ferait) ;
  - une semelle d'abord faite à part serait restée sur place quand on tire
    la botte : elle est dans le même objet ;
  - les premiers manteaux, évasés, ressemblaient à des abat-jour, et tous
    deux à carreaux ; ils tombent droit, et l'un est un caban uni ;
  - le miroir en métal ne montrait que le noir de l'environnement (aucun
    reflet n'est calculé) : un verre gris brillant ;
  - les nuages de la fenêtre faisaient des pavés (bruit agrandi sans
    flou), et le premier paillasson ressemblait à du cuir.

## 2026-12-16 : les pièces accessibles depuis F5

- **Demande** : avant le jardin, les pièces déjà faites n'étaient pas
  accessibles depuis F5 (qui lance la chambre).
- **Ce que l'IA a fait** : touches 1 à 7 pour aller à chaque pièce de la
  maison, dans l'état où on y arrive en jouant (pouvoirs, fusible) ;
  Maj + 1 à 5 pour les anciennes salles de test.
- **Erreurs de l'IA** :
  - les raccourcis manquaient depuis la cuisine : seules les anciennes
    salles de test étaient sur les touches ;
  - toutes les pièces étaient réglées et testées avec l'ombre à l'échelle
    0,2, alors qu'en jouant d'une traite elle grandissait à chaque morceau
    (0,25 au salon et au hall). Choix de l'utilisateur : pas de croissance
    dans la maison, la taille revient dehors ;
  - deux tests échouaient quand la machine était chargée (l'éditeur Godot
    ouvert à côté), sans lien avec le changement : « s'étirer » calcule son
    chemin sur plusieurs images et le test n'attendait pas assez ; la
    touche F1 envoyée par le test n'arrivait qu'après la vérification.
    Attente allongée, touche distribuée tout de suite.
- **Suite** : « quand on exécute, faudrait que ça nettoie avant ». Compris
  comme les tests : au début de `tools/tests/lancer_tests.sh`, on arrête les
  tests Godot restés ouverts (pas l'éditeur), on efface les sondes
  oubliées et les anciens journaux. Le jeu, lui, repartait déjà à neuf.

## 2026-12-16 : jardin, plan et lumières

- **Demande** : passer au jardin.
- **Ce que l'IA a fait** : un nouveau jardin devant la maison, dans son
  propre repère : perron et banc, balançoire, brouette, nain, haie,
  clôture et portillon ; le projecteur solaire sur la façade, allumé par
  la branche, et les éclairs, sur un cycle régulier de 9 s.
- **Erreurs de l'IA** :
  - la sonde mesurait l'éclair entre deux éclats et l'IA a cru l'éclair
    cassé ;
  - le projecteur, d'abord à 3 m, juste au-dessus de la balançoire (2,1 m) :
    l'ombre de la barre tombait hors du jardin ; monté à 4,2 m ;
  - l'arbre, trop près de la caméra, cachait un coin du jardin ;
  - l'éclair, en biais, passait sous l'assise du banc, et ses patins pleins
    (6 cm) bloquaient la flaque : banc-coffre à quatre pieds ;
  - les raccourcis donnaient les pouvoirs sans le morceau : au jardin,
    l'ombre aurait eu la taille du départ, et non celle qu'on a en jouant
    (0,225) ; à cette taille, elle ne passait plus sous le portillon
    (jour de 6,2 cm, porté à 10 cm).

## 2026-12-16 : jardin, le jeu

- **Demande** : le jeu du jardin ; une caméra en travelling, façon Little
  Nightmares ; et lancer les essais sans son et sans fenêtre qui surgit.
- **Ce que l'IA a fait** : une caméra de côté sur un rail, qui suit l'ombre
  le long de l'allée ; un parcours brouette, balançoire, niche, portillon,
  au rythme du projecteur et des éclairs, joué en entier par le test ; les
  essais et captures avec le son coupé et la fenêtre hors de l'écran.
- **Erreurs de l'IA** :
  - le premier parcours supposait une flaque à 1,2 m/s : dehors elle va à
    0,58 m/s ; les noirs ne laissaient que 1,6 m ; cycle porté à 14 s et
    abris rapprochés ;
  - l'ombre des tubes de la balançoire (8 cm) était trop fine pour s'y
    étirer, et la flaque butait contre un pied : portique en bois, un pied
    dans l'ombre de la brouette ;
  - la niche fermée au fond bloquait la flaque devant l'ombre qui continuait
    derrière : niche sur pieds ;
  - derrière la clôture, l'ombre des piquets et de la haie couvrait toute
    la lisière : « s'étirer » mettait 3,7 s à calculer son chemin, plus que
    l'allumage du projecteur ; haie déplacée, fossé au bord de la forêt ;
  - la glissade dure environ 3,5 s : le projecteur s'éteignait en route et
    l'arrêtait ; allumage porté à 4,5 s ;
  - la sonde abandonnait avant la fin du calcul du chemin et faisait croire
    que la glissade ne partait pas.

## 2026-12-16 : jardin, embellissement

- **Demande** : l'embellissement du jardin.
- **Ce que l'IA a fait** : des gros plans le long du travelling pour trouver
  ce qui faisait « cheap » (pelouse verte unie, pas japonais blancs, arbres
  en boules pastel, façade nue, toit de niche qui flotte, volumes nus).
  Textures Poly Haven assombries, fenêtres et volets, gouttière, nain peint,
  feuillage en plusieurs masses, vitre du projecteur qui luit, pluie
  éclairée. Les formes qui jouent n'ont pas bougé ; le test du jardin passe.
- **Erreurs de l'IA** :
  - des flaques noires sur la pelouse ressemblaient à des trous, puis, sous
    l'éclair, à des taches d'ombre : dans un jeu d'ombre, elles mentent sur
    les abris ; retirées ;
  - les textures prises telles quelles (pierre brune, rouille orange, sol de
    forêt clair, façade blanche) brillaient sous l'éclair et même dans le
    noir : copies teintées, plus sombres ;
  - une teinte mise en cache garde l'ancienne couleur : il faut effacer la
    copie dans `blender/textures/teintes/` quand on change la teinte.

## 2026-12-16 : la démo d'une traite, sans le couloir

- **Demande** : faire vraiment un monde, la démo complète et embellie ;
  supprimer le premier couloir (celui du passage par le mur) ; trouver de
  vrais sons, garder ceux de la chambre trouvés à la main, et pouvoir les
  écouter avant qu'ils entrent dans le jeu (pas de sons synthétisés).
- **Ce que l'IA a fait** : un état des lieux des pièces et des sons ; la
  chambre mène maintenant à la cuisine, où l'on arrive par le robinet ; le
  couloir (scènes, script, modèle, test) est retiré, le pouvoir « mur » n'est
  plus donné nulle part dans la maison ; raccourcis 1 à 6. Pour les sons,
  une recherche Freesound (CC0 puis CC-BY) avec trois candidats par son,
  analysés (durée, niveau, attaques) et réunis dans une page d'écoute.
- **À noter** : `tools/blender/couloir.py` reste, car tous les builders y
  prennent leurs outils (boîtes, matériaux, murs percés).

## 2026-12-16 : les premiers vrais sons, choisis à l'écoute

- **Demande** : de vrais sons, écoutés avant d'entrer dans le jeu. Choix :
  l'orage (Framefive), le tonnerre proche (loganzsound), le frigo de la
  cuisine (brytonentertainment), le ventilateur du salon
  (liferecorded_archive), tous CC0.
- **Ce que l'IA a fait** : une clé d'API Freesound rangée hors du dépôt
  (`~/.freesound`), les licences vérifiées par l'API, un outil
  `tools/audio/importer_freesound.py` (télécharge, convertit en .ogg, donne
  la ligne de CREDITS). Le frigo ne ronronne que si la cuisine a le courant,
  le ventilateur que s'il tourne ; la cave et le hall coupent l'ambiance de
  la pièce d'avant ; le tonnerre proche suit les éclats du jardin.
- **Erreurs de l'IA** :
  - la première recherche gardait des sons hors sujet (« ufo landing »,
    coups de poing pour la lampe qui tombe, « wrestling robot ») : exclus,
    recherche relancée ;
  - le script lancé avec `python -I` (isolé) ne voyait plus librosa :
    analyses vides, refaites ;
  - l'écriture .ogg d'un coup plantait sans message et laissait des fichiers
    vides : écriture par morceaux ;
  - `generer_sons.py --help` a lancé le générateur (il n'a pas d'aide) ; il
    a réécrit des fichiers identiques, rien n'a changé.
- **Reste** : les fichiers d'origine (il faut l'autorisation OAuth de
  Freesound, valable 24 h), et les autres sons à choisir dans la page.

## 2026-12-16 : cave, les murs

- **Demande** : régler la question des murs de la cave (une flaque qui tient
  au mur pourrait-elle longer le mur droit ou la cloison de l'escalier,
  au-dessus du faisceau ?).
- **Ce que l'IA a fait** : constaté que monter aux murs dépend du pouvoir
  « mur », que plus rien ne donne dans la maison depuis le retrait du
  couloir : la question se ferme d'elle-même. Une carte de la lumière au sol
  montre que la bande brûle d'un mur à l'autre, sauf l'ombre du ballon.
  `test_cave` le vérifie : la bande brûle aussi près de la cloison, la
  flaque arrive sans le pouvoir, et poussée contre le mur droit ou la
  cloison, elle reste au sol.

## 2026-12-16 : chambre, les façades

- **Demande** : faire les façades de la chambre (façade avant et façade
  droite, notées « laissées ouvertes » dans A_FAIRE).
- **Ce que l'IA a fait** : vérifié avant de construire. Le point datait de la
  maison en L, où l'on voyait la chambre depuis les autres pièces. Avec des
  pièces séparées et un fondu au noir, l'extérieur n'est jamais vu : la
  caméra de jeu, fixe devant la chambre, regarde à travers le mur avant
  « fantôme » (il fait de l'ombre, invisible à la caméra), le mur droit est
  revenu, et l'intro vole dans la pièce. Une capture de la vue de jeu, intro
  coupée, le montre : rien à construire, le point est fermé.
- **Erreur de l'IA** : la première capture tombait pendant l'intro, puis
  pendant la cinématique ; il a fallu couper l'intro pour voir la vraie vue
  de jeu.

## 2026-12-16 : chambre, les textes

- **Demande** : retirer les textes de la chambre (règle « zéro texte »).
- **Ce que l'IA a fait** : plus de titre « La chambre » ni de sous-titre
  « Une ombre s'éveille… » à l'intro ; à la porte, en forme humaine, le son
  du refus remplace « Trop grande pour passer sous la porte… » ; la sortie
  garde son fondu, sans « Tu glisses sous la porte… ». `test_lumiere` place
  l'ombre à la porte dans les deux formes et vérifie qu'aucun texte ne
  s'affiche. L'interface commune (invites de touche, aide, « Espace :
  passer ») reste à décider, et le prologue n'est pas touché.

## 2026-12-17 : interface, zéro texte

- **Demande** : finir la règle « zéro texte » dans l'interface commune à
  toutes les pièces. Choix de l'utilisateur : la touche seule au-dessus des
  objets, grisée si l'action n'est pas possible ; à la mort, retour
  automatique sans écran ; la liste des commandes dans le menu pause.
- **Ce que l'IA a fait** : le HUD ne garde que des touches (E, A, F, P) et
  la barre d'encre de la possession ; plus de verbes, de raisons de refus,
  de bannières, d'aide H ni d'écran de game over. Un refus de
  transformation grise la touche F et joue le son du refus. À la mort,
  après l'explosion, fondu au noir et retour à l'entrée, comme la touche R.
  « Espace : passer » de l'intro devient la touche seule. Le menu pause
  rappelle Échap, 1 à 6 et F1. Les tests vérifient les touches et leur état
  grisé au lieu des textes, et qu'aucun texte n'est visible sous le HUD.
  Une sonde a fait mourir l'ombre dans la bande de la cave : fondu, puis
  retour sur le palier 1,6 s plus tard.
- **Erreur de l'IA** : le test du refus regardait la touche F deux images
  physiques après l'appui, avant que le HUD ne se mette à jour (il le fait
  à l'image d'affichage) ; il attend maintenant deux images d'affichage.

## 2026-12-17 : la fin de la démo

- **Demande** : continuer la démo. Choix de l'utilisateur : lui donner une
  fin. Depuis le retrait des bannières, il ne se passait plus rien sous le
  portillon du jardin (la forêt n'existe pas encore).
- **Ce que l'IA a fait** : deux plans sans texte. La caméra quitte le jeu et
  lève les yeux vers la forêt, où l'œil de la tempête luit entre les arbres ;
  noir ; puis l'œil de face, qui se rapproche, l'orage qui s'éloigne, noir,
  et la démo repart de la chambre, monde remis à zéro. `test_jardin` passe
  sous le portillon et vérifie les deux plans.
- **Erreurs de l'IA** :
  - la caméra de fin ne bougeait pas : les zones de caméra du jardin
    reprenaient la main à chaque image ; elles sont coupées pendant la fin ;
  - un seul mouvement vers l'œil ne marchait pas : vue de biais, le ciel
    (un plan) montrait son bord sous l'éclair, et la lisière, haute de
    11 m, cache l'œil dessiné à 9 m. D'où le second plan, face au ciel, qui
    ne dessine que les derniers mètres avant lui ;
  - un premier réglage laissait flotter des morceaux de cimes coupées devant
    l'œil : la profondeur dessinée est passée de 3,6 à 3 m.

## 2026-12-17 : la cohérence, la chambre mène au palier

- **Demande** : la cohérence du parcours : en sortant de la chambre, on
  arrivait dans la cuisine. Choix de l'utilisateur : tout le parcours prévu,
  pièce par pièce (palier et hall, salle de bain, canalisations).
- **Ce que l'IA a fait** : la première étape. La chambre mène au palier du
  hall ; on descend dans l'ombre (le long du mur du fond, puis l'escalier),
  on découvre le perron qui brûle sous la porte d'entrée, on remonte d'un
  saut par marche et l'on passe sous la porte de la salle de bain, percée,
  qui mène pour l'instant à l'évier de la cuisine. Raccourcis 1 à 7, avec
  le palier. `test_hall` joue les deux passages, `test_monde` vérifie le
  raccord.
- **Erreurs de l'IA** :
  - le test butait en haut de l'escalier, puis au pied : le tapis (8 mm)
    faisait partie de la collision des marches, d'où des marches de 0,208 m,
    plus hautes que le saut, et un rebord en haut ; il n'a plus de
    collision ;
  - la flaque ne montait toujours pas : collée à la contremarche, elle se
    cognait au nez de la marche (1,2 cm en saillie) comme à un plafond ; les
    nez n'ont plus de collision ;
  - dans `test_monde`, la zone de sortie était lue après avoir libéré la
    scène ; dans `test_hall`, le premier saut partait trop loin de la
    marche.
- **L'interrupteur du perron** : à 1,05 m, hors de portée de l'ombre
  (32 cm debout). Choix de l'utilisateur : la touche indique l'action. Au
  pied du mur, la touche E s'affiche à sa hauteur ; la flaque y tend un
  pseudopode, clic, et le perron reste allumé.
- **Reste** : la cinématique du palier, la salle de bain, les canalisations.

## 2026-12-17 : la cinématique du palier

- **Demande** : reprendre le parcours : l'étape suivante, la cinématique du
  palier (en sortant de la chambre, l'œil de la tempête, puis la porte
  d'entrée).
- **Ce que l'IA a fait** : la première fois qu'on arrive de la chambre, au
  ras du palier derrière l'ombre, la fenêtre ; un éclair y révèle l'œil de la
  tempête (le ciel du jardin remplace la vitre peinte, et la fenêtre le garde
  ensuite) ; la caméra s'en approche, puis descend cadrer la porte d'entrée
  et le perron qui brûle dessous. `test_hall` vérifie qu'elle ne joue
  qu'une fois et que tout revient au jeu.
- **Erreurs de l'IA** :
  - la cinématique ne se voyait pas : les zones de caméra du hall
    reprenaient la main (même cause qu'à la fin de la démo) ; `Cinematique`
    les coupe maintenant pendant qu'elle joue ;
  - premier essai : la tempête, posée devant la vitre, cachait les
    croisillons ; la caméra traversait la balustrade en allant vers l'œil ;
    le dernier plan, trop haut, cachait la porte sous le palier. Tout est
    repris : la tempête prend la place de la vitre, la caméra reste sur le
    palier, puis descend dans le hall ;
  - l'ombre restait bloquée 0,2 s après la fin ; elle reprend la main
    pendant que la caméra revient.
- **Pas fait**, du déroulé proposé : la silhouette d'enfant dans l'œil,
  l'ombre collée à la vitre.

## 2026-12-17 : la salle de bain, plan et lumières

- **Demande** : passer à la salle de bain (la buée), en commençant par le
  plan, les caméras et les lumières.
- **Ce que l'IA a fait** : une pièce de 4 × 3,2 m sur le palier, la porte du
  palier à gauche, la baignoire en niche au fond derrière son rideau tiré,
  le lavabo au fond d'une alcôve, sous un toit en rampant percé d'une
  fenêtre de toit. La lune frappe le grand miroir ; son reflet est posé
  comme la lune « vue dans le miroir » (le symétrique de la lune par le plan
  du miroir), qui n'éclaire que par la tache de lune sur le miroir. La bande
  qu'il fait ferme l'entrée de l'alcôve. Deux caméras. Le hall mène à la
  salle de bain, la bonde à l'évier de la cuisine. `test_salle_de_bain`
  vérifie la bande, le noir total, la pénombre et chaque hauteur du chemin.
- **Écart à la conception, à valider** : le rectangle de lumière ne tombe
  pas au pied du meuble mais à l'entrée de l'alcôve. Le calcul montre
  qu'avec un miroir au-dessus du lavabo, le plan cache son propre pied.
- **Erreurs de l'IA** :
  - le reflet, posé derrière le mur, entrait aussi par la fenêtre de toit
    et brûlait l'entrée de la pièce ; une boîte fantôme l'enferme
    maintenant, il ne sort que par le miroir ;
  - le rideau n'avait pas de collision, donc le capteur ne voyait pas son
    ombre : la baignoire n'était pas en noir total. Nouvelle propriété
    `traversable` : il arrête les rayons du capteur, pas l'ombre ;
  - la première bande faisait 0,6 m, assez étroite pour être sautée ; la
    fenêtre de toit, agrandie vers la pièce, la porte à 0,8 m ;
  - la marche du bain faisait au sol une poche de noir total : un second
    endroit où se transformer. Elle est collée au mur.

## 2026-12-17 : la salle de bain, le jeu

- **Demande** : reprendre la salle de bain, l'étape du jeu : l'eau chaude,
  la vapeur, le miroir qui s'embue et la bande qui pâlit en continu.
- **Ce que l'IA a fait** : le mitigeur devient une action en forme humaine,
  depuis la baignoire. L'eau coule du pommeau, la vapeur monte (deux
  volumes de brouillard), le miroir s'embue et le reflet baisse en 5 s, en
  échelle logarithmique pour qu'on le voie pâlir d'un bout à l'autre. La
  douche reste ouverte d'une visite à l'autre. `test_salle_de_bain` fait
  toute la traversée à la manette, et vérifie qu'on ne saute pas la bande
  en courant.
- **Erreurs de l'IA** :
  - réglé au plus juste, le reflet embué laissait la bande à 0,099, à un
    centième du seuil de brûlure ; il descend plus bas (0,088 au plus) ;
  - sa sonde cherchait la pièce sous le nom du niveau : elle a planté sans
    rien dire et a tourné une heure avant d'être arrêtée ;
  - la vapeur ne se voyait pas : dans la pénombre, un brouillard ne reçoit
    presque pas de lumière. Il a fallu lui donner une faible lueur grise ;
    puis le panache était caché derrière le rideau, il passe devant ;
  - le miroir embué, frappé par la lune, faisait une plaque blanche
    éblouissante ; il est terni.
- **Les sons** : quatre candidats Freesound par son, analysés (niveau,
  attaques, régularité pour la boucle) ; choisis à l'écoute par nous :
  robinet n° 2, douche n° 3. Les recherches « faucet turn on » ne
  renvoyaient rien : relancées avec des mots plus simples.

## 2026-12-17 : la salle de bain, le peaufinage

- **Demande** : avant de commiter la salle de bain, peaufiner le décor dans
  Blender, surtout les toilettes (une boîte, un cylindre et un disque).
- **Ce que l'IA a fait** : des toilettes construites par profils
  superposés (une forme d'œuf, plus large devant, à chaque hauteur) : le
  pied, la cuvette, la lunette et l'abattant fermé ; le réservoir arrondi,
  son bouton, l'arrivée d'eau, le porte-rouleau et la balayette. Une
  serviette rayée sur son porte-serviettes, un tapis de bain. Vues de contrôle rapprochées, puis les 16 suites :
  aucun changement de lumière sur le chemin.
- **Choix** : l'abattant reste fermé, pour que la collision n'ait pas de
  trou ; le tapis n'a pas de collision, pour ne pas faire de marche (comme
  le tapis de l'escalier du hall).
- **Défaut relevé par l'IA** : la première serviette n'était qu'une plaque
  plate ; bords arrondis et deux rayures en bas.
- **Remarque de l'utilisateur** : la colonne du fond ressemblait à un frigo
  (un grand bloc clair, deux portes l'une sur l'autre, des poignées en
  barre). Refaite en bois, plus étroite, des portes à cadre et panneau à
  petits boutons, une niche ouverte avec des serviettes roulées au milieu.
  Puis le panier flottait au-dessus des serviettes : posé sur le dessus.

## 2026-12-17 : le storyboard

- **Demande** : l'utilisateur a écrit un storyboard de la démo avec
  ChatGPT (du prologue aux canalisations) et doutait de sa logique et de
  ce que le joueur pouvait comprendre. Comparaison avec ce qui est
  construit, puis quatre décisions :
  - le salon devient une fausse piste au premier passage : on y entre, on
    voit la cuisine allumée derrière l'arche, et sa lumière barre le
    passage ;
  - l'œil de la tempête reste ambigu (monstre ou phare) : plus de
    silhouette d'enfant dedans, le but vient de la poussière du corps
    aspirée vers la tempête, au prologue ;
  - dans les canalisations, la bonne sortie a la lumière chaude de la
    cuisine, les culs-de-sac la lune froide, en filets faibles ;
  - le storyboard va dans `docs/maison_tutoriel.md`, une étape par pièce
    (ce que le joueur voit, comprend, ce qui le pousse à la suite).
- **Réponses aux questions ouvertes du storyboard** : au palier, pas
  d'indice à inventer (la seule porte nouvelle est celle de la salle de
  bain) ; le « feu » du porche est retiré, faute de source expliquée : le
  perron est une lampe.
- **Premier plan refusé** : il manquait le déroulé complet, du prologue au
  jardin. Ajouté avant d'écrire quoi que ce soit.
- **Ce que l'IA a corrigé en route** :
  - le fil sous la porte du salon brûlait (1,5) : baissé à 0,25, il
    faisait encore perdre de l'encre ; à 0,15, pénombre (0,066 au plus) ;
  - le test perdait de l'encre en marchant au-delà de la sortie, vers la
    lampe derrière la porte : l'encre est lue avant que la sortie se
    déclenche ;
  - **un vrai raccourci trouvé par le test** : avec la lumière de l'arche
    à 4, la flaque traversait avec la moitié de son encre et arrivait
    dans la cuisine allumée sans passer par la cave. À 10, elle meurt
    avant, en flaque comme debout, par le fond comme le long du mur.

## 2026-12-18 : la salle de bain, l'embellissement fini

- **Demande** : finir d'embellir la salle de bain : la faïence sur les
  murs, la tempête dans la fenêtre de toit, des gouttes et de la vapeur
  quand la douche coule.
- **Ce que l'IA a fait** : la faïence à mi-hauteur (1,30 m) sur les murs de
  la pièce, avec une frise émaillée bleu-vert, en peau sans collision ; sur
  la vitre de la fenêtre de toit, le ciel animé du hall (nuages en spirale
  autour de l'œil, éclairs), avec de la pluie qui coule sur la vitre ;
  douche ouverte, des filets de vapeur et des gouttes qui glissent sur le
  miroir embué. Tout est du décor : les 16 suites passent sans changement.
- **Ce que l'IA a mal fait** :
  - elle a posé la tempête sans vérifier qu'une caméra la voyait : la
    fenêtre de toit était hors du cadre des deux caméras. Trouvé par une
    sonde qui photographie par chaque caméra ; l'utilisateur a choisi de
    recadrer la caméra de l'alcôve (plus basse, 70°), qui montre
    maintenant fenêtre, miroir et sol d'un regard. La caméra plus basse
    voyait alors un trou noir : le plafond était fantôme. Rendu visible ;
  - les premières gouttes sur la vitre ressemblaient à des étoiles (des
    points brillants) : plus grosses, plus sombres, presque sans éclat ;
  - le flash de l'éclair blanchissait toute la vitre : ramené de 1 à 0,18 ;
  - les filets de vapeur montaient au-dessus du rideau, hors du cadre :
    ils débordent maintenant du rideau et roulent vers la pièce.
- **Remarque de l'utilisateur** : les fenêtres font « image collée ». Le
  ciel qui bouge et la pluie sur la vitre y répondent pour la fenêtre de
  toit ; les autres fenêtres suivront, pièce par pièce.

## 2026-12-18 : les canalisations

- **Demande** : construire les canalisations, entre la bonde de la salle de
  bain et l'évier de la cuisine.
- **Ce que l'IA a fait** : les tuyaux en coupe (builder Blender), deux
  culs-de-sac sous des grilles où tombe la lune, la bonne sortie sous le
  siphon où tombe la lumière chaude de la cuisine, avec le ronron du frigo ;
  la bonde mène maintenant ici, et une suite de tests (`test_canalisations`)
  parcourt tout le réseau.
- **Ce que l'IA a mal fait** :
  - toutes les lumières mesuraient 0 : la grille avait une plaque pleine,
    puis, sans plaque, ses barreaux recevaient un « dessus » plein (le
    traitement des objets fins posés au sol) qui arrêtait la lumière. La
    grille est devenue du décor sans collision ni ombre ;
  - les portées des spots étaient trop courtes pour atteindre le fond du
    tuyau ; une fois rallongées, le siphon brûlait presque (0,125) :
    énergies réglées pour rester dans la pénombre (0,06 à 0,07) ;
  - la pièce était juste en lumière, mais illisible à l'écran (tout noir) :
    un peu d'ambiance, du brouillard éclairé et des ouvertures lumineuses ;
  - le brouillard faisait des halos autour des ouvertures : les spots sont
    rentrés dans les ouvertures (un léger halo reste) ;
  - son test vérifiait d'abord qu'on ne peut pas se redresser juste sous le
    tuyau vertical de l'arrivée, où il y a de la place : le test a été
    déplacé dans le tuyau horizontal.

## 2026-12-18 : les canalisations, l'embellissement

- **Demande** : embellir les canalisations.
- **Ce que l'IA a fait** : la fonte rouillée et le béton de la gaine (deux
  textures CC0 déjà dans le dépôt), des bagues boulonnées aux raccords, un
  fond d'eau qui reflète les filets de lumière, et des gouttes de pluie qui
  tombent des grilles dans le filet de lune (il pleut dehors, comme dans la
  fenêtre de toit de la salle de bain). Tout est du décor : les mesures de
  lumière ne changent pas, les 17 suites passent.
- **Ce que l'IA a mal fait** : elle a nommé une variable `trait`, un mot
  réservé de Godot 4.7 : le script ne se chargeait plus. Renommée.

## 2026-12-18 : les canalisations, plus propres, et l'ombre qui épouse le tuyau

- **Demande** : rendre les canalisations plus jolies (des angles pas
  propres) et que l'ombre s'adapte au tuyau, ni flaque ni humanoïde.
- **Ce que l'IA a fait** : le réseau est modelé d'un seul bloc dans Blender
  (tubes pleins réunis, moins leurs intérieurs, moins la moitié avant, par
  booléens) : les embouchures sont percées, les bouts bouchés, les coudes
  de la montée arrondis. Dans les tuyaux, l'ombre devient un boudin d'encre
  bombé qui remplit le fond, s'étire en coulant et s'incline dans la montée ;
  ses yeux et son halo se tournent vers la caméra. Visuel seulement : pour le
  jeu, c'est toujours la flaque.
- **Remarque de l'utilisateur** : il voulait « littéralement la forme du
  tube », et pouvoir remonter. Le boudin aplati est remplacé par une
  capsule d'encre de la section du tuyau, couchée ou debout ; on monte et on
  descend dans les tuyaux verticaux (`mode_tuyau.gd`).
- **Pendant la correction** : un bouchon plein sous les grilles arrêtait la
  lune (tout mur bloque la lumière) : ce sont les barreaux qui arrêtent
  l'ombre, chacun son objet, la lune au-dessus ; avec cinq barreaux, celui
  du milieu coupait l'axe du spot, il en faut quatre. En montant, le capteur
  mesurait au fond du puits, puis comme sur un mur (0) : il mesure à la
  place de l'encre, le dessus vers la lumière. Les yeux disparaissaient avec
  la flaque cachée (ils en sont les enfants) ; au repos, le boudin se
  tournait face à la caméra (interpolation entre deux sens opposés).
- **Ce que l'IA avait mal fait** : la première version assemblait des
  demi-tubes qui se chevauchaient : la tranche d'un tuyau barrait
  l'embouchure de l'autre, les bouts restaient ouverts, la montée faisait
  des plis. Et elle n'avait pas regardé l'ombre de près : vue de profil,
  la flaque n'était plus qu'un trait, avec un halo qui sortait du tuyau.
- **Pendant la correction** : le halo ne rétrécissait pas (`scaled` met à
  l'échelle selon les axes du monde, il fallait `scaled_local`) ; le disque
  de silhouette, vu par la tranche, faisait un trait clair : masqué dans les
  tuyaux.

## 2026-12-18 : la cuisine, l'arrivée par la bonde et la fenêtre vivante

- **Demande** : reprendre la cuisine : arriver par la bonde (raccord avec
  les canalisations), une fenêtre qui ne fasse plus « image collée », et
  l'utilisateur rappelle qu'il y avait une animation de sortie de l'évier.
- **Ce que l'IA a fait** : l'animation n'existait pas dans le code (la
  conception prévoyait « un petit jaillissement », jamais fait : l'IA avait
  écrit que le passage de pièce habituel en tenait lieu). La flaque jaillit
  maintenant de la bonde, avec des gouttelettes d'encre, et retombe dans le
  bac ; une crépine d'inox sur la bonde. La vitre : le décor peint sans pluie
  posé derrière la vitre (parallaxe), la pluie animée en trois plans dans la
  lueur du perron, gouttes et filets, éclairs.
- **Ce que l'IA a mal fait** :
  - le jet partait pendant le fondu d'arrivée (0,8 s) : invisible. Il attend
    0,5 s, l'ombre cachée dans la bonde ;
  - la première parallaxe, mesurée en absolu, faisait glisser le décor de
    plus d'une fenêtre (caméra haute et de biais) : tout était chaud,
    l'image paraissait retournée. Mesurée par rapport au centre de la vitre ;
  - un paramètre de shader jamais réglé se lit `null` : le test plantait
    (sans se terminer) en le convertissant.
- **Le retour par l'arche** : la conception l'a tranché (la fausse piste du
  salon) : l'arche doit tuer tant que la cuisine est allumée ; après la
  cave, elle est noire et se passe.

## 2026-12-18 : la cuisine, le bras d'ombre qui ouvre le robinet

- **Demande** : une animation cartoon : un bras d'ombre sort de l'évier,
  attrape la poignée du robinet, la tourne, l'eau coule, le bras claque en
  arrière et disparaît. Encre noire, élastique, mouvement secondaire ; ne
  toucher à aucune autre mécanique du personnage, pas de système de
  tentacules global. Proposition d'abord, validée : E en flaque dans le bac.
- **Ce que l'IA a fait** : une poignée de mitigeur à part dans Blender (son
  origine au pivot), un repère au bout du bec ; un script propre à cette
  animation (`scripts/pieces/bras_robinet.gd`) : un tube refait à chaque
  image sur une courbe de Bézier, plus épais à la base, une onde qui le
  parcourt, une gorgée d'encre qui monte, un ressort amorti pour le
  jaillissement, une main à trois doigts qui s'enroulent sur le levier, un
  quart de tour qui résiste puis cède. L'eau part quand la poignée a tourné.
- **Ce que l'IA a mal fait** :
  - le tube était trop fin pour la caméra de la pièce : épaissi ;
  - l'encre éclairée blanchissait sous la suspension (même presque noire) :
    passée en non éclairée, avec un liseré bleu ;
  - le haut du bras restait blanc : c'est le bloom de la cuisine, devant le
    mur très éclairé (vérifié en le coupant). Laissé tel quel, c'est un
    réglage de toute la pièce : à décider par l'utilisateur.

## 2026-12-18 : le robinet, en cinématique d'arrivée

- **Demande** : une cinématique « comme la lampe », et le bras doit sortir
  du robinet : il ouvre le mitigeur, et c'est l'eau qui fait sortir le reste
  de l'ombre.
- **Ce que l'IA a fait** : l'arrivée par l'évier devient cette cinématique
  (la classe `Cinematique` de la chambre et du palier : bandes noires, plans
  rapprochés). Une goutte gonfle au bout du bec, le bras en sort, tourne la
  poignée, rentre ; la caméra recule, le bec se gorge, l'eau chasse l'ombre
  dans le bac. La touche E et le jaillissement par la bonde sont retirés.
  Aux arrivées suivantes, robinet ouvert, l'ombre sort tout de suite.
- **Ce que l'IA a mal fait** :
  - elle avait compris « le bras sort de la flaque, dans le bac » ;
  - à sa sortie du bec, pendant une image, l'ombre se dessinait géante devant la
    caméra. L'IA a d'abord soupçonné les gouttelettes, le halo, la coupure du
    bloom. C'était l'interpolation physique : la goutte de vol de l'ombre
    garde sa taille d'origine tant qu'elle n'a pas volé, et l'interpolation
    partait de là. L'ombre se montre maintenant deux images après sa sortie
    du bec, puis l'interpolation repart de zéro ;
  - le bloom blanchissait le bras en plan rapproché : coupé le temps de la
    cinématique.

## 2026-12-22 : la traversée complète de la démo

- **Demande** : passer à la traversée complète de la démo, les raccords
  entre les pièces, que personne n'avait encore enchaînés.
- **Ce que l'IA a fait** : relevé toutes les sorties des builders (le graphe
  des passages), puis une suite, `test_demo`, qui enchaîne les douze
  arrivées dans l'ordre du jeu, avec l'état qu'aurait le joueur. Elle
  vérifie l'arrivée sur l'entrée, l'abri, les cinématiques jouées une seule
  fois, et que chaque sortie mène à une entrée qui existe. Le seul raccord
  qu'aucune suite ne jouait (de la cave à l'arche, cuisine éteinte) y est
  marché. Une capture de chaque arrivée, regardée une à une.
- **Résultat** : tout passait du premier coup ; aucun raccord cassé.
- **Ce que l'IA a mal fait** : la marche continuait après la sortie franchie,
  et la pièce, passée à la suivante, était libérée sous le test. La marche
  s'arrête à la sortie.
- **Ce qui reste** : jouer la démo à la main, pour le rythme et la
  lisibilité, que le test ne mesure pas.

## 2026-12-22 : la vidéo de la démo, jouée par l'IA

- **Demande** : enregistrer une vidéo complète de l'IA qui joue la démo,
  une vraie partie sans coupe (seulement des touches, aucune téléportation),
  avec le son.
- **Ce que l'IA a fait** : un pilote (`tools/video/pilote_demo.gd`) qui
  appuie sur les touches comme un joueur, avec un plan par passage, et un
  planificateur (`tools/video/navigation.gd`) qui lit la pièce à la grille :
  marches, sauts, chutes, et la lumière reçue en chaque point, pour passer
  à l'ombre. Movie Maker de Godot filme la partie, son compris.
- **Ce que le pilote a trouvé** : à la cuisine, on ne pouvait pas descendre
  du plan de travail sans brûler : la suspension éclaire le sol au pied des
  meubles. `test_cuisine` ne l'avait pas vu, il téléportait l'ombre de la
  plaque à la table. Correction choisie par l'utilisateur : une seconde
  chaise contre le plan, dont le dossier fait l'ombre de la descente.
- **Ce que l'IA a mal fait** :
  - le planificateur passait par-dessus la rambarde du palier (un seul
    rayon passait entre les barreaux) : on lance maintenant tout le corps ;
  - il voyait des sols fantômes à l'intérieur des meubles creux (les rayons
    touchent l'envers des faces) : un point doit être vu d'en haut ;
  - il ignorait les livres tombés (autre couche de collision) et restait
    bloqué derrière dans la chambre : il prend le masque de l'ombre.
  - il validait la partie sans rendu ; filmée, elle mourait à la cuisine.
    Toutes les 7 s, un éclair passe par la fenêtre : trop bref pour brûler,
    il suffit à remettre à plat l'ombre debout, qui lâche le tabouret.
    Le pilote se lève juste après un éclair ;
  - le premier enregistrement, en `.avi`, dépassait 4 Go à mi-partie :
    on filme en `.ogv`.
- **Bug trouvé** : Godot plante (signal 11) quand une action suit de trop
  près un trajet. Contourné par une courte pause, noté dans `A_FAIRE.md`.

## 2026-12-22 : apprendre « s'étirer » et obtenir un pouvoir

**La demande.** Après l'audit de la démo, commencer par l'apprentissage de l'étirement. La partie de la cuisine doit apprendre deux choses : se servir de « s'étirer » en vraies conditions, sans autre choix, et qu'un morceau de soi rend un pouvoir, et qu'il y en aura d'autres.

**Ce que l'IA a mal fait.**
- Elle a proposé de « régler la chaise ou la suspension » pour rendre obligatoire un premier étirement avant le tabouret, sans avoir mesuré. La mesure a montré que la bande entre le plan et la table est dans l'ombre de la table elle-même, et que sous la suspension l'étirement part toujours loin de la lampe : impossible sans une nouvelle lumière.
- Elle a alors proposé un four allumé sous la plaque, accepté, puis l'a essayé dans une sonde avant de le construire : à l'est de la table, il projetait l'ombre de la chaise le long du plan et éclairait le dessous de la table. Elle l'a dit avant de toucher à la pièce, et proposé de garder le tabouret comme premier usage.
- Dans le code : une zone de sortie n'a pas de couche de collision, donc une requête physique ne la voit pas ; le point de reprise, posé au centre de la chaise, tombait dans la lumière qui passe au ras du dossier ; la touche restait affichée après le glissement, parce que l'ombre reste étirée au bout. Trois échecs du test, corrigés.

**La correction.**
- Le premier étirement est celui du tabouret. La touche C paraît au bord de la table dès que l'étirement depuis là mène à la porte de la cave : la leçon, et le signal que le tabouret est bien placé. Critère commun à toutes les pièces : un étirement qui mène à une sortie.
- Une courte cinématique au retour du morceau, puis sa touche vole se ranger en haut à gauche, parmi des emplacements en creux.
- La goutte prise, on reprend au pied de la chaise.


## 2026-12-22 : la remontée vers la salle de bain

**La demande.** Après l'étirement, le point suivant de l'audit : rien ne poussait à remonter à l'étage après la fausse piste du salon.

**Ce que l'IA a constaté.** Le tuyau apparent, censé guider, sortait du mur côté caméra et montait droit, au bord du cadre : sur la capture, une ligne noire à peine visible. Le glouglou n'existait pas.

**La correction.**
- Le tuyau suit la montée de l'escalier, contre le mur, du pied jusqu'à la porte de la salle de bain, plus épais. Sans collision ni ombre : le jeu ne change pas.
- Une boucle sonore positionnée (`Son.poser_boucle`) au pied du tuyau et dans les canalisations, muette tant qu'il n'y a pas de fichier.
- Huit candidats Freesound analysés avec librosa, à faire écouter : le son se choisit à l'oreille, jamais généré.

**À surveiller.** Parallèle à l'escalier, le tuyau pourrait passer pour une rampe ; le glouglou doit lever le doute.

## 22/12 : appliquer le reste de l'audit de la vidéo

**La demande.** Appliquer toutes les corrections issues de l'analyse de la vidéo, les tests après.

**Ce qui a été fait.**
- Progression : ordre du fusible (cuisine → cave → salon) et plan rapproché sur le tableau ; la météo avant la neige à la télé ; un délai avant que l'éclair défasse la forme humaine ; R remet les objets poussés ; la musique s'arrête entre deux pièces.
- Lisibilité : exposition réglée pièce par pièce (rendu seulement, le capteur est analytique) ; touche F qui s'efface ; prologue sans texte.
- Visuel : œil de la tempête désaturé et en couches ; fenêtres du salon, du palier et du soupirail avec parallaxe et pluie (`Piece.poser_vue`) ; vélo refait ; sol propre à la salle de bain ; pluie du jardin inclinée ; anticrénelage.

**Ce que l'IA a mal fait.** La première caméra du tableau, collée au mur droit, montrait surtout le mur ; la seconde, en hauteur, passait à travers le ballon. Placée entre le ballon et le mur, à hauteur d'épaule, elle cadre enfin les trois pictogrammes. La première sonde des fenêtres a aussi raté : les zones de caméra reprenaient la main à chaque image.

**Laissé pour plus tard.** La taille de la flaque à l'écran, le hall, les meubles, le jardin, les animations manquantes : soit à décider ensemble, soit trop gros pour ce passage.


## 22-23/12 : les retours sur la progression

**La demande.** Six problèmes relevés en jouant : un blocage au salon après une mort, un « s'étirer » dont on ne comprend ni l'effet ni l'usage, aucune raison donnée pour éteindre le perron, un fusible qui ne sert qu'une fois, des canalisations à un seul chemin, et aucune piste vers l'eau chaude de la salle de bain. « Pas de traîneur, mais une suite logique : que la situation nous fasse réfléchir. »

**Ce qui a été fait.**
- Salon : la carte des lumières a montré qu'en neige la télé brûle toute la bande entre l'arche et le canapé ; après le zapping, la reprise se fait sous le canapé.
- S'étirer : une démonstration à l'absorption, puis une traînée bleue au sol qui montre en jeu où mène l'ombre portée.
- Le but : un sous-titre à la fin du palier (le mur, pas la solution) ; une cinématique qui suit le câble puis le tuyau la première fois qu'on actionne l'interrupteur.
- Salle de bain : un plan d'entrée (miroir, reflet, vapeur), de la vapeur et un peu de buée dès le départ.
- Canalisations : remplacées par une cinématique en vue subjective, la flaque qui se faufile (tête qui bouge, vision déformée, à-coups).
- Fusible : la prise de l'escalier du hall passe sur le circuit de la cave ; pour remonter de la cave fusible sur la cave, une tirette coupe l'ampoule, en haut de l'escalier, montrée par un plan la première fois que l'ampoule s'allume.

**Ce que l'IA a mal fait.**
- La traînée de la démonstration était presque invisible : couleur et force relevées, caméra rapprochée.
- Le tuyau du hall, en cuivre, restait noir : il est passé en PVC clair.
- Le premier plan de la salle de bain cadrait un mur nu : elle avait deviné les positions au lieu de lire celles du miroir et du reflet.
- La descente était noire : le tube était culé de l'intérieur et ses faces tournées vers l'extérieur.
- Les cinématiques bloquaient les commandes plus longtemps qu'elles ne duraient (11 s pour 10,5) : les commandes sont maintenant rendues à leur fin.
- La tirette, d'abord haut sur le mur et en bois, était invisible : descendue et en porcelaine claire.

**Laissé à décider.** Tourner la lampe ou la botte évitent encore le deuxième aller-retour.


## 23/12 : le hall, encore pas clair ; le son qui ne s'arrêtait pas

**La demande.** Le hall reste confus (la cinématique de l'interrupteur, la lampe de secours, le sous-titre « hors contexte »). Le tuyau le long de l'escalier n'est pas crédible dans une maison : « il faut que le joueur veuille accéder à la cuisine, ne puisse pas, et se dise qu'il peut utiliser le tuyau ». Un son de la descente ne s'arrête jamais.

**Le son.** `Son._en_boucle` mettait en boucle la ressource partagée elle-même. « glisse_flaque », bouclé pour la flaque qui glisse, devenait une boucle infinie à chaque à-coup de la descente, et la suivait dans les pièces suivantes. La boucle se fait maintenant sur une copie.

**Le hall.** Le tuyau est retiré. Les sous-titres deviennent des pensées de l'ombre, liées au but. L'interrupteur mène à la cuisine, puis au salon. Au salon, une pensée fait penser à l'eau. Un plan montre la lampe de secours et ses deux prises, et chaque prise dit son circuit.

**Ce que l'IA a mal fait.** Le premier plan de l'arche était caché par le fauteuil. Le pictogramme de la cave, posé dans le noir, ne pouvait pas se lire : il a fallu le dire dans la touche. Une sonde coupait le placement à l'arrivée et faisait croire à un bug du salon.


## 23/12 : la cuisine en blocs gris, et « s'étirer » refait

**La demande.** Carte validée : construire la cuisine en blocs, avec la vraie lumière et le nouveau « s'étirer » (maintenir et diriger), pour l'essayer avant de refaire les autres pièces.

**Ce qui est fait.** On maintient la touche et on dirige la tête dans une ombre portée ; un fil d'encre la relie à la flaque restée au départ. On relâche : on revient. Au bout, ou passé un jour trop fin, toute la flaque suit. L'ancien étirement reste dans les pièces actuelles.

**Ce que l'IA a mal fait.**
- Sur la carte, le tabouret partait du milieu du faisceau : impossible à atteindre sans mourir. Les mesures étaient justes, mais elle n'avait pas suivi le trajet du joueur. Il part maintenant du noir.
- Premier cadrage : la porte de la cave, le but, était vue par la tranche et cachée par un balai.
- Un test de l'ancienne cuisine passait à une image près : elle a d'abord accusé l'horloge, à tort. Il attendait que l'étiquette existe, pas qu'elle soit écrite.

**Au passage.** Toutes les suites de tests tournent en parallèle : 45 secondes au lieu de plus de 10 minutes.


## 23/12 : le salon refait, avec son décor

**La demande.** La cuisine grise convient. Passer au salon, et cette fois jusqu'au résultat final, décor compris.

**Ce qui est fait.** Le salon retourné comme sur la carte (Blender), l'énigme des trois passages, et le hall en blocs gris pour la jouer jusqu'à la porte d'entrée.

**Ce que l'IA a mal fait.**
- La carte, qu'elle avait calculée, contenait quatre erreurs de jeu : un pouf plus haut que le saut, une poignée hors de portée, un pouf qu'il n'était pas nécessaire de pousser, et une chaîne trop sombre qui permettait de sauter une étape. Elle vérifiait la lumière, pas les gestes du joueur.
- Le nouveau « s'étirer » acceptait n'importe quel noir : on pouvait sortir par la porte d'entrée sans rien résoudre. L'ombre doit maintenant se découper.
- Sur la neige, première image toute blanche ; l'écran de la télé était coupé par le cadre.


## 23/12 : le hall refait, avec son décor

**La demande.** Le salon convient. Passer au décor du hall.

**Ce qui est fait.** Le hall entier (Blender) à la place des blocs gris : entrée, portemanteau, porte de la cave, escalier, palier, et le filet d'eau qui mène de la cave à la salle de bain.

**Ce que l'IA a mal fait.**
- Le filet d'eau a demandé cinq essais. D'abord éclairé à travers les murs (une option du shader), puis invisible, puis caché par la rampe, puis en taches. Une version peinte en rouge a montré que l'endroit était bon et que seule la matière était à revoir.
- La lumière passait autour des portes et en points blancs à travers la façade : il manquait les tasseaux où bute une vraie porte, et l'épaisseur du mur.
- Elle a accusé le perron pour ces points blancs ; c'était la lune.
- En lançant les tests en parallèle, elle avait rendu celui du jardin instable : le calcul de l'étirement dépendait de la charge de la machine. Il se compte maintenant en cases pendant les tests.


## 23/12 : la cave refaite, avec son décor

**La demande.** Le hall convient. Passer à la cave.

**Ce qui est fait.** La cave à sa vraie place, sous le hall : le palier et ses deux portes, le verrou, le tableau aux trois circuits, la tirette. On joue maintenant d'un trait de la cave à la porte d'entrée.

**Ce que l'IA a mal fait.**
- La lune du hall entrait par le soupirail : une tache qui brûle au milieu de la cave, même courant coupé. En réunissant les pièces, leurs lumières se mélangent.
- La flaque glissait sous l'escalier ajouré. Avec des contremarches un peu en retrait, elle se cognait ensuite au rebord des marches.
- Le palier était d'abord filmé dans l'axe : la porte du hall et son verrou se voyaient par la tranche. Même erreur que dans la cuisine grise.
- Le verrou, en métal sombre, ne se voyait pas dans le noir ; il est posé sur une plaque claire.


## 23/12 : la salle de bain refaite, et la maison jouable à la suite

**La demande.** La cave convient. Passer à la salle de bain.

**Ce qui est fait.** La salle de bain à sa place, à l'étage, avec le filet d'eau qui mène du hall à la bonde. La maison refaite se joue maintenant à la suite, de la chambre à la porte d'entrée ; seule la cuisine est encore en blocs gris.

**Ce que l'IA a mal fait.**
- Sur la carte, la pièce tenait dans 4 m. En la construisant, la baignoire et le reflet se touchaient : le lavabo dépasse d'un mètre.
- Le siphon qui fuit, d'où part toute l'idée, était caché derrière un angle de mur. Il est passé de l'autre côté du meuble.
- Le coin de la porte était aussi noir que la baignoire : on pouvait s'y redresser tout de suite. Une lampe déplacée d'un mètre a suffi, au deuxième essai.
- Les lampes du dehors passaient sous les murs, en liserés orange.


## 23/12 : la fuite et la douche, reprises après l'essai

**La demande.** « Le filet a une physique bizarre » ; « pas à un moment on se dit qu'il faut allumer l'eau ». Une vraie fuite, qui n'apparaît pas tout de suite pour laisser analyser le hall ; et tout doit venir de la douche.

**Ce qui est fait.** L'eau ne vient qu'une fois les deux portes du hall vues. Elle suit les joints et les lames, goutte de marche en marche. Dans la salle de bain, on voit la douche dès l'entrée, et une bouffée de vapeur montre la solution en petit.

**Ce que l'IA a mal fait.**
- La première fuite ressemblait à une corde, et le robinet était caché derrière le rideau. Le premier plan montrait le but, jamais le moyen.
- Elle a fait geler puis redémarrer le PC : plusieurs Godot à la fois, sans limite d'images. Elle a d'abord dit l'eau « peu suspecte », en ne regardant que son poids. Des essais courts, un par un, ont désigné les gouttes ; refaites en simples billes, plus de blocage. La cause exacte reste inconnue.
- Elle avait promis d'arrêter les prises de vue au moindre ralentissement, puis en avait enchaîné trois dans une même commande : deux sont parties après l'alerte.
- Une bouffée trop forte laissait traverser le reflet : le test l'a vu.


## 23/12 : la cuisine refaite, avec son décor

**La demande.** Passer au décor de la cuisine.

**Ce qui est fait.** Les blocs gris du prototype sont remplacés par une vraie cuisine : évier sous la fenêtre, frigo, tonneau-tabouret, buffet. Le jeu, validé en gris, n'a pas changé d'un centimètre. Toute la maison refaite a maintenant son décor.

**Ce que l'IA a mal fait.**
- Le frigo, blanc à 60 cm de sa lampe, brûlait toute l'image. Il est plus sombre, et l'image s'adapte à l'ouverture.
- En réutilisant l'ancienne cuisine, elle avait laissé une corbeille flotter dans le vide, là où le plan de travail s'arrête désormais.
- De petits objets portaient la texture du carrelage mural.


## 23/12 : du lavabo à l'évier, sans chargement

**La demande.** Fusionner l'animation du robinet, qui plaît, avec celle du tuyau, sans écran de chargement.

**Ce qui est fait.** L'ombre coule dans la bonde, la caméra la suit, on rampe dans le tuyau, et le flash de la sortie s'ouvre sur le robinet de la cuisine. La cuisine se charge pendant qu'on rampe ; la bascule, 0,4 s sur ce PC, est cachée par le flash.

**Ce que l'IA a mal fait.**
- Recommencer la cuisine (R) rejouait toute la cinématique : vu en relisant le code.
- Aux premières images, l'ombre disparaissait avant que la caméra arrive, l'eau brillait comme un néon et le halo du joueur dessinait une assiette sur le meuble. Rien de cela ne se voyait dans les tests.
- Ses essais ont écrasé leurs propres chronos : la première prise de vue n'a rien prouvé sur la fluidité, il a fallu la refaire.


## 23/12 : les nouvelles pièces entrent dans le jeu

**La demande.** Remplacer les anciennes pièces par les nouvelles, sans rien supprimer pour l'instant.

**Ce qui est fait.** On joue de la chambre au jardin par la maison refaite. Un test traverse tout le parcours en changeant vraiment de scène, et appuie sur R à chaque étape de la maison.

**Ce que l'IA a mal fait.**
- « S'étirer » était actif dès la sortie de la chambre, alors qu'on l'apprend dans la cuisine : un reste des essais de la maison seule, resté invisible tant que les pièces n'étaient pas dans le vrai parcours.
- Elle avait inventé pour les prototypes un passage de pièce à part, en double de celui du jeu : il a fallu le retirer.


## 23/12 : le premier essai du parcours refait

**La demande.** « On ne sait pas pourquoi l'eau arrive, ce n'est pas évident pour la buée ; la cuisine, je n'ai pas compris comment faire, et on n'obtient pas le pouvoir. »

**Ce qui est fait.** La fuite commence par sa cause : le tonnerre, puis le tuyau de la douche qui lâche. Le nuage, le miroir qui se voile et la lumière qui pâlit tiennent dans une seule image. Dans la cuisine, l'ombre pose les mains sur ce qu'elle pousse, un double montre comment s'étirer, et la touche apparaît à l'écran.

**Ce que l'IA a mal fait.**
- Le pouvoir était bien donné, mais sans rien à l'écran : les tests passaient, le joueur ne pouvait pas le savoir.
- Elle montrait l'eau qui descend sans jamais montrer d'où elle vient.
- Le premier miroir embué était si blanc qu'on aurait dit une lampe, et le nuage s'arrêtait à mi-chemin.


## 23/12 : l'eau, le pouvoir et le salon, avec les idées du joueur

**La demande.** « Pourquoi la vanne explose ? » L'eau serait coupée au début ; devant le perron, on verrait la poussière du corps, on essaierait d'ouvrir la porte, et à la place on mettrait l'eau. Dans la cuisine, gagner un morceau de nous par une petite énigme, avec une pensée en dessin d'enfant, puis un vrai apprentissage avant la sortie. Au salon : « j'ai pas compris ce qu'il fallait faire. »

**Ce qui est fait.** Les trois. Le coup de tonnerre est retiré : c'est nous qui ouvrons l'eau, en essayant de sortir. Le salon passe de trois passages au fusible à un seul.

**Ce que l'IA a mal fait.**
- Sa première correction de l'eau, le tonnerre, montrait une cause qui n'en était pas une.
- Elle a d'abord fait la poussière en confettis carrés, et une bulle dont les coins dépassaient.
- Dans son premier tracé de la cuisine, l'ombre du bidon se fondait dans celle du frigo : on ne pouvait pas s'y étirer. Le test l'a montré.
- Elle a lancé des tests sans vérifier que l'éditeur Godot était fermé.


## 24/12 : le salon, deux allers-retours et quatre chaînes

**La demande.** Après l'essai : le premier déplacement du fusible ne sert à rien, seules deux chaînes comptent. Le joueur veut que les autres chaînes corsent l'énigme, et un aller-retour obligé, « deux pièces éteintes précisément ».

**Ce qui est fait.** On va d'abord au salon. Pour ouvrir sa porte, il faut l'entrée et le salon éteints, donc le fusible sur la cave ; pour sortir, il faut la télé, donc le fusible sur le salon. Le film est fort mais se coupe, la météo est fixe mais trop pâle, la neige est la bonne.

**Ce que l'IA a mal fait.**
- Elle avait promis que l'ombre de la météo tomberait à côté de la porte, sans l'avoir calculé : c'est impossible avec cette disposition.
- Le film laissait sortir : une ombre dont la lumière baissait portait encore la flaque. Le test l'a montré.
- À l'écran, la nuit du film était presque aussi claire que le jour, car l'image s'adaptait trop.


## 24/12 : l'arrivée d'eau, un seul geste

**La demande.** « Je comprends pas trop pourquoi il change avec la poignée. » Et mettre le personnage en flaque.

**Ce qui est fait.** La flaque veut la poignée, trop haute. Elle se hisse à la vanne, qui cède sous son poids.

**Ce que l'IA a mal fait.**
- Son premier plan enchaînait cinq causes (la poussière, la poignée, la lumière, la brûlure, la vanne) : on ne savait plus laquelle amenait l'eau.
- À la chute, elle a réutilisé un effet qui faisait un grand disque noir et tachait les bottes.


## 24/12 : la salle de bain, un petit miroir pour comprendre

**La demande.** « Toujours un problème de compréhension sur l'idée de la buée. » Un dessin, mais sans donner la solution ; plutôt un autre miroir qui montre que ça marche.

**Ce qui est fait.** Un petit miroir de rasage, que la fuite voile par moments : son rond de lumière s'éteint, puis revient. La bulle ne dessine que le problème.

**Ce que l'IA a mal fait.**
- Sa version d'avant faisait pâlir le grand reflet lui-même : c'était la solution, montrée d'avance.
- Son petit reflet était d'abord si fort qu'il tuait, et le miroir embué restait noir à l'image.

## 24/12 : de la cuisine à la cave, on se croyait téléporté

**La demande.** « J'ai l'impression qu'on se téléporte, vu que la seule porte qu'on voit dans la cave, c'est celle du hall. »

**Ce qui est fait.** La caméra du palier montre les deux portes face à face. À la première arrivée, un court plan : la flaque sort de sous la porte de la cuisine, puis on voit le verrou de celle du hall.

**Ce que l'IA a mal fait.**
- Sa caméra filmait à travers le mur de la cuisine : le jeu cachait ce mur et sa porte pour voir quelque chose.
- Son test disait « la porte du hall est fermée » pendant le nouveau plan, commandes bloquées : il passait sans rien vérifier.

## 24/12 : la cuisine, buter, réfléchir, essayer

**La demande.** « Les dessins ne sont pas super clairs, fais-les en plusieurs étapes, montre le personnage confronté au problème en animation, avant et après penser. »

**Ce qui est fait.** Le frigo ouvert, la vraie flaque bute sous la porte du placard. Elle réfléchit en trois dessins, puis s'étire un peu dans l'ombre du bidon et revient. Le morceau du buffet a son propre dessin : le bras trop court pour le frigo.

**Ce que l'IA a mal fait.**
- Son premier dessin arrivait sur le buffet, loin du placard : on voyait la réponse avant la question.
- Sa première version montrait la flaque arrêtée par la lumière, alors que c'est la porte qui est trop basse.
- La bulle cachait la flaque qui réfléchit.

## 24/12 : le jardin, où aller et quoi faire

**La demande.** « Le jardin, j'ai pas compris » : où aller, quoi faire.

**Ce qui est fait.** Un plan montre le portillon, puis la branche qui déclenche le projecteur. Un seul danger au lieu de deux. La même touche que dans la maison.

**Ce que l'IA a mal fait.**
- Elle avait changé la commande « s'étirer » dans la maison et oublié le jardin.
- Projecteur éteint, l'écran était presque noir : ses tests passaient, mais elle n'avait pas regardé l'image.
- Son premier test échouait en visant de biais : en poussant tout droit, un joueur restait coincé contre le pied de la balançoire.

## 24/12 : « s'étirer », pourquoi pas en flaque ?

**La demande.** Le pouvoir n'est ni évident ni visuel : « on pourrait penser : pourquoi j'y arrive pas en flaque classique ? »

**Ce qui est fait.** Dans la cuisine, un balai remplace le bidon. Son ombre est trop mince pour la flaque : entière, elle brûle ; étirée, elle tient. Le corps se vide, une main tire le fil, la caméra s'approche.

**Ce que l'IA a mal fait.**
- La remarque était juste : la flaque passait partout à pied, sans une brûlure dans la cuisine. Les tests vérifiaient que s'étirer marche, jamais que c'est utile.
- Elle avait dessiné une main et un fil sans regarder de la caméra du joueur : ils faisaient quelques pixels.
- En rapprochant la caméra, elle avait changé le sens des touches en plein étirement. Le test du jardin l'a montré.
- L'indice ne s'allumait qu'à certains endroits de l'abri, à un centimètre près.

## 24/12 : une seule touche, et la main qui saisit

**La demande.** Après avoir joué toute la maison : « le pouvoir étirer est difficile à utiliser (surtout le clavier pour la diagonale) », et l'idée de Shikamaru, dans Naruto, dont l'ombre attrape les autres.

**Ce qui est fait.** Une seule touche suffit pour suivre une ombre en biais. La main étirée saisit un objet par son ombre, et il copie nos gestes.

**Ce que l'IA a mal fait.**
- Elle a d'abord guidé la main au plus près de la touche : elle se coinçait dans les coins de l'abri, et la flaque se reformait là.
- Elle avait posé le seau sur le chemin du tonneau, puis sur celui de la descente de l'évier. Les tests l'ont montré.
- Derrière la porte de la cave, il manquait un sol : passé tout juste, on tombait dans le vide. Le défaut existait déjà avant le seau.

## 24/12 : le seau remplace le tonneau

**La demande.** « oui remplace le tonneau par le seau ».

**Ce qui est fait.** Le seau est rangé dans le placard où l'on apprend à s'étirer. L'ombre le pousse dehors, puis on le saisit de loin par son ombre pour ouvrir la sortie.

**Ce que l'IA a mal fait.**
- Elle avait proposé le remplacement sans voir que le placard serait vide : plus aucune raison d'y aller.
- Sous le seau, la main croyait passer sous une porte, et la flaque se reformait juste derrière lui.
- Le seau était trop mince : il fallait le poser au centimètre près.

## 24/12 : au salon, la main grimpe aux murs

**La demande.** « On a besoin au final que de deux chaînes, c'est dommage », et plus de verticalité dans le puzzle.

**Ce qui est fait.** L'ombre du fauteuil grimpe sur la bibliothèque quand la lumière vient du bas de l'écran. La main étirée monte dedans et fait tomber l'antenne : c'est comme ça qu'on obtient la neige. Les hauteurs ont été mesurées dans le jeu avant de proposer l'énigme.

**Ce que l'IA a mal fait.**
- Elle avait supposé qu'on atteindrait le fauteuil pendant une scène de nuit : on y brûlait. Un calcul du chemin le moins coûteux a donné la place d'un meuble relais, la malle.
- La main se bloquait entre deux rangées de livres, puis dérivait de 75 cm sur le côté parce que la caméra est de biais.
- Au premier rendu, le halo de la main restait à plat, et le feu du dessin animé éclairait en bleu.

## 24/12 : les dessins de la flaque

**La demande.** « Les dessins d'explication sont assez moches, il faudrait aussi des dessins de situation avant le pouvoir. »

**Ce qui est fait.** Douze dessins à l'encre, dont six qui montrent le problème quand on bute, sans la solution. Le fond est la vraie pièce, rendue puis encrée, pour qu'on la reconnaisse. L'idée ne vient que si l'on reste bloqué.

**Ce que l'IA a mal fait.**
- Les anciens dessins étaient des schémas : la flaque n'y ressemblait pas à la vraie, ni la pièce.
- Plusieurs premiers cadrages coupaient l'essentiel : l'antenne, les pieds, le miroir.
- Le dessin du pouf ne serait jamais apparu : il attendait qu'on monte dessus, alors qu'en pleine lumière on ne peut même pas se redresser à côté. Le test l'a montré.
- Dans le dessin du hall, la flaque traversait la lumière sans brûler : le contraire de la règle du jeu.

## 24/12 : le jardin

**La demande.** « Le jardin est vraiment moche, un petit coup de Blender, et le toit de la niche est à l'envers. »

**Ce qui est fait.** Tout le décor est refait par script : feuillages, herbe, forêt, façade, palissade, niche, brouette. Et la balançoire a des pieds si fins que leur ombre oblige à s'étirer.

**Ce que l'IA a mal fait.**
- Le toit de la niche était à l'envers depuis le 16/12 : un signe d'angle, jamais remarqué sur les captures. Un test le vérifie maintenant.
- Le nouveau feuillage est d'abord sorti tacheté de noir : les petites faces étaient tournées vers l'intérieur.
- Les sapins cachaient l'œil de la tempête, le seul repère qui dit où aller.
- Une vieille cale invisible au pied de la balançoire bloquait la main, une fois les pieds amincis.

## 24/12 : le portemanteau infranchissable

**La demande.** « J'arrive pas à passer le portemanteau. »

**Ce qui est fait.** On peut s'étirer de partout dans l'ombre du portemanteau, jusqu'au pied de la porte d'entrée. À la télé, le film a maintenant un vrai noir entre deux scènes : c'est le moment de monter sur le pouf.

**Ce que l'IA a mal fait.**
- Le test s'étirait toujours depuis le même point, au pied du portemanteau. Un joueur suit l'ombre jusqu'à la porte, et là la touche ne faisait rien. Deux causes : un mur ne comptait pas comme un bord d'ombre, et la lune passait avant la télé.
- Elle avait d'abord accusé un manque d'abri sur le trajet et proposé un meuble de plus. La mesure à pied a montré que c'était faux.
- Sa première correction ouvrait un raccourci : sur le film, on sortait sans faire tomber l'antenne. Le test des autres chaînes, étendu au pied de la porte, l'a attrapé.
- Sa nouvelle règle du mur laissait aussi s'étirer dans le grand noir du frigo. Les tests de la cuisine l'ont vu : elle ne vaut plus que pour une ombre étroite.

## 24/12 : la flaque réfléchit

**La demande.** « Il faudrait plus voir le fait que l'ombre réfléchit, façon cartoon. »

**Ce qui est fait.** Avant chaque dessin, un petit buste d'encre sort de la vraie flaque. Elle s'écrase et secoue la tête, met la main sous le menton, et un gribouillis tourne au-dessus d'elle : la feuille en sort. Après un problème, le gribouillis lui retombe dessus et elle soupire. Après une idée, il éclate en étoile et elle saute.

**Ce que l'IA a mal fait.** Au premier rendu, elle était trop petite, la main lui cachait un œil, et l'étoile lui tombait sur le visage.

## 24/12 : une chaîne, un besoin

**La demande.** « Les chaînes de la télé sont inutilisées en majorité. »

**Ce qui est fait.** Film : on monte sur le pouf dans ses noirs. Dessin animé : son feu ne bouge pas, on y tire le fauteuil par son ombre. Météo : le soleil monte l'ombre jusqu'à l'antenne. Neige : elle éclaire la sortie. Une seule règle suffit : quand la lumière bouge, l'ombre se dérobe sous la main.

**Ce que l'IA a mal fait.**
- Elle avait écrit elle-même que le dessin animé était « facultatif », sans voir que c'était le défaut.
- Première version : un robot qui réappuie sans cesse gagnait encore 60 cm en 20 s. La main saisissait dès la première image, avant de savoir si la lumière était calme.

## 24/12 : le fusible, trois positions utiles

**La demande.** « La troisième position du fusible ne sert à rien. »

**Ce qui est fait.** Sur la cave, une lampe de chantier posée au sol éclaire la porte du hall par en dessous. L'ombre d'un poteau de l'escalier y monte jusqu'au verrou, trop haut pour l'atteindre debout : la main la suit et ouvre. La cordelette disparaît.

**Ce que l'IA a mal fait.**
- Son premier plan, déjà validé, supposait que l'ampoule du plafond pouvait éclairer le verrou. Mesuré avant de construire : faux, il manquait 1,10 m. Elle a dû proposer un autre plan.
- Le test du retour à pied annonçait une encre pleine : il ne regardait qu'aux arrêts. L'ombre mourait en route et réapparaissait au palier. Suivie image par image, la mort s'est vue, et une grande caisse a été ajoutée pour faire de l'ombre.
- Rien ne disait au joueur qu'on pouvait s'étirer au pied de la porte. Vu seulement sur les images.

## 24/12 : essayer de casser le jeu

**La demande.** « Essaie de casser le jeu : sauter des étapes, faire buguer avec l'étirement. Parfois je m'étire, j'arrive, je lâche, et ça me remet à ma place de départ. »

**Ce qui est fait.** Un robot appuie au hasard sur les touches et signale les chutes, les murs traversés, les blocages (`tools/tests/singe.gd`). Un autre joue la démo entière sans tricher (`tools/video/pilote_demo.gd`). Corrigés :
- Lâcher la touche là où toute la flaque tient sans brûler : elle y reste.
- Le salon ne pouvait pas être fini : une fois la chaîne changée, on mourait entre la malle et le fauteuil. Des livres tombés font des abris.
- On sortait de la cuisine par la fenêtre, dans le vide. Les vitres sont solides.
- Coincée sous un meuble, la flaque traversait le plancher et tombait sans fin.
- Sous la porte d'entrée, elle se reformait dans l'épaisseur du bois.
- Mourir la main contre la porte de la cave faisait passer de l'autre côté.
- Repartir par la bonde effaçait tout ce qu'on avait fait dans la maison.
- Prise dans un mur, elle y restait : elle revient à sa dernière place libre.

**Ce que l'IA a mal fait.**
- Le salon infaisable venait d'elle (« une chaîne, un besoin »). Ses tests posaient l'ombre derrière le fauteuil avant de changer de chaîne : personne ne faisait le trajet.
- Sur la neige, un test disait « on y arrive, encre pleine » : l'ombre mourait en route et réapparaissait au bon endroit. Le même piège que dans la cave, le même jour. Le test compte maintenant les morts.
- Sa première protection contre les chutes bloquait la flaque sous la porte d'entrée. Seule la suite complète l'a vu.

## 24/12 : le hall plus lisible

**La demande.** Après l'audit de la vidéo par ChatGPT : caméra plus proche qui suit la flaque, décor lisible dans le noir, sans toucher à la lumière qui brûle ni aux énigmes.

**Ce qui est fait.** La caméra du hall est plus basse et plus proche, et suit la flaque sans perdre la porte d'entrée. La lueur bleue générale est plus forte dans le hall et l'escalier : l'image presque noire passe d'environ 70 % à 11 %. Le capteur ne la voit pas. Avant/après validé d'abord sur un essai à part : `docs/screens/2026-12-24_hall_avant_apres.jpg`.

**Ce que l'IA a mal fait.** Son premier cadrage perdait la fenêtre de la porte d'entrée, le but du joueur, et la nuit devenait trop claire.

## 24/12 : où mène la bonde

**La demande.** Toujours d'après l'audit : rien ne disait que la flaque peut passer par la bonde, ni où l'on arrive. Un court dessin d'elle qui coule dans le tuyau et ressort au robinet.

**Ce qui est fait.** Une feuille à l'encre de plus, la maison en coupe : les vrais meubles de la salle de bain et de la cuisine, tranchés dans Blender, l'un au-dessus de l'autre. Le tuyau et la flaque sont dessinés en jeu. Il se joue après l'ouverture de l'eau chaude.

**Ce que l'IA a mal fait.** Le tuyau avait la même couleur que le plancher tranché : on le perdait en plein milieu du trajet.

## 24/12 : moins de halo au frigo

**La demande.** Suite de l'audit : le frigo ouvert éblouit, on ne voit pas l'ombre du balai. Sans toucher à la lumière qui brûle.

**Ce qui est fait.** Seule l'image change, frigo ouvert : le presque blanc passe de 5,2 % à 3,1 % de l'image, le noir reste à 30 %. Avant/après validé d'abord sur un essai à part : `docs/screens/2026-12-24_cuisine_frigo_avant_apres.jpg`.

**Ce que l'IA a mal fait.** Ses premiers réglages baissaient l'éclat mais noircissaient la pièce (45 % de noir). L'ombre du balai, elle, n'est pas plus noire : à vérifier avec un nouveau joueur.

## 24/12 : le jardin devient un examen

**La demande.** L'audit y voyait une promenade : deux étirements, deux attentes, une pelouse vide.

**Ce qui est fait.** Une brouette à tirer debout dans son ombre, un chariot d'enfant à rouler par son ombre jusque devant le portillon fermé. D'abord un prototype gris, joué aux touches de bout en bout ; puis le décor.

**Ce que l'IA a mal fait.**
- Dans le premier décor, la brouette ne faisait d'ombre qu'à l'écran : on brûlait dessous. Rejouer l'énigme l'a montré.
- Son château de sable ressemblait à des beignets.
- Elle a trouvé un moyen de se passer de la brouette ; il est gardé, décidé ensemble.

## 25/12 : une fin qui dit où va le corps

**La demande.** L'audit trouvait la fin abrupte : on passait le portillon, on voyait l'œil, noir.

**Ce qui est fait.** À la lisière, la flaque retrouve son corps en poussière. Il se défait et file dans l'œil de la tempête. `docs/screens/2026-12-25_jardin_fin.jpg`.

**Ce que l'IA a mal fait.**
- Dans sa première image, un buisson cachait tout ; dans la deuxième, la caméra était derrière les planches du portillon.
- Le corps ressemblait à quatre boules empilées, puis à un pictogramme.

## 25/12 : la fenêtre du salon donne sur le vrai jardin

**La demande.** Les fenêtres faisaient « image collée ».

**Ce qui est fait.** Le vrai jardin du jeu est photographié en plans séparés (`tools/textures/vues_fenetres.gd`) : la forêt et l'orage, le jardin, la lanterne. Ils glissent l'un devant l'autre quand la caméra bouge. Avant/après : `docs/screens/2026-12-25_salon_fenetre_avant_apres.jpg`.

**Ce que l'IA a mal fait.**
- L'ancienne vue avait déjà de la profondeur et de la pluie : elle avait soigné l'effet, pas l'image, des arbres en forme de sucettes.
- Première version : un ciel noir, puis une clôture bordée de blanc.
- Le palier (même jour) : son image était trop petite pour la vitre, ses bords s'étiraient en bandes. On y voit maintenant la forêt et l'œil de la tempête, qui tourne : `docs/screens/2026-12-25_palier_fenetre.jpg`.
- La porte d'entrée (même jour) : quatre carreaux jaunes unis, devenus un verre martelé. On devine la lampe du perron, la pluie coule derrière, on ne voit rien dehors : `docs/screens/2026-12-25_hall_vitre_porte.jpg`.
- Le soupirail de la cave (même jour) : une forte lumière entrait d'un dehors tout noir. On y voit maintenant la lampe du perron, qui s'éteint avec son circuit : `docs/screens/2026-12-25_cave_soupirail.jpg`. La première était minuscule et semblait éteinte.

## 25/12 : premier retour extérieur (Emilie)

**La demande.** Trop lent dans les grandes pièces ; à la télé, la caméra montre le seau puis l'ombre, un seul plan suffirait ; il manque des indications à certains endroits, il y en a trop à d'autres.

**Ce qui est fait.**
- Au hall, au salon et au jardin, on va 1,4 fois plus vite à l'ombre. À la lumière qui brûle, rien ne change : les traversées dangereuses durent autant.
- Au jardin, le noir passe de 8 à 5,4 s, pour ne pas ouvrir un raccourci.
- Télé sur la neige : un seul plan dans le hall, le seau du portemanteau et le début de son ombre.

**Ce que l'IA a mal fait.** À 1,5 au jardin, courir de la brouette à la niche laissait en vie : rejouer les raccourcis l'a montré.

## 25/12 : une équipe pour casser le jeu

**La demande.** Après le singe, d'autres robots du même genre, avec des noms drôles : la gruge (triche), le relou (peut-on toujours finir ?), moufles (maladroit), l'insomnie (tourne en boucle), la belle-mère (compare les images). Mode d'emploi : `tools/tests/LISEZMOI.md`.

**Ce qu'ils ont trouvé au salon.**
- Le relou : en tirant le pouf vers soi, le dos contre un meuble, le pouf rentrait dans l'ombre et la coinçait pour de bon. Ce qu'on tire s'arrête maintenant avec elle, dans toutes les pièces.
- La gruge : en sautant du sol, on attrapait l'écharpe sans le pouf. Il faut maintenant avoir les pieds posés en hauteur.

**Ce que l'IA a mal fait.**
- La gruge annonçait « aucun raccourci » alors que ses gestes n'atteignaient ni l'antenne ni la sortie : elle joue maintenant la vraie solution d'abord, pour prouver qu'elle sait faire.
- L'insomnie a crié à la fuite de mémoire : c'était elle qui oubliait de fermer une pièce.
- La belle-mère photographiait la salle de bain en pleine cinématique et prenait l'ondulation de la flaque pour un changement. Douze photos de référence maintenant (`tools/tests/photos/`), et elle voit bien un pouf effacé.

**À surveiller.** Moufles meurt 5 fois en 6 parties, toujours sur le trajet vers le portemanteau, télé sur la neige.

## 25/12 : les robots à la cuisine

**La demande.** Apprendre la cuisine à la gruge, au relou et à moufles.

**Ce qu'ils ont trouvé.** À l'abri du balai, sur une petite zone (environ une place sur dix), la main étirée glissait vers la porte du frigo et s'y coinçait, alors que l'ombre continuait. Le chemin qui la guide se recalcule maintenant de l'endroit où elle bute : plus aucune place ne la bloque. Ça vaut pour tous les étirements du jeu.

**Ce que l'IA a mal fait.** Elle a d'abord cru que mourir cassait l'étirement : les échecs venaient tous après une mort. En mesurant, c'était seulement la place où l'on se remet, à 3 cm près.

Elle a aussi annoncé un piège avec le banc près du balai : c'était encore ce défaut de la main, et il a disparu avec lui.

**Le seau.** Tiré au hasard puis lâché, on ne pouvait plus le reprendre : cinq essais sur cinq finissaient par R. Il ne glisse plus que droit vers la lumière, comme le fauteuil du salon. L'IA lui avait d'abord donné 40 cm de course : l'ombre touchait la porte, mais la main ne passait plus. À 28 cm, tiré à fond, il est toujours bien placé.

## 25/12 : les robots au jardin

**La demande.** Apprendre le jardin à la gruge, au relou et à moufles.

**Ce qu'ils ont trouvé.**
- La gruge : on va à la niche sans toucher à la brouette ni à la balançoire. Dans le noir, on longe la clôture de droite d'abri en abri (l'ombre près de la porte, celle du tronc, celle de la poutre), en 61 s. Fermé, voir plus bas.
- Moufles : un avertissement dans « s'étirer », quand la main ressort d'un passage étroit du côté où elle est entrée. Sans effet à l'écran, corrigé.
- Le relou : 16 états différents, il finit toujours, sans jamais recommencer la pièce.

**Ce que l'IA a mal fait.** Elle avait réglé la durée du noir pour qu'on ne puisse pas courir de la brouette à la niche, sans regarder les autres ombres du jardin. Et le relou a d'abord crié au piège parce qu'il voulait finir de tirer une brouette déjà assez avancée.

**Les raccourcis fermés.** L'arbre est contre la palissade, près de la façade ; les sièges de la balançoire pendent à une seule corde, de chant ; ses tubes sont plus fins ; le ballon est plus loin de la brouette. En rejouant, la gruge a trouvé pire : la main étirée passait entre les piquets de la clôture, et on sortait sans le chariot. Une planche pleine court maintenant au pied, sauf au portillon. Il ne reste que l'ombre d'un tube, où il faudrait s'arrêter au centimètre près.

**L'insomnie, une heure.** 500 tours des cinq scènes, soit 2 500 chargements, en appuyant sur tout : aucun plantage, aucune erreur de script, aucun nœud oublié. La mémoire passe de 241 à 257 Mo, environ 0,03 Mo par tour : rien de gênant pour une partie.

## 25/12 : le menu du début et les réglages

**La demande.** Un menu de début avec une police sympa, en commençant par des questions, puis le menu des réglages. Choisis ensemble : la chambre la nuit en décor, une écriture d'enfant, un titre dont l'ombre est vivante. Quatre polices comparées sur une planche (`docs/screens/2026-12-25_menu_polices.jpg`).

**Ce que l'IA a fait.** Le menu est posé sur la vraie chambre, pas sur une image : « Jouer » enchaîne sur le prologue sans coupure. L'ombre du titre se penche, s'étire, puis se ramasse en flaque et file par la fenêtre. Les réglages ont enfin l'onglet Son, et servent aussi dans la pause. Le jeu reste sans texte : seuls les menus en ont.

**Ce que l'IA a mal fait.**
- Elle avait annoncé une veilleuse dans la chambre, sans vérifier : la lumière vient de la lampe du bureau et de la lune.
- À la première photo, les boutons cachaient l'enfant qui dort. La caméra a reculé : l'armoire fait un fond sombre aux boutons, et l'enfant est à côté.
- « Netteté » avait l'air barré, les deux « t » se rejoignant dans cette police : c'est devenu « Finesse ».

## 25/12 : les sons

**La demande.** « Je voulais que tu travailles le son. » Règle du projet : les sons sont choisis à l'écoute par nous, jamais générés.

**Ce que l'IA a fait.** Une page d'écoute avec 39 usages et quelques candidats pour chacun, tous mis au même volume, avec le son actuel à côté pour comparer. Nous avons choisi les 39 en une fois. Un script les télécharge depuis Freesound, les coupe, les met à niveau et écrit les crédits. Dans le jeu : une musique par lieu, un son par chaîne de la télé, les gestes de l'ombre, les objets qu'on pousse, les portes, le fusible, le jardin, la fin et le menu.

**Ce que l'IA a mal fait.**
- La première page d'écoute, le 16/12, proposait une centaine de sons bruts : quatre choix seulement en étaient sortis. Trop long, et des volumes trop différents pour comparer.
- Le son du seau, presque tout en silence, ne s'entendait pas ; le frigo, lui, avait été poussé trop fort. Réglés après mesure.
- L'IA n'entend pas : elle mesure le niveau de chaque bus, pièce par pièce. Le dernier mot sur les volumes reste à l'écoute.

**Des bugs plus anciens, trouvés en route.**
- Chaque petit bruit de glisse durait 30 secondes et s'ajoutait aux autres.
- La glisse et la brûlure sortaient du centre du décor, pas de l'ombre.
- Elles étaient aussi presque inaudibles : le lecteur plafonnait le volume qu'on leur ajoutait. La brûlure, qui prévient du danger, passe de 12 à 20 dB plus fort.
- Au premier lancement, deux ambiances partaient ensemble et la première ne s'arrêtait plus.
- On écoutait depuis la caméra : au jardin, à presque 12 m, les gestes de l'ombre ne s'entendaient plus. L'oreille est maintenant près de l'ombre.

**La deuxième page : les derniers sons fabriqués.** Dix cartes. Six sons choisis ; pour les livres et la lampe, aucun ne convenait : « j'avais fait une première version avec des sons que j'avais choisis à la main, reprends-les ». Ils étaient dans l'historique du dépôt, retirés le 11/12.

**Ce que l'IA avait mal fait.** Le 11/12, elle avait remplacé ces sons par des sons synthétisés parce que leur origine n'était pas notée, au lieu de demander d'où ils venaient. Ils sont revenus avec leurs réglages d'alors, notés « origine inconnue » dans les crédits. Et le nouveau coup de la poussée, qui frappe tout de suite, partait 0,4 s avant que les mains touchent les livres : il part maintenant au contact.

## 25/12 : la vidéo complète et la bande-annonce

**La demande.** « Filme avec le menu du début », et une vidéo montée « style bande-annonce ».

**Ce que l'IA a fait.** Le pilote ouvre le jeu sur son menu, choisit « Jouer » et finit la démo sans mourir, nouveau jardin compris. La bande-annonce est montée par un script, à partir des mêmes images : la nuit d'orage et la boîte à musique, l'ombre qui reste, « Fuis la lumière », « Glisse-toi partout », « Étire-toi », « Relève-toi », puis le corps en poussière et le titre, dont l'ombre s'enfuit. Les cartons reprennent l'écriture du menu, avec leur ombre.

**Ce que l'IA a mal fait.** Au premier montage, la pluie ne s'entendait presque pas, et les bandes noires coupaient la flaque devant le corps : l'image s'ouvre maintenant en grand à ce moment-là.

**Deux retours.** « Ya pas de son » : le son y était, mais l'aperçu de VS Code ne lit pas l'AAC ; des copies `_vscode.mp4` ont un son en MP3. « Un peu molle à certains moments » : le jeu ne commençait qu'à 23 s, dix cartons arrêtaient l'image, un plan ne bougeait pas du tout. Deuxième montage, 48 s au lieu de 82 : les textes s'écrivent sur l'image, le jeu commence à 11 s, les coupes suivent un tempo régulier, sept plans courts s'enchaînent avant le silence du corps, et la musique revient d'un coup sur l'œil.

**Troisième montage.** « Je préfère la première version, mais j'aime bien le côté plus dynamique », et il manquait les dessins. En ôtant les cartons, l'IA avait enlevé ce qui plaisait. Ils sont revenus, plus courts, avec le rythme du deuxième montage (1 min 10). Un carton de plus, « Réfléchis. » : l'ombre dessine ce qu'elle imagine, l'étoile de l'idée éclate, et le plan suivant montre qu'elle le fait (le frigo, la bonde, le seau, le portemanteau). Deux dessins viennent de la partie filmée, deux de la capture des douze dessins. À la fin, « Projet de M2 TILL-A », les trois noms et le logo de l'UBO ; la même chose en tête des crédits du jeu, visible dès l'ouverture.

## 25/12 : le salon, une sortie de trop

**La demande.** En regardant le robot jouer : « je ne le résous pas du tout comme ça, jamais je fais tomber l'antenne, je ne l'avais même pas remarquée ; j'utilise la chaîne météo, et on peut s'étirer au bon moment ».

**Ce que l'IA avait mal fait.**
- Le chemin existait, et elle avait affirmé le contraire. Son test ne s'étirait qu'à un seul moment du soleil, vers le milieu de la porte.
- La gruge, le robot qui cherche les raccourcis, passait son temps sur l'antenne et n'essayait la sortie que deux ou trois fois, d'un endroit souvent sans ombre. « Aucun raccourci » ne voulait donc rien dire.
- L'antenne ne se montrait qu'à qui était déjà monté près d'elle.

**La correction.** La météo porte à 15 m au lieu de 16 ; baisser sa force aurait rendu le pouf presque sûr. La main va au pied de la porte, pâlit, revient, et la flaque dessine l'antenne, avec deux feuilles qui existaient déjà. La gruge essaie maintenant toute la porte en attendant le soleil : sur l'ancienne version elle retrouve le chemin, sur la nouvelle non. Capture : `docs/screens/2026-12-25_salon_bulle_antenne.jpg`.

## 25/12 : le hall se lit, le frigo pèse

**La demande.** Après l'audit de la vidéo par ChatGPT : un avant/après du hall, sans toucher à la lumière qui brûle ni aux énigmes. Et une remarque : « le frigo quand on l'ouvre c'est moche, notre perso ne bouge pas et se fait pousser ; il faudrait rendre ça plus cartoon, avec une expression d'effort, car c'est lourd ».

**Le hall.** Le suivi de la caméra existait depuis la veille, mais sur la vidéo il ne se voyait pas : elle ne bougeait presque pas en profondeur. Les cadrages ont été calculés avant tout rendu, avec une condition : ne jamais perdre la vitre de la porte d'entrée. Le premier avant/après de l'IA montrait deux fois la même image : la zone de caméra du jeu reprenait la main. Les portes et l'escalier se lisent par de la peinture, pas par une lampe de plus.

**Le frigo.** Avant, le script faisait glisser le personnage le long de la porte, sans un geste. Maintenant c'est lui qui la tire.

**Ce que l'IA avait mal fait en route.**
- Ses mains tiraient dans le vide, sous la poignée. Ses bras s'étirent donc jusqu'à elle : c'est justement le pouvoir qu'il vient de retrouver.
- Quand la porte lâchait, il passait au travers, du côté de la lumière. C'est la mesure de lumière qui l'a montré (3,07 au lieu de 0), pas l'image.
- Des taches blanches passaient sur son corps. Ce n'étaient pas les volutes, première idée de l'IA, mais le reflet de la lampe négative qui fait le noir autour de lui.

Captures : `docs/screens/2026-12-25_hall_avant_apres.jpg`, `docs/screens/2026-12-25_cuisine_frigo_effort.jpg`.

**La télé.** Quand l'antenne tombe, il ne reste qu'un plan : on passe la porte du salon avec la lumière, jusqu'au portemanteau. L'IA avait d'abord élargi le cadre pour montrer aussi la porte d'entrée ; un commentaire du code lui a rappelé la décision prise après le retour d'Emilie : le début de l'ombre, pas où elle mène. Cadrage remis.

**Les taches blanches.** La lampe qui fait le noir autour de l'ombre debout est négative. Sur l'encre brillante, son reflet passait sous zéro et ressortait en blanc, par instants, dans toutes les pièces. Il est coupé à la source. En tournant autour d'elle, sur 90 images : le comptage en donne jusqu'à 31 dans la cuisine et 60 dans le hall avec le reflet, 7 et 2 au plus sans. Les images qui restent, regardées une à une, sont des yeux qui clignent ou du décor clair, pas des taches. Le noir au sol reste ; sur le parquet du hall, de très faibles reflets bleus passent parfois aux pieds. Avant/après : `docs/screens/2026-12-25_ombre_taches_avant_apres.jpg`.

**Le dernier son fabriqué.** La pile de livres qui glisse a son vrai son, choisi à l'écoute : un livre qu'on traîne sur du bois. Son début presque muet est coupé : au ralenti, il serait parti après la poussée.

**Le plantage de Godot, trouvé.** Noté le 22/12, il fermait le jeu d'un coup quand le pilote de la vidéo enchaînait vite. L'IA accusait le canapé du salon, parce que c'était la dernière ligne écrite avant la chute, et l'avait contourné par une pause. En rejouant l'ancien salon en accéléré, il plante à chaque fois, et la trace montre le vrai coupable : le pilote lui-même. En passant sous la porte, on change de pièce, l'ancienne ombre est supprimée, et il continuait à lui parler. Le jeu, lui, ne semble pas faire cette erreur : 24 coupures au hasard, en pleine cinématique ou en plein étirement, n'ont rien fait tomber.

## 25/12 : elle a des humeurs

**La demande.** Travailler l'ombre, ses animations et les cinématiques, pour lui donner un côté plus expressif et attachant, partout. Une planche de six humeurs, debout et en flaque, a été montrée et validée avant de toucher au jeu : curieuse, peur, contente, triste, fière, calme.

**Ce qui est fait.** Ses yeux changent de forme et son corps suit. En flaque, elle lève la tête quand elle s'arrête et se remet à plat au premier pas. L'humeur vient de ce qui se passe : la lumière mesurée à un pas d'elle, l'objet utile à portée, la mort, l'énigme qui avance, l'effort. Le jeu ne change pas : même lumière reçue, mêmes collisions, même vitesse.

**Ce que l'IA avait mal fait en route.**
- Sur la planche, prise de près, tout se lisait. À la distance de la caméra du jeu, la tête faisait une douzaine de pixels. Elle grossit donc quand la caméra est loin, comme dans un dessin animé.
- Un trait pâle barrait son visage : le disque qui la montre à travers les meubles prenait sa propre tête pour un meuble.
- Contente, elle s'étirait en colonne et ses deux yeux se touchaient. Au repos, ses yeux trop relevés lui donnaient l'air fâchée.
- Curieuse d'un objet placé derrière elle, elle nous tournait le dos : on ne voyait plus d'yeux. Elle garde maintenant toujours un œil de notre côté.
- Elle était contente d'avoir retrouvé son morceau pendant que la bulle le lui expliquait, donc personne ne le voyait. La joie attend maintenant la fin de la bulle.

Planche : `docs/screens/2026-12-25_ombre_humeurs.jpg`.

## 25/12 : ce que les cinématiques lui font

**La demande.** Deuxième étape de l'ombre expressive : une réaction dans les huit grandes cinématiques, choisies et validées avant de coder.

**Ce qui est fait.** Elle se cache les yeux quand la lampe tombe, tend la main vers son corps derrière la vitre, suit l'eau comme un petit chat, dessine un sourire dans la buée, serre son morceau dans ses bras, rouvre un œil quand la cave s'allume, fait la fière devant l'antenne, et tend les bras trop tard à la fin.

**Ce que l'IA avait mal fait en route.**
- Dans la chambre, les mains étaient à côté de la tête, pas sur les yeux. La bonne pose a été calculée : on cherche les angles du bras qui amènent la paume devant l'œil.
- Le bras tendu vers la vitre se courbait comme un serpent ; à la fin de la démo, les deux bras ressemblaient à des antennes d'escargot. Droits, la main ouverte vers ce qu'elle veut toucher, ils se lisent comme des bras.
- Le sourire était dessiné au dos du miroir : le verre regarde la pièce, pas la baignoire. Elle grimpe donc sur le rebord, à côté du miroir, et on la voit dessiner.
- Son morceau passait devant son visage, puis dans une pile d'assiettes. Maintenant il ne bouge pas, c'est elle qui vient contre lui et la caméra qui tourne.
- Fière ou éblouie, vue de face et de près, elle avait l'air fâchée : la forme de ses yeux a été corrigée.
- Au salon, l'ombre du portemanteau passait dès que l'antenne touchait le sol : on ne la voyait pas réagir. Les deux plans se suivent dans la même scène.

Planche : `docs/screens/2026-12-25_ombre_cinematiques.jpg`.

## 25/12 : ses petites manies

**La demande.** Troisième et dernière étape de l'ombre expressive : ce qu'elle fait quand on ne touche à rien.

**Ce qui est fait.** Debout, elle joue avec la pointe de sa capuche, puis s'assoit et remue les pieds. En flaque, elle fait des ronds du bout du doigt. La moindre touche l'arrête.

**Ce que l'IA avait mal fait en route.**
- La capuche passait derrière la tête : on croyait qu'elle se bouchait l'oreille. Elle la tire maintenant sur le côté, et les angles du bras sont calculés pour que la main soit sur la pointe.
- Sa main dans le dos dépassait entre ses jambes. Le bras pend, tout simplement.
- Quand une pièce changeait sa forme sans qu'on touche à rien, elle restait « assise » en flaque. Un test le vérifie maintenant.
- Les gestes avaient été réglés en gros plan. Avec la vraie caméra du jeu, elle est toute petite : on les devine à peine. La question de la caméra est posée, avec une maquette filmée.

Planche : `docs/screens/2026-12-25_ombre_manies.jpg`.

## 26/12 : la caméra s'approche d'elle

**La demande.** Avec la caméra du jeu, on devinait à peine ses petites manies. Après avoir vu une maquette : la caméra s'approche au bout de 15 s sans rien toucher.

**Ce que l'IA avait mal fait en route.**
- Premier essai en resserrant le champ, comme un zoom : le brouillard de la pièce passait devant elle, son corps devenait brun et transparent. La caméra avance maintenant pour de vrai.
- La caméra traversait l'escalier de la cave pour aller la chercher derrière. Elle ne vient plus si un meuble la cache. Les murs du côté de la caméra, eux, ne sont pas dessinés : ils ne comptent pas.
- Dans une prise, la caméra n'est pas venue : la souris avait bougé. Une souris qui tremble toute seule sur la table aurait suffi à la bloquer chez un joueur. Il faut maintenant un vrai mouvement.

Planche : `docs/screens/2026-12-26_ombre_manies_camera.jpg`.

## 26/12 : son nouveau corps, son écharpe et sa démarche

**La demande.** « Travailler les mouvements de l'ombre et son design, un peu en dessous du reste. » Puis : une créature un peu animale, mais pas trop, et une écharpe en lambeaux au vent. Trois créatures dessinées ; choix de « la capuche à oreilles », avec une écharpe couleur d'encre : « rouge, on perd le côté ombre ».

**Ce qui est fait.** Un nouveau modèle (deux fois moins de triangles que l'ancien), des pattes qui ne glissent plus, une course penchée, un dérapage à l'arrêt, un saut qui s'étire et s'écrase, des oreilles qui disent l'humeur, une écharpe simulée. Taille, vitesse, sauts, lumière et énigmes sont inchangés.

**Ce que l'IA avait mal fait en route.**
- Les bras étaient modelés le long du corps : ils se soudaient aux hanches, comme des ailes. Ils sont maintenant modelés écartés, puis repliés.
- Le script de l'écharpe portait le même nom que l'écharpe du portemanteau : la pièce du salon ne se chargeait plus.
- Pendant un essai filmé, la carte graphique a décroché et Godot s'est fermé. La première version de l'écharpe demandait beaucoup de calcul par pixel, mais la cause n'est pas prouvée. Elle a été allégée, et les prises de vue passent depuis par la carte logicielle de Windows, qui ne peut pas bloquer l'écran.
- L'écharpe s'étirait sur près de quatre mètres quand l'ombre passait de la flaque à la forme debout. Sa longueur est maintenant fixe.
- Au frigo, ses bras plus courts lâchaient la poignée de 8 cm : un test l'a vu. Quand elle s'éponge le front, sa main finissait dans sa tête : aucun test ne le voyait, une photo si.
- Dans le prologue, la lumière la brûlait, mais l'écharpe restait bleue. Elle rougeoie maintenant avec elle.
- Une prise de vue de la chambre a occupé le processeur dix minutes et ralenti tout l'ordinateur : la limite de temps ne l'avait pas arrêtée. Les prises tournent maintenant à priorité basse, sur la moitié des cœurs, et sont coupées à l'heure dite.

Planches : `docs/screens/2026-12-26_ombre_creature_essai.jpg`, `docs/screens/2026-12-26_ombre_creature.jpg`.

## 26/12 : elle sort de sa flaque

**La demande.** La suite prévue après l'essai du nouveau corps : la capuche d'abord, puis elle se hisse avec les mains ; et la même capuche pour la tête de la flaque.

**Ce qui est fait.** Le corps ne grandit plus d'un coup : la créature est sous la surface de l'encre et en sort, oreilles, tête, mains au bord, genou. En flaque, c'est elle aussi qui sort la tête. Taille, vitesse, lumière et énigmes sont inchangées ; en marchant, le mouvement va deux fois plus vite.

**Ce que l'IA avait mal fait en route.**
- Elle sortait en nous tournant le dos : on ne voyait pas ses yeux s'ouvrir.
- Une bande grise barrait son visage : le jeu prenait sa tête pour un meuble qui la cachait.
- L'écharpe s'étirait sur plus de deux mètres quand son cou était sous l'encre. Un test l'a vu.
- Effrayée ou triste, elle s'enfonçait trop : ses yeux restaient sous la surface.
- Pour les ronds, l'ancien petit bras sortait du bord de son visage et cachait un œil. L'IA l'avait d'abord pris pour sa vraie main ; elle se sert maintenant de ses vrais bras.
- Avec ces vrais bras, la main se déformait un peu plus à chaque image, jusqu'à partir en pointe vers le plafond. Une photo l'a montré ; un test le vérifie maintenant.
- Le noir au sol pendant la transformation, là depuis longtemps, cachait la flaque et les mains.
- Le buste dessiné qui réfléchit gardait l'ancienne tête ronde. Ses oreilles, au premier essai, ressemblaient à un cornet.
- La vidéo de l'étape a dû attendre : après plusieurs essais de rendu à la suite, le processeur tournait au ralenti. L'IA a arrêté ; le PC redémarré, elle s'est faite en quelques minutes.
- Cette vidéo a montré un défaut que ni les photos ni les tests ne voyaient : quand elle replongeait en marchant, son corps était coupé quelques centimètres au-dessus de la flaque. Il s'affichait avec un léger retard. Corrigé, puis refilmé.
- À la porte d'entrée et à la fin du jardin, vus de dos, les longs bras semblaient sortir de ses oreilles, et sa vraie main faisait une boule en leur milieu. Ils partent maintenant de l'avant-bras, à côté de la tête. En fondant la main, l'IA avait d'abord laissé un trou au milieu du bras.

Planche : `docs/screens/2026-12-26_ombre_sortie_flaque.jpg`.

## 26/12 : la bande-annonce avec la nouvelle ombre

**La demande.** « Refilme les plans de la bande-annonce, un par un » : même montage, même musique, mêmes sons, mais avec son nouveau corps.

**Ce qui est fait.** Seize plans refilmés. Le pilote rejoue la pièce, et seules les images du plan sont calculées, sur la carte logicielle de Windows, avec une pause entre deux prises. Les touches affichées à l'écran sont masquées. Quatre bruits sont recalés sur les nouveaux gestes (le frigo qui cède, le plongeon, la feuille qui change, le corps qui se défait).

**Ce que le tournage a montré.**
- À la toute fin, sa tête ne sortait pas de la flaque : on passe le portillon en s'étirant, et elle restait étirée pendant la scène. On ne voyait que deux yeux et deux bras. La photo de l'IA partait d'une flaque au repos, elle ne pouvait pas le voir. Corrigé, avec un test qui échoue sans la correction.
- La fenêtre de la chambre devenait une mosaïque de carrés sur la carte logicielle. Une case sans goutte de pluie divisait par zéro, et chaque carte graphique répond à sa façon : un joueur aurait pu le voir. Corrigé dans les trois vitres, sans changer leur dessin.

**Ce que l'IA avait mal fait en route.**
- Sa première explication de la mosaïque était fausse. Une image refaite l'a montré, et ce changement a été retiré.
- Depuis ce matin, elle filmait beaucoup trop lentement : Godot redessinait toute la pièce à chaque pas, même quand on lui demandait de ne pas dessiner. Un pas coûte maintenant 4 millisecondes au lieu de 760.
- Au premier montage, les bandes noires viraient au gris après le premier plan refilmé.

Capture : `docs/screens/2026-12-26_jardin_fin_tete.jpg`.

**Ses oreilles dans ses dessins.** Dans ses bulles, l'ombre debout gardait son ancienne silhouette. Elle a maintenant sa grosse tête, ses deux oreilles, qui se couchent quand elle a mal, et son écharpe. L'IA avait d'abord dessiné une écharpe si fine qu'on aurait dit des moustaches, et un contour de brûlure qui lui coupait le ventre. Le plan de la bande-annonce qui montre ce dessin est refilmé.

Capture : `docs/screens/2026-12-26_ombre_dessin_oreilles.jpg`.

## 26/12 : la chambre, l'enfant et la séparation

**La demande.** « J'aimerais bien que tu refasses l'enfant aussi, avec son cou bizarre, et aussi refaire l'animation de séparation, je trouve moins bien maintenant. » Et, juste avant, retourner un petit coup sur la chambre, en commençant par la fenêtre. Deux choix faits sur propositions : l'enfant en « pyjama à oreilles », et la séparation « elle le retient ».

**Ce qui est fait.**
- **L'enfant** est refait à partir du corps de l'ombre : même taille, mêmes oreilles, pyjama de renard, écharpe rouge. Le cou est couvert.
- **La séparation.** L'ombre au mur ouvre les yeux ; la tempête soulève l'enfant ; elle saute, lui prend la main, s'étire pour le garder ; il part en poussière et elle regarde ses mains vides. Avant, elle était arrachée de lui par des filaments et subissait la scène.
- **La fenêtre** garde en jeu la nuit du menu, avec sa pluie et sa lune. Elle devenait un aplat bleu.

**Ce que l'IA a mal fait en route.**
- L'ombre au mur, qui devait dire « c'est la sienne », n'avait pas d'oreilles : la lampe était trop basse. Son cône est élargi pendant la scène.
- Un œil de l'ombre s'ouvrait derrière un dessin encadré.
- La couverture posée sur l'enfant était pleine de taches noires.
- À la fin de la scène, une boule noire remplaçait la flaque. Ce défaut existait avant, personne ne l'avait signalé. La première correction de l'IA aurait empêché le joueur de bouger ; elle l'a vu en relisant, et un test le vérifie maintenant.

**Deuxième passage, le même jour.** « Le bras qui dépasse de la couverture est un peu buggé, mais ça rend bien ; pour la séparation, j'aimerais un truc plus impressionnant. » Choix fait sur proposition : « la tempête, puis la coupure ». Toute la pièce décolle ; un lien d'encre relie ses pieds à ceux de son ombre ; le temps s'arrête, puis l'éclair tranche le lien, en noir et blanc. Ses deux mains dorment maintenant sous la couverture.

Ce que les images ont fait corriger à l'IA :
- Les livres restaient sur l'étagère, à cause d'une erreur que le test ne voyait pas. Il compte maintenant ce qui vole.
- Les ombres des objets couvraient celle de l'enfant au moment où elle ouvre les yeux.
- Des livres passaient devant son visage à l'instant de la coupure, et le noir et blanc était si clair que l'enfant se perdait dans le mur.

**Troisième passage, le même jour.** « Ça déborde encore un peu au niveau de l'épaule ; quand elle commence à brûler, on voit le mur de derrière qui n'existe pas ; il faut qu'on comprenne plus que c'est la lumière qui la brûle. »

Ce que l'IA avait mal fait :
- À l'épaule, c'était le nœud de l'écharpe rouge qui traversait la couverture. Le test disait que rien ne dépassait, mais il ne regardait pas l'épaule. Il mesure maintenant tout le pyjama.
- Elle brûlait dans le noir : le rayon de l'éclair tombait à 2,60 m d'elle. Personne ne pouvait comprendre, et l'IA ne l'avait jamais mesuré.
- La caméra regardait du côté sans mur.

La correction : la lampe baisse, un rayon entre par la fenêtre, sa main y brûle d'abord, elle toute ensuite, et elle cesse de brûler dès qu'elle en sort.

**Quatrième passage, le même jour.** « La lumière revient, mais je trouve ça un peu sec. » Mesuré sur la vidéo : en 0,6 s, l'image passait du bleu sombre au jaune clair. L'IA avait fait revenir la lampe en cinq éclats très courts. Elle remonte maintenant en 5 s, pendant que la lueur de l'éclair s'éteint et que la caméra se tourne vers elle.

**Cinquième passage, le même jour.** « C'est bizarre que la fenêtre reste fermée quand il est aspiré. » L'IA faisait partir l'enfant vers la fenêtre depuis le début, sans jamais se demander comment il la passait. Maintenant l'éclair l'ouvre, il sort, et elle claque derrière lui : c'est ce qui arrête le vent et fait tout retomber.

Ce que les images ont fait corriger à l'IA :
- Vue de loin, l'ouverture disparaissait dans le blanc de l'éclair : elle a maintenant son propre plan.
- La première sortie n'était qu'un nuage de points, qui restait dans la pièce après le claquement. On reconnaît maintenant l'enfant et ses oreilles.

**Sixième passage, le même jour.** « Quand ça coupe, ça pourrait couper les bras aussi, style on coupe du slime : ça explique les parties dispersées pour les pouvoirs. Et pour l'extinction de la lumière, un peu genre le plomb qui saute et qui revient. » L'éclair tranche maintenant ses bras. Ses mains restent sur celle de l'enfant, puis deviennent quatre gouttes qui filent sous la porte. La lampe saute avec le déclic du fusible, et le courant revient d'abord sous la porte.

Ce que les images ont fait corriger à l'IA :
- Le trait de foudre suivait les bras au lieu de les traverser, et les fils étaient fins comme des cheveux.
- Les bras tranchés ressemblaient à des haltères. Ce sont maintenant ses vraies mains, doigts serrés.
- La brume gardait la lumière orange une demi-seconde après le plomb : le noir n'était pas net.
- L'IA a lancé deux vérifications sans fenêtre alors que l'éditeur Godot était ouvert, contre la règle « un seul à la fois ». Sa commande regardait, mais n'arrêtait pas. Elle s'arrête maintenant.

**Pas vérifié.** Les sons, qui sont ceux d'avant recalés sur les nouveaux gestes, n'ont pas été réécoutés.

Planches : `docs/screens/2026-12-26_chambre_separation.jpg`, `docs/screens/2026-12-26_chambre_brulure.jpg`, `docs/screens/2026-12-26_chambre_fenetre_ouverte.jpg`, `docs/screens/2026-12-26_chambre_bras_tranches.jpg`. Captures : `docs/screens/2026-12-26_chambre_enfant.jpg`, `docs/screens/2026-12-26_chambre_fenetre.jpg`.

## 26/12 : le jeu s'adapte au PC

**La demande.** « Mon PC freeze beaucoup quand j'essaie de lancer le jeu », puis, quand l'IA a proposé une qualité plus basse pour toutes les puces intégrées : « Tu peux pas régler en fonction de la config du joueur ? »

**Ce que les journaux montrent.** Trois gels complets dans la journée, tous sur batterie, peu après avoir débranché le chargeur ; au moins une fois avec l'éditeur ouvert à côté. La cause n'est pas prouvée. Le jeu démarrait en « Haut » sur tous les PC, même avec une puce intégrée.

**Ce qui a été fait.** Une qualité « Auto », par défaut. La carte graphique donne le départ, puis le jeu mesure sa vraie vitesse, dès le menu, et baisse d'un cran si ça rame. Si le joueur choisit lui-même, plus rien ne bouge. Essai dans le vrai jeu, sur la carte logicielle de Windows, en partant exprès de « Haut » : « Moyen » au bout de 11 s, « Bas » au bout de 20 s.

**Ce que l'IA avait mal fait.** Le jeu avait trois qualités depuis longtemps, mais rien ne choisissait la bonne : il fallait savoir que le réglage existait.

**Au premier essai.** « Ça marche bien. » Sur la puce Intel, « Auto » est descendu jusqu'à « Bas ».

## 26/12 : la porte de la chambre et le jeu allégé

**La demande.** « Quand je passe sous la porte, ça fait un fondu avant que je passe dessous, c'est pas comme les autres. Ensuite, regarde ce que tu peux optimiser dans le jeu. »

**La porte.** La zone de sortie était posée devant la porte. Dès que la flaque la touchait, elle se figeait, attendait une seconde, puis l'écran s'éteignait en 2,5 s. Elle glisse maintenant dessous sur son élan, et le noir ne vient qu'une fois qu'elle a disparu.

**Ce qui pesait pour rien**, mesuré sur la carte logicielle de Windows :

| Ce qui n'allait pas | Avant | Après |
|---|---|---|
| Maison, palier du haut : deux lampes redessinaient toutes leurs ombres à chaque image | 1193 appels de dessin | 377 |
| Salon, télé allumée : même cause | 565 appels | 323 |
| Chambre : l'ombre du jeu projetait une ombre, et le tapis aussi | 1087 appels, 645 000 triangles | 859 appels, 393 000 triangles |
| Maison : textures jamais compressées pour la carte graphique | 750 Mo | environ 400 Mo |

« Bas » et « Moyen » coupent aussi les ombres de contact de la maison, et « Bas » un lissage des bords qui faisait double emploi.

**Ce que l'IA avait mal fait :**
- Le réglage qui faisait tout redessiner dans la maison était d'elle. Il devait rendre plus nettes les ombres de la télé. La comparaison montre l'inverse : elles étaient en escalier, et elles sont nettes sans lui.
- Elle a d'abord cru que seul « Bas » était touché. En regardant image par image, les trois qualités l'étaient.
- Sa première mesure de la chambre ne valait rien : le processeur ralentissait en chauffant. Elle compare maintenant avec et sans, en alternant.

**À l'essai, sur la vraie carte.** Près de trois minutes en « Haut », fluide et sans gel, sur batterie et avec l'éditeur ouvert : la situation où le PC se figeait.

## 26/12 : l'ombre qui se téléporte devant la porte d'entrée

**La demande.** « J'ai remarqué un défaut sur l'animation du hall : en fonction d'où tu la déclenches, il y a l'ombre qui se téléporte. »

**La cause.** La scène posait l'ombre à une place fixe, à gauche de la porte. La lumière du perron coupe le passage au milieu : on arrive donc par la gauche ou par la droite. Par la gauche, l'écart ne se voyait pas. Par la droite, elle sautait de deux mètres.

**Ce qui a été fait.** Elle va maintenant à sa place toute seule, en flaque, au ras de la porte, là où le perron n'éclaire pas le sol. Un test déclenche la scène de quatre endroits, dont un en plein saut, et vérifie qu'elle n'avance jamais de plus de 6 cm d'un coup et ne touche jamais la lumière.

**Ce que l'IA avait mal fait.** Son test ne déclenchait la scène que d'un seul endroit, et ne regardait pas où l'ombre se trouvait.

**Au passage.** Un autre test, celui de l'écharpe, échouait de temps en temps. Le jeu n'y était pour rien : quand elle est immobile en flaque, sa tête est dessinée 1,6 fois plus grande, son écharpe aussi, et le test prenait ça pour un étirement. Il en tient compte, et passe par ce cas à chaque fois.

## 26/12 : la scène de la porte d'entrée, plus jolie

**La demande.** « OK, maintenant améliore-la pour la rendre plus jolie. »

**Ce qui n'allait pas**, vu image par image : le corps derrière la vitre n'était que quelques points blancs ; elle était dans un coin, à moitié cachée par la bande noire, et on ne voyait jamais son visage ; à la vanne, elle devenait une boule sombre au bout d'un fil, parce que ce geste datait d'avant son nouveau corps.

**Ce qui a été fait.** La même histoire, dans le même ordre. L'enfant se devine dans le verre, puis le vent le défait grain par grain. La lumière du perron se voit dans l'air. Un gros plan la montre qui sort de sa flaque, les yeux levés. À la vanne, c'est elle tout entière qui saute, s'étire, s'y pend et retombe.

**Ce que l'IA avait mal fait en route :**
- Son premier rayon de lumière était cinq fois trop fort : il cachait la vitre.
- La silhouette était trop claire, on aurait dit un fantôme.
- L'effet d'encre du jeu faisait un grand disque noir autour d'elle en gros plan.
- Tirée vers la vanne, elle partait à 4,5 m/s dès la première image. Le test l'a vu, pas l'œil.

## 26/12 : l'enfant derrière la vitre, et l'arrivée à la cave

**La demande.** « C'est bien, mais le corps sur la fenêtre, on dirait juste l'ombre, comme un reflet, ça peut porter à confusion. » Et : « Quand on sort de la cuisine et qu'on arrive à la cave, il y a une petite animation de passage sous la porte qui n'est pas très belle. »

**Derrière la vitre.** L'IA avait dessiné une silhouette bleutée avec deux oreilles pointues : exactement l'ombre. C'est maintenant l'enfant de la chambre, le vrai modèle, filmé à part et montré à travers le verre : pyjama orange, visage endormi, couché dans le vent.

**À la cave.** L'ancienne scène commençait par presque deux secondes de noir, puis un point sombre vu de haut, puis un cercle clair qui surgissait d'un coup. On est maintenant au ras du parquet : un trait de lumière sous la porte, quelque chose le coupe, la flaque coule vers nous et lève la tête. Puis on voit, derrière elle, la porte du hall et son verrou.

**Ce que l'IA avait mal fait en route :**
- L'image de l'enfant arrivait avec un fond noir opaque, qui bouchait toute la vitre. Il est filmé sur fond vert, et la vitre enlève le vert.
- Il paraissait délavé. Le rayon de lumière devait baisser à son passage, et il baissait deux secondes trop tard.
- Le reflet du trait de lumière restait sur le sol pendant le jeu. Il aurait fait croire à une zone qui brûle.

## 27/12 : mourir pendant une scène, une barre blanche, et l'écran de chargement

**La demande.** « Quand le jeu nous stoppe pour montrer quelque chose, on n'est pas forcément en zone sûre, donc on meurt bêtement. » « Quand j'arrive à la cave, au niveau de la porte de la cuisine, il y a un affichage blanc bizarre. » « Il manque des écrans de chargement (fais un truc avec l'ombre slime). »

**Mourir pendant une scène.** Le jeu bloquait les touches, mais la lumière continuait de brûler. Maintenant, tant qu'une scène nous arrête, on ne brûle pas. Une fois la main rendue, ça brûle, mais on a une seconde pour se mettre à l'abri. La règle est la même dans toutes les pièces.

**L'affichage blanc.** Il y avait trois choses au même endroit :
- le trait de lumière sous la porte de la cuisine, ajouté la veille : vu de la cave, la porte n'est pas dessinée, et il flottait tout seul ;
- son reflet sur le sol, qui restait allumé quand on avait déjà vu la scène d'arrivée ;
- le dessus du mur de façade, éclairé par la lampe du perron, là depuis le début.

**L'écran de chargement.** Elle sort de sa flaque, saute sur place, et ses gouttes rampent jusqu'à elle ; elle grossit à mesure que la pièce se charge. Puis elle ferme les yeux, redevient flaque, et l'encre s'ouvre sur la pièce. Le chargement se fait maintenant à côté : l'image ne se fige plus que le temps d'installer la pièce, quand elle est à plat. Une pièce vite chargée ne la montre pas.

**Ce que l'IA avait mal fait :**
- Le trait et son reflet étaient d'elle. Elle n'avait regardé que la scène d'arrivée, pas la vue du jeu juste après.
- Un test qu'elle venait d'écrire est resté bloqué cinquante minutes sur une erreur. Les tests s'arrêtent maintenant au bout de cinq minutes.
- Chargé à côté pour la première fois, le menu de pause manquait. Le nouveau test l'a montré, avant que ça n'arrive en jeu.

## 27/12 : un écran de chargement plus drôle, en quatre numéros

**La demande.** « L'écran de chargement, je le trouve pas très joli (fais un truc plus rigolo), fais plusieurs versions. » Puis, devant les quatre : « Oui, mets les quatre dans le jeu au hasard, mais il manque un truc pour comprendre que c'est un écran de chargement. »

**Les quatre numéros.** L'ombre est redessinée en gelée brillante, avec sa tête ronde, son oreille pliée et son écharpe :
- la vitre : elle nous saute dessus, s'écrase contre l'écran et glisse ;
- la paille : elle boit un verre d'encre et gonfle, le verre se vide au rythme du chargement ;
- les déguisements : canard, théière, cactus, escargot, et ses yeux qui la trahissent ;
- l'éternuement : elle se retrouve en six petites, qui reviennent se coller.

Ils sont tirés au hasard, jamais deux fois le même de suite. À la fin, elle enfle jusqu'à remplir l'écran, il ne reste que ses yeux, et l'encre s'ouvre sur la pièce.

**Comprendre qu'on attend.** Une jauge, en bas, se remplit d'encre ; une petite tête d'ombre avance au bout. Elle suit le vrai chargement, sans aucun mot à l'écran.

**Ce que l'IA avait mal fait :**
- La première version sautait sur place et rien d'autre : ni drôle, ni reconnaissable, et rien ne disait qu'on attendait.
- Ses premières vidéos passaient deux fois trop vite, une erreur de l'outil de prise de vue.
- Le premier dessin en gelée demandait trop de calcul. Chaque point de l'image ne calcule plus que le corps le plus proche, sur une image d'au plus 720 lignes, à 60 images par seconde au plus.

## 27/12 : monter et descendre les escaliers sans sauter

**La demande.** « J'aimerais que les escaliers de la cave et du hall soient plus praticables, pour l'instant on est obligé de sauter à chaque fois. »

**Ce qui change.** On avance, elle monte ou descend toute seule, dans les deux escaliers :
- en flaque, l'encre se plie sur l'arête et coule le long de la marche, avec son halo et ses yeux ;
- debout, elle grimpe d'un petit bond par marche.

On peut s'arrêter, hésiter ou faire demi-tour au milieu, et le saut marche toujours. L'escalier du hall prend à peu près six secondes en flaque et cinq debout ; celui de la cave, une seconde de plus. Les murs, les meubles et les autres obstacles n'ont pas changé : seules les marches se montent ainsi.

**Ce que l'IA avait mal fait :**
- Sa première version était trop lente : près de dix secondes pour un escalier.
- La dernière marche de la cave manquait : c'est le palier, une autre pièce du décor.
- Dans le hall, la flaque passait sous le tapis des marches et disparaissait.
- Le pli était calculé sur la vraie position de l'ombre, pas sur celle affichée, un peu en retard. Un morceau d'encre s'enfonçait dans le bois à chaque marche. Elle a d'abord cru à un défaut de son outil de prise de vue.
- En longeant le pied de l'escalier de la cave, on montait sans le vouloir. Le test de la cave l'a montré ; il faut maintenant aller vraiment vers les marches.

## 27/12 : l'ouverture du jeu, avec les logos et nos noms

**La demande.** L'écran de chargement n'apparaissait qu'entre les pièces ; on l'a d'abord mis aussi au lancement. Puis : « D'habitude, l'écran de chargement du démarrage et celui en jeu, c'est pas les mêmes : celui du démarrage, c'est presque une forme de crédit, avec les studios. » Et : « Fais un truc un peu sympa et cartoon, tu peux reprendre l'ombre dessinée dans les menus. »

**Ce qu'on voit, en neuf secondes.** Une lampe à la craie s'allume et se balance :
- la flaque du menu arrive en glissant, gonfle et crache le logo de l'UBO ; elle se cache dans son ombre, puis avale le tout ;
- elle rote « Un jeu de », rebondit trois fois, et nos trois noms jaillissent là où elle retombe ; ses yeux apparaissent dans l'ombre de chacun ;
- le logo de Godot tombe et la fait sauter en l'air ; elle retombe debout, le dévisage, et nous fait coucou.

Elle remplit alors l'écran, ferme les yeux, et l'encre s'ouvre sur la chambre et le menu. La chambre se charge pendant ce temps ; si elle tarde, l'ombre patiente à côté du dernier logo. Une touche passe à la carte suivante.

**Où ça joue.** Seulement au lancement. Entre les pièces, après la fin de la démo et par « Menu principal », on garde les quatre numéros et leur jauge.

**Ce que l'IA avait mal fait :**
- Elle avait mis le même écran au lancement et en jeu, alors qu'ils n'ont pas le même rôle.
- La fin de la démo revenait à « la scène de départ » : elle aurait rejoué le lancement par-dessus un autre chargement. Elle revient maintenant à la chambre.
- Dans son premier dessin, l'ombre n'avait des yeux que quand elle souriait.

## 27/12 : le tonnerre ne grésille plus

**La demande.** « Oui, corrige le son qui sature. » Repéré sur la vidéo de la démo : ça grésillait un instant au grand coup de tonnerre du prologue et aux rafales du jardin.

**La cause.** Les fichiers sont bons ; c'est leur mélange qui débordait. Quand l'éclair coupe l'ombre du corps, le tonnerre, la séparation et l'orage tombent ensemble et montent 5,4 dB au-dessus de ce que la carte son sait rendre.

**Ce qui change.** Un limiteur sur le mélange retient ces pointes, à -1 dB. Aucun son choisi à l'écoute n'a été baissé. Le test joue la scène et mesure avant et après.

**Ce que l'IA avait mal fait.** Elle avait réglé chaque son à part, un par un, sans jamais mesurer ce que donnaient les plus forts ensemble.

## 27/12 : les bruits et la musique de l'ouverture

**La demande.** Des sons pour l'ouverture, choisis sur des pages d'écoute calées sur la vidéo. Puis « une petite musique de fond, pas très forte », et « que la coupure ne soit pas sèche ».

**Ce qui change.** Sept bruits choisis à l'oreille : l'interrupteur de la lampe, le crachat, un « pop » quand elle saute sur le logo, une bulle pour « Un jeu de », le rebond qui monte d'un ton à chaque nom, les lettres qui tombent comme des cubes de bois, le logo de Godot qui sonne comme du métal. Une touche fait taire la carte qu'elle passe. Dessous, un air de basson et de vibraphone, tout doux.

**Le passage au menu.** L'air s'éteint peu à peu dès que l'encre remplit l'écran, et la musique de la chambre monte dessous. Mesuré sur un vrai lancement : aucun silence entre les deux. Un premier fondu baissait encore de 20 dB en une seconde ; il a été allongé.

**Ce que l'IA avait mal fait.** Pour le logo avalé et « Un jeu de », elle avait cherché de vrais bruits de gorge et de rot. « Ça fait sale, pas cartoon mignon. »

## 27/12 : un agent qui joue sans connaître le jeu

**La demande.** « Je voudrais savoir si c'est possible de créer un MCP jeu pour faire tester à un agent, comme si c'était un joueur, pour la fiche d'essai. »

**Ce qui est fait.** `tools/joueur/` : un agent reçoit l'image et les bruits, appuie sur des touches, dit ce qu'il croit, puis répond aux questions de la fiche. Il part d'un dossier vide, sans le code ni la solution. Entre deux actions, le jeu est figé.

**Deux essais de la cuisine** (27 et 34 actions). Il n'a pas trouvé la sortie. Ce qu'il a montré :
- un rond noir sous l'ombre debout, qu'il a pris pour une tache : corrigé, voir plus bas ;
- devant le frigo, en flaque, la touche E est grisée : il a appuyé plusieurs fois, sans aucune réponse du jeu ;
- il a pris le morceau bleu du buffet pour lui-même, ou pour quelque chose d'inconnu ;
- il trouve le personnage tout petit.

**Ce que l'IA avait mal fait.** Les premières images données à l'agent faisaient 176 pixels de large. Puis il s'arrêtait de jouer trop tôt, et il ne savait pas à quoi il ressemblait. Au deuxième essai, le jeu s'est arrêté tout seul à la 35e action, et rien ne disait sur quelle touche : rejouée, la partie ne plante pas. L'outil note maintenant l'action en cause.

## 27/12 : le rond noir sous l'ombre debout

**La demande.** « Oui, coupe le rond noir et montre-moi l'avant/après. »

**La cause.** Debout, l'ombre portait une lumière négative, censée « boire la pénombre ». Dans une pièce sombre, elle creusait un disque noir et dur sur le sol. Elle éteignait aussi le halo pâle qui sert à repérer l'ombre dans le noir.

**Ce qui change.** Cette lumière est retirée partout, y compris quand l'ombre avale un morceau d'elle. Les volutes sombres restent. Avant et après : `docs/screens/2026-12-27_cuisine_rond_noir_avant_apres.jpg`.

**Ce que l'IA avait mal fait.** Elle avait déjà vu ces taches noires dans la chambre, et les avait coupées là seulement, sans regarder les autres pièces.

## 27/12 : une touche grisée répond

**La demande.** « OK, ajoute la réponse aux touches grisées. » Vu par l'agent joueur : devant le frigo, en flaque, il appuyait sur le E grisé sans que rien ne bouge, et il est resté bloqué là.

**Ce qui change.** L'appui sur une touche grisée répond partout dans le jeu :
- la touche tremble, avec le petit son du refus ;
- l'ombre nous regarde et fait non de la tête ;
- la touche qui manque bat : F s'il fallait se redresser. En pleine lumière, F paraît grisée elle aussi, puisqu'on ne peut pas s'y redresser. Pour un objet qu'on ne déplace que par son ombre, c'est la touche « s'étirer » qui brille, en haut à gauche.

Toujours sans un mot. Capture : `docs/screens/2026-12-27_cuisine_touche_grisee.jpg`.

## 28/12 : l'agent joueur fait toute la démo

**La demande.** « J'aimerais qu'il fasse un test complet et qu'il remplisse la fiche d'essai. » Sans en savoir plus qu'un joueur qui lance le jeu.

**Le résultat.** 525 actions, 22 minutes de jeu, 17 morts, et aucune des dix étapes réussie seul : bloqué trop longtemps, il était emmené à la suivante. La fiche remplie : `docs/fiche_essai_agent_2026-12-28.pdf`.

**Deux vrais bugs, vérifiés dans le jeu :**
- sur le palier de la cave, en s'étirant, on passe sous la porte de la cuisine ; derrière, il n'y a rien : on sort de la maison et on tombe dans le vide ;
- « Choisir une pièce », salle de bain : l'eau y est coupée, le robinet d'eau chaude ne répond pas.

**Ce qui marche.** La lumière qui tue et les ombres qui abritent, comprises en quelques minutes. La touche grisée : il se redresse, et la touche s'allume. Le dessin de la bande de lumière, dans le hall : il en déduit à quoi sert de s'étirer.

**À surveiller avec une vraie personne.** Le fil de la lampe de la chambre, pris pour un cordon à tirer. L'eau du hall, suivie jusqu'au pied de l'escalier, mais pas plus haut. Les dessins de l'ombre, qui bloquent les touches une dizaine de secondes. A, sur un objet : il appuie sans voir qu'il faut ensuite le déplacer.

**Ce que l'IA avait mal fait.** Son outil déposait l'agent dans la salle de bain avec l'eau coupée : cinquante actions sur une étape infaisable. Et il lui donnait le pouvoir de s'étirer sans la scène qui l'apprend. Ces deux étapes sont faussées. Surtout, un agent qui ne voit que des images fixes joue bien moins bien qu'une personne : il trouve des bugs, il ne mesure pas la difficulté.

## 28/12 : le mot de l'action à côté de la touche

**La demande.** « Pour les touches, on pourrait ajouter en texte l'action, il y avait ça dans une ancienne version. » Elle revient sur le « zéro texte » du 17/12, après l'essai de l'agent joueur : il appuyait sur A sans comprendre qu'il fallait ensuite déplacer l'objet.

**Ce qui change.** Chaque touche dit ce qu'elle fait, dans l'écriture à la craie des menus :
- E : ouvrir, ouvrir l'eau, renverser la pile, tirer, zapper, déplacer le fusible ;
- A : déplacer, puis lâcher tant qu'on tient l'objet ; faire tomber, pour l'antenne ;
- F : se redresser, ou s'aplatir ;
- C : s'étirer, sous la touche en haut à gauche, et quand on gagne le pouvoir ;
- Espace : passer, pendant l'histoire du début.

Un objet tenu de loin, par son ombre, n'affichait plus aucune touche : il montre maintenant « A Lâcher ». Toujours aucune consigne ni aucun message. Capture : `docs/screens/2026-12-28_cuisine_touches_et_actions.jpg`.

**Ce que l'IA avait mal fait.** Le robinet d'eau chaude disait encore « Interagir » dans le code : personne ne l'avait vu, puisque rien ne s'affichait. Un test le vérifie dans toutes les pièces de la démo.

## 28/12 : l'agent joueur regarde mieux, et trouve un raccourci dans la chambre

**La demande.** « Il avait l'air vraiment bête, il n'analysait pas vraiment ce qu'il voyait. » Oui pour changer ses réglages et le relancer sur la chambre.

**Ce qui change.** Un modèle plus fort, toute la pièce gardée en mémoire au lieu de vingt-cinq actions, la pièce à regarder en entier en arrivant, une autre idée après deux ou trois échecs. À chaque action, il dit ce que montre l'image, puis ce qu'il essaie de faire. Il n'en sait toujours pas plus qu'un joueur.

**Le résultat.** Une fois la main rendue, la première partie comptait 65 actions et trois morts, sans trouver la sortie. Cette fois, il sort en 18 actions, avec une mort. Une seule partie : elle ne prouve pas à elle seule que les réglages suffisent.

**Un vrai défaut, vérifié dans le jeu :** il est sorti sans renverser les livres. En passant derrière la chaise, puis le long du rideau, on atteint la porte en quatre secondes, avec 40 à 50 % de son encre. L'énigme de la chambre peut donc se sauter sans le vouloir.

**À surveiller avec une vraie personne.** Sous la lampe, la flaque devient pâle et se perd de vue : les deux essais le disent. L'anneau clair autour d'elle ne se comprend pas.

**Ce que l'IA avait mal fait.**
- Ses consignes demandaient à l'agent d'écrire son raisonnement : le service refuse ces demandes, et l'essai n'a pas démarré. Il ne le demande plus.
- La fenêtre du jeu a été réduite pendant l'intro : Godot ne dessinait plus, et l'agent a passé dix-huit actions devant une image figée, en croyant le jeu bloqué. L'outil dessine maintenant même fenêtre réduite.

## 28/12 : la chambre, après l'agent joueur

**La demande.** « On va juste se focaliser sur la chambre » : répondre à ce que l'agent n'avait pas compris, puis corriger. Et une bonne remarque de l'agent, passée inaperçue : il voulait débrancher la lampe, ce qui est logique, puisqu'on voit la prise.

**Ce qui change.**
- La lampe garde la porte. Elle est tournée vers elle et éclaire plus fort, et les rideaux ne touchent plus le sol. De tous les abris essayés, on brûle avant d'arriver ; le chemin prévu, par le bureau, ne coûte rien.
- Plus de prise. Le fil disparaît derrière les tiroirs.
- Les livres se remarquent : la pile vacille, la lune touche les tiroirs, l'ombre pense à la lampe, puis aux livres.
- On ne perd plus l'ombre : noire sous la lampe, ses yeux derrière un meuble et sous le tapis. Ce dernier point vaut pour toutes les pièces.

Capture : `docs/screens/2026-12-28_chambre_lampe_et_ombre_avant_apres.jpg`.

**Un vrai défaut trouvé en écrivant le test.** Une fois sur douze, les livres s'arrêtaient juste contre la lampe et elle restait debout. Avec le raccourci fermé, on aurait été coincé. Elle tombe maintenant à chaque fois (24 essais sur 24).

**Ce que l'IA avait mal fait.**
- La chambre se quittait sans l'énigme depuis le début, et aucun test ne le voyait : ils vérifiaient que la solution marche, jamais qu'elle est nécessaire.
- Pour l'ombre qui pâlit sous la lampe, elle a d'abord accusé son halo, puis le brouillard. C'était l'éclat du parquet trop éclairé, qui bavait sur elle.

## 28/12 : les deux autres bugs de l'agent joueur

**La demande.** Corriger le trou du palier de la cave et l'eau coupée de la salle de bain.

**La cave.** Dans le coin du mur du fond, on pouvait s'étirer alors que tout y est noir. Pour savoir si une ombre a un bord, le jeu cherche du sol éclairé à côté d'elle ; il ne regardait pas s'il y avait un mur entre les deux, et prenait le perron allumé dehors. La main filait alors sous la porte de la cuisine, et toute la flaque la suivait dans le vide. En refaisant les gestes de l'agent dans l'autre sens, on passait aussi sous la porte du hall, sans toucher au verrou : l'énigme de la cave sautait. Une lumière derrière un mur ne compte plus, dans aucune pièce. Et le jour de la porte de la cuisine est bouché.

**La salle de bain.** En y arrivant par « Choisir une pièce », la maison croyait que l'eau n'était pas encore venue. Elle l'est maintenant. Dans une partie normale, rien ne change : l'eau arrive quand on s'approche de la porte d'entrée.

**Ce que l'IA avait mal fait.** Boucher le trou de la porte de la cuisine aurait suffi à faire disparaître le bug signalé. Celui du verrou, plus grave, serait resté.

## 29/12 : les robots jouent la chambre

**La demande.** Lancer dans la chambre les robots qui essaient de casser le jeu : ils n'y avaient jamais joué, et elle venait de beaucoup changer.

**Ce qu'ils ont trouvé.** La gruge sortait encore sans toucher aux livres. Au pied du mur de la fenêtre, il suffisait de tenir la touche de droite, le long du mur : on arrivait au bord de la porte avec 7 % d'encre. Les rideaux, raccourcis à 40 cm du sol la veille, y faisaient encore de l'ombre. Ils s'arrêtent maintenant à 60 cm, juste sous la fenêtre. Il faudrait 1,8 fois l'encre qu'on a pour passer ; le chemin prévu, par le bureau, en demande 0,3.

Capture : `docs/screens/2026-12-29_chambre_rideaux_avant_apres.jpg`.

**Ce qui tient.**
- Le relou finit depuis 26 situations bizarres, dont R à quatre moments de la scène des livres, sans jamais rester coincé.
- Moufles finit dix parties sur dix sans mourir.
- Le singe, après 153 essais, n'a rien cassé.

**Ce que l'IA avait mal fait.**
- La veille, elle avait annoncé le raccourci fermé, après cinq chemins choisis à la main. Celui qui passait n'était pas dans la liste. La gruge, elle, cherche sur toute la pièce.
- Le premier essai du singe signalait un livre tombé sur l'ombre. C'était le robot : il renversait la pile à distance, alors qu'en vrai on est sur le bureau.

## 29/12 : la chambre, après le deuxième passage de l'agent joueur

**La demande.** Relancer l'agent joueur sur la chambre, sans rien lui dire de plus qu'à un vrai joueur, puis corriger ce qui l'a bloqué.

**Ce qu'il a fait.** En 75 actions il n'est pas sorti, et il est mort six fois, dont cinq entre le cube, la poubelle et le bureau. Il a compris la lumière dès l'intro et les deux pensées de l'ombre. Mais il devait refaire toute la traversée après chaque mort. Et au pied des tiroirs, où il ne fait pas assez noir pour se redresser, il a cru qu'il manquait de place.

**Les corrections.**
1. Une fois qu'on a trouvé le noir sous le bureau, on y revient quand on meurt.
2. À l'essai : quand il ne fait pas assez noir, l'ombre se hisse, retombe, s'allonge vers le noir le plus proche et le regarde. Aucun texte.
3. Le cube et la poubelle sont plus près du bureau, et la lampe est un peu plus douce. La porte reste fermée : il faudrait 1,6 fois l'encre qu'on a.

Moufles, réglé très maladroit, meurt 10 fois en 14 parties au lieu de 22.

Capture : `docs/screens/2026-12-29_chambre_retour_et_noir_avant_apres.jpg`.

**Ce que l'IA avait mal fait.**
- Le matin, elle annonçait « 0,3 d'encre » pour aller au bureau et « Moufles ne meurt jamais ». C'était le détour le plus sûr, que personne ne prend. En allant d'objet en objet, comme l'agent, le dernier passage prenait bien plus.
- Elle a ensuite accusé la lampe renforcée la veille. En mesurant l'ancienne chambre, le passage était déjà aussi dur avant.

## 29/12 : la chambre, troisième passage de l'agent joueur

**La demande.** Relancer l'agent sur la chambre corrigée, avec une consigne plus curieuse, puis faire trois changements.

**Ce qu'il a fait.** Il n'est pas sorti, mais l'essai s'est arrêté à la 75e action, juste quand il entrait sous le bureau. Cinq morts, dont une seule entre le cube, la poubelle et le bureau (cinq la fois d'avant). Il s'est redressé, a sauté, a essayé de pousser la chaise et le cartable, et a testé F à six endroits.

**Ce qui l'a bloqué.** Le pied du bureau, 5 cm de large, arrêtait net la flaque : il a cru à un « rebord invisible ». Et il est reparti de la chaise alors qu'il était déjà dans l'ombre du bureau.

**Les changements.**
1. La flaque coule autour d'un pied plus fin qu'elle, dans toutes les pièces. Un vrai meuble l'arrête toujours.
2. Le retour sous le bureau compte dès qu'on entre dans son ombre.
3. L'agent a 120 actions dans la chambre. Après un appui sur une touche, il voit la suite du mouvement pendant deux secondes, comme n'importe qui.

**Ce que l'IA avait mal fait.**
- L'ombre qui cherche le noir ne l'a pas aidé, mais l'essai ne prouve rien : l'outil lui montrait l'image moins d'une seconde après la touche, avant la fin du geste.
- Dans l'ancien salon, un test disait que la lumière barrait le passage vers la cuisine le long du mur. En fait la flaque restait coincée sur un pied du meuble de la télé. Dès qu'elle a su le contourner, elle est passée. La pièce n'est plus dans le jeu.

## 29/12 : les tiroirs de la chambre deviennent un escalier

**La demande.** Qu'on puisse trouver la solution sans le dessin : les ombres font un chemin, les tiroirs un escalier.

**Ce que montrait l'agent joueur.** Il comprend dès l'intro qu'il faut sortir par la porte, et suit le chemin d'ombres. Mais il décrit les tiroirs comme fermés : ils n'étaient ouverts que de 17, 10 et 4 cm, et le couvercle du coffre à jouets cachait celui du bas.

**Ce qui change.** Les tiroirs s'ouvrent de 26, 17 et 8 cm, avec du linge clair plié et deux chaussettes qui pendent. Le coffre est avancé de 25 cm. Le dessin des livres ne vient plus qu'au bout de trois minutes.

Capture : `docs/screens/2026-12-29_chambre_tiroirs_avant_apres.jpg`.

**Ce que l'IA avait mal fait.** Elle avait dit que la lampe empêchait d'ouvrir davantage, d'après un calcul fait de tête. En mesurant, le devant des tiroirs est à l'ombre. Elle les a alors ouverts de 30, 20 et 10 cm, un peu trop : il ne restait que 11 cm d'ombre pour passer devant, et c'est le robot qui filme la démo qui l'a montré.

## 29/12 : la chambre, quatrième passage de l'agent joueur

**La demande.** Voir si on trouve sans le dessin. L'essai a été arrêté en route, après 82 actions.

**Ce qu'il a fait.** Il a trouvé l'escalier tout seul, avant le dessin, et visait la pile de livres. Aucune mort entre le cube, la poubelle et le bureau. Il est resté sur le premier tiroir : en flaque, on saute 22 cm, et la marche suivante en fait 23. Il faut être debout, donc se redresser dans le noir, sous le bureau.

**Ce que l'IA avait mal fait.**
- L'ombre qui cherche le noir trompait. Elle sortait à moitié de sa flaque, l'agent l'a crue debout et a sauté pour rien. Retirée.
- Elle a proposé un parapluie pendu au plafond, pour faire le noir au pied des tiroirs. Refusé : le but n'est pas de rendre le jeu simple.

## 29/12 : l'agent joueur sort de la chambre

**Ce qu'il a fait.** 59 actions, une seule mort, aucun dessin. Il suit les ombres jusqu'au bureau, se redresse dessous, remarque « les tiroirs ouverts en escalier », les monte, renverse la pile, descend et passe sous la porte. Les trois essais finis avant lui s'arrêtaient à 75 actions, dans la chambre.

**Ce qui reste flou pour lui.** Il a renversé les livres parce que la touche s'affichait, et ne peut pas dire s'il avait prévu la chute de la lampe. Il ne sait pas combien de temps il peut rester dans la lumière.

**Ce que l'IA avait mal fait.** Il a noté que la touche Entrée ne marchait pas dans le menu. C'était l'outil : il gardait la touche enfoncée. Corrigé.

## 29/12 : le tapis protège, et ça se voit

**La demande.** En lisant la partie de l'agent joueur : il n'a pas compris qu'on est à l'abri sous le tapis, et il ne se comporte pas comme un vrai joueur, plutôt comme quelqu'un qui se réincarne et découvre un monde.

**Ce qui se passait sous le tapis.** L'agent y est passé, sans aucun dégât. Mais il ne voyait que deux yeux pâles sur le tissu éclairé, et il a noté qu'il se dissolvait à la lumière. Le dessin fonçait le tissu avec le noir de l'ombre, puis l'éclaircissait presque autant sur le dessus de la bosse.

**Ce qui change.** La bosse est plus haute, son noir traverse le tissu et ses yeux se plissent de contentement. Rien n'explique qu'on peut passer dessous : ça reste à découvrir.

Capture : `docs/screens/2026-12-29_chambre_sous_le_tapis_avant_apres.jpg`.

**Ce que l'IA avait mal fait.** La consigne de l'agent lui demandait de décrire chaque image et d'avancer par petits gestes : il observait au lieu de jouer. Elle est réécrite. C'est maintenant quelqu'un qui a fini beaucoup de jeux et qui essaie celui-ci chez un ami. Il cherche ce que le jeu attend de lui, bouge franchement et parle en phrases courtes. Il n'en sait pas plus sur le jeu.

## 29/12 : l'agent joueur joue comme un joueur, et trois défauts se montrent

**Ce qu'il a fait.** Sorti de la chambre en 112 actions et 6 morts, sans le dessin des livres. Il a un but avant même d'avoir la main (« sauter d'ombre en ombre jusqu'à la porte »), cherche à éteindre la lampe, ouvre les réglages pour lire les touches, et remarque que « les tiroirs ouverts font comme un escalier ». Son meilleur moment : la lampe qui tombe.

**Trois défauts du jeu, corrigés.**
- Le tapis avait sous la lampe la couleur du plancher. L'agent est passé trois fois dessous en se croyant dans la lumière, et n'a jamais écrit le mot « tapis ». Il est maintenant vert, avec deux bandes claires.
- Les réglages donnaient toutes les touches dès le début : une dizaine d'actions perdues à essayer « déplacer » et « s'étirer », qui s'apprennent dans la cuisine. Elles sont écrites « ??? » tant que le jeu ne les a pas montrées.
- Debout contre le coffre à jouets, l'ombre disparaissait tout à fait : le jeu ignorait un meuble trop près d'elle, pour ne pas la confondre avec elle-même. On voit de nouveau ses yeux.

**Ce qu'on garde.** Quatre morts derrière la corbeille, tout près de la lampe. L'endroit est bien éclairé et il a compris que c'était un piège : c'est une difficulté, pas un défaut.

**Ce que l'IA avait mal fait.** Le matin même, elle avait rendu la bosse du tapis plus visible sans voir que le tapis lui-même ne se voyait pas. Et sa première correction du coffre dessinait quatre yeux sous la chaise, les vrais et deux de plus : vu sur une image de contrôle, corrigé.

**La suite.** L'agent joueur est abandonné : il a montré de vrais défauts, mais il ne réagira jamais assez comme une personne pour dire si l'on comprend le jeu. Le bilan : `docs/agent_joueur.md`.

## 29/12 : cinquante améliorations, une par une

**La demande.** Trouver cinquante améliorations (détails, gestes, compréhension, image, vitesse), puis les faire une par une : après chacune, on garde, on corrige ou on retire.

**La première : un chronomètre.** `tools/tests/mesure_vitesse.sh` mesure chaque endroit du jeu, avant et après un changement : le temps du code, ce que la carte dessine, la mémoire vidéo.

**Ce qu'il a montré.**
- Le code prend moins de 1 ms par image, sur les 16,7 dont on dispose. Ce n'est pas lui qui fait ramer.
- Dans la chambre, 596 objets sont redessinés à chaque image pour les seules ombres, deux fois plus que ce que l'on voit. À la cuisine et au jardin : aucun.
- La maison garde 246 Mo de textures en mémoire, la chambre 128.

**Ce que l'IA avait mal fait.** Elle avait mis dans la liste deux allègements du code (le capteur de lumière, les réglages renvoyés à la carte) sans les avoir mesurés. Ils auraient gagné un dixième de milliseconde : retirés, remplacés par les ombres de la chambre.

**Les ombres de la chambre : non.** Tous les meubles réunis en un seul meuble d'ombre invisible, 66 objets redessinés au lieu de 596, même image. Sur la vraie carte : 0,1 ms de gagné sur 22. Abandonné avant d'entrer dans le jeu. Ce qui coûte (6 ms), c'est d'adoucir le bord des ombres, pas de redessiner les meubles.

**La limite d'images : gardée.** Un choix 30, 60 ou Libre dans les réglages d'image, à 60 au départ. À 30, le PC chauffe moins. Vérifié dans le jeu : 30 et 60 images par seconde, pile.

Capture : `docs/screens/2026-12-29_reglages_images_par_seconde.jpg`.

**Ce que l'IA avait mal fait.** Sa photo des réglages a écrasé les réglages d'image du joueur, et sa vérification complète a écrasé la partie enregistrée. Ses outils ont maintenant leur propre dossier de sauvegarde.

**La pause automatique : gardée.** On quitte la fenêtre du jeu, il se met en pause tout seul et le PC se repose (15 images par seconde). Si une scène joue, il attend qu'elle finisse. Au retour, la pause reste ouverte : on reprend quand on veut.

**R pendant une scène : gardée.** Le robot « singe » avait cru voir un étirement bloqué après avoir lâché C. La vraie cause : R pendant une scène renvoyait l'ombre au départ, et la caméra restait sur la scène. R attend maintenant la fin de la scène.

**La touche grisée lisible : gardée.** Devant le frigo ouvert, une touche grisée devenait transparente et ne se lisait plus. Sa plaque sombre reste maintenant pleine ; seuls la lettre et le mot sont gris. Capture : `docs/screens/2026-12-29_hud_touche_grisee.jpg`.

**Les dessins qui s'accélèrent : gardés.** Ses dessins bloquaient les touches une dizaine de secondes. Après 1,5 s, une touche d'action les fait défiler plus vite, sans rien sauter : 5,4 s au lieu de 9,9. Se déplacer n'y change rien.

**Le morceau qui bat : gardé.** Sur le buffet de la cuisine, le morceau bleu passait pour l'ombre elle-même. Il est plus petit, tout rond, et bat comme un cœur ; quand elle s'approche, sa flaque bat avec lui. Capture : `docs/screens/2026-12-29_cuisine_morceau_qui_bat.jpg`.

**Ses yeux dans l'image : gardés.** Derrière le coffre à jouets de la chambre, l'ombre sortait de l'écran, ou n'y laissait qu'un œil. Ses deux yeux s'arrêtent maintenant au bord de l'image. Capture : `docs/screens/2026-12-29_chambre_yeux_au_bord.jpg`.

**Les dessins de la chambre à jour : gardés.** Ils montraient l'ancienne chambre. Refaits sur celle d'aujourd'hui : les tiroirs en escalier, le cube et la corbeille près du bureau. Capture : `docs/screens/2026-12-29_chambre_dessins_a_jour.jpg` (en haut à gauche, l'ancien).

**Sous la porte de la chambre : gardé.** Elle passait dessous sans changer de forme. Elle se tasse contre le bois, plisse les yeux, puis devient mince et longue et file ; le noir ne vient qu'une fois à moitié passée. Capture : `docs/screens/2026-12-29_chambre_sous_la_porte.jpg`.

**Le rond quand elle s'étire : gardé.** On voyait mal où l'étirement commence et où il finit. L'ombre réagit comme de l'eau : un rond se referme sur elle quand elle s'y fond, un autre s'élargit là où elle ressort. Capture : `docs/screens/2026-12-29_cuisine_onde_etirement.jpg`.

**Le geste pour saisir et pour lâcher : gardé.** Ses mains arrivaient d'un coup sur l'objet. Elle recule, ouvre les bras et ses mains claquent dessus ; pour lâcher, elles décollent et elle les secoue. La poussée n'attend pas le geste. Capture : `docs/screens/2026-12-29_hall_saisir_lacher.jpg` (lignes 1 et 3, avant ; 2 et 4, après).

**Le côté brûlé qui se rétracte : gardé.** On voyait qu'elle brûlait, pas de quel côté. En flaque, le bord touché par la lumière se retire et se dentelle, et elle se serre du côté de l'ombre. L'encre perdue est la même. Capture : `docs/screens/2026-12-29_ombre_cote_brule.jpg` (en haut, avant).

**Elle s'ébroue après une grosse brûlure : gardé.** Rien ne montrait son soulagement. Arrêtée à l'abri après avoir perdu près d'un tiers de son encre, elle se secoue comme un petit chien, avec quelques gouttes ; le premier pas l'interrompt. Capture : `docs/screens/2026-12-29_ombre_s_ebroue.jpg`.

**Elle sursaute au tonnerre : gardé.** L'orage grondait dans le jardin sans qu'elle réagisse. Elle bondit sur place, les yeux grands et les oreilles dressées ; après trois coups, elle s'habitue et ne fait souvent que tressaillir. On garde les commandes. Capture : `docs/screens/2026-12-29_ombre_sursaut_tonnerre.jpg` (sursaut déclenché dans la maison, pour mieux la voir).

**La porte du frigo : gardée.** Ouverte, elle était vide et presque blanche sous la lampe. On voit sa couleur, et trois étagères avec du lait, de la confiture et des œufs. La lampe est la même, et rien de tout cela ne fait d'ombre. Capture : `docs/screens/2026-12-29_cuisine_porte_du_frigo.jpg` (à gauche en haut, avant).

**La poignée du frigo : corrigée, puis gardée.** Remarque de Clément : la poignée était trop basse pour qu'elle ait besoin de s'étirer. Elle était à hauteur de sa tête, et l'IA ne l'avait pas vu : ses tests mesuraient seulement que les mains touchent la poignée. Elle est maintenant au milieu de la porte ; ses bras filent jusque-là (8 fois leur taille), et le dessin « trop haut » dit enfin vrai. Capture : `docs/screens/2026-12-29_cuisine_poignee_du_frigo.jpg` (en haut à gauche, avant).

**La tache de lune de la salle de bain : gardée.** Sur le carrelage, la lune faisait un rectangle blanc avec un gros halo. Carrelage et faïence sont plus sombres, l'ambiance de la pièce est réglée à part : on voit les carreaux et le bord de la lumière. La lune est la même. Capture : `docs/screens/2026-12-29_bain_tache_de_lune.jpg` (à gauche, avant).

**Le haut du mur de la cave : gardé.** Une ligne claire en pointillé brillait en haut du mur de l'escalier : c'était sa tranche, éclairée. Le plan supposait un réglage des ombres, et se trompait : ce mur s'arrête 5 cm plus bas que les autres, et le cache noir l'oubliait. Capture : `docs/screens/2026-12-29_cave_haut_du_mur.jpg` (en haut, avant).

**Le halo plus doux : gardé.** Le rond bleu autour de la flaque était très vif dans les pièces sombres et s'effaçait dans les claires. Sa force suit maintenant l'exposition de la pièce : à peu près la même partout. Il est plus pâle dans la cave, à surveiller. Capture : `docs/screens/2026-12-29_ombre_halo_plus_doux.jpg` (en haut, avant : hall, cave, salle de bain, chambre).

**L'encre qui la quitte : gardée, gouttes grossies.** Quand elle brûle, des gouttes se détachent, montent et s'évaporent. Clément doutait qu'on les voie : depuis la caméra du salon, on ne les voyait pas. L'IA ne les avait jugées que sur des photos prises de près. Elles ont maintenant une taille minimale à l'écran. Capture : `docs/screens/2026-12-30_ombre_encre_qui_la_quitte.jpg` (à gauche, avant).

**Les objets qui basculent quand elle les touche : pas gardé.** L'IA l'avait d'abord fait si faible qu'on ne le voyait pas depuis la caméra du salon, puis plus fort. Clément n'en veut pas : tout est retiré.

**Trois défauts du plan n'existaient plus.** La lune étirée du salon, les points blancs du hall et le fond vide à droite du jardin : l'IA les avait relevés sur d'anciennes captures, sans vérifier dans le jeu.

**Des yeux qui dorment dans les ronds vides : gardé.** Les trois ronds vides en haut à gauche ne disaient rien. Deux yeux fermés y respirent, et s'ouvrent une seconde quand elle retrouve un morceau : on devine qu'il en manque, sans un mot. Capture : `docs/screens/2026-12-30_interface_yeux_des_ronds_vides.jpg` (en haut à gauche, avant).

**Sa démarche quand elle est à bout : gardée.** Sous un tiers d'encre, ses oreilles tombent, son dos s'arrondit et ses pieds traînent, à la même vitesse : il n'y a pas de barre de vie, c'est son corps qui le dit. Au salon, de loin, on ne voit guère que son dos courbé. Capture : `docs/screens/2026-12-30_ombre_a_bout_d_encre.jpg` (à gauche, en forme).

**Les boutons de la manette à l'écran : gardé.** L'écran montre les boutons de l'appareil qu'on vient d'utiliser, aux noms de la marque. « S'étirer » passe de RB à la gâchette droite. Capture : `docs/screens/2026-12-30_interface_boutons_manette.jpg`.

**La luminosité : gardée.** Un curseur de 80 à 130 % dans l'onglet Image. Seule l'image change, pas la lumière qui brûle. Capture : `docs/screens/2026-12-30_menu_luminosite.jpg`.

**Les vibrations de la manette : gardées.** Elle vibre quand l'ombre brûle, pousse, tombe de haut ou disparaît, et une case les coupe. Jamais essayé avec une vraie manette.

**Les éclairs doux : gardés.** Une case, décochée au départ, pour les yeux sensibles : le ciel blanchit trois fois moins et ne vacille plus. La lumière qui brûle garde sa force et son rythme. Capture : `docs/screens/2026-12-30_menu_eclairs_doux.jpg`.

**Le carnet : gardé.** Dans la pause, on revoit les dessins qu'elle a déjà faits, et seulement ceux-là. Capture : `docs/screens/2026-12-30_menu_carnet.jpg`.

**La manette dessinée : idée de Clément, gardée.** Il voulait voir une manette Xbox dans l'onglet Touches. Elle remplace la liste dès qu'on prend la manette, avec l'action de chaque bouton, et « ??? » pour ce qu'elle n'a pas appris. Un test a trouvé un défaut de l'IA : le premier appui sur A décochait les vibrations. Capture : `docs/screens/2026-12-30_menu_manette_dessinee.jpg`.
