extends Node3D
## Le frigo s'ouvre, et c'est lourd : elle fait 30 cm, la porte 1,60 m. Elle tire,
## rien ne vient ; elle s'arc-boute, tremble, patine ; la porte cède par à-coups,
## puis lâche d'un coup et l'envoie en arrière. Elle s'éponge le front.
##
## La poignée est à sa place de poignée, trois fois plus haut qu'elle : elle la
## regarde, prend son élan, et ses bras filent jusque-là ; c'est ce que le morceau
## retrouvé lui permet. Elle s'y pend de tout son poids, et la porte ne la pousse
## jamais. Elle reste derrière le battant tout du long, donc dans son ombre. L'angle
## de départ et celui de la fin sont ceux de la pièce.

signal fini

## Avant l'effort (s) : elle lève la tête, plie les genoux, et ses bras partent.
const ELAN := 0.95
const FILENT := -0.12    # ses bras partent
const SAISIT := 0.12
const HEIN := 1.05       # rien n'a bougé ; elle regarde la porte
const PLANTE := 1.35     # les pieds plantés, les genoux pliés
const CEDE := [2.35, 2.85, 3.3]
## Où en est la porte après chaque à-coup (part du chemin).
const PALIERS := [0.13, 0.29, 0.45]
const LACHE := 3.7
const ENVOL := 3.93      # la poignée lui échappe
const RATTRAPE := 4.75
const SOUFFLE := 5.05
const FIN := 6.0
## La poignée : sa distance à la charnière, et son relief. Où l'envol la laisse, à
## l'horizontale depuis la poignée (m).
const POIGNEE_R := 0.61
const RELIEF := 0.07
## Où chaque main la tient (m du sol), l'une au-dessus de l'autre.
const MAINS := {"L": 0.76, "R": 0.81}
## De ses épaules à la poignée, à l'horizontale : au repos, et en plus en forçant.
const BRAS := 0.2
const BRAS_ETIRES := 0.14
## De ses pieds à la poignée, au moins : plus près, couchée en arrière, elle
## passerait à travers la porte, dans la lumière.
const PIEDS := 0.06
const RECUL := 0.36

## L'élan, avant POSES.
const POSES_ELAN := [
	{"t": 0.0, "lean": 0.0, "UpperArm_": Vector3(0.1, 0, 0.1), "Forearm_": Vector3(0.2, 0, 0)},
	# C'est haut.
	{"t": 0.22, "lean": 0.1, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(0.6, 0, 0), "UpperArm_": Vector3(0.05, 0, 0.15), "Forearm_": Vector3(0.2, 0, 0)},
	{"t": 0.48, "lean": 0.1, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(0.62, 0, 0.1), "UpperArm_": Vector3(0.05, 0, 0.15), "Forearm_": Vector3(0.2, 0, 0)},
	{"t": 0.7, "lean": -0.12, "Spine": Vector3(0.1, 0, 0), "Head": Vector3(0.5, 0, 0), "UpperArm_": Vector3(-0.7, 0, 0.25), "Forearm_": Vector3(0.3, 0, 0),
		"Thigh_": Vector3(0.75, 0, 0.08), "Shin_": Vector3(-1.1, 0, 0), "Foot_": Vector3(0.35, 0, 0)},
	{"t": 0.86, "lean": 0.04, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(0.5, 0, 0), "UpperArm_": Vector3(2.7, 0, 0.05), "Forearm_": Vector3(0.0, 0, 0),
		"Foot_": Vector3(0.6, 0, 0)},
]

