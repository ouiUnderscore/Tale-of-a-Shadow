class_name IntroCamera
extends Node
## Plan d'ouverture d'un niveau : un long vol de caméra continu et lent à
## travers la pièce (repères du décor), qui finit par plonger sur l'ombre puis
## remonte se fondre dans la caméra de jeu. Bandes noires, titre, commandes
## bloquées pendant le vol ; saut / action / Entrée pour passer.
##
## Le trajet est une spline (Catmull-Rom) qui passe par les `points` ; la
## caméra regarde une seconde spline qui passe par les `cibles`. Le dernier
## point et la dernière cible sont pris sur la caméra de jeu, pour que la fin
## du vol soit exactement son cadrage.
##
## Usage (dans le script du niveau) :
##     var intro := IntroCamera.new()
##     intro.camera_jeu = camera ; intro.ombre = _shadow
##     intro.points = [...] ; intro.cibles = [...]
##     add_child(intro)

signal finished

## Caméra de jeu (cadrage final, masque de rendu et environnement copiés).
@export var camera_jeu: Camera3D
@export var ombre: ShadowController
## Positions de la caméra, dans l'ordre (sans la caméra de jeu, ajoutée à la fin).
@export var points: PackedVector3Array
## Points regardés, un par position.
@export var cibles: PackedVector3Array
## Durée totale du vol, en secondes.
@export var duree: float = 15.0
## Ouverture de la caméra pendant le vol (rejoint celle du jeu à la fin).
@export var fov_vol: float = 50.0
@export var titre: String = ""
@export var sous_titre: String = ""
## Hauteur des bandes noires, en part de la hauteur de l'écran.
@export var bandes: float = 0.11

var _cam: Camera3D
var _t := 0.0
var _fin := false
var _calque: CanvasLayer
var _haut: ColorRect
var _bas: ColorRect
var _titre: Label
var _sous_titre: Label
var _passer: Control
var _hud: Node
var _mot_passer: Label


func _ready() -> void:
	if camera_jeu == null or points.size() < 2 or cibles.size() != points.size():
		push_warning("IntroCamera : caméra de jeu ou trajet manquant.")
		queue_free()
		return
	# Dernier point : la caméra de jeu, regardant devant elle.
	var fin := camera_jeu.global_transform
	points.append(fin.origin)
	cibles.append(fin.origin - fin.basis.z * 3.5)

	_cam = Camera3D.new()
	_cam.name = "CameraIntro"
	_cam.cull_mask = camera_jeu.cull_mask
	_cam.environment = camera_jeu.environment
	_cam.attributes = camera_jeu.attributes
	_cam.near = camera_jeu.near
	_cam.far = camera_jeu.far
	_cam.fov = fov_vol
	add_child(_cam)
	_cam.global_position = points[0]
	_cam.look_at(cibles[0])
	_cam.make_current()

	if ombre:
		ombre.set_physics_process(false)
	# Le HUD peut être un CanvasLayer (pas un CanvasItem) : « visible » existe
	# sur les deux.
	_hud = get_parent().get_node_or_null("Hud")
	if _hud:
		_hud.set(&"visible", false)
	_construire_calque()


## Zéro texte : « passer » se dit par la touche seule, dans le même style
## que les invites du HUD, en bas à droite.
func _touche_passer() -> Control:
	var cap := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.85, 0.82, 0.78, 0.9)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	cap.add_theme_stylebox_override(&"panel", sb)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.name = "Key"
	_mot_passer = lbl
	_ecrire_passer()
	Manette.installer().change.connect(_ecrire_passer)
	lbl.add_theme_color_override(&"font_color", Color(0.05, 0.05, 0.07))
	lbl.add_theme_font_size_override(&"font_size", 16)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(lbl)
	cap.modulate = Color(1, 1, 1, 0.0)
	cap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	cap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return cap


func _ecrire_passer() -> void:
	_mot_passer.text = "%s : passer" % Hud.key_label(&"jump")


