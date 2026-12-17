class_name Hud
extends CanvasLayer
## HUD sans texte (règle « zéro texte », docs/maison_tutoriel.md) :
## - au-dessus du décor utilisable, la touche seule (E, A, P), grisée quand
##   l'action n'est pas possible ;
## - en bas de l'écran, la touche de transformation quand elle est possible,
##   grisée un instant quand elle est refusée (avec le son du refus) ;
## - pas de barre de vie : la taille de la tache montre l'encre restante ;
##   pendant une possession, une simple jauge ;
## - ni bannière, ni écran de game over, ni liste des commandes (elle est
##   dans le menu pause, page Commandes).

## L'ombre suivie par le HUD (assignée par le niveau).
var shadow: ShadowController

const GRISE := 0.45

@onready var _prompt: Control = $Prompt

# Les autres touches sont des copies de la première, pour garder le style.
var _move_prompt: Control
var _form_prompt: Control
var _host_prompt: Control
var _ink_gauge: Control
var _ink_bar: ProgressBar
var _refusal_left: float = 0.0


func _ready() -> void:
	_prompt.visible = false
	_move_prompt = _prompt.duplicate()
	_move_prompt.name = "MovePrompt"
	add_child(_move_prompt)
	_form_prompt = _prompt.duplicate()
	_form_prompt.name = "FormPrompt"
	add_child(_form_prompt)
	_host_prompt = _prompt.duplicate()
	_host_prompt.name = "HostPrompt"
	add_child(_host_prompt)
	_build_ink_gauge()


func _process(delta: float) -> void:
	_update_prompt()
	_update_form_prompt(delta)
	_update_possession()


## Libellé de la touche d'une action selon le clavier (AZERTY, QWERTY...).
static func key_label(action: StringName) -> String:
	return ControlsConfig.label_for_action(action)


# --- Touches au-dessus du décor ------------------------------------------------

func is_prompt_visible() -> bool:
	return _prompt.visible


func get_prompt_key() -> String:
	return _key(_prompt).text


func is_prompt_dim() -> bool:
	return _prompt.modulate.a < 0.99


func is_move_prompt_visible() -> bool:
	return _move_prompt.visible


func get_move_prompt_key() -> String:
	return _key(_move_prompt).text


func is_move_prompt_dim() -> bool:
	return _move_prompt.modulate.a < 0.99


func _update_prompt() -> void:
	var alive := shadow != null and not shadow.is_dead
	var a := _place(_prompt, shadow.focus_activate if alive else null, &"interact", Rect2())
	var occupied := Rect2(_prompt.position, _prompt.size) if a else Rect2()
	_place(_move_prompt, shadow.focus_move if alive else null, &"grab", occupied)


## Place une touche au-dessus de son élément ; renvoie vrai si elle est affichée.
func _place(panel: Control, target: Interactable, action: StringName, avoid: Rect2) -> bool:
	var camera := get_viewport().get_camera_3d()
	if target == null or camera == null:
		panel.visible = false
		return false
	var world_pos := target.get_prompt_position()
	if camera.is_position_behind(world_pos):
		panel.visible = false
		return false
	_key(panel).text = key_label(action)
	panel.modulate = Color(1, 1, 1, 1.0 if target.can_interact(shadow) else GRISE)
	panel.visible = true
	panel.reset_size()
	var screen := camera.unproject_position(world_pos)
	var pos := (screen - Vector2(panel.size.x * 0.5, panel.size.y)).round()
	# Deux touches au même endroit (projecteur : A et E) : on empile.
	if avoid.has_area() and avoid.intersects(Rect2(pos, panel.size)):
		pos.y = avoid.position.y - panel.size.y - 6.0
	panel.position = pos
	return true


# --- Transformation ------------------------------------------------------------

func is_form_prompt_visible() -> bool:
	return _form_prompt.visible


func get_form_prompt_key() -> String:
	return _key(_form_prompt).text


func is_form_prompt_dim() -> bool:
	return _form_prompt.modulate.a < 0.99


