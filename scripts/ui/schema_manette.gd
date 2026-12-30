class_name SchemaManette
extends Control
## La manette, dessinée à la craie, et ce que fait chaque bouton. Dans les réglages, elle
## prend la place des touches quand on joue avec. Les boutons sont lus dans l'InputMap,
## et portent le nom que leur donne la marque (voir `Manette`).

const TAILLE := Vector2(690, 252)
const CENTRE := Vector2(345, 134)
const STICK := -3

## Un mot par action : les phrases de la liste du clavier ne tiennent pas ici.
const MOTS := {
	&"jump": "Sauter", &"sprint": "Sprinter", &"interact": "Activer", &"grab": "Déplacer un objet",
	&"transform": "Se transformer", &"etirer": "S'étirer", &"reset_room": "Recommencer", &"pause": "Pause",
}
## Où chaque bouton est sur la manette (depuis son centre), et à quelle hauteur s'écrit
## son mot. À gauche de zéro, le mot est à gauche.
const PLACES := {
	Manette.GACHETTE_G: [Vector2(-84, -88), 18.0], JOY_BUTTON_LEFT_SHOULDER: [Vector2(-106, -65), 58.0],
	STICK: [Vector2(-76, -20), 116.0], JOY_BUTTON_BACK: [Vector2(-20, -24), 190.0],
	Manette.GACHETTE_D: [Vector2(84, -88), 18.0], JOY_BUTTON_RIGHT_SHOULDER: [Vector2(106, -65), 52.0],
	JOY_BUTTON_Y: [Vector2(76, -40), 86.0], JOY_BUTTON_X: [Vector2(56, -20), 118.0],
	JOY_BUTTON_B: [Vector2(96, -20), 150.0], JOY_BUTTON_A: [Vector2(76, 0), 182.0],
	JOY_BUTTON_START: [Vector2(20, -24), 228.0],
}
const QUATRE: Array[int] = [JOY_BUTTON_Y, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_A]
const COULEURS := {JOY_BUTTON_A: Color(0.6, 0.85, 0.55), JOY_BUTTON_B: Color(0.93, 0.52, 0.47),
		JOY_BUTTON_X: Color(0.55, 0.72, 0.97), JOY_BUTTON_Y: Color(0.97, 0.83, 0.47)}

## La moitié droite de son contour ; l'autre est la même, retournée.
const CONTOUR: Array[Vector2] = [Vector2(0, -50), Vector2(44, -52), Vector2(66, -60), Vector2(100, -58), Vector2(122, -38),
		Vector2(136, 12), Vector2(144, 62), Vector2(134, 92), Vector2(110, 94), Vector2(86, 70), Vector2(62, 44), Vector2(30, 38), Vector2(0, 38)]
const TRANCHE: Array[Vector2] = [Vector2(54, -56), Vector2(60, -72), Vector2(98, -74), Vector2(120, -62), Vector2(126, -40)]
const GACHETTE: Array[Vector2] = [Vector2(64, -70), Vector2(66, -92), Vector2(82, -100), Vector2(98, -94), Vector2(106, -68)]

const CORPS := Color(0.075, 0.08, 0.14)
const BORD_MOT := 178.0      # du bord du dessin au bout des mots
var _main := CadreCraie.creer(Color(0, 0, 0, 0), StyleMenu.CRAIE, Vector2.ZERO, 4)
var _plaque := CadreCraie.creer(Color(1, 1, 1, 0.04), Color(StyleMenu.CRAIE, 0.6), Vector2.ZERO, 6, 1.6)


func _init() -> void:
	name = "Manette"
	custom_minimum_size = TAILLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.tremble = 1.4
	_plaque.tremble = 1.2
	_plaque.rayon = 7.0
	visibility_changed.connect(queue_redraw)


