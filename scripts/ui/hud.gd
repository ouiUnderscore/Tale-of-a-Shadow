class_name Hud
extends CanvasLayer
## HUD allégé (GDD, « Interface UI / HUD ») :
## - commandes affichables / masquables (touche H) ;
## - icône/touche au-dessus du décor interactif quand l'ombre est proche ;
## - pas de barre de vie : la taille de la tache montre l'encre restante ;
## - pas d'indice ni de mini-carte ;
## - écran de game over quand l'ombre a fondu dans la lumière.

## L'ombre suivie par le HUD (assignée par le niveau). La liste des
## commandes dépend de sa règle de transformation.
var shadow: ShadowController:
	set(value):
		shadow = value
		if is_node_ready():
			refresh_controls_text()

@onready var _game_over: Control = $GameOver
@onready var _prompt: Control = $Prompt
@onready var _prompt_key: Label = $Prompt/Row/KeyCap/Key
@onready var _prompt_text: Label = $Prompt/Row/Text
@onready var _controls: Control = $Controls
@onready var _controls_hint: Control = $ControlsHint

# Deuxième icône (A, déplacer) et indication de transformation (F), créées
# en copiant l'icône E pour garder le même style.
var _move_prompt: Control
var _host_prompt: Control
var _ink_gauge: Control
var _ink_bar: ProgressBar
var _ink_label: Label
var _banner: Label
var _banner_left: float = 0.0
var _form_prompt: Control
var _refusal_text: String = ""
var _refusal_left: float = 0.0


func _ready() -> void:
	_game_over.visible = false
	_prompt.visible = false
	_move_prompt = _prompt.duplicate()
	_move_prompt.name = "MovePrompt"
	add_child(_move_prompt)
	_form_prompt = _prompt.duplicate()
	_form_prompt.name = "FormPrompt"
	add_child(_form_prompt)
	refresh_controls_text()
	_host_prompt = _prompt.duplicate()
	_host_prompt.name = "HostPrompt"
	add_child(_host_prompt)
	_build_ink_gauge()
	_build_banner()
	set_controls_visible(true)


func _process(delta: float) -> void:
	_update_prompt()
	_update_form_prompt(delta)
	_update_possession(delta)


# --- Game over ---------------------------------------------------------------

func show_game_over() -> void:
	_game_over.visible = true


func hide_game_over() -> void:
	_game_over.visible = false


func is_game_over_visible() -> bool:
	return _game_over.visible


# --- Commandes ---------------------------------------------------------------

func toggle_controls() -> void:
	set_controls_visible(not _controls.visible)


## Liste des commandes, avec les touches actuelles (réaffectables).
func refresh_controls_text() -> void:
	var k := ControlsConfig.label_for_action
	var lines := [
		"COMMANDES",
		"%s%s%s%s / flèches : se déplacer" % [k.call(&"move_forward"), k.call(&"move_left"), k.call(&"move_back"), k.call(&"move_right")],
		"%s : sauter" % k.call(&"jump"),
		"%s : activer / désactiver" % k.call(&"interact"),
		"%s : déplacer un objet (humanoïde)" % k.call(&"grab"),
		"Flaque dans le noir : pousser contre un mur pour y monter, %s pour s'en décrocher" % k.call(&"jump"),
		"%s : se transformer (%s)" % [k.call(&"transform"), _transform_condition()],
		"%s : sprinter (humanoïde)" % k.call(&"sprint"),
		"%s : posséder / quitter un hôte (sur sa trace)" % k.call(&"possess"),
		"%s : s'étirer le long d'une ombre portée (maintenir : s'y laisser porter)" % k.call(&"etirer"),
		"%s : recommencer la pièce" % k.call(&"reset_room"),
		"1 à 7 : aller à une pièce de la maison (Maj : salles de test)",
		"F1 : debug de la lumière (F2-F4 : outils)",
		"%s : masquer les commandes" % k.call(&"toggle_controls"),
		"Échap : menu (options, quitter)",
	]
	($Controls/List as Label).text = "
".join(lines)
	($ControlsHint as Label).text = "%s : afficher les commandes" % k.call(&"toggle_controls")


## Condition de transformation affichée.
func _transform_condition() -> String:
	return "dans le noir total"


func set_controls_visible(value: bool) -> void:
	_controls.visible = value
	_controls_hint.visible = not value


