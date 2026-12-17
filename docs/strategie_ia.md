# Notre méthode avec l'IA : Tale of a Shadow

Ce document explique comment on fait un jeu Godot avec une IA de code (Claude Code dans VS Code). On a fait les erreurs avant vous. Prenez ce qui vous sert.

Le projet : un jeu Godot 4 en 3D dans lequel on joue une ombre, avec des pièces modélisées dans Blender. L'IA écrit presque tout le code, les scripts Blender et les tests. Nous, on décide, on regarde et on valide.

---

## 1. L'idée en une phrase

**L'IA va vite mais se trompe avec assurance. Tout le travail consiste à lui donner un cadre clair et à lui faire prouver ce qu'elle affirme.**

---

## 2. Les outils

### L'IA
- **Claude Code**, dans l'extension VS Code. Elle lit et modifie les fichiers et lance les commandes (Godot, Blender, Python, git) dans le terminal.
- Les **skills** sont des commandes réutilisables, rangées dans `.claude/skills/`. La nôtre, `test-et-capture`, lance toutes les suites et fait les captures d'écran toujours de la même façon.

### Les serveurs MCP
Un serveur MCP branche l'IA directement sur un logiciel. On en utilise trois.

| MCP | Ce qu'il donne à l'IA | À quoi il nous sert |
|---|---|---|
| **Blender MCP** (extension Blender) | Lancer du Python dans le Blender ouvert ; `look` pour voir la scène ; chercher et importer des assets (Poly Haven, Sketchfab, Poly Pizza) ; générer un modèle 3D (`generate_3d`) | Voir un rendu pendant un réglage, trouver un modèle ou une texture libre |
| **Godot AI** (addon `addons/godot_ai/`, licence MIT) | Piloter l'éditeur Godot ouvert : scènes, nœuds, propriétés, captures, lancement du jeu | Inspecter une scène ou faire un essai dans l'éditeur |
| **Sweet Home 3D MCP** | Tracer des murs, poser des meubles du catalogue, faire un rendu photo | Esquisser vite le plan d'une pièce et en discuter avant de la construire dans Blender |

**Notre règle :** un MCP sert à **explorer et regarder**, mais le résultat final est toujours **un script dans le dépôt**. Une modification faite à la main par MCP dans Blender ou dans l'éditeur Godot serait perdue à la prochaine reconstruction, et personne ne pourrait la refaire. Une fois le bon réglage trouvé, l'IA le reporte dans le builder (`tools/blender/<piece>.py`) ou dans la scène.

### Les scripts et bibliothèques à côté
- **Blender et Godot en ligne de commande** (`blender -b`, `godot --headless`) pour construire, importer et tester sans ouvrir de fenêtre.
- **L'API Freesound**, par le script `tools/audio/importer_freesound.py`, pour chercher des sons libres. La clé reste hors du dépôt.
- **`librosa`** (Python) pour analyser les sons avant de les proposer.
- **Python** pour générer les textures « peintes » (`tools/textures/`).

---

## 3. Le cadre : ce que l'IA lit avant chaque session

### `CLAUDE.md` : les règles du projet
Claude Code lit automatiquement ce fichier, à la racine du dépôt. On y met des règles **courtes et vérifiables**, pas des intentions vagues :
- la langue (chez nous, tout est en français : code, commentaires, commits) ;
- les commandes exactes pour lancer les tests et l'export Blender ;
- ce qu'il ne faut jamais commiter (un fichier de réglage local, les clés d'API) ;
- les règles de conception qui ne se discutent pas : « chaque lumière a une source visible », « aucun texte à l'écran » ;
- les règles sur les licences (voir la section 7).

Dès qu'on corrige l'IA deux fois sur le même point, on ajoute la règle dans `CLAUDE.md`.

### `A_FAIRE.md` : où on en est
C'est la liste de ce qui est fait et de ce qui reste, mise à jour par l'IA à chaque étape. En début de session, elle sait où reprendre sans qu'on réexplique tout.

