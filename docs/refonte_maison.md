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

**C'est nous qui causons la fuite (décidé le 23/12).** Au début, l'eau de la maison est coupée : la douche ne goutte pas, une vanne rouge est fermée à droite de la porte d'entrée. Quand on s'approche de cette porte, un plan montre l'enfant endormi, porté par la tempête, qui passe derrière la vitre et voile le perron. Elle veut la poignée : elle saute, trop petite, puis son bras s'étire, trop court. Elle attrape la vanne, s'y pend et tend l'autre bras ; à un doigt de la poignée, la vanne cède sous son poids et elle retombe en flaque. (Refait le 24/12 : la brûlure et la poignée secouée faisaient trop de causes à la fois.) Le tuyau tremble jusqu'à l'étage, le vieux raccord de la douche lâche, l'eau passe sous la porte et descend l'escalier. (`scripts/prototypes/essai_porte.gd`, `bras_porte.gd`.) Le coup de tonnerre d'avant est retiré : c'était un hasard, pas une cause.

**La suite, dans la salle de bain (décidé après le même essai).** Tout vient de la douche. Son rideau n'est tiré qu'à moitié : on la voit goutter et fumer, et la fuite part de son tuyau, au pied de la baignoire. (Les bouffées qui embuaient le grand miroir sont remplacées par un petit miroir, le 24/12.) Avant, l'eau venait du siphon du lavabo, et rien ne faisait penser à la douche.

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
- **L'escalier** se monte et se descend sans sauter (27/12), comme celui de la cave : on avance, elle passe chaque marche seule. En haut, on passe en flaque sous la porte de la salle de bain.
- **Le perron éteint** : la première fois qu'on revient sans le courant de l'entrée, un plan court montre la vitre noire de la porte, puis son jour, encore trop fin.
- **L'œil de la tempête** par la fenêtre du palier (25/12) : il tourne au-dessus de la forêt, là où finit le jardin.

**La caméra et la boiserie (25/12).** Sur la vidéo, la flaque était petite, le suivi ne se voyait pas, les portes et l'escalier se perdaient dans le noir.
- La caméra avance avec la flaque, surtout en profondeur (`place_suit` de `FixedCamera`) : la flaque est environ 40 % plus grande à l'image en moyenne. La vitre de la porte d'entrée reste dans le cadre depuis tout le sol du hall (calculé sur 81 points).
- Les encadrements, les plinthes, la rive du palier et le bord des marches sont en boiserie claire (`repeindre`, `hall_refonte.py`). Aucune lampe n'a changé.
- Ce qu'on y perd : de la gauche et du fond, l'escalier et l'horloge sortent de l'image.
- Avant et après : `docs/screens/2026-12-25_hall_avant_apres.jpg`.

## « S'étirer » et la cuisine (décidé le 23/12)

**Pourquoi le pouvoir était bancal.** On appuyait une fois et le jeu choisissait tout : il filait au point le plus loin de la lumière, d'un coup, en changeant d'ombre au passage. Le joueur ne décidait ni la direction ni la distance.

**La nouvelle commande : maintenir et diriger.**
- On maintient la touche et l'on avance soi-même le long d'une ombre portée, à son rythme, comme un élastique : une partie de la flaque reste au départ.
- On relâche là où toute la flaque tient sans brûler : elle y reste (24/12). Ailleurs (trait trop mince, sous une porte, contre un mur, un objet sous la main), on revient au départ, sans perte.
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
- on ouvre le frigo sans brûler : l'ombre tire la porte, qui la cache tout du long ;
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
- Une bouteille et une cagette sont dans le faisceau ; leurs ombres vont ailleurs que vers la porte.
- Une seule lumière, le frigo. La fenêtre montre la nuit et le perron, sans rien éclairer.
- L'image s'adapte quand le frigo s'ouvre, comme un œil. La mesure de lumière n'en dépend pas.
- Frigo grand ouvert, l'œil se ferme davantage et le halo disparaît presque (24/12) : le blanc du frigo attirait plus que l'ombre du balai. La lueur de nuit monte d'autant, les coins sombres restent lisibles.
- Le frigo est peint en vieux vert pâle (25/12), pour attirer moins l'œil que ce qu'il éclaire.
- **L'ouverture du frigo, un effort** (25/12, `porte_lourde.gd`, 6 s). L'ombre fait 30 cm, la porte 1,60 m. Elle tire une fois, rien ne bouge ; elle s'arc-boute, tremble, patine, les bras étirés jusqu'à la poignée ; la porte cède en trois à-coups, puis lâche et l'envoie en arrière. Elle s'éponge le front. La sueur et les traits sont dessinés comme les bulles (`effort.gd`). Avant, la porte tournait seule et la poussait. L'angle final, la lumière et l'énigme n'ont pas changé. Capture : `docs/screens/2026-12-25_cuisine_frigo_effort.jpg`.

**Après le premier essai du parcours (23/12).** Le joueur est resté bloqué : il ne comprenait pas quoi faire et n'a pas vu qu'il avait le pouvoir.
- **Saisir et pousser se voient** : l'ombre se tourne vers l'objet, y pose les mains, se penche pour pousser ou pour tirer.
- **Le but est montré.** Quand l'ombre du tabouret atteint la porte de la cave, un court plan le fait voir.

