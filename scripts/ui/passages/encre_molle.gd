class_name EncreMolle
extends ColorRect
## L'ombre en gelée d'encre, pour l'écran de chargement : on pose des ronds, des pointes,
## des visages et des yeux à chaque image, encre_molle.gdshader les fond et les éclaire.
## Chaque numéro (vitre.gd, paille.gd…) en hérite et se joue dans `jouer`.
##
## Coordonnées : le centre de l'écran en (0, 0), y vers le haut, 1 = sa hauteur.

const RONDS := 26
const POINTES := 16
const VISAGES := 7
const YEUX := 14
const CORPS := 7
const SOL := -0.27

## Un ressort : va vers `but`, dépasse, tremblote.
class Ressort:
	var x := 0.0
	var v := 0.0
	var but := 0.0
	var raide := 260.0
	var frein := 11.0

	func _init(depart := 0.0, k := 260.0, f := 11.0) -> void:
		x = depart
		but = depart
		raide = k
		frein = f

	func avancer(d: float) -> float:
		for i in 2:
			v += ((but - x) * raide - v * frein) * d * 0.5
			x += v * d * 0.5
		return x


## Le chargement, de 0 à 1 : la jauge du bas le montre.
var avance := 0.0
var t := 0.0
## 0 : son numéro ; 1 : l'encre a rempli l'écran.
var plein := 0.0
## À quel point les morceaux se fondent les uns dans les autres.
var fondu := 0.05

var mat := ShaderMaterial.new()
var _ronds := PackedVector4Array()
var _pointes := PackedVector4Array()
var _gros := PackedVector2Array()
var _visages := PackedVector4Array()
var _yeux := PackedVector4Array()
var _joie := PackedFloat32Array()
var _clin := 1.2
# Les corps : où commencent les ronds, pointes, visages et yeux de chacun.
var _debuts: Array[Vector4i] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mat.shader = preload("res://shaders/encre_molle.gdshader")
	material = mat


## À redéfinir : une image du numéro.
func jouer(_d: float) -> void:
	pass


## À redéfinir : le numéro est à un moment où l'on peut s'arrêter.
func peut_finir() -> bool:
	return true


## À redéfinir : d'où l'encre grossit quand la pièce est prête.
func coeur() -> Vector2:
	return Vector2(0.0, SOL + 0.12)


func _process(delta: float) -> void:
	# Une image qui traîne ne la fait pas sauter d'un coup.
	var d := minf(delta, 0.05)
	t += d
	_clin -= d
	if _clin < -0.11:
		_clin = randf_range(0.9, 2.4)
	_ronds.clear()
	_pointes.clear()
	_gros.clear()
	_visages.clear()
	_yeux.clear()
	_joie.clear()
	_debuts.clear()
	jouer(d)
	if plein > 0.0:
		# Elle enfle jusqu'à remplir l'écran ; le sol descend sous elle.
		var r := 0.12 + plein * plein * 1.5
		rond(coeur().lerp(Vector2.ZERO, plein), Vector2(r, r))
		_rassembler(smoothstep(0.0, 0.85, plein))
		regler(&"verre", Vector4.ZERO)
	regler(&"sol", SOL - 0.6 * plein * plein)
	regler(&"fondu", fondu + 0.12 * plein)
	_envoyer()


## Ses yeux viennent au milieu de l'écran et se plissent, là où le shader les garde ensuite ;
## les yeux en trop s'effacent.
func _rassembler(k: float) -> void:
	for i in _yeux.size():
		var c := -1.0 if i % 2 == 0 else 1.0
		var but := Vector4(0.095 * c, 0.02, 0.052, 0.06) if i < 2 else Vector4(0.095 * c, 0.02, 0.001, 0.002)
		_yeux[i] = _yeux[i].lerp(but, k)
		_joie[i] = lerpf(_joie[i], 1.0, k)
	for i in _visages.size():
		_visages[i] = _visages[i].lerp(Vector4(0.0, 0.02, 0.3, 0.26), k)


