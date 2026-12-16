extends Piece
## Le salon : le ventilateur et la télé.
## Conception : docs/maison_tutoriel.md (« Salon : le ventilateur et la télé »).
##
## Décor : `assets/levels/salon/salon.glb` (Blender, `tools/blender/salon.py`).
## On arrive par l'arche, depuis la cuisine (Entree_Cuisine), à l'ombre du
## fauteuil ; on sort sous la porte du hall, derrière le canapé.
##
## - Le lustre pend juste au-dessus des pales du ventilateur : leurs ombres,
##   une dizaine de fois plus grandes, balaient toute la pièce. Entre deux
##   pales, le sol est éclairé.
## - La télé éclaire au ras du sol, depuis le mur droit : l'ombre du canapé,
##   dos à la porte du hall, part vers elle. Sous le canapé, le noir total.
## - Le fusible (Monde.fusible()) :
##     salon   : le lustre, le ventilateur et la télé marchent ;
##     cuisine : le salon est éteint, la cuisine éclaire un peu par l'arche ;
##     cave    : tout est noir ici.
## Aucun texte.

## Jour sous la porte du hall (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Vitesse du ventilateur, en tours par seconde.
@export var tours_par_seconde := 0.25

const LUMIERES_SALON := ["LUM_Lustre", "LUM_Tele"]
const OBJETS_ALLUMES := ["OBJ_Globe_Lustre", "OBJ_Ecran_Tele"]

var _ventilo: Node3D
var _tourne := false


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Hall", true, false) as MeshInstance3D, jour_porte)
	_ventilo = find_child("OBJ_Ventilateur", true, false) as Node3D
	appliquer_fusible()


func _physics_process(delta: float) -> void:
	if _tourne and _ventilo:
		_ventilo.rotate_object_local(Vector3.UP, TAU * tours_par_seconde * delta)


## Met le salon dans l'état du tableau de la cave.
func appliquer_fusible() -> void:
	var salon := Monde.courant(&"salon")
	for nom in LUMIERES_SALON:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = salon
	for nom in OBJETS_ALLUMES:
		eteindre_emission(find_child(nom, true, false) as MeshInstance3D, not salon)
	var arche := find_child("LUM_Cuisine_Arche", true, false) as Light3D
	if arche:
		arche.visible = Monde.courant(&"cuisine")
	_tourne = salon


## Tourne le ventilateur d'un angle donné (les tests figent les pales).
func poser_pales(angle: float) -> void:
	if _ventilo:
		_ventilo.basis = Basis(Vector3.UP, angle)
