class_name EssaiPorte
extends Node3D
## Devant la porte d'entrée, une seule fois. Le corps passe derrière la vitre, en
## poussière : il est dehors, il faut sortir. Elle veut la poignée, trop haute ; elle se
## pend à la vanne de l'eau, qui cède sous son poids. C'est nous qui causons la fuite (le
## geste : bras_porte.gd).

const Geste := preload("res://scripts/prototypes/bras_porte.gd")
const RAYON := preload("res://shaders/rayon_vitre.gdshader")
## Ce qui reste du perron quand le corps est devant ; la vitre et l'air luisent encore
## autour de lui, sinon on ne le verrait pas.
const VOILE := 0.12
const VOILE_VITRE := 0.9
const VOILE_AIR := 0.1
const FORCE_RAYON := 0.1
## L'échelle de l'enfant dans la vitre : on voit son visage et ses bras.
const ENFANT := 0.62
## Où elle se tient, depuis le milieu de la vitre (x, z) : assez loin pour la voir, au
## bord du rayon ; puis au pied de la porte. La première place dans le noir.
const RECUL: Array[Vector2] = [Vector2(-1.12, 1.7), Vector2(-1.25, 1.7), Vector2(-0.8, 1.2), Vector2(-1.0, 1.2), Vector2(-1.2, 1.2)]
const AU_PIED: Array[Vector2] = [Vector2(0.55, 0.5), Vector2(0.55, 0.42), Vector2(0.6, 0.3)]
## Au ras de la porte (z depuis le milieu de la vitre), le perron n'éclaire pas le sol :
## c'est par là qu'elle passe d'un côté à l'autre.
const LE_LONG := 0.55

var ombre: ShadowController
var perron: Light3D
var vitre: ShaderMaterial
var poignee: MeshInstance3D
var volant: Node3D
## Le milieu de la vitre, dans le monde.
var milieu := Vector3.ZERO

var _plein := 0.0
var _lueur := 0.0
var _voile := 0.0
var _rayon: ShaderMaterial
var _air: Node3D
var _grains: StandardMaterial3D
var _air_force := 0.0
var _vue: SubViewport             # l'enfant, dehors, tel que la vitre le voit
var _enfant: EnfantEndormi
var _porte_enfant: Node3D


func jouer(cin: Cinematique) -> void:
	_plein = perron.light_energy
	_lueur = vitre.get_shader_parameter(&"lueur")
	for n in _ses_reperes():
		n.set(&"layers", 0)
	_eclairer_l_air()
	create_tween().tween_method(_poser_l_air, 0.0, 1.0, 1.6)
	# Elle va d'elle-même à sa place : arrivée par la droite, elle y sautait d'un coup.
	var place := _place_sombre(RECUL)
	_glisser(place, clampf(_trajet(place).get_baked_length() / 0.9, 0.5, 2.5))
	await _la_vitre(cin)
	await _elle_le_voit(place, cin)
	await _vers_lui(place, cin)
	await _la_vanne(cin)
	_voiler(0.0)
	# Pendant le plan qui suit, le rayon s'efface et elle retrouve ses repères, hors de
	# l'image : cette scène-ci n'est déjà plus là.
	var t := _air.create_tween()
	t.tween_property(_rayon, "shader_parameter/force", 0.0, 1.3)
	t.parallel().tween_property(_grains, "albedo_color:a", 0.0, 1.3)
	for n in _ses_reperes():
		t.tween_callback(n.set.bind(&"layers", 1))
	t.tween_callback(_air.queue_free)


