extends Piece
## La salle de bain (sur le palier, au-dessus de la cuisine) : la buée.
## Conception : docs/maison_tutoriel.md (« Salle de bain : la buée »).
##
## Décor : `assets/levels/salle_de_bain/salle_de_bain.glb` (Blender,
## `tools/blender/salle_de_bain.py`). On arrive sous la porte du palier
## (Entree_Palier).
##
## - La lune entre par la fenêtre de toit, au-dessus de l'alcôve du lavabo,
##   et frappe le grand miroir du fond ; le miroir la renvoie en un rectangle
##   vif sur le sol, en travers de l'entrée de l'alcôve (LUM_Reflet_Miroir,
##   le symétrique de la lune par le miroir). Le meuble du lavabo en garde le
##   pied dans l'ombre. Un faible renvoi fait la pénombre ailleurs.
## - Le noir total est dans la baignoire, derrière le rideau tiré.
## - Le jeu : debout dans la baignoire, l'ombre ouvre l'eau chaude (E sur le
##   mitigeur). L'eau coule, la vapeur monte et remplit la pièce, le miroir
##   s'embue ; le reflet pâlit en continu (environ 5 s) jusqu'à la pénombre,
##   et le chemin de la bonde s'ouvre. La douche reste ouverte (Monde :
##   « bain/douche »).
## - La bonde mène à l'évier de la cuisine (les canalisations viendront).
## - Douche ouverte : des filets de vapeur montent au-dessus du rideau et
##   dérivent dans la pièce ; sur le miroir embué, des gouttes glissent et
##   essuient la buée. Des particules et un voile, sans collision ni ombre :
##   le capteur ne les voit pas, le jeu ne change pas.
## - Par la fenêtre de toit, la tempête : les nuages tournent autour de l'œil
##   (le disque d'où vient la lune), la pluie coule sur la vitre, un éclair
##   de temps en temps. Rien de cela n'éclaire la pièce : c'est la vitre seule.
## Aucun texte.

## Jour sous la porte du palier (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Énergie du reflet, miroir net (celle du décor) puis embué : la bande
## retombe dans la pénombre, sous le seuil de brûlure.
@export var energie_embuee := 0.05
## Le temps que la vapeur atteigne le miroir, puis celui de la buée.
@export var delai_vapeur := 1.0
@export var duree_buee := 5.0
## Avant d'ouvrir l'eau : un peu de vapeur s'échappe déjà de la baignoire
## (le robinet d'eau chaude goutte) et le miroir est à peine voilé. Visuel
## seulement : le reflet garde toute sa force.
@export var vapeur_indice := 0.25
@export var buee_indice := 0.18
## Durée du plan d'entrée (miroir, puis baignoire).
@export var duree_plan_entree := 7.5
## Volume de la cuisine entendue par la bonde du lavabo.
@export var volume_bonde_db := -16.0
## Densité de la vapeur, pièce pleine, et au-dessus de la baignoire.
@export var densite_vapeur := 0.25
@export var densite_panache := 0.8

@export_group("Tempête")
## Vitesse de rotation des nuages, force de la lueur, pluie sur la vitre.
@export var vitesse_nuages := 0.05
@export var lueur_tempete := 1.0
@export var pluie_vitre := 0.8
## Temps entre deux éclairs (au hasard entre les deux).
@export var eclair_min := 7.0
@export var eclair_max := 16.0
## Force du flash dans la vitre (1 : tout blanc).
@export var force_eclair := 0.18
@export_group("")

const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")
const GOUTTES := preload("res://shaders/gouttes_verre.gdshader")
## Où est la baignoire, dans la longueur (la refonte la décale).
var baignoire_x := 0.0
## Les filets de vapeur débordent par le haut du rideau (repère de la pièce) :
## centre et demi-taille de la boîte d'émission.
const FILETS_CENTRE := Vector3(0.9, 1.95, -2.35)
const FILETS_ETENDUE := Vector3(0.8, 0.12, 0.08)
## La vitre de la fenêtre de toit (1 m le long de la pente, 0,94 m de large) ;
## l'œil, côté haut de la pente, d'où la lune descend vers le miroir.
const TAILLE_VELUX := Vector2(1.04, 0.94)
const OEIL_VELUX := Vector2(0.3, 0.5)

