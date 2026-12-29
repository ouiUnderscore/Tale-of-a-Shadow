extends Node3D
## Script commun aux pièces de test.
##
## F1    : debug de la lumière : éclairage de debug, boîte du capteur et
##         panneau DebugLumiere (puis F2 invincible, F3 carte, F4 rayons).
## R     : renvoie l'ombre au début de la pièce (comme après une mort).
## 1-9   : charge une étape du voyage, dans l'état où l'on y arrive en jouant
##         (pouvoirs retrouvés, entrée) : 1 la chambre, 2 la maison par la
##         chambre, 3 la salle de bain, 4 le tuyau, 5 la cuisine, 6 la cave,
##         7 le hall de retour de la cave (verrou tiré, fusible sur le
##         salon), 9 le jardin ;
## Maj+0-9 : les salles de test (1-3, 4 : possession, 5 : lumière) et les
##         anciennes pièces, hors du parcours (6 : cuisine, 7 : salon,
##         8 : hall, 9 : cave, 0 : salle de bain).
## Échap : menu pause (Options, Quitter...).

const ROOMS := {
	KEY_1: "res://scenes/levels/chambre.tscn",
	KEY_2: "res://scenes/prototypes/salon_refonte.tscn#Entree_Chambre",
	KEY_3: "res://scenes/prototypes/salon_refonte.tscn#Entree_Bain",
	KEY_4: "res://scenes/prototypes/tuyau_refonte.tscn",
	KEY_5: "res://scenes/prototypes/cuisine_refonte.tscn#Entree_Bonde",
	KEY_6: "res://scenes/prototypes/salon_refonte.tscn#Entree_Cuisine",
	KEY_7: "res://scenes/prototypes/salon_refonte.tscn#Entree_Cave",
	KEY_9: "res://scenes/levels/jardin.tscn",
}
const SALLES_TEST := {
	KEY_1: "res://scenes/levels/test_room.tscn",
	KEY_2: "res://scenes/levels/test_room_2.tscn",
	KEY_3: "res://scenes/levels/test_room_3.tscn",
	KEY_4: "res://scenes/levels/test_room_4.tscn",
	KEY_5: "res://scenes/levels/test_lumiere.tscn",
	# Les anciennes pièces, gardées en attendant l'essai des nouvelles.
	KEY_6: "res://scenes/levels/cuisine.tscn",
	KEY_7: "res://scenes/levels/salon.tscn",
	KEY_8: "res://scenes/levels/hall.tscn",
	KEY_9: "res://scenes/levels/cave.tscn",
	KEY_0: "res://scenes/levels/salle_de_bain.tscn",
}
## L'état du monde quand on arrive en jouant dans chaque pièce (raccourcis
## 1-9) : les pouvoirs et les morceaux déjà retrouvés, et où est le fusible.
## « scène#Entrée » : la même pièce, arrivée par une autre entrée.
## Dans la maison, l'ombre garde la taille du départ ; dehors, les morceaux
## la lui rendent (Monde.facteur_taille).
const ARRIVEE := {
	"salon_refonte.tscn#Entree_Cuisine": {"capacites": [&"etirer"], "morceaux": [&"etirer"]},
	"salon_refonte.tscn#Entree_Cave": {"capacites": [&"etirer"], "morceaux": [&"etirer"]},
	# Les anciennes pièces.
	# De la chambre au palier : rien de retrouvé, le perron allumé.
	"hall.tscn#Entree_Chambre": {"capacites": [], "fusible": &"cuisine"},
	"salle_de_bain.tscn": {"capacites": [], "fusible": &"cuisine"},
	"canalisations.tscn": {"capacites": [], "fusible": &"cuisine"},
	"cuisine.tscn": {"capacites": [], "fusible": &"cuisine"},
	"cave.tscn": {"capacites": [&"etirer"], "morceaux": [&"goutte_hotte"], "fusible": &"cuisine"},
	"salon.tscn": {"capacites": [&"etirer"], "morceaux": [&"goutte_hotte"], "fusible": &"salon"},
	"hall.tscn": {"capacites": [&"etirer"], "morceaux": [&"goutte_hotte"], "fusible": &"salon"},
	# Dehors, la taille revient : le morceau de la cuisine compte (échelle 0,225).
	"jardin.tscn": {"capacites": [&"etirer"], "morceaux": [&"goutte_hotte"], "fusible": &"salon"},
}

