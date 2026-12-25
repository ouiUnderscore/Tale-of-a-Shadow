extends Node3D
## Le bras d'ombre qui ouvre le robinet de la cuisine, à l'arrivée des
## canalisations (scripts/pieces/cuisine.gd, cinématique). Une seule
## animation, jouée une fois, pas un système de tentacules : une goutte
## d'encre gonfle au bout du bec, un bras en sort en coulant (il dépasse, puis
## se tasse), file vers la poignée du mitigeur, l'empoigne d'une petite main à
## trois doigts, la tourne d'un quart de tour avec effort, la lâche et claque
## en arrière dans le bec ; le bec se gorge, et l'eau chasse le reste de
## l'ombre (signal `jaillit`).
##
## Le tube est refait à chaque image : une courbe de Bézier du bec à la main,
## mince à la sortie du bec, gonflé au milieu, qui ondule.

## La poignée a fini son quart de tour : l'eau arrive.
signal tourne
## Le bras est rentré, le bec se gorge et crache : le reste de l'ombre sort.
signal jaillit
signal fini

## Les temps de la séquence (secondes depuis le début).
const GOUTTE := 0.0
const SORT := 0.55
const APPROCHE := 1.05
const SAISIT := 1.4
const TIRE := 1.65
const TOURNE := 1.8
const LACHE := 2.3
const RETOUR := 2.45
const GORGE := 2.72
const JAILLIT := 3.05
const DUREE := 3.1

