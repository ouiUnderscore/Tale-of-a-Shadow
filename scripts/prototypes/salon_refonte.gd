extends PieceGrise
## Le salon refait (refonte du 23/12), avec son décor (Blender,
## tools/blender/salon_refonte.py et hall_refonte.py), et le hall : la lumière de la
## télé traverse les deux, l'énigme se joue de l'une à l'autre.
## Cotes : tools/plans/carte_maison.py ; conception : docs/refonte_maison.md.
##
## Le fusible (le tableau de la cave ; ici, un boîtier provisoire sur la porte de la cave) :
##     entrée : le perron et la lanterne de la terrasse. Par la baie, elle
##              éclaire le dessus du pouf : on n'y tient pas debout ;
##     salon  : la télé. Elle éclaire aussi le dessus du pouf, sur toutes les
##              chaînes. Porte ouverte, sur la neige, l'ombre du portemanteau
##              file jusqu'à la porte d'entrée ;
##     cave   : l'ampoule de la cave. Le salon est tout noir : debout sur le
##              pouf, on tire l'écharpe pendue à la poignée.
## La porte s'ouvre vers le salon et bute sur le pouf : il faut le pousser.

## La poignée est trop haute : on tire l'écharpe, et seulement depuis le pouf.
class Echarpe extends Interactable:
	func can_interact(shadow: ShadowController) -> bool:
		return super(shadow) and shadow.global_position.y > 0.3


const CIRCUITS: Array[StringName] = [&"entree", &"salon", &"cave"]
const NOMS := {&"entree": "entrée", &"salon": "salon", &"cave": "cave"}
const CHAINES: Array[StringName] = [&"film", &"meteo", &"dessin", &"neige"]
const DOSSIER := "res://assets/levels/salon/salon_chaine_%s_diff.jpg"
## La lumière de la télé, par chaîne ; `exposition` : l'œil s'y habitue quand on
## est au salon (part de l'exposition de la pièce ; le capteur n'en dépend pas). Même la plus sombre fait retomber en
## flaque sur le pouf ; seule la neige porte une ombre franche jusqu'à l'entrée.
const REGLAGES := {
	&"film": {"energie": 9.0, "couleur": Color(0.4, 0.5, 1.0), "ecran": 0.5, "exposition": 0.8},
	&"meteo": {"energie": 6.0, "couleur": Color(0.6, 0.8, 0.95), "ecran": 0.6, "exposition": 0.8},
	&"dessin": {"energie": 5.6, "couleur": Color(1.0, 0.85, 0.6), "ecran": 0.6, "exposition": 0.75},
	&"neige": {"energie": 18.0, "couleur": Color(0.92, 0.95, 1.0), "ecran": 0.9, "exposition": 0.32},
}
const COULEURS_DESSIN := [Color(1.0, 0.85, 0.6), Color(0.6, 0.85, 1.0), Color(0.75, 1.0, 0.6), Color(1.0, 0.6, 0.6)]
const FOND_BAIE := preload("res://assets/levels/salon/salon_vue_baie_fond_diff_1k.jpg")
const LANTERNE := {
	true: preload("res://assets/levels/salon_refonte/vue_lanterne_allumee_1k.png"),
	false: preload("res://assets/levels/salon_refonte/vue_lanterne_eteinte_1k.png"),
}

const FOND_PALIER := preload("res://assets/levels/hall/hall_vue_palier_diff_1k.jpg")
const LARGEUR_PORTE := 0.8
const RAYON_POUF := 0.25

## Vitesse de la porte qui s'ouvre d'elle-même (degrés par seconde).
@export var vitesse_porte: float = 55.0

## La lueur de la vitre d'entrée, perron allumé.
@export var lueur_vitre: float = 0.8

var fusible: StringName = &"entree"
var chaine: StringName = &"film"
## L'écharpe est tirée : la porte pousse vers le salon.
var deverrouillee := false
var porte_ouverte := false
var reussi := false
var pouf: CharacterBody3D
var angle_porte := 0.0

