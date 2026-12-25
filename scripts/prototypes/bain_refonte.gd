extends "res://scripts/pieces/salle_de_bain.gd"
## La salle de bain refaite (refonte du 23/12), à l'étage du hall. La buée est
## celle de l'ancienne pièce ; ce qui change est dans le décor
## (tools/blender/bain_refonte.py) et dans ce qui donne l'idée d'ouvrir l'eau :
## tout vient de la douche. Le rideau n'est qu'à moitié tiré ; on la voit
## goutter et fumer, et la fuite remontée depuis le hall sort de dessous. Au
## bord de la baignoire, un petit miroir renvoie un rond de lune ; le raccord qui
## fuit le voile par moments, et le rond pâlit. Le grand miroir, lui, reste net :
## au joueur de faire le lien. L'eau ouverte, un plan suit le
## reflet qui s'éteint et finit au lavabo, dont la bonde luit.
## Montée et branchée par salon_refonte.gd ; rien n'est noté dans Monde.

const POMME := Vector3(1.71, 1.86, -2.95)
## Le raccord du tuyau, au pied de la baignoire : il lâche, la fuite en part.
const RACCORD := Vector3(1.92, 0.09, -2.41)
## Pâle sans plus : la lune tape droit dessus, un vrai blanc aurait l'air d'une lampe.
const BLANC_BUEE := Color(0.13, 0.14, 0.155)
## Le petit est loin de la caméra et peu éclairé : plus blanc, pour se voir.
const BLANC_PETIT := Color(0.62, 0.65, 0.7)
const BONDE_LUEUR := Color(1.0, 0.8, 0.5)

## D'où l'on voit à la fois le miroir et la tache de lumière au sol.
const OEIL_REFLET := Vector3(0.95, 1.55, -0.95)
const CIBLE_REFLET := Vector3(4.2, 0.72, -1.85)
const FOV_REFLET := 50.0

## Le petit miroir : tous les combien le raccord le voile, et ce que vaut alors
## son reflet. Net, il brûle, mais on le traverse ; voilé, il ne fait rien.
@export var periode_bouffee := 7.0
@export var petit_embue := 0.03
## Sans avoir ouvert l'eau, avant que la flaque pense au grand miroir (s).
@export var delai_pensee := 45.0

var eau := false
var _etat := {}
var _bouffee: GPUParticles3D
var _reflet_petit: Light3D
var _petit_net := 1.3
var _petit_verre: StandardMaterial3D

const RAYON_PETIT := 0.13
## Le rebord de la baignoire, à côté du petit miroir (depuis le milieu du verre).
const REBORD_MIROIR := Vector3(-0.225, -0.25, -0.065)
## En équilibre, une main vers le verre, l'autre pour se tenir (spirit_animator.gd).
const DESSINE := {
	"duree": 4.0,
	"cles": [
		{"t": 0.0, "lean": 0.05, "Spine": Vector3(0, 0, 0.12), "Head": Vector3(0.05, 0.45, 0.15), "UpperArm_L": Vector3(1.2, 0, -0.1), "Forearm_L": Vector3(0.7, 0, 0),
			"UpperArm_R": Vector3(0.3, 0, 1.3), "Forearm_R": Vector3(0.3, 0, 0), "Thigh_L": Vector3(0.25, 0, 0), "Shin_L": Vector3(-0.5, 0, 0)},
		{"t": 0.6, "lean": -0.04, "Spine": Vector3(0, 0, -0.1), "Head": Vector3(0.1, 0.5, 0.1), "UpperArm_L": Vector3(1.6, 0, -0.12), "Forearm_L": Vector3(0.1, 0, 0),
			"UpperArm_R": Vector3(0.2, 0, 1.1), "Forearm_R": Vector3(0.3, 0, 0), "Thigh_R": Vector3(0.15, 0, 0), "Shin_R": Vector3(-0.3, 0, 0)},
		{"t": 1.5, "lean": 0.03, "Spine": Vector3(0, 0, 0.06), "Head": Vector3(0.05, 0.5, 0.25), "UpperArm_L": Vector3(1.55, 0, -0.12), "Forearm_L": Vector3(0.15, 0, 0),
			"UpperArm_R": Vector3(0.3, 0, 1.35), "Forearm_R": Vector3(0.4, 0, 0), "Foot_": Vector3(-0.3, 0, 0)},
		{"t": 2.5, "lean": -0.03, "Spine": Vector3(0, 0, -0.08), "Head": Vector3(0.0, 0.5, 0.05), "UpperArm_L": Vector3(1.4, 0, -0.12), "Forearm_L": Vector3(0.2, 0, 0),
			"UpperArm_R": Vector3(0.3, 0, 1.1), "Forearm_R": Vector3(0.4, 0, 0), "Foot_": Vector3(-0.3, 0, 0)},
		{"t": 4.0, "lean": 0.0},
	],
}
## Le voile du petit miroir, de 0 (net) à 1.
var petit_voile := 0.0
var _cycle := 0.0
var _pense := false
var _attente_pensee := 0.0
var _jet: GPUParticles3D
var _force_jet := 0.0