func regler(quoi: StringName, valeur: Variant) -> void:
	mat.set_shader_parameter(quoi, valeur)


# --- L'encre ------------------------------------------------------------------------

## Ce qui suit est un autre corps : il ne se fond pas dans le précédent, et l'image se
## calcule plus vite.
func nouveau_corps() -> void:
	if _debuts.size() < CORPS:
		_debuts.append(Vector4i(_ronds.size(), _pointes.size(), _visages.size(), _yeux.size()))


func rond(c: Vector2, r: Vector2) -> void:
	if _ronds.size() < RONDS and minf(r.x, r.y) > 0.002:
		_ronds.append(Vector4(c.x, c.y, maxf(r.x, 0.0), maxf(r.y, 0.001)))


func pointe(a: Vector2, b: Vector2, ra: float, rb: float) -> void:
	if _pointes.size() < POINTES and maxf(ra, rb) > 0.002:
		_pointes.append(Vector4(a.x, a.y, b.x, b.y))
		_gros.append(Vector2(ra, rb))


func visage(c: Vector2, r: Vector2) -> void:
	if _visages.size() < VISAGES:
		_visages.append(Vector4(c.x, c.y, r.x, r.y))


## `sourit` : 0, l'œil rond ; 1, le petit arc content.
func oeil(c: Vector2, r: Vector2, sourit := 0.0) -> void:
	if _yeux.size() < YEUX:
		_yeux.append(Vector4(c.x, c.y, maxf(r.x, 0.001), maxf(r.y, 0.0012)))
		_joie.append(sourit)


## Les yeux clignent tout seuls.
func ouverts() -> float:
	return 0.08 if _clin < 0.0 else 1.0


## Elle, sortie de sa flaque posée en `bas`, haute d'à peu près 1,5 `s`. `sy` l'étire vers
## le haut (elle garde son volume), `penche` la couche, `regard` tourne son visage.
func elle(bas: Vector2, s: float, sy := 1.0, o := {}) -> void:
	var sx := 1.0 / sqrt(maxf(sy, 0.2))
	var penche: float = o.get("penche", 0.0)
	var regard: Vector2 = o.get("regard", Vector2.ZERO)
	var oreilles: float = o.get("oreilles", 0.0)      # couchées (+) ou dressées (-)
	var joues: float = o.get("joues", 0.0)
	var sourit: float = o.get("joie", 0.0)
	var grands: float = o.get("grands", 1.0)
	var flaque: float = o.get("flaque", 1.0)
	var mains: float = o.get("mains", 0.0)            # levées
	var petite := s < 0.15                            # les petites : ni écharpe ni pli
	var p := func(x: float, y: float) -> Vector2: return bas + Vector2((x * sx + penche * y * y) * s, y * sy * s)
	rond(p.call(0.0, 0.74), Vector2((0.6 + joues * 0.35) * sx, (0.53 + joues * 0.16) * sy) * s)
	rond(p.call(0.0, 0.26), Vector2((0.36 + joues * 0.36) * sx, 0.24 * sy) * s)
	if flaque > 0.0:
		rond(p.call(0.0, 0.055), Vector2(0.62 * sx * flaque, 0.075) * s)
	for c: float in [-1.0, 1.0]:
		if not petite:
			rond(p.call(c * (0.44 + 0.16 * mains), 0.16 + 0.42 * mains), Vector2(0.1, 0.095) * s)
			if mains > 0.0:
				pointe(p.call(c * 0.28, 0.3), p.call(c * (0.44 + 0.16 * mains), 0.16 + 0.42 * mains), 0.07 * s, 0.07 * s)
		var racine: Vector2 = p.call(c * 0.36, 1.1)
		var bout := Vector2(c * (0.47 + 0.3 * oreilles) - penche * 0.4, 1.53 - 0.36 * maxf(oreilles, -0.4))
		if c > 0.0 and not petite:
			# La droite est pliée au milieu.
			var pli := Vector2(0.36, 1.1).lerp(bout, 0.72)
			pointe(racine, p.call(pli.x, pli.y), 0.19 * s, 0.1 * s)
			pointe(p.call(pli.x, pli.y), p.call(pli.x + 0.24, pli.y - 0.02 + 0.05 * sin(t * 3.1)), 0.095 * s, 0.035 * s)
		else:
			pointe(racine, p.call(bout.x, bout.y), 0.19 * s, 0.04 * s)
		if joues > 0.0:
			rond(p.call(c * (0.42 + 0.2 * joues), 0.55), Vector2(0.24, 0.22) * s * joues * 1.2)
	if not petite and joues < 0.6:
		# Un bout de l'écharpe, au vent.
		var a := Vector2(-0.5, 0.36 + 0.03 * sin(t * 4.0))
		var b := a + Vector2(-0.27, 0.07 + 0.06 * sin(t * 4.0 - 1.0))
		var taille := 1.0 - joues / 0.6
		pointe(p.call(-0.2, 0.33), p.call(a.x, a.y), 0.09 * s, 0.06 * s * taille)
		pointe(p.call(a.x, a.y), p.call(b.x, b.y), 0.06 * s * taille, 0.012 * s)
	var v := Vector2(regard.x * 0.16, 0.71 + regard.y * 0.09)
	visage(p.call(v.x, v.y), Vector2(0.435 * sx, 0.375 * sy) * s)
	for c: float in [-1.0, 1.0]:
		oeil(p.call(v.x + c * 0.17 + regard.x * 0.07, v.y + 0.01 + regard.y * 0.06), Vector2(0.105 * sx, 0.15 * sy * (ouverts() if sourit < 0.5 else 1.0)) * s * grands, sourit)


