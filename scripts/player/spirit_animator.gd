extends Node3D
## Animation procédurale de l'esprit d'encre (forme humanoïde).
##
## Le modèle (shadow_spirit.glb, blender/build_shadow_spirit.py) est une seule
## surface skinnée : on fait tourner les os du Skeleton3D selon la vitesse et
## la phase de saut de l'ombre. Repos (respiration, tête qui penche, clignement),
## marche, sprint (penché, grandes foulées), saut (jambes repliées à la montée,
## bras écartés à la descente). Genoux et coudes plient ; la pointe de la
## capuche suit avec un ressort (elle traîne derrière en course, se soulève
## à la chute, balance quand l'ombre tourne).
##
## Objet saisi (`held` de l'ombre) : mains à plat dessus, corps penché dans
## l'effort, en avant quand on pousse, en arrière quand on tire.
##
## Actions (`jouer_action`) : poses clés jouées par-dessus l'animation de base,
## ex. « pousser » (élan, poussée bras tendus, regard qui suit la chute).
##
## Humeur (Humeur, 25/12) : à l'arrêt, elle se tient selon ce qu'elle ressent, et se
## tourne vers ce qu'elle regarde ; en marche, il n'en reste que les yeux et un peu de
## la tête. Une manie (Manies) peut aussi lui tirer la capuche.
##
## Conventions (repère du modèle, avant = -Z) : un angle positif autour de X
## envoie un membre vers l'avant ; autour de Z, vers +X.

## Un pied se pose (marche ou course ; `allure` 0 = lent, 1 = sprint).
signal pas_pose(allure: float)

## Échelle du modèle (1,1 m dans Blender → ~1,5 m de haut).
@export var model_scale: float = 1.4
## Foulées par mètre parcouru.
@export var stride_frequency: float = 1.5
## Raideur et amortissement du ressort de la capuche.
@export var hood_stiffness: float = 60.0
@export var hood_damping: float = 7.0

var _phase: float = 0.0
var _lean: float = 0.0
var _air: float = 0.0
var _time: float = 0.0
var _hood := Vector2.ZERO        # x : tangage, y : roulis
var _hood_speed := Vector2.ZERO
var _last_yaw: float = 0.0
var _blink_in: float = 2.0
var _blink: float = 0.0
var _bouge: float = 0.0           # 0 = arrêt, 1 = en marche (lissé, pas d'à-coup)
var _tient: float = 0.0           # 0 = mains libres, 1 = sur un objet saisi
var _cote: float = 0.0            # objet mené de côté : -1 à gauche, 1 à droite
var _tire: float = 0.0            # 0 = pousse, 1 = tire à reculons
var _reception: float = 0.0       # écrasement à l'atterrissage, retombe vite
var _au_sol_avant := true
var _regard := Vector2.ZERO       # où regarde la tête au repos (lacet, tangage)
var _regard_cible := Vector2.ZERO
var _regard_dans: float = 1.5
var _roulis: float = 0.0
var _pose_humeur: Dictionary = {}
var _poids: float = 0.0           # ce que l'humeur prend du corps (0 à 1)
var _penche_humeur: float = 0.0
var _bas_humeur: float = 0.0
var _tour: float = 0.0            # le corps tourné vers ce qu'elle regarde, à l'arrêt
var _bond_avant: float = 0.0
var _seul: float = 0.0            # ce que la pose retire de l'animation de repos
var _capuche_tenue: float = 0.0   # 1 : une main tient la capuche, le ressort attend
var _capuche: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _vitesse_y_avant: float = 0.0

@onready var _body: CharacterBody3D = get_parent() as CharacterBody3D
@onready var _model: Node3D = $Model
@onready var _skel: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false).front() \
		if not _model.find_children("*", "Skeleton3D", true, false).is_empty() else null

