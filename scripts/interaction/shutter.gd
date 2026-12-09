class_name Shutter
extends Interactable
## Volet coulissant : fait entrer ou bloque la lumière du jour (GDD).
## Le volet est un objet du décor importé (avec sa collision « -col ») :
## en le déplaçant, il libère la fenêtre pour l'affichage ET pour le capteur.

@export var panel: Node3D
## Lumière du jour qui passe par la fenêtre : coupée quand le volet est fermé
## (la pièce peut alors être entièrement noire).
@export var daylight: Light3D
## Déplacement du volet quand il est ouvert.
@export var open_offset: Vector3 = Vector3(0, 2.6, 0)
@export var duration: float = 0.6
@export var is_open: bool = false

var _closed_position: Vector3
var _tween: Tween


func _ready() -> void:
	super()
	if panel:
		_closed_position = panel.position
		panel.position = _closed_position + (open_offset if is_open else Vector3.ZERO)
	if daylight:
		daylight.visible = is_open


func get_prompt() -> String:
	return "Fermer le volet" if is_open else "Ouvrir le volet"


func _interact(_shadow: ShadowController) -> void:
	is_open = not is_open
	if panel == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if is_open and daylight:
		daylight.visible = true
	_tween.tween_property(panel, "position", _closed_position + (open_offset if is_open else Vector3.ZERO), duration)
	if not is_open and daylight:
		_tween.tween_callback(func(): daylight.visible = false)
