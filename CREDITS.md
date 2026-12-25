# Crédits

Chaque asset externe du dépôt a une ligne ici : fichier, auteur, lien, licence.
Projet scolaire : tout asset gratuit est accepté, avec sa licence exacte notée ici (voir `CLAUDE.md`).

## Sons

### Synthétisés par le projet
Générés par `tools/audio/generer_sons.py`, sans échantillon externe : aucune licence tierce.

| Fichier |
|---|
| `assets/audio/effets/action_cle.wav` |
| `assets/audio/effets/atterrissage_flaque_1.wav` à `_3.wav` |
| `assets/audio/effets/atterrissage_humain.wav` |
| `assets/audio/effets/disparition.wav` |
| `assets/audio/effets/elan.wav` |
| `assets/audio/effets/lampe_choc.wav` |
| `assets/audio/effets/lampe_gresille.wav` |
| `assets/audio/effets/livre_choc_1.wav` à `_4.wav` |
| `assets/audio/effets/livres_glissent.wav` |
| `assets/audio/effets/pas_1.wav` à `_4.wav` |
| `assets/audio/effets/refus.wav` |
| `assets/audio/effets/saut_flaque.wav` |
| `assets/audio/effets/saut_humain.wav` |
| `assets/audio/effets/separation.wav` |
| `assets/audio/effets/tonnerre_loin.wav` |
| `assets/audio/effets/transformation_monte.wav` |
| `assets/audio/effets/transformation_retombe.wav` |

### À remplacer : origine inconnue
Ces fichiers ont été ajoutés sans trace de leur source, et sans métadonnées. Leur licence est donc inconnue : ils ne doivent pas rester dans une version publiée. À remplacer par des sons CC0 ou CC-BY (Freesound) ou par des sons synthétisés, sous le même nom. Le générateur sait déjà produire une version de chacun : il suffit de retirer le `.mp3`.

| Fichier | Usage |
|---|---|
| `assets/audio/ambiance/chambre_nuit.mp3` | ambiance de la chambre |
| `assets/audio/musique/chambre.mp3` | musique de la chambre (le générateur n'en fait pas) |
| `assets/audio/effets/brulure.mp3` | brûlure dans la lumière (boucle) |
| `assets/audio/effets/glisse_flaque.mp3` | glissade de la flaque (boucle) |

### Sous licence libre
Choisis à l'écoute le 16/12/2026 parmi des candidats Freesound (licence vérifiée par l'API), importés par `tools/audio/importer_freesound.py`. Pour l'instant, ce sont les extraits HQ (mp3 128 kbit/s, convertis en .ogg) ; ils seront remplacés par les fichiers d'origine, sous le même nom.

| Fichier | Son d'origine | Auteur | Lien | Licence |
|---|---|---|---|---|
| `assets/audio/ambiance/orage.ogg` | Thunderstorm_with_heavy_Rain.mp3 | Framefive | https://freesound.org/people/Framefive/sounds/125119/ | CC0 |
| `assets/audio/effets/tonnerre.ogg` | Closeup Thunder Strike 01 | loganzsound | https://freesound.org/people/loganzsound/sounds/840628/ | CC0 |
| `assets/audio/ambiance/cuisine.ogg` | Fluoresent_Light_Hum_and_Refrigerator.wav | brytonentertainment | https://freesound.org/people/brytonentertainment/sounds/369177/ | CC0 |
| `assets/audio/ambiance/ventilateur.ogg` | Ceiling Fan (Indoor).wav | liferecorded_archive | https://freesound.org/people/liferecorded_archive/sounds/345230/ | CC0 |
| `assets/audio/ambiance/douche.ogg` | shower.wav | simosco | https://freesound.org/people/simosco/sounds/235574/ | CC0 |
| `assets/audio/effets/robinet.wav` | bath tap on.wav | Walter_Odington | https://freesound.org/people/Walter_Odington/sounds/26767/ | CC0 |

## Polices

| Fichier | Police | Auteur | Lien | Licence |
|---|---|---|---|---|
| `assets/polices/LoveYaLikeASister.ttf` (les titres des menus) | Love Ya Like A Sister | Kimberly Geswein | https://fonts.google.com/specimen/Love+Ya+Like+A+Sister | SIL OFL 1.1 (`LoveYaLikeASister_OFL.txt`) |
| `assets/polices/Schoolbell-Regular.ttf` (les boutons et les réglages) | Schoolbell | Font Diner | https://fonts.google.com/specimen/Schoolbell | Apache 2.0 (`Schoolbell_LICENSE.txt`) |

Les dessins de `assets/ui/` (goutte, cases) sont créés pour le jeu ; les images de `assets/ui/pieces/` sont des captures du jeu.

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

Téléchargées depuis Poly Haven (origine et licence vérifiées) :

