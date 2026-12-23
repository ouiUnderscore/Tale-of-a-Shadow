# Refonte du level design de la maison

*Plan du 23/12. Rien n'est codé avant validation. Ce document remplacera, une fois validé, le parcours de `docs/maison_tutoriel.md`.*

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

## La contrainte : ne pas pouvoir sauter d'étape

Avec un seul fusible, l'enlever du circuit du perron l'éteint tout de suite. Si le perron était la seule serrure, la démo se jouerait en un geste. D'où la règle :

- **Le perron éteint ne suffit jamais.** Les autres serrures de la porte demandent ce que les pièces ont ouvert.
- **Chaque pièce a besoin d'un circuit précis** (allumé ou éteint) pour être jouée. On revient donc au tableau entre deux pièces, et l'ordre vient de ce qu'une pièce a ouvert l'accès à la suivante.
- **Le fusible ne casse jamais le jeu** : chaque position est réversible, et le coin du tableau reste toujours dans le noir.

## Une structure proposée (à discuter)

Une hypothèse pour donner de la matière, pas une décision :

1. **Prologue, chambre** : inchangés.
2. **Palier, hall (premier passage)** : la porte et toutes ses serrures. Le câble du perron part vers la porte de la cave, **sous l'escalier, dans le hall**, fermée (ou barrée de lumière). Le hub montre ce qu'on veut : la cave.
3. **La seule voie vers la cave passe par les tuyaux.** D'où l'étage, la salle de bain, la bonde : le joueur sait pourquoi il y va (« la cave, par l'eau »), comme tu le voulais.
4. **Salle de bain** : la buée, amenée par la pièce elle-même (la recette de la chambre). Puis les tuyaux jusqu'à la cave.
5. **Cave, premier passage** : le tableau. Le fusible change la maison ; le perron peut s'éteindre, mais les autres serrures restent. Le joueur voit ce que chaque position allume (voyants, soupirail, plans sur les autres pièces).
6. **Cuisine, salon** : chacune demande un circuit, rapporte un accès (un pouvoir, un objet, une lumière coupée) et le ramène au hub.
7. **Retour au tableau**, puis **la porte**, toutes les serrures levées.
8. **Jardin** : l'examen, puis la fin.

## Questions ouvertes

**Le hub et la porte**
1. Quelles serrures pour la porte, en plus du perron ? Combien ? (une par pièce ?)
2. La porte de la cave dans le hall (sous l'escalier) plutôt que dans la cuisine : d'accord ?
3. Le hall doit-il changer à chaque retour (une lumière en moins, un objet déplacé), pour qu'on voie le progrès ?

**Le fusible**
4. Combien de circuits, et qu'est-ce que chacun allume ? (à fixer sur la carte de la maison)
5. Comment le joueur voit-il, depuis la cave, ce qu'une position a changé ailleurs ? (voyants et pictogrammes, soupirail, plans de cinématique, sons)

**Les pièces**
6. La cuisine : garde-t-on la pièce ? Si oui, quelle ligne droite, et quel moment pour le pouvoir ?
7. Le salon : les chaînes **ou** le ventilateur ? Et pour quel accès ?
8. Les canalisations : accès à la cave, réseau entre pièces, ou pièce fermée ? Vues en cinématique (la séquence tuyau puis robinet), ou jouées par endroits ? Par quel robinet ressort-on ?
9. Faut-il de nouvelles pièces (bureau, cellier, grenier, chambre des parents) si une idée de lumière le mérite ?

**Le pouvoir**
10. « S'étirer », refait avec toi : à prévoir comme une séance à part, une fois la structure posée.

## Méthode proposée

1. **La carte** : le plan de la maison, les portes, les tuyaux, les circuits ; la liste des serrures de la porte. On valide ensemble.
2. **Une fiche par pièce**, sur la recette de la chambre : sortie, chemin d'ombres, noir total, objet en hauteur, action sur la lumière, circuit demandé, accès rapporté.
3. **Un prototype gris** de l'enchaînement (sans embellissement), joué de bout en bout, avant de reconstruire les décors.
4. **Puis pièce par pièce**, comme d'habitude, une seule à la fois.
