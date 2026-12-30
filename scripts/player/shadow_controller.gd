class_name ShadowController
extends CharacterBody3D
## Déplacement de base de l'ombre (tache d'encre).
##
## - Les directions sont relatives à la caméra active : avec des plans fixes
##   (inspiration Resident Evil 1996), "haut" s'éloigne toujours de la caméra.
## - Quand la caméra change pendant qu'on tient une direction, on garde
##   l'ancienne référence jusqu'à ce que le joueur relâche le stick/les touches,
##   pour éviter que l'ombre fasse demi-tour à chaque changement de plan.
## - Deux formes :
##     FLAT  : flaque d'encre ; se déplace, saute (en goutte), active (E).
##     HUMAN : esprit d'encre humanoïde, plus grand ; saute plus haut, sprinte,
##             déplace les objets (A).
## - Lumière : tout dépend de l'INTENSITÉ reçue (`light_level`, mesurée par
##   LightSensor), avec deux seuils :
##     sous `seuil_ombre_totale`   : noir total, on peut se transformer (F) ;
##     jusqu'à `seuil_brulure`     : pénombre, sans danger ;
##     au-delà                     : l'encre fond, d'autant plus vite que la
##       lumière est forte (à `lumiere_reference`, en `light_death_time` s).
##   Pas de zone à placer : le noir sous un meuble suffit. La forme humaine
##   redevient flaque dès que la lumière la brûle.
## - Encre (GDD) : la tache rétrécit jusqu'à sa taille minimale puis disparaît
##   (signal `died`, game over). Hors de la brûlure, elle reprend sa taille en
##   `regen_time` secondes.

signal form_changed(new_form: Form)
## Émis quand une demande de transformation est refusée (raison lisible).
signal transform_refused(reason: String)
## Appui sur une touche grisée : `quoi` est à portée, mais on ne peut pas y toucher ainsi.
signal action_refusee(quoi: Interactable)
## Émis quand l'ombre a entièrement fondu dans la lumière.
signal died
## Émis à chaque variation de l'encre (0 = disparue, 1 = taille normale).
signal ink_changed(ink: float)
## Émis quand l'élément interactif le plus proche change (null = aucun).
signal focus_changed(interactable: Interactable)
## Émis à l'atterrissage après un saut ou une chute (force 0..1).
signal landed(strength: float)
## Décolle (saut, les deux formes).
signal jumped
## Une transformation animée commence (pas les changements instantanés :
## mort, retour au départ).
signal morph_started(new_form: Form)
## Émis quand l'ombre entre dans un hôte ou en sort (null).
signal possession_changed(host: PossessableHost)
## Émis quand la flaque se plaque à un mur ou s'en décroche.
signal mur_change(sur_mur: bool)
## Émis quand la flaque se fond dans une ombre portée (« s'étirer ») et quand
## elle reprend sa forme de flaque.
signal etirement(actif: bool)
## Émis quand on demande à s'étirer sans toucher d'ombre portée.
signal etirement_refuse
## Émis à la fin d'un étirement dirigé : vrai si toute la flaque est passée au
## bout, faux si elle est revenue à son départ.
signal etirement_fini(passe: bool)

enum Form { FLAT, HUMAN }

## Taille du personnage. 1 = pièces de test (forme humaine ~1,6 m) ;
## 0,2 = la chambre (tache de ~20 cm). Les longueurs sont multipliées par
## `echelle`, les vitesses et accélérations par sa racine : les sauts gardent
## les mêmes proportions (hauteur et portée suivent la taille).
@export_range(0.05, 2.0) var echelle: float = 1.0
## Halo pâle autour de la tache, pour la repérer sur un sol sombre. Il vire au
## chaud et grésille quand l'ombre est dans la lumière.
@export var show_halo: bool = false
## Dans des tuyaux vus en coupe (les canalisations) : l'ombre prend la forme
## du tuyau et monte dans les tuyaux verticaux. Voir mode_tuyau.gd.
@export var en_tuyau: bool = false

@export_group("Tuyaux")
## Rayon intérieur des tuyaux (m) : le boudin d'encre en prend la section.
@export var rayon_tuyau: float = 0.11
## Longueur du boudin au repos (m) ; il s'allonge en coulant.
@export var longueur_tuyau: float = 0.32
## Vitesse pour monter ou descendre dans un tuyau vertical (m/s).
@export var vitesse_tuyau: float = 0.7

@export_group("Déplacement")
## Vitesse max au sol, en m/s, forme plate.
@export var flat_speed: float = 3.5
## Vitesse max au sol, en m/s, forme humaine.
@export var human_speed: float = 2.8
## Allure de la pièce : dans une grande pièce, à l'ombre, on va plus vite. Elle
## retombe à 1 à mesure que la lumière approche du seuil où l'on brûle : une
## traversée dangereuse dure autant partout.
@export_range(1.0, 2.0) var allure: float = 1.0
## Accélération en m/s² (temps de montée ≈ vitesse / accélération).
@export var acceleration: float = 18.0
## Décélération quand il n'y a plus d'entrée, en m/s².
@export var deceleration: float = 22.0
## Vitesse de rotation de la tache vers la direction de marche, en rad/s.
@export var turn_speed: float = 10.0

@export_group("Forme humanoïde")
## Vitesse de sprint (forme humanoïde, touche Maj), en m/s.
@export var sprint_speed: float = 5.5
## Impulsion de saut de la forme humanoïde (plus haut que la flaque).
@export var human_jump_velocity: float = 6.5
## Hauteur de la forme humanoïde (collision), en mètres.
@export var human_height: float = 1.6
## Durée de la transformation, en secondes.
@export var morph_time: float = 0.45

@export_group("Saut")
## Impulsion de saut de la flaque.
@export var jump_velocity: float = 4.5
## Temps de grâce après avoir quitté le sol pendant lequel on peut encore sauter.
@export var coyote_time: float = 0.1
## Un appui sur saut juste avant d'atterrir est mémorisé pendant ce délai.
@export var jump_buffer: float = 0.12

@export_group("Lumière")
## En dessous de cette intensité : noir total, la transformation est possible.
@export var seuil_ombre_totale: float = 0.02
## En dessous de cette intensité, la lumière ne fait pas fondre l'ombre (pénombre).
@export var seuil_brulure: float = 0.1
## Intensité à laquelle l'ombre disparaît en `light_death_time` secondes.
## Deux fois plus de lumière au-delà du seuil : elle fond deux fois plus vite.
## Même valeur dans toutes les pièces : une même lumière y fait les mêmes dégâts.
@export var lumiere_reference: float = 1.5
## Temps de disparition sous `lumiere_reference`, en secondes.
@export var light_death_time: float = 1.0
## Après une scène qui a bloqué les commandes, le temps (s) de se mettre à l'abri : ça
## brûle, mais l'encre ne baisse pas encore.
@export var repit_apres_scene: float = 1.0
## Vitesse de fonte maximale, en multiple de celle de `lumiere_reference`.
@export var brulure_max: float = 4.0
## Temps pour reprendre sa taille normale hors de la brûlure, en secondes.
@export var regen_time: float = 1.0
## Échelle de la tache juste avant le game over. Fixe aussi la taille
## de la boîte du capteur de lumière.
@export_range(0.05, 1.0) var min_scale: float = 0.15:
	set(value):
		min_scale = value
		if is_node_ready():
			_sensor.size = min_scale * BLOB_DIAMETER * echelle

@export_group("Possession")
## Durée maximale d'une possession : l'encre se vide en ce temps, en secondes.
@export var possession_time: float = 8.0
## Durée de l'animation d'entrée : l'encre noircit l'ombre de l'hôte, il faut
## rester sur elle jusqu'au bout.
@export var possess_charge_time: float = 0.8
## Hauteur des petites marches (coussin, rebord) que l'ombre gravit seule.
@export var max_step_height: float = 0.3
## Encre restante quand l'ombre est éjectée d'un hôte, encre épuisée.
@export_range(0.05, 1.0) var eject_ink: float = 0.2

@export_group("Mur")
## Vitesse sur un mur, en part de la vitesse de la flaque.
@export var vitesse_mur: float = 0.8
## Distance max d'un mur pour s'y plaquer, en rayons de flaque.
@export var portee_mur: float = 1.6
## Temps à pousser contre un mur (flaque, dans le noir) avant d'y monter.
@export var delai_mur: float = 0.12
## Après s'être décrochée, temps avant de pouvoir remonter.
@export var repos_mur: float = 0.35

@export_group("S'étirer")
## Vitesse du glissement le long d'une ombre portée, en m/s.
@export var vitesse_etirement: float = 6.0
## Vitesse maximale quand l'ombre se laisse porter par une ombre qui bouge.
@export var vitesse_portage: float = 4.0
## Glissement plus court que ça : refusé (rien à suivre).
@export var etirement_min: float = 0.3
## Nouvelle commande (refonte du 23/12) : maintenir la touche et diriger la
## tête soi-même (voir EtirementDirige). Faux : l'ancien glissement automatique.
@export var etirer_dirige: bool = false
## Dirigé : de quel côté qu'on regarde, l'ombre où l'on part finit avant cette
## distance (m). Dehors, les ombres sont plus larges.
@export var etirer_demi_largeur: float = 0.7
## Vitesse de la tête quand on la dirige, en m/s.
@export var vitesse_tension: float = 2.0

@export_group("Interactions")
## Vitesse quand l'ombre pousse ou tire un objet, en m/s.
@export var grab_speed: float = 1.6

## Diamètre de la tache à l'échelle 1 (modèle shadow_blob.glb).
const BLOB_DIAMETER := 1.0
## La force du halo de la flaque, pour l'exposition où il est réglé.
const HALO := 0.28
const HALO_EXPOSITION := 1.4
const FLAT_RADIUS := 0.42
const HUMAN_RADIUS := 0.28

var form: Form = Form.FLAT
## Encre restante : 1 = taille normale, 0 = disparue.
var ink: float = 1.0
var is_dead: bool = false
## Intensité lumineuse reçue (0 = noir total), mise à jour à chaque image physique.
var light_level: float = 0.0
## Vitesse de fonte, en multiple de celle de `lumiere_reference` (0 = ne fond pas).
var burn: float = 0.0
## Vrai quand la lumière fait fondre l'ombre (`light_level` > `seuil_brulure`).
var is_lit: bool = false
## Debug : la brûlure est mesurée et affichée, mais l'encre ne baisse pas.
var invincible: bool = false
## Éléments interactifs les plus proches, par famille d'action (affichés par le HUD).
var focus_activate: Interactable
var focus_move: Interactable
var is_sprinting: bool = false
## Progression de la transformation : 0 = flaque, 1 = humanoïde.
var morph: float = 0.0
## Objet saisi (poussé / tiré), ou null.
var held: Grabbable
## Vrai quand la flaque est cachée sous un tissu (TapisSouple) : pas de halo
## ni de silhouette, pas de saut ni de transformation.
var under_cover: bool = false
## Couches physiques sur lesquelles seule la forme humaine marche (le dessus
## d'un tapis : la flaque, elle, passe dessous). Posé par TapisSouple.
var human_only_layers: int = 0:
	set(value):
		human_only_layers = value
		_apply_form_mask()