## Poses clés (spirit_animator.gd). « tremble », « patine », « ferme » (les yeux) et
## « bas » (le bassin descend) vont de 0 à 1, sauf « bas », en mètres.
const POSES := {
	"duree": FIN,
	"secousse": ENVOL,
	"cles": [
		{"t": SAISIT, "lean": 0.05, "UpperArm_": Vector3(2.7, 0, 0.02), "Hand_": Vector3(-0.3, 0, 0), "Head": Vector3(0.5, 0, 0),
			"Foot_": Vector3(0.6, 0, 0)},
		{"t": 0.35, "lean": -0.04, "UpperArm_": Vector3(2.5, 0, 0.02), "Hand_": Vector3(-0.3, 0, 0), "Head": Vector3(0.45, 0, 0)},
		# Un premier coup, confiante.
		{"t": 0.55, "lean": 0.36, "UpperArm_": Vector3(1.45, 0, 0.02), "Forearm_": Vector3(0.05, 0, 0), "Head": Vector3(0.1, 0, 0),
			"Thigh_": Vector3(0.45, 0, 0), "Shin_": Vector3(-0.5, 0, 0), "Foot_": Vector3(-0.2, 0, 0), "bas": -0.03, "tremble": 0.3},
		{"t": 0.8, "lean": 0.38, "UpperArm_": Vector3(1.43, 0, 0.02), "Forearm_": Vector3(0.05, 0, 0), "Head": Vector3(0.1, 0, 0),
			"Thigh_": Vector3(0.45, 0, 0), "Shin_": Vector3(-0.5, 0, 0), "Foot_": Vector3(-0.2, 0, 0), "bas": -0.03, "tremble": 0.5},
		# Hein ? Elle penche la tête, sans lâcher.
		{"t": HEIN, "lean": -0.06, "UpperArm_": Vector3(1.8, 0, 0.02), "Forearm_": Vector3(0.5, 0, 0), "Hand_": Vector3(-0.3, 0, 0),
			"Head": Vector3(0.35, 0.45, 0.35)},
		{"t": PLANTE, "lean": 0.2, "UpperArm_": Vector3(1.6, 0, 0.02), "Forearm_": Vector3(0.2, 0, 0), "Head": Vector3(-0.1, 0.2, 0),
			"Thigh_": Vector3(0.95, 0, 0.12), "Shin_": Vector3(-1.2, 0, 0), "Foot_": Vector3(0.05, 0, 0), "bas": -0.09},
		# Elle s'arc-boute : de plus en plus couchée, les yeux fermés.
		{"t": 1.75, "lean": 0.5, "UpperArm_": Vector3(1.28, 0, 0.02), "Forearm_": Vector3(0.0, 0, 0), "Head": Vector3(0.3, 0.6, 0.1),
			"Thigh_": Vector3(0.85, 0, 0.1), "Shin_": Vector3(-0.85, 0, 0), "Foot_": Vector3(-0.35, 0, 0), "bas": -0.08,
			"tremble": 0.6, "ferme": 1.0, "patine": 0.2},
		{"t": 2.3, "lean": 0.62, "UpperArm_": Vector3(1.18, 0, 0.02), "Forearm_": Vector3(0.0, 0, 0), "Head": Vector3(0.45, 0.7, 0.15),
			"Thigh_": Vector3(0.8, 0, 0.1), "Shin_": Vector3(-0.75, 0, 0), "Foot_": Vector3(-0.45, 0, 0), "bas": -0.08,
			"tremble": 1.0, "ferme": 1.0, "patine": 1.0},
		# Par à-coups : elle recule d'un pas, se recale, recommence.
		{"t": 2.5, "lean": 0.78, "UpperArm_": Vector3(1.0, 0, 0.02), "Head": Vector3(0.5, 0.6, 0),
			"Thigh_L": Vector3(0.3, 0, 0), "Shin_L": Vector3(-0.4, 0, 0), "Thigh_R": Vector3(1.0, 0, 0), "Shin_R": Vector3(-0.7, 0, 0),
			"Foot_": Vector3(-0.5, 0, 0), "bas": -0.06, "tremble": 0.4, "ferme": 0.3},
		{"t": 2.8, "lean": 0.58, "UpperArm_": Vector3(1.22, 0, 0.02), "Head": Vector3(0.4, 0.7, 0.15),
			"Thigh_": Vector3(0.8, 0, 0.1), "Shin_": Vector3(-0.75, 0, 0), "Foot_": Vector3(-0.4, 0, 0), "bas": -0.08,
			"tremble": 1.0, "ferme": 1.0, "patine": 0.8},
		{"t": 3.0, "lean": 0.8, "UpperArm_": Vector3(0.98, 0, 0.02), "Head": Vector3(0.5, 0.5, 0),
			"Thigh_R": Vector3(0.3, 0, 0), "Shin_R": Vector3(-0.4, 0, 0), "Thigh_L": Vector3(1.0, 0, 0), "Shin_L": Vector3(-0.7, 0, 0),
			"Foot_": Vector3(-0.5, 0, 0), "bas": -0.06, "tremble": 0.4, "ferme": 0.3},
		{"t": 3.25, "lean": 0.6, "UpperArm_": Vector3(1.2, 0, 0.02), "Head": Vector3(0.4, 0.7, -0.15),
			"Thigh_": Vector3(0.8, 0, 0.1), "Shin_": Vector3(-0.75, 0, 0), "Foot_": Vector3(-0.4, 0, 0), "bas": -0.08,
			"tremble": 1.0, "ferme": 1.0, "patine": 1.0},
		{"t": LACHE, "lean": 0.7, "UpperArm_": Vector3(1.1, 0, 0.02), "Head": Vector3(0.5, 0.6, 0),
			"Thigh_": Vector3(0.75, 0, 0.1), "Shin_": Vector3(-0.65, 0, 0), "Foot_": Vector3(-0.5, 0, 0), "bas": -0.08,
			"tremble": 1.0, "ferme": 1.0, "patine": 1.0},
		# Ça lâche : les yeux grands ouverts, elle part avec la porte.
		{"t": ENVOL, "lean": 0.85, "UpperArm_": Vector3(1.0, 0, 0.1), "Head": Vector3(0.1, 0, 0),
			"Thigh_L": Vector3(1.2, 0, 0), "Shin_L": Vector3(-0.5, 0, 0), "Thigh_R": Vector3(0.6, 0, 0), "Shin_R": Vector3(-0.6, 0, 0)},
		# Elle bat des bras, un pied en l'air, puis l'autre.
		{"t": 4.12, "lean": 0.62, "UpperArm_L": Vector3(3.0, 0, -0.5), "UpperArm_R": Vector3(0.4, 0, 0.9), "Head": Vector3(-0.2, 0, 0.1),
			"Thigh_L": Vector3(1.3, 0, 0), "Shin_L": Vector3(-0.4, 0, 0), "Thigh_R": Vector3(0.1, 0, 0), "Shin_R": Vector3(-0.6, 0, 0)},
		{"t": 4.32, "lean": 0.34, "UpperArm_L": Vector3(0.4, 0, -0.9), "UpperArm_R": Vector3(3.0, 0, 0.5), "Head": Vector3(-0.2, 0, -0.1),
			"Thigh_R": Vector3(1.2, 0, 0), "Shin_R": Vector3(-0.4, 0, 0), "Thigh_L": Vector3(0.1, 0, 0), "Shin_L": Vector3(-0.5, 0, 0)},
		# Trop loin de l'autre côté, puis d'aplomb.
		{"t": 4.55, "lean": -0.34, "Spine": Vector3(0.25, 0, 0), "UpperArm_": Vector3(0.9, 0, 1.1), "Forearm_": Vector3(0.2, 0, 0),
			"Thigh_L": Vector3(0.5, 0, 0), "Shin_L": Vector3(-0.4, 0, 0), "Thigh_R": Vector3(-0.3, 0, 0), "Shin_R": Vector3(-0.3, 0, 0)},
		{"t": RATTRAPE, "lean": 0.05, "UpperArm_": Vector3(0.3, 0, 0.5), "Forearm_": Vector3(0.3, 0, 0),
			"Thigh_": Vector3(0.15, 0, 0), "Shin_": Vector3(-0.25, 0, 0)},
		# Ouf : les épaules tombent.
		{"t": SOUFFLE, "lean": -0.12, "Spine": Vector3(0.4, 0, 0), "Head": Vector3(-0.35, 0, 0), "UpperArm_": Vector3(0.5, 0, 0.05),
			"Forearm_": Vector3(0.15, 0, 0), "Thigh_": Vector3(0.2, 0, 0), "Shin_": Vector3(-0.35, 0, 0), "bas": -0.02, "ferme": 0.9},
		# Le front, d'un revers de main.
		{"t": 5.35, "lean": 0.0, "Spine": Vector3(0.1, 0, 0), "Head": Vector3(0.05, 0, 0.15), "UpperArm_R": Vector3(2.35, 0, -0.35),
			"Forearm_R": Vector3(1.55, 0, 0), "UpperArm_L": Vector3(0.2, 0, -0.1), "ferme": 0.9},
		{"t": 5.6, "lean": 0.03, "Head": Vector3(0.1, 0, -0.1), "UpperArm_R": Vector3(1.3, 0, 1.1), "Forearm_R": Vector3(0.2, 0, 0),
			"UpperArm_L": Vector3(0.2, 0, -0.1)},
		{"t": FIN, "lean": 0.0, "UpperArm_": Vector3(0.1, 0, 0.1), "Forearm_": Vector3(0.2, 0, 0)},
	],
}

