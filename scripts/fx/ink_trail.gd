class_name InkTrail
extends Node3D
## Coulée : l'ombre laisse derrière elle des gouttes d'encre qui s'étalent
## puis sèchent (rétrécissent) au sol. À placer en enfant de ShadowController.

@export var interval: float = 0.08
@export var min_speed: float = 0.6
@export var lifetime: float = 1.3
@export var min_size: float = 0.05
@export var max_size: float = 0.14

var _timer: float = 0.0
var _mesh: CylinderMesh
var _material: Material


func _enter_tree() -> void:
	var body := get_parent() as ShadowController
	if body and not body.landed.is_connected(splash):
		body.landed.connect(splash)


func _ready() -> void:
	var body := get_parent() as ShadowController
	if body and not is_equal_approx(body.echelle, 1.0):
		min_speed *= sqrt(body.echelle)
	_mesh = CylinderMesh.new()
	_mesh.top_radius = 1.0
	_mesh.bottom_radius = 1.0
	_mesh.height = 0.004
	_mesh.radial_segments = 12
	_mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.004, 0.004, 0.007)
	mat.roughness = 0.08
	_material = mat


func _physics_process(delta: float) -> void:
	var body := get_parent() as ShadowController
	if body == null or body.is_dead or not body.is_on_floor() or body.marches.en_passage:
		return
	var v := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if v.length() < min_speed:
		_timer = 0.0
		return
	_timer += delta
	if _timer < interval:
		return
	_timer = 0.0
	var s := body.get_blob_scale() * body.echelle
	var back := -v.normalized()
	var side := back.cross(Vector3.UP)
	var pos := body.global_position + back * 0.35 * s + side * randf_range(-0.2, 0.2) * s
	pos.y = body.global_position.y + 0.003
	_spawn_drip(body.get_parent(), pos, randf_range(min_size, max_size) * s)


func _spawn_drip(parent: Node, pos: Vector3, size: float) -> void:
	var drip := MeshInstance3D.new()
	drip.mesh = _mesh
	drip.material_override = _material
	drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(drip)
	drip.global_position = pos
	drip.scale = Vector3(size * 0.6, 1.0, size * 0.6)
	var t := drip.create_tween()
	t.tween_property(drip, "scale", Vector3(size, 1.0, size), 0.12)
	t.tween_property(drip, "scale", Vector3(0.001, 1.0, 0.001), lifetime) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(drip.queue_free)
	drip.add_to_group(&"ink_drip")


## Éclaboussure à l'atterrissage : quelques gouttes autour de l'ombre.
func splash(strength: float) -> void:
	var body := get_parent() as ShadowController
	var s := body.get_blob_scale() * body.echelle
	var count := int(4 + 6 * strength)
	for i in count:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / count
		var d := randf_range(0.45, 0.75 + 0.4 * strength) * s
		var pos := body.global_position + Vector3(cos(a), 0, sin(a)) * d
		pos.y = body.global_position.y + 0.003
		_spawn_drip(body.get_parent(), pos, randf_range(min_size, max_size) * s)
