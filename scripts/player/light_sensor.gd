class_name LightSensor
extends Node3D
## Capteur de lumière de l'ombre : mesure une INTENSITÉ (0 = noir total),
## pas un simple « éclairé / pas éclairé ».
##
## Le capteur est une boîte posée au sol, centrée sur l'ombre, dont la taille
## est celle de l'ombre à sa taille minimale (juste avant le game over).
## On mesure en son centre et en ses quatre coins, puis on fait la moyenne :
## une ombre à moitié sous un meuble reçoit environ la moitié de la lumière.
##
## En un point, chaque lumière du groupe `shadow_light` apporte, comme le moteur
## de rendu : énergie × luminance de sa couleur × atténuation (portée et
## `*_attenuation`, cône et `spot_angle_attenuation` pour un spot) × incidence
## sur le sol, si aucun obstacle ne coupe le rayon. Les meubles qui
## projettent une ombre à l'écran protègent donc aussi l'ombre en jeu, et le
## bord d'un faisceau, plus faible à l'écran, est aussi moins dangereux.
##
## Le groupe peut aussi contenir une `RenvoiPiece` (lumière renvoyée par la
## pièce, sans direction) : elle compte selon l'ouverture du point vers le
## haut (noir total sous les meubles), voir renvoi_piece.gd.
##
## Cohérence : une lumière du groupe compte TOUJOURS pour ce qu'elle éclaire
## à l'écran (pas de pondération). Une lumière hors du groupe ne doit pas
## éclairer le sol où se déplace l'ombre (reflets de mise en scène seulement).
##
## Métadonnée facultative d'une lumière :
##   `capteur_ignore` (Array de CollisionObject3D) : obstacles qui ne lui font
##       pas d'ombre à l'écran non plus (plafond fantôme exclu de ses
##       projeteurs d'ombre...).

const LIGHT_GROUP := &"shadow_light"

## Côté de la boîte du capteur, en mètres. Réglé par ShadowController
## à partir de la taille minimale de l'ombre.
@export var size: float = 0.15:
	set(value):
		size = value
		_update_debug_mesh()
## Hauteur des points testés au-dessus du sol.
@export var sample_height: float = 0.05
## Masque des obstacles qui bloquent la lumière.
@export_flags_3d_physics var occluder_mask: int = 1
## Affiche la boîte du capteur (bascule avec la lumière de debug).
@export var show_debug: bool = false:
	set(value):
		show_debug = value
		if _debug_mesh:
			_debug_mesh.visible = value

var _debug_mesh: MeshInstance3D
var _exclude: Array[RID] = []
## Par lumière : exclusions des rayons (l'ombre + le corps qui porte la lampe,
## pour que l'abat-jour ou le pied d'une lampe ne cache pas sa propre lumière).
var _exclude_by_light: Dictionary = {}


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


## Intensité lumineuse moyenne reçue par l'ombre (0 = noir total).
func get_light_level() -> float:
	return measure_at(global_position)


## Intensité qu'aurait l'ombre posée en `position` (sol). Pour le debug, si
## `details` est fourni, il reçoit une entrée par lumière :
##   { light, level (sa part de l'intensité), points (points du capteur
##     qu'elle atteint), possibles (points à sa portée, obstacles ignorés),
##     rayons : [[point, origine, atteint], ...] }.
func measure_at(position: Vector3, details: Variant = null) -> float:
	var lights := get_tree().get_nodes_in_group(LIGHT_GROUP)
	if lights.is_empty():
		return 0.0
	var space := get_world_3d().direct_space_state
	var points := get_sample_points(position)
	var total := 0.0
	var info := {}
	for light in lights:
		if light is RenvoiPiece:
			var renvoi := 0.0
			var ouverts := 0
			for point in points:
				var o := _ouverture(light as RenvoiPiece, point, space)
				renvoi += o
				ouverts += int(o > 0.5)
			renvoi *= (light as RenvoiPiece).get_force()
			total += renvoi
			if details is Array:
				(details as Array).append({
					"light": light, "level": renvoi / points.size(),
					"points": ouverts, "possibles": points.size(), "rayons": [],
				})
			continue
		if not light is Light3D:
			continue
		var part := 0.0
		var atteints := 0
		var possibles := 0
		var rayons := []
		for point in points:
			var v := _light_at(light as Light3D, point, space, info)
			part += v
			if info.get("possible", false):
				possibles += 1
				atteints += int(v > 0.0)
				rayons.append([point, info.origin, v > 0.0])
		total += part
		if details is Array:
			(details as Array).append({
				"light": light, "level": part / points.size(),
				"points": atteints, "possibles": possibles, "rayons": rayons,
			})
	return total / points.size()