func are_controls_visible() -> bool:
	return _controls.visible


# --- Icône d'interaction -----------------------------------------------------

func is_prompt_visible() -> bool:
	return _prompt.visible


func get_prompt_text() -> String:
	return _prompt_text.text


func is_move_prompt_visible() -> bool:
	return _move_prompt.visible


func get_move_prompt_text() -> String:
	return _label(_move_prompt, "Text").text


func is_form_prompt_visible() -> bool:
	return _form_prompt.visible


func get_form_prompt_text() -> String:
	return _label(_form_prompt, "Text").text


## Message bref quand la transformation est refusée.
func show_transform_refused(reason: String) -> void:
	_refusal_text = "Impossible : " + reason
	_refusal_left = 2.0


## Libellé de la touche d'une action selon le clavier (AZERTY, QWERTY...).
static func key_label(action: StringName) -> String:
	return ControlsConfig.label_for_action(action)


func _update_prompt() -> void:
	var alive := shadow != null and not shadow.is_dead
	var a := _place(_prompt, shadow.focus_activate if alive else null, &"interact", Rect2())
	var occupied := Rect2(_prompt.position, _prompt.size) if a else Rect2()
	_place(_move_prompt, shadow.focus_move if alive else null, &"grab", occupied)


## Place une icône au-dessus de son élément ; renvoie vrai si elle est affichée.
func _place(panel: Control, target: Interactable, action: StringName, avoid: Rect2) -> bool:
	var camera := get_viewport().get_camera_3d()
	if target == null or camera == null:
		panel.visible = false
		return false
	var world_pos := target.get_prompt_position()
	if camera.is_position_behind(world_pos):
		panel.visible = false
		return false
	var allowed := target.can_interact(shadow)
	_label(panel, "Key").text = key_label(action)
	var text := target.get_prompt()
	_label(panel, "Text").text = text if allowed else "%s  (%s)" % [text, target.get_requirement_text()]
	panel.modulate = Color(1, 1, 1, 1) if allowed else Color(1, 1, 1, 0.45)
	panel.visible = true
	panel.reset_size()
	var screen := camera.unproject_position(world_pos)
	var pos := (screen - Vector2(panel.size.x * 0.5, panel.size.y)).round()
	# Deux icônes au même endroit (projecteur : A et E) : on empile.
	if avoid.has_area() and avoid.intersects(Rect2(pos, panel.size)):
		pos.y = avoid.position.y - panel.size.y - 6.0
	panel.position = pos
	return true


## Indication en bas de l'écran : « F  Se transformer » quand c'est possible,
## « F  Redevenir flaque » en forme humanoïde, ou la raison d'un refus.
func _update_form_prompt(delta: float) -> void:
	_refusal_left = maxf(_refusal_left - delta, 0.0)
	var text := ""
	var dim := false
	if shadow and not shadow.is_dead:
		# Le refus s'efface dès que la transformation redevient possible.
		if shadow.form == ShadowController.Form.FLAT and shadow.can_transform():
			_refusal_left = 0.0
		if _refusal_left > 0.0:
			text = _refusal_text
			dim = true
		elif shadow.form == ShadowController.Form.HUMAN:
			text = "Redevenir flaque"
		elif shadow.can_transform():
			text = "Se transformer"
	if text.is_empty():
		_form_prompt.visible = false
		return
	_label(_form_prompt, "Key").text = key_label(&"transform")
	_label(_form_prompt, "Text").text = text
	_form_prompt.modulate = Color(1, 1, 1, 0.6 if dim else 1.0)
	_form_prompt.visible = true
	_form_prompt.reset_size()
	var view := get_viewport().get_visible_rect().size
	_form_prompt.position = Vector2((view.x - _form_prompt.size.x) * 0.5, view.y - _form_prompt.size.y - 28.0).round()


func _label(panel: Control, which: String) -> Label:
	return panel.get_node("Row/KeyCap/Key" if which == "Key" else "Row/Text") as Label


# --- Possession --------------------------------------------------------------

func is_host_prompt_visible() -> bool:
	return _host_prompt.visible


func get_host_prompt_text() -> String:
	return _label(_host_prompt, "Text").text


func is_ink_gauge_visible() -> bool:
	return _ink_gauge.visible


func get_ink_gauge_value() -> float:
	return _ink_bar.value


