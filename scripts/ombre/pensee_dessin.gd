class_name PenseeDessin
extends CanvasLayer
## La flaque réfléchit : une bulle de papier au-dessus d'elle, où se dessine au
## crayon, comme par un enfant, ce qu'elle vient de comprendre. Sans un mot.
##   &"bras" : la poignée du frigo est trop haute ; un morceau revient, on l'atteint.
##   &"etirer" : trois dessins. Trop large pour un trait d'ombre, on se brûle ; on
##               se tire en longueur ; toute fine, on y passe.
##   &"ombre_porte" : la porte d'entrée ; de la lumière venue d'une autre porte
##                    allonge l'ombre du portemanteau jusqu'à elle.
##   &"noir" : la lanterne puis la télé s'éteignent ; dans le noir, on se redresse et on ouvre.
##   &"miroir" : le grand miroir de la salle de bain renvoie la lune entre nous
##               et le lavabo ; on bute dessus. Le problème, pas la solution.
##   await pensee.jouer(&"etirer", ombre)

const PAPIER := Color(0.95, 0.92, 0.83)
const CRAYON := Color(0.16, 0.13, 0.24)
const OMBRE := Color(0.33, 0.33, 0.5)
const JAUNE := Color(0.95, 0.68, 0.12)
const BRUN := Color(0.5, 0.29, 0.14)

## Durée d'un dessin, quand la pensée en compte plusieurs.
const PAGE := 2.5

const DUREES := {&"bras": 5.6, &"etirer": 3 * PAGE, &"ombre_porte": 6.5, &"noir": 6.5, &"miroir": 5.5}

var _feuille: Control
var _dessin: StringName
var _qui: Node3D
var _t := 0.0
var _ouvert := 0.0
## Le trait tremble : redessiné autrement plusieurs fois par seconde.
var _graine := 0
var _trait := 0


func jouer(dessin: StringName, qui: Node3D) -> void:
	_dessin = dessin
	_qui = qui
	layer = 6
	_feuille = Control.new()
	_feuille.set_anchors_preset(Control.PRESET_FULL_RECT)
	_feuille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feuille.draw.connect(_dessiner)
	add_child(_feuille)
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(self, "_ouvert", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(DUREES.get(dessin, 5.0))
	t.tween_property(self, "_ouvert", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await t.finished
	queue_free()


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.001)
	_graine = int(_t * 7.0) % 4
	if _feuille:
		_feuille.queue_redraw()


## Où en est le dessin entre `a` et `b` secondes, de 0 à 1.
func _u(a: float, b: float) -> float:
	return smoothstep(a, b, _t)


func _dessiner() -> void:
	if _ouvert <= 0.01:
		return
	_trait = 0
	var ecran := _feuille.size
	var h := ecran.y * 0.42
	var l := h * 1.7
	var pied := Vector2(ecran.x * 0.5, ecran.y * 0.75)
	var cam := _feuille.get_viewport().get_camera_3d()
	if cam and is_instance_valid(_qui):
		pied = cam.unproject_position(_qui.global_position + Vector3.UP * 0.06)
	pied = pied.clamp(ecran * 0.15, ecran * 0.88)
	var centre := Vector2(clampf(pied.x + l * 0.15, l * 0.56, ecran.x - l * 0.56), h * 0.56 + ecran.y * 0.07)
	# Les petites bulles, de la flaque à la grande.
	_feuille.draw_set_transform(Vector2.ZERO)
	var bas := centre + Vector2(-l * 0.16, h * 0.5)
	for i in 3:
		var p := pied.lerp(bas, 0.3 + 0.28 * i)
		_feuille.draw_circle(p, h * (0.018 + 0.013 * i) * _ouvert, PAPIER)
	_feuille.draw_set_transform(centre, 0.0, Vector2.ONE * _ouvert)
	# Le nuage de papier.
	for i in 14:
		var a := TAU * i / 14.0
		_feuille.draw_circle(Vector2(cos(a) * l * 0.4, sin(a) * h * 0.36), h * (0.17 + 0.02 * sin(i * 2.4)), PAPIER)
	var fond := PackedVector2Array()
	for i in 32:
		fond.append(Vector2(cos(TAU * i / 32.0) * l * 0.44, sin(TAU * i / 32.0) * h * 0.42))
	_feuille.draw_colored_polygon(fond, PAPIER)
	# Le dessin : x de 0 à 1,6 et y de 0 (haut) à 1.
	_feuille.draw_set_transform(centre - Vector2(l * 0.385, h * 0.47) * _ouvert, 0.0, Vector2.ONE * h * 0.8 * _ouvert)
	if _dessin == &"etirer":
		_dessin_etirer()
	elif _dessin == &"bras":
		_dessin_bras()
	elif _dessin == &"noir":
		_dessin_noir()
	elif _dessin == &"miroir":
		_dessin_miroir()
	else:
		_dessin_porte()


# --- Le crayon ---------------------------------------------------------------------

func _alea(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + _graine * 78.233) * 43758.5453, 1.0) - 0.5


