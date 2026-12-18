class_name LightSwitch
extends Interactable
## Interrupteur (touche E) : allume ou éteint toutes les lumières de `lights`
## (GDD : « allume ou éteint une pièce entière »). Sert aussi de bouton
## marche/arrêt sur le projecteur.

@export var lights: Array[Light3D] = []
## Levier à faire pivoter (facultatif).
@export var lever: Node3D
@export var is_on: bool = true
## Nom affiché après le verbe (ex. « le projecteur »), facultatif.
@export var target_name: String = ""
## Le circuit a du courant (tableau de la cave). Sans courant, l'interrupteur
## bascule toujours, mais rien ne s'allume.
@export var courant: bool = true:
	set(v):
		courant = v
		if is_inside_tree():
			_apply()

var _en_geste := false


func _ready() -> void:
	super()
	_apply()


func get_prompt() -> String:
	var verb := "Éteindre" if is_on else "Allumer"
	return verb if target_name.is_empty() else "%s %s" % [verb, target_name]


func can_interact(shadow: ShadowController) -> bool:
	return shadow.possessed == null or shadow.possessed.can_touch_light


func get_requirement_text() -> String:
	return "cet hôte ne peut pas toucher la lumière"


## Le joueur appuie : l'ombre fait le geste (bras ou pseudopode), la
## lumière bascule au contact.
func interact(shadow: ShadowController) -> void:
	if _en_geste or not can_interact(shadow):
		return
	var contact := shadow.geste_vers(global_position) if shadow else 0.0
	if contact > 0.0:
		_en_geste = true
		await get_tree().create_timer(contact).timeout
		_en_geste = false
	Son.jouer(&"lampe_choc", global_position, -10.0, 0.1)
	super(shadow)


func _interact(_shadow: ShadowController) -> void:
	is_on = not is_on
	_apply()


func _apply() -> void:
	for light in lights:
		if light:
			light.visible = is_on and courant
	if lever:
		lever.rotation.x = deg_to_rad(-35.0 if is_on else 35.0)