## La cuisine (cuisine_grise.gd).
var piece: Node3D
var cin: Cinematique

var _t := -ELAN
var _esprit: Node3D
var _os: Skeleton3D
var _dessin: Effort
var _depuis := Vector3.ZERO
var _envol := Vector3.ZERO
var _recul := 0.0
var _longs := {"L": 1.0, "R": 1.0}
var _faits := {}


func _ready() -> void:
	process_priority = 10       # après l'animation du corps
	_esprit = piece.ombre.get_node(^"Spirit")
	_os = _esprit.find_children("*", "Skeleton3D", true, false).front()
	_depuis = piece.ombre.global_position
	_esprit.jouer_poses(_poses())
	_de_pres(true)
	var calque := CanvasLayer.new()
	calque.name = "Calque"
	calque.layer = 6
	add_child(calque)
	_dessin = Effort.new()
	calque.add_child(_dessin)
	_dessiner()                 # sa tête est placée avant la première image
	# Face à la porte : elle, toute petite, la poignée là-haut, et ses bras noirs sur la
	# peinture claire. Des plans coupés : en mouvement, la caméra traverserait la
	# lumière du frigo, puis elle.
	_couper(piece._m(8.95, 4.55, 0.42), 59.0)


func _process(delta: float) -> void:
	_t += delta
	piece.poser_angle(_angle())
	_porter()
	_dessiner()
	_moments()
	if _t >= FIN:
		piece.poser_angle(piece.angle_ouvert)
		_de_pres(false)
		set_process(false)
		fini.emit()


