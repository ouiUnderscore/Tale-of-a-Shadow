extends Piece
## La cuisine (rez-de-chaussée) : le frigo et « s'étirer ».
## Conception : docs/maison_tutoriel.md.
##
## Décor : `assets/levels/cuisine/cuisine.glb` (Blender, `tools/blender/cuisine.py`).
## On arrive des canalisations par le robinet de l'évier (Entree_Evier). La
## première fois, une cinématique : un bras d'encre sort du bec, ouvre le
## mitigeur (scripts/pieces/bras_robinet.gd), et l'eau chasse le reste de
## l'ombre dans le bac. L'eau coule ensuite pour de bon.
##
## - Sur le plan, les ombres des objets posés côté pièce mènent à
##   l'interrupteur de la crédence : il éteint la hotte, sous laquelle brille
##   le morceau de soi « s'étirer » (le faitout la cache alors de la suspension).
## - La suspension, basse et forte, et le frigo entrouvert brûlent tout le sol
##   découvert : contourner le buffet à pied tue. Sous la table (noir total),
##   en forme humaine, on pousse le tabouret entre la table et le buffet,
##   jusqu'à ce que l'ombre de son assise touche celle du buffet ; du bord de
##   la table, on glisse alors jusque sous la porte de la cave.
## - Les éclairs, par la fenêtre, montrent un instant toutes les ombres.
## Aucun texte : le morceau se prend sans bandeau (une courte cinématique,
## Absorption, range la touche C parmi les morceaux à retrouver) ; la touche C
## reparaît au-dessus de l'ombre au bord de la table quand le tabouret est à
## la bonne place (l'étirement mène alors à la porte de la cave). Une fois la
## goutte prise, on reprend au pied de la chaise du plan.

## Jour sous la porte de la cave (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Rayon de la prise du tabouret (où l'on peut le saisir).
@export var prise_tabouret := 0.35

## Attente avant l'arrivée par le robinet (s) : le fondu d'arrivée (0,8 s)
## s'est en partie levé. L'ombre reste cachée dans le robinet jusque-là.
@export var delai_jaillissement := 0.5

@export_group("Éclairs")
## Les éclairs par la fenêtre : une lumière comme les autres, mais un éclat
## est trop bref pour brûler vraiment.
@export var eclairs_actifs := true
## Temps entre deux orages d'éclairs, en secondes.
@export var periode_eclair := 7.0
## Suite d'éclats (allumé, éteint, allumé...), en secondes.
@export var motif_eclair: PackedFloat32Array = [0.12, 0.1, 0.25]

## Sur le circuit de la cuisine (tableau de la cave).
const LUMIERES_COURANT := ["LUM_Suspension", "LUM_Frigo", "LUM_Hotte", "LUM_Renvoi_Piece"]
const OBJETS_ALLUMES := ["SET_Suspension_Ampoule", "SET_Hotte_Ampoule", "SET_Frigo_Interieur", "OBJ_Four_Horloge"]
## Le dehors, par la vitre : le décor sans pluie (tools/textures/vue_perron.py),
## perron allumé et éteint ; shaders/vue_fenetre.gdshader le pose loin
## derrière la vitre et y anime la pluie, les gouttes et les éclairs.
const VUE := preload("res://shaders/vue_fenetre.gdshader")
const BRAS := preload("res://scripts/pieces/bras_robinet.gd")
const FOND_PERRON := preload("res://assets/levels/cuisine/cuisine_vue_fond_diff_1k.jpg")
const FOND_NUIT := preload("res://assets/levels/cuisine/cuisine_vue_fond_nuit_diff_1k.jpg")
## La fenêtre (tools/blender/cuisine.py, FENETRE) : largeur, hauteur (m).
const TAILLE_FENETRE := Vector2(1.0, 0.95)

var _eclair: Light3D
var _t_eclair := 0.0
var _vue: ShaderMaterial
var _poignee: Node3D
var _env_cinematique: Environment
var _halo_avant := false
var _eau: GPUParticles3D