var _flat_radius: float = FLAT_RADIUS
var _human_radius: float = HUMAN_RADIUS
## Hôte possédé, ou null. `focus_host` : hôte dont on touche la trace d'ombre.
var possessed: PossessableHost
var focus_host: PossessableHost
## Hôte en cours de noircissement (entrée en possession), ou null.
var possess_target: PossessableHost
var _charge: float = 0.0
## Pouvoir retrouvé (morceau de soi « mur ») : la flaque peut se plaquer aux
## murs (en poussant contre eux, dans le noir) et s'y déplacer comme une ombre
## portée. Posé par la pièce (Monde).
var peut_monter_murs: bool = false
## Vrai quand la flaque est plaquée à un mur ; `mur_normale` : sa normale.
var sur_mur: bool = false
var mur_normale: Vector3 = Vector3.ZERO
var _pousse_mur: float = 0.0
var _repos_mur: float = 0.0

## Pouvoir retrouvé (morceau de soi « s'étirer ») : au bord d'une ombre
## portée, la flaque s'y fond et glisse jusqu'à son bout (voir CheminOmbre).
## Posé par la pièce (Monde).
var peut_etirer: bool = false
## Vrai quand la flaque est fondue dans une ombre portée : elle n'est plus
## qu'un trait (mesure de la lumière en ligne), jusqu'à ce qu'on bouge.
var etiree: bool = false
var _chemin_ombre: CheminOmbre
var _chemin := PackedVector3Array()
var _chemin_i: int = 0
var _lumiere_etirement: Light3D
var _hauteur_sol: float = 0.0
var _sens_etire := Vector3.FORWARD
## Touche maintenue depuis le début du glissement : l'ombre se laisse porter.
var _portage: bool = false
## L'ombre portée est en cours d'exploration (avant le glissement).
var _recherche: bool = false
var _ici_depart := Vector3.ZERO
## Temps d'exploration de l'ombre portée par image, en microsecondes.
const BUDGET_RECHERCHE_US := 6000
var _tween_etirement: Tween
## Apprentissage de « s'étirer » (allumé par le HUD tant que le pouvoir n'a
## jamais servi pour de bon) : en tâche de fond, l'ombre cherche si un
## étirement depuis sa place la mènerait jusqu'à une sortie de la pièce.
var sonder_etirement: bool = false
## La main étirée grimpe aux murs où l'ombre grimpe (EtirementDirige).
var etirer_murs: bool = false
## Une lumière venue d'en dessous n'éclaire que le mur : la main part alors de son
## pied, sans ombre au sol (le palier de la cave).
var etirer_du_pied: bool = false
## Depuis quand elle pousse sans avancer (s), et la dernière place où elle tenait.
const DELAI_PRISE := 0.35
var _prise_depuis := 0.0
var _place_libre := Vector3.INF
## Vrai quand cet étirement existe : le HUD montre alors la touche.
var indice_etirer: bool = false
## L'aperçu (22/12 : on ne savait pas où l'étirement allait mener) : à
## l'arrêt, une traînée lumineuse montre le chemin que prendrait la flaque.
@export var apercu_etirement: bool = true
## Le chemin de l'aperçu, depuis la flaque (vide : aucun étirement utile).
var apercu_chemin := PackedVector3Array()
## Longueur minimale d'un chemin pour qu'on le montre (m, échelle 1).
const APERCU_DIRIGE := 7.0   # longueur d'ombre éclairée d'avance, à l'échelle 1 (m)
const APERCU_MIN := 0.5
var _trace: TraceEtirement
var _dirige: EtirementDirige
var _sonde: CheminOmbre
var _sonde_ici := Vector3.INF
var _sonde_en_cours: bool = false
var _sonde_attente: float = 0.0
## Temps d'exploration par image pour la sonde, en microsecondes (elle tourne
## pendant le jeu normal : plus petit que celui d'un vrai étirement).
const BUDGET_SONDE_US := 1500
## Clé du Monde : « s'étirer » a déjà mené jusqu'à une sortie.
const CLE_ETIRER_APPRIS := "ombre/etirer_appris"
## Debout, temps passé d'affilée dans la lumière avant de retomber en flaque
## (un éclair, trop bref, ne défait plus la forme ; audit du 22/12).
@export var delai_retombee: float = 0.35
var _eclaire_debout: float = 0.0
## Battement de la flaque quand un morceau revient (multiplie sa taille).
var _pulse: float = 1.0
## Son cœur, quand un morceau d'elle est tout près (MorceauPose). Rendu seulement.
var coeur := 1.0:
	set(x):
		if not is_equal_approx(x, coeur):
			coeur = x
			_refresh_visual_scale()

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _input_basis: Basis = Basis.IDENTITY
var _last_camera: Camera3D
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
## Action en cours (animation jouée par l'esprit) : commandes bloquées.
var _action_restante: float = 0.0
## Une scène se joue (bloquer_commandes), et le répit qui la suit (s).
var _en_scene := false
var _repit := 0.0
var _action_lacet: float = 0.0
var _spawn_transform: Transform3D
var _tuyau: ModeTuyau

@onready var _visual: Node3D = $Visual
## Étirement de la flaque pendant un geste (largeur, longueur ; 1 au repos).
var _etirement := Vector2.ONE
## Sous une porte (SousPorte) : -1 tassée contre le bois, 0 entière, 1 mince et longue.
var glissade := 0.0:
	set(x):
		glissade = x
		_refresh_visual_scale()
@onready var _sensor: LightSensor = $LightSensor
@onready var _interact_area: Area3D = $InteractArea
@onready var _haze: MeshInstance3D = $HeatHaze
@onready var _air_drop: MeshInstance3D = $AirDrop
@onready var _spirit: Node3D = $Spirit
@onready var _absorb: Node3D = $Absorb
@onready var _collision: CollisionShape3D = $Collision
@onready var _halo: MeshInstance3D = $Halo
@onready var _silhouette: MeshInstance3D = $Silhouette

var _flat_height: float
var _halo_base_position: Vector3
var _zone_glow: float = 0.0
var _silhouette_base_position: Vector3
var _colle := 0.0        # un meuble la touche et la cache (_meuble_contre_elle)
## Sortie de l'image : ses yeux restent au bord. Leur demi-largeur, en largeurs du disque.
var _hors_image := 0.0
const YEUX_DEVINES := 0.55
var _morph_tween: Tween

var _ink_material: ShaderMaterial
var _vapeur: GouttesEncre          # l'encre qui la quitte quand elle brûle
var _prochaine_goutte := 0.0
var bord := BordBrule.new()       # le côté que la lumière touche se rétracte
var _stretch: float = 0.0
var _agitation: float = 0.0
var _gather: float = 0.0
var _splat: float = 0.0
var _air_time: float = 0.0
## Phase de vol : &"ground", &"rise" (montée), &"apex" (sommet), &"fall" (descente).
var air_phase: StringName = &"ground"
var _drop_elongation: float = 0.0
var _drop_up: Vector3 = Vector3.UP
## Yeux de la flaque (shadow_blob.glb : ShadowEyes > ShadowEye_L/R) et leur
## pose de repos dans le repère de $Visual, sans son échelle.
## Le temps d'une mise en scène, un autre dessin porte ses yeux (Reflexion).
var yeux_caches := false
## Elle réfléchit (Reflexion) : le HUD range ses touches.
var reflechit := false
var _eyes: Node3D
var _eyes_rest: Transform3D
var _eyes_fear: float = 0.0
## Ses deux yeux à plat, leur matière (Humeur.oeil) et leur demi-largeur.
var _mats_yeux: Array = []
## Ce qu'elle ressent, et sa tête quand elle sort de la flaque.
var humeur: Humeur
var _tete: TeteFlaque
## Comment son corps sort de la flaque et y rentre (rendu seulement).
var plongee := Plongee.new()
## Dans un escalier, elle passe d'une marche à l'autre toute seule.
var marches := SurMarches.new()


func _ready() -> void:
	_spawn_transform = global_transform
	_trace = TraceEtirement.new()
	_trace.name = "TraceEtirement"
	add_child(_trace)
	if etirer_dirige:
		_dirige = EtirementDirige.new()
		_dirige.name = "EtirementDirige"
		_dirige.ombre = self
		_dirige.capteur = _sensor
		_dirige.fini.connect(func(passe: bool): etirement_fini.emit(passe))
		add_child(_dirige)
	if en_tuyau:
		_tuyau = ModeTuyau.new()
		_tuyau.name = "ModeTuyau"
		_tuyau.ombre = self
		add_child(_tuyau)
	add_to_group(&"shadow_player")
	# Couche 3 « joueur » : rien ne se pose sur l'ombre (un hôte, masque 1,
	# ne la prend pas pour une plateforme). Le masque reste celui de la scène.
	collision_layer = 1 << 2
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = Interactable.LAYER
	_collision.shape = _collision.shape.duplicate()
	for shape_node in _interact_area.get_children():
		var cs := shape_node as CollisionShape3D
		if cs and cs.shape is SphereShape3D:
			cs.shape = cs.shape.duplicate()
	if not is_equal_approx(echelle, 1.0):
		_scale_by(echelle)
	_sensor.size = min_scale * BLOB_DIAMETER * echelle
	_flat_height = (_collision.shape as CylinderShape3D).height
	_halo_base_position = _halo.position
	_silhouette_base_position = _silhouette.position
	_setup_ink_material()
	humeur = Humeur.new()
	humeur.ombre = self
	add_child(humeur)
	_tete = TeteFlaque.new()
	_tete.ombre = self
	add_child(_tete)
	plongee.ombre = self
	marches.ombre = self
	_halo.visible = show_halo
	_apply_morph(0.0)
	var vibrations := VibrationsOmbre.new()
	vibrations.name = &"Vibrations"
	add_child(vibrations)
	var sons := SonsOmbre.new()
	sons.name = &"SonsOmbre"
	add_child(sons)
	etirement.connect(func(actif: bool) -> void:
		if not is_dead:
			Onde.faire(self, not actif))


## Multiplie la taille du personnage par `e` : longueurs × e, vitesses et
## accélérations × √e (au démarrage avec e = echelle, puis à chaque morceau de
## soi récupéré, voir `grandir`).
func _scale_by(e: float) -> void:
	var v := sqrt(e)
	for prop in [&"flat_speed", &"human_speed", &"sprint_speed", &"grab_speed",
			&"acceleration", &"deceleration", &"jump_velocity", &"human_jump_velocity",
			&"vitesse_etirement", &"vitesse_portage", &"vitesse_tension"]:
		set(prop, get(prop) * v)
	human_height *= e
	floor_snap_length *= e
	max_step_height *= e
	etirement_min *= e
	_chemin_ombre = null
	_flat_radius *= e
	_human_radius *= e
	var body := _collision.shape as CylinderShape3D
	body.height *= e
	_collision.position *= e
	for shape_node in _interact_area.get_children():
		var cs := shape_node as CollisionShape3D
		if cs and cs.shape is SphereShape3D:
			(cs.shape as SphereShape3D).radius *= e
			cs.position *= e
	_haze.position *= e
	_halo.position *= e
	_silhouette.position *= e
	_sensor.sample_height *= e