## L'endroit où la main tient la poignée, dans le repère de la poignée
## (le levier pointe vers +Z).
const PRISE := Vector3(0.0, 0.034, 0.072)
## Le rayon du bec : le bras en sort à sa taille, puis gonfle.
const R_BEC := 0.012
const GONFLE := 0.011
const R_BOUT := 0.012
const ANNEAUX := 30
const COTES := 10

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// L'encre du bras : noir pur quelle que soit la lumière (sous la suspension,
// même un noir éclairé blanchit), un liseré froid sur les bords pour en lire
// le volume, comme encre_tuyau.
uniform vec3 couleur_bord : source_color = vec3(0.35, 0.42, 0.7);
void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.5);
	ALBEDO = vec3(0.004, 0.004, 0.007) + couleur_bord * rim * 0.12;
}
"""

## Le bout du bec, d'où sort le bras (il en sort vers le bas).
var base := Vector3.ZERO
## La poignée du mitigeur, qui pivote autour de Y.
var poignee: Node3D
## Le quart de tour (radians, autour de Y).
var quart := PI / 2.0

var _t := 0.0
var _angle0 := 0.0
var _tourne_emis := false
var _jaillit_emis := false
var _im: ImmediateMesh
var _tube: MeshInstance3D
var _masse: MeshInstance3D
var _main: Node3D
var _doigts: Array[Node3D] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var encre := ShaderMaterial.new()
	encre.shader = Shader.new()
	encre.shader.code = SHADER
	_im = ImmediateMesh.new()
	_tube = MeshInstance3D.new()
	_tube.name = "Tube"
	_tube.mesh = _im
	_tube.material_override = encre
	_tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tube)
	_masse = _boule("Goutte", 1.0, encre)
	add_child(_masse)
	_main = Node3D.new()
	_main.name = "Main"
	add_child(_main)
	var paume := _boule("Paume", 0.017, encre)
	paume.scale = Vector3(1.0, 0.85, 0.8)
	_main.add_child(paume)
	for i in 3:
		var pivot := Node3D.new()
		pivot.name = "Doigt%d" % i
		pivot.position = Vector3((i - 1) * 0.011, 0.008, 0.0)
		var doigt := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 0.0055 if i != 1 else 0.006
		c.height = 0.034 if i != 1 else 0.04
		c.radial_segments = 8
		c.rings = 2
		doigt.mesh = c
		doigt.material_override = encre
		doigt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		doigt.position = Vector3(0.0, c.height * 0.45, 0.0)
		pivot.add_child(doigt)
		_main.add_child(pivot)
		_doigts.append(pivot)
	if poignee:
		_angle0 = poignee.rotation.y
	_maj(0.0)


func _boule(nom: String, r: float, m: Material) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.name = nom
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	b.mesh = s
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b


func _process(delta: float) -> void:
	_t += delta
	_maj(_t)
	if not _tourne_emis and _t >= LACHE - 0.1:
		_tourne_emis = true
		tourne.emit()
	if not _jaillit_emis and _t >= JAILLIT:
		_jaillit_emis = true
		jaillit.emit()
	if _t >= DUREE:
		fini.emit()
		queue_free()


## Où en est `t` entre `a` et `b`, de 0 à 1.
static func _u(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


## Ressort amorti : dépasse la cible (~15 %), revient, se pose.
static func _elastique(u: float) -> float:
	return 1.0 - exp(-6.0 * u) * cos(10.0 * u) if u < 1.0 else 1.0


static func _retour_arriere(u: float) -> float:
	return 2.7 * u * u * u - 1.7 * u * u


static func _sortie_arriere(u: float) -> float:
	var v := u - 1.0
	return 1.0 + 2.7 * v * v * v + 1.7 * v * v


## Le quart de tour, avec effort : la poignée résiste, frémit, puis cède
## d'un coup et dépasse un peu.
static func _effort(u: float) -> float:
	if u < 0.35:
		return 0.05 * sin(u / 0.35 * PI * 4.0) * u / 0.35
	return _sortie_arriere((u - 0.35) / 0.65)


func _maj(t: float) -> void:
	# La poignée tourne, et la prise la suit.
	if poignee:
		poignee.rotation.y = _angle0 + quart * _effort(_u(t, TOURNE, LACHE))
	var prise := poignee.global_transform * PRISE if poignee else base + Vector3(0.0, -0.17, 0.0)
	var levier := (poignee.global_basis * Vector3(0.0, 0.0, 1.0)).normalized() if poignee else Vector3.BACK
	# Le bras passe devant le levier (côté pièce) avant de s'y accrocher.
	var approche := prise + Vector3(0.03, 0.06, 0.09)

	# La goutte au bout du bec : elle gonfle et pend avant que le bras sorte ;
	# le bec se gorge avant de cracher le reste de l'ombre.
	var r_goutte := 0.0
	var pend := 1.0
	if t < SORT:
		var u := _u(t, GOUTTE, SORT)
		r_goutte = 0.017 * _sortie_arriere(minf(u * 1.6, 1.0))
		pend = 1.0 + 0.5 * u + 0.12 * sin(u * PI * 5.0)
	elif t < APPROCHE:
		r_goutte = 0.017 * (1.0 - _u(t, SORT, APPROCHE)) + 0.008
	elif t < RETOUR:
		r_goutte = 0.008
	elif t < JAILLIT:
		var u := _u(t, GORGE, JAILLIT)
		r_goutte = 0.008 + 0.014 * u + 0.003 * sin(t * 40.0) * u
		pend = 1.0 + 0.6 * u
	_masse.visible = r_goutte > 0.001
	_masse.global_position = base - Vector3.UP * r_goutte * pend * 0.6
	_masse.scale = Vector3(r_goutte, r_goutte * pend, r_goutte) if _masse.visible else Vector3.ONE * 0.001

	# Le bout du bras.
	var bout := base
	var crochet := 0.0
	var agite := 0.0
	if t >= RETOUR:
		var u := _u(t, RETOUR, GORGE)
		bout = prise.lerp(base, _retour_arriere(u))
		crochet = 1.0 - u
		agite = sin(u * PI) * 1.2
	elif t >= SAISIT:
		bout = prise
		crochet = 1.0
		agite = 0.15 + (0.5 if t >= TIRE and t < LACHE else 0.0)
	elif t >= APPROCHE:
		var u := _u(t, APPROCHE, SAISIT)
		var s := u * u * (3.0 - 2.0 * u)
		bout = approche.lerp(prise, s)
		bout += levier.cross(Vector3.UP).normalized() * sin(u * PI * 2.0) * 0.012 * (1.0 - u)
		crochet = s
		agite = 0.8 * (1.0 - u)
	elif t >= SORT:
		bout = base.lerp(approche, _elastique(_u(t, SORT, APPROCHE)))
		agite = 1.0
	var montee := _u(t, SORT, APPROCHE)

	var visible_bras := t >= SORT and t < GORGE and base.distance_to(bout) > 0.012
	_tube.visible = visible_bras
	_main.visible = visible_bras
	_im.clear_surfaces()
	if not visible_bras:
		return

	# La courbe : elle sort du bec vers le bas et, en fin de course, arrive
	# sur la poignée par l'avant, comme un crochet.
	var longueur := maxf(base.distance_to(bout), 0.02)
	var c1 := base + Vector3.DOWN * longueur * 0.45
	var arrivee := Vector3.DOWN.slerp(Vector3(0.0, -0.45, -0.89).normalized(), crochet)
	var c2 := bout - arrivee * longueur * 0.45
	var tension := 1.0 - 0.22 * sin(_u(t, TIRE, LACHE) * PI)
	var points: Array[Vector3] = []
	var rayons: Array[float] = []
	var cote := Vector3.RIGHT
	for i in ANNEAUX + 1:
		var s := float(i) / ANNEAUX
		var p := _bezier(base, c1, c2, bout, s)
		# L'onde qui parcourt le bras (mouvement secondaire), nulle aux deux bouts.
		var amp := (0.003 + 0.012 * agite) * sin(s * PI)
		p += cote * sin(_t * 13.0 - s * 7.0) * amp
		p += Vector3.FORWARD * cos(_t * 9.0 - s * 5.0) * amp * 0.6
		points.append(p)
		var r := lerpf(R_BEC, R_BOUT, s) + GONFLE * pow(sin(s * PI), 0.8) * minf(s * 6.0, 1.0)
		# Une gorgée d'encre qui descend le bras pendant qu'il sort.
		r += 0.007 * exp(-pow(s - montee * 1.1, 2.0) / 0.012) * (1.0 - montee * montee)
		r *= lerpf(1.0, tension, sin(s * PI))
		rayons.append(r)
	_tracer(points, rayons)

	# La main au bout : axe Y le long du bras, X le long du levier (les doigts
	# s'enroulent autour).
	var tangente := (points[ANNEAUX] - points[ANNEAUX - 1]).normalized()
	var x := (levier - tangente * levier.dot(tangente))
	x = x.normalized() if x.length() > 0.01 else tangente.cross(Vector3.UP).normalized()
	var z := x.cross(tangente).normalized()
	_main.global_transform = Transform3D(Basis(x, tangente, z), bout - tangente * 0.016)
	var serre := _u(t, SAISIT, TIRE) * (1.0 - _u(t, LACHE, RETOUR))
	for i in 3:
		var d := _doigts[i]
		var frisson := sin(_t * 30.0 + i * 2.0) * 0.25 * agite * (1.0 - serre)
		d.rotation = Vector3(lerpf(-0.5, 1.9, serre) + frisson, 0.0, (1 - i) * lerpf(0.5, 0.15, serre))


static func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, s: float) -> Vector3:
	var v := 1.0 - s
	return a * v * v * v + b * 3.0 * v * v * s + c * 3.0 * v * s * s + d * s * s * s


## Un bras de `a` à `b`, plus fin au bout ; `main` : avec sa main. Il arrive en `b`
## depuis `arrivee`, et quitte `a` vers `part_vers`.
func _bras(a: Vector3, b: Vector3, agite: float, r0: float, r1: float, main: bool, serre: float,
		taille := 1.5, arrivee := Vector3(0.0, -0.12, 0.25), part_vers := Vector3.UP) -> void:
	var longueur := a.distance_to(b)
	if main:
		_main.visible = longueur > 0.03
	if longueur < 0.03:
		return
	var c1 := a + part_vers * longueur * 0.45
	var c2 := b + arrivee * longueur * 0.5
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
	_main.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * taille), b - y * 0.0133 * taille)
	for i in 3:
		_doigts[i].rotation = Vector3(lerpf(-0.5, 1.9, serre), 0.0, (1 - i) * lerpf(0.5, 0.15, serre))


## Le tube autour de la courbe, repère transporté le long d'elle (pas de vrille).
func _tracer(points: Array[Vector3], rayons: Array[float]) -> void:
	var n := points.size()
	var anneaux: Array = []
	var normales: Array = []
	var t0 := (points[1] - points[0]).normalized()
	var u := t0.cross(Vector3.FORWARD)
	if u.length() < 0.1:
		u = t0.cross(Vector3.RIGHT)
	u = u.normalized()
	for i in n:
		var t := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		u = (u - t * u.dot(t)).normalized()
		var v := t.cross(u)
		var anneau: Array[Vector3] = []
		var norm: Array[Vector3] = []
		for k in COTES:
			var a := TAU * k / COTES
			var dir := u * cos(a) + v * sin(a)
			anneau.append(points[i] + dir * rayons[i])
			norm.append(dir)
		anneaux.append(anneau)
		normales.append(norm)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n - 1:
		for k in COTES:
			var k2 := (k + 1) % COTES
			for idx in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
				_im.surface_set_normal(normales[idx[0]][idx[1]])
				_im.surface_add_vertex(anneaux[idx[0]][idx[1]])
	_im.surface_end()