var _tele: OmniLight3D
var _terrasse: OmniLight3D
var _perron: OmniLight3D
var _ampoule: OmniLight3D
var _ecran: MeshInstance3D
var _mat_ecran: StandardMaterial3D
var _vue: ShaderMaterial
var _mat_vitre: StandardMaterial3D
var _atlas: Array = []
var _pivot: Node3D
var _echarpe: Echarpe
var _corps_porte: Array[CollisionObject3D] = []
var _etiquette: Label
var _en_geste := false
var _plan_vu := false
var _au_salon := false
var _temps := 0.0
var _exposition := -1.0


func _preparer() -> void:
	_tele = find_child("LUM_Tele", true, false) as OmniLight3D
	_terrasse = find_child("LUM_Terrasse", true, false) as OmniLight3D
	for l in [_tele, _terrasse]:
		l.light_size = 0.0      # des ombres nettes, comme le capteur les voit
	_ecran = find_child("OBJ_Ecran_Tele", true, false) as MeshInstance3D
	_mat_ecran = StandardMaterial3D.new()
	_mat_ecran.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var baie := find_child("SET_Baie_Vitre", true, false) as MeshInstance3D
	_vue = poser_vue(baie, FOND_BAIE, null, 0.45, LANTERNE[true])
	_vue.set_shader_parameter(&"profondeur", 4.0)
	_vue.set_shader_parameter(&"profondeur_proche", 1.0)
	_preparer_porte()
	_preparer_pouf()
	_preparer_telecommande()
	_hall()
	_cameras()
	ombre.poser_depart(Transform3D(Basis.IDENTITY, _m(4.9, 5.2, 0.02)))
	ombre.etirement_fini.connect(func(passe: bool):
		if passe:
			ombre.sonder_etirement = false)
	appliquer()


func _entrer() -> void:
	ombre.peut_etirer = true        # appris dans la cuisine
	ombre.sonder_etirement = true
	_message("Salon et hall refaits.  R : tout recommencer", Control.PRESET_TOP_RIGHT, 16)
	_etiquette = _message("", Control.PRESET_CENTER_TOP, 18)
	_ecrire_fusible()


# --- Le courant et la télé --------------------------------------------------------

func poser_fusible(circuit: StringName) -> void:
	fusible = circuit
	appliquer()
	_ecrire_fusible()


func appliquer() -> void:
	var r: Dictionary = REGLAGES[chaine]
	_tele.visible = fusible == &"salon"
	_tele.light_energy = r.energie
	_tele.light_color = r.couleur
	_mat_ecran.albedo_texture = load(DOSSIER % chaine)
	_mat_ecran.albedo_color = Color(r.ecran, r.ecran, r.ecran) if _tele.visible else Color(0.015, 0.015, 0.02)
	_mat_ecran.uv1_offset = Vector3.ZERO
	_ecran.set_surface_override_material(0, _mat_ecran)
	var entree := fusible == &"entree"
	_terrasse.visible = entree
	_perron.visible = entree
	_mat_vitre.emission_enabled = entree
	_vue.set_shader_parameter(&"proche", LANTERNE[entree])
	_ampoule.visible = fusible == &"cave"


func _ecrire_fusible() -> void:
	if _etiquette:
		_etiquette.text = "Fusible : %s" % NOMS[fusible]


