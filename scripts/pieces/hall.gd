extends Piece
## Le hall : palier, escalier et hall, sur deux niveaux.
## Conception : docs/maison_tutoriel.md (« Palier, escalier et hall »).
##
## Décor : `assets/levels/hall/hall.glb` (Blender, `tools/blender/hall.py`).
## On arrive du salon, sous sa porte (Entree_Salon) ; on sort sous la porte
## d'entrée, vers le jardin.
##
## - La lune entre par la fenêtre du palier ; la balustrade et la rampe la
##   découpent en bandes sur les marches.
## - Le fusible (Monde.fusible()) :
##     cuisine : le perron est allumé (par la vitre de la porte d'entrée et
##               dessous) ; la cuisine allumée passe sous la porte du salon ;
##               la lampe de secours charge (sa diode verte) ;
##     salon, cave : la cuisine n'a plus le courant ; le perron s'éteint, la
##               lampe de secours s'allume, au ras du sol, vers la porte.
## Aucun texte.

## Jour sous la porte du salon (la collision commence d'autant plus haut). La
## porte d'entrée a son jour dans le décor (hall.py), à cause de sa vitre.
@export var jour_porte := 0.05

const LUMIERES_CUISINE := ["LUM_Perron", "LUM_Sous_Porte_Entree", "LUM_Sous_Porte_Salon"]


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Salon", true, false) as MeshInstance3D, jour_porte)
	# La lune est un petit disque : ses ombres sont nettes. Avec le flou
	# réglé à l'import (1,5°), les barreaux, à 3 m des marches, ne faisaient
	# plus d'ombre du tout ; le capteur de l'ombre, lui, les voit nettes.
	var lune := find_child("LUM_Lune", true, false) as DirectionalLight3D
	if lune:
		lune.light_angular_distance = 0.0
	appliquer_fusible()


## Les lumières selon le circuit qui a le courant.
func appliquer_fusible() -> void:
	var cuisine := Monde.courant(&"cuisine")
	for nom in LUMIERES_CUISINE:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = cuisine
	var secours := find_child("LUM_Secours", true, false) as Light3D
	if secours:
		secours.visible = not cuisine
	eteindre_emission(find_child("OBJ_Verre_Secours", true, false) as MeshInstance3D, cuisine)
	eteindre_emission(find_child("OBJ_Diode_Secours", true, false) as MeshInstance3D, not cuisine)
