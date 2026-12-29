class_name Reflexion
extends Control
## La flaque réfléchit, comme dans un dessin animé, là où elle est dans la pièce.
## Un petit buste d'encre, cerné de papier pour se lire dans le noir, sort d'elle :
##   - elle bute (un problème seulement) : elle s'écrase, secoue la tête, cligne ;
##   - elle réfléchit : la main sous le menton, les yeux en l'air, un gribouillis
##     tourne au-dessus d'elle ;
##   - elle regarde la feuille (PenseeDessin), sortie du gribouillis ;
##   - fin : un problème, le gribouillis lui retombe dessus et elle soupire ; une
##     idée, il éclate en étoile et elle saute.
## Debout, elle garde sa silhouette : seul le gribouillis se dessine, sur sa tête.

enum Phase { BUTE, PENSE, REGARDE, FIN }

const PAPIER := PenseeDessin.PAPIER
const ENCRE := PenseeDessin.ENCRE
const ETOILE := Color(1.0, 0.8, 0.3)
## Les deux pointes de sa capuche, en rayons de flaque depuis son pied.
const PLIEE: PackedVector2Array = [Vector2(-0.08, -1.35), Vector2(-0.3, -1.9), Vector2(-0.68, -2.1), Vector2(-1.02, -1.86), Vector2(-1.3, -1.32), Vector2(-0.94, -1.6), Vector2(-0.74, -1.5), Vector2(-0.72, -0.9)]
const DROITE: PackedVector2Array = [Vector2(0.72, -0.9), Vector2(0.86, -1.6), Vector2(0.92, -2.3), Vector2(0.44, -1.9), Vector2(0.08, -1.35)]
const DUREE_BUTE := 1.25
const DUREE_PENSE := 1.6
const DUREE_FIN := 1.5

## 0 : la feuille est pliée dans le gribouillis ; 1 : ouverte.
var feuille := 0.0
## Ce qu'elle regarde pendant le dessin (écran).
var vers := Vector2.ZERO
var phase := Phase.PENSE
## Plus de 1 : on est pressé (PenseeDessin).
var allure := 1.0

var _qui: Node3D
var _probleme := false
## Les horloges : depuis le début, et depuis le début de la phase (s).
var _vie := 0.0
var _t := 0.0
## Le buste sort de la flaque, et y rentre.
var _la := 0.0
var _pied := Vector2.ZERO
## L'unité du dessin : le rayon de la flaque à l'écran (pixels).
var _r := 30.0


static func creer(qui: Node3D, probleme: bool) -> Reflexion:
	var r := Reflexion.new()
	r._qui = qui
	r._probleme = probleme
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Jusqu'à ce que le gribouillis soit prêt à s'ouvrir.
func commencer() -> void:
	if _probleme and not _debout():
		if _qui is ShadowController:
			_qui.ecraser(1.0)
		await _passer(Phase.BUTE, DUREE_BUTE)
	await _passer(Phase.PENSE, DUREE_PENSE)
	phase = Phase.REGARDE
	_t = 0.0


## La feuille repliée : la réaction, puis le buste rentre dans la flaque.
func finir() -> void:
	await _passer(Phase.FIN, DUREE_FIN)


func _passer(p: Phase, duree: float) -> void:
	phase = p
	_t = 0.0
	await create_tween().set_ignore_time_scale(true).tween_interval(duree / allure).finished


func _debout() -> bool:
	return _qui is ShadowController and _qui.form == ShadowController.Form.HUMAN


func _process(delta: float) -> void:
	var d := delta * allure / maxf(Engine.time_scale, 0.001)
	_vie += d
	_t += d
	var fini := phase == Phase.FIN and _t > DUREE_FIN - 0.25
	_la = move_toward(_la, 0.0 if fini else 1.0, d * 6.0)
	if _qui is ShadowController:
		_qui.yeux_caches = not _debout() and _la > 0.3
	_situer()
	queue_redraw()


func _enter_tree() -> void:
	if _qui is ShadowController:
		_qui.reflechit = true


func _exit_tree() -> void:
	if is_instance_valid(_qui) and _qui is ShadowController:
		_qui.reflechit = false
		_qui.yeux_caches = false


