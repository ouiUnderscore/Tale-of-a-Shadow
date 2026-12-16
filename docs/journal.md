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
