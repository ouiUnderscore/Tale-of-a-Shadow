# Où on en est, ce qui reste à faire

Mis à jour le 26 décembre 2026, branche `feat-monde`.

## Refonte du level design (23/12)
Le parcours de la maison est repris de zéro (`docs/refonte_maison.md`), et **les nouvelles pièces sont dans le jeu** : chambre → maison refaite (étage, hall, salle de bain) → tuyau → cuisine → maison refaite (cave, salon, hall) → jardin. F5 joue ce parcours d'un bout à l'autre.

- [ ] Cinquante améliorations, une par une (plan du 29/12) : on garde ou on retire après chacune. Gardées : le chronomètre (`tools/tests/mesure_vitesse.sh`), la limite d'images (30, 60, libre), la pause automatique quand on quitte la fenêtre, R qui attend la fin d'une scène, la touche grisée lisible, les dessins qui s'accélèrent quand on appuie, le morceau de la cuisine qui bat comme un cœur, ses yeux qui restent au bord de l'image, les dessins de la chambre à jour, elle s'affine pour passer sous la porte de la chambre, le rond quand elle s'étire, le geste pour saisir et pour lâcher un objet, le côté brûlé qui se rétracte, elle s'ébroue après une grosse brûlure, elle sursaute au tonnerre, la porte du frigo rangée, la poignée du frigo en hauteur, la tache de lune de la salle de bain, le haut du mur de la cave sans pointillé, le halo plus doux, l'encre qui la quitte quand elle brûle, les yeux qui dorment dans les ronds vides, sa démarche quand elle est à bout d'encre, les boutons de la manette à l'écran, le réglage de luminosité, les vibrations de la manette, les éclairs doux, le carnet des dessins, la manette dessinée dans les réglages. Retirées, car elles ne feraient rien gagner : le capteur de lumière, les réglages de la carte, les ombres de la chambre. Refusée, à ne pas reproposer : les objets qui basculent quand elle les touche.
- [ ] À revoir en jouant (gardées les 29 et 30/12 sur image, sans le PC) : les gouttes d'encre quand elle brûle, au salon ; le halo, plus pâle dans la cave ; le frigo et ses longs bras ; le sursaut au tonnerre ; elle s'ébroue ; les yeux des ronds vides, au morceau de la cuisine ; sa démarche quand elle est à bout ; et, avec une vraie manette, les vibrations et les boutons à l'écran.
- [ ] Faire essayer la démo à quelqu'un qui ne l'a jamais vue, sans l'aider : une page à imprimer, `docs/fiche_essai.pdf` (source : `fiche_essai.html`).
- [ ] La chambre après l'agent joueur (28/12, faite, à essayer ; `docs/screens/2026-12-28_chambre_lampe_et_ombre_avant_apres.jpg`) : on ne sort plus sans renverser les livres (`test_chambre` marche depuis cinq abris) ; plus de prise ; la pile vacille, les tiroirs prennent un peu de lune, l'ombre pense à la lampe puis aux livres ; elle reste noire sous la lampe, et l'on voit ses yeux derrière un meuble et sous le tapis. À écouter : le bruit de la pile qui vacille (celui des livres qui glissent, tout bas).
- [ ] La chambre après le deuxième passage de l'agent joueur (29/12, faite, à essayer ; `docs/screens/2026-12-29_chambre_retour_et_noir_avant_apres.jpg`) : cube et poubelle plus près du bureau, lampe un peu plus douce, l'on revient sous le bureau quand on meurt après être entré dans son ombre, et la flaque coule autour des pieds de meubles.
- [ ] Les tiroirs du bureau en escalier (29/12, faits, à essayer ; `docs/screens/2026-12-29_chambre_tiroirs_avant_apres.jpg`) : ouverts de 26, 17 et 8 cm, avec du linge clair ; coffre à jouets et ours avancés de 25 cm ; le dessin des livres vient au bout de 3 minutes. Les feuilles des dessins montrent encore les anciens tiroirs. L'agent joueur est sorti seul, sans dessin (29/12, 59 actions, une mort) ; à confirmer avec une vraie personne.
- [ ] Sous le tapis (29/12, fait, à essayer ; `docs/screens/2026-12-29_chambre_sous_le_tapis_avant_apres.jpg`) : son noir traverse le tissu et ses yeux se plissent, pour qu'on comprenne qu'elle est à l'abri. Le tapis est vert à bandes claires : on voyait mal qu'il y en avait un. Les feuilles des dessins et la bande-annonce montrent encore l'ancien tapis.
- [ ] Les réglages écrivent « ??? » pour A et C tant que le jeu ne les a pas montrés (29/12, fait, à essayer) ; debout derrière le coffre à jouets, on voit ses yeux (`docs/screens/2026-12-29_chambre_derriere_le_coffre_avant_apres.jpg`), mais tout au bord droit de l'écran, un seul.
- [x] Le palier de la cave (28/12, vu par l'agent joueur) : dans le coin du mur du fond, on s'étirait sous la porte de la cuisine et on sortait de la maison ; de l'autre côté, sous celle du hall, et l'énigme du verrou sautait. Le perron allumé dehors passait pour le bord d'une ombre : une lumière derrière un mur ne compte plus, dans toutes les pièces. Vérifié par `test_cave_refonte`.
- [x] « Choisir une pièce », salle de bain, et la touche 3 (28/12) : l'eau y est déjà venue, le robinet d'eau chaude répond. Vérifié par `test_monde`.
- [x] L'agent joueur : abandonné le 29/12 et retiré du dépôt, il ne réagit pas assez comme une vraie personne. Ce qu'il a apporté, et pourquoi on l'arrête : `docs/agent_joueur.md`. Pour savoir si l'on comprend : un essai avec une vraie personne et `docs/fiche_essai.pdf`.
- [ ] À regarder avec une vraie personne (28/12) : l'eau du hall (jusqu'au pied de l'escalier, pas plus haut), les dessins qui bloquent les touches une dizaine de secondes, A sur un objet (le mot « Déplacer » suffit-il ?).
- [ ] Le mot de l'action à côté de chaque touche (28/12, à essayer) : « E Ouvrir », « A Déplacer » puis « Lâcher », « F Se redresser » (`docs/screens/2026-12-28_cuisine_touches_et_actions.jpg`).
- [ ] Une touche grisée répond (27/12, à essayer) : elle tremble, l'ombre fait non de la tête, et la touche qui manque bat (`docs/screens/2026-12-27_cuisine_touche_grisee.jpg`).
- [ ] Cuisine, vu par l'agent joueur : le morceau bleu du buffet se prend pour l'ombre elle-même.
- [ ] Cuisine, vu par le singe (29/12, déjà là avant) : elle peut rester étirée une fois C relâchée. À rejouer : `personnage.sh singe cuisine 3 40`, essai 4.
- [ ] Le jouer en entier, à la main, et dire ce qui ne va pas. Premier essai le 23/12, arrêté à la cuisine : refaits depuis, à réessayer : la porte d'entrée et la vanne (l'eau vient de nous), la buée, la cuisine (morceau à gagner, étirement d'apprentissage, seau du placard).
- [ ] Choisir à l'écoute le bruit du tuyau qui lâche (le plan n'a que le robinet), et ceux de l'eau et du tabouret.
- [ ] Ensuite seulement, supprimer les anciennes pièces (encore dans le dépôt, sous Maj+6 à 0) : scènes, scripts, tests, assets ; déménager d'abord ce que les nouvelles en reprennent (`salle_de_bain.gd`, `descente.gd`, `bras_robinet.gd`, builders, vues des fenêtres, chaînes de la télé) ; sortir les nouvelles de `prototypes/`.
- [ ] Retours du 24/12, dans cet ordre : salon et fusible (refaits, à essayer) ; l'arrivée d'eau (refaite : en flaque, on se hisse à la vanne, elle cède ; à essayer) ; la salle de bain (refaite : un petit miroir que la fuite voile ; à essayer) ; de la cuisine à la cave (refait : on voit d'où l'on sort ; à essayer) ; la cuisine (refaite : elle bute, réfléchit en trois dessins, essaie ; à essayer) ; le jardin (refait : où aller, une seule règle, la même touche ; à essayer).
- [ ] Retours du deuxième essai complet (24/12), dans cet ordre : « s'étirer » avec une seule touche et la main qui saisit par l'ombre (faits, à essayer dans la cuisine) ; le salon (fait, à essayer : l'ombre du fauteuil grimpe sur la bibliothèque, la main y monte et fait tomber l'antenne ; touche 7, puis sous la porte du salon) ; les dessins (faits, à essayer : douze feuilles à l'encre, le problème quand on bute, l'idée 75 s plus tard si l'on est encore bloqué) ; le jardin (fait, à essayer, touche 9 : décor refait, niche à l'endroit, pieds de balançoire trop fins pour passer sans s'étirer).
- [ ] Retours du troisième essai (24/12), dans cet ordre : le portemanteau (fait, à essayer) ; la flaque qui réfléchit façon cartoon (faite, à essayer) ; la télé, une chaîne = un besoin (faite, à essayer) ; le fusible, chaque position ouvre quelque chose (fait, à essayer : une lampe au sol de la cave monte l'ombre d'un poteau jusqu'au verrou).
- [ ] « S'étirer » doit être nécessaire et se voir : la cuisine est faite (le balai ; à essayer). Le jardin aussi (à pied, on y brûle ; à essayer). Reste à vérifier le salon.
- [x] Repartir par la bonde n'efface plus la maison : fusible, portes, antenne et meubles sont notés dans `Monde` (24/12).
- [ ] Chasse aux bugs du 24/12 (faite, à essayer) : lâcher l'étirement là où la flaque tient la laisse sur place ; livres tombés au salon, sans lesquels on mourait entre la malle et le fauteuil. Détail dans `docs/journal.md`.
- [ ] Retours d'Emilie (25/12) : trop lent dans les grandes pièces (fait, à essayer) ; deux zooms à la télé, un seul suffit (fait, à essayer) ; lui demander où il manque des indications, et où il y en a trop.
- [ ] Les robots qui cassent le jeu (`tools/tests/LISEZMOI.md`) : la gruge, le relou et moufles jouent la chambre, le hall, le salon, la cuisine et le jardin. Les raccourcis du jardin sont fermés (à essayer). Dans la chambre (29/12), la gruge sortait encore sans les livres, en longeant le mur de la fenêtre : fermé, les rideaux sont plus courts (`docs/screens/2026-12-29_chambre_rideaux_avant_apres.jpg`). L'insomnie a tourné une heure sans rien casser.
- [ ] Une ombre plus expressive (25/12), dans cet ordre : six humeurs dans toutes les pièces, avec la tête qui sort de la flaque (faites, à essayer) ; une réaction d'une à trois secondes et demie dans les huit grandes cinématiques (lampe, porte d'entrée, eau qui descend, buée, morceau, lampe de la cave, antenne, fin : faites, à essayer) ; ses petites manies quand on ne touche à rien (capuche, assise, ronds dans la flaque : faites, à essayer). La caméra s'approche après 15 s sans rien toucher (26/12, à essayer). Son nouveau corps, son écharpe et sa démarche (26/12, essayés). Elle sort de sa flaque en se hissant avec les mains, et sa tête de flaque est la même créature (26/12, à essayer). Détail dans `docs/refonte_maison.md`.
- [ ] Retours de l'audit vidéo du 24/12, dans cet ordre : le hall plus lisible (fait, à essayer) ; un dessin de la flaque qui coule dans la bonde et ressort au robinet (fait, à essayer) ; moins de halo au frigo (fait, à essayer) ; faire jouer quelqu'un qui n'a jamais vu le jeu ; le jardin (énigme et décor faits, à essayer) ; la fin (le corps en poussière file vers l'œil : fait, à essayer) ; les fenêtres (toutes faites, à essayer ; salon : le vrai jardin en trois plans ; palier fait : la forêt et l'œil de la tempête ; porte d'entrée faite : un verre martelé ; fenêtre de toit vue, rien à faire ; soupirail : la lampe du perron s'y voit) ; la cave, le vélo.
- [ ] La chambre (26/12) : la fenêtre garde sa nuit de pluie en jeu, l'enfant est refait en pyjama à oreilles, et la séparation aussi : toute la pièce vole, l'ombre lui prend la main, le temps s'arrête et l'éclair tranche le lien et ses bras, qui deviennent les quatre morceaux et filent sous la porte ; il sort par la fenêtre ouverte, qui claque derrière lui ; puis le plomb saute et la lumière de la fenêtre brûle sa main, et elle toute (faits, à essayer, avec le son). Choisir à l'écoute un bruit pour la coupure (pour l'instant, le tonnerre et la séparation) et un pour la fenêtre qui s'ouvre et claque (pour l'instant, le placard). Ensuite : refilmer les plans de la chambre dans la bande-annonce (le prologue dure environ 19 s de plus) ; proposer quelque chose pour le mur droit, vide et sombre, et pour mieux la voir sur le bureau ; peut-être donner des oreilles à l'enfant de poussière, à la fin du jardin.

