# L'agent joueur (27 au 29 décembre 2026)

Une IA qui joue à notre jeu sans rien en savoir, pour voir si on le comprend. Nous l'avons gardée trois jours. Elle a trouvé de vrais défauts, puis nous l'avons abandonnée : elle ne remplace pas une vraie personne.

![Quatre moments de ses parties](screens/2026-12-29_agent_joueur_resume.jpg)

## Pourquoi nous l'avons fait

Nous avions une fiche d'essai à faire remplir par quelqu'un qui n'a jamais vu le jeu, et personne sous la main. L'idée était de donner ce rôle à une IA, avec une règle stricte : elle n'en sait pas plus qu'un joueur qui lance le jeu. Ni l'histoire, ni les touches, ni la solution.

## Comment ça marchait

- Le jeu tournait, figé entre deux actions. L'agent recevait des images de l'écran et le nom des bruits.
- Il choisissait des touches et une durée. À chaque action, il écrivait ce qui se passait à l'écran et ce qu'il voulait faire.
- Une page web montrait ensuite toute la partie, image par image, avec ses phrases. À la fin, il remplissait la fiche d'essai.

Une partie de la chambre prenait 20 à 35 minutes.

## Ses parties

| Partie | Ce qu'il joue | Actions | Morts | Résultat |
|---|---|---|---|---|
| 27/12, deux essais | la cuisine | 27 et 34 | 0 | pas sorti |
| 28/12, 18 h 13 | toute la démo | 525 | 17 | aucune des dix étapes réussie seul |
| 28/12, 21 h 06 | la chambre | 46 | 2, dont une devant une image figée | sorti, mais par un raccourci |
| 29/12, 0 h 37 | la chambre | 75 | 6 | pas sorti |
| 29/12, 8 h 58 | la chambre | 75 | 5 | pas sorti |
| 29/12, 10 h 48 | la chambre | 82 | 4 | arrêté par nous |
| 29/12, 11 h 53 | la chambre | 59 | 1 | sorti par le bon chemin |
| 29/12, 13 h 16 | la chambre | 112 | 6 | sorti par le bon chemin |

Ces chiffres ne mesurent pas la difficulté : la chambre et la consigne de l'agent changeaient d'une partie à l'autre.

La fiche qu'il a remplie pour toute la démo est gardée : [fiche_essai_agent_2026-12-28.pdf](fiche_essai_agent_2026-12-28.pdf).

## Ce qu'il a apporté

**Des bugs**
- **La cave :** en s'étirant sur le palier, on passait sous la porte de la cuisine et on tombait hors de la maison. En cherchant la cause, nous avons vu qu'on pouvait aussi sauter l'énigme du verrou.
- **La salle de bain :** en y entrant par « Choisir une pièce », l'eau était coupée et la pièce infaisable.
- **La chambre :** on sortait par le pied du mur, sans toucher aux livres. L'énigme ne servait à rien, et aucun de nos tests ne le voyait.
- **Partout :** le pied d'un meuble, large de 5 cm, arrêtait la flaque comme un mur invisible.

**Des choses qui trompaient**
- **La prise de la lampe :** on la voyait, donc il voulait la débrancher. Il n'y a plus de prise.
- **L'ombre qu'on perd de vue :** sous la lampe, derrière un meuble, debout contre le coffre à jouets. On la voit maintenant partout, ou au moins ses yeux.
- **Le rond noir** sous l'ombre debout, pris pour une tache. Retiré.
- **La touche grisée** qui ne répondait pas. Elle tremble, et l'ombre fait non.
- **Les tiroirs du bureau**, qui avaient l'air fermés. Ils forment maintenant un escalier avec du linge clair, qu'il a trouvé sans aide.
- **Le tapis**, de la même couleur que le plancher sous la lampe. À l'abri dessous, il se croyait en train de brûler. Il est vert, et l'on voit l'ombre à travers.
- **Les réglages**, qui donnaient des pouvoirs pas encore appris. Ils y sont écrits « ??? ».
- **Le retour au départ** après chaque mort. On revient sous le bureau dès qu'on l'a atteint.