## Le mot de chaque bouton. Ce qu'elle n'a pas encore appris reste caché, comme au clavier.
func mots() -> Dictionary:
	var r := {STICK: "Se déplacer"}
	for action: StringName in MOTS:
		var bouton := Manette.bouton(action)
		if bouton >= 0:
			r[bouton] = MOTS[action] if ControlsConfig.apprise(action) else ControlsConfig.PAS_ENCORE
	return r


func _draw() -> void:
	draw_set_transform(Vector2((size.x - TAILLE.x) * 0.5, (size.y - TAILLE.y) * 0.5))
	var m := mots()
	for cote in [-1.0, 1.0]:
		var gachette := Manette.GACHETTE_G if cote < 0.0 else Manette.GACHETTE_D
		var tranche := JOY_BUTTON_LEFT_SHOULDER if cote < 0.0 else JOY_BUTTON_RIGHT_SHOULDER
		_piece(_courbe(GACHETTE, cote), gachette in m)
		_piece(_courbe(TRANCHE, cote), tranche in m)
	var bord := _courbe(CONTOUR, 1.0)
	var gauche := _courbe(CONTOUR, -1.0)
	gauche.reverse()
	bord.append_array(gauche.slice(1, gauche.size() - 1))
	_piece(bord, true)

	# Les deux sticks et la croix.
	for stick: Array in [[Vector2(-76, -20), true], [Vector2(40, 16), false]]:
		_piece(_rond(stick[0], 20.0), stick[1])
		_piece(_rond(stick[0], 12.0), stick[1])
	var croix := PackedVector2Array()
	for p: Vector2 in [Vector2(-5, -16), Vector2(5, -16), Vector2(5, -5), Vector2(16, -5), Vector2(16, 5), Vector2(5, 5),
			Vector2(5, 16), Vector2(-5, 16), Vector2(-5, 5), Vector2(-16, 5), Vector2(-16, -5), Vector2(-5, -5)]:
		croix.append(CENTRE + Vector2(-40, 16) + p)
	_piece(croix, true)
	_piece(_rond(Vector2(0, -36), 7.0), false)
	for b: int in [JOY_BUTTON_BACK, JOY_BUTTON_START]:
		_piece(_rond(PLACES[b][0], 5.5), b in m)
	for b in QUATRE:
		_piece(_rond(PLACES[b][0], 10.0), b in m)
		_signe(CENTRE + PLACES[b][0], b, 15)

	for b: int in m:
		if b in PLACES:
			_mot(b, m[b])
	# Les quatre boutons ont une seule accolade.
	var x := TAILLE.x - BORD_MOT - 12.0
	_fil([Vector2(x + 6, 78), Vector2(x, 84), Vector2(x, 184), Vector2(x + 6, 190)])
	_fil([CENTRE + Vector2(108, -14), Vector2(x, 134)])


func _mot(bouton: int, texte: String) -> void:
	var droite: bool = PLACES[bouton][0].x > 0.0
	var y: float = PLACES[bouton][1]
	var police := StyleMenu.ECRITURE
	var teinte := StyleMenu.PALE if texte == ControlsConfig.PAS_ENCORE else StyleMenu.CRAIE
	var nom := "" if bouton == STICK else Manette.nom_de(bouton)
	var large := 0.0
	if bouton in QUATRE:
		large = 28.0
	elif nom != "":
		large = police.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16.0
	# Le bouton est du côté de la manette, son mot vers l'extérieur.
	var x := TAILLE.x - BORD_MOT if droite else BORD_MOT
	var plaque := Rect2(x if droite else x - large, y - 13.0, large, 26.0)
	if bouton in QUATRE:
		_contour(_rond(plaque.get_center() - CENTRE, 12.5), StyleMenu.CRAIE, 1.6)
		_signe(plaque.get_center(), bouton, 18)
	elif nom != "":
		draw_style_box(_plaque, plaque)
		draw_string(police, Vector2(plaque.position.x, y + 6.0), nom, HORIZONTAL_ALIGNMENT_CENTER, large, 17, StyleMenu.CRAIE)
	var ecart := 9.0 if large > 0.0 else 0.0
	if droite:
		draw_string(police, Vector2(plaque.end.x + ecart, y + 7.5), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, teinte)
	else:
		var fin := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(police, Vector2(plaque.position.x - ecart - fin, y + 7.5), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, teinte)
	if not bouton in QUATRE:
		var bout: Vector2 = CENTRE + PLACES[bouton][0]
		var depart := Vector2(x + (-7.0 if droite else 7.0), y)
		_fil([depart, bout + (depart - bout).normalized() * (21.0 if bouton == STICK else 7.0)])


