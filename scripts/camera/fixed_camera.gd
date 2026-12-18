class_name FixedCamera
extends Camera3D
## Caméra de plan fixe, façon Resident Evil (1996).
##
## La caméra est posée à un endroit et vise `aim_point`. Elle suit
## légèrement la cible : son regard glisse vers l'ombre (`look_follow`) et elle
## peut dériver de quelques dizaines de centimètres (`position_follow`), sans
## jamais quitter son plan. Le passage d'un plan à l'autre est géré par des
## CameraZone (scripts/camera/camera_zone.gd).
##
## `follow_on_rail` la fait en plus glisser sur son axe X local, comme une
## caméra de côté sur rail (façon Little Nightmares).

## Point visé quand la cible est hors champ ou absente (coordonnées globales).
@export var aim_point: Vector3 = Vector3.ZERO
@export var target: Node3D

@export_group("Suivi léger")
## Part du regard qui suit la cible : 0 = plan figé, 1 = visée pleine.
@export_range(0.0, 1.0) var look_follow: float = 0.3
## Part du déplacement de la cible reprise par la caméra.
@export_range(0.0, 1.0) var position_follow: float = 0.08
## Dérive maximale de la caméra autour de sa position d'origine, en mètres.
@export var max_drift: float = 0.6
## Réactivité du suivi (plus grand = plus nerveux).
@export var smoothing: float = 3.0

@export_group("Rail")
@export var follow_on_rail: bool = false
@export var rail_half_length: float = 4.0
## Sur le rail, le point visé glisse avec la caméra (un travelling) au lieu
## de rester fixe (un panoramique).
@export var rail_moves_aim: bool = false

var _origin: Vector3
var _rail_axis: Vector3
var _current_aim: Vector3


func _ready() -> void:
	_origin = global_position
	look_at(aim_point)
	_rail_axis = global_basis.x.normalized()
	_current_aim = aim_point


## Recale instantanément la caméra (à appeler au moment de la coupe).
func snap() -> void:
	_update(1.0)


func _process(delta: float) -> void:
	if not current:
		return
	_update(1.0 - exp(-smoothing * delta))


func _update(weight: float) -> void:
	if target == null:
		return
	var target_pos := target.global_position

	var wanted_pos := _origin
	var base_aim := aim_point
	if follow_on_rail:
		var offset := clampf((target_pos - _origin).dot(_rail_axis), -rail_half_length, rail_half_length)
		wanted_pos += _rail_axis * offset
		if rail_moves_aim:
			base_aim += _rail_axis * offset
	var drift := (target_pos - base_aim) * position_follow
	drift.y = 0.0
	wanted_pos += drift.limit_length(max_drift)

	var wanted_aim := base_aim.lerp(target_pos, look_follow)

	global_position = global_position.lerp(wanted_pos, weight)
	_current_aim = _current_aim.lerp(wanted_aim, weight)
	look_at(_current_aim)
