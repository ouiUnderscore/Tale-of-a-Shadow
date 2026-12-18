class_name ExitZone
extends Area3D
## Sortie de la pièce : quand le centre de l'ombre (sortie de tout hôte)
## entre dans la boîte, la pièce est réussie.
##
## Passage vers la pièce suivante du monde continu : avec `scene_suivante`,
## la pièce (test_level.gd) enchaîne fondu, sauvegarde (Monde) et changement
## de scène ; l'ombre apparaît sur le nœud `entree_suivante` de cette scène.

signal reached

## Scène où mène la sortie ("" : simple fin de pièce, bandeau « Sortie »).
@export_file("*.tscn") var scene_suivante := ""
## Nœud d'arrivée dans la scène suivante (Marker3D nommé ainsi).
@export var entree_suivante: StringName = &""
## Seule la flaque passe (sous une porte, une chatière fermée...).
@export var flaque_seulement := false
## Seul un hôte possédé passe (la chatière, trop lourde pour une flaque) :
## c'est la position de l'hôte qui compte.
@export var par_hote := false

var done: bool = false


func _physics_process(_delta: float) -> void:
	if done:
		return
	var shape := $Shape as CollisionShape3D
	var box := shape.shape as BoxShape3D
	for node in get_tree().get_nodes_in_group(&"shadow_player"):
		var sh := node as ShadowController
		if sh == null or sh.is_dead or (sh.possessed != null) != par_hote:
			continue
		if flaque_seulement and sh.form != ShadowController.Form.FLAT:
			continue
		# Un peu au-dessus des pieds (de l'ombre ou de l'hôte) : la zone part
		# du sol, à quelques millimètres près.
		var pos := (sh.possessed.global_position if par_hote else sh.global_position) + Vector3.UP * 0.05
		var local := shape.global_transform.affine_inverse() * pos
		if absf(local.x) <= box.size.x / 2 and absf(local.y) <= box.size.y / 2 and absf(local.z) <= box.size.z / 2:
			done = true
			reached.emit()
