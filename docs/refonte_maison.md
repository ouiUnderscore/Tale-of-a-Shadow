# Refonte du level design de la maison

*Plan du 23/12. Les nouvelles pièces sont dans le jeu depuis le 23/12 ; ce document remplace le parcours de la maison de `docs/maison_tutoriel.md`. Les anciennes pièces restent dans le dépôt jusqu'à l'essai complet.*

**Le parcours** : chambre → étage, hall, salle de bain → tuyau → cuisine → cave, salon, hall → jardin. Les passages, les entrées et les pouvoirs passent par `Monde`, comme dans le reste du jeu. « S'étirer » n'est acquis qu'une fois la cuisine finie. Vérifié par `tests/test_demo.gd`.

## Pourquoi tout reprendre

Seule la chambre tient. Elle se comprend en la regardant :

1. **Le but est donné** avant de jouer : le prologue montre le corps emporté (le retrouver) et la règle (la lumière brûle).
2. **La sortie se voit** dès l'arrivée : la porte, et le jour dessous.
3. **Le chemin est fait des ombres** des objets éclairés : on lit la pièce en îlots.
4. **Un coin de noir total** permet de se redresser.
5. **La forme humaine sert** : atteindre la pile de livres, en haut.
6. **L'action change la lumière** sous nos yeux : la lampe tombe, le passage s'ouvre.

Partout ailleurs, la cause et l'effet sont dans deux pièces différentes. Le fusible de la cave éteint le perron du hall. La lampe de secours s'allume là où l'on n'est pas. La salle de bain sert à rejoindre la cuisine. Le joueur ne voit ni le but ni la conséquence, et l'on a dû empiler des cinématiques et des textes pour l'expliquer.

Ce que tu as relevé, pièce par pièce :

| Pièce | Ce qui marche | Ce qui ne va pas |
|---|---|---|
| Chambre | tout | — |
| Hall | — | vide ; les bottes ne servent à rien ; la lampe de secours à la porte, on ne sait pas pourquoi. Son rôle : le hub, là où est la sortie, inaccessible |
| Salle de bain | la buée | mal amenée : il faut comprendre la buée, penser à la douche puis au lavabo. Le joueur doit vouloir aller dans les tuyaux **dès le début** |
| Cuisine | — | l'apparition du pouvoir est bancale ; trop de lumière, peu de visibilité ; pas de ligne droite |
| Cave | le disjoncteur | pas assez utilisé |
| Salon | l'idée des chaînes, le ventilateur | ne sert à rien ; les deux ensemble, peut-être trop |

## Les décisions (23/12)

- **On repart d'une feuille blanche** pour le parcours ; on réutilise les décors et les mécaniques qui tiennent. Pas de délai serré.
- **Chaque pièce suit la recette de la chambre** : sortie visible, chemin d'ombres, coin de noir total, un objet que seule la forme humaine atteint, une action qui change la lumière à l'écran.
- **Le hall est un hub en étoile** : la sortie y est, visible et inaccessible. Chaque pièce part du hall et y revient.
- **Une seule lumière barre la porte : le perron.** Il s'éteint au disjoncteur de la cave.
- **Le fusible unique change la maison.** Chaque position donne le courant à une partie de la maison et l'enlève au reste. On atteint le tableau tôt, et on y revient souvent.
- **On ne peut pas sauter d'étape.** C'est la contrainte la plus forte du plan (voir plus bas).
- **Chaque pièce ouvre un accès** : elle règle un des problèmes qui restent devant la porte d'entrée une fois le perron éteint.
- **Les canalisations servent à circuler** d'une pièce à l'autre autrement que par les portes. Trois rôles sont possibles (accès à la cave, réseau entre pièces, pièce fermée) : à choisir sur plan.
- **Le salon garde une vraie énigme** : les chaînes de la télé et le ventilateur sont de bonnes idées, mais les deux ensemble font peut-être trop.
- **« S'étirer » est gardé, mais refait entièrement, avec toi.**
- **Le passage par les tuyaux est une seule séquence, sans chargement** (23/12). L'animation du robinet de la cuisine (le bras qui tourne, l'eau qui chasse l'ombre) plaît : on la garde, pas forcément dans la cuisine. Elle est fusionnée avec la descente en vue subjective. Pendant le tuyau, la pièce d'arrivée se charge en arrière-plan ; au flash blanc de la sortie, on bascule directement sur le jaillissement par le robinet, sans fondu au noir. Une séquence réutilisable, branchable sur n'importe quel robinet ou évier de la nouvelle maison.
- **Expliquer** : le décor d'abord ; des cinématiques sans compter pour les conséquences hors de la pièce ; les pensées de l'ombre pour poser le but et relancer.

