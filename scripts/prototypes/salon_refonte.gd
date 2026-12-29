extends PieceGrise
## La maison refaite (refonte du 23/12), d'un seul tenant, sauf la cuisine :
## le hall et son étage, la salle de bain, la cave et le salon. Décor :
## tools/blender/{hall,bain,cave,salon}_refonte.py. Cotes :
## tools/plans/carte_maison.py ; conception : docs/refonte_maison.md.
##
## On sort de la chambre, à l'étage, et l'on fait le tour du hall. Quand on a vu
## que l'entrée et la cave sont fermées, une fuite descend l'escalier et passe
## sous la porte de la cave (fuite.gd) ; on la remonte jusqu'à la salle de bain
## (bain_refonte.gd). Par la bonde, on coule dans la cuisine
## (cuisine_refonte.tscn), et l'on revient ici, étiré sous sa porte, sur le
## palier de la cave. Le
## fusible du tableau alimente un seul circuit :
##     entrée : tout ce qui éclaire dehors. La lampe de l'allée barre la cave ;
##              le perron, la porte d'entrée ; la lanterne de la terrasse, par
##              la baie, le dessus du pouf : on n'y tient pas debout ;
##     cave   : la lampe de chantier, au sol de la cave. Elle éclaire la porte du
##              hall par en dessous : l'ombre d'un poteau de la rampe y monte
##              jusqu'au verrou, et la main avec elle. La porte reste ouverte ;
##     salon  : la télé. Dans les noirs du film, debout sur le pouf, on tire
##              l'écharpe pendue à la poignée ; sur la neige, porte ouverte,
##              l'ombre du portemanteau va jusqu'à la porte d'entrée.
## Un aller-retour obligé : le verrou veut la cave, la sortie veut le salon.
## La porte s'ouvre vers le salon et bute sur le pouf : il faut le pousser.

## La poignée est trop haute : on tire l'écharpe, et seulement depuis le pouf.
class Echarpe extends Interactable:
	func can_interact(shadow: ShadowController) -> bool:
		# Les pieds sur quelque chose : en sautant du sol, on l'attraperait sans le pouf.
		return super(shadow) and shadow.global_position.y > 0.3 and shadow.is_on_floor()


## L'ordre du tableau, de gauche à droite comme sur l'étiquette. Chaque place
## ouvre quelque chose : l'entrée fait l'ombre qui mène au tableau ; la cave,
## celle qui monte au verrou du hall ; le salon allume la télé.
const CIRCUITS: Array[StringName] = [&"entree", &"cave", &"salon"]
const CUISINE := "res://scenes/prototypes/cuisine_refonte.tscn"
const JARDIN := "res://scenes/levels/jardin.tscn"
const EMPLACEMENTS: Array[StringName] = [&"entree", &"cave", &"salon"]
const VOYANTS := {&"entree": "OBJ_Voyant_Entree", &"salon": "OBJ_Voyant_Salon", &"cave": "OBJ_Voyant_Cave"}
## Ce que la maison garde quand on la quitte par la bonde (voir `_laisser`).
const GARDE: Array[StringName] = [&"fusible", &"chaine", &"deverrouillee", &"porte_ouverte", &"cave_ouverte",
		&"_plan_perron_vu", &"_plan_courant_vu", &"_plan_ampoule_vu", &"_plan_vu", &"_aide_vue"]
const PAS_EMPLACEMENT := 0.35 / 3.0
## Où l'on arrive : de la chambre, de la cuisine.
const ETAGE := Vector3(0.6, 2.82, -5.4)
const PALIER_CAVE := Vector3(6.12, 0.02, -5.6)
## Force du reflet, sur le parquet, du jour sous la porte de la cuisine.
const REFLET_JOUR := 0.09
const FOND_SOUPIRAIL := preload("res://assets/levels/cave/cave_vue_soupirail_fond_diff_1k.jpg")
## La lampe du perron, dehors : d'où vient la lumière qui entre dans la cave.
const LAMPE_SOUPIRAIL := {
	true: preload("res://assets/levels/cave_refonte/vue_lampe_soupirail_allumee_1k.png"),
	false: preload("res://assets/levels/cave_refonte/vue_lampe_soupirail_eteinte_1k.png"),
}
const FOND_SOUPIRAIL_NUIT := preload("res://assets/levels/cave/cave_vue_soupirail_fond_nuit_diff_1k.jpg")
## La caméra du palier est au-dessus de l'escalier, face à la façade : elle voit
## ses deux portes, celle de la cuisine d'où l'on vient et celle du hall. (Avant,
## elle filmait au travers du mur de la cuisine : on se croyait téléporté.)
## De la cave, elle ne voit que l'escalier ; du hall, on la voit par sa porte.
const TRAVERSE_AU_PALIER := ["SET_Perron", "SET_Allee"]
const CAVE_VUE_DU_PALIER := ["SET_Palier", "SET_Marches", "SET_Contremarches", "SET_Limons", "SET_Rampe", "SET_Mur_Gauche",
		"SET_Fuite_Cave", "SET_Cable_Perron"]
const CAVE_VUE_DU_HALL := ["SET_Palier", "SET_Marches", "SET_Contremarches", "SET_Limons", "SET_Fuite_Cave", "SET_Cable_Perron"]
const Tuyau := preload("res://scripts/prototypes/tuyau_refonte.gd")
## Ce qui coule encore du raccord, une fois qu'il a lâché.
const JET_APRES := 0.25
const Fuite := preload("res://scripts/prototypes/fuite.gd")
## Ce que donne la télécommande, dans l'ordre. Elle n'éteint pas la télé : le
## noir ne se trouve qu'au tableau.
## La neige n'en est pas une : c'est la télé sans antenne.
const CHAINES: Array[StringName] = [&"film", &"dessin", &"meteo"]
const SONS_TELE := {&"film": "ambiance/tele_film", &"dessin": "ambiance/tele_dessin", &"meteo": "ambiance/tele_meteo", &"neige": "ambiance/tele_neige"}
const IMAGES := {
	&"film": "res://assets/levels/salon/salon_chaine_film_diff.jpg",
	&"dessin": "res://assets/levels/salon_refonte/chaine_dessin_diff.jpg",
	&"meteo": "res://assets/levels/salon_refonte/chaine_meteo_diff.jpg",
	&"neige": "res://assets/levels/salon/salon_chaine_neige_diff.jpg",
}
## La lumière de la télé, par chaîne ; `exposition` : l'œil s'y habitue quand on
## est au salon (part de l'exposition de la pièce ; le capteur n'en dépend pas),
## mais pas trop : une lumière faible doit rester sombre à l'écran. Pour le
## `bas` : la lumière vient du bas de l'écran (le feu du dessin animé, le soleil
## de la météo), et les ombres grimpent aux murs. Rasante, elle éclaire moins le
## sol et le pouf : il lui faut plus de force. Pour le
## film, l'œil s'ouvre pendant les noirs. Toutes font retomber en flaque sur le
## pouf ; seule la neige porte une ombre franche jusqu'à l'entrée. Le soleil passe
## bas et loin : sa `portee` est plus courte (m), l'ombre pâlit au pied de la porte.
const REGLAGES := {
	&"film": {"energie": 0.0, "couleur": Color(0.4, 0.5, 1.0), "ecran": 0.02, "exposition": 0.38},
	&"meteo": {"energie": 12.6, "portee": 15.0, "bas": true, "couleur": Color(0.6, 0.8, 0.95), "ecran": 0.6, "exposition": 0.38},
	&"dessin": {"energie": 10.5, "bas": true, "couleur": Color(1.0, 0.85, 0.6), "ecran": 0.6, "exposition": 0.38},
	&"neige": {"energie": 18.0, "couleur": Color(0.92, 0.95, 1.0), "ecran": 0.9, "exposition": 0.32},
}
## Le film : entre deux scènes, l'écran est noir (REGLAGES), et le salon avec :
## on traverse, on se redresse, on monte sur le pouf. Pendant une scène (ceci),
## on s'abrite ; trop faible pour porter une ombre jusqu'à la porte d'entrée.
## À chaque plan, l'image se retourne : la lune saute d'un côté à l'autre, et les
## ombres avec elle.
const FILM_JOUR := {"energie": 7.0, "couleur": Color(0.75, 0.82, 1.0), "ecran": 0.9}
## Le feu du dessin animé.
const COULEURS_DESSIN := [Color(1.0, 0.8, 0.5), Color(1.0, 0.72, 0.42), Color(1.0, 0.86, 0.58), Color(1.0, 0.76, 0.46)]
## Hauteur de la lumière quand elle vient du bas de l'écran (m), et le soleil de la
## météo : d'un bout à l'autre du bandeau (y du salon), un aller-retour en
## `soleil_tour` secondes, en s'arrêtant un peu à chaque bout.
const TELE_BAS := 0.62
const SOLEIL := [0.8, 1.8]
## Le fauteuil roule de ça vers la télé (m) : son ombre atteint alors l'antenne.
const COURSE_FAUTEUIL := 1.2
## Le vrai jardin, photographié en plans séparés (tools/textures/vues_fenetres.gd).
const FOND_BAIE := preload("res://assets/levels/salon_refonte/vue_baie_loin_1k.png")
const JARDIN_BAIE := {
	true: preload("res://assets/levels/salon_refonte/vue_baie_milieu_allumee_1k.png"),
	false: preload("res://assets/levels/salon_refonte/vue_baie_milieu_eteinte_1k.png"),
}
const LANTERNE := {
	true: preload("res://assets/levels/salon_refonte/vue_lanterne_allumee_1k.png"),
	false: preload("res://assets/levels/salon_refonte/vue_lanterne_eteinte_1k.png"),
}

const FORET_PALIER := preload("res://assets/levels/hall_refonte/vue_palier_foret_1k.png")
const JARDIN_PALIER := preload("res://assets/levels/hall_refonte/vue_palier_jardin_1k.png")
const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")
const LARGEUR_PORTE := 0.8
const RAYON_POUF := 0.25

## Vitesse de la porte qui s'ouvre d'elle-même (degrés par seconde).
@export var vitesse_porte: float = 55.0