## L'élan, puis l'effort, d'un seul tenant.
func _poses() -> Dictionary:
	var poses := POSES.duplicate(true)
	for cle: Dictionary in poses["cles"]:
		cle["t"] += ELAN
	poses["cles"] = POSES_ELAN + (poses["cles"] as Array)
	poses["duree"] += ELAN
	poses["secousse"] += ELAN
	return poses


# --- La porte -----------------------------------------------------------------------

func _angle() -> float:
	var part := 0.0
	for i in 3:
		var pas: float = PALIERS[i] - (PALIERS[i - 1] if i else 0.0)
		part += pas * _ressort(_t - CEDE[i], 0.22)
	part += (1.0 - PALIERS[2]) * _ressort(_t - LACHE, 0.55)
	return lerpf(piece.angle_entrouvert, piece.angle_ouvert, part) + 0.35 * _force() * sin(_t * 71.0)


## De 0 à 1 en `duree`, en dépassant un peu.
func _ressort(t: float, duree: float) -> float:
	var x := clampf(t / duree, 0.0, 1.0) - 1.0
	return 1.0 + x * x * (2.3 * x + 1.3)


## Combien elle force : un premier coup, puis de plus en plus, jusqu'à ce que ça lâche.
func _force() -> float:
	if _t < HEIN:
		return 0.45 * smoothstep(0.4, 0.6, _t) * (1.0 - smoothstep(0.8, HEIN, _t))
	var f := smoothstep(PLANTE, 2.2, _t) * (1.0 - smoothstep(LACHE, LACHE + 0.1, _t))
	# La porte vient d'un coup : elle se relâche, et recommence.
	for c: float in CEDE:
		if _t > c:
			f *= 1.0 - 0.7 * exp(-(_t - c) / 0.12)
	return f


# --- Le corps -----------------------------------------------------------------------

