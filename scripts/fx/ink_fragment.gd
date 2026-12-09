class_name InkFragment
extends RigidBody3D
## Mini-ombre projetée par l'explosion du game over.
## En vol, c'est une goutte d'encre sphérique qui tremble comme un liquide
## (elle ne pivote pas : une sphère reste crédible sous tous les angles).
## Elle rebondit sur le décor, puis, une fois retombée et immobile, s'écrase
## en petite flaque et se dissout.

## Rayon de la mini-ombre, en mètres.
var radius: float = 0.12
## Durée de la dissolution une fois posée, en secondes.
var dissolve_time: float = 0.7
## Sécurité : dissolution forcée au bout de ce temps.
var max_flight_time: float = 4.0
## Matériau d'encre partagé (shader liquide), fourni par l'explosion.
var ink_material: Material

static var _sphere_mesh: SphereMesh
static var _drop_material: StandardMaterial3D

var _drop: MeshInstance3D
var _puddle: Node3D
var _landed: bool = false
var _age: float = 0.0
var _still_time: float = 0.0
var _phase: float = 0.0


func _init() -> void:
	collision_layer = 0          # ne bloque ni l'ombre ni les rayons de lumière
	collision_mask = 1           # rebondit sur le décor
	continuous_cd = true
	lock_rotation = true
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.25
	mat.friction = 0.9
	physics_material_override = mat


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius * 0.6
	shape.shape = sphere
	add_child(shape)

	if _sphere_mesh == null:
		_sphere_mesh = SphereMesh.new()
		_sphere_mesh.radius = 1.0
		_sphere_mesh.height = 2.0
		_sphere_mesh.radial_segments = 16
		_sphere_mesh.rings = 8
		_drop_material = StandardMaterial3D.new()
		_drop_material.albedo_color = Color(0.004, 0.004, 0.007)
		_drop_material.roughness = 0.06
		_drop_material.rim_enabled = true
		_drop_material.rim = 0.25
		_drop_material.rim_tint = 0.2
	_drop = MeshInstance3D.new()
	_drop.mesh = _sphere_mesh
	_drop.material_override = _drop_material
	_drop.scale = Vector3.ONE * radius * 0.6
	add_child(_drop)

	_puddle = load("res://assets/models/shadow_blob.glb").instantiate()
	_puddle.visible = false
	if ink_material:
		for mesh in _puddle.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override = ink_material
	add_child(_puddle)
	_phase = randf() * TAU


func _process(delta: float) -> void:
	if _landed:
		return
	# Tremblement de goutte liquide : légère oscillation squash/stretch.
	_phase += delta * 18.0
	var w := sin(_phase) * 0.12
	_drop.scale = Vector3(1.0 - w * 0.5, 1.0 + w, 1.0 - w * 0.5) * radius * 0.6


func _physics_process(delta: float) -> void:
	if _landed:
		return
	_age += delta
	_still_time = _still_time + delta if linear_velocity.length() < 0.4 else 0.0
	if _still_time > 0.15 or _age > max_flight_time:
		_land()


func _land() -> void:
	_landed = true
	freeze = true
	# Se poser à plat sur la surface en dessous.
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 2.0, 1)
	var hit := space.intersect_ray(q)
	var pos := global_position
	if hit:
		pos = hit.position + Vector3.UP * 0.004
	global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), pos)
	_drop.visible = false
	_puddle.visible = true
	_puddle.scale = Vector3(radius, radius * 2.0, radius)
	var t := create_tween()
	t.tween_property(_puddle, "scale", Vector3(radius * 2.6, radius * 2.0, radius * 2.6), 0.12)
	t.tween_property(_puddle, "scale", Vector3(0.001, radius * 2.0, 0.001), dissolve_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func is_landed() -> bool:
	return _landed