## D'abord la vitre : quelqu'un flotte derrière.
func _la_vitre(cin: Cinematique) -> void:
	cin.plan(milieu + Vector3(-0.42, -0.62, 1.95), milieu + Vector3(-0.02, -0.12, 0.0), 1.7, 42.0)
	_amener_l_enfant()
	await _attendre(0.75)
	vitre.set_shader_parameter(&"defait", 0.0)
	var t := create_tween().set_parallel()
	t.tween_method(func(x: float): vitre.set_shader_parameter(&"corps", x), 0.0, 1.0, 1.2)
	t.tween_method(_porter_l_enfant, 0.0, 0.5, 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(_voiler, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	t.chain().tween_method(_porter_l_enfant, 0.5, 0.54, 3.0)
	await _attendre(1.95)


## Son visage : elle sort de sa flaque, les yeux levés vers lui.
func _elle_le_voit(ici: Vector3, cin: Cinematique) -> void:
	ombre.placer(ici, milieu)
	ombre.humeur.montrer(&"curieuse", 3.0, milieu)
	ombre.set_form(ShadowController.Form.HUMAN)
	var vers := ((milieu - ici) * Vector3(1, 0, 1)).normalized()
	var oeil := ici + vers.rotated(Vector3.UP, 0.75) * 0.78 + Vector3.UP * 0.1
	cin.fov = 36.0
	cin.couper(oeil, ici + Vector3.UP * 0.14)
	cin.plan(oeil.lerp(ici, 0.12) + Vector3.UP * 0.02, ici + Vector3.UP * 0.175, 1.7, 35.0)
	await _attendre(1.65)


## Contre-champ : toute petite sous la vitre, elle tend la main vers lui. Il s'en va ; la
## main reste un instant, puis retombe.
func _vers_lui(ici: Vector3, cin: Cinematique) -> void:
	var vers := ((milieu - ici) * Vector3(1, 0, 1)).normalized()
	var cote := vers.cross(Vector3.UP)
	ombre.humeur.montrer(&"elan", 9.0, milieu, true)
	var oeil := ici - vers * 1.05 + cote * 0.5 + Vector3.UP * 0.1
	var regard := ici + vers * 1.0 + Vector3.UP * 0.58
	cin.fov = 47.0
	cin.couper(oeil, regard)
	cin.plan(oeil + vers * 0.14, regard + Vector3.UP * 0.02, 3.6, 45.5)
	await _attendre(0.3)
	var but := ici.lerp(milieu, 0.38)
	var bras := BrasEncre.tendre(self, ombre, 1.0, but)
	bras.arrivee = (ici - milieu).normalized() * 0.9      # la paume vers lui
	bras.part_vers = cote * 0.3 + Vector3.UP * 0.5
	bras.gros = Vector2(0.017, 0.01)
	bras.paume = 0.95
	bras.aller(1.0, 0.8)
	await _attendre(1.15)
	# Le vent le défait, grain par grain.
	var t := create_tween().set_parallel()
	t.tween_method(func(x: float): vitre.set_shader_parameter(&"defait", x), 0.0, 1.0, 1.7)
	t.tween_method(_porter_l_enfant, 0.54, 1.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_enfant, "emporte", 1.0, 1.5)
	t.tween_method(_voiler, 1.0, 0.0, 1.7).set_trans(Tween.TRANS_SINE)
	# Encore un peu plus loin… trop tard.
	bras.create_tween().tween_property(bras, "cible", ici.lerp(milieu, 0.47), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _attendre(0.75)
	ombre.humeur.montrer(&"triste", 2.0, milieu, true)
	bras.create_tween().tween_property(bras, "cible", ici + vers * 0.2 + cote * 0.08 + Vector3.UP * 0.05, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _attendre(0.65)
	bras.rentrer(0.4)
	await _attendre(0.5)
	vitre.set_shader_parameter(&"corps", 0.0)
	vitre.set_shader_parameter(&"enfant", null)
	_vue.queue_free()


## La poignée, la vanne et elle dans la même image.
func _la_vanne(cin: Cinematique) -> void:
	var sol := _place_sombre(AU_PIED)
	var poignee_ici := poignee.global_transform * poignee.get_aabb().get_center()
	var chute := Vector3(volant.global_position.x - 0.1, sol.y, volant.global_position.z + 0.4)
	var entre := Vector3((poignee_ici.x + volant.global_position.x) * 0.5, 0.0, volant.global_position.z)
	ombre.placer(sol, poignee_ici)
	var geste := Geste.new()
	geste.name = "GestePorte"
	geste.ombre = ombre
	geste.haut = poignee_ici + Vector3(0.0, 0.0, 0.03)
	geste.volant = volant
	geste.chute = chute
	add_child(geste)
	cin.fov = 40.0
	cin.couper(entre + Vector3(0.52, 0.3, 1.85), entre + Vector3(0.0, 0.5, 0.0))
	cin.plan(entre + Vector3(0.5, 0.32, 1.7), entre + Vector3(0.0, 0.52, 0.0), 3.4, 40.0)
	await _attendre(Geste.HISSE)
	# Elle décolle : on monte avec elle.
	cin.plan(entre + Vector3(0.52, 0.5, 1.45), entre + Vector3(0.02, 0.62, 0.0), 1.1, 40.0)
	await geste.tourne
	Son.jouer(&"robinet", volant.global_position, 0.0)
	cin.secouer(0.012, 0.3)
	cin.plan(entre + Vector3(0.48, 0.34, 1.35), chute + Vector3(-0.03, 0.2, 0.0), 0.55, 39.0)
	await geste.fini


## Le vrai enfant du prologue, endormi dans son pyjama de renard : une silhouette sombre à
## oreilles passait pour le reflet de l'ombre. La vitre montre son image, prise à part.
func _amener_l_enfant() -> void:
	_vue = SubViewport.new()
	_vue.name = "Dehors"
	_vue.size = Vector2i(396, 420)
	_vue.own_world_3d = true
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vue)
	_porte_enfant = Node3D.new()
	_vue.add_child(_porte_enfant)
	_enfant = EnfantEndormi.new()
	_porte_enfant.add_child(_enfant)
	# Son milieu au centre, le visage vers nous.
	_enfant.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * ENFANT), Vector3(0.0, -0.95 * ENFANT, 0.0))
	_enfant.poser(&"souleve", 0.0)
	_enfant.flotte = 1.0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.7
	cam.position = Vector3(0.0, 0.0, 2.0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.GREEN      # un fond vert : la vitre l'enlève (verre_martele)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.58, 0.95)
	env.ambient_light_energy = 0.4
	cam.environment = env
	_vue.add_child(cam)
	# La lampe du perron, au-dessus de lui, et l'éclat de la tempête derrière.
	for l: Array in [[Vector3(-0.35, -1.0, -0.75), Color(1.0, 0.86, 0.68), 0.55], [Vector3(-0.8, 0.2, 0.9), Color(0.6, 0.5, 1.0), 0.5]]:
		var d := DirectionalLight3D.new()
		d.light_color = l[1]
		d.light_energy = l[2]
		_vue.add_child(d)
		d.basis = Basis.looking_at((l[0] as Vector3).normalized())
	_porter_l_enfant(0.0)
	vitre.set_shader_parameter(&"enfant", _vue.get_texture())


## Le vent le porte, couché, de gauche (0) à droite (1), la tête la première.
func _porter_l_enfant(x: float) -> void:
	_porte_enfant.position = Vector3(lerpf(-0.52, 0.9, x), lerpf(-0.12, 0.08, x), 0.0)
	_porte_enfant.rotation.z = -lerpf(1.15, 0.65, x)


## 0 : le perron en plein ; 1 : le corps devant.
func _voiler(x: float) -> void:
	_voile = x
	perron.light_energy = _plein * lerpf(1.0, VOILE, x)
	vitre.set_shader_parameter(&"lueur", _lueur * lerpf(1.0, VOILE_VITRE, x))
	_poser_l_air(_air_force)


func _poser_l_air(force: float) -> void:
	_air_force = force
	var f := force * lerpf(1.0, VOILE_AIR, _voile)
	_rayon.set_shader_parameter(&"force", FORCE_RAYON * f)
	_grains.albedo_color.a = 0.75 * f


## Le rayon du perron dans l'air, et la poussière de la maison qui y flotte.
func _eclairer_l_air() -> void:
	_air = Node3D.new()
	_air.name = "RayonPerron"
	get_parent().add_child(_air)
	_air.global_transform = Transform3D.IDENTITY
	var lampe := perron.global_position
	var plan := milieu.z - 0.04
	_rayon = ShaderMaterial.new()
	_rayon.shader = RAYON
	_rayon.set_shader_parameter(&"lampe", lampe)
	_rayon.set_shader_parameter(&"vitre", Vector4(milieu.x - 0.33, milieu.y - 0.35, milieu.x + 0.33, milieu.y + 0.35))
	_rayon.set_shader_parameter(&"plan", plan)
	var boite := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(4.6, 1.95, 4.4)
	boite.mesh = b
	boite.material_override = _rayon
	boite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air.add_child(boite)
	boite.global_position = Vector3(milieu.x, 0.98, plan + 2.2)
	# Des grains, au milieu du rayon seulement : ailleurs, rien ne les éclairerait.
	var axe := (milieu - lampe).normalized()
	var p := GPUParticles3D.new()
	p.amount = 110
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-1, -1, -1.5), Vector3(2, 2, 3))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.3, 0.26, 0.85)
	pm.direction = Vector3(0.3, 1.0, 0.2)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.004
	pm.initial_velocity_max = 0.03
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color.WHITE)
	g.add_point(0.7, Color.WHITE)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := _grain(0.0085)
	_grains = quad.material
	_grains.albedo_color = Color(1.0, 0.8, 0.52, 0.0)
	p.draw_pass_1 = quad
	_air.add_child(p)
	p.global_transform = Transform3D(Basis.looking_at(-axe), milieu + axe * 0.95)


