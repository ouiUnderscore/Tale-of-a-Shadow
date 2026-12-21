# Où on en est, ce qui reste à faire

Mis à jour le 18 décembre 2026, branche `feat-monde`.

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
| Canalisations | `scenes/levels/canalisations.tscn` | faites : plan, lumières, jeu, embellissement ; reste le glouglou |
| Hall (palier, escalier, hall) | `scenes/levels/hall.tscn` | fait : plan, lumières, cinématique du palier, premier, deuxième et troisième passages, embellissement |
| Jardin (avant) | `scenes/levels/jardin.tscn` | fait : plan, lumières, jeu (caméra en travelling), embellissement |

**Salle de bain (faite) :** plan, caméras, lumières et jeu (17/12), embellissement (18/12). On arrive sous la porte du palier. La lune entre par une fenêtre de toit, au-dessus de l'alcôve du lavabo, et frappe le grand miroir du fond ; le reflet tombe en une bande vive (8 et plus, 0,8 m de large) en travers de toute l'entrée de l'alcôve. Le noir total est dans la baignoire, en niche, derrière le rideau tiré ; partout ailleurs, la pénombre. Le chemin est à 0,2 m par saut : la marche du bain (0,2, 0,4), le rebord (0,55), le fond (0,2) ; dans l'alcôve, le marchepied (0,2, 0,4), le tiroir ouvert (0,6), le plan (0,8), la vasque (0,68). Debout dans la baignoire, on ouvre l'eau chaude (E) : l'eau coule, la vapeur monte, le miroir s'embue et la bande pâlit en continu (5 s) jusqu'à la pénombre ; la douche reste ouverte. La bonde mène aux canalisations ; la porte, au palier.

**Canalisations (faites le 18/12) :** les tuyaux en coupe, de fonte, dans la maçonnerie, à la taille de la flaque (0,22 m de diamètre : on ne peut pas s'y redresser). On tombe de la bonde dans le tuyau du haut, dans le noir total. À droite, au bout, un cul-de-sac sous une grille d'où tombe la lune, froide (0,07, la pénombre). À gauche, la descente vers le tuyau du bas ; à gauche encore, un autre cul-de-sac sous une grille. À droite, la montée jusqu'au siphon de l'évier : le plafonnier chaud de la cuisine en tombe (0,06), et le ronron du frigo s'y entend (le son déjà choisi pour la cuisine, positionné). Ce filet ne paraît que si le fusible est sur la cuisine. On ressort par l'évier. Embellissement : le réseau modelé d'un bloc (tés percés, bouts bouchés, coudes arrondis), fonte rouillée avec des bagues boulonnées aux raccords, béton de la gaine, un fond d'eau qui reflète les filets, des gouttes de pluie qui tombent des grilles dans la lune. Dans les tuyaux, l'ombre prend la forme du tuyau : un boudin d'encre qui en remplit toute la section, couché, incliné dans la montée, debout dans les tuyaux verticaux, yeux et halo face caméra. On monte et on descend dans les tuyaux verticaux (haut, bas ; sans touche, l'encre reste accrochée) : on peut remonter par la descente. En haut, la crépine de la bonde, les barreaux des grilles (près de la lune, on brûle), le haut du siphon arrêtent (`ShadowController.en_tuyau`, `scripts/player/mode_tuyau.gd`). Reste : le glouglou (à choisir à l'écoute), le ralentissement de la flaque dans les montées.

**Cuisine (faite) :** on arrive des canalisations par le robinet de l'évier : la première fois, une cinématique (un bras d'encre sort du bec, ouvre le mitigeur, l'eau chasse le reste de l'ombre, qui tombe dans le bac) ; ensuite, elle sort tout de suite avec l'eau ; sur le plan, d'abri en abri, jusqu'à l'interrupteur de la hotte ; la hotte éteinte, on prend la goutte « s'étirer » derrière le faitout ; sous la table, en forme humaine, on pousse le tabouret haut entre la table et le buffet ; du bord de la table, on s'étire alors jusque sous la porte de la cave. Contourner le buffet à pied, ou passer par devant, tue : la suspension, basse et forte, et le frigo, plus fort, brûlent tout le sol découvert.

