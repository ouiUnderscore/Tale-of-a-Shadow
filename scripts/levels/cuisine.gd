extends "res://scripts/levels/test_level.gd"
## Pièce 3 : la cuisine (rez-de-chaussée).
##
## Décor : `assets/levels/cuisine/cuisine.glb` (Blender, `tools/blender/cuisine.py`).
## On arrive du bas de l'escalier (Entree_Couloir).
##
## - Le frigo entrouvert barre la pièce d'une nappe de lumière. La flaque la
##   contourne par le haut : flanc du frigo, dessus, puis le plan de travail.
## - Sous la hotte allumée, le deuxième morceau de soi (s'étirer) est piégé ;
##   l'interrupteur de la crédence éteint la hotte.
## - La chatière est trop lourde pour une flaque : on possède le chat qui dort
##   près de l'entrée (dans un corps, la lumière ne brûle pas), on le mène à la
##   porte du jardin. Les éclairs, par la vitre, balaient le sol devant elle.

const PHYS_OCCULTEUR := 2
const PHYS_HOTES := 1 << 6
const MORCEAU := preload("res://scripts/ombre/morceau.gd")
const CHAT := preload("res://scenes/hosts/host_chat_maison.tscn")

@export var titre := "La cuisine"
@export var rayon_interrupteur := 0.3
@export_multiline var message_morceau := "Un morceau de toi revient.\nTu te souviens : à la lumière rasante, une ombre s'étire."

@export_group("Éclairs")
## Les éclairs par la vitre de la porte du jardin (mortels pendant l'éclat).
@export var eclairs_actifs := true
## Temps entre deux orages d'éclairs, en secondes.
@export var periode_eclair := 7.0
## Suite d'éclats (allumé, éteint, allumé...), en secondes.
@export var motif_eclair: PackedFloat32Array = [0.12, 0.1, 0.25]

var _eclair: Light3D
var _t_eclair := 0.0
var _volet: Node3D


func _init() -> void:
	monde_continu = true


func _ready() -> void:
	# Avant super() : le niveau branche les morceaux présents à son _ready, et
	# chaque morceau copie le masque d'occulteurs du joueur.
	(_shadow.get_node("LightSensor") as LightSensor).occluder_mask = PHYS_OCCULTEUR | PHYS_HOTES
	_poser_interrupteur()
	_poser_morceau()
	_poser_chat()
	_eclair = find_child("LUM_Eclair", true, false) as Light3D
	if _eclair:
		_eclair.visible = false
	_volet = find_child("OBJ_Chatiere_Volet", true, false) as Node3D
	super()
	if _hud:
		_hud.show_banner(titre, 3.0)


func _process(delta: float) -> void:
	if _eclair == null:
		return
	if not eclairs_actifs:
		_eclair.visible = false
		return
	_t_eclair = fmod(_t_eclair + delta, periode_eclair)
	_eclair.visible = eclair_allume(_t_eclair)


## Vrai si, `t` secondes après le début d'un cycle, l'éclair est allumé.
func eclair_allume(t: float) -> bool:
	var debut := 0.0
	for i in motif_eclair.size():
		var fin := debut + motif_eclair[i]
		if t >= debut and t < fin:
			return i % 2 == 0
		debut = fin
	return false


## Interrupteur de la hotte, sur la crédence.
func _poser_interrupteur() -> void:
	var bouton := find_child("OBJ_Interrupteur_Hotte", true, false) as MeshInstance3D
	var hotte := find_child("LUM_Hotte", true, false) as Light3D
	if bouton == null or hotte == null:
		return
	var inter := LightSwitch.new()
	inter.name = "Interrupteur_Hotte"
	inter.lights = [hotte]
	inter.target_name = "la hotte"
	inter.prompt_height = 0.15
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var sphere := SphereShape3D.new()
	sphere.radius = rayon_interrupteur
	forme.shape = sphere
	inter.add_child(forme)
	add_child(inter)
	inter.global_position = bouton.global_transform * bouton.get_aabb().get_center()


## Le morceau « s'étirer », sous la hotte.
func _poser_morceau() -> void:
	var repere := find_child("Morceau_Hotte", true, false) as Node3D
	if repere == null:
		return
	var goutte: Morceau = MORCEAU.new()
	goutte.name = "Goutte_Hotte"
	goutte.id = &"goutte_hotte"
	goutte.capacite = &"etirer"
	goutte.message = message_morceau
	add_child(goutte)
	goutte.global_position = repere.global_position


## Le chat de la maison, endormi dans son panier.
func _poser_chat() -> void:
	var panier := find_child("Panier_Chat", true, false) as Node3D
	if panier == null or find_child("Chat", false, false):
		return
	var chat := CHAT.instantiate()
	chat.name = "Chat"
	# Posé avant d'entrer dans l'arbre : sa place de départ (R, retour au
	# panier) est celle de son _ready.
	chat.position = global_transform.affine_inverse() * panier.global_position
	chat.rotation.y = deg_to_rad(-60.0)
	add_child(chat)


## La chatière : le chat pousse le volet, puis on passe au jardin.
func _sur_sortie(zone: ExitZone) -> void:
	if zone.par_hote and _volet and _shadow.possessed:
		var chat := _shadow.possessed
		chat.set_physics_process(false)
		var charniere := Node3D.new()
		add_child(charniere)
		var b := _volet.global_transform * (_volet as MeshInstance3D).get_aabb()
		charniere.global_position = Vector3(b.get_center().x, b.end.y, b.get_center().z)
		_volet.reparent(charniere)
		var t := create_tween().set_parallel()
		t.tween_property(charniere, "rotation:z", deg_to_rad(70.0), 0.35)
		t.tween_property(chat, "global_position", chat.global_position + Vector3.RIGHT * 0.45, 0.5)
		await t.finished
	super(zone)


func _postes_debug() -> Dictionary:
	var postes := super()
	for n in ["Entree_Couloir", "Panier_Chat", "Morceau_Hotte"]:
		var marque := find_child(n, true, false) as Node3D
		if marque:
			postes[n] = marque.global_position
	return postes
