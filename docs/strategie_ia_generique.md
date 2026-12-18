# Faire un jeu avec une IA de code : la méthode

Ce guide vaut pour n'importe quel projet de jeu : Godot, Unity, Unreal ou un moteur maison, en 2D comme en 3D, avec ou sans Blender. Il vient d'un projet réel où l'IA a écrit presque tout le code, les scripts de modélisation et les tests. Les humains décidaient, regardaient et validaient.

Les exemples utilisent Claude Code. Les principes marchent avec n'importe quel assistant qui lit le projet et lance des commandes.

---

## 1. L'idée en une phrase

**L'IA va vite mais se trompe avec assurance. Tout le travail consiste à lui donner un cadre clair et à lui faire prouver ce qu'elle affirme.**

---

## 2. Les outils

### L'assistant
- C'est **une IA de code dans l'éditeur ou le terminal**, comme Claude Code dans VS Code. Elle lit et modifie les fichiers et lance les commandes : moteur, Python, git.
- Les **skills** (ou commandes personnalisées) sont des procédures réutilisables. Par exemple, une skill « tests et captures » lance toujours les tests et prend les captures de la même façon.

### Les serveurs MCP
Un serveur MCP branche l'IA directement sur un logiciel ouvert. Quelques exemples utiles pour un jeu :

| Type de MCP | Ce qu'il donne à l'IA | Usage typique |
|---|---|---|
| **Logiciel 3D** (ex. Blender MCP) | Lancer des scripts dans le logiciel ouvert, voir la scène, importer des assets libres, parfois générer un modèle 3D | Voir un rendu pendant un réglage, trouver un modèle |
| **Moteur de jeu** (ex. un addon MCP pour Godot ou Unity) | Piloter l'éditeur : scènes, objets, propriétés, captures, lancement du jeu | Inspecter une scène, faire un essai |
| **Plans et architecture** (ex. Sweet Home 3D MCP) | Tracer des murs, poser des meubles, faire un rendu | Esquisser un niveau avant de le construire |

**Règle d'or :** un MCP sert à **explorer et regarder**. Le résultat final est toujours **un script ou un fichier versionné dans le dépôt**. Ce qui est réglé à la main dans un logiciel ouvert finit par se perdre, et personne ne saura le refaire. Une fois le bon réglage trouvé, l'IA le reporte dans le script.

### À côté
- Le moteur et le logiciel 3D **en ligne de commande**, sans fenêtre, pour construire, importer et tester.
- Les **API de banques d'assets** (par exemple Freesound pour les sons), avec la clé gardée hors du dépôt.
- **Python** pour analyser les sons (par exemple avec `librosa`) ou générer des textures simples.

---

## 3. Le cadre : ce que l'IA lit à chaque session

### Le fichier de règles (`CLAUDE.md`, `AGENTS.md`…)
- L'assistant le lit automatiquement. On y met des règles **courtes et vérifiables** :
  - la langue du code, des commentaires et des commits ;
  - les commandes exactes pour lancer les tests, l'export et l'import ;
  - ce qu'il ne faut **jamais** commiter (clés d'API, réglages locaux, fichiers régénérés) ;
  - les règles de conception non négociables du jeu ;
  - les règles de licence des assets.
- Dès qu'on corrige l'IA deux fois sur le même point, la règle entre dans ce fichier.

### `A_FAIRE.md` : où on en est
C'est la liste du fait et du reste à faire, mise à jour par l'IA à chaque étape. En début de session, elle reprend sans qu'on réexplique tout.

### Un document de conception
- Il décrit chaque niveau ou système : son rôle, ce qui est **décidé** et ce qui reste **à valider**.
- Quand l'IA s'écarte de la conception, elle l'écrit noir sur blanc et demande validation. Sinon, le jeu dérive sans que personne le décide.

### La mémoire de l'assistant
On y met les préférences durables de l'équipe. Par exemple :
- « une fonctionnalité à la fois, finie avant la suivante » ;
- « on choisit les sons nous-mêmes » ;
- « tests sans son et sans fenêtre ».

---

## 4. Découper le travail

- **Une seule unité à la fois** (un niveau, une mécanique, un menu), en étapes courtes, avec un commit chacune. Par exemple, pour un niveau :
  1. **Plan / blockout** : la géométrie et les distances à franchir ;
  2. **Lumières et ambiance** ;
  3. **Gameplay** : les interactions et le parcours ;
  4. **Embellissement** : les textures, les détails, le son.
- Si on demande « fais tout le jeu », on obtient beaucoup de choses à moitié faites et impossibles à vérifier.
- Pour un changement qui touche beaucoup de fichiers, passer d'abord en **mode plan** : l'IA écrit ce qu'elle va faire, on corrige, puis elle code.
- Quand il y a un vrai choix (game over ou retour automatique ? texte ou pas ?), **l'IA pose la question** au lieu de décider seule.

---

## 5. Tout est reconstructible par script

