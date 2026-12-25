class_name PauseMenu
extends CanvasLayer
## Menu pause (Échap / Start) : Reprendre, Réglages, Menu principal, Quitter. La
## partie s'enregistre toute seule à chaque passage de pièce.
## Le jeu est en pause tant que le menu est ouvert. Échap revient en arrière
## (Réglages → page principale → jeu). Le menu du début (MenuTitre) passe devant.

signal opened
signal closed

const CHAMBRE := "res://scenes/levels/chambre.tscn"

var _root: Control
var _main: Control
var _options: MenuReglages
var _resume_button: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	ControlsConfig.load_saved()
	_build()
	_root.visible = false


func is_open() -> bool:
	return _root.visible


func is_options_open() -> bool:
	return _root.visible and _options.visible


func is_waiting_for_key() -> bool:
	return _options.attend_une_touche()


func open() -> void:
	_root.visible = true
	StyleMenu.taire(250)
	_show_main()
	get_tree().paused = true
	opened.emit()


func close() -> void:
	_options.annuler()
	_root.visible = false
	get_tree().paused = false
	closed.emit()


func open_options(onglet := MenuReglages.SON) -> void:
	_main.visible = false
	_options.visible = true
	_options.scene = get_parent()
	_options.ouvrir(onglet)


## Commence la réaffectation d'une action : la prochaine touche pressée
## devient sa touche principale.
func begin_rebind(action: StringName) -> void:
	_options.demander_touche(action)


func _input(event: InputEvent) -> void:
	if get_tree().get_first_node_in_group(MenuTitre.GROUPE):
		return
	if event.is_action_pressed(&"pause") or (_root.visible and event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		if not _root.visible:
			open()
		elif _options.visible:
			_show_main()
		else:
			close()


func _show_main() -> void:
	_options.annuler()
	_options.visible = false
	_main.visible = true
	_resume_button.grab_focus()


## La partie reste enregistrée : « Continuer » la reprend.
func _menu_principal() -> void:
	get_tree().paused = false
	Monde.reinitialiser(false)
	MenuTitre.demander()
	get_tree().change_scene_to_file(CHAMBRE)


# --- Construction de l'interface ---------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.theme = StyleMenu.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.02, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_main = _build_main()
	center.add_child(_main)
	_options = MenuReglages.new()
	_options.visible = false
	_options.retour.connect(_show_main)
	center.add_child(_options)


func _build_main() -> Control:
	var p := PanelContainer.new()
	p.name = "Main"
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14)
	p.add_child(box)
	box.add_child(StyleMenu.titre("Pause"))
	_resume_button = StyleMenu.bouton("Reprendre", close)
	box.add_child(_resume_button)
	box.add_child(StyleMenu.bouton("Réglages", open_options, "Reglages"))
	box.add_child(StyleMenu.bouton("Menu principal", _menu_principal, "MenuPrincipal"))
	box.add_child(StyleMenu.bouton("Quitter", func(): get_tree().quit()))
	return p
