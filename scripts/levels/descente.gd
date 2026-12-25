extends Node3D
## La descente par la bonde (22/12 : elle remplace le niveau des
## canalisations, qui n'avait qu'un chemin). Une cinématique en vue
## subjective : la flaque rampe dans le tuyau, par poussées, la tête au ras
## de l'eau. Elle tourne la tête vers chaque ouverture : la lune, froide, un
## cul-de-sac ; la cuisine, chaude, avec le ronron du frigo. Le tuyau serre,
## puis remonte jusqu'au robinet de la cuisine (Entree_Evier, où la
## cinématique du robinet prend le relais). Le saut passe la descente.
##
## Tout est fabriqué ici : le tuyau (un maillage le long d'une courbe), ses
## ouvertures, la vue de la flaque (shaders/vision_flaque.gdshader). Les
## lumières n'éclairent que le tuyau, pour la mise en scène : il n'y a pas
## de jeu ici.

const SUIVANTE := "res://scenes/levels/cuisine.tscn"
const ENTREE := &"Entree_Evier"
const TUYAU := preload("res://shaders/tuyau_interieur.gdshader")
const VISION := preload("res://shaders/vision_flaque.gdshader")

@export var duree := 17.0
@export var rayon := 0.32
## Poussées de la flaque par seconde.
@export var frequence := 0.75
## Part de la vitesse qui va et vient avec les poussées (< 1 : on avance toujours).
@export var a_coups := 0.75

## Le trajet, de la bonde au robinet (m).
const POINTS := [
	Vector3(0, 0, 0), Vector3(0, -1.3, 0), Vector3(0.4, -2.0, -0.7), Vector3(0.4, -2.1, -3.0),
	Vector3(2.3, -2.2, -4.3), Vector3(4.6, -2.3, -4.5), Vector3(6.1, -2.5, -3.2),
	Vector3(6.7, -2.5, -1.2), Vector3(6.8, -1.2, -0.7), Vector3(6.8, 0.6, -0.7),
]
## Les ouvertures : (part du trajet, couleur, énergie, ce qu'on y entend).
const OUVERTURES := [
	[0.36, Color(0.55, 0.65, 1.0), 2.5, "ambiance/orage"],     # la lune : froide, un cul-de-sac
	[0.62, Color(1.0, 0.58, 0.28), 4.0, "ambiance/cuisine"],   # la cuisine : chaude
]
## Le tuyau serre entre ces deux parts du trajet.
const SERRE := Vector2(0.45, 0.56)

var _courbe := Curve3D.new()
var _longueur := 0.0
var _bas := PackedVector3Array()     # le bas du tuyau (là où coule l'eau), par point cuit
var _dist := PackedFloat32Array()    # distance de chaque point cuit depuis la bonde
var _cam: Camera3D
var _oeil: OmniLight3D
var _vision: ShaderMaterial
var _t := 0.0
var _phase_son := 0
var _fini := false


func _ready() -> void:
	_construire_courbe()
	_construire_tuyau()
	_construire_ouvertures()
	_construire_vue()
	Son.ambiance(&"glouglou", 0.0, 1.0)
	Son.musique(&"", 0.0, 1.0)
	_appliquer(0.0)


func _construire_courbe() -> void:
	for i in POINTS.size():
		var p: Vector3 = POINTS[i]
		var avant: Vector3 = POINTS[maxi(i - 1, 0)]
		var apres: Vector3 = POINTS[mini(i + 1, POINTS.size() - 1)]
		var t := (apres - avant) / 6.0
		_courbe.add_point(p, -t, t)
	_courbe.bake_interval = 0.05
	_longueur = _courbe.get_baked_length()
	# Le bas, transporté le long du tuyau et tiré vers le bas du monde.
	var pts := _courbe.get_baked_points()
	var d := 0.0
	for i in pts.size():
		if i > 0:
			d += pts[i].distance_to(pts[i - 1])
		_dist.append(d)
	_longueur = d
	var bas := Vector3(0, 0, 1)
	for i in pts.size():
		var tg := _tangente_i(pts, i)
		bas = (bas - tg * bas.dot(tg)).normalized()
		var vers_sol := Vector3.DOWN - tg * Vector3.DOWN.dot(tg)
		if vers_sol.length() > 0.2:
			bas = (bas + vers_sol.normalized() * 0.35).normalized()
		_bas.append(bas)


