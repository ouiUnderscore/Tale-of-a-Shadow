extends Node3D
## Jaillir d'un robinet : le bout du tuyau (tuyau_refonte.gd). Un bras d'encre
## sort du bec, ouvre le mitigeur (scripts/pieces/bras_robinet.gd), et l'eau
## chasse le reste de l'ombre dans le bac. Repris de l'ancienne cuisine, sorti
## d'elle pour servir à n'importe quel évier.
##     var r := Robinet.new() ; add_child(r)
##     r.poser(bec, poignée, bonde)
##     await r.jaillir(ombre)

const BRAS := preload("res://scripts/pieces/bras_robinet.gd")

## Avant que le bras sorte : le blanc du tuyau se lève.
@export var delai := 0.5
## dB, l'eau qui coule, tant que le robinet est ouvert.
@export var volume_eau := -2.0

## L'ombre est dans le bac, la caméra revient au joueur.
signal chassee

var ouvert := false
var eau: GPUParticles3D
var _bec: Vector3
var _bonde: Vector3
var _poignee: Node3D
var _coule: BoucleSon


func poser(bec: Node3D, poignee: Node3D, bonde: MeshInstance3D) -> void:
	_bec = bec.global_position
	_poignee = poignee
	_bonde = Piece.centre(bonde)
	_preparer_eau(_bec.y - _bonde.y)
	_coule = BoucleSon.creer("ambiance/robinet_coule", self, volume_eau, 2.0)   # s'efface loin de l'évier
	_coule.global_position = _bec
	_coule.monte = 0.6                 # sous le bruit de la poignée, puis à sa place


## Déjà ouvert, sans le montrer (la pièce recommencée).
func ouvrir() -> void:
	ouvert = true
	_poignee.rotation.y += PI / 2.0
	eau.emitting = true
	_coule.cible = 1.0


func jaillir(ombre: ShadowController) -> void:
	ouvert = true
	ombre.visible = false
	ombre.bloquer_commandes(delai + BRAS.DUREE + 6.0)
	_reperes_joueur(ombre, false)
	var cam := get_viewport().get_camera_3d()
	var cin: Cinematique = null
	if cam:
		cin = Cinematique.new()
		cin.name = "CinematiqueRobinet"
		add_child(cin)
		cin.demarrer(cam)
		var vise := _bec + Vector3(0.0, -0.09, 0.0)
		cin.couper(vise + Vector3(-0.4, 0.1, 0.55), vise)
		cin.plan(vise + Vector3(-0.3, 0.06, 0.42), vise, delai + 2.2, 40.0)
	await get_tree().create_timer(delai, false, true).timeout
	var bras := BRAS.new()
	bras.name = "BrasRobinet"
	bras.poignee = _poignee
	bras.base = _bec
	add_child(bras)
	await bras.tourne
	Son.jouer(&"robinet", _bec, -4.0)
	if cin:
		cin.plan(_bonde + Vector3(-0.36, 0.6, 0.7), _bonde + Vector3(0.0, 0.24, 0.0), 0.6, 50.0)
	await bras.jaillit
	eau.emitting = true
	_coule.cible = 1.0
	_gicler()
	ombre.placer(_bec + Vector3.DOWN * 0.03, _bec + Vector3.BACK)
	ombre.velocity = Vector3(0.0, -0.6, 0.0)
	# Deux images : sa goutte de vol prend sa taille avant de se montrer.
	for i in 2:
		await get_tree().process_frame
	ombre.visible = true
	ombre.reset_physics_interpolation()
	if cin:
		await get_tree().create_timer(1.3, false, true).timeout
	chassee.emit()
	if cin:
		await cin.terminer(0.9)
	_reperes_joueur(ombre, true)
	ombre.debloquer_commandes()


## Le halo et la silhouette, qui montrent l'ombre à travers les meubles : de
## près, ils dessineraient une assiette sur le devant de l'évier. (Par calque :
## l'ombre règle elle-même leur visibilité à chaque image.)
func _reperes_joueur(ombre: ShadowController, montrer: bool) -> void:
	for nom in ["Halo", "Silhouette"]:
		(ombre.get_node(nom) as VisualInstance3D).layers = 1 if montrer else 0


## Des gouttes d'encre, avec l'eau.
func _gicler() -> void:
	var g := GPUParticles3D.new()
	g.name = "GiclureBec"
	g.emitting = false
	g.interpolate = false
	g.one_shot = true
	g.explosiveness = 0.85
	g.amount = 14
	g.lifetime = 0.6
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.DOWN
	m.spread = 35.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0.0, -9.8, 0.0)
	m.scale_min = 0.6
	m.scale_max = 1.2
	g.process_material = m
	var forme := SphereMesh.new()
	forme.radius = 0.008
	forme.height = 0.016
	forme.radial_segments = 8
	forme.rings = 4
	var encre := StandardMaterial3D.new()
	encre.albedo_color = Color(0.01, 0.01, 0.015)
	encre.roughness = 0.2
	forme.material = encre
	g.draw_pass_1 = forme
	add_child(g)
	g.global_position = _bec
	g.restart()
	g.finished.connect(g.queue_free)


## Le filet d'eau, du bec au fond du bac (`h` : la chute).
func _preparer_eau(h: float) -> void:
	eau = GPUParticles3D.new()
	eau.name = "EauRobinet"
	eau.amount = 90
	eau.emitting = false
	eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3.DOWN
	p.spread = 2.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.004
	eau.process_material = p
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.007, 0.06)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.16, 0.2, 0.3, 0.3)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	goutte.material = m
	eau.draw_pass_1 = goutte
	eau.visibility_aabb = AABB(Vector3(-0.1, -h - 0.1, -0.1), Vector3(0.2, h + 0.2, 0.2))
	eau.lifetime = (sqrt(1.0 + 2.0 * 9.8 * h) - 1.0) / 9.8
	add_child(eau)
	eau.global_position = _bec
