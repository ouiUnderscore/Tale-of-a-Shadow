extends Node3D
## Animation procédurale de l'ombre debout : une petite créature encapuchonnée.
##
## Le modèle (shadow_creature.glb, blender/build_shadow_creature.py) est une seule
## surface skinnée : on fait tourner les os du Skeleton3D selon la vitesse et la phase
## de saut. Repos (respiration, tête qui penche, clignement, une oreille qui tressaille),
## marche et course (Demarche : les pattes se posent sans patiner ; bras en arrière en
## courant), dérapage à l'arrêt, saut (elle s'étire, bat des bras, s'écrase en bas). Les
## deux pointes de sa capuche sont ses oreilles : elles suivent avec un ressort et
## disent son humeur. Son écharpe flotte derrière elle (EcharpeOmbre).
##
## Au sol, le corps se pose tout seul sur ce qu'il a de plus bas (`_plus_bas`) : une
## pose peut plier les jambes ou l'asseoir sans régler sa hauteur.
##
## Objet saisi (`held` de l'ombre) : mains à plat dessus, corps penché dans
## l'effort, en avant quand on pousse, en arrière quand on tire. Le moment où elle le
## saisit et celui où elle le lâche ont leur geste (Prise, 29/12).
##
## Actions (`jouer_action`) : poses clés jouées par-dessus l'animation de base,
## ex. « pousser » (élan, poussée bras tendus, regard qui suit la chute).
##
## Humeur (Humeur, 25/12) : à l'arrêt, elle se tient selon ce qu'elle ressent, et se
## tourne vers ce qu'elle regarde ; en marche, il n'en reste que les yeux et un peu de
## la tête. Une manie (Manies) peut aussi lui tirer une oreille.
##
## Dans sa flaque (Plongee, 26/12) : c'est ce corps-ci qui sort la tête de l'encre, puis
## qui se hisse avec les mains. Il est posé sous la surface, qui cache le reste.
##
## Conventions (repère du modèle, avant = -Z) : un angle positif autour de X
## envoie un membre vers l'avant ; autour de Z, vers +X.

## Un pied se pose (marche ou course ; `allure` 0 = lent, 1 = sprint).
signal pas_pose(allure: float)

## Échelle du modèle (1,1 m dans Blender → ~1,5 m de haut).
@export var model_scale: float = 1.4
## Raideur et amortissement du ressort des oreilles.
@export var hood_stiffness: float = 110.0
@export var hood_damping: float = 7.5