## Pièce du monde continu (Monde) : l'ombre y garde sa taille retrouvée,
## apparaît à l'entrée par laquelle elle arrive, et les sorties avec une
## scène suivante mènent à la pièce d'après. Faux pour les salles de test.
@export var monde_continu := false
## Durée du fondu au noir d'un passage de pièce.
@export var duree_passage := 1.2
## Durée du fondu qui révèle la pièce à l'arrivée par un passage.
@export var duree_arrivee := 0.8

@export var debug_ambient_energy: float = 3.5
## Explosion jouée à la mort de l'ombre.
@export var death_fx: PackedScene = preload("res://scenes/fx/ink_explosion.tscn")
## Délai avant le retour à l'entrée, pour voir l'explosion.
@export var game_over_delay: float = 1.2
## Durée du fondu au noir qui ramène l'ombre à l'entrée après une mort.
@export var duree_retour: float = 1.2

var _death_fx_instance: Node3D

var _base_ambient_energy: float
var _debug_light: bool = false
## Panneau de debug de la lumière (installé dans chaque pièce, masqué : F1).
var _debug_lumiere: DebugLumiere
## Vrai pour ouvrir le panneau dès l'arrivée (salle de test de la lumière).
var debug_lumiere_ouvert := false

@onready var _env: Environment = $WorldEnvironment.environment
@onready var _shadow: ShadowController = $Shadow
@onready var _hud: Hud = get_node_or_null("Hud")
var _pause_menu: PauseMenu
var _taille_appliquee := false
var _en_passage := false


## Avant le _ready de l'ombre (qui applique son échelle une seule fois) : la
## taille retrouvée grâce aux morceaux de soi.
func _enter_tree() -> void:
	if monde_continu and not _taille_appliquee:
		_taille_appliquee = true
		var ombre := get_node_or_null(^"Shadow") as ShadowController
		if ombre:
			ombre.echelle *= Monde.facteur_taille(scene_file_path)