## Hors de la lumière du perron (la vraie, pas voilée), à une des places `ou` [x, z] devant la porte.
func _place_sombre(ou: Array) -> Vector3:
	var capteur := ombre.get_node(^"LightSensor") as LightSensor
	var voilee := perron.light_energy
	perron.light_energy = _plein
	var choix := ombre.global_position
	for d: Vector2 in ou:
		var p := Vector3(milieu.x + d.x, milieu.y - 1.54, milieu.z + d.y)
		if capteur.measure_at(p) < ombre.seuil_brulure * 0.5:
			choix = p
			break
	perron.light_energy = voilee
	return choix


## D'où elle est jusqu'à `ou`, par le noir au ras de la porte, en arrondissant.
func _trajet(ou: Vector3) -> Curve3D:
	var ici := ombre.global_position * Vector3(1, 0, 1)
	var z := milieu.z + LE_LONG
	var points: Array[Vector3] = [ici]
	var etapes := [Vector3(ici.x, 0.0, z), Vector3(ou.x, 0.0, z)] if absf(ou.x - ici.x) > 0.3 else []
	for p: Vector3 in etapes + [ou * Vector3(1, 0, 1)]:
		if p.distance_to(points[-1]) > 0.01:
			points.append(p)
	var c := Curve3D.new()
	for i in points.size():
		var avant := points[maxi(i - 1, 0)]
		var apres := points[mini(i + 1, points.size() - 1)]
		if i == 0 or i == points.size() - 1:
			c.add_point(points[i])
			continue
		# Un virage : on quitte le coin de 15 cm au plus, de part et d'autre.
		var a := points[i].move_toward(avant, minf(0.15, points[i].distance_to(avant) * 0.5))
		var b := points[i].move_toward(apres, minf(0.15, points[i].distance_to(apres) * 0.5))
		c.add_point(a, Vector3.ZERO, (points[i] - a) * 0.6)
		c.add_point(b, (points[i] - b) * 0.6)
	return c