func _envoyer() -> void:
	# Les ronds et les pointes de chaque corps, son rectangle.
	if _debuts.is_empty() or _debuts[0] != Vector4i.ZERO:
		_debuts.push_front(Vector4i.ZERO)
	var cadres := PackedVector4Array()
	var bouts := PackedVector4Array()
	var traits := PackedVector4Array()
	var marge := 0.2 if _debuts.size() == 1 else 0.1
	regler(&"marge", marge)
	for i in mini(_debuts.size(), CORPS):
		var de := _debuts[i]
		var a := Vector4i(_ronds.size(), _pointes.size(), _visages.size(), _yeux.size())
		if i + 1 < mini(_debuts.size(), CORPS):
			a = _debuts[i + 1]
		var cadre := Rect2()
		for n in range(de.x, a.x):
			var r := _ronds[n]
			var ici := Rect2(r.x - r.z, r.y - r.w, r.z * 2.0, r.w * 2.0)
			cadre = ici if n == de.x else cadre.merge(ici)
		for n in range(de.y, a.y):
			cadre = cadre.expand(Vector2(_pointes[n].x, _pointes[n].y)).expand(Vector2(_pointes[n].z, _pointes[n].w))
		cadre = cadre.grow(marge)
		cadres.append(Vector4(cadre.position.x, cadre.position.y, cadre.end.x, cadre.end.y))
		bouts.append(Vector4(de.x, a.x, de.y, a.y))
		traits.append(Vector4(de.z, a.z, de.w, a.w))
	regler(&"n_corps", cadres.size())
	cadres.resize(CORPS)
	bouts.resize(CORPS)
	traits.resize(CORPS)
	regler(&"cadres", cadres)
	regler(&"bouts", bouts)
	regler(&"traits", traits)
	var w := get_viewport().get_visible_rect().size
	regler(&"aspect", w.x / maxf(w.y, 1.0))
	regler(&"temps", t)
	regler(&"plein", plein)
	regler(&"charge", clampf(avance, 0.0, 1.0))
	_ronds.resize(RONDS)
	_pointes.resize(POINTES)
	_gros.resize(POINTES)
	_visages.resize(VISAGES)
	_yeux.resize(YEUX)
	_joie.resize(YEUX)
	regler(&"ronds", _ronds)
	regler(&"pointes", _pointes)
	regler(&"gros", _gros)
	regler(&"visages", _visages)
	regler(&"yeux", _yeux)
	regler(&"joie", _joie)