### Un document de conception
`docs/maison_tutoriel.md` décrit le niveau : chaque pièce, son rôle, ce qui est **décidé** et ce qui reste **à valider**. Quand l'IA s'écarte de la conception, elle doit l'écrire dans ce document (« Écart à la conception ») et nous demander de valider. Sinon, le jeu dérive sans qu'on s'en rende compte.

### La mémoire
Claude Code garde des notes d'une session à l'autre. On y met nos **préférences** :
- « une seule pièce à la fois, finie avant la suivante » ;
- « les sons sont choisis à l'écoute par nous, jamais générés » ;
- « tests sans son et sans fenêtre qui surgit ».

---

## 4. Découper le travail

**Une seule pièce à la fois, en quatre étapes**, chacune avec son commit :
1. **Plan** : les murs, les meubles, les hauteurs à franchir ;
2. **Lumières** : chaque lumière a sa source et son rôle dans le jeu ;
3. **Jeu** : les interactions et le parcours ;
4. **Embellissement** : les textures, les détails, les sons.

Pourquoi : quand on demande « fais la maison », on obtient dix pièces à moitié faites et impossibles à vérifier. Avec une petite étape, on peut tout relire, tout tester et revenir en arrière.

Pour un changement qui touche beaucoup de fichiers, on passe d'abord en **mode plan** : l'IA écrit ce qu'elle va faire, on corrige le plan, puis elle code. Quand il y a un vrai choix à faire, elle nous pose la question avec des options. Exemple : à la mort, faut-il un écran de game over ou un retour automatique ?

---

## 5. Tout est reconstructible par script

On ne modélise pas à la main dans Blender : **chaque pièce est un script Python** (`tools/blender/<piece>.py`), lancé en ligne de commande. Le pipeline :

```
blender -b --factory-startup -P tools/blender/salle_de_bain.py     # construit le .blend
blender -b Shadow_Salle_De_Bain.blend -P tools/blender/export_piece.py   # exporte le .glb
godot --headless --path . --import                                 # Godot réimporte
```

Ce que ça apporte :
- l'IA peut modifier une pièce (« monte la fenêtre de 10 cm ») et tout se reconstruit ;
- les **propriétés personnalisées** des objets Blender (`sans_collision`, `traversable`, une sortie vers une autre pièce…) sont lues par un script d'import Godot, donc on ne retouche rien à la main dans l'éditeur ;
- les textures « peintes » (une vue par la fenêtre, un tableau) sont aussi générées par script.

---

## 6. Faire prouver, ne pas croire

C'est la partie la plus importante. **L'IA dit souvent « c'est fait, ça marche » alors que ça ne marche pas.** On a trois garde-fous.

### Des tests automatiques
- Chaque pièce a sa suite de tests Godot (`tests/test_<piece>.gd`), lancée sans fenêtre (`--headless`).
- Les tests ne vérifient pas que « le code tourne ». Ils vérifient **le jeu** :
  - la lumière mesurée à tel endroit brûle bien l'ombre ;
  - la baignoire est bien dans le noir ;
  - chaque marche fait bien 20 cm, la hauteur du saut ;
  - la sortie mène bien à la bonne pièce.
- Un seul script lance toutes les suites (`tools/tests/lancer_tests.sh`). **Règle : l'IA n'a pas le droit de dire « fini » si toutes les suites ne passent pas.**

### Des sondes de mesure
Avant de régler une lumière, l'IA écrit une petite sonde qui mesure la lumière sur une grille de points du sol et affiche une carte en chiffres. On discute sur des **mesures**, pas sur des impressions. Les sondes sont jetables et effacées après usage.

### Des captures d'écran
- Les tests sans fenêtre ne voient pas le rendu. Une capture se fait donc avec le vrai rendu, dans une fenêtre placée hors de l'écran.
- **L'IA doit ouvrir l'image et la regarder** avant d'en parler.
- On garde une capture par étape finie (`docs/screens/`).
- On a transformé tout ça en **skill** (une commande réutilisable, `test-et-capture`) pour que l'IA lance toujours tests et captures de la même façon.