## Un trait qui tremble un peu, repassé deux fois.
func _ligne(a: Vector2, b: Vector2, c: Color, e := 0.012) -> void:
	for k in 2:
		var pts := PackedVector2Array()
		for i in 6:
			_trait += 1
			pts.append(a.lerp(b, i / 5.0) + Vector2(_alea(_trait), _alea(_trait + 500)) * 0.011)
		_feuille.draw_polyline(pts, c, e)


func _rond(centre: Vector2, r: Vector2, c: Color, plein := false) -> void:
	var pts := PackedVector2Array()
	for i in 19:
		_trait += 1
		var a := TAU * i / 18.0
		pts.append(centre + Vector2(cos(a), sin(a)) * r * (1.0 + _alea(_trait) * 0.1))
	pts[18] = pts[0]
	if plein:
		_feuille.draw_colored_polygon(pts.slice(0, 18), c)
	else:
		_feuille.draw_polyline(pts, c, 0.012)


## Un quadrilatère colorié à la va-vite, en hachures.
func _colorie(a: Vector2, b: Vector2, c: Vector2, d: Vector2, coul: Color, n: int) -> void:
	for i in n:
		var u := (i + 0.5) / n
		_ligne(a.lerp(b, u), d.lerp(c, minf(u + 0.04, 1.0)), coul, 0.009)


func _soleil(p: Vector2, force: float) -> void:
	_rond(p, Vector2(0.07, 0.07), JAUNE, true)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0 + 0.2)
		_ligne(p + d * 0.095, p + d * (0.1 + 0.06 * force), JAUNE)


## La flaque et ses deux yeux.
func _flaque(p: Vector2, r: Vector2, content := false) -> void:
	_rond(p, r, CRAYON, true)
	for s in [-1.0, 1.0]:
		_feuille.draw_circle(p + Vector2(s * 0.028, -0.008), 0.013, Color.WHITE)
	if content:
		_feuille.draw_arc(p + Vector2(0.0, 0.01), 0.022, 0.3, PI - 0.3, 8, Color.WHITE, 0.007)