## Où l'eau sort du pommeau, et le fond de la baignoire (repère de la pièce).
const POMMEAU := Vector3(0.17, 1.86, -2.82)
const FOND := 0.2

var _reflet: Light3D
var _energie_nette := 40.0
var _miroir: MeshInstance3D
var _verre_net: StandardMaterial3D
var _verre: StandardMaterial3D
var _mitigeur: Interactable
var _eau: GPUParticles3D
var _vapeur: FogVolume
var _brume: FogMaterial
var _panache: FogMaterial
var _tween: Tween
var _filets: GPUParticles3D
var _gouttes: ShaderMaterial
var _ciel: ShaderMaterial
var _phase := 0.0
var _prochain_eclair := 4.0
## Avancée de la buée, de 0 (miroir net) à 1 (embué).
var buee := 0.0


func _entrer() -> void:
	Son.ambiance(&"douche" if _ouverte() else &"maison_nuit", 0.0, 1.5)
	if not _ouverte() and not _lire("bain/plan_entree"):
		_plan_entree.call_deferred()


## Le plan d'entrée (22/12 : l'idée de l'eau chaude venait de nulle part) :
## le miroir et le reflet de la lune qui barre l'alcôve, puis la baignoire,
## d'où monte un filet de vapeur. Aucun mot : on relie la vapeur au miroir.
func _plan_entree() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or ombre == null:
		return
	_noter("bain/plan_entree")
	ombre.bloquer_commandes(duree_plan_entree)
	var cin := Cinematique.new()
	cin.name = "CinematiqueBain"
	niveau.add_child(cin)
	var attendre := func(d: float): return get_tree().create_timer(d).timeout
	await attendre.call(0.6)                     # le fondu d'arrivée
	cin.demarrer(cam)
	# Le miroir est sur le mur droit ; le reflet tombe à 45° sur le sol, à
	# l'entrée de l'alcôve : on cadre les deux.
	var ici := global_transform
	var miroir: Vector3 = ici.affine_inverse() * centre(_miroir) if _miroir else Vector3(5.19, 1.43, -1.85)
	var tache := Vector3(miroir.x - miroir.y, 0.0, miroir.z)
	var entre := (miroir + tache) * 0.5
	# Depuis l'axe de l'alcôve (comme sa caméra de jeu) : le miroir au fond,
	# la bande de lumière au sol devant.
	cin.couper(ici * Vector3(2.2, 1.2, -0.6), ici * (entre + Vector3(0.3, 0.2, 0.0)))
	cin.plan(ici * Vector3(2.6, 1.05, -0.9), ici * (entre + Vector3(0.4, 0.25, 0.0)), 2.4, 58.0)
	await attendre.call(2.6)
	cin.plan(ici * Vector3(2.4, 1.75, -0.4), ici * Vector3(0.7 + baignoire_x, 1.2, -2.5), 2.4, 48.0)
	await attendre.call(3.2)
	await cin.terminer(1.2)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Palier", true, false) as MeshInstance3D, jour_porte)
	separer_fantomes([find_child("LUM_Renvoi_Piece", true, false)])
	_reflet = find_child("LUM_Reflet_Miroir", true, false) as Light3D
	if _reflet:
		_energie_nette = _reflet.light_energy
	_preparer_miroir()
	_preparer_eau()
	_preparer_vapeur()
	_preparer_filets()
	_preparer_gouttes()
	_preparer_mitigeur()
	_preparer_tempete()
	var ouverte := _ouverte()
	_couler(ouverte)
	poser_buee(1.0 if ouverte else 0.0)
	poser_vapeur(1.0 if ouverte else 0.0)
	# Par la bonde du lavabo, on entend la cuisine, en bas.
	var bonde := find_child("Bonde", true, false) as Node3D
	if bonde:
		Son.poser_boucle("ambiance/cuisine", self, bonde.global_position, volume_bonde_db, 1.2)