| Texture | Auteur | Source | Licence |
|---|---|---|---|
| `long_white_tiles` (crédence de la cuisine) | Jenelle van Heerden, Sergej Majboroda | https://polyhaven.com/a/long_white_tiles | CC0 |
| `white_planks_clean` (façades des meubles de la cuisine, clôture du jardin) | Rob Tuytel | https://polyhaven.com/a/white_planks_clean | CC0 |
| `damaged_plaster` (murs de la cave) | Amal Kumar | https://polyhaven.com/a/damaged_plaster | CC0 |
| `concrete_floor_02` (sol de la cave, béton des canalisations) | Rob Tuytel | https://polyhaven.com/a/concrete_floor_02 | CC0 |
| `rough_wood` (escalier, marchepied, caisses et étagère de la cave ; banc, balançoire et niche du jardin) | Rob Tuytel | https://polyhaven.com/a/rough_wood | CC0 |
| `velour_velvet` (le canapé du salon, teinté) | Colormass (photo), Rico Cilliers | https://polyhaven.com/a/velour_velvet | CC0 |
| `wool_boucle` (le plaid du salon, le manteau à carreaux du hall ; le pouf et l'écharpe du salon refait, teintés) | Colormass (photo), Rico Cilliers | https://polyhaven.com/a/wool_boucle | CC0 |
| `leafy_grass` (pelouse du jardin) | Charlotte Baglioni | https://polyhaven.com/a/leafy_grass | CC0 |
| `forest_ground_04` (sol de la forêt, derrière la clôture) | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/forest_ground_04 | CC0 |
| `bark_brown_02` (troncs du jardin et de la forêt) | Rob Tuytel | https://polyhaven.com/a/bark_brown_02 | CC0 |
| `roof_tiles_14` (toit de la maison, toit de la niche) | Rob Tuytel | https://polyhaven.com/a/roof_tiles_14 | CC0 |
| `rusty_metal_02` (la brouette, fonte des canalisations) | Rob Tuytel | https://polyhaven.com/a/rusty_metal_02 | CC0 |
| `rock_pitted_mossy` (pas japonais, piliers du portillon, nain) | Dimitrios Savva, Rico Cilliers | https://polyhaven.com/a/rock_pitted_mossy | CC0 |

Créées pour le jeu, sans source externe : `carreaux_ciment_*` (sol de la cuisine), produites par `tools/textures/carreaux_ciment.py` ; `vue_perron_diff_1k.jpg` et `cuisine_vue_nuit_diff_1k.jpg` (la vitre de la cuisine, perron allumé ou éteint), produites par `tools/textures/vue_perron.py` ; `pictos_tableau_diff_1k.jpg` (l'étiquette du tableau de la cave) et `pictos_circuits_diff_1k.jpg` (celle de la cave refaite), produites par `tools/textures/pictos_tableau.py` ; `vue_soupirail_diff_1k.jpg` et `cave_vue_soupirail_nuit_diff_1k.jpg` (le soupirail de la cave, perron allumé ou éteint), produites par `tools/textures/vue_soupirail.py` ; `salon_chaine_*_diff.jpg` (les quatre chaînes de la télé du salon), produites par `tools/textures/chaines_tele.py`. ; `tapis_salon_diff_1k.jpg` (le tapis du salon), `vue_baie_diff_1k.jpg` (la nuit d'orage par la baie du salon) et `tableau_phare_diff_1k.jpg` (le tableau du salon), produites par `tools/textures/tapis_salon.py`, `vue_baie.py` et `tableau_phare.py`. ; `vue_palier_diff_1k.jpg` (la nuit par la fenêtre du palier du hall), `paillasson_diff_1k.jpg` (le paillasson du hall) et `photo_hall_1..3_diff_1k.jpg` (les photos le long de l'escalier), produites par `tools/textures/vue_palier.py`, `paillasson.py` et `photos_hall.py`. ; `carrelage_bain_*` (sol de la salle de bain, octogones et cabochons), produites par `tools/textures/carrelage_bain.py` ; `salon_vue_baie_fond_diff_1k.jpg` et `salon_vue_baie_proche_1k.png` (les deux plans de la baie du salon, sans pluie), produites par `tools/textures/vue_baie.py` ; `cave_vue_soupirail_fond_diff_1k.jpg` et `cave_vue_soupirail_fond_nuit_diff_1k.jpg` (le dallage du perron sans pluie), produites par `tools/textures/vue_soupirail.py` ; `vue_lanterne_allumee_1k.png` et `vue_lanterne_eteinte_1k.png` (la lanterne de la terrasse par la baie du salon refait), produites par `tools/textures/lanterne_terrasse.py` ; `vue_baie_loin_1k.png` et `vue_baie_milieu_{allumee,eteinte}_1k.png` (le jardin du jeu vu par cette baie), `vue_palier_foret_1k.png` et `vue_palier_jardin_1k.png` (le même, vu du palier), photographiées par `tools/textures/vues_fenetres.gd` ; `vue_lampe_soupirail_{allumee,eteinte}_1k.png` (la lampe du perron par le soupirail), produites par `tools/textures/lampe_soupirail.py`.

Les textures de `blender/textures/teintes/` sont des copies teintées de ces textures, produites par `tools/blender/couloir.py` (`image_teintee`) : même licence que leur original.

## Outils (addons Godot)

| Dossier | Auteur | Lien | Licence |
|---|---|---|---|
| `addons/godot_ai/` (v4.6.2, serveur MCP pour l'éditeur, sert seulement au développement) | Godot AI | https://github.com/hi-godot/godot-ai | MIT |