## En trois dessins, vus de haut : trop large pour le trait d'ombre, elle se
## brûle ; elle se tire en longueur et devient fine ; fine, elle y passe.
func _dessin_etirer() -> void:
	var page := mini(int(_t / PAGE), 2)
	var u := _t - page * PAGE
	for i in 3:
		_rond(Vector2(0.72 + 0.09 * i, 1.0), Vector2(0.018, 0.018), CRAYON, i == page)
	var y := 0.55
	if page == 1:
		# Une boule qu'on tire des deux côtés.
		var tire := _u2(u, 0.5, 1.7)
		var r := Vector2(lerpf(0.13, 0.5, tire), lerpf(0.13, 0.03, tire))
		_rond(Vector2(0.8, y), r, CRAYON, true)
		_yeux(Vector2(0.8 + r.x * 0.75 * tire, y))
		for s in [-1.0, 1.0]:
			var x: float = 0.8 + s * (r.x + 0.06)
			_ligne(Vector2(x, y), Vector2(x + s * 0.12, y), OMBRE)
			for d in [-0.04, 0.04]:
				_ligne(Vector2(x + s * 0.12, y), Vector2(x + s * 0.07, y + d), OMBRE)
		return
	# La lumière partout, sauf un trait, du balai à la porte.
	_colorie(Vector2(0.34, 0.2), Vector2(1.24, 0.2), Vector2(1.24, 0.9), Vector2(0.34, 0.9), Color(JAUNE, 0.75), 17)
	_feuille.draw_line(Vector2(0.3, y), Vector2(1.5, y), PAPIER, 0.09)
	_feuille.draw_line(Vector2(0.3, y), Vector2(1.5, y), OMBRE, 0.05)
	_colorie(Vector2(0.1, 0.36), Vector2(0.34, 0.36), Vector2(0.34, 0.74), Vector2(0.1, 0.74), OMBRE, 9)
	for a in [[1.24, 0.2, 1.24, 0.5], [1.24, 0.6, 1.24, 0.9], [1.3, 0.2, 1.3, 0.5], [1.3, 0.6, 1.3, 0.9]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.022)
	if page == 0:
		var x := 0.22
		var choc := 0.0
		for d in [0.4, 1.4]:
			x += 0.4 * _u2(u, d, d + 0.45) - 0.4 * _u2(u, d + 0.65, d + 0.9)
			choc = maxf(choc, _u2(u, d + 0.3, d + 0.42) * (1.0 - _u2(u, d + 0.65, d + 0.85)))
		_rond(Vector2(x, y), Vector2(0.1, 0.1) * (1.0 - 0.2 * choc), CRAYON, true)
		_yeux(Vector2(x, y))
		if choc > 0.1:
			for s in [-1.0, 1.0]:
				for i in 3:
					var p := Vector2(x + 0.06 * (i - 1), y + s * 0.12)
					_ligne(p, p + Vector2(0.03 * (i - 1), s * 0.07 * choc), Color(0.8, 0.2, 0.15), 0.012)
		return
	var tete := lerpf(0.22, 1.42, _u2(u, 0.3, 1.5))
	var queue := lerpf(0.22, 1.42, _u2(u, 1.55, 1.95))
	if tete - queue > 0.03:
		_feuille.draw_line(Vector2(queue, y), Vector2(tete, y), CRAYON, 0.03)
		_rond(Vector2(queue, y), Vector2(0.1, 0.1) * lerpf(1.0, 0.5, _u2(u, 0.3, 1.5)), CRAYON, true)
		_rond(Vector2(tete, y), Vector2(0.045, 0.03), CRAYON, true)
		_yeux(Vector2(tete, y))
	else:
		_flaque(Vector2(tete, y), Vector2(0.1, 0.1), u > 2.0)


func _yeux(p: Vector2) -> void:
	for s in [-1.0, 1.0]:
		_feuille.draw_circle(p + Vector2(s * 0.024, -0.004), 0.012, Color.WHITE)


## Le frigo entrouvert, sa poignée trop haute ; un morceau revient, le bras s'allonge.
func _dessin_bras() -> void:
	var sol := 0.86
	_ligne(Vector2(0.05, sol), Vector2(1.58, sol), CRAYON)
	var ouvre := _u(4.4, 5.0)
	for a in [[1.0, sol, 1.0, 0.1], [1.45, sol, 1.45, 0.1], [1.0, 0.1, 1.45, 0.1]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.02)
	for i in 5:
		_ligne(Vector2(1.03 + 0.02 * ouvre, 0.2 + 0.13 * i), Vector2(1.06 + 0.34 * ouvre, 0.2 + 0.13 * i), JAUNE)
	var poignee := Vector2(0.97 - 0.1 * ouvre, 0.36)
	_ligne(poignee - Vector2(0.0, 0.07), poignee + Vector2(0.0, 0.07), BRUN, 0.03)
	# Nous, debout.
	var tete := Vector2(0.55, 0.56)
	var epaule := tete + Vector2(0.0, 0.1)
	_ligne(Vector2(0.55, sol), tete, CRAYON, 0.05)
	_flaque(tete, Vector2(0.06, 0.06), _t > 4.0)
	# Trop court, deux fois ; puis la goutte nous rejoint, et il atteint.
	var essai := 0.5 * maxf(sin(PI * _u(0.4, 1.1)), sin(PI * _u(1.2, 1.9)))
	var long := maxf(essai, _u(3.3, 4.0))
	if _t < 2.8:
		_rond(Vector2(0.18, 0.5).lerp(tete, _u(2.1, 2.8)), Vector2(0.035, 0.035), CRAYON, true)
	if long > 0.02:
		_ligne(epaule, epaule.lerp(poignee, long), CRAYON, 0.025)