**Le parcours refait (23/12, à essayer).** Le pouvoir se gagne et s'apprend avant de servir. Ce qui suit remplace les paragraphes plus haut sur le tabouret.
1. **Le morceau.** À l'arrivée, un court plan le montre sur le buffet. Dans le noir, on se redresse, on pousse le petit banc contre le buffet, on monte et on saute. Sans lui, la poignée du frigo est trop haute.
2. **La bulle.** Un dessin : le bras trop court pour la poignée du frigo, le morceau qui revient, le bras qui l'atteint. Puis la touche C se range à l'écran.
3. **Le problème, la pensée, l'essai** (24/12). On ouvre le frigo, et une seule fois :
   - la vraie flaque essaie deux fois de suivre l'ombre d'un balai : le trait est trop mince, elle déborde et se brûle ;
   - elle réfléchit, en un dessin : elle déborde de l'ombre du balai et se brûle ; elle s'étire, toute fine, et passe sous la porte ;
   - elle s'étire un peu dans l'ombre du balai, revient, et l'on reprend la main derrière la brosse.

   Captures : `docs/screens/2026-12-24_cuisine_{bute,pensee,essaie,etirement}.png`.
   **L'étirement d'apprentissage** reste à faire par le joueur. L'ombre du balai, déjà en place, mène sous la porte du placard de gauche. Rien à déplacer, il faut juste s'étirer.

   **La règle du pouvoir** (24/12) : la flaque est large, étirée elle est fine. Là où l'on doit s'étirer, l'ombre est trop mince pour la flaque : 2 à 4 cm. Avant, on pouvait passer à pied, et le pouvoir ne servait à rien. Le jardin la suit aussi (24/12) ; le salon reste à revoir.

   **Le pouvoir se voit.**
   - Avant : l'ombre où l'on peut s'étirer s'éclaire, et un petit filet d'encre sort de la flaque.
   - Pendant : le corps reste sur place et se vide, un fil s'étire, une petite main tire au bout. La caméra s'approche.
   - Après : si on lâche, tout revient d'un coup, comme un élastique. Si on arrive au bout, le corps rejoint la main.
   - Sous une porte, la main finit de passer seule tant que C est tenu.

   **Une seule touche** (après le deuxième essai complet : trop dur au clavier). La main prend la branche d'ombre la plus proche de la touche. Si elle bute, elle suit l'ombre jusqu'à son bout. Seule la touche opposée la fait reculer.

   **Saisir par l'ombre** (à essayer). La main posée dans l'ombre d'un objet qui se pousse, ou contre lui, l'entoure de bleu et montre A. Une fois saisi, il copie nos gestes, et la main reste dans son ombre. A le repose, C lâché ramène tout. Le fil doit rester à l'abri.
   - Capture : `docs/screens/2026-12-24_cuisine_prise.png`.
4. **Le vrai passage** (24/12, le seau remplace le tonneau, à essayer). Le seau de zinc est rangé dans ce placard. On ouvre du dedans, et l'ombre le pousse dehors, à côté du trait du balai. De l'abri, on s'étire, on le saisit, on le tire droit vers la lumière (depuis le 25/12, il ne glisse que sur cette ligne, 28 cm : on ne peut plus le perdre) : son ombre atteint la porte de la cave, et l'on s'y étire. Sans le placard, pas de seau : on apprend à s'étirer avant d'apprendre à saisir. Capture : `docs/screens/2026-12-24_cuisine_seau.png`.

Le banc a des pieds fins et ne fait pas d'ombre : il ne remplace pas le seau. La porte du placard se rabat contre le meuble voisin, sinon elle couperait l'ombre. (`scripts/ombre/pensee_dessin.gd`, `morceau_pose.gd`.)

*Reste à faire :* fermer l'arche entre le salon et la cuisine, sinon on évite les tuyaux.

## Le salon et les trois passages à la cave (décidé le 23/12)

**Le principe.** Ouvrir la porte du salon demande la forme humaine, donc le noir total. En flaque, on entre et on sort par-dessous sans problème, dans l'ombre du pouf. Mais la poignée est haute : il faut monter sur le pouf, et là-haut on n'est plus caché. Trois circuits, et chacun a son prix :

| Fusible sur | Ce qui s'allume | Sur le pouf, devant la porte du salon | Ailleurs |
|---|---|---|---|
| **Entrée** (au départ) | le perron, la lampe de la terrasse, le frigo | la lampe de la terrasse y arrive par la baie : on retombe en flaque | la porte d'entrée brûle |
| **Salon** | la télé | la télé y arrive, même sur la chaîne la plus sombre : on retombe en flaque | le perron est éteint |
| **Cave** | la lampe de la cave | **noir total** : on se redresse | l'ombre d'un poteau de l'escalier monte jusqu'au verrou de la porte du hall (depuis le 24/12) |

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

Le ventilateur quitte le parcours. La tirette de l'ampoule, d'abord gardée, est partie le 24/12 avec l'ampoule. Au salon, une mort ramène sous le canapé, dans le noir.

**Le salon refait (23/12, validé).** `scenes/prototypes/salon_refonte.tscn`, ou les touches 2, 3, 6 et 7 en jeu : le salon et le hall avec leur décor (`tools/blender/salon_refonte.py`, `hall_refonte.py`) (depuis, la cave aussi). Les trois passages sont joués en entier par `tests/test_salon_refonte.gd`, essais de triche compris. L'ancien salon reste dans la démo tant que la maison n'est pas toute refaite.

**Ce que le salon a changé**
- Le pouf fait 38 cm, pas 50 : l'ombre debout saute 43 cm.
- La poignée reste hors d'atteinte, même du pouf : on tire une écharpe qui y pend.
- Le pouf laissé devant la porte ferait lui aussi une ombre vers l'entrée. Ce qui oblige à le pousser, c'est la porte, qui bute dessus.
- La télé est plus forte sur les chaînes sombres (film 9, météo 6, dessin 5,6). Sous 0,1 sur le pouf, on ne pouvait pas s'y redresser mais on y restait debout, et l'on sautait le passage dans le noir.
- La lanterne de la terrasse se voit par la baie, et s'éteint avec le circuit de l'entrée.
- Au salon, l'image s'adapte à la télé, comme un œil : sinon la neige brûle tout l'écran. La mesure de lumière n'en dépend pas.

**L'énigme refaite (23/12, remplacée le 24/12, voir plus bas).** Trois passages au tableau, avec la cause et l'effet dans des pièces différentes : le joueur n'a pas compris. Un seul suffit maintenant, et tout se joue dans le salon. Ce qui suit remplace « les trois passages ».
1. Fusible sur le salon : la télé marche, le perron s'éteint. Dans le hall, un dessin montre le problème : la porte d'entrée, et son jour trop fin.
2. La télécommande éteint la télé (après le film, la météo et le dessin animé). Dans le noir, on se redresse, on monte sur le pouf, on tire l'écharpe, puis on pousse le pouf : la porte s'ouvre.
3. On rallume : la télé revient sur la neige, et un plan suit aussitôt l'ombre qui traverse le hall.

Si l'on reste 50 secondes sans y penser, un dessin montre la télé qui passe de l'image au noir, et l'ombre debout sur le pouf. Mettre le fusible sur la cave fait toujours le noir au salon : l'ancienne solution marche encore.

## Les dessins de la flaque (24/12, à essayer)
Après le deuxième essai complet : les dessins au crayon étaient moches, et il en manquait pour montrer la situation avant le pouvoir. Ce sont maintenant des feuilles à l'encre : la vraie pièce, où seule l'ombre bouge.

