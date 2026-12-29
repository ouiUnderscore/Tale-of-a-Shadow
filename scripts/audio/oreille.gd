class_name Oreille
extends AudioListener3D
## D'où l'on entend (posée par SonsOmbre). En jeu, près de l'ombre, du côté de la
## caméra : dans une grande pièce, la caméra est à 12 m et n'entendrait ni ses pas
## ni ce qu'elle pousse. Pendant une cinématique, on entend d'où l'on regarde.

## À peu près ce qu'on entend dans la chambre, où la caméra est proche (m).
@export var distance := 2.5

var ombre: ShadowController


func _ready() -> void:
	make_current()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(ombre):
		return
	var ici := cam.global_position
	if not en_plan(cam):
		ici = ombre.global_position + (ici - ombre.global_position).limit_length(distance)
	var loin := global_position.distance_to(ici) > 6.0
	global_transform = Transform3D(cam.global_basis.orthonormalized(), ici if loin else global_position.lerp(ici, 1.0 - exp(-10.0 * delta)))


## Vrai si l'image vient d'une scène jouée, pas du plan de jeu.
static func en_plan(cam: Camera3D) -> bool:
	var p := cam.get_parent()
	return p is Cinematique or p is PrologueEclair or p is FinDemo or p is IntroCamera