## Transformation refusée : la touche reste un instant, grisée (`reason` sert
## au debug et aux tests, il n'est pas affiché).
func show_transform_refused(_reason: String) -> void:
	_refusal_left = 2.0


## En bas de l'écran : la touche quand on peut se transformer (ou redevenir
## flaque), grisée après un refus.
func _update_form_prompt(delta: float) -> void:
	_refusal_left = maxf(_refusal_left - delta, 0.0)
	var montrer := false
	var grise := false
	if shadow and not shadow.is_dead:
		# Le refus s'efface dès que la transformation redevient possible.
		if shadow.form == ShadowController.Form.FLAT and shadow.can_transform():
			_refusal_left = 0.0
		if _refusal_left > 0.0:
			montrer = true
			grise = true
		elif shadow.form == ShadowController.Form.HUMAN or shadow.can_transform():
			montrer = true
	if not montrer:
		_form_prompt.visible = false
		return
	_key(_form_prompt).text = key_label(&"transform")
	_form_prompt.modulate = Color(1, 1, 1, GRISE if grise else 1.0)
	_form_prompt.visible = true
	_form_prompt.reset_size()
	var view := get_viewport().get_visible_rect().size
	_form_prompt.position = Vector2((view.x - _form_prompt.size.x) * 0.5, view.y - _form_prompt.size.y - 28.0).round()


# --- Possession (salles de test) -------------------------------------------------

func is_host_prompt_visible() -> bool:
	return _host_prompt.visible


func get_host_prompt_key() -> String:
	return _key(_host_prompt).text


## Possession en cours (l'ombre de l'hôte noircit) : la touche s'estompe.
func is_host_prompt_dim() -> bool:
	return _host_prompt.modulate.a < 0.99


func is_ink_gauge_visible() -> bool:
	return _ink_gauge.visible


func get_ink_gauge_value() -> float:
	return _ink_bar.value


func _update_possession() -> void:
	var alive := shadow != null and not shadow.is_dead
	# Jauge d'encre pendant la possession (GDD : posséder coûte de l'encre).
	var host: PossessableHost = shadow.possessed if alive else null
	_ink_gauge.visible = host != null
	if host:
		_ink_bar.value = shadow.get_possession_left() * 100.0
		var low := shadow.get_possession_left() < 0.25
		_ink_bar.modulate = Color(1.0, 0.55, 0.45) if low else Color.WHITE
	# Touche P au-dessus de l'hôte dont on touche la trace ; pendant la
	# possession, en bas de l'écran (pour quitter).
	var target: PossessableHost = host if host else (shadow.focus_host if alive else null)
	var camera := get_viewport().get_camera_3d()
	if target == null or camera == null:
		_host_prompt.visible = false
		return
	_key(_host_prompt).text = key_label(&"possess")
	_host_prompt.modulate = Color(1, 1, 1, 0.7 if shadow.possess_target == target else 1.0)
	_host_prompt.visible = true
	_host_prompt.reset_size()
	if host:
		var view := get_viewport().get_visible_rect().size
		_host_prompt.position = Vector2((view.x - _host_prompt.size.x) * 0.5, view.y - _host_prompt.size.y - 28.0).round()
		return
	var world_pos := target.global_position + Vector3.UP * (_host_height(target) + 0.4)
	if camera.is_position_behind(world_pos):
		_host_prompt.visible = false
		return
	var screen := camera.unproject_position(world_pos)
	_host_prompt.position = (screen - Vector2(_host_prompt.size.x * 0.5, _host_prompt.size.y)).round()


func _host_height(host: PossessableHost) -> float:
	var col := host.get_node_or_null("Collision") as CollisionShape3D
	if col and col.shape is CapsuleShape3D:
		return (col.shape as CapsuleShape3D).height
	if col and col.shape is BoxShape3D:
		return (col.shape as BoxShape3D).size.y
	return 1.5


func _key(panel: Control) -> Label:
	return panel.get_node("KeyCap/Key") as Label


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
	panel.add_child(_ink_bar)
	add_child(panel)
	_ink_gauge = panel
	_ink_gauge.visible = false
