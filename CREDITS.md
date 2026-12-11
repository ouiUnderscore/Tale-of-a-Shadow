# Crédits

Chaque asset externe du dépôt a une ligne ici : fichier, auteur, lien, licence.
Seules les licences CC0 et CC-BY sont acceptées (voir `CLAUDE.md`).

## Sons

### Synthétisés par le projet
Générés par `tools/audio/generer_sons.py`, sans échantillon externe : aucune licence tierce.

| Fichier |
|---|
| `assets/audio/ambiance/orage.wav` |
| `assets/audio/effets/livres_glissent.wav` |
| `assets/audio/effets/refus.wav` |
| `assets/audio/effets/separation.wav` |
| `assets/audio/effets/tonnerre.wav` |
| `assets/audio/effets/tonnerre_loin.wav` |

### À remplacer : origine inconnue
Ces fichiers ont été ajoutés sans trace de leur source, et sans métadonnées. Leur licence est donc inconnue : ils ne doivent pas rester dans une version publiée. À remplacer par des sons CC0 ou CC-BY (Freesound) ou par des sons synthétisés, sous le même nom.

| Fichier | Usage |
|---|---|
| `assets/audio/ambiance/chambre_nuit.mp3` | ambiance de la chambre |
| `assets/audio/musique/chambre.mp3` | musique de la chambre |
| `assets/audio/effets/action_cle.mp3` | jingle d'action clé |
| `assets/audio/effets/atterrissage_flaque_1.mp3` | atterrissage de la flaque |
| `assets/audio/effets/atterrissage_flaque_2.mp3` | atterrissage de la flaque |
| `assets/audio/effets/atterrissage_humain.mp3` | atterrissage de l'esprit |
| `assets/audio/effets/brulure.mp3` | brûlure dans la lumière |
| `assets/audio/effets/disparition.mp3` | disparition de l'ombre |
| `assets/audio/effets/elan.mp3` | élan |
| `assets/audio/effets/glisse_flaque.mp3` | glissade de la flaque |
| `assets/audio/effets/lampe_choc.mp3` | chute de la lampe |
| `assets/audio/effets/lampe_gresille.mp3` | grésillement de la lampe |
| `assets/audio/effets/livre_choc.mp3` | chute des livres |
| `assets/audio/effets/pas.mp3` | pas de l'esprit |
| `assets/audio/effets/saut_flaque.mp3` | saut de la flaque |
| `assets/audio/effets/saut_humain.mp3` | saut de l'esprit |
| `assets/audio/effets/transformation_monte.mp3` | transformation (se redresser) |
| `assets/audio/effets/transformation_retombe.mp3` | transformation (retomber en flaque) |

### Sous licence libre
Aucun pour l'instant.

## Modèles
Aucun modèle externe : les modèles sont construits par les scripts de `tools/blender/` et `blender/`.

## Textures
Les textures de `blender/textures/` portent les noms et la nomenclature de Poly Haven (`<nom>_diff_1k.jpg`, `_nor_`, `_rough_`). Poly Haven publie tout en **CC0**. Origine à confirmer, mais très probable.

| Texture | Source probable | Licence |
|---|---|---|
| `caban` | https://polyhaven.com/a/caban | CC0 |
| `european_walnut_veneer_05` | https://polyhaven.com/a/european_walnut_veneer_05 | CC0 |
| `fabric_pattern_05` | https://polyhaven.com/a/fabric_pattern_05 | CC0 |
| `knitted_fleece` | https://polyhaven.com/a/knitted_fleece | CC0 |
| `plastered_wall_04` | https://polyhaven.com/a/plastered_wall_04 | CC0 |
| `poly_wool_herringbone` | https://polyhaven.com/a/poly_wool_herringbone | CC0 |
| `wood_floor` | https://polyhaven.com/a/wood_floor | CC0 |

Les textures de `blender/textures/teintes/` sont des copies teintées de ces textures, produites par `tools/blender/couloir.py` (`image_teintee`) : même licence que leur original.
