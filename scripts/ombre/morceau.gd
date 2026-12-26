class_name Morceau
extends CharacterBody3D
## Morceau de soi : une goutte de l'ombre, arrachée au prologue quand la
## tempête lui a pris l'enfant. Elle vit, elle a peur, et elle ne sait pas qu'elle est à
## nous.
##
## - Piégée : dans la lumière, elle tremble sur place (elle ne brûle pas, mais
##   n'ose plus bouger) et on ne peut pas l'attraper sans brûler soi-même.
##   Éteindre la lumière la libère.
## - Libre : dans le noir, elle fuit l'ombre, un peu plus vite qu'elle, en
##   évitant la lumière et les murs ; elle tourne lentement. Il faut l'acculer.
## - Récupérée : l'ombre la touche dans le noir. Elle est aspirée, l'ombre
##   grandit un peu et retrouve un pouvoir (Monde.recuperer), avec une courte
##   cinématique (Absorption) : la touche du pouvoir va se ranger en haut à
##   gauche, parmi les morceaux à retrouver.

signal recupere(morceau: Morceau)

const GROUPE := &"morceaux"
const ENCRE := preload("res://shaders/spirit_ink.gdshader")

## Identifiant unique dans le monde (sauvegarde) et pouvoir rendu.
@export var id: StringName = &"morceau"
@export var capacite: StringName = &""
## Ce qu'on comprend en le retrouvant (PenseeDessin), à la place de la démonstration.
@export var pensee: StringName = &""
## Phrase affichée quand on le récupère.
@export_multiline var message := "Un morceau de toi revient."
## Rayon de la goutte, en mètres.
@export var rayon := 0.035
## Distance à laquelle l'ombre lui fait peur.
@export var distance_peur := 0.6
## Vitesse de fuite, rapportée à la vitesse de la flaque.
@export var rapport_vitesse := 1.15
## Vitesse de virage, en rad/s.
@export var virage := 3.0
## Acculée : plus d'issue qui l'éloigne franchement de l'ombre (meilleure
## direction à plus de ~60° de l'opposé). Elle se recroqueville contre le mur
## et ne repart que si une vraie issue se rouvre (`issue_reprise`).
@export_range(-1.0, 1.0) var issue_min := 0.5
@export_range(-1.0, 1.0) var issue_reprise := 0.75
## Au-delà de cette lumière, la goutte est piégée (et l'ombre brûle).
@export var seuil_lumiere := 0.1

enum Etat { LIBRE, PIEGE, ACCULE, RECUPERE }

var etat := Etat.LIBRE
var _capteur: LightSensor
var _visuel: Node3D
var _goutte: MeshInstance3D
var _cap := Vector3.FORWARD
var _t := 0.0
## Qualité de la meilleure issue trouvée (1 : droit à l'opposé de l'ombre).
var _issue := 1.0
var _aspire_par: ShadowController
var _depart := Vector3.ZERO
var _facteur_avant := 1.0
var _gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


func _ready() -> void:
	add_to_group(GROUPE)
	if id in Monde.morceaux:   # déjà récupéré dans cette partie
		set_physics_process(false)
		queue_free()
		return
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = rayon
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = rayon
	forme.shape = sphere
	forme.position.y = rayon
	add_child(forme)
	_capteur = LightSensor.new()
	_capteur.name = "LightSensor"
	_capteur.size = rayon * 1.5
	_capteur.sample_height = rayon * 0.5
	add_child(_capteur)
	_creer_visuel()
	_t = randf() * 10.0
	# Mêmes obstacles à la lumière que pour l'ombre du joueur (la chambre ne
	# compte que ses occulteurs).
	var joueur := _joueur()
	if joueur:
		_capteur.occluder_mask = (joueur.get_node("LightSensor") as LightSensor).occluder_mask


