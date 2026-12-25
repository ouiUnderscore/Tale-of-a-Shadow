class_name EssaiPorte
extends Node3D
## Devant la porte d'entrée, une seule fois. La poussière du corps passe derrière
## la vitre : il est dehors, il faut sortir. La flaque veut la poignée, trop
## haute ; elle se hisse à la vanne de l'eau, qui cède sous son poids. C'est nous
## qui causons la fuite (le geste : bras_porte.gd).

const Bras := preload("res://scripts/prototypes/bras_porte.gd")
## Ce qui reste du perron quand la poussière est devant.
const VOILE := 0.12

var ombre: ShadowController
var perron: Light3D
var vitre: ShaderMaterial
var poignee: MeshInstance3D
var volant: Node3D
## Le milieu de la vitre, dans le monde.
var milieu := Vector3.ZERO

var _poussiere: Array[GPUParticles3D] = []
var _bras: Node3D


func jouer(cin: Cinematique) -> void:
	var perron0 := perron.light_energy
	var vitre0: float = vitre.get_shader_parameter(&"lueur")
	var voiler := func(v: float):
		perron.light_energy = perron0 * v
		vitre.set_shader_parameter(&"lueur", vitre0 * v)
	# Une tête, des épaules : c'est nous, en poussière.
	for f in [[Vector3(0.0, 0.1, 0.0), Vector3(0.105, 0.125, 0.004), 420], [Vector3(0.0, -0.17, 0.0), Vector3(0.24, 0.13, 0.004), 620]]:
		var p := poussiere(f[1], f[2])
		add_child(p)
		p.global_position = milieu + f[0]
		_poussiere.append(p)
	# D'abord la vitre : quelque chose de nous passe derrière.
	cin.plan(milieu + Vector3(-0.15, -0.35, 2.0), milieu + Vector3(0.0, -0.1, 0.0), 1.6, 42.0)
	await _attendre(0.9)
	for p in _poussiere:
		p.emitting = true
	create_tween().tween_method(voiler, 1.0, VOILE, 1.4).set_trans(Tween.TRANS_SINE)
	await _attendre(2.4)
	for p in _poussiere:
		p.emitting = false
	create_tween().tween_method(voiler, VOILE, 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	# Puis nous, en flaque : la poignée et la vanne dans la même image.
	var poignee_ici := poignee.global_transform * poignee.get_aabb().get_center()
	var sol := ombre.global_position
	var chute := Vector3(volant.global_position.x - 0.12, sol.y, volant.global_position.z + 0.38)
	var entre := Vector3((poignee_ici.x + volant.global_position.x) * 0.5, 0.52, (poignee_ici.z * 2.0 + sol.z) / 3.0)
	cin.plan(entre + Vector3(-0.35, 0.75, 2.3), entre, 1.1, 50.0)
	await _attendre(0.9)
	_reperes(false)
	_bras = Bras.new()
	_bras.name = "BrasPorte"
	_bras.base = sol + Vector3.UP * 0.01
	_bras.haut = poignee_ici + Vector3(0.0, 0.0, 0.03)
	_bras.volant = volant
	_bras.chute = chute + Vector3.UP * 0.03
	add_child(_bras)
	await _bras.decolle
	ombre.visible = false
	await _bras.tourne
	Son.jouer(&"robinet", volant.global_position, 0.0)
	cin.secouer(0.012, 0.3)
	await _bras.retombe
	ombre.global_position = chute
	ombre.velocity = Vector3.ZERO
	ombre.visible = true
	create_tween().tween_method(ombre._battre, 1.7, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _bras.fini
	_bras = null
	_reperes(true)
	voiler.call(1.0)


## De près, le halo du joueur dessinerait une assiette (voir robinet.gd).
func _reperes(montrer: bool) -> void:
	for nom in ["Halo", "Silhouette"]:
		(ombre.get_node(nom) as VisualInstance3D).layers = 1 if montrer else 0


func _attendre(d: float) -> Signal:
	return get_tree().create_timer(d).timeout


## La poussière du prologue (prologue_eclair.gd), retenue par la vitre. Sert aussi à la
## fin de la démo (fin_demo.gd).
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
	m.albedo_color = Color(1.4, 1.3, 1.6)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.013, 0.013)
	quad.material = m
	p.draw_pass_1 = quad
	return p