## La tempête sur la vitre de la fenêtre de toit (à la place du ciel peint).
func _preparer_tempete() -> void:
	var vitre := find_child("SET_Velux_Vitre", true, false) as MeshInstance3D
	if vitre == null:
		return
	_ciel = ShaderMaterial.new()
	_ciel.shader = TEMPETE
	_ciel.set_shader_parameter(&"par_uv", true)
	_ciel.set_shader_parameter(&"taille", TAILLE_VELUX)
	_ciel.set_shader_parameter(&"oeil", OEIL_VELUX)
	_ciel.set_shader_parameter(&"intensite", lueur_tempete)
	_ciel.set_shader_parameter(&"pluie", pluie_vitre)
	vitre.material_override = _ciel


func _process(delta: float) -> void:
	if _ciel == null:
		return
	_phase += delta * vitesse_nuages
	_ciel.set_shader_parameter(&"phase", _phase)
	_prochain_eclair -= delta
	if _prochain_eclair <= 0.0:
		_prochain_eclair = randf_range(eclair_min, eclair_max)
		eclair()


## Un éclair dans la vitre : un trait de foudre, un flash qui retombe.
func eclair() -> void:
	_ciel.set_shader_parameter(&"graine", randf() * 10.0)
	var t := create_tween()
	t.tween_method(func(v: float): _ciel.set_shader_parameter(&"trait", v), 1.0, 0.0, 0.25)
	t.parallel().tween_method(func(v: float): _ciel.set_shader_parameter(&"eclair", v), force_eclair, 0.0, 0.6) \
			.set_ease(Tween.EASE_OUT)


## Vrai une fois l'eau chaude ouverte.
func _ouverte() -> bool:
	return bool(_lire("bain/douche"))


## Ce que le monde retient de la pièce (le prototype de la refonte garde le
## sien : il ne touche pas à la partie du joueur).
func _lire(cle: String) -> Variant:
	return Monde.lire(cle, false)


func _noter(cle: String) -> void:
	Monde.noter(cle, true)


## Le mitigeur : on l'atteint debout, du fond de la baignoire (la zone tient
## le bout de la baignoire, du fond au robinet).
func _preparer_mitigeur() -> void:
	var objet := find_child("OBJ_Mitigeur", true, false) as MeshInstance3D
	if objet == null:
		return
	var zone := Interactable.new()
	_mitigeur = zone
	zone.name = "Mitigeur"
	zone.prompt = "Ouvrir l'eau"
	zone.requires_human_form = true
	zone.prompt_height = 0.12
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.5, 0.7, 0.6)
	forme.shape = boite
	forme.position = Vector3(0.25, -0.3, 0.0)
	zone.add_child(forme)
	add_child(zone)
	zone.global_position = centre(objet)
	zone.interacted.connect(_sur_mitigeur)
	_activer_mitigeur(not _ouverte())


func _activer_mitigeur(oui: bool) -> void:
	if _mitigeur:
		_mitigeur.monitorable = oui
		_mitigeur.get_child(0).set_deferred(&"disabled", not oui)


func _sur_mitigeur(shadow: ShadowController) -> void:
	if _ouverte():
		return
	var cible := centre(find_child("OBJ_Mitigeur", true, false) as MeshInstance3D)
	var contact := shadow.geste_vers(cible) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	ouvrir_douche()