## Les mains sur la poignée, le corps au bout des bras ; puis la poignée lui échappe.
func _porter() -> void:
	var a: float = piece.angle_battant()
	var dehors := _dehors(a)
	var poignee: Vector3 = piece._autour(a, POIGNEE_R) + dehors * RELIEF
	var ombre: ShadowController = piece.ombre
	if _t < ENVOL:
		var epaules := (_main("UpperArm_L") + _main("UpperArm_R")) * 0.5 - ombre.global_position
		var la := poignee + dehors * maxf(BRAS + BRAS_ETIRES * _force() - epaules.dot(dehors), PIEDS)
		la.y = _depuis.y
		la = _depuis.lerp(la, smoothstep(-0.5, 0.45, _t))
		ombre.placer(la, poignee)
		_envol = la
		_recul = maxf(RECUL - (la - poignee).dot(dehors), 0.1)
		for c: String in MAINS:
			_tendre(c, poignee + Vector3.UP * MAINS[c], smoothstep(FILENT, SAISIT, _t))
		return
	# Les bras claquent en revenant à leur taille.
	for c: String in MAINS:
		_allonger(c, 1.0 + (_longs[c] - 1.0) * exp(-(_t - ENVOL) / 0.07))
	_eponger()
	var x := clampf((_t - ENVOL) / (RATTRAPE - ENVOL), 0.0, 1.0)
	var ici := _envol + _dehors(piece.angle_ouvert) * _recul * (1.0 - (1.0 - x) * (1.0 - x))
	# D'aplomb, elle se retourne vers nous.
	var devant := poignee - ici
	var cam := get_viewport().get_camera_3d()
	if cam:
		devant = devant.normalized().slerp(((cam.global_position - ici) * Vector3(1, 0, 1)).normalized(), smoothstep(4.5, RATTRAPE + 0.1, _t))
	ombre.placer(ici, ici + devant)


## Le bras `cote` va jusqu'à `but`, quitte à s'allonger. `part` : 0, sa pose ; 1, il y est.
func _tendre(cote: String, but: Vector3, part: float) -> void:
	var bras := _os.find_bone("UpperArm_" + cote)
	_allonger(cote, 1.0)
	var pose := _os.get_bone_global_pose(bras)
	var main := _os.get_bone_global_pose(_os.find_bone("Hand_" + cote)).origin - pose.origin
	var vers := _os.global_transform.affine_inverse() * but - pose.origin
	_longs[cote] = lerpf(1.0, clampf(vers.length() / main.length(), 0.6, 12.0), part)
	_allonger(cote, _longs[cote])
	var tourne := Quaternion.IDENTITY.slerp(Quaternion(main.normalized(), vers.normalized()), part)
	_tourner_os(bras, tourne, pose)


## L'avant-bras droit passe devant le front, de gauche à droite. Le bras est trop court
## pour une si grosse tête : il s'étire, le coude dehors, sinon la main finirait dedans.
func _eponger() -> void:
	var part := smoothstep(SOUFFLE + 0.05, 5.25, _t) * (1.0 - smoothstep(5.5, 5.62, _t))
	if part <= 0.0:
		return
	var tete := _os.find_bone("Head")
	var ici := Vector3(lerpf(0.02, 0.17, smoothstep(5.25, 5.5, _t)), 0.87, -0.225)
	var but := _os.get_bone_global_pose(tete) * (_os.get_bone_global_rest(tete).affine_inverse() * ici)
	var bras := _os.find_bone("UpperArm_R")
	var coude := _os.find_bone("Forearm_R")
	var main := _os.find_bone("Hand_R")
	var a := _os.get_bone_global_pose(bras).origin
	var l1 := _os.get_bone_rest(coude).origin.length()
	var l2 := _os.get_bone_rest(main).origin.length()
	var d := a.distance_to(but)
	var fois := maxf(1.0, d / (0.75 * (l1 + l2)))
	_allonger("R", lerpf(1.0, fois, part))
	var le_long := (l1 * l1 * fois * fois - l2 * l2 * fois * fois + d * d) / (2.0 * d)
	var axe := (but - a) / d
	var dehors := Vector3(1.0, -0.4, -0.6)
	dehors = (dehors - axe * dehors.dot(axe)).normalized()
	var pli := a + axe * le_long + dehors * sqrt(maxf(l1 * l1 * fois * fois - le_long * le_long, 0.0))
	_viser(bras, coude, pli, part)
	_viser(coude, main, but, part)


## L'os `os` tourne pour que `bout` aille vers `but` (repère du squelette).
func _viser(os: int, bout: int, but: Vector3, part: float) -> void:
	var pose := _os.get_bone_global_pose(os)
	var avant := (_os.get_bone_global_pose(bout).origin - pose.origin).normalized()
	var tourne := Quaternion.IDENTITY.slerp(Quaternion(avant, (but - pose.origin).normalized()), part)
	_tourner_os(os, tourne, pose)