## Le cœur : la porte d'entrée

Tout le parcours sert à rendre cette porte franchissable. Elle porte donc toutes les « serrures », et le joueur doit les voir dès la première visite du hall :

1. **Le perron**, derrière la porte : la lumière qui brûle sous le seuil. Il s'éteint au tableau de la cave.
2. **D'autres problèmes, visibles dès le début**, qui restent quand le perron est éteint. Chacun est réglé par une pièce. Pistes, à choisir :
   - **un boudin de porte** (le coussin long contre les courants d'air) qui bouche le jour sous la porte : il faut le tirer, donc être debout, donc du noir total devant la porte ;
   - **le jour sous la porte trop fin** pour une flaque : il faut « s'étirer » ;
   - **le lustre du hall**, qui éclaire tout le sol devant la porte : sur un circuit, à couper au bon moment ;
   - **la lampe de secours**, cette fois expliquée : elle s'allume quand le perron s'éteint (on la voit charger, sa diode, dès le début, avec son câble jusqu'à la prise) ;
   - **un objet du hall à déplacer** (portemanteau, porte-parapluie, bottes) pour que son ombre couvre le seuil.

Le joueur fait la liste lui-même en regardant la porte : « la lumière dehors ; ce coussin ; cette lampe par terre ». Chaque pièce raye une ligne.

### Décidé pour la porte (23/12)

- **Trois obstacles**, perron compris.
- **Le jour sous la porte est trop fin** pour la flaque : il faut « s'étirer ».
- **Pas de lampe de secours par terre.**
- **À chaque retour au hall, un plan court** sur la porte montre l'obstacle levé.
- **Troisième obstacle :** on ne s'étire que le long d'une ombre portée, et aucune n'atteint la porte. Le salon la fournit : on ouvre sa porte de l'intérieur, la lumière de la télé traverse le hall et allonge l'ombre du portemanteau jusque sous la porte d'entrée.

| Obstacle | Ce qui le lève |
|---|---|
| Le perron brûle le seuil | la cave : le fusible quitte le circuit du perron |
| Le jour est trop fin | la cuisine : on y apprend à « s'étirer » |
| Aucune ombre n'atteint la porte | le salon : sa porte ouverte, la bonne chaîne, le fusible sur le salon |

## La contrainte : ne pas pouvoir sauter d'étape

Avec un seul fusible, l'enlever du circuit du perron l'éteint tout de suite. Si le perron était la seule serrure, la démo se jouerait en un geste. D'où la règle :

- **Le perron éteint ne suffit jamais.** Les autres serrures de la porte demandent ce que les pièces ont ouvert.
- **Chaque pièce a besoin d'un circuit précis** (allumé ou éteint) pour être jouée. On revient donc au tableau entre deux pièces, et l'ordre vient de ce qu'une pièce a ouvert l'accès à la suivante.
- **Le fusible ne casse jamais le jeu** : chaque position est réversible, et le coin du tableau reste toujours dans le noir.

## La fuite d'eau : du hall à la salle de bain (décidé le 23/12)

**Le désir.** Dans le hall, le câble du perron file sous la porte de la cave. Elle est verrouillée, et son jour est trop fin pour la flaque.

**L'idée.** L'eau d'une fuite descend l'escalier et se glisse sous cette même porte : elle passe là où l'ombre ne passe pas. On la remonte, marche après marche, jusqu'à la salle de bain. Aucun texte.

**Pas tout de suite (décidé après l'essai du 23/12).** Le joueur découvre d'abord le hall. L'eau ne vient qu'une fois l'entrée et la porte de la cave vues de près, ou après une minute au rez-de-chaussée. Un plan la montre alors qui descend, puis passe sous la porte.

**La suite, dans la salle de bain (décidé après le même essai).** Tout vient de la douche. Son rideau n'est tiré qu'à moitié : on la voit goutter et fumer, et la fuite sort de dessous la baignoire. Par moments, une bouffée de vapeur touche le miroir : le reflet baisse, puis revient. C'est la solution, en petit. Avant, l'eau venait du siphon du lavabo, et rien ne faisait penser à la douche.

| Recette | Dans la salle de bain |
|---|---|
| Sortie visible | la bonde du lavabo, qui luit |
| Lumière | la lune, renvoyée par le miroir en travers de l'alcôve |
| Noir total | la moitié de la baignoire derrière le rideau |
| Forme humaine | ouvrir l'eau chaude de la douche |
| Action sur la lumière | la buée couvre le miroir, la bande pâlit |

**Comment elle est faite.** `tools/blender/fuite.py` pose des nappes minces, avec des flaques irrégulières, le long des joints du carrelage et des lames du parquet. Entre deux marches, l'eau goutte (`scripts/prototypes/fuite.gd`, `shaders/fuite_eau.gdshader`). Aucune lueur propre. Les gouttes sont de simples billes : une première version, avec un shader à part, accompagnait un blocage de la carte graphique.

## Le hall refait (23/12)

Même scène que le salon (touche 2). Décor : `tools/blender/hall_refonte.py`.
- **La porte d'entrée** : sa vitre luit quand le perron est allumé, on le voit de tout le hall. Son jour fait 1,5 cm.
- **Le portemanteau** : la télé rase le sol, donc seuls ses 20 premiers centimètres font l'ombre qui mène à la porte. Son pied est un porte-parapluies rond de 22 cm de rayon. Ne pas l'affiner.
- **La porte de la cave**, sous le palier. Le câble du perron et la fuite passent dessous tous les deux.
- **La lune** tombe en bandes sur le bas de l'escalier. Elle entrait aussi au salon, par la baie : un toit de terrasse et un auvent l'arrêtent.
- **L'escalier** se monte et se descend. En haut, on passe en flaque sous la porte de la salle de bain.
- **Le perron éteint** : la première fois qu'on revient sans le courant de l'entrée, un plan court montre la vitre noire de la porte, puis son jour, encore trop fin.
- **Pas encore là** : l'œil de la tempête par la fenêtre du palier.

## « S'étirer » et la cuisine (décidé le 23/12)

**Pourquoi le pouvoir était bancal.** On appuyait une fois et le jeu choisissait tout : il filait au point le plus loin de la lumière, d'un coup, en changeant d'ombre au passage. Le joueur ne décidait ni la direction ni la distance.

**La nouvelle commande : maintenir et diriger.**
- On maintient la touche et l'on avance soi-même le long d'une ombre portée, à son rythme, comme un élastique : une partie de la flaque reste au départ.
- On relâche avant le bout : on revient au départ, sans perte.
- Arrivé au bout, on y passe tout entier.
- Étirée, l'ombre est assez fine pour un jour trop fin pour la flaque.

**D'où vient le pouvoir : la lumière rasante.** Pas de goutte à ramasser. Une lumière au ras du sol allonge toutes les ombres, et la nôtre avec.

**Fiche de la cuisine, sur la recette de la chambre**

| Recette | Dans la cuisine |
|---|---|
| Sortie visible | la porte de la cave, en face du robinet, au jour trop fin : le même problème que la porte d'entrée |
| Lumière | une seule : le frigo entrouvert, au ras du sol. Plus de plafonnier, plus de hotte |
| Chemin d'ombres | court, du robinet au sol, puis jusqu'au coin noir |
| Noir total | un coin hors de l'éventail du frigo |
| Forme humaine | ouvrir le frigo en grand, puis pousser le tabouret, caché derrière lui |
| Action sur la lumière | le frigo s'ouvre : toutes les ombres s'allongent d'un coup, la nôtre aussi |
| Final | l'ombre du tabouret fait une ligne droite jusque sous la porte ; on s'y étire |

**La cave a deux portes.** Celle de la cuisine, et une autre sous l'escalier du hall, verrouillée côté cave. On ouvre le verrou de l'intérieur, et le raccourci reste ouvert : revenir au tableau devient rapide. Le courant sur le salon éteint le frigo, donc on ne repasse pas par la cuisine, et l'on n'est pas coincé.

**Le prototype gris (23/12, validé).** Des blocs, la vraie lumière, le nouveau « s'étirer ». Son jeu (`scripts/prototypes/cuisine_grise.gd`) sert de base à la pièce finie :
- on ouvre le frigo sans brûler : l'ombre recule avec la porte, qui la cache tout du long ;
- on garde le noir total en poussant le tabouret : il sert de bouclier ;
- la flaque bute sur le jour de la porte de la cave (1,5 cm), l'ombre étirée y passe (8 mm) ;
- avant l'ouverture du frigo, la porte de la cave ne reçoit rien et le pouvoir n'est pas connu.

**Ce que le prototype a changé**
- Le tabouret part du noir, derrière la porte du frigo (9,0 ; 5,0), et non du milieu du faisceau : là, il fallait traverser 1,3 m de lumière mortelle pour l'atteindre. Il va jusqu'à (9,0 ; 4,4), sur la même ligne vers la porte.
- Il doit être plein (coffre, pouf) : entre des pieds, la lumière passerait et couperait l'ombre.
- On ne s'étire que dans une ombre qui **se découpe**, avec de la lumière des deux côtés à moins de 70 cm. L'ombre d'un objet, oui ; le noir d'une pièce, non. Sans cette règle, la télé allumée faisait de tout le hall une ombre portée, et l'on sortait sans résoudre l'énigme.
- « Au bout », c'est quand il n'y a plus d'ombre devant soi, ou dès que l'on a passé un jour trop fin. Le passage est alors automatique.

**La cuisine refaite (23/12, à essayer).** `scenes/prototypes/cuisine_refonte.tscn`, ou la touche 5 en jeu. Décor : `tools/blender/cuisine_refonte.py` ; vérifié par `tests/test_cuisine_refonte.gd`.
- Mêmes cotes et même énigme que le prototype. Ce qui fait une ombre utile n'a pas bougé.
- On arrive dans le bac de l'évier, et l'on en sort d'un saut.
- Le tabouret est un petit tonneau plein. Une bouteille, une cagette et un seau sont dans le faisceau ; leurs ombres vont ailleurs que vers la porte.
- Une seule lumière, le frigo. La fenêtre montre la nuit et le perron, sans rien éclairer.
- L'image s'adapte quand le frigo s'ouvre, comme un œil. La mesure de lumière n'en dépend pas.

*Reste à faire :* fermer l'arche entre le salon et la cuisine, sinon on évite les tuyaux.

## Le salon et les trois passages à la cave (décidé le 23/12)

**Le principe.** Ouvrir la porte du salon demande la forme humaine, donc le noir total. En flaque, on entre et on sort par-dessous sans problème, dans l'ombre du pouf. Mais la poignée est haute : il faut monter sur le pouf, et là-haut on n'est plus caché. Trois circuits, et chacun a son prix :

| Fusible sur | Ce qui s'allume | Sur le pouf, devant la porte du salon | Ailleurs |
|---|---|---|---|
| **Entrée** (au départ) | le perron, la lampe de la terrasse, le frigo | la lampe de la terrasse y arrive par la baie : on retombe en flaque | la porte d'entrée brûle |
| **Salon** | la télé | la télé y arrive, même sur la chaîne la plus sombre : on retombe en flaque | le perron est éteint |
| **Cave** | l'ampoule de la cave | **noir total** : on se redresse | l'escalier de la cave brûle, sauf si l'on a tiré la tirette de l'ampoule |

**Les trois passages**
1. **Fusible sur le salon.** La télé marche. De la télécommande, sur l'accoudoir du canapé, on change de chaîne. Dans le hall, le fil de lumière sous la porte change avec elle : sur la neige, il file vers le portemanteau. Le joueur comprend qu'il manque la porte ouverte.
2. **Fusible sur la cave.** Le salon est noir. On se redresse, on monte sur le pouf et on tire l'écharpe pendue à la poignée. La porte s'ouvre vers le salon et bute sur le pouf : on le pousse, elle finit de s'ouvrir seule.
3. **Fusible de nouveau sur le salon.** En remontant dans le hall, la récompense est immédiate : la lumière traverse, l'ombre du portemanteau atteint la porte d'entrée.

**Ce qu'on ne peut pas sauter.** La porte ne s'ouvre que fusible sur la cave, et la sortie n'existe que fusible sur le salon : il faut les deux. Un joueur qui connaît la solution peut ouvrir la porte d'abord et choisir la chaîne ensuite : deux passages au lieu de trois. C'est accepté, sauf avis contraire.

**Fiche du salon, sur la recette de la chambre**

| Recette | Dans le salon |
|---|---|
| Sortie visible | la porte vers le hall, qu'il faut ouvrir et non franchir |
| Lumière | la télé, dont la force dépend de la chaîne |
| Chemin d'ombres | du pouf au canapé, dans leurs ombres |
| Noir total | toute la pièce, fusible sur la cave |
| Forme humaine | l'écharpe pendue à la poignée, depuis le pouf |
| Action sur la lumière | changer de chaîne : le fil sous la porte change |

Le ventilateur quitte le parcours. La tirette de l'ampoule, déjà faite, est gardée. Au salon, une mort ramène sous le canapé, dans le noir.

**Le salon refait (23/12, validé).** `scenes/prototypes/salon_refonte.tscn`, ou les touches 2, 3, 6 et 7 en jeu : le salon et le hall avec leur décor (`tools/blender/salon_refonte.py`, `hall_refonte.py`) (depuis, la cave aussi). Les trois passages sont joués en entier par `tests/test_salon_refonte.gd`, essais de triche compris. L'ancien salon reste dans la démo tant que la maison n'est pas toute refaite.

**Ce que le salon a changé**
- Le pouf fait 38 cm, pas 50 : l'ombre debout saute 43 cm.
- La poignée reste hors d'atteinte, même du pouf : on tire une écharpe qui y pend.
- Le pouf laissé devant la porte ferait lui aussi une ombre vers l'entrée. Ce qui oblige à le pousser, c'est la porte, qui bute dessus.
- La télé est plus forte sur les chaînes sombres (film 9, météo 6, dessin 5,6). Sous 0,1 sur le pouf, on ne pouvait pas s'y redresser mais on y restait debout, et l'on sautait le passage dans le noir.
- La lanterne de la terrasse se voit par la baie, et s'éteint avec le circuit de l'entrée.
- Au salon, l'image s'adapte à la télé, comme un œil : sinon la neige brûle tout l'écran. La mesure de lumière n'en dépend pas.

## La salle de bain refaite (23/12)
Même scène (touche 3) : on part maintenant de l'étage, devant la chambre. Décor : `tools/blender/bain_refonte.py` ; jeu : `scripts/prototypes/bain_refonte.gd` ; vérifié par `tests/test_bain_refonte.gd`.

**Le déroulé**
1. On remonte la fuite jusque sous la porte. Un plan montre la douche qui goutte et fume ; une bouffée part vers le miroir, le reflet au sol baisse, puis revient.
2. En jeu, les bouffées continuent, plus faibles. Le reflet tue toujours qui le traverse, même à ce moment-là.
3. Derrière la moitié tirée du rideau, c'est le seul noir total de la pièce. On s'y redresse, puis on marche jusqu'au robinet rouge et on ouvre l'eau chaude.
4. Le miroir s'embue, le reflet s'éteint ; le plan finit sur la bonde du lavabo, où luit la cuisine. On traverse et l'on y coule.

**Les choix**
- La buée, la lune et la hauteur des marches sont celles de l'ancienne pièce : ça marchait. Ce qui change, c'est le plan (porte au fond à gauche, baignoire au milieu) et la douche visible dès l'entrée.
- L'alcôve du lavabo dépasse de la cuisine de 1 m environ : dans les 4 m de la carte, la baignoire et le reflet se touchaient.
- La lune entre ici par le toit, pas du même côté que dans le hall. On ne voit jamais les deux ensemble, et chacune n'éclaire que sa pièce.

**La maison se joue à la suite** : la bonde mène à la cuisine, et la porte de la cave de la cuisine ramène au palier de la cave.

## Du lavabo à l'évier : le tuyau et le robinet (23/12)
Une seule séquence, sans écran de chargement (touche 3, par la bonde du lavabo). Code : `scripts/prototypes/tuyau_refonte.gd` (la descente) et `scripts/prototypes/robinet.gd` (la sortie). Vérifié par `tests/test_bain_refonte.gd`.

1. **La bonde.** L'ombre coule dedans, la caméra la suit dans le trou.
2. **Le tuyau**, en vue subjective, 17 s. La cuisine se charge pendant ce temps. Le saut abrège.
3. **Le flash blanc.** On bascule sur la cuisine derrière le blanc ; il se lève quand elle est affichée. Si elle n'est pas prête (saut trop tôt), le blanc tient jusque-là.
4. **Le robinet.** Le bras d'encre sort du bec, ouvre l'eau, et l'eau chasse l'ombre dans le bac. L'eau reste ouverte.

Capture : `docs/screens/2026-12-23_tuyau_robinet.png`.

R recommence la cuisine depuis le bac, sans rejouer le robinet. La séquence sert à n'importe quel évier : `Tuyau.partir(arbre, scène, provenance)` d'un côté, un `Robinet` posé sur le bec de l'autre.

## La cave refaite (23/12, validée)
Même scène (touche 6) : on y arrive de la cuisine, sur le palier. Décor : `tools/blender/cave_refonte.py`. Vérifié par `tests/test_cave_refonte.gd`.

**Le déroulé**
1. **Le palier**, toujours noir. Trois choses à voir : le verrou de la porte du hall, la cordelette de l'ampoule, l'eau qui descend.
2. **La cave.** La lampe de l'allée entre par le soupirail et barre le sol ; l'ombre du ballon d'eau chaude mène au tableau.
3. **Le tableau**, en haut d'un marchepied, debout. Un appui déplace le fusible : entrée, puis cave, puis salon.
4. **La remontée**, puis le verrou : la porte s'ouvre et reste ouverte.

**Les choix**
- Le premier appui allume l'ampoule de la cave au-dessus du joueur, à l'abri dans son coin : une erreur sans danger, qui montre la règle. La caméra suit alors le câble jusqu'à la cordelette du palier.
- Le verrou et le fusible peuvent se faire dans n'importe quel ordre. Sortir d'abord ne fait rien gagner : la porte d'entrée brûle encore.
- Sur le palier, l'ampoule n'arrive jamais : une mort y ramène, quel que soit le fusible.
- Le circuit de l'entrée tient tout ce qui éclaire dehors (perron, allée, terrasse), et le frigo.
- Les marches ont des contremarches : sans elles, la flaque glissait sous l'escalier.
- Dehors, une haie arrête la lune : elle entrait par le soupirail et laissait une tache qui brûle, même courant coupé.

**Pas encore là** : la porte de la cuisine est fixe, puisque la pièce derrière n'est pas refaite. Son mur extérieur manque aussi : il est remplacé par un écran invisible.

## La carte (23/12, validée)

![La carte de la maison](carte_maison.svg)

Dessinée et calculée par `tools/plans/carte_maison.py`, avec la formule du capteur de lumière du jeu : changer une cote, relancer, et les mesures se refont. Les murs et le mobilier y sont ; les collisions et le vrai rendu restent à vérifier dans le prototype.

**Ce qui bouge par rapport à la maison actuelle**
- **Hall** : la porte d'entrée glisse de 1 m vers la droite, la porte du salon se rapproche de la façade. Sans ça, la télé ne pouvait pas viser l'entrée.
- **Salon** : retourné, la porte du hall à droite, la télé à gauche. Le canapé descend pour laisser passer la lumière. L'arche vers la cuisine disparaît.
- **Cave** : son escalier passe sous celui du hall. Son palier, sous le balcon de l'étage, a deux portes face à face : le hall et la cuisine.
- **Cuisine** : retournée, le frigo à droite, la porte de la cave à gauche. Le plan de travail s'arrête avant cette porte.
- **Une lampe de terrasse**, dehors, devant la baie du salon, sur le même circuit que le perron. Celle du perron ne pouvait pas atteindre le salon.

**Ce que disent les mesures** (0,1 : ça brûle ; sous 0,02 : noir total)

| Mesure | Valeur | Ce que ça veut dire |
|---|---|---|
| Seuil de la porte d'entrée, télé sur la neige | 0,20 à 0,27, sur toute sa largeur | éclairé partout, une ombre s'y découpe bien |
| Seuil, autres chaînes | 0,06 à 0,07 | trop faible : seule la neige donne une ombre franche |
| Ombre du portemanteau | 2 m de long, couvre tout le seuil | le chemin final |
| Pouf laissé devant la porte | cache 59 points du seuil sur 91 | son ombre servirait aussi : c'est la porte qui oblige à le pousser |
| Sur le pouf, télé allumée | 0,14 (film) à 0,52 (neige) | on ne tient pas debout, quelle que soit la chaîne |
| Porte de la cave, frigo entrouvert | 0 | rien à étirer : il faut ouvrir le frigo |
| Porte de la cave, frigo ouvert | 0,20 à 0,23 | éclairée partout |
| Ombre du tabouret, bien placé | couvre toute la porte de la cave | la ligne droite |
| Ombre du tabouret, au départ | n'atteint pas la porte | il faut le pousser |

**Réglages que la carte impose**
- La chaîne « film » passe de 0,6 à 9 : plus sombre, on tiendrait debout sur le pouf et on sauterait le deuxième passage.
- Le frigo passe de 12 à 16, sa lampe à 34 cm du sol, sous le haut du tabouret.
- On ne s'étire que dans une ombre dont la lumière brûle (0,1 ou plus).

## Le parcours

1. **Prologue, chambre** : inchangés.
2. **Hall, premier passage** : la porte d'entrée et ses obstacles. Le câble du perron passe sous la porte de la cave, verrouillée de l'autre côté. Quand on a vu les deux portes, l'eau descend l'escalier et passe dessous.
3. **Salle de bain** : on remonte la fuite jusqu'à elle. La douche, la buée, puis la bonde.
4. **Tuyau puis robinet**, d'un seul tenant : on jaillit dans la cuisine.
5. **Cuisine** : le frigo, « s'étirer », la porte de la cave.
6. **Cave, premier passage** : le fusible va sur le salon, le perron et le frigo s'éteignent. On ouvre le verrou vers le hall.
7. **Hall** : un plan montre le perron éteint. Le jour est fin, et aucune ombre n'y va.
8. **Salon, premier passage** : la télé, les chaînes, le fil de lumière sous la porte.
9. **Cave, deuxième passage** : la tirette, puis le fusible sur la cave.
10. **Salon, deuxième passage** : dans le noir total, on ouvre la porte.
11. **Cave, troisième passage** : le fusible de nouveau sur le salon.
12. **Hall** : l'ombre du portemanteau atteint la porte d'entrée. On s'étire dessous.
13. **Jardin** : l'examen, puis la fin.

## Questions ouvertes

**Le hub et la porte**
1. *(réglé)* Trois obstacles : le perron, le jour trop fin, l'ombre qui manque.
2. *(réglé)* La cave a une porte dans la cuisine et une autre sous l'escalier du hall.
3. *(réglé)* Un plan court à chaque retour montre l'obstacle levé.

**Le fusible**
4. *(réglé)* Trois circuits : entrée, salon, cave. Trois passages au tableau.
5. Comment le joueur voit-il, depuis la cave, ce qu'une position a changé ailleurs ? (voyants et pictogrammes, soupirail, plans de cinématique, sons)

**Les pièces**
6. *(réglé)* La cuisine : le frigo seul, la ligne droite jusqu'à la porte de la cave.
7. *(réglé)* Le salon : les chaînes et la porte à ouvrir. Le ventilateur part.
8. *(réglé)* Les tuyaux relient la salle de bain à la cuisine, en une séquence vue. L'idée vient de la fuite d'eau.
9. Faut-il de nouvelles pièces (bureau, cellier, grenier, chambre des parents) si une idée de lumière le mérite ?

**Le pouvoir**
10. *(réglé)* « S'étirer » : maintenir et diriger. Reste : les autres pouvoirs du jeu viennent-ils encore de morceaux à absorber ?

## Méthode proposée

1. **La carte** : le plan de la maison, les portes, les tuyaux, les circuits ; la liste des serrures de la porte. On valide ensemble.
2. **Une fiche par pièce**, sur la recette de la chambre : sortie, chemin d'ombres, noir total, objet en hauteur, action sur la lumière, circuit demandé, accès rapporté.
3. **Un prototype gris** de l'enchaînement (sans embellissement), joué de bout en bout, avant de reconstruire les décors.
4. **Puis pièce par pièce**, comme d'habitude, une seule à la fois.
