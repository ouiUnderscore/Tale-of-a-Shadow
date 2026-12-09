extends "res://scripts/levels/test_level.gd"
## Niveau « La chambre » : l'ombre de Kévin (ShadowController) à l'échelle de la
## pièce (tache de ~20 cm), les zones, la pile de livres et la chute de la lampe.
## Mort, R, F1, H, pause et touches 1-5 : voir test_level.gd.
##
## Solution : sauter d'îlot d'ombre en îlot d'ombre jusqu'au bureau,
## prendre forme humaine dessous (noir total : la lueur de la fenêtre n'y
## passe pas, voir `_preparer_ambiance`), grimper par les
## tiroirs, renverser la pile de livres sur la lampe. Lampe tombée face au
## mur, le chemin vers la porte est dans l'ombre.

const MESSAGE_TROP_GRANDE := "Trop grande pour passer sous la porte…"
const MESSAGE_FIN := "Tu glisses sous la porte. Fin de la chambre."

## Chute de la lampe : le déclenchement est physique (un livre la percute),
## la trajectoire est jouée (comme dans le blockout Blender) pour que la lampe
## finisse toujours au pied du mur, faisceau contre le mur. Les livres, eux,
## restent entièrement physiques. Pose finale = celle du .blend, convertie :
## Blender (3.245, 3.88, 0.085) rot (90°, 0, 50°) -> Godot ci-dessous.
@export var pose_finale_position := Vector3(3.245, 0.085, -3.88)
@export var pose_finale_rotation_deg := Vector3(90.0, 50.0, 0.0)  ## X puis Y (ordre YXZ)
@export var duree_chute := 0.75

@export_group("Pile de livres")
## Rayon de la zone d'interaction de la pile (Interactable, touche E).
@export var portee_pile := 0.08
## Vitesse de bascule de la colonne (rad/s) ; ensuite chaque livre est libre.
@export var bascule_pile := 2.6
## Durée pendant laquelle les livres qui tombent ignorent l'ombre : sa position
## ne doit pas dévier la chute, pour qu'elle soit identique à chaque partie.
@export var duree_chute_pile := 2.5
const INVITE_PILE := "Renverser la pile"

const PHYS_MONDE := 1
const PHYS_OCCULTEUR := 2
const PHYS_LAMPE := 16
const PHYS_LIVRE_EN_CHUTE := 32

@onready var _decor: Node3D = $Decor
@onready var _fondu: ColorRect = $Recit/Fondu
@onready var _message: Label = $Recit/Message

var _tween_message: Tween
var _lampe: RigidBody3D
var _spot: SpotLight3D
var _cable: Node3D
var _pose_lampe: Transform3D
var _lampe_tombee := false
var _fini := false
var _livres: Array[RigidBody3D] = []
var _base_pile: Vector3          ## centre de la base de la pile
var _pile_renversee := false
var _interaction_pile: Interactable


func _ready() -> void:
	super()
	# Seuls les occulteurs (couche 2) cachent la lumière : vitres, abat-jour et
	# ampoule ne sont pas des obstacles.
	(_shadow.get_node("LightSensor") as LightSensor).occluder_mask = PHYS_OCCULTEUR
	# Pièce déjà noire : pas de lumière négative autour de la forme humaine.
	_shadow.get_node("Absorb").set(&"darkening_light", false)
	# Le visuel de l'ombre exporté du blockout ne sert que de repère.
	var repere := _decor.find_child("OBJ_Ombre", true, false) as Node3D
	if repere:
		repere.visible = false

	_lampe = _decor.find_child("OBJ_Lampe", true, false) as RigidBody3D
	_spot = _decor.find_child("LUM_Lampe", true, false) as SpotLight3D
	_cable = _decor.find_child("OBJ_Cable", true, false) as Node3D
	_pose_lampe = _lampe.global_transform

	for livre in get_tree().get_nodes_in_group("pile"):
		_livres.append(livre as RigidBody3D)
	_base_pile = _centre_pile()
	_preparer_interaction_pile()
	_preparer_detection_lampe()
	_preparer_tapis()
	_preparer_ambiance()

	for zone in get_tree().get_nodes_in_group("zones"):
		var a := zone as Area3D
		a.body_entered.connect(_sur_zone_entree.bind(String(a.name)))

	_fondu.color.a = 1.0
	create_tween().tween_property(_fondu, "color:a", 0.0, 1.2)


