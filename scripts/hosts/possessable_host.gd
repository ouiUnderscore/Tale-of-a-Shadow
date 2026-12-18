class_name PossessableHost
extends CharacterBody3D
## Être vivant que l'ombre peut posséder (GDD, « La possession »).
##
## - On entre dans l'hôte en flaque, en se plaçant sur sa trace d'ombre au sol,
##   puis touche P. On en ressort avec P (ou quand l'encre est épuisée).
## - Possédé, l'hôte suit les commandes du joueur (déplacement relatif à la
##   caméra, saut). L'ombre, cachée dans son corps, ne craint pas la lumière.
## - Libre, il suit son comportement : dormir (chat) ou faire sa ronde (gardien).
## Les hôtes sont sur la couche physique 5 : ils ne poussent pas l'ombre et ne
## bloquent pas la lumière du capteur (leur trace au sol reste visuelle).

enum Behaviour { SLEEP, PATROL }

const GROUP := &"possessable_host"
const LAYER := 1 << 6

## Nom affiché par le HUD (« Posséder le chat »).
@export var host_name: String = "l'hôte"
@export var walk_speed: float = 3.0
## Impulsion de saut quand il est possédé (0 = ne saute pas).
@export var jump_velocity: float = 0.0
## Peut toucher les sources de lumière (interrupteurs, lampes).
@export var can_touch_light: bool = true
## Possède la clé (ouvre les portes fermées à clé).
@export var has_key: bool = false
## Rayon de la trace d'ombre au sol où la flaque peut entrer.
@export var trace_radius: float = 0.9

@export_group("Comportement libre")
@export var behaviour: Behaviour = Behaviour.SLEEP
## Points de ronde (coordonnées globales).
@export var patrol_points: Array[Vector3] = []
@export var patrol_speed: float = 1.4
@export var patrol_wait: float = 1.5
## Une fois libéré, retourne à sa place de départ (en sautant les obstacles
## s'il sait sauter), puis reprend son comportement.
@export var return_home: bool = false

var controlled: bool = false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _input_basis := Basis.IDENTITY
var _last_camera: Camera3D
var _patrol_index: int = 0
var _wait_left: float = 0.0
var _home: Vector3
var _trace_mat: ShaderMaterial
var _returning: bool = false
var _height: float = 1.5
var _shadow_dir := Vector3.BACK
var _shadow_len: float = 0.0
## Échelle et hauteur du modèle dans la scène (un chat de la maison est plus
## petit que celui des salles de test) : l'animation s'y rapporte.
var _model_scale_y: float = 1.0
var _model_y: float = 0.0

@onready var _model: Node3D = $Model
@onready var _trace: MeshInstance3D = $ShadowTrace


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = LAYER
	collision_mask = 1
	_home = global_position
	_model_scale_y = _model.scale.y
	_model_y = _model.position.y
	var col := get_node_or_null("Collision") as CollisionShape3D
	if col and col.shape is CapsuleShape3D:
		_height = (col.shape as CapsuleShape3D).height
	elif col and col.shape is BoxShape3D:
		_height = (col.shape as BoxShape3D).size.y
	_setup_trace()


## Prise de contrôle (ou libération) par l'ombre.
func set_controlled(value: bool) -> void:
	controlled = value
	_returning = return_home and not value and _home.distance_to(global_position) > 0.6
	set_possession_fill(1.0 if value else 0.0, global_position)
	velocity = Vector3.ZERO
	_wait_left = 0.0


## Noircissement de l'ombre pendant l'entrée en possession (0..1), depuis
## le point de contact `from` (position globale de la flaque).
func set_possession_fill(amount: float, from: Vector3) -> void:
	if _trace_mat == null:
		return
	_trace_mat.set_shader_parameter(&"progress", clampf(amount, 0.0, 1.0))
	var local := _trace.global_transform.affine_inverse() * from
	_trace_mat.set_shader_parameter(&"origin", Vector2(local.x + 0.5, local.z + 0.5))


func get_possession_fill() -> float:
	return _trace_mat.get_shader_parameter(&"progress") if _trace_mat else 0.0


## Vrai si `point` (au sol) est dans l'ombre de l'hôte (ellipse de la trace).
func trace_contains(point: Vector3) -> bool:
	if absf(point.y - global_position.y) > 1.0:
		return false
	var local := _trace.global_transform.affine_inverse() * point
	return local.x * local.x + local.z * local.z <= 0.25


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var direction := Vector3.ZERO
	var speed := walk_speed
	if controlled:
		var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		_refresh_input_basis(input)
		direction = _input_basis * Vector3(input.x, 0.0, input.y)
		direction.y = 0.0
		direction = direction.normalized() * minf(input.length(), 1.0)
		if jump_velocity > 0.0 and is_on_floor() and Input.is_action_just_pressed(&"jump"):
			velocity.y = jump_velocity
	elif _returning:
		direction = _return_direction()
	elif behaviour == Behaviour.PATROL and patrol_points.size() > 0:
		direction = _patrol_direction(delta)
		speed = patrol_speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direction * speed, 20.0 * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	# En rentrant, il saute par-dessus ce qui le bloque (le buffet).
	if _returning and jump_velocity > 0.0 and is_on_floor() and is_on_wall():
		velocity.y = jump_velocity
	_update_trace(delta)
	if direction.length_squared() > 0.01:
		var yaw := atan2(-direction.x, -direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, yaw, 8.0 * delta)
	_animate(delta)