## Le frigo et le néon ronronnent tant que la cuisine a le courant.
func _entrer() -> void:
	Son.ambiance(&"cuisine" if Monde.courant(&"cuisine") else &"", 0.0, 1.5)
	if Monde.entree == &"Entree_Evier":
		arriver_par_le_robinet.call_deferred()


## L'arrivée des canalisations : l'ombre est remontée dans le robinet. La
## première fois, cinématique : un bras d'encre sort du bec, ouvre le
## mitigeur, rentre ; le bec se gorge et l'eau chasse le reste de l'ombre dans
## le bac. Robinet déjà ouvert (on revient), elle sort tout de suite avec l'eau.
func arriver_par_le_robinet() -> void:
	var bec := find_child("Bec_Robinet", true, false) as Node3D
	if ombre == null or bec == null or _poignee == null:
		return
	var b := bec.global_position
	var premiere := not robinet_ouvert()
	ombre.visible = false
	if premiere:
		Monde.noter("cuisine/robinet", true)
		ombre.bloquer_commandes(delai_jaillissement + BRAS.DUREE + 2.2)
	await get_tree().create_timer(delai_jaillissement, false, true).timeout
	if ombre == null or Monde.entree != &"Entree_Evier":
		return
	var cin: Cinematique = null
	if premiere:
		cin = _cinematique_robinet(b)
		var bras := BRAS.new()
		bras.name = "BrasRobinet"
		bras.poignee = _poignee
		bras.base = b
		add_child(bras)
		await bras.tourne
		Son.jouer(&"robinet", b, -4.0)
		# On recule pendant que le bras rentre : le bec et le bac dans le cadre,
		# la caméra posée avant que l'ombre ne tombe devant elle.
		if cin:
			var bonde := centre(find_child("SET_Evier_Bonde", true, false) as MeshInstance3D)
			cin.plan(bonde + Vector3(-0.36, 0.6, 0.7), bonde + Vector3(0.0, 0.27, 0.0), 0.6, 50.0)
		await bras.jaillit
		_eau.emitting = true
	_cracher(b)
	if cin:
		await get_tree().create_timer(1.3, false, true).timeout
		await cin.terminer(0.9)
		_halo_cinematique(true)


## Plans rapprochés sur le robinet : le bec et la poignée, la caméra
## s'approche doucement pendant que le bras travaille.
func _cinematique_robinet(bec: Vector3) -> Cinematique:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var cin := Cinematique.new()
	cin.name = "CinematiqueRobinet"
	add_child(cin)
	cin.demarrer(cam)
	_env_cinematique = cam.environment if cam.environment else get_world_3d().environment
	_halo_cinematique(false)
	var vise := bec + Vector3(0.0, -0.07, 0.0)
	cin.couper(vise + Vector3(-0.4, 0.1, 0.55), vise)
	cin.plan(vise + Vector3(-0.3, 0.06, 0.42), vise + Vector3(0.0, -0.02, 0.0), 2.4, 40.0)
	return cin


## Le bloom de la cuisine blanchit le bras devant le mur éclairé, en plan
## rapproché : coupé le temps de la cinématique, rendu ensuite.
func _halo_cinematique(rendre: bool) -> void:
	if _env_cinematique == null:
		return
	if not rendre:
		_halo_avant = _env_cinematique.glow_enabled
		_env_cinematique.glow_enabled = false
	else:
		_env_cinematique.glow_enabled = _halo_avant


## Le reste de l'ombre sort du bec avec l'eau et tombe dans le bac, avec des
## gouttes d'encre.
func _cracher(bec: Vector3) -> void:
	ombre.placer(bec + Vector3.DOWN * 0.03, bec + Vector3.BACK)
	ombre.velocity = Vector3(0.0, -0.6, 0.0)
	_montrer_en_vol.call_deferred()
	var gouttes := GPUParticles3D.new()
	gouttes.name = "GiclureBec"
	# Pas d'émission avant d'être en place : sinon, la première image, une
	# goutte peut se dessiner géante devant la caméra.
	gouttes.emitting = false
	gouttes.interpolate = false
	gouttes.one_shot = true
	gouttes.explosiveness = 0.85
	gouttes.amount = 14
	gouttes.lifetime = 0.6
	gouttes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.DOWN
	m.spread = 35.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0.0, -9.8, 0.0)
	m.scale_min = 0.6
	m.scale_max = 1.2
	gouttes.process_material = m
	var forme := SphereMesh.new()
	forme.radius = 0.008
	forme.height = 0.016
	forme.radial_segments = 8
	forme.rings = 4
	var encre := StandardMaterial3D.new()
	encre.albedo_color = Color(0.01, 0.01, 0.015)
	encre.roughness = 0.2
	forme.material = encre
	gouttes.draw_pass_1 = forme
	add_child(gouttes)
	gouttes.global_position = bec
	gouttes.restart()
	gouttes.finished.connect(gouttes.queue_free)