## L'œil, dans la cave (part de l'exposition de la maison).
@export var exposition_cave: float = 1.2
## L'œil, dans la salle de bain.
@export var exposition_bain: float = 0.64
## Et son ambiance : la tache de lune cesse d'être blanche, le noir reste aussi lisible.
@export var ambiance_bain: float = 0.36
## Dans le hall et l'escalier, la lueur bleue générale : on doit y lire les marches,
## les portes et les meubles. Elle n'éclaire que l'image : le capteur l'ignore.
@export var ambiance_hall: float = 0.23
## Le film (s) : le noir entre deux scènes, la scène, et le passage de l'un à l'autre.
@export var film_noir: float = 8.0
@export var film_jour: float = 4.0
@export var film_passage: float = 0.35
@export var film_plan: float = 0.8
## De combien la lune est à côté du milieu de l'écran (m).
@export var film_lune: float = 0.3
## Au salon, le pouf éclairé, avant que la flaque ait une idée (s).
@export var delai_aide: float = 50.0
@export var soleil_tour: float = 8.0
## Au salon, une ombre large de deux fois ça se découpe encore (m).
@export var demi_largeur_salon: float = 6.0
## Au hall et au salon, à l'ombre, on va plus vite (ShadowController.allure).
@export_range(1.0, 2.0) var allure_grande_piece: float = 1.4
## La lueur de la vitre d'entrée, perron allumé.
@export var lueur_vitre: float = 0.8

var fusible: StringName = &"entree"
var chaine: StringName = &"film"
## L'écharpe est tirée : la porte pousse vers le salon.
var deverrouillee := false
var porte_ouverte := false
var reussi := false
var pouf: CharacterBody3D
var fauteuil: CharacterBody3D
## L'antenne est tombée : la télé n'a plus que de la neige.
var antenne_tombee := false
var angle_porte := 0.0

var _tele: OmniLight3D
var _tele_y := 0.0
var _tele_h := 0.0
var _tele_portee := 0.0
var _ecran_x := 0.0
var _demi_largeur := 0.7
var _soleil: MeshInstance3D
var _antenne: CharacterBody3D
var _terrasse: OmniLight3D
var _perron: OmniLight3D
var _ampoule: OmniLight3D
var _ecran: MeshInstance3D
var _mat_ecran: StandardMaterial3D
var _vue: ShaderMaterial
var _mat_vitre: ShaderMaterial
var _pivot: Node3D
var _echarpe: Echarpe
var _corps_porte: Array[CollisionObject3D] = []
var _allee: SpotLight3D
var _renvoi: OmniLight3D
var _vue_soupirail: ShaderMaterial
var _verre_ampoule: MeshInstance3D
var _verres: Array[Material] = []
var _fusibles: Array[Node3D] = []
var _fusibles_x: Array[float] = []
var _voyants: Array[StandardMaterial3D] = []
var _tableau: Interactable
## Le verrou de la porte du hall : la main étirée l'attrape (Grabbable).
var _verrou: CharacterBody3D
var _lune: DirectionalLight3D
var _ciel: ShaderMaterial
var _vue_ciel: SubViewport
var _phase := 0.0
@onready var bain := $Bain as Piece
## Dans le hall : à l'étage ?
var _en_haut := false
var _pivot_cave: Node3D
var _corps_porte_cave: Array[CollisionObject3D] = []
## maillage → [son décor, son ombre d'origine, vu du hall, vu du palier]
var _maillages := {}
var _plan_ampoule_vu := false
var _plan_perron_vu := false
var _plan_courant_vu := false
var _plonge := false
## L'eau du hall, celle de la salle de bain et celle de la cave.
var _fuites: Array[Fuite] = []
var _sons_tele := {}
var _sons_eau: Array[BoucleSon] = []
var _grince_apres := 0
## L'eau est-elle venue ? Et ce qu'on a vu avant : l'entrée, la cave, le temps.
var fuite_venue := false
var _aide_vue := false
var _temps_salon := 0.0
var _pensee_pouf: PenseeAVenir
var _pensee_antenne: PenseeAVenir
var _pensee_perron: PenseeAVenir
var _pensee_pale: PenseeAVenir
## Depuis quand la main cherche en haut de la bibliothèque.
var _main_haute := 0.0
## La main est arrivée au pied de la porte d'entrée.
var _main_au_seuil := false
var _oeil_au_bain := false
## Devant la porte d'entrée, l'œil s'ouvre : on doit lire notre bras.
var _oeil_porte := false
## Sur le palier de la cave, le temps de voir la porte du hall et son verrou.
var _oeil_palier := false
## La lumière de la cuisine sous sa porte : le trait, et son reflet.
var _jour: Array[ShaderMaterial] = []
var _traits: Array[MeshInstance3D] = []
## Le dessus sombre des murs de la cave.
var _tranches: Array[MeshInstance3D] = []
## Le hall vu du salon (le plan de l'ombre) : la télé n'y est pas à l'image.
var _oeil_hall := false
## La maison vue de la cave (le plan du courant) : l'œil n'est pas à la cave.
var _oeil_maison := false
var _en_geste := false
var _plan_vu := false
## Où est l'ombre : &"salon", &"hall", &"bain", &"palier" (de la cave) ou &"cave".
var lieu: StringName = &""
var cave_ouverte := false
var angle_cave := 0.0
var _temps := 0.0
var _exposition := -1.0
var _ambiance := 0.0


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
	var plans := {profondeur = 14.0, etendue = 7.333, a_milieu = true, milieu = JARDIN_BAIE[true], milieu_eteint = JARDIN_BAIE[false],
			profondeur_milieu = 6.0, etendue_milieu = 4.4, profondeur_proche = 1.0, etendue_proche = 1.3, balancement = 0.0}
	for p in plans:
		_vue.set_shader_parameter(p, plans[p])
	_jour_de_la_cuisine()
	_couper_les_murs()
	_recenser()
	_preparer_porte()
	_preparer_pouf()
	_demi_largeur = ombre.etirer_demi_largeur
	_preparer_fauteuil()
	_preparer_antenne()
	_preparer_pensees()
	_preparer_soleil()
	_preparer_telecommande()
	_cave()
	_hall()
	_cameras()
	bain.preparer(niveau, ombre)
	_bonde()
	_preparer_sons()
	_poser_entree(&"Entree_Chambre", ETAGE)
	_poser_entree(&"Entree_Cuisine", PALIER_CAVE)
	# Pour tester (touches 3 et 7) : sous la porte du bain, et de retour de la cave.
	_poser_entree(&"Entree_Bain", _m(6.85, 5.45, 2.82))
	_poser_entree(&"Entree_Cave", _m(4.9, 5.2, 0.02))
	ombre.poser_depart(Transform3D(Basis.IDENTITY, PALIER_CAVE if arrivee == &"Entree_Cuisine" else ETAGE))
	ombre.etirement_fini.connect(func(passe: bool):
		if passe:
			ombre.sonder_etirement = false)
	if arrivee == &"Entree_Cave":
		fusible = &"salon"
		cave_ouverte = true
		_oter_le_verrou()
	if arrivee == &"Entree_Cuisine":
		_retrouver(Monde.lire("maison/etat", {}))
	appliquer()


## On est reparti par la bonde, puis revenu par la cuisine : la maison est comme
## on l'a laissée.
func _laisser() -> void:
	var etat := {
		"pouf": pouf.global_position, "fauteuil": fauteuil.global_position,
		"angle_porte": angle_porte, "antenne_tombee": antenne_tombee,
	}
	for nom in GARDE:
		etat[nom] = get(nom)
	Monde.noter("maison/etat", etat)


func _retrouver(etat: Dictionary) -> void:
	if etat.is_empty():
		return
	for nom in GARDE:
		set(nom, etat[nom])
	pouf.global_position = etat.pouf
	fauteuil.global_position = etat.fauteuil
	angle_porte = etat.angle_porte
	if cave_ouverte:
		_oter_le_verrou()
	if deverrouillee:
		_echarpe.monitorable = false
	if etat.antenne_tombee:
		antenne_tombee = true
		chaine = &"neige"
		_antenne.get_node("Prise").queue_free()
		_antenne.collision_layer = 0
		_antenne.global_position = Vector3(_antenne.global_position.x + 0.1, 0.06, _antenne.global_position.z + 0.42)
		_antenne.rotation = Vector3(1.75, 0.5, 0.0)


func _entrer() -> void:
	ombre.peut_etirer = Monde.a(&"etirer")      # appris dans la cuisine
	ombre.sonder_etirement = ombre.peut_etirer
	_sonoriser()
	if arrivee == &"Entree_Cuisine" and not Monde.lire("cave/palier_vu", false):
		_plan_palier.call_deferred()


