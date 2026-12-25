class_name TitreVivant
extends Control
## « Tale of a Shadow », et son ombre, qui n'en fait qu'à sa tête : elle respire,
## une lettre se penche, une autre s'étire, une vague la traverse. Quand on lance
## la partie, elle quitte les lettres, se ramasse en flaque et file (`partir`).

signal partie

@export var texte := "Tale of a Shadow"
@export var taille := 112
## L'ombre couchée : de côté et en longueur, par rapport à la hauteur des lettres.
@export var biais := 0.5
@export var longueur := 0.62
## Secondes entre deux caprices de l'ombre.
@export var repos := Vector2(1.6, 3.6)

enum Caprice { PENCHE, ETIRE, VAGUE, PAS }
## Passes superposées, un peu décalées : nette au pied des lettres, floue au bout.
const PASSES := 9
const OMBRE := Color(0.008, 0.01, 0.03)

var _x := PackedFloat32Array()
var _base := 0.0                    # la ligne où sont posées les lettres
var _t := 0.0
var _prochain := 1.2
var _caprices: Array[Dictionary] = []
var _depart := -1.0                 # 0 à 1 une fois lancée
var _duree_depart := 2.4
var _cible := Callable()
var _flaque := PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base = StyleMenu.TITRE.get_ascent(taille)
	for i in texte.length() + 1:
		_x.append(StyleMenu.TITRE.get_string_size(texte.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x)
	custom_minimum_size = Vector2(_x[-1], _base + taille * 0.75)
	_flaque.resize(28)


## L'ombre s'en va. `cible` rend, à chaque image, où elle va à l'écran.
func partir(cible: Callable, duree := 2.4) -> void:
	if _depart >= 0.0:
		return
	_cible = cible
	_duree_depart = duree
	_depart = 0.0


func est_partie() -> bool:
	return _depart >= 1.0


func _process(delta: float) -> void:
	_t += delta
	if _depart >= 0.0 and _depart < 1.0:
		_depart = minf(_depart + delta / _duree_depart, 1.0)
		if _depart >= 1.0:
			partie.emit()
	elif _depart < 0.0:
		_prochain -= delta
		if _prochain <= 0.0:
			_prochain = randf_range(repos.x, repos.y)
			_caprices.append({"quoi": randi() % Caprice.size(), "lettre": _une_lettre(), "u": 0.0,
					"sens": -1.0 if randf() < 0.65 else 1.0})
	for c in _caprices:
		c["u"] += delta / (2.6 if c["quoi"] == Caprice.VAGUE else 1.7)
	_caprices = _caprices.filter(func(c: Dictionary) -> bool: return c["u"] < 1.0)
	queue_redraw()


func _une_lettre() -> int:
	while true:
		var i := randi() % texte.length()
		if texte[i] != " ":
			return i
	return 0


func _draw() -> void:
	var police := StyleMenu.TITRE
	var ramasse := smoothstep(0.0, 0.42, _depart) if _depart >= 0.0 else 0.0
	var centre := Vector2(_x[-1] * 0.5, _base + taille * 0.28)
	if ramasse < 1.0:
		for i in texte.length():
			if texte[i] == " ":
				continue
			var forme := _forme(i)
			var pied := Vector2(_x[i] + forme.z, _base + 2.0).lerp(centre, ramasse)
			var large := lerpf(1.0, 0.35, ramasse)
			var long := forme.y * lerpf(1.0, 0.12, ramasse)
			for p in PASSES:
				var e := (float(p) / (PASSES - 1) - 0.5) * 2.0
				var axe_y := Vector2(-(forme.x + e * 0.035), -long * (1.0 + e * 0.05))
				draw_set_transform_matrix(Transform2D(Vector2(large, 0.0), axe_y, pied))
				draw_char(police, Vector2.ZERO, texte[i], taille, Color(OMBRE, 0.17))
	var reste := 1.0 - (smoothstep(0.15, 0.7, _depart) if _depart >= 0.0 else 0.0)
	if reste > 0.0:
		for i in texte.length():
			draw_set_transform_matrix(Transform2D(0.0, Vector2(_x[i], _base)))
			draw_char(police, Vector2.ZERO, texte[i], taille, Color(StyleMenu.CRAIE, reste))
	if ramasse > 0.0 and _depart < 1.0:
		_dessiner_flaque(centre, ramasse)
	draw_set_transform_matrix(Transform2D())


## Ce que fait l'ombre d'une lettre : biais, longueur, écart de côté.
func _forme(i: int) -> Vector3:
	var f := Vector3(biais + 0.05 * sin(_t * 0.8 + i * 0.35), longueur + 0.04 * sin(_t * 0.6 + i * 0.5), 0.0)
	for c in _caprices:
		var u: float = c["u"]
		var pres := exp(-pow(float(i - int(c["lettre"])), 2.0) / 1.2)
		var elan := sin(PI * u)
		match int(c["quoi"]):
			Caprice.PENCHE:
				f.x += c["sens"] * 0.95 * elan * pres * (1.0 + 0.15 * sin(u * 26.0))
			Caprice.ETIRE:
				f.y += 0.6 * elan * elan * pres
			Caprice.VAGUE:
				var v := clampf(u * 1.8 - 0.8 * i / texte.length(), 0.0, 1.0)
				f.y += 0.32 * sin(PI * v)
				f.x -= 0.25 * sin(TAU * v)
			Caprice.PAS:
				f.z += c["sens"] * 16.0 * elan * pres
	return f


## La flaque du jeu : de l'encre, un lisere pâle, un œil.
func _dessiner_flaque(centre: Vector2, ramasse: float) -> void:
	var va := smoothstep(0.42, 1.0, _depart)
	var ou := centre
	if va > 0.0 and _cible.is_valid():
		var but: Vector2 = get_global_transform().affine_inverse() * (_cible.call() as Vector2)
		ou = centre.lerp(but, va) + Vector2(0, -90.0 * sin(PI * va))
	var r := lerpf(10.0, 52.0, ramasse) * lerpf(1.0, 0.1, va)
	draw_set_transform_matrix(Transform2D(0.0, ou))
	for k in _flaque.size():
		var a := TAU * k / _flaque.size()
		var bord := 1.0 + 0.09 * sin(a * 3.0 + _t * 5.0) + 0.05 * sin(a * 5.0 - _t * 7.0)
		_flaque[k] = Vector2(cos(a) * 1.35, sin(a) * 0.62) * r * bord
	draw_colored_polygon(_flaque, Color(OMBRE, 0.96))
	var lisere := _flaque.duplicate()
	lisere.append(_flaque[0])
	draw_polyline(lisere, Color(0.86, 0.88, 1.0, 0.8 * ramasse), maxf(r * 0.07, 1.0), true)
	draw_circle(Vector2(r * 0.2, -r * 0.05), r * 0.2, Color(0.95, 0.96, 1.0, ramasse), true, -1.0, true)
	draw_circle(Vector2(r * 0.27, -r * 0.05), r * 0.09, OMBRE, true, -1.0, true)