func _init() -> void:
	baignoire_x = 1.25
	buee_indice = 0.0
	titre = "Salle de bain refaite"
	musique = &"maison"


func _lire(cle: String) -> Variant:
	return _etat.get(cle, false)


func _noter(cle: String) -> void:
	_etat[cle] = true


func _preparer() -> void:
	super()
	# Des volutes plus légères : l'œil est plus fermé que dans l'ancienne pièce.
	var quad := (_filets.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	quad.albedo_color.a = 0.17
	# La vapeur monte de la pomme, par l'ouverture du rideau.
	_filets.position = POMME + Vector3(-0.05, -0.1, 0.25)
	(_filets.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(0.22, 0.12, 0.15)
	# Le robinet est au fond de la baignoire : on l'atteint de devant.
	if _mitigeur:
		(_mitigeur.get_child(0) as CollisionShape3D).position = Vector3(0.0, -0.3, 0.25)
	_eau.position = POMME
	(_eau.process_material as ParticleProcessMaterial).direction = Vector3(0.0, -1.0, 0.1)
	_preparer_petit_miroir()
	_preparer_bouffee()
	_preparer_gouttes_pommeau()
	_preparer_jet()
	_preparer_lueur_bonde()
	poser_eau(eau)
	montrer(false)
	# Le grand reflet vient de tuer : la flaque y repense, une fois revenue.
	ombre.died.connect(func():
		if active and to_local(ombre.global_position).x > 2.7:
			_attente_pensee = delai_pensee - 1.0)


func _sortir() -> void:
	montrer(false)


func _entrer() -> void:
	montrer(true)
	super()


## Hors de la pièce, rien n'y éclaire ni n'y fume.
func montrer(oui: bool) -> void:
	for l in find_children("LUM_*", "Light3D", true, false):
		(l as Light3D).visible = oui
	for n in ["Vapeur", "Panache", "FiletsVapeur", "EauDouche", "Bouffee", "GouttesPommeau", "LueurBonde", "JetRaccord"]:
		(get_node(n) as Node3D).visible = oui


## L'eau de la maison : coupée, la douche ne goutte ni ne fume, et son robinet
## ne donne rien.
func poser_eau(oui: bool) -> void:
	eau = oui
	if _jet == null or _ouverte():
		return
	(get_node("GouttesPommeau") as GPUParticles3D).emitting = oui
	vapeur_indice = 0.25 if oui else 0.0
	poser_vapeur(0.0)
	_activer_mitigeur(oui)


## À l'arrivée, le problème seulement : le grand reflet barre le passage, et
## derrière, la bonde luit.
func _plan_entree() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or ombre == null:
		return
	_noter("bain/plan_entree")
	ombre.bloquer_commandes(20.0)
	var cin := _cinematique()
	var ici := global_transform
	await _attendre(0.6)                     # le fondu d'arrivée
	cin.demarrer(cam)
	cin.fov = FOV_REFLET
	cin.couper(ici * OEIL_REFLET, ici * CIBLE_REFLET)
	cin.plan(ici * (OEIL_REFLET + Vector3(0.45, -0.1, -0.1)), ici * CIBLE_REFLET, 2.6, FOV_REFLET)
	await _attendre(2.4)
	cin.plan(ici * Vector3(4.6, 1.5, -1.8), ici * Vector3(4.97, 0.68, -1.85), 1.5, 40.0)
	await _attendre(2.2)
	await cin.terminer(1.0)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


func _process(delta: float) -> void:
	super(delta)
	if not active or not eau or _ouverte():
		return
	if _cycle == 0.0:
		_bouffee.restart()
	_cycle += delta
	poser_petit_voile(smoothstep(0.8, 1.6, _cycle) * (1.0 - smoothstep(4.0, 5.4, _cycle)))
	if _cycle >= periode_bouffee:
		_cycle = 0.0
	_attente_pensee += delta
	if not _pense and _attente_pensee > delai_pensee and not ombre.is_in_action() and not ombre.is_dead:
		_pense = true
		_penser()


## Le problème, le miroir et son rayon où l'on bute ; ou, l'eau ouverte, l'idée :
## la bonde, et où elle mène.
func _penser(dessin := &"miroir") -> void:
	ombre.bloquer_commandes(14.0)
	var bulle := PenseeDessin.new()
	bulle.name = "Pensee"
	add_child(bulle)
	await bulle.jouer(dessin, ombre)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


## Voile le petit miroir ; son rond de lune pâlit d'autant.
func poser_petit_voile(x: float) -> void:
	petit_voile = clampf(x, 0.0, 1.0)
	if _reflet_petit:
		_reflet_petit.light_energy = _petit_net * pow(petit_embue / _petit_net, petit_voile)
	_blanchir(_petit_verre, petit_voile, BLANC_PETIT)


## Le verre blanchit bien avant que le reflet s'éteigne : on doit voir que c'est
## la vapeur, sur le miroir, qui prend la lumière.
func poser_buee(x: float) -> void:
	super(x)
	_blanchir(_verre, buee)


func _blanchir(verre: StandardMaterial3D, x: float, blanc := BLANC_BUEE) -> void:
	if verre == null or _verre_net == null:
		return
	var voile := smoothstep(0.0, 0.4, x)
	verre.metallic = lerpf(_verre_net.metallic, 0.0, voile)
	verre.roughness = lerpf(_verre_net.roughness, 0.9, voile)
	verre.albedo_color = _verre_net.albedo_color.lerp(blanc, voile)


func _preparer_petit_miroir() -> void:
	_reflet_petit = find_child("LUM_Reflet_Petit", true, false) as Light3D
	_petit_net = _reflet_petit.light_energy
	var miroir := find_child("OBJ_Petit_Miroir", true, false) as MeshInstance3D
	_petit_verre = _verre_net.duplicate() as StandardMaterial3D
	miroir.set_surface_override_material(0, _petit_verre)
	# L'œil-de-bœuf se voit d'où la lune entre ; il n'éclaire pas par lui-même.
	var ciel := StandardMaterial3D.new()
	ciel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ciel.albedo_color = Color(0.72, 0.8, 1.0)
	(find_child("SET_Oeil_De_Boeuf", true, false) as MeshInstance3D).set_surface_override_material(0, ciel)


func ouvrir_douche() -> void:
	if _ouverte():
		return
	create_tween().tween_method(poser_petit_voile, petit_voile, 1.0, 1.0)
	(get_node("GouttesPommeau") as GPUParticles3D).emitting = false
	super()
	if ombre:
		ombre.ressentir(&"contente")
	_plan_buee()


## L'eau est ouverte : la vapeur gagne le miroir, le reflet s'éteint ; reste
## le lavabo, et la lueur de la cuisine dans sa bonde.
func _plan_buee() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or ombre == null:
		return
	ombre.bloquer_commandes(20.0)
	var cin := _cinematique()
	var ici := global_transform
	await _attendre(0.7)
	if not is_inside_tree():
		return
	cin.demarrer(cam)
	cin.fov = FOV_REFLET
	cin.couper(ici * OEIL_REFLET, ici * CIBLE_REFLET)
	cin.plan(ici * (OEIL_REFLET + Vector3(0.35, -0.05, -0.1)), ici * CIBLE_REFLET, 4.8, FOV_REFLET)
	await _attendre(5.0)
	await _dessiner_un_sourire(cin)
	cin.fov = 46.0
	cin.couper(ici * Vector3(3.9, 1.46, -1.5), ici * Vector3(4.98, 0.8, -1.85))
	cin.plan(ici * Vector3(4.2, 1.42, -1.6), ici * Vector3(4.98, 0.8, -1.85), 1.9, 46.0)
	await _attendre(3.0)
	await cin.terminer(1.2)
	if not is_instance_valid(ombre):
		return
	if PenseeAVenir.actives and not ombre.is_dead:
		await _penser(&"bonde")
	else:
		ombre.debloquer_commandes()


## Le petit miroir, au bord de la baignoire, est tout blanc de buée. Elle monte sur le
## rebord, en équilibre, à la hauteur du verre, et du bout du doigt y dessine un
## sourire. Il y reste.
func _dessiner_un_sourire(cin: Cinematique) -> void:
	if ombre.is_dead or ombre.form != ShadowController.Form.HUMAN:
		return
	var sourire := _poser_sourire()
	var ou := sourire.global_position
	var d_ou := ombre.global_position
	# Le temps d'un plan, elle n'est plus posée par la physique : le rebord est étroit.
	ombre.set_physics_process(false)
	var ici := ou + REBORD_MIROIR
	ombre.placer(ici, ici + Vector3(0.45, 0.0, 1.0))
	ombre.get_node(^"Spirit").jouer_poses(DESSINE)
	ombre.ressentir(&"curieuse", 5.0, ou)
	cin.sur_elle(ombre)
	cin.fov = 38.0
	cin.couper(ou + Vector3(-0.06, 0.05, 0.66), ou + Vector3(-0.09, -0.03, 0.0))
	cin.plan(ou + Vector3(-0.07, 0.03, 0.58), ou + Vector3(-0.08, -0.03, 0.0), 3.6, 38.0)
	var bras := BrasEncre.tendre(self, ombre, -1.0, sourire.global_transform * _doigt(0.0))
	bras.index = 1.0
	bras.agite = 0.05
	bras.gros = Vector2(0.008, 0.005)
	bras.paume = 0.45
	bras.part_vers = Vector3(0.7, 0.1, 0.35)
	bras.arrivee = Vector3(-0.5, -0.2, 0.6)
	await _attendre(0.25)
	bras.aller(1.0, 0.4)
	await _attendre(0.4)
	create_tween().tween_method(func(x: float) -> void:
		(sourire.material_override as ShaderMaterial).set_shader_parameter(&"avance", x)
		if is_instance_valid(bras):
			bras.cible = sourire.global_transform * _doigt(x), 0.0, 1.0, 1.7)
	await _attendre(1.75)
	bras.rentrer(0.25)
	# Et elle, contente d'elle.
	ombre.get_node(^"Spirit").arreter_action()
	ombre.ressentir(&"contente", 2.5)
	await _attendre(1.1)
	if is_instance_valid(ombre):
		ombre.placer(d_ou, ou)
		ombre.set_physics_process(true)


## Le dessin, sur le verre (caché tant qu'elle ne l'a pas fait).
func _poser_sourire(avance := 0.0) -> MeshInstance3D:
	var miroir := find_child("OBJ_Petit_Miroir", true, false) as MeshInstance3D
	var m := MeshInstance3D.new()
	m.name = "Sourire"
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * RAYON_PETIT * 2.0
	m.mesh = carre
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sourire_buee.gdshader")
	mat.set_shader_parameter(&"avance", avance)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	# Le verre regarde la pièce (+Z).
	m.global_transform = Transform3D(Basis.IDENTITY, centre(miroir) + Vector3(0.0, 0.0, 0.005))
	return m


## Où est le bout du doigt quand le dessin en est à `x` (sourire_buee.gdshader) : un
## œil, l'autre, puis la bouche.
func _doigt(x: float) -> Vector3:
	var oeil_g := Vector2(-0.3, 0.3)
	var oeil_d := Vector2(0.3, 0.3)
	var coin := Vector2(0.0, 0.12) + 0.58 * Vector2.from_angle(3.5)
	var p := oeil_g
	if x > 0.4:
		p = Vector2(0.0, 0.12) + 0.58 * Vector2.from_angle(lerpf(3.5, 5.93, (x - 0.4) / 0.6))
	elif x > 0.3:
		p = oeil_d.lerp(coin, (x - 0.3) / 0.1)
	elif x > 0.12:
		p = oeil_g.lerp(oeil_d, clampf((x - 0.12) / 0.08, 0.0, 1.0))
	# Entre deux traits, le doigt décolle du verre.
	var leve := 0.012 * float((x > 0.12 and x < 0.2) or (x > 0.3 and x < 0.4))
	return Vector3(p.x * RAYON_PETIT, p.y * RAYON_PETIT, 0.004 + leve)


func _cinematique() -> Cinematique:
	var cin := Cinematique.new()
	cin.name = "CinematiqueBain"
	niveau.add_child(cin)
	return cin


func _attendre(d: float) -> Signal:
	return get_tree().create_timer(d).timeout


## La vapeur du raccord : elle monte droit sur le petit miroir.
func _preparer_bouffee() -> void:
	_bouffee = _filets.duplicate() as GPUParticles3D
	_bouffee.name = "Bouffee"
	_bouffee.amount = 26
	var quad := _filets.draw_pass_1.duplicate() as QuadMesh
	quad.size = Vector2(0.3, 0.3)
	quad.material = quad.material.duplicate()
	(quad.material as StandardMaterial3D).albedo_color = Color(0.62, 0.65, 0.7, 0.2)
	_bouffee.draw_pass_1 = quad
	_bouffee.lifetime = 2.6
	_bouffee.preprocess = 0.0
	_bouffee.one_shot = true
	_bouffee.explosiveness = 0.35
	_bouffee.amount_ratio = 1.0
	_bouffee.emitting = false
	var p := _filets.process_material.duplicate() as ParticleProcessMaterial
	p.emission_box_extents = Vector3(0.04, 0.02, 0.02)
	p.direction = Vector3(0.05, 1.0, 0.03)
	p.spread = 8.0
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 0.65
	p.damping_min = 0.12
	p.damping_max = 0.2
	p.turbulence_influence_min = 0.01
	p.turbulence_influence_max = 0.04
	p.gravity = Vector3.ZERO
	p.scale_min = 0.6
	p.scale_max = 1.0
	_bouffee.process_material = p
	_bouffee.visibility_aabb = AABB(Vector3(-0.8, -0.3, -0.8), Vector3(1.6, 2.2, 1.6))
	add_child(_bouffee)
	_bouffee.position = RACCORD + Vector3(0.03, 0.05, 0.06)


## Avant qu'on ouvre l'eau, la pomme goutte.
func _preparer_gouttes_pommeau() -> void:
	var g := _eau.duplicate() as GPUParticles3D
	g.name = "GouttesPommeau"
	g.amount = 5
	g.lifetime = 0.58
	g.emitting = true
	var p := _eau.process_material.duplicate() as ParticleProcessMaterial
	p.direction = Vector3.DOWN
	p.spread = 0.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.1
	g.process_material = p
	add_child(g)
	g.position = POMME


## Le raccord qui a lâché : un jet en éventail quand il cède, puis un filet
## qui ne s'arrête plus. Rien tant que l'eau n'est pas venue.
func _preparer_jet() -> void:
	_jet = _eau.duplicate() as GPUParticles3D
	_jet.name = "JetRaccord"
	_jet.amount = 320
	# Des gouttes fines, étirées dans leur course.
	_jet.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.004, 0.03)
	var m := ((_eau.draw_pass_1 as QuadMesh).material as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.6, 0.68, 0.8, 0.4)
	goutte.material = m
	_jet.draw_pass_1 = goutte
	_jet.lifetime = 0.5
	_jet.emitting = false
	var p := _eau.process_material.duplicate() as ParticleProcessMaterial
	p.direction = Vector3(-0.15, 0.75, 1.0)
	p.spread = 24.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 2.3
	p.emission_sphere_radius = 0.012
	_jet.process_material = p
	add_child(_jet)
	_jet.position = RACCORD
	poser_jet(_force_jet)


## 0 : le raccord tient ; 1 : il vient de lâcher ; entre les deux, il pisse.
func poser_jet(force: float) -> void:
	_force_jet = force
	if _jet == null:
		return
	_jet.emitting = force > 0.0
	_jet.amount_ratio = clampf(force, 0.05, 1.0)
	var p := _jet.process_material as ParticleProcessMaterial
	p.initial_velocity_min = lerpf(0.3, 1.3, force)
	p.initial_velocity_max = lerpf(0.7, 2.3, force)


## La lampe de la cuisine, vue par la bonde : un point clair et un peu de
## buée au-dessus. Ce n'est pas une lumière : elle n'éclaire rien.
func _preparer_lueur_bonde() -> void:
	var bonde := find_child("Bonde", true, false) as Node3D
	var lueur := Node3D.new()
	lueur.name = "LueurBonde"
	add_child(lueur)
	lueur.global_position = bonde.global_position
	var disque := CylinderMesh.new()
	disque.top_radius = 0.022
	disque.bottom_radius = 0.022
	disque.height = 0.002
	var halo := QuadMesh.new()
	halo.size = Vector2(0.3, 0.3)
	for forme: PrimitiveMesh in [disque, halo]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = BONDE_LUEUR
		var v := MeshInstance3D.new()
		if forme == halo:
			# La même tache floue que la vapeur.
			m.albedo_texture = ((_filets.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_texture
			m.albedo_color.a = 0.16
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			v.position.y = 0.04
		forme.material = m
		v.mesh = forme
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lueur.add_child(v)
