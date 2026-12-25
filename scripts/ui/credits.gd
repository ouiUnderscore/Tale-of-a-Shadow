class_name PageCredits
extends Control
## Les crédits qui défilent. À tenir à jour avec CREDITS.md : tests/test_titre.gd
## vérifie que chaque auteur du fichier est cité ici.

signal retour

const PARTIES: Array[Array] = [
	["Sons", "Freesound, licence CC0", ["Framefive", "loganzsound", "brytonentertainment",
			"liferecorded_archive", "simosco", "Walter_Odington"]],
	["Textures", "Poly Haven, licence CC0", ["Jenelle van Heerden", "Sergej Majboroda", "Rob Tuytel",
			"Amal Kumar", "Colormass", "Rico Cilliers", "Charlotte Baglioni", "Dimitrios Savva"]],
	["Écritures", "", ["Love Ya Like A Sister, par Kimberly Geswein (SIL OFL)", "Schoolbell, par Font Diner (Apache 2.0)"]],
	["Fait avec", "", ["Godot Engine (licence MIT)", "Blender"]],
]
## Pixels par seconde.
@export var vitesse := 38.0

var bouton: Button
var _defile: ScrollContainer
var _y := 0.0
var _pause := 0.0


func _init() -> void:
	name = "Credits"
	theme = StyleMenu.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_defile = ScrollContainer.new()
	_defile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defile.offset_top = 24
	_defile.offset_bottom = -96
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_defile)
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override(&"separation", 6)
	_defile.add_child(colonne)
	colonne.add_child(_vide(200))
	colonne.add_child(StyleMenu.titre("Tale of a Shadow", 64))
	colonne.add_child(_ligne("Un projet d'école", 28))
	for partie in PARTIES:
		colonne.add_child(_vide(54))
		colonne.add_child(StyleMenu.titre(partie[0], 40))
		if partie[1] != "":
			colonne.add_child(_ligne(partie[1], 20, true))
		colonne.add_child(_vide(6))
		for nom: String in partie[2]:
			colonne.add_child(_ligne(nom, 26))
	colonne.add_child(_vide(80))
	colonne.add_child(_ligne("Merci d'avoir joué.", 32))
	colonne.add_child(_vide(260))
	bouton = StyleMenu.bouton("Retour", func(): retour.emit())
	var bas := CenterContainer.new()
	bas.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bas.offset_top = -86
	bas.offset_bottom = -24
	bas.add_child(bouton)
	add_child(bas)


func ouvrir() -> void:
	_y = 0.0
	_pause = 1.5
	_defile.scroll_vertical = 0
	bouton.grab_focus()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# À la molette ou aux flèches, on lit à son rythme.
	var main := Input.get_axis(&"ui_up", &"ui_down")
	if main != 0.0:
		_y += main * 420.0 * delta
		_pause = 1.5
	elif absf(_defile.scroll_vertical - _y) > 2.0:
		_y = _defile.scroll_vertical
		_pause = 1.5
	elif _pause > 0.0:
		_pause -= delta
	else:
		_y += vitesse * delta
	var fond := _defile.get_v_scroll_bar()
	_y = clampf(_y, 0.0, maxf(fond.max_value - fond.page, 0.0))
	_defile.scroll_vertical = roundi(_y)


func _vide(hauteur: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, hauteur)
	return c


func _ligne(contenu: String, taille: int, pale := false) -> Label:
	var l := StyleMenu.texte(contenu, taille, pale)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