## Nouvelle taille en cours de jeu (un morceau de soi retrouvé). Le visuel
## suit `echelle` à chaque image ; la physique est remise à l'échelle ici.
func grandir(nouvelle_echelle: float) -> void:
	if nouvelle_echelle <= 0.0 or is_equal_approx(nouvelle_echelle, echelle):
		return
	var r := nouvelle_echelle / echelle
	echelle = nouvelle_echelle
	_scale_by(r)
	_flat_height *= r
	_halo_base_position *= r
	_silhouette_base_position *= r
	_sensor.size = min_scale * BLOB_DIAMETER * echelle
	_chemin_ombre = null
	_sonde = null
	_sonde_en_cours = false
	_apply_morph(morph)
	# Le corps grandit vers le haut : il ne doit pas s'enfoncer dans le sol.
	global_position.y += 0.01 * echelle


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if possessed:
		_physics_possessed(delta)
		return
	# Fondue dans une ombre portée : on glisse (ou on se laisse porter) avant
	# de mesurer la lumière, là où la flaque arrive.
	if etiree and _physics_etirement(delta):
		_update_light(delta)
		return
	_update_light(delta)
	if is_dead:
		return
	_update_focus()
	_sonder_etirement(delta)
	if _dirige:
		_dirige.tendre_un_doigt(apercu_chemin)
	if _trace:
		_trace.montrer(apercu_chemin, echelle * (0.28 if _dirige else min_scale * BLOB_DIAMETER * 0.8))
	# Debout dans la lumière, on retombe en flaque, mais pas sur un simple
	# éclat (un éclair par la fenêtre) : il faut y rester `delai_retombee`.
	_eclaire_debout = _eclaire_debout + delta if form == Form.HUMAN and is_lit else 0.0
	if _eclaire_debout > delai_retombee:
		_eclaire_debout = 0.0
		set_form(Form.FLAT)
	if held and form != Form.HUMAN:
		release()
	_action_restante = maxf(_action_restante - delta, 0.0)
	if _en_scene and _action_restante <= 0.0:
		_en_scene = false
		_repit = repit_apres_scene
	var en_action := is_in_action()
	if marches.en_passage:
		# D'une marche à l'autre, un instant : on se transforme en arrivant.
		if Input.is_action_just_pressed(&"transform") and not en_action:
			marches.attend = &"transform"
	elif not en_action:
		if Input.is_action_just_pressed(&"etirer") and essayer_etirer():
			return
		if Input.is_action_just_pressed(&"transform") or marches.attend == &"transform":
			marches.attend = &""
			toggle_form()
		if focus_activate and Input.is_action_just_pressed(&"interact"):
			_toucher(focus_activate)
		if focus_move and Input.is_action_just_pressed(&"grab"):
			_toucher(focus_move)
	if not sur_mur:
		_update_possess_charge(delta)
	if possessed:
		return

	if sur_mur:
		var entree_mur := Vector2.ZERO if en_action else \
				Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		_refresh_input_basis(entree_mur)
		_physics_mur(delta, entree_mur, en_action)
		return
	var input := Vector2.ZERO if en_action else \
			Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	_refresh_input_basis(input)
	if _tuyau:
		input = _tuyau.physique(delta, input)

	# Gravité (aucune pour l'encre accrochée dans un tuyau vertical)
	if is_on_floor():
		_coyote_left = coyote_time
	elif _tuyau and _tuyau.agrippee:
		_coyote_left = 0.0
	else:
		velocity.y -= _gravity * delta
		_coyote_left = maxf(_coyote_left - delta, 0.0)

	# Saut (les deux formes ; plus haut en humanoïde), avec coyote time et buffer.
	if Input.is_action_just_pressed(&"jump") and not en_action:
		_jump_buffer_left = jump_buffer
	else:
		_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)
	if _jump_buffer_left > 0.0 and _coyote_left > 0.0 and held == null and not under_cover and not marches.en_passage:
		velocity.y = human_jump_velocity if form == Form.HUMAN else jump_velocity
		_jump_buffer_left = 0.0
		jumped.emit()
		_coyote_left = 0.0

	# Déplacement horizontal relatif à la caméra.
	var direction := _input_basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	direction = direction.normalized() * minf(input.length(), 1.0)

	is_sprinting = form == Form.HUMAN and held == null and Input.is_action_pressed(&"sprint") and direction != Vector3.ZERO
	var target_speed := human_speed if form == Form.HUMAN else flat_speed
	if is_sprinting:
		target_speed = sprint_speed
	target_speed *= allure_ici()
	if held:
		target_speed = grab_speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate := acceleration if direction != Vector3.ZERO else deceleration
	horizontal = horizontal.move_toward(direction * target_speed, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# Dans un escalier, d'une marche à l'autre.
	if marches.avancer(direction, target_speed, delta):
		if direction.length_squared() > 0.01:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-direction.x, -direction.z), turn_speed * delta)
			_spirit.rotation.y = _visual.rotation.y
		return

	var tenu := held.get_body().global_position if held else Vector3.ZERO
	_move_held(delta)
	var fall_speed := -velocity.y
	var was_on_floor := is_on_floor()
	var wanted := Vector3(velocity.x, 0.0, velocity.z) * delta
	var d_ou := global_position
	move_and_slide()
	if global_position.y < d_ou.y - 0.01 * echelle and _sol_traverse(d_ou):
		# La physique l'enfonce dans le plancher : dans le joint de deux sols (sous
		# la porte d'entrée), ou coincée sous le bord d'un meuble. Elle garde sa
		# hauteur, à un cheveu près (le perron dépasse de moins d'un millimètre) ; si
		# elle ne tient pas là non plus, elle bute.
		var a_plat := Vector3(global_position.x, d_ou.y + 0.02 * echelle, global_position.z)
		if _tient_en(a_plat, 0.95):
			global_position = a_plat
			velocity.y = 0.0
		else:
			global_position = d_ou
			velocity = Vector3.ZERO
			_prise_depuis = DELAI_PRISE
	if held:
		_retenir_tenu(tenu, d_ou)
	_se_degager(d_ou, wanted, delta)
	if was_on_floor and is_on_wall() and form == Form.FLAT and held == null and not etiree:
		_contourner(direction, target_speed, d_ou, delta)
	var marche := global_position
	if was_on_floor and is_on_wall() and wanted.length_squared() > 1e-6:
		_try_step_up(wanted)
	_track_landing(delta, fall_speed)
	_repos_mur = maxf(_repos_mur - delta, 0.0)
	if global_position.is_equal_approx(marche) and _pousser_mur(direction, delta):
		return

	# Orienter la tache dans le sens de la marche (lisible même vue de dessus).
	if held:
		# Face à ce qu'elle tient, qu'elle le pousse ou le tire.
		var vers := held.get_body().global_position - global_position
		if Vector2(vers.x, vers.z).length_squared() > 1e-6:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-vers.x, -vers.z), turn_speed * delta)
	elif en_action:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, _action_lacet, turn_speed * 1.5 * delta)
	elif direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, turn_speed * delta)
	_spirit.rotation.y = _visual.rotation.y


