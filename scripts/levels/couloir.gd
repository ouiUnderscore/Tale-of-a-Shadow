extends "res://scripts/levels/test_level.gd"
## Pièce 2 : le couloir de l'étage (MAQUETTE en boîtes CSG, en attendant la
## pièce modélisée dans Blender, comme la chambre).
##
## On y arrive en glissant sous la porte de la chambre (nœud Entree_Chambre).
## Une veilleuse au pied du mur éclaire le milieu du couloir ; on passe dans la
## pénombre, côté caméra. Le premier morceau de soi (le mur) est piégé dans
## son halo : on éteint la veilleuse à la multiprise, plus loin dans le noir,
## puis on accule la goutte qui fuit vers la porte de la chambre.
## Plus tard : l'escalier à descendre le long du mur.

@export var titre := "Le couloir"


func _init() -> void:
	monde_continu = true


func _ready() -> void:
	super()
	if _hud:
		_hud.show_banner(titre, 3.0)


func _postes_debug() -> Dictionary:
	var postes := super()
	var entree := find_child("Entree_Chambre", true, false) as Node3D
	if entree:
		postes["Entrée (chambre)"] = entree.global_position
	return postes