## La rotation seule : une échelle, même infime, s'ajouterait d'image en image.
func _tourner_os(os: int, tourne: Quaternion, pose: Transform3D) -> void:
	var avant := _os.get_bone_global_pose(_os.get_bone_parent(os)).basis.get_rotation_quaternion()
	_os.set_bone_pose_rotation(os, (avant.inverse() * tourne * pose.basis.get_rotation_quaternion()).normalized())


func _allonger(cote: String, fois: float) -> void:
	for os: String in ["Forearm_", "Hand_"]:
		var i := _os.find_bone(os + cote)
		_os.set_bone_pose_position(i, _os.get_bone_rest(i).origin * fois)


## Du battant vers la pièce, du côté de la poignée.
func _dehors(angle: float) -> Vector3:
	var a := deg_to_rad(angle)
	return Vector3(-cos(a), 0.0, -sin(a))


## De ses mains à la barre de la poignée, au pire (m) : pour les tests.
func ecart_des_mains() -> float:
	var a: float = piece.angle_battant()
	var barre: Vector3 = piece._autour(a, POIGNEE_R) + _dehors(a) * RELIEF
	var pire := 0.0
	for c: String in MAINS:
		pire = maxf(pire, _main("Hand_" + c).distance_to(barre + Vector3.UP * MAINS[c]))
	return pire


func _main(os: String) -> Vector3:
	return _os.global_transform * _os.get_bone_global_pose(_os.find_bone(os)).origin


func _tete() -> Vector3:
	return _main("Head") + Vector3.UP * 0.03


# --- Le dessin, les bruits, la caméra ------------------------------------------------

func _dessiner() -> void:
	_dessin.tete = _tete()
	_dessin.force = _force()
	_dessin.eclat = clampf((_t - LACHE) / 0.4, 0.0, 1.0)
	_dessin.soupir = clampf((_t - SOUFFLE + 0.1) / 0.8, 0.0, 1.0)
	_dessin.prise = piece._autour(piece.angle_battant(), POIGNEE_R) + Vector3.UP * MAINS["R"]


func _moments() -> void:
	var ou: Vector3 = piece.ombre.global_position
	if _une_fois(&"tire", 0.45):
		Son.jouer(&"refus", ou, -10.0)
	if _une_fois(&"force", PLANTE + 0.1):
		# Son visage, de profil, sur le fond éclairé.
		_couper(piece._m(10.5, 4.68, 0.4), 32.0)
	for i in 3:
		if _une_fois(StringName("cede%d" % i), CEDE[i]):
			Son.jouer(&"placard", ou, -12.0 + 2.0 * i, 0.12)
			_dessin.gicler(3)
			if cin:
				cin.secouer(0.003, 0.15)
	if _une_fois(&"lache", LACHE):
		Son.jouer(&"frigo", ou, -4.0, 0.04)
		_dessin.gicler(5)
		if cin:
			cin.secouer(0.008, 0.3)
		_couper(piece._m(8.95, 5.0, 0.38), 54.0)
	for i in 3:
		if _une_fois(StringName("pas%d" % i), ENVOL + 0.12 + 0.2 * i):
			Son.jouer(&"pas", ou, -4.0)
	if _une_fois(&"essuie", 5.5):
		_dessin.gicler(4, Vector2(-1.0, -0.4).normalized())


## De si près, les volutes qu'elle boit (darkness_absorb.gd) flottent devant l'image.
func _de_pres(oui: bool) -> void:
	var volutes := piece.ombre.get_node_or_null(^"Absorb/Wisps") as Node3D
	if volutes:
		volutes.visible = not oui


## Un plan coupé qui la garde au milieu.
func _couper(place: Vector3, ouverture: float) -> void:
	if cin == null:
		return
	var avant := cin.fov
	cin.fov = ouverture
	cin.couper(place, _vise)
	cin.fov = avant


## Elle et la poignée tant qu'on les regarde toutes les deux, puis elle seule.
func _vise() -> Vector3:
	var tete := _tete() - Vector3.UP * 0.07
	if _faits.has(&"force") and _t < LACHE:
		return tete
	var haut := tete.lerp(piece._autour(piece.angle_battant(), POIGNEE_R) + Vector3.UP * MAINS["R"], 0.25 if _t > LACHE else 0.55)
	return haut.lerp(tete, smoothstep(ENVOL - 0.1, ENVOL + 0.35, _t))


func _une_fois(quoi: StringName, quand: float) -> bool:
	if _t < quand or _faits.has(quoi):
		return false
	_faits[quoi] = true
	return true