---

## 7. Les assets : licences et crédits

- On accepte tout asset **gratuit** : c'est un projet scolaire, non commercial. On préfère CC0 ou CC-BY.
- **Chaque asset entre dans le dépôt avec sa ligne dans `CREDITS.md`** : fichier, auteur, lien, licence exacte. L'IA le fait au moment où elle ajoute l'asset, pas « plus tard ».
- Les textures sont en 1K ou 2K au maximum, sinon le dépôt explose.
- Les sons :
  - l'IA cherche sur Freesound par l'API et **analyse** chaque son (durée, volume, attaques, tempo) avec `librosa` ;
  - elle propose une courte liste, et **c'est nous qui écoutons et choisissons**. Les sons générés par l'IA sonnaient faux.
- **Les clés d'API restent hors du dépôt**, dans un fichier de notre dossier personnel. Elles ne doivent jamais apparaître dans un commit.

---

## 8. Git

- **Un commit par étape** (« Salle de bain : plan et lumières »), avec un message en français.
- L'IA ne commite et ne pousse **que quand on le demande**. On relit `git status` avant.
- Ce qui reste local ne part jamais : les réglages perso, les fichiers régénérés à chaque import, le travail en pause d'un camarade.

---

## 9. Le journal des erreurs de l'IA

Dans `docs/journal.md`, l'IA note à chaque étape **la demande, ce qu'elle a mal fait et la correction**. Ça sert pour la soutenance, et ça montre les erreurs qui reviennent. Celles qu'on a vues le plus souvent :

| Erreur typique | Exemple vécu | Parade |
|---|---|---|
| Affirmer sans vérifier | « La masse sombre sur le mur est l'ombre de l'enfant. » En fait, c'était la couverture. | Exiger une mesure ou une capture. |
| Une valeur « raisonnable » qui ne marche pas | La lampe devait tuer, mais on la traversait sans dommage. | Un test qui mesure le résultat voulu. |
| Un test qui ne teste rien | Une sonde qui attendait dans une fonction qui ne peut pas attendre : aucune mesure. | Faire afficher les chiffres et les relire. |
| Oublier un cas de bord | Le reflet du miroir entrait aussi par la fenêtre de toit. | Une carte complète de la pièce, pas trois points. |
| Une capture au mauvais moment | La capture tombait pendant l'intro, pas en jeu. | Regarder l'image, toujours. |
| Valider sur un seul essai | Un cadrage parfait une fois, raté la fois suivante (6 cm d'écart). | Relancer plusieurs fois. |
| Proposer de mauvaises pistes avant la bonne | Deux mauvaises explications avant la vraie cause. | Demander la cause prouvée avant la solution. |

---

## 10. Conseils pour vos demandes

- **Décrivez le résultat voulu, pas la technique** : « la baignoire doit être le seul endroit vraiment noir » plutôt que « baisse la lumière ».
- **Donnez une règle quand vous corrigez** : « une lumière sans source visible est interdite » vaut mieux que « enlève cette lumière ».
- **Demandez la preuve** : « montre-moi la capture », « quelle valeur mesures-tu ici ? ».
- **Des messages courts suffisent** quand le cadre est bon. Chez nous, « on passe à la salle de bain » suffit : l'IA relit la conception, l'état du projet et les règles.
- **Gardez la main sur les choix de goût** (sons, ambiance, cadrages) : l'IA propose, vous décidez.
- **Relisez les écarts** : quand l'IA dit « j'ai fait un peu autrement parce que… », c'est souvent là que le jeu change sans vous.

---

## 11. Pour démarrer chez vous

1. Écrivez un `CLAUDE.md` d'une vingtaine de lignes : langue, commandes de test, interdits.
2. Créez `A_FAIRE.md` et un document de conception, même court.
3. Mettez en place une commande qui lance tous les tests, et imposez-la avant chaque « fini ».
4. Tenez un journal des erreurs de l'IA dès le premier jour.
5. Avancez par petites étapes, avec un commit chacune.
