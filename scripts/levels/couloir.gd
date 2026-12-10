extends "res://scripts/levels/test_level.gd"
## Pièce 2 : le couloir de l'étage, puis l'escalier.
##
## Décor : `assets/levels/couloir/couloir.glb` (Blender, `tools/blender/couloir.py`),
## dans le repère de la maison : le couloir longe le mur du fond de la chambre.
## On arrive en glissant sous la porte de la chambre (marqueur Entree_Chambre).
##
## Énigme : le premier morceau de soi (le mur) est piégé dans le halo de la
## veilleuse branchée au pied du mur. On l'éteint à la multiprise, plus loin
## dans le noir, puis on accule la goutte qui fuit. En haut de l'escalier, la
## barrière de sécurité arrête une flaque : on passe par-dessus en montant au
## mur. En bas, la porte de la cuisine (ZONE_Sortie_Cuisine).
##
## Le même script sert à la maquette en boîtes (`test_couloir.tscn`), qui pose
## elle-même son interrupteur et sa goutte : ici on ne les crée que si le décor
## Blender fournit leurs repères.

const PHYS_OCCULTEUR := 2
const PHYS_HOTES := 1 << 6
const MORCEAU := preload("res://scripts/ombre/morceau.gd")

@export var titre := "Le couloir"
@export var rayon_interrupteur := 0.3
@export_multiline var message_morceau := "Un morceau de toi revient.\nTu te souviens : une ombre, ça monte aux murs."


func _init() -> void:
	monde_continu = true


func _ready() -> void:
	# Avant super() : le niveau branche les morceaux présents à son _ready, et
	# chaque morceau copie le masque d'occulteurs du joueur.
	var capteur := _shadow.get_node("LightSensor") as LightSensor
	if find_child("Decor", false, false):
		capteur.occluder_mask = PHYS_OCCULTEUR | PHYS_HOTES
	_poser_interrupteur()
	_poser_morceau()
	super()
	if _hud:
		_hud.show_banner(titre, 3.0)


## Interrupteur de la multiprise : coupe la veilleuse.
func _poser_interrupteur() -> void:
	var prise := find_child("OBJ_Multiprise", true, false) as MeshInstance3D
	var veilleuse := find_child("LUM_Veilleuse", true, false) as Light3D
	if prise == null or veilleuse == null or find_child("Interrupteur", true, false):
		return
	var centre := prise.global_transform * prise.get_aabb().get_center()
	var inter := LightSwitch.new()
	inter.name = "Interrupteur"
	inter.lights = [veilleuse]
	inter.target_name = "la veilleuse"
	inter.prompt_height = 0.15
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var sphere := SphereShape3D.new()
	sphere.radius = rayon_interrupteur
	forme.shape = sphere
	inter.add_child(forme)
	add_child(inter)
	inter.global_position = Vector3(centre.x, 0.0, centre.z)


## La goutte du mur, au repère Morceau_Veilleuse.
func _poser_morceau() -> void:
	var repere := find_child("Morceau_Veilleuse", true, false) as Node3D
	if repere == null or find_child("Goutte_Couloir", true, false):
		return
	var goutte: Morceau = MORCEAU.new()
	goutte.name = "Goutte_Couloir"
	goutte.id = &"goutte_couloir"
	goutte.capacite = &"mur"
	goutte.message = message_morceau
	add_child(goutte)
	goutte.global_position = repere.global_position


func _postes_debug() -> Dictionary:
	var postes := super()
	for n in ["Entree_Chambre", "Morceau_Veilleuse"]:
		var marque := find_child(n, true, false) as Node3D
		if marque:
			postes[n] = marque.global_position
	return postes
