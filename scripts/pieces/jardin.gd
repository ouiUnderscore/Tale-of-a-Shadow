extends Piece
## Le jardin avant : l'examen de la maison, sous l'orage.
##
## Décor : `assets/levels/jardin/jardin.glb` (Blender, `tools/blender/jardin.py`).
## Conception : docs/maison_tutoriel.md (« Jardin : l'examen »). On arrive en
## glissant sous la porte d'entrée (Entree_Hall), sur le perron ; on sort en
## se glissant sous le portillon, vers la forêt (flaque seulement).
##
## Dehors, la maison ne commande plus la lumière : le fusible n'y peut rien.
## - Le projecteur à détecteur, sur la façade, est solaire. L'ombre ne le
##   déclenche pas, mais la branche de l'arbre, quand le vent la rabat devant
##   le détecteur : il s'allume alors `duree_projecteur` secondes. En hauteur
##   et en biais, il brûle la pelouse et étire les ombres vers le portillon.
## - Les éclairs restent dans le ciel, loin derrière la forêt : ils n'éclairent
##   pas le jardin et ne brûlent pas (24/12 : un seul danger se lit mieux).
## Une règle : projecteur allumé, on s'étire dans les grandes ombres ; éteint,
## on marche jusqu'à l'abri suivant (3 m au plus, à 0,58 m/s).
## L'énigme (24/12) :
## 1. L'ombre de la brouette ne touche pas la balançoire. Debout derrière elle,
##    dans son ombre, on la tire à soi.
## 2. On s'étire le long de la balançoire ; puis, dans le noir, à la niche.
## 3. L'ombre de la niche s'arrête 1,5 m avant le portillon. La main étirée
##    attrape un chariot d'enfant et le roule dans l'alignement.
## 4. Son ombre va jusque sous le portillon. Fermé, il ne laisse qu'un jour trop
##    fin : dans le noir il n'y a rien à étirer, on n'y passe pas.
## À la première arrivée, un plan montre le portillon, puis la branche, le
## projecteur et les ombres qui s'allongent vers la sortie.
##
## Repère de la pièce (Godot) : façade à z = 0 (côté caméra), clôture à
## z = -12, sol à y = 0.

## Dans la percée de la lisière, face au portillon (le sol y est à -0,15).
const CORPS_FIN := Vector3(4.3, -0.15, -15.3)

const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")

@export_group("Rythme")
@export var rythme_actif := true
## Durée d'un cycle : rafale, projecteur, noir (un éclair au loin).
@export var periode := 17.4
## Le projecteur s'allume au début du cycle, quand la rafale rabat la branche.
## Assez pour s'étirer soi-même de la brouette au bout de la balançoire (6 m).
@export var duree_projecteur := 12.0
## Où en est le cycle à l'arrivée et après une mort : le projecteur vient de
## s'éteindre, le temps de gagner la brouette.
@export var depart_cycle := 12.0
## Le jardin est grand : à l'ombre, on y va plus vite. Le noir (5,4 s) est court
## d'autant : on ne doit pas pouvoir courir de la brouette à la niche.
@export_range(1.0, 2.0) var allure := 1.4
## Début des éclairs dans le cycle, et leur suite (durée, niveau) : 0 noir,
## 1 lueur d'annonce, 2 éclat. Dans le ciel seulement.
@export var debut_eclair := 14.0
@export var motif_eclair: Array[Vector2] = [
	Vector2(0.08, 1), Vector2(0.12, 0), Vector2(0.08, 1), Vector2(0.35, 0),
	Vector2(0.15, 2), Vector2(0.08, 0), Vector2(0.25, 2)]

@export_group("L'énigme")
## D'où part la brouette, et où on la tire.
@export var brouette_depart := Vector3(7.2, 0.0, -2.59)
@export var brouette_but := Vector3(7.2, 0.0, -3.14)
## Le chariot : à côté de l'ombre de la niche, puis devant le portillon.
@export var chariot_depart := Vector3(3.6, 0.0, -9.6)
@export var chariot_but := Vector3(3.72, 0.0, -10.5)

