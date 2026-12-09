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
## Conventions (repère du modèle, avant = -Z) : un angle positif autour de X
## envoie un membre vers l'avant ; autour de Z, vers +X.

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

@onready var _body: CharacterBody3D = get_parent() as CharacterBody3D
@onready var _model: Node3D = $Model
@onready var _skel: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false).front() \
		if not _model.find_children("*", "Skeleton3D", true, false).is_empty() else null

## Pose courante en angles par os : {nom: Vector3(tangage X, lacet Y, roulis Z)}.
var _angles: Dictionary = {}
var _bones: Dictionary = {}       # nom -> index
var _rest: Dictionary = {}        # nom -> Quaternion de repos
var _axes: Dictionary = {}        # nom -> [axe X, axe Y, axe Z] du modèle, en local de l'os
var _eyes: Array[Node3D] = []


func _ready() -> void:
	_model.scale = Vector3.ONE * model_scale
	# Encre avec liseré (les yeux gardent leur matériau lumineux).
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/spirit_ink.gdshader")
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.name).contains("Eye"):
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_eyes.append(mesh as Node3D)
		else:
			(mesh as MeshInstance3D).material_override = ink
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


func _process(delta: float) -> void:
	if not visible or _body == null:
		return
	_time += delta
	var v := _body.velocity
	var speed := Vector2(v.x, v.z).length()
	var on_floor := _body.is_on_floor()
	var k := 1.0 - exp(-10.0 * delta)

	# Marche / sprint : la phase avance avec la distance parcourue.
	# Taille du personnage : vitesses en √echelle, foulées en echelle.
	var e: float = _body.get(&"echelle") if _body.get(&"echelle") != null else 1.0
	var gait := clampf(speed / (5.5 * sqrt(e)), 0.0, 1.0)   # 0 = arrêt, 1 = sprint
	if on_floor:
		_phase = fmod(_phase + speed / e * stride_frequency * TAU * delta / 2.0, TAU)
	var moving := 1.0 if speed > 0.05 else 0.0
	var swing := sin(_phase) * lerpf(0.0, 0.9, gait) * moving
	_air = lerpf(_air, 0.0 if on_floor else 1.0, k)

	# Penché en avant en courant (vers -Z, l'avant du modèle).
	_lean = lerpf(_lean, -0.35 * gait, k)
	_model.rotation.x = _lean
	# Respiration au repos, petit rebond à chaque pas.
	var calme := 1.0 - gait
	var souffle := sin(_time * 2.2)
	var bob := souffle * 0.012 * calme + absf(sin(_phase)) * 0.05 * gait
	_model.position.y = bob * (1.0 - _air)

	# Saut : montée = jambes repliées, bras levés ; descente = bras écartés.
	var rising := clampf(v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var falling := clampf(-v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var tuck := rising * 0.9

	# Jambes : la cuisse balance, le genou plie surtout quand la jambe revient
	# vers l'avant ; le pied compense pour rester à plat.
	for c in ["L", "R"]:
		var sgn := 1.0 if c == "L" else -1.0
		var cuisse := swing * sgn + tuck * (1.0 if c == "L" else 0.6)
		var genou := -gait * (0.15 + 0.75 * maxf(0.0, cos(_phase + (0.0 if c == "L" else PI)))) * moving
		genou -= tuck * 1.4 + 0.1 * calme * (1.0 - moving)
		_pose("Thigh_" + c, Vector3(cuisse, 0, 0), k)
		_pose("Shin_" + c, Vector3(genou, 0, 0), k)
		_pose("Foot_" + c, Vector3(-(cuisse + genou) * 0.5, 0, 0), k)

		# Bras : balancier opposé aux jambes, coude plié en course, écartés en
		# chute. Au repos, ils pendent et oscillent un peu (bras trop longs).
		var bras := -swing * sgn * 0.8 + rising * 1.2 + sin(_time * 1.3 + sgn) * 0.05 * calme
		var ecart := (falling * 0.9 + 0.08) * (-1.0 if c == "L" else 1.0)
		_pose("UpperArm_" + c, Vector3(bras, 0, ecart), k)
		_pose("Forearm_" + c, Vector3(0.15 + 0.6 * gait + rising * 0.5, 0, 0), k)
		_pose("Hand_" + c, Vector3(0.2 * gait - 0.1 * falling, 0, 0), k)

	# Tronc : respiration ; tête qui compense l'inclinaison et penche au repos
	# (créature curieuse), avec un léger roulis à chaque pas.
	_pose("Spine", Vector3(souffle * 0.03 * calme, 0, sin(_phase) * 0.06 * gait), k)
	var penche := sin(_time * 0.45) * 0.18 * calme * (1.0 - moving)
	_pose("Head", Vector3(-_lean * 0.5 + falling * 0.2, penche * 0.5, penche), k)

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
	_pose("Hood_1", Vector3(_hood.x * 0.6, 0, _hood.y * 0.6), 1.0)
	_pose("Hood_2", Vector3(_hood.x, 0, _hood.y), 1.0)

	_update_blink(delta)


## Lisse vers les angles cibles puis applique la rotation de l'os
## (axes du modèle exprimés dans le repère de repos de l'os).
func _pose(nom: String, cible: Vector3, k: float) -> void:
	if not _bones.has(nom):
		return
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
	var ouvert := 1.0 - sin(clampf(_blink / 0.14, 0.0, 1.0) * PI) * 0.92
	for eye in _eyes:
		eye.scale.y = ouvert