- Les niveaux et les modèles sont produits par des **scripts** (Python pour Blender, scripts d'outils du moteur), pas à la main. Exemple de pipeline :

  ```
  logiciel3d --batch -script construire_niveau.py   # construit le fichier source
  logiciel3d --batch -script exporter.py            # exporte (glTF, FBX…)
  moteur --headless --import                        # le moteur réimporte
  ```

- L'IA peut ainsi modifier un niveau (« monte cette plateforme de 10 cm »), et tout se reconstruit.
- Des **propriétés personnalisées** sur les objets (sans collision, traversable, sortie vers tel niveau…) sont lues par un script d'import. Rien n'est retouché à la main dans l'éditeur.

---

## 6. Faire prouver, ne pas croire

C'est la partie la plus importante. **L'IA dit souvent « c'est fait, ça marche » alors que ça ne marche pas.**

### Des tests automatiques sur le jeu, pas seulement sur le code
- On lance les tests sans fenêtre, une suite par niveau ou par mécanique.
- On teste **ce que le joueur vivra** :
  - ce saut est franchissable ;
  - cette zone est mortelle ;
  - cette sortie mène au bon niveau ;
  - ce bouton déclenche bien l'effet.
- Un seul script lance toutes les suites. **Règle : l'IA ne dit jamais « fini » tant que toutes les suites ne passent pas.**

### Des sondes de mesure
Pour régler une valeur (lumière, vitesse, dégâts), l'IA écrit une petite sonde jetable qui mesure et affiche des chiffres. On discute sur des mesures, pas sur des impressions.

### Des captures d'écran
- Les tests sans fenêtre ne voient pas le rendu. On fait donc des captures avec le vrai rendu.
- **L'IA ouvre l'image et la regarde** avant d'en parler.
- On garde une capture par étape finie (`docs/screens/`).

---

## 7. Les assets : licences et crédits

- Vérifier la licence de **chaque** asset. Sur une même plateforme (Sketchfab, Freesound, itch.io, OpenGameArt…), elle change d'un asset à l'autre.
- Préférer **CC0 ou CC-BY**, les seules licences qui restent valables si le jeu est un jour diffusé.
- **Chaque asset entre dans le dépôt avec sa ligne dans `CREDITS.md`** : fichier, auteur, lien, licence. L'IA l'ajoute au moment de l'import, pas plus tard.
- Limiter la taille des textures (1K ou 2K) pour garder un dépôt léger.
- Pour les sons et la musique : l'IA cherche et analyse (durée, volume, tempo), puis **c'est l'humain qui écoute et choisit**. Les sons synthétisés par l'IA sonnent souvent faux.
- **Jamais de clé d'API dans le dépôt** : elle va dans un fichier personnel, hors du projet.

---

## 8. Git

- **Un commit par étape**, avec un message clair (« Niveau 2 : blockout »).
- L'IA ne commite et ne pousse **que sur demande**. Relire `git status` avant.
- Les fichiers locaux, régénérés ou secrets ne partent jamais.

---

## 9. Le journal des erreurs de l'IA

- Tenir un `docs/journal.md`. À chaque étape, l'IA y note **la demande, ce qu'elle a mal fait et la correction**.
- C'est précieux pour une soutenance, et ça montre les erreurs qui reviennent.
- Les plus fréquentes :

| Erreur typique | Exemple | Parade |
|---|---|---|
| Affirmer sans vérifier | « Cette ombre vient du personnage. » Elle venait d'un autre objet. | Exiger une mesure ou une capture. |
| Une valeur « raisonnable » qui ne marche pas | Un piège censé tuer, qu'on traverse sans dommage. | Un test qui mesure le résultat voulu. |
| Un test qui ne teste rien | Une sonde qui ne s'exécutait jamais vraiment. | Faire afficher les chiffres et les relire. |
| Oublier un cas de bord | Une lumière passait aussi par une autre ouverture. | Mesurer toute la zone, pas trois points. |
| Une capture au mauvais moment | La capture tombait pendant l'intro, pas en jeu. | Regarder l'image, toujours. |
| Valider sur un seul essai | Un cadrage parfait une fois, raté la fois suivante. | Relancer plusieurs fois. |
| De mauvaises pistes avant la bonne | Deux mauvaises explications avant la vraie cause. | Demander la cause prouvée avant la solution. |
| Des collisions invisibles | Un tapis de quelques millimètres rendait une marche trop haute. | Tester le parcours réel, pas à pas. |

---

## 10. Conseils pour vos demandes

- **Décrivez le résultat voulu, pas la technique** : « ce couloir doit faire peur, on ne doit pas voir le fond » plutôt que « baisse la lumière à 0,3 ».
- **Donnez une règle quand vous corrigez** : « chaque lumière doit avoir une source visible » vaut mieux que « enlève cette lumière ».
- **Demandez la preuve** : « montre la capture », « quelle valeur mesures-tu ici ? ».
- **Des messages courts suffisent** quand le cadre est bon. « On passe au niveau 3 » suffit si la conception et `A_FAIRE.md` sont à jour.
- **Gardez la main sur le goût** (sons, ambiance, cadrages, game design) : l'IA propose, l'équipe décide.
- **Relisez les écarts** : « j'ai fait un peu autrement parce que… » est souvent l'endroit où le jeu change sans vous.

---

## 11. Pour démarrer

1. Écrire un fichier de règles d'une vingtaine de lignes : langue, commandes de test, interdits.
2. Créer `A_FAIRE.md` et un document de conception, même court.
3. Mettre en place **une** commande qui lance tous les tests, et l'imposer avant chaque « fini ».
4. Brancher les MCP utiles, en gardant la règle « le résultat final est un script ».
5. Tenir le journal des erreurs de l'IA dès le premier jour.
6. Avancer par petites étapes, avec un commit chacune.
