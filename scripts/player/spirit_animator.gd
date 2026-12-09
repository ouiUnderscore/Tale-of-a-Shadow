extends Node3D
## Animation procédurale de l'esprit d'encre (forme humanoïde).
##
## Pas d'AnimationPlayer : on fait pivoter les membres du modèle
## (shadow_spirit.glb, origine de chaque membre à l'articulation) selon la
## vitesse et la phase de saut de l'ombre. Repos (respiration), marche,
## sprint (penché, grandes foulées), saut (jambes repliées à la montée,
## bras écartés à la descente).

## Échelle du modèle (1,15 m dans Blender → ~1,6 m de haut).
@export var model_scale: float = 1.4
## Foulées par mètre parcouru.
@export var stride_frequency: float = 1.5

var _phase: float = 0.0
var _lean: float = 0.0
var _air: float = 0.0
var _time: float = 0.0

@onready var _body: CharacterBody3D = get_parent() as CharacterBody3D
@onready var _model: Node3D = $Model
@onready var _arm_l: Node3D = _model.find_child("Spirit_ArmL", true, false)
@onready var _arm_r: Node3D = _model.find_child("Spirit_ArmR", true, false)
@onready var _leg_l: Node3D = _model.find_child("Spirit_LegL", true, false)
@onready var _leg_r: Node3D = _model.find_child("Spirit_LegR", true, false)
@onready var _head: Node3D = _model.find_child("Spirit_Head", true, false)


func _ready() -> void:
	_model.scale = Vector3.ONE * model_scale
	# Encre avec liseré (les yeux gardent leur matériau lumineux).
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/spirit_ink.gdshader")
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		if not String(mesh.name).contains("Eye"):
			(mesh as MeshInstance3D).material_override = ink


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
	var swing := sin(_phase) * lerpf(0.0, 0.9, gait) if speed > 0.05 else 0.0
	_air = lerpf(_air, 0.0 if on_floor else 1.0, k)

	# Penché en avant en courant (vers -Z, l'avant du modèle).
	_lean = lerpf(_lean, -0.35 * gait, k)
	_model.rotation.x = _lean
	# Respiration au repos, petit rebond à chaque pas.
	var bob := sin(_time * 2.2) * 0.012 * (1.0 - gait) + absf(sin(_phase)) * 0.05 * gait
	_model.position.y = bob * (1.0 - _air)

	# Saut : montée = jambes repliées, bras levés ; descente = bras écartés.
	var rising := clampf(v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var falling := clampf(-v.y / (4.0 * sqrt(e)), 0.0, 1.0) * _air
	var tuck := rising * 0.9
	if _leg_l:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, swing + tuck, k)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -swing + tuck * 0.6, k)
	if _arm_l:
		var arm_up := rising * 1.2
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -swing * 0.8 + arm_up, k)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, swing * 0.8 + arm_up, k)
		# Bras écartés (équilibre) en chute, un peu en arrière en sprint.
		var spread := falling * 0.9 + 0.08
		_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -spread, k)
		_arm_r.rotation.z = lerpf(_arm_r.rotation.z, spread, k)
	if _head:
		# La tête compense un peu l'inclinaison du corps.
		_head.rotation.x = lerpf(_head.rotation.x, -_lean * 0.5, k)
