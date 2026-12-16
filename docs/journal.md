# Journal du projet

Pour la présentation : à chaque étape notable, la demande, ce que l'IA a mal
fait, et la correction.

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