@export_group("L'œil")
## Exposition et ambiance, projecteur éteint puis allumé : l'œil s'habitue au
## noir. Rendu seulement, le capteur n'en dépend pas.
@export var oeil_noir := Vector2(5.0, 0.55)
@export var oeil_projecteur := Vector2(2.0, 0.12)

@export_group("Ciel et pluie")
@export var taille_ciel := Vector2(44.0, 20.0)
@export var centre_ciel := Vector3(5.5, 6.0, -27.0)
@export var pluie := true
## Part du faisceau du projecteur dans la brume (1 = réglage de Godot).
@export var brume_projecteur := 0.07

var brouette: CharacterBody3D
var chariot: CharacterBody3D
var _projecteur: Light3D
var _branche: Node3D
var _repos_branche := Basis.IDENTITY
var _t := 0.0
var _niveau_eclair := 0
var _tonnerres := 0
var _ciel: ShaderMaterial
var _phase := 0.0
var _verre: StandardMaterial3D
var _etait_morte := false
var _env: Environment
var _portillon: Node3D
var _vent: Array[BoucleSon] = []
var _rafale := false
## Où elle s'est mise à l'abri la dernière fois.
var _abri := Vector3.INF


func _preparer() -> void:
	_poser_bords()
	ombre.allure = allure
	_env = (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	_portillon = find_child("OBJ_Portillon", true, false) as Node3D
	_projecteur = find_child("LUM_Projecteur", true, false) as Light3D
	if _projecteur:
		# Moins de brume laiteuse dans le faisceau (rendu seulement : le
		# capteur de lumière ne voit pas la brume).
		_projecteur.light_volumetric_fog_energy = brume_projecteur
	# L'orage est loin : son éclair n'éclaire pas le sol.
	var eclair := find_child("LUM_Eclair", true, false)
	if eclair:
		eclair.free()
	_branche = find_child("OBJ_Branche", true, false) as Node3D
	if _branche:
		_repos_branche = _branche.basis
	_preparer_verre()
	_poser_ciel()
	if pluie:
		_poser_pluie()
	brouette = _roulant("Brouette", brouette_depart, brouette_but, 0.7, Vector3(0.62, 0.38, 0.94), 0.18)
	chariot = _roulant("Chariot", chariot_depart, chariot_but, 0.3, Vector3(0.44, 0.4, 0.4), 0.1)
	ombre.died.connect(_sur_mort)
	musique = &"jardin"
	# Ce que le vent secoue : on l'entend en s'en approchant.
	for s in [["portillon", "OBJ_Portillon", -4.0, 2.5], ["balancoire", "SET_Balancoire_Sieges", -6.0, 3.0]]:
		var quoi := find_child(s[1], true, false) as MeshInstance3D
		if quoi:
			var b := BoucleSon.creer("effets/" + s[0], self, s[2], s[3])
			b.global_position = centre(quoi)
			_vent.append(b)
	appliquer(0.0)


func _entrer() -> void:
	Son.ambiance(&"orage", -2.0, 1.5)
	for b in _vent:
		b.cible = 1.0
	appliquer(depart_cycle)
	ombre.sonder_etirement = true
	if not Monde.lire("jardin/vu", false):
		_plan_arrivee.call_deferred()


## Une seule fois : où aller (le portillon, sous l'œil de la tempête), puis ce
## qui se passe (la branche, le projecteur, les ombres vers la sortie). L'ombre
## attend derrière la porte, puis se glisse dessous dans le noir.
func _plan_arrivee() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	Monde.noter("jardin/vu", true)
	ombre.bloquer_commandes(40.0)
	ombre.visible = false
	var mortelle := not ombre.invincible
	ombre.invincible = true
	var cin := Cinematique.new()
	cin.name = "CinematiqueJardin"
	niveau.add_child(cin)
	cin.demarrer(cam)
	cin.fov = 50.0
	appliquer(depart_cycle)
	_regler_oeil(1.0)
	cin.couper(to_global(Vector3(5.6, 1.6, -1.2)), to_global(Vector3(3.6, 1.5, -12.0)))
	cin.plan(to_global(Vector3(2.1, 0.95, -9.3)), to_global(Vector3(3.3, 1.0, -12.0)), 3.2, 50.0)
	await get_tree().create_timer(3.9).timeout
	# Le vent, la branche, le projecteur.
	appliquer(periode - 1.0)
	cin.fov = 60.0
	cin.couper(to_global(Vector3(6.6, 3.0, -6.0)), to_global(Vector3(9.5, 3.7, -2.6)))
	await get_tree().create_timer(2.3).timeout
	# Les ombres, de la brouette au portillon.
	cin.couper(to_global(Vector3(9.4, 3.6, -1.2)), to_global(Vector3(5.6, 0.0, -7.0)))
	cin.plan(to_global(Vector3(7.6, 3.2, -4.0)), to_global(Vector3(4.2, 0.0, -9.6)), 2.6, 50.0)
	await get_tree().create_timer(3.0).timeout
	appliquer(duree_projecteur - 0.3)
	await get_tree().create_timer(0.5).timeout
	cin.terminer(1.0)
	var porte := ombre.global_position
	var dedans := porte + global_basis * Vector3(0.0, 0.0, 0.35)
	ombre.global_position = dedans
	ombre.visible = true
	var t := create_tween()
	t.tween_property(ombre, "global_position", porte, 1.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	appliquer(depart_cycle)
	ombre.invincible = not mortelle
	ombre.debloquer_commandes()


func _process(delta: float) -> void:
	_phase += delta * 0.05
	if _ciel:
		_ciel.set_shader_parameter(&"phase", _phase)
	_regler_oeil(1.0 - exp(-(6.0 if _projecteur and _projecteur.visible else 1.6) * delta))
	if not active:
		return
	if rythme_actif:
		var avant := projecteur_allume(_t)
		_t = fmod(_t + delta, periode)
		if projecteur_allume(_t) and not avant:
			_noter_abri.call_deferred()
	# Après une mort, le projecteur vient de s'éteindre : la porte est éclairée.
	if _etait_morte and not ombre.is_dead:
		_t = depart_cycle
	_etait_morte = ombre.is_dead
	appliquer(_t)


## Le projecteur s'allume et l'ombre est à l'abri, dans le noir total : une
## mort la ramènera ici, pas à la porte.
func _noter_abri() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(ombre) or ombre.is_dead or ombre.is_in_action() or ombre.etiree or not ombre.is_on_floor():
		return
	if _projecteur and _projecteur.visible and ombre.light_level < ombre.seuil_ombre_totale:
		if ombre.global_position.distance_to(_abri) > 0.6:
			ombre.ressentir(&"contente", 2.0)       # ouf, un nouvel abri
		_abri = ombre.global_position
		ombre.noter_depart(ombre.global_transform)
		# Ce qu'on a déplacé y reste aussi.
		for corps in [brouette, chariot]:
			retenir_depart(corps)


func _sur_mort() -> void:
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		remettre_les_objets(get_tree())


## Un objet du décor (les OBJ_<nom>_*) sur un corps qui ne roule que de `a` à
## `b`. Son décor arrête la lumière, sa boîte (`taille`, à `bas` du sol) les corps :
## la flaque passe dessous.
func _roulant(nom: String, a: Vector3, b: Vector3, portee: float, taille: Vector3, bas: float) -> CharacterBody3D:
	var corps := CharacterBody3D.new()
	corps.name = nom
	corps.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = PHYS_MONDE
	add_child(corps)
	corps.position = a
	for m in find_children("OBJ_%s_*" % nom, "MeshInstance3D", true, false):
		m.reparent(corps)
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	forme.position.y = bas + taille.y * 0.5
	corps.add_child(forme)
	retenir_depart(corps)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.son = &"roule"
	prise.prompt_height = 0.6
	prise.origine = corps.global_position
	prise.axe = (global_basis * (b - a)).normalized()
	prise.course = a.distance_to(b)
	var zone := CollisionShape3D.new()
	var boule := SphereShape3D.new()
	boule.radius = portee
	zone.shape = boule
	zone.position.y = 0.2
	prise.add_child(zone)
	corps.add_child(prise)
	return corps


## Pose l'état du jardin `t` secondes après le début d'un cycle (les tests
## s'en servent pour figer un instant).
func appliquer(t: float) -> void:
	_t = t
	var allume := projecteur_allume(t) if rythme_actif else false
	if _projecteur:
		if allume and not _projecteur.visible and active:
			Son.jouer(&"projecteur", _projecteur.global_position, 0.0, 0.03)
		_projecteur.visible = allume
	# La rafale monte pendant une seconde et demie, puis rabat la branche.
	var souffle := rythme_actif and t > periode - 1.5
	if souffle and not _rafale and active:
		Son.jouer(&"rafale", null, -10.0, 0.06)
	_rafale = souffle
	if _verre:
		_verre.emission_energy_multiplier = 6.0 if allume else 0.0
	var avant := _niveau_eclair
	_niveau_eclair = niveau_eclair(t) if rythme_actif else 0
	if _ciel:
		_ciel.set_shader_parameter(&"eclair", GraphicsConfig.eclair([0.0, 0.25, 1.0][_niveau_eclair]))
		_ciel.set_shader_parameter(&"trait", 1.0 if _niveau_eclair == 2 else 0.0)
	if _niveau_eclair == 2 and avant != 2 and active:
		if _ciel:
			_ciel.set_shader_parameter(&"graine", randf() * 10.0)
		get_tree().create_timer(0.7).timeout.connect(_tonner)
	_bouger_branche(t)
	_bouger_portillon(t)


## Le tonnerre la fait sursauter ; à force, elle ne fait plus que tressaillir.
func _tonner() -> void:
	Son.jouer(&"tonnerre", null, -3.0, 0.05)
	var ombre := get_tree().get_first_node_in_group(&"shadow_player") as ShadowController
	if ombre:
		ombre.sursauter(1.0 if _tonnerres < 3 or _tonnerres % 3 == 0 else 0.5)
		_tonnerres += 1


func _regler_oeil(part: float) -> void:
	if _env == null or _projecteur == null:
		return
	var vise := oeil_projecteur if _projecteur.visible else oeil_noir
	_env.tonemap_exposure = lerpf(_env.tonemap_exposure, vise.x, part)
	_env.ambient_light_energy = lerpf(_env.ambient_light_energy, vise.y, part)


## Le portillon, fermé, tremble au vent : c'est une porte.
func _bouger_portillon(t: float) -> void:
	if _portillon == null:
		return
	var gond := Vector3(3.4, 0.0, -12.0)
	var b := Basis(Vector3.UP, -deg_to_rad(0.4 * sin(t * 7.0)))
	_portillon.transform = Transform3D(b, gond - b * gond)


func projecteur_allume(t: float) -> bool:
	return fmod(t, periode) < duree_projecteur


## Niveau de l'éclair `t` secondes après le début d'un cycle.
func niveau_eclair(t: float) -> int:
	var debut := debut_eclair
	t = fmod(t, periode)
	for pas in motif_eclair:
		if t >= debut and t < debut + pas.x:
			return int(pas.y)
		debut += pas.x
	return 0


## La branche se balance doucement ; à la fin du cycle, la rafale la rabat
## devant le détecteur, et le projecteur s'allume.
func _bouger_branche(t: float) -> void:
	if _branche == null:
		return
	var rafale := 0.0
	var avant_cycle := periode - t
	if avant_cycle < 0.6:
		rafale = 1.0 - avant_cycle / 0.6
	elif t < 0.5:
		rafale = 1.0 - t / 0.5
	var angle := 0.05 * sin(t * 2.3) + 0.22 * rafale
	_branche.basis = _repos_branche * Basis(Vector3(0.3, 0.0, 1.0).normalized(), angle)


## La vitre du projecteur luit quand il est allumé (l'émission n'éclaire
## rien : c'est la lumière LUM_Projecteur qui compte).
func _preparer_verre() -> void:
	var verre := find_child("OBJ_Verre_Projecteur", true, false) as MeshInstance3D
	if verre == null:
		return
	_verre = StandardMaterial3D.new()
	_verre.albedo_color = Color(0.5, 0.5, 0.46)
	_verre.roughness = 0.15
	_verre.emission_enabled = true
	_verre.emission = Color(1.0, 0.96, 0.85)
	verre.material_override = _verre


## Bords du jardin, à gauche et à droite : des murs invisibles, sans ombre.
func _poser_bords() -> void:
	for x in [-0.6, 11.6]:
		var bord := StaticBody3D.new()
		bord.name = "Bord_%d" % int(x)
		bord.collision_layer = PHYS_MONDE
		bord.collision_mask = 0
		var forme := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.2, 3.0, 13.0)
		forme.shape = b
		bord.add_child(forme)
		add_child(bord)
		bord.position = Vector3(x, 1.5, -6.2)


## L'œil de la tempête tel qu'il est dessiné sur le ciel (le repère
## Oeil_Tempete ramené sur le plan du ciel) : le dernier plan de la démo
## le vise (FinDemo).
func point_oeil() -> Vector3:
	var marque := find_child("Oeil_Tempete", true, false) as Node3D
	var m := to_local(marque.global_position) if marque else centre_ciel + Vector3(taille_ciel.x * 0.2, taille_ciel.y * 0.2, 0.0)
	return to_global(Vector3(m.x, m.y, centre_ciel.z))


## La fin de la démo : plus de projecteur, la nuit seule. Rend l'endroit, à la
## lisière, où le corps nous attend en poussière (FinDemo).
func finir() -> Vector3:
	rythme_actif = false
	oeil_noir = Vector2(3.0, 0.4)
	appliquer(0.0)
	_regler_oeil(1.0)
	return to_global(CORPS_FIN)


## L'œil brille plus fort quand il emporte le corps (0 : comme d'habitude).
func exalter_oeil(x: float) -> void:
	_ciel.set_shader_parameter(&"intensite", lerpf(1.6, 2.6, x))


## Le ciel d'orage, l'œil de la tempête au-dessus de la forêt.
func _poser_ciel() -> void:
	var quad := QuadMesh.new()
	quad.size = taille_ciel
	_ciel = ShaderMaterial.new()
	_ciel.shader = TEMPETE
	_ciel.set_shader_parameter(&"taille", taille_ciel)
	_ciel.set_shader_parameter(&"intensite", 1.6)
	var oeil := Vector2(0.7, 0.7)
	var marque := find_child("Oeil_Tempete", true, false) as Node3D
	if marque:
		var m := to_local(marque.global_position)
		oeil = Vector2((m.x - centre_ciel.x) / taille_ciel.x + 0.5, (m.y - centre_ciel.y) / taille_ciel.y + 0.5)
	_ciel.set_shader_parameter(&"oeil", oeil)
	var ciel := MeshInstance3D.new()
	ciel.name = "Ciel"
	ciel.mesh = quad
	ciel.material_override = _ciel
	ciel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ciel)
	ciel.position = centre_ciel