## De la cuisine : sa lumière fait un trait sous la porte. Une tache le coupe, coule
## dessous, vient vers nous et lève la tête. Elle regarde alors la porte du hall, en
## face, et son verrou, de ce côté-ci. Une seule fois.
func _plan_palier() -> void:
	Monde.noter("cave/palier_vu", true)
	ombre.bloquer_commandes(20.0)
	ombre.global_position = _m(6.64, 5.6, 0.02)
	# Derrière la porte, rien d'elle ne doit se voir au travers.
	ombre.visible = false
	ombre.under_cover = true
	var glisse := create_tween()
	glisse.tween_interval(0.55)
	glisse.tween_method(func(x: float): _regler_jour(&"bouche", x), 0.0, 1.0, 0.45)
	glisse.tween_callback(func():
		ombre.global_position = _m(6.6, 5.6, 0.02)
		ombre.visible = true)
	# D'abord un bout, prudent ; puis elle coule d'un trait.
	glisse.tween_property(ombre, "global_position", _m(6.42, 5.6, 0.02), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	glisse.tween_interval(0.15)
	glisse.tween_property(ombre, "global_position", PALIER_CAVE, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	glisse.parallel().tween_method(func(x: float): _regler_jour(&"bouche", x), 1.0, 0.0, 0.35).set_delay(0.3)
	glisse.parallel().tween_callback(func(): ombre.under_cover = false).set_delay(0.45)
	await get_tree().physics_frame
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		await glisse.finished
		ombre.debloquer_commandes()
		return
	var cin := Cinematique.new()
	cin.name = "CinematiquePalier"
	niveau.add_child(cin)
	cin.demarrer(cam)
	cin.sans_reperes(ombre)
	_montrer_lieu(&"palier")
	_jour[1].set_shader_parameter(&"force", REFLET_JOUR)
	# Au ras du parquet, face à la porte.
	cin.fov = 36.0
	cin.couper(_m(5.52, 5.72, 0.13), _m(6.4, 5.58, 0.07))
	cin.plan(_m(5.6, 5.7, 0.12), _m(6.3, 5.6, 0.06), 2.6, 34.0)
	await glisse.finished
	ombre.humeur.montrer(&"curieuse", 4.0, _verrou.global_position)
	await get_tree().create_timer(1.35).timeout
	# Derrière elle, toute petite : la porte du hall, et le verrou, là-haut. Le reflet
	# s'en va hors champ : dans le jeu, une tache claire au sol dirait « ça brûle ».
	_jour[1].set_shader_parameter(&"force", 0.0)
	_oeil_palier = true
	cin.fov = 79.0
	cin.couper(_m(6.42, 5.46, 0.1), _m(5.45, 5.62, 0.35))
	cin.plan(_m(6.39, 5.46, 0.11), _m(5.45, 5.61, 0.37), 2.0, 75.0)
	await get_tree().create_timer(2.0).timeout
	_oeil_palier = false
	await cin.terminer(1.0)
	ombre.debloquer_commandes()


## Le frigo est resté ouvert, de l'autre côté : sa lumière passe sous la porte. Le reflet
## n'est là que pendant la scène (REFLET_JOUR) ; le trait, seulement du palier : de la cave,
## la porte n'est pas dessinée, il flotterait tout seul.
func _jour_de_la_cuisine() -> void:
	for d: Array in [[Vector2(0.62, 0.02), _m(6.475, 5.6, 0.011), 0.0, 3.2], [Vector2(0.72, 0.2), _m(6.33, 5.6, 0.004), 0.2, 0.0]]:
		var forme := QuadMesh.new()
		forme.size = d[0]
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/jour_sous_porte.gdshader")
		mat.set_shader_parameter(&"reflet", d[2])
		mat.set_shader_parameter(&"force", d[3])
		mat.render_priority = -1
		var m := MeshInstance3D.new()
		m.name = "JourCuisine%d" % _jour.size()
		m.mesh = forme
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_traits.append(m)
		# Vers le palier : le trait debout, le reflet couché, qui part de la porte.
		var x := Vector3.BACK
		m.global_transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)) if d[2] == 0.0
				else Basis(x, Vector3.RIGHT, x.cross(Vector3.RIGHT)), d[1])
		_jour.append(mat)


## De la cave, la maison n'est pas dessinée au-dessus : la lampe du perron éclairait le
## haut du mur de façade, une barre blanche en haut de l'escalier. On le voit coupé,
## d'un noir qui ne prend pas la lumière.
func _couper_les_murs() -> void:
	var noir := StandardMaterial3D.new()
	noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	noir.albedo_color = Color(0.012, 0.011, 0.014)
	for mur: MeshInstance3D in $DecorCave.find_children("SET_Mur_*", "MeshInstance3D", true, false):
		var b := mur.global_transform * mur.get_aabb()
		# Le mur de l'escalier s'arrête 5 cm plus bas : sa tranche brillait, en pointillé.
		if b.end.y < -0.2 or minf(b.size.x, b.size.z) > 0.6 or "Fantome" in mur.name:
			continue
		var m := MeshInstance3D.new()
		m.name = "Tranche_%s" % mur.name
		var forme := BoxMesh.new()
		forme.size = Vector3(b.size.x + 0.01, 0.012, b.size.z + 0.01)
		m.mesh = forme
		m.material_override = noir
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.global_position = Vector3(b.get_center().x, b.end.y + 0.004, b.get_center().z)
		_tranches.append(m)


func _regler_jour(quoi: StringName, x: float) -> void:
	for mat in _jour:
		mat.set_shader_parameter(quoi, x)


# --- Le courant et la télé --------------------------------------------------------

func poser_fusible(circuit: StringName) -> void:
	fusible = circuit
	appliquer()


func appliquer() -> void:
	var r: Dictionary = REGLAGES[chaine]
	# De la salle de bain on ne voit rien de tout ça : autant ne pas l'éclairer.
	var vu := lieu != &"bain"
	_tele.visible = vu and fusible == &"salon"
	_tele.light_energy = r.energie
	_tele.omni_range = r.get("portee", _tele_portee)
	_tele.light_color = r.couleur
	_mat_ecran.albedo_texture = load(IMAGES[chaine])
	_mat_ecran.albedo_color = Color(r.ecran, r.ecran, r.ecran) if _tele.visible else Color(0.015, 0.015, 0.02)
	_mat_ecran.uv1_offset = Vector3.ZERO
	_mat_ecran.uv1_scale = Vector3.ONE
	_soleil.visible = _tele.visible and chaine == &"meteo"
	_placer_la_lumiere()
	_ecran.set_surface_override_material(0, _mat_ecran)
	var entree := fusible == &"entree"
	_terrasse.visible = vu and entree
	_perron.visible = vu and entree
	_mat_vitre.set_shader_parameter(&"lueur", lueur_vitre if entree else 0.0)
	_vue.set_shader_parameter(&"proche", LANTERNE[entree])
	_vue.set_shader_parameter(&"perron", 1.0 if entree else 0.0)
	_allee.visible = vu and entree
	_renvoi.visible = vu and entree
	_vue_soupirail.set_shader_parameter(&"perron", 1.0 if entree else 0.0)
	_vue_soupirail.set_shader_parameter(&"proche", LAMPE_SOUPIRAIL[entree])
	_vue_soupirail.set_shader_parameter(&"eclat_proche", 3.0 if entree else 1.0)
	_ampoule.visible = vu and fusible == &"cave"
	_verre_ampoule.set_surface_override_material(0, _verres[0 if _ampoule.visible else 1])
	for c in VOYANTS:
		(find_child(VOYANTS[c], true, false) as MeshInstance3D).set_surface_override_material(0, _voyants[1 if c == fusible else 0])
	for k in _fusibles.size():
		_fusibles[k].position.x = _fusibles_x[k] + PAS_EMPLACEMENT * EMPLACEMENTS.find(fusible)
	_sonoriser()


# --- Ce qu'on entend ----------------------------------------------------------------

func _preparer_sons() -> void:
	musique = &"cave" if arrivee == &"Entree_Cuisine" else &"maison"
	for c in SONS_TELE:
		var b := BoucleSon.creer(SONS_TELE[c], self, -3.0 if c == &"neige" else -7.0, 2.5)
		b.global_position = centre(_ecran)
		b.descend = 10.0          # on zappe
		_sons_tele[c] = b
	# L'eau : sur l'escalier, au raccord de la douche, et dans leurs tuyaux.
	var raccord: Vector3 = bain.to_global(bain.RACCORD)
	for s in [["fuite", _m(6.2, 1.9, 0.5), -2.0, 2.5], ["fuite", raccord, 0.0, 2.0],
			["glouglou", _m(5.1, 5.95, 1.2), -2.0, 1.5], ["glouglou", repere(&"Bonde").global_position, -4.0, 1.0]]:
		var b := BoucleSon.creer("ambiance/" + s[0], self, s[2], s[3])
		b.global_position = s[1]
		_sons_eau.append(b)


## Le fond du lieu : la pluie sur les vitres, ou la cave. La télé allumée fait sa
## propre musique : celle de la maison se tait.
func _sonoriser() -> void:
	if not active:
		return
	var en_bas := lieu == &"cave" or lieu == &"palier" or (lieu == &"" and arrivee == &"Entree_Cuisine")
	if lieu != &"bain":
		Son.ambiance(&"cave" if en_bas else &"maison_nuit", -4.0 if lieu == &"salon" else 0.0, 2.0)
	var tele := _tele.visible and lieu in [&"hall", &"salon"]
	Son.musique(&"" if tele else (&"cave" if en_bas else &"maison"), 0.0, 3.0)


## La télé s'entend du hall, étouffée tant que la porte est fermée.
func _regler_sons() -> void:
	var tele := 0.0
	if _tele.visible:
		if lieu == &"salon" or _oeil_maison or _oeil_hall:
			tele = 1.0
		elif lieu == &"hall":
			tele = 0.6 if porte_ouverte else 0.15
	for c in _sons_tele:
		(_sons_tele[c] as BoucleSon).cible = tele if c == chaine else 0.0
	var au_bain := lieu == &"bain" or _oeil_au_bain
	var coule := _fuites[0].front > 0.0
	_sons_eau[0].cible = 1.0 if coule and _fuites[0].visible else 0.0
	_sons_eau[1].cible = 1.0 if au_bain and (coule or _fuites[1].front > 0.0) else 0.0
	_sons_eau[2].cible = 1.0 if fuite_venue and lieu == &"hall" and not _oeil_au_bain else 0.0
	_sons_eau[3].cible = 1.0 if au_bain and fuite_venue else 0.0


## La charnière grince quand la porte se met à tourner (pas à chaque à-coup du
## pouf qui la bloque).
func _grincer(pivot: Node3D) -> void:
	if Time.get_ticks_msec() < _grince_apres:
		return
	_grince_apres = Time.get_ticks_msec() + 3000
	Son.jouer(&"porte_grince", pivot.global_position + Vector3.UP * 0.8, -8.0, 0.08)


