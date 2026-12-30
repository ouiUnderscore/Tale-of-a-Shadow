class_name Demarche
extends RefCounted
## Sa façon de marcher et de courir (26/12), pour SpiritAnimator.
##
## Chaque patte se pose devant, reste collée au sol pendant que le corps passe, puis
## repart : les angles de la jambe sont calculés pour ça, elle ne patine pas. Plus elle
## va vite, plus la foulée est longue, avec un temps en l'air entre deux appuis.
##
## Tout est à l'échelle 1 (m), dans le plan de la marche : x vers l'avant, y en haut.
## Un angle se compte depuis le bas, positif vers l'avant.

## Le milieu de la patte au repos, dans le modèle (blender/build_shadow_creature.py).
const PATTE := Vector3(0.092, 0.032, -0.035)
## Foulée (m) selon la vitesse (m/s à l'échelle 1) : à l'arrêt, puis par m/s.
const FOULEE := Vector2(0.3, 0.13)
## De combien la patte se pose devant, au plus (marche, course).
const PORTEE := Vector2(0.27, 0.36)
## Le pied (du jarret aux doigts) pendant l'appui, puis en l'air : [moment, angle].
const PIED_POSE := [[0.0, 1.05], [0.45, 0.75], [1.0, 0.0]]
const PIED_EN_L_AIR := [[0.0, 0.0], [0.3, -0.75], [0.78, 0.95], [1.0, 1.05]]

## Où elle en est : 0 la patte gauche se pose, 0,5 la droite.
var phase := 0.0
## 0 : la marche ; 1 : la course.
var course := 0.0
## 1 : à bout d'encre, elle traîne les pattes (réglé par SpiritAnimator). La même
## vitesse, en pas plus petits et plus bas.
var las := 0.0

var _foulee := 0.6
var _portee := 0.25
var _appui := 0.4                 # la part du cycle où une patte est au sol
var _hanche := Vector2(0, 0.5)
var _cuisse := 0.2
var _tibia := 0.2
var _pied := 0.2
var _repos := Vector3.ZERO        # les trois angles au repos
var _sol := 0.045                 # la hauteur de la patte posée


## Prend les mesures de la jambe sur le squelette (`taille` : l'échelle du modèle).
func mesurer(os: Skeleton3D, taille: float) -> void:
	var points: Array[Vector2] = []
	for nom in ["Thigh_R", "Shin_R", "Foot_R"]:
		var o := os.get_bone_global_rest(os.find_bone(nom)).origin * taille
		points.append(Vector2(-o.z, o.y))
	points.append(Vector2(-PATTE.z, PATTE.y) * taille)
	_hanche = points[0]
	_cuisse = points[0].distance_to(points[1])
	_tibia = points[1].distance_to(points[2])
	_pied = points[2].distance_to(points[3])
	_repos = Vector3(_angle(points[1] - points[0]), _angle(points[2] - points[1]), _angle(points[3] - points[2]))
	_sol = points[3].y


## Avance de `delta` s à la vitesse `v` (m/s à l'échelle 1) ; vrai si une patte se pose.
func avancer(delta: float, v: float, allure: float, recule: bool) -> bool:
	course = smoothstep(0.6, 0.95, allure)
	_foulee = (FOULEE.x + FOULEE.y * v) * (1.0 - 0.24 * _traine())
	_portee = minf(_foulee * 0.55, lerpf(PORTEE.x, PORTEE.y, course))
	_appui = _portee / _foulee
	var avant := phase
	phase = fposmod(phase + (-1.0 if recule else 1.0) * v * delta / (2.0 * _foulee), 1.0)
	return v > 0.05 and floori(avant * 2.0) != floori(phase * 2.0)


## Ce qu'elle traîne les pattes : en marchant, pas en courant.
func _traine() -> float:
	return las * (1.0 - 0.7 * course)


## Le corps monte et descend : au plus bas au milieu de l'appui, au plus haut en l'air.
func hauteur() -> float:
	return -lerpf(0.02, 0.05, course) - 0.03 * _traine() - lerpf(0.032, 0.06, course) * cos(TAU * (phase * 2.0 - _appui))


## 1 quand la jambe gauche est devant, -1 quand c'est la droite.
func balancier() -> float:
	return cos(TAU * phase)


## Les angles [cuisse, tibia, pied] d'une jambe (convention de SpiritAnimator), le corps
## penché de `penche` et posé à `haut`. `vers` : où elle va (devant, à droite).
func jambe(gauche: bool, penche: float, haut: float, vers: Vector2) -> Array[Vector3]:
	var p := fposmod(phase + (0.0 if gauche else 0.5), 1.0)
	var but := Vector2(0, _sol)
	var pied := 0.0
	if p < _appui:
		var s := p / _appui
		but.x = _portee * (1.0 - 2.0 * s)
		pied = _suivre(PIED_POSE, s)
	else:
		var s := (p - _appui) / (1.0 - _appui)
		but.x = _portee * (2.0 * smoothstep(0.0, 0.88, s) - 1.0)
		but.y += lerpf(0.11, 0.2, course) * (1.0 - 0.8 * _traine()) * sin(PI * pow(s, 0.8))
		pied = _suivre(PIED_EN_L_AIR, s)
	pied *= 1.0 - 0.7 * _traine()
	var cote := but.x * vers.y
	but.x *= vers.x
	# La hanche, une fois le corps penché ; la patte se pose autour d'elle.
	var h := Vector2(_hanche.x * cos(penche) - _hanche.y * sin(penche), _hanche.y * cos(penche) + _hanche.x * sin(penche) + haut)
	but.x += h.x
	var jarret := but - _vers_bas(pied) * _pied
	var d := jarret - h
	var l := clampf(d.length(), absf(_cuisse - _tibia) + 0.01, _cuisse + _tibia - 0.004)
	var a := _angle(d) + acos(clampf((_cuisse * _cuisse + l * l - _tibia * _tibia) / (2.0 * _cuisse * l), -1.0, 1.0))
	var genou := h + _vers_bas(a) * _cuisse
	var b := _angle(h + d.normalized() * l - genou)
	return [Vector3(a - _repos.x - penche, 0, atan(cote / _hanche.y)), Vector3(b - _repos.y - a + _repos.x, 0, 0),
			Vector3(pied - _repos.z - b + _repos.y, 0, 0)]


static func _angle(v: Vector2) -> float:
	return atan2(v.x, -v.y)


static func _vers_bas(a: float) -> Vector2:
	return Vector2(sin(a), -cos(a))


static func _suivre(points: Array, t: float) -> float:
	for i in points.size() - 1:
		if t <= points[i + 1][0]:
			return lerpf(points[i][1], points[i + 1][1], smoothstep(points[i][0], points[i + 1][0], t))
	return points[-1][1]