## Centre + 4 coins de la boîte, en coordonnées globales (le capteur ne tourne
## pas avec la tache : la boîte reste alignée sur le monde).
func get_sample_points(position: Variant = null) -> PackedVector3Array:
	var base: Vector3 = global_position if position == null else position
	var c := base + Vector3(0, sample_height, 0)
	var h := size * 0.5
	return PackedVector3Array([
		c,
		c + Vector3(h, 0, h), c + Vector3(-h, 0, h),
		c + Vector3(h, 0, -h), c + Vector3(-h, 0, -h),
	])


## Lumière reçue en `point` (sol horizontal), obstacles compris. `info`
## reçoit `possible` (le point est à sa portée) et `origin` (départ du rayon).
func _light_at(light: Light3D, point: Vector3, space: PhysicsDirectSpaceState3D,
		info: Dictionary = {}) -> float:
	info["possible"] = false
	if not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return 0.0
	var force := light.light_energy * light.light_color.get_luminance()
	var origin: Vector3
	var vers_lumiere: Vector3
	if light is DirectionalLight3D:
		vers_lumiere = light.global_basis.z.normalized()
		origin = point + vers_lumiere * 100.0
	else:
		origin = light.global_position
		var d := origin.distance_to(point)
		vers_lumiere = (origin - point) / maxf(d, 0.0001)
		var portee: float
		var decroissance: float
		if light is SpotLight3D:
			var spot := light as SpotLight3D
			portee = spot.spot_range
			decroissance = spot.spot_attenuation
			# Cône : même atténuation que le rendu de Godot.
			var cos_coupure := cos(deg_to_rad(spot.spot_angle))
			var cos_angle := (-spot.global_basis.z.normalized()).dot(-vers_lumiere)
			if cos_angle <= cos_coupure:
				return 0.0
			var bord := (1.0 - cos_angle) / (1.0 - cos_coupure)
			force *= 1.0 - pow(bord, spot.spot_angle_attenuation)
		elif light is OmniLight3D:
			var omni := light as OmniLight3D
			portee = omni.omni_range
			decroissance = omni.omni_attenuation
		else:
			return 0.0
		if d >= portee:
			return 0.0
		# Portée : fenêtre douce jusqu'à 0 au bout, et décroissance en 1/d^n.
		var nd := pow(d / portee, 4.0)
		force *= pow(maxf(1.0 - nd, 0.0), 2.0) * pow(maxf(d, 0.1), -decroissance)
	# Incidence sur le sol : une lumière rasante éclaire peu.
	force *= maxf(vers_lumiere.y, 0.0)
	if force <= 0.0001:
		return 0.0
	info["possible"] = true
	info["origin"] = origin
	var query := PhysicsRayQueryParameters3D.create(origin, point, occluder_mask, _exclusions(light))
	return force if space.intersect_ray(query).is_empty() else 0.0


## Part (0 à 1) de la demi-sphère au-dessus de `point` qui n'est pas couverte
## par un dessous de meuble (surface tournée vers le bas). Un rayon qui
## touche un mur compte comme ouvert si ce bout de mur est à découvert.
func _ouverture(renvoi: RenvoiPiece, point: Vector3, space: PhysicsDirectSpaceState3D) -> float:
	if renvoi.get_force() <= 0.0:
		return 0.0
	var dirs := renvoi.get_directions()
	var couverts := 0
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = occluder_mask
	query.exclude = _exclusions(renvoi)
	query.from = point
	for dir in dirs:
		query.from = point
		query.to = point + dir * renvoi.portee
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		if n.y < -0.3:
			couverts += 1
			continue
		# Un mur ou un côté de meuble ne renvoie la lumière que s'il est
		# lui-même à découvert (le fond d'un bureau, sous le plateau, non).
		var depart: Vector3 = hit.position + n * 0.01
		query.from = depart
		query.to = depart + Vector3.UP * renvoi.portee
		var dessus := space.intersect_ray(query)
		if not dessus.is_empty() and (dessus.normal as Vector3).y < -0.3:
			couverts += 1
	return 1.0 - float(couverts) / dirs.size()


func _exclusions(light: Node3D) -> Array[RID]:
	if _exclude_by_light.has(light):
		return _exclude_by_light[light]
	var ex: Array[RID] = _exclude.duplicate()
	for corps in light.get_meta(&"capteur_ignore", []):
		if corps is CollisionObject3D:
			ex.append((corps as CollisionObject3D).get_rid())
	var n := light.get_parent()
	while n:
		if n is CollisionObject3D:
			ex.append((n as CollisionObject3D).get_rid())
			break
		n = n.get_parent()
	_exclude_by_light[light] = ex
	return ex


func _update_debug_mesh() -> void:
	if _debug_mesh == null:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, 0.02, size)
	_debug_mesh.mesh = mesh
	_debug_mesh.position = Vector3(0, sample_height, 0)
