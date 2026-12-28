class_name StyleMenu
extends RefCounted
## L'allure commune aux menus (titre, pause, réglages) : une écriture d'enfant à
## la craie, sur de l'encre. Dans le jeu, seul le mot d'une
## touche s'écrit ainsi (Hud).

const TITRE: Font = preload("res://assets/polices/LoveYaLikeASister.ttf")
const ECRITURE: Font = preload("res://assets/polices/Schoolbell-Regular.ttf")

const ENCRE := Color(0.035, 0.04, 0.085, 0.94)
const CRAIE := Color(0.92, 0.89, 0.81)
const PALE := Color(0.92, 0.89, 0.81, 0.55)
## Ce qui est choisi : la couleur d'une lampe allumée.
const LAMPE := Color(1.0, 0.84, 0.5)

static var _theme: Theme
## Pas de bruit de choix avant ce moment (ms) : un bouton validé, une page qui s'ouvre.
static var _muet_jusqua := 0


## Le crayon : on passe d'un bouton à l'autre.
static func son_choix() -> void:
	if Time.get_ticks_msec() > _muet_jusqua:
		Son.jouer(&"menu_choix", null, -14.0, 0.12)


## La goutte : on valide.
static func son_valide() -> void:
	taire(250)
	Son.jouer(&"menu_valide", null, -8.0, 0.08)


static func taire(ms: int) -> void:
	_muet_jusqua = Time.get_ticks_msec() + ms


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = ECRITURE
	t.default_font_size = 24
	t.set_color(&"font_color", &"Label", CRAIE)

	for type in [&"Button", &"CheckBox"]:
		t.set_color(&"font_color", type, CRAIE)
		for etat in [&"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
			t.set_color(etat, type, LAMPE)
		t.set_color(&"font_disabled_color", type, Color(CRAIE, 0.3))
	var clair := Color(CRAIE, 0.45)
	t.set_stylebox(&"normal", &"Button", CadreCraie.creer(Color(1, 1, 1, 0.03), clair, Vector2(18, 7), 3))
	t.set_stylebox(&"hover", &"Button", CadreCraie.creer(Color(LAMPE, 0.08), LAMPE, Vector2(18, 7), 3))
	t.set_stylebox(&"pressed", &"Button", CadreCraie.creer(Color(LAMPE, 0.2), LAMPE, Vector2(18, 7), 3))
	t.set_stylebox(&"hover_pressed", &"Button", CadreCraie.creer(Color(LAMPE, 0.24), LAMPE, Vector2(18, 7), 3))
	t.set_stylebox(&"disabled", &"Button", CadreCraie.creer(Color(0, 0, 0, 0), Color(CRAIE, 0.18), Vector2(18, 7), 3))
	t.set_stylebox(&"focus", &"Button", CadreCraie.creer(Color(0, 0, 0, 0), LAMPE, Vector2(18, 7), 3, 2.6))

	for etat in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		t.set_stylebox(etat, &"CheckBox", StyleBoxEmpty.new())
	t.set_icon(&"unchecked", &"CheckBox", preload("res://assets/ui/case_vide.svg"))
	t.set_icon(&"checked", &"CheckBox", preload("res://assets/ui/case_cochee.svg"))

	var ligne := CadreCraie.creer(Color(0, 0, 0, 0), Color(CRAIE, 0.4), Vector2(0, 8), 5, 3.0)
	ligne.forme = 1
	var rempli := CadreCraie.creer(Color(0, 0, 0, 0), LAMPE, Vector2(0, 8), 5, 4.0)
	rempli.forme = 1
	t.set_stylebox(&"slider", &"HSlider", ligne)
	t.set_stylebox(&"grabber_area", &"HSlider", rempli)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", rempli)
	t.set_icon(&"grabber", &"HSlider", preload("res://assets/ui/goutte.svg"))
	t.set_icon(&"grabber_highlight", &"HSlider", preload("res://assets/ui/goutte_vive.svg"))
	t.set_icon(&"grabber_disabled", &"HSlider", preload("res://assets/ui/goutte.svg"))

	var choisi := CadreCraie.creer(Color(0, 0, 0, 0), LAMPE, Vector2(22, 8), 7, 3.0)
	choisi.forme = 2
	var autre := CadreCraie.creer(Color(0, 0, 0, 0), Color(CRAIE, 0.25), Vector2(22, 8), 7, 2.0)
	autre.forme = 2
	t.set_stylebox(&"tab_selected", &"TabContainer", choisi)
	t.set_stylebox(&"tab_unselected", &"TabContainer", autre)
	t.set_stylebox(&"tab_hovered", &"TabContainer", autre)
	t.set_stylebox(&"tab_focus", &"TabContainer", CadreCraie.creer(Color(0, 0, 0, 0), LAMPE, Vector2(22, 8), 7, 1.6))
	t.set_stylebox(&"panel", &"TabContainer", _vide(Vector2(6, 20)))
	t.set_color(&"font_selected_color", &"TabContainer", LAMPE)
	t.set_color(&"font_unselected_color", &"TabContainer", CRAIE)
	t.set_color(&"font_hovered_color", &"TabContainer", LAMPE)
	t.set_font_size(&"font_size", &"TabContainer", 28)

	t.set_stylebox(&"panel", &"PanelContainer", CadreCraie.creer(ENCRE, Color(CRAIE, 0.6), Vector2(34, 24), 2, 2.4))

	# L'ascenseur : un trait, et un trait plus épais.
	var fil := StyleBoxFlat.new()
	fil.bg_color = Color(CRAIE, 0.1)
	fil.set_corner_radius_all(3)
	fil.content_margin_left = 3
	fil.content_margin_right = 3
	var prise := fil.duplicate() as StyleBoxFlat
	prise.bg_color = Color(CRAIE, 0.45)
	t.set_stylebox(&"scroll", &"VScrollBar", fil)
	for etat in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		t.set_stylebox(etat, &"VScrollBar", prise)
	_theme = t
	return t


static func _vide(marge: Vector2) -> StyleBoxEmpty:
	var v := StyleBoxEmpty.new()
	v.content_margin_left = marge.x
	v.content_margin_right = marge.x
	v.content_margin_top = marge.y
	v.content_margin_bottom = 0
	return v


static func titre(texte: String, taille := 46) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", TITRE)
	l.add_theme_font_size_override(&"font_size", taille)
	return l


static func texte(contenu: String, taille := 24, pale := false) -> Label:
	var l := Label.new()
	l.text = contenu
	l.add_theme_font_size_override(&"font_size", taille)
	if pale:
		l.add_theme_color_override(&"font_color", PALE)
	return l


static func bouton(texte_bouton: String, au_clic: Callable, nom := "") -> Button:
	var b := Button.new()
	b.text = texte_bouton
	b.name = nom if nom != "" else texte_bouton.validate_node_name()
	b.custom_minimum_size = Vector2(250, 48)
	b.pressed.connect(son_valide)
	b.focus_entered.connect(son_choix)
	if au_clic.is_valid():
		b.pressed.connect(au_clic)
	# À la souris comme au clavier, un seul bouton est choisi à la fois.
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	return b
