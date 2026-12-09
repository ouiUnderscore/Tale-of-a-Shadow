class_name LightSensor
extends Node3D
## Capteur de lumière de l'ombre.
##
## Le capteur est une boîte posée au sol, centrée sur l'ombre, dont la taille
## est celle de l'ombre à sa taille minimale (juste avant le game over).
## On teste son centre et ses quatre coins : l'ombre est « dans la lumière »
## si au moins un de ces points est éclairé.
##
## Un point est éclairé par une lumière du groupe `shadow_light` s'il est
## dans sa portée (et dans son cône pour une SpotLight3D) et si aucun obstacle
## ne coupe le rayon entre la lampe et le point. Les meubles qui projettent
## une ombre à l'écran protègent donc aussi l'ombre en jeu.
##
## Les lumières de décor qui ne doivent pas blesser l'ombre restent hors du
## groupe `shadow_light`.

const LIGHT_GROUP := &"shadow_light"

## Côté de la boîte du capteur, en mètres. Réglé par ShadowController
## à partir de la taille minimale de l'ombre.
@export var size: float = 0.15:
	set(value):
		size = value
		_update_debug_mesh()
## Part du cône de la SpotLight3D considérée comme éclairée. Le bord du cône
## est atténué à l'écran : à 0,85, on ne meurt pas dans la pénombre visible.
@export_range(0.1, 1.0) var spot_cone_factor: float = 0.85
## Part de la portée (spot et omni) considérée comme éclairée, pour la même raison.
@export_range(0.1, 1.0) var range_factor: float = 0.85
## Hauteur des points testés au-dessus du sol.
@export var sample_height: float = 0.05
## Masque des obstacles qui bloquent la lumière : le décor (couche 1) et les
## hôtes (couche 5) : se cacher dans l'ombre projetée d'un hôte protège.
@export_flags_3d_physics var occluder_mask: int = 1 | (1 << 4)
## Affiche la boîte du capteur (bascule avec la lumière de debug).
@export var show_debug: bool = false:
	set(value):
		show_debug = value
		if _debug_mesh:
			_debug_mesh.visible = value

var _debug_mesh: MeshInstance3D
var _exclude: Array[RID] = []


func _ready() -> void:
	var body := get_parent() as CollisionObject3D
	if body:
		_exclude = [body.get_rid()]
	_debug_mesh = MeshInstance3D.new()
	_debug_mesh.name = "DebugBox"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 0.2, 0.2, 0.6)
	mat.no_depth_test = true
	_debug_mesh.material_override = mat
	add_child(_debug_mesh)
	_update_debug_mesh()
	_debug_mesh.visible = show_debug


## Vrai si au moins un point du capteur reçoit la lumière d'une lampe active.
func is_lit() -> bool:
	var lights := get_tree().get_nodes_in_group(LIGHT_GROUP)
	if lights.is_empty():
		return false
	var space := get_world_3d().direct_space_state
	for point in get_sample_points():
		for light in lights:
			if light is Light3D and _light_reaches(light, point, space):
				return true
	return false


## Nombre de points éclairés (0 à 5) si le capteur était posé en `pos`.
## Sert à choisir l'endroit le moins éclairé à la sortie d'un hôte.
func lit_count_at(pos: Vector3, extra_exclude: Array[RID] = []) -> int:
	var lights := get_tree().get_nodes_in_group(LIGHT_GROUP)
	var space := get_world_3d().direct_space_state
	var saved := _exclude
	_exclude = saved + extra_exclude
	var count := 0
	var c := pos + Vector3(0, sample_height, 0)
	var h := size * 0.5
	for point in [c, c + Vector3(h, 0, h), c + Vector3(-h, 0, h), c + Vector3(h, 0, -h), c + Vector3(-h, 0, -h)]:
		for light in lights:
			if light is Light3D and _light_reaches(light, point, space):
				count += 1
				break
	_exclude = saved
	return count


## Centre + 4 coins de la boîte, en coordonnées globales (le capteur ne tourne
## pas avec la tache : la boîte reste alignée sur le monde).
func get_sample_points() -> PackedVector3Array:
	var c := global_position + Vector3(0, sample_height, 0)
	var h := size * 0.5
	return PackedVector3Array([
		c,
		c + Vector3(h, 0, h), c + Vector3(-h, 0, h),
		c + Vector3(h, 0, -h), c + Vector3(-h, 0, -h),
	])


func _light_reaches(light: Light3D, point: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	if not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return false
	var origin := light.global_position
	var to_point := point - origin
	var dist := to_point.length()
	if light is SpotLight3D:
		if dist > light.spot_range * range_factor:
			return false
		var axis := -light.global_basis.z.normalized()
		if axis.angle_to(to_point) > deg_to_rad(light.spot_angle) * spot_cone_factor:
			return false
	elif light is OmniLight3D:
		if dist > light.omni_range * range_factor:
			return false
	# DirectionalLight3D : pas de portée, on teste seulement l'occlusion
	# en remontant le long de la direction de la lumière.
	if light is DirectionalLight3D:
		origin = point + light.global_basis.z.normalized() * 100.0
	var query := PhysicsRayQueryParameters3D.create(origin, point, occluder_mask, _exclude)
	return space.intersect_ray(query).is_empty()


func _update_debug_mesh() -> void:
	if _debug_mesh == null:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, 0.02, size)
	_debug_mesh.mesh = mesh
	_debug_mesh.position = Vector3(0, sample_height, 0)