func _patrol_direction(delta: float) -> Vector3:
	if _wait_left > 0.0:
		_wait_left -= delta
		return Vector3.ZERO
	var target := patrol_points[_patrol_index]
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if to.length() < 0.15:
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		_wait_left = patrol_wait
		return Vector3.ZERO
	return to.normalized()


## Petite animation procédurale : sommeil (respiration lente, corps tassé),
## marche (rebond).
func _animate(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var speed := Vector2(velocity.x, velocity.z).length()
	var sleeping := behaviour == Behaviour.SLEEP and not controlled and not _returning
	var target_y := 0.82 + sin(t * 1.3) * 0.02 if sleeping else 1.0
	_model.scale.y = lerpf(_model.scale.y, target_y * _model_scale_y, 0.1)
	_model.position.y = _model_y + absf(sin(t * 9.0)) * 0.05 * _model_scale_y \
			* clampf(speed / walk_speed, 0.0, 1.0)


func _refresh_input_basis(input: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if camera != _last_camera and input != Vector2.ZERO and _last_camera != null:
		return
	_last_camera = camera
	var forward := -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		forward = -camera.global_basis.y
		forward.y = 0.0
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	_input_basis = Basis(right, Vector3.UP, -forward)


## Trace d'ombre au sol : disque sombre aux bords doux, toujours visible
## (dans le noir comme dans la lumière), c'est par elle qu'on entre.
func _setup_trace() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	_trace.mesh = quad
	_trace_mat = ShaderMaterial.new()
	_trace_mat.shader = preload("res://shaders/host_trace.gdshader")
	_trace.material_override = _trace_mat
	_trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trace.position.y = 0.012
	_trace.scale = Vector3(trace_radius * 2.0, 1.0, trace_radius * 2.0)


## Retour à la position de départ (R : recommencer la pièce).
func reset_to_home() -> void:
	set_controlled(false)
	_returning = false
	global_position = _home
	_patrol_index = 0


func is_returning_home() -> bool:
	return _returning


func get_height() -> float:
	return _height


func _return_direction() -> Vector3:
	var to := Vector3(_home.x - global_position.x, 0.0, _home.z - global_position.z)
	if to.length() < 0.2 and is_on_floor():
		_returning = false
		return Vector3.ZERO
	return to.normalized()


## Ombre projetée : si une lampe active éclaire l'hôte, sa trace s'étire au sol
## à l'opposé de la lampe, d'autant plus que la lampe est basse ou loin
## (longueur ≈ distance × hauteur de l'hôte / (hauteur de la lampe − hauteur)).
## Sans lumière, il ne reste qu'une ombre de contact (disque sous les pieds).
func _update_trace(delta: float) -> void:
	var light := _main_light()
	var target_dir := _shadow_dir
	var target_len := 0.0
	if light:
		var to := global_position - light.global_position
		var flat := Vector3(to.x, 0.0, to.z)
		if flat.length() > 0.05:
			target_dir = flat.normalized()
		var lamp_h := light.global_position.y - global_position.y
		target_len = clampf(flat.length() * _height / maxf(lamp_h - _height, 0.4), 0.0, 6.0)
	var k := 1.0 - exp(-8.0 * delta)
	_shadow_dir = _shadow_dir.slerp(target_dir, k).normalized() if _shadow_dir.dot(target_dir) > -0.99 else target_dir
	_shadow_len = lerpf(_shadow_len, target_len, k)
	var r := trace_radius
	var back := r * 0.6
	var half_len := maxf((_shadow_len + back) * 0.5, r)
	var half_wid := r if _shadow_len < 0.01 else lerpf(r, r * 0.8, clampf(_shadow_len / 2.0, 0.0, 1.0))
	var center := _shadow_dir * (half_len - back) if half_len > r else Vector3.ZERO
	_trace.position = Vector3(center.x, 0.012, center.z)
	_trace.rotation = Vector3(0.0, atan2(_shadow_dir.x, _shadow_dir.z), 0.0)
	_trace.scale = Vector3(half_wid * 2.0, 1.0, half_len * 2.0)


## Lampe active la plus proche qui atteint le haut de l'hôte (rayon dégagé).
func _main_light() -> Light3D:
	var best: Light3D = null
	var best_d := INF
	var top := global_position + Vector3.UP * _height * 0.9
	var space := get_world_3d().direct_space_state
	for node in get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		var light := node as Light3D
		if light == null or not light.is_visible_in_tree() or light.light_energy <= 0.0:
			continue
		var to := top - light.global_position
		var d := to.length()
		if light is SpotLight3D:
			var spot := light as SpotLight3D
			if d > spot.spot_range or (-spot.global_basis.z).angle_to(to) > deg_to_rad(spot.spot_angle):
				continue
		elif light is OmniLight3D and d > (light as OmniLight3D).omni_range:
			continue
		var q := PhysicsRayQueryParameters3D.create(light.global_position, top, 1, [get_rid()])
		if not space.intersect_ray(q).is_empty():
			continue
		if d < best_d:
			best_d = d
			best = light
	return best
