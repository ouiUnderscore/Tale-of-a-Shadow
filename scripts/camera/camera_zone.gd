class_name CameraZone
extends Area3D
## Zone de plan : quand le centre de l'ombre est dans la zone, `camera`
## devient la caméra active.
##
## Règles de placement :
## - Les zones ne se chevauchent JAMAIS. Entre deux zones voisines, on laisse
##   un couloir neutre (≈ 1,5 m) : dans ce couloir, la caméra en cours est
##   conservée. C'est ce couloir qui évite que l'image saute d'un plan à
##   l'autre quand l'ombre hésite sur la frontière.
## - On teste le centre de l'ombre, pas le bord de sa forme de collision :
##   la bascule ne dépend pas de la taille de la tache.
## La forme de la zone doit être une BoxShape3D (enfant CollisionShape3D).

## Une FixedCamera (recalée à la coupe) ou une caméra simple (celle de la chambre).
@export var camera: Camera3D

var _box: BoxShape3D
var _shape_node: CollisionShape3D


func _ready() -> void:
	monitorable = false
	monitoring = false
	for child in get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			_shape_node = child
			_box = child.shape
			break
	assert(_box != null, "CameraZone %s : il faut une CollisionShape3D en BoxShape3D." % name)


func _physics_process(_delta: float) -> void:
	if camera == null or camera.current:
		return
	# Position du centre de l'ombre (même cachée dans un hôte, collision coupée).
	for body in get_tree().get_nodes_in_group(&"shadow_player"):
		if body is ShadowController and contains_point(body.global_position):
			camera.make_current()
			if camera.has_method(&"snap"):
				camera.call(&"snap")
			return


## Vrai si le point global est à l'intérieur de la boîte de la zone.
func contains_point(point: Vector3) -> bool:
	var local := _shape_node.global_transform.affine_inverse() * point
	var half := _box.size * 0.5
	return absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z


## Boîte englobante globale, utile pour vérifier que deux zones sont distinctes.
func get_global_aabb() -> AABB:
	return _shape_node.global_transform * AABB(-_box.size * 0.5, _box.size)
