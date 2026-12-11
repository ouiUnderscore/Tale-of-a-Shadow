extends Piece
## Pièce 4 : le jardin, le premier vrai dehors, sous l'orage.
##
## Décor : `assets/levels/jardin/jardin.glb` (Blender, `tools/blender/jardin.py`).
## On y arrive en glissant sous la porte de la cuisine (Entree_Cuisine).
##
## Une traînée de poussière lumineuse (le corps de l'enfant, emporté) file de
## la porte au portillon de la lisière : elle montre le chemin. Pure lueur,
## elle n'éclaire rien.
##
## Les éclairs viennent de l'est, de l'œil de la tempête au-dessus de la
## forêt : une lueur faible les annonce, puis deux éclats qui brûlent toute la
## pelouse. On la traverse d'abri en abri, dans l'ombre que chaque chose
## projette vers la maison (sacs de terreau, cabane, composteur, banc,
## clôture). La vigne de la pergola abrite la terrasse. Au bout, on se glisse
## sous le portillon : la forêt d'Émilie (ZONE_Sortie_Foret, flaque seulement).
##
## L'œil de la tempête est calme : près de la lisière la pluie faiblit, et
## passé la clôture les éclairs s'éteignent (la forêt est sous l'œil).
##
## Toutes les positions du script sont dans le repère de la pièce : dans la
## maison, le jardin est tourné (derrière l'aile, la porte de la cuisine).

const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")

@export_group("Éclairs")
@export var eclairs_actifs := true
## Temps entre deux orages d'éclairs, en secondes.
@export var periode_eclair := 6.5
## Suite (durée, niveau) : 0 noir, 1 lueur d'annonce (sans danger), 2 éclat.
@export var motif_eclair: Array[Vector2] = [
	Vector2(0.08, 1), Vector2(0.12, 0), Vector2(0.08, 1), Vector2(0.45, 0),
	Vector2(0.15, 2), Vector2(0.08, 0), Vector2(0.3, 2)]
## Énergie de la lueur d'annonce, en part de celle de l'éclat.
@export var part_annonce := 0.02
## Abscisse (repère de la pièce) de la clôture : au-delà, les éclairs faiblissent jusqu'à `x_calme`.
@export var x_lisiere := 27.6
@export var x_calme := 30.0

@export_group("Ciel et pluie")
@export var taille_ciel := Vector2(34.0, 16.0)
@export var centre_ciel := Vector3(24.0, 3.5, -10.0)
@export var pluie := true

@export_group("Traînée")
@export var trainee := true
## Le chemin de la poussière lumineuse, de la porte au portillon.
@export var chemin_trainee := PackedVector3Array([
	Vector3(16.05, -2.52, -4.2), Vector3(17.0, -2.48, -4.9), Vector3(17.95, -2.47, -5.8),
	Vector3(19.4, -2.45, -5.3), Vector3(21.5, -2.42, -4.9), Vector3(24.0, -2.42, -4.7),
	Vector3(26.2, -2.44, -4.6), Vector3(27.75, -2.5, -4.6)])
@export var couleur_trainee := Color(1.0, 0.82, 0.5)

var _eclair: DirectionalLight3D
var _energie_eclair := 3.0
var _t_eclair := 0.0
var _niveau := 0
var _ciel: ShaderMaterial
var _phase := 0.0


func _preparer() -> void:
	_poser_bord()
	_eclair = find_child("LUM_Eclair_Jardin", true, false) as DirectionalLight3D
	if _eclair:
		_energie_eclair = _eclair.light_energy
		_eclair.directional_shadow_max_distance = 30.0
		_eclair.visible = false
	_poser_ciel()
	if pluie:
		# Dehors seulement (x > 16) ; près de la lisière, elle faiblit.
		_poser_pluie("Pluie", Vector3(20.75, 3.0, -4.6), Vector3(4.65, 0.2, 4.0), 1900, 0.28)
		_poser_pluie("Pluie_Lisiere", Vector3(26.3, 3.0, -4.6), Vector3(1.6, 0.2, 4.0), 260, 0.18)
	_montrer_pluie(active)
	if trainee:
		_poser_trainee()


func _entrer() -> void:
	Son.ambiance(&"orage", -2.0, 1.5)
	_montrer_pluie(true)


func _sortir() -> void:
	# Vue de la cuisine (mur avant coupé), la pluie tomberait devant la maison.
	_montrer_pluie(false)
	if _eclair:
		_eclair.visible = false
	_niveau = 0


func _process(delta: float) -> void:
	_phase += delta * 0.05
	if _ciel:
		_ciel.set_shader_parameter(&"phase", _phase)
	if _eclair == null or not active:
		return
	var avant := _niveau
	if eclairs_actifs:
		_t_eclair = fmod(_t_eclair + delta, periode_eclair)
		_niveau = niveau_eclair(_t_eclair)
	else:
		_niveau = 0
	var calme := calme_a(to_local(ombre.global_position).x) if ombre else 1.0
	_eclair.visible = _niveau > 0 and calme > 0.0
	_eclair.light_energy = _energie_eclair * (1.0 if _niveau == 2 else part_annonce) * calme
	if _ciel:
		_ciel.set_shader_parameter(&"eclair", [0.0, 0.25, 1.0][_niveau] * calme)
		_ciel.set_shader_parameter(&"trait", 1.0 if _niveau == 2 and calme > 0.5 else 0.0)
	if _niveau == 2 and avant != 2 and _t_eclair < 0.9 and calme > 0.0:
		_ciel.set_shader_parameter(&"graine", randf() * 10.0)
		get_tree().create_timer(0.7).timeout.connect(Son.jouer.bind(&"tonnerre_loin", null, -3.0, 0.05))