func _sur_telecommande(_o: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	var cible := centre(find_child("OBJ_Telecommande", true, false) as MeshInstance3D)
	await get_tree().create_timer(ombre.geste_vers(cible)).timeout
	Son.jouer(&"tele_zapping", centre(_ecran), -8.0, 0.05)
	if not antenne_tombee:
		chaine = CHAINES[(CHAINES.find(chaine) + 1) % CHAINES.size()]
	appliquer()
	_en_geste = false


## L'œil s'habitue à la télé, au salon ; dans le hall, il reste à la nuit.
func _regler_exposition(delta: float) -> void:
	var env := (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	if _exposition < 0.0:
		_exposition = env.tonemap_exposure
		_ambiance = env.ambient_light_energy
	var part := 1.0 if not _oeil_porte else 2.2
	if _oeil_hall:
		part = 0.75
	elif (lieu == &"salon" or _oeil_maison) and _tele.visible:
		part = REGLAGES[chaine].exposition
		if chaine == &"film":
			part = lerpf(1.0, part, jour_du_film())
	elif _oeil_maison:
		part = 1.0
	elif lieu == &"cave" or lieu == &"palier":
		part = exposition_cave * (2.3 if _oeil_palier else 1.0)
	elif lieu == &"bain" or _oeil_au_bain:
		part = exposition_bain
	env.tonemap_exposure = lerpf(env.tonemap_exposure, _exposition * part, 1.0 - exp(-7.0 * delta))
	var au_hall := lieu == &"hall" and not (_oeil_porte or _oeil_maison or _oeil_au_bain)
	var au_bain := part == exposition_bain and (lieu == &"bain" or _oeil_au_bain)
	env.ambient_light_energy = lerpf(env.ambient_light_energy, ambiance_hall if au_hall else ambiance_bain if au_bain else _ambiance, 1.0 - exp(-7.0 * delta))


func _process(delta: float) -> void:
	if _ciel:
		# L'orage tourne ; vu d'en bas, il se fige (rien à calculer).
		_phase += delta * 0.05
		_ciel.set_shader_parameter(&"phase", _phase)
		_vue_ciel.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _en_haut else SubViewport.UPDATE_DISABLED
	if niveau and _tele:
		_regler_exposition(delta)
		_regler_sons()
	if _tele == null or not _tele.visible:
		return
	# Dans le hall, elle réfléchit à découvert, sans pouvoir bouger : l'image attend.
	if lieu != &"hall" or not has_node(^"Pensee"):
		_temps += delta
	_placer_la_lumiere()
	var energie: float = REGLAGES[chaine].energie
	match chaine:
		&"film":
			var r: Dictionary = REGLAGES[&"film"]
			var jour := jour_du_film()
			var ecran := lerpf(r.ecran, FILM_JOUR.ecran, jour)
			_tele.light_energy = lerpf(energie, FILM_JOUR.energie, jour)
			_tele.light_color = (r.couleur as Color).lerp(FILM_JOUR.couleur, jour)
			_mat_ecran.albedo_color = Color(ecran, ecran, ecran)
			_mat_ecran.uv1_scale.x = cote_de_la_lune()
		&"neige":
			_mat_ecran.uv1_offset = Vector3(randf(), randf(), 0.0)
			_tele.light_energy = energie * randf_range(0.93, 1.0)
		&"dessin":
			_tele.light_color = COULEURS_DESSIN[int(_temps / 0.35) % COULEURS_DESSIN.size()]
			_tele.light_energy = energie * (1.05 + 0.05 * sin(_temps * 2.3))


## La lumière part de ce qui brille à l'écran : son milieu, le feu en bas, ou le
## soleil qui glisse. Au bout de sa course, il s'attarde : l'ombre est au plus haut.
func _placer_la_lumiere() -> void:
	var y := _tele_y
	var h := _tele_h
	if REGLAGES[chaine].get("bas", false):
		h = TELE_BAS
	if chaine == &"film":
		y += film_lune * cote_de_la_lune()
	if chaine == &"meteo":
		var t := clampf(-1.05 * cos(_temps * TAU / soleil_tour), -1.0, 1.0)
		y = 1.0 + lerpf(SOLEIL[0], SOLEIL[1], 0.5 + 0.5 * t)
		_soleil.global_position = Vector3(_ecran_x + 0.004, h, -y)
	_tele.global_position = Vector3(_tele.global_position.x, h, -y)


## 1 : l'image à l'endroit ; -1 : retournée (un plan sur deux).
func cote_de_la_lune() -> float:
	var t := fmod(_temps, film_noir + film_jour)
	return 1.0 if t < film_noir or int((t - film_noir) / film_plan) % 2 == 0 else -1.0


## Où en est le film : 0, le noir ; 1, la scène en plein jour.
func jour_du_film() -> float:
	var t := fmod(_temps, film_noir + film_jour)
	return smoothstep(film_noir - film_passage, film_noir, t) \
			* (1.0 - smoothstep(film_noir + film_jour - film_passage, film_noir + film_jour, t))


# --- La porte et le pouf ------------------------------------------------------------

func _sur_echarpe(_o: ShadowController) -> void:
	if deverrouillee or _en_geste:
		return
	_en_geste = true
	await get_tree().create_timer(ombre.geste_vers(_echarpe.global_position)).timeout
	deverrouillee = true
	_echarpe.monitorable = false
	Son.jouer(&"verrou", _echarpe.global_position, -8.0, 0.05)
	ombre.ressentir(&"contente")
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
	# Poussé à la main aussi, le fauteuil ne roule que droit.
	fauteuil.global_position = (fauteuil.get_node("Prise") as Grabbable).borner(fauteuil.global_position)
	if deverrouillee:
		var avant := angle_porte
		angle_porte = move_toward(angle_porte, angle_libre(), vitesse_porte * delta)
		_pivot.rotation.y = -deg_to_rad(angle_porte)
		if angle_porte > avant:
			_grincer(_pivot)
		# En mouvement, elle ne coince pas l'ombre ; elle arrête la lumière.
		for c in _corps_porte:
			c.collision_layer = PHYS_OCCULTEUR | (PHYS_MONDE if is_equal_approx(avant, angle_porte) else 0)
		if angle_porte > 88.0 and not porte_ouverte:
			porte_ouverte = true
	if cave_ouverte and angle_cave < 90.0:
		angle_cave = move_toward(angle_cave, 90.0, vitesse_porte * delta)
		_pivot_cave.rotation.y = deg_to_rad(angle_cave)
		for c in _corps_porte_cave:
			c.collision_layer = PHYS_OCCULTEUR | (PHYS_MONDE if angle_cave >= 90.0 else 0)
	_changer_de_lieu(_ou(ombre.global_position))
	if lieu == &"hall" and _en_haut != (ombre.global_position.y > 2.4):
		_en_haut = not _en_haut
		ombre.noter_depart(Transform3D(Basis.IDENTITY, ETAGE if _en_haut else _m(4.9, 5.2, 0.02)))
	if lieu == &"salon":
		_guetter_les_butees(delta)
	if ombre.is_in_action():
		return
	# La porte ouverte, la neige allumée : l'effet se voit tout de suite, même
	# de la télécommande.
	if lieu == &"salon":
		if not _plan_vu and porte_ouverte and _tele.visible and chaine == &"neige":
			_plan_vu = true
			_plan_ombre()
		else:
			_aider_au_salon(delta)
		return
	if lieu != &"hall":
		return
	if not fuite_venue:
		_guetter_fuite()
		return
	_guetter_l_ombre_pale()
	if not _plan_vu and porte_ouverte and _tele.visible and chaine == &"neige":
		_plan_vu = true
		_plan_ombre()
	elif not _plan_perron_vu and fusible != &"entree" and (porte_ouverte or fusible == &"salon") \
			and ombre.global_position.x < 5.1:
		_plan_perron_vu = true
		_plan_perron()


## L'eau est coupée tant qu'on ne s'est pas approché de la porte d'entrée.
func _guetter_fuite() -> void:
	if _en_haut:
		return
	var p := Vector2(ombre.global_position.x, -ombre.global_position.z)
	if p.distance_to(Vector2(4.4, 5.9)) < 1.25:
		_plan_fuite()


## On veut la poignée, on grimpe à la vanne, et elle cède sous notre poids.
func _plan_porte(cin: Cinematique) -> void:
	if ombre.form == ShadowController.Form.HUMAN:
		ombre.set_form(ShadowController.Form.FLAT)      # c'est la flaque qui grimpe
	var essai := EssaiPorte.new()
	essai.name = "EssaiPorte"
	essai.ombre = ombre
	essai.perron = _perron
	essai.vitre = _mat_vitre
	essai.poignee = find_child("OBJ_Porte_Entree_Poignee", true, false) as MeshInstance3D
	essai.volant = find_child("OBJ_Vanne", true, false) as Node3D
	essai.milieu = _m(4.05, 5.985, 1.55)
	add_child(essai)
	_oeil_porte = true
	await essai.jouer(cin)
	essai.queue_free()
	# L'eau monte dans le tuyau, qui tremble jusqu'au plafond.
	cin.secouer(0.012, 1.6)
	cin.plan(_m(4.6, 3.7, 1.3), _m(5.1, 6.0, 2.45), 1.5, 50.0)
	await get_tree().create_timer(1.5).timeout
	_oeil_porte = false


## À l'étage : l'eau revenue, le vieux raccord du tuyau de la douche lâche, et
## elle file sous la porte.
func _plan_raccord(cin: Cinematique) -> void:
	_voir_le_bain(true)
	var r: Vector3 = bain.to_global(bain.RACCORD)
	# La douche d'abord, en entier ; puis son tuyau, au pied.
	cin.fov = 58.0
	cin.couper(r + Vector3(0.75, 1.0, 1.95), r + Vector3(-0.05, 0.75, 0.0))
	cin.secouer(0.02, 0.7)
	cin.plan(r + Vector3(0.35, 0.4, 0.95), r + Vector3(0.0, 0.08, 0.0), 1.5, 48.0)
	await get_tree().create_timer(1.4).timeout
	bain.poser_jet(1.0)
	bain.poser_eau(true)
	cin.secouer(0.012, 0.3)
	var bout := _fuites[1].bout
	create_tween().tween_method(func(v: float): _fuites[1].front = v, 0.0, bout, 4.0)
	await get_tree().create_timer(1.5).timeout
	# On suit l'eau jusqu'à la porte.
	var seuil: Vector3 = bain.to_global(Vector3(0.1, 0.0, -2.5))
	cin.plan(r + Vector3(-0.75, 0.75, 1.15), seuil, 2.2, 54.0)
	await get_tree().create_timer(2.8).timeout
	_voir_le_bain(false)


## Le temps d'un plan, la maison se montre comme si on était dans la salle de
## bain ; après, comme on l'a laissée.
func _voir_le_bain(oui: bool) -> void:
	_montrer_lieu(&"bain" if oui else lieu)
	bain.montrer(oui)
	_lune.visible = not oui
	_fuites[0].visible = not oui
	_oeil_au_bain = oui
	if not oui:
		appliquer()
	var env := (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	env.ssr_enabled = oui
	env.volumetric_fog_density = 0.035 if oui else 0.02


## Jusqu'où l'eau est arrivée dans le hall ; la salle de bain est alors déjà
## pleine, la cave ne l'est qu'à la fin.
func _poser_fuite(front: float) -> void:
	_fuites[0].front = front
	_fuites[1].front = Fuite.PLEINE if front > 0.0 else -1.0
	bain.poser_jet(JET_APRES if front > 0.0 else 0.0)
	bain.poser_eau(front > 0.0)
	_fuites[2].front = Fuite.PLEINE if front >= Fuite.PLEINE else -1.0


## L'eau descend l'escalier, marche après marche, puis se glisse sous la porte
## de la cave.
func _plan_fuite() -> void:
	fuite_venue = true
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_poser_fuite(Fuite.PLEINE)
		return
	ombre.bloquer_commandes(40.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueFuite"
	niveau.add_child(cin)
	cin.demarrer(cam)
	await _plan_porte(cin)
	await _plan_raccord(cin)
	# Par-dessus la rampe, au ras des marches : on descend avec l'eau.
	var pied := _fuites[0].chemin_au_pied
	_poser_fuite(1.6)
	cin.fov = 46.0
	cin.couper(_m(5.65, 2.75, 2.15), _m(6.25, 3.35, 1.6))
	await get_tree().create_timer(0.5).timeout
	create_tween().tween_method(_poser_fuite, 2.4, pied - 0.3, 3.7)
	await get_tree().create_timer(0.4).timeout
	cin.plan(_m(5.6, 1.35, 1.2), _m(6.25, 2.05, 0.55), 3.2, 46.0)
	await get_tree().create_timer(3.4).timeout
	cin.plan(_m(4.5, -0.5, 1.0), _m(6.2, 1.5, 0.25), 1.3, 46.0)
	create_tween().tween_method(_poser_fuite, pied - 0.3, pied + 2.4, 2.0)
	await get_tree().create_timer(2.2).timeout
	await _suivre_l_eau(cin)
	_poser_fuite(Fuite.PLEINE)
	await cin.terminer(1.0)
	ombre.debloquer_commandes()


## L'eau arrive dans le hall, tout près d'elle : elle sursaute, puis la suit de la tête,
## comme un petit chat, jusqu'à la porte de la cave.
func _suivre_l_eau(cin: Cinematique) -> void:
	var bout := _fuites[0].bout
	var couler := func(front: float) -> void:
		_poser_fuite(front)
		ombre.humeur.viser(_m(5.3, remap(front, 9.0, 13.2, 1.0, 5.25), 0.0))
	ombre.ressentir(&"sursaut", 0.8)
	couler.call(bout - 3.2)
	cin.sur_elle(ombre, 0.62, 0.2, 0.2, 40.0)
	await get_tree().create_timer(0.7).timeout
	ombre.ressentir(&"curieuse", 6.0)
	create_tween().tween_method(couler, bout - 3.2, bout - 2.1, 0.8)
	await get_tree().create_timer(0.8).timeout
	cin.fov = 44.0
	cin.couper(_m(4.35, 3.9, 0.55), _m(5.3, 5.2, 0.05))
	create_tween().tween_method(couler, bout - 2.1, bout + 0.2, 2.1)
	cin.plan(_m(4.45, 4.3, 0.42), _m(5.3, 5.42, 0.03), 2.6, 40.0)
	await get_tree().create_timer(2.7).timeout


func _ou(p: Vector3) -> StringName:
	if p.y < -0.5:
		return &"cave"
	if p.y > 2.4 and p.x > 6.42:
		return &"bain" if p.x > 6.55 else lieu      # sous sa porte, on y est encore
	# Jusque dans l'épaisseur de la porte du hall : la main qui la touche n'y est
	# pas passée, et une mort ne doit pas mener de l'autre côté.
	if p.x > 5.41 and p.y < 1.0 and p.z < -3.9:
		return &"palier"
	if p.x < -0.3:
		return &"salon"
	if p.x > 0.3:
		return &"hall"
	return lieu              # sous la porte du salon


## Une mort ramène au bord de la pièce où l'on est, dans le noir quel que soit
## le fusible. Et l'on ne montre que ce que la caméra du lieu doit voir.
func _changer_de_lieu(nouveau: StringName) -> void:
	if nouveau == lieu or nouveau == &"":
		return
	lieu = nouveau
	# Au salon, l'ombre grimpe aux murs, et celle du fauteuil y est très large.
	ombre.etirer_murs = lieu == &"salon"
	ombre.etirer_du_pied = lieu == &"palier"
	ombre.allure = allure_grande_piece if lieu in [&"hall", &"salon"] else 1.0
	ombre.etirer_demi_largeur = demi_largeur_salon if lieu == &"salon" else _demi_largeur
	_en_haut = ombre.global_position.y > 2.4
	var depart := ETAGE if _en_haut else _m(4.9, 5.2, 0.02)
	match lieu:
		&"bain":
			depart = repere(&"Entree_Bain_Dedans").global_position + Vector3.UP * 0.02
		&"salon":
			depart = repere(&"Sous_Canape").global_position + Vector3.UP * 0.01
		&"palier", &"cave":
			depart = PALIER_CAVE
	ombre.noter_depart(Transform3D(Basis.IDENTITY, depart))
	_montrer_lieu(lieu)
	_fuites[0].visible = lieu == &"hall" or lieu == &"salon"
	_fuites[2].visible = lieu == &"cave" or lieu == &"palier"
	# La lune du hall n'entre pas par le toit de la salle de bain, qui a la
	# sienne ; le miroir y demande des reflets.
	_lune.visible = lieu != &"bain"
	appliquer()
	var env := (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	env.ssr_enabled = lieu == &"bain"
	env.volumetric_fog_density = 0.035 if lieu == &"bain" else 0.02
	if (lieu == &"bain") != bain.active:
		if bain.active:
			bain.sortir()
		else:
			bain.entrer()
	_sonoriser()


## `vu` : un lieu, ou &"plan" (la lampe de la cave et la porte du hall).
func _montrer_lieu(vu: StringName) -> void:
	for m in _traits:
		m.visible = vu == &"palier" or vu == &"plan"
	for m in _tranches:
		m.visible = vu == &"cave"
	for m: MeshInstance3D in _maillages:
		var etat: Array = _maillages[m]
		var montre := true
		match vu:
			&"cave":
				montre = etat[0] == &"cave"
			&"bain":
				montre = etat[0] == &"bain" or String(m.name).contains("Porte_Bain")
			&"palier":
				montre = etat[3]
			&"plan":
				montre = etat[0] == &"cave" or etat[3]
			_:
				montre = etat[2]
		_montrer(m, montre, etat[1])


## Caché, un maillage garde son ombre : la lumière ne change pas.
func _montrer(m: MeshInstance3D, visible_: bool, ombre_portee: GeometryInstance3D.ShadowCastingSetting) -> void:
	m.visible = visible_ or ombre_portee != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.cast_shadow = ombre_portee if visible_ else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _recenser() -> void:
	for d in [["Decor", &"salon"], ["DecorHall", &"hall"], ["DecorCave", &"cave"], ["Bain/Decor", &"bain"]]:
		for m: MeshInstance3D in get_node(d[0]).find_children("*", "MeshInstance3D", true, false):
			var commence := func(debut: String) -> bool: return String(m.name).begins_with(debut)
			var cave: bool = d[1] == &"cave"
			var ailleurs: bool = cave or d[1] == &"bain"
			_maillages[m] = [d[1], m.cast_shadow, not ailleurs or (cave and CAVE_VUE_DU_HALL.any(commence)),
					cave and CAVE_VUE_DU_PALIER.any(commence) if ailleurs else not TRAVERSE_AU_PALIER.any(commence)]


## Dans le hall, le perron éteint, dès que la télé marche ou que la porte du
## salon est ouverte : la vitre est noire, le premier obstacle est levé. Reste
## le jour, trop fin ; la bulle le montre, et l'idée ne vient que plus tard.
func _plan_perron() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	ombre.bloquer_commandes(20.0)
	var cin := Cinematique.new()
	cin.name = "CinematiquePerron"
	niveau.add_child(cin)
	cin.demarrer(cam)
	cin.plan(_m(3.7, 3.2, 1.7), _m(4.05, 6.0, 1.35), 1.4, 48.0)
	await get_tree().create_timer(2.4).timeout
	cin.plan(_m(3.8, 4.3, 0.7), _m(4.05, 6.0, 0.05), 1.3, 46.0)
	await get_tree().create_timer(2.2).timeout
	await cin.terminer(0.9)
	ombre.debloquer_commandes()
	# Le perron éteint ne suffit pas : la flaque y pense, sans la réponse.
	_pensee_perron.buter()


func _penser(dessin: StringName) -> void:
	var bulle := PenseeDessin.new()
	bulle.name = "Pensee"
	add_child(bulle)
	await bulle.jouer(dessin, ombre)


## Au bout d'un moment sans avoir pensé au noir, une bulle : la lanterne et la
## télé éteintes, on se redresse.
func _aider_au_salon(delta: float) -> void:
	if _aide_vue or deverrouillee or not (_tele.visible or _terrasse.visible):
		return
	_temps_salon += delta
	if _temps_salon > delai_aide and not ombre.is_lit:
		_aide_vue = true
		ombre.bloquer_commandes(12.0)
		await _penser(&"noir")
		ombre.debloquer_commandes()


## Les bulles des trois obstacles, chacune à son moment.
func _preparer_pensees() -> void:
	# L'idée du pouf, c'est _aider_au_salon : elle vient même sans y être monté.
	_pensee_pouf = PenseeAVenir.creer(ombre, &"pouf_eclaire", &"", func(): return lieu == &"salon" and not deverrouillee)
	_pensee_antenne = PenseeAVenir.creer(ombre, &"antenne_haute", &"fauteuil", func(): return lieu == &"salon" and not antenne_tombee)
	_pensee_perron = PenseeAVenir.creer(ombre, &"porte_noire", &"ombre_porte", func(): return lieu == &"hall" and not _plan_vu and not reussi)
	_pensee_pale = PenseeAVenir.creer(ombre, &"ombre_pale", &"", func(): return lieu == &"hall" and _trop_pale_pour_sortir() and not reussi)
	for p in [_pensee_pouf, _pensee_antenne, _pensee_perron, _pensee_pale]:
		add_child(p)
	# Trop pâle pour seulement s'y étirer, au pied du portemanteau ou de la porte.
	ombre.etirement_refuse.connect(func():
		var p := ombre.global_position
		if lieu == &"hall" and _trop_pale_pour_sortir() and _tele.light_energy > 1.0 and p.x > 2.2 and p.x < 4.8 and -p.z > 5.2:
			_pensee_pale.buter())
	# Au pied du pouf, trop de lumière pour seulement se redresser : on bute aussi.
	ombre.transform_refused.connect(func(_raison: String):
		if lieu == &"salon" and not deverrouillee and ombre.is_lit and _du_pouf() < 1.2:
			_pensee_pouf.buter())


func _du_pouf() -> float:
	var d := ombre.global_position - pouf.global_position
	return Vector2(d.x, d.z).length()


## Au salon, voit-on qu'on bute ? Sur le pouf, en pleine lumière ; ou la main
## revenue de la bibliothèque sans l'antenne.
func _guetter_les_butees(delta: float) -> void:
	if not deverrouillee and ombre.is_lit and ombre.global_position.y > 0.2 and _du_pouf() < RAYON_POUF + 0.1:
		_pensee_pouf.buter()
	if antenne_tombee:
		return
	if ombre.etiree:
		var ecart := ombre.main_etiree() - _antenne.global_position
		if ecart.y > -1.6 and Vector2(ecart.x, ecart.z).length() < 1.2:
			_main_haute += delta
	elif _main_haute > 0.0:
		if _main_haute > 1.5:
			_pensee_antenne.buter()
		_main_haute = 0.0


## La télé éclaire le hall, mais aucune image n'est assez forte pour porter l'ombre
## du portemanteau jusque dehors : il manque la neige.
func _trop_pale_pour_sortir() -> bool:
	return porte_ouverte and _tele.visible and not antenne_tombee and chaine != &"neige"


## Dans l'ombre du portemanteau, la main va jusqu'au pied de la porte d'entrée,
## pâlit, et revient : c'est là qu'elle pense à l'antenne.
func _guetter_l_ombre_pale() -> void:
	if ombre.etiree:
		var main := ombre.main_etiree()
		if main != Vector3.INF and _trop_pale_pour_sortir() and main.x > 3.3 and main.x < 4.7 and -main.z > 5.6:
			_main_au_seuil = true
	elif _main_au_seuil:
		_main_au_seuil = false
		_pensee_pale.buter()


## Porte ouverte et télé sur la neige : un seul plan, le pied du portemanteau et le
## début de son ombre. Où elle mène, c'est au joueur de le voir.
func _plan_ombre(cin: Cinematique = null) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	ombre.bloquer_commandes(20.0)
	if cin == null:
		cin = Cinematique.new()
		cin.name = "CinematiqueOmbre"
		niveau.add_child(cin)
		cin.demarrer(cam)
	_oeil_hall = true
	var seau := _m(2.25, 5.3, 0.4)
	if lieu == &"salon":
		# La télé qui n'a plus que de la neige se voit déjà d'ici : pas de plan pour
		# elle. On passe la porte avec la lumière.
		cin.couper(_m(-0.75, 4.35, 0.8), seau)
	cin.plan(_m(2.6, 3.4, 1.5), seau, 1.3, 52.0)
	await get_tree().create_timer(2.8).timeout
	_oeil_hall = false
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


## Le fauteuil, sur ses roulettes : il roule vers la télé, et revient. On le pousse
## par son ombre, de derrière, sous une lumière calme (le dessin animé) ; plus il approche de l'écran, plus elle est haute.
func _preparer_fauteuil() -> void:
	var visuel := find_child("SET_Fauteuil", true, false) as MeshInstance3D
	var boite := visuel.global_transform * visuel.get_aabb()
	fauteuil = CharacterBody3D.new()
	fauteuil.name = "Fauteuil"
	fauteuil.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	fauteuil.collision_layer = PHYS_MONDE
	fauteuil.collision_mask = PHYS_MONDE
	add_child(fauteuil)
	fauteuil.global_position = boite.get_center() * Vector3(1, 0, 1)
	retenir_depart(fauteuil)
	for nom in ["SET_Fauteuil", "SET_Fauteuil_Coussin", "SET_Fauteuil_Pieds"]:
		var m := find_child(nom, true, false) as Node3D
		m.reparent(fauteuil)
		for c in m.find_children("*", "CollisionObject3D", true, false):
			(c as CollisionObject3D).collision_layer = PHYS_OCCULTEUR
	var forme := CollisionShape3D.new()
	var pave := BoxShape3D.new()
	pave.size = Vector3(boite.size.x - 0.04, boite.end.y - 0.09, boite.size.z - 0.04)
	forme.shape = pave
	forme.position.y = 0.08 + pave.size.y * 0.5
	fauteuil.add_child(forme)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.95
	prise.origine = fauteuil.global_position
	prise.axe = Vector3(0, 0, 1)         # vers la télé
	prise.course = COURSE_FAUTEUIL
	prise.par_son_ombre = true
	var zone := _sphere(0.55)
	zone.position.y = 0.2
	prise.add_child(zone)
	fauteuil.add_child(prise)


## L'antenne, au bord de la bibliothèque : la main étirée la fait tomber.
func _preparer_antenne() -> void:
	var visuel := find_child("OBJ_Antenne", true, false) as MeshInstance3D
	_antenne = CharacterBody3D.new()
	_antenne.name = "Antenne"
	_antenne.collision_layer = PHYS_MONDE
	_antenne.collision_mask = 0
	add_child(_antenne)
	_antenne.global_position = visuel.global_position
	var forme := CollisionShape3D.new()
	var pave := BoxShape3D.new()
	pave.size = Vector3(0.3, 0.07, 0.14)
	forme.shape = pave
	forme.position.y = 0.035
	_antenne.add_child(forme)
	for nom in ["OBJ_Antenne", "OBJ_Antenne_Brins"]:
		(find_child(nom, true, false) as Node3D).reparent(_antenne)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.arrachable = true
	prise.prompt = "Faire tomber"
	prise.prompt_height = 0.3
	prise.arrache.connect(_tomber_antenne)
	_antenne.add_child(prise)


## Elle bascule, tombe devant le meuble ; la télé perd l'image.
func _tomber_antenne() -> void:
	if antenne_tombee:
		return
	antenne_tombee = true
	_antenne.get_node("Prise").queue_free()
	_antenne.collision_layer = 0
	var p := _antenne.global_position
	var sol := Vector3(p.x + 0.1, 0.06, p.z + 0.42)
	var t := create_tween()
	t.tween_property(_antenne, "rotation:x", 0.9, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_antenne, "global_position", p + Vector3(0.0, 0.02, 0.1), 0.35)
	t.tween_property(_antenne, "global_position:y", sol.y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_antenne, "global_position:z", sol.z, 0.55)
	t.parallel().tween_property(_antenne, "global_position:x", sol.x, 0.55)
	t.parallel().tween_property(_antenne, "rotation", Vector3(1.75, 0.5, 0.0), 0.55)
	t.tween_callback(func() -> void:
		Son.jouer(&"chute_metal", sol, -4.0, 0.05)
		chaine = &"neige"
		appliquer()
		_fiere_de_l_antenne(sol))


## Le bruit la fait sursauter ; puis elle voit ce qu'elle a fait, et fait la fière.
## Ensuite seulement, si la porte est ouverte, l'ombre du portemanteau.
func _fiere_de_l_antenne(sol: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or lieu != &"salon" or ombre.is_dead:
		return
	ombre.bloquer_commandes(20.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueAntenne"
	niveau.add_child(cin)
	cin.demarrer(cam)
	ombre.ressentir(&"sursaut", 0.85, sol)
	cin.sur_elle(ombre, 0.6, 0.18, 0.0, 38.0)
	await get_tree().create_timer(0.85).timeout
	ombre.ressentir(&"fiere", 4.0)
	await get_tree().create_timer(1.4).timeout
	if porte_ouverte and _tele.visible and not _plan_vu:
		_plan_vu = true
		_plan_ombre(cin)
		return
	await cin.terminer(0.9)
	ombre.debloquer_commandes()


## Le soleil de la météo : un disque qui brille, devant l'écran.
func _preparer_soleil() -> void:
	_tele_y = -_tele.global_position.z
	_tele_h = _tele.global_position.y
	_tele_portee = _tele.omni_range
	_ecran_x = (_ecran.global_transform * _ecran.get_aabb()).end.x
	var degrade := Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.55, 0.62, 1.0])
	degrade.colors = PackedColorArray([Color(1.0, 0.95, 0.75), Color(1.0, 0.85, 0.4), Color(1.0, 0.7, 0.25, 0.35), Color(1.0, 0.6, 0.2, 0.0)])
	var image := GradientTexture2D.new()
	image.gradient = degrade
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = image
	var disque := QuadMesh.new()
	disque.size = Vector2(0.15, 0.15)
	disque.material = mat
	_soleil = MeshInstance3D.new()
	_soleil.name = "Soleil"
	_soleil.mesh = disque
	_soleil.rotation.y = PI / 2
	_soleil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soleil)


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


# --- La cave (tools/blender/cave_refonte.py) -----------------------------------------

func _cave() -> void:
	_allee = find_child("LUM_Allee", true, false) as SpotLight3D
	_renvoi = find_child("LUM_Renvoi_Piece", true, false) as OmniLight3D
	_ampoule = find_child("LUM_Ampoule_Cave", true, false) as OmniLight3D
	separer_fantomes([_renvoi])
	_vue_soupirail = poser_vue(find_child("SET_Soupirail_Vitre", true, false) as MeshInstance3D, FOND_SOUPIRAIL, FOND_SOUPIRAIL_NUIT, 0.4, LAMPE_SOUPIRAIL[true])
	_vue_soupirail.set_shader_parameter(&"profondeur", 1.0)
	_vue_soupirail.set_shader_parameter(&"profondeur_proche", 0.8)
	_vue_soupirail.set_shader_parameter(&"etendue_proche", 1.6)
	_vue_soupirail.set_shader_parameter(&"balancement", 0.003)
	_verre_ampoule = find_child("OBJ_Ampoule_Cave", true, false) as MeshInstance3D
	var chaud := _verre_ampoule.mesh.surface_get_material(0) as StandardMaterial3D
	var froid := chaud.duplicate() as StandardMaterial3D
	froid.emission_enabled = false
	froid.albedo_color = Color(0.35, 0.33, 0.3)
	_verres = [chaud, froid]
	for nom in ["OBJ_Fusible", "OBJ_Fusible_Prise"]:
		var n := find_child(nom, true, false) as Node3D
		_fusibles.append(n)
		_fusibles_x.append(n.position.x)
	for allume in [false, true]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.25, 1.0, 0.35) if allume else Color(0.07, 0.09, 0.07)
		m.roughness = 0.3
		m.emission_enabled = allume
		m.emission = Color(0.3, 1.0, 0.4)
		m.emission_energy_multiplier = 2.5
		_voyants.append(m)
	# Devant les emplacements : on n'y arrive que du haut du marchepied.
	_tableau = _prise("Tableau", "Déplacer le fusible", 0.2, 0.25,
			centre(find_child("OBJ_Tableau", true, false) as MeshInstance3D) + Vector3(0.0, -0.03, 0.08), _sur_tableau)
	_preparer_porte_cave()
	_boucher_la_cuisine()


## On ne repart pas par la cuisine : elle est dans une autre scène, et derrière cette porte
## il n'y a que le plafond de la cave. Étirée, la main passait dans le jour, et toute la
## flaque avec. Elle s'arrête au trait de lumière du frigo. L'ombre elle-même n'y bute
## pas : à l'arrivée, elle sort de là.
func _boucher_la_cuisine() -> void:
	var porte := find_child("OBJ_Porte_Cuisine", true, false) as MeshInstance3D
	var b := porte.global_transform * porte.get_aabb()
	var corps := StaticBody3D.new()
	corps.name = "Fond_Cuisine"
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = 0
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.2, 0.12, b.size.z + 0.1)
	forme.shape = boite
	corps.add_child(forme)
	add_child(corps)
	corps.global_position = Vector3(b.position.x + 0.1, 0.06, b.get_center().z)
	ombre.add_collision_exception_with(corps)


## Une prise pour la forme humaine.
func _prise(nom: String, texte: String, rayon: float, hauteur: float, place: Vector3, action: Callable,
		prise: Interactable = Interactable.new()) -> Interactable:
	prise.name = nom
	prise.prompt = texte
	prise.requires_human_form = true
	prise.prompt_height = hauteur
	prise.add_child(_sphere(rayon))
	add_child(prise)
	prise.global_position = place
	prise.interacted.connect(action)
	return prise


func _preparer_porte_cave() -> void:
	_pivot_cave = Node3D.new()
	_pivot_cave.name = "Pivot_Porte_Cave"
	add_child(_pivot_cave)
	_pivot_cave.global_position = (find_child("OBJ_Porte_Cave", true, false) as Node3D).global_position
	for nom in ["OBJ_Porte_Cave", "OBJ_Porte_Cave_Moulures", "OBJ_Porte_Cave_Poignee", "OBJ_Verrou_Platine", "OBJ_Verrou"]:
		var o := find_child(nom, true, false) as Node3D
		o.reparent(_pivot_cave)
		for c in o.find_children("*", "CollisionObject3D", true, false):
			_corps_porte_cave.append(c)
			(c as CollisionObject3D).collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
	_verrou = CharacterBody3D.new()
	_verrou.name = "Verrou"
	_verrou.collision_layer = PHYS_MONDE
	_verrou.collision_mask = 0
	var forme := CollisionShape3D.new()
	var pave := BoxShape3D.new()
	pave.size = Vector3(0.03, 0.07, 0.2)
	forme.shape = pave
	_verrou.add_child(forme)
	_pivot_cave.add_child(_verrou)
	_verrou.global_position = centre(find_child("OBJ_Verrou_Platine", true, false) as MeshInstance3D)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.arrachable = true
	prise.prompt = "Ouvrir"
	prise.prompt_height = 0.12
	prise.arrache.connect(_sur_verrou)
	_verrou.add_child(prise)


func _oter_le_verrou() -> void:
	_verrou.collision_layer = 0


## Le geste de l'ombre vers `cible` ; rend la main au contact.
func _geste(cible: Vector3) -> void:
	await get_tree().create_timer(ombre.geste_vers(cible)).timeout


func _sur_tableau(_o: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	await _geste(_tableau.global_position)
	Son.jouer(&"fusible", _tableau.global_position, -4.0, 0.05)
	var suivant := CIRCUITS[(CIRCUITS.find(fusible) + 1) % CIRCUITS.size()]
	if fusible == &"entree" and not _plan_courant_vu:
		_plan_courant_vu = true
		await _plan_courant(suivant)
	else:
		poser_fusible(suivant)
	_en_geste = false
	if _ampoule.visible and not _plan_ampoule_vu:
		_plan_ampoule_vu = true
		_plan_ampoule()


func _sur_verrou() -> void:
	if cave_ouverte or _en_geste:
		return
	_en_geste = true
	_oter_le_verrou()
	Son.jouer(&"verrou", _verrou.global_position, -9.0, 0.05)
	var barre := find_child("OBJ_Verrou", true, false) as Node3D
	var t := create_tween()
	t.tween_property(barre, "position:z", barre.position.z - 0.07, 0.18)
	await t.finished
	_grincer(_pivot_cave)
	cave_ouverte = true
	ombre.ressentir(&"contente")
	_en_geste = false


## La première fois qu'on ôte le courant de l'entrée : le perron s'éteint, puis
## la lanterne de la terrasse, qui éclairait le pouf. Les deux vont ensemble.
## Le pouf reste noir un instant, et la télé le rallume.
func _plan_courant(suivant: StringName) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		poser_fusible(suivant)
		return
	ombre.bloquer_commandes(20.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueCourant"
	niveau.add_child(cin)
	cin.demarrer(cam)
	_montrer_lieu(&"hall")
	_oeil_maison = true
	cin.fov = 48.0
	cin.couper(_m(3.7, 3.2, 1.7), _m(4.05, 6.0, 1.35))
	await get_tree().create_timer(1.1).timeout
	_perron.visible = false
	_mat_vitre.set_shader_parameter(&"lueur", 0.0)
	Son.jouer(&"fusible", _perron.global_position, -10.0, 0.1)
	await get_tree().create_timer(1.1).timeout
	cin.fov = 58.0
	cin.couper(_m(-2.7, 2.3, 1.6), _m(-0.95, 5.3, 0.95))
	await get_tree().create_timer(1.3).timeout
	_terrasse.visible = false
	_vue.set_shader_parameter(&"proche", LANTERNE[false])
	_vue.set_shader_parameter(&"perron", 0.0)
	Son.jouer(&"fusible", _terrasse.global_position, -10.0, 0.1)
	await get_tree().create_timer(1.4).timeout
	poser_fusible(suivant)
	await get_tree().create_timer(1.8).timeout
	_oeil_maison = false
	_montrer_lieu(lieu)
	cin.fov = cam.fov
	cin.couper(cam.global_position, cam.global_position - cam.global_basis.z * 3.0)
	await cin.terminer(0.3)
	ombre.debloquer_commandes()


## La première fois que la lampe de la cave s'allume : la caméra la montre, puis
## suit l'ombre du poteau, de la rampe au verrou.
func _plan_ampoule() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	ombre.bloquer_commandes(20.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueAmpoule"
	niveau.add_child(cin)
	var lampe := centre(_verre_ampoule)
	var haut := _verrou.global_position
	await get_tree().create_timer(0.5).timeout
	cin.demarrer(cam)
	_montrer_lieu(&"plan")
	# Elle d'abord : éblouie, elle se tasse, puis rouvre un œil.
	ombre.ressentir(&"eblouie", 0.95)
	cin.sur_elle(ombre, 0.55, 0.2, 0.0, 38.0)
	await get_tree().create_timer(0.95).timeout
	ombre.ressentir(&"un_oeil", 0.6)
	await get_tree().create_timer(0.6).timeout
	ombre.ressentir(&"curieuse", 6.0, lampe)
	await get_tree().create_timer(0.5).timeout
	cin.fov = 47.0
	cin.couper(lampe + Vector3(0.78, 0.98, -1.55), lampe)     # par-dessus la grande caisse
	cin.plan(lampe + Vector3(0.7, 0.9, -1.4), lampe, 1.2, 45.0)
	await get_tree().create_timer(1.5).timeout
	var vise := Marker3D.new()
	add_child(vise)
	vise.global_position = haut + Vector3(0.0, -0.75, 0.0)
	cin.fov = 50.0
	cin.couper(_m(6.3, 4.35, 0.75), vise.global_position)
	cin.plan(_m(6.25, 4.75, 0.7), vise, 2.6, 50.0)
	create_tween().tween_property(vise, "global_position", haut, 2.2).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(3.6).timeout
	vise.queue_free()
	_montrer_lieu(lieu)
	ombre.ressentir(&"contente", 4.0)
	await cin.terminer(1.0)
	ombre.debloquer_commandes()


# --- Le hall (tools/blender/hall_refonte.py) -----------------------------------------

func _hall() -> void:
	_perron = find_child("LUM_Perron", true, false) as OmniLight3D
	for l in [_perron, _ampoule]:
		l.light_size = 0.0
	# Des portes de 4 cm : avec le décalage d'ombre par défaut, la lumière
	# perçait au travers.
	for l in [_perron, _ampoule, _terrasse]:
		l.shadow_bias = 0.03
	# La lune : des ombres nettes, comme le capteur les voit.
	_lune = find_child("LUM_Lune", true, false) as DirectionalLight3D
	_lune.light_angular_distance = 0.0
	_lune.shadow_bias = 0.03          # sinon elle perce la façade, en points blancs
	_lune.shadow_normal_bias = 1.0
	# La vitre martelée de l'entrée luit quand le perron est allumé : de tout le
	# hall, on lit s'il brûle encore.
	var vitre := find_child("SET_Porte_Entree_Vitre", true, false) as MeshInstance3D
	_mat_vitre = ShaderMaterial.new()
	_mat_vitre.shader = preload("res://shaders/verre_martele.gdshader")
	var carreau := vitre.get_aabb()
	_mat_vitre.set_shader_parameter(&"coin", Vector2(carreau.position.x, carreau.position.y))
	_mat_vitre.set_shader_parameter(&"taille", Vector2(carreau.size.x, carreau.size.y))
	_mat_vitre.set_shader_parameter(&"lueur", lueur_vitre)
	vitre.material_override = _mat_vitre
	var palier := find_child("SET_Fenetre_Palier_Vitre", true, false) as MeshInstance3D
	var vue_palier := poser_vue(palier, _ciel_du_palier(), null, 0.6, JARDIN_PALIER)
	var plans_palier := {profondeur = 27.0, etendue = 6.56, a_milieu = true, milieu = FORET_PALIER, milieu_eteint = FORET_PALIER,
			profondeur_milieu = 14.0, etendue_milieu = 6.05, profondeur_proche = 10.0, etendue_proche = 4.95, balancement = 0.0}
	for p in plans_palier:
		vue_palier.set_shader_parameter(p, plans_palier[p])
	for d in [["SET_Fuite", "DecorHall"], ["SET_Fuite_Bain", "Bain/Decor"], ["SET_Fuite_Cave", "DecorCave"]]:
		var f := Fuite.new()
		f.name = String(d[0]).trim_prefix("SET_")
		add_child(f)
		f.poser(find_child(d[0], true, false) as MeshInstance3D, get_node(d[1]))
		_fuites.append(f)
	_fuites[1].sur_carrelage()
	# Venu de la cuisine, on a déjà tout vu. Dans la salle de bain aussi : sans eau, la
	# douche ne coule pas, et l'on n'en sortirait pas.
	fuite_venue = arrivee in [&"Entree_Bain", &"Entree_Cuisine", &"Entree_Cave"]
	_poser_fuite(Fuite.PLEINE if fuite_venue else -1.0)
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


## La salle de bain : sa porte laisse passer la flaque ; la bonde mène à la
## cuisine.
func _bonde() -> void:
	degager_dessous(find_child("OBJ_Porte_Bain", true, false) as MeshInstance3D, 0.05)
	var zone := ExitZone.new()
	zone.name = "Sortie_Bonde"
	zone.flaque_seulement = true
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.2, 0.2, 0.36)
	forme.shape = boite
	zone.add_child(forme)
	add_child(zone)
	zone.global_position = repere(&"Bonde").global_position
	zone.reached.connect(_plonger)


## La caméra suit l'ombre dans le trou, et l'on est dans le tuyau
## (tuyau_refonte.gd) : ni fondu, ni chargement.
func _plonger() -> void:
	if _plonge:
		return
	_plonge = true
	_laisser()
	ombre.bloquer_commandes(3600.0)
	var trou := repere(&"Bonde").global_position
	Son.jouer(&"glisse_flaque", trou, -6.0, 0.1)
	bain.get_node("LueurBonde").visible = false
	var cam := get_viewport().get_camera_3d()
	if cam:
		var cin := Cinematique.new()
		cin.name = "CinematiqueBonde"
		niveau.add_child(cin)
		cin.demarrer(cam)
		cin.plan(trou + Vector3(-0.12, 0.3, 0.02), trou, 0.5, 50.0)
		# Elle s'enfonce dans le trou sous nos yeux.
		ombre.set_physics_process(false)
		for nom in ["Halo", "Silhouette"]:
			(ombre.get_node(nom) as VisualInstance3D).layers = 0
		var t := create_tween()
		t.tween_property(ombre, "global_position", trou, 0.4)
		t.tween_interval(0.25)
		t.tween_property(ombre, "global_position", trou + Vector3.DOWN * 0.1, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		await t.finished
		ombre.visible = false
		cin.plan(trou + Vector3(-0.004, 0.012, 0.0), trou + Vector3.DOWN * 0.3, 0.55, 70.0)
		await get_tree().create_timer(0.5).timeout
	Tuyau.partir(get_tree(), CUISINE, &"Entree_Bonde")


func _arrivee() -> void:
	if ombre.etiree:
		await ombre.etirement_fini
	reussi = true
	if niveau.monde_continu:
		niveau.passer(JARDIN, &"Entree_Hall")


# --- Les caméras -----------------------------------------------------------------------

func _cameras() -> void:
	_camera("Salon", _m(-4.2, -1.75, 4.6), _m(-3.45, 3.3, 0.2), Vector3(-3.6, 1.2, -3.0), Vector3(6.9, 3.2, 6.0))
	# Le hall est grand : la caméra avance avec la flaque, sans jamais perdre la
	# vitre de la porte d'entrée (cadrages calculés pour tout le sol du hall).
	_camera("Hall", _m(2.8, -2.4, 2.2), _m(2.85, 3.0, 0.4), Vector3(2.85, 0.3, -3.5), Vector3(5.2, 1.4, 9.0), 48.0)
	var cam_hall := get_node("CamHall") as FixedCamera
	cam_hall.place_suit = Vector2(0.5, 0.7)
	cam_hall.regard_suit = Vector2(0.35, 0.4)
	cam_hall.depart_suivi = _m(2.85, 0.35)
	_camera("Etage", _m(3.2, -1.9, 4.9), _m(3.4, 4.6, 2.1), Vector3(3.365, 2.7, -3.5), Vector3(6.23, 3.4, 9.0))
	_zone("Hall", "Pied_Escalier", Vector3(6.05, 0.3, -1.4), Vector3(1.2, 1.4, 4.8))
	var b := bain.position
	_camera("Bain", b + Vector3(1.45, 2.4, 0.75), b + Vector3(2.55, 0.35, -1.9), b + Vector3(1.985, 1.3, -1.6), Vector3(4.03, 3.0, 3.8), 62.0)
	_camera("Alcove", b + Vector3(2.0, 1.1, -0.5), b + Vector3(4.6, 1.52, -1.85), b + Vector3(4.8, 1.3, -1.6), Vector3(1.6, 3.0, 3.8), 70.0, 0.2)
	# Le palier de la cave, vu de sous l'escalier du hall : ses deux portes, face à face.
	_camera("Palier", _m(5.9, 4.35, 1.5), _m(5.9, 5.6, 0.35), Vector3(5.98, 0.24, -5.0), Vector3(1.06, 1.48, 2.2), 66.0, 0.1)
	_camera("Cave", _m(9.9, 0.5, 1.1), _m(7.8, 4.0, -1.8), Vector3(7.93, -1.6, -3.5), Vector3(5.2, 2.2, 3.4), 60.0)
	_zone("Cave", "Fond", Vector3(7.68, -1.6, -5.6), Vector3(4.7, 2.2, 0.8))
	_zone("Cave", "Marchepied", Vector3(10.2, -2.2, -5.6), Vector3(0.6, 1.0, 0.8))
	# En haut du marchepied, le tableau de près.
	_camera("Tableau", _m(10.19, 4.85, -0.55), _m(10.19, 5.98, -1.25), Vector3(10.2, -1.1, -5.7), Vector3(0.6, 1.2, 0.9), 62.0, 0.15)


## Le ciel par la fenêtre du palier : l'orage qui tourne autour de son œil, là où
## il est au-dessus du jardin. Une petite image à part, que la vitre met au loin.
func _ciel_du_palier() -> Texture2D:
	var vue := SubViewport.new()
	vue.name = "CielPalier"
	vue.size = Vector2i(512, 622)
	vue.own_world_3d = true
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vue)
	_vue_ciel = vue
	var toile := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.7)
	toile.mesh = quad
	_ciel = ShaderMaterial.new()
	_ciel.shader = TEMPETE
	_ciel.set_shader_parameter(&"taille", quad.size)
	_ciel.set_shader_parameter(&"oeil", Vector2(0.59, 0.72))
	_ciel.set_shader_parameter(&"intensite", 4.0)
	toile.material_override = _ciel
	vue.add_child(toile)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = quad.size.y
	cam.position.z = 1.0
	vue.add_child(cam)
	return vue.get_texture()


func _camera(nom: String, place: Vector3, vise: Vector3, milieu: Vector3, taille: Vector3,
		ouverture := 58.0, derive := 0.3) -> void:
	var cam := FixedCamera.new()
	cam.name = "Cam" + nom
	cam.fov = ouverture
	cam.position = place
	cam.aim_point = vise
	cam.max_drift = derive
	cam.target = ombre
	add_child(cam)
	_zone(nom, "", milieu, taille)


func _zone(nom: String, suite: String, milieu: Vector3, taille: Vector3) -> void:
	var zone := CameraZone.new()
	zone.name = "Zone" + nom + suite
	zone.camera = get_node("Cam" + nom) as Camera3D
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	zone.add_child(forme)
	zone.position = milieu
	add_child(zone)