## Où est la flaque à l'écran, et combien elle y mesure.
func _situer() -> void:
	var cam := get_viewport().get_camera_3d()
	_pied = size * Vector2(0.5, 0.7)
	_r = size.y * 0.07
	if cam == null or not is_instance_valid(_qui):
		return
	var haut := 0.3 if _debout() else 0.0
	var p := _qui.global_position + Vector3.UP * haut
	_pied = cam.unproject_position(p)
	_r = clampf(_pied.distance_to(cam.unproject_position(p + cam.global_basis.x * 0.1)), size.y * 0.09, size.y * 0.13)
	_pied = _pied.clamp(Vector2(_r * 1.5, _r * 3.6), size - Vector2(_r * 1.5, _r * 0.8))


## Le milieu du gribouillis : la feuille en sort, et y rentre.
func nuage() -> Vector2:
	return _pied + Vector2(_r * 0.25, -_r * (1.3 if _debout() else 2.85))


func _u(a: float, b: float) -> float:
	return smoothstep(a, b, _t)


# --- Dessiner -----------------------------------------------------------------------

func _draw() -> void:
	if _la < 0.02:
		return
	var haut := 1.0       # le buste : 1, redressé ; 0,3, à plat
	var large := 1.0
	var decale := Vector2.ZERO
	var regard := Vector2.ZERO
	var yeux := 1.0       # 0, fermés ; 1, ouverts ; plus, écarquillés
	var main := 0.0
	match phase:
		Phase.BUTE:
			# Le choc, puis elle se secoue comme un chien mouillé.
			var choc := 1.0 - _u(0.3, 0.6)
			haut = lerpf(0.75, 0.3, choc)
			large = lerpf(1.0, 1.45, choc)
			decale.x = _r * 0.32 * sin(_t * 32.0) * _u(0.45, 0.6) * (1.0 - _u(0.8, 1.05))
			yeux = -1.0 if _t < 0.95 else (0.1 if _t < 1.03 or (_t > 1.12 and _t < 1.18) else 1.0)
			_eclats(choc * _u(0.0, 0.08))
		Phase.PENSE:
			haut = lerpf(0.75, 1.0, _u(0.0, 0.3)) + 0.03 * sin(_vie * 3.0)
			main = _u(0.15, 0.45)
			# Les yeux cherchent, d'un côté puis de l'autre.
			regard = Vector2(0.55 * sin(_t * 3.2), -1.0) * _u(0.1, 0.35)
			yeux = 0.1 if _t > 0.7 and _t < 0.78 else 1.0
		Phase.REGARDE:
			haut = 1.0 + 0.03 * sin(_vie * 3.0)
			main = 1.0
			regard = (vers - _pied).normalized()
			yeux = 0.1 if fposmod(_vie, 2.6) < 0.09 else 1.0
		Phase.FIN:
			if _probleme:
				# Le gribouillis retombe : elle s'affaisse et soupire.
				var plouf := _u(0.3, 0.55)
				haut = lerpf(1.0, 0.5, plouf)
				large = lerpf(1.0, 1.2, plouf)
				regard = Vector2(0.0, lerpf(-1.0, 0.7, plouf))
				yeux = lerpf(1.0, 0.45, plouf)
			else:
				# L'idée : les yeux ronds, deux petits sauts.
				var saut := absf(sin(PI * clampf((_t - 0.2) / 0.42, 0.0, 2.0))) * (1.0 if _t < 0.62 else 0.55)
				decale.y = -_r * 0.5 * saut
				haut = 1.0 + 0.22 * saut
				large = 1.0 - 0.12 * saut
				yeux = lerpf(1.0, 1.4, _u(0.05, 0.2))
				regard = Vector2(0.0, -0.4)
	if not _debout():
		_buste(_pied + decale, haut * _la, large, regard, yeux, main)
	_au_dessus()
	if phase == Phase.FIN and _probleme and not _debout():
		_soupir()


