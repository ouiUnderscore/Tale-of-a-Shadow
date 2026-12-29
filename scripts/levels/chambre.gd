extends "res://scripts/levels/test_level.gd"
## Niveau « La chambre » : l'ombre de Kévin (ShadowController) à l'échelle de la
## pièce (tache de ~20 cm), les zones, la pile de livres et la chute de la lampe.
## Mort, R, F1, H, pause et touches de pièce (1-6) : voir test_level.gd.
## Sortie sous la porte : vers le palier du hall (Entree_Chambre ; monde
## continu, voir Monde ; le couloir est supprimé).
##
## Solution : sauter d'îlot d'ombre en îlot d'ombre jusqu'au bureau,
## prendre forme humaine dessous (noir total : même la lumière renvoyée par
## la pièce n'y passe pas, voir `_preparer_ambiance`), grimper par les
## tiroirs, renverser la pile de livres sur la lampe. Lampe tombée face au
## mur, le chemin vers la porte est dans l'ombre.
## Zéro texte (docs/maison_tutoriel.md) : à la porte, la forme humaine
## trop grande se lit au son du refus ; la flaque passe dessous, et l'écran ne
## s'éteint qu'une fois qu'elle a disparu, comme aux autres portes.

## Pièce suivante du voyage, et nœud où l'ombre y apparaît.
const SUITE := "res://scenes/prototypes/salon_refonte.tscn"
const ENTREE_SUITE := &"Entree_Chambre"   # à l'étage du hall

## Chute de la lampe : le déclenchement est physique (un livre la percute),
## la trajectoire est jouée (comme dans le blockout Blender) pour que la lampe
## finisse toujours au pied du mur, faisceau contre le mur. Les livres, eux,
## restent entièrement physiques. Pose finale = celle du .blend, convertie :
## Blender (3.245, 3.88, 0.085) rot (90°, 0, 50°) -> Godot ci-dessous.
@export var pose_finale_position := Vector3(3.245, 0.085, -3.88)
@export var pose_finale_rotation_deg := Vector3(90.0, 50.0, 0.0)  ## X puis Y (ordre YXZ)
@export var duree_chute := 0.75

@export_group("Lampe et porte")
## Tant que la lampe est debout, on brûle avant d'atteindre la porte : c'est ce qui rend
## les livres utiles. Elle est tournée vers la porte (degrés, autour de son pied). Calculé
## sur toute la carte de lumière par `tools/tests/gruge_chambre.gd` (29/12) : il faudrait 1,6
## fois l'encre qu'on a. Elle éclaire presque autant la porte que ses pieds : plus forte de
## près, elle rendait mortel le passage de la poubelle au bureau.
@export var lampe_tour := -30.0
@export var lampe_energie := 5.0
@export var lampe_ouverture := 58.0
@export var lampe_decroissance := 0.2
## Le cube et la poubelle, rapprochés du bureau (m) : les trous de lumière entre leurs
## ombres sont plus courts. D'objet en objet, on perd le quart de son encre, et la moitié
## en visant à 4 cm près (avant : la moitié, et les trois quarts).
@export var cube_decale := Vector3(0.18, 0.0, 0.0)
@export var corbeille_decale := Vector3(0.07, 0.0, 0.0)
## Le coffre à jouets, et l'ours assis contre lui, avancés vers la caméra (m) : son
## couvercle cachait la marche du bas des tiroirs.
@export var coffre_decale := Vector3(0.0, 0.0, 0.25)
## Les rideaux s'arrêtent là (m). Plus bas, ils font de l'ombre au pied du mur, et l'on va
## d'abri en abri jusqu'à la porte (à 0,4 m, on passait encore, avec 7 % d'encre).
@export var bas_rideaux := 0.6
## À partir de quelle clarté une surface rayonne sur ses voisines. Plus bas, le parquet
## sous la lampe bavait sur l'ombre : elle y devenait brun clair au lieu de rester noire.
@export var seuil_eclat := 6.0

## À l'essai : si l'on veut se redresser là où il ne fait pas assez noir, elle essaie,
## retombe, et regarde vers le noir le plus proche (ChercheLeNoir).
@export var elle_cherche_le_noir := true

## Le dessin des livres : combien de secondes après celui de la porte. On laisse trouver
## seul, par le chemin d'ombres, les tiroirs en escalier et la pile qui vacille.
@export var attente_idee := 180.0

@export_group("Pile de livres")
## Rayon de la zone d'interaction de la pile (Interactable, touche E).
@export var portee_pile := 0.08
## Vitesse de bascule de la colonne (rad/s) ; ensuite chaque livre est libre.
@export var bascule_pile := 2.6
## Durée pendant laquelle les livres qui tombent ignorent l'ombre : sa position
## ne doit pas dévier la chute, pour qu'elle soit identique à chaque partie.
@export var duree_chute_pile := 2.5
const INVITE_PILE := "Renverser la pile"
## Elle n'est pas stable : elle penche vers la lampe et revient, de temps en temps. On voit
## qu'elle peut tomber, et de quel côté. Secondes entre deux fois ; degrés, en haut.
@export var vacille_toutes := Vector2(6.0, 10.0)
@export var vacille_angle := 8.0
const VACILLE := 3.4
## Instant où les mains de l'esprit touchent la pile, dans l'animation de
## poussée (la pile bascule à ce moment-là).
@export var contact_poussee := 0.42
## Mise en scène de la poussée (plans rapprochés, ralenti, retour au jeu).
@export var cinematique_poussee := true
## Distance entre le centre de l'esprit et le flanc de la pile quand il pousse.
@export var recul_poussee := 0.1
## Commandes bloquées pendant la mise en scène, en secondes de jeu.
@export var duree_cinematique := 7.8

