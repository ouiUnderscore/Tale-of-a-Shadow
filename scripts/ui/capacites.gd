class_name Capacites
extends Control
## Les morceaux de soi retrouvés, en haut à gauche, sans texte : une rangée de
## gouttes. Pleine, avec la touche de son pouvoir, pour un morceau retrouvé ;
## en creux pour ceux qui restent à retrouver. On comprend ainsi, sans un mot,
## qu'un morceau rend un pouvoir et qu'il y en a d'autres. Cachée tant qu'on
## n'en a aucun.

## Morceaux prévus dans le jeu entier (la maison n'en donne qu'un).
const EMPLACEMENTS := 4
## Le pouvoir de chaque morceau et la touche qui le déclenche.
const ACTIONS := {&"etirer": &"etirer"}
const RAYON := 22.0
const ECART := 58.0
const ENCRE := Color(0.05, 0.04, 0.1, 0.92)
const LISERE := Color(0.5, 0.44, 1.0)
const CREUX := Color(0.7, 0.65, 1.0, 0.5)

## Capacité en cours de révélation : pas encore rangée (la touche vole vers
## son emplacement).
var _en_vol: StringName = &""
## Éclat d'un emplacement qui vient de se remplir (1 → 0).
var _eclat := 0.0
var _touches: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(ECART * (EMPLACEMENTS - 1) + RAYON * 2.0, RAYON * 2.0)
	for i in EMPLACEMENTS:
		var l := Label.new()
		l.name = "Key"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(RAYON * 2.0, RAYON * 2.0)
		l.position = centre(i) - l.size * 0.5
		l.add_theme_font_size_override(&"font_size", 18)
		l.add_theme_color_override(&"font_color", Color(0.92, 0.9, 1.0))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_touches.append(l)


## Les capacités rangées, dans l'ordre où on les a retrouvées.
func montrees() -> Array[StringName]:
	var r: Array[StringName] = []
	for c in Monde.capacites:
		if c != _en_vol:
			r.append(c)
	return r


## Centre de l'emplacement `i`, dans le repère de ce contrôle.
func centre(i: int) -> Vector2:
	return Vector2(RAYON + i * ECART, RAYON)


## La touche de `capacite` arrive dans son emplacement : la goutte se remplit.
func ranger(capacite: StringName) -> void:
	if _en_vol == capacite:
		_en_vol = &""
	_eclat = 1.0


## `capacite` vient d'être retrouvée : son emplacement reste vide le temps que
## sa touche y vole. Renvoie la position (écran) où elle doit arriver.
func attendre(capacite: StringName) -> Vector2:
	_en_vol = capacite
	return global_position + centre(mini(Monde.capacites.find(capacite), EMPLACEMENTS - 1))


func _process(delta: float) -> void:
	_eclat = move_toward(_eclat, 0.0, delta * 1.5)
	var liste := montrees()
	visible = not liste.is_empty() or _en_vol != &""
	for i in EMPLACEMENTS:
		var action: StringName = ACTIONS.get(liste[i], &"") if i < liste.size() else &""
		_touches[i].text = Hud.key_label(action) if action != &"" else ""
	queue_redraw()


func _draw() -> void:
	var liste := montrees()
	for i in EMPLACEMENTS:
		var c := centre(i)
		if i < liste.size():
			var r := RAYON * (1.0 + 0.25 * _eclat * float(i == liste.size() - 1))
			draw_circle(c, r, ENCRE)
			draw_arc(c, r, 0.0, TAU, 40, LISERE.lerp(Color.WHITE, _eclat * 0.6), 2.0, true)
		else:
			draw_circle(c, RAYON * 0.8, Color(0.0, 0.0, 0.0, 0.25))
			draw_arc(c, RAYON * 0.8, 0.0, TAU, 32, CREUX, 2.0, true)