func _poser_pluie() -> void:
	var etendue_pluie := Vector3(7.0, 0.2, 6.5)
	var p := GPUParticles3D.new()
	p.name = "Pluie"
	p.amount = 1300
	p.lifetime = 1.0
	p.visibility_aabb = AABB(-etendue_pluie - Vector3(1, 9, 1), etendue_pluie * 2.0 + Vector3(2, 11, 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = etendue_pluie
	# Fine, inclinée par le vent, chaque goutte un peu différente ; elle suit
	# sa vitesse (align_y) au lieu de tomber en traits droits.
	pm.direction = Vector3(-0.32, -1.0, 0.05)
	pm.spread = 4.0
	pm.particle_flag_align_y = true
	pm.scale_min = 0.55
	pm.scale_max = 1.25
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(0, -4.0, 0)
	p.process_material = pm
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.005, 0.26)
	var m := StandardMaterial3D.new()
	# Éclairée : la pluie ne se voit que dans la lumière (projecteur, éclair),
	# un peu dans le noir.
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.8, 0.95, 0.35)
	m.emission_enabled = true
	m.emission = Color(0.05, 0.06, 0.08)
	m.backlight_enabled = true
	m.backlight = Color(0.6, 0.65, 0.75)
	m.disable_receive_shadows = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	goutte.material = m
	p.draw_pass_1 = goutte
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = Vector3(5.5, 5.0, -6.5)
