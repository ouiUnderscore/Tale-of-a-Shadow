# L'équipe qui essaie de casser le jeu

Les suites de `tests/` vérifient ce qu'on sait déjà. Eux cherchent ce qu'on n'a pas prévu.

| Qui | Ce qu'il fait | Lancer |
|---|---|---|
| **Le singe** | appuie sur tout au hasard, signale chutes, murs traversés, blocages | `personnage.sh singe maison 1 60` (pièce, graine, secondes) |
| **La gruge** | triche : sans le pouf, sans rouler le fauteuil, sans la neige | `personnage.sh gruge 1 60` (graine, secondes ; un seul but si l'on ajoute `sortie`, `antenne` ou `écharpe`) |
| **Le relou** | part d'un état bizarre et insiste jusqu'à finir : y a-t-il un point de non-retour ? | `personnage.sh relou 0 3` (premier cas, nombre) |
| **Moufles** | connaît la solution mais vise mal et traîne : où meurt-on ? | `personnage.sh moufles 1 3` (première graine, parties) |
| **L'insomnie** | enchaîne les pièces en boucle : qu'est-ce qui grossit ? | `LIMITE=3700 personnage.sh insomnie 60` (minutes) |
| **La belle-mère** | photographie les pièces et compare : qu'est-ce qui a changé ? | `belle_mere.sh maison` (ouvre une petite fenêtre hors de l'écran) |
| **Le chronomètre** | mesure chaque endroit : le temps du code, ce que la carte dessine, la mémoire vidéo. À lancer avant et après une amélioration de vitesse | `mesure_vitesse.sh maison` (`code` ou `image` pour une moitié, puis des endroits : `mesure_vitesse.sh maison image salon`) |

Les commandes se lancent avec `bash tools/tests/…`. Un seul Godot à la fois : elles refusent de partir si l'éditeur est ouvert. `LIMITE` est la durée maximale en secondes (280 par défaut).

- La gruge, le relou et moufles jouent le hall et le salon (`salon_joue.gd`), et la cuisine (`cuisine_joue.gd`) sous les noms `gruge_cuisine`, `relou_cuisine`, `moufles_cuisine`, avec les mêmes nombres. Au jardin (`jardin_joue.gd`) : `gruge_jardin`, `relou_jardin`, `moufles_jardin`. Dans la chambre (`chambre_joue.gd`) : `gruge_chambre`, `relou_chambre`, `moufles_chambre`. Le singe va aussi dans la chambre.
- « R » à la cuisine : le relou a dû recommencer la pièce, donc un joueur peut s'y retrouver coincé.
- Avant de croire un ÉCHEC du relou ou une TRICHE de la gruge, rejouer la situation : c'est parfois le robot qui joue mal.
- À la chambre, la gruge calcule d'abord combien d'encre il faudrait pour atteindre la porte sans toucher aux livres, sur toute la carte de lumière. À relancer dès qu'on touche à la lampe ou à un meuble : au-dessus de 1, c'est fermé. Elle donne aussi l'encre du bureau par le meilleur détour, et en allant d'objet en objet comme un vrai joueur : c'est le second chiffre qui compte.
- `moufles_chambre 1 14 2.5` : le troisième nombre est la maladresse (1 si on ne met rien). Il va d'objet en objet, pas par le détour le plus sûr.
- La gruge commence par la vraie solution : si cette ligne échoue, ses « aucun raccourci » ne valent rien.
