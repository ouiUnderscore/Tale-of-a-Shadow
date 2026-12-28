class_name Interactable
extends Area3D
## Élément de décor avec lequel l'ombre peut interagir.
##
## Deux familles d'actions, sur deux touches (demande de Kévin, pièce 3) :
## - ACTIVATE (touche E, action « interact ») : allumer, éteindre, ouvrir...
## - MOVE     (touche A sur AZERTY / Q sur QWERTY, action « grab ») :
##   saisir un objet pour le pousser ou le tirer.
## Un même objet peut porter les deux (le projecteur : A le déplace, E l'allume).
##
## L'ombre détecte les Interactable proches grâce à son InteractArea ; pour
## chaque famille, le plus proche reçoit le focus et le HUD affiche sa touche
## au-dessus de lui (GDD : « le décor interactif est indiqué par une icône/touche »).

signal interacted(shadow: ShadowController)

enum Action { ACTIVATE, MOVE }

## Couche physique des zones d'interaction (couche 4, « interactions »).
const LAYER := 1 << 3

@export var action: Action = Action.ACTIVATE
## Le mot affiché à côté de la touche : ce qu'elle fait ici.
@export var prompt: String = "Interagir"
## Hypothèse : activer (E) est possible sous les deux formes, déplacer (A)
## demande la forme humanoïde (action physique, GDD).
@export var requires_human_form: bool = false
## Hauteur de l'icône au-dessus de l'origine de la zone, en mètres.
@export var prompt_height: float = 1.0


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_prompt() -> String:
	return prompt


## Ce qui manque pour agir (affiché grisé par le HUD).
func get_requirement_text() -> String:
	return "forme humanoïde requise"


func can_interact(shadow: ShadowController) -> bool:
	return not requires_human_form or shadow.form == ShadowController.Form.HUMAN


## La touche qui rendrait l'action possible (aucune : ce n'est pas une question de touche).
func manque(shadow: ShadowController) -> StringName:
	return &"transform" if requires_human_form and shadow.form == ShadowController.Form.FLAT else &""


func get_prompt_position() -> Vector3:
	return global_position + Vector3.UP * prompt_height


func interact(shadow: ShadowController) -> void:
	if not can_interact(shadow):
		return
	_interact(shadow)
	interacted.emit(shadow)


func _interact(_shadow: ShadowController) -> void:
	pass