func _tangente_i(pts: PackedVector3Array, i: int) -> Vector3:
	var a := pts[maxi(i - 1, 0)]
	var b := pts[mini(i + 1, pts.size() - 1)]
	return (b - a).normalized()


## Le rayon à la distance `s` : les joints tous les 1,4 m, le passage serré.
func _rayon(s: float) -> float:
	var u := s / _longueur
	var serre := 0.0
	if u > SERRE.x and u < SERRE.y:
		serre = sin((u - SERRE.x) / (SERRE.y - SERRE.x) * PI)
	var joint := exp(-pow((fmod(s, 1.4) - 0.7) / 0.05, 2.0)) * 0.035
	return rayon * (1.0 - 0.5 * serre) + joint


func _repere(s: float) -> Array:
	var pts := _courbe.get_baked_points()
	s = clampf(s, 0.0, _longueur)
	var i := clampi(_dist.bsearch(s), 1, pts.size() - 1)
	var k := (s - _dist[i - 1]) / maxf(_dist[i] - _dist[i - 1], 1e-5)
	var p := pts[i - 1].lerp(pts[i], k)
	var bas := _bas[i - 1].slerp(_bas[i], k) if _bas[i - 1].dot(_bas[i]) < 0.9999 else _bas[i]
	return [p, _tangente_i(pts, i), bas.normalized()]


func _construire_tuyau() -> void:
	var tours := 28
	var pas := 0.08
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var n := int(_longueur / pas) + 1
	for i in n:
		var s := minf(i * pas, _longueur)
		var r := _repere(s)
		var p: Vector3 = r[0]
		var tg: Vector3 = r[1]
		var bas: Vector3 = r[2]
		var cote := tg.cross(bas).normalized()
		var ray := _rayon(s)
		for k in tours + 1:
			var v := float(k) / tours
			var a := (v - 0.5) * TAU
			var d := bas * cos(a) + cote * sin(a)
			sommets.append(p + d * ray)
			normales.append(-d)
			uvs.append(Vector2(s, v))
		if i > 0:
			var b0 := (i - 1) * (tours + 1)
			var b1 := i * (tours + 1)
			for k in tours:
				# Faces tournées vers l'intérieur (on les voit de dedans).
				indices.append_array([b0 + k, b0 + k + 1, b1 + k, b0 + k + 1, b1 + k + 1, b1 + k])
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = sommets
	tab[Mesh.ARRAY_NORMAL] = normales
	tab[Mesh.ARRAY_TEX_UV] = uvs
	tab[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	var mi := MeshInstance3D.new()
	mi.name = "Tuyau"
	mi.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = TUYAU
	mi.material_override = mat
	add_child(mi)


## Une ouverture en haut du tuyau : une grille qui brille, et la lumière qui
## en tombe dans la brume.
func _construire_ouvertures() -> void:
	for o in OUVERTURES:
		var s: float = o[0] * _longueur
		var r := _repere(s)
		var haut: Vector3 = -(r[2] as Vector3)
		var centre: Vector3 = (r[0] as Vector3) + haut * (_rayon(s) - 0.01)
		var disque := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = rayon * 0.6
		cyl.bottom_radius = rayon * 0.6
		cyl.height = 0.01
		disque.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = (o[1] as Color) * 1.6
		disque.material_override = mat
		add_child(disque)
		disque.global_position = centre
		disque.global_basis = Basis(Quaternion(Vector3.UP, haut))
		var spot := SpotLight3D.new()
		spot.light_color = o[1]
		spot.light_energy = o[2]
		spot.spot_range = 3.0
		spot.spot_angle = 35.0
		spot.light_volumetric_fog_energy = 2.0
		add_child(spot)
		spot.global_position = centre + haut * 0.05
		spot.look_at(r[0] as Vector3 - haut * 0.5, (r[1] as Vector3))
		# Ce qu'on entend par l'ouverture : la cuisine, ou l'orage dehors.
		Son.poser_boucle(o[3], self, centre, -4.0, 1.5)
	# La sortie : le robinet, tout en haut, et la cuisine allumée derrière.
	var fin := _repere(_longueur)
	var bout := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = rayon * 1.4
	sphere.height = rayon * 2.8
	bout.mesh = sphere
	var m2 := StandardMaterial3D.new()
	m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m2.albedo_color = Color(1.6, 1.4, 1.1)
	bout.material_override = m2
	add_child(bout)
	bout.global_position = (fin[0] as Vector3) + (fin[1] as Vector3) * 0.15
	var omni := OmniLight3D.new()
	omni.light_color = Color(1.0, 0.85, 0.65)
	omni.light_energy = 4.0
	omni.omni_range = 4.0
	add_child(omni)
	omni.global_position = fin[0] as Vector3


func _construire_vue() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.25, 0.35)
	env.ambient_light_energy = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_length = 8.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 78.0
	_cam.near = 0.02
	add_child(_cam)
	_cam.make_current()
	# Les yeux de l'ombre luisent : un peu de lumière froide devant elle.
	_oeil = OmniLight3D.new()
	_oeil.light_color = Color(0.5, 0.62, 1.0)
	_oeil.light_energy = 1.5
	_oeil.omni_range = 2.5
	_cam.add_child(_oeil)
	_oeil.position = Vector3(0, 0.05, -0.1)
	var calque := CanvasLayer.new()
	add_child(calque)
	var ecran := ColorRect.new()
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vision = ShaderMaterial.new()
	_vision.shader = VISION
	ecran.material = _vision
	calque.add_child(ecran)


