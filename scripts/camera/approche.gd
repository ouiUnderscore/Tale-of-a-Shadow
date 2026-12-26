class_name Approche
extends Node
## La caméra du jeu s'approche d'elle pendant ses petites manies (26/12), créée par
## Manies. De loin elle est toute petite : sans cela, on ne la verrait pas s'occuper.
##
## Elle vient lentement, après un long moment sans rien toucher, et repart à la
## première touche, au premier mouvement de souris, ou dès que quelque chose la
## préoccupe : on retrouve la pièce entière en une demi-seconde.
##
## C'est la caméra de la pièce elle-même, qui avance le long de son regard vers elle.
## Le déplacement n'existe que pour l'affichage : il est posé après tout le monde et
## retiré avant le premier calcul de l'image suivante. Les pièces, les cinématiques et
## le sens des touches ne voient que le plan normal.

## Sans rien toucher depuis (s) ; puis le temps pour venir, et pour repartir.
const ATTENTE := 15.0
const VENIR := 4.0
const PARTIR := 0.5
## La souris a bougé pour de bon : tant de pixels en une demi-seconde.
const SOURIS := 25.0
## La hauteur de ce qu'on voit autour d'elle, une fois près (échelle 1, m).
const CADRE_DEBOUT := 4.8
const CADRE_FLAQUE := 3.8

var manies: Manies
## 0 : le plan du jeu ; 1 : près d'elle.
var part := 0.0
## Sa distance à elle, affichée en dernier (m).
var distance := 0.0

var _souris := 0.0       # depuis le dernier vrai mouvement de souris (s)
var _bouge := 0.0        # ce qu'elle vient de parcourir (pixels)
var _cam: Camera3D
var _plan := Transform3D.IDENTITY
var _posee := false
var _recul := 0.0


func _init() -> void:
	name = &"Approche"
	process_priority = 1000      # après la caméra et tous ceux qui la lisent


func _ready() -> void:
	get_tree().physics_frame.connect(_retirer)
	get_tree().process_frame.connect(_retirer)


func _exit_tree() -> void:
	_lacher()


func _input(event: InputEvent) -> void:
	# Posée sur la table, une souris peut trembler toute seule : cela ne compte pas.
	if event is InputEventMouseMotion:
		_bouge += (event as InputEventMouseMotion).screen_relative.length()
		if _bouge > SOURIS:
			_souris = 0.0


func _process(delta: float) -> void:
	_souris += delta
	_bouge = maxf(_bouge - SOURIS * 2.0 * delta, 0.0)
	var cam := get_viewport().get_camera_3d()
	if cam != _cam:
		_lacher()      # un autre plan, une cinématique : elle garde le sien
		_cam = cam
	if cam == null:
		return
	var voulue := manies.sans_rien() > ATTENTE and _souris > ATTENTE and cam.projection == Camera3D.PROJECTION_PERSPECTIVE
	if voulue and part == 0.0:
		_recul = _place(cam)
	var avant := part
	part = move_toward(part, 1.0 if voulue and _recul > 0.0 else 0.0, delta / (VENIR if voulue else PARTIR))
	if part > 0.0:
		if avant == 0.0:
			cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_poser()
	elif avant > 0.0:
		part = avant
		_lacher()


## Son visage et ses mains, au milieu de l'image.
func _elle() -> Vector3:
	var o := manies.ombre
	return o.global_position + Vector3.UP * o.echelle * lerpf(0.12, 0.62, o.morph)


func _poser() -> void:
	_plan = _cam.global_transform
	_posee = true
	var elle := _elle()
	var loin := _plan.origin.distance_to(elle)
	if loin <= _recul:
		return
	# Elle grandit régulièrement à l'image, et glisse vers le milieu en même temps.
	var x := smoothstep(0.0, 1.0, part)
	var ou := elle + (_plan.origin - elle) / loin * loin * pow(_recul / loin, x)
	var tourne := _plan.basis.get_rotation_quaternion().slerp(Basis.looking_at(elle - _plan.origin).get_rotation_quaternion(), x)
	_cam.global_transform = Transform3D(Basis(tourne), ou)
	distance = ou.distance_to(elle)


## Le plan normal revient, avant que quiconque ne le lise.
func _retirer() -> void:
	if _posee and is_instance_valid(_cam):
		_cam.global_transform = _plan
	_posee = false


func _lacher() -> void:
	_retirer()
	if part > 0.0 and is_instance_valid(_cam):
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		if _cam.is_inside_tree():
			_cam.reset_physics_interpolation()
	part = 0.0


## À quelle distance d'elle s'arrêter ; 0 : un meuble la cache, on ne vient pas (la
## caméra le traverserait).
func _place(cam: Camera3D) -> float:
	var o := manies.ombre
	if not _on_la_voit(cam):
		return 0.0
	return lerpf(CADRE_FLAQUE, CADRE_DEBOUT, o.morph) * o.echelle * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)


func _on_la_voit(cam: Camera3D) -> bool:
	var o := manies.ombre
	var d := o.global_position + Vector3.UP * o.echelle * lerpf(0.3, 1.0, o.morph)
	var sauf: Array[RID] = [o.get_rid()]
	for i in 12:
		var q := PhysicsRayQueryParameters3D.create(d, cam.global_position, 1, sauf)
		var bute := o.get_world_3d().direct_space_state.intersect_ray(q)
		if bute.is_empty():
			return true
		if _se_voit(bute["collider"]):
			return false
		sauf.append(bute["rid"])
	return false


## Les murs et les plafonds du côté de la caméra ne sont pas dessinés (ils ne font que
## leur ombre), les bords invisibles non plus : le regard passe.
static func _se_voit(corps: Node) -> bool:
	var formes: Array[Node] = corps.find_children("*", "GeometryInstance3D", true, false)
	if corps.get_parent() is GeometryInstance3D:
		formes.append(corps.get_parent())
	for f: GeometryInstance3D in formes:
		if f.is_visible_in_tree() and f.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			return true
	return false