## Actions : poses clés {t (s), lean (penché du modèle, < 0 = en avant),
## os : Vector3 angles}. Les os absents gardent l'animation de base. Les deux
## côtés sont symétriques : « _ » désigne L et R (écart Z en miroir).
const ACTIONS := {
	&"pousser": {
		"duree": 1.25,
		"cles": [
			{"t": 0.0, "lean": 0.0},
			# Élan : recule le buste, bras repliés devant la poitrine, coudes
			# ouverts, jambe avant fléchie.
			{"t": 0.3, "lean": 0.14, "Spine": Vector3(-0.12, 0, 0), "Head": Vector3(0.15, 0, 0),
				"UpperArm_": Vector3(0.95, 0, 0.3), "Forearm_": Vector3(1.6, 0, 0), "Hand_": Vector3(-0.6, 0, 0),
				"Thigh_L": Vector3(0.35, 0, 0), "Shin_L": Vector3(-0.55, 0, 0), "Foot_L": Vector3(0.1, 0, 0),
				"Thigh_R": Vector3(-0.15, 0, 0), "Shin_R": Vector3(-0.35, 0, 0), "Foot_R": Vector3(0.25, 0, 0)},
			# Poussée : tout le corps part en avant, bras tendus, paumes à plat.
			{"t": 0.45, "lean": -0.5, "Spine": Vector3(0.28, 0, 0), "Head": Vector3(-0.3, 0, 0),
				"UpperArm_": Vector3(1.55, 0, 0.08), "Forearm_": Vector3(0.08, 0, 0), "Hand_": Vector3(-1.0, 0, 0),
				"Thigh_L": Vector3(0.65, 0, 0), "Shin_L": Vector3(-0.5, 0, 0), "Foot_L": Vector3(-0.15, 0, 0),
				"Thigh_R": Vector3(-0.5, 0, 0), "Shin_R": Vector3(-0.1, 0, 0), "Foot_R": Vector3(0.45, 0, 0)},
			# Reste penché, bras encore tendus, la tête suit la chute.
			{"t": 0.8, "lean": -0.32, "Spine": Vector3(0.2, 0, 0), "Head": Vector3(-0.1, 0.25, 0.2),
				"UpperArm_": Vector3(1.25, 0, 0.12), "Forearm_": Vector3(0.35, 0, 0), "Hand_": Vector3(-0.5, 0, 0),
				"Thigh_L": Vector3(0.5, 0, 0), "Shin_L": Vector3(-0.45, 0, 0), "Foot_L": Vector3(-0.05, 0, 0),
				"Thigh_R": Vector3(-0.35, 0, 0), "Shin_R": Vector3(-0.15, 0, 0), "Foot_R": Vector3(0.35, 0, 0)},
			{"t": 1.25, "lean": 0.0},
		],
		# Instant de la poussée : la capuche part en arrière.
		"secousse": 0.4,
	},
	# Appuyer sur un interrupteur : un pas, le bras droit tendu, l'index qui
	# presse (contact vers 0,3 s), puis le bras qui revient.
	&"appuyer": {
		"duree": 0.75,
		"cles": [
			{"t": 0.0, "lean": 0.0},
			{"t": 0.18, "lean": -0.1, "Spine": Vector3(0.08, 0.15, 0), "Head": Vector3(-0.05, 0.1, 0),
				"UpperArm_R": Vector3(1.0, 0, 0.15), "Forearm_R": Vector3(1.1, 0, 0), "Hand_R": Vector3(-0.3, 0, 0),
				"Thigh_L": Vector3(0.25, 0, 0), "Shin_L": Vector3(-0.3, 0, 0)},
			{"t": 0.3, "lean": -0.22, "Spine": Vector3(0.14, 0.2, 0), "Head": Vector3(-0.15, 0.12, 0),
				"UpperArm_R": Vector3(1.45, 0, 0.05), "Forearm_R": Vector3(0.1, 0, 0), "Hand_R": Vector3(-0.7, 0, 0),
				"UpperArm_L": Vector3(-0.2, 0, -0.15),
				"Thigh_L": Vector3(0.4, 0, 0), "Shin_L": Vector3(-0.35, 0, 0),
				"Thigh_R": Vector3(-0.2, 0, 0), "Foot_R": Vector3(0.2, 0, 0)},
			{"t": 0.45, "lean": -0.18, "Spine": Vector3(0.12, 0.18, 0),
				"UpperArm_R": Vector3(1.35, 0, 0.08), "Forearm_R": Vector3(0.3, 0, 0), "Hand_R": Vector3(-0.5, 0, 0),
				"Thigh_L": Vector3(0.35, 0, 0), "Shin_L": Vector3(-0.3, 0, 0)},
			{"t": 0.75, "lean": 0.0},
		],
		"secousse": 0.3,
	},
	# Prologue : arraché du corps de l'enfant, tiré en arrière par la tempête ;
	# penché en arrière, il tend les bras vers son corps, l'un puis l'autre,
	# jambes qui traînent.
	&"arrache": {
		"duree": 4.6,
		"cles": [
			{"t": 0.0, "lean": 0.0},
			{"t": 0.35, "lean": 0.4, "Spine": Vector3(-0.2, 0, 0), "Head": Vector3(0.25, 0, 0),
				"UpperArm_L": Vector3(1.75, 0, -0.1), "UpperArm_R": Vector3(1.2, 0, 0.35),
				"Forearm_": Vector3(0.15, 0, 0), "Hand_": Vector3(-0.3, 0, 0),
				"Thigh_L": Vector3(-0.55, 0, 0), "Shin_L": Vector3(-0.9, 0, 0),
				"Thigh_R": Vector3(-0.2, 0, 0), "Shin_R": Vector3(-0.5, 0, 0)},
			{"t": 1.0, "lean": 0.48, "Spine": Vector3(-0.28, 0, 0.1), "Head": Vector3(0.3, 0.15, 0),
				"UpperArm_L": Vector3(1.15, 0, -0.4), "UpperArm_R": Vector3(1.8, 0, 0.1),
				"Forearm_": Vector3(0.1, 0, 0), "Hand_": Vector3(-0.4, 0, 0),
				"Thigh_L": Vector3(-0.25, 0, 0), "Shin_L": Vector3(-0.6, 0, 0),
				"Thigh_R": Vector3(-0.6, 0, 0), "Shin_R": Vector3(-1.0, 0, 0)},
			{"t": 1.7, "lean": 0.42, "Spine": Vector3(-0.22, 0, -0.1), "Head": Vector3(0.2, -0.15, 0),
				"UpperArm_L": Vector3(1.8, 0, -0.05), "UpperArm_R": Vector3(1.25, 0, 0.4),
				"Forearm_": Vector3(0.1, 0, 0), "Hand_": Vector3(-0.4, 0, 0),
				"Thigh_L": Vector3(-0.6, 0, 0), "Shin_L": Vector3(-1.0, 0, 0),
				"Thigh_R": Vector3(-0.25, 0, 0), "Shin_R": Vector3(-0.55, 0, 0)},
			{"t": 2.4, "lean": 0.55, "Spine": Vector3(-0.3, 0, 0.08), "Head": Vector3(0.3, 0.1, 0),
				"UpperArm_L": Vector3(1.2, 0, -0.45), "UpperArm_R": Vector3(1.85, 0, 0.05),
				"Forearm_": Vector3(0.05, 0, 0), "Hand_": Vector3(-0.5, 0, 0),
				"Thigh_L": Vector3(-0.3, 0, 0), "Shin_L": Vector3(-0.7, 0, 0),
				"Thigh_R": Vector3(-0.65, 0, 0), "Shin_R": Vector3(-1.05, 0, 0)},
			{"t": 3.1, "lean": 0.5, "Spine": Vector3(-0.25, 0, -0.08), "Head": Vector3(0.25, -0.1, 0),
				"UpperArm_L": Vector3(1.85, 0, -0.05), "UpperArm_R": Vector3(1.3, 0, 0.4),
				"Forearm_": Vector3(0.05, 0, 0), "Hand_": Vector3(-0.5, 0, 0),
				"Thigh_L": Vector3(-0.65, 0, 0), "Shin_L": Vector3(-1.05, 0, 0),
				"Thigh_R": Vector3(-0.3, 0, 0), "Shin_R": Vector3(-0.6, 0, 0)},
			{"t": 3.8, "lean": 0.55, "Spine": Vector3(-0.3, 0, 0.05), "Head": Vector3(0.35, 0, 0),
				"UpperArm_": Vector3(1.75, 0, 0.2), "Forearm_": Vector3(0.05, 0, 0), "Hand_": Vector3(-0.5, 0, 0),
				"Thigh_": Vector3(-0.5, 0, 0), "Shin_": Vector3(-0.9, 0, 0)},
			{"t": 4.6, "lean": 0.1, "UpperArm_": Vector3(0.6, 0, 0.6), "Thigh_": Vector3(-0.2, 0, 0),
				"Shin_": Vector3(-0.4, 0, 0)},
		],
	},
	# Prologue : la lumière le brûle ; il recule, les bras devant le visage.
	&"brule": {
		"duree": 1.7,
		"cles": [
			{"t": 0.0, "lean": 0.0},
			{"t": 0.15, "lean": 0.35, "Spine": Vector3(-0.3, 0, 0), "Head": Vector3(-0.35, 0, 0),
				"UpperArm_": Vector3(1.35, 0, 0.4), "Forearm_": Vector3(2.0, 0, 0), "Hand_": Vector3(0.4, 0, 0),
				"Thigh_L": Vector3(0.35, 0, 0), "Shin_L": Vector3(-0.7, 0, 0), "Foot_L": Vector3(0.3, 0, 0),
				"Thigh_R": Vector3(-0.15, 0, 0), "Shin_R": Vector3(-0.35, 0, 0)},
			{"t": 0.7, "lean": 0.28, "Spine": Vector3(-0.22, 0, 0.06), "Head": Vector3(-0.2, 0.2, 0),
				"UpperArm_": Vector3(1.25, 0, 0.45), "Forearm_": Vector3(2.1, 0, 0), "Hand_": Vector3(0.35, 0, 0),
				"Thigh_L": Vector3(0.3, 0, 0), "Shin_L": Vector3(-0.6, 0, 0), "Foot_L": Vector3(0.25, 0, 0),
				"Thigh_R": Vector3(-0.1, 0, 0), "Shin_R": Vector3(-0.3, 0, 0)},
			{"t": 1.2, "lean": 0.3, "Spine": Vector3(-0.25, 0, -0.06), "Head": Vector3(-0.3, -0.2, 0),
				"UpperArm_": Vector3(1.3, 0, 0.4), "Forearm_": Vector3(2.0, 0, 0), "Hand_": Vector3(0.4, 0, 0),
				"Thigh_L": Vector3(0.3, 0, 0), "Shin_L": Vector3(-0.6, 0, 0),
				"Thigh_R": Vector3(-0.1, 0, 0), "Shin_R": Vector3(-0.3, 0, 0)},
			{"t": 1.7, "lean": 0.0},
		],
		"secousse": 0.1,
	},
}

