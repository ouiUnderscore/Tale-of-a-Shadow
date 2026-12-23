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
## - Les éclairs viennent de la forêt : pendant l'éclat, tout ce qui est à
##   découvert brûle ; seules les ombres des choses protègent.
## Un cycle régulier (lisible) : rafale et projecteur, noir, éclair, noir. Les
## noirs durent assez pour aller d'un abri à l'autre (2 à 2,5 m à 0,58 m/s).
##
## Repère de la pièce (Godot) : façade à z = 0 (côté caméra), clôture à
## z = -12, sol à y = 0.

const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")

@export_group("Rythme")
@export var rythme_actif := true
## Durée d'un cycle : rafale, projecteur, noir, éclair, noir.
@export var periode := 14.0
## Le projecteur s'allume au début du cycle, quand la rafale rabat la branche.
@export var duree_projecteur := 4.5
## Où en est le cycle à l'arrivée : juste après une rafale, le temps de
## gagner le dessous du banc avant l'éclair.
@export var depart_cycle := 4.5
## Début des éclairs dans le cycle, et leur suite (durée, niveau) : 0 noir,
## 1 lueur d'annonce (sans danger), 2 éclat (brûle à découvert).
@export var debut_eclair := 10.0
@export var motif_eclair: Array[Vector2] = [
	Vector2(0.08, 1), Vector2(0.12, 0), Vector2(0.08, 1), Vector2(0.35, 0),
	Vector2(0.15, 2), Vector2(0.08, 0), Vector2(0.25, 2)]
## Énergie de la lueur d'annonce, en part de celle de l'éclat.
@export var part_annonce := 0.02

@export_group("Ciel et pluie")
@export var taille_ciel := Vector2(44.0, 20.0)
@export var centre_ciel := Vector3(5.5, 6.0, -27.0)
@export var pluie := true
## Part du faisceau du projecteur dans la brume (1 = réglage de Godot).
@export var brume_projecteur := 0.3

var _projecteur: Light3D
var _eclair: DirectionalLight3D
var _energie_eclair := 7.5
var _branche: Node3D
var _repos_branche := Basis.IDENTITY
var _t := 0.0
var _niveau_eclair := 0
var _ciel: ShaderMaterial
var _phase := 0.0
var _verre: StandardMaterial3D


func _preparer() -> void:
	_poser_bords()
	_projecteur = find_child("LUM_Projecteur", true, false) as Light3D
	if _projecteur:
		# Moins de brume laiteuse dans le faisceau (rendu seulement : le
		# capteur de lumière ne voit pas la brume).
		_projecteur.light_volumetric_fog_energy = brume_projecteur
	_eclair = find_child("LUM_Eclair", true, false) as DirectionalLight3D
	if _eclair:
		_energie_eclair = _eclair.light_energy
		_eclair.directional_shadow_max_distance = 30.0
	_branche = find_child("OBJ_Branche", true, false) as Node3D
	if _branche:
		_repos_branche = _branche.basis
	_preparer_verre()
	_poser_ciel()
	if pluie:
		_poser_pluie()
	appliquer(0.0)


func _entrer() -> void:
	Son.ambiance(&"orage", -2.0, 1.5)
	appliquer(depart_cycle)


func _process(delta: float) -> void:
	_phase += delta * 0.05
	if _ciel:
		_ciel.set_shader_parameter(&"phase", _phase)
	if not active:
		return
	if rythme_actif:
		_t = fmod(_t + delta, periode)
	appliquer(_t)


## Pose l'état du jardin `t` secondes après le début d'un cycle (les tests
## s'en servent pour figer un instant).
func appliquer(t: float) -> void:
	_t = t
	var allume := projecteur_allume(t) if rythme_actif else false
	if _projecteur:
		_projecteur.visible = allume
	if _verre:
		_verre.emission_energy_multiplier = 6.0 if allume else 0.0
	var avant := _niveau_eclair
	_niveau_eclair = niveau_eclair(t) if rythme_actif else 0
	if _eclair:
		_eclair.visible = _niveau_eclair > 0
		_eclair.light_energy = _energie_eclair * (1.0 if _niveau_eclair == 2 else part_annonce)
	if _ciel:
		_ciel.set_shader_parameter(&"eclair", [0.0, 0.25, 1.0][_niveau_eclair])
		_ciel.set_shader_parameter(&"trait", 1.0 if _niveau_eclair == 2 else 0.0)
	if _niveau_eclair == 2 and avant != 2 and active:
		if _ciel:
			_ciel.set_shader_parameter(&"graine", randf() * 10.0)
		get_tree().create_timer(0.7).timeout.connect(Son.jouer.bind(&"tonnerre", null, -3.0, 0.05))
	_bouger_branche(t)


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
	p.amount = 2200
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