## Densité du faisceau de la lampe dans le brouillard (6 au post-import).
@export var voile_lampe := 1.0
## Lueur de la lune qui passe par la fenêtre, en part de la lune directe.
## Comptée à 100 % par le capteur : à 0,7, elle apporte 0,015 à 0,055 au sol
## selon la distance à la fenêtre ; le dessous du bureau, collé au mur de la
## fenêtre, n'en reçoit rien.
@export var part_lueur_fenetre := 0.7
## Lumière renvoyée par la pièce, en part de la lune : à 0,13, elle apporte
## ≈ 0,03 à découvert (coins compris) et presque rien sous les meubles.
## Avec la lueur de la fenêtre : pénombre partout à découvert (0,03 à 0,09),
## noir total seulement sous les meubles.
@export var part_renvoi := 0.13
## Éclat de la vitre éclairée par la lune (émission, en part de la lune).
@export var eclat_vitre := 0.6
const COUCHE_FANTOMES := 4  # bit 3 de VisualInstance3D.layers
const FANTOMES := ["SET_Plafond", "SET_Mur_Avant_Fantome", "SET_Mur_Droit_Fantome"]

var _lune: DirectionalLight3D
var _lueur: SpotLight3D
var _renvoi: RenvoiPiece
var _vitre: StandardMaterial3D


## Lumières de la chambre (toutes ont une source visible dans la pièce) :
##   LUM_Lune          clair de lune par la fenêtre. Compte (brûle là où il tombe).
##   LUM_Lampe         lampe du bureau, 2700 K. Compte (brûle fort près d'elle).
##   LUM_Lueur_Fenetre la lune diffusée par la vitre : projecteur large et doux
##                     posé contre la vitre (qui luit), passant entre les
##                     rideaux ; même couleur, énergie = `part_lueur_fenetre`
##                     × lune. Compte : pénombre à découvert, plus claire près
##                     de la fenêtre ; noir total derrière les meubles vus
##                     depuis la fenêtre (c'est elle qui fait du dessous du
##                     bureau un abri).
##   LUM_Renvoi_Piece  la lumière que la pièce se renvoie (murs, sol éclairé
##                     par la lune), sans direction : à l'écran, la lumière
##                     ambiante assombrie sous les meubles (SSAO). Énergie =
##                     `part_renvoi` × lune. Compte selon l'ouverture vers le
##                     haut : pénombre dans les coins, noir total sous les
##                     meubles (voir renvoi_piece.gd).
##   LUM_Appoint, LUM_Contre, LUM_Contre_Bureau
##                     reflets de lune sur les meubles, pour la lisibilité.
##                     Ne comptent pas : ils n'éclairent pas le sol
##                     (light_cull_mask = 1, le sol est sur la couche 2).
##   LUM_Fente_Couloir lueur du couloir sous la porte : un objet lumineux, pas
##                     une lumière ; n'éclaire rien, c'est la sortie.
## Il n'y a pas de lumière directe venue du plafond : la chambre est fermée.
## Le plafond et les murs fantômes (qui n'existent que pour faire de l'ombre)
## sont ignorés par la lueur, à l'écran (couche de rendu à part, exclue de ses
## projeteurs d'ombre) comme pour le capteur (`capteur_ignore`), et ne
## couvrent rien pour le renvoi.
func _preparer_ambiance() -> void:
	_lune = _decor.find_child("LUM_Lune", true, false) as DirectionalLight3D
	_lueur = get_node_or_null("Appoints/LUM_Lueur_Fenetre") as SpotLight3D
	_renvoi = get_node_or_null("Appoints/LUM_Renvoi_Piece") as RenvoiPiece
	var vitre := _decor.find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	if vitre and vitre.get_active_material(0) is StandardMaterial3D:
		_vitre = vitre.get_active_material(0).duplicate() as StandardMaterial3D
		_vitre.emission_enabled = true
		vitre.material_override = _vitre
	var ignores: Array = []
	for nom in FANTOMES:
		var mur := _decor.find_child(nom, true, false) as VisualInstance3D
		if mur:
			mur.layers = COUCHE_FANTOMES
			ignores.append_array(mur.find_children("*", "CollisionObject3D", false, false))
	if _lueur:
		_lueur.shadow_caster_mask = 0xFFFFF & ~COUCHE_FANTOMES
		_lueur.set_meta(&"capteur_ignore", ignores)
		_lueur.add_to_group(LightSensor.LIGHT_GROUP)
	if _renvoi:
		_renvoi.set_meta(&"capteur_ignore", ignores)
		_renvoi.add_to_group(LightSensor.LIGHT_GROUP)
	_suivre_lune()
	# Le faisceau de la lampe dans le brouillard voilait le dessous du bureau :
	# on le garde visible mais léger.
	if _spot:
		_spot.light_volumetric_fog_energy = voile_lampe