func _construire_calque() -> void:
	_calque = CanvasLayer.new()
	_calque.layer = 5
	add_child(_calque)
	_haut = _bande(true)
	_bas = _bande(false)
	_titre = _texte(titre, 44, 0.62)
	_sous_titre = _texte(sous_titre, 20, 0.70)
	_passer = _touche_passer()
	_calque.add_child(_passer)

	var t := create_tween().set_parallel(true)
	t.tween_property(_passer, "modulate:a", 0.55, 1.0).set_delay(1.5)
	if titre != "":
		t.tween_property(_titre, "modulate:a", 1.0, 1.6).set_delay(1.2)
		t.tween_property(_titre, "modulate:a", 0.0, 1.4).set_delay(5.0)
		t.tween_property(_sous_titre, "modulate:a", 0.75, 1.6).set_delay(2.0)
		t.tween_property(_sous_titre, "modulate:a", 0.0, 1.4).set_delay(5.2)


func _bande(en_haut: bool) -> ColorRect:
	var b := ColorRect.new()
	b.color = Color.BLACK
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_anchors_preset(Control.PRESET_TOP_WIDE if en_haut else Control.PRESET_BOTTOM_WIDE)
	_calque.add_child(b)
	return b


func _texte(contenu: String, taille: int, hauteur: float) -> Label:
	var l := Label.new()
	l.text = contenu
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", taille)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.anchor_top = hauteur
	l.anchor_bottom = hauteur
	l.modulate = Color(1, 1, 1, 0.0)
	_calque.add_child(l)
	return l


func _process(delta: float) -> void:
	if _fin:
		return
	_t += delta
	var u := clampf(_t / duree, 0.0, 1.0)
	# Départ et arrivée en douceur, sans trop presser le milieu du vol.
	var s := u - 0.6 * sin(TAU * u) / TAU
	_placer(s)
	# Bandes : entrent vite, sortent pendant la remontée finale.
	var h := get_viewport().get_visible_rect().size.y * bandes
	var ouverture := clampf(_t / 0.8, 0.0, 1.0) * clampf((1.0 - u) / 0.12, 0.0, 1.0)
	_haut.size.y = h * ouverture
	_bas.offset_top = -h * ouverture
	if u >= 1.0:
		_terminer()


func _unhandled_input(event: InputEvent) -> void:
	if _fin or _t < 0.3:
		return
	if event.is_action_pressed(&"jump") or event.is_action_pressed(&"interact") \
			or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_terminer()


## Position et regard au paramètre s (0 = départ, 1 = caméra de jeu).
func _placer(s: float) -> void:
	var pos := _spline(points, s)
	var cible := _spline(cibles, s)
	if pos.distance_squared_to(cible) > 1e-6:
		_cam.look_at_from_position(pos, cible)
	_cam.fov = lerpf(fov_vol, camera_jeu.fov, smoothstep(0.8, 1.0, s))


func _spline(p: PackedVector3Array, s: float) -> Vector3:
	var n := p.size() - 1
	var x := s * n
	var i := mini(floori(x), n - 1)
	var f := x - i
	var a := p[maxi(i - 1, 0)]
	var b := p[i]
	var c := p[i + 1]
	var d := p[mini(i + 2, n)]
	return b.cubic_interpolate(c, a, d, f)


func _terminer() -> void:
	_fin = true
	camera_jeu.make_current()
	if ombre:
		ombre.set_physics_process(true)
	if _hud:
		_hud.set(&"visible", true)
	var t := create_tween().set_parallel(true)
	for n in [_titre, _sous_titre, _passer]:
		t.tween_property(n, "modulate:a", 0.0, 0.3)
	t.tween_property(_haut, "size:y", 0.0, 0.4)
	t.tween_property(_bas, "offset_top", 0.0, 0.4)
	t.chain().tween_callback(queue_free)
	finished.emit()
