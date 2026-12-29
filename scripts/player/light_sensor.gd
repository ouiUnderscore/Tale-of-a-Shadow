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
## Distance max de la surface cherchée sous l'ombre (voir get_light_level).
@export var portee_sol: float = 20.0
## Masque des obstacles qui bloquent la lumière : le décor (couche 1) et les
## hôtes (couche 7) : se cacher dans l'ombre projetée d'un hôte protège.
@export_flags_3d_physics var occluder_mask: int = 1 | (1 << 6)
## Affiche la boîte du capteur (bascule avec la lumière de debug).
@export var show_debug: bool = false:
	set(value):
		show_debug = value
		if _debug_mesh:
			_debug_mesh.visible = value

## Normale de la surface où est posée l'ombre : le sol (haut), ou un mur
## quand elle y est plaquée. La boîte de mesure est dans le plan de cette
## surface, et l'incidence de chaque lumière est prise sur cette normale.
var normale := Vector3.UP

## Mesure en ligne (« s'étirer ») : la flaque étirée n'est plus qu'un trait
## au sol, dans cette direction. Les points mesurés sont alors sur ce trait
## (centre et deux bouts), pas aux coins de la boîte : une ombre fine suffit à
## la protéger. Vector3.ZERO = boîte normale.
var ligne := Vector3.ZERO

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
## Mesurée sur la surface sous l'ombre : en plein saut, ou débordant d'une
## marche, c'est la lumière visible en dessous qui compte, pas celle qui
## traverse l'air sans rien éclairer à l'écran (le coin de lampe au-dessus des
## tiroirs du bureau, qui faisait retomber la forme humaine en flaque).
func get_light_level() -> float:
	if not _au_sol():
		# Sur un mur : on mesure là où l'ombre est plaquée.
		var body := get_parent() as Node3D
		return measure_at(body.global_position if body else global_position)
	return measure_at(get_ground_point())


func _au_sol() -> bool:
	return normale.dot(Vector3.UP) > 0.999


## Point de la surface sous l'ombre (rayon vers le bas, sur ce qui la porte) ;
## sa position si rien n'est trouvé sous elle.
func get_ground_point() -> Vector3:
	var body := get_parent() as CollisionObject3D
	if body == null or not is_inside_tree():
		return global_position
	var depart := global_position + Vector3.UP * sample_height
	var query := PhysicsRayQueryParameters3D.create(depart, depart + Vector3.DOWN * portee_sol,
			body.collision_mask, _exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else global_position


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


## Lumière reçue en un seul point du sol. Pour l'image (BordBrule), jamais pour les dégâts.
func lumiere_en(position: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var total := 0.0
	for light in get_tree().get_nodes_in_group(LIGHT_GROUP):
		if light is Light3D:
			total += _light_at(light as Light3D, position + normale * sample_height, space)
	return total


## Nombre de points éclairés (0 à 5) si le capteur était posé en `pos` : un
## point compte quand la lumière y dépasse `seuil` (par défaut le seuil de
## brûlure de l'ombre ; la pénombre sans danger ne compte pas).
## Sert à choisir l'endroit le moins éclairé à la sortie d'un hôte.
func lit_count_at(pos: Vector3, extra_exclude: Array[RID] = [], seuil: float = 0.1) -> int:
	var lights := get_tree().get_nodes_in_group(LIGHT_GROUP)
	var space := get_world_3d().direct_space_state
	# Exclusions temporaires : le cache par lumière est mis de côté le temps
	# du calcul (il contient les exclusions sans `extra_exclude`).
	var saved := _exclude
	var saved_cache := _exclude_by_light
	_exclude = saved + extra_exclude
	_exclude_by_light = {}
	var count := 0
	for point in get_sample_points(pos):
		var v := 0.0
		for light in lights:
			if light is Light3D:
				v += _light_at(light as Light3D, point, space)
		count += int(v > seuil)
	_exclude = saved
	_exclude_by_light = saved_cache
	return count


## Centre + 4 coins de la boîte, en coordonnées globales. Au sol, la boîte
## reste alignée sur le monde (elle ne tourne pas avec la tache) ; sur un mur,
## elle est dans le plan du mur.
func get_sample_points(position: Variant = null) -> PackedVector3Array:
	var base: Vector3 = global_position if position == null else position
	var n := normale.normalized()
	var a := Vector3.RIGHT
	var b := Vector3.BACK
	if not _au_sol():
		a = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		b = n.cross(a).normalized()
	var c := base + n * sample_height
	var h := size * 0.5
	if ligne != Vector3.ZERO and _au_sol():
		var l := Vector3(ligne.x, 0.0, ligne.z).normalized() * h
		return PackedVector3Array([c, c + l, c - l])
	return PackedVector3Array([
		c,
		c + (a + b) * h, c + (-a + b) * h,
		c + (a - b) * h, c + (-a - b) * h,
	])


## Apport de `light` au sol en `position` s'il n'y avait aucun obstacle
## (0 hors de sa portée ou de son cône). Sert à trouver la lumière qui domine.
func apport_libre(light: Light3D, position: Vector3) -> float:
	return _force_libre(light, position + normale * sample_height, {})


## Vrai si `light` atteindrait le sol en `position` mais qu'un obstacle la
## cache : `position` est dans l'ombre portée de cet obstacle.
func dans_ombre_de(light: Light3D, position: Vector3) -> bool:
	var point := position + normale * sample_height
	var info := {}
	if _force_libre(light, point, info) <= 0.0001:
		return false
	var query := PhysicsRayQueryParameters3D.create(info.origin, point, occluder_mask, _exclusions(light))
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## L'obstacle qui cache `light` au sol en `position` : `collider`, `position` (où
## le rayon le touche) et `origine` (d'où part la lumière). Vide si rien ne la cache.
func ce_qui_cache(light: Light3D, position: Vector3) -> Dictionary:
	var point := position + normale * sample_height
	var info := {}
	if _force_libre(light, point, info) <= 0.0001:
		return {}
	var query := PhysicsRayQueryParameters3D.create(info.origin, point, occluder_mask, _exclusions(light))
	var touche := get_world_3d().direct_space_state.intersect_ray(query)
	if not touche.is_empty():
		touche["origine"] = info.origin
	return touche


## Lumière reçue en `point` (sol horizontal), obstacles compris. `info`
## reçoit `possible` (le point est à sa portée) et `origin` (départ du rayon).
func _light_at(light: Light3D, point: Vector3, space: PhysicsDirectSpaceState3D,
		info: Dictionary = {}) -> float:
	info["possible"] = false
	var force := _force_libre(light, point, info)
	if force <= 0.0001:
		return 0.0
	info["possible"] = true
	var query := PhysicsRayQueryParameters3D.create(info.origin, point, occluder_mask, _exclusions(light))
	return force if space.intersect_ray(query).is_empty() else 0.0


## Force de `light` en `point` sans tenir compte des obstacles ; `info`
## reçoit `origin` (départ du rayon vers le point).
func _force_libre(light: Light3D, point: Vector3, info: Dictionary) -> float:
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
	# Incidence sur la surface (sol ou mur) : une lumière rasante éclaire peu.
	force *= maxf(vers_lumiere.dot(normale), 0.0)
	info["origin"] = origin
	return force


func _exclusions(light: Light3D) -> Array[RID]:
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
