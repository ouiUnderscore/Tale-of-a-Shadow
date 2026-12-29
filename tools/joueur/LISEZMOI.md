# L'agent joueur

Un agent qui n'a jamais vu le jeu joue une pièce, dit ce qu'il voit et ce qu'il essaie, puis répond aux questions de la fiche d'essai (`docs/fiche_essai.pdf`).

```bash
bash tools/joueur/essai.sh cuisine          # 70 actions au plus
bash tools/joueur/essai.sh salon 100 sonnet   # plus long, autre modèle
```

## Toute la démo, comme quelqu'un qui lance le jeu

```bash
bash tools/joueur/essai.sh debut                                   # le menu et la chambre seulement
bash tools/joueur/essai.sh demo                                    # une à trois heures
python tools/joueur/fiche.py <dossier de l'essai> docs/fiche_essai_agent_<date>
```

Il part du menu et ne sait rien : ni le titre, ni l'histoire, ni les touches (`consigne_demo.md` est tout ce qu'il lit). Les questions de la fiche ne lui arrivent qu'à la fin. Avant chaque action, il dit ce que montre l'image, puis ce qu'il essaie de faire. Toutes les 12 actions, on lui rappelle de regarder toute la pièce, sans dire si c'est bien ou mal. Au bout de 75, il fait une pause et ne garde que ses propres notes (`notes.jsonl`). S'il reste 50 actions sur la même étape (120 dans la chambre), on ne lui souffle rien : on l'emmène à l'étape suivante, et la fiche le dit. `demo.py` mène la partie, `relais.py` lui passe le jeu, `fiche.py` écrit la fiche remplie.

## Une seule pièce

Là, on lui résume ce qu'une personne aurait appris avant : il en sait donc plus que quelqu'un qui commence.

Pièces : `chambre`, `etage`, `bain`, `cuisine`, `cave`, `salon`, `jardin`. L'essai s'arrête quand il passe dans une autre pièce, ou au bout des actions.

Le résultat est dans `docs/video/joueur/<date>_<heure>_<pièce>/` (hors du dépôt) : `partie.html` montre chaque image, ce qu'il disait et ce qu'il a fait ; `journal.jsonl` dit aussi où il était vraiment.

## Comment ça marche

- `serveur.py` est un petit serveur MCP : deux outils, `jouer` (des touches, une durée) et `attendre`. L'agent reçoit l'image et les bruits, décrits en mots. Rien d'autre.
- `joueur.gd` fait tourner le jeu. Entre deux actions, il est figé : l'agent a le temps de réfléchir. Après un appui sur une touche (pas une direction), il laisse voir la suite pendant deux secondes, sauf dans la lumière : sinon l'agent rejoue avant d'avoir vu ce que fait l'ombre.
- `essai.sh` lance l'agent d'un dossier vide, sans aucun autre outil : il ne peut pas lire le code ni la solution. Il sait seulement ce qu'une personne aurait appris dans les pièces d'avant.
- `partie.py` le fait jouer jusqu'au bout : s'il s'arrête avant, il lui dit que l'essai n'est pas fini, cinq fois au plus. Si c'est le jeu qui s'arrête, l'action en cause est notée dans `arret.json`.
- `page.py` écrit `partie.html` à partir du journal.
- `consigne.md` est ce qu'on lui dit, comme la partie « Avant » de la fiche.
- On ne lui demande pas son raisonnement : le service refuse ces demandes (le 28/12, l'essai n'a même pas démarré). Ce qu'il voit et ce qu'il essaie suffisent. Si le service refuse quand même, l'essai s'arrête tout de suite.

Tout passe par la carte graphique logicielle, sans fenêtre visible, avec la moitié des cœurs. Un seul Godot à la fois : l'essai refuse de partir si l'éditeur est ouvert.

## Ce qu'il vaut

- Il dit bien ce qui ne se voit pas, ce qui se confond, quel dessin se comprend de travers.
- Il ne dit pas si c'est amusant, long ou trop dur, et il est maladroit quand il faut agir au bon moment : le jeu figé lui enlève l'urgence, et il ne voit pas entre deux images.
- Il joue mal par moments. Avant de changer le jeu, vérifier dans `partie.html` que c'est bien l'image qui l'a trompé, et pas sa main.
- Il prépare l'essai avec une vraie personne, il ne le remplace pas.