func _process(delta: float) -> void:
	if _fini:
		return
	if Input.is_action_just_pressed(&"jump") and _t < duree - 1.2:
		_t = duree - 1.2
	_t += delta
	_appliquer(_t)
	if _t >= duree:
		_fini = true
		_finir()


func _finir() -> void:
	Monde.passer(scene_file_path, SUIVANTE, ENTREE, get_tree())


## Place la vue au temps `t` : l'avance par poussées, la tête qui se tend et
## roule, le regard tourné vers les ouvertures au passage.
func _appliquer(t: float) -> void:
	var w := TAU * frequence
	var u := clampf(t / duree + a_coups * sin(w * t) / (w * duree), 0.0, 1.0)
	# On s'arrête avant le bout du tuyau : la lumière du robinet emplit la vue.
	var s := u * (_longueur - 0.7)
	var poussee := 0.5 + 0.5 * cos(w * t)
	var cycle := int(floor(t * frequence))
	if cycle != _phase_son:
		_phase_son = cycle
		Son.jouer(&"glisse_flaque", null, -14.0, 0.15)
	var r := _repere(s)
	var p: Vector3 = r[0]
	var bas: Vector3 = r[2]
	var ray := _rayon(s)
	# Au ras de l'eau ; on se tend vers l'avant pendant la poussée.
	var pos := p + bas * ray * (0.55 - 0.12 * poussee)
	var devant := (_repere(s + 0.7)[0] as Vector3) - pos
	var regard := devant.normalized()
	for o in OUVERTURES:
		var k := exp(-pow((s - (o[0] as float) * _longueur) / 0.8, 2.0))
		regard = regard.lerp(-bas, k * 0.75).normalized()
	var haut := -bas
	# La tête roule et tangue un peu, au rythme des poussées.
	var roulis := sin(w * t * 0.5) * deg_to_rad(5.0)
	haut = haut.rotated(regard, roulis)
	if absf(regard.dot(haut)) > 0.98:
		haut = (r[1] as Vector3)
	_cam.global_position = pos
	_cam.look_at(pos + regard, haut)
	_cam.fov = 78.0 - 6.0 * poussee
	_vision.set_shader_parameter(&"poussee", poussee)
	_vision.set_shader_parameter(&"sortie", smoothstep(duree - 1.2, duree, t))
