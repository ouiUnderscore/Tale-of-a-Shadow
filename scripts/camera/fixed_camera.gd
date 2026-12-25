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
## Quand l'ombre s'étire (`main_etiree`), le champ se resserre sur elle et sur
## sa main, puis se rouvre : de loin, un fil d'encre ne se voit pas.
##
## Dans une grande pièce, `place_suit` la fait avancer avec l'ombre, en largeur
## et en profondeur : la flaque garde sa taille à l'image.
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

@export_group("Suivi ample")
## Part du déplacement de l'ombre, depuis `depart_suivi`, que reprend la caméra
## (x : en largeur, y : en profondeur). Zéro : le suivi léger ci-dessus.
@export var place_suit := Vector2.ZERO
## De même pour le point visé.
@export var regard_suit := Vector2.ZERO
@export var depart_suivi := Vector3.ZERO

@export_group("Rail")
@export var follow_on_rail: bool = false
@export var rail_half_length: float = 4.0
## Sur le rail, le point visé glisse avec la caméra (un travelling) au lieu
## de rester fixe (un panoramique).
@export var rail_moves_aim: bool = false

## Champ le plus serré pendant un étirement (degrés), et marge autour du corps
## et de la main.
const CHAMP_ETIRE := 20.0
const MARGE_ETIRE := 9.0

var _origin: Vector3
var _rail_axis: Vector3
var _current_aim: Vector3
var _champ := 0.0        # le champ réglé dans la scène
var _serre := 0.0        # 0 : plan normal, 1 : resserré sur l'étirement
var _champ_serre := 0.0
var _vise_etire := Vector3.ZERO


func _ready() -> void:
	_origin = global_position
	look_at(aim_point)
	_rail_axis = global_basis.x.normalized()
	_current_aim = aim_point
	_champ = fov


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
	if place_suit != Vector2.ZERO:
		var ecart := target_pos - depart_suivi
		wanted_pos = _origin + Vector3(ecart.x * place_suit.x, 0.0, ecart.z * place_suit.y)
		wanted_aim = aim_point + Vector3(ecart.x * regard_suit.x, 0.0, ecart.z * regard_suit.y)

	global_position = global_position.lerp(wanted_pos, weight)
	_current_aim = _current_aim.lerp(wanted_aim, weight)
	_resserrer(weight, target_pos)


## Le regard du plan normal, sans l'approche : c'est lui qui donne le sens des
## touches, pour que « gauche » ne tourne pas pendant qu'on s'étire.
func regard_du_plan() -> Vector3:
	return _current_aim - global_position


func _resserrer(weight: float, corps: Vector3) -> void:
	var main: Vector3 = target.main_etiree() if target.has_method(&"main_etiree") else Vector3.INF
	if main != Vector3.INF:
		var milieu := (corps + main) * 0.5
		var ecart := rad_to_deg((corps - global_position).angle_to(main - global_position))
		var champ := clampf(ecart + MARGE_ETIRE * 2.0, CHAMP_ETIRE, _champ)
		var neuf := _serre < 0.01
		_vise_etire = milieu if neuf else _vise_etire.lerp(milieu, weight)
		_champ_serre = champ if neuf else lerpf(_champ_serre, champ, weight)
	if main == Vector3.INF and _serre == 0.0:
		look_at(_current_aim)
		return
	_serre = lerpf(_serre, 0.0 if main == Vector3.INF else 1.0, weight)
	if _serre < 0.002:
		_serre = 0.0
	fov = lerpf(_champ, _champ_serre, _serre)
	look_at(_current_aim.lerp(_vise_etire, _serre))
