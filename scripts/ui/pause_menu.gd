class_name PauseMenu
extends CanvasLayer
## Menu pause (Échap / Start).
##
## Page principale : Reprendre, Charger, Sauvegarder, Options, Quitter.
## Charger et Sauvegarder sont désactivés tant que la sauvegarde n'existe pas.
## Options : onglet Commandes (réaffecter les touches du clavier), onglet
## Graphisme (qualité, résolution de rendu, plein écran : GraphicsConfig),
## onglet Sons désactivé pour l'instant.
## Le jeu est en pause tant que le menu est ouvert. Échap revient en arrière
## (Options → page principale → jeu).

signal opened
signal closed

const INK := Color(0.05, 0.05, 0.08, 0.94)
const TEXT := Color(0.85, 0.83, 0.79)
const DIM := Color(0.85, 0.83, 0.79, 0.45)

var _root: Control
var _main: Control
var _options: Control
var _tabs: TabContainer
var _resume_button: Button
var _key_buttons := {}
var _waiting_action: StringName = &""
var _status: Label
var _qualite: OptionButton
var _rendu: HSlider
var _rendu_texte: Label
var _plein_ecran: CheckBox
var _graphisme_note: Label
var _defaults_button: Button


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
	return _waiting_action != &""


func open() -> void:
	_root.visible = true
	_show_main()
	get_tree().paused = true
	opened.emit()


func close() -> void:
	_cancel_wait()
	_root.visible = false
	get_tree().paused = false
	closed.emit()


func open_options() -> void:
	_main.visible = false
	_options.visible = true
	_tabs.current_tab = 0
	_refresh_keys()
	_refresh_graphics()
	var first: Button = _key_buttons.get(ControlsConfig.ACTIONS[0][0])
	if first:
		first.grab_focus()


## Commence la réaffectation d'une action : la prochaine touche pressée
## devient sa touche principale.
func begin_rebind(action: StringName) -> void:
	_cancel_wait()
	_waiting_action = action
	var b: Button = _key_buttons[action]
	b.text = "Appuyez sur une touche…"
	_status.text = "Échap : annuler"


func _input(event: InputEvent) -> void:
	if _waiting_action != &"":
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			_finish_rebind(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if not _root.visible:
			open()
		elif _options.visible:
			_show_main()
		else:
			close()


func _finish_rebind(key: Key) -> void:
	var action := _waiting_action
	_waiting_action = &""
	if key == KEY_ESCAPE:
		_status.text = "Réaffectation annulée."
	elif key in ControlsConfig.RESERVED:
		_status.text = "%s est réservée (menu / debug)." % ControlsConfig.key_label(key)
	else:
		var swapped := ControlsConfig.set_key(action, key)
		ControlsConfig.save()
		if swapped != &"":
			_status.text = "Touche échangée avec « %s »." % _action_name(swapped)
		else:
			_status.text = "Enregistré."
	_refresh_keys()
	(_key_buttons[action] as Button).grab_focus()


func _cancel_wait() -> void:
	if _waiting_action != &"":
		_waiting_action = &""
		_refresh_keys()


func _show_main() -> void:
	_cancel_wait()
	_options.visible = false
	_main.visible = true
	_resume_button.grab_focus()


func _refresh_keys() -> void:
	for action in _key_buttons:
		(_key_buttons[action] as Button).text = ControlsConfig.label_for_action(action)


func _action_name(action: StringName) -> String:
	for entry in ControlsConfig.ACTIONS:
		if entry[0] == action:
			return entry[1]
	return String(action)


# --- Construction de l'interface ---------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_main = _build_main()
	center.add_child(_main)
	_options = _build_options()
	center.add_child(_options)


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = INK
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.32, 0.38, 0.7, 0.6)
	sb.set_content_margin_all(20)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", 30)
	l.add_theme_color_override(&"font_color", TEXT)
	return l