func _u2(u: float, a: float, b: float) -> float:
	return smoothstep(a, b, u)


## Aïe.
func _piquant(p: Vector2, choc: float) -> void:
	for i in 5:
		var v := Vector2.from_angle(-PI * (0.15 + 0.175 * i))
		_ligne(p + v * 0.1, p + v * (0.1 + 0.06 * choc), Color(0.8, 0.2, 0.15), 0.011)


func _dessin_porte() -> void:
	# Le hall vu de haut, à plat, comme les enfants : deux portes, un manteau.
	_ligne(Vector2(0.08, 0.12), Vector2(1.52, 0.12), CRAYON)
	_ligne(Vector2(0.08, 0.12), Vector2(0.08, 0.92), CRAYON)
	# À droite en haut, la porte d'entrée.
	for a in [[1.2, 0.12, 1.2, 0.5], [1.42, 0.12, 1.42, 0.5], [1.2, 0.5, 1.42, 0.5]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.02)
	_rond(Vector2(1.37, 0.33), Vector2(0.015, 0.015), JAUNE, true)
	# À gauche, celle du salon : elle s'ouvre, la télé éclaire.
	var ouvre := _u(1.0, 1.8)
	_ligne(Vector2(0.08, 0.42), Vector2(0.08 + 0.17 * ouvre, 0.42 - 0.02 + 0.3 * (1.0 - ouvre)), BRUN, 0.025)
	_ligne(Vector2(0.08, 0.74), Vector2(0.16, 0.74), BRUN, 0.02)
	if ouvre > 0.5:
		for i in 5:
			var v := i / 4.0
			_ligne(Vector2(0.12, 0.56 + 0.1 * v), Vector2(0.12 + 0.42 * _u(1.8, 2.5), lerpf(0.38, 0.86, v)), JAUNE)
	# Le portemanteau, et son ombre qui file jusqu'à l'entrée.
	var p := Vector2(0.62, 0.62)
	var file := _u(2.5, 3.8)
	if file > 0.01:
		var bout := p.lerp(Vector2(1.3, 0.56), file)
		_colorie(p + Vector2(0.05, -0.05), bout + Vector2(0.0, -0.07), bout + Vector2(0.0, 0.06), p + Vector2(0.05, 0.06), OMBRE, int(4 + 16 * file))
	_ligne(p + Vector2(0.0, 0.12), p + Vector2(0.0, -0.2), BRUN, 0.022)
	_ligne(p + Vector2(-0.07, 0.13), p + Vector2(0.07, 0.13), BRUN, 0.02)
	_ligne(p + Vector2(-0.07, -0.16), p + Vector2(0.07, -0.16), BRUN, 0.02)
	_rond(p + Vector2(0.0, -0.04), Vector2(0.06, 0.1), CRAYON)
	var va := _u(4.2, 5.4)
	_flaque(Vector2(0.72, 0.64).lerp(Vector2(1.31, 0.56), va), Vector2(0.06 + 0.05 * sin(va * PI), 0.04), va > 0.95)


