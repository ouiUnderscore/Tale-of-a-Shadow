class_name MenuReglages
extends PanelContainer
## Les réglages : Son, Image, Touches. Le même panneau dans le menu du début et
## dans le menu pause. Tout s'applique et s'enregistre aussitôt.
## Échap est géré par le menu qui l'ouvre, sauf pendant l'attente d'une touche.

signal retour

const SON := 0
const IMAGE := 1
const TOUCHES := 2

## La pièce affichée derrière : son environnement suit la qualité choisie.
var scene: Node

var _onglets: TabContainer
var _bas: Label
var _curseurs := {}                 # volume → HSlider
var _pourcents := {}
var _auto: Button
var _qualites: Array[Button] = []
var _rendu: HSlider
var _rendu_texte: Label
var _luminosite: HSlider
var _luminosite_texte: Label
var _limites: Array[Button] = []
var _plein_ecran: CheckBox
var _doux: CheckBox
var _vibre: CheckBox
var _clavier: ScrollContainer
var _schema: SchemaManette
var _touches := {}                  # action → Button
var _noms_touches := {}             # action → Label
var _attendue: StringName = &""


func _init() -> void:
	name = "OptionsPanel"
	theme = StyleMenu.theme()
	custom_minimum_size = Vector2(760, 0)
	GraphicsConfig.charger()
	SonsConfig.charger()
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override(&"separation", 12)
	add_child(boite)
	boite.add_child(StyleMenu.titre("Réglages"))
	_onglets = TabContainer.new()
	_onglets.name = "Tabs"
	_onglets.custom_minimum_size = Vector2(0, 350)
	_onglets.tab_alignment = TabBar.ALIGNMENT_CENTER
	boite.add_child(_onglets)
	_onglets.add_child(_au_milieu(_onglet_son()))
	_onglets.add_child(_au_milieu(_onglet_image()))
	_onglets.add_child(_onglet_touches())
	_bas = StyleMenu.texte("", 20, true)
	_bas.name = "Status"
	_bas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bas.custom_minimum_size = Vector2(0, 50)
	boite.add_child(_bas)
	var rang := HBoxContainer.new()
	rang.alignment = BoxContainer.ALIGNMENT_CENTER
	rang.add_theme_constant_override(&"separation", 24)
	boite.add_child(rang)
	rang.add_child(StyleMenu.bouton("Par défaut", _par_defaut, "Defaults"))
	rang.add_child(StyleMenu.bouton("Retour", func(): retour.emit(), "Retour"))
	_onglets.tab_changed.connect(func(_i: int): _dire_l_aide())
	Manette.installer().change.connect(_changer_d_appareil)


func ouvrir(onglet := SON) -> void:
	annuler()
	_onglets.current_tab = onglet
	_rafraichir()
	_dire_l_aide()
	match onglet:
		SON: (_curseurs[&"general"] as Control).grab_focus()
		IMAGE: (_auto if GraphicsConfig.auto else _qualites[GraphicsConfig.qualite]).grab_focus()
		TOUCHES:
			(_vibre if Manette.active else _touches[ControlsConfig.ACTIONS[0][0]] as Control).grab_focus()
			_clavier.set_deferred(&"scroll_vertical", 0)


## Il a pris la manette, ou repris le clavier : l'onglet montre l'un ou l'autre.
func _changer_d_appareil() -> void:
	annuler()
	_rafraichir()
	_dire_l_aide()
	_rechoisir.call_deferred()


## La touche choisie vient de disparaître avec la liste. Après coup : sinon ce premier
## bouton, si c'est A, cocherait ou décocherait déjà quelque chose.
func _rechoisir() -> void:
	if Manette.active and is_visible_in_tree() and _onglets.current_tab == TOUCHES and get_viewport().gui_get_focus_owner() == null:
		_vibre.grab_focus()


func attend_une_touche() -> bool:
	return _attendue != &""


## Change la touche d'une action : la prochaine touche pressée la remplace.
func demander_touche(action: StringName) -> void:
	if not ControlsConfig.apprise(action):
		return
	annuler()
	_attendue = action
	(_touches[action] as Button).text = "…"
	_bas.text = "Appuie sur la nouvelle touche (Échap : annuler)"


func annuler() -> void:
	if _attendue != &"":
		_attendue = &""
		_rafraichir()