var _lean: float = 0.0
var _elan_lean: float = 0.0
var _air: float = 0.0
var _time: float = 0.0
## Les oreilles (gauche, droite) : x vers l'arrière, y vers sa droite ; leur élan.
var _oreilles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _elan_oreilles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _tic := 3.0                   # la prochaine oreille qui tressaille (s)
var _allure := 0.0                # son allure d'il y a un instant : elle dérape à l'arrêt
var _derape := 0.0
var _haut_action := 0.0
var _ressort := 0.0               # étirée (> 0) ou écrasée (< 0), comme un ressort
var _elan_ressort := 0.0
var _demarche := Demarche.new()
var _las := 0.0                   # 1 : presque plus d'encre, elle se traîne
var _echarpe := EcharpeOmbre.new()
var _last_yaw: float = 0.0
var _blink_in: float = 2.0
var _blink: float = 0.0
var _bouge: float = 0.0           # 0 = arrêt, 1 = en marche (lissé, pas d'à-coup)
var _tient: float = 0.0           # 0 = mains libres, 1 = sur un objet saisi
var _cote: float = 0.0            # objet mené de côté : -1 à gauche, 1 à droite
var _prise := Prise.new()         # le geste pour saisir et pour lâcher
var _tire: float = 0.0            # 0 = pousse, 1 = tire à reculons
var _reception: float = 0.0       # écrasement à l'atterrissage, retombe vite
var _au_sol_avant := true
var _regard := Vector2.ZERO       # où regarde la tête au repos (lacet, tangage)
var _regard_cible := Vector2.ZERO
var _regard_dans: float = 1.5
var _roulis: float = 0.0
var _pose_humeur: Dictionary = {}
var _oreilles_pose: Dictionary = {}
var _dresse := 0.0
var _poids: float = 0.0           # ce que l'humeur prend du corps (0 à 1)
var _penche_humeur: float = 0.0
var _bas_humeur: float = 0.0
var _tour: float = 0.0            # le corps tourné vers ce qu'elle regarde, à l'arrêt
var _bond_avant: float = 0.0
var _seul: float = 0.0            # ce que la pose retire de l'animation de repos
var _capuche_tenue: float = 0.0   # 1 : une main tient l'oreille droite, le ressort attend
var _vitesse_y_avant: float = 0.0
var _plongee: Plongee             # rien hors du jeu (prologue)
var _geste := {}                  # comment elle sort de la flaque ou y rentre
var _geste_part := 0.0
var _penche_geste := 0.0
var _appui := 0.0                 # ses mains au bord de la flaque
## Ses bras partis vers quelque chose (« L », « R » : un BrasEncre, qui dit où).
var bras_tendus := {}
var _trempes: Array = []          # [maillage, matière] : ce que l'encre cache
var _trempee := false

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
	# Bien trop haut : elle se hisse sur la pointe des pieds, les bras en l'air, deux
	# fois, la deuxième en sautillant ; puis ses épaules tombent.
	&"hisser": {
		"duree": 1.5,
		"cles": [
			{"t": 0.0, "lean": 0.0},
			{"t": 0.16, "lean": -0.05, "Head": Vector3(0.4, 0, 0), "UpperArm_": Vector3(-0.3, 0, 0.2), "Forearm_": Vector3(0.4, 0, 0),
				"Thigh_": Vector3(0.5, 0, 0.05), "Shin_": Vector3(-0.8, 0, 0), "Foot_": Vector3(0.25, 0, 0)},
			{"t": 0.36, "lean": 0.02, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(0.5, 0, 0), "UpperArm_": Vector3(2.95, 0, 0.12),
				"Forearm_": Vector3(0.05, 0, 0), "Hand_": Vector3(0.2, 0, 0), "Foot_": Vector3(0.6, 0, 0), "bas": 0.012, "tremble": 0.3},
			{"t": 0.56, "lean": 0.02, "Spine": Vector3(-0.1, 0, 0.12), "Head": Vector3(0.5, 0, 0.1), "UpperArm_R": Vector3(3.1, 0, 0.05),
				"UpperArm_L": Vector3(2.4, 0, 0.35), "Forearm_": Vector3(0.05, 0, 0), "Foot_": Vector3(0.65, 0, 0), "bas": 0.012, "tremble": 0.6},
			{"t": 0.72, "lean": -0.05, "Head": Vector3(0.4, 0, 0), "UpperArm_": Vector3(0.9, 0, 0.3), "Forearm_": Vector3(0.6, 0, 0),
				"Thigh_": Vector3(0.65, 0, 0.05), "Shin_": Vector3(-1.0, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
			{"t": 0.9, "lean": 0.04, "Spine": Vector3(-0.12, 0, 0), "Head": Vector3(0.55, 0, 0), "UpperArm_": Vector3(3.05, 0, 0.08),
				"Forearm_": Vector3(0.0, 0, 0), "Hand_": Vector3(0.3, 0, 0), "Foot_": Vector3(0.75, 0, 0), "bas": 0.075, "ferme": 0.6},
			{"t": 1.08, "lean": -0.04, "Head": Vector3(0.3, 0, 0), "UpperArm_": Vector3(1.6, 0, 0.3), "Forearm_": Vector3(0.3, 0, 0),
				"Thigh_": Vector3(0.4, 0, 0), "Shin_": Vector3(-0.65, 0, 0), "Foot_": Vector3(0.2, 0, 0)},
			{"t": 1.26, "lean": -0.1, "Spine": Vector3(0.3, 0, 0), "Head": Vector3(-0.3, 0, 0), "UpperArm_": Vector3(0.35, 0, 0.05),
				"Forearm_": Vector3(0.1, 0, 0), "ferme": 0.7},
			{"t": 1.5, "lean": 0.0},
		],
		"secousse": 0.9,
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
var _appuis: Array = []           # [os, point dans l'os, rayon]
## La demi-largeur d'un œil, et de combien il dépasse de la capuche (repère de l'os).
## Sous un tiers d'encre, sa pose change ; à un dixième, elle n'en peut plus.
## À l'abri, l'encre revient en une seconde : elle, elle met un peu plus à se redresser.
const ENCRE_LASSE := 0.34
const ENCRE_A_BOUT := 0.1
const LASSE_VIENT := 3.0
const LASSE_PART := 0.55
## Ce que la fatigue ajoute à ses oreilles : elles pendent.
const LASSE := {"Ear_1_": Vector3(0.35, 0, -0.95), "Ear_2_": Vector3(0, 0, -0.6)}

const DEMI_OEIL := 0.05
const DEVANT_OEIL := 0.004
## Du poignet au bout de sa moufle (m, dans le modèle).
const BOUT_DE_MAIN := 0.085
## Sa pointe droite retombe un peu : elle se redresse quand quelque chose l'intéresse.
const PLIEE := Vector3(0.1, 0, -0.75)
## Ce qui peut toucher le sol : [os, point du modèle au repos, rayon].
const APPUIS := [["Foot_", Vector3(0.092, 0.032, -0.035), 0.032], ["Foot_", Vector3(0.1, 0.026, -0.1), 0.017],
		["Shin_", Vector3(0.082, 0.135, 0.05), 0.03], ["Thigh_", Vector3(0.085, 0.245, -0.078), 0.05]]
const FESSES := [["Hips", Vector3(0, 0.4, 0.03), 0.095]]


## Où sont ses deux yeux, dans le monde.
func ou_sont_ses_yeux() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for o in _eyes:
		r.append(o.global_position)
	return r


func _ready() -> void:
	_model.scale = Vector3.ONE * model_scale
	# Animé à chaque image, il suit son parent (lissé) sans l'être une deuxième fois : il
	# s'affichait en retard, et l'encre le coupait au-dessus de la flaque.
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Encre avec liseré (les yeux gardent leur matériau lumineux).
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/spirit_ink.gdshader")
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.name).contains("Eye"):
			_eyes.append(mesh as Node3D)
		elif String(mesh.name).contains("Face"):
			# Sous la capuche : du noir, rien d'autre.
			var noir := ShaderMaterial.new()
			noir.shader = preload("res://shaders/noir.gdshader")
			(mesh as MeshInstance3D).material_override = noir
		elif String(mesh.name).contains("Scarf"):
			(mesh as MeshInstance3D).material_override = EcharpeOmbre.matiere()
		else:
			(mesh as MeshInstance3D).material_override = ink
	# Ses yeux changent de forme avec l'humeur : le gauche d'abord.
	_eyes.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
	for i in _eyes.size():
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
	_demarche.mesurer(_skel, model_scale)
	for a: Array in APPUIS + FESSES:
		for c: String in (["L", "R"] if String(a[0]).ends_with("_") else [""]):
			var p: Vector3 = a[1]
			var os: int = _bones[a[0] + c]
			_appuis.append([os, _skel.get_bone_global_rest(os).affine_inverse() * Vector3(p.x * (-1.0 if c == "L" else 1.0), p.y, p.z), a[2]])
	_echarpe.os = _skel
	_echarpe.taille = model_scale
	_echarpe.echelle = _taille()
	add_child(_echarpe)
	_plongee = _body.get(&"plongee") as Plongee
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		_trempes.append([mesh, mesh.material_override])


## Sa taille dans la pièce (1 : environ 1,6 m).
func _taille() -> float:
	return _body.get(&"echelle") if _body and _body.get(&"echelle") != null else 1.0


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
		_appui = 0.0
		if _body:
			_prise.taire(_body.get(&"held") != null)
		return
	_time += delta
	_plonger(delta)
	var humeur := _body.get(&"humeur") as Humeur
	if humeur:
		humeur.regler(_mats_yeux, TeteFlaque.PLUS_OUVERTS)
	if not _action.is_empty():
		_poids = 0.0
		_prise.taire(_body.get(&"held") != null)
		_jouer(delta)
		return
	_ferme = _plongee.paupieres() if _plongee else 0.0
	_ferme_un = Vector2.ZERO
	var v := _body.velocity
	var speed := Vector2(v.x, v.z).length()
	# Un corps mené par script (cinématique) peut se dire au sol par une méta.
	var on_floor := _body.is_on_floor() or bool(_body.get_meta(&"au_sol", false))
	var k := 1.0 - exp(-10.0 * delta)

	# Marche / sprint : la phase avance avec la distance parcourue.
	# Taille du personnage : vitesses en √echelle, foulées en echelle.
	var e := _taille()
	_echarpe.echelle = e
	var gait := clampf(speed / (5.5 * sqrt(e)), 0.0, 1.0)   # 0 = arrêt, 1 = sprint
	var tient: bool = _body.get(&"held") != null
	var devant := v.dot(-global_basis.z.normalized())
	var lateral := v.dot(global_basis.x.normalized())
	var recule := tient and devant < -0.3 * speed and speed > 0.05
	_tient = move_toward(_tient, 1.0 if tient else 0.0, delta * 5.0)
	if _prise.suivre(delta, tient):
		# Ses mains claquent sur l'objet, ou s'en décollent.
		_elan_ressort += -2.4 if tient else 1.6
		_pousser_les_oreilles(Vector2(-8.0 if tient else 5.0, 0))
	if tient and speed > 0.05:
		_tire = move_toward(_tire, 1.0 if recule else 0.0, delta * 5.0)
	var cote_voulu := lateral / speed if tient and speed > 0.05 else 0.0
	_cote = move_toward(_cote, cote_voulu, delta * 5.0)
	var effort := _tient * _tient * (3.0 - 2.0 * _tient)
	# À reculons, les jambes repassent la foulée à l'envers.
	if on_floor and _demarche.avancer(delta, speed / e, gait, recule):
		pas_pose.emit(gait)
	_se_lasser(delta)
	_bouge = move_toward(_bouge, 1.0 if speed > 0.05 else 0.0, delta * 4.0)
	var moving := _bouge
	var course := _demarche.course * moving
	var lasse := _las * (1.0 - _air) * (1.0 - _poids)
	var swing := _demarche.balancier() * moving * (1.0 - 0.45 * lasse)
	_air = lerpf(_air, 0.0 if on_floor else 1.0, k)
	# Réception : à l'atterrissage, elle s'écrase un instant, les oreilles retombent.
	if on_floor and not _au_sol_avant:
		var choc := 0.5 + 0.5 * clampf(-_vitesse_y_avant / (3.0 * sqrt(e)), 0.0, 1.0)
		_reception = clampf(_reception + choc, 0.0, 1.0)
		_elan_ressort -= 3.4 * choc
		_pousser_les_oreilles(Vector2(-9.0 * choc, 0))
	elif not on_floor and _au_sol_avant and v.y > 0.5 * sqrt(e):
		_elan_ressort += 3.0
	_au_sol_avant = on_floor
	_vitesse_y_avant = v.y
	_reception = move_toward(_reception, 0.0, delta * 3.5)
	var rec := _reception * _reception * (3.0 - 2.0 * _reception)
	_rebondir(delta)
	# Lancée puis arrêtée net, elle dérape, les bras en avant.
	_allure = lerpf(_allure, gait, 1.0 - exp(-(5.0 if gait < _allure else 12.0) * delta))
	_derape = lerpf(_derape, smoothstep(0.18, 0.6, _allure - gait) * (1.0 - _air) * (1.0 - _tient), 1.0 - exp(-16.0 * delta))

	# Penchée en avant en courant (vers -Z, l'avant du modèle) : elle part et s'arrête
	# un peu trop, comme sur un ressort.
	var penche_corps := -0.13 * moving - 0.36 * course + 0.34 * _derape - 0.1 * lasse
	penche_corps = lerpf(penche_corps, lerpf(-0.14 - 0.3 * moving * (1.0 - 0.6 * absf(_cote)), -0.05 + 0.3 * moving, _tire), effort)
	_elan_lean += ((penche_corps - _lean) * 130.0 - _elan_lean * lerpf(13.0, 22.0, effort)) * minf(delta, 0.03)
	_lean += _elan_lean * minf(delta, 0.03)
	_ressentir(humeur, delta, on_floor)
	_model.rotation.x = lerpf(lerpf(_lean + _penche_humeur, _prise.lean, _prise.part), _penche_geste, _geste_part)
	_model.rotation.y = _tour
	# Respiration, transfert de poids au repos.
	var calme := 1.0 - gait
	var souffle := sin(_time * 2.2)
	var appui := sin(_time * 0.7) * (1.0 - moving)          # balance d'un pied sur l'autre
	# Roulis : le corps se penche dans les virages, et se dandine d'une patte sur l'autre.
	var yaw_now := global_rotation.y
	var vr := angle_difference(_last_yaw, yaw_now) / maxf(delta, 1e-4)
	_roulis = lerpf(_roulis, clampf(-vr * 0.05 * moving, -0.28, 0.28) + appui * 0.035, 1.0 - exp(-6.0 * delta))
	# De côté, il pèse de l'épaule dans le sens où il va.
	_model.rotation.z = _roulis - 0.2 * _cote * moving * effort \
			+ 0.075 * sin(TAU * _demarche.phase) * moving * (1.0 - 0.5 * course) * (1.0 - effort)

	# Saut : montée = un genou levé, l'autre patte traîne ; descente = elle cherche le
	# sol des pattes et bat des bras.
	var rising := clampf(v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var falling := clampf(-v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var plane := maxf(_air - rising - falling, 0.0)
	var bat := sin(_time * 24.0) * falling

	# Jambes : au repos, une porte plus que l'autre ; en marche, Demarche.
	var pas := moving * (1.0 - _air)
	var vers := Vector2(devant, lateral) / speed if speed > 0.05 else Vector2(1, 0)
	if recule:
		vers = -vers
	elif not tient:
		vers = Vector2(1, 0)
	var haut := _demarche.hauteur()
	for c in ["L", "R"]:
		var gauche: bool = c == "L"
		var sgn := 1.0 if gauche else -1.0
		var repos := maxf(0.0, appui * sgn) * 0.12 + 0.02 * souffle * (1.0 - moving)
		var cuisse := repos + rec * 0.6 + rising * (0.95 if gauche else -0.25) + plane * 0.6 + falling * (0.45 if gauche else 0.2)
		var genou := -repos * 1.8 - rec * 0.95 - rising * (1.0 if gauche else 0.55) - plane * 0.75 - falling * 0.25
		var pied := repos * 0.8 + rec * 0.35 - 0.35 * (rising + falling)
		cuisse += _derape * (0.62 if gauche else 0.3)
		genou += _derape * (0.1 if gauche else -0.25)
		pied += _derape * 0.35
		var os := ["Thigh_" + c, "Shin_" + c, "Foot_" + c]
		var but: Array[Vector3] = [Vector3(cuisse, 0, 0.05 * sgn * -1.0 * plane), Vector3(genou, 0, 0), Vector3(pied, 0, 0)]
		var allant := _demarche.jambe(gauche, _model.rotation.x, haut, vers)
		for i in 3:
			_pose(os[i], but[i].lerp(allant[i], pas), lerpf(k, 1.0, pas))

		# Bras : petit balancier, écartés pour l'équilibre ; en courant, ils traînent
		# derrière elle ; au repos, ils pendent et oscillent.
		var bras := -swing * sgn * 0.6 * (1.0 - course) - course * (1.05 + 0.13 * sin(TAU * 2.0 * _demarche.phase + sgn)) \
				+ sin(_time * 1.3 + sgn) * 0.06 * calme * (1.0 - moving)
		bras += rec * 0.35 + rising * 2.3 + plane * 1.2 + falling * 0.4 + _derape * 1.1
		var ecart := 0.1 + 0.03 * souffle * (1.0 - moving) + 0.24 * moving + 0.12 * course + rec * 0.6 \
				+ rising * 0.45 + plane * 0.9 + falling * 1.25 + bat * 0.35 + _derape * 0.7
		var coude := 0.2 + 0.5 * moving * (1.0 - course) + rising * 0.2 + falling * 0.2 + maxf(0.0, -swing * sgn) * 0.35 * (1.0 - course)
		var main := -0.35 * course - 0.1 * falling + 0.15 * sin(_time * 0.9 + sgn) * (1.0 - moving) - 0.5 * _derape
		ecart *= -sgn
		# Mains sur l'objet : bras à l'horizontale quel que soit le penché du
		# corps, tendus par l'effort, avec un à-coup à chaque pas.
		bras = lerpf(bras, 1.5 - _lean + 0.05 * swing * sgn, effort)
		ecart = lerpf(ecart, -0.1 * sgn, effort)
		coude = lerpf(coude, lerpf(0.45, 0.12, moving) + 0.12 * absf(sin(TAU * _demarche.phase)) * moving, effort)
		main = lerpf(main, -1.0, effort)
		# Lasse, ils pendent devant elle.
		bras += 0.42 * lasse * (1.0 - effort) * (1.0 - course)
		ecart *= 1.0 - 0.6 * lasse * (1.0 - effort)
		_pose("UpperArm_" + c, Vector3(bras, 0, ecart), lerpf(k, 1.0 - exp(-22.0 * delta), maxf(moving, _air)))
		_pose("Forearm_" + c, Vector3(coude, 0, 0), k)
		_pose("Hand_" + c, Vector3(main, 0, 0), k)

	# Tronc : respiration, torsion contraire aux hanches en marchant, buste qui
	# se ramasse à la réception.
	_pose("Spine", Vector3(souffle * (0.035 + 0.06 * lasse) * calme + rec * 0.3 - 0.1 * course - 0.34 * lasse, swing * 0.24 * (1.0 - 0.4 * course), -appui * 0.04), lerpf(k, 1.0, pas * 0.6))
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
	_pose("Head", Vector3(-_lean * 0.7 - 0.2 * falling + 0.15 * rising + _regard.y - rec * 0.2 - 0.12 * lasse,
			_regard.x - swing * 0.16, penche - _roulis * 0.6 - 0.05 * sin(TAU * _demarche.phase) * moving), k)

	# Le corps se pose sur ce qu'il a de plus bas ; en marche, la foulée décide.
	_model.position.y = 0.0
	_model.position.y = lerpf(lerpf(-_plus_bas() + maxf(_bas_humeur, 0.0), haut, pas), 0.0, _air)
	_enfoncer()

	# Oreilles : couchées par la course, plaquées quand elle monte, dressées quand elle
	# tombe ; elles balancent quand elle tourne. À l'arrêt, l'une ou l'autre tressaille.
	_last_yaw = yaw_now
	_tic -= delta
	if _tic <= 0.0:
		_tic = randf_range(1.6, 5.5)
		if moving < 0.1 and _capuche_tenue < 0.01:
			_elan_oreilles[randi() % 2] += Vector2(randf_range(5.0, 9.0), randf_range(-5.0, 5.0))
	_oreiller(delta, Vector2(0.45 * moving + 0.55 * course + 0.5 * rising - 0.3 * falling + souffle * 0.03 * calme,
			clampf(vr * 0.1, -0.5, 0.5)))
	_poser_les_oreilles(_pose_humeur, _poids, delta)
	_s_appuyer(delta)
	_tendre_les_bras()
	_tremper()

	_update_blink(delta)


## Il n'y a pas de barre de vie : c'est son corps qui dit combien d'encre il lui reste.
func _se_lasser(delta: float) -> void:
	var encre: Variant = _body.get(&"ink")
	var but := 1.0 - smoothstep(ENCRE_A_BOUT, ENCRE_LASSE, float(encre)) if encre != null else 0.0
	_las = move_toward(_las, but, delta * (LASSE_VIENT if but > _las else LASSE_PART))
	_demarche.las = _las


func _pousser_les_oreilles(v: Vector2) -> void:
	for i in 2:
		_elan_oreilles[i] += v * (1.0 if i == 0 else 0.8)


## Un bruit : tout son corps saute sur ses ressorts, les oreilles dressées.
func tressaillir(force: float) -> void:
	_elan_ressort += 3.6 * force
	_pousser_les_oreilles(Vector2(-10.0 * force, 0))


## Les ressorts des deux oreilles, attirés par `but`.
func _oreiller(delta: float, but: Vector2) -> void:
	var d := minf(delta, 0.03)
	for i in 2:
		_elan_oreilles[i] += (but - _oreilles[i]) * hood_stiffness * (1.0 if i == 0 else 0.8) * d
		_elan_oreilles[i] *= exp(-hood_damping * d)
		_oreilles[i] += _elan_oreilles[i] * d


## Pose ses oreilles : le ressort, plus ce que dit la pose (« Ear_1_ », « Ear_2_ » ;
## « dresse », de 0 à 1 : la pointe droite se redresse ; « tient » : sa main la tient).
func _poser_les_oreilles(pose: Dictionary, part: float, delta: float) -> void:
	var tient_la: bool = pose.has("tient")
	if tient_la:
		_capuche_tenue = part
		_oreilles[1] = Vector2.ZERO
		_elan_oreilles[1] = Vector2(9.0, -6.0)       # lâchée, elle rebondit
	else:
		_capuche_tenue = move_toward(_capuche_tenue, 0.0, delta * 9.0)
	var k := 1.0 - exp(-12.0 * delta)
	var vite := clampf(_oreilles[1].x, 0.0, 1.0)
	_dresse = lerpf(_dresse, maxf(float(pose.get("dresse", 0.0)) * part, vite), k)
	for i in 2:
		var c := "L" if i == 0 else "R"
		for n in 2:
			var nom := "Ear_%d_%s" % [n + 1, c]
			var but := (_valeur(pose, nom) * part).lerp(_valeur(_geste, nom), _geste_part)
			but += _valeur(LASSE, nom) * _las * (1.0 - part) * (1.0 - _geste_part)
			if i == 1 and n == 1:
				but += PLIEE * (1.0 - _dresse) * (1.0 - _capuche_tenue)
			_oreilles_pose[nom] = (_oreilles_pose.get(nom, Vector3.ZERO) as Vector3).lerp(but, k)
			var o := _oreilles[i] * (0.6 if n == 0 else 0.8) * (1.0 - (_capuche_tenue if i == 1 else 0.0))
			_tourner(nom, (_oreilles_pose[nom] as Vector3) + Vector3(o.x, 0, o.y))


# --- Dans sa flaque ------------------------------------------------------------------

## Où elle en est, et ce que ça fait à ses oreilles.
func _plonger(_delta: float) -> void:
	_geste_part = 0.0
	if _plongee == null:
		return
	_geste = _plongee.geste()
	_geste_part = _plongee.poids() if _action.is_empty() else 0.0
	_penche_geste = float(_geste.get("lean", 0.0))
	if _plongee.passe(0.05):
		_elan_ressort += 2.6              # elle jaillit, tout en longueur
		_tour = _vers_nous()
	if _plongee.passe(0.2):
		_pousser_les_oreilles(Vector2(-11.0, 0.0))
	if _plongee.passe(0.84):
		# Debout : elle s'ébroue.
		_elan_ressort += 1.8
		_elan_oreilles[0] += Vector2(6.0, -9.0)
		_elan_oreilles[1] += Vector2(-4.0, 9.0)


## De combien se tourner pour nous faire face : on voit ses yeux s'ouvrir.
func _vers_nous() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var d := cam.global_position - global_position
	return clampf(angle_difference(global_rotation.y, atan2(-d.x, -d.z)), -2.6, 2.6)


## La descend sous la surface ; elle se penche et se tourne depuis là, pas depuis ses pattes.
func _enfoncer() -> void:
	_model.position.z = 0.0
	if _plongee == null or _plongee.fond <= 0.0:
		return
	var h := Vector3.UP * _plongee.fond * _plongee.gros
	var bouge := _model.basis.orthonormalized() * h - h
	_model.position -= h + Vector3(bouge.x, 0.0, bouge.z)
	if _plongee.en_flaque():
		_model.position += Basis(Vector3.UP, _tour) * Vector3(0, 0, (_body.get(&"humeur") as Humeur).manies.recul()) * _plongee.gros
		# Un côté dans la lumière : elle se serre de l'autre.
		var bord := _body.get(&"bord") as BordBrule
		if bord:
			_model.position += global_basis.orthonormalized().inverse() * bord.fuite() * 0.13 * _plongee.gros


## Ses mains tiennent le bord pendant qu'elle se hisse, ou qu'elle regarde, accoudée.
func _s_appuyer(delta: float) -> void:
	var avant := _appui
	if _action.is_empty() and _plongee:
		_appui = move_toward(_appui, _plongee.appui(), delta * (7.0 if _plongee.en_flaque() else 12.0))
	if _appui <= 0.0:
		if avant > 0.0:
			lacher_la_main("L")
			lacher_la_main("R")
		return
	var vers_os := _skel.global_transform.affine_inverse() * global_transform * Transform3D(Basis(Vector3.UP, _tour), Vector3.ZERO)
	for c: String in ["L", "R"]:
		var s := -1.0 if c == "L" else 1.0
		var ou := Vector3(Plongee.BORD.x * s, Plongee.BORD.y, Plongee.BORD.z) * _plongee.gros
		mener_la_main(c, vers_os * ou, vers_os.basis * Vector3(0.9 * s, 0.9, 0.35), _appui)
		_viser("Hand_" + c, vers_os.basis * Vector3(-0.15 * s, -0.12, -1.0), _appui)


## Un geste demandé d'ailleurs (BrasEncre) : le bout de sa main va où il dit.
func _tendre_les_bras() -> void:
	for c: String in bras_tendus.keys():
		var b: Variant = bras_tendus[c]
		if not is_instance_valid(b) or b.part <= 0.01:
			lacher_la_main(c)
			if not is_instance_valid(b):
				bras_tendus.erase(c)
			continue
		var vers_os := _skel.global_transform.affine_inverse()
		var part := clampf(b.part, 0.0, 1.0)
		var sens: Vector3 = (vers_os.basis * -b.arrivee).normalized()
		var dehors := vers_os.basis * global_basis * Basis(Vector3.UP, _tour) * Vector3(-0.9 if c == "L" else 0.9, 0.9, 0.35)
		mener_la_main(c, vers_os * (b.cible as Vector3) - sens * BOUT_DE_MAIN, dehors, part)
		_viser("Hand_" + c, sens, part)


## La main va jusqu'à `but`, le coude vers `dehors` (repère du squelette) ; `part` : 0,
## la pose ; 1, elle y est. Trop loin, le bras s'allonge ; `marge` < 1 : il reste plié.
func mener_la_main(c: String, but: Vector3, dehors: Vector3, part: float, marge := 0.98) -> void:
	lacher_la_main(c)
	var coude: int = _bones["Forearm_" + c]
	var main: int = _bones["Hand_" + c]
	var a := _skel.get_bone_global_pose(_bones["UpperArm_" + c]).origin
	var l1 := _skel.get_bone_rest(coude).origin.length()
	var l2 := _skel.get_bone_rest(main).origin.length()
	var d := maxf(a.distance_to(but), 1e-3)
	var fois := maxf(1.0, d / (marge * (l1 + l2)))
	for i in [coude, main]:
		_skel.set_bone_pose_position(i, _skel.get_bone_rest(i).origin * lerpf(1.0, fois, part))
	l1 *= fois
	l2 *= fois
	var axe := (but - a) / d
	var le_long := clampf((l1 * l1 - l2 * l2 + d * d) / (2.0 * d), -l1, l1)
	var vers := (dehors - axe * dehors.dot(axe)).normalized()
	var pli := a + axe * le_long + vers * sqrt(maxf(l1 * l1 - le_long * le_long, 0.0))
	_viser("UpperArm_" + c, pli - a, part)
	_viser("Forearm_" + c, but - _skel.get_bone_global_pose(coude).origin, part)


## Le bras reprend sa longueur.
func lacher_la_main(c: String) -> void:
	for os: String in ["Forearm_", "Hand_"]:
		_skel.set_bone_pose_position(_bones[os + c], _skel.get_bone_rest(_bones[os + c]).origin)


## Tourne l'os vers `vers` (repère du squelette) : au repos, il prolonge celui d'avant.
func _viser(nom: String, vers: Vector3, part: float) -> void:
	var i: int = _bones[nom]
	var pose := _skel.get_bone_global_pose(i)
	var suite := {"UpperArm_": "Forearm_", "Forearm_": "Hand_"}
	var de := nom.substr(0, nom.length() - 1)
	var local: Vector3
	if suite.has(de):
		local = _skel.get_bone_rest(_bones[suite[de] + nom.right(1)]).origin
	else:
		local = _skel.get_bone_rest(i).basis.inverse() * _skel.get_bone_rest(i).origin
	var tourne := Quaternion.IDENTITY.slerp(Quaternion((pose.basis * local).normalized(), vers.normalized()), part)
	# La rotation seule : une échelle, même infime, s'ajouterait d'image en image.
	var avant := _skel.get_bone_global_pose(_skel.get_bone_parent(i)).basis.get_rotation_quaternion()
	_skel.set_bone_pose_rotation(i, (avant.inverse() * tourne * pose.basis.get_rotation_quaternion()).normalized())


## Donne aux shaders la surface de l'encre (surface_encre.gdshaderinc).
func _tremper() -> void:
	var dedans := _plongee != null and _plongee.fond > 0.0
	var e := _taille()
	_echarpe.surface = _body.get_global_transform_interpolated().origin + Vector3.UP * Plongee.SURFACE * e if dedans else Vector3.INF
	if not dedans and not _trempee:
		return
	_trempee = dedans
	var la := _body.global_transform.affine_inverse()
	for t: Array in _trempes:
		var mat := t[1] as ShaderMaterial
		if not dedans:
			mat.set_shader_parameter(&"plan_sol", Vector4(0, 0, 0, 1))
			mat.set_shader_parameter(&"haut_sol", Vector3.ZERO)
			continue
		var x := la * (t[0] as Node3D).global_transform
		var retour := x.affine_inverse()
		var haut := Vector3(x.basis.x.y, x.basis.y.y, x.basis.z.y) / e
		mat.set_shader_parameter(&"plan_sol", Vector4(haut.x, haut.y, haut.z, x.origin.y / e - Plongee.SURFACE))
		mat.set_shader_parameter(&"haut_sol", retour.basis * Vector3(0, e, 0))
		mat.set_shader_parameter(&"centre_sol", retour * Vector3(0, Plongee.SURFACE * e, 0))


## Étirée au départ d'un saut, écrasée à l'arrivée : elle garde son volume.
func _rebondir(delta: float) -> void:
	var d := minf(delta, 0.03)
	_elan_ressort += (-_ressort * 260.0 - _elan_ressort * 15.0) * d
	_ressort = clampf(_ressort + _elan_ressort * d, -0.28, 0.3)
	var h := 1.0 + _ressort
	_model.scale = Vector3(1.0 / sqrt(h), h, 1.0 / sqrt(h)) * model_scale * (_plongee.gros if _plongee else 1.0)


## Le point le plus bas du corps (pattes, genoux, fesses), dans le repère de l'ombre.
func _plus_bas() -> float:
	var bas := INF
	for a: Array in _appuis:
		var p := _model.transform * (_skel.get_bone_global_pose(a[0]) * (a[1] as Vector3))
		bas = minf(bas, p.y - float(a[2]) * model_scale)
	return bas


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
		if _plongee and _plongee.en_flaque():
			tour = angle_difference(global_rotation.y, h.lacet())      # la tête seule : elle tourne en entier
		elif _plongee and _plongee.sens() > 0:
			tour = _vers_nous()
		elif _plongee and _plongee.sens() < 0:
			tour = _tour
	_tour = lerp_angle(_tour, tour, 1.0 - exp(-(4.5 if _bouge < 0.01 else 16.0) * delta))
	var k := 1.0 - exp(-10.0 * delta)
	_penche_humeur = lerpf(_penche_humeur, float(_pose_humeur.get("lean", 0.0)) * _poids, k)
	var bas := float(_pose_humeur.get("bas", 0.0))
	if h:
		var bond := h.bond()
		bas += 0.17 * bond
		if bond < _bond_avant - 0.02 and bond < 0.25 and _poids > 0.5:
			_pousser_les_oreilles(Vector2(80.0 * delta, 0))      # ses oreilles retombent après elle
		_bond_avant = bond
		_pousser_les_oreilles(Vector2(0, 95.0 * delta * h.ebrouement(0.06)))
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
	_rebondir(delta)
	_model.position.x = 0.0
	_tour = lerp_angle(_tour, 0.0, k)
	_model.rotation.y = _tour
	_bas_humeur = 0.0
	_penche_humeur = 0.0
	for nom: String in _bones:
		if nom.begins_with("Ear"):
			continue
		var cible := _valeur(a, nom).lerp(_valeur(b, nom), f)
		if tremble > 0.0 and (nom == "Spine" or nom == "Head"):
			cible.z += 0.12 * tremble * sin(_action_t * 57.0 + (1.0 if nom == "Head" else 0.0))
		if patine > 0.0 and (nom.begins_with("Thigh") or nom.begins_with("Shin")):
			var phase := _action_t * 25.0 + (PI if nom.ends_with("_R") else 0.0)
			cible.x += patine * (0.6 * sin(phase) if nom.begins_with("Thigh") else -0.7 * maxf(cos(phase), 0.0))
		_pose(nom, cible, k)
	_lean = _model.rotation.x
	_elan_lean = 0.0
	# Portée par une cinématique, en l'air, elle ne cherche pas le sol.
	var au_sol := _body.is_on_floor() or bool(_body.get_meta(&"au_sol", false))
	_model.position.y = 0.0
	_haut_action = lerpf(_haut_action, maxf(entre.call("bas"), 0.0), k)
	_model.position.y = _haut_action - (_plus_bas() if au_sol else 0.0)
	_enfoncer()
	if not _secousse_faite and _action_t >= float(_action.get("secousse", INF)):
		_secousse_faite = true
		_pousser_les_oreilles(Vector2(9.0, 0))
	# Ses oreilles gardent leur ressort pendant l'action.
	_oreiller(delta, Vector2.ZERO)
	var pose := {"dresse": entre.call("dresse")}
	for nom in ["Ear_1_L", "Ear_1_R", "Ear_2_L", "Ear_2_R"]:
		pose[nom] = _valeur(a, nom).lerp(_valeur(b, nom), f)
	_poser_les_oreilles(pose, 1.0, delta)
	_appui = 0.0
	_s_appuyer(delta)
	_tremper()
	_update_blink(delta)


## Angle d'un os dans une clé (« _ » = les deux côtés, écart Z en miroir).
func _valeur(cle: Dictionary, nom: String) -> Vector3:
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
	if not _pose_humeur.is_empty() and _action.is_empty():
		var part := _poids
		if nom == "Head":
			part = maxf(part, 0.35 * (1.0 - _air) * (1.0 - _tient))
		cible = cible * (1.0 - _seul if nom == "Head" else 1.0 - maxf(0.65 * _poids, _seul)) + _valeur(_pose_humeur, nom) * part
	if _prise.part > 0.0 and _action.is_empty() and Prise.mene(nom):
		cible = cible.lerp(_prise.angle(nom, _valeur), _prise.part)
		k = lerpf(k, 1.0, 0.5 * _prise.part)
	if _geste_part > 0.0:
		cible = cible.lerp(_valeur(_geste, nom), _geste_part)
		k = lerpf(k, 1.0, 0.55 * _geste_part)
	elif _plongee and _plongee.en_flaque():
		if nom == "Head":
			# On la voit d'en haut : le menton levé, sinon ses yeux restent sous l'encre.
			cible.x = maxf(cible.x, 0.12 - _model.rotation.x)
			if not _pose_humeur.has("Head"):
				cible.z += (_body.get(&"humeur") as Humeur).tete.z
		elif nom.begins_with("Thigh") or nom.begins_with("Shin") or nom.begins_with("Foot") or nom == "Spine":
			cible = Vector3.ZERO      # sous l'encre : pliées, elles l'enfonceraient
	var a: Vector3 = (_angles[nom] as Vector3).lerp(cible, k)
	_angles[nom] = a
	if nom == "Head" and _body.get(&"humeur") is Humeur:
		var h := _body.get(&"humeur") as Humeur
		a.y += h.non() + 0.6 * h.ebrouement()      # d'un coup, sans lissage
		a.z += 0.3 * h.ebrouement(0.03)
	elif nom == "Spine" and _body.get(&"humeur") is Humeur:
		a.y += 0.4 * (_body.get(&"humeur") as Humeur).ebrouement(0.04)
	_tourner(nom, a)


func _tourner(nom: String, a: Vector3) -> void:
	if not _bones.has(nom):
		return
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
