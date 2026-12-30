class_name Carnet
extends PanelContainer
## Le carnet de l'ombre, dans la pause : les dessins qu'elle a déjà faits (PenseeDessin),
## une page chacun, dans l'ordre où elle les a faits. Ils s'y rejouent en boucle, sans un
## mot. Rien d'autre n'y paraît : pas une page ne dit qu'il en manque.

signal retour

## La feuille : large, et haute de 0,625 fois sa largeur.
const LARGE := 640.0
const HAUT := 0.625
const MARGE := Vector2(26, 18)
## Le dessin fini reste un moment sous les yeux avant de recommencer (s).
const REPOS := 1.6
const NOTE := "dessins"

var _toile: Control
var _compte: Label
var _avant: Button
var _apres: Button
var _retour: Button
var _plume := PenseeDessin.new()
var _page := 0
var _t := 0.0
## La page arrive : 0, encore à côté ; 1, posée. Et de quel côté.
var _posee := 1.0
var _cote := 1.0


## Les dessins déjà faits dans cette partie.
static func vus() -> Array:
	return Monde.lire(NOTE, []) as Array


## Elle vient de faire ce dessin. Noté sans enregistrer tout de suite, comme les touches
## apprises : la partie s'enregistre au passage de pièce.
static func garder(dessin: StringName) -> void:
	var deja := vus()
	if String(dessin) not in deja:
		Monde.etat[NOTE] = deja + [String(dessin)]


func _init() -> void:
	name = "Carnet"
	theme = StyleMenu.theme()
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override(&"separation", 10)
	add_child(boite)
	boite.add_child(StyleMenu.titre("Carnet"))
	_toile = Control.new()
	_toile.name = "Feuille"
	_toile.custom_minimum_size = Vector2(LARGE, LARGE * HAUT) + MARGE * 2.0
	_toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toile.draw.connect(_dessiner)
	boite.add_child(_toile)
	var rang := HBoxContainer.new()
	rang.alignment = BoxContainer.ALIGNMENT_CENTER
	rang.add_theme_constant_override(&"separation", 18)
	boite.add_child(rang)
	_avant = _fleche("<", -1)
	rang.add_child(_avant)
	_compte = StyleMenu.texte("", 24, true)
	_compte.custom_minimum_size.x = 80.0
	_compte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rang.add_child(_compte)
	_apres = _fleche(">", 1)
	rang.add_child(_apres)
	_retour = StyleMenu.bouton("Retour", func(): retour.emit(), "Retour")
	rang.add_child(_retour)


## La souris clique dessus ; au clavier et à la manette, gauche et droite suffisent.
func _fleche(signe: String, pas: int) -> Button:
	var b := StyleMenu.bouton(signe, tourner.bind(pas), "Avant" if pas < 0 else "Apres")
	b.custom_minimum_size.x = 56.0
	b.focus_mode = Control.FOCUS_NONE
	return b


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_PREDELETE and is_instance_valid(_plume):
		_plume.free()


## S'ouvre sur le dernier dessin : c'est celui qu'on vient chercher.
func ouvrir() -> void:
	_aller(vus().size() - 1, 1.0)
	_retour.grab_focus()


## La page montrée.
func dessin() -> StringName:
	var tous := vus()
	return StringName(tous[_page]) if _page >= 0 and _page < tous.size() else &""


func tourner(pas: int) -> void:
	if _page + pas < 0 or _page + pas >= vus().size():
		return
	_aller(_page + pas, float(pas))


func _aller(page: int, cote: float) -> void:
	_page = page
	_cote = cote
	_posee = 0.0
	_t = 0.0
	var n := vus().size()
	_compte.text = "%d / %d" % [page + 1, n]
	_avant.disabled = page <= 0
	_apres.disabled = page >= n - 1


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for sens: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action_pressed(sens[0]):
			get_viewport().set_input_as_handled()
			tourner(sens[1])


func _process(delta: float) -> void:
	if not is_visible_in_tree() or dessin() == &"":
		return
	_posee = move_toward(_posee, 1.0, delta * 5.0)
	_t += delta
	if _t > float(PenseeDessin.DUREES.get(dessin(), 5.0)) + REPOS:
		_t = 0.0
	_toile.queue_redraw()


func _dessiner() -> void:
	if dessin() == &"":
		return
	var p := 1.0 - pow(1.0 - _posee, 3.0)
	var coin := MARGE + Vector2(90.0 * _cote * (1.0 - p), 0.0)
	# Les pages d'avant dépassent un peu dessous.
	for i in mini(_page, 2):
		var angle := 0.014 * (2 - i) * (1.0 if (_page + i) % 2 == 0 else -1.0)
		_plume.papier(_toile, Transform2D(angle, Vector2.ONE * LARGE, 0.0, MARGE + Vector2(6.0 * (2 - i), 4.0 * (2 - i))), 0.62 + 0.12 * i)
	_toile.modulate.a = 1.0
	_plume.rejouer(_toile, dessin(), _t, Transform2D(0.02 * _cote * (1.0 - p), Vector2.ONE * LARGE, 0.0, coin))