## Le corps : un petit dôme d'encre qui coule sur sa base, les yeux, la main.
func _buste(p: Vector2, haut: float, large: float, regard: Vector2, yeux: float, main: float) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var monte := maxf(sin(a), 0.0)
		# Étroit en haut, évasé en bas ; le dessous n'est qu'un bord de flaque.
		var x := signf(cos(a)) * pow(absf(cos(a)), 0.8) * large * (1.0 - 0.22 * monte * haut)
		var y := -pow(monte, 0.8) * 1.55 * haut if a < PI else -sin(a) * 0.3
		var onde := 1.0 + 0.02 * sin(a * 5.0 + _vie * 3.0) + 0.012 * sin(a * 9.0 - _vie * 4.0)
		pts.append(p + Vector2(x, y) * _r * onde)
	for s: float in [-1.0, 1.0]:
		var un := Geometry2D.merge_polygons(pts, _oreille(p, haut, large, s, regard))
		if un.size() == 1:
			pts = un[0]
	_tache(pts)
	# Le visage suit le regard : c'est lui qui se tourne.
	var tete := p + Vector2(regard.x * 0.2, -1.05 * haut + regard.y * 0.12 * haut) * _r
	for s in [-1.0, 1.0]:
		var o: Vector2 = tete + Vector2(s * 0.32 * _r * large, 0.0)
		if yeux < 0.0:
			# Le choc : > <
			var c := _r * 0.15
			draw_polyline(PackedVector2Array([o + Vector2(s * c, -c), o + Vector2(-s * c, 0.0), o + Vector2(s * c, c)]), PAPIER, _r * 0.09, true)
			continue
		var ry := _r * 0.25 * yeux
		var rx := _r * 0.17 * maxf(1.0, yeux * 0.9)
		draw_set_transform(o, 0.0, Vector2(rx, maxf(ry, _r * 0.03)))
		draw_circle(Vector2.ZERO, 1.0, PAPIER)
		draw_set_transform(Vector2.ZERO)
		if yeux > 0.3:
			var bord := Vector2(regard.x * rx, regard.y * ry) * 0.45
			draw_circle(o + bord, _r * 0.085, ENCRE)
	if main > 0.05:
		_main(p, haut, main)


## Une pointe de sa capuche (`s` : -1, celle qui est pliée ; 1, la droite). Elles
## s'écrasent avec elle, et traînent un peu derrière son regard.
func _oreille(p: Vector2, haut: float, large: float, s: float, regard: Vector2) -> PackedVector2Array:
	var traine := 0.04 * sin(_vie * 2.3 + s) - 0.12 * regard.x
	var ecart := 1.0 + 0.3 * clampf((0.8 - haut) / 0.4, 0.0, 1.0)
	var gros: PackedVector2Array = PLIEE if s < 0.0 else DROITE
	var pts := PackedVector2Array()
	for i in gros.size():       # les coins coupés : une ligne souple
		var a := gros[i]
		var b := gros[(i + 1) % gros.size()]
		pts.append_array([a.lerp(b, 0.22), a.lerp(b, 0.78)])
	for i in pts.size():
		var q := pts[i]
		q.x = q.x * large * ecart + traine * maxf(-q.y - 1.4, 0.0) * 1.6
		pts[i] = p + Vector2(q.x, q.y * haut) * _r
	return pts


## Sa petite main, sous le menton ; un doigt tapote.
func _main(p: Vector2, haut: float, u: float) -> void:
	var coude := p + Vector2(1.0, 0.02) * _r
	var menton := p + Vector2(0.2, -0.46 * haut) * _r
	var bout := coude.lerp(menton, u)
	var epaule := p + Vector2(0.72, -0.55 * haut) * _r
	var bras := PackedVector2Array()
	for i in 13:        # un bras mou, sans os
		var t := i / 12.0
		bras.append(epaule.lerp(coude, t).lerp(coude.lerp(bout, t), t))
	for k in 2:
		var c: Color = [PAPIER, ENCRE][k]
		var e: float = _r * [0.32, 0.18][k]
		draw_polyline(bras, c, e, true)
		draw_circle(bout, e * 0.75, c)
		for i in 3:
			var tape := 0.35 * maxf(sin(_vie * 7.0), 0.0) if i == 0 else 0.0
			var d := Vector2.UP.rotated(-0.95 + 0.55 * i - tape)
			draw_line(bout, bout + d * _r * 0.24, c, e * 0.6, true)
			draw_circle(bout + d * _r * 0.24, e * 0.3, c)