func _dessin_noir() -> void:
	var sol := 0.86
	var eteinte := _u(1.6, 1.9)
	# Tout s'assombrit quand la télé s'éteint.
	if eteinte > 0.0:
		_colorie(Vector2(0.03, 0.14), Vector2(1.58, 0.14), Vector2(1.58, sol), Vector2(0.03, sol), Color(OMBRE, 0.6), int(1 + 40 * _u(1.6, 2.6)))
	_ligne(Vector2(0.05, sol), Vector2(1.58, sol), CRAYON)
	# La lanterne, dehors, derrière sa fenêtre : elle s'éteint la première.
	for a in [[0.64, 0.16, 0.98, 0.16], [0.98, 0.16, 0.98, 0.46], [0.98, 0.46, 0.64, 0.46], [0.64, 0.46, 0.64, 0.16]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.014)
	if _t < 1.1:
		_soleil(Vector2(0.81, 0.31), 0.4)
	else:
		_rond(Vector2(0.81, 0.31), Vector2(0.06, 0.06), CRAYON)
	# La télé et ses antennes.
	_feuille.draw_rect(Rect2(0.12, 0.5, 0.3, 0.22), JAUNE if eteinte < 0.5 else CRAYON)
	for a in [[0.12, 0.5, 0.42, 0.5], [0.42, 0.5, 0.42, 0.72], [0.42, 0.72, 0.12, 0.72], [0.12, 0.72, 0.12, 0.5],
			[0.27, 0.5, 0.18, 0.34], [0.27, 0.5, 0.36, 0.34], [0.16, 0.72, 0.16, sol], [0.38, 0.72, 0.38, sol]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.016)
	if eteinte < 0.5:
		for i in 4:
			_ligne(Vector2(0.47, 0.54 + 0.05 * i), Vector2(0.62, 0.48 + 0.09 * i), JAUNE)
	# Le pouf, et la porte à sa droite.
	for a in [[1.34, sol, 1.34, 0.2], [1.5, sol, 1.5, 0.2], [1.34, 0.2, 1.5, 0.2]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.02)
	_ligne(Vector2(1.38, 0.44), Vector2(1.38, 0.6), Color(0.75, 0.2, 0.2), 0.02)
	_rond(Vector2(1.12, 0.78), Vector2(0.13, 0.075), Color(0.4, 0.5, 0.45), true)
	# Nous : une flaque, puis debout sur le pouf, le bras vers l'écharpe.
	var debout := _u(2.8, 3.5)
	if debout < 0.05:
		_flaque(Vector2(0.84, sol - 0.02), Vector2(0.085, 0.04))
		return
	var pied := Vector2(0.84, sol).lerp(Vector2(1.12, 0.71), _u(3.7, 4.3)) - Vector2(0.0, 0.14 * sin(PI * _u(3.7, 4.3)))
	var tete := pied - Vector2(0.0, 0.3 * debout)
	_ligne(pied, tete, CRAYON, 0.045)
	_flaque(tete, Vector2(0.06, 0.06), _t > 5.0)
	var tire := _u(4.5, 5.0)
	if tire > 0.0:
		_ligne(tete + Vector2(0.0, 0.1), (tete + Vector2(0.0, 0.1)).lerp(Vector2(1.38, 0.52), tire), CRAYON, 0.02)


func _dessin_miroir() -> void:
	var sol := 0.86
	_ligne(Vector2(0.05, sol), Vector2(1.58, sol), CRAYON)
	# À droite, le lavabo, et le miroir au-dessus.
	for a in [[1.34, 0.62, 1.56, 0.62], [1.36, 0.62, 1.4, 0.7], [1.54, 0.62, 1.5, 0.7], [1.4, 0.7, 1.5, 0.7], [1.45, 0.7, 1.45, sol]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.016)
	for a in [[1.44, 0.16, 1.54, 0.16], [1.54, 0.16, 1.54, 0.5], [1.54, 0.5, 1.44, 0.5], [1.44, 0.5, 1.44, 0.16]]:
		_ligne(Vector2(a[0], a[1]), Vector2(a[2], a[3]), BRUN, 0.018)
	# La lune entre, frappe le miroir, et repart vers le sol.
	var va := _u(0.4, 1.0)
	var revient := _u(1.0, 1.6)
	_rond(Vector2(1.02, 0.12), Vector2(0.06, 0.06), JAUNE, true)
	for k in 3:
		var m := Vector2(1.43, 0.26 + 0.07 * k)
		if va > 0.01:
			_ligne(Vector2(1.08, 0.12), Vector2(1.08, 0.12).lerp(m, va), JAUNE, 0.01)
		if revient > 0.01:
			_ligne(m, m.lerp(Vector2(0.92 + 0.09 * k, sol), revient), JAUNE, 0.014)
	# Nous : on avance, on se brûle, on recule ; deux fois.
	var x := 0.3
	var choc := 0.0
	for d in [1.8, 3.5]:
		x += 0.5 * _u(d, d + 0.7) - 0.5 * _u(d + 0.8, d + 1.1)
		choc = maxf(choc, _u(d + 0.65, d + 0.75) * (1.0 - _u(d + 0.95, d + 1.15)))
	_flaque(Vector2(x, sol - 0.02), Vector2(0.085 - 0.02 * choc, 0.04 + 0.035 * choc))
	if choc > 0.1:
		_piquant(Vector2(x, sol - 0.05), choc)