func _button(text: String, enabled: bool, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 44)
	b.add_theme_font_size_override(&"font_size", 20)
	b.disabled = not enabled
	if not enabled:
		b.tooltip_text = "Bientôt disponible"
		b.focus_mode = Control.FOCUS_NONE
	if callback.is_valid():
		b.pressed.connect(callback)
	return b


func _build_main() -> Control:
	var p := _panel()
	p.name = "Main"
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	p.add_child(box)
	box.add_child(_title("PAUSE"))
	box.add_child(HSeparator.new())
	_resume_button = _button("Reprendre", true, close)
	_resume_button.name = "Reprendre"
	box.add_child(_resume_button)
	var load_b := _button("Charger", false, Callable())
	load_b.name = "Charger"
	box.add_child(load_b)
	var save_b := _button("Sauvegarder", false, Callable())
	save_b.name = "Sauvegarder"
	box.add_child(save_b)
	var opt := _button("Options", true, open_options)
	opt.name = "Options"
	box.add_child(opt)
	var quit_b := _button("Quitter", true, func(): get_tree().quit())
	quit_b.name = "Quitter"
	box.add_child(quit_b)
	return p


func _build_options() -> Control:
	var p := _panel()
	p.name = "OptionsPanel"
	p.custom_minimum_size = Vector2(620, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	p.add_child(box)
	box.add_child(_title("OPTIONS"))
	_tabs = TabContainer.new()
	_tabs.name = "Tabs"
	_tabs.custom_minimum_size = Vector2(0, 360)
	box.add_child(_tabs)
	_tabs.add_child(_build_controls_tab())
	_tabs.add_child(_placeholder_tab("Sons", "Volume général, musique, effets : à venir."))
	_tabs.add_child(_build_graphics_tab())
	_tabs.set_tab_disabled(1, true)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	box.add_child(row)
	var reset := _button("Touches par défaut", true, _on_reset_defaults)
	reset.name = "Defaults"
	row.add_child(reset)
	_defaults_button = reset
	# « Touches par défaut » ne concerne que l'onglet Commandes.
	_tabs.tab_changed.connect(func(t: int): _defaults_button.visible = t == 0)
	var back := _button("Retour", true, _show_main)
	back.name = "Retour"
	row.add_child(back)
	return p


func _build_controls_tab() -> Control:
	var tab := VBoxContainer.new()
	tab.name = "Commandes"
	tab.add_theme_constant_override(&"separation", 6)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tab.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 6)
	scroll.add_child(grid)
	for entry in ControlsConfig.ACTIONS:
		var action: StringName = entry[0]
		var l := Label.new()
		l.text = entry[1]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override(&"font_color", TEXT)
		l.add_theme_font_size_override(&"font_size", 18)
		grid.add_child(l)
		var b := Button.new()
		b.name = String(action)
		b.custom_minimum_size = Vector2(220, 34)
		b.add_theme_font_size_override(&"font_size", 18)
		b.pressed.connect(begin_rebind.bind(action))
		grid.add_child(b)
		_key_buttons[action] = b
	var note := Label.new()
	note.text = "Cliquez sur une touche puis appuyez sur la nouvelle. Les flèches et la manette restent actives.\nÉchap : menu · 1 à 8 : aller à une pièce · F1 : debug de la lumière"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override(&"font_color", DIM)
	note.add_theme_font_size_override(&"font_size", 14)
	tab.add_child(note)
	_status = Label.new()
	_status.name = "Status"
	_status.add_theme_color_override(&"font_color", Color(0.6, 0.68, 1.0))
	_status.add_theme_font_size_override(&"font_size", 15)
	tab.add_child(_status)
	return tab


