class_name Effort
extends Control
## L'effort, dessiné comme les bulles (Reflexion) : des gouttes de sueur et de
## petits traits autour de sa tête, l'éclat quand la porte lâche, le soupir après.
## Rien à lire, rien à comprendre : on sent seulement que c'est lourd.

const PAPIER := PenseeDessin.PAPIER
const ENCRE := PenseeDessin.ENCRE
const SUEUR := Color(0.62, 0.84, 1.0)
const DUREE_GOUTTE := 0.6

## Où est sa tête, et où ça lâche (coordonnées globales).
var tete := Vector3.ZERO
var prise := Vector3.ZERO
## 0 : au repos ; 1 : elle n'en peut plus.
var force := 0.0
## 0 → 1 : l'éclat, puis le soupir. En dehors, rien.
var eclat := 0.0
var soupir := 0.0

## Les gouttes : [place (en _r, depuis la tête), vitesse, âge].
var _gouttes: Array[Array] = []
var _prochaine := 0.0
var _cote := 1.0
var _vie := 0.0
var _c := Vector2.ZERO
## L'unité du dessin : la moitié de sa tête à l'écran (pixels).
var _r := 20.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Une gerbe d'un coup : la sueur qu'elle essuie, ou l'à-coup.
func gicler(nombre: int, vers := Vector2.UP) -> void:
	for i in nombre:
		var d := vers.rotated(randf_range(-0.7, 0.7))
		_gouttes.append([d * 1.1, d * randf_range(3.5, 5.5), 0.0])


func _process(delta: float) -> void:
	_vie += delta
	var cam := get_viewport().get_camera_3d()
	if cam:
		_c = cam.unproject_position(tete)
		_r = clampf(_c.distance_to(cam.unproject_position(tete + cam.global_basis.x * 0.045)), size.y * 0.025, size.y * 0.09)
	_prochaine -= delta * force
	if force > 0.3 and _prochaine <= 0.0:
		_prochaine = 0.12
		_cote = -_cote
		var d := Vector2(_cote * randf_range(0.5, 1.0), -1.0).normalized()
		_gouttes.append([d * 1.2, d * randf_range(3.0, 5.0), 0.0])
	for g in _gouttes:
		g[1] += Vector2(0.0, 13.0) * delta
		g[0] += g[1] * delta
		g[2] += delta
	_gouttes = _gouttes.filter(func(g: Array) -> bool: return g[2] < DUREE_GOUTTE)
	queue_redraw()


func _draw() -> void:
	for g in _gouttes:
		_goutte(_c + g[0] * _r, (g[1] as Vector2).normalized(), _r * 0.24 * (1.0 - smoothstep(0.7, 1.0, g[2] / DUREE_GOUTTE)))
	if force > 0.3:
		_traits(smoothstep(0.3, 1.0, force))
	if eclat > 0.0 and eclat < 1.0:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_eclat(cam.unproject_position(prise), eclat)
	if soupir > 0.0 and soupir < 1.0:
		_soupir(soupir)


## Une larme, la pointe derrière elle.
func _goutte(p: Vector2, d: Vector2, r: float) -> void:
	if r < 0.5:
		return
	for k in 2:
		var e: float = r * (1.45 if k == 0 else 1.0)
		var pts := PackedVector2Array([p - d * e * 2.1])
		for i in 11:
			pts.append(p + (-d).rotated(0.75 + (TAU - 1.5) * i / 10.0) * e)
		draw_colored_polygon(pts, ENCRE if k == 0 else SUEUR)


## Des traits qui sautent autour de la tête, retracés huit fois par seconde.
func _traits(f: float) -> void:
	var pas := floorf(_vie * 8.0)
	for i in 5:
		var a := -PI * (0.12 + 0.19 * i) + 0.12 * sin(pas * 2.3 + i * 1.7)
		var d := Vector2.from_angle(a)
		var de := 1.75 + 0.15 * sin(pas * 1.9 + i)
		var long := (0.35 + 0.25 * absf(sin(pas * 3.1 + i * 2.2))) * f
		draw_line(_c + d * _r * de, _c + d * _r * (de + long), PAPIER, _r * 0.11, true)


func _eclat(p: Vector2, u: float) -> void:
	var reste := 1.0 - smoothstep(0.55, 1.0, u)
	for i in 9:
		var d := Vector2.from_angle(TAU * i / 9.0 + 0.2)
		var a := lerpf(0.7, 2.4, smoothstep(0.0, 0.7, u))
		var l := (0.9 if i % 2 == 0 else 0.5) * reste
		draw_line(p + d * _r * a, p + d * _r * (a + l), PAPIER, _r * 0.14, true)


## Trois petites bouffées qui montent en s'ouvrant.
func _soupir(u: float) -> void:
	for i in 3:
		var v := clampf(u * 1.6 - 0.25 * i, 0.0, 1.0)
		if v > 0.0 and v < 1.0:
			var p := _c + Vector2(1.3 + 1.1 * v, 0.35 - 0.7 * v - 0.12 * i) * _r
			draw_arc(p, _r * (0.18 + 0.34 * v), 0.0, TAU, 20, Color(PAPIER, 1.0 - v), _r * 0.1, true)