func _preparer() -> void:
	var bouton := find_child("OBJ_Interrupteur_Hotte", true, false) as MeshInstance3D
	var hotte := find_child("LUM_Hotte", true, false) as Light3D
	if bouton and hotte:
		var inter := poser_interrupteur("Interrupteur_Hotte", [hotte], "la hotte", centre(bouton))
		inter.courant = Monde.courant(&"cuisine")
	var goutte := poser_morceau("Goutte_Hotte", &"goutte_hotte", &"etirer", "", "Morceau_Hotte")
	if goutte:
		goutte.recupere.connect(func(_m): noter_reprise())
	degager_dessous(find_child("OBJ_Porte_Cave", true, false) as MeshInstance3D, jour_porte)
	_preparer_tabouret()
	separer_fantomes([find_child("LUM_Renvoi_Piece", true, false)])
	_eclair = find_child("LUM_Eclair", true, false) as Light3D
	if _eclair:
		_eclair.visible = false
	_preparer_vue()
	_preparer_robinet()
	if not Monde.courant(&"cuisine"):
		_couper_courant()


## La goutte prise, une mort ne renvoie plus à l'évier : l'ombre reprend au
## pied de la chaise repoussée contre le plan, à l'ombre, là où commence la
## suite (le tabouret, « s'étirer »).
func noter_reprise() -> void:
	var chaise := find_child("SET_Chaise_Plan", true, false) as MeshInstance3D
	if ombre == null or chaise == null:
		return
	var c := centre(chaise)
	var t := ombre.global_transform
	# Sous l'assise, côté pièce : au ras du dossier, la suspension passe.
	t.origin = Vector3(c.x, 0.05, c.z + 0.12)
	ombre.noter_depart(t)


## Le fusible n'est plus sur la cuisine (tableau de la cave) : tout ce qui est
## électrique s'éteint, et dehors la lampe du perron (sa lueur quitte la
## vitre). Seuls les éclairs éclairent encore.
func _couper_courant() -> void:
	for nom in LUMIERES_COURANT:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = false
	for nom in OBJETS_ALLUMES:
		eteindre_emission(find_child(nom, true, false) as MeshInstance3D)
	if _vue:
		_vue.set_shader_parameter(&"perron", 0.0)


## La vitre : le dehors en profondeur, la pluie qui tombe et qui coule.
func _preparer_vue() -> void:
	var vitre := find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	if vitre == null:
		return
	_vue = ShaderMaterial.new()
	_vue.shader = VUE
	_vue.set_shader_parameter(&"fond", FOND_PERRON)
	_vue.set_shader_parameter(&"fond_eteint", FOND_NUIT)
	_vue.set_shader_parameter(&"perron", 1.0)
	_vue.set_shader_parameter(&"eclair", 0.0)
	_vue.set_shader_parameter(&"taille", TAILLE_FENETRE)
	var b := vitre.global_basis.orthonormalized()
	_vue.set_shader_parameter(&"axe_droite", b.x)
	_vue.set_shader_parameter(&"axe_haut", b.y)
	# Vers la pièce (la vitre est dans le mur du fond).
	_vue.set_shader_parameter(&"normale", b.z)
	_vue.set_shader_parameter(&"centre_monde", centre(vitre))
	vitre.material_override = _vue


static func robinet_ouvert() -> bool:
	return bool(Monde.lire("cuisine/robinet", false))


