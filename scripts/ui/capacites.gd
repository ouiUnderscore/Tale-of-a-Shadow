class_name Capacites
extends Control
## Les morceaux de soi retrouvés, en haut à gauche : une rangée de gouttes.
## Pleine, avec la touche de son pouvoir et son nom dessous, pour un morceau
## retrouvé ; en creux pour ceux qui restent à retrouver. On comprend ainsi
## qu'un morceau rend un pouvoir et qu'il y en a d'autres. Dans chaque creux
## dorment deux yeux, comme ceux des morceaux qui s'enfuient au début : ils
## s'ouvrent un instant quand l'un d'eux est retrouvé. Cachée tant qu'on n'en a
## aucun.

## Morceaux prévus dans le jeu entier (la maison n'en donne qu'un).
const EMPLACEMENTS := 4
## Le pouvoir de chaque morceau et la touche qui le déclenche.
const ACTIONS := {&"etirer": &"etirer"}
## Ce que fait ce pouvoir, écrit à côté de sa touche.
const MOTS := {&"etirer": "S'étirer"}
const RAYON := 22.0
const ECART := 58.0
const ENCRE := Color(0.05, 0.04, 0.1, 0.92)
const LISERE := Color(0.5, 0.44, 1.0)
const CREUX := Color(0.7, 0.65, 1.0, 0.5)
const DORMEUR := Color(0.7, 0.65, 1.0, 0.75)
const REGARD := Color(0.96, 0.95, 1.0)
## Combien de temps ils restent ouverts, et l'écart d'un creux au suivant.
const EVEIL := 1.1
const EVEIL_DECALE := 0.13

## Capacité en cours de révélation : pas encore rangée (la touche vole vers
## son emplacement).
var _en_vol: StringName = &""
## Éclat d'un emplacement qui vient de se remplir (1 → 0).
var _eclat := 0.0
## Depuis quand les yeux des creux se sont ouverts ; INF : ils dorment.
var _eveil := INF
var _temps := 0.0
var _touches: Array[Label] = []
var _mots: Array[Label] = []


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
		var m := Label.new()
		m.name = "Action"
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.size = Vector2(ECART + 16.0, 24.0)
		m.position = centre(i) + Vector2(-m.size.x * 0.5, RAYON + 2.0)
		m.add_theme_font_override(&"font", StyleMenu.ECRITURE)
		m.add_theme_font_size_override(&"font_size", 18)
		m.add_theme_color_override(&"font_color", StyleMenu.CRAIE)
		m.add_theme_color_override(&"font_outline_color", StyleMenu.ENCRE)
		m.add_theme_constant_override(&"outline_size", 7)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(m)
		_mots.append(m)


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
	_eveil = 0.0


## `capacite` vient d'être retrouvée : son emplacement reste vide le temps que
## sa touche y vole. Renvoie la position (écran) où elle doit arriver.
func attendre(capacite: StringName) -> Vector2:
	_en_vol = capacite
	return global_position + centre(mini(Monde.capacites.find(capacite), EMPLACEMENTS - 1))


## De combien les yeux du creux `i` sont ouverts (0 : ils dorment).
func ouverture(i: int) -> float:
	var t := _eveil - i * EVEIL_DECALE
	if i < montrees().size() or t <= 0.0 or t >= EVEIL:
		return 0.0
	return minf(smoothstep(0.0, 0.1, t), 1.0 - smoothstep(EVEIL - 0.18, EVEIL, t))


## Rappelle la touche du dernier pouvoir retrouvé.
func battre() -> void:
	_eclat = 1.0


func _process(delta: float) -> void:
	_eclat = move_toward(_eclat, 0.0, delta * 1.5)
	_temps += delta
	_eveil += delta / maxf(Engine.time_scale, 0.01)      # la scène peut être au ralenti
	var liste := montrees()
	visible = not liste.is_empty() or _en_vol != &""
	for i in EMPLACEMENTS:
		var action: StringName = ACTIONS.get(liste[i], &"") if i < liste.size() else &""
		_touches[i].text = Hud.key_label(action) if action != &"" else ""
		_mots[i].text = MOTS.get(liste[i], "") if i < liste.size() else ""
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
			_yeux(i, c, liste.size())


## Fermés : deux traits qui montent et descendent avec leur souffle. Ouverts :
## ils regardent le morceau qui vient de rentrer.
func _yeux(i: int, c: Vector2, retrouves: int) -> void:
	var o := ouverture(i)
	var souffle := sin(_temps * 1.6 + i * 1.1) * 0.7 * (1.0 - o)
	var vers := Vector2(-2.6 if i >= retrouves else 0.0, 0.0) * o
	for cote in [-1.0, 1.0]:
		var p := c + Vector2(cote * 5.6, 1.0 + souffle) + vers
		if o < 0.25:
			draw_arc(p + Vector2(0.0, -2.0), 3.6, 0.45, PI - 0.45, 10, DORMEUR, 1.8, true)
		else:
			draw_set_transform(p, 0.0, Vector2(0.72, o))
			draw_circle(Vector2.ZERO, 4.6, REGARD, true, -1.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