## La flaque glisse seule jusqu'à `ou`, tournée vers où elle va. La hauteur reste à la
## physique : prise en plein saut, elle retombe en chemin.
func _glisser(ou: Vector3, duree: float) -> void:
	var c := _trajet(ou)
	var long := c.get_baked_length()
	if long < 0.02:
		return
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(x: float) -> void:
		var p := c.sample_baked(x * long)
		var q := c.sample_baked(minf(x * long + 0.05, long))
		p.y = ombre.global_position.y
		var chute := ombre.velocity.y
		ombre.placer(p, Vector3(q.x, p.y, q.z))
		ombre.velocity.y = chute, 0.0, 1.0, duree).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## De près, le halo du joueur dessinerait une assiette (voir robinet.gd), et l'encre
## qu'elle boit debout, une boule noire autour d'elle.
func _ses_reperes() -> Array[Node]:
	return [ombre.get_node(^"Halo"), ombre.get_node(^"Silhouette")] + ombre.get_node(^"Absorb").find_children("*", "VisualInstance3D", true, false)


func _attendre(d: float) -> Signal:
	return get_tree().create_timer(d).timeout


## La poussière du corps (prologue_eclair.gd), pour la fin de la démo (fin_demo.gd).
static func poussiere(etendue: Vector3, combien: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "PoussiereCorps"
	p.amount = combien
	p.lifetime = 1.8
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-1, -1, -0.5), Vector3(2, 2, 1))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.0
	pm.emission_shape_scale = etendue
	pm.direction = Vector3(0.5, 0.8, 0.0)
	pm.spread = 40.0
	pm.flatness = 1.0
	pm.initial_velocity_min = 0.005
	pm.initial_velocity_max = 0.035
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 1.0, 0.0))
	g.set_color(1, Color(0.6, 0.45, 1.0, 0.0))
	g.add_point(0.3, Color(0.95, 0.88, 1.0, 1.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := _grain(0.013)
	(quad.material as StandardMaterial3D).albedo_color = Color(1.4, 1.3, 1.6)
	p.draw_pass_1 = quad
	return p


## Un grain de poussière : un rond de lumière, de `cote` mètres.
static func _grain(cote: float) -> QuadMesh:
	var rond := GradientTexture2D.new()
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(1.0, 0.5)
	rond.width = 32
	rond.height = 32
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	rond.gradient = gr
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = rond
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * cote
	quad.material = m
	return quad