## Message centré en haut de l'écran (ex. sortie atteinte).
func show_banner(text: String, duration: float = 3.0) -> void:
	_banner.text = text
	_banner_left = duration
	_banner.visible = true


func get_banner_text() -> String:
	return _banner.text if _banner.visible else ""


func _update_possession(delta: float) -> void:
	_banner_left = maxf(_banner_left - delta, 0.0)
	_banner.visible = _banner_left > 0.0
	var alive := shadow != null and not shadow.is_dead
	# Jauge d'encre pendant la possession (GDD : posséder coûte de l'encre).
	var host: PossessableHost = shadow.possessed if alive else null
	_ink_gauge.visible = host != null
	if host:
		_ink_bar.value = shadow.get_possession_left() * 100.0
		_ink_label.text = "Encre : dans %s" % host.host_name
		var low := shadow.get_possession_left() < 0.25
		_ink_bar.modulate = Color(1.0, 0.55, 0.45) if low else Color.WHITE
	# Icône « P  Posséder le chat » au-dessus de l'hôte dont on touche la trace,
	# ou « P  Quitter le chat » pendant la possession.
	var target: PossessableHost = host if host else (shadow.focus_host if alive else null)
	var camera := get_viewport().get_camera_3d()
	if host:
		# Pendant la possession : en bas de l'écran (à la place de « F »),
		# pour ne pas recouvrir les icônes E au-dessus du décor.
		_label(_host_prompt, "Key").text = key_label(&"possess")
		_label(_host_prompt, "Text").text = "Quitter " + host.host_name
		_host_prompt.visible = true
		_host_prompt.reset_size()
		var view := get_viewport().get_visible_rect().size
		_host_prompt.position = Vector2((view.x - _host_prompt.size.x) * 0.5, view.y - _host_prompt.size.y - 28.0).round()
		return
	if target == null or camera == null:
		_host_prompt.visible = false
		return
	var world_pos := target.global_position + Vector3.UP * (_host_height(target) + 0.4)
	if camera.is_position_behind(world_pos):
		_host_prompt.visible = false
		return
	_label(_host_prompt, "Key").text = key_label(&"possess")
	var charging := shadow.possess_target == target
	_label(_host_prompt, "Text").text = "Possession…" if charging else "Posséder " + target.host_name
	_host_prompt.visible = true
	_host_prompt.reset_size()
	var screen := camera.unproject_position(world_pos)
	_host_prompt.position = (screen - Vector2(_host_prompt.size.x * 0.5, _host_prompt.size.y)).round()


func _host_height(host: PossessableHost) -> float:
	var col := host.get_node_or_null("Collision") as CollisionShape3D
	if col and col.shape is CapsuleShape3D:
		return (col.shape as CapsuleShape3D).height
	if col and col.shape is BoxShape3D:
		return (col.shape as BoxShape3D).size.y
	return 1.5


func _build_ink_gauge() -> void:
	var panel := PanelContainer.new()
	panel.name = "InkGauge"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.5)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override(&"panel", sb)
	panel.position = Vector2(20, 20)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	panel.add_child(box)
	_ink_label = Label.new()
	_ink_label.add_theme_color_override(&"font_color", Color(0.78, 0.76, 0.72))
	_ink_label.add_theme_font_size_override(&"font_size", 16)
	box.add_child(_ink_label)
	_ink_bar = ProgressBar.new()
	_ink_bar.custom_minimum_size = Vector2(240, 16)
	_ink_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.32, 0.38, 0.7)
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.1, 0.12)
	bg.set_corner_radius_all(4)
	_ink_bar.add_theme_stylebox_override(&"fill", fill)
	_ink_bar.add_theme_stylebox_override(&"background", bg)
	box.add_child(_ink_bar)
	add_child(panel)
	_ink_gauge = panel
	_ink_gauge.visible = false


func _build_banner() -> void:
	_banner = Label.new()
	_banner.name = "Banner"
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-200, 60)
	_banner.custom_minimum_size = Vector2(400, 0)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override(&"font_size", 32)
	_banner.add_theme_color_override(&"font_color", Color(0.85, 0.83, 0.79))
	_banner.add_theme_color_override(&"font_outline_color", Color(0, 0, 0))
	_banner.add_theme_constant_override(&"outline_size", 6)
	_banner.visible = false
	add_child(_banner)