func _sur_tableau(_o: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	await get_tree().create_timer(ombre.geste_vers(_m(5.38, 5.6, 0.25))).timeout
	Son.jouer(&"action_cle", ombre.global_position, -8.0, 0.1)
	poser_fusible(CIRCUITS[(CIRCUITS.find(fusible) + 1) % CIRCUITS.size()])
	_en_geste = false


func _sur_telecommande(_o: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	var cible := centre(find_child("OBJ_Telecommande", true, false) as MeshInstance3D)
	await get_tree().create_timer(ombre.geste_vers(cible)).timeout
	Son.jouer(&"action_cle", cible, -8.0, 0.1)
	chaine = CHAINES[(CHAINES.find(chaine) + 1) % CHAINES.size()]
	appliquer()
	_en_geste = false


## L'œil s'habitue à la télé, au salon ; dans le hall, il reste à la nuit.
func _regler_exposition(delta: float) -> void:
	var env := (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	if _exposition < 0.0:
		_exposition = env.tonemap_exposure
	var part: float = REGLAGES[chaine].exposition if _tele.visible and _au_salon else 1.0
	env.tonemap_exposure = lerpf(env.tonemap_exposure, _exposition * part, 1.0 - exp(-7.0 * delta))


func _exit_tree() -> void:
	if _atlas.size() == 2:
		get_viewport().positional_shadow_atlas_quad_0 = _atlas[0]
		get_viewport().positional_shadow_atlas_quad_1 = _atlas[1]


func _process(delta: float) -> void:
	if niveau and _tele:
		_regler_exposition(delta)
	if _tele == null or not _tele.visible:
		return
	_temps += delta
	var energie: float = REGLAGES[chaine].energie
	match chaine:
		&"neige":
			_mat_ecran.uv1_offset = Vector3(randf(), randf(), 0.0)
			_tele.light_energy = energie * randf_range(0.93, 1.0)
		&"dessin":
			_tele.light_color = COULEURS_DESSIN[int(_temps / 1.6) % COULEURS_DESSIN.size()]
			_tele.light_energy = energie * (1.05 + 0.05 * sin(_temps * 2.3))


# --- La porte et le pouf ------------------------------------------------------------

func _sur_echarpe(_o: ShadowController) -> void:
	if deverrouillee or _en_geste:
		return
	_en_geste = true
	await get_tree().create_timer(ombre.geste_vers(_echarpe.global_position)).timeout
	deverrouillee = true
	_echarpe.monitorable = false
	Son.jouer(&"action_cle", _echarpe.global_position, -6.0, 0.05)
	_en_geste = false


## Jusqu'où la porte peut tourner avant de toucher le pouf (degrés).
func angle_libre() -> float:
	var p := pouf.global_position - _pivot.global_position
	var d := Vector2(p.x, p.z).length()
	var r := RAYON_POUF + 0.02
	if d - r > LARGEUR_PORTE:
		return 90.0
	var vers := rad_to_deg(atan2(-p.x, p.z))
	# Demi-angle que le pouf occupe, vu de la charnière, dans l'arc du battant.
	var demi := rad_to_deg(asin(clampf(r / d, 0.0, 1.0)))
	if d > LARGEUR_PORTE:
		demi = rad_to_deg(acos(clampf((d * d + LARGEUR_PORTE * LARGEUR_PORTE - r * r) / (2.0 * d * LARGEUR_PORTE), -1.0, 1.0)))
	if vers < -demi:
		return 90.0             # il est passé dans le hall
	return clampf(vers - demi, 0.0, 90.0)


func _physics_process(delta: float) -> void:
	if ombre == null or _pivot == null:
		return
	if deverrouillee:
		var avant := angle_porte
		angle_porte = move_toward(angle_porte, angle_libre(), vitesse_porte * delta)
		_pivot.rotation.y = -deg_to_rad(angle_porte)
		# En mouvement, elle ne coince pas l'ombre ; elle arrête la lumière.
		for c in _corps_porte:
			c.collision_layer = PHYS_OCCULTEUR | (PHYS_MONDE if is_equal_approx(avant, angle_porte) else 0)
		if angle_porte > 88.0 and not porte_ouverte:
			porte_ouverte = true
	# Une mort ramène au bord de la pièce où l'on est : au salon, sous le
	# canapé, dans le noir quel que soit le fusible.
	var x := ombre.global_position.x
	if x < -0.3 and not _au_salon:
		_au_salon = true
		ombre.noter_depart(Transform3D(Basis.IDENTITY, (repere(&"Sous_Canape") as Node3D).global_position + Vector3.UP * 0.01))
	elif x > 0.3 and _au_salon:
		_au_salon = false
		ombre.noter_depart(Transform3D(Basis.IDENTITY, _m(4.9, 5.2, 0.02)))
	if not _plan_vu and x > 0.3 and porte_ouverte and _tele.visible and chaine == &"neige" and not ombre.is_in_action():
		_plan_vu = true
		_plan_ombre()


## Au retour dans le hall, porte ouverte et télé sur la neige : un plan court
## suit l'ombre du portemanteau jusqu'à la porte d'entrée.
func _plan_ombre() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	ombre.bloquer_commandes(20.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueOmbre"
	niveau.add_child(cin)
	cin.demarrer(cam)
	cin.plan(_m(2.6, 3.4, 1.5), _m(2.1, 5.3, 0.5), 1.2, 52.0)
	await get_tree().create_timer(1.7).timeout
	cin.plan(_m(3.3, 3.7, 1.4), _m(4.05, 5.95, 0.15), 1.8, 50.0)
	await get_tree().create_timer(2.8).timeout
	await cin.terminer(0.9)
	ombre.debloquer_commandes()


func _preparer_porte() -> void:
	_pivot = Node3D.new()
	_pivot.name = "Pivot_Porte"
	add_child(_pivot)
	_pivot.global_position = repere(&"Charniere").global_position
	for nom in ["OBJ_Porte_Salon", "OBJ_Porte_Salon_Moulures", "OBJ_Poignee_Salon", "OBJ_Echarpe"]:
		var o := find_child(nom, true, false) as Node3D
		o.reparent(_pivot)
		for c in o.find_children("*", "CollisionObject3D", true, false):
			_corps_porte.append(c)
			(c as CollisionObject3D).collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
	_echarpe = Echarpe.new()
	_echarpe.name = "Echarpe"
	_echarpe.requires_human_form = true
	_echarpe.prompt = "Tirer"
	_echarpe.prompt_height = 0.2
	_echarpe.add_child(_sphere(0.32))
	_pivot.add_child(_echarpe)
	_echarpe.position = Vector3(-0.06, 0.7, 0.66)
	_echarpe.interacted.connect(_sur_echarpe)


## Même montage que les bottes du hall : le corps se pousse, le décor fait l'ombre.
func _preparer_pouf() -> void:
	var visuel := find_child("OBJ_Pouf", true, false) as MeshInstance3D
	var passepoil := find_child("OBJ_Pouf_Passepoil", true, false) as Node3D
	pouf = CharacterBody3D.new()
	pouf.name = "Pouf"
	pouf.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	pouf.collision_layer = PHYS_MONDE
	pouf.collision_mask = PHYS_MONDE
	add_child(pouf)
	pouf.global_position = visuel.global_position
	retenir_depart(pouf)
	visuel.reparent(pouf)
	passepoil.reparent(pouf)
	for c in visuel.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = PHYS_OCCULTEUR
	var h := visuel.get_aabb().size.y
	var forme := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RAYON_POUF
	cyl.height = h - 0.01
	forme.shape = cyl
	forme.position.y = h * 0.5 + 0.005
	pouf.add_child(forme)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.45
	var zone := _sphere(0.22)
	zone.position.y = 0.12
	prise.add_child(zone)
	pouf.add_child(prise)


## Sur l'accoudoir : du sol, ou de dessous le canapé, la flaque y tend un bras.
func _preparer_telecommande() -> void:
	var zone := Interactable.new()
	zone.name = "Telecommande"
	zone.prompt = "Zapper"
	zone.prompt_height = 0.15
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.95, 0.66, 0.35)
	forme.shape = boite
	forme.position = Vector3(0.0, -0.33, 0.0)
	zone.add_child(forme)
	add_child(zone)
	zone.global_position = centre(find_child("OBJ_Telecommande", true, false) as MeshInstance3D) + Vector3(0.15, 0.0, 0.0)
	zone.interacted.connect(_sur_telecommande)


# --- Le hall (tools/blender/hall_refonte.py) -----------------------------------------

func _hall() -> void:
	_perron = find_child("LUM_Perron", true, false) as OmniLight3D
	_ampoule = find_child("LUM_Ampoule_Cave", true, false) as OmniLight3D
	for l in [_perron, _ampoule]:
		l.light_size = 0.0
	# Des portes de 4 cm : avec le décalage d'ombre par défaut, la lumière
	# perçait au travers.
	for l in [_perron, _ampoule, _terrasse]:
		l.shadow_bias = 0.03
	# Peu de lampes ici : la plus grande a droit à tout un quart de l'atlas,
	# sinon les ombres de la télé, à 10 m, sont en escalier.
	var vue := get_viewport()
	_atlas = [vue.positional_shadow_atlas_quad_0, vue.positional_shadow_atlas_quad_1]
	vue.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	vue.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	# La lune : des ombres nettes, comme le capteur les voit.
	var lune := find_child("LUM_Lune", true, false) as DirectionalLight3D
	lune.light_angular_distance = 0.0
	lune.shadow_bias = 0.03          # sinon elle perce la façade, en points blancs
	lune.shadow_normal_bias = 1.0
	# La vitre givrée de l'entrée luit quand le perron est allumé : de tout le
	# hall, on lit s'il brûle encore.
	var vitre := find_child("SET_Porte_Entree_Vitre", true, false) as MeshInstance3D
	_mat_vitre = StandardMaterial3D.new()
	_mat_vitre.albedo_color = Color(0.3, 0.33, 0.38)
	_mat_vitre.roughness = 0.35
	_mat_vitre.emission = Color(1.0, 0.72, 0.4)
	_mat_vitre.emission_energy_multiplier = lueur_vitre
	vitre.material_override = _mat_vitre
	var palier := find_child("SET_Fenetre_Palier_Vitre", true, false) as MeshInstance3D
	poser_vue(palier, FOND_PALIER, null, 0.5).set_shader_parameter(&"profondeur", 6.0)
	var eau := ShaderMaterial.new()
	eau.shader = preload("res://shaders/filet_eau.gdshader")
	(find_child("SET_Filet_Eau", true, false) as MeshInstance3D).material_override = eau
	# La salle de bain n'est pas encore refaite : sa porte arrête l'ombre.
	var bouchon := StaticBody3D.new()
	bouchon.name = "Bouchon_Bain"
	bouchon.collision_layer = PHYS_MONDE
	var plein := CollisionShape3D.new()
	var bloc := BoxShape3D.new()
	bloc.size = Vector3(0.1, 0.4, 0.9)
	plein.shape = bloc
	bouchon.add_child(plein)
	add_child(bouchon)
	bouchon.position = _m(6.46, 5.45, 3.0)
	var tableau := Interactable.new()
	tableau.name = "Tableau_Cave"
	tableau.prompt = "Déplacer le fusible"
	tableau.prompt_height = 0.2
	tableau.add_child(_sphere(0.25))
	add_child(tableau)
	tableau.position = _m(5.35, 5.6, 0.2)
	tableau.interacted.connect(_sur_tableau)
	# La sortie, sur le perron.
	var zone := ExitZone.new()
	zone.name = "Sortie_Perron"
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var boite := BoxShape3D.new()
	boite.size = Vector3(1.6, 0.8, 0.9)
	forme.shape = boite
	zone.add_child(forme)
	add_child(zone)
	zone.position = _m(4.05, 6.58, 0.4)
	zone.reached.connect(_arrivee)


func _arrivee() -> void:
	if ombre.etiree:
		await ombre.etirement_fini
	reussi = true
	ombre.bloquer_commandes(3600.0)
	_message("Dehors : l'énigme est résolue.\nR pour recommencer", Control.PRESET_CENTER, 30)


# --- Les caméras -----------------------------------------------------------------------

func _cameras() -> void:
	_camera("Salon", _m(-4.2, -1.75, 4.6), _m(-3.45, 3.3, 0.2), Vector3(-3.6, 1.2, -3.0), Vector3(6.9, 3.2, 6.0))
	_camera("Hall", _m(2.5, -1.7, 4.4), _m(3.0, 3.9, 0.2), Vector3(3.45, 0.3, -3.5), Vector3(6.4, 1.4, 9.0))
	_camera("Etage", _m(3.2, -1.9, 4.9), _m(3.4, 4.6, 2.1), Vector3(3.45, 2.7, -3.5), Vector3(6.4, 3.4, 9.0))


func _camera(nom: String, place: Vector3, vise: Vector3, milieu: Vector3, taille: Vector3) -> void:
	var cam := FixedCamera.new()
	cam.name = "Cam" + nom
	cam.fov = 58.0
	cam.position = place
	cam.aim_point = vise
	cam.max_drift = 0.3
	cam.target = ombre
	add_child(cam)
	var zone := CameraZone.new()
	zone.name = "Zone" + nom
	zone.camera = cam
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	zone.add_child(forme)
	zone.position = milieu
	add_child(zone)