@export_group("Intro")
## Vol de caméra d'ouverture (IntroCamera). Coupé par les tests.
@export var intro_active := true
## Ouverture complète (PrologueEclair) : la tempête, l'enfant qui dort, son
## ombre arrachée, puis la présentation de la pièce sur le même trajet que le
## vol. Sinon, le vol seul (IntroCamera).
@export var prologue_actif := true
@export var intro_duree := 16.0
## Trajet de la caméra (repères : fenêtre et lune, mobile, lit, lampe, porte,
## puis plongée sur l'ombre) ; le dernier point est la caméra de jeu.
@export var intro_points := PackedVector3Array([
	Vector3(1.55, 1.45, -3.15), Vector3(1.5, 1.85, -2.2), Vector3(1.35, 1.2, -1.7),
	Vector3(2.9, 1.35, -2.4), Vector3(2.4, 0.75, -2.3), Vector3(1.5, 0.26, -2.0),
])
## Points regardés, un par point du trajet ; le dernier est remplacé par l'ombre.
@export var intro_cibles := PackedVector3Array([
	Vector3(1.55, 1.6, -4.05), Vector3(0.55, 1.72, -2.25), Vector3(0.35, 0.75, -2.85),
	Vector3(4.1, 0.95, -3.68), Vector3(2.55, 0.08, -4.07), Vector3.ZERO,
])

@export_group("Son")
## Fichiers dans assets/audio/ (voir scripts/audio/son.gd).
@export var volume_ambiance := -4.0
@export var volume_musique := -2.0
## Vitesse d'impact (m/s) en dessous de laquelle un livre ne fait pas de bruit.
@export var choc_livre_min := 0.35

const PHYS_MONDE := 1
const PHYS_OCCULTEUR := 2
const PHYS_LAMPE := 16
const PHYS_LIVRE_EN_CHUTE := 32

@onready var _decor: Node3D = $Decor
@onready var _fondu: ColorRect = $Recit/Fondu