func _physics_process(delta: float) -> void:
	if etat == Etat.RECUPERE:
		return
	_t += delta
	if not is_on_floor():
		velocity.y -= _gravite * delta
	var eclaire := _capteur.get_light_level() > seuil_lumiere
	var etait_acculee := etat == Etat.ACCULE
	etat = Etat.PIEGE if eclaire else Etat.LIBRE
	var joueur := _joueur()
	var voulu := Vector3.ZERO
	if etat == Etat.LIBRE and joueur:
		var ecart := global_position - joueur.global_position
		ecart.y = 0.0
		var d := ecart.length()
		if d < _portee_capture(joueur) and not joueur.is_lit:
			_recuperer(joueur)
			return
		if d < distance_peur:
			var fuite := _fuite(joueur)
			if _issue < (issue_reprise if etait_acculee else issue_min):
				etat = Etat.ACCULE
			else:
				voulu = fuite * joueur.flat_speed * rapport_vitesse
	# Virage limité : la goutte ne repart pas instantanément dans l'autre sens.
	if voulu.length() > 0.001:
		var cible := voulu.normalized()
		var angle := _cap.signed_angle_to(cible, Vector3.UP)
		_cap = _cap.rotated(Vector3.UP, clampf(angle, -virage * delta, virage * delta)).normalized()
		var vitesse := voulu.length() * clampf(_cap.dot(cible), 0.2, 1.0)
		velocity.x = _cap.x * vitesse
		velocity.z = _cap.z * vitesse
	else:
		velocity.x = move_toward(velocity.x, 0.0, 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 4.0 * delta)
	move_and_slide()
	_animer(delta)


## Vrai quand la lumière la retient sur place.
func est_piegee() -> bool:
	return etat == Etat.PIEGE


## Vrai quand elle est recroquevillée contre un mur, l'ombre tout près.
func est_acculee() -> bool:
	return etat == Etat.ACCULE


func _joueur() -> ShadowController:
	for n in get_tree().get_nodes_in_group(&"shadow_player"):
		var sh := n as ShadowController
		if sh and not sh.is_dead and sh.possessed == null:
			return sh
	return null


func _portee_capture(joueur: ShadowController) -> float:
	return rayon + ShadowController.FLAT_RADIUS * joueur.echelle * 0.9


## Meilleure direction de fuite : loin de l'ombre, pas dans la lumière, pas
## dans un mur. Zéro si la goutte est acculée.
func _fuite(joueur: ShadowController) -> Vector3:
	var pas := rayon * 4.0
	var meilleur := Vector3.ZERO
	var score_max := -INF
	var loin := global_position - joueur.global_position
	loin.y = 0.0
	loin = loin.normalized()
	for i in 12:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
		if test_move(global_transform, dir * pas):
			continue
		var p := global_position + dir * pas
		if _capteur.measure_at(p) > seuil_lumiere * 0.5:
			continue
		var score := dir.dot(loin) + 0.3 * dir.dot(_cap)
		if score > score_max:
			score_max = score
			meilleur = dir
	_issue = meilleur.dot(loin) if score_max > -INF else -1.0
	return meilleur


func _recuperer(joueur: ShadowController) -> void:
	etat = Etat.RECUPERE
	velocity = Vector3.ZERO
	var ancien := Monde.facteur_taille()
	Monde.recuperer(id, capacite)
	_aspire_par = joueur
	_depart = global_position
	_facteur_avant = ancien
	Son.jouer(&"saut_flaque", global_position, -6.0, 0.1)
	# La cinématique du retour (et la touche du pouvoir qui va se ranger).
	var niveau := get_tree().current_scene
	if niveau:
		var absorption := Absorption.new()
		absorption.name = "Absorption"
		absorption.ombre = joueur
		absorption.capacite = capacite
		absorption.pensee = pensee
		absorption.morceau = self
		niveau.add_child(absorption)
		absorption.jouer()      # elle la serre contre elle, puis la boit
	else:
		se_laisser_boire()