## Ouvre l'eau chaude : l'eau coule, la vapeur monte, puis le miroir
## s'embue et le reflet pâlit.
func ouvrir_douche() -> void:
	if _ouverte():
		return
	_noter("bain/douche")
	_activer_mitigeur(false)
	Son.jouer(&"robinet", centre(find_child("OBJ_Mitigeur", true, false) as MeshInstance3D), -4.0)
	Son.ambiance(&"douche", 0.0, 1.0)
	_couler(true)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_method(poser_vapeur, 0.0, 1.0, delai_vapeur + duree_buee * 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(poser_buee, buee, 1.0, duree_buee).set_delay(delai_vapeur)


## Pose la buée à `x` (0 : miroir net, 1 : embué) : le verre du miroir et
## le reflet. Le reflet baisse en proportion (échelle log) : on le
## voit pâlir d'un bout à l'autre, il ne s'éteint pas d'un coup à la fin.
func poser_buee(x: float) -> void:
	buee = clampf(x, 0.0, 1.0)
	if _reflet:
		_reflet.light_energy = _energie_nette * pow(energie_embuee / _energie_nette, buee)
	if _verre:
		var vue := maxf(buee, buee_indice)
		_verre.roughness = lerpf(_verre_net.roughness, 0.75, vue)
		_verre.metallic = lerpf(_verre_net.metallic, 0.25, vue)
		_verre.albedo_color = _verre_net.albedo_color.lerp(Color(0.35, 0.36, 0.38), vue)
	# Les gouttes ne se forment que sur un miroir déjà bien embué.
	if _gouttes:
		_gouttes.set_shader_parameter(&"force", smoothstep(0.5, 1.0, buee))


## La vapeur, de 0 (rien) à 1 (la pièce pleine) : elle sort d'abord de la
## baignoire (le panache, au-dessus du rideau), puis gagne toute la pièce.
func poser_vapeur(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if _panache:
		_panache.density = densite_panache * clampf(v * 3.0, 0.0, 1.0)
	if _brume:
		_brume.density = densite_vapeur * v
	if _filets:
		var f := maxf(v, vapeur_indice)
		_filets.emitting = f > 0.0
		_filets.amount_ratio = f


## Le verre du miroir : une copie qu'on embue.
func _preparer_miroir() -> void:
	_miroir = find_child("OBJ_Miroir", true, false) as MeshInstance3D
	if _miroir == null or _miroir.mesh == null:
		return
	_verre_net = _miroir.mesh.surface_get_material(0) as StandardMaterial3D
	if _verre_net == null:
		return
	_verre = _verre_net.duplicate() as StandardMaterial3D
	_miroir.set_surface_override_material(0, _verre)


## Les filets de vapeur : des volutes douces qui débordent du rideau, roulent
## vers la pièce, s'élargissent et s'effacent.
func _preparer_filets() -> void:
	_filets = GPUParticles3D.new()
	_filets.name = "FiletsVapeur"
	_filets.amount = 60
	_filets.lifetime = 8.0
	_filets.preprocess = 8.0
	_filets.emitting = false
	_filets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = FILETS_ETENDUE
	p.direction = Vector3(0.15, -0.2, 1.0)
	p.spread = 30.0
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.24
	p.gravity = Vector3(0.0, -0.012, 0.02)
	p.damping_min = 0.01
	p.damping_max = 0.03
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.6
	p.turbulence_noise_scale = 2.5
	p.turbulence_noise_speed = Vector3(0.05, 0.1, 0.05)
	p.turbulence_influence_min = 0.05
	p.turbulence_influence_max = 0.12
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -8.0
	p.angular_velocity_max = 8.0
	p.scale_min = 0.7
	p.scale_max = 1.2
	var grandit := Curve.new()
	grandit.add_point(Vector2(0.0, 0.35))
	grandit.add_point(Vector2(1.0, 1.6))
	var cg := CurveTexture.new()
	cg.curve = grandit
	p.scale_curve = cg
	var fondu := Gradient.new()
	fondu.set_offset(0, 0.0)
	fondu.set_color(0, Color(1, 1, 1, 0))
	fondu.set_offset(1, 1.0)
	fondu.set_color(1, Color(1, 1, 1, 0))
	fondu.add_point(0.25, Color(1, 1, 1, 1))
	fondu.add_point(0.6, Color(1, 1, 1, 0.7))
	var cf := GradientTexture1D.new()
	cf.gradient = fondu
	p.color_ramp = cf
	_filets.process_material = p
	# Une tache ronde et floue, à peine visible : la vapeur prend le peu de
	# lumière de la pièce, comme le brouillard (même gris).
	var tache := GradientTexture2D.new()
	tache.fill = GradientTexture2D.FILL_RADIAL
	tache.fill_from = Vector2(0.5, 0.5)
	tache.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.4, Color(1, 1, 1, 0.45))
	tache.gradient = g
	tache.width = 64
	tache.height = 64
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tache
	m.albedo_color = Color(0.5, 0.52, 0.56, 0.22)
	m.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	quad.material = m
	_filets.draw_pass_1 = quad
	_filets.visibility_aabb = AABB(Vector3(-2.0, -0.5, -1.0), Vector3(4.5, 2.0, 3.5))
	add_child(_filets)
	_filets.position = FILETS_CENTRE + Vector3.RIGHT * baignoire_x


## Les gouttes sur le miroir : un voile juste devant le verre.
func _preparer_gouttes() -> void:
	if _miroir == null:
		return
	var boite := _miroir.global_transform * _miroir.get_aabb()
	var quad := QuadMesh.new()
	quad.size = Vector2(boite.size.z, boite.size.y)
	_gouttes = ShaderMaterial.new()
	_gouttes.shader = GOUTTES
	_gouttes.set_shader_parameter(&"taille", quad.size)
	var voile := MeshInstance3D.new()
	voile.name = "GouttesMiroir"
	voile.mesh = quad
	voile.material_override = _gouttes
	voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(voile)
	# Face au lavabo (vers -x), 3 mm devant le verre.
	voile.global_position = Vector3(boite.position.x - 0.003, boite.get_center().y, boite.get_center().z)
	voile.global_rotation = Vector3(0.0, -PI / 2.0, 0.0)


## L'eau de la douche : des filets qui tombent du pommeau au fond.
func _preparer_eau() -> void:
	_eau = GPUParticles3D.new()
	_eau.name = "EauDouche"
	_eau.amount = 160
	_eau.lifetime = 0.5
	_eau.emitting = false
	_eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3(0.6, -1.0, 0.0)
	p.spread = 12.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.03
	_eau.process_material = p
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.006, 0.07)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	goutte.material = m
	_eau.draw_pass_1 = goutte
	var t := (POMMEAU.y - FOND) / 1.0
	_eau.visibility_aabb = AABB(Vector3(-0.3, -t - 0.2, -0.3), Vector3(0.9, t + 0.4, 0.6))
	add_child(_eau)
	_eau.position = POMMEAU + Vector3.RIGHT * baignoire_x