| Pièce | Le problème, quand on bute | L'idée, plus tard |
|---|---|---|
| Cuisine, frigo | le bras trop court pour la poignée | le morceau revient, le bras l'atteint (en retrouvant le morceau) |
| Cuisine, balai | elle déborde et se brûle | elle s'étire (les deux à la suite) |
| Cuisine, seau | la porte de la cave, au bout d'un sol en pleine lumière | la main tire le seau, son ombre mène à la porte |
| Salle de bain | la lune renvoyée par le miroir barre le lavabo | aucune, on laisse chercher |
| Salon, porte | sur le pouf, on fond, sous la lanterne comme sous la télé | tout s'éteint, on se redresse, on tire l'écharpe (au bout de 50 s) |
| Salon, antenne | la main s'arrête trop bas sur la bibliothèque | le fauteuil avance, son ombre grandit |
| Hall | dans le noir, la porte d'entrée et son jour trop fin | la télé éclaire, l'ombre du portemanteau mène à la porte |

- **Le problème** se dessine une seule fois, dès qu'on bute, et ne donne jamais la solution. Buter, c'est : tirer le frigo sans le morceau ; brûler vers la porte de la cave, ou rester 25 s sans savoir où aller ; ne pas pouvoir se redresser près du pouf ; ramener la main de la bibliothèque sans l'antenne ; arriver devant la porte d'entrée éteinte.
- **L'idée** ne vient que 75 s plus tard, si l'on est encore bloqué au même endroit (seau, antenne, hall).
- Jamais pendant qu'on brûle ou qu'on est étiré : la bulle attend qu'on soit à l'abri.
- Avant et après la feuille, la flaque réfléchit, façon dessin animé (24/12) : un petit buste d'encre sort d'elle, la main sous le menton, et la feuille sort du gribouillis qui tourne au-dessus. Un problème : elle s'est d'abord cognée, et elle soupire à la fin. Une idée : le gribouillis éclate en étoile, elle saute. (`scripts/ombre/reflexion.gd`, environ 3 s de plus par idée, 4 s par problème.)
- Fabrication : `tools/blender/pensees.py` rend la pièce, `tools/textures/pensees.py` l'encre dans `assets/pensees/`. Déplacer un meuble : relancer les deux. En jeu : `scripts/ombre/pensee_dessin.gd` (le dessin) et `pensee_a_venir.gd` (le moment).
- Capture : `docs/screens/2026-12-24_pensees_douze_dessins.png`.

## Ce qu'elle ressent (25/12, à essayer)

L'ombre est un petit enfant curieux, maladroit, un peu peureux, à qui son corps manque. Elle le montre dans toutes les pièces, sous ses deux formes, par la forme de ses yeux et la tenue de son corps. Aucun texte, aucun son ajouté.

| Humeur | Quand | Ce qu'on voit |
|---|---|---|
| Curieuse | un objet utile est à portée | un œil plus grand, penchée ; elle regarde l'objet, puis nous |
| Peur | la lumière la brûle, vient de la brûler, ou commence à un pas | yeux ronds, tassée, elle tremble et regarde la lumière |
| Contente | une énigme avance (verrou, lampe, placard, douche, morceau retrouvé, nouvel abri au jardin) | yeux qui rient, petits bonds |
| Triste | elle revient après une mort ; un étirement refusé | yeux tombants, tête basse, elle se relève lentement |
| Fière | après un effort : le frigo, l'antenne, un étirement réussi | yeux mi-clos, mains sur les hanches ou tête haute |
| Calme | le reste du temps | elle respire et regarde autour d'elle, souvent vers nous |