## L'ombre se montre deux images après être partie du bec : le temps que sa
## goutte de vol (shadow_controller) prenne sa taille ; puis l'interpolation
## physique repart de là. Sinon elle part de la goutte à sa taille d'origine,
## et l'ombre se dessine géante une image, devant la caméra.
func _montrer_en_vol() -> void:
	for i in 2:
		await get_tree().process_frame
	if ombre:
		ombre.visible = true
		ombre.reset_physics_interpolation()


## Le robinet : la poignée et l'eau prête sous le bec. Déjà ouvert (on
## revient), la poignée reste tournée et l'eau coule.
func _preparer_robinet() -> void:
	_poignee = find_child("OBJ_Robinet_Poignee", true, false) as Node3D
	var bonde := find_child("SET_Evier_Bonde", true, false) as MeshInstance3D
	var bec := find_child("Bec_Robinet", true, false) as Node3D
	if _poignee == null or bonde == null or bec == null:
		return
	_preparer_eau(bec.global_position, centre(bonde).y)
	if robinet_ouvert():
		_poignee.rotation.y += PI / 2.0
		_eau.emitting = true


## Le filet d'eau, du bec au fond du bac.
func _preparer_eau(bec: Vector3, fond: float) -> void:
	_eau = GPUParticles3D.new()
	_eau.name = "EauRobinet"
	_eau.amount = 90
	_eau.lifetime = 0.35
	_eau.emitting = false
	_eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3.DOWN
	p.spread = 2.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.004
	_eau.process_material = p
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.007, 0.06)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.45)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	goutte.material = m
	_eau.draw_pass_1 = goutte
	var h := bec.y - fond
	_eau.visibility_aabb = AABB(Vector3(-0.1, -h - 0.1, -0.1), Vector3(0.2, h + 0.2, 0.2))
	# Les gouttes s'arrêtent au fond du bac (durée de chute).
	p.lifetime_randomness = 0.0
	_eau.lifetime = (sqrt(1.0 + 2.0 * 9.8 * h) - 1.0) / 9.8
	add_child(_eau)
	_eau.global_position = bec


func _sortir() -> void:
	if _eclair:
		_eclair.visible = false


func _process(delta: float) -> void:
	if _eclair == null or not active:
		return
	if not eclairs_actifs:
		_eclair.visible = false
		return
	_t_eclair = fmod(_t_eclair + delta, periode_eclair)
	_eclair.visible = eclair_allume(_t_eclair)
	if _vue:
		_vue.set_shader_parameter(&"eclair", 1.0 if _eclair.visible else 0.0)


## Vrai si, `t` secondes après le début d'un cycle, l'éclair est allumé.
func eclair_allume(t: float) -> bool:
	var debut := 0.0
	for i in motif_eclair.size():
		var fin := debut + motif_eclair[i]
		if t >= debut and t < fin:
			return i % 2 == 0
		debut = fin
	return false


# --- Le tabouret ----------------------------------------------------------------

## Le tabouret devient un objet qu'on pousse (Grabbable, forme humaine) :
## un corps qui se déplace (cylindre, pour buter contre les meubles), et son
## maillage garde sa collision exacte (pieds, assise) pour les ombres, qu'il
## emporte avec lui.
func _preparer_tabouret() -> void:
	var maillage := find_child("OBJ_Tabouret", true, false) as MeshInstance3D
	var marque := find_child("Tabouret", true, false) as Node3D
	if maillage == null or marque == null:
		return
	var corps := CharacterBody3D.new()
	corps.name = "Tabouret_Corps"
	corps.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = PHYS_MONDE
	add_child(corps)
	corps.global_position = marque.global_position
	retenir_depart(corps)
	maillage.reparent(corps)
	# La collision importée ne sert plus qu'aux ombres (le capteur).
	for c in maillage.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = PHYS_OCCULTEUR
		(c as CollisionObject3D).collision_mask = 0
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = 0.17
	cylindre.height = 0.6
	forme.shape = cylindre
	forme.position.y = 0.32
	corps.add_child(forme)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.6
	var zone := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = prise_tabouret
	zone.shape = sphere
	zone.position.y = 0.2
	prise.add_child(zone)
	corps.add_child(prise)
