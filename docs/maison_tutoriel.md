# La maison : démo et tutoriel

Document de conception, issu du brainstorm du 11 décembre 2026.
Chaque point est marqué **décidé** ou **à valider**.

## En bref

- **Durée :** environ 15 minutes visées ; jusqu'à environ 18 minutes accepté, sans couper de contenu. **Décidé.**
- **Rôle :** la maison sert de démo et de tutoriel. Elle apprend au joueur tout ce qu'il saura faire en arrivant dans la forêt. **Décidé.**
- **Ambition :** chaque pièce apporte une idée neuve dans l'usage de la lumière et dans le déplacement. Les énigmes demandent plusieurs actions. **Décidé.**
- **Presque zéro texte :** ni consigne, ni pensée de l'ombre, ni trace au sol qui montre où aller. Tout passe par le monde, le son, la caméra et l'ombre elle-même. **Décidé.** Dans l'interface : seulement des touches, et depuis le 28/12 le mot de leur action à côté (« A Déplacer », « F Se redresser ») ; grisées si l'action n'est pas possible ; refus = touche grisée et son, pas de bannière, pas d'écran de game over (à la mort, fondu au noir et retour à l'entrée de la pièce). La liste des commandes est dans le menu pause. **Fait (17/12, le mot de l'action le 28/12).**
- **Pas de parents :** la maison est vide. **Décidé.**
- **Mis de côté pour l'instant :** se déplacer sur les murs, la possession. **Décidé.**

## Les pièces

### Des pièces séparées

**Décidé.**

- On ne voit jamais d'une pièce à l'autre. Chaque pièce est fermée, avec tous ses murs.
- Glisser sous une porte, ou passer par un tuyau, lance un court fondu, puis on arrive dans la pièce suivante. Les pièces n'ont pas besoin d'être réellement voisines dans la scène.
- Côté caméra, un mur peut être coupé (vue en coupe). Derrière, on ne voit que du noir.
- Un mur coupé fait toujours son ombre entière, pour que la lumière reste cohérente.

**Ce que ça change :** la maison en L continue (`scenes/levels/maison.tscn`) laisse place à des pièces séparées. Les pièces déjà modélisées (chambre, couloir, cuisine, jardin) restent utilisables, il faut les fermer. Le mur droit de la chambre, aujourd'hui retiré pour la caméra, doit revenir *(revenu ; le mur avant reste « fantôme », il fait de l'ombre sans masquer la caméra, et l'extérieur de la chambre n'est jamais vu : rien à construire, 16/12)*.

## L'objectif du joueur

### L'objectif principal : rejoindre son corps

**Décidé.** Le prologue montre la tempête qui emporte l'enfant endormi ; son ombre lui saisit la main, mais l'éclair tranche le lien entre eux et il part en poussière par la fenêtre, vers la tempête : c'est ce qui donne le but. **L'œil de la tempête reste ambigu** (décidé le 17/12) : monstre, ou phare ? On ne le dit pas ; le tableau du phare, au salon, nourrit le doute. La cinématique, en sortant de la chambre, montre l'œil et la sortie, pas le corps.

**La cinématique** (déroulé proposé) :
1. L'ombre sort sur le palier. Une grande fenêtre donne sur le jardin et la forêt.
2. Un éclair révèle, au-dessus de la forêt, l'œil calme de la tempête. *(La silhouette d'enfant qui s'y reformait est abandonnée le 17/12 : l'œil reste ambigu.)*
3. L'ombre se colle à la vitre et tend un filament d'encre vers le dehors.
4. La caméra recule et cadre, en bas de l'escalier, la porte d'entrée.

**Ensuite :** chaque fenêtre de la maison laisse voir l'œil de la tempête au loin. C'est un repère permanent, qui rappelle l'objectif sans rien afficher.

### Le mur : la lumière du perron

**Décidé.**

- Sous la porte d'entrée, il y a une bande de lumière vive : la lampe du perron est allumée dehors (une lampe : pas de feu, il n'aurait pas de source expliquée). Glisser dessous, c'est brûler, et le joueur le sait depuis la chambre.
- L'interrupteur à côté de la porte ne fait rien.
- Un câble part de l'interrupteur, longe la plinthe et disparaît dans le mur de la cuisine (la cave est sous la cuisine).

L'objectif secondaire naît de lui-même : il faut éteindre cette lumière, et le câble dit où chercher.

### La chaîne des objectifs

**Décidé**, y compris l'aller-retour hall, étage, cuisine.

| Ce que le joueur veut | Ce qui le bloque | Ce qui le guide, sans le dire |
|---|---|---|
| Sortir par la porte d'entrée | la lumière du perron sous la porte | le câble vers la cuisine, sous laquelle est la cave |
| Aller à la cave, dont la porte est dans la cuisine | la cuisine n'a pas de porte sur le hall, on y va par le salon ; mais le plafonnier de la cuisine éclaire l'entrée du salon par l'arche, qui brûle. Le salon est une fausse piste : on y entre (le fil de lumière sous sa porte est faible), on voit la cuisine allumée derrière l'arche, et l'on fait demi-tour | une canalisation apparente dans le hall, qui sort du mur de la cuisine et monte à l'étage, avec un glouglou d'eau |
| Entrer dans la cuisine autrement | — | remonter à la salle de bain, couler dans la bonde, ressortir par l'évier |
| Éteindre le perron au disjoncteur | il manque un fusible ; couper un circuit en rallume un autre | les pictogrammes du tableau, les bandes de lumière qui changent sous les portes |
| Sortir | — | la porte d'entrée enfin dans le noir |

L'aller-retour est voulu : on revoit les pièces avec un nouvel œil, et la maison paraît plus grande.

## Le guidage indirect

### L'ombre qui montre la direction

**Décidé.**