- **La flaque lève la tête** quand elle s'arrête un tiers de seconde. Au premier pas, elle se remet à plat. Sous un meuble ou une porte, elle ne se lève pas.
- **Ce n'est qu'une image** : la lumière reçue, les collisions, la vitesse et les énigmes ne changent pas.
- **De loin, la tête grossit** (jusqu'à 1,6 fois) pour qu'on lise ses yeux depuis la caméra du jeu.
- **Au bord d'une lumière qui ne bouge pas, elle s'y fait** en quatre secondes : sinon elle aurait peur partout.

Le code : `scripts/ombre/humeur.gd` (l'humeur), `scripts/ombre/tete_flaque.gd` (quand la tête se lève), `shaders/oeil.gdshader` (les yeux). Une pièce demande une humeur par `ombre.ressentir(&"contente")`. Test : `tests/test_humeur.gd`.

### Dans les huit grandes cinématiques (25/12, à essayer)

Chaque scène garde ce qu'elle montrait. On y ajoute un moment où l'on voit ce que ça lui fait.

| Scène | Ce qu'elle fait | En plus |
|---|---|---|
| Chambre, la lampe tombe | elle s'était caché les yeux ; elle regarde entre ses doigts, puis saute de joie | 2,5 s |
| Hall, la porte d'entrée | elle sort de sa flaque, les yeux levés vers lui ; puis, toute petite sous la vitre, elle tend la main ; le vent le défait, la main retombe (refait le 26/12) | 4 s |
| Hall, l'eau descend | elle sursaute, puis suit l'eau de la tête jusqu'à la porte de la cave | 1 s |
| Salle de bain, la buée | en équilibre sur le rebord de la baignoire, elle dessine un sourire dans la buée du petit miroir ; il y reste | 3,5 s |
| Cuisine, le morceau | elle le regarde, le reconnaît, le serre contre elle les yeux fermés ; il se calme, puis elle le boit | 2,4 s |
| Cave, la lampe s'allume | éblouie, elle se tasse, rouvre un œil, puis regarde la lampe | 2 s |
| Salon, l'antenne tombe | le bruit la fait sursauter, puis elle fait la fière ; ensuite seulement, l'ombre du portemanteau | 2,2 s |
| Jardin, la fin | elle tend les deux bras vers son corps ; il se défait, trop tard, ses bras retombent | 1,9 s |

- **Les énigmes ne changent pas**, et aucun de ces moments ne donne une solution : le plan du portemanteau montre toujours la même chose.
- **Le morceau** : la même étreinte sert à tous les morceaux du jeu, debout ou en flaque.
- **La porte d'entrée** : le temps du plan, elle glisse d'elle-même en flaque jusqu'à sa place, hors de la lumière du perron. Elle passe au ras de la porte, où le perron n'éclaire pas le sol. Avant le 26/12, elle y était posée d'un coup : ça sautait aux yeux quand on arrivait par la droite.
- **La porte d'entrée, l'image (26/12)** : l'enfant lui-même (`enfant.gd`, le même que dans la chambre) passe derrière le verre martelé (`verre_martele.gdshader`), couché dans le vent, qui l'emporte grain par grain. Une simple silhouette à oreilles se confondait avec le reflet de l'ombre : ce qui compte, c'est la couleur de son pyjama et son visage ; la lumière du perron se voit dans l'air (`rayon_vitre.gdshader`), le temps de la scène, sans rien éclairer de plus ; à la vanne, c'est elle tout entière qui s'y pend (`bras_porte.gd`), plus une goutte au bout d'un bras. Capture : `docs/screens/2026-12-26_hall_porte_entree_avant_apres.jpg`.

Le code : `Cinematique.sur_elle` (le gros plan, qui tourne autour d'elle si un meuble la cache), `scripts/ombre/bras_encre.gd` (ses bras tendus), les mimiques de `humeur.gd` (sursaut, éblouie, un œil, élan, tendre), `shaders/sourire_buee.gdshader` (le sourire).

### Ses petites manies (25/12, à essayer)

Quand on ne touche à rien et que rien ne la préoccupe, elle s'occupe toute seule.

| Forme | Quand | Ce qu'elle fait |
|---|---|---|
| Debout | après 7 s | elle attrape la pointe pliée de son oreille, la fait tourner entre ses doigts, la lâche : l'oreille rebondit, elle rit |
| Debout | 6 s plus tard | elle s'assoit par terre, les jambes devant elle, et remue les pieds ; elle y reste, et rejoue parfois avec son oreille |
| En flaque | après 7 s, puis toutes les 6 s | elle fait des ronds du bout du doigt à la surface de sa flaque, puis nous regarde |

- **La moindre touche l'arrête tout de suite** : elle ne ralentit jamais le joueur.
- **C'est la dernière des humeurs** : la peur, un objet utile à portée, une énigme, un dessin ou une cinématique passent avant. Près d'un objet utile, elle continue donc de le regarder.
- **Ce n'est qu'une image** : même lumière reçue, mêmes collisions, même vitesse.
- **Elle ne s'assoit pas dans un mur** : elle se tourne là où ses jambes ont la place ; sinon elle reste debout.
- **La caméra s'approche (26/12, à essayer).** De loin, elle est trop petite pour qu'on lise ces gestes. Après 15 s sans rien toucher, la caméra de la pièce avance lentement vers elle (4 s). Une touche, un vrai mouvement de souris, la peur, une énigme ou une cinématique : la pièce entière revient en une demi-seconde.
	- Ce n'est qu'une image : pour le jeu, la caméra ne bouge pas. « Droite » reste à droite, les pièces et les cinématiques ne voient que le plan normal.
	- Si un meuble la cache, la caméra ne vient pas : elle le traverserait.
	- De près, le halo et le rond noir à ses pieds s'effacent.

Le code : `scripts/ombre/manies.gd`, `scripts/camera/approche.gd` (la caméra), les ronds dans `shaders/ink_blob.gdshader`. Test : `tests/test_manies.gd`. Planches : `docs/screens/2026-12-25_ombre_manies.jpg`, `docs/screens/2026-12-26_ombre_manies_camera.jpg`.

### Son corps et sa démarche (26/12, essayé)

La forme debout paraissait en dessous du reste. Choix fait parmi trois créatures dessinées : « la capuche à oreilles », avec une écharpe en lambeaux couleur d'encre : une écharpe rouge lui ferait perdre son côté ombre.

- **Le corps.** Une petite créature encapuchonnée : deux pointes d'oreilles, dont une pliée, de grands yeux ronds, des pattes à la place des pieds, trois doigts courts. Un peu animale, sans museau ni queue.
- **L'écharpe.** Deux bandes d'encre déchirées, nouées au cou. Elles flottent au vent quand elle ne bouge pas, et volent derrière elle quand elle court. Elles restent assez sombres pour qu'elle soit toujours une ombre.
- **La marche et la course.** La patte posée ne glisse plus sur le sol. Le pas s'allonge avec la vitesse, au lieu de s'accélérer. Elle se penche en courant, les bras en arrière ; elle dérape à l'arrêt.
- **Le saut.** Elle s'étire en montant, bat des bras en retombant et s'écrase un peu en touchant le sol.
- **Les oreilles** suivent le mouvement et disent l'humeur : couchées quand elle a peur, dressées quand elle est curieuse, tombantes quand elle est triste. De temps en temps, l'une tressaille.
- **Ce n'est qu'une image.** Même taille, même vitesse, mêmes sauts, même lumière reçue, mêmes énigmes.
- **Au frigo**, ses bras sont plus courts : elle tient la poignée 3 cm plus bas et s'en approche davantage. Pour s'éponger le front, son bras s'étire.
- **Dans le prologue**, c'est le même corps : la tempête tire l'écharpe, et l'éclair la fait rougeoyer avec elle.

Le code : `blender/build_shadow_creature.py` (le modèle), `scripts/player/spirit_animator.gd` (les gestes), `scripts/ombre/demarche.gd` (les pas), `scripts/ombre/echarpe_ombre.gd` et `shaders/echarpe.gdshader` (l'écharpe). Test : `tests/test_corps.gd`. Planches : `docs/screens/2026-12-26_ombre_creature_essai.jpg` (les trois pistes), `docs/screens/2026-12-26_ombre_creature.jpg`.

L'ancien modèle (`shadow_spirit.glb`) est gardé, mais ne sert plus.

### Elle sort de sa flaque (26/12, à essayer)

Avant, son corps grandissait d'un coup au milieu de la flaque, et la tête qui en sortait à l'arrêt était un autre modèle, une boule sans oreilles. C'est maintenant la même créature tout le temps, posée sous l'encre, et elle en sort.

- **Elle se lève** (0,85 s ; 0,65 s si sa tête était déjà dehors) : les oreilles, la capuche, les yeux qui s'ouvrent ; ses deux mains se posent au bord, elle se hisse, sort un genou, se dresse et s'ébroue. Elle se tourne vers nous le temps de sortir.
- **Elle replonge** (0,36 s) : elle se laisse glisser, les bras en l'air ; l'écharpe disparaît en dernier.
- **En flaque, à l'arrêt**, c'est sa vraie tête qui dépasse, avec ses deux oreilles, son écharpe posée sur l'encre et les mains au bord. Se lever continue le mouvement.
- **Ses vrais bras** font les ronds dans la flaque et serrent le morceau : le bras ajouté ne sert plus que pour ce qui est loin (la porte d'entrée, la fin). Il part de son avant-bras, à côté de sa tête, et sa main s'y fond. Planche : `docs/screens/2026-12-26_ombre_bras_porte_fin.jpg`.
- **Le buste qui réfléchit** dans les dessins a les deux oreilles, lui aussi.
- **Elle ne fait jamais attendre.** La taille, la vitesse, la lumière reçue et le moment où l'on peut agir sont ceux d'avant : seul le dessin a changé. Si l'on bouge ou si l'on agit, le mouvement va deux fois plus vite. Si l'on change d'avis en route, elle repart d'où elle en est.
- **Le noir qui s'étalait au sol pendant la transformation est parti** : il cachait la flaque et ses mains. Les filaments restent, et le noir revient quand elle boit un morceau.

Le code : `scripts/ombre/plongee.gd` (la profondeur et les gestes), `shaders/surface_encre.gdshaderinc` (la surface de l'encre), `scripts/ombre/tete_flaque.gd` (quand la tête se lève), `scripts/player/spirit_animator.gd` (les mains). Test : `tests/test_plongee.gd`. Planche : `docs/screens/2026-12-26_ombre_sortie_flaque.jpg`.

## L'enfant, la séparation et la fenêtre de la chambre (26/12, à essayer)

**L'enfant.** Il dort dans un pyjama de renard, capuche sur la tête, une oreille pliée, une écharpe rouge au cou. Il a la taille et la silhouette de son ombre : on comprend d'un coup d'œil qu'elle est à lui. La capuche et l'écharpe couvrent le cou, qui se tordait.

**La séparation : la tempête, puis la coupure.**
1. Il dort, bordé. Un éclair ouvre la fenêtre d'un coup : la tempête entre dans la pièce. Livres, jouets, cadres et oreiller décollent et tournent, les rideaux se gonflent, et lui s'élève, toujours endormi. Ses pieds restent reliés à son ombre par deux fils d'encre.
2. Au mur, l'ombre ouvre les yeux.
3. Il est emporté. Elle, collée au mur, s'étire comme un élastique, s'en arrache, saute et lui prend la main. Ses bras s'allongent, ses pieds glissent sur le lit, le lien se tend.
4. Tout s'arrête une seconde : plus un bruit, les objets restent en l'air. Elle le regarde.
5. L'éclair tranche le lien, et ses deux bras avec, en noir et blanc. C'est ce qui les sépare. L'encre s'étire entre les deux bouts, comme du slime, et lâche.
6. Le temps repart : elle bascule en arrière, sans mains. Il part en poussière, la main en dernier, et celles de l'ombre, tranchées, la tiennent encore. Quand il n'y a plus rien à tenir, elles se mettent en boule : quatre gouttes avec des yeux, les morceaux d'elle qu'on retrouve ensuite. Sa poussière garde un instant sa forme : il passe la fenêtre ouverte et rapetisse jusqu'à la lune.
7. La fenêtre claque derrière lui et le vent s'arrête net. L'ombre tombe, et chaque chose retombe à sa place : il ne manque que lui. Les quatre morceaux filent se cacher sous la porte ; le dernier se retourne. Les mains de l'ombre repoussent ; elle les regarde, vides.
8. **La lumière la brûle.** Le plomb saute : la lampe grésille, brille trop fort, et plus rien, même sous la porte. Un éclair au loin : son rayon entre par la fenêtre et passe à côté d'elle. Elle tend la main vers la fenêtre, par où il est parti : sa main, dans le rayon, brûle ; elle la retire et la regarde fumer. Un second éclair la prend toute, en pleine figure. Elle rétrécit, court hors de la tache de lumière et ne brûle plus. Elle se fond en flaque sous la chaise. Le courant revient avec le calme : d'abord sous la porte, puis dans la lampe, doucement, et la caméra se tourne vers elle.

- **La fenêtre s'ouvre, puis se referme.** Avant, il partait à travers une vitre fermée. Deux battants remplacent la croisée le temps de la tempête, et la vraie fenêtre revient avant qu'on joue. Refermée, elle dit aussi pourquoi l'ombre ne peut pas le suivre par là.
- **Autant de morceaux que de pouvoirs** : quatre, comme les emplacements à l'écran, avec l'allure de ceux du jeu (`Morceau.allure`). Ils passent par où le joueur sortira.
- **Le plomb** annonce le fusible de la maison, avec le même déclic.
- **Ce qui vole, ce sont des copies** : les vrais objets sont cachés sur place, avec leurs collisions. La pièce rendue au joueur est exactement celle d'avant, même si l'on passe la scène en plein milieu.
- **Rien ne passe devant eux** : le tourbillon s'ouvre autour de ce que la caméra regarde. Dans les plans rapprochés, les objets ne font pas d'ombre, pour qu'on lise la sienne sur le mur.
- **Elle ne brûle que dans la lumière.** Avant, l'éclair tombait sous la fenêtre et elle brûlait à 2,60 m de là, dans le noir : on ne pouvait pas comprendre. Maintenant le rayon l'atteint pour de vrai, avec sa tache au sol, et la braise n'apparaît que sur ce qu'il touche (`_au_jour`). Rien n'est minuté. C'est la règle du jeu, montrée avant qu'on joue.
- **La caméra reste du côté ouvert de la pièce.** Deux plans regardaient dans l'autre sens et montraient le vide à la place du mur que le jeu ne montre jamais. Le test vérifie tous les plans.
- **Un seul éclat à la coupure**, sans clignotement.
- **La couverture** épouse son corps, les deux mains dessous, remonte jusqu'à la capuche et retombe quand il s'envole. Couché, son écharpe est rentrée : son nœud traversait le tissu à l'épaule.
- **Pendant la scène seulement**, le cône de la lampe de chevet est plus large et la chaise ne fait pas d'ombre : sans cela, l'ombre au mur n'aurait pas d'oreilles. Tout est remis avant qu'on joue.
- **Environ 19 s de plus** que l'ancienne scène. On peut toujours la passer.

**La fenêtre.** En jeu, elle devenait un aplat bleu. Elle garde maintenant la nuit du menu : la lune, les nuages, la pluie sur le verre. La lumière au sol n'a pas changé.

Le code : `blender/build_enfant.py` (le modèle), `scripts/levels/enfant.gd` (ses poses), `scripts/levels/prologue_eclair.gd` (la scène), `shaders/dissolution_enfant.gdshader` (la poussière), `shaders/depart_enfant.gdshader` (sa forme qui passe la fenêtre), `shaders/rideau_vent.gdshader` (les rideaux), `shaders/coupure.gdshader` (la coupure), `shaders/brulure.gdshader` (la braise), `shaders/rayon.gdshader` (le rayon dans l'air). Test : `tests/test_prologue.gd`. L'ancien enfant reste, caché, dans `chambre.glb`.

## La salle de bain refaite (23/12)
Même scène (touche 3) : on part maintenant de l'étage, devant la chambre. Décor : `tools/blender/bain_refonte.py` ; jeu : `scripts/prototypes/bain_refonte.gd` ; vérifié par `tests/test_bain_refonte.gd`.

**Le déroulé**
1. On remonte la fuite jusque sous la porte. Un plan montre le problème : le reflet du grand miroir barre l'alcôve, et derrière, la bonde luit.
2. Au bord de la baignoire, un petit miroir de rasage renvoie un rond de lune. Le raccord qui fuit fume juste dessous : le miroir se voile, le rond s'éteint, puis revient, toutes les 7 secondes. Net, le traverser coûte un peu moins de la moitié de l'encre ; voilé, rien. Le grand reflet, lui, ne bouge pas : au joueur de faire le lien. (Refait le 24/12 : avant, une bouffée embuait le grand miroir, ce qui donnait la solution.)
3. Derrière la moitié tirée du rideau, c'est le seul noir total de la pièce. On s'y redresse, puis on marche jusqu'au robinet rouge et on ouvre l'eau chaude.
4. Le miroir s'embue, le reflet s'éteint ; le plan finit sur la bonde du lavabo, où luit la cuisine. On traverse et l'on y coule.

**Les choix**
- Après une mort dans le grand reflet, ou 45 secondes sans avoir ouvert l'eau, une bulle dessine le problème, jamais la solution.
- Une fois l'eau chaude ouverte, après le plan qui finit sur la bonde, la flaque se dessine (24/12) : la maison en coupe, elle coule du lavabo dans le tuyau, traverse le plancher et tombe du robinet dans l'évier de la cuisine. On sait ainsi que la bonde se passe, et où elle mène. Une seule fois, 7 secondes. Capture : `docs/screens/2026-12-24_bain_dessin_bonde.jpg`.
- Un œil-de-bœuf au plafond éclaire le petit miroir : la même lune, le même angle que pour le grand.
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

## Le jardin, repris (24/12, à essayer)
Touche 9. Même décor (`scenes/levels/jardin.tscn`, `scripts/pieces/jardin.gd`), vérifié par `tests/test_jardin.gd`. Le joueur ne savait ni où aller, ni quoi faire.

**Une règle.** Projecteur allumé (12 s), on s'étire dans les grandes ombres ; éteint (5,4 s), on file jusqu'à l'abri suivant. Le jardin est grand : à l'ombre, on y va 1,4 fois plus vite (25/12), comme au hall et au salon. Là où l'on brûle, l'allure est celle de partout.

**Le déroulé**
1. **L'arrivée**, une seule fois : l'allée jusqu'au portillon, sous l'œil de la tempête ; la branche qui bat devant le projecteur ; il s'allume, les ombres s'allongent.
2. Dans le noir, de la porte à la brouette.
3. Au projecteur, on s'étire le long de l'ombre de la balançoire.
4. Dans le noir, jusqu'à la niche.
5. Au projecteur, dans l'ombre de la niche, puis sous le portillon.

**La fin** (25/12)
1. Passé le portillon, un bref noir. La flaque est à la lisière ; devant elle, son corps, debout, en poussière, comme derrière la vitre de la porte.
2. Il se défait et file entre les arbres jusque dans l'œil, qui brille plus fort.
3. L'œil de face, le tonnerre, le noir, comme avant. L'œil ne change pas : on ne dit pas ce qu'il est.

Le sous-bois et un sapin sont écartés face au portillon : on voit le corps, puis l'œil au-dessus.

**Les choix**
- L'éclair ne brûle plus : il reste dans le ciel et n'éclaire pas le sol. Cela remplace la décision du 16/12.
- La touche est celle de la maison (maintenir et diriger). Le jardin avait gardé l'ancienne.
- Un abri en noir total, quand le projecteur s'allume, devient le point de retour. Après une mort, le projecteur vient de s'éteindre.
- L'image s'éclaircit dans le noir, comme un œil ; la mesure de lumière n'en dépend pas.
- **Pour tout le jeu** : bloquée, la tête étirée cherche à 50 cm au plus si l'ombre continue à côté. Au bout, la flaque se pose un peu en retrait du bord.

Captures : `docs/screens/2026-12-24_jardin_{branche,noir,traversee}.png`.

**Le décor refait** (24/12, à essayer), après « le jardin est vraiment moche » :
- *Le vivant* : de vraies feuilles pour l'arbre, la haie et les buissons, de l'herbe en brins, une glycine sur la façade, des sapins et trois arbres morts en lisière. Une trouée laisse voir l'œil de la tempête au-dessus du portillon.
- *Les bords* : une palissade et les arbres du voisin ferment le côté droit, qui donnait sur le vide.
- *La façade* : fenêtres à petits carreaux, volets à lattes, soubassement en pierre, porte à panneaux.
- *La niche* a son toit à l'endroit, des bardeaux, une gamelle et une chaîne. La brouette est posée sur quatre bûches, d'où le jour dessous.
- L'herbe est courte là où l'on passe : la flaque doit s'y voir. Herbe, lierre et forêt ne font pas d'ombre.

**S'étirer devient obligatoire.** Les pieds de la balançoire sont des tubes d'acier de 4,4 cm au lieu de poteaux de 14 cm : leur ombre, large de 3 à 6 cm, est trop mince pour la flaque. À pied, on brûle ; étiré, on passe. La poutre reste en bois et large : c'est là qu'on se pose. La brouette a avancé de 24 cm pour que son ombre touche le pied du portique.

Captures : `docs/screens/2026-12-24_jardin_decor_{noir,projecteur,niche}.png`.

**L'énigme refaite** (24/12, à essayer), après l'audit : « une simple zone de promenade ». La règle ne change pas ; le déroulé ci-dessus est remplacé par celui-ci.
1. Dans le noir, de la porte à l'arrière de la brouette ; debout dans son ombre, on la tire de 55 cm, même en pleine lumière. Son ombre touche alors le pied de la balançoire.
2. Au projecteur, on s'étire le long de la balançoire ; dans le noir, à la niche.
3. La niche est reculée de 2,4 m : son ombre s'arrête 1,5 m avant le portillon. La main étirée attrape un chariot d'enfant et le roule de 90 cm.
4. L'ombre du chariot va jusque sous le portillon, qu'on passe étiré.

- *Le portillon est fermé*, avec un jour de 1,5 cm, comme la porte de la cave : dans le noir il n'y a rien à étirer, donc courir ne suffit pas.
- *Brouette et chariot* ne roulent que sur un axe. Une mort les ramène où ils étaient au dernier abri.
- *Contournement gardé* : courir au pied de la balançoire dans le noir et s'étirer à l'instant où la lumière vient. Il demande de comprendre la règle.
- *Le décor* : vraie brouette sur sa roue, bac à sable et château, ballon, étendoir, parterres. Moins de brume et de pluie, caméra plus serrée.

Capture : `docs/screens/2026-12-24_jardin_enigme_decor.jpg`.

## La cave refaite (23/12, validée)
Même scène (touche 6) : on y arrive de la cuisine, sur le palier. Décor : `tools/blender/cave_refonte.py`. Vérifié par `tests/test_cave_refonte.gd`.

**Le déroulé**
1. **L'arrivée** (24/12, refaite le 26/12), une seule fois. Au ras du parquet : la lumière du frigo resté ouvert fait un trait sous la porte de la cuisine ; la flaque le coupe, coule dessous vers nous et lève la tête. Puis, derrière elle, la porte du hall et son verrou, là-haut. Le trait reste en jeu, vu du palier seulement (de la cave, la porte n'est pas dessinée : il flotterait) ; c'est un objet lumineux qui n'éclaire rien (`jour_sous_porte.gdshader`) ; son reflet au sol disparaît avec la scène, sinon il dirait « ça brûle ». En jeu, on voit les deux portes face à face, de sous l'escalier du hall. Captures : `docs/screens/2026-12-24_cave_palier.png`, `2026-12-26_cave_arrivee_avant_apres.jpg`.
   **Le palier**, toujours noir. Deux choses à voir : le verrou de la porte du hall, trop haut même debout, et l'eau qui descend.
2. **La cave.** La lampe de l'allée entre par le soupirail et barre le sol ; l'ombre du ballon d'eau chaude mène au tableau.
3. **Le tableau**, en haut d'un marchepied, debout. Un appui déplace le fusible : entrée, puis cave, puis salon.
4. **La remontée**, lampe de la cave allumée, puis le verrou, tiré par la main étirée : la porte s'ouvre et reste ouverte.

**Les choix**
- **Chaque position ouvre quelque chose (24/12, à essayer).** Le joueur trouvait que la troisième position ne servait à rien.

  | Fusible sur | Ce qui s'allume | Ce que ça ouvre |
  |---|---|---|
  | Entrée (au départ) | la lampe de l'allée | l'ombre du ballon mène au tableau |
  | Cave | une lampe de chantier, posée au sol | l'ombre d'un poteau de la rampe monte jusqu'au verrou, et la main avec elle |
  | Salon | la télé | les chaînes, puis la sortie |

- L'ancienne ampoule, au plafond, ne pouvait pas atteindre le verrou : sa lumière s'arrêtait 1,10 m sous le palier. La lampe au sol l'éclaire par en dessous et laisse l'escalier noir. La cordelette n'a plus de raison d'être.
- Le verrou est à 88 cm. Contre la porte, un filet d'encre et la touche disent qu'on peut s'étirer, seulement là où tombe l'ombre du poteau. Fusible ailleurs : rien.
- Le premier appui allume la lampe, joueur à l'abri dans son coin. La caméra montre la lampe, puis suit l'ombre du poteau jusqu'au verrou.
- Le retour se fait dans les ombres : devant le ballon, un court passage éclairé (15 % d'encre), puis l'éventail d'une grande caisse, puis la pile de caisses jusqu'à l'escalier.
- L'aller-retour est obligé : la cave pour ouvrir, puis redescendre mettre le salon. Raccourci accepté : fusible sur la cave, le salon est noir, on peut y ouvrir la porte tout de suite.
- Captures : `docs/screens/2026-12-24_cave_lampe.png` et `2026-12-24_cave_verrou.png`.
- Sur le palier, la lampe n'arrive jamais au sol : une mort y ramène, quel que soit le fusible.
- Le circuit de l'entrée tient tout ce qui éclaire dehors (perron, allée, terrasse), et le frigo.
- Les marches ont des contremarches : sans elles, la flaque glissait sous l'escalier.
- Dehors, une haie arrête la lune : elle entrait par le soupirail et laissait une tache qui brûle, même courant coupé.

**Deux allers-retours et quatre chaînes (décidé et construit le 24/12, à essayer).** Le joueur veut des allers-retours obligés, avec deux pièces éteintes précisément, et que les chaînes corsent l'énigme. Ce qui suit remplace « l'énigme refaite ».
1. De la cuisine, on va droit au salon, sans toucher au fusible. La télé est éteinte, mais la lanterne de la terrasse éclaire le pouf : on n'y tient pas debout.
2. Premier aller au tableau. Un plan montre le perron et la lanterne s'éteindre ensemble. Sur le salon, la télé éclaire le pouf à son tour. Il faut éteindre les deux : fusible sur la cave.
3. Au salon, dans le noir : le pouf, l'écharpe, la porte.
4. Deuxième aller : fusible sur le salon, pour retrouver de la lumière.
5. On cherche la chaîne, puis on ressort par l'ombre du pouf et l'on suit celle du portemanteau.

La télécommande n'éteint plus la télé. Dans l'ordre :

| Chaîne | Lumière | Rôle |
|---|---|---|
| Film (au départ) | des scènes de nuit, puis de jour | on traverse la nuit ; son ombre se coupe |
| Dessin animé | faible, fixe | replacer le pouf presque sans danger |
| Météo | faible, fixe | l'ombre se voit jusqu'à l'entrée, mais trop pâle pour s'y étirer |
| Neige | forte, fixe | la bonne |

Sur la neige, traverser le salon à découvert tue ; par l'ombre du pouf poussé, on garde les trois quarts de l'encre. Une règle de « s'étirer » s'ajoute pour toutes les pièces : si la lumière baisse sous ce qui brûle, l'ombre pâlit et la tête revient à l'ancre. Les scènes du film sont trop faibles (7, contre 18 pour la neige) pour porter une ombre jusqu'à l'entrée.

La météo devait envoyer l'ombre à côté de la porte. Le calcul de la carte dit non : où que soit la lumière sur l'écran, l'ombre couvre tout le seuil.

**L'antenne et la main qui grimpe (24/12, construit, à essayer).** Remplace le tableau des chaînes ci-dessus : deux chaînes seulement servaient, et tout se jouait au sol. Les deux allers-retours au tableau restent.

La neige n'est plus une chaîne. Une antenne est posée au bord de la bibliothèque, son câble descend jusqu'à la télé. Si elle tombe, la télé n'a plus que de la neige.

| Chaîne | D'où vient la lumière | Hauteur de l'ombre du fauteuil sur la bibliothèque | Rôle |
|---|---|---|---|
| Film (au départ) | le milieu de l'écran : 8 s de noir complet, puis une scène de 4 s | 0,94 m pendant une scène | dans le noir, on se redresse, on monte sur le pouf, on tire l'écharpe |
| Dessin animé | un feu de camp, en bas, qui ne bouge pas | 1 m, puis 1,5 m, fauteuil rapproché | la seule lumière calme : on tire le fauteuil par son ombre |
| Météo | un soleil qui glisse en bas, 8 s l'aller-retour | de 1,3 à 2 m, fauteuil rapproché | au plus haut, la main touche l'antenne |
| Neige (sans antenne) | tout l'écran, forte | | la sortie |

*Une seule sortie (25/12).* En jouant, on sortait sur la météo sans avoir vu l'antenne : le soleil au milieu de sa course, l'ombre du portemanteau tenait tout juste sous la moitié gauche de la porte. La météo porte maintenant à 15 m au lieu de 16 : le salon ne change pas (0,122 sur le pouf), et dans le hall la main va jusqu'au pied de la porte, pâlit et revient. C'est là que la flaque pense à l'antenne (`ombre_pale`) : sa main qui pâlit, puis la bibliothèque et l'antenne entourée. Une seule fois ; pendant ce temps le soleil attend, car elle est à découvert.

1. Du canapé, on gagne l'ombre de la malle, puis celle du fauteuil. Trois piles de livres tombés coupent ces traversées (24/12) : le film a ses noirs, mais les autres chaînes éclairent sans arrêt, et l'on fondait à mi-chemin.
2. De derrière, on saisit le fauteuil par son ombre et on le pousse vers la télé. Il roule droit, 1,20 m au plus. Plus il est près de l'écran, plus son ombre est haute.
3. La main monte dans cette ombre, le long des livres. Si l'ombre baisse, la main redescend avec elle.
4. En haut, A : l'antenne tombe. Un seul plan (25/12) : on passe la porte du salon avec la lumière, jusqu'au seau du portemanteau et au début de son ombre, pas où elle mène. La télé qui passe à la neige se voit déjà depuis le salon.

- *Grimper* : pousser vers le mur monte, tirer redescend. La flaque ne passe pas au bout, la main ne fait que toucher. Au salon seulement (`ombre.etirer_murs`) ; à étendre si ça plaît.
- *Une chaîne, un besoin (24/12).* On ne tient un objet par son ombre que si la lumière est calme : quand elle bouge, l'ombre se dérobe sous la main. Le soleil de la météo glisse ; au film, l'image se retourne à chaque plan et la lune change de côté. En 20 s d'acharnement on y gagne moins de 20 cm, contre 1,20 m d'un trait sur le dessin animé. À la main, dans le noir du film, le fauteuil est trop lourd.
- Une lumière basse éclaire moins le pouf : la météo et le dessin animé sont plus forts qu'avant, sinon on y tenait debout.
- Captures : `docs/screens/2026-12-24_salon_main.png`, `docs/screens/2026-12-24_salon_antenne.png`.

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
- *(remplacé le 24/12)* La chaîne « film » est noire entre deux scènes : c'est là qu'on monte sur le pouf, sans éteindre la télé.
- Une ombre étroite (0,55 m au plus) bordée par un mur se découpe aussi. Sans ça, au pied de la porte d'entrée, dans l'ombre du portemanteau, on ne pouvait pas s'étirer.
- Le frigo passe de 12 à 16, sa lampe à 34 cm du sol, sous le haut du tabouret.
- On ne s'étire que dans une ombre dont la lumière brûle (0,1 ou plus).

## Le parcours

1. **Prologue, chambre** : même jeu ; la séparation, l'enfant et la fenêtre sont refaits le 26/12 (voir plus haut).
2. **Hall, premier passage** : la porte d'entrée et ses obstacles. Le câble du perron passe sous la porte de la cave, verrouillée de l'autre côté. Quand on a vu les deux portes, l'eau descend l'escalier et passe dessous.
3. **Salle de bain** : on remonte la fuite jusqu'à elle. La douche, la buée, puis la bonde.
4. **Tuyau puis robinet**, d'un seul tenant : on jaillit dans la cuisine.
5. **Cuisine** : le frigo, « s'étirer », la porte de la cave.
6. **Cave, premier aller au tableau** : fusible sur la cave. La lampe au sol monte l'ombre d'un poteau jusqu'au verrou : on s'étire, la porte du hall s'ouvre.
7. **Salon** : l'entrée et la télé sont éteintes, tout est noir. On peut déjà y ouvrir la porte, ou l'ouvrir plus tard dans les noirs du film.
8. **Deuxième aller** : fusible sur le salon. On cherche la chaîne, et c'est la neige.
9. **Hall** : l'ombre du portemanteau atteint la porte d'entrée. On s'étire dessous.
10. **Jardin** : l'examen, puis la fin.

## Questions ouvertes

**Le hub et la porte**
1. *(réglé)* Trois obstacles : le perron, le jour trop fin, l'ombre qui manque.
2. *(réglé)* La cave a une porte dans la cuisine et une autre sous l'escalier du hall.
3. *(réglé)* Un plan court à chaque retour montre l'obstacle levé.

**Le fusible**
4. *(réglé)* Trois circuits : entrée, salon, cave. Deux allers-retours obligés : la cave, puis le salon.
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
