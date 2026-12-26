class_name Cinematique
extends Node
## Petite mise en scène d'action clé : la caméra quitte le plan de jeu pour
## des plans rapprochés, bandes noires, arrêt sur image et ralenti à l'impact,
## puis revient en douceur au cadrage de jeu. Le HUD est masqué pendant ce temps.
##
## Usage (coroutine, dans le script du niveau) :
##     var cin := Cinematique.new()
##     add_child(cin)
##     cin.demarrer(camera_jeu)
##     cin.couper(position, cible)                  # plan coupé
##     cin.plan(position, cible, 1.2)               # mouvement de caméra
##     cin.plan(position, func(): return lampe.global_position, 0.8)  # cible suivie
##     cin.impact(0.07, 0.35, 0.45)                 # arrêt sur image puis ralenti
##     await cin.terminer(0.9)

signal fini

## Hauteur des bandes noires, en part de la hauteur de l'écran.
@export var bandes: float = 0.1
## Ouverture de la caméra pendant les plans rapprochés.
@export var fov: float = 42.0

var _jeu: Camera3D
var _cam: Camera3D
var _hud: Node
var _calque: CanvasLayer
var _haut: ColorRect
var _bas: ColorRect
var _ouverture := 0.0
var _ouverture_cible := 0.0

# Mouvement en cours : de (_p0, _c0) vers (_p1, cible), sur _duree secondes.
var _p0: Vector3
var _p1: Vector3
var _c0: Vector3
var _cible: Variant = Vector3.ZERO     # Vector3, Node3D ou Callable -> Vector3
var _c_courante: Vector3
var _t := 1.0
var _duree := 0.0
var _fov0 := 0.0
var _fov1 := 0.0
var _ralenti: Tween
var _secousse: Tween
## Les zones de caméra du niveau, coupées pendant la cinématique (sinon elles
## rendent la main à leur caméra à l'image suivante).
var _zones: Array[Node] = []
## Celle que l'on regarde de près (`sur_elle`).
var _elle: ShadowController


func demarrer(camera_jeu: Camera3D) -> void:
	_jeu = camera_jeu
	_cam = Camera3D.new()
	_cam.name = "CameraCinematique"
	_cam.cull_mask = _jeu.cull_mask
	_cam.environment = _jeu.environment
	_cam.attributes = _jeu.attributes
	_cam.near = minf(_jeu.near, 0.02)
	_cam.far = _jeu.far
	add_child(_cam)
	_cam.global_transform = _jeu.global_transform
	_cam.fov = _jeu.fov
	_p1 = _cam.global_position
	_c_courante = _p1 - _cam.global_basis.z * 3.0
	_cible = _c_courante
	_fov1 = _jeu.fov
	_cam.make_current()
	for zone in get_tree().current_scene.find_children("*", "CameraZone", true, false) if get_tree().current_scene else []:
		if zone.process_mode != Node.PROCESS_MODE_DISABLED:
			zone.process_mode = Node.PROCESS_MODE_DISABLED
			_zones.append(zone)
	_hud = get_parent().get_node_or_null("Hud")
	if _hud:
		_hud.set(&"visible", false)
	_calque = CanvasLayer.new()
	_calque.layer = 5
	add_child(_calque)
	_haut = _bande(Control.PRESET_TOP_WIDE)
	_bas = _bande(Control.PRESET_BOTTOM_WIDE)
	_ouverture_cible = 1.0


## Plan coupé : la caméra y est tout de suite.
func couper(position: Vector3, cible: Variant) -> void:
	_p0 = position
	_p1 = position
	_cible = cible
	_c_courante = _eval(cible)
	_c0 = _c_courante
	_t = 1.0
	_fov1 = fov
	_cam.fov = fov
	_appliquer()


## Mouvement de caméra vers `position`, en regardant `cible` (fixe ou suivie).
func plan(position: Vector3, cible: Variant, duree: float, ouverture: float = -1.0) -> void:
	_p0 = _cam.global_position
	_p1 = position
	_c0 = _c_courante
	_cible = cible
	_fov0 = _cam.fov
	_fov1 = fov if ouverture < 0.0 else ouverture
	_duree = maxf(duree, 0.001)
	_t = 0.0


## Un gros plan sur elle, du côté d'où le jeu la voit, tourné de `tour` (rad) : `recul`
## et `haut` (m) autour de son visage. Un meuble devant : on tourne jusqu'à la voir.
func sur_elle(ombre: ShadowController, recul := 0.5, haut := 0.16, tour := 0.0, ouverture := 34.0) -> void:
	_elle = ombre
	_reperes(false)
	var visage := func() -> Vector3:
		if not is_instance_valid(ombre):
			return _c_courante
		return ombre.global_position + Vector3.UP * ombre.echelle * lerpf(0.28, 0.95, ombre.morph)
	var vise: Vector3 = visage.call()
	var vers := (_jeu.global_position - vise) * Vector3(1, 0, 1)
	vers = vers.normalized().rotated(Vector3.UP, tour) if vers.length() > 0.01 else Vector3.BACK
	var espace := ombre.get_world_3d().direct_space_state
	var ou := vise + vers * recul + Vector3.UP * haut
	for i in 13:
		var a := ceilf(i * 0.5) * 0.5 * (1.0 if i % 2 == 0 else -1.0)
		var p := vise + vers.rotated(Vector3.UP, a) * recul + Vector3.UP * haut
		var q := PhysicsRayQueryParameters3D.create(vise, p + (p - vise).normalized() * 0.06, 0x7FFFFFFF, [ombre.get_rid()])
		if espace.intersect_ray(q).is_empty():
			ou = p
			break
	var avant := fov
	fov = ouverture
	couper(ou, visage)
	fov = avant
	# La caméra respire : elle s'approche à peine.
	plan(ou.lerp(vise, 0.1), visage, 2.5, ouverture)