func _build_graphics_tab() -> Control:
	GraphicsConfig.charger()
	var tab := VBoxContainer.new()
	tab.name = "Graphisme"
	tab.add_theme_constant_override(&"separation", 14)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 14)
	tab.add_child(grid)

	grid.add_child(_label("Qualité"))
	_qualite = OptionButton.new()
	_qualite.name = "Qualite"
	_qualite.custom_minimum_size = Vector2(240, 36)
	_qualite.add_theme_font_size_override(&"font_size", 18)
	for i in GraphicsConfig.NOMS_QUALITE.size():
		_qualite.add_item(GraphicsConfig.NOMS_QUALITE[i], i)
	_qualite.item_selected.connect(func(i: int):
		GraphicsConfig.choisir_qualite(i as GraphicsConfig.Qualite)
		_graphisme_change())
	grid.add_child(_qualite)

	grid.add_child(_label("Résolution du rendu"))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override(&"separation", 10)
	_rendu = HSlider.new()
	_rendu.name = "Rendu"
	_rendu.min_value = 0.4
	_rendu.max_value = 1.0
	_rendu.step = 0.05
	_rendu.custom_minimum_size = Vector2(180, 30)
	_rendu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rendu.value_changed.connect(func(v: float):
		GraphicsConfig.rendu = v
		_graphisme_change())
	ligne.add_child(_rendu)
	_rendu_texte = _label("")
	_rendu_texte.custom_minimum_size = Vector2(50, 0)
	ligne.add_child(_rendu_texte)
	grid.add_child(ligne)

	grid.add_child(_label("Plein écran"))
	_plein_ecran = CheckBox.new()
	_plein_ecran.name = "PleinEcran"
	_plein_ecran.text = "Activé"
	_plein_ecran.add_theme_font_size_override(&"font_size", 18)
	_plein_ecran.toggled.connect(func(on: bool):
		GraphicsConfig.plein_ecran = on
		_graphisme_change())
	grid.add_child(_plein_ecran)

	_graphisme_note = Label.new()
	_graphisme_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_graphisme_note.add_theme_color_override(&"font_color", DIM)
	_graphisme_note.add_theme_font_size_override(&"font_size", 14)
	tab.add_child(_graphisme_note)
	_refresh_graphics()
	return tab


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override(&"font_color", TEXT)
	l.add_theme_font_size_override(&"font_size", 18)
	return l


## Un réglage a changé : appliqué tout de suite (on voit le jeu derrière le
## menu) et enregistré.
func _graphisme_change() -> void:
	GraphicsConfig.appliquer(get_tree(), get_parent())
	GraphicsConfig.sauver()
	_refresh_graphics()


func _refresh_graphics() -> void:
	_qualite.set_block_signals(true)
	_rendu.set_block_signals(true)
	_plein_ecran.set_block_signals(true)
	_qualite.select(GraphicsConfig.qualite)
	_rendu.value = GraphicsConfig.rendu
	_plein_ecran.button_pressed = GraphicsConfig.plein_ecran
	_qualite.set_block_signals(false)
	_rendu.set_block_signals(false)
	_plein_ecran.set_block_signals(false)
	_rendu_texte.text = "%d %%" % roundi(GraphicsConfig.rendu * 100.0)
	_graphisme_note.text = [
		"Bas : pour les PC modestes. Sans brouillard ni halo (le faisceau de la lampe ne se voit plus), ombres nettes et moins précises, image plus floue.",
		"Moyen : brouillard allégé, ombres moins précises.",
		"Haut : le rendu prévu.",
	][GraphicsConfig.qualite] + "\nLe jeu ne change pas : seule l'image est allégée."


func _placeholder_tab(tab_name: String, text: String) -> Control:
	var c := CenterContainer.new()
	c.name = tab_name
	var l := Label.new()
	l.text = text
	l.add_theme_color_override(&"font_color", DIM)
	c.add_child(l)
	return c


func _on_reset_defaults() -> void:
	_cancel_wait()
	ControlsConfig.reset_defaults()
	ControlsConfig.save()
	_refresh_keys()
	_status.text = "Touches par défaut rétablies."