## La lueur de la fenêtre, le renvoi de la pièce et l'éclat de la vitre
## suivent la lune : couleur, énergie, allumée ou non.
func _suivre_lune() -> void:
	if _lune == null:
		return
	var allumee := _lune.is_visible_in_tree()
	if _lueur:
		_lueur.light_color = _lune.light_color
		_lueur.light_energy = _lune.light_energy * part_lueur_fenetre
		_lueur.visible = allumee
	if _renvoi:
		_renvoi.light_color = _lune.light_color
		_renvoi.light_energy = _lune.light_energy * part_renvoi
		_renvoi.visible = allumee
	if _vitre:
		_vitre.emission = _lune.light_color
		_vitre.emission_energy_multiplier = _lune.light_energy * eclat_vitre if allumee else 0.0


func _process(_delta: float) -> void:
	_suivre_lune()


## La flaque se glisse sous le tapis ; le tissu se soulève au-dessus d'elle.
func _preparer_tapis() -> void:
	var mesh := _decor.find_child("SET_Tapis", true, false) as MeshInstance3D
	if mesh == null:
		return
	var tapis := TapisSouple.new()
	tapis.name = "TapisSouple"
	tapis.tapis = mesh
	tapis.ombre = _shadow
	add_child(tapis)


# --------------------------------------------------------------------------
# Pile de livres : un seul objet à renverser, puis 13 livres libres.

func _centre_pile() -> Vector3:
	var c := Vector3.ZERO
	var bas := INF
	for livre in _livres:
		c += livre.global_position
		bas = minf(bas, livre.global_position.y)
	c /= maxf(_livres.size(), 1)
	return Vector3(c.x, bas - 0.03, c.z)


## La pile est un Interactable (touche E, forme humaine) posé à sa base.
func _preparer_interaction_pile() -> void:
	if _livres.is_empty():
		return
	_interaction_pile = Interactable.new()
	_interaction_pile.name = "InteractionPile"
	_interaction_pile.action = Interactable.Action.ACTIVATE
	_interaction_pile.prompt = INVITE_PILE
	_interaction_pile.requires_human_form = true
	_interaction_pile.prompt_height = 0.3
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = portee_pile
	forme.shape = sphere
	forme.position.y = 0.05
	_interaction_pile.add_child(forme)
	add_child(_interaction_pile)
	_interaction_pile.global_position = _base_pile
	_interaction_pile.interacted.connect(_renverser_pile)


func _renverser_pile(_ombre_qui_pousse: ShadowController = null) -> void:
	if _pile_renversee:
		return
	_pile_renversee = true
	if _interaction_pile:
		# Désactivée plutôt que supprimée : le HUD la vise encore cette image-ci.
		_interaction_pile.set_deferred(&"monitorable", false)
	var dir := _pose_lampe.origin - _base_pile
	dir.y = 0.0
	dir = dir.normalized()
	var pivot := _base_pile + dir * 0.1
	var omega := Vector3.UP.cross(dir) * bascule_pile
	for livre in _livres:
		livre.collision_layer = PHYS_OCCULTEUR | PHYS_LIVRE_EN_CHUTE
		livre.collision_mask = PHYS_MONDE | PHYS_LAMPE | PHYS_LIVRE_EN_CHUTE
		livre.freeze = false
		livre.angular_velocity = omega
		livre.linear_velocity = omega.cross(livre.global_position - pivot)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(duree_chute_pile)
	t.tween_callback(_fin_chute_pile)


func _fin_chute_pile() -> void:
	for livre in _livres:
		livre.collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
		livre.collision_mask = PHYS_MONDE | PHYS_LAMPE