Tout ce qui suit décrit l'ancien parcours, sauf la chambre et le jardin.

## Où on en est

**On repart vers des pièces séparées** (voir `docs/maison_tutoriel.md`) : la scène principale est de nouveau la chambre (`scenes/levels/chambre.tscn`). Passer sous une porte charge la pièce suivante (`ExitZone` → `Monde.passer`), avec un fondu au noir à la sortie et à l'arrivée ; on n'y voit donc jamais une pièce à travers une autre.

On construit la maison **pièce par pièce**, chacune finie avant la suivante. L'ancienne maison d'un seul bloc, en L (`maison.tscn`), et sa coque sont supprimées.

**La démo** (décidé le 16/12, raccord refait le 17/12 pour la cohérence) : chambre → palier et hall (premier et deuxième passages) → salle de bain (faite) → canalisations (faites, le 18/12) → cuisine (on sort du robinet de l'évier, en cinématique) → cave → salon → hall (troisième passage) → jardin. Le couloir, avec son passage par le mur, est supprimé ; `tools/blender/couloir.py` ne sert plus que de bibliothèque d'outils aux builders.

| Pièce | Scène | Où on en est |
|---|---|---|
| Chambre | `scenes/levels/chambre.tscn` | faite ; le mur droit est de nouveau visible |
| Cuisine | `scenes/levels/cuisine.tscn` | faite : plan, lumières, jeu, embellissement (voir `docs/maison_tutoriel.md`) |
| Cave | `scenes/levels/cave.tscn` | faite : plan, lumières, tableau et fusible, remontée de l'escalier, embellissement, murs |
| Salon | `scenes/levels/salon.tscn` | fait (plan, lumières, télécommande et chaînes, jeu, embellissement) |
| Salle de bain | `scenes/levels/salle_de_bain.tscn` | faite : plan, lumières, jeu, embellissement (faïence, tempête, vapeur) |
| Canalisations | `scenes/levels/canalisations.tscn` | faites : plan, lumières, jeu, embellissement, glouglou |
| Hall (palier, escalier, hall) | `scenes/levels/hall.tscn` | fait : plan, lumières, cinématique du palier, premier, deuxième et troisième passages, embellissement |
| Jardin (avant) | `scenes/levels/jardin.tscn` | fait : plan, lumières, jeu (caméra en travelling), embellissement |

**Salle de bain (faite) :** plan, caméras, lumières et jeu (17/12), embellissement (18/12). On arrive sous la porte du palier. La lune entre par une fenêtre de toit, au-dessus de l'alcôve du lavabo, et frappe le grand miroir du fond ; le reflet tombe en une bande vive (8 et plus, 0,8 m de large) en travers de toute l'entrée de l'alcôve. Le noir total est dans la baignoire, en niche, derrière le rideau tiré ; partout ailleurs, la pénombre. Le chemin est à 0,2 m par saut : la marche du bain (0,2, 0,4), le rebord (0,55), le fond (0,2) ; dans l'alcôve, le marchepied (0,2, 0,4), le tiroir ouvert (0,6), le plan (0,8), la vasque (0,68). Debout dans la baignoire, on ouvre l'eau chaude (E) : l'eau coule, la vapeur monte, le miroir s'embue et la bande pâlit en continu (5 s) jusqu'à la pénombre ; la douche reste ouverte. La bonde mène aux canalisations ; la porte, au palier.

**Canalisations (faites le 18/12) :** les tuyaux en coupe, de fonte, dans la maçonnerie, à la taille de la flaque (0,22 m de diamètre : on ne peut pas s'y redresser). On tombe de la bonde dans le tuyau du haut, dans le noir total. À droite, au bout, un cul-de-sac sous une grille d'où tombe la lune, froide (0,07, la pénombre). À gauche, la descente vers le tuyau du bas ; à gauche encore, un autre cul-de-sac sous une grille. À droite, la montée jusqu'au siphon de l'évier : le plafonnier chaud de la cuisine en tombe (0,06), et le ronron du frigo s'y entend (le son déjà choisi pour la cuisine, positionné). Ce filet ne paraît que si le fusible est sur la cuisine. On ressort par l'évier. Embellissement : le réseau modelé d'un bloc (tés percés, bouts bouchés, coudes arrondis), fonte rouillée avec des bagues boulonnées aux raccords, béton de la gaine, un fond d'eau qui reflète les filets, des gouttes de pluie qui tombent des grilles dans la lune. Dans les tuyaux, l'ombre prend la forme du tuyau : un boudin d'encre qui en remplit toute la section, couché, incliné dans la montée, debout dans les tuyaux verticaux, yeux et halo face caméra. On monte et on descend dans les tuyaux verticaux (haut, bas ; sans touche, l'encre reste accrochée) : on peut remonter par la descente. En haut, la crépine de la bonde, les barreaux des grilles (près de la lune, on brûle), le haut du siphon arrêtent (`ShadowController.en_tuyau`, `scripts/player/mode_tuyau.gd`). Reste : le glouglou (à choisir à l'écoute), le ralentissement de la flaque dans les montées.

**Cuisine (faite) :** on arrive des canalisations par le robinet de l'évier : la première fois, une cinématique (un bras d'encre sort du bec, ouvre le mitigeur, l'eau chasse le reste de l'ombre, qui tombe dans le bac) ; ensuite, elle sort tout de suite avec l'eau ; sur le plan, d'abri en abri, jusqu'à l'interrupteur de la hotte ; la hotte éteinte, on prend la goutte « s'étirer » derrière le faitout ; sous la table, en forme humaine, on pousse le tabouret haut entre la table et le buffet ; du bord de la table, on s'étire alors jusque sous la porte de la cave. Contourner le buffet à pied, ou passer par devant, tue : la suspension, basse et forte, et le frigo, plus fort, brûlent tout le sol découvert.

**Cave (en cours) :** on arrive sous la porte de la cuisine, sur le palier ; on descend (rampe à barreaux serrés, cloison sous l'escalier : pas de saut derrière le faisceau). Le perron, par un long soupirail, fait une bande qui brûle en travers de la cave ; la traverser à pied tue. Le ballon d'eau chaude y découpe son ombre, qui mène au coin du tableau, derrière lui : le seul noir total (de l'ampoule aussi). Le renvoi du faisceau, par le plafond, fait la pénombre ailleurs ; noir total aussi au pied de l'escalier, caché du renvoi par l'escalier (utile pour remonter en forme humaine). Au coin, on prend forme humaine, on monte les trois marches du marchepied (un saut par marche) et on déplace le fusible (E) : cuisine → salon → cave → cuisine.

**Socle technique (fait) :**
- **L'état de la maison** se garde d'une pièce à l'autre : `Monde.noter("piece/chose", valeur)` et `Monde.lire("piece/chose", défaut)`, sauvegardés avec le reste dans `user://monde.cfg` (fusible, lampes, portes…).
- **Fondu d'arrivée** dans chaque pièce (`test_level.duree_arrivee`, 0,8 s).
- **Aller à une pièce** (pour tester, depuis F5) : 1 la chambre, 2 la maison par la chambre, 3 la salle de bain, 4 le tuyau, 5 la cuisine, 6 la cave, 7 le hall de retour de la cave (verrou tiré, fusible sur le salon), 9 le jardin ; Maj + 1 à 5 les salles de test, Maj + 6 à 0 les anciennes pièces. On y arrive avec les pouvoirs qu'on aurait en jouant (`test_level.ARRIVEE`).
- **Pas de croissance dans la maison** (décidé le 16/12) : un morceau donne son pouvoir tout de suite, mais la taille ne revient qu'une fois sorti (`Monde.MAISON`, `Monde.facteur_taille`). Toutes les pièces de la maison sont réglées pour la flaque à l'échelle 0,2 ; avant, en jouant d'une traite, elle arrivait à 0,25 au salon et au hall.
- **« S'étirer »** (touche C, gâchette droite de la manette ; pouvoir `etirer` du Monde, `ShadowController.peut_etirer`) :
  - au bord de l'ombre portée de la lumière qui domine (la plus forte là où est la flaque, obstacles ignorés), la flaque s'y fond et glisse jusqu'au point de l'ombre le plus loin de la lumière ;
  - l'exploration (`scripts/player/chemin_ombre.gd`) avance toujours en s'éloignant de la lumière, droit ou en diagonale : les ombres qui se touchent s'enchaînent ;
  - étirée, la flaque n'est plus qu'un trait : la lumière est mesurée en ligne, dans le sens de l'ombre (`LightSensor.ligne`), donc une ombre fine la protège ;
  - seule la lumière qui domine arrête le glissement ; les autres ne l'arrêtent pas : la flaque brûle en les traversant, mais elle va 5 fois plus vite qu'à pied (règle du 16/12, pour le salon) ;
  - l'exploration couvre jusqu'à 25,6 m² d'ombre, quelle que soit la taille de la flaque (16 000 points à l'échelle 0,2) ;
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

**Tests :** les 18 suites de `tests/` passent (`test_demo` est la nouvelle).

## Ce qui reste à faire

### Suite du socle
- [x] La traversée complète de la démo (22/12, `test_demo`) : les douze arrivées dans l'ordre du jeu (chambre, palier, salon, palier, salle de bain, canalisations, cuisine, cave, cuisine, salon, hall, jardin), avec l'état qu'aurait le joueur (douche ouverte, « s'étirer », fusible sur le salon). À chaque arrivée : l'ombre est sur l'entrée, y survit sans perdre d'encre, les cinématiques du palier et du robinet ne se jouent qu'une fois, la sortie suivante existe et mène à une entrée qui existe ; seule la forêt manque (fin de la démo). Le seul raccord qu'aucune suite ne jouait, de la porte de la cave à l'arche par la cuisine éteinte, est marché pour de bon. Tout passait du premier coup. Capture des douze arrivées `2026-12-22_demo_traversee.png`.
- [ ] Jouer la démo à la main d'un bout à l'autre : le rythme, la lisibilité, ce que le test ne voit pas.
- [x] La cuisine se joue sans téléportation (22/12) : le pilote de la vidéo (`tools/video/`) a montré qu'on ne pouvait pas descendre du plan de travail sans brûler (la suspension éclaire le sol au pied des meubles, 2,2 à 2,75 ; `test_cuisine` téléportait l'ombre de la plaque à la table). Une seconde chaise, repoussée contre le plan et tournée vers lui (son dossier cache l'assise de la suspension), fait la descente : plan, assise, dessous, puis sous la table, sans perdre d'encre.
- [ ] `test_cuisine` téléporte encore le tabouret à sa bonne place : la poussée elle-même n'est jouée que par le pilote. Elle passe debout, tout droit le long de la table (pénombre 0,047, sous le seuil de brûlure) ; un détour par le milieu de la pièce fait retomber l'ombre à plat. L'éclair de la fenêtre (toutes les 7 s) remet aussi à plat l'ombre debout, qui lâche le tabouret : à décider si c'est voulu (une contrainte de rythme) ou si l'éclat, trop bref pour brûler, ne devrait pas non plus défaire la forme humaine.
- [x] La vidéo de la démo jouée par le pilote (22/12) : `docs/video/2026-12-22_demo_complete.mp4`, 6 min 42, une vraie partie aux touches, sans coupe, 0 mort, avec le son. Hors du dépôt (trop lourde). Pour la refaire : `godot --path . --write-movie docs/video/demo.ogv --fixed-fps 30 --position -6000,-6000 -s res://tools/video/pilote_demo.gd` (en `.ogv` : un `.avi` dépasse 4 Go), puis ffmpeg (paquet Python `imageio-ffmpeg`) pour le `.mp4`. Un passage seul : `-- cuisine#Entree_Evier`.
- [x] Le pilote joue le nouveau jardin (25/12) : brouette, balançoire, niche, chariot, portillon. Toute la démo d'un trait, sans fenêtre : 0 mort. Sans fenêtre et en accéléré, l'horloge du pilote compte des minutes à la fin du tuyau : c'est le chargement de la cuisine (une demi-seconde réelle), pas un blocage.
- [x] La démo refilmée (25/12), du menu du début à la fin : `docs/video/2026-12-25_demo_complete.mp4`, 11 min 39, 0 mort (`tools/video/filmer.sh`, un morceau à la fois, puis `assembler.py`). Hors du dépôt.
- [x] La bande-annonce (25/12) : `docs/video/2026-12-25_bande_annonce_3.mp4`, 1 min 12, avec les dessins de l'ombre (essais d'avant : `2026-12-25_bande_annonce.mp4`, plus lent, et `_2.mp4`, sans cartons). Les copies `_vscode.mp4` ont un son que l'aperçu de VS Code sait lire. Les plans et les sons se choisissent dans `tools/video/montage_bande_annonce.py`, `bande_annonce.py` fait le montage en une minute.
- [x] La bande-annonce avec la nouvelle ombre (26/12) : `docs/video/2026-12-26_bande_annonce_4.mp4`, même montage, mêmes musiques et mêmes sons ; seize plans refilmés un par un (`tools/video/prise.ps1`, liste dans `montage_bande_annonce.py`). Les plans sans elle viennent encore du tournage du 25/12.
- [x] La bande-annonce avec la nouvelle intro (27/12), à regarder : `docs/video/2026-12-27_bande_annonce_5.mp4`, 1 min 19 (copie `_vscode.mp4` pour l'aperçu). Le début, la chute des livres et le menu sont refilmés sur la vraie carte (`prise.ps1 … -Carte 0`, `FILMS` dans `montage_bande_annonce.py`) ; le reste vient encore du 25 et du 26/12.
- [x] Le rond noir sous l'ombre debout (27/12) : la lumière négative est retirée partout, le halo pâle se voit de nouveau (`docs/screens/2026-12-27_cuisine_rond_noir_avant_apres.jpg`). La bande-annonce et le film de la démo ont été tournés avant.
- [ ] Refilmer la démo complète avec la nouvelle ombre, pièce par pièce, avec le même outil.
- [x] Dans ses dessins, l'ombre debout a sa vraie silhouette (26/12, `_debout` dans `pensee_dessin.gd`) : grosse tête, deux oreilles dont une pliée, écharpe en lambeaux. Capture : `docs/screens/2026-12-26_ombre_dessin_oreilles.jpg`.
- [x] Salon : on sortait sans l'antenne, par la météo (trouvé en jouant le 25/12). La météo porte moins loin, et une bulle montre l'antenne quand la main pâlit au pied de la porte. Le test essaie toute la porte, à tous les moments du soleil.
- [x] Hall : la caméra avance avec la flaque, les encadrements et le bord des marches sont peints en clair (25/12, après l'audit de la vidéo).
- [x] Cuisine : le frigo s'ouvre à grand-peine, les bras étirés, avec la sueur dessinée ; il est peint en vieux vert pâle (25/12).
- [x] Télé : après la chute de l'antenne, un seul plan, le portemanteau (25/12) ; 3,6 s au lieu de 5,4.
- [x] Plus de taches blanches sur le corps de l'ombre debout (25/12) : sa lampe négative (`darkness_absorb.gd`) n'a plus de reflet. Le noir au sol reste, avec par instants de très faibles reflets bleus aux pieds, sur le parquet du hall.
- [ ] Faire jouer le salon à quelqu'un qui ne le connaît pas : l'antenne se remarque-t-elle, maintenant ?
- [x] Le son ne sature plus au grand coup de tonnerre du prologue ni aux rafales du jardin (27/12), à écouter : un limiteur sur le mélange, à -1 dB (`scripts/audio/son.gd`, mesuré par `tests/test_sons.gd`).
- [x] **Bug : Godot plante (signal 11)** (trouvé le 25/12) : le pilote interrogeait l'ancienne ombre après un changement de pièce. Appeler une fonction d'un objet supprimé peut faire tomber Godot, au lieu d'une simple erreur ; lire une valeur, non. Le pilote vérifie maintenant que l'ombre existe. Le jeu ne fait pas cette erreur : 24 coupures en pleine cinématique, geste ou étirement (R, mort, changement de pièce), aucun plantage. À garder en tête en codant : après une attente, `is_instance_valid()` avant d'appeler un objet qui a pu disparaître.
- [x] Zéro texte dans la chambre (16/12) : plus de titre ni de sous-titre à l'intro ; en forme humaine à la porte, le son du refus remplace « Trop grande pour passer sous la porte… » ; la sortie n'a plus que son fondu (« Tu glisses sous la porte… » retiré). Vérifié par `test_lumiere`.
- [x] Zéro texte dans l'interface commune (17/12) : au-dessus des objets, la touche seule (grisée si l'action n'est pas possible) ; F refusé : touche grisée et son du refus ; plus de bannière (titre de pièce, morceau, « Sortie atteinte ! ») ; à la mort, plus d'écran de game over : fondu au noir et retour à l'entrée (R recommence toujours) ; la liste des commandes n'est plus que dans le menu pause (H retiré) ; « Espace : passer » de l'intro devient la touche seule. Le menu pause et le debug F1 gardent leur texte (hors du jeu) ; le prologue (en pause) n'est pas touché. Vérifié par `test_interactions`, `test_light`, `test_possession`, `test_morceau`, `test_cuisine`. Capture `2026-12-17_interface_zero_texte.png`.
- [ ] L'ombre qui se penche vers la suite (l'aide au joueur, voir `docs/maison_tutoriel.md`), et vers une ombre portée qu'on peut suivre.
- [ ] Une petite onde quand la flaque se fond dans l'ombre et quand elle se reforme (signal `etirement`). Le son, lui, est fait (25/12) : `etirer` suit la vitesse de la main, `accroche` quand elle prend.
- [ ] Essayer « s'étirer » à la main dans une vraie pièce : vitesse du glissement (`vitesse_etirement`), portée du contact.

### Pièce par pièce : énigmes, animations, embellissement
Le principe validé : des énigmes **un peu plus dures à chaque pièce**, des **animations pour chaque action clé**, et **plus joli**, avec des captures à chaque étape.

**Animations encore à faire (prévues avec l'ancien couloir) :**
- [x] Animation « appuyer » (interrupteur, debout et en flaque).
- [ ] Animation pour glisser sous une porte : la flaque s'aplatit et s'étire, avec un son.
- [x] Absorption d'un morceau (22/12, `scripts/ombre/absorption.gd`) : courte cinématique (rapproché, arrêt sur image, la flaque bat trois fois), puis la touche du pouvoir vole se ranger en haut à gauche, parmi des emplacements en creux (`scripts/ui/capacites.gd`) : sans texte, un morceau rend un pouvoir, et il en reste d'autres. Vérifié par `test_cuisine`.
- [x] Le son du retour d'un morceau (25/12) : `effets/morceau`, choisi à l'écoute.
- [x] Le tuyau du hall se voit (22/12) : il suit l'escalier jusqu'à la porte de la salle de bain (`hall.py`). Le glouglou est branché au pied du tuyau et dans les canalisations (`Son.poser_boucle`, fichier attendu `assets/audio/ambiance/glouglou`).
- [x] Le son du glouglou (25/12), choisi à l'écoute.
- [ ] L'ombre qui se penche vers le but (guidage), toujours pas faite.
- [x] Apprendre « s'étirer » (22/12) : la touche C paraît au-dessus de l'ombre quand un étirement depuis sa place mène à une sortie, jusqu'au premier qui y mène. À la cuisine, au bord de la table, elle paraît dès que le tabouret est bien placé (premier usage obligatoire : celui du tabouret ; le premier usage « sans risque » est abandonné, voir la conception). La goutte prise, on reprend au pied de la chaise du plan.

**Escalier / hall :**
- [x] Plan, caméra, lumières : une pièce sur deux niveaux, 6,4 × 6 m, palier en mezzanine à 2,8 m. On arrive du salon par sa porte (mur gauche), dans l'ombre. Au fond, la porte d'entrée, vitre givrée en haut et jour de 6 cm dessous ; l'escalier (quatorze marches de 0,2 m) contre le mur droit, le placard dessous (porte entrouverte, noir total). La lune, par la fenêtre du palier, passe entre les barreaux plats de la balustrade : des bandes sur le sol au pied de l'escalier et sur les premières marches. Fusible sur la cuisine : le perron brûle très fort par la vitre devant la porte (14), et des fils de lumière passent sous les portes du salon et d'entrée. Ailleurs : la lampe de secours, posée au sol près de la porte, éclaire le seuil (0,8) ; derrière elle et aux deux prises, l'ombre. Décor déjà posé : interrupteur et câble, tuyau, bottes, portemanteau, paillasson ; portes du palier en décor seulement.
- [x] Le jeu, troisième passage (on arrive du salon, fusible sur le salon) : la lampe de secours, plus forte (60) et visant le côté gauche de la porte, tue à pied d'où qu'on vienne. Trois solutions, en forme humaine : la tourner vers le mur (E, depuis son arrière, dans son ombre) ; la débrancher (E à la prise près de la porte) et la rebrancher sur le flanc de l'escalier (circuit du salon) : elle charge et s'éteint ; tirer une botte (A) jusqu'entre la lampe et la porte, contre le mur du fond, puis s'étirer dans son ombre jusque sous la porte. La sortie couvre toute la dalle du perron.
- [x] Premier et deuxième passages (17/12) : la chambre mène au palier (`Entree_Chambre`, devant sa porte) ; le long du mur du fond, le palier est à l'ombre, la lune n'en touche que le milieu et le pied de l'escalier ; on descend, on découvre en bas le perron qui brûle sous la porte d'entrée et le fil de lumière sous celle du salon ; on remonte d'un saut par marche ; la porte de la salle de bain, percée avec un jour dessous, mène pour l'instant à l'évier de la cuisine. Les nez de marche et le tapis de l'escalier n'ont plus de collision (avec eux, une marche faisait 0,208 m, plus que le saut de la flaque, et la flaque se cognait au nez en sautant). Vérifié par `test_hall` et `test_monde`. Capture `2026-12-17_hall_premier_passage.png`.
- [x] La cinématique du palier (17/12) : la première fois qu'on arrive de la chambre (`hall.gd`, `_cinematique_palier`). Au ras du palier, derrière l'ombre, la fenêtre ; un éclair révèle l'œil de la tempête (le ciel du jardin, `tempete_vitre.gdshader`, prend la place de la vitre peinte, et la fenêtre le garde ensuite) ; la caméra s'en approche ; puis elle descend cadrer la porte d'entrée et le perron qui brûle dessous ; retour au jeu. 8,8 s, l'ombre attend. `Cinematique` coupe désormais les zones de caméra du niveau pendant qu'elle joue. Pas fait : l'ombre collée à la vitre (la fenêtre est à 50 cm au-dessus du palier). La silhouette d'enfant dans l'œil est abandonnée (17/12) : l'œil reste ambigu. Vérifié par `test_hall`. Capture `2026-12-17_hall_cinematique_palier.png`.
- [x] L'interrupteur du perron (17/12, choix de l'utilisateur : la touche indique l'action) : au pied du mur, la touche E s'affiche à sa hauteur (1,05 m) ; la flaque y tend un pseudopode, clic, et le perron reste allumé. Le pied du mur ne brûle pas. Vérifié par `test_hall`.
- [ ] Lampe tournée vers le mur : la tache de lumière, à 65 cm, éblouit un peu à l'écran.
- [ ] Le piège « prendre la lampe pour la porter » n'est pas fait (la lampe ne se déplace pas).
- [x] Les portes du palier : la chambre mène au palier ; la porte de la salle de bain y mène (`Entree_Palier`), et l'on en revient devant elle (`Entree_Bain`).
- [ ] La lune donne 0,1 à 0,25 dans ses bandes : à régler au jeu (largeur et force des bandes).
- [x] Embellir le hall : bottes de pluie, manteaux (un à carreaux, en laine bouclée Poly Haven CC0 ; un caban), chapeau et patères, paillasson en coco, la nuit par la fenêtre du palier, trois photos le long de l'escalier, une console avec vide-poche, clés et miroir. Images dessinées par script (`vue_palier.py`, `paillasson.py`, `photos_hall.py`). La botte tirée garde le volume de l'ancienne (pied plein) : on la tire en deux fois, en se replaçant dans son ombre.

**Salle de bain :**
- [x] Plan, caméras et lumières (17/12) : `tools/blender/salle_de_bain.py`, `scripts/pieces/salle_de_bain.gd`, deux caméras (la pièce, l'alcôve). Le reflet du miroir est la lune « vue dans le miroir » (`LUM_Reflet_Miroir`, son symétrique par le plan du miroir), qui n'éclaire que par la tache de lune sur le miroir ; une boîte fantôme l'enferme derrière le mur. Le rideau est `traversable` (nouvelle propriété du post-import : il fait de l'ombre, aussi pour le capteur, et l'ombre passe au travers). Vérifié par `test_salle_de_bain`. Capture `2026-12-17_salle_de_bain_lumieres.png`.
- [x] Le jeu (17/12) : le mitigeur s'ouvre debout, du fond de la baignoire (E ; en flaque, la touche reste grise). L'eau coule du pommeau ; la vapeur sort de la baignoire puis gagne la pièce (deux volumes de brouillard, sans effet sur le capteur) ; après 1 s, le miroir s'embue et le reflet baisse en continu, en 5 s, de 40 à 0,05 (échelle logarithmique : on le voit pâlir d'un bout à l'autre). Embuée, la bande est dans la pénombre (0,068 à 0,088). La douche reste ouverte (`Monde` : `bain/douche`). Vérifié par `test_salle_de_bain`, toute la traversée à la manette : marche, rebord, baignoire, se redresser, ouvrir, attendre, traverser debout, marchepied, tiroir, plan, flaque, bonde. Capture `2026-12-17_salle_de_bain_buee.png`.
- [x] Une forme humaine qui court et saute ne passe pas la bande : elle la touche, retombe en flaque et meurt (vérifié par le test).
- [x] Les sons (17/12), choisis à l'écoute sur Freesound, CC0 : `effets/robinet.wav` (« bath tap on », Walter_Odington ; 3 premières secondes) et `ambiance/douche.ogg` (« shower.wav », simosco ; très régulière, en boucle). Extraits HQ pour l'instant, comme les autres sons.
- [x] Embellir, premier passage (17/12) : de vraies toilettes (cuvette à pied en profils superposés, abattant fermé sur sa lunette, charnières, réservoir arrondi et son couvercle, bouton chromé, arrivée d'eau, porte-rouleau, balayette) ; la colonne en bois, étroite (portes à cadre et panneau, petits boutons, une niche ouverte avec des serviettes roulées, plinthe pleine ; un panier et deux flacons dessus) ; un porte-serviettes et sa serviette rayée, le tapis de bain (sans collision : pas de marche). Capture `2026-12-17_salle_de_bain_embellissement.png`.
- [x] La faïence des murs (18/12) : le carreau blanc de la niche, à mi-hauteur (1,30 m) sur les murs gauche, du fond et droit, la peinture au-dessus, et une frise émaillée bleu-vert (`faience_murs`). Une peau sans collision : le jeu ne change pas. Capture `2026-12-18_salle_de_bain_faience.png`.
- [x] La tempête dans la fenêtre de toit (18/12) : le ciel animé du hall (`tempete_vitre.gdshader`, lu par les UV de la vitre : `par_uv`) ; les nuages tournent autour de l'œil, le disque d'où vient la lune ; la pluie coule sur la vitre (`pluie` : gouttes posées et filets) ; un éclair dans la vitre toutes les 7 à 16 s, sans lumière réelle. La caméra de l'alcôve, recadrée plus bas (1,1 m, 70°), montre d'un regard la fenêtre, le miroir et la bande au sol ; le plafond n'est plus fantôme (on le voit d'en bas). Capture `2026-12-18_salle_de_bain_tempete.png`.
- [x] Les autres fenêtres font « image collée » (remarque du 18/12). Cuisine faite le 18/12 ; baie du salon (deux plans, les arbres proches se balancent), fenêtre du palier et soupirail faits le 22/12 (`Piece.poser_vue`).
- [x] Les gouttes et la vapeur (18/12) : douche ouverte, des filets de vapeur débordent du rideau et roulent vers la pièce (particules, `FiletsVapeur`) ; sur le miroir embué, des perles et des gouttes qui glissent par à-coups, en essuyant la buée (`gouttes_verre.gdshader`). Sans collision ni ombre : le jeu ne change pas. Captures `2026-12-18_salle_de_bain_vapeur.png`, `2026-12-18_salle_de_bain_gouttes_miroir.png`.
- [x] **Salle de bain : embellissement fini.**

**Cuisine :**
- [x] Embellir : carreaux de ciment, crédence, façades en bois peint ; la vitre montre la nuit, la pluie et la lueur du perron ; horloge, calendrier, torchon, magnets, objets sur les placards, câble du perron jusqu'à la porte de la cave ; égouttoir, coupe de fruits, gamelle du chat. Glow de la cuisine baissé.
- [x] L'arrivée refaite (18/12), pour le raccord avec les canalisations : la flaque jaillissait de la bonde de l'évier (remplacé le jour même par la sortie du robinet, ci-dessous). Une crépine d'inox sur la bonde. Vérifié par `test_cuisine` et `test_monde`. Capture `2026-12-18_cuisine_jaillissement.png`.
- [x] La vitre vivante (18/12) : le décor peint sans pluie est posé 1,5 m derrière la vitre (il glisse quand la caméra bouge) ; la pluie tombe dehors en trois plans, visible seulement dans la lueur du perron ; gouttes et filets sur la vitre ; l'éclair blanchit le dehors ; perron éteint avec le fusible. Capture `2026-12-18_cuisine_fenetre.png`.
- [x] Le robinet (18/12), en cinématique à l'arrivée (bandes noires, plans rapprochés, comme la lampe de la chambre) : une goutte d'encre gonfle au bout du bec ; un bras en sort en coulant (il dépasse puis se tasse), passe devant la poignée du mitigeur, l'empoigne d'une main à trois doigts, la tourne d'un quart de tour avec effort, la lâche et claque en arrière dans le bec ; la caméra recule, le bec se gorge, et l'eau chasse le reste de l'ombre, qui tombe dans le bac avec des gouttelettes d'encre (environ 6 s). `scripts/pieces/bras_robinet.gd`, propre à cette animation. L'eau reste ouverte (`Monde` : `cuisine/robinet`) ; aux arrivées suivantes, l'ombre sort tout de suite avec l'eau. L'encre du bras est noire, non éclairée ; le bloom de la cuisine est coupé le temps de la cinématique (il blanchissait le bras devant le mur éclairé). Vérifié par `test_cuisine`. Capture `2026-12-18_cuisine_robinet.png`.
- [x] L'eau du robinet ouvert, en boucle (25/12), choisie à l'écoute : `ambiance/robinet_coule`, plus forte près de l'évier.
- [ ] La table et le plan, près de la suspension, restent très clairs : un abat-jour plus profond, si besoin (revérifier le chemin du plan).
- [ ] Revenir par l'arche (depuis le salon) : tout le sol devant est mortel tant que la cuisine est allumée.

**Cave :**
- [x] Plan, caméra, lumières (faisceau du perron, ombre du ballon, renvoi, ampoule éteinte).
- [x] Le tableau : trois emplacements (pictogrammes dessinés, `tools/textures/pictos_tableau.py`), un voyant chacun, le fusible déplacé en forme humaine du haut d'un marchepied (le tableau est à 1,15–1,55 m, l'ombre ne mesure que 32 cm). État : `Monde.fusible()`, clé `maison/fusible`.
- [x] Ce que le fusible allume et éteint : perron, renvoi et lumière sous la porte ; ampoule de la cave ; dans la cuisine, suspension, frigo, hotte (l'interrupteur bascule sans rien allumer), ampoules, horloge du four, et la lueur du perron sur la vitre.
- [ ] La lampe de secours du hall (s'allume quand la cuisine n'a plus le courant) : avec le hall.
- [x] Remonter l'escalier (contremarches de 0,2 m) : d'un saut par marche, en flaque (son saut fait 0,204 m) comme en forme humaine ; l'escalier est dans le noir tant que l'ampoule est éteinte ; ampoule allumée, le milieu brûle (on revient au tableau). Du palier, la flaque repasse sous la porte. Sous l'escalier, ouvert côté mur, la flaque peut se glisser : un recoin sans issue, sans danger.
- [x] Les murs (16/12) : fermés. Le pouvoir « mur » n'est plus donné dans la maison (le couloir est supprimé) : la flaque ne longe ni le mur droit ni la cloison au-dessus du faisceau. La bande brûle de la cloison de l'escalier jusqu'au ballon : seule l'ombre du ballon la traverse (vérifié par `test_cave`).
- [x] Embellir : enduit écaillé sur briques, sol en béton, bois brut (Poly Haven) ; le soupirail montre les dalles mouillées du perron, sa lueur s'éteint avec le perron ; tuyaux de cuivre au plafond, câble du tableau à l'ampoule, grille d'évacuation, seau, balai, pots de peinture, valise sur les caisses.

**Salon :**
- [x] Plan, caméra, lumières : 7 × 5 m ; on arrive par l'arche (mur droit), à l'ombre du fauteuil ; la porte du hall est dans le mur gauche, derrière le canapé. Le lustre pend 20 cm au-dessus des cinq pales du ventilateur (0,25 tour/s) : leurs ombres, onze fois plus grandes, balaient la pièce (refait pour le jeu, voir plus bas). La télé éclaire au ras du sol depuis le mur droit. Sous le canapé (jupe devant, jour de 8 cm derrière), le noir total. Fusible ailleurs : tout s'éteint et le ventilateur s'arrête ; sur la cuisine, sa lumière entre par l'arche (l'entrée brûle).
- [x] La cuisine mène au salon par l'arche (`ZONE_Sortie_Salon`).
- [x] Fausse piste au premier passage (17/12) : du hall, fusible sur la cuisine, on entre dans le salon noir (le fil sous la porte passe de 1,5 à 0,15 : pénombre, sans perte d'encre) ; la lumière de l'arche (4 → 10) tue avant la cuisine, en flaque comme debout. À 4, la flaque traversait l'arche avec la moitié de son encre et atteignait la cuisine allumée sans passer par la cave : trouvé par le nouveau test. Vérifié par `test_hall` et `test_salon`.
- [x] La télécommande sur l'accoudoir : de dessous le canapé, au bout, la flaque y tend un pseudopode (E), dans le noir total. Quatre chaînes, dans l'ordre : film de nuit (au départ, 0,6), dessin animé (3, couleurs qui changent), neige (18, la lumière tremble, les parasites grouillent), météo (3, l'œil de la tempête au-dessus de la forêt). Images dessinées par `tools/textures/chaines_tele.py`. Avec la neige, la télé domine le lustre sous le canapé ; avec les autres, le lustre domine. Chaîne notée dans le monde (`salon/chaine`).
- [x] Le jeu (plan refait le 16/12) : le ventilateur est entre le canapé et la porte du hall, qui est au fond d'un renfoncement entre deux placards. Autour du lustre (2,6 m, sous les pieds des pales), aucune pale ne fait d'ombre : du canapé à la porte, le sol reçoit 0,7 à 0,9 sans relâche, et à pied on meurt. Sous le canapé, le lustre domine (son ombre part vers la télé) avec le film, le dessin animé et la météo ; avec la neige, la télé domine, et « s'étirer » suit l'ombre du canapé jusque sous la porte (on arrive avec 0,56 d'encre). Lustre baissé à 1,5. L'étape « se laisser porter par une pale » a disparu : de l'arche au canapé, l'est de la pièce est sombre.
- [x] Embellir : canapé en velours (Poly Haven), coussins arrondis, plaid de laine à carreaux ; tapis à médaillon (un simple plan : sa tranche scintillait) ; par la baie, la nuit d'orage, les arbres couchés par le vent et la pluie ; rideaux sur tringle ; au-dessus de la télé, un phare sous l'orage. Les ombres du lustre sont nettes (une ampoule de 2 cm, onze fois agrandie, donnait des bords larges et grenus). Images dessinées par `tools/textures/tapis_salon.py`, `vue_baie.py`, `tableau_phare.py`.

**Jardin :**
- [x] La fin de la démo (17/12) : sous le portillon, la forêt n'existant pas encore, deux plans sans texte (`scripts/levels/fin_demo.gd`). La caméra quitte le jeu et lève les yeux vers la forêt, l'œil de la tempête luit entre les arbres ; noir ; puis l'œil de face, qui se rapproche ; l'orage s'éloigne, noir, et la démo repart de la chambre (monde remis à zéro). Vérifié par `test_jardin`. Capture `2026-12-17_jardin_fin_demo.png`. Depuis le 25/12, le premier plan montre le corps en poussière, à la lisière, qui file vers l'œil : `2026-12-25_jardin_fin.jpg`.
- [ ] Combiner tout ce qui a été appris (abris, rythme des éclairs, mur, s'étirer).
- [ ] Embellir la pelouse : herbe, flaques d'eau, gouttes sur les objets.

### Maison
- [x] L'extérieur du bloc de la chambre (16/12) : sans objet. Avec des pièces séparées, on ne voit jamais la chambre du dehors. La caméra de jeu, fixe devant la pièce, regarde à travers le mur avant « fantôme » (il fait de l'ombre et garde la lune dehors, invisible à la caméra) ; le mur droit est revenu ; l'intro vole dans la pièce. Capture : `docs/screens/2026-12-16_chambre_facades.png`.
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
- [x] Le menu du début (25/12, `scripts/ui/menu_titre.gd`) : sur la vraie chambre, l'ombre du titre est vivante et s'enfuit par la fenêtre quand on lance la partie. Continuer, Nouvelle partie, Choisir une pièce (seulement celles déjà atteintes, `scripts/monde/voyage.gd`), Réglages, Crédits. Réglages refaits (`menu_reglages.gd`, le même panneau dans la pause) : Son, Image, Touches. À essayer. Reste : les noms à mettre dans les crédits (`scripts/ui/credits.gd`).
- [x] La qualité d'image « Auto » (26/12, `scripts/ui/graphics_config.gd` et `jauge_images.gd`) : la carte graphique donne le départ, puis le jeu baisse d'un cran sous 28 images par seconde. Premier essai après allègement : trois minutes en « Haut », fluide et sans gel, sur batterie. Reste : une partie plus longue, pour confirmer.
- [x] Le jeu allégé (26/12) : ombres redessinées pour rien dans la maison et la chambre, textures compressées, « Bas » et « Moyen » plus légers (`test_graphisme` surveille). Reste, seulement si la chambre rame encore : la lune et le renvoi y redessinent leurs ombres à chaque image (600 appels sur 859).
- [x] La porte de la chambre (26/12) : la flaque passe dessous avant le noir, comme aux autres portes.
- [x] La scène de la porte d'entrée (26/12) : l'ombre glisse jusqu'à sa place au lieu d'y sauter, d'où qu'on arrive (`test_essai_porte`, quatre endroits). Et la scène est refaite, à essayer : l'enfant lui-même derrière la vitre (pyjama de renard, endormi, porté par le vent), le rayon du perron dans l'air, son visage en gros plan, et c'est elle tout entière qui se pend à la vanne. Capture `2026-12-26_hall_porte_entree_avant_apres.jpg`.
- [x] L'arrivée de la cuisine sur le palier de la cave (26/12), à essayer : la lumière de la cuisine fait un trait sous la porte, la flaque le coupe, coule vers nous et lève la tête ; puis on voit, derrière elle, la porte du hall et son verrou. Capture `2026-12-26_cave_arrivee_avant_apres.jpg`.
- [x] Quand une scène nous arrête, la lumière ne brûle plus, et on a une seconde pour partir une fois la main rendue (27/12, toutes les pièces).
- [x] La barre blanche en haut de l'escalier de la cave (27/12) : le trait sous la porte ne se voit plus que du palier, et le haut des murs est coupé en noir. Capture `2026-12-27_cave_barre_blanche_avant_apres.jpg`.
- [x] L'écran de chargement entre les pièces (27/12), à essayer : quatre numéros de l'ombre en gelée tirés au hasard (la vitre, la paille, les déguisements, l'éternuement), une jauge d'encre qui suit le vrai chargement, puis l'encre qui s'ouvre (`scripts/ui/passage.gd`, `scripts/ui/passages/`). Capture `2026-12-27_chargement_ombre.jpg`.
- [x] L'ouverture du jeu (27/12), essayée : au lancement, l'ombre dessinée du menu présente le logo de l'UBO, nos trois noms et Godot pendant que la chambre se charge ; une touche passe à la suite (`scripts/ui/ouverture.gd`, scène de départ `scenes/ui/demarrage.tscn`). Capture `2026-12-27_ouverture.jpg`.
- [x] Les bruits et la musique de l'ouverture (27/12), à essayer : sept sons et un air choisis à l'écoute, calés sur l'image ; l'air s'éteint pendant que la musique de la chambre monte (`BRUITS`, `MUSIQUE` et `FONDU` dans `scripts/ui/ouverture.gd`).
- [x] Les escaliers du hall et de la cave sans sauter (27/12), à essayer : on avance, elle monte ou descend seule ; la flaque se plie sur les marches, la forme debout grimpe d'un petit bond (`scripts/player/sur_marches.gd`, `escalier.gd`, `tests/test_escaliers.gd`). Capture `2026-12-27_escaliers_marches.jpg`.
- [x] Au tout premier lancement du jeu : une ouverture à part, avec les logos et nos noms (27/12).
- [x] Les sons (25/12) : 39 sons et musiques choisis à l'écoute sur Freesound, un par usage (`tools/audio/sons_choisis.py` les télécharge, les coupe et les met à niveau). Une musique par lieu (maison, cave, jardin, fin), un son par chaîne de la télé, les gestes, les objets qu'on pousse, les portes, le fusible. L'oreille est près de l'ombre, pas à la caméra (`scripts/audio/oreille.gd`). Vérifié par `test_sons` : chaque son demandé a son fichier, chaque fichier a sa ligne dans `CREDITS.md`.
- [x] Les derniers sons fabriqués (25/12, deuxième page d'écoute) : `elan`, `action_cle`, `tonnerre_loin`, `separation` et `saut_humain` choisis ; pour les livres et la lampe, retour aux sons d'origine, trouvés à la main le 10/12 (`livre_choc`, `lampe_choc`, `lampe_gresille`).
- [x] `livres_glissent` choisi (25/12) : un livre qu'on traîne sur du bois. Plus aucun son du jeu n'est fabriqué par l'ordinateur.
- [ ] Retrouver d'où viennent les sept sons « origine inconnue » de `CREDITS.md`, avant de publier le jeu.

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

## Corrections de l'audit de la vidéo (22/12, `docs/audit_demo.md`)
- [x] Prologue : plus de titre ni de sous-titre, la touche du saut pour passer.
- [x] Fusible : ordre cuisine → cave → salon (on voit la cave s'allumer avant le salon) ; plan rapproché sur le tableau en haut du marchepied (`CamTableau`).
- [x] Télé : la météo (l'œil) avant la neige, la solution.
- [x] Menu : la ligne de la possession retirée.
- [x] Éclair : la forme humaine ne retombe à plat qu'après 0,35 s éclairée (`delai_retombee`).
- [x] La musique s'arrête en changeant de pièce.
- [x] R remet le tabouret et les bottes à leur place (`Piece.retenir_depart`).
- [x] La touche F s'efface après 3 s sans changement.
- [x] Fin : le tonnerre sur l'œil, un noir plus long avant la boucle.
- [x] Exposition par pièce : cuisine 2,3, salon 2,6, hall 3,4, cave 3,5, canalisations 3,8 ; brume réduite dans le faisceau de la lampe de secours et du projecteur.
- [x] L'œil de la tempête : désaturé, deux couches de nuages, bord irrégulier, éclairs internes.
- [x] Le vélo de la cave refait (`velo()` dans `cave.py`) : cadre en losange, fourche cintrée, 32 rayons croisés, garde-boue, porte-bagages, pédalier et chaîne, selle en cuir, penché sur sa béquille.
- [x] La salle de bain a son propre sol (octogones et cabochons).
- [x] Pluie du jardin fine et inclinée ; anticrénelage MSAA 2× et ombres plus douces ; occlusion ambiante au salon.
- [ ] La flaque trop petite dans les grandes pièces (caméra plus proche, yeux visibles) : à décider ensemble (le liseré, la taille).
- [ ] Le hall : un second cadrage pour l'escalier, de la lune sur les murs, un meuble.
- [ ] Meubles-boîtes (salon, cuisine) : chanfreins, poignées, sans changer les silhouettes.
- [x] Jardin : arbres, haie et herbe en touffes (24/12, faits dans `tools/blender/jardin.py`, sans asset externe).
- [ ] Murs de la cave : salissure et humidité en bas ; pénombre plus douce au soupirail (à vérifier avec `test_cave`).
- [ ] Triangles noirs des murs coupés.
- [ ] Animations manquantes : sous une porte, onde de l'étirement, geste de saisie, montée des marches.
- [ ] La tache rouge de la cave à 3:35 : sans doute le pot de peinture rouge, à confirmer.

## Progression après les retours du 22/12 (fait le 22-23/12)
- [x] Salon : après le zapping, une mort ramène sous le canapé (en neige, la télé brûlait l'arrivée : blocage).
- [x] « S'étirer » : démonstration à l'absorption (un fantôme glisse le long d'une traînée bleue), puis aperçu en jeu de l'ombre portée où l'on irait.
- [x] Hall : une ligne de sous-titre à la fin de la cinématique du palier (le mur du perron) ; la première fois à l'interrupteur, la caméra suit le câble puis le tuyau (en PVC clair) jusqu'à la salle de bain.
- [x] Salle de bain : un plan d'entrée (miroir, reflet, vapeur de la baignoire), un filet de vapeur et un peu de buée dès le départ, le glouglou de la bonde.
- [x] La descente par la bonde : une cinématique en vue subjective remplace le niveau des canalisations (gardé hors du parcours).
- [x] Fusible en deux allers-retours : la prise de l'escalier du hall sur le circuit de la cave (pictogramme au-dessus) ; la tirette de l'ampoule en haut de l'escalier de la cave, montrée par un plan la première fois que l'ampoule s'allume.
- [ ] À décider : retirer « tourner la lampe » et « la botte » pour rendre le deuxième aller-retour obligatoire ?
- [x] Le pilote de la vidéo (`tools/video/pilote_demo.gd`) ne passe plus par « tourner la lampe » : il joue les nouvelles pièces (24/12).
- [x] Le glouglou (25/12), choisi à l'écoute.
- [x] 23/12 : le son de glisse qui bouclait sans fin après la descente (boucle sur une copie).
- [x] 23/12 : le hall sans tuyau ; pensées de l'ombre (palier, interrupteur, arche du salon) ; plan de la lampe de secours ; le circuit dit dans la touche des prises.