func _ready() -> void:
	GraphicsConfig.appliquer(get_tree(), self)
	if JaugeImages.utile():
		add_child(JaugeImages.new())
	if monde_continu and _arriver():
		_fondu_arrivee()
	_base_ambient_energy = _env.ambient_light_energy
	_pause_menu = get_node_or_null("PauseMenu")
	if _pause_menu == null:
		_pause_menu = preload("res://scenes/ui/pause_menu.tscn").instantiate()
		add_child(_pause_menu)
	Escalier.marquer(self)
	_shadow.died.connect(_on_shadow_died)
	# Après le _ready de la pièce : ses lumières et son décor existent alors.
	_installer_debug_lumiere.call_deferred()
	for zone in find_children("*", "Area3D", true, false):
		if zone is ExitZone:
			zone.reached.connect(_sur_sortie.bind(zone))
	for morceau in get_tree().get_nodes_in_group(Morceau.GROUPE):
		(morceau as Morceau).recupere.connect(_sur_morceau)
	# Transformation refusée : pas de texte, le son du refus (et la touche
	# grisée dans le HUD).
	_shadow.transform_refused.connect(func(_raison: String):
		Son.jouer(&"refus", _shadow.global_position, -6.0))
	if _hud:
		_hud.shadow = _shadow
		_shadow.transform_refused.connect(_hud.show_transform_refused)
		_shadow.action_refusee.connect(_hud.show_action_refused)
		# Le HUD s'efface derrière le menu.
		_pause_menu.opened.connect(func(): _hud.visible = false)
		_pause_menu.closed.connect(func(): _hud.visible = true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_light"):
		_debug_light = not _debug_light
		_env.ambient_light_energy = debug_ambient_energy if _debug_light else _base_ambient_energy
		_shadow.get_node("LightSensor").show_debug = _debug_light
		if _debug_lumiere:
			_debug_lumiere.panneau_visible = _debug_light
	elif event.is_action_pressed(&"reset_room"):
		if _shadow.en_scene():
			return             # la caméra est partie, l'ombre aussi : la scène finit d'abord
		_shadow.release()
		Piece.remettre_les_objets(get_tree())
		_recommencer()
	elif event is InputEventKey and event.pressed and not event.echo:
		var touche := (event as InputEventKey).physical_keycode
		var salles := SALLES_TEST if (event as InputEventKey).shift_pressed else ROOMS
		if salles.has(touche):
			aller_a(salles[touche])


## Raccourci de debug : une partie neuve, dans l'état où l'on arrive en
## jouant dans `scene` ; l'ombre part du départ prévu par la scène, ou de
## l'entrée donnée après « # » (« hall.tscn#Entree_Chambre »).
static func preparer_arrivee(scene: String) -> void:
	Monde.reinitialiser()
	var a: Dictionary = ARRIVEE.get(scene.get_file(), {})
	if "#" in scene:
		Monde.piece = scene.get_slice("#", 0)
		Monde.entree = StringName(scene.get_slice("#", 1))
	for c in a.get("capacites", []):
		Monde.capacites.append(c)
	for m in a.get("morceaux", []):
		Monde.morceaux.append(m)
	Monde.sauvegarder()
	if a.has("fusible"):
		Monde.poser_fusible(a["fusible"])


func aller_a(scene: String) -> void:
	preparer_arrivee(scene)
	Voyage.ignorer_la_prochaine = true
	MenuTitre.demander(false)
	EcranPassage.aller(get_tree(), scene.get_slice("#", 0))


## Arrivée dans une pièce du monde continu : on la note, et l'ombre se pose sur
## le nœud d'entrée prévu (sinon, le départ de la scène). Vrai si l'on arrive
## par un passage (une entrée prévue).
func _arriver() -> bool:
	Monde.charger()
	_shadow.peut_monter_murs = Monde.a(&"mur")
	_shadow.peut_etirer = Monde.a(&"etirer")
	var attendue := Monde.piece == scene_file_path
	Monde.arriver(scene_file_path)
	Voyage.noter(scene_file_path, Monde.entree if attendue else &"")
	if not attendue or Monde.entree == &"":
		return false
	var repere := find_child(String(Monde.entree), true, false) as Node3D
	if repere == null:
		push_warning("Entrée « %s » introuvable dans %s" % [Monde.entree, scene_file_path])
		return false
	_shadow.poser_depart(Transform3D(repere.global_basis.orthonormalized(), repere.global_position))
	return true


## La pièce apparaît depuis le noir laissé par le passage précédent (ou l'encre du
## chargement s'ouvre sur elle, voir EcranPassage).
func _fondu_arrivee() -> void:
	if EcranPassage.en_cours(get_tree()):
		return
	var calque := CanvasLayer.new()
	calque.name = "Arrivee"
	calque.layer = 50
	var noir := ColorRect.new()
	noir.color = Color.BLACK
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(noir)
	add_child(calque)
	var t := create_tween()
	t.tween_property(noir, "color:a", 0.0, duree_arrivee).set_trans(Tween.TRANS_SINE)
	t.tween_callback(calque.queue_free)


func _sur_morceau(morceau: Morceau) -> void:
	_shadow.peut_monter_murs = _shadow.peut_monter_murs or Monde.a(&"mur")
	_shadow.peut_etirer = _shadow.peut_etirer or Monde.a(&"etirer")


func _sur_sortie(zone: ExitZone) -> void:
	# Salle de test : la sortie ne mène nulle part.
	if zone.scene_suivante == "" or not monde_continu:
		return
	# La pièce suivante n'est pas encore faite (la forêt) : fin de la démo.
	if not ResourceLoader.exists(zone.scene_suivante):
		_fin_demo()
		return
	passer(zone.scene_suivante, zone.entree_suivante)


## Fin de la démo : l'ombre s'arrête, le HUD s'efface, la caméra lève les
## yeux vers l'œil de la tempête (voir FinDemo).
func _fin_demo() -> void:
	if _en_passage:
		return
	_en_passage = true
	_shadow.set_physics_process(false)
	if _hud:
		_hud.visible = false
	var cible := _shadow.global_position + Vector3(0, 8, -20)
	for piece in find_children("*", "Node3D", false, false):
		if piece.has_method(&"point_oeil"):
			cible = piece.call(&"point_oeil")
	var fin := FinDemo.new()
	add_child(fin)
	for piece in find_children("*", "Node3D", false, false):
		if piece.has_method(&"finir"):
			fin.corps = piece.call(&"finir")
	fin.jouer(cible, _shadow)


## Quitte la pièce vers `scene` (arrivée sur le nœud `entree`) : l'ombre
## s'arrête, fondu au noir, sauvegarde, puis changement de scène.
func passer(scene: String, entree: StringName) -> void:
	if _en_passage:
		return
	_en_passage = true
	_shadow.set_physics_process(false)
	var calque := CanvasLayer.new()
	calque.name = "Passage"
	calque.layer = 50
	var noir := ColorRect.new()
	noir.color = Color(0, 0, 0, 0)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(noir)
	add_child(calque)
	var t := create_tween()
	t.tween_property(noir, "color:a", 1.0, duree_passage)
	t.tween_callback(func(): Monde.passer(scene_file_path, scene, entree, get_tree()))


func _installer_debug_lumiere() -> void:
	_debug_lumiere = DebugLumiere.new()
	_debug_lumiere.name = "DebugLumiere"
	_debug_lumiere.ombre = _shadow
	_debug_lumiere.postes = _postes_debug()
	var sol := _emprise_piece()
	# Cases à l'échelle de l'ombre, sans dépasser ~4000 cases.
	_debug_lumiere.cellule_carte = maxf(0.4 * _shadow.echelle, sqrt(sol.get_area() / 4000.0))
	_debug_lumiere.zone_carte = sol
	_debug_lumiere.hauteur_carte = 3.0
	add_child(_debug_lumiere)
	_debug_lumiere.panneau_visible = debug_lumiere_ouvert
	_debug_light = debug_lumiere_ouvert  # le premier F1 referme un panneau ouvert


## Postes de téléportation du panneau de debug (à redéfinir par pièce).
func _postes_debug() -> Dictionary:
	return {"Départ": _shadow.global_position}


## Emprise au sol (x, z) du décor de la pièce, pour la carte de lumière.
func _emprise_piece() -> Rect2:
	var boite := AABB()
	var premier := true
	for m in find_children("*", "MeshInstance3D", true, false):
		if _shadow.is_ancestor_of(m) or not (m as MeshInstance3D).mesh:
			continue
		var a := (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		boite = a if premier else boite.merge(a)
		premier = false
	return Rect2(boite.position.x, boite.position.z, boite.size.x, boite.size.z)


func _on_shadow_died() -> void:
	if death_fx:
		_death_fx_instance = death_fx.instantiate()
		if &"echelle" in _death_fx_instance:
			_death_fx_instance.set(&"echelle", _shadow.echelle)
		_death_fx_instance.transform = Transform3D(Basis.IDENTITY, to_local(_shadow.global_position))
		add_child(_death_fx_instance)
	# Pas d'écran de game over : la dissolution, un fondu au noir, et l'ombre
	# revient à l'entrée de la pièce (comme avec R).
	await get_tree().create_timer(game_over_delay).timeout
	if not _shadow.is_dead or not is_inside_tree():
		return
	var calque := CanvasLayer.new()
	calque.name = "RetourMort"
	calque.layer = 50
	var noir := ColorRect.new()
	noir.color = Color(0, 0, 0, 0)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(noir)
	add_child(calque)
	var t := create_tween()
	t.tween_property(noir, "color:a", 1.0, duree_retour * 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		if _shadow.is_dead:
			_recommencer())
	t.tween_property(noir, "color:a", 0.0, duree_retour * 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(calque.queue_free)


## Recommence la pièce : l'ombre revient à son départ (l'entrée par laquelle
## elle est arrivée), les hôtes chez eux. Touche R, ou après une mort.
func _recommencer() -> void:
	_shadow.respawn()
	for host in get_tree().get_nodes_in_group(PossessableHost.GROUP):
		(host as PossessableHost).reset_to_home()
	if is_instance_valid(_death_fx_instance):
		_death_fx_instance.queue_free()
