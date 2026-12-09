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
	set_controls_visible(true)


func _process(delta: float) -> void:
	_update_prompt()
	_update_form_prompt(delta)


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
		"%s : se transformer (%s)" % [k.call(&"transform"), _transform_condition()],
		"%s : sprinter (humanoïde)" % k.call(&"sprint"),
		"%s : recommencer la pièce" % k.call(&"reset_room"),
		"1 à 5 : changer de pièce",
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
	_label(panel, "Text").text = text if allowed else text + "  (forme humanoïde requise)"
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