**Le principe :** l'ombre sent son prochain but, c'est-à-dire la chose dont elle a besoin maintenant (le câble, la bonde, l'interrupteur…). Elle est attirée vers elle. C'est elle qui veut retrouver son corps : le guidage fait partie du personnage.

| Quand | Ce que fait l'ombre |
|---|---|
| Toujours | À l'arrêt, la flaque s'étire très légèrement vers le but. |
| Après environ 45 s sans progrès | Un petit filament d'encre se tend vers le but, puis se rétracte, toutes les quelques secondes. |
| Après environ 2 min sans progrès | L'ombre glisse toute seule de quelques centimètres vers le but, puis s'arrête. |

- Les compteurs repartent à zéro dès que le joueur avance dans l'énigme.
- **Règle :** l'ombre indique une direction, jamais le chemin. Si le but est derrière une zone éclairée, elle se penche quand même vers lui.
- **À valider :** les durées exactes (45 s et 2 min), à régler en jouant.

### Les autres outils

**À valider.**

- **Le son :** goutte-à-goutte dans les tuyaux, bourdonnement du tableau électrique derrière la porte de la cave, ronron du frigo.
- **Les réseaux visibles :** câbles le long des plinthes et tuyaux apparents, qui montrent ce qui est relié à quoi.
- **Les cadrages :** chaque plan fixe met discrètement le prochain élément utile dans un coin de l'image.
- **Les conséquences à distance :** couper un circuit change la lumière sous une porte au loin, et cette porte attire le regard.
- **Les traces de l'enfant :** par exemple un dessin sur le frigo où papa remet le courant à la cave.
- **L'œil de la tempête** à chaque fenêtre.

## Le morceau de soi : « s'étirer »

**Décidé :** on garde un seul morceau de soi dans la maison, « s'étirer ». On l'obtient à la cuisine. La mécanique est « se fondre dans une ombre portée », et on peut enchaîner les ombres.

*L'image.* Le soir, quand la lumière est rasante, les ombres s'allongent. Le message du morceau le dit déjà : « à la lumière rasante, une ombre s'étire ».

*La mécanique.*
- Au contact de l'ombre portée d'un objet, la flaque s'y fond et glisse d'un coup jusqu'à son extrémité.
- Plus la lumière est rasante, plus l'ombre portée est longue, donc plus on va loin.
- Si deux ombres portées se touchent, on enchaîne de l'une à l'autre.
- On la déclenche avec une touche, au bord d'une ombre portée : se placer avant d'agir fait partie des énigmes.
- Si le bout de l'ombre portée tombe dans la lumière (un objet qui bouge, une pale qui tourne pendant le glissement), l'ombre s'arrête au dernier point sûr.
- Une lumière dangereuse crée donc aussi des chemins : le « chemin d'ombre » devient un vrai déplacement.

*Réalisé (socle technique).* La mécanique est en place et testée (`tests/test_etirer.gd`) : touche C. Deux précisions prises en la codant :
- le glissement va jusqu'au point de l'ombre **le plus loin de la lumière** qu'on peut atteindre en s'en éloignant toujours (droit ou en diagonale, jamais de côté ni en arrière) ; c'est ce qui enchaîne deux ombres qui se touchent, même de côté ;
- une fois au bout, la flaque **reste étirée** (un trait, protégé par une ombre fine) jusqu'à ce qu'on bouge ; c'est alors seulement qu'elle reprend sa taille de flaque, et peut déborder dans la lumière.

*Où on l'obtient et où on l'apprend.* À la cuisine, sous la hotte. Une fois la hotte éteinte, il reste le plafonnier, et la seule façon de rejoindre la porte de la cave est de glisser le long de l'ombre de la table.

*Où on s'en sert ensuite (à valider).*
- **Hall, avec la lampe de secours.** Posée au sol, elle donne une lumière très rasante, et les ombres du hall deviennent immenses. Troisième solution pour la porte : pousser une botte dans le faisceau pour que son ombre géante couvre la porte, puis y glisser.
- **Salon, avec le ventilateur et la télé.** On se laisse porter par l'ombre d'une pale, puis on choisit la chaîne qui étire l'ombre du canapé jusqu'à la porte.
- **Jardin.** Le projecteur solaire, allumé par rafales, étire les ombres vers le portillon : on enchaîne les glissements à chaque allumage.

*Ce qui change par rapport à l'existant.* Le morceau « mur » (la goutte du couloir) n'est plus dans la maison, puisque le mur est mis de côté.

*Obtenir un morceau (fait le 22/12, pour tous les morceaux du jeu).* La cuisine apprend deux choses : se servir de « s'étirer », et qu'un morceau de soi rend un pouvoir, et qu'il y en a d'autres. Sans un mot :
- **La cinématique** (`scripts/ombre/absorption.gd`, environ 3 s, commandes bloquées) : la caméra se rapproche de l'ombre pendant que la goutte est aspirée ; arrêt sur image ; la flaque bat trois fois, l'obscurité autour d'elle aspirée à chaque battement ; retour au cadrage de jeu.
- **La touche du pouvoir** apparaît alors en grand sur l'ombre, bat, puis vole se ranger en haut à gauche.
- **Les emplacements** (`scripts/ui/capacites.gd`) : une rangée de gouttes, pleine avec sa touche pour un morceau retrouvé, en creux pour ceux qui restent (quatre emplacements pour le jeu entier, à ajuster). Cachée tant qu'on n'en a aucun.
- **L'apprentissage** : tant que « s'étirer » n'a jamais mené jusqu'à une sortie, l'ombre cherche en tâche de fond si un étirement depuis sa place y mènerait ; si oui, la touche C paraît au-dessus d'elle. Le premier étirement qui atteint une sortie vaut appris (sauvegardé) : la touche ne revient plus. Critère commun à toutes les pièces, sans repère posé à la main.
- **Le point de reprise** : la goutte prise, une mort ramène au pied de la chaise du plan (à l'ombre), plus à l'évier.
- **L'aperçu et la démonstration** (22/12, « on ne sait pas ce qu'il fait ni où l'utiliser ») : à l'absorption de la goutte, une courte démonstration : la caméra se rapproche, un fantôme de l'ombre s'aplatit et glisse le long d'une traînée bleue jusqu'au bout de l'ombre portée la plus proche. Ensuite, en jeu, dès qu'une ombre portée part de là où l'on est (au moins 50 cm), sa traînée bleue s'affiche au sol : on voit où l'on irait avant d'appuyer (`TraceEtirement`, `shaders/trace_etirement.gdshader`).
- *Le son du moment* est choisi (25/12, `effets/morceau`).

*Décidé le 16/12 : pas de croissance dans la maison.* Un morceau donne son pouvoir tout de suite, mais l'ombre garde sa taille (échelle 0,2) tant qu'elle est dans la maison ; elle ne grandit qu'une fois dehors, à partir du jardin. Toutes les pièces (passages sous les portes, ombres qui protègent) sont réglées pour cette taille.

## Le plan de la maison

**Décidé.**

```
                         FORÊT (l'œil de la tempête)
                                    ↑
                        jardin avant, portillon
                                    ↑
  REZ-DE-CHAUSSÉE              perron (lampe)
  ┌──────────────┬──────────────────┬──────────────┐
  │              │ HALL             │ CUISINE      │
  │   (placard)  │ porte d'entrée   │ évier        │
  │              │ escalier ↑       │ frigo, hotte │
  │              │ tuyau apparent   │ porte cave ↓ │
  ├──────────────┴───────┬──────────┴─────┬────────┤
  │ SALON                 porte du hall    arche    │
  │ ventilateur de plafond, lampe, prises          │
  └────────────────────────────────────────────────┘
  CAVE (sous la cuisine) : tableau, ballon d'eau chaude, soupirail sur le perron

  ÉTAGE
  ┌──────────────┬──────────────────┬──────────────┐
  │ CHAMBRE DES  │ PALIER           │ SALLE DE     │
  │ PARENTS      │ en mezzanine     │ BAIN         │
  │ (fermée)     │ sur le hall      │ (au-dessus   │
  │              │ fenêtre sur      │  de la       │
  │              │ la forêt         │  cuisine)    │
  ├──────────────┴──────────────────┴──────────────┤
  │ CHAMBRE DE L'ENFANT                            │
  └────────────────────────────────────────────────┘
```

*Les choix structurants.*
- **La porte d'entrée fait face à la forêt**, avec le jardin devant la maison.
- **Palier, escalier et hall forment une seule pièce sur deux niveaux** : le palier est une mezzanine qui donne sur le hall. La cinématique en profite (la caméra descend de la fenêtre à la porte d'entrée), et c'est la pièce centrale, où l'on revient trois fois.
- **La cuisine ne s'ouvre que sur le salon**, par une arche, sans porte vers le hall. Au début, son plafonnier éclaire le salon jusqu'à la porte du hall, d'où le détour par les tuyaux. Après la cave, le salon allumé est obligatoire.
- **La salle de bain est au-dessus de la cuisine** (les tuyaux descendent de l'une à l'autre) et **la cave est sous la cuisine**, avec un soupirail sur le perron.
- **La chambre des parents** n'est qu'une porte fermée, pour le décor.

*Le fusible, énigme logique à une seule bonne réponse.*

| Fusible sur | Ce qui se passe | Résultat |
|---|---|---|
| Cuisine | état de départ : perron allumé | bloqué |
| Cave | la cave s'allume, l'escalier de la cave aussi | on ne peut plus sortir, sauf en revenant au coin du tableau |
| Salon | cuisine et perron éteints, salon allumé avec le ventilateur, lampe de secours allumée dans le hall | le seul choix qui avance |

*Ce qu'on voit par les fenêtres.*
- **Le palier** : la forêt, l'œil de la tempête, et en bas, la lueur du perron.
- **La cuisine** : l'avant de la maison, les éclairs, la lueur du perron.
- **Le salon** : une baie sur le côté, la tempête dans les arbres.
- **La chambre de l'enfant** : celle du prologue.

*Ce qu'on réutilise.*
- **La chambre** : telle quelle, avec ses murs à remettre.
- **La cuisine** : réorientée et fermée. Sa porte du jardin devient l'arche vers le salon ; la porte de la cave est à ajouter.
- **Le couloir** : supprimé (16/12), avec son passage par le mur. *Raccord refait le 17/12, pour la cohérence* : la chambre ne mène plus directement à la cuisine, mais au palier, comme prévu ; la porte de la salle de bain y mène (faite le 17/12) ; sa bonde mène aux canalisations (18/12), qui débouchent dans l'évier de la cuisine.
- **Le jardin** : il passe devant la maison.

## Le parcours

**Décidé**, ordre et contenu de chaque pièce.

### Ordre

1. Chambre, puis sous la porte vers le palier
2. Palier, avec la cinématique
3. Descente au hall : le mur du perron, le fil de lumière sous la porte du salon, le tuyau qui monte ; le salon, fausse piste (on y entre, l'arche brûle, demi-tour)
4. Remontée au palier, puis salle de bain
5. La descente par la bonde (une cinématique en vue subjective, 22/12)
6. Sortie par le robinet de la cuisine
7. Cave : le fusible sur le salon
8. Retour à la cuisine éteinte, puis le salon et son ventilateur
9. Hall avec la lampe de secours : on la rebranche au pied de l'escalier (circuit de la cave)
10. Deuxième aller-retour : salon, cuisine, cave ; la tirette de l'ampoule, puis le fusible sur la cave
11. Remontée dans le noir (cuisine, salon), hall, porte d'entrée, jardin avant, puis la forêt

### Storyboard

**Décidé (17/12)**, après relecture d'un storyboard écrit avec ChatGPT. Pour chaque étape : ce que le joueur voit, ce qu'il comprend, ce qui le pousse à la suite. Le détail de chaque pièce est plus bas (« Pièce par pièce »).

**0. Prologue : la séparation** *(refaite le 26/12, à essayer ; détail dans `docs/refonte_maison.md`)*
- *Voit :* l'enfant dort, l'orage ; dans la tempête, une forme qui ressemble à un œil. Au mur, son ombre ouvre les yeux. Un éclair ouvre la fenêtre et la tempête entre dans la pièce : tout vole, l'enfant est soulevé ; l'ombre s'arrache du mur et lui prend la main. L'éclair tranche le lien entre eux, et les bras de l'ombre avec : il part en poussière et passe la fenêtre ouverte, vers la lune ; elle claque derrière lui, et chaque chose retombe à sa place. Les mains tranchées deviennent quatre petites gouttes, qui filent sous la porte : les morceaux de soi. Ses mains repoussent, le plomb saute ; dans le noir, un second éclair la brûle et la fait rétrécir ; elle se réfugie sous la chaise.
- *Comprend :* elle a perdu son corps, parti là-bas, dehors. La lumière fait mal.
- *Suite :* le contrôle lui est rendu, sous la chaise.

**1. Chambre : la prise en main** *(faite)*
- *Voit :* des îlots d'ombre dans la pénombre, la lampe allumée, une pile de livres, la porte et son jour dessous.
- *Comprend :* rester dans l'ombre ; la lumière brûle ; sauter ; faire tomber la lampe avec les livres change la lumière et ouvre le chemin ; debout, on est trop grand pour la porte (son du refus), en flaque on passe.
- *Suite :* sous la porte, vers le palier.

**2. Palier : la sortie bloquée** *(faite)*
- *Voit (cinématique) :* par la fenêtre, un éclair révèle l'œil au-dessus de la forêt ; la caméra descend cadrer la porte d'entrée et la lumière du perron qui brûle dessous.
- *Comprend :* la sortie est là, barrée par la lumière. L'œil reste un mystère (monstre ? phare ?) ; c'est vers lui que la poussière est partie.
- *Suite :* descendre voir la porte. Il n'y a pas d'indice à inventer pour faire renoncer à la sortie : en explorant, la seule porte nouvelle qui s'ouvre à l'étage est celle de la salle de bain ; le câble, puis le glouglou du tuyau, confirment.

**3. Hall, premier passage : l'exploration** *(fait)*
- *Le tuyau apparent : retiré le 23/12.* Une évacuation qui longe l'escalier n'est pas crédible dans une maison. Le guidage passe par l'envie : le joueur veut la cuisine (le câble y mène), n'y entre pas (l'arche du salon brûle), et pense lui-même aux tuyaux (l'évier, la bonde).
- *Voit :* l'escalier dans les bandes de lune ; en bas, la porte d'entrée et le perron qui tue ; l'interrupteur, qui ne fait rien ; le câble qui longe la plinthe vers le mur de la cuisine ; le tuyau qui sort du même mur et monte à l'étage, avec un glouglou ; un fil de lumière chaude, faible, sous la porte du salon.
- *Comprend :* on ne sortira pas tant que le perron brille ; ça se joue du côté de la cuisine.
- *Le but dit, pas la solution (22/12, refait le 23/12) :* la cinématique du palier finit sur une pensée de l'ombre : « Mon corps est parti par là… mais la lumière du perron me barre le chemin. » La première fois qu'on actionne l'interrupteur (pour rien), le perron vacille, la caméra suit le câble jusqu'au mur de la cuisine (« Le câble file vers la cuisine. C'est là que ça se commande. »), puis montre le fil de lumière chaude sous la porte du salon (« Et la cuisine… derrière le salon. »). Les fois suivantes, le perron vacille seulement.
- *Suite :* la seule porte ouverte au rez-de-chaussée, le salon.

**3 bis. Salon : la fausse piste** *(décidé le 17/12)*
- *Voit :* le salon noir, ventilateur arrêté ; au fond, l'arche d'où tombe la lumière chaude de la cuisine allumée ; le sol devant l'arche brûle.
- *Comprend :* la cuisine est juste derrière, mais sa lumière barre le passage.
- *Réglé (17/12) :* le fil sous la porte du salon, côté hall, est à 0,15 (le sol y reçoit au plus 0,066 : pénombre, on passe sans perdre d'encre) ; la lumière de l'arche, à 10, tue avant la cuisine, en flaque comme debout, par le fond comme le long du mur droit (à 4, la flaque passait avec la moitié de son encre et sautait la cave). Vérifié par `test_hall` et `test_salon`.
- *La pensée (23/12) :* la première fois, la caméra monte au-dessus du fauteuil et cadre l'arche, la cuisine allumée derrière : « La cuisine est juste là… mais sa lumière barre l'arche. » puis « L'eau, elle, arrive bien jusqu'à l'évier. » Elle fait penser aux tuyaux sans dire où aller.
- *Suite :* revenir au hall ; l'étage, la seule porte nouvelle ; la bonde de la salle de bain.

**4. Hall, deuxième passage, et salle de bain : la buée** *(faits)*
- *Voit :* on remonte d'un saut par marche ; la lune, par la fenêtre de toit, frappe le miroir ; son reflet barre l'alcôve du lavabo ; derrière le rideau, la baignoire est noire.
- *Comprend :* la bonde du lavabo est un trou à la taille d'une flaque, mais la bande barre le chemin ; dans la baignoire on se redresse, on ouvre l'eau chaude, la vapeur embue le miroir et la bande pâlit. On peut changer le décor pour rendre un passage praticable.
- *Suite :* traverser, grimper (marchepied, tiroir, plan), couler dans la bonde.
- *Les indices (22/12, l'idée de l'eau chaude venait de nulle part) :* la première fois, un plan d'entrée cadre le miroir et le reflet qui barre l'alcôve, puis la baignoire, d'où monte un filet de vapeur (le robinet goutte, eau chaude : un peu de buée sur le miroir dès le départ, sans changer la lumière). La bonde glougloute.

**5. La descente par la bonde** *(cinématique, 22/12 : remplace les canalisations)*
- Le niveau des canalisations n'avait qu'un chemin : il ne servait à rien. À sa place, environ 17 s en vue subjective : on est la flaque qui se faufile dans le tuyau. La caméra rase le fond, roule et respire comme une tête qui bouge ; la vision est celle d'une flaque (déformée, visqueuse, bords d'encre qui coulent du haut). On avance par à-coups, au rythme du glouglou. Deux ouvertures passent : une grille froide (la lune, l'orage), puis une lueur chaude (la cuisine, le ronron du frigo). Un étranglement, puis la sortie blanchit l'écran : on jaillit du robinet de la cuisine. Saut pour passer. `scenes/levels/descente.tscn`, `scripts/levels/descente.gd`.
- Le niveau des canalisations reste dans le dépôt, jouable seul (`test_canalisations`), hors du parcours.

**6. Cuisine : « s'étirer »** *(faite)*
- *Voit :* la cuisine très éclairée, des abris sur le plan, l'interrupteur de la hotte, une goutte d'encre derrière le faitout, la porte de la cave.
- *Comprend :* d'abri en abri ; éteindre la hotte ; la goutte est un morceau de soi : s'étirer dans une ombre portée ; pousser le tabouret pour en créer une, jusque sous la porte de la cave.
- *Suite :* le câble du perron descend à la cave.

**7. Cave : le fusible** *(faite)*
- *Voit :* la bande du perron par le soupirail, l'ombre du ballon ; le tableau, un fusible, trois pictogrammes ; le soupirail et sa lueur.
- *Comprend :* le fusible sur le salon éteint la cuisine et le perron (le soupirail s'éteint) ; sur la cave, l'ampoule brûle l'escalier. Choisir, c'est renoncer. La première fois que l'ampoule s'allume, un plan suit son câble jusqu'à sa tirette, en haut de l'escalier (22/12).
- *Suite :* remonter ; la cuisine est noire, l'arche aussi : le salon s'ouvre.

**8. Cuisine éteinte, puis salon : le ventilateur et la télé** *(faits)*
- *Voit :* le salon vivant : le lustre sous les pales, leurs ombres qui tournent, la télé, le canapé.
- *Comprend :* à pied, le lustre tue ; la télécommande change la chaîne ; avec la neige, la télé domine et l'ombre du canapé file vers la porte du hall : on s'y étire.
- *Suite :* sous la porte du hall.

**9. Hall, troisième passage : la lampe de secours** *(fait)*
- *Voit :* le perron éteint, mais une lampe de secours allumée au sol vise la porte d'entrée.
- *Comprend :* couper a un prix ailleurs. La tourner vers le mur, la rebrancher au pied de l'escalier, ou tirer une botte dans le faisceau et s'étirer dans son ombre.
- *Le plan de la lampe (23/12, on ne comprenait ni pourquoi elle s'allume ni quoi en faire) :* la première fois qu'elle brille, un plan sans texte : la lampe et son faisceau sur la porte, sa fiche dans la prise près de la porte, puis l'autre prise, au pied de l'escalier. Chaque prise dit son circuit dans sa touche (« Brancher la lampe (circuit de la cave) ») : le pictogramme collé au-dessus, dans le noir, ne se lit pas.
- *Le deuxième aller-retour (22/12, le fusible ne servait qu'une fois) :* la prise de l'escalier est sur le circuit de la cave (son pictogramme, l'ampoule, est collé au-dessus, le même qu'au tableau). Rebranchée là, fusible sur le salon, la lampe brille toujours. Il faut redescendre (salon, cuisine, cave) : en haut de l'escalier de la cave, dans le noir, on tire la tirette de l'ampoule ; puis le fusible sur la cave. L'ampoule reste éteinte, la lampe de secours charge et s'éteint, le perron aussi ; on remonte dans le noir (cuisine, salon) jusqu'au hall.
- *Suite :* sous la porte d'entrée, dehors.

**10. Jardin : l'examen, puis la fin** *(fait, à enrichir)*
- *Voit :* la pelouse sous l'orage, les éclairs à rythme, les abris, le portillon ; au-delà, la forêt et l'œil.
- *Comprend :* combiner ce qu'on sait.
- *Fin :* sous le portillon, la caméra lève les yeux vers l'œil, qui luit entre les arbres et se rapproche ; noir ; la démo repart de la chambre.

### Fil rouge : les réseaux de la maison

**Décidé.** La maison a des réseaux qui relient les pièces en secret. Par l'eau, on se déplace dans les tuyaux. Par l'électricité, agir ici change la lumière là-bas. Le joueur comprend peu à peu que la maison est un seul organisme.

### Pièce par pièce

**Chambre** (existante)
- *Lumière :* pénombre contre noir total ; faire tomber la lampe avec la pile de livres.
- *Déplacement :* flaque, saut, se glisser sous le tapis.
- *La lampe garde la porte* **(décidé le 28/12)**. Tant qu'elle est debout, on brûle avant d'atteindre la porte, de n'importe quel abri : il faut renverser les livres. Elle est tournée vers la porte, et les rideaux s'arrêtent à 60 cm du sol, juste sous la fenêtre (plus bas, ils font de l'ombre au pied du mur ; à 40 cm, on passait encore en longeant ce mur, le 29/12). Mesuré sur toute la pièce : la porte demande 1,6 fois l'encre qu'on a ; le bureau 0,3, même en allant d'objet en objet. L'intro garde son éclairage à elle : la lampe change pendant la coupure de courant.
- *Le passage vers le bureau* **(29/12, à essayer)**. L'agent joueur y est mort cinq fois sur six, et repartait de la chaise à chaque fois. Le cube et la poubelle sont plus près du bureau, donc les trous de lumière sont plus courts. Le dessous du bureau est un point de retour : dès qu'on entre dans son ombre, on y revient quand on meurt ou avec R. Le pied du bureau n'arrête plus la flaque, elle coule autour (dans toutes les pièces, pour tout pied plus fin qu'elle ; un vrai meuble l'arrête toujours).
- *Elle ne cherche pas le noir* **(décidé le 29/12)**. Essayé : quand il ne fait pas assez noir, elle sortait à moitié et regardait vers le noir. On la croyait debout, et l'on sautait pour rien. Retiré ; la touche se grise, comme avant.
- *Au pied des tiroirs, F est refusé* **(décidé le 29/12)**. Il n'y fait pas tout à fait noir, et la flaque saute 1 cm trop bas pour la deuxième marche. On se redresse sous le bureau, puis on marche jusqu'aux tiroirs : c'est ce qui apprend que F demande le noir complet. On ne facilite pas.
- *Pas de prise à débrancher* **(décidé le 28/12)**. On la voyait, on voulait la tirer. Le fil court sur le bureau et disparaît derrière les tiroirs ; il suit la lampe quand elle tombe.
- *Ce qui mène aux livres* **(décidé le 28/12, revu le 29/12)** : on doit pouvoir trouver sans le dessin. Les ombres des objets forment un chemin jusqu'au bureau ; les tiroirs forment un escalier de 9 cm par marche, plein de linge clair, et le coffre ne le cache plus ; la pile vacille toute seule vers la lampe, toutes les 6 à 10 s ; un peu de lune se pose sur les tiroirs, sans brûler ; et l'ombre y pense. Une première fois quand elle s'est brûlée devant la porte (la lampe garde la porte), puis trois minutes plus tard si rien n'a changé (pousser les livres sur la lampe).
- *Toujours la voir* **(décidé le 28/12, dans toutes les pièces)** : sous une lampe elle reste noire, elle ne brille plus ; derrière un meuble, ses deux yeux et un peu de son noir remplacent l'anneau clair ; sous le tapis, la bosse est haute, son noir traverse le tissu et ses yeux se plissent de contentement (29/12) : elle y est à l'abri, et ça doit se voir. Avant, deux yeux pâles sur le tapis éclairé faisaient croire qu'elle se dissolvait. Le tapis est vert, avec deux bandes claires près du bord : gris, il prenait sous la lampe la couleur du plancher, et l'on ne voyait pas qu'on passait sous quelque chose. Debout contre un meuble qui la cache, on voit encore ses yeux.
- *Les réglages ne disent que ce qu'on sait* **(décidé le 29/12)** : A et C y sont écrits « ??? », sans leur touche, tant que le jeu ne les a pas montrés dans la partie. Lus dans la chambre, où ils ne servent pas, ils faisaient perdre du temps et gâchaient la cuisine.

**Salle de bain : la buée**

**Décidé :** la buée, avec une attente courte.

*À l'arrivée.* La lune entre par une petite fenêtre haute et frappe le grand miroir au-dessus du lavabo. Le miroir la renvoie en un rectangle vif sur le sol, juste devant le meuble du lavabo : le seul chemin vers la bonde est éclairé. On suit le faisceau des yeux : fenêtre, miroir, sol.

*Les actions.*
1. **Repérer le noir total**, dans la baignoire, derrière le rideau de douche tiré : le seul endroit où se transformer.
2. **Ouvrir l'eau chaude de la douche**, en forme humaine, depuis la baignoire. La vapeur monte et remplit la pièce.
3. **Attendre** environ 5 secondes. Le miroir s'embue, et le rectangle de lumière pâlit jusqu'à la pénombre. La lumière baisse en continu, on la voit diminuer.
4. **Traverser** jusqu'au lavabo, monter (par le meuble ou un tabouret) et couler dans la bonde.

*La pièce (plan, caméras, lumières et jeu faits, 17/12).* 4 × 3,2 m, plafond à 2,5 m ; le toit descend en rampant à droite, au-dessus d'une alcôve de 1,1 m de large creusée dans le mur droit. Deux caméras : la pièce (l'entrée, la baignoire, la bande), l'alcôve (le miroir, le lavabo, le marchepied).
- **L'arrivée** : sous la porte du palier, dans le mur gauche, côté caméra. La pénombre.
- **La lumière** : la lune entre par une fenêtre de toit, dans le rampant au-dessus de l'alcôve, et frappe le milieu du grand miroir, au fond de l'alcôve. Le miroir la renvoie en une bande vive sur le sol, en travers de toute l'entrée de l'alcôve (plus de 8, 0,8 m de large). *Écart à la conception :* le rectangle ne tombe pas « juste devant le meuble », mais à l'entrée de l'alcôve : avec un miroir au-dessus du lavabo, le meuble cache son propre pied (le plan coupe le reflet), et une lumière assez raide pour tomber à son pied viendrait du plafond juste au-dessus. Le rôle reste le même : le seul chemin vers la bonde est éclairé.
- **Le reflet, juste** : `LUM_Reflet_Miroir` est la lune « vue dans le miroir », son symétrique par le plan du miroir, derrière le mur du fond ; le mur n'y est ouvert que là où la lune touche le miroir, et une boîte fantôme l'enferme. Quand le miroir s'embuera, c'est cette lumière qui baissera.
- **Le noir total** : dans la baignoire, en niche (un muret carrelé la ferme à droite), derrière le rideau tiré. Le rideau fait de l'ombre, aussi pour le capteur, mais on le traverse (propriété `traversable`). Partout ailleurs, la pénombre, par un faible renvoi.
- **Le chemin**, un saut de flaque (0,2 m) à chaque fois : la marche du bain contre le mur gauche (0,2 puis 0,4), le rebord (0,55), le fond de la baignoire (0,2 : humain, on en ressort d'un saut) ; dans l'alcôve, le marchepied d'enfant (0,2, 0,4), le tiroir du bas ouvert, plein de serviettes (0,6), le plan (0,8), la vasque et sa bonde (0,68). Le haut du marchepied et la bonde sont à l'ombre du plan ; le bas du marchepied et le bord du plan sont dans le reflet.
- **Les sorties** : la bonde, vers les canalisations, puis l'évier de la cuisine ; sous la porte, le palier.
- **Le jeu** : debout au fond de la baignoire, on ouvre le mitigeur (en flaque, la touche reste grise). L'eau coule ; la vapeur sort de la baignoire, puis gagne la pièce. Après une seconde, le miroir s'embue (il devient une plaque terne, blanche sous la lune) et la bande pâlit en continu pendant 5 s, jusqu'à la pénombre : on la voit baisser. Avant la buée, on ne passe pas debout en courant et en sautant : la bande touche l'ombre, qui retombe en flaque et meurt. La douche reste ouverte : en revenant, la pièce est déjà dans la vapeur.
- **L'habillage** (17-18/12) : de vraies toilettes, une colonne en bois, un porte-serviettes, le tapis de bain ; sur les murs de la pièce, la faïence blanche monte à 1,30 m (la peinture bleu-gris au-dessus), bordée d'une frise émaillée bleu-vert, dans le ton du linge. Tout cela est du décor sans collision : le chemin ne change pas. Par la fenêtre de toit, la tempête animée : les nuages tournent autour de l'œil (c'est de lui que vient la lune), la pluie coule sur la vitre, un éclair de temps en temps, dans la vitre seulement. La caméra de l'alcôve, recadrée le 18/12, montre d'un regard le trajet de la lumière : fenêtre, miroir, sol. Douche ouverte, des filets de vapeur débordent du rideau, et des gouttes glissent sur le miroir embué.

*Ce que ça apprend.*
- Une lumière **réfléchie** : on peut agir sur ce qui la renvoie, pas seulement sur sa source.
- **Troubler** au lieu d'éteindre : l'intensité continue du jeu devient visible.
- **Préparer, puis attendre** le bon moment.

**Canalisations**

**Décidé :** une courte séquence jouable ; une mauvaise sortie mène à un cul-de-sac.

- *Durée :* 30 à 60 secondes.
- *Vue :* les tuyaux en coupe, dans le noir total. La flaque coule et ralentit dans les montées.
- *Lumière :* à 2 ou 3 embranchements, un filet de lumière tombe d'une ouverture (bonde, siphon, grille d'évacuation). C'est la seule façon de voir où mènent les sorties. Pour la première fois, la lumière n'est pas un danger : on la suit pour s'orienter. Les filets sont faibles, dans la pénombre (règle commune : la même lumière fait les mêmes dégâts partout).
- *Guidage :* la bonne sortie se reconnaît au son (le ronron du frigo derrière l'évier) et à la couleur de la lumière (le plafonnier chaud de la cuisine, contre la lune froide des autres ouvertures).
- *Mauvaise sortie :* le tuyau finit en cul-de-sac. On fait demi-tour sans rien perdre.
- *Sortie :* par le robinet de l'évier de la cuisine (cinématique, faite le 18/12).

**Fait (18/12) :** deux tuyaux horizontaux reliés par une descente, puis une montée jusqu'au siphon. Deux culs-de-sac sous des grilles (la lune, froide, 0,07), la bonne sortie sous le siphon (la cuisine, chaude, 0,06, avec le ronron du frigo ; seulement si le fusible est sur la cuisine). Tout le reste est dans le noir total ; le tuyau est trop bas pour se redresser (sauf dans le tuyau vertical de l'arrivée, sans issue). Le jaillissement à la sortie est le passage de pièce habituel. Embellissement : le réseau d'un bloc (tés percés, bouts bouchés, coudes arrondis), fonte rouillée, bagues boulonnées aux raccords, béton de la gaine, un fond d'eau dans les tuyaux couchés, des gouttes de pluie qui tombent des grilles (il pleut dehors : la tempête). **L'ombre dans les tuyaux** (décidé le 18/12) : ni flaque ni humanoïde, elle prend littéralement la forme du tuyau, un boudin d'encre qui en remplit toute la section ; couché dans les tuyaux couchés (incliné dans la montée), debout dans les verticaux ; il s'étire en coulant ; ses yeux et son halo regardent la caméra. Pour le reste, c'est la flaque (vitesse, collision, pas de redressement). **On peut remonter** : dans un tuyau vertical, haut fait monter, bas descendre, sans touche l'encre reste accrochée. On remonte ainsi du tuyau du bas au tuyau du haut par la descente. La bonde est fermée par sa crépine (pas de retour à la salle de bain par là) ; les grilles arrêtent par leurs barreaux, la lune passant entre eux : en montant vers elle, la lumière croît, et tout en haut elle brûle (la même règle partout). *Reste à faire :* ralentir la flaque dans les montées, le glouglou (son à choisir à l'écoute).

**Cuisine : le frigo et « s'étirer »**

**Décidé.**

*Son rôle.* On y obtient « s'étirer ». La pièce donne ce pouvoir, l'apprend sans risque, puis le fait utiliser une vraie fois. Elle est allumée, puisque le fusible est sur la cuisine au début.

*Les lumières.*
- **Une suspension basse au-dessus de la table**, à la place du plafonnier : elle éclaire le centre et laisse les bords en pénombre.
- **La hotte**, qui éclaire la plaque de cuisson.
- **Le frigo entrouvert** : sa lumière part presque du sol et balaie le carrelage à l'horizontale. C'est la lumière rasante qui fait les ombres immenses dont « s'étirer » a besoin. Il n'y a plus d'énigme « refermer le frigo ».
- **Les éclairs** par la fenêtre, sur l'avant de la maison : seulement un indice visuel, pas un danger. En un éclat, ils montrent toutes les ombres immenses de la pièce.

*Le déroulé.*
1. **L'arrivée.** L'ombre remonte des canalisations jusque dans le robinet ; un bras d'encre sort du bec et ouvre le mitigeur, et l'eau la chasse dans le bac, profond et en noir total : un abri sûr pour regarder la pièce.
2. **Le comptoir et la hotte.**
   - Sous les placards hauts, une bande d'ombre longe la crédence : c'est le chemin sur le comptoir.
   - Au bout, la hotte allumée éclaire la plaque, où brille la goutte.
   - La flaque actionne l'interrupteur de la crédence avec un pseudopode (le geste « appuyer »).
   - Hotte éteinte, la plaque passe dans le noir, cachée de la suspension par la hotte elle-même.
   - On prend la goutte : une courte cinématique *(faite le 22/12, voir « Obtenir un morceau » plus bas)*, et l'ombre a retrouvé « s'étirer ».
3. **La descente.** On descend du comptoir par la chaise repoussée contre lui *(ajoutée le 22/12 : le sol au pied des meubles est éclairé par la suspension, on ne pouvait pas descendre sans brûler)* : son dossier, côté pièce, cache l'assise ; on se laisse tomber dessus, puis dessous, à l'ombre. De là, on va à pied sous la table : toute la bande entre le plan et la table est dans l'ombre que la table projette sous la suspension. *Abandonné le 22/12 : le premier usage « sans risque » par l'ombre de la chaise.* Sous la suspension, « s'étirer » part toujours loin de la lampe, jamais vers le dessous de la table, et le frigo est caché par sa porte de ce côté ; le rendre obligatoire demandait une lumière de plus (un four, essayé) et de déplacer la descente. **Décidé :** le premier étirement est le vrai, celui du tabouret, sans autre choix possible.
4. **Le vrai usage, et le premier.** La porte de la cave est au fond, au bout d'une zone balayée par la lumière du frigo. Sous la table, en forme humaine, on pousse le tabouret jusqu'à ce que sa longue ombre touche celle du buffet, qui va jusqu'à la porte de la cave. On enchaîne les glissements : sous la table, tabouret, buffet, porte. Ça combine pousser, s'étirer et enchaîner. **La touche C** paraît au-dessus de l'ombre, au bord de la table, dès que l'étirement depuis sa place mène jusqu'à la porte : c'est à la fois la leçon et le signal « le tabouret est à la bonne place » (sans lui, l'étirement s'arrête contre le buffet, et la touche ne paraît pas).
5. **Descendre à la cave.** On ouvre la porte en forme humaine, dans l'ombre du buffet.

*Réalisé (décembre 2026)*, avec ce que la physique de la lumière a imposé :
- **Plan** (`tools/blender/cuisine.py`, pièce à part, repère propre) : plan de travail et placards hauts le long du mur avant, évier sous la fenêtre ; frigo contre le mur gauche, à côté du bout du plan, ouvert vers la pièce ; table et suspension au milieu, la chaise côté frigo ; buffet contre le mur droit, juste devant la porte de la cave ; arche vers le salon dans le mur gauche. Caméra dans le coin arrière gauche, côté salon.
- **Le chemin sur le plan** n'est pas la bande sous les placards hauts : avec une suspension au-dessus de la table, sa lumière passe sous les placards. Ce sont **les objets posés côté pièce** (boîte à pain, bocaux, planche debout) dont la suspension projette les ombres vers la crédence : une suite d'abris, avec de petits passages éclairés.
- **La goutte** est sur le feu arrière, derrière un faitout : hotte éteinte, c'est lui qui la cache de la suspension (la hotte ne la cache pas : la suspension passe dessous).
- **La fenêtre** (refaite le 18/12, elle faisait « image collée ») : le décor peint (nuit, auvent, poteau, lueur du perron) est loin derrière la vitre et glisse quand la caméra bouge ; la pluie tombe dehors, visible dans la lueur du perron ; des gouttes et des filets sur la vitre ; l'éclair la blanchit ; perron éteint quand la cuisine n'a plus le courant.
- **Arrivée** (refaite le 18/12, décidée par l'utilisateur) : par le robinet, en cinématique la première fois. Une goutte d'encre gonfle au bout du bec, un bras en sort, ouvre le mitigeur d'un quart de tour et rentre ; le bec se gorge et l'eau chasse le reste de l'ombre, qui tombe dans le bac (pénombre, sûre ; le renvoi de la pièce y entre). L'eau reste ouverte ; aux arrivées suivantes, l'ombre sort tout de suite avec l'eau. *Remplace* le jaillissement par la bonde, fait le même jour.
- **Le frigo** éclaire depuis le bac à légumes, au ras du sol, en éventail : sa porte entrouverte cache tout ce qui est entre le plan et la ligne qui passe par le coin du buffet (table, tabouret, buffet). Il est fort (énergie 12) : le sol découvert devant la table et le buffet brûle vite.
- **La suspension** pend bas (65 cm au-dessus de la table) et forte (énergie 14, portée 3 m) : sous la table, le noir total ; tout autour, une lumière qui tue en quelques pas ; sa portée va jusqu'à la porte de la cave, que le buffet cache.
- **Le tabouret est un tabouret haut** (assise à 62 cm) : son assise cache la suspension sur une tache qui tombe loin de lui, contre le coin du buffet. Poussé entre la table et le buffet (une bonne marge de places marche), il relie l'ombre de la table à celle du buffet. Le buffet est sur un socle plein (sinon la flaque passait dessous).
- **Sous la table, c'est la suspension qui domine** : « s'étirer » y suit l'ombre de la lampe. L'enchaînement part du bord de la table côté buffet : ombre de la table, du tabouret, du buffet, jusque sous la porte de la cave. Sans le tabouret, on s'arrête contre le buffet.
- **Le passage est fermé** : contourner le buffet à pied (le long de la table) ou passer par devant (dans l'éventail du frigo), c'est mourir. Le prix : la lumière forte blanchit la table et le plan à l'écran.
- **La porte de la cave** : on glisse dessous, comme sous toutes les portes (devant, le renvoi de la pièce donne de la pénombre, jamais le noir total : pas de forme humaine possible).
- **Aucun texte** : ni titre de pièce, ni message du morceau.
- **Habillage** : sol en carreaux de ciment (texture créée, `tools/textures/carreaux_ciment.py`), crédence en faïence et façades en bois peint (Poly Haven). La vitre montre le dehors, peint et émissif (`tools/textures/vue_perron.py`) : la nuit, la pluie, la lueur du perron ; une émission n'éclaire rien, la règle des lumières tient. Le câble du perron court en haut des murs, de la fenêtre à la porte de la cave : un indice pour le tableau électrique. Ce qui fait une ombre (torchon, égouttoir, coupe, gamelle, objets sur les placards) garde sa collision, et reste hors des chemins.
- **Éclairs** : ils comptent comme toute lumière, mais un éclat est trop bref pour brûler vraiment.

*À voir.* Revenir par l'arche (depuis le salon) : tant que la cuisine est allumée, tout le sol devant l'arche est mortel.

**Cave : le disjoncteur (« la coupure qui allume »)**

**Décidé :** un seul fusible, 3 circuits, la lampe de secours, deux solutions pour l'éteindre, pas de fusible à chercher. Le déplacer est un simple geste, sans autre contrainte. **Changé le 22/12 :** on revient une deuxième fois au tableau (la lampe de secours rebranchée sur le circuit de la cave), voir « Le deuxième aller-retour » plus bas.

*Le principe.* Pour l'ombre, éteindre est toujours gratuit. L'énigme repose donc sur une lumière qui s'allume quand on coupe le courant : **la lampe de secours**, branchée sur une prise du hall, en charge sur le secteur, et qui s'allume dès qu'il y a une coupure. Avec **un seul fusible**, on ne coupe pas le courant : on choisit où il va, et une seule partie de la maison est vivante à la fois.

*Le tableau.* Il est en hauteur : il faut la forme humaine, donc le noir total. Il a 3 emplacements, chacun avec un pictogramme dessiné à la main et un petit voyant, et un seul fusible.

**Décidé (16/12) :** dans la cave, l'ombre ne mesure que 32 cm en forme humaine (échelle 0,2) et saute 43 cm. Le tableau est donc posé à 1,15–1,55 m, au-dessus d'un **marchepied** en bois de trois marches (27, 54, 81 cm), collé au mur, tout entier dans le noir du coin. On prend forme humaine au pied du marchepied, on le monte d'un saut par marche ; de la dernière seulement, on atteint le fusible. Chaque appui sur E le fait passer au circuit suivant (cuisine → cave → salon → cuisine, **changé le 22/12** après l'audit de la vidéo : le premier appui allume la cave sur le joueur et montre la règle, au lieu de résoudre l'énigme par hasard) ; le voyant du circuit vivant s'allume. En haut du marchepied, un plan rapproché (`CamTableau`, entre le ballon et le mur) rend les pictogrammes lisibles. Quand la cuisine n'a plus le courant, tout ce qui y est électrique s'éteint (l'interrupteur de la hotte bascule sans rien allumer) et la vitre ne montre plus la lueur du perron.

| Circuit | Pictogramme | Ce qu'il alimente |
|---|---|---|
| Cuisine | une casserole et une petite lampe | le plafonnier de la cuisine, le frigo, le perron, la prise du hall où se recharge la lampe de secours |
| Salon | un canapé | le lustre, le ventilateur, la télé, et une prise du hall au pied de l'escalier |
| Cave | un escalier | l'ampoule de la cave |

*L'état de départ.* Le fusible est sur la cuisine. Ça explique tout :
- la cuisine est allumée, donc on y entre par l'évier ;
- le perron est allumé, d'où le mur ;
- la lampe de secours est en charge, donc éteinte, avec juste une petite diode verte.

Le câble du perron passe par la cuisine, et il se voit.

*La cave elle-même (plan et lumières faits).* On arrive sur le palier, sous la porte de la cuisine ; l'escalier descend le long du mur gauche, fermé côté pièce (rampe à barreaux serrés, cloison dessous). La lampe du perron, dehors, en hauteur, éclaire par un long soupirail à l'appui en pente : une bande qui brûle, en travers de la cave, du bas de l'escalier au mur droit. La traverser à pied tue. Le ballon d'eau chaude, dans la bande, y découpe son ombre : elle mène au coin du tableau, derrière lui, le seul noir total. Ailleurs, la pénombre vient du renvoi du faisceau (une faible lumière sous le plafond, au-dessus de la bande) ; le pied de l'escalier, caché du renvoi, est aussi dans le noir. Ampoule allumée, toute la cave brûle sauf ce coin. *Les murs (décidé le 16/12) :* fermés. Le pouvoir « mur » n'est plus donné dans la maison : la flaque ne peut longer ni le mur droit ni la cloison de l'escalier au-dessus du faisceau. Au sol, la bande brûle de la cloison jusqu'au ballon ; son ombre est le seul passage.

*Remonter (vérifié le 16/12).* Les contremarches font 0,2 m : on remonte d'un saut par marche, en flaque comme en forme humaine. (Depuis le 27/12, plus besoin de sauter : on avance, elle passe chaque marche seule.) Fusible sur la cuisine ou le salon, tout l'escalier est dans le noir ; fusible sur la cave, l'ampoule en brûle le milieu, et on ne sort qu'en revenant au tableau, sauf si l'on a tiré la tirette de l'ampoule (22/12) : un boîtier de porcelaine sur le mur du palier, une cordelette, sa poignée à 36 cm du palier, à portée de l'ombre debout (32 cm). Le palier est au-dessus de l'ampoule : il reste noir, on y prend forme humaine fusible sur le salon (vérifié par `test_cave`). Du palier, la flaque repasse sous la porte de la cuisine.

*Habillage (16/12).* Murs en enduit écaillé sur briques, sol en béton taché, escalier et rangements en bois brut (Poly Haven, CC0). Le soupirail montre, peint et émissif, les dalles mouillées du perron sous la pluie et la lueur de sa lampe (`tools/textures/vue_soupirail.py`) ; quand le perron n'a plus le courant, la vitre passe sur la même vue sans lueur (`cave.gd`, `_eclairer_soupirail`). Des tuyaux de cuivre courent au plafond jusqu'au ballon, un câble va du tableau à l'ampoule. Seau, balai, pots de peinture et valise restent hors des chemins ; la grille d'évacuation et les câbles n'ont pas de collision.

*Le retour d'action depuis la cave.* Un soupirail donne sur le perron : on y voit sa lueur, et on la voit s'éteindre. Les voyants du tableau montrent quel circuit est vivant.

*Le déroulé.*
1. **La victoire facile.** En forme humaine, le joueur déplace le fusible de la cuisine vers un autre circuit. Le soupirail s'éteint : le perron est éteint. Mais là-haut, la lampe de secours du hall vient de s'allumer, puisque sa prise n'a plus de courant.
2. **La surprise.** De retour dans le hall, la porte d'entrée est éclairée par le faisceau d'une petite lampe posée par terre. La leçon : couper a un prix ailleurs.
3. **La solution, à trouver soi-même.** Deux réponses, toutes deux valables :
   - **la tourner vers le mur**, en la poussant depuis l'arrière, qui est dans le noir ;
   - **la rebrancher** sur une prise du circuit qui a le fusible : une prise du hall, au pied de l'escalier, est sur le circuit de la cave (changé le 22/12 ; avant : le salon). Il faut donc redescendre, tirer la tirette de l'ampoule, puis mettre le fusible sur la cave. Elle se recharge et s'éteint. C'est la solution de celui qui a compris les circuits.

*Le deuxième aller-retour (22/12).* Fusible sur la cave, l'ampoule brûle l'escalier ; la tirette, en haut de l'escalier, la coupe. L'ordre est logique : on l'apprend au premier essai (l'ampoule s'allume sur le joueur, un plan montre sa tirette) ; on s'en sert au second (la tirette d'abord, en descendant dans le noir, puis le fusible). *À valider :* tourner la lampe ou la botte évitent encore ce deuxième aller-retour ; les retirer le rendrait obligatoire.

*Le piège qui renforce la leçon.* Porter la lampe, c'est porter une lumière allumée : l'ombre brûle et redevient flaque.

*Les choix du fusible.*
- **Sur le salon** (le chemin prévu) : le salon s'allume, mais son ventilateur tourne et sa télé marche. Voir Salon.
- **Sur la cave** : la cave s'allume sur le joueur, sauf le coin du tableau, à l'abri derrière le ballon d'eau chaude. C'est une erreur sans danger, qui apprend la règle.
- **Remis sur la cuisine** : on revient à l'état de départ. Tout est réversible.

*Ordre des appuis (22/12).* Premier appui : la cave (l'erreur sans danger) ; deuxième : le salon (la solution) ; troisième : retour à la cuisine.

*Pas de blocage possible.* Le coin du tableau reste toujours dans le noir, et on peut toujours déplacer le fusible.

*Ce que ça apprend :*
- un seul fusible, donc **choisir, c'est renoncer** ;
- un circuit relie plusieurs endroits, donc **agir ici change là-bas** ;
- la lumière qu'on crée peut aussi aider (le ventilateur).

**Salon : le ventilateur et la télé**

**Décidé.**

*Son rôle.* Au premier passage, fausse piste : on y entre du hall, tout est noir, et la lumière de la cuisine, par l'arche, barre le chemin (voir Storyboard, 3 bis). Ensuite, on y entre par l'arche, depuis la cuisine éteinte. Le fusible est sur le salon : le lustre est allumé, le ventilateur tourne et la télé marche. Le but est la porte du hall. L'idée neuve : une ombre qui bouge, et une lumière dont l'intensité dépend de l'image.

*Les lumières.*
- **Le lustre, juste au-dessus des pales du ventilateur.** Une lumière très proche d'un objet en agrandit énormément l'ombre : les pales projettent des ombres géantes qui balaient toute la pièce, comme un phare à l'envers. Entre deux pales, le sol est éclairé : rester sur place, c'est brûler par à-coups.
- **La télé.** Sa lumière part du meuble télé, presque au ras du sol : elle est rasante et fait de longues ombres. Son intensité et sa couleur suivent l'image.

*Les chaînes.* Le joueur zappe avec la télécommande, posée sur l'accoudoir du canapé : la flaque appuie sur le bouton avec un pseudopode, et chaque appui passe à la chaîne suivante.

| Chaîne | Image | Lumière |
|---|---|---|
| Film de nuit | scène sombre | faible, bleutée |
| Météo | l'œil de la tempête au-dessus de la forêt | moyenne |
| Dessin animé | couleurs vives | moyenne, colorée, change un peu |
| Neige | parasites blancs | très forte, blanche |

Ordre du zapping (**changé le 22/12**) : film → météo → dessin animé → neige. La météo vient avant la neige, la solution : on voit forcément l'œil en zappant.

*Le point de reprise après le zapping (22/12).* En neige, la télé brûle toute la bande entre l'arche et le canapé : mourir ramenait à l'arche, en pleine lumière, et l'on était coincé. Dès qu'on a zappé, une mort ramène sous le canapé, dans le noir (`salon.gd`, `noter_reprise`, vérifié par `test_salon`).

La chaîne météo rappelle l'objectif principal, sans un mot.

*Deux règles de « s'étirer », précisées ici.*
- **Sur une ombre qui bouge**, tant qu'on maintient la touche, l'ombre reste fondue et se laisse porter. On relâche pour en sortir ; si l'endroit est éclairé, elle s'arrête au dernier point sûr.
- **« S'étirer » suit l'ombre portée de la lumière qui domine.** Avec une télé faible, le lustre écrase tout et l'ombre du canapé disparaît. Avec une télé forte, l'ombre du canapé est longue et nette, mais tout le reste brûle. Plus de lumière, c'est un chemin plus long, mais plus de danger.
- **Décidé (16/12) : seule la lumière qui domine arrête le glissement.** La flaque suit l'ombre de la lumière qui domine même là où une autre lumière éclaire : elle y brûle, mais vite (5 fois plus vite qu'à pied). Sans cette règle, la neige ne servait à rien : une lumière ne fait qu'ajouter de la clarté, et tout chemin sombre que la glissade prend, on peut le faire à pied.

*Le salon lui-même (plan et lumières faits, 16/12).* Une grande pièce de 7 × 5 m, plafond à 2,6 m. On arrive par l'arche de la cuisine, dans le mur droit, à l'ombre d'un fauteuil. La télé est sur son meuble contre le même mur, l'écran vers le canapé, posé au milieu de la pièce ; derrière le canapé, dans le mur gauche, la porte du hall. Au fond, la bibliothèque et la baie. Le ventilateur était au milieu du plafond (plan refait pour le jeu, voir plus bas) : le lustre, une ampoule dans un globe, pend sous le moteur, 20 cm au-dessus des cinq pales ; l'ombre d'une pale est onze fois plus grande qu'elle, une bande de 1,6 m de large qui tourne (0,25 tour par seconde). Entre deux pales, le sol reçoit 0,3 à 1,2 (le plus fort juste sous le lustre), dans leur ombre 0. Le canapé a une jupe devant (la télé, rasante, n'y entre pas) et un jour de 8 cm derrière et sur les côtés : la flaque s'y glisse, dans le noir total. Fusible sur la cuisine, le salon est éteint et la lumière de la cuisine entre par l'arche ; sur la cave, tout est noir. *À valider :* la place du ventilateur (près de la porte) et l'étape « se laisser porter », qui a disparu avec le nouveau plan.

*La télécommande et les chaînes (faites, 16/12).* La télécommande est sur l'accoudoir côté arche. La flaque l'atteint de dessous le canapé, au bout, contre l'accoudoir : elle y tend un pseudopode, sans quitter le noir total. Chaque appui passe à la chaîne suivante : film de nuit (au départ), dessin animé, neige, météo, puis de nouveau le film. L'écran montre l'image de la chaîne, sans un mot (une rue sous la lune ; un petit personnage rond sous le soleil ; des parasites qui grouillent ; la spirale de la tempête et son œil au-dessus de la forêt). La lumière de la télé suit : 0,6 bleutée pour le film, 3 pour le dessin animé (ses couleurs changent) et la météo, 18 pour la neige (elle tremble un peu). Avec la neige seulement, la télé domine le lustre derrière le canapé et jusqu'à la porte : c'est l'ombre du canapé par la télé que « s'étirer » suivra. Devant la télé, la neige brûle très fort.

*Le déroulé.*
1. **Observer** depuis l'arche : les pales balaient la pièce, la télé passe le film de nuit.
2. **Aller au canapé** dans le noir de l'est de la pièce, puis se glisser dessous par le côté, en noir total.
3. **Zapper** depuis l'accoudoir : film de nuit, dessin animé, météo (le lustre domine : « s'étirer » part vers la télé), neige (la télé domine : l'ombre du canapé file jusqu'à la porte du hall).
4. **Sortir** : avec la neige, s'étirer le long de l'ombre du canapé, sous le lustre, jusque sous la porte. On y laisse près de la moitié de son encre ; à pied, on meurt avant la porte.

*Le jeu (plan refait, 16/12).* Les simulations du premier plan montraient qu'on atteignait la porte sans la neige, par l'ombre des pales. Le plan est refait pour que la neige soit obligatoire :
- **Le ventilateur** est entre le canapé et la porte du hall (1,25 m du mur gauche). Les pales commencent à 24 cm de l'axe : autour du lustre, sur 2,6 m, aucune pale ne fait d'ombre. Du canapé à la porte, le lustre (baissé à 1,5) donne 0,7 à 0,9, sans relâche : à pied, on meurt, d'où qu'on vienne (du canapé, ou le long des placards depuis l'ombre des pales).
- **La porte du hall** est au fond d'un renfoncement de 45 cm, entre deux placards encastrés du sol au plafond. Le bout de l'ombre du canapé (le point le plus loin de la télé) est donc dans le renfoncement, et la sortie déborde jusqu'au seuil : la flaque qui y arrive passe sous la porte.
- **Le canapé** est à 2,35 m du mur, dos à la porte, tout près du lustre : sous le canapé, le lustre domine les chaînes faibles (0,6 à 0,7 contre 0,2 à 0,3), et la neige le domine (1,3 à 1,7).
- **L'étape « se laisser porter par une pale »** n'y est plus : l'est de la pièce est sombre, on va au canapé sans danger.

*L'embellissement (fait, 16/12).* Canapé de velours rouge sombre, coussins arrondis, plaid de laine à carreaux sur l'accoudoir côté couloir ; tapis à médaillon entre le canapé et la télé ; par la baie, la nuit d'orage, les arbres couchés par le vent et la pluie (une image qui brille, elle n'éclaire rien), entre deux rideaux sur leur tringle ; au-dessus de la télé, un tableau : un phare sous l'orage, dont le faisceau balaie la mer, comme le lustre à travers ses pales. Les ombres du lustre sont nettes, comme l'ombre les ressent. Rien n'a été posé sur le sol entre le canapé et la porte : le jeu n'a pas changé.

*Ce que ça apprend.* Choisir l'intensité d'une lumière, avec son prix : la lumière qui domine décide où va l'ombre.

**Palier, escalier et hall : la pièce où l'on revient trois fois**

**Décidé.**

*Premier passage : découvrir le mur* (environ 1 min).
- On arrive du palier, juste après la cinématique, qui a déjà cadré la porte d'entrée et la bande de lumière dessous.
- **Les bandes de lune.** La fenêtre du palier éclaire l'escalier ; les barreaux de la rampe découpent la lumière en bandes d'ombre sur les marches. On descend en restant dans les bandes.
- En bas, sans danger, on découvre :
  - **la porte d'entrée** et la bande de lumière du perron dessous ; en s'approchant, on sent la brûlure monter ;
  - **l'interrupteur près de la porte** : la flaque l'actionne et rien ne se passe. La lampe du perron a un détecteur de nuit et reste allumée quoi qu'on fasse. Le joueur voit seulement que ça ne marche pas ;
  - **le câble** qui part de l'interrupteur et longe la plinthe vers le mur de la cuisine ;
  - **la bande de lumière sous la porte du salon**, la cuisine allumée derrière ;
  - **le tuyau apparent** qui sort du mur de la cuisine et monte à l'étage, avec un glouglou ;
  - **la lampe de secours**, branchée près de la porte, avec sa petite diode verte de charge. Elle passe presque inaperçue : c'est voulu.
- Ce qui guide vers la suite : le glouglou du tuyau, et l'ombre qui se penche vers l'escalier.

*Deuxième passage : remonter* (environ 15 s). Un simple trajet jusqu'à la salle de bain, par les bandes de lune. On repasse devant la porte d'entrée sans rien pouvoir y faire : ça rappelle le but.

*Troisième passage : la lampe de secours* (environ 1 min 15).
- On arrive par la porte du salon, dans l'ombre. Le perron est éteint, mais la lampe de secours, posée au sol près de la porte, éclaire la porte d'entrée d'un faisceau rasant. Toutes les ombres du hall sont devenues immenses : bottes, portemanteau, pilier de l'escalier.
- **Trois solutions, toutes valables :**
  1. **La tourner vers le mur** : en forme humaine, depuis l'arrière de la lampe (dans son ombre), on la pousse pour la faire pivoter.
  2. **La rebrancher sur le circuit du salon** : la lampe est sur un socle de recharge relié par un fil à la prise près de la porte (circuit cuisine, coupé). On débranche la fiche et on la rebranche sur la prise au pied de l'escalier (circuit salon, alimenté) : la lampe se recharge et s'éteint. Les deux prises sont dans l'ombre de la lampe, et le fil est assez long.
  3. **« S'étirer »** : on pousse une botte dans le faisceau, son ombre géante couvre la porte, et on glisse le long de cette ombre jusque sous la porte.
- **Le piège :** prendre la lampe pour la porter, c'est se mettre dans son faisceau : l'ombre brûle et redevient flaque.
- **La sortie :** on glisse sous la porte d'entrée, vers le jardin.

*Les points de noir total du hall* (pour prendre forme humaine) : le placard sous l'escalier, porte entrouverte ; et, une fois la lampe de secours allumée, l'arrière de la lampe, dans son ombre propre.

*Le hall lui-même (plan et lumières faits, 16/12).* Une pièce de 6,4 × 6 m sur deux niveaux : le hall au sol, le palier en mezzanine à 2,8 m (plafond à 5,3 m), le long du mur du fond. La porte du salon est dans le mur gauche (on arrive dans l'ombre) ; au fond, sous le palier, la porte d'entrée, une vitre givrée en haut et un jour de 6 cm dessous, comme les autres portes. L'escalier monte le long du mur droit, quatorze marches de 0,2 m (un saut de flaque chacune) ; dessous, le placard, porte entrouverte : le noir total. Sur le palier, la fenêtre (au-dessus de la porte d'entrée) et trois portes, pour l'instant en décor : chambre, parents, salle de bain.
- **La lune** entre par la fenêtre du palier et passe entre les barreaux de la balustrade, des planches plates de 7 cm (plus larges que la flaque) : des bandes au pied de l'escalier et sur les premières marches, 0,1 à 0,25 dans la lumière, 0 dans l'ombre.
- **Fusible sur la cuisine** : le perron, derrière la porte, éclaire par la vitre une tache devant la porte qui tue sur le coup (14) ; un fil de lumière passe sous la porte d'entrée et sous celle du salon (la cuisine derrière). Le point d'arrivée reçoit un peu de ce fil (0,1).
- **Fusible sur le salon ou la cave** : le perron et la cuisine sont éteints ; la lampe de secours s'allume (sa diode de charge s'éteint). Posée au sol à droite de la porte, sur son socle, elle vise le seuil : 0,8 devant la porte, beaucoup plus contre elle. Derrière elle et aux deux prises (près de la porte, au pied de l'escalier), l'ombre.
- Les bottes sont posées hors du faisceau, pour la solution « s'étirer » du troisième passage (on en pousse une dedans).
- *À valider au jeu* : la largeur des bandes de lune, le peu de lumière au point d'arrivée quand la cuisine est allumée.

*Le jeu du troisième passage (fait, 16/12).*
- **La lampe tue à pied.** Plus forte (60) et visée sur le côté gauche du bas de la porte : de la gauche (le portemanteau) comme de la droite, la flaque meurt avant d'arriver dessous.
- **La tourner** : en forme humaine, derrière la lampe (le noir total, dans son ombre), E la fait pivoter vers le mur du fond. Son faisceau n'éclaire plus qu'un bout de mur à côté d'elle : la porte et son approche sont noires.
- **La rebrancher** : en forme humaine, E à la prise près de la porte la débranche (elle brille toujours, sur sa batterie, la fiche dans la main) ; on traverse le hall dans l'ombre jusqu'à la prise du flanc de l'escalier (déplacée à 2,2 m du mur de la caméra : plus près, la lune touchait l'ombre debout et la remettait en flaque) ; E la branche. Fusible sur le salon : cette prise (circuit de la cave, depuis le 22/12) n'a pas de courant, elle brille toujours ; fusible sur la cave : elle charge et s'éteint.
- **La botte** : en forme humaine, on saisit une botte (A) par sa gauche, à l'opposé de la lampe, et on la tire vers le mur du fond, en restant dans son ombre ; à mi-chemin, la lampe étant de biais, on la lâche pour se replacer derrière elle (vue de la lampe) avant de finir. Contre le mur, entre la lampe et la porte, son ombre géante file sous la porte ; en flaque, on s'y étire jusque dessous (on arrive avec presque toute son encre). Trop loin du mur, l'ombre longe le mur à gauche de la porte et l'étirement y mène.
- **La sortie** couvre toute la dalle du perron : en s'étirant, la flaque passe sous la porte en biais.
- *Pas fait* : le piège « prendre la lampe » (elle ne se déplace pas).

*Le premier et le deuxième passages (faits, 17/12).*
- **L'arrivée** : de la chambre, sous sa porte, sur le palier (`Entree_Chambre`). Le fusible est sur la cuisine : le perron brûle devant la porte d'entrée, un fil de lumière passe sous celle du salon. La caméra du hall montre tout cela dès l'arrivée.
- **Descendre** : le long du mur du fond, le palier est à l'ombre (la lune n'en touche que le milieu) ; l'escalier aussi, au milieu des marches ; la lune fait ses bandes au pied de l'escalier. Un premier passage doux, comme prévu (« sans danger »).
- **Remonter** : d'un saut par marche, en flaque (son saut monte à 0,22 m, une marche fait 0,2). Les nez de marche et le tapis n'ont plus de collision : avec eux, une marche faisait 0,208 m et la flaque, collée à la contremarche, se cognait au nez en sautant.
- **La salle de bain** : sa porte, percée dans le mur droit, a un jour dessous ; elle mène à la salle de bain (17/12), et l'on en revient devant elle.
- **L'interrupteur du perron** (décidé le 17/12 : la touche indique l'action) : il reste à 1,05 m ; au pied du mur, la touche E s'affiche à sa hauteur, la flaque y tend un pseudopode (debout, l'ombre tend le bras), clic, et le perron reste allumé. Le pied du mur ne brûle pas.

*La cinématique du palier (faite, 17/12).* La première fois qu'on arrive de la chambre, 8,8 s, l'ombre attend :
1. au ras du palier, derrière l'ombre, la fenêtre et sa nuit peinte ;
2. un éclair (trait de foudre, tonnerre) révèle l'œil de la tempête : le ciel du jardin (`tempete_vitre.gdshader`) prend la place de la vitre peinte, entre les croisillons. La fenêtre le montre ensuite toujours : le repère permanent prévu (« chaque fenêtre laisse voir l'œil ») ;
3. la caméra s'approche de l'œil, en restant sur le palier (au-delà, elle traverserait la balustrade) ;
4. elle descend cadrer, sous le palier, la porte d'entrée et le perron qui brûle dessous, puis revient au jeu.
- L'éclair n'éclaire pas la pièce : ce n'est que l'image dans la fenêtre (une lumière hors du groupe ne doit pas éclairer le sol, et une vraie lumière brûlerait l'ombre).
- *Pas fait*, du déroulé proposé : l'ombre collée à la vitre (la silhouette dans l'œil est abandonnée : l'œil reste ambigu) (la fenêtre est à 50 cm au-dessus du plancher du palier).

**Jardin : l'examen**

*Repris le 24/12 : l'éclair ne brûle plus, le rythme et la touche ont changé. Voir `docs/refonte_maison.md`.*

**Décidé.**

*Son rôle.* La sortie vers la forêt, de la porte d'entrée au portillon au bout de l'allée. C'est l'examen de la maison : il combine tout, sans rien apprendre de neuf, sauf une idée finale. Il remplace le jardin actuel (la traînée lumineuse d'abri en abri) ; on réutilise ce qui sert, comme les éclairs.

*Les lumières.*
- **Le projecteur à détecteur de présence**, sur la façade, tourné vers le jardin. Il fonctionne à l'énergie solaire et ne dépend d'aucun circuit : **dehors, la maison ne commande plus la lumière**, le fusible n'y peut rien. C'est l'idée finale.
  - L'ombre ne le déclenche pas, mais une branche agitée par le vent, si. Il s'allume par rafales régulières (lisibles), environ 3 secondes à chaque fois.
  - En hauteur et en biais, il projette des ombres très longues vers la forêt : balançoire, brouette, nain de jardin, haie.
- **Les éclairs**, ici dangereux : pendant l'éclat, tout ce qui est à découvert brûle. Seules les ombres des objets protègent.
- **La pluie** : seulement visuelle.

*Le dilemme final.* La lumière qui menace est aussi celle qui ouvre le chemin : quand le projecteur s'allume, la pelouse brûle, mais les ombres longues se tendent vers le portillon.

*Le déroulé.*
1. Sortir sous la porte et s'abriter sous le banc du perron, en noir total.
2. Observer : la branche bouge, le projecteur s'allume, les ombres s'étirent vers le portillon ; il s'éteint ; un éclair frappe.
3. Enchaîner : à chaque allumage, glisser d'une ombre à l'autre (balançoire, brouette, haie), puis attendre la rafale suivante dans un abri en noir total (sous la brouette). Pendant les éclairs, rester dans les ombres.
4. Glisser sous le portillon : la forêt prend le relais. Dernier plan : l'œil de la tempête, plus proche.

*Ce que ça combine.* Pénombre et noir total, s'étirer et enchaîner, lire un rythme (la branche, les éclairs), et une lumière dangereuse qui ouvre aussi le chemin.

*Réalisé : plan, lumières et jeu (16/12).* Nouveau jardin, dans son propre repère (`tools/blender/jardin.py`, `scripts/pieces/jardin.gd`, `tests/test_jardin.gd`) ; l'ancien (la traînée, la maison en L) est remplacé.
- **La caméra, en travelling** (façon Little Nightmares) : de côté, à gauche du jardin, elle glisse sur un rail le long de l'allée en suivant l'ombre (`FixedCamera.rail_moves_aim` : le point visé glisse avec elle). La maison est au bord droit du plan, le portillon à gauche ; la façade est donc un vrai mur, visible.
- **Le plan** : la porte d'entrée au milieu de la façade, le perron, le banc à droite de la porte ; la brouette renversée à 2,5 m ; le portique de la balançoire, en bois, juste derrière (un de ses pieds dans l'ombre de la brouette) ; la niche du chien, sur pieds, près du portillon ; le nain et la haie à droite, loin du passage ; l'arbre et sa branche près du projecteur. Derrière la clôture, une bande d'herbe (la sortie, sur toute la largeur), puis un fossé de 15 cm au bord de la forêt.
- **Le rythme**, un cycle de 14 s : la rafale rabat la branche, le projecteur s'allume 4,5 s ; le noir ; à 10 s, deux lueurs d'annonce puis deux éclats ; le noir. On arrive juste après une rafale.
- **Les lumières** : le projecteur (4,2 m de haut, à droite de la porte) brûle toute la pelouse découverte (2,3 à 2,5) ; l'éclair (depuis la forêt, haut) aussi (5,5) ; entre deux, le noir. La lampe du perron est éteinte (fusible sur le salon).
- **Les abris en noir total**, projecteur et éclair : sous le banc (un banc-coffre, une planche devant, un jour dessous), sous la brouette, dans la niche (jour de 10 cm sous les parois).
- **La solution** (jouée par le test, avec les vraies touches) :
  1. dans le noir, de la porte jusque sous la brouette (le banc, en chemin, si l'on hésite) ;
  2. l'éclair passe ; au projecteur, on s'étire : de l'ombre de la brouette, le long de celle d'un montant du portique, jusqu'au bout de celle de la poutre, devant la niche ;
  3. le projecteur éteint, à pied jusqu'à la niche avant l'éclair ;
  4. l'éclair passe ; au projecteur, on s'étire de l'ombre de la niche sous le portillon : sorti.
- **L'échec** : tout droit de la porte au portillon, on brûle (projecteur ou éclair).
- **Dehors, l'ombre retrouve sa taille** : 0,225 avec la goutte de la cuisine ; elle marche à 0,58 m/s, d'où des noirs de 6 s et des abris à 2,5 m au plus. Le jour sous le portillon fait 10 cm.
- *Choix pris en le réglant* :
  - les montants de la balançoire sont des poteaux de 14 cm : l'ombre d'un tube de 8 cm était trop fine pour s'y étirer (changé le 24/12 : des tubes de 4,4 cm, exprès trop fins pour la flaque ; 3,2 cm le 25/12) ;
  - entre la brouette et la niche, aucune ombre où se poser (25/12) : pas d'objet à moins de 4,5 m de la brouette qui fasse un relais, sinon on se passe d'elle. D'où l'arbre contre la palissade, les sièges de chant et le ballon à l'écart. La clôture est pleine au pied, sauf au portillon (`gruge_jardin.gd` le vérifie) ;
  - la haie et l'ombre des piquets : derrière la clôture, elles faisaient une grande zone d'ombre que « s'étirer » explorait en entier (3,7 s avant de partir) ; la haie est passée à droite, et le fossé arrête l'exploration (0,9 s).

*Réalisé : embellissement (16/12).* Décor seulement, les formes qui jouent (banc, brouette, portique, niche, clôture, portillon) sont inchangées :
- textures Poly Haven, assombries pour la nuit : pelouse, pas japonais en pierre moussue, sol de forêt, écorce, tuiles, brouette rouillée, bois brut, clôture en planches peintes ;
- la façade, moins blanche sous l'éclair : fenêtres sombres à volets ouverts, gouttière et descente ;
- un toit de niche posé sur ses pignons ; un nain peint (manteau, barbe, visage) ; l'arbre et la lisière en plusieurs masses de feuillage, deux verts, des buissons devant les troncs ;
- la vitre du projecteur luit quand il s'allume ; la pluie est éclairée : on la voit dans le faisceau et sous l'éclair, à peine dans le noir.
- *Écarté* : des flaques sur la pelouse ; des taches sombres au sol se lisent comme des ombres, donc comme des abris.

*Réalisé : la fin de la démo (17/12).* La forêt n'est pas encore faite : sous le portillon, la démo se termine, sans texte (`scripts/levels/fin_demo.gd`, lancé par `test_level.gd` quand une sortie mène à une pièce qui n'existe pas).
- **Plan 1** (4,5 s) : l'ombre s'arrête, le HUD s'efface ; la caméra quitte le cadrage du jeu, monte un peu et lève les yeux vers la forêt. L'œil de la tempête luit entre les arbres. Noir.
- **Plan 2** (7 s) : l'œil de la tempête, de face, qui se rapproche lentement (le « dernier plan » du déroulé). La caméra est face au ciel (de biais, on en verrait le bord) ; elle ne dessine que les 3 derniers mètres avant le ciel, sinon les cimes coupées de la lisière flotteraient devant l'œil. L'orage s'éloigne, fondu au noir.
- **Puis** la démo repart du début : le monde est remis à zéro, la chambre et son intro.
- *À revoir avec la forêt* : quand elle existera, la sortie y mènera d'elle-même, et ce plan servira de raccord ou disparaîtra.

### Ce que le joueur apprend, dans l'ordre

- **Avec la lumière :** se cacher (chambre), troubler une lumière réfléchie (buée), suivre la lumière pour s'orienter (canalisations), jouer d'une lumière rasante (frigo), déplacer le courant et en payer le prix (fusible), lire une lumière qui bouge et choisir une intensité (ventilateur, télé), neutraliser une lumière de trois façons (lampe de secours), une lumière dangereuse qui ouvre le chemin (projecteur).
- **En se déplaçant :** marcher, sauter, se glisser sous le tapis, appuyer, pousser, couler dans les tuyaux, s'étirer, enchaîner, se laisser porter, débrancher et rebrancher.

## Budget de temps

Estimations pour un joueur qui découvre (souvent une fois et demie le temps de celui qui connaît la solution). Le dépassement d'environ 3 minutes est accepté. **Décidé.**

| Étape | Contenu | Estimation |
|---|---|---|
| Prologue | la tempête emporte l'enfant (existant) | 1 min |
| Chambre | îlots d'ombre, lampe renversée | 2 min 30 |
| Palier | cinématique de l'œil et de la sortie | 30 s |
| Escalier et hall | les bandes de lune, découvrir le mur du perron, le câble, le tuyau | 1 min |
| Salle de bain | la buée | 1 min 45 |
| Canalisations | 2 ou 3 embranchements | 45 s |
| Cuisine | hotte, obtenir et apprendre « s'étirer », tabouret | 2 min 45 |
| Cave | le fusible et ses choix | 2 min 30 |
| Salon | le ventilateur et la télé | 2 min |
| Hall | la lampe de secours | 1 min 15 |
| Jardin | sortir sous les éclairs | 2 min |
| **Total** | | **environ 18 min** |

Si les essais en jeu montrent que c'est trop long, les coupes possibles, dans l'ordre : réduire l'énigme du frigo, faire du jardin une simple sortie, retirer un îlot d'ombre de la chambre.

## Idées pour plus tard (hors de la maison)

- **Déplacer des miroirs** pour diriger la lumière. Idée venue de la salle de bain, à garder pour un niveau après la maison.

## Questions ouvertes

1. Les durées de l'aide de l'ombre (45 s et 2 min), à régler en jouant.

*L'embellissement du hall (fait, 16/12).* Rien de neuf au sol sur le chemin du jeu, et le test du hall le vérifie toujours.
- **L'entrée** : des bottes de pluie (tige ronde, pied plein, semelle), le portemanteau avec trois patères, un manteau à carreaux et un caban, un chapeau sur la boule ; un paillasson en coco (un plan, sans collision).
- **Le palier** : par la fenêtre, la nuit sur la forêt, la lune cachée au-dessus du cadre qui éclaire le bord des nuages (c'est d'elle que vient la lumière de la balustrade).
- **Les murs** : trois photos de famille le long de l'escalier, sans personne dessus (la mer au phare, la maison sous la neige, la forêt) ; contre le mur gauche, une console avec un vide-poche, des clés et un miroir (un verre gris : aucun reflet n'est calculé).