## Niveau de l'éclair `t` secondes après le début d'un cycle :
## 0 noir, 1 lueur d'annonce, 2 éclat (mortel à découvert).
func niveau_eclair(t: float) -> int:
	var debut := 0.0
	for pas in motif_eclair:
		if t >= debut and t < debut + pas.x:
			return int(pas.y)
		debut += pas.x
	return 0


func _montrer_pluie(oui: bool) -> void:
	# Le ciel aussi : dans la maison, il se dresse dans le jardin latéral, devant
	# la caméra de l'escalier.
	var ciel := get_node_or_null("Ciel") as Node3D
	if ciel:
		ciel.visible = oui
	for nom in ["Pluie", "Pluie_Lisiere"]:
		var p := get_node_or_null(nom) as GPUParticles3D
		if p:
			p.visible = oui
			p.emitting = oui


## Force des éclairs selon l'abscisse : 1 dans le jardin, 0 sous l'œil.
func calme_a(x: float) -> float:
	return clampf((x_calme - x) / (x_calme - x_lisiere), 0.0, 1.0)


## Bord du jardin côté caméra : un mur invisible, qui ne fait pas d'ombre.
func _poser_bord() -> void:
	var bord := StaticBody3D.new()
	bord.name = "Bord_Camera"
	bord.collision_layer = PHYS_MONDE
	bord.collision_mask = 0
	var forme := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(13.0, 3.0, 0.1)
	forme.shape = b
	bord.add_child(forme)
	add_child(bord)
	bord.position = Vector3(21.7, -1.1, -2.55)


## Le ciel d'orage, l'œil de la tempête au-dessus de la forêt.
func _poser_ciel() -> void:
	var quad := QuadMesh.new()
	quad.size = taille_ciel
	_ciel = ShaderMaterial.new()
	_ciel.shader = TEMPETE
	_ciel.set_shader_parameter(&"taille", taille_ciel)
	_ciel.set_shader_parameter(&"intensite", 1.6)
	var oeil := Vector2(0.8, 0.7)
	var marque := find_child("Oeil_Tempete", true, false) as Node3D
	if marque:
		var m := to_local(marque.global_position)
		oeil = Vector2((m.x - centre_ciel.x) / taille_ciel.x + 0.5, (m.y - centre_ciel.y) / taille_ciel.y + 0.5)
	# La tempête s'éloigne au fil du voyage.
	oeil += Vector2(0.06, 0.04) * Monde.avancee()
	_ciel.set_shader_parameter(&"oeil", oeil)
	var ciel := MeshInstance3D.new()
	ciel.name = "Ciel"
	ciel.mesh = quad
	ciel.material_override = _ciel
	ciel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ciel)
	ciel.position = centre_ciel


func _poser_pluie(nom: String, pos: Vector3, etendue_pluie: Vector3, nombre: int, opacite: float) -> void:
	var p := GPUParticles3D.new()
	p.name = nom
	p.amount = nombre
	p.lifetime = 0.9
	p.visibility_aabb = AABB(-etendue_pluie - Vector3(1, 7, 1), etendue_pluie * 2.0 + Vector3(2, 9, 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = etendue_pluie
	pm.direction = Vector3(-0.15, -1.0, 0.0)
	pm.spread = 3.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(0, -4.0, 0)
	p.process_material = pm
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.008, 0.3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.68, 0.85, opacite)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	goutte.material = m
	p.draw_pass_1 = goutte
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = pos


## La traînée : un nuage de poussière par tronçon, qui dérive vers la lisière.
func _poser_trainee() -> void:
	var racine := Node3D.new()
	racine.name = "Trainee"
	add_child(racine)
	var grain := QuadMesh.new()
	grain.size = Vector2(0.025, 0.025)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = couleur_trainee * 2.5
	m.albedo_texture = _texture_grain()
	grain.material = m
	var fondu := Gradient.new()
	fondu.set_color(0, Color(1, 1, 1, 0))
	fondu.set_color(1, Color(1, 1, 1, 0))
	fondu.add_point(0.2, Color(1, 1, 1, 0.9))
	fondu.add_point(0.75, Color(1, 1, 1, 0.6))
	var rampe := GradientTexture1D.new()
	rampe.gradient = fondu
	for i in chemin_trainee.size() - 1:
		var a := chemin_trainee[i]
		var b := chemin_trainee[i + 1]
		var d := b - a
		var p := GPUParticles3D.new()
		p.name = "Troncon_%d" % i
		p.amount = maxi(int(d.length() * 26.0), 8)
		p.lifetime = 2.6
		p.preprocess = 3.0
		p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 2, 4)).merge(AABB(-d.abs() * 0.5 - Vector3.ONE * 0.3, d.abs() + Vector3.ONE * 0.6))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(d.length() * 0.5, 0.03, 0.07)
		var dir := d.normalized()
		pm.direction = Vector3(1, 0.15, 0)
		pm.spread = 25.0
		pm.initial_velocity_min = 0.06
		pm.initial_velocity_max = 0.18
		pm.gravity = Vector3(0, 0.015, 0)
		pm.scale_min = 0.5
		pm.scale_max = 1.4
		pm.color_ramp = rampe
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.4
		pm.turbulence_noise_scale = 3.0
		pm.turbulence_influence_min = 0.02
		pm.turbulence_influence_max = 0.06
		p.process_material = pm
		p.draw_pass_1 = grain
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(p)
		# Repère du tronçon : x le long du chemin (la dérive suit la traînée).
		var x := dir
		var z := x.cross(Vector3.UP).normalized()
		p.transform = Transform3D(Basis(x, z.cross(x).normalized(), z), (a + b) * 0.5)


static func _texture_grain() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t