## Ce qui est gravé sur l'un des quatre boutons : une lettre, ou un signe sur PlayStation.
func _signe(c: Vector2, bouton: int, corps: int) -> void:
	if Manette.marque != &"playstation":
		var teinte: Color = COULEURS[bouton] if Manette.marque == &"xbox" else StyleMenu.CRAIE
		draw_string(StyleMenu.ECRITURE, c + Vector2(-20.0, corps * 0.34), Manette.nom_de(bouton), HORIZONTAL_ALIGNMENT_CENTER, 40.0, corps, teinte)
		return
	var r := corps * 0.3
	match bouton:
		JOY_BUTTON_A:
			draw_line(c - Vector2(r, r), c + Vector2(r, r), StyleMenu.CRAIE, 1.8, true)
			draw_line(c - Vector2(r, -r), c + Vector2(r, -r), StyleMenu.CRAIE, 1.8, true)
		JOY_BUTTON_B: draw_arc(c, r, 0.0, TAU, 20, StyleMenu.CRAIE, 1.8, true)
		JOY_BUTTON_X: draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), StyleMenu.CRAIE, false, 1.8)
		JOY_BUTTON_Y: draw_polyline([c + Vector2(0, -r * 1.2), c + Vector2(r * 1.1, r * 0.8), c + Vector2(-r * 1.1, r * 0.8), c + Vector2(0, -r * 1.2)], StyleMenu.CRAIE, 1.8, true)


## Un morceau de la manette. Pâle s'il ne sert à rien dans le jeu.
func _piece(points: PackedVector2Array, sert: bool) -> void:
	draw_colored_polygon(points, CORPS)
	_contour(points, StyleMenu.CRAIE if sert else Color(StyleMenu.CRAIE, 0.32), 2.0)


func _contour(points: PackedVector2Array, teinte: Color, epaisseur: float) -> void:
	var trait_craie := _main._main_levee(points, true, 0.0)
	trait_craie.append(trait_craie[0])
	draw_polyline(trait_craie, teinte, epaisseur, true)


func _fil(points: PackedVector2Array) -> void:
	draw_polyline(_main._main_levee(points, false, 0.0), Color(StyleMenu.CRAIE, 0.38), 1.5, true)


func _rond(c: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		points.append(CENTRE + c + Vector2.from_angle(TAU * i / 24.0) * r)
	return points


## Une ligne douce qui passe par ces points ; `cote` à -1 la retourne.
func _courbe(points: Array[Vector2], cote: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	var n := points.size()
	for i in n - 1:
		# Au milieu de la manette, la courbe continue de l'autre côté : pas de pointe.
		var avant := points[i - 1] if i > 0 else Vector2(-points[1].x, points[1].y) if points[0].x == 0.0 else points[0]
		var apres := points[i + 2] if i + 2 < n else Vector2(-points[n - 2].x, points[n - 2].y) if points[n - 1].x == 0.0 else points[n - 1]
		for k in 6:
			r.append(points[i].cubic_interpolate(points[i + 1], avant, apres, k / 6.0))
	r.append(points[n - 1])
	for i in r.size():
		r[i] = CENTRE + r[i] * Vector2(cote, 1.0)
	return r
