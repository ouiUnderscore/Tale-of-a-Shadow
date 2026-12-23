extends "res://scripts/pieces/salle_de_bain.gd"
## La salle de bain refaite (refonte du 23/12), à l'étage du hall. La buée est
## celle de l'ancienne pièce ; ce qui change est dans le décor
## (tools/blender/bain_refonte.py) et dans ce qui donne l'idée d'ouvrir l'eau :
## tout vient de la douche. Le rideau n'est qu'à moitié tiré ; on la voit
## goutter et fumer, et la fuite remontée depuis le hall sort de dessous. Par
## moments, une bouffée de vapeur part toucher le miroir : le reflet baisse,
## puis revient. C'est la solution, en petit. L'eau ouverte, un plan suit le
## reflet qui s'éteint et finit au lavabo, dont la bonde luit.
## Montée et branchée par salon_refonte.gd ; rien n'est noté dans Monde.

const POMME := Vector3(1.71, 1.86, -2.95)
const BONDE_LUEUR := Color(1.0, 0.8, 0.5)

## Une bouffée : tous les combien, et jusqu'où elle embue le miroir. En jeu, au
## plus fort, le reflet doit encore tuer qui le traverse (à 0,3, on passait). Au
## plan d'arrivée, les commandes sont bloquées : elle peut se voir davantage.
@export var periode_bouffee := 9.0
@export var buee_bouffee := 0.17
@export var buee_bouffee_plan := 0.45

var _etat := {}
var _bouffee: GPUParticles3D
var _attente := 4.0
var _souffle: Tween


func _init() -> void:
	baignoire_x = 1.25
	buee_indice = 0.0
	titre = "Salle de bain refaite"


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
	_preparer_bouffee()
	_preparer_gouttes_pommeau()
	_preparer_lueur_bonde()
	montrer(false)


func _sortir() -> void:
	Son.ambiance(&"", 0.0, 1.5)
	montrer(false)


func _entrer() -> void:
	montrer(true)
	super()


## Hors de la pièce, rien n'y éclaire ni n'y fume.
func montrer(oui: bool) -> void:
	for l in find_children("LUM_*", "Light3D", true, false):
		(l as Light3D).visible = oui
	for n in ["Vapeur", "Panache", "FiletsVapeur", "EauDouche", "Bouffee", "GouttesPommeau", "LueurBonde"]:
		(get_node(n) as Node3D).visible = oui


func _process(delta: float) -> void:
	super(delta)
	if not active or _ouverte():
		return
	_attente -= delta
	if _attente <= 0.0:
		souffler()


## Une bouffée quitte la douche, traverse la pièce et touche le miroir.
func souffler(force := buee_bouffee) -> void:
	_attente = periode_bouffee
	_bouffee.restart()
	if _souffle:
		_souffle.kill()
	_souffle = create_tween()
	_souffle.tween_interval(2.2)
	_souffle.tween_method(poser_buee, 0.0, force, 1.3).set_trans(Tween.TRANS_SINE)
	_souffle.tween_interval(0.5)
	_souffle.tween_method(poser_buee, force, 0.0, 2.6).set_trans(Tween.TRANS_SINE)


func ouvrir_douche() -> void:
	if _ouverte():
		return
	if _souffle:
		_souffle.kill()
	(get_node("GouttesPommeau") as GPUParticles3D).emitting = false
	super()
	_plan_buee()


## Plan d'entrée : la douche qui fume et goutte ; la bouffée part vers le
## miroir ; le reflet, au sol, baisse puis revient. Aucun mot.
func _plan_entree() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or ombre == null:
		return
	_noter("bain/plan_entree")
	ombre.bloquer_commandes(20.0)
	var cin := _cinematique()
	var ici := global_transform
	_attente = 30.0
	await _attendre(0.6)                     # le fondu d'arrivée
	cin.demarrer(cam)
	cin.couper(ici * Vector3(1.75, 1.35, -1.0), ici * Vector3(1.68, 1.45, -2.9))
	cin.plan(ici * Vector3(1.72, 1.3, -1.35), ici * Vector3(1.68, 1.35, -2.9), 2.6, 50.0)
	await _attendre(1.3)
	souffler(buee_bouffee_plan)
	await _attendre(1.5)
	cin.plan(ici * Vector3(1.75, 1.45, -0.45), ici * Vector3(4.2, 0.6, -1.85), 1.5, 62.0)
	await _attendre(5.4)
	await cin.terminer(1.2)
	_attente = periode_bouffee
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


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
	cin.couper(ici * Vector3(1.75, 1.45, -0.45), ici * Vector3(4.0, 0.55, -1.85))
	cin.plan(ici * Vector3(2.2, 1.4, -0.7), ici * Vector3(4.3, 0.65, -1.85), 4.8, 60.0)
	await _attendre(5.0)
	cin.plan(ici * Vector3(4.2, 1.42, -1.6), ici * Vector3(4.98, 0.8, -1.85), 1.9, 46.0)
	await _attendre(3.0)
	await cin.terminer(1.2)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


func _cinematique() -> Cinematique:
	var cin := Cinematique.new()
	cin.name = "CinematiqueBain"
	niveau.add_child(cin)
	return cin


func _attendre(d: float) -> Signal:
	return get_tree().create_timer(d).timeout


func _preparer_bouffee() -> void:
	_bouffee = _filets.duplicate() as GPUParticles3D
	_bouffee.name = "Bouffee"
	_bouffee.amount = 34
	_bouffee.lifetime = 5.0
	_bouffee.preprocess = 0.0
	_bouffee.one_shot = true
	_bouffee.explosiveness = 0.8
	_bouffee.amount_ratio = 1.0
	_bouffee.emitting = false
	var depart := POMME + Vector3(0.0, -0.25, 0.35)
	var vers := Vector3(5.0, 1.5, -1.85) - depart
	var p := _filets.process_material.duplicate() as ParticleProcessMaterial
	p.direction = vers.normalized()
	p.spread = 5.0
	p.initial_velocity_min = 1.05
	p.initial_velocity_max = 1.5
	p.damping_min = 0.12
	p.damping_max = 0.2
	p.gravity = Vector3.ZERO
	p.scale_min = 0.6
	p.scale_max = 1.0
	_bouffee.process_material = p
	_bouffee.visibility_aabb = AABB(Vector3(-1.5, -2.0, -1.5), Vector3(6.0, 3.5, 4.5))
	add_child(_bouffee)
	_bouffee.position = depart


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