## La vapeur : un volume de brouillard qui tient toute la pièce, plus dense
## en bas, autour de la baignoire.
func _preparer_vapeur() -> void:
	_vapeur = FogVolume.new()
	_vapeur.name = "Vapeur"
	_vapeur.size = Vector3(5.4, 2.6, 3.4)
	_brume = FogMaterial.new()
	_brume.density = 0.0
	_brume.albedo = Color(0.92, 0.93, 0.95)
	_brume.edge_fade = 0.4
	# Dans la pénombre, la vapeur prend le peu de lumière de la pièce : une
	# faible lueur grise la rend visible sans éclairer quoi que ce soit (un
	# brouillard n'éclaire pas le sol, le capteur ne le voit pas).
	_brume.emission = Color(0.22, 0.225, 0.235)
	_vapeur.material = _brume
	add_child(_vapeur)
	_vapeur.position = Vector3(2.6, 1.3, -1.6)
	# Le panache : la vapeur qui sort de la baignoire, devant le rideau.
	var panache := FogVolume.new()
	panache.name = "Panache"
	panache.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	panache.size = Vector3(2.4, 1.8, 1.3)
	_panache = FogMaterial.new()
	_panache.density = 0.0
	_panache.albedo = _brume.albedo
	_panache.emission = Color(0.22, 0.225, 0.235)
	_panache.height_falloff = 0.0
	panache.material = _panache
	add_child(panache)
	panache.position = Vector3(0.9 + baignoire_x, 1.6, -2.3)


func _couler(oui: bool) -> void:
	if _eau:
		_eau.emitting = oui