## Au-dessus de sa tête : le gribouillis, l'étoile.
func _au_dessus() -> void:
	var c := nuage()
	var plein := 0.0
	match phase:
		Phase.PENSE:
			plein = _u(0.3, 1.2)
		Phase.REGARDE:
			plein = 1.0 - feuille
		Phase.FIN:
			if _probleme:
				c = c.lerp(_pied + Vector2(0.0, -_r * 1.2), pow(_u(0.0, 0.4), 2.0))
				plein = 1.0 - _u(0.32, 0.45)
			else:
				plein = 1.0 - _u(0.05, 0.15)
				_etoile(c - Vector2(0.0, _r * 0.55 * _u(0.1, 0.3)), _u(0.08, 0.3), 1.0 - _u(0.95, 1.25))
	if plein < 0.02:
		return
	if phase == Phase.PENSE:
		for i in 2:
			_goutte(_pied.lerp(c, 0.63 + 0.12 * i) + Vector2(_r * 0.5, 0.0), _r * (0.07 + 0.05 * i) * _u(0.2 + 0.15 * i, 0.4 + 0.15 * i))
	# Un fil qui s'emmêle : il s'allonge pendant qu'elle cherche.
	var pts := PackedVector2Array()
	var n := int(lerpf(6.0, 110.0, plein if phase == Phase.PENSE else 1.0))
	var taille := _r * (0.72 if phase == Phase.PENSE else 0.72 * plein)
	for i in n:
		var a := i * 0.31 + _vie * 3.4
		var l := 0.62 + 0.38 * sin(i * 0.173 + _vie * 0.8)
		pts.append(c + Vector2(cos(a) * 1.15, sin(a) * 0.85) * l * taille)
	draw_polyline(pts, PAPIER, _r * 0.24, true)
	draw_polyline(pts, ENCRE, _r * 0.08, true)


func _goutte(p: Vector2, r: float) -> void:
	draw_circle(p, r + _r * 0.05, PAPIER)
	draw_circle(p, r, ENCRE)


## L'idée : le gribouillis éclate.
func _etoile(c: Vector2, u: float, reste: float) -> void:
	if u < 0.02 or reste < 0.02:
		return
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0 + 0.12 * sin(_vie * 5.0)
		var l := (1.0 + 0.12 * sin(i * 2.1 + _vie * 12.0)) if i % 2 == 0 else 0.55
		pts.append(c + Vector2.from_angle(a) * l * _r * 0.95 * u * reste)
	_tache(pts, ETOILE, ENCRE)
	for i in 8:         # rien vers le bas : il y a son visage
		var d := Vector2.from_angle(PI * 0.85 + PI * 1.3 * i / 7.0)
		draw_line(c + d * _r * lerpf(0.6, 1.35, u), c + d * _r * lerpf(0.7, 1.75, u), Color(PAPIER, reste), _r * 0.09, true)


## Le choc : des traits qui giclent autour d'elle.
func _eclats(force: float) -> void:
	if force < 0.05:
		return
	for i in 7:
		var d := Vector2.from_angle(PI + PI * (i + 0.5) / 7.0)
		var a := _pied + d * Vector2(1.7, 1.1) * _r
		draw_line(a, a + d * _r * 0.45 * force, PAPIER, _r * 0.1, true)


## Le soupir : trois petites bouffées, de côté.
func _soupir() -> void:
	for i in 3:
		var u := clampf((_t - 0.55 - 0.13 * i) / 0.6, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			var p := _pied + Vector2(-1.1 - 0.9 * u, -0.45 - 0.35 * u - 0.1 * i) * _r
			draw_arc(p, _r * (0.14 + 0.2 * u), 0.0, TAU, 18, Color(PAPIER, 1.0 - u), _r * 0.07, true)


func _tache(pts: PackedVector2Array, dedans := ENCRE, bord := PAPIER) -> void:
	var tour := pts.duplicate()
	tour.append(pts[0])
	tour.append(pts[1])
	draw_polyline(tour, bord, _r * 0.16, true)
	draw_colored_polygon(pts, dedans)