## Un pied de meuble plus fin qu'elle ne l'arrête pas : l'encre coule à côté, du côté le
## plus court. Un vrai meuble l'arrête toujours, même par le coin. (Le pied du bureau, dans
## la chambre, passait pour un mur invisible.)
func _contourner(direction: Vector3, allure: float, avant: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.04:
		return
	var d := direction.normalized()
	if (global_position - avant).dot(d) > allure * delta * 0.3:
		return      # elle avance : le glissement habituel suffit
	var cote := Vector3(-d.z, 0.0, d.x)
	var r := _flat_radius
	var espace := get_world_3d().direct_space_state
	var bute := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if absf(c.get_normal().y) > 0.3 or d.dot(-c.get_normal()) < 0.3:
			continue
		bute = true
		# Fin : rien, ni d'un côté ni de l'autre, à un rayon du point touché.
		for sens: float in [-1.0, 1.0]:
			var de := c.get_position() + cote * sens * r - d * r * 0.2
			de.y = global_position.y + _collision.position.y
			var q := PhysicsRayQueryParameters3D.create(de, de + d * r * 1.4, collision_mask, [get_rid()])
			q.hit_from_inside = true
			if not espace.intersect_ray(q).is_empty():
				return
	if not bute:
		return
	var ici := global_transform.translated(Vector3.UP * 0.01 * echelle)
	for k in range(1, 13):
		for sens: float in [-1.0, 1.0]:
			var ecart := cote * sens * r * 0.15 * k
			if not test_move(ici, ecart) and not test_move(ici.translated(ecart), d * r * 1.2):
				move_and_collide(ecart.limit_length(allure * delta))
				return


## Prise dans un meuble ou un mur, elle ne bouge plus quoi qu'on fasse : elle
## revient à la dernière place où elle tenait, donc du même côté des portes.
func _se_degager(avant: Vector3, voulu: Vector3, delta: float) -> void:
	var fige := global_position.distance_to(avant) < voulu.length() * 0.1 or voulu.is_zero_approx()
	if not fige:
		_prise_depuis = 0.0
	# Au repos, rien à vérifier : on ne cherche que si elle pousse sans avancer.
	elif not voulu.is_zero_approx():
		_prise_depuis += delta
	if _prise_depuis >= DELAI_PRISE:
		_prise_depuis = 0.0
		if not _tient_en(global_position, 0.6) and _place_libre != Vector3.INF \
				and _place_libre.distance_to(global_position) < 2.5 * echelle:
			global_position = _place_libre
			velocity = Vector3.ZERO
	elif not fige and is_on_floor() and _tient_en(global_position, 0.95):
		_place_libre = global_position


## Vrai si le corps, réduit à `part` de sa taille, ne touche rien en `p`.
func _tient_en(p: Vector3, part: float) -> bool:
	var corps := _collision.shape as CylinderShape3D
	var forme := CylinderShape3D.new()
	forme.radius = corps.radius * part
	forme.height = corps.height * part
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.transform = Transform3D(Basis.IDENTITY, p + _collision.position)
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		return false
	# Entre les deux faces d'une porte, creuse, rien ne touche : le bois est au-dessus.
	var haut := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.003, p + Vector3.UP * corps.height, collision_mask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(haut).is_empty()


## Vrai si, depuis `avant`, l'ombre est passée sous un sol.
func _sol_traverse(avant: Vector3) -> bool:
	var ici := global_position
	var q := PhysicsRayQueryParameters3D.create(Vector3(ici.x, avant.y + 0.02 * echelle, ici.z), ici, collision_mask, [get_rid()])
	q.hit_back_faces = false
	var sol := get_world_3d().direct_space_state.intersect_ray(q)
	return not sol.is_empty() and sol.normal.y > 0.7 and sol.position.y > ici.y + 0.002


## Joue une action de l'esprit (ex. &"pousser") tournée vers `vers` :
## commandes bloquées pendant sa durée. Renvoie la durée (0 si impossible).
func play_action(nom: StringName, vers: Vector3) -> float:
	if form != Form.HUMAN or not _spirit.has_method(&"jouer_action"):
		return 0.0
	var d := vers - global_position
	if Vector2(d.x, d.z).length_squared() > 1e-6:
		_action_lacet = atan2(-d.x, -d.z)
	else:
		_action_lacet = _visual.rotation.y
	velocity.x = 0.0
	velocity.z = 0.0
	_action_restante = _spirit.call(&"jouer_action", nom)
	return _action_restante


## Geste vers `cible` (appuyer sur un interrupteur...) : debout, l'esprit tend
## le bras ; en flaque, elle tend un pseudopode. Renvoie le délai avant le
## contact (0 si aucun geste : hôte possédé, sur un mur...).
func geste_vers(cible: Vector3) -> float:
	if possessed or sur_mur or is_dead:
		return 0.0
	if form == Form.HUMAN:
		var duree := play_action(&"appuyer", cible)
		return duree * 0.4 if duree > 0.0 else 0.0
	if form == Form.FLAT:
		return tendre_vers(cible)
	return 0.0


## La flaque s'allonge vers `cible` puis se rétracte ; commandes bloquées le
## temps du geste. Renvoie l'instant du contact.
func tendre_vers(cible: Vector3, duree := 0.55) -> float:
	var d := cible - global_position
	if Vector2(d.x, d.z).length_squared() > 1e-6:
		_action_lacet = atan2(-d.x, -d.z)
	velocity.x = 0.0
	velocity.z = 0.0
	_action_restante = maxf(_action_restante, duree)
	var t := create_tween()
	t.tween_method(_etirer, 0.0, 1.0, duree * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(_etirer, 1.0, 0.0, duree * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return duree * 0.4


func _etirer(x: float) -> void:
	_etirement = Vector2(lerpf(1.0, 0.7, x), lerpf(1.0, 1.9, x))
	_refresh_visual_scale()


## Elle se tourne vers `la` (`x` : de 0, où elle regardait, à 1).
func tourner_vers(x: float, la: Vector3) -> void:
	var d := la - global_position
	if Vector2(d.x, d.z).length_squared() > 1e-6:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-d.x, -d.z), x)


## Replace l'ombre d'un coup (sous un plan coupé) en `position`, tournée vers `vers`.
func placer(position: Vector3, vers: Vector3) -> void:
	global_position = position
	velocity = Vector3.ZERO
	var d := vers - position
	if Vector2(d.x, d.z).length_squared() > 1e-6:
		_visual.rotation.y = atan2(-d.x, -d.z)
		_spirit.rotation.y = _visual.rotation.y
		_action_lacet = _visual.rotation.y


## L'allure de la pièce, telle que la lumière reçue la laisse.
func allure_ici() -> float:
	return lerpf(allure, 1.0, smoothstep(seuil_brulure * 0.5, seuil_brulure, light_level))


## Mise en scène : la lumière lui prend un peu d'encre, sans la tuer.
func entamer(part: float) -> void:
	_set_ink(maxf(ink - part, 0.3))


## La flaque s'écrase et reprend sa place, comme en retombant (rendu seulement).
func ecraser(force: float) -> void:
	_splat = maxf(_splat, force)


## Bloque les commandes pendant au moins `duree` secondes (mise en scène).
func bloquer_commandes(duree: float) -> void:
	_action_restante = maxf(_action_restante, duree)
	_en_scene = true


## Rend les commandes tout de suite (fin d'une cinématique).
func debloquer_commandes() -> void:
	_action_restante = 0.0


## Vrai pendant une action de l'esprit (commandes bloquées).
func is_in_action() -> bool:
	return _action_restante > 0.0


## Vrai pendant une scène jouée (`bloquer_commandes`), pas pendant un simple geste.
func en_scene() -> bool:
	return _en_scene and _action_restante > 0.0


## Retour au début de la pièce (GDD : la mort coûte peu).
func respawn() -> void:
	reformer()
	glissade = 0.0
	quitter_mur()
	_drop_possession()
	release()
	_action_restante = 0.0
	_en_scene = false
	_repit = 0.0
	set_form(Form.FLAT, true)
	global_transform = _spawn_transform
	_place_libre = Vector3.INF
	velocity = Vector3.ZERO
	is_dead = false
	_set_ink(1.0)
	_visual.visible = true


## Pose l'ombre en `t` (arrivée dans une pièce), qui devient aussi son point
## de retour (mort, touche R).
func poser_depart(t: Transform3D) -> void:
	reformer()
	quitter_mur()
	_spawn_transform = t
	global_transform = t
	velocity = Vector3.ZERO


## Change le point de retour (mort, touche R) sans bouger l'ombre.
func noter_depart(t: Transform3D) -> void:
	_spawn_transform = t


## Une pièce lui fait ressentir quelque chose (Humeur) : `quoi` parmi curieuse, peur,
## contente, triste, fiere, calme ; elle regarde `cible`, ou nous.
func ressentir(quoi: StringName, duree := 3.0, cible := Vector3.INF) -> void:
	humeur.montrer(quoi, duree, cible)


## Un grand bruit la fait sursauter, sans la déplacer ni lui prendre les commandes. Sous 1,
## elle tressaille seulement : le corps et un clignement, pas de frayeur.
func sursauter(force := 1.0) -> void:
	if is_dead or en_scene() or possessed != null or _tuyau != null:
		return
	if form == Form.FLAT:
		_splat = maxf(_splat, 0.55 * force)
	_spirit.call(&"tressaillir", force)
	humeur.sursauter(force)


## La caméra est venue la voir de près (Approche) : 0 non, 1 tout près.
func vue_de_pres() -> float:
	return humeur.manies.approche.part if humeur else 0.0


## La flaque peut-elle lever la tête ? Posée, au sol, libre, et rien d'autre ne la
## dessine (le tuyau, la bulle où elle réfléchit, un geste).
func peut_lever_la_tete() -> bool:
	return form == Form.FLAT and morph < 0.01 and plongee.u >= 1.0 and is_on_floor() and _gather < 0.05 \
			and not (is_dead or etiree or _recherche or sur_mur or under_cover or yeux_caches or reflechit) \
			and possessed == null and _tuyau == null and _etirement.is_equal_approx(Vector2.ONE) \
			and get_floor_normal().y > 0.96


## Vrai quand sa tête est sortie de la flaque.
func tete_levee() -> bool:
	return _tete.sortie > 0.85


## Taille de la tache selon l'encre restante.
func get_blob_scale() -> float:
	return lerpf(min_scale, 1.0, ink)


func _update_light(delta: float) -> void:
	light_level = _sensor.get_light_level()
	if form == Form.FLAT and is_on_floor() and not sur_mur and not etiree and not is_dead:
		bord.mesurer(_sensor, global_position, 0.46 * get_blob_scale() * BLOB_DIAMETER * echelle,
				seuil_brulure, 3.0 * seuil_brulure)
	else:
		bord.oublier()
	var exces := (light_level - seuil_brulure) / maxf(lumiere_reference - seuil_brulure, 0.0001)
	burn = clampf(exces, 0.0, brulure_max)
	# Le jeu nous a arrêtés pour montrer quelque chose : on ne peut pas se mettre à l'abri,
	# donc on ne brûle pas. (Une scène qui la fait souffrir exprès la rend `invincible`.)
	if _en_scene and not invincible:
		burn = 0.0
	is_lit = burn > 0.0
	_repit = maxf(_repit - delta, 0.0)
	if is_lit and not invincible and _repit <= 0.0:
		_set_ink(ink - delta * burn / maxf(light_death_time, 0.001))
		if ink <= 0.0:
			_die()
	elif ink < 1.0 and not is_lit:
		_set_ink(ink + delta / maxf(regen_time, 0.001))


func _set_ink(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if is_equal_approx(value, ink):
		ink = value
		return
	ink = value
	_refresh_visual_scale()
	ink_changed.emit(ink)


func _die() -> void:
	reformer()
	apercu_chemin = PackedVector3Array()
	_trace.montrer(apercu_chemin, 0.0)
	_drop_possession()
	release()
	set_form(Form.FLAT, true)
	is_dead = true
	velocity = Vector3.ZERO
	_visual.visible = false
	died.emit()


func _refresh_input_basis(input: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# On ne change de référence que si la caméra n'a pas changé, ou si le
	# joueur a relâché les commandes.
	if camera != _last_camera and input != Vector2.ZERO and _last_camera != null:
		return
	_last_camera = camera
	var forward := -camera.global_basis.z
	if camera is FixedCamera and etiree:
		forward = (camera as FixedCamera).regard_du_plan()
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		# Caméra parfaitement verticale : on se rabat sur son axe "haut".
		forward = -camera.global_basis.y
		forward.y = 0.0
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	# Colonnes : x = droite, y = haut, z = arrière (convention Godot).
	_input_basis = Basis(right, Vector3.UP, -forward)


## Saisit un objet pour le pousser ou le tirer (forme humaine).
func grab(target: Grabbable) -> void:
	if form != Form.HUMAN or target == null or target.get_body() == null:
		return
	release()
	held = target
	var body := held.get_body()
	add_collision_exception_with(body)
	body.add_collision_exception_with(self)


func release() -> void:
	if held == null:
		return
	var body := held.get_body()
	if is_instance_valid(body):
		remove_collision_exception_with(body)
		body.remove_collision_exception_with(self)
	held = null


## L'objet saisi bouge avec l'ombre. S'il bute contre un obstacle, l'ombre
## est retenue d'autant : elle ne traverse pas l'objet.
func _move_held(delta: float) -> void:
	if held == null:
		return
	var body := held.get_body()
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion == Vector3.ZERO:
		return
	var avant := body.global_position
	var bute := body.move_and_collide(motion) != null
	if bute or held.axe != Vector3.ZERO:
		# Il ne roule que le long de son axe, s'il en a un.
		body.global_position = held.borner(body.global_position)
		var done := body.global_position - avant
		velocity.x = done.x / delta
		velocity.z = done.z / delta


## Et dans l'autre sens : si elle bute dans son dos en tirant, l'objet s'arrête
## avec elle. Sinon il lui rentre dedans et la coince.
func _retenir_tenu(tenu: Vector3, d_ou: Vector3) -> void:
	var body := held.get_body()
	var trop := (body.global_position - tenu) - (global_position - d_ou)
	trop.y = 0.0
	if trop.length() > 0.0005:
		body.move_and_collide(-trop)
		body.global_position = held.borner(body.global_position)


# --- Formes -----------------------------------------------------------------

## Vrai si aucune source de lumière de la pièce n'est allumée (lampes,
## projecteurs, jour par la fenêtre : tout nœud du groupe des lumières).
## Indicatif : la transformation, elle, dépend de `light_level`.
func is_room_dark() -> bool:
	for node in get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		var light := node as Light3D
		if light and light.is_visible_in_tree() and light.light_energy > 0.0:
			return false
	return true


## Raison pour laquelle la transformation est impossible ("" = possible).
func get_transform_block_reason() -> String:
	if possessed:
		return "pendant une possession"
	if form != Form.FLAT or is_dead:
		return "déjà transformée"
	if is_lit:
		return "l'ombre est dans la lumière"
	if not is_in_total_darkness():
		return "il faut le noir total"
	if held:
		return "un objet est tenu"
	if under_cover:
		return "pas de place sous le tapis"
	if sur_mur:
		return "plaquée au mur"
	if not is_on_floor():
		return "pas au sol"
	# Place au-dessus pour se redresser (pas sous un meuble bas).
	var up := Transform3D(global_basis, global_position)
	if test_move(up, Vector3.UP * (human_height - _flat_height)):
		return "pas assez de place pour se redresser"
	return ""


## Vrai dans le noir total (assez peu de lumière pour se redresser).
func is_in_total_darkness() -> bool:
	return light_level < seuil_ombre_totale


func can_transform() -> bool:
	return get_transform_block_reason() == ""


## Touche de transformation : flaque ↔ humanoïde.
func toggle_form() -> void:
	if form == Form.HUMAN:
		set_form(Form.FLAT)
		return
	var reason := get_transform_block_reason()
	if reason == "":
		set_form(Form.HUMAN)
	else:
		transform_refused.emit(reason)


## Change de forme, avec l'animation de transformation (ou d'un coup si
## `instant`). Ne vérifie pas les conditions : voir `toggle_form`.
func set_form(new_form: Form, instant: bool = false) -> void:
	if _morph_tween:
		_morph_tween.kill()
		_morph_tween = null
	var target := 1.0 if new_form == Form.HUMAN else 0.0
	var change := new_form != form
	if change:
		form = new_form
		if form == Form.FLAT:
			release()
		_apply_form_mask()
		form_changed.emit(form)
	if instant or morph_time <= 0.0 or not is_inside_tree():
		_apply_morph(target)
		_tete.effacer()
		plongee.poser(target > 0.5)
		_montrer_le_corps()
		return
	# Se redresser prend le temps de "boire" l'obscurité ; redevenir flaque
	# est plus rapide (l'encre retombe).
	var duration := morph_time * absf(target - morph) * (1.0 if target > morph else 0.6)
	if change:
		morph_started.emit(form)
	_morph_tween = create_tween()
	_morph_tween.tween_method(_apply_morph, morph, target, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Rayon de la flaque telle qu'elle touche le décor.
func rayon_au_sol() -> float:
	return _flat_radius


## Seule la forme humaine heurte les couches `human_only_layers`.
func _apply_form_mask() -> void:
	collision_mask &= ~human_only_layers
	if form == Form.HUMAN:
		collision_mask |= human_only_layers


## Applique l'état intermédiaire de la transformation (0 = flaque, 1 = humanoïde).
func _apply_morph(m: float) -> void:
	morph = clampf(m, 0.0, 1.0)
	# Collision : du disque plat au corps debout.
	var shape := _collision.shape as CylinderShape3D
	var h := lerpf(_flat_height, human_height, morph)
	shape.height = h
	shape.radius = lerpf(_flat_radius, _human_radius, morph)
	_collision.position.y = h * 0.5
	_refresh_visual_scale()


## Le corps qui dépasse de la flaque (Plongee) : debout, en chemin, ou la tête seule.
func _montrer_le_corps() -> void:
	_spirit.visible = plongee.dehors()
	_spirit.scale = Vector3.ONE * echelle


func _taille_glissade() -> Vector3:
	return Vector3(lerpf(1.0, 0.58, glissade), 1.0, lerpf(1.0, 1.8, glissade))


func _refresh_visual_scale() -> void:
	var s := get_blob_scale()
	# La flaque se résorbe dans le corps (un peu de flaque reste aux pieds).
	var k := plongee.part_flaque()
	_visual.scale = Vector3(s * k * _etirement.x, 1.0, s * k * _etirement.y) * echelle * _pulse * coeur
	_visual.scale *= _taille_glissade()


## La touche d'un élément du décor. Grisée, elle répond quand même : l'ombre fait
## non, et le HUD montre la touche qui manque.
func _toucher(quoi: Interactable) -> void:
	if quoi.can_interact(self):
		quoi.interact(self)
	else:
		action_refusee.emit(quoi)


## Choisit l'élément le plus proche pour chaque famille d'action
## (E = activer, A = déplacer). Un objet tenu reste la cible de A.
func _update_focus() -> void:
	var best_activate: Interactable = null
	var best_move: Interactable = held
	var d_activate := INF
	var d_move := INF
	for area in _interact_area.get_overlapping_areas():
		if not area is Interactable:
			continue
		var it := area as Interactable
		var d := global_position.distance_squared_to(it.global_position)
		if it.action == Interactable.Action.ACTIVATE:
			if d < d_activate:
				d_activate = d
				best_activate = it
		elif held == null and d < d_move:
			d_move = d
			best_move = it
	var best_host: PossessableHost = null
	if possessed == null and form == Form.FLAT and not is_dead:
		for node in get_tree().get_nodes_in_group(PossessableHost.GROUP):
			if (node as PossessableHost).trace_contains(global_position):
				best_host = node
				break
	focus_host = best_host
	var changed := best_activate != focus_activate or best_move != focus_move
	focus_activate = best_activate
	focus_move = best_move
	if changed:
		focus_changed.emit(focus_activate if focus_activate else focus_move)

# --- Rendu liquide ----------------------------------------------------------

func _setup_ink_material() -> void:
	# Une ombre ne projette pas d'ombre. Et comme elle ondule sans arrêt, elle
	# obligeait chaque lampe à redessiner toutes les siennes à chaque image.
	for mesh in find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink_material = ShaderMaterial.new()
	_ink_material.shader = preload("res://shaders/ink_blob.gdshader")
	for mesh in _visual.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.name).begins_with("ShadowEye"):
			continue
		(mesh as MeshInstance3D).material_override = _ink_material
	_setup_eyes()


## Yeux et animation d'attente (respiration, coup d'œil, clignement) du
## modèle Blender (blender/build_shadow_blob.py).
func _setup_eyes() -> void:
	for player in _visual.find_children("*", "AnimationPlayer", true, false):
		var anim := player as AnimationPlayer
		if anim.has_animation(&"idle"):
			anim.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
			anim.play(&"idle")
	_eyes = _visual.find_child("ShadowEyes", true, false) as Node3D
	if _eyes == null:
		return
	# Pose dans le repère de $Visual (chaîne des parents, sans $Visual).
	var t := Transform3D.IDENTITY
	var node: Node = _eyes
	while node != _visual and node is Node3D:
		t = (node as Node3D).transform * t
		node = node.get_parent()
	_eyes_rest = t
	# Des yeux qui changent de forme (Humeur), à la place des amandes du modèle.
	for cote in ["L", "R"]:
		var oeil := _eyes.find_child("ShadowEye_" + cote, true, false) as MeshInstance3D
		if oeil == null:
			continue
		_mats_yeux.append(Humeur.oeil(oeil, oeil.get_aabb().size.x * 0.5, 0.01, signf(oeil.position.x)))


## Les yeux suivent la flaque sans être écrasés par son échelle non uniforme
## (la flaque rétrécit dans le plan du sol, pas en hauteur) : posés chaque
## image en repère global, à l'échelle de la tache.
func _update_eyes(delta: float) -> void:
	if _eyes == null:
		return
	# Disparaissent quand l'ombre se redresse, se résorbe en goutte ou passe
	# sous un tissu ; sa tête, dehors, a les siens.
	var vis := smoothstep(1.35, 1.6, plongee.fond) * (1.0 - smoothstep(0.1, 0.6, _gather))
	if under_cover or is_dead or yeux_caches or not _visual.visible:
		vis = 0.0
	_eyes.visible = vis > 0.01
	if not _eyes.visible:
		return
	humeur.regler(_mats_yeux, TeteFlaque.PLUS_OUVERTS)
	# Peur : dans la lumière, les yeux s'écarquillent.
	_eyes_fear = lerpf(_eyes_fear, _agitation, 1.0 - exp(-6.0 * delta))
	var s := get_blob_scale() * plongee.part_flaque() * echelle
	var parent_basis := (_visual.get_parent() as Node3D).global_basis.orthonormalized()
	var yaw := parent_basis * Basis(Vector3.UP, _visual.rotation.y)
	var o := _eyes_rest.origin
	# Même coulée vers l'avant que ink_blob.gdshader, même écrasement à l'atterrissage.
	o.z *= 1.0 + _stretch * 0.45
	var pos := Vector3(o.x * s, o.y * echelle * (1.0 - _splat * 0.6), o.z * s) * _taille_glissade()
	# Repère des yeux (glTF) : X largeur, Y hauteur de l'amande.
	var b := (yaw * _eyes_rest.basis).scaled_local(
			Vector3(1.0 + 0.15 * _eyes_fear, (1.0 + 0.45 * _eyes_fear) * (1.0 - 0.6 * clampf(absf(glissade) * 2.5, 0.0, 1.0)), 1.0)) * (s * vis)
	_eyes.global_transform = marches.poser(Transform3D(b, _visual.global_position + yaw * pos), _visual.global_position)


func _process(delta: float) -> void:
	if possessed:
		_visual.visible = false
		_air_drop.visible = false
		_haze.visible = false
		_tete.effacer()
		plongee.poser(false)
		_montrer_le_corps()
		return
	# Coulée : étirement selon la vitesse ; agitation et mirage selon la lumière.
	var speed := Vector2(velocity.x, velocity.z).length()
	if sur_mur:
		speed = (velocity - mur_normale * velocity.dot(mur_normale)).length()
	var k := 1.0 - exp(-8.0 * delta)
	_stretch = lerpf(_stretch, clampf(speed / flat_speed, 0.0, 1.0), k)
	# Agitation proportionnelle à la brûlure : la tache tremble plus fort
	# sous une lumière vive.
	var cible_agitation := 0.0 if is_dead else clampf(0.35 + 0.65 * burn, 0.0, 1.0) * float(is_lit)
	_agitation = lerpf(_agitation, cible_agitation, 1.0 - exp(-6.0 * delta))
	_ink_material.set_shader_parameter(&"stretch", _stretch)
	_ink_material.set_shader_parameter(&"agitation", _agitation)
	_perdre_des_gouttes(delta)
	bord.avancer(delta)
	_ink_material.set_shader_parameter(&"retrait", bord.retrait)
	# Saut : se ramasse en goutte en l'air, s'écrase à l'atterrissage.
	# (seulement la flaque : l'esprit humanoïde saute avec son corps).
	var airborne := not is_on_floor() and not sur_mur and not is_dead and form == Form.FLAT and morph < 0.5
	_gather = lerpf(_gather, 1.0 if airborne else 0.0, 1.0 - exp(-(14.0 if airborne else 30.0) * delta))
	_splat = move_toward(_splat, 0.0, delta * 3.0)
	_ink_material.set_shader_parameter(&"gather", _gather)
	_ink_material.set_shader_parameter(&"splat", _splat)
	_update_air_drop(delta)
	_tete.visuel(delta)
	plongee.avancer(delta, _tete)
	_montrer_le_corps()
	_refresh_visual_scale()
	marches.plier([_ink_material, _halo.material_override as ShaderMaterial, _silhouette.material_override as ShaderMaterial])
	_update_eyes(delta)
	var haze_mat := _haze.material_override as ShaderMaterial
	if haze_mat:
		haze_mat.set_shader_parameter(&"strength", _agitation)
	_haze.visible = _agitation > 0.01
	_haze.scale = Vector3.ONE * get_blob_scale() * echelle
	_update_halo()
	_update_silhouette()
	if _tuyau:
		_tuyau.visuel(delta)


## Ses yeux, visibles à travers le décor quand un meuble la cache.
## La marge ignore ce qui cache le disque de moins que la hauteur de l'ombre
## (l'ombre elle-même, surtout debout).
func _update_silhouette() -> void:
	_silhouette.visible = not is_dead and not under_cover and glissade < 0.5
	# En saut, le disque suit la goutte de vol (sinon la goutte, juste
	# au-dessus de lui, le cache et passe pour un meuble).
	var sol := lerpf(get_blob_scale(), 1.0, morph)
	var goutte := 0.45 * get_blob_scale() * (1.0 + _drop_elongation * 0.9)
	# Au mur, le disque s'y plaque comme la flaque : couché, il entrerait dedans
	# et se croirait caché.
	var au_mur := not is_zero_approx(_visual.rotation.x)
	var base := _visual.basis.orthonormalized() if au_mur else Basis.IDENTITY
	_silhouette.basis = base.scaled(Vector3.ONE * echelle * lerpf(sol, goutte, _gather))
	_silhouette.position = (base * _silhouette_base_position).lerp(_air_drop.position, _gather)
	# Debout, ses yeux sont à la hauteur de sa tête.
	_silhouette.position.y += human_height * 0.8 * morph
	var mat := _silhouette.material_override as ShaderMaterial
	var marge := lerpf(0.25 * echelle, human_height * 0.5, morph)
	# La goutte est devant son centre d'au plus sa longueur : on l'ignore.
	marge = maxf(marge, _gather * 0.6 * get_blob_scale() * echelle * (1.0 + _drop_elongation))
	# Ce qui sort de la flaque est devant le disque : ce n'est pas un meuble.
	if plongee.dehors():
		marge = maxf(marge, 1.6 * echelle)
	mat.set_shader_parameter(&"marge", marge)
	_colle = move_toward(_colle, 1.0 if morph > 0.95 and _meuble_contre_elle() else 0.0, get_physics_process_delta_time() * 6.0)
	mat.set_shader_parameter(&"colle", _colle)
	mat.set_shader_parameter(&"face_camera", smoothstep(0.0, 1.0, maxf(_gather, morph)))
	_hors_image = move_toward(_hors_image, _ramener_dans_l_image(), get_physics_process_delta_time() * 5.0)
	mat.set_shader_parameter(&"hors_image", _hors_image)


## Derrière le coffre à jouets, elle sort de l'image, ou n'y laisse qu'un œil : ses yeux
## devinés restent au bord. 1 quand on ne la voit plus du tout. Pas pendant une scène
## jouée : la caméra regarde ailleurs, c'est voulu.
func _ramener_dans_l_image() -> float:
	var camera := get_viewport().get_camera_3d()
	var la := _silhouette.global_position
	if camera == null or en_scene() or Oreille.en_plan(camera) or camera.is_position_behind(la):
		return 0.0
	var ici := camera.unproject_position(la)
	var large := ici.distance_to(camera.unproject_position(la + camera.global_basis.x * YEUX_DEVINES * _silhouette.scale.x))
	var image := get_viewport().get_visible_rect()
	var dedans := image.grow(-minf(large, image.size.y * 0.2))
	if dedans.has_point(ici):
		return 0.0
	_silhouette.global_position = camera.project_position(ici.clamp(dedans.position, dedans.end),
			-(camera.global_transform.affine_inverse() * la).z)
	return 0.0 if image.has_point(ici) else 1.0


## Debout : un meuble tout contre elle la cache-t-il à la caméra ? Sa tête et ses deux
## vrais yeux : sous une chaise, le siège passe devant sa tête, mais on voit ses yeux, et
## il ne faut pas en dessiner deux de plus.
func _meuble_contre_elle() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_inside_tree():
		return false
	for la: Vector3 in [_silhouette.global_position] + _spirit.ou_sont_ses_yeux():
		var q := PhysicsRayQueryParameters3D.create(la + (camera.global_position - la).normalized() * 3.0 * echelle,
				la, collision_mask & ~human_only_layers, [get_rid()])
		q.hit_from_inside = true
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


func _update_halo() -> void:
	if not show_halo:
		return
	_halo.visible = not is_dead and not under_cover
	var s := get_blob_scale()
	# Au sol : suit la flaque (encre restante, coulée, écrasement à
	# l'atterrissage, mêmes facteurs que ink_blob). Plus petit et plus discret
	# en forme humanoïde, qui se lit déjà par sa silhouette.
	var sol := lerpf(s, 0.75, morph) * (1.0 + _splat * 0.4)
	var coulee := _stretch * 0.45 * (1.0 - morph) * (1.0 - _gather)
	# En l'air : un petit halo face caméra autour de la goutte de vol.
	var goutte := 0.55 * s * (1.0 + _drop_elongation * 0.3)
	var k := lerpf(sol, goutte, _gather)
	var sx := k / (1.0 + coulee * 0.35)
	var sz := k * (1.0 + coulee)
	_halo.basis = (Basis(Vector3.UP, _visual.rotation.y) if is_zero_approx(_visual.rotation.x) else _visual.basis.orthonormalized()).scaled(Vector3(sx, k, sz) * echelle * _taille_glissade().lerp(Vector3.ONE, 0.45))
	_halo.position = _halo_base_position.lerp(_air_drop.position, _gather)
	# Plus il fait noir, plus le halo se refroidit et respire lentement ;
	# complètement dans le noir total (on peut s'y redresser).
	var noir := 1.0 - smoothstep(seuil_ombre_totale, seuil_ombre_totale * 3.0, light_level)
	if form != Form.FLAT:
		noir = 0.0
	_zone_glow = move_toward(_zone_glow, noir, get_process_delta_time() * 2.5)
	var mat := _halo.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"zone", _zone_glow)
		mat.set_shader_parameter(&"danger", _agitation)
		# De près, on n'a plus besoin d'elle comme repère.
		mat.set_shader_parameter(&"intensite", HALO * force_halo(_exposition_ici()) * lerpf(1.0, 0.45, morph) * (1.0 - lerpf(0.5, 1.0, morph) * vue_de_pres()))
		mat.set_shader_parameter(&"face_camera", smoothstep(0.0, 1.0, _gather))


## Une goutte à l'écran, au moins (part de sa hauteur).
const GOUTTE_A_L_ECRAN := 0.012


## Dans la lumière, on voit l'encre la quitter : des gouttes se détachent de son bord, ou
## de son corps, et s'évaporent. D'autant plus que ça brûle ; rien à l'abri.
func _perdre_des_gouttes(delta: float) -> void:
	if not is_lit or is_dead or _tuyau != null:
		return
	_prochaine_goutte -= delta * clampf(0.6 + burn, 0.6, 2.5)
	if _prochaine_goutte > 0.0:
		return
	_prochaine_goutte = randf_range(0.03, 0.075)
	if _vapeur == null:
		_vapeur = GouttesEncre.new()
		_vapeur.name = &"Vapeur"
		add_child(_vapeur)
	_vapeur.echelle = echelle * maxf(_tete.gros() / get_blob_scale(), 1.0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		_vapeur.au_moins = GOUTTE_A_L_ECRAN * 2.0 * cam.global_position.distance_to(global_position) * tan(deg_to_rad(cam.fov) * 0.5)
	var d := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var rayon := lerpf(0.4 * get_blob_scale(), 0.13, morph)
	_vapeur.evaporer(global_position + (d * rayon + Vector3.UP * lerpf(0.03, randf_range(0.25, 1.1), morph)) * echelle, d)


## Le halo se voit pareil partout : l'œil très ouvert d'une pièce sombre en faisait un
## anneau éclatant, et celui de la cuisine en pleine lumière l'effaçait.
static func force_halo(exposition: float) -> float:
	return clampf(HALO_EXPOSITION / maxf(exposition, 0.01), 0.2, 1.8)


func _exposition_ici() -> float:
	var cam := get_viewport().get_camera_3d()
	var env := cam.environment if cam and cam.environment else get_world_3d().environment
	return env.tonemap_exposure if env else 1.0


func _track_landing(delta: float, fall_speed: float) -> void:
	if not is_on_floor():
		_air_time += delta
		return
	if _air_time > 0.12:
		var strength := clampf(fall_speed / jump_velocity, 0.3, 1.0)
		_splat = strength
		landed.emit(strength)
	_air_time = 0.0


# --- Mur (morceau de soi « mur ») --------------------------------------------
# Une ombre, ça monte aux murs : en flaque, dans le noir, il suffit de pousser
# contre un mur pour s'y plaquer (sans touche), et elle y glisse
# comme une ombre portée. Le corps entier pivote (son haut = la normale du
# mur) : collision, flaque, halo et yeux sont alors à plat sur le mur. Les
# commandes restent celles du sol, relatives à la caméra : pousser vers le
# mur fait monter, s'en écarter fait descendre, gauche / droite le longent.
# Elle se décroche d'un saut, dans la lumière (comme au sol, elle y
# brûle), en rejoignant le sol, ou en passant sur le dessus d'un meuble.
# Surfaces interdites (vitre, rideau...) : groupe ou méta `non_adherent`.

## Plaque la flaque au mur le plus proche, s'il y en a un à portée. Faux sinon.
func essayer_mur() -> bool:
	if sur_mur or form != Form.FLAT or is_dead or possessed:
		return false
	var hit := _chercher_mur()
	if hit.is_empty():
		return false
	_coller_mur(hit.normal, hit.position)
	return true


## En flaque, poussée contre un mur adhérent dans le noir : au bout de
## `delai_mur`, elle y monte. Vrai si elle s'est plaquée.
func _pousser_mur(direction: Vector3, delta: float) -> bool:
	if not peut_monter_murs or form != Form.FLAT or is_lit or held != null \
			or under_cover or is_dead or possessed or _repos_mur > 0.0 \
			or direction.length_squared() < 0.25 or not is_on_floor():
		_pousse_mur = 0.0
		return false
	var contre: KinematicCollision3D = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		if absf(n.y) < 0.3 and direction.normalized().dot(-n) > 0.5 and _adherent(c.get_collider()):
			contre = c
			break
	if contre == null:
		_pousse_mur = 0.0
		return false
	_pousse_mur += delta
	if _pousse_mur < delai_mur:
		return false
	_pousse_mur = 0.0
	_coller_mur(contre.get_normal(), contre.get_position())
	return true


## Se décroche du mur (`saut` : en s'en écartant d'un bond).
func quitter_mur(saut: bool = false) -> void:
	if not sur_mur:
		return
	sur_mur = false
	_repos_mur = repos_mur
	var n := mur_normale
	motion_mode = MOTION_MODE_GROUNDED
	# Redressée, la flaque doit tenir à un rayon du mur.
	var pos := global_position + n * (_flat_radius + 0.01 * echelle)
	global_transform = Transform3D(Basis.IDENTITY, pos)
	velocity = n * flat_speed * (0.6 if saut else 0.15)
	if saut:
		velocity.y = jump_velocity * 0.6
		jumped.emit()
	_visual.rotation.y = atan2(-n.x, -n.z)
	_spirit.rotation.y = _visual.rotation.y
	_sensor.normale = Vector3.UP
	mur_normale = Vector3.ZERO
	mur_change.emit(false)


func _adherent(corps: Object) -> bool:
	var n := corps as Node
	return n != null and not n.is_in_group(&"non_adherent") and not n.get_meta(&"non_adherent", false)


## Mur le plus proche autour de la flaque (rayons horizontaux).
func _chercher_mur() -> Dictionary:
	var space := get_world_3d().direct_space_state
	var centre := global_position + Vector3.UP * maxf(_flat_height * 0.5, 0.005 * echelle)
	var portee := _flat_radius * portee_mur
	var meilleur := {}
	var d_min := INF
	for i in 16:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var q := PhysicsRayQueryParameters3D.create(centre, centre + dir * portee,
				collision_mask & ~human_only_layers, [get_rid()])
		var h := space.intersect_ray(q)
		if h.is_empty() or absf((h.normal as Vector3).y) > 0.3 or not _adherent(h.collider):
			continue
		var d := centre.distance_to(h.position)
		if d < d_min:
			d_min = d
			meilleur = h
	return meilleur


## Repère du corps sur un mur : haut = normale, avant (-Z) = vers le haut du mur.
func _base_mur(n: Vector3) -> Basis:
	var haut := Vector3.UP - n * n.dot(Vector3.UP)
	if haut.length_squared() < 1e-4:
		haut = Vector3.FORWARD
	var z := -haut.normalized()
	var x := n.cross(z).normalized()
	return Basis(x, n, x.cross(n).normalized())


func _coller_mur(n: Vector3, point: Vector3) -> void:
	release()
	sur_mur = true
	mur_normale = n.normalized()
	motion_mode = MOTION_MODE_FLOATING
	velocity = Vector3.ZERO
	# Le disque, couché sur le mur, ne doit pas mordre le sol.
	var pos := point + mur_normale * 0.002 * echelle
	pos.y = maxf(pos.y, global_position.y + _flat_radius + 0.01 * echelle)
	global_transform = Transform3D(_base_mur(mur_normale), pos)
	_visual.rotation.y = 0.0
	_spirit.rotation.y = 0.0
	_sensor.normale = mur_normale
	_splat = 0.6
	mur_change.emit(true)


func _physics_mur(delta: float, input: Vector2, en_action: bool) -> void:
	if is_lit:
		quitter_mur()   # la lumière la décroche
		return
	if not en_action and Input.is_action_just_pressed(&"jump"):
		quitter_mur(true)
		return
	var n := mur_normale
	var d := _input_basis * Vector3(input.x, 0.0, input.y)
	d.y = 0.0
	d = d.normalized() * minf(input.length(), 1.0)
	var haut := (Vector3.UP - n * n.y).normalized()
	# Vers le mur = monter, à l'opposé = descendre, le reste longe le mur.
	var voulu := (d - n * d.dot(n)) + haut * (-d.dot(n))
	voulu = voulu.limit_length(1.0) * flat_speed * vitesse_mur
	var v := velocity - n * velocity.dot(n)
	v = v.move_toward(voulu, (acceleration if voulu != Vector3.ZERO else deceleration) * delta)
	# Adhérence : une légère poussée vers le mur garde le contact.
	velocity = v - n * 0.3 * sqrt(echelle)
	var avant := global_position
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n2 := c.get_normal()
		if n2.dot(n) > 0.9:
			continue
		# Rejoint le sol en descendant.
		if n2.y > 0.7 and v.dot(Vector3.DOWN) > 0.0:
			quitter_mur()
			return
		# Coin rentrant : on passe sur l'autre mur.
		if absf(n2.y) < 0.3 and v.dot(-n2) > 0.0 and _adherent(c.get_collider()):
			_tourner_mur(n2, c.get_position())
			n = mur_normale
			break
	if not _toucher_mur():
		# Arête : en montant, on passe sur le dessus du meuble ; sinon on reste
		# au bord (pas de saut dans le vide).
		if v.dot(haut) > 0.0 and _passer_dessus(avant):
			return
		global_position = avant
		velocity = Vector3.ZERO
	# La flaque regarde là où elle glisse.
	var local := global_basis.inverse() * v
	if Vector2(local.x, local.z).length_squared() > 1e-6:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-local.x, -local.z), turn_speed * delta)
	_spirit.rotation.y = _visual.rotation.y


## Toujours plaquée ? Suit aussi les surfaces légèrement courbes.
func _toucher_mur() -> bool:
	var n := mur_normale
	var marge := _flat_height + 0.02 * echelle
	var q := PhysicsRayQueryParameters3D.create(global_position + n * marge,
			global_position - n * marge, collision_mask & ~human_only_layers, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or (h.normal as Vector3).dot(n) < 0.7 or not _adherent(h.collider):
		return false
	if (h.normal as Vector3).dot(n) < 0.999:
		mur_normale = (h.normal as Vector3).normalized()
		global_basis = _base_mur(mur_normale)
		_sensor.normale = mur_normale
	return true


func _tourner_mur(n2: Vector3, contact: Vector3) -> void:
	var n := mur_normale
	var pos := contact + n * (_flat_radius + 0.002 * echelle) + n2 * 0.002 * echelle
	pos.y = global_position.y
	mur_normale = n2.normalized()
	global_transform = Transform3D(_base_mur(mur_normale), pos)
	_sensor.normale = mur_normale


## Au sommet d'un mur bas (dessus d'un meuble) : la flaque s'y pose.
func _passer_dessus(avant: Vector3) -> bool:
	var n := mur_normale
	var p := avant + Vector3.UP * (_flat_radius * 1.2) - n * (_flat_radius * 1.3)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * _flat_radius,
			p - Vector3.UP * (_flat_radius * 2.5), collision_mask & ~human_only_layers, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	# Un dessus, c'est plus haut que là où l'on était (pas le sol d'en bas).
	if h.is_empty() or (h.normal as Vector3).y < 0.7 or (h.position as Vector3).y < avant.y:
		return false
	quitter_mur()
	global_position = (h.position as Vector3) + Vector3.UP * 0.002 * echelle
	velocity = -n * flat_speed * 0.2
	return true


## Valeurs d'animation (lecture seule, pour les tests et le debug).
## « S'étirer » : si la flaque touche l'ombre portée de la lumière qui domine,
## elle s'y fond et glisse jusqu'à son bout. Vrai si le glissement commence.
func essayer_etirer() -> bool:
	if not peut_etirer:
		return false
	if form != Form.FLAT or sur_mur or possessed or held or is_dead \
			or not (etiree or is_on_floor()):
		etirement_refuse.emit()
		return false
	if _dirige:
		if not _dirige.commencer():
			etirement_refuse.emit()
			return false
		velocity = Vector3.ZERO
		etiree = true
		etirement.emit(true)
		_former_etirement(Vector2(0.5, 0.75))
		return true
	if _chemin_ombre == null:
		_chemin_ombre = CheminOmbre.new(_sensor, seuil_brulure, collision_mask,
				max_step_height, [get_rid()] as Array[RID], echelle)
	var ici := _sensor.get_ground_point()
	var lumiere := _chemin_ombre.lumiere_dominante(ici)
	var debut: Variant = null if lumiere == null else _chemin_ombre.depart(lumiere, ici)
	if debut == null:
		etirement_refuse.emit()
		return false
	if not etiree:
		_hauteur_sol = global_position.y - ici.y
	_lumiere_etirement = lumiere
	_chemin = PackedVector3Array()
	_chemin_i = 0
	_portage = true
	_ici_depart = ici
	_chemin_ombre.commencer(lumiere, debut)
	_recherche = true
	velocity = Vector3.ZERO
	_sens_etire = _chemin_ombre.sens(lumiere, debut)
	_sensor.ligne = _sens_etire
	if not etiree:
		etiree = true
		etirement.emit(true)
	_former_etirement(Vector2(0.45, 2.6))
	_poursuivre_recherche()
	return true


## Explore l'ombre portée un peu à chaque image (une grande ombre coûte
## plusieurs images) ; à la fin, lance le glissement, ou refuse s'il n'y a
## rien à suivre.
func _poursuivre_recherche() -> void:
	if not _chemin_ombre.avancer(BUDGET_RECHERCHE_US):
		return
	_recherche = false
	var chemin := _chemin_ombre.chemin()
	var longueur := _ici_depart.distance_to(chemin[0]) if chemin.size() > 0 else 0.0
	for i in range(1, chemin.size()):
		longueur += chemin[i - 1].distance_to(chemin[i])
	if longueur < etirement_min:
		reformer()
		etirement_refuse.emit()
		return
	_chemin = chemin
	_chemin_i = 0
	if mene_a_une_sortie(chemin[chemin.size() - 1]):
		Monde.noter(CLE_ETIRER_APPRIS, true)


## Vrai si `p` (le bout d'un étirement) touche une sortie de la pièce (à
## moins de 35 cm de sa boîte, en plan). Les sorties n'ont pas de couche de
## collision : on mesure leur boîte plutôt que d'interroger la physique.
func mene_a_une_sortie(p: Vector3) -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	for z in scene.find_children("*", "ExitZone", true, false):
		for cs in (z as Node).find_children("*", "CollisionShape3D", true, false):
			var forme := cs as CollisionShape3D
			if not forme.shape is BoxShape3D:
				continue
			var local := forme.global_transform.affine_inverse() * p
			var demi := (forme.shape as BoxShape3D).size * 0.5
			var ecart := Vector2(maxf(absf(local.x) - demi.x, 0.0), maxf(absf(local.z) - demi.z, 0.0))
			if ecart.length() < 0.35:
				return true
	return false


## Où est la main de l'ombre étirée (dirigé), ou INF : la caméra s'en approche.
func main_etiree() -> Vector3:
	return _dirige.main() if _dirige and etiree else Vector3.INF


## Vrai si l'on tient `quoi` : à pleines mains, ou de loin par son ombre.
func tient(quoi: Grabbable) -> bool:
	return held == quoi or (etiree and _dirige != null and _dirige.tenu() == quoi)


## L'objet que la main étirée peut saisir (dirigé) : le HUD montre sa touche.
func montrer_prise(g: Grabbable) -> void:
	focus_activate = null
	focus_move = g


## La sonde de l'apprentissage : la même exploration qu'un vrai étirement,
## un peu à chaque image, sans bouger l'ombre. Relancée quand l'ombre bouge,
## et de temps en temps à l'arrêt (un objet poussé change les ombres).
func _sonder_etirement(delta: float) -> void:
	if _dirige:
		# Le joueur choisit son chemin : on dit seulement si l'on peut partir d'ici.
		_sonde_attente -= delta
		if _sonde_attente > 0.0:
			return
		_sonde_attente = 0.15
		var libre := peut_etirer and form == Form.FLAT and not sur_mur and not possessed \
				and not held and not is_in_action() and is_on_floor()
		apercu_chemin = _dirige.apercu(APERCU_DIRIGE * echelle) if libre and apercu_etirement else PackedVector3Array()
		indice_etirer = sonder_etirement and apercu_chemin.size() > 1
		return
	if not (sonder_etirement or apercu_etirement) or not peut_etirer or form != Form.FLAT or etiree \
			or held or sur_mur or possessed or is_in_action() or not is_on_floor():
		indice_etirer = false
		apercu_chemin = PackedVector3Array()
		_sonde_en_cours = false
		return
	var ici := _sensor.get_ground_point()
	if ici.distance_to(_sonde_ici) > 0.08:
		indice_etirer = false
		apercu_chemin = PackedVector3Array()
	if _sonde_en_cours:
		if ici.distance_to(_sonde_ici) > 0.08:
			_sonde_en_cours = false
		elif _sonde.avancer(BUDGET_SONDE_US):
			_sonde_en_cours = false
			var chemin := _sonde.chemin()
			indice_etirer = sonder_etirement and chemin.size() > 0 \
					and mene_a_une_sortie(chemin[chemin.size() - 1])
			apercu_chemin = PackedVector3Array()
			if apercu_etirement and chemin.size() > 1:
				var trajet := PackedVector3Array([ici]) + chemin
				var l := 0.0
				for i in range(1, trajet.size()):
					l += trajet[i].distance_to(trajet[i - 1])
				if l >= APERCU_MIN * echelle:
					apercu_chemin = trajet
			_sonde_attente = 0.4
		return
	_sonde_attente -= delta
	if _sonde_attente > 0.0 and ici.distance_to(_sonde_ici) < 0.04:
		return
	if _sonde == null:
		_sonde = CheminOmbre.new(_sensor, seuil_brulure, collision_mask,
				max_step_height, [get_rid()] as Array[RID], echelle)
	_sonde_ici = ici
	var lumiere := _sonde.lumiere_dominante(ici)
	var debut: Variant = null if lumiere == null else _sonde.depart(lumiere, ici)
	if debut == null:
		indice_etirer = false
		apercu_chemin = PackedVector3Array()
		_sonde_attente = 0.2
		return
	_sonde.commencer(lumiere, debut)
	_sonde_en_cours = true


## Un morceau revient : la flaque bat comme un cœur, et l'obscurité autour
## d'elle est aspirée à chaque battement. Hors du temps du jeu (cinématique).
func pulser(fois: int = 3, duree: float = 1.0) -> void:
	var t := create_tween().set_ignore_time_scale(true)
	for i in fois:
		t.tween_callback(func():
			if _absorb and _absorb.has_method(&"impulsion"):
				_absorb.impulsion(1.0))
		t.tween_method(_battre, 1.0, 1.4, duree / fois * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_method(_battre, 1.4, 1.0, duree / fois * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _battre(x: float) -> void:
	_pulse = x
	_refresh_visual_scale()


## Reprend la forme de flaque (mesure de la lumière sur la boîte entière).
func reformer() -> void:
	if not etiree:
		return
	etiree = false
	_portage = false
	_recherche = false
	_chemin = PackedVector3Array()
	if _dirige:
		_dirige.arreter()
	_sensor.ligne = Vector3.ZERO
	light_level = _sensor.get_light_level()
	_former_etirement(Vector2.ONE)
	etirement.emit(false)


## Vrai pendant le glissement le long d'une ombre portée.
func glisse() -> bool:
	return etiree and (_recherche or _chemin_i < _chemin.size())


## Une image de la flaque fondue dans l'ombre. Vrai si l'image est prise
## (sinon elle vient de se reformer et l'image continue normalement).
func _physics_etirement(delta: float) -> bool:
	velocity = Vector3.ZERO
	if _dirige:
		focus_activate = null   # rien d'autre à faire tant qu'on tient l'ombre
		focus_move = null
		return _dirige.physique(delta)
	var ici := global_position - Vector3.UP * _hauteur_sol
	if not Input.is_action_pressed(&"etirer"):
		_portage = false
	if _recherche:
		_poursuivre_recherche()
		return true
	if glisse():
		var reste := vitesse_etirement * delta
		while reste > 0.0 and _chemin_i < _chemin.size():
			var cible := _chemin[_chemin_i]
			var d := ici.distance_to(cible)
			# L'ombre a pu bouger (une pale, un objet poussé) : le pas suivant
			# doit encore tenir, sinon on s'arrête au dernier point sûr.
			var sens := _chemin_ombre.sens(_lumiere_etirement, cible)
			if sens == Vector3.ZERO or not _chemin_ombre.tient(_lumiere_etirement, cible, sens):
				_chemin_i = _chemin.size()
				break
			_sens_etire = sens
			if d <= reste:
				ici = cible
				reste -= d
				_chemin_i += 1
			else:
				ici = ici.move_toward(cible, reste)
				reste = 0.0
		_aller_etiree(ici)
		if not glisse():
			_former_etirement(Vector2(0.55, 2.0))
		return true
	if _portage:
		var porte: Variant = _chemin_ombre.porter(_lumiere_etirement, ici, vitesse_portage * delta)
		if porte == null:
			_portage = false
		else:
			_sens_etire = _chemin_ombre.sens(_lumiere_etirement, porte)
			_aller_etiree(porte)
		return true
	if Input.is_action_just_pressed(&"etirer"):
		essayer_etirer()
		return true
	var bouge := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back") != Vector2.ZERO
	for action in [&"jump", &"transform", &"interact", &"grab", &"possess"]:
		bouge = bouge or Input.is_action_just_pressed(action)
	if bouge:
		reformer()
		return false
	return true


## Mise en scène : la flaque s'étire seule vers `cible`, si l'ombre où elle est
## le permet. `lacher_etirement` la fait revenir.
func montrer_etirement(cible: Vector3) -> bool:
	if _dirige == null or not essayer_etirer():
		return false
	_dirige.guide = cible
	return true


func lacher_etirement() -> void:
	if _dirige:
		_dirige.guide = Vector3.INF


## Direction demandée par le joueur au sol, relative à la caméra (longueur 0..1).
func direction_voulue() -> Vector3:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	_refresh_input_basis(input)
	return _input_basis * Vector3(input.x, 0.0, input.y)


func _aller_etiree(sol: Vector3) -> void:
	global_position = sol + Vector3.UP * _hauteur_sol
	orienter_etirement(_sens_etire)


## La flaque étirée est un trait dans la direction `sens` (mesure et visuel).
## Sur un mur de normale `n`, la tache est à plat contre lui.
func orienter_etirement(sens: Vector3, n := Vector3.UP) -> void:
	_sens_etire = sens
	_sensor.ligne = _sens_etire
	if n == Vector3.UP:
		_visual.rotation = Vector3(0.0, atan2(-_sens_etire.x, -_sens_etire.z), 0.0)
	else:
		_visual.rotation = _base_mur(n).get_euler()
	_spirit.rotation.y = _visual.rotation.y


func _former_etirement(cible: Vector2) -> void:
	if _tween_etirement:
		_tween_etirement.kill()
	_tween_etirement = create_tween()
	_tween_etirement.tween_method(func(v: Vector2) -> void:
		_etirement = v
		_refresh_visual_scale(), _etirement, cible, 0.18).set_trans(Tween.TRANS_SINE)


func get_jump_gather() -> float:
	return _gather


func get_landing_splat() -> float:
	return _splat


## Goutte de vol : la flaque se résorbe en une goutte dont la forme suit la
## trajectoire (aérodynamique) : étirée pointe en bas à la montée, ronde au
## sommet, étirée pointe en haut à la descente.
func _update_air_drop(delta: float) -> void:
	var v := velocity
	if _gather < 0.02 or is_dead:
		_air_drop.visible = false
		# En humanoïde, la flaque résiduelle aux pieds ne suit pas le saut.
		_visual.visible = not is_dead and not (morph > 0.5 and not is_on_floor())
		air_phase = &"ground"
		return
	var apex_speed := jump_velocity * 0.25
	if v.y > apex_speed:
		air_phase = &"rise"
	elif v.y < -apex_speed:
		air_phase = &"fall"
	else:
		air_phase = &"apex"
	# Étirement proportionnel à la vitesse (un peu plus en chute, qui accélère).
	var target_e := clampf(v.length() / (jump_velocity * 1.1), 0.0, 1.0)
	if air_phase == &"fall":
		target_e = minf(target_e * 1.15, 1.0)
	elif air_phase == &"apex":
		target_e *= 0.1
	var k := 1.0 - exp(-18.0 * delta)
	_drop_elongation = lerpf(_drop_elongation, target_e, k)
	if v.length() > 0.3:
		_drop_up = _drop_up.slerp(v.normalized(), k)
	(_air_drop.material_override as ShaderMaterial).set_shader_parameter(&"elongation", _drop_elongation)
	(_air_drop.material_override as ShaderMaterial).set_shader_parameter(&"agitation", _agitation)

	# Repère : +Y dans le sens du mouvement.
	var y := _drop_up.normalized()
	var ref := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	var r := 0.27 * get_blob_scale() * echelle * sqrt(_gather)
	_air_drop.basis = Basis(x, y, z).scaled(Vector3.ONE * r)
	_air_drop.position = Vector3(0, r * (1.0 + _drop_elongation * 0.9), 0)
	_air_drop.visible = true
	# La flaque (et ses gouttelettes satellites) disparaît une fois résorbée.
	_visual.visible = _gather < 0.85


## Forme actuelle de la goutte de vol (pour les tests et le debug).
func get_air_drop_state() -> Dictionary:
	return {
		"phase": air_phase,
		"elongation": _drop_elongation,
		"axis": _drop_up.normalized(),
		"visible": _air_drop.visible,
	}


# --- Possession -------------------------------------------------------------

## Entre dans un hôte (en flaque, sur sa trace d'ombre).
func possess(host: PossessableHost) -> void:
	if possessed or host == null or form != Form.FLAT or is_dead:
		return
	reformer()
	release()
	possessed = host
	host.set_controlled(true)
	_collision.disabled = true
	velocity = Vector3.ZERO
	is_lit = false
	global_position = host.global_position
	possession_changed.emit(host)


## Sort de l'hôte, à l'endroit le moins éclairé autour de lui. `forced` :
## l'encre est épuisée, l'ombre est éjectée affaiblie.
func unpossess(forced: bool = false) -> void:
	if possessed == null:
		return
	var host := possessed
	var spot := find_exit_spot(host)
	host.set_controlled(false)
	possessed = null
	global_position = spot
	velocity = Vector3.ZERO
	_collision.disabled = false
	if forced:
		_set_ink(maxf(ink, eject_ink))
	possession_changed.emit(null)


## Part de la possession écoulée : 1 = encre pleine, 0 = éjection.
func get_possession_left() -> float:
	return ink


func _physics_possessed(delta: float) -> void:
	global_position = possessed.global_position
	velocity = Vector3.ZERO
	is_lit = false
	_update_focus()
	if focus_activate and Input.is_action_just_pressed(&"interact"):
		_toucher(focus_activate)
	if Input.is_action_just_pressed(&"possess"):
		unpossess()
		return
	_set_ink(ink - delta / maxf(possession_time, 0.01))
	if ink <= 0.0:
		unpossess(true)


func _drop_possession() -> void:
	_cancel_charge()
	if possessed:
		possessed.set_controlled(false)
		possessed = null
		_collision.disabled = false
		possession_changed.emit(null)


## Endroit libre, au sol, le moins éclairé autour de l'hôte (à score égal,
## le plus proche).
func find_exit_spot(host: PossessableHost) -> Vector3:
	var space := get_world_3d().direct_space_state
	var origin := host.global_position
	var exclude: Array[RID] = [get_rid(), host.get_rid()]
	var probe := SphereShape3D.new()
	probe.radius = FLAT_RADIUS
	var shape_query := PhysicsShapeQueryParameters3D.new()
	shape_query.shape = probe
	shape_query.collision_mask = 1
	shape_query.exclude = exclude
	var best := origin
	var best_score := INF
	for r in [host.trace_radius + 0.5, host.trace_radius + 1.3, host.trace_radius + 2.2]:
		for i in 16:
			var a := TAU * i / 16.0
			var p: Vector3 = origin + Vector3(cos(a) * r, 0.0, sin(a) * r)
			var sight := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.5, p + Vector3.UP * 0.5, 1, exclude)
			if not space.intersect_ray(sight).is_empty():
				continue
			var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.5, 1, exclude)
			var hit := space.intersect_ray(down)
			if hit.is_empty():
				continue
			p = hit.position + Vector3.UP * 0.02
			shape_query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (FLAT_RADIUS + 0.05))
			if not space.intersect_shape(shape_query, 1).is_empty():
				continue
			# L'hôte reste sur place : son ombre projetée protège (non exclu).
			var score: float = _sensor.lit_count_at(p) * 10.0 + r
			if score < best_score:
				best_score = score
				best = p
	return best


## Entrée en possession : P sur l'ombre d'un hôte lance le noircissement ;
## il faut y rester jusqu'au bout (sortir de l'ombre ou rappuyer sur P annule).
func _update_possess_charge(delta: float) -> void:
	if possess_target == null:
		if focus_host and Input.is_action_just_pressed(&"possess"):
			possess_target = focus_host
			_charge = 0.0
		return
	if Input.is_action_just_pressed(&"possess") and _charge > 0.05:
		_cancel_charge()
		return
	if form != Form.FLAT or not possess_target.trace_contains(global_position):
		_cancel_charge()
		return
	_charge = minf(_charge + delta / maxf(possess_charge_time, 0.01), 1.0)
	possess_target.set_possession_fill(_charge, global_position)
	if _charge >= 1.0:
		var host := possess_target
		possess_target = null
		_charge = 0.0
		possess(host)


func _cancel_charge() -> void:
	if possess_target:
		possess_target.set_possession_fill(0.0, global_position)
	possess_target = null
	_charge = 0.0


## Avancement de l'animation d'entrée (0..1), 0 si aucune.
func get_possess_charge() -> float:
	return _charge if possess_target else 0.0


## Gravit seule une marche négligeable (≤ max_step_height) : monter, avancer,
## puis se reposer dessus. Rien ne se passe si l'obstacle est plus haut.
func _try_step_up(motion: Vector3) -> void:
	var up := Vector3.UP * max_step_height
	var xf := global_transform
	if test_move(xf, up):
		return
	var raised := xf.translated(up)
	var forward := motion.normalized() * maxf(motion.length(), 0.08)
	if test_move(raised, forward):
		return
	var stepped := raised.translated(forward)
	var hit := KinematicCollision3D.new()
	if not test_move(stepped, -up * 1.05, hit):
		return
	var top := stepped.origin.y + hit.get_travel().y
	if top - xf.origin.y < 0.01:
		return
	global_position = Vector3(stepped.origin.x, top, stepped.origin.z)
	apply_floor_snap()
