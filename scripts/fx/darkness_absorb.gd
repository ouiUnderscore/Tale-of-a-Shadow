extends Node3D
## Effet "l'ombre absorbe l'obscurité alentour" (forme humanoïde).
##
## - Des volutes sombres naissent sur une sphère autour de l'ombre et sont
##   aspirées vers elle (accélération radiale négative).
## - Une petite lumière négative assombrit les alentours, comme si l'ombre
##   buvait la pénombre. Elle n'est PAS dans le groupe des lumières : elle
##   n'éclaire pas l'ombre et n'empêche pas la transformation.
## Intense pendant la transformation, discret et continu en forme humanoïde.

## Rayon d'où partent les volutes.
@export var radius: float = 2.6
## Proportion de volutes en forme humanoïde stable (0..1).
@export var idle_ratio: float = 0.25
## Assombrissement en forme humanoïde stable.
@export var idle_darkening: float = 0.08
## Assombrissement au pic de la transformation.
@export var burst_darkening: float = 0.6
## Lumière négative d'assombrissement. À couper dans une pièce déjà très
## sombre (la chambre, tonemap AgX) : la lumière négative y creuse des taches
## noires bordées de rouge sur les meubles.
@export var darkening_light: bool = true

var _particles: GPUParticles3D
var _light: OmniLight3D
var _last_morph: float = 0.0
var _burst: float = 0.0
## La part du pic demandée par `impulsion` : elle seule noircit le sol d'un coup.
var _force: float = 0.0

@onready var _body: Node = get_parent()


func _ready() -> void:
	# Taille du personnage (ShadowController.echelle) : tout l'effet suit.
	var e: float = _body.get(&"echelle") if _body and _body.get(&"echelle") != null else 1.0
	radius *= e
	_particles = GPUParticles3D.new()
	_particles.name = "Wisps"
	_particles.amount = 90
	_particles.lifetime = 0.9
	_particles.emitting = false
	_particles.local_coords = false
	_particles.visibility_aabb = AABB(Vector3(-4, -1, -4) * e, Vector3(8, 6, 8) * e)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	pm.emission_sphere_radius = radius
	pm.emission_shape_scale = Vector3(1.0, 0.55, 1.0)
	pm.emission_shape_offset = Vector3(0, 0.8, 0) * e
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3.ZERO
	pm.spread = 180.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.3 * e
	pm.radial_accel_min = -9.0 * e
	pm.radial_accel_max = -6.0 * e
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.02, 0.0))
	grad.set_color(1, Color(0.0, 0.0, 0.02, 0.0))
	grad.add_point(0.25, Color(0.01, 0.01, 0.03, 0.85))
	grad.add_point(0.8, Color(0.01, 0.01, 0.03, 0.6))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_particles.process_material = pm
	# Volute : quad face caméra, disque flou sombre.
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.5) * e
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_disc()
	quad.material = mat
	_particles.draw_pass_1 = quad
	add_child(_particles)

	_light = OmniLight3D.new()
	_light.name = "Darkening"
	_light.light_negative = true
	# Pas de reflet : sur l'encre brillante, il passait sous zéro et ressortait en
	# taches blanches. Le noir au sol n'en vient pas.
	_light.light_specular = 0.0
	_light.light_color = Color(1, 1, 1)
	_light.omni_range = radius * 0.7
	_light.omni_attenuation = 2.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.0, 0) * e
	_light.visible = false
	add_child(_light)


func _process(delta: float) -> void:
	var m: float = _body.get(&"morph") if _body else 0.0
	# Pic pendant la transformation (quand `morph` varie).
	var rate := absf(m - _last_morph) / maxf(delta, 0.0001)
	_last_morph = m
	_burst = maxf(_burst - delta * 2.5, clampf(rate * 0.6, 0.0, 1.0))
	_force = minf(_force, _burst)
	var strength := clampf(maxf(_burst, m * idle_ratio), 0.0, 1.0)
	_particles.emitting = strength > 0.01
	_particles.amount_ratio = maxf(strength, 0.01)
	# De près (Approche), ce noir ferait un disque dur à ses pieds.
	var pres: float = _body.vue_de_pres() if _body.has_method(&"vue_de_pres") else 0.0
	# Quand elle sort de sa flaque ou y rentre, pas de pic : il cachait la flaque et ses mains.
	_light.light_energy = idle_darkening * m * (1.0 - pres) + burst_darkening * _force
	_light.visible = darkening_light and _light.light_energy > 0.01


## Pic d'aspiration hors transformation (un morceau de soi qui revient) :
## à rappeler chaque image tant que dure l'effet, il retombe ensuite seul.
func impulsion(force: float = 1.0) -> void:
	_burst = maxf(_burst, clampf(force, 0.0, 1.0))
	_force = maxf(_force, clampf(force, 0.0, 1.0))


## Intensité actuelle de l'effet (0..1), pour les tests.
func get_strength() -> float:
	return _particles.amount_ratio if _particles.emitting else 0.0


func _soft_disc() -> ImageTexture:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - size / 2.0, y + 0.5 - size / 2.0).length() / (size / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)
