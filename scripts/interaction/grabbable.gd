class_name Grabbable
extends Interactable
## Objet que l'ombre saisit (touche A) pour le pousser ou le tirer.
## Action physique : forme humanoïde requise.
## Le parent doit être un CharacterBody3D : c'est lui qui est déplacé,
## avec ses collisions (il bute contre les murs et les meubles).


func _init() -> void:
	self.action = Action.MOVE
	self.requires_human_form = true
	self.prompt = "Déplacer"


func get_prompt() -> String:
	return "Lâcher" if _holder() else "Déplacer"


func get_body() -> CharacterBody3D:
	return get_parent() as CharacterBody3D


func _interact(shadow: ShadowController) -> void:
	if shadow.held == self:
		shadow.release()
	else:
		shadow.grab(self)


func _holder() -> ShadowController:
	for node in get_tree().get_nodes_in_group(&"shadow_player"):
		if node is ShadowController and node.held == self:
			return node
	return null