var _lampe: RigidBody3D
var _spot: SpotLight3D
var _fil: FilLampe
## Elle se cache les yeux, écarte une main, puis saute deux fois (spirit_animator.gd).
const SE_CACHE := {
	"duree": 2.95,
	"cles": [
		{"t": 0.0, "lean": 0.1, "bas": -0.06, "Ear_1_": Vector3(1.0, 0, -0.75), "tremble": 0.5, "ferme": 1.0, "Spine": Vector3(-0.12, 0, 0), "Head": Vector3(-0.22, 0, 0),
			"UpperArm_": Vector3(1.05, 0, 0.08), "Forearm_": Vector3(1.6, 0, -0.8), "Hand_": Vector3(0.15, 0, 0),
			"Thigh_": Vector3(0.45, 0, -0.06), "Shin_": Vector3(-0.8, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
		{"t": 1, "lean": 0.1, "bas": -0.06, "Ear_1_": Vector3(1.0, 0, -0.75), "tremble": 0.4, "ferme": 1.0, "Spine": Vector3(-0.12, 0, 0), "Head": Vector3(-0.22, 0, 0),
			"UpperArm_": Vector3(1.05, 0, 0.08), "Forearm_": Vector3(1.6, 0, -0.8), "Hand_": Vector3(0.15, 0, 0),
			"Thigh_": Vector3(0.45, 0, -0.06), "Shin_": Vector3(-0.8, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
		# Un œil, entre les doigts.
		{"t": 1.2, "lean": 0.02, "bas": -0.05, "ferme_L": 1.0, "Spine": Vector3(-0.05, 0, 0), "Head": Vector3(-0.05, 0.1, 0.24),
			"UpperArm_L": Vector3(1.1, 0, -0.08), "Forearm_L": Vector3(1.6, 0, 0.8), "UpperArm_R": Vector3(0.75, 0, 0.12), "Forearm_R": Vector3(1.5, 0, -0.5),
			"Thigh_": Vector3(0.4, 0, -0.06), "Shin_": Vector3(-0.7, 0, 0), "Foot_": Vector3(0.25, 0, 0)},
		{"t": 1.65, "lean": -0.04, "bas": -0.05, "Spine": Vector3(-0.02, 0, 0), "Head": Vector3(0.0, 0.1, 0.24),
			"UpperArm_L": Vector3(0.7, 0, -0.1), "Forearm_L": Vector3(1.5, 0, 0.45), "UpperArm_R": Vector3(0.65, 0, 0.12), "Forearm_R": Vector3(1.45, 0, -0.4),
			"Thigh_": Vector3(0.4, 0, -0.06), "Shin_": Vector3(-0.7, 0, 0), "Foot_": Vector3(0.25, 0, 0)},
		# Elle se ramasse, saute, retombe, saute encore.
		{"t": 1.85, "lean": -0.12, "bas": -0.11, "Spine": Vector3(0.1, 0, 0), "UpperArm_": Vector3(-0.5, 0, 0.3), "Forearm_": Vector3(0.6, 0, 0),
			"Thigh_": Vector3(0.75, 0, 0), "Shin_": Vector3(-1.4, 0, 0), "Foot_": Vector3(0.5, 0, 0)},
		{"t": 2.03, "lean": 0.08, "bas": 0.3, "Head": Vector3(0.2, 0, 0.1), "UpperArm_": Vector3(2.8, 0, 0.5), "Forearm_": Vector3(0.2, 0, 0),
			"Thigh_L": Vector3(0.9, 0, 0), "Shin_L": Vector3(-1.4, 0, 0), "Thigh_R": Vector3(-0.2, 0, 0), "Shin_R": Vector3(-0.5, 0, 0)},
		{"t": 2.27, "lean": -0.06, "bas": -0.09, "UpperArm_": Vector3(1.6, 0, 0.7), "Forearm_": Vector3(0.7, 0, 0),
			"Thigh_": Vector3(0.65, 0, 0), "Shin_": Vector3(-1.2, 0, 0), "Foot_": Vector3(0.4, 0, 0)},
		{"t": 2.45, "lean": 0.08, "bas": 0.24, "Head": Vector3(0.2, 0, -0.1), "UpperArm_": Vector3(2.8, 0, 0.5), "Forearm_": Vector3(0.2, 0, 0),
			"Thigh_R": Vector3(0.9, 0, 0), "Shin_R": Vector3(-1.4, 0, 0), "Thigh_L": Vector3(-0.2, 0, 0), "Shin_L": Vector3(-0.5, 0, 0)},
		{"t": 2.69, "lean": -0.04, "bas": -0.06, "UpperArm_": Vector3(1.9, 0, 0.6), "Forearm_": Vector3(0.6, 0, 0),
			"Thigh_": Vector3(0.45, 0, 0), "Shin_": Vector3(-0.85, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
		{"t": 2.95, "lean": 0.06, "UpperArm_": Vector3(2.6, 0, 0.55), "Forearm_": Vector3(0.35, 0, 0)},
	],
}

var _pose_lampe: Transform3D
var _lampe_tombee := false
var _fini := false
## La porte, en boîte : la flaque glisse dessous (voir `_guetter_la_porte`).
var _porte := AABB()
var _livres: Array[RigidBody3D] = []
var _base_pile: Vector3          ## centre de la base de la pile
var _pile_renversee := false
var _interaction_pile: Interactable
## Ce qui vacille : [image du livre, sa place au repos, sa hauteur dans la pile (0 à 1)].
var _images_pile: Array[Array] = []
var _vacille := -4.0          # négatif : elle attend
## Elle a brûlé devant la porte : elle dessine ce qui la bloque, puis, plus tard, l'idée.
var _pensee_porte: PenseeAVenir
var _debut_chute_ms := 0
var _dernier_choc_ms := 0


func _init() -> void:
	monde_continu = true


func _ready() -> void:
	super()
	# Seuls les occulteurs (couche 2) cachent la lumière : vitres, abat-jour et
	# ampoule ne sont pas des obstacles.
	(_shadow.get_node("LightSensor") as LightSensor).occluder_mask = PHYS_OCCULTEUR
	# Le visuel de l'ombre exporté du blockout ne sert que de repère.
	var repere := _decor.find_child("OBJ_Ombre", true, false) as Node3D
	if repere:
		repere.visible = false
	# Le lit est vide : la tempête a emporté l'enfant (le prologue le montre
	# encore, puis le dissout ; la couverture garde sa forme de base, plate).
	var enfant := _decor.find_child("SET_Lit_Enfant", true, false) as Node3D
	if enfant:
		enfant.visible = false

	_lampe = _decor.find_child("OBJ_Lampe", true, false) as RigidBody3D
	_spot = _decor.find_child("LUM_Lampe", true, false) as SpotLight3D
	_pose_lampe = _lampe.global_transform
	_raccourcir_rideaux()
	_placer_les_meubles()
	_ouvrir_les_tiroirs()
	_poser_le_fil()
	# À elle seule : l'intro garde le sien, même si on recommence.
	_env = _env.duplicate()
	($WorldEnvironment as WorldEnvironment).environment = _env

	for livre in get_tree().get_nodes_in_group("pile"):
		_livres.append(livre as RigidBody3D)
	_base_pile = _centre_pile()
	_preparer_interaction_pile()
	_preparer_vacillement()
	_preparer_detection_lampe()
	_preparer_tapis()
	_preparer_ambiance()
	_eclairer_les_tiroirs()
	_pensee_porte = PenseeAVenir.creer(_shadow, &"porte_lampe", &"livres", func(): return not _pile_renversee)
	_pensee_porte.delai = attente_idee
	add_child(_pensee_porte)
	if elle_cherche_le_noir:
		add_child(ChercheLeNoir.creer(_shadow))

	for zone in get_tree().get_nodes_in_group("zones"):
		var a := zone as Area3D
		a.body_entered.connect(_sur_zone_entree.bind(String(a.name)))

	# Derrière l'écran de chargement, l'encre s'ouvre déjà sur elle : pas de fondu en plus.
	_fondu.color.a = 0.0 if EcranPassage.en_cours(get_tree()) else 1.0
	create_tween().tween_property(_fondu, "color:a", 0.0, 1.2)
	Son.ambiance(&"chambre_nuit", volume_ambiance)
	Son.musique(&"chambre", volume_musique)       # rien tant qu'il n'y a pas de fichier
	if intro_active:
		if prologue_actif:
			_lancer_prologue()
		else:
			_lancer_intro()
	if get_node_or_null(^"Prologue") == null:
		_regler_lampe()


## La lampe, telle qu'elle est pendant le jeu. L'histoire du début garde son ancien
## éclairage : elle ne la règle que lorsque le courant revient (`PrologueEclair`).
func _regler_lampe() -> void:
	_env.glow_hdr_threshold = seuil_eclat
	if _lampe == null or _spot == null or _lampe_tombee:
		return
	_lampe.rotate_y(deg_to_rad(lampe_tour))
	_pose_lampe = _lampe.global_transform
	_spot.light_energy = lampe_energie
	_spot.spot_angle = lampe_ouverture
	_spot.spot_attenuation = lampe_decroissance


## Ils pendent à la même tringle, un peu moins longs, sans traîne au sol.
func _raccourcir_rideaux() -> void:
	for cote: String in ["G", "D"]:
		var traine := _decor.find_child("SET_Rideau_%s_Traine" % cote, true, false)
		if traine:
			traine.free()
		var r := _decor.find_child("SET_Rideau_" + cote, true, false) as MeshInstance3D
		if r == null:
			continue
		var b: AABB = r.global_transform * r.get_aabb()
		var k := (b.end.y - bas_rideaux) / b.size.y
		r.global_transform = Transform3D(Basis.from_scale(Vector3(1.0, k, 1.0)), Vector3.UP * b.end.y * (1.0 - k)) * r.global_transform


func _placer_les_meubles() -> void:
	for meuble: Array in [["SET_Ilot_CubeGeant", cube_decale], ["SET_Ilot_Corbeille", corbeille_decale],
			["SET_Coffre", coffre_decale], ["SET_Jouet_Ours", coffre_decale]]:
		var objet := _decor.find_child(meuble[0], true, false) as Node3D
		if objet:
			objet.global_position += meuble[1]


## L'escalier vers le bureau : les trois tiroirs, de bas en haut, ouverts de tant (m). Dans
## le modèle, 17, 10 et 4 cm : de la caméra, ils passaient pour fermés (l'agent joueur,
## 29/12). Du linge clair dedans, pour que le dessus de chacun se voie comme une marche.
## Pas plus : à gauche, l'ombre du bureau s'arrête 41 cm devant le caisson, et il faut
## garder de quoi passer debout devant celui du bas.
const TIROIRS_OUVERTS: Array[float] = [0.26, 0.17, 0.08]
const FOND_TIROIRS := -3.4
const LINGE := preload("res://assets/levels/chambre/linge_tiroirs.glb")


func _ouvrir_les_tiroirs() -> void:
	for i in 3:
		var nom := "SET_Bureau_Tiroir_%d_" % (i + 1)
		var facade := _decor.find_child(nom + "Facade", true, false) as MeshInstance3D
		if facade == null:
			return
		var ouvert := (facade.global_transform * facade.get_aabb()).end.z - FOND_TIROIRS
		var k := TIROIRS_OUVERTS[i] / ouvert
		for bout: String in ["CoteG", "CoteD", "Fond"]:
			var o := _decor.find_child(nom + bout, true, false) as Node3D
			o.global_transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, k)), Vector3.BACK * FOND_TIROIRS * (1.0 - k)) * o.global_transform
		facade.global_position.z += TIROIRS_OUVERTS[i] - ouvert
		var bouton := _decor.find_child("SET_Bureau_Bouton_Tiroir_%d" % (i + 1), true, false) as Node3D
		if bouton and not facade.is_ancestor_of(bouton):
			bouton.global_position.z += TIROIRS_OUVERTS[i] - ouvert
		# Le bloc plein où elle se pose (chambre_post_import.gd).
		var marche := _decor.find_child(nom + "Marche", true, false) as Node3D
		var forme := marche.get_child(0) as CollisionShape3D
		var boite := (forme.shape as BoxShape3D).duplicate() as BoxShape3D
		boite.size.z = TIROIRS_OUVERTS[i]
		forme.shape = boite
		marche.global_position.z = FOND_TIROIRS + TIROIRS_OUVERTS[i] * 0.5
	_decor.add_child(LINGE.instantiate())


## Le fil et la prise du modèle, sous le bureau, donnaient envie de la débrancher.
func _poser_le_fil() -> void:
	var ancien := _decor.find_child("OBJ_Cable", true, false) as MeshInstance3D
	var prise := _decor.find_child("OBJ_Prise", true, false)
	if _lampe == null or ancien == null:
		return
	_fil = FilLampe.creer(_lampe, ancien.get_active_material(0))
	add_child(_fil)
	ancien.free()
	if prise:
		prise.free()


func _lancer_prologue() -> void:
	var cam := _decor.find_child("CAM_Chambre", true, false) as Camera3D
	if cam == null:
		_lancer_intro()
		return
	var prologue := PrologueEclair.new()
	prologue.name = "Prologue"
	prologue.camera_jeu = cam
	prologue.ombre = _shadow
	prologue.lune = _decor.find_child("LUM_Lune", true, false) as DirectionalLight3D
	prologue.points = intro_points.duplicate()
	prologue.cibles = intro_cibles.duplicate()
	prologue.volume_ambiance = volume_ambiance
	prologue.volume_musique = volume_musique
	prologue.regler_lampe = _regler_lampe
	if MenuTitre.a_montrer():
		# Le menu du début : le prologue est prêt, il attend « Jouer ».
		prologue.attend = true
		add_child(prologue)
		var menu := MenuTitre.new()
		menu.fuite = prologue.fenetre_a_l_ecran
		menu.jouer_demande.connect(prologue.demarrer)
		add_child(menu)
	else:
		add_child(prologue)


func _lancer_intro() -> void:
	var cam := _decor.find_child("CAM_Chambre", true, false) as Camera3D
	if cam == null:
		return
	var intro := IntroCamera.new()
	intro.name = "Intro"
	intro.camera_jeu = cam
	intro.ombre = _shadow
	intro.duree = intro_duree
	intro.points = intro_points.duplicate()
	var cibles := intro_cibles.duplicate()
	cibles[cibles.size() - 1] = _shadow.global_position + Vector3(0, 0.02, 0)
	intro.cibles = cibles
	add_child(intro)


## Densité du faisceau de la lampe dans le brouillard (6 au post-import).
@export var voile_lampe := 1.0
## Lumière que la pièce se renvoie, en part de la lune directe. Comptée à
## 100 % par le capteur : à 0,3, le sol à découvert est de la pénombre
## (≈ 0,07), sous le seuil de brûlure (0,1) ; noir total sous les meubles.
@export var part_renvoi := 0.3
## La nuit à la fenêtre, une fois la tempête retombée : la même que derrière le menu.
@export var pluie_vitre := 0.7
const NUIT := preload("res://shaders/tempete_vitre.gdshader")
const COUCHE_FANTOMES := 4  # bit 3 de VisualInstance3D.layers
const FANTOMES := ["SET_Plafond", "SET_Mur_Avant_Fantome"]

var _lune: DirectionalLight3D
var _renvoi: DirectionalLight3D


## Lumières de la chambre (toutes expliquées) :
##   LUM_Lune          clair de lune par la fenêtre (on y voit la lune). Compte
##                     (brûle là où il tombe).
##   LUM_Lampe         lampe du bureau, 2700 K. Compte (brûle fort près d'elle).
##   LUM_Renvoi_Piece  la lumière que la pièce se renvoie : la tache de lune et
##                     la lampe éclairent le sol et les murs, qui renvoient vers
##                     le plafond, qui renvoie vers le bas. Elle arrive donc
##                     d'en haut, douce, sans source nette ; même couleur que
##                     la lune, énergie = `part_renvoi` × lune. Compte :
##                     pénombre à découvert, noir total sous les meubles
##                     (c'est elle qui fait du dessous du bureau un abri).
##   LUM_Appoint, LUM_Contre, LUM_Contre_Bureau
##                     reflets de lune sur les meubles, pour la lisibilité.
##                     Ne comptent pas : ils n'éclairent pas le sol
##                     (light_cull_mask = 1, le sol est sur la couche 2).
##   LUM_Fente_Couloir lueur du couloir sous la porte : un objet lumineux, pas
##                     une lumière ; n'éclaire rien, c'est la sortie.
## Le plafond et les murs fantômes (qui n'existent que pour faire de l'ombre)
## ne font pas d'ombre au renvoi, ni à l'écran (couche de rendu à part,
## exclue de ses projeteurs d'ombre) ni pour le capteur (`capteur_ignore`).
func _preparer_ambiance() -> void:
	_lune = _decor.find_child("LUM_Lune", true, false) as DirectionalLight3D
	_renvoi = get_node_or_null("Appoints/LUM_Renvoi_Piece") as DirectionalLight3D
	var vitre := _decor.find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	if vitre:
		var nuit := ShaderMaterial.new()
		nuit.shader = NUIT
		nuit.set_shader_parameter(&"calme", 1.0)
		nuit.set_shader_parameter(&"intensite", 0.4)
		nuit.set_shader_parameter(&"pluie", pluie_vitre)
		vitre.material_override = nuit
	var ignores: Array = []
	for nom in FANTOMES:
		var mur := _decor.find_child(nom, true, false) as VisualInstance3D
		if mur:
			mur.layers = COUCHE_FANTOMES
			ignores.append_array(mur.find_children("*", "CollisionObject3D", false, false))
	if _renvoi:
		_renvoi.shadow_caster_mask = 0xFFFFF & ~COUCHE_FANTOMES
		_renvoi.set_meta(&"capteur_ignore", ignores)
		_renvoi.add_to_group(LightSensor.LIGHT_GROUP)
	_suivre_lune()
	# Le faisceau de la lampe dans le brouillard voilait le dessous du bureau :
	# on le garde visible mais léger.
	if _spot:
		_spot.light_volumetric_fog_energy = voile_lampe


## Le renvoi de la pièce suit la lune : couleur, énergie, allumée ou non.
func _suivre_lune() -> void:
	if _lune == null:
		return
	var allumee := _lune.is_visible_in_tree()
	if _renvoi:
		_renvoi.light_color = _lune.light_color
		_renvoi.light_energy = _lune.light_energy * part_renvoi
		_renvoi.visible = allumee


func _process(_delta: float) -> void:
	_suivre_lune()


## Un reflet de lune sur les tiroirs ouverts, qui montent au bureau comme un escalier.
## Pour l'œil seulement, comme les autres reflets : il ne touche pas le sol (couche 2).
func _eclairer_les_tiroirs() -> void:
	var l := SpotLight3D.new()
	l.name = "LUM_Contre_Tiroirs"
	l.light_color = Color(0.6, 0.7, 1.0)
	l.light_energy = 5.0
	l.light_volumetric_fog_energy = 0.0
	l.light_specular = 0.2
	l.light_cull_mask = 1
	l.spot_range = 3.0
	l.spot_angle = 14.0
	l.spot_angle_attenuation = 1.5
	get_node(^"Appoints").add_child(l)
	l.look_at_from_position(Vector3(4.35, 2.1, -1.95), Vector3(4.7, 0.36, -3.3))


## La flaque se glisse sous le tapis ; le tissu se soulève au-dessus d'elle.
func _preparer_tapis() -> void:
	var mesh := _decor.find_child("SET_Tapis", true, false) as MeshInstance3D
	if mesh == null:
		return
	# Posé à plat, il n'ombre rien ; mais il a 45 000 triangles (il est souple).
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


func _preparer_vacillement() -> void:
	var haut := 0.01
	for livre in _livres:
		haut = maxf(haut, livre.global_position.y - _base_pile.y)
	for livre in _livres:
		for image: MeshInstance3D in livre.find_children("*", "MeshInstance3D", true, false):
			if not image.get_parent() is MeshInstance3D:
				_images_pile.append([image, image.global_transform, clampf((livre.global_position.y - _base_pile.y) / haut, 0.0, 1.0)])


## Seules les images bougent : les livres, eux, tombent toujours du même endroit.
func _faire_vaciller(delta: float) -> void:
	if _pile_renversee or _images_pile.is_empty() or get_node_or_null(^"Prologue") or get_node_or_null(^"Intro"):
		return
	var avant := _vacille
	_vacille += delta
	if _vacille < 0.0:
		return
	if avant < 0.0:
		Son.jouer(&"livres_glissent", _base_pile + Vector3.UP * 0.4, -16.0, 0.05)
	if _vacille >= VACILLE:
		_vacille = -randf_range(vacille_toutes.x, vacille_toutes.y)
		_pencher_la_pile(0.0)
		return
	var a := sin(_vacille * 4.2) * exp(-_vacille * 0.9) * (1.0 - smoothstep(VACILLE - 0.6, VACILLE, _vacille))
	_pencher_la_pile(deg_to_rad(vacille_angle) * (a if a > 0.0 else a * 0.35))


## Penchée vers la lampe de `angle` au sommet, et de moins en moins vers le bas.
func _pencher_la_pile(angle: float) -> void:
	var dir := _direction_chute()
	var pied := _base_pile + dir * 0.08
	for q in _images_pile:
		var tourne := Transform3D(Basis(Vector3.UP.cross(dir), angle * (0.25 + 0.75 * q[2])), Vector3.ZERO)
		(q[0] as Node3D).global_transform = Transform3D(Basis(), pied) * tourne * Transform3D(Basis(), -pied) * (q[1] as Transform3D)


func _renverser_pile(ombre_qui_pousse: ShadowController = null) -> void:
	if _pile_renversee:
		return
	_pile_renversee = true
	_pencher_la_pile(0.0)
	if _interaction_pile:
		# Désactivée plutôt que supprimée : le HUD la vise encore cette image-ci.
		_interaction_pile.set_deferred(&"monitorable", false)
	# L'esprit prend son élan et pousse : la pile part quand ses mains la touchent.
	var cin: Cinematique = null
	if ombre_qui_pousse:
		# Sous le plan coupé de la mise en scène, l'esprit est replacé pile
		# derrière les livres, face à la lampe, à bonne distance pour la poussée.
		var mise_en_scene := cinematique_poussee and ombre_qui_pousse.form == ShadowController.Form.HUMAN
		if mise_en_scene:
			ombre_qui_pousse.placer(_place_poussee(ombre_qui_pousse), _base_pile + _direction_chute())
		if ombre_qui_pousse.play_action(&"pousser", _base_pile + _direction_chute()) > 0.0:
			Son.jouer(&"elan", ombre_qui_pousse.global_position, -6.0)
			if mise_en_scene:
				cin = _ouvrir_cinematique_poussee(ombre_qui_pousse)
		await get_tree().create_timer(contact_poussee, true, true).timeout
	if cin:
		# Le coup part au contact, avant le ralenti (qui le rendrait plus grave).
		Son.jouer(&"action_cle", null, -3.0, 0.0)
		cin.impact(0.08, 0.3, 0.5)
	Son.jouer(&"livres_glissent", _base_pile + Vector3.UP * 0.1)
	_faire_basculer_pile()
	if cin:
		_suite_cinematique_poussee(cin)


## Sens de la chute de la pile (horizontal) : vers la lampe.
func _direction_chute() -> Vector3:
	var dir := _pose_lampe.origin - _base_pile
	dir.y = 0.0
	return dir.normalized()


## Où se tenir pour pousser : dans l'axe de la chute, côté opposé à la lampe,
## à `recul_poussee` du flanc de la pile (mesuré sur les boîtes des livres).
func _place_poussee(ombre: ShadowController) -> Vector3:
	var dir := _direction_chute()
	var flanc := 0.0
	for livre in _livres:
		for forme in livre.get_children():
			if forme is CollisionShape3D and (forme as CollisionShape3D).shape is BoxShape3D:
				var cs := forme as CollisionShape3D
				var demi := (cs.shape as BoxShape3D).size * 0.5
				for i in 8:
					var coin := Vector3(demi.x * (1 if i & 1 else -1), demi.y * (1 if i & 2 else -1),
							demi.z * (1 if i & 4 else -1))
					flanc = maxf(flanc, (cs.global_transform * coin - _base_pile).dot(-dir))
	# Il faut du plateau sous ses pieds, marge comprise : sinon il se rapproche.
	var marge := ShadowController.HUMAN_RADIUS * ombre.echelle * 1.2
	var espace := ombre.get_world_3d().direct_space_state
	var y := ombre.global_position.y
	var recul := recul_poussee
	var p := _base_pile - dir * (flanc + recul)
	for essai in 8:
		p = _base_pile - dir * (flanc + recul)
		var bord := Vector3(p.x, y, p.z) - dir * marge
		var q := PhysicsRayQueryParameters3D.create(bord + Vector3.UP * 0.05, bord + Vector3.DOWN * 0.05,
				PHYS_MONDE, [ombre.get_rid()])
		if not espace.intersect_ray(q).is_empty():
			break
		recul -= 0.015
	return Vector3(p.x, y, p.z)


## Action clé : plan rapproché de l'esprit qui pousse la pile, vu de côté et
## un peu en contre-plongée (côté pièce), qui avance lentement.
func _ouvrir_cinematique_poussee(ombre: ShadowController) -> Cinematique:
	var cam := _decor.find_child("CAM_Chambre", true, false) as Camera3D
	if cam == null:
		return null
	ombre.bloquer_commandes(duree_cinematique)
	var cin := Cinematique.new()
	cin.name = "CinematiquePoussee"
	add_child(cin)
	cin.demarrer(cam)
	var dir := _direction_chute()
	var cote := dir.cross(Vector3.UP)
	if cote.z < 0.0:
		cote = -cote                         # côté pièce (le bureau est contre le mur)
	var milieu := (ombre.global_position + _base_pile) * 0.5 + Vector3.UP * 0.15
	cin.couper(milieu + cote * 0.75 - dir * 0.15 + Vector3.UP * 0.02, milieu)
	cin.plan(milieu + cote * 0.58 - dir * 0.06 + Vector3.UP * 0.06, milieu + dir * 0.03, 1.2)
	return cin


## La caméra suit la conséquence : les livres sur la lampe, la lampe au sol,
## puis retour au plan de jeu.
func _suite_cinematique_poussee(cin: Cinematique) -> void:
	var minuterie := func(d: float): return get_tree().create_timer(d, true, false, true).timeout
	await minuterie.call(0.55)
	var lampe := func() -> Vector3: return _lampe.global_position + Vector3.UP * 0.12
	cin.plan(_pose_lampe.origin + Vector3(0.45, 0.45, 1.15), lampe, 0.9)
	var attente := 0.0
	while not _lampe_tombee and attente < 2.0:
		await get_tree().process_frame
		attente += get_process_delta_time() / maxf(Engine.time_scale, 0.001)
	await minuterie.call(0.25)
	cin.plan(pose_finale_position + Vector3(-0.25, 0.62, 1.15), func() -> Vector3:
		return _lampe.global_position + Vector3.UP * 0.05, 1.1, 46.0)
	await minuterie.call(1.6)
	await _se_rassurer(cin)
	await cin.terminer(1.0)


## Et elle, sur le bureau : elle s'était caché les yeux. Un œil entre les doigts, plus
## de lumière… elle saute de joie.
func _se_rassurer(cin: Cinematique) -> void:
	var ombre := get_tree().get_first_node_in_group(&"shadow_player") as ShadowController
	if ombre == null or ombre.form != ShadowController.Form.HUMAN or ombre.is_dead:
		return
	var dir := _direction_chute()
	var cote := dir.cross(Vector3.UP)
	if cote.z < 0.0:
		cote = -cote
	var ici := ombre.global_position
	ombre.placer(ici, ici + cote + dir * 0.35)
	ombre.get_node(^"Spirit").jouer_poses(SE_CACHE)
	ombre.ressentir(&"peur", 1.8)
	await get_tree().create_timer(0.35).timeout
	cin.sur_elle(ombre, 0.72, 0.08, 0.25, 38.0)
	await get_tree().create_timer(1.45).timeout
	ombre.ressentir(&"contente", 4.0)
	await get_tree().create_timer(1.15).timeout


func _faire_basculer_pile() -> void:
	var dir := _pose_lampe.origin - _base_pile
	dir.y = 0.0
	dir = dir.normalized()
	var pivot := _base_pile + dir * 0.1
	var omega := Vector3.UP.cross(dir) * bascule_pile
	_debut_chute_ms = Time.get_ticks_msec()
	for livre in _livres:
		livre.collision_layer = PHYS_OCCULTEUR | PHYS_LIVRE_EN_CHUTE
		livre.collision_mask = PHYS_MONDE | PHYS_LAMPE | PHYS_LIVRE_EN_CHUTE
		livre.freeze = false
		livre.angular_velocity = omega
		livre.linear_velocity = omega.cross(livre.global_position - pivot)
		livre.contact_monitor = true
		livre.max_contacts_reported = 4
		if not livre.body_entered.is_connected(_sur_choc_livre):
			livre.body_entered.connect(_sur_choc_livre.bind(livre))
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(duree_chute_pile)
	t.tween_callback(_fin_chute_pile)


## Un livre tape le bureau, le sol, un autre livre ou la lampe : bruit sourd,
## plus fort s'il arrive vite. Un même livre ne claque pas deux fois de suite.
func _sur_choc_livre(corps: Node, livre: RigidBody3D) -> void:
	if corps == _lampe:
		_liberer_lampe(true)
	var vitesse := livre.linear_velocity.length()
	var maintenant := Time.get_ticks_msec()
	# Au départ les livres de la pile se décollent les uns des autres : pas un
	# choc. Ensuite, au plus un choc toutes les 60 ms pour toute la pile.
	if vitesse < choc_livre_min or maintenant - _debut_chute_ms < 150 or maintenant - _dernier_choc_ms < 60 \
			or maintenant - int(livre.get_meta(&"dernier_choc", 0)) < 120:
		return
	_dernier_choc_ms = maintenant
	livre.set_meta(&"dernier_choc", maintenant)
	Son.jouer(&"livre_choc", livre.global_position, linear_to_db(clampf(vitesse / 2.5, 0.2, 1.0)), 0.1)


func _fin_chute_pile() -> void:
	for livre in _livres:
		livre.collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
		livre.collision_mask = PHYS_MONDE | PHYS_LAMPE
	# Un livre peut s'arrêter juste contre elle sans que rien ne le voie (une fois sur
	# douze, le 28/12) : la porte resterait éclairée pour toujours.
	_liberer_lampe(false)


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
	t.tween_callback(func(): Son.jouer(&"lampe_choc", pose_finale_position, 0.0, 0.03))
	t.tween_method(_poser_lampe.bind(fin, rebond), 0.0, 1.0, 0.06).set_ease(Tween.EASE_OUT)
	t.tween_method(_poser_lampe.bind(rebond, fin), 0.0, 1.0, 0.08).set_ease(Tween.EASE_IN)
	t.tween_callback(_gresiller_lampe)


func _poser_lampe(x: float, a: Transform3D, b: Transform3D) -> void:
	_lampe.global_transform = a.interpolate_with(b, x)
	if _fil:
		_fil.suivre()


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


## La lampe bascule ; son fil la suit (`_poser_lampe`).
func _sur_chute_lampe() -> void:
	_lampe_tombee = true


## Au sol, l'ampoule grésille puis se stabilise.
func _gresiller_lampe() -> void:
	var ombre := get_tree().get_first_node_in_group(&"shadow_player") as ShadowController
	if ombre:
		ombre.ressentir(&"contente", 5.0)
	var energie := _spot.light_energy
	Son.jouer(&"lampe_gresille", _lampe.global_position, -8.0, 0.02)
	var t := create_tween()
	for i in 4:
		t.tween_property(_spot, "light_energy", energie * 0.15, 0.04)
		t.tween_property(_spot, "light_energy", energie, 0.06)


func _sur_zone_entree(corps: Node3D, nom_zone: String) -> void:
	if corps != _shadow or _fini:
		return
	# ZONE_Transformation (export Blender) ne sert plus : la transformation
	# dépend de la lumière reçue, plus d'une zone.
	if nom_zone == "ZONE_Sortie" and _shadow.form == ShadowController.Form.HUMAN:
		Son.jouer(&"refus", _shadow.global_position, -6.0)


## Le dessous du bureau est à elle dès qu'elle entre dans son ombre : si elle meurt, elle
## revient là, dans le noir, et plus sous la chaise. Refaire toutes les traversées
## décourageait, et l'agent joueur (29/12) est reparti de la chaise alors qu'il y était entré.
const ABRI := Vector3(4.25, 0.0, -3.65)
var _abri_trouve := false


func _noter_l_abri() -> void:
	var p := _shadow.global_position
	if _abri_trouve or _shadow.is_dead or p.y > 0.1 or p.x < 3.8 or p.z > -3.05 \
			or not _shadow.is_on_floor() or _shadow.is_lit:
		return
	_abri_trouve = true
	_shadow.noter_depart(Transform3D(_shadow.global_basis, ABRI))
	_shadow.ressentir(&"contente", 2.0)


func _physics_process(delta: float) -> void:
	_guetter_la_porte()
	_noter_l_abri()
	_faire_vaciller(delta)
	# Elle a voulu passer devant la lampe : elle y a brûlé.
	var p := _shadow.global_position
	if _shadow.is_lit and not _pile_renversee and p.z < -3.0 and p.x > 1.3 and p.x < 3.4:
		_pensee_porte.buter()


## La flaque arrive contre la porte : elle passe dessous.
func _guetter_la_porte() -> void:
	if _fini or _shadow.is_dead or _shadow.possessed or _shadow.form != ShadowController.Form.FLAT:
		return
	if not _porte.has_volume():
		var porte := _decor.find_child("SET_Porte", true, false) as MeshInstance3D
		_porte = porte.global_transform * porte.get_aabb()
	var p := _shadow.global_position
	if p.y < 0.1 and p.x > _porte.position.x and p.x < _porte.end.x \
			and p.z < _porte.end.z + _shadow.rayon_au_sol() + 0.02:
		_passer_sous_la_porte()


## Elle continue sur son élan jusque derrière la porte ; le noir ne vient que
## lorsqu'elle est à moitié dessous.
func _passer_sous_la_porte() -> void:
	_fini = true
	var r := _shadow.rayon_au_sol()
	var elan := clampf(Vector2(_shadow.velocity.x, _shadow.velocity.z).length(), 0.3, 0.9)
	_shadow.set_physics_process(false)
	var ici := _shadow.global_position
	var derriere := Vector3(clampf(ici.x, _porte.position.x + r, _porte.end.x - r), ici.y, _porte.position.z - 2.0 * r)
	var duree := ici.distance_to(derriere) / elan
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(_shadow, "global_position", derriere, duree)
	t.parallel().tween_callback(passer.bind(SUITE, ENTREE_SUITE)).set_delay((ici.z - _porte.end.z) / elan)