var _action: Dictionary = {}
var _action_t: float = 0.0
var _secousse_faite := false
var _ferme := 0.0                 # les yeux : 0 ouverts, 1 fermés par l'effort
var _ferme_un := Vector2.ZERO     # de même pour un seul : le gauche, le droit

## Pose courante en angles par os : {nom: Vector3(tangage X, lacet Y, roulis Z)}.
var _angles: Dictionary = {}
var _bones: Dictionary = {}       # nom -> index
var _rest: Dictionary = {}        # nom -> Quaternion de repos
var _axes: Dictionary = {}        # nom -> [axe X, axe Y, axe Z] du modèle, en local de l'os
var _eyes: Array[Node3D] = []
var _mats_yeux: Array = []
## La demi-largeur d'un œil, et de combien il dépasse de la capuche (repère de l'os).
const DEMI_OEIL := 0.036 * 1.35
const DEVANT_OEIL := 0.011
const ECART_OEIL := 1.25           # plus écartés que dans le modèle : ils ne se touchent pas


func _ready() -> void:
	_model.scale = Vector3.ONE * model_scale
	# Encre avec liseré (les yeux gardent leur matériau lumineux).
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/spirit_ink.gdshader")
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.name).contains("Eye"):
			_eyes.append(mesh as Node3D)
		else:
			(mesh as MeshInstance3D).material_override = ink
	# Ses yeux changent de forme avec l'humeur : le gauche d'abord.
	_eyes.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
	for i in _eyes.size():
		_eyes[i].position.x *= ECART_OEIL
		_mats_yeux.append(Humeur.oeil(_eyes[i] as MeshInstance3D, DEMI_OEIL, DEVANT_OEIL, -1.0 if i == 0 else 1.0))
	if _skel == null:
		push_warning("SpiritAnimator : pas de Skeleton3D dans le modèle.")
		set_process(false)
		return
	for i in _skel.get_bone_count():
		var nom := _skel.get_bone_name(i)
		_bones[nom] = i
		_rest[nom] = _skel.get_bone_rest(i).basis.get_rotation_quaternion()
		var inv := _skel.get_bone_global_rest(i).basis.orthonormalized().inverse()
		_axes[nom] = [(inv * Vector3.RIGHT).normalized(), (inv * Vector3.UP).normalized(),
				(inv * Vector3.BACK).normalized()]
		_angles[nom] = Vector3.ZERO
	_last_yaw = global_rotation.y