func _input(event: InputEvent) -> void:
	if _attendue == &"" or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		_prendre(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	elif event is InputEventMouseButton and event.pressed:
		annuler()
		_dire_l_aide()


func _prendre(touche: Key) -> void:
	var action := _attendue
	_attendue = &""
	if touche == KEY_ESCAPE:
		_dire_l_aide()
	elif touche in ControlsConfig.RESERVED:
		_bas.text = "La touche %s est déjà prise par le jeu." % ControlsConfig.key_label(touche)
	else:
		var echangee := ControlsConfig.set_key(action, touche)
		ControlsConfig.save()
		_bas.text = "C'est noté." if echangee == &"" else "Touches échangées avec « %s »." % _nom(echangee)
	_rafraichir()
	(_touches[action] as Button).grab_focus()


func _nom(action: StringName) -> String:
	if not ControlsConfig.apprise(action):
		return ControlsConfig.PAS_ENCORE
	for ligne in ControlsConfig.ACTIONS:
		if ligne[0] == action:
			return ligne[1]
	return String(action)


func _par_defaut() -> void:
	annuler()
	match _onglets.current_tab:
		SON:
			for quoi: StringName in SonsConfig.VOLUMES:
				SonsConfig.regler(quoi, 1.0)
			SonsConfig.sauver()
		IMAGE:
			GraphicsConfig.choisir_auto()
			GraphicsConfig.limite = 60
			GraphicsConfig.luminosite = 1.0
			GraphicsConfig.eclairs_doux = false
			_image_changee()
		TOUCHES:
			ControlsConfig.reset_defaults()
			Manette.vibre = true
			ControlsConfig.save()
	_rafraichir()


func _dire_l_aide() -> void:
	match _onglets.current_tab:
		SON: _bas.text = ""
		IMAGE: _bas.text = ("S'adapte à ton PC. En ce moment : %s." % GraphicsConfig.NOMS_QUALITE[GraphicsConfig.qualite]
				if GraphicsConfig.auto else ["Pour les petits PC : sans brume ni halo, ombres plus simples.",
				"Brume et ombres allégées.", "Le rendu prévu."][GraphicsConfig.qualite]) + " Seule l'image change, pas le jeu."
		TOUCHES: _bas.text = ("Touche au clavier ou à la souris pour revoir leurs touches." if Manette.active
				else "Clique sur une touche pour la changer. Les flèches et la manette marchent toujours.")


# --- Les trois onglets --------------------------------------------------------

## L'onglet prend le nom de son contenu.
func _au_milieu(contenu: Control) -> Control:
	var c := CenterContainer.new()
	c.name = contenu.name
	contenu.name = "Lignes"
	c.add_child(contenu)
	return c


func _onglet_son() -> Control:
	var grille := _grille("Son")
	for quoi: StringName in SonsConfig.VOLUMES:
		grille.add_child(StyleMenu.texte(SonsConfig.VOLUMES[quoi][0], 26))
		var c := _curseur(0.0, 1.0)
		c.name = String(quoi)
		_curseurs[quoi] = c
		c.value_changed.connect(func(v: float):
			SonsConfig.regler(quoi, v)
			_rafraichir())
		c.drag_ended.connect(func(_change: bool):
			SonsConfig.sauver()
			if quoi != &"musique" and quoi != &"ambiance":
				Son.jouer(&"menu_valide"))
		c.focus_exited.connect(SonsConfig.sauver)
		grille.add_child(c)
		_pourcents[quoi] = _pourcent()
		grille.add_child(_pourcents[quoi])
	return grille


func _onglet_image() -> Control:
	var grille := _grille("Image")
	grille.add_child(StyleMenu.texte("Qualité", 26))
	var rang := HBoxContainer.new()
	rang.name = "Qualite"
	rang.add_theme_constant_override(&"separation", 12)
	var groupe := ButtonGroup.new()
	_auto = _choix("Auto", groupe, GraphicsConfig.choisir_auto)
	rang.add_child(_auto)
	for i in GraphicsConfig.NOMS_QUALITE.size():
		var b := _choix(GraphicsConfig.NOMS_QUALITE[i], groupe,
				GraphicsConfig.choisir_qualite.bind(i as GraphicsConfig.Qualite))
		_qualites.append(b)
		rang.add_child(b)
	grille.add_child(rang)
	grille.add_child(Control.new())

	grille.add_child(StyleMenu.texte("Finesse", 26))
	_rendu = _curseur(0.4, 1.0)
	_rendu.name = "Rendu"
	_rendu.value_changed.connect(func(v: float):
		GraphicsConfig.auto = false
		GraphicsConfig.rendu = v
		_image_changee())
	grille.add_child(_rendu)
	_rendu_texte = _pourcent()
	grille.add_child(_rendu_texte)

	grille.add_child(StyleMenu.texte("Luminosité", 26))
	_luminosite = _curseur(GraphicsConfig.LUMINOSITE_MIN, GraphicsConfig.LUMINOSITE_MAX)
	_luminosite.name = "Luminosite"
	_luminosite.value_changed.connect(func(v: float):
		GraphicsConfig.luminosite = v
		_image_changee()
		_bas.text = "Monte un peu si tu perds les coins sombres de vue. La lumière brûle toujours pareil.")
	grille.add_child(_luminosite)
	_luminosite_texte = _pourcent()
	grille.add_child(_luminosite_texte)

	grille.add_child(StyleMenu.texte("Images/seconde", 26))
	var vitesses := HBoxContainer.new()
	vitesses.name = "Images"
	vitesses.add_theme_constant_override(&"separation", 12)
	var ensemble := ButtonGroup.new()
	for n in GraphicsConfig.LIMITES:
		var b := _choix("Libre" if n == 0 else str(n), ensemble, func(): GraphicsConfig.limite = n)
		b.pressed.connect(func(): _bas.text = {30: "Le PC chauffe moins et fait moins de bruit.",
				60: "Plus fluide, si ton PC suit.", 0: "Autant d'images que ton écran peut en montrer."}[n])
		_limites.append(b)
		vitesses.add_child(b)
	grille.add_child(vitesses)
	grille.add_child(Control.new())

	grille.add_child(StyleMenu.texte("Plein écran", 26))
	_plein_ecran = _case("PleinEcran", func(oui: bool):
		GraphicsConfig.plein_ecran = oui
		_image_changee())
	var cases := HBoxContainer.new()
	cases.name = "Cases"
	cases.add_theme_constant_override(&"separation", 16)
	cases.add_child(_plein_ecran)
	var trou := Control.new()
	trou.custom_minimum_size.x = 30.0
	cases.add_child(trou)
	cases.add_child(StyleMenu.texte("Éclairs doux", 26))
	_doux = _case("EclairsDoux", func(oui: bool):
		GraphicsConfig.eclairs_doux = oui
		GraphicsConfig.sauver()
		_bas.text = "L'orage éblouit moins et ne clignote plus. La lumière brûle toujours pareil.")
	cases.add_child(_doux)
	grille.add_child(cases)
	return grille


func _case(nom: String, changer: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.name = nom
	c.toggled.connect(changer)
	# La case n'a pas de texte à colorer : c'est elle qui s'allume.
	for etat: Array in [[c.focus_entered, "_vive"], [c.focus_exited, ""]]:
		(etat[0] as Signal).connect(func():
			c.add_theme_icon_override(&"unchecked", load("res://assets/ui/case_vide%s.svg" % etat[1]))
			c.add_theme_icon_override(&"checked", load("res://assets/ui/case_cochee%s.svg" % etat[1])))
	return c


func _choix(texte: String, groupe: ButtonGroup, choisir: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.name = texte
	b.toggle_mode = true
	b.button_group = groupe
	b.custom_minimum_size = Vector2(94, 44)
	b.pressed.connect(func():
		choisir.call()
		_image_changee())
	return b


## Le clavier, ou la manette dessinée si c'est elle qu'il a en main.
func _onglet_touches() -> Control:
	var pile := VBoxContainer.new()
	pile.name = "Touches"
	pile.add_theme_constant_override(&"separation", 2)
	var defile := ScrollContainer.new()
	_clavier = defile
	defile.name = "Clavier"
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(defile)
	_schema = SchemaManette.new()
	_schema.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(_schema)
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.follow_focus = true
	var marge := MarginContainer.new()
	marge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marge.add_theme_constant_override(&"margin_left", 40)
	marge.add_theme_constant_override(&"margin_right", 40)
	marge.add_theme_constant_override(&"margin_top", 4)
	marge.add_theme_constant_override(&"margin_bottom", 6)
	defile.add_child(marge)
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override(&"h_separation", 24)
	grille.add_theme_constant_override(&"v_separation", 8)
	marge.add_child(grille)
	for ligne in ControlsConfig.ACTIONS:
		var action: StringName = ligne[0]
		var l := StyleMenu.texte(ligne[1], 24)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grille.add_child(l)
		_noms_touches[action] = l
		var b := Button.new()
		b.name = String(action)
		b.custom_minimum_size = Vector2(170, 42)
		b.pressed.connect(demander_touche.bind(action))
		grille.add_child(b)
		_touches[action] = b
	var rang := HBoxContainer.new()
	rang.name = "Vibre"
	rang.alignment = BoxContainer.ALIGNMENT_CENTER
	rang.add_theme_constant_override(&"separation", 16)
	pile.add_child(rang)
	rang.add_child(StyleMenu.texte("Vibrations de la manette", 24))
	_vibre = _case("Vibrations", func(oui: bool):
		Manette.vibre = oui
		Manette.vibrer(VibrationsOmbre.CHUTE, 0.15)      # on la sent tout de suite
		ControlsConfig.save())
	rang.add_child(_vibre)
	return pile


func _grille(nom: String) -> GridContainer:
	var g := GridContainer.new()
	g.name = nom
	g.columns = 3
	g.add_theme_constant_override(&"h_separation", 30)
	g.add_theme_constant_override(&"v_separation", 22)
	return g


func _curseur(bas: float, haut: float) -> HSlider:
	var c := HSlider.new()
	c.min_value = bas
	c.max_value = haut
	c.step = 0.05
	c.custom_minimum_size = Vector2(350, 40)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Au clavier, la goutte s'allume aussi.
	c.focus_entered.connect(func(): c.add_theme_icon_override(&"grabber", preload("res://assets/ui/goutte_vive.svg")))
	c.focus_exited.connect(func(): c.remove_theme_icon_override(&"grabber"))
	return c


func _pourcent() -> Label:
	var l := StyleMenu.texte("", 24, true)
	l.custom_minimum_size = Vector2(76, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _image_changee() -> void:
	GraphicsConfig.appliquer(get_tree(), scene)
	GraphicsConfig.sauver()
	_rafraichir()
	_dire_l_aide()


func _rafraichir() -> void:
	for quoi: StringName in _curseurs:
		(_curseurs[quoi] as HSlider).set_value_no_signal(SonsConfig.niveaux[quoi])
		(_pourcents[quoi] as Label).text = "%d %%" % roundi(SonsConfig.niveaux[quoi] * 100.0)
	_auto.set_pressed_no_signal(GraphicsConfig.auto)
	for i in _qualites.size():
		_qualites[i].set_pressed_no_signal(not GraphicsConfig.auto and i == GraphicsConfig.qualite)
	_rendu.set_value_no_signal(GraphicsConfig.rendu)
	_rendu_texte.text = "%d %%" % roundi(GraphicsConfig.rendu * 100.0)
	_luminosite.set_value_no_signal(GraphicsConfig.luminosite)
	_luminosite_texte.text = "%d %%" % roundi(GraphicsConfig.luminosite * 100.0)
	for i in _limites.size():
		_limites[i].set_pressed_no_signal(GraphicsConfig.LIMITES[i] == GraphicsConfig.limite)
	_plein_ecran.set_pressed_no_signal(GraphicsConfig.plein_ecran)
	_doux.set_pressed_no_signal(GraphicsConfig.eclairs_doux)
	_vibre.set_pressed_no_signal(Manette.vibre)
	_clavier.visible = not Manette.active
	_schema.visible = Manette.active
	_schema.queue_redraw()
	(_vibre.get_parent() as Control).visible = Manette.active or not Input.get_connected_joypads().is_empty()
	for action: StringName in _touches:
		# Pas encore apprise : ni son nom ni sa touche, et on ne s'y arrête pas.
		var b := _touches[action] as Button
		var sue := ControlsConfig.apprise(action)
		b.text = ControlsConfig.key_label(ControlsConfig.get_key(action)) if sue else "?"      # ici, on règle le clavier
		b.disabled = not sue
		b.focus_mode = Control.FOCUS_ALL if sue else Control.FOCUS_NONE
		var l := _noms_touches[action] as Label
		l.text = _nom(action)
		l.modulate.a = 1.0 if sue else 0.45