**Cave (en cours) :** on arrive sous la porte de la cuisine, sur le palier ; on descend (rampe à barreaux serrés, cloison sous l'escalier : pas de saut derrière le faisceau). Le perron, par un long soupirail, fait une bande qui brûle en travers de la cave ; la traverser à pied tue. Le ballon d'eau chaude y découpe son ombre, qui mène au coin du tableau, derrière lui : le seul noir total (de l'ampoule aussi). Le renvoi du faisceau, par le plafond, fait la pénombre ailleurs ; noir total aussi au pied de l'escalier, caché du renvoi par l'escalier (utile pour remonter en forme humaine). Au coin, on prend forme humaine, on monte les trois marches du marchepied (un saut par marche) et on déplace le fusible (E) : cuisine → salon → cave → cuisine.

**Socle technique (fait) :**
- **L'état de la maison** se garde d'une pièce à l'autre : `Monde.noter("piece/chose", valeur)` et `Monde.lire("piece/chose", défaut)`, sauvegardés avec le reste dans `user://monde.cfg` (fusible, lampes, portes…).
- **Fondu d'arrivée** dans chaque pièce (`test_level.duree_arrivee`, 0,8 s).
- **Aller à une pièce** (pour tester, depuis F5) : touches 1 à 9, chambre, palier (le hall, arrivée par la porte de la chambre, perron allumé), salle de bain, canalisations, cuisine, cave, salon, hall, jardin ; Maj + 1 à 5 pour les anciennes salles de test. La pièce démarre dans l'état où on y arrive en jouant (`test_level.ARRIVEE` : pouvoirs gagnés, fusible), à la taille de la maison.
- **Pas de croissance dans la maison** (décidé le 16/12) : un morceau donne son pouvoir tout de suite, mais la taille ne revient qu'une fois sorti (`Monde.MAISON`, `Monde.facteur_taille`). Toutes les pièces de la maison sont réglées pour la flaque à l'échelle 0,2 ; avant, en jouant d'une traite, elle arrivait à 0,25 au salon et au hall.
- **« S'étirer »** (touche C, bouton RB ; pouvoir `etirer` du Monde, `ShadowController.peut_etirer`) :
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

**Tests :** les 16 suites de `tests/` passent (`test_salle_de_bain` est la nouvelle).

## Ce qui reste à faire

### Suite du socle
- [x] Zéro texte dans la chambre (16/12) : plus de titre ni de sous-titre à l'intro ; en forme humaine à la porte, le son du refus remplace « Trop grande pour passer sous la porte… » ; la sortie n'a plus que son fondu (« Tu glisses sous la porte… » retiré). Vérifié par `test_lumiere`.
- [x] Zéro texte dans l'interface commune (17/12) : au-dessus des objets, la touche seule (grisée si l'action n'est pas possible) ; F refusé : touche grisée et son du refus ; plus de bannière (titre de pièce, morceau, « Sortie atteinte ! ») ; à la mort, plus d'écran de game over : fondu au noir et retour à l'entrée (R recommence toujours) ; la liste des commandes n'est plus que dans le menu pause (H retiré) ; « Espace : passer » de l'intro devient la touche seule. Le menu pause et le debug F1 gardent leur texte (hors du jeu) ; le prologue (en pause) n'est pas touché. Vérifié par `test_interactions`, `test_light`, `test_possession`, `test_morceau`, `test_cuisine`. Capture `2026-12-17_interface_zero_texte.png`.
- [ ] L'ombre qui se penche vers la suite (l'aide au joueur, voir `docs/maison_tutoriel.md`), et vers une ombre portée qu'on peut suivre.
- [ ] Un son et une petite onde quand la flaque se fond dans l'ombre et quand elle se reforme (signal `etirement`).
- [ ] Essayer « s'étirer » à la main dans une vraie pièce : vitesse du glissement (`vitesse_etirement`), portée du contact.

### Pièce par pièce : énigmes, animations, embellissement
Le principe validé : des énigmes **un peu plus dures à chaque pièce**, des **animations pour chaque action clé**, et **plus joli**, avec des captures à chaque étape.

**Animations encore à faire (prévues avec l'ancien couloir) :**
- [x] Animation « appuyer » (interrupteur, debout et en flaque).
- [ ] Animation pour glisser sous une porte : la flaque s'aplatit et s'étire, avec un son.
- [ ] Absorption d'un morceau : la flaque qui pulse ou grandit, un son, un court arrêt sur image.

**Escalier / hall :**
- [x] Plan, caméra, lumières : une pièce sur deux niveaux, 6,4 × 6 m, palier en mezzanine à 2,8 m. On arrive du salon par sa porte (mur gauche), dans l'ombre. Au fond, la porte d'entrée, vitre givrée en haut et jour de 6 cm dessous ; l'escalier (quatorze marches de 0,2 m) contre le mur droit, le placard dessous (porte entrouverte, noir total). La lune, par la fenêtre du palier, passe entre les barreaux plats de la balustrade : des bandes sur le sol au pied de l'escalier et sur les premières marches. Fusible sur la cuisine : le perron brûle très fort par la vitre devant la porte (14), et des fils de lumière passent sous les portes du salon et d'entrée. Ailleurs : la lampe de secours, posée au sol près de la porte, éclaire le seuil (0,8) ; derrière elle et aux deux prises, l'ombre. Décor déjà posé : interrupteur et câble, tuyau, bottes, portemanteau, paillasson ; portes du palier en décor seulement.
- [x] Le jeu, troisième passage (on arrive du salon, fusible sur le salon) : la lampe de secours, plus forte (60) et visant le côté gauche de la porte, tue à pied d'où qu'on vienne. Trois solutions, en forme humaine : la tourner vers le mur (E, depuis son arrière, dans son ombre) ; la débrancher (E à la prise près de la porte) et la rebrancher sur le flanc de l'escalier (circuit du salon) : elle charge et s'éteint ; tirer une botte (A) jusqu'entre la lampe et la porte, contre le mur du fond, puis s'étirer dans son ombre jusque sous la porte. La sortie couvre toute la dalle du perron.
- [x] Premier et deuxième passages (17/12) : la chambre mène au palier (`Entree_Chambre`, devant sa porte) ; le long du mur du fond, le palier est à l'ombre, la lune n'en touche que le milieu et le pied de l'escalier ; on descend, on découvre en bas le perron qui brûle sous la porte d'entrée et le fil de lumière sous celle du salon ; on remonte d'un saut par marche ; la porte de la salle de bain, percée avec un jour dessous, mène pour l'instant à l'évier de la cuisine. Les nez de marche et le tapis de l'escalier n'ont plus de collision (avec eux, une marche faisait 0,208 m, plus que le saut de la flaque, et la flaque se cognait au nez en sautant). Vérifié par `test_hall` et `test_monde`. Capture `2026-12-17_hall_premier_passage.png`.
- [x] La cinématique du palier (17/12) : la première fois qu'on arrive de la chambre (`hall.gd`, `_cinematique_palier`). Au ras du palier, derrière l'ombre, la fenêtre ; un éclair révèle l'œil de la tempête (le ciel du jardin, `tempete_vitre.gdshader`, prend la place de la vitre peinte, et la fenêtre le garde ensuite) ; la caméra s'en approche ; puis elle descend cadrer la porte d'entrée et le perron qui brûle dessous ; retour au jeu. 8,8 s, l'ombre attend. `Cinematique` coupe désormais les zones de caméra du niveau pendant qu'elle joue. Pas fait : la silhouette d'enfant dans l'œil et l'ombre collée à la vitre (la fenêtre est à 50 cm au-dessus du palier). Vérifié par `test_hall`. Capture `2026-12-17_hall_cinematique_palier.png`.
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
- [ ] Les autres fenêtres font « image collée » (remarque du 18/12) : leur donner le même traitement, pièce par pièce. Cuisine faite (18/12, `shaders/vue_fenetre.gdshader`, réutilisable) ; restent la baie du salon, la fenêtre du palier, le soupirail de la cave.
- [x] Les gouttes et la vapeur (18/12) : douche ouverte, des filets de vapeur débordent du rideau et roulent vers la pièce (particules, `FiletsVapeur`) ; sur le miroir embué, des perles et des gouttes qui glissent par à-coups, en essuyant la buée (`gouttes_verre.gdshader`). Sans collision ni ombre : le jeu ne change pas. Captures `2026-12-18_salle_de_bain_vapeur.png`, `2026-12-18_salle_de_bain_gouttes_miroir.png`.
- [x] **Salle de bain : embellissement fini.**

**Cuisine :**
- [x] Embellir : carreaux de ciment, crédence, façades en bois peint ; la vitre montre la nuit, la pluie et la lueur du perron ; horloge, calendrier, torchon, magnets, objets sur les placards, câble du perron jusqu'à la porte de la cave ; égouttoir, coupe de fruits, gamelle du chat. Glow de la cuisine baissé.
- [x] L'arrivée refaite (18/12), pour le raccord avec les canalisations : la flaque jaillissait de la bonde de l'évier (remplacé le jour même par la sortie du robinet, ci-dessous). Une crépine d'inox sur la bonde. Vérifié par `test_cuisine` et `test_monde`. Capture `2026-12-18_cuisine_jaillissement.png`.
- [x] La vitre vivante (18/12) : le décor peint sans pluie est posé 1,5 m derrière la vitre (il glisse quand la caméra bouge) ; la pluie tombe dehors en trois plans, visible seulement dans la lueur du perron ; gouttes et filets sur la vitre ; l'éclair blanchit le dehors ; perron éteint avec le fusible. Capture `2026-12-18_cuisine_fenetre.png`.
- [x] Le robinet (18/12), en cinématique à l'arrivée (bandes noires, plans rapprochés, comme la lampe de la chambre) : une goutte d'encre gonfle au bout du bec ; un bras en sort en coulant (il dépasse puis se tasse), passe devant la poignée du mitigeur, l'empoigne d'une main à trois doigts, la tourne d'un quart de tour avec effort, la lâche et claque en arrière dans le bec ; la caméra recule, le bec se gorge, et l'eau chasse le reste de l'ombre, qui tombe dans le bac avec des gouttelettes d'encre (environ 6 s). `scripts/pieces/bras_robinet.gd`, propre à cette animation. L'eau reste ouverte (`Monde` : `cuisine/robinet`) ; aux arrivées suivantes, l'ombre sort tout de suite avec l'eau. L'encre du bras est noire, non éclairée ; le bloom de la cuisine est coupé le temps de la cinématique (il blanchissait le bras devant le mur éclairé). Vérifié par `test_cuisine`. Capture `2026-12-18_cuisine_robinet.png`.
- [ ] Un son d'eau qui coule, en boucle, pour le robinet ouvert (à choisir à l'écoute).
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
- [x] La télécommande sur l'accoudoir : de dessous le canapé, au bout, la flaque y tend un pseudopode (E), dans le noir total. Quatre chaînes, dans l'ordre : film de nuit (au départ, 0,6), dessin animé (3, couleurs qui changent), neige (18, la lumière tremble, les parasites grouillent), météo (3, l'œil de la tempête au-dessus de la forêt). Images dessinées par `tools/textures/chaines_tele.py`. Avec la neige, la télé domine le lustre sous le canapé ; avec les autres, le lustre domine. Chaîne notée dans le monde (`salon/chaine`).
- [x] Le jeu (plan refait le 16/12) : le ventilateur est entre le canapé et la porte du hall, qui est au fond d'un renfoncement entre deux placards. Autour du lustre (2,6 m, sous les pieds des pales), aucune pale ne fait d'ombre : du canapé à la porte, le sol reçoit 0,7 à 0,9 sans relâche, et à pied on meurt. Sous le canapé, le lustre domine (son ombre part vers la télé) avec le film, le dessin animé et la météo ; avec la neige, la télé domine, et « s'étirer » suit l'ombre du canapé jusque sous la porte (on arrive avec 0,56 d'encre). Lustre baissé à 1,5. L'étape « se laisser porter par une pale » a disparu : de l'arche au canapé, l'est de la pièce est sombre.
- [x] Embellir : canapé en velours (Poly Haven), coussins arrondis, plaid de laine à carreaux ; tapis à médaillon (un simple plan : sa tranche scintillait) ; par la baie, la nuit d'orage, les arbres couchés par le vent et la pluie ; rideaux sur tringle ; au-dessus de la télé, un phare sous l'orage. Les ombres du lustre sont nettes (une ampoule de 2 cm, onze fois agrandie, donnait des bords larges et grenus). Images dessinées par `tools/textures/tapis_salon.py`, `vue_baie.py`, `tableau_phare.py`.

**Jardin :**
- [x] La fin de la démo (17/12) : sous le portillon, la forêt n'existant pas encore, deux plans sans texte (`scripts/levels/fin_demo.gd`). La caméra quitte le jeu et lève les yeux vers la forêt, l'œil de la tempête luit entre les arbres ; noir ; puis l'œil de face, qui se rapproche ; l'orage s'éloigne, noir, et la démo repart de la chambre (monde remis à zéro). Vérifié par `test_jardin`. Capture `2026-12-17_jardin_fin_demo.png`.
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