## Lance une action (voir ACTIONS) ; renvoie sa durée (0 si inconnue).
func jouer_action(nom: StringName) -> float:
	return jouer_poses(ACTIONS[nom]) if ACTIONS.has(nom) else 0.0


## De même, avec des poses écrites ailleurs (une cinématique). Leurs clés peuvent
## aussi porter : « tremble » et « patine » (les jambes glissent sur place), « ferme »
## (les yeux ; « ferme_L », « ferme_R » : un seul), de 0 à 1 ; « bas » (m) : tout le corps descend, les genoux pliés.
func jouer_poses(poses: Dictionary) -> float:
	if _skel == null:
		return 0.0
	_action = poses
	_action_t = 0.0
	_secousse_faite = false
	return float(_action["duree"])


## Vrai pendant une action.
func en_action() -> bool:
	return not _action.is_empty()


## Interrompt l'action en cours (l'animation de base reprend en douceur).
func arreter_action() -> void:
	_action = {}


func _process(delta: float) -> void:
	if not visible or _body == null:
		_poids = 0.0
		_tour = 0.0
		return
	_time += delta
	var humeur := _body.get(&"humeur") as Humeur
	if humeur:
		humeur.regler(_mats_yeux)
	if not _action.is_empty():
		_poids = 0.0
		_jouer(delta)
		return
	_ferme = 0.0
	_ferme_un = Vector2.ZERO
	var v := _body.velocity
	var speed := Vector2(v.x, v.z).length()
	# Un corps mené par script (cinématique) peut se dire au sol par une méta.
	var on_floor := _body.is_on_floor() or bool(_body.get_meta(&"au_sol", false))
	var k := 1.0 - exp(-10.0 * delta)

	# Marche / sprint : la phase avance avec la distance parcourue.
	# Taille du personnage : vitesses en √echelle, foulées en echelle.
	var e: float = _body.get(&"echelle") if _body.get(&"echelle") != null else 1.0
	var gait := clampf(speed / (5.5 * sqrt(e)), 0.0, 1.0)   # 0 = arrêt, 1 = sprint
	var tient: bool = _body.get(&"held") != null
	var devant := v.dot(-global_basis.z.normalized())
	var lateral := v.dot(global_basis.x.normalized())
	var recule := tient and devant < -0.3 * speed and speed > 0.05
	_tient = move_toward(_tient, 1.0 if tient else 0.0, delta * 5.0)
	if tient and speed > 0.05:
		_tire = move_toward(_tire, 1.0 if recule else 0.0, delta * 5.0)
	var cote_voulu := lateral / speed if tient and speed > 0.05 else 0.0
	_cote = move_toward(_cote, cote_voulu, delta * 5.0)
	var effort := _tient * _tient * (3.0 - 2.0 * _tient)
	if on_floor:
		var avant := _phase
		# À reculons, les jambes repassent la foulée à l'envers.
		var sens := -1.0 if recule else 1.0
		_phase = fposmod(_phase + sens * speed / e * stride_frequency * TAU * delta / 2.0, TAU)
		# Un pied se pose à chaque demi-tour de phase (0 et PI).
		if speed > 0.05 and floori(avant / PI) != floori(_phase / PI):
			pas_pose.emit(gait)
	_bouge = move_toward(_bouge, 1.0 if speed > 0.05 else 0.0, delta * 4.0)
	var moving := _bouge
	# Même lent, le pas est franc : amplitude minimale à la marche.
	var ampleur := lerpf(0.42, 0.95, gait) * moving
	var swing := sin(_phase) * ampleur
	_air = lerpf(_air, 0.0 if on_floor else 1.0, k)
	# Réception : à l'atterrissage, il s'écrase un instant (genoux, buste).
	if on_floor and not _au_sol_avant:
		_reception = clampf(_reception + 0.5 + 0.5 * clampf(-_vitesse_y_avant / (3.0 * sqrt(e)), 0.0, 1.0), 0.0, 1.0)
	_au_sol_avant = on_floor
	_vitesse_y_avant = v.y
	_reception = move_toward(_reception, 0.0, delta * 3.5)
	var rec := _reception * _reception * (3.0 - 2.0 * _reception)

	# Penché en avant en courant (vers -Z, l'avant du modèle).
	var penche_corps := -0.35 * gait - 0.08 * moving
	penche_corps = lerpf(penche_corps, lerpf(-0.14 - 0.3 * moving * (1.0 - 0.6 * absf(_cote)), -0.05 + 0.3 * moving, _tire), effort)
	_lean = lerpf(_lean, penche_corps, k)
	_ressentir(humeur, delta, on_floor)
	_model.rotation.x = _lean + _penche_humeur
	_model.rotation.y = _tour
	# Respiration, rebond à chaque pas, transfert de poids au repos.
	var calme := 1.0 - gait
	var souffle := sin(_time * 2.2)
	var appui := sin(_time * 0.7) * (1.0 - moving)          # balance d'un pied sur l'autre
	var bob := souffle * 0.015 * calme * (1.0 - moving) + absf(sin(_phase)) * lerpf(0.025, 0.05, gait) * moving
	_model.position.y = (bob - rec * 0.07) * (1.0 - _air) + _bas_humeur
	# Roulis : le corps se penche dans les virages, et d'un pied sur l'autre.
	var yaw_now := global_rotation.y
	var vr := angle_difference(_last_yaw, yaw_now) / maxf(delta, 1e-4)
	_roulis = lerpf(_roulis, clampf(-vr * 0.05 * moving, -0.2, 0.2) + appui * 0.035
			+ sin(_phase) * 0.04 * moving, 1.0 - exp(-6.0 * delta))
	# De côté, il pèse de l'épaule dans le sens où il va.
	_model.rotation.z = _roulis - 0.2 * _cote * moving * effort

	# Saut : montée = jambes repliées, bras levés ; descente = bras écartés.
	var rising := clampf(v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var falling := clampf(-v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var tuck := rising * 0.9

	# Jambes : la cuisse balance, le genou plie quand la jambe revient vers
	# l'avant ; le pied compense ; au repos, une jambe porte plus que l'autre.
	for c in ["L", "R"]:
		var sgn := 1.0 if c == "L" else -1.0
		var repos := maxf(0.0, appui * sgn) * 0.12
		var cuisse := swing * sgn + tuck * (1.0 if c == "L" else 0.6) + rec * 0.55 + repos
		var genou := -ampleur * (0.2 + 0.85 * maxf(0.0, cos(_phase + (0.0 if c == "L" else PI))))
		genou -= tuck * 1.4 + 0.1 * calme * (1.0 - moving) + rec * 1.0 + repos * 1.6
		# De côté, les jambes s'écartent et se rejoignent au lieu de croiser.
		var ouvert := (0.16 + 0.22 * sin(_phase)) * absf(_cote) * moving * effort
		cuisse = lerpf(cuisse, 0.2, absf(_cote) * moving * effort)
		_pose("Thigh_" + c, Vector3(cuisse, 0, -ouvert * sgn), k)
		_pose("Shin_" + c, Vector3(genou, 0, 0), k)
		_pose("Foot_" + c, Vector3(-(cuisse + genou) * 0.5, 0, 0), k)

		# Bras : balancier opposé aux jambes, coude plié, écartés en chute et à
		# la réception ; au repos, ils pendent et oscillent (bras trop longs).
		var bras := -swing * sgn * 0.85 + rising * 1.2 + sin(_time * 1.3 + sgn) * 0.06 * calme * (1.0 - moving)
		bras += rec * 0.35
		var ecart := (falling * 0.9 + rec * 0.5 + 0.1 + 0.03 * souffle * (1.0 - moving)) * (-1.0 if c == "L" else 1.0)
		var coude := 0.2 + 0.35 * moving + 0.45 * gait + rising * 0.5 + maxf(0.0, -swing * sgn) * 0.4
		var main := 0.2 * gait - 0.1 * falling + 0.15 * sin(_time * 0.9 + sgn) * (1.0 - moving)
		# Mains sur l'objet : bras à l'horizontale quel que soit le penché du
		# corps, tendus par l'effort, avec un à-coup à chaque pas.
		bras = lerpf(bras, 1.5 - _lean + 0.05 * swing * sgn, effort)
		ecart = lerpf(ecart, 0.1 * (-1.0 if c == "L" else 1.0), effort)
		coude = lerpf(coude, lerpf(0.45, 0.12, moving) + 0.12 * absf(sin(_phase)) * moving, effort)
		main = lerpf(main, -1.0, effort)
		_pose("UpperArm_" + c, Vector3(bras, 0, ecart), k)
		_pose("Forearm_" + c, Vector3(coude, 0, 0), k)
		_pose("Hand_" + c, Vector3(main, 0, 0), k)

	# Tronc : respiration, torsion contraire aux hanches en marchant, buste qui
	# se ramasse à la réception.
	_pose("Spine", Vector3(souffle * 0.035 * calme + rec * 0.35, -swing * 0.22, sin(_phase) * 0.06 * gait - appui * 0.04), k)
	# Tête : au repos, elle regarde autour d'elle (créature curieuse), penche ;
	# en marche, elle compense la torsion et regarde devant.
	_regard_dans -= delta
	if _regard_dans <= 0.0:
		_regard_dans = randf_range(1.2, 3.5)
		_regard_cible = Vector2(randf_range(-0.6, 0.6), randf_range(-0.15, 0.25)) if randf() < 0.75 else Vector2.ZERO
	if humeur:
		# Ce que le corps, tourné, ne regarde pas encore ; en marche, un coup d'œil.
		_regard_cible = Vector2(clampf(angle_difference(global_rotation.y + _tour, humeur.lacet()), -0.8, 0.8),
				clampf(humeur.tangage() * 0.6, -0.35, 0.35))
	_regard = _regard.lerp(_regard_cible * (1.0 - moving), 1.0 - exp(-(5.0 if humeur else 3.0) * delta))
	var penche := sin(_time * 0.45) * 0.16 * calme * (1.0 - moving)
	_pose("Head", Vector3(-_lean * 0.5 + falling * 0.2 + _regard.y - rec * 0.2,
			_regard.x + swing * 0.15, penche - _roulis * 0.6), k)

	# Capuche : ressort. Traîne derrière en course, se soulève en chute,
	# balance quand l'ombre tourne.
	var yaw := global_rotation.y
	var vitesse_rot := angle_difference(_last_yaw, yaw) / maxf(delta, 1e-4)
	_last_yaw = yaw
	var cible := Vector2(-0.55 * gait - 0.5 * falling + 0.35 * rising + souffle * 0.04 * calme,
			clampf(vitesse_rot * 0.12, -0.6, 0.6))
	_hood_speed += (cible - _hood) * hood_stiffness * delta
	_hood_speed *= exp(-hood_damping * delta)
	_hood += _hood_speed * delta
	_tenir_la_capuche(delta, k)

	_update_blink(delta)


## Sa capuche : le ressort, sauf quand sa main la tient (Manies) ; lâchée, elle rebondit.
func _tenir_la_capuche(delta: float, k: float) -> void:
	var tenue := _pose_humeur.has("Hood_1")
	if tenue:
		_capuche = [_pose_humeur["Hood_1"], _pose_humeur["Hood_2"]]
		_capuche_tenue = _poids
		_hood = Vector2.ZERO
		_hood_speed = Vector2(-9.0, 5.0)
	else:
		_capuche_tenue = move_toward(_capuche_tenue, 0.0, delta * 9.0)
	# Tenue, elle suit au rythme du bras : la main reste sur la pointe.
	var kc := k if tenue else 1.0
	_pose("Hood_1", Vector3(_hood.x * 0.6, 0, _hood.y * 0.6).lerp(_capuche[0], _capuche_tenue), kc)
	_pose("Hood_2", Vector3(_hood.x, 0, _hood.y).lerp(_capuche[1], _capuche_tenue), kc)


## L'humeur prend le corps à l'arrêt : elle se tourne, se penche, sautille ou se tasse.
func _ressentir(h: Humeur, delta: float, on_floor: bool) -> void:
	var libre := h != null and on_floor and _tient < 0.01
	var calme := h == null or h.nom == &"calme"
	_pose_humeur = h.corps() if h else {}
	_seul = float(_pose_humeur.get("seul", 0.0)) * _poids
	_poids = move_toward(_poids, 0.0 if calme or not libre else 1.0 - _bouge, delta * 7.0)
	# Avec une humeur, elle se tourne vraiment ; calme, elle jette un œil par-dessus
	# l'épaule.
	var tour := 0.0
	if libre and _bouge < 0.01:
		var limite := 1.1 if calme else PI
		tour = clampf(angle_difference(global_rotation.y, h.cap()), -limite, limite)
	_tour = lerp_angle(_tour, tour, 1.0 - exp(-(4.5 if _bouge < 0.01 else 16.0) * delta))
	var k := 1.0 - exp(-10.0 * delta)
	_penche_humeur = lerpf(_penche_humeur, float(_pose_humeur.get("lean", 0.0)) * _poids, k)
	var bas := float(_pose_humeur.get("bas", 0.0))
	if h:
		var bond := h.bond()
		bas += 0.17 * bond
		if bond < _bond_avant - 0.02 and bond < 0.25 and _poids > 0.5:
			_hood_speed.x += 14.0 * delta * 6.0      # la capuche retombe après elle
		_bond_avant = bond
	_bas_humeur = lerpf(_bas_humeur, bas * _poids, 1.0 - exp(-24.0 * delta))
	if h and _poids > 0.0:
		_model.position.x = 0.012 * h.tremblement() * _poids
	else:
		_model.position.x = 0.0


## Pose de l'action à l'instant courant : interpolation douce entre les clés.
func _jouer(delta: float) -> void:
	_action_t += delta
	var cles: Array = _action["cles"]
	var duree: float = _action["duree"]
	if _action_t >= duree:
		_action = {}
		return
	var i := 0
	while i < cles.size() - 2 and _action_t > float(cles[i + 1]["t"]):
		i += 1
	var a: Dictionary = cles[i]
	var b: Dictionary = cles[i + 1]
	var f := clampf((_action_t - float(a["t"])) / maxf(float(b["t"]) - float(a["t"]), 1e-4), 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	var k := 1.0 - exp(-28.0 * delta)
	var entre := func(cle: String) -> float: return lerpf(float(a.get(cle, 0.0)), float(b.get(cle, 0.0)), f)
	var tremble: float = entre.call("tremble")
	var patine: float = entre.call("patine")
	_ferme = entre.call("ferme")
	_ferme_un = Vector2(entre.call("ferme_L"), entre.call("ferme_R"))
	_model.rotation.x = lerpf(_model.rotation.x, entre.call("lean") + 0.05 * tremble * sin(_action_t * 63.0), k)
	_model.position.y = lerpf(_model.position.y, entre.call("bas"), k)
	_model.position.x = 0.0
	_tour = lerp_angle(_tour, 0.0, k)
	_model.rotation.y = _tour
	_bas_humeur = 0.0
	_penche_humeur = 0.0
	for nom: String in _bones:
		var cible := _valeur(a, nom).lerp(_valeur(b, nom), f)
		if tremble > 0.0 and (nom == "Spine" or nom == "Head"):
			cible.z += 0.12 * tremble * sin(_action_t * 57.0 + (1.0 if nom == "Head" else 0.0))
		if patine > 0.0 and (nom.begins_with("Thigh") or nom.begins_with("Shin")):
			var phase := _action_t * 25.0 + (PI if nom.ends_with("_R") else 0.0)
			cible.x += patine * (0.6 * sin(phase) if nom.begins_with("Thigh") else -0.7 * maxf(cos(phase), 0.0))
		_pose(nom, cible, k)
	_lean = _model.rotation.x
	if not _secousse_faite and _action_t >= float(_action.get("secousse", INF)):
		_secousse_faite = true
		_hood_speed.x -= 9.0
	# La capuche garde son ressort pendant l'action.
	_hood_speed += (Vector2.ZERO - _hood) * hood_stiffness * delta
	_hood_speed *= exp(-hood_damping * delta)
	_hood += _hood_speed * delta
	_pose("Hood_1", Vector3(_hood.x * 0.6, 0, _hood.y * 0.6), 1.0)
	_pose("Hood_2", Vector3(_hood.x, 0, _hood.y), 1.0)
	_update_blink(delta)


## Angle d'un os dans une clé (« _ » = les deux côtés, écart Z en miroir).
func _valeur(cle: Dictionary, nom: String) -> Vector3:
	if nom.begins_with("Hood"):
		return _angles[nom]
	if cle.has(nom):
		return cle[nom]
	if nom.ends_with("_L") or nom.ends_with("_R"):
		var sym := nom.substr(0, nom.length() - 1)
		if cle.has(sym):
			var v: Vector3 = cle[sym]
			return Vector3(v.x, v.y, -v.z if nom.ends_with("_L") else v.z)
	return Vector3.ZERO


## Lisse vers les angles cibles puis applique la rotation de l'os
## (axes du modèle exprimés dans le repère de repos de l'os).
func _pose(nom: String, cible: Vector3, k: float) -> void:
	if not _bones.has(nom):
		return
	# L'humeur par-dessus ; la tête garde aussi son regard, en marche il en reste un peu.
	if not _pose_humeur.is_empty() and _action.is_empty() and not nom.begins_with("Hood"):
		var part := _poids
		if nom == "Head":
			part = maxf(part, 0.35 * (1.0 - _air) * (1.0 - _tient))
		cible = cible * (1.0 - _seul if nom == "Head" else 1.0 - maxf(0.65 * _poids, _seul)) + _valeur(_pose_humeur, nom) * part
	var a: Vector3 = (_angles[nom] as Vector3).lerp(cible, k)
	_angles[nom] = a
	var axes: Array = _axes[nom]
	var q := Quaternion(axes[1], a.y) * Quaternion(axes[0], a.x) * Quaternion(axes[2], a.z)
	_skel.set_bone_pose_rotation(_bones[nom], (_rest[nom] as Quaternion) * q)


## Clignement à intervalle irrégulier (yeux : axe Y = hauteur de la fente).
func _update_blink(delta: float) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.14
		_blink_in = randf_range(2.0, 5.5)
	_blink = maxf(_blink - delta, 0.0)
	var ouvert := minf(1.0 - sin(clampf(_blink / 0.14, 0.0, 1.0) * PI) * 0.92, 1.0 - 0.9 * _ferme)
	var humeur := _body.get(&"humeur") as Humeur
	if humeur:
		ouvert = minf(humeur.ouvert, 1.0 - 0.9 * _ferme)
	for i in _eyes.size():
		_eyes[i].scale.y = minf(ouvert, 1.0 - 0.9 * _ferme_un[mini(i, 1)])