## La cinématique entière sans ces repères ; ils reviennent avec la caméra de jeu.
func sans_reperes(ombre: ShadowController) -> void:
	_elle = ombre
	_reperes(false)


## De près, le halo et la silhouette du joueur dessineraient une assiette.
func _reperes(montrer: bool) -> void:
	if not is_instance_valid(_elle):
		return
	for nom in ["Halo", "Silhouette"]:
		(_elle.get_node(nom) as VisualInstance3D).layers = 1 if montrer else 0


## La maison tremble : l'image bouge de `force` mètres, et se calme.
func secouer(force: float, duree: float) -> void:
	if _secousse:
		_secousse.kill()
	_secousse = create_tween()
	_secousse.tween_method(func(f: float):
		_cam.h_offset = f * randf_range(-1.0, 1.0)
		_cam.v_offset = f * randf_range(-1.0, 1.0), force, 0.0, duree)


## Arrêt sur image (`gel` s réelles) puis ralenti (`echelle`, `duree` s réelles).
func impact(gel: float, echelle: float, duree: float) -> void:
	if _ralenti:
		_ralenti.kill()
	Engine.time_scale = 0.03
	_ralenti = create_tween().set_ignore_time_scale(true)
	_ralenti.tween_interval(gel)
	_ralenti.tween_callback(func(): Engine.time_scale = echelle)
	_ralenti.tween_interval(duree)
	_ralenti.tween_method(func(x: float): Engine.time_scale = x, echelle, 1.0, 0.25)


## Retour au cadrage de jeu, puis la caméra de jeu reprend la main.
## Une ligne de texte dans la bande noire du bas, qui apparaît et s'efface
## (le peu de mots du jeu : une situation, jamais une solution).
func texte(ligne: String, duree: float) -> void:
	if _calque == null:
		return
	var l := Label.new()
	l.text = ligne
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var h := get_viewport().get_visible_rect().size.y * bandes
	l.offset_top = -h
	l.add_theme_font_size_override(&"font_size", int(h * 0.32))
	l.add_theme_color_override(&"font_color", Color(0.85, 0.87, 0.92))
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calque.add_child(l)
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(l, "modulate:a", 1.0, 0.6)
	t.tween_interval(maxf(duree - 1.4, 0.2))
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)


func terminer(duree: float) -> void:
	var fin := _jeu.global_transform
	plan(fin.origin, fin.origin - fin.basis.z * 3.0, duree, _jeu.fov)
	_ouverture_cible = 0.0
	await get_tree().create_timer(duree, true, false, true).timeout
	_jeu.make_current()
	for zone in _zones:
		if is_instance_valid(zone):
			zone.process_mode = Node.PROCESS_MODE_INHERIT
	_zones.clear()
	if _hud:
		_hud.set(&"visible", true)
	Engine.time_scale = 1.0
	fini.emit()
	queue_free()


func _exit_tree() -> void:
	_reperes(true)
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if _cam == null:
		return
	# Temps réel : la caméra garde son rythme pendant le ralenti.
	var reel := delta / maxf(Engine.time_scale, 0.001)
	if _t < 1.0:
		_t = minf(_t + reel / _duree, 1.0)
	_appliquer()
	_ouverture = move_toward(_ouverture, _ouverture_cible, reel * 3.0)
	var h := get_viewport().get_visible_rect().size.y * bandes * _ouverture
	_haut.size.y = h
	_bas.offset_top = -h


func _appliquer() -> void:
	var e := _t * _t * (3.0 - 2.0 * _t)
	var pos := _p0.lerp(_p1, e)
	_c_courante = _c0.lerp(_eval(_cible), e)
	_cam.fov = lerpf(_fov0, _fov1, e) if _t < 1.0 else _fov1
	if pos.distance_squared_to(_c_courante) > 1e-6:
		_cam.look_at_from_position(pos, _c_courante)


func _eval(cible: Variant) -> Vector3:
	if cible is Callable:
		return (cible as Callable).call()
	if cible is Node3D:
		return (cible as Node3D).global_position
	return cible


func _bande(preset: Control.LayoutPreset) -> ColorRect:
	var b := ColorRect.new()
	b.color = Color.BLACK
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_anchors_preset(preset)
	_calque.add_child(b)
	return b