## Tournée vers `sens` (monde, à plat).
func regarder(sens: Vector3) -> void:
	_cap = sens
	_visuel.rotation.y = atan2(-sens.x, -sens.z)


## Dans ses bras, il ne brille plus d'inquiétude.
func se_calmer() -> void:
	var mat := _goutte.material_override as ShaderMaterial
	create_tween().tween_property(mat, "shader_parameter/rim_strength", 0.55, 0.4)


func se_laisser_boire() -> void:
	_depart = global_position
	var t := create_tween()
	t.tween_method(_aspirer, 0.0, 1.0, 0.7)
	t.tween_callback(_fondre_dans_l_ombre)


## Aspirée vers l'ombre (x de 0 à 1), qui « boit » l'obscurité autour d'elle.
func _aspirer(x: float) -> void:
	if not is_instance_valid(_aspire_par):
		return
	global_position = _depart.lerp(_aspire_par.global_position + Vector3.UP * rayon, x * x)
	_visuel.scale = Vector3.ONE * (1.0 - x * 0.8)
	var absorbe := _aspire_par.get_node_or_null(^"Absorb")
	if absorbe and absorbe.has_method(&"impulsion"):
		absorbe.impulsion(1.0)


func _fondre_dans_l_ombre() -> void:
	if is_instance_valid(_aspire_par):
		_aspire_par.grandir(_aspire_par.echelle * Monde.facteur_taille() / _facteur_avant)
		_aspire_par.ressentir(&"contente", 5.0)
	recupere.emit(self)
	queue_free()


func _creer_visuel() -> void:
	_visuel = allure(rayon)
	add_child(_visuel)
	_goutte = _visuel.get_child(0)


## Une goutte d'encre et ses deux yeux, posée au sol, tournée vers -Z. Le prologue montre les
## mêmes, quand l'éclair les tranche.
static func allure(rayon: float) -> Node3D:
	var mat := ShaderMaterial.new()
	mat.shader = ENCRE
	mat.set_shader_parameter(&"rugosite", 0.3)
	mat.set_shader_parameter(&"speculaire", 0.55)
	mat.set_shader_parameter(&"rim_color", Color(0.5, 0.44, 1.0))
	mat.set_shader_parameter(&"rim_strength", 1.5)
	mat.set_shader_parameter(&"rim_power", 2.0)
	mat.set_shader_parameter(&"ripple", 0.0)
	var visuel := Node3D.new()
	visuel.name = "Visuel"
	var goutte := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = rayon
	sphere.height = rayon * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	goutte.mesh = sphere
	goutte.material_override = mat
	goutte.position.y = rayon
	visuel.add_child(goutte)
	# Deux petits yeux pâles, comme ceux de la flaque.
	var mat_oeil := StandardMaterial3D.new()
	mat_oeil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_oeil.albedo_color = Color(0.85, 0.82, 1.0)
	for cote in [-1.0, 1.0]:
		var oeil := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = rayon * 0.16
		s.height = rayon * 0.24
		oeil.mesh = s
		oeil.material_override = mat_oeil
		oeil.position = Vector3(cote * rayon * 0.35, rayon * 0.35, -rayon * 0.88)
		goutte.add_child(oeil)
	return visuel


## Goutte molle : elle s'écrase et s'étire avec la vitesse, ondule au repos,
## tremble quand elle est piégée, regarde là où elle file.
func _animer(_delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	var etire := clampf(v * 0.6, 0.0, 0.5)
	var souffle := sin(_t * 3.1) * 0.06
	_goutte.scale = Vector3(1.0 + souffle * 0.5, 0.7 - souffle - etire * 0.3, 1.0 + etire)
	_goutte.position = Vector3(0.0, rayon * (0.7 - souffle - etire * 0.3), 0.0)
	if etat == Etat.PIEGE or etat == Etat.ACCULE:
		_goutte.position += Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * rayon * 0.12
	if _cap.length() > 0.001:
		_visuel.rotation.y = atan2(-_cap.x, -_cap.z)
