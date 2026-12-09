class_name ExitZone
extends Area3D
## Sortie de la pièce : quand le centre de l'ombre (sortie de tout hôte)
## entre dans la boîte, la pièce est réussie.

signal reached

var done: bool = false


func _physics_process(_delta: float) -> void:
	if done:
		return
	var shape := $Shape as CollisionShape3D
	var box := shape.shape as BoxShape3D
	for node in get_tree().get_nodes_in_group(&"shadow_player"):
		var sh := node as ShadowController
		if sh == null or sh.is_dead or sh.possessed:
			continue
		var local := shape.global_transform.affine_inverse() * sh.global_position
		if absf(local.x) <= box.size.x / 2 and absf(local.y) <= box.size.y / 2 and absf(local.z) <= box.size.z / 2:
			done = true
			reached.emit()
