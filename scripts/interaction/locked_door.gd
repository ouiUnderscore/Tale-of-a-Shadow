class_name LockedDoor
extends Interactable
## Porte fermée à clé : seul un hôte qui a la clé (le gardien) peut l'ouvrir
## (touche E pendant la possession). Le battant est un AnimatableBody3D
## qui pivote sur sa charnière.

@export var door: Node3D
## Angle d'ouverture autour de la charnière, en degrés.
@export var open_angle: float = 95.0
@export var duration: float = 0.8
@export var is_open: bool = false

var _tween: Tween


func get_prompt() -> String:
	return "Fermer la porte" if is_open else "Ouvrir la porte"


func get_requirement_text() -> String:
	return "clé du gardien requise"


func can_interact(shadow: ShadowController) -> bool:
	return shadow.possessed != null and shadow.possessed.has_key


func _interact(_shadow: ShadowController) -> void:
	is_open = not is_open
	if door == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(door, "rotation:y", deg_to_rad(open_angle if is_open else 0.0), duration)