**Une idée pour la suite.** Vérifier qu'une solution marche ne suffit pas : il faut aussi vérifier qu'on ne peut pas s'en passer. Les robots qui essaient de casser le jeu (`tools/tests/`) le font maintenant dans la chambre.

## Ce qui n'a pas marché

- **Il ne joue pas comme une personne.** Il voit des images fixes dans un jeu à l'arrêt : il n'a ni le rythme, ni la peur de la lumière, ni l'envie de continuer.
- **Il joue comme on lui dit de jouer.** Nous avons réécrit sa consigne plusieurs fois. Trop simple, il n'analysait rien. Trop précise, il décrivait chaque image « comme quelqu'un qui se réincarne et découvre un monde ». Avec la dernière, il avait un but et des idées, mais on ne savait plus si c'était lui ou la consigne.
- **Il nous poussait à simplifier.** Quand il bloquait, l'IA qui développe voulait l'aider. Deux idées ont été écartées pour ça : une ombre qui montre où est le noir, et un parapluie pour faire de l'ombre au pied des tiroirs. Il faut corriger ce qui trompe, pas ce qui fait réfléchir.
- **L'outil faussait parfois l'essai :** l'eau coupée, une image figée pendant dix-huit actions, une touche gardée enfoncée. Chaque défaut signalé devait être vérifié dans le jeu.

## Ce que nous en gardons

- Il est bon pour trouver des bugs et des signaux trompeurs, pas pour dire si on comprend ou si on s'amuse.
- Pour ça, il faut une vraie personne et la [fiche d'essai](fiche_essai.pdf).
- Le détail de chaque essai est dans [journal.md](journal.md), du 27 au 29 décembre.
- Les parties enregistrées sont supprimées. Le code reste dans l'historique de git, dossier `tools/joueur/`, commit `779d2e4`.

## Sa dernière consigne

> Tu es chez un ami, manette en main. Il te fait essayer un jeu vidéo que tu ne connais pas : tu viens de le lancer, et il ne t'a rien raconté dessus. Des jeux, tu en as fini beaucoup, de toutes les sortes. C'est le jeu qu'on teste, pas toi. Réponds en français.
>
> Tu joues avec deux outils : `jouer` (appuyer sur des touches) et `attendre`. Après chaque appel, tu vois l'écran. Entre deux appels, le jeu est figé : rien ne presse.
>
> Joue comme tu joues d'habitude :
>
> - **Un jeu veut t'emmener quelque part.** Dans chaque lieu, cherche ce qu'il attend de toi et par où on continue. Garde ce but en tête d'une action à l'autre, et change-le quand tu vois mieux.
> - **Fais le tour avant de t'acharner.** Regarde toute l'image, va voir ce qui t'intrigue, touche à ce qui a l'air de se toucher.
> - **Un nouveau geste, ça s'essaie** : tout de suite, puis à d'autres endroits, et avec les autres gestes que tu connais déjà. S'il est refusé ici, essaie-le ailleurs.
> - **Quand tu perds**, cherche ce qui t'a fait perdre, et n'y retourne pas de la même façon.
> - **Quand ça ne marche pas après deux ou trois essais**, change d'idée.
> - **Bouge franchement** : quand la voie est libre, traverse d'un seul élan ; garde les petits appuis pour les endroits précis. Demande plusieurs images quand quelque chose bouge.
>
> À chaque appel, tu remplis deux lignes, courtes, avec tes mots de tous les jours, comme tu parlerais à l'ami assis à côté : `vu`, ce qui se passe à l'écran, et `but`, ce que tu veux faire. Pas d'inventaire de la pièce, pas de positions en pixels. Si tu ne reconnais pas une chose, dis-le. N'invente pas, et ne ménage pas les auteurs.
>
> Joue jusqu'à ce qu'on te dise d'arrêter.
