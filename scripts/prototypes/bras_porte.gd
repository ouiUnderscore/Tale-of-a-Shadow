extends "res://scripts/pieces/bras_robinet.gd"
## Devant la porte d'entrée, la flaque veut la poignée. Un seul geste, une seule
## cause : son bras est trop court ; elle s'accroche à la vanne, s'y hisse tout
## entière et tend l'autre bras. La poignée est à un doigt quand la vanne cède
## sous son poids : elle retombe, et l'eau arrive.
## Le bras et la main sont ceux du robinet.

## La flaque quitte le sol, puis y retombe (`fini` vient après).
signal decolle
signal retombe

const MONTE := 0.8       # le bras monte vers la poignée
const PEINE := 1.7       # il tremble, trop court
const RENONCE := 2.1     # il retombe à moitié
const ACCROCHE := 2.6    # et trouve la vanne
const SERRE := 2.85
const HISSE := 3.6       # le corps suit
const TEND := 4.5        # l'autre bras va vers la poignée
const CEDE := 5.0
const LACHE_VANNE := 5.6
const CHUTE := 5.85
const TOURNEE := 6.0
const ETALE := 6.5
## Jusqu'où va le bras depuis le sol, et depuis la vanne (part du chemin).
const TROP_COURT := 0.66
const PRESQUE := 0.93

var haut := Vector3.ZERO
var volant: Node3D
var rayon_volant := 0.07
## Où elle retombe.
var chute := Vector3.ZERO
var rayon_corps := 0.1

var _dits := {}


func _dire(quand: float, quoi: Signal) -> void:
	if _t >= quand and not _dits.has(quand):
		_dits[quand] = true
		quoi.emit()


func _process(delta: float) -> void:
	_t += delta
	_maj(_t)
	_dire(SERRE, decolle)
	_dire(CEDE + 0.2, tourne)
	_dire(CHUTE, retombe)
	if _t >= ETALE:
		fini.emit()
		queue_free()


## La prise sur le volant, du côté de la porte : le poids l'entraîne vers le bas.
func _prise() -> Vector3:
	var a := 2.3 + volant.rotation.z
	return volant.global_position + Vector3(cos(a), sin(a), 0.0) * rayon_volant + Vector3(0.0, 0.0, 0.02)


func _maj(t: float) -> void:
	if volant == null:
		return
	# Il grince un peu quand elle s'y pend, et cède d'un coup.
	var tourne_de := TAU * 0.75 * _effort(_u(t, CEDE - 0.35, TOURNEE))
	volant.rotation.z = tourne_de + 0.04 * sin(t * 22.0) * _u(t, SERRE, HISSE) * (1.0 - _u(t, HISSE, HISSE + 0.3))
	var bas := _prise()
	var pendu := bas + Vector3(-0.03, -0.15, 0.07)
	_im.clear_surfaces()

	# Le corps : une goutte qui grimpe le long de son bras, pend, puis tombe.
	var corps := base
	var haute := 1.0
	_masse.visible = t >= SERRE and t < CHUTE
	if t >= LACHE_VANNE:
		var u := _u(t, LACHE_VANNE, CHUTE)
		corps = pendu.lerp(chute, u)
		corps.y = lerpf(pendu.y, chute.y, u * u)
		haute = 1.0 + 0.5 * u
	elif t >= SERRE:
		var u := _u(t, SERRE, HISSE)
		corps = base.lerp(pendu, _sortie_arriere(u))
		corps.x += 0.015 * sin(t * 5.0) * u
		haute = 1.0 + 0.7 * sin(u * PI) + 0.25 * u
	if _masse.visible:
		var r := rayon_corps * _sortie_arriere(_u(t, SERRE, SERRE + 0.25))
		_masse.global_position = corps
		_masse.scale = Vector3(r, r * haute, r) / sqrt(haute)

	# Le bras qui tient la vanne.
	if t >= SERRE and t < LACHE_VANNE:
		_bras(corps, bas, 0.3, 0.026, 0.02, false, 1.0)

	# Celui qui cherche.
	if t < SERRE:
		var trop_court := base.lerp(haut, TROP_COURT)
		var recul := base.lerp(bas, 0.45) + Vector3(0.0, 0.05, 0.15)
		var bout := trop_court
		var agite := 0.6
		var ferme := 0.0
		if t < MONTE:
			bout = base.lerp(trop_court, _elastique(_u(t, 0.0, MONTE)))
			agite = 1.0
		elif t < PEINE:
			# Il se tend encore, par à-coups, sans y arriver.
			var u := _u(t, MONTE, PEINE)
			bout += (haut - base).normalized() * 0.05 * absf(sin(u * PI * 3.0))
			ferme = 0.6 * maxf(0.0, sin(u * PI * 6.0))
		elif t < RENONCE:
			bout = trop_court.lerp(recul, smoothstep(0.0, 1.0, _u(t, PEINE, RENONCE)))
			agite = 1.2
		else:
			bout = recul.lerp(bas, smoothstep(0.0, 1.0, _u(t, RENONCE, ACCROCHE)))
			ferme = _u(t, ACCROCHE, SERRE)
			agite = 0.5 * (1.0 - ferme)
		_bras(base, bout, agite, 0.045, 0.016, true, ferme)
	elif t >= HISSE and t < CHUTE:
		var presque := pendu.lerp(haut, PRESQUE)
		var bout := corps.lerp(presque, _elastique(_u(t, HISSE, TEND)))
		if t >= TEND and t < CEDE:
			bout += (haut - pendu).normalized() * 0.015 * absf(sin((t - TEND) * 9.0))
		elif t >= CEDE:
			bout = presque.lerp(corps, smoothstep(0.0, 1.0, _u(t, CEDE + 0.1, LACHE_VANNE)))
		_bras(corps, bout, 0.4 if t < CEDE else 1.4, 0.03, 0.014, true, 0.0)
	else:
		_main.visible = false
	_tube.visible = _im.get_surface_count() > 0


## Un bras de `a` à `b`, plus fin au bout ; `main` : avec sa main.
func _bras(a: Vector3, b: Vector3, agite: float, r0: float, r1: float, main: bool, serre: float) -> void:
	var longueur := a.distance_to(b)
	if main:
		_main.visible = longueur > 0.03
	if longueur < 0.03:
		return
	var c1 := a + Vector3.UP * longueur * 0.45
	var c2 := b + Vector3(0.0, -0.12, 0.25) * longueur * 0.5
	var points: Array[Vector3] = []
	var rayons: Array[float] = []
	for i in ANNEAUX + 1:
		var s := float(i) / ANNEAUX
		var amp := (0.003 + 0.018 * agite) * sin(s * PI) * minf(longueur * 2.0, 1.0)
		points.append(_bezier(a, c1, c2, b, s) + Vector3.RIGHT * sin(_t * 13.0 - s * 7.0) * amp)
		rayons.append(lerpf(r0, r1, sqrt(s)))
	_tracer(points, rayons)
	if not main:
		return
	var y := (points[ANNEAUX] - points[ANNEAUX - 1]).normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	if absf(y.x) > 0.95:
		x = (Vector3.UP - y * y.y).normalized()
	_main.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * 1.5), b - y * 0.02)
	for i in 3:
		_doigts[i].rotation = Vector3(lerpf(-0.5, 1.9, serre), 0.0, (1 - i) * lerpf(0.5, 0.15, serre))