func _liberer_lampe(_percutee: bool) -> void:
	if _lampe_tombee:
		return
	_sur_chute_lampe()
	var depart := _pose_lampe
	# 1. bascule autour du bord gauche du socle
	var pivot := depart.origin + Vector3(-0.11, 0.0, 0.0)
	var bascule := Transform3D(Basis(Vector3.BACK, deg_to_rad(40.0)), Vector3.ZERO)
	var penche := Transform3D(Basis(), pivot) * bascule * Transform3D(Basis(), -pivot) * depart
	# 2. pose finale (au sol, contre le mur) et léger rebond
	var r := pose_finale_rotation_deg * (PI / 180.0)
	var fin := Transform3D(Basis.from_euler(r, EULER_ORDER_YXZ), pose_finale_position)
	var milieu := penche.interpolate_with(fin, 0.5)
	milieu.origin.y = maxf(milieu.origin.y, 0.55)
	var rebond := fin.translated(Vector3(0, 0.03, 0))
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(_poser_lampe.bind(depart, penche), 0.0, 1.0, duree_chute * 0.35) 		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(_poser_lampe.bind(penche, milieu), 0.0, 1.0, duree_chute * 0.3)
	t.tween_method(_poser_lampe.bind(milieu, fin), 0.0, 1.0, duree_chute * 0.2) 		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(_poser_lampe.bind(fin, rebond), 0.0, 1.0, 0.06).set_ease(Tween.EASE_OUT)
	t.tween_method(_poser_lampe.bind(rebond, fin), 0.0, 1.0, 0.08).set_ease(Tween.EASE_IN)
	t.tween_callback(_gresiller_lampe)


func _poser_lampe(x: float, a: Transform3D, b: Transform3D) -> void:
	_lampe.global_transform = a.interpolate_with(b, x)


## Détecteur de choc = les formes exactes de la lampe : elle ne bascule
## qu'au moment où un livre la touche vraiment.
func _preparer_detection_lampe() -> void:
	if not _lampe:
		return
	var zone := Area3D.new()
	zone.name = "DetectionChoc"
	zone.collision_layer = 0
	zone.collision_mask = PHYS_MONDE | PHYS_LIVRE_EN_CHUTE  # livres posés ou en pleine chute
	zone.monitorable = false
	for forme in _lampe.get_children():
		if forme is CollisionShape3D:
			zone.add_child((forme as CollisionShape3D).duplicate())
	_lampe.add_child(zone)
	zone.body_entered.connect(func(corps: Node3D):
		if corps is RigidBody3D and corps.is_in_group("pile") and not corps.freeze:
			_liberer_lampe(true))


## La lampe bascule : le câble s'arrache.
func _sur_chute_lampe() -> void:
	_lampe_tombee = true
	if _cable:
		_cable.visible = false


## Au sol, l'ampoule grésille puis se stabilise.
func _gresiller_lampe() -> void:
	var energie := _spot.light_energy
	var t := create_tween()
	for i in 4:
		t.tween_property(_spot, "light_energy", energie * 0.15, 0.04)
		t.tween_property(_spot, "light_energy", energie, 0.06)


func _sur_zone_entree(corps: Node3D, nom_zone: String) -> void:
	if corps != _shadow or _fini:
		return
	# ZONE_Transformation (export Blender) ne sert plus : la transformation
	# dépend de la lumière reçue, plus d'une zone.
	if nom_zone == "ZONE_Sortie":
		if _shadow.form == ShadowController.Form.HUMAN:
			_afficher(MESSAGE_TROP_GRANDE)
		else:
			_terminer()


func _terminer() -> void:
	_fini = true
	_shadow.set_physics_process(false)
	_afficher(MESSAGE_FIN, 6.0)
	var t := create_tween()
	t.tween_interval(1.0)
	t.tween_property(_fondu, "color:a", 1.0, 2.5)


func _afficher(texte: String, duree := 3.0) -> void:
	_message.text = texte
	if _tween_message:
		_tween_message.kill()
	_tween_message = create_tween()
	_tween_message.tween_property(_message, "modulate:a", 1.0, 0.4)
	_tween_message.tween_interval(duree)
	_tween_message.tween_property(_message, "modulate:a", 0.0, 0.8)
