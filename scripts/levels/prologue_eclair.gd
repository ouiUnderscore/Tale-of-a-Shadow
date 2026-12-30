class_name PrologueEclair
extends Node
## Ouverture de la chambre, d'un seul tenant (remplace le vol d'intro) :
##   1. la fenêtre : une tempête pas naturelle tourne en spirale autour de la
##      lune ; la caméra quitte la fenêtre, passe sur le mobile qui se met à
##      tourner tout seul et descend sur le lit ;
##   2. gros plan : l'enfant dort dans son pyjama de renard, la lueur violette du
##      tourbillon passe sur son visage ;
##   3. l'éclair : la tempête le soulève, endormi. La lampe pose son ombre sur le
##      mur ; elle ouvre les yeux ;
##   4. elle se décolle du mur, saute sur le lit et lui attrape la main. La
##      tempête tire : ses bras s'allongent, ses pattes glissent. Il se défait en
##      poussière, des pieds jusqu'à la main qu'elle tient, et des gouttes d'elle
##      partent avec lui (les morceaux de soi, voir Monde) ;
##   5. elle tombe à côté du lit, dans le noir (la lampe a baissé), regarde ses mains
##      vides, puis la fenêtre ;
##   6. un éclair au loin : son rayon entre par la fenêtre, à côté d'elle. Elle tend la
##      main vers lui : sa main, dans la lumière, brûle. Un second éclair la prend toute :
##      elle fume, rétrécit jusqu'à sa taille de jeu et court se cacher sous la chaise.
##      Hors du rayon, elle ne brûle plus. Elle s'y fond en flaque : c'est l'ombre jouable.
##      Rien n'est minuté : elle brûle où le rayon la touche (_au_jour) ;
##   7. la tempête se calme ; la caméra se relève et présente la pièce (la
##      lampe, la porte), puis rejoint la caméra de jeu.
## Espace / action / Entrée : passer (`skipped`). `finished` à la fin.
##
## Usage (dans le script du niveau) :
##     var p := PrologueEclair.new()
##     p.camera_jeu = cam ; p.ombre = _shadow ; p.lune = lune
##     p.points = ... ; p.cibles = ...   # repères du vol (voir chambre.gd)
##     add_child(p)

signal finished
signal skipped

@export var camera_jeu: Camera3D
@export var ombre: ShadowController
## Lumière de la lune : l'éclair entre par la même fenêtre, dans le même axe.
@export var lune: DirectionalLight3D
## Repères du vol (0 fenêtre, 1 mobile, 2 lit, 3 lampe, 4 porte, 5 plongée
## sur l'ombre) et points regardés ; le dernier est remplacé par l'ombre.
@export var points: PackedVector3Array
@export var cibles: PackedVector3Array
## Tête de l'enfant endormi (son milieu) et milieu de son corps sous la couverture.
@export var tete := Vector3(0.64, 0.8, -2.72)
@export var corps := Vector3(0.56, 0.7, -2.3)
## Où l'ombre retombe, lâchée par la tempête, face à la fenêtre : à droite de la chaise
## collée au lit (assise x 1,29..1,87, z -2,26..-2,84), qui ne doit ni la cacher ni lui
## faire de l'ombre. La cachette de jeu est sous l'assise.
@export var place_esprit := Vector3(2.35, 0.0, -1.5)
## Taille de l'esprit (1 = celle du modèle, ~1,6 m) : celle de l'enfant.
@export var taille_esprit := 0.68
## Le dessus du lit, où elle tient debout.
@export var dessus_lit := 0.605
## Aucun texte (règle « zéro texte », audit du 22/12) : titre et sous-titre
## vides ; les garder ici permet d'en remettre pour une démo commentée.
@export var titre := ""
@export var sous_titre := ""
@export var volume_ambiance := -4.0
@export var volume_musique := -2.0
## Règle la lampe pour le jeu (chambre.gd). Appelé dans le noir, quand le courant revient :
## tout ce qui précède garde l'éclairage pour lequel la scène a été faite.
var regler_lampe := Callable()
@export var bandes := 0.11

@export_group("Menu du début")
## Vrai : la scène est prête (l'enfant dort, il pleut, la tempête dort encore) mais
## attend `demarrer`, appelé par le menu.
@export var attend := false
## Derrière le mur avant, comme la caméra du jeu : l'armoire fait un fond sombre
## aux boutons, l'enfant dort juste à côté, la lampe est à l'autre bout.
@export var attente_place := Vector3(2.3, 1.35, 0.55)
@export var attente_vise := Vector3(1.16, 1.08, -3.6)
@export var attente_champ := 51.0
## Le temps d'aller du menu à la fenêtre, pendant que la tempête se lève.
@export var duree_lever := 3.6

const MODELE_ESPRIT := preload("res://assets/models/shadow_creature.glb")
const ANIMATEUR_ESPRIT := preload("res://scripts/player/spirit_animator.gd")
const ENCRE := preload("res://shaders/spirit_ink.gdshader")
const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")
const COULEUR_ECLAIR := Color(0.78, 0.74, 1.0)
const FENETRE := Vector3(1.55, 1.5, -4.05)
const OUVRE_LAMPE := 12.0
const RIDEAU := preload("res://shaders/rideau_vent.gdshader")
const COUPURE := preload("res://shaders/coupure.gdshader")
const BRULURE := preload("res://shaders/brulure.gdshader")
const RAYON := preload("res://shaders/rayon.gdshader")
## Par où le rayon entre : entre les deux rideaux au repos (gauche, droite, bas, haut), à ce z.
const OUVERTURE := Vector4(1.27, 1.84, 0.93, 2.07)
const PLAN_FENETRE := -3.9
## Les deux éclairs qui la brûlent (x et y parcourus par mètre de z), venus de deux endroits
## du ciel : le premier passe à côté d'elle, le second tombe sur elle.
const RAYON_MAIN := Vector2(0.68, -0.45)
const RAYON_ELLE := Vector2(0.35, -0.45)
## La fenêtre : l'angle de ses battants grands ouverts (rad), la largeur de l'un (m).
const GRANDE_OUVERTE := 1.85
const BATTANT := 0.62
## Sa forme en poussière, qui passe la fenêtre : combien de grains de lumière.
const DEPART := preload("res://shaders/depart_enfant.gdshader")
const GRAINS := 3200
## Ce que l'éclair lui prend : autant de gouttes que de pouvoirs à retrouver.
const MORCEAUX := 4
## Le plomb saute : plus de courant du tout. Quand il revient, la lampe repart de presque rien.
const LAMPE_BASSE := 0.03
## Le temps qu'elle met à revenir, avec le calme (s). La lueur de l'éclair s'éteint pendant ce temps.
const LAMPE_REVIENT := 5.0
const REMONTE := 0.045      # sa couverture, tirée vers sa tête (m)
const MAILLE := 0.02        # la grille du tissu : son pas, son coin (z), sa taille
const COIN_TISSU := -2.76
const MAILLES := Vector2i(58, 84)
## Ce que la tempête fait voler : une ligne, un objet (ses morceaux restent ensemble).
const VOLANTS := ["SET_Cadre_1 SET_Cadre_1_Image", "SET_Cadre_2 SET_Cadre_2_Image", "SET_Cadre_3 SET_Cadre_3_Image",
	"SET_Jouet_Balle", "SET_Jouet_Cube_1", "SET_Jouet_Cube_2", "SET_Jouet_Cube_3", "SET_Jouet_Cube_4", "SET_Jouet_Cube_Tombe",
	"SET_Jouet_Ours", "SET_Jouet_Toupie", "SET_Bureau_Feuille_1", "SET_Bureau_Feuille_2", "SET_Bureau_Dessin", "SET_Lit_Oreiller",
	"SET_Lit_Peluche", "SET_TableNuit_Livres", "SET_TableNuit_Reveil", "SET_Chaise_Livre_D SET_Chaise_Livre_G", "SET_Vetement_Pull"]
## Collée au mur, elle s'étire vers lui, les bras tendus.
const ARRACHE := {"duree": 1.3, "cles": [
	{"t": 0.0, "lean": 0.0},
	{"t": 0.35, "lean": -0.2, "Head": Vector3(0.15, 0, 0), "UpperArm_": Vector3(1.35, 0, 0.12), "Forearm_": Vector3(0.35, 0, 0), "Ear_1_": Vector3(-0.3, 0, 0.1), "dresse": 1.0},
	{"t": 0.65, "lean": -0.05, "tremble": 0.8, "ferme": 0.5, "Head": Vector3(-0.05, 0, 0), "UpperArm_": Vector3(1.1, 0, 0.2), "Forearm_": Vector3(0.6, 0, 0), "Ear_1_": Vector3(-0.5, 0, 0.1), "dresse": 1.0},
	{"t": 1.3, "lean": -0.3, "tremble": 0.6, "Head": Vector3(0.2, 0, 0), "UpperArm_": Vector3(1.6, 0, 0.1), "Forearm_": Vector3(0.1, 0, 0), "Ear_1_": Vector3(-0.6, 0, 0.1), "dresse": 1.0},
]}
## Elle le retient : penchée en arrière, les pattes qui glissent, les oreilles prises
## dans le vent. Puis ses mains vides, et la fenêtre. Clés de spirit_animator.gd.
const RETIENT := {"duree": 7.0, "cles": [
	{"t": 0.0, "lean": 0.0},
	{"t": 0.18, "lean": 0.22, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(0.1, 0, 0), "Thigh_": Vector3(0.7, 0, 0.12),
		"Shin_": Vector3(-0.6, 0, 0), "Foot_": Vector3(-0.2, 0, 0), "Ear_1_": Vector3(-0.35, 0, 0.1), "dresse": 1.0},
	{"t": 1.0, "lean": 0.34, "tremble": 0.35, "Spine": Vector3(-0.16, 0, 0.05), "Head": Vector3(0.05, 0, -0.08), "Thigh_": Vector3(0.8, 0, 0.12),
		"Shin_": Vector3(-0.55, 0, 0), "Foot_": Vector3(-0.3, 0, 0), "Ear_1_": Vector3(-0.55, 0, 0.1), "Ear_2_": Vector3(-0.3, 0, 0), "dresse": 1.0},
	{"t": 2.0, "lean": 0.5, "tremble": 0.8, "patine": 0.35, "ferme": 0.55, "Spine": Vector3(-0.25, 0, -0.05), "Head": Vector3(-0.05, 0, 0.08),
		"Thigh_": Vector3(0.85, 0, 0.14), "Shin_": Vector3(-0.4, 0, 0), "Foot_": Vector3(-0.35, 0, 0), "Ear_1_": Vector3(-0.6, 0, 0.1), "Ear_2_": Vector3(-0.4, 0, 0), "dresse": 1.0},
	{"t": 3.2, "lean": 0.58, "tremble": 1.0, "patine": 0.6, "ferme": 0.15, "Spine": Vector3(-0.28, 0, 0.06), "Head": Vector3(0.1, 0, -0.06),
		"Thigh_": Vector3(0.8, 0, 0.14), "Shin_": Vector3(-0.35, 0, 0), "Foot_": Vector3(-0.35, 0, 0), "Ear_1_": Vector3(-0.6, 0, 0.1), "Ear_2_": Vector3(-0.4, 0, 0), "dresse": 1.0},
	{"t": 7.0, "lean": 0.5, "tremble": 0.6, "patine": 0.2, "Spine": Vector3(-0.2, 0, 0), "Head": Vector3(0.15, 0, 0),
		"Thigh_": Vector3(0.7, 0, 0.12), "Shin_": Vector3(-0.4, 0, 0), "Ear_1_": Vector3(-0.4, 0, 0.1), "dresse": 1.0},
]}
const MAINS_VIDES := {"duree": 2.6, "cles": [
	{"t": 0.0, "lean": 0.0},
	{"t": 0.45, "lean": -0.1, "Spine": Vector3(-0.12, 0, 0), "Head": Vector3(-0.3, 0, 0.1), "UpperArm_": Vector3(0.95, 0, -0.16), "Forearm_": Vector3(1.0, 0, 0),
		"Hand_": Vector3(0.5, 0, 0), "Thigh_": Vector3(0.2, 0, 0), "Shin_": Vector3(-0.35, 0, 0), "Ear_1_": Vector3(0.35, 0, -0.9), "Ear_2_": Vector3(0, 0, -0.7)},
	{"t": 1.55, "lean": -0.12, "Spine": Vector3(-0.14, 0, 0), "Head": Vector3(-0.34, 0, -0.1), "UpperArm_": Vector3(0.9, 0, -0.2), "Forearm_": Vector3(1.15, 0, 0),
		"Hand_": Vector3(0.3, 0, 0), "Thigh_": Vector3(0.2, 0, 0), "Shin_": Vector3(-0.35, 0, 0), "Ear_1_": Vector3(0.35, 0, -1.0), "Ear_2_": Vector3(0, 0, -0.75)},
	{"t": 2.6, "lean": 0.0},
]}
## Elle s'avance vers la fenêtre, la main droite tendue (_tend la mène dans la lumière).
const VERS_LUI := {"duree": 2.4, "cles": [
	{"t": 0.0, "lean": 0.0},
	{"t": 0.5, "lean": -0.06, "Spine": Vector3(0.03, 0, 0), "Head": Vector3(0.22, 0, 0), "UpperArm_R": Vector3(0.9, 0, -0.1), "Forearm_R": Vector3(0.6, 0, 0),
		"Ear_1_": Vector3(0.0, 0, -0.3), "dresse": 0.7},
	{"t": 1.4, "lean": -0.12, "Spine": Vector3(-0.04, 0, 0), "Head": Vector3(0.24, 0, 0.06), "UpperArm_R": Vector3(1.5, 0, -0.05), "Forearm_R": Vector3(0.2, 0, 0),
		"Hand_R": Vector3(-0.3, 0, 0), "Ear_1_": Vector3(0.0, 0, -0.2), "dresse": 0.8},
	{"t": 1.7, "lean": 0.0, "tremble": 1.0, "Head": Vector3(0.05, 0, 0.06), "UpperArm_R": Vector3(1.5, 0, -0.05), "Forearm_R": Vector3(0.2, 0, 0),
		"Hand_R": Vector3(0.3, 0, 0), "Ear_1_": Vector3(-0.4, 0, 0.1), "dresse": 1.0},
	{"t": 2.4, "lean": 0.0},
]}
## Elle s'est brûlée : la main contre elle, qui fume ; elle la secoue, elle la regarde.
const MAIN_BRULEE := {"duree": 1.7, "cles": [
	{"t": 0.0, "lean": 0.0},
	{"t": 0.12, "lean": 0.22, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(-0.1, 0, 0.1), "UpperArm_R": Vector3(1.0, 0, -0.15), "Forearm_R": Vector3(1.6, 0, 0),
		"UpperArm_L": Vector3(0.8, 0, -0.3), "Forearm_L": Vector3(1.4, 0, 0), "Ear_1_": Vector3(-0.5, 0, 0.1), "dresse": 1.0},
	{"t": 0.35, "lean": 0.05, "tremble": 0.7, "Spine": Vector3(-0.14, 0, 0), "Head": Vector3(-0.24, 0, 0.12), "UpperArm_R": Vector3(1.05, 0, -0.1), "Forearm_R": Vector3(1.3, 0, 0),
		"Hand_R": Vector3(0.5, 0, 0), "UpperArm_L": Vector3(0.8, 0, -0.3), "Forearm_L": Vector3(1.3, 0, 0), "Ear_1_": Vector3(0.1, 0, -0.5)},
	{"t": 0.55, "lean": 0.05, "tremble": 0.7, "Spine": Vector3(-0.14, 0, 0), "Head": Vector3(-0.24, 0, 0.12), "UpperArm_R": Vector3(1.05, 0, -0.1), "Forearm_R": Vector3(1.55, 0, 0),
		"Hand_R": Vector3(-0.4, 0, 0), "UpperArm_L": Vector3(0.8, 0, -0.3), "Forearm_L": Vector3(1.3, 0, 0), "Ear_1_": Vector3(0.2, 0, -0.6)},
	{"t": 1.1, "lean": -0.05, "Spine": Vector3(-0.14, 0, 0), "Head": Vector3(-0.28, 0, -0.08), "UpperArm_R": Vector3(1.05, 0, -0.1), "Forearm_R": Vector3(1.4, 0, 0),
		"Hand_R": Vector3(0.3, 0, 0), "UpperArm_L": Vector3(0.8, 0, -0.3), "Forearm_L": Vector3(1.3, 0, 0), "Ear_1_": Vector3(0.35, 0, -0.9), "Ear_2_": Vector3(0, 0, -0.6)},
	{"t": 1.7, "lean": 0.0},
]}

var _cam: Camera3D
var _calque: CanvasLayer
var _voile: ColorRect
var _haut: ColorRect
var _bas: ColorRect
var _passer: Label
var _titre: Label
var _sous_titre: Label
var _hud: Node
var _eclair: DirectionalLight3D
var _env: Environment
var _exposition := 1.0
var _lune_energie := 1.0
var _lune_brouillard := 1.0
var _fini := false
var _t := 0.0
var _ouverture_bandes := 0.0

# La vitre et sa tempête.
var _vitre: MeshInstance3D
var _vitre_avant: Material
var _vitre_place: Transform3D
var _battants: Array[Node3D] = []      # la fenêtre qui s'ouvre, le temps de la tempête
var _ouverte := 0.0                    # 0 : fermée ; 1 : grande ouverte
var _tempete: ShaderMaterial
var _vitesse_tourbillon := 0.3
var _phase := 0.0
var _pulsation := 0.0          # lueur du tourbillon qui passe sur le visage

# Le mobile qui tourne tout seul.
var _mobile: Array[Node3D] = []
var _mobile_avant: Array[Transform3D] = []
var _mobile_pivot := Vector3.ZERO
var _mobile_vitesse := 0.0
var _mobile_angle := 0.0
var _mobile_couche := 0.0       # 1 : la tempête l'aspire vers la fenêtre, hors du chemin

# La tempête dans la pièce : des copies des objets tournent, les vrais sont cachés.
var _volants: Array[Dictionary] = []
var _caches: Array[MeshInstance3D] = []
var _envol := 0.0               # 0 : chaque chose à sa place, 1 : tout tourne en l'air
var _aspire := 0.0              # 1 : le tourbillon se resserre devant la fenêtre
var _force_vent := 1.0
var _vent := 0.0                # les rideaux
var _rideaux: Array[ShaderMaterial] = []
var _rideaux_avant: Array[Array] = []      # [rideau, surface, matière d'avant]
var _couloir := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])      # voir _degager_la_vue
var _couloir_net := true
var _oeil_prevu := Vector3.INF      # où la caméra ira pendant l'arrêt : rien ne doit y gêner non plus
var _secousse := 0.0            # la caméra tremble (m)
var _temps := 0.0               # le temps de la pièce : il s'arrête avec elle

# Le lien d'encre entre ses pieds et les siens, et l'instant où l'éclair le tranche.
var _fils: MeshInstance3D
var _lien := 0.0                # son épaisseur
var _lien_coupe := 0.0          # 1 : les deux bouts sont rentrés
var _mur_rompu := 0.0           # pareil pour l'encre qui la colle au mur
var _attaches: Array[Array] = []      # [point du mur, os]
var _coupure: ShaderMaterial
var _ecran_coupe: ColorRect
var _fige := false
var _muets: Array[int] = []     # les bus coupés pendant l'arrêt
var _tw_eclair: Tween

# L'ombre qui se sépare.
var _corps_esprit: CharacterBody3D
var _esprit: Node3D
var _encre: Array[ShaderMaterial] = []
var _fumee: GPUParticles3D
var _brulure: AudioStreamPlayer
var _brulure_gain := 0.0
var _feu: ShaderMaterial        # la braise, par-dessus son encre
var _rayon: MeshInstance3D
var _pente := Vector2.ZERO      # le rayon qui entre (voir _faire_jour) ; zéro : aucun
var _brule_main := 0.0
var _brule_corps := 0.0
var _fume_main := 0.0
var _fumee_main: GPUParticles3D
var _braises: GPUParticles3D
var _braises_main: GPUParticles3D
var _tend := 0.0                # sa main droite, tendue dans la lumière
var _squelette: Skeleton3D
var _mat_goutte: ShaderMaterial
var _gouttes: Array[Dictionary] = []
var _prise := 0.0               # ses deux mains sur la sienne : 0 libres, 1 elles le tiennent
var _main_tenue := Vector3.ZERO
var _tenait := false
var _tendait := false
var _yeux_mur: Node3D           # les yeux qui s'ouvrent dans l'ombre du mur
var _tweens: Array[Tween] = []

# L'enfant, que la tempête emporte, et sa couverture.
var _enfant: EnfantEndormi
var _lampe: SpotLight3D         # c'est elle qui pose son ombre sur le mur
var _lampe_angle := 0.0
var _brume_memoire := 0.9
var _lampe_energie := -1.0      # la sienne, notée quand elle baisse
var _brillants: Array[Array] = []         # [objet, matière d'avant, la nôtre, sa force] : ampoule, abat-jour, dessous de porte
# Ses bras, que l'éclair tranche.
var _tranchee := false
var _recul := 0.0               # 0 : la coupure est nette ; 1 : les bouts se sont rétractés
var _filets := 0.0              # les fils d'encre entre les deux bouts : 1, ils ont lâché
var _repousse := Vector2.ZERO   # ses mains, gauche et droite
var _coupe_ici: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _coupe_axe: Array[Vector3] = [Vector3.LEFT, Vector3.LEFT]
var _coupe_long := 0.3
var _mains: Node3D             # ses mains tranchées
var _mains_base := Transform3D.IDENTITY
var _poignets: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _boule := 0.0               # ses mains tranchées se mettent en boule
var _balaye := 0.0              # la tempête les emporte
var _fuite := -1.0              # les gouttes filent sous la porte (s)
var _morceaux: Array[Node3D] = []
var _leve := 0.0                # 0 couché, 1 debout dans l'air
var _tire := 0.0                # 1 : à plat, les pieds vers la fenêtre, la main vers elle
var _loin := 0.0                # 1 : au plus loin d'elle
var _couverture: MeshInstance3D # celle du décor, à plat ; cachée tant qu'il est là
var _drap: MeshInstance3D       # la même, tendue sur lui (forme « Corps »)
var _creux := 0.0               # la couverture : 0 pleine de lui, 1 à plat
var _poussiere: GPUParticles3D
var _depart: MeshInstance3D       # ses grains de lumière, qui passent la fenêtre
var _lueur_depart: StandardMaterial3D
var _part := 0.0                  # 0 : il est encore là ; 1 : la nuit l'a pris
var _chemin := _tracer_le_chemin()

# Mouvement de l'ombre, mené en continu : sur le mur, en l'air, au sol.
enum Mouv { MUR, CHUTE, SOL }
var _mouv := Mouv.MUR
var _cible_base := Basis()
var _vitesse := Vector3.ZERO
var _vise_sol := Vector3.ZERO
var _vitesse_sol := 1.0
var _traine := false
var _taille := 0.68

# Caméra : plan fixe / mouvement simple, ou vol sur spline.
var _p0: Vector3
var _p1: Vector3
var _c0: Vector3
var _c1: Vector3
var _fov0 := 40.0
var _fov1 := 40.0
var _tc := 1.0
var _duree_c := 1.0
var _vol_p := PackedVector3Array()
var _vol_c := PackedVector3Array()
var _vol_fov := Vector2(50, 50)
var _vol_t := -1.0
var _vol_duree := 1.0


func _ready() -> void:
	if camera_jeu == null:
		queue_free()
		return
	process_priority = 15      # après les poses de l'enfant et de l'ombre : ses mains le tiennent
	_cam = Camera3D.new()
	_cam.name = "CameraPrologue"
	_cam.cull_mask = camera_jeu.cull_mask
	_cam.environment = camera_jeu.environment
	_cam.attributes = camera_jeu.attributes
	_cam.near = 0.02
	_cam.far = camera_jeu.far
	add_child(_cam)
	_cam.make_current()
	var we := get_parent().find_child("WorldEnvironment", true, false) as WorldEnvironment
	_env = we.environment if we else null
	if _env:
		_exposition = _env.tonemap_exposure
		_brume_memoire = _env.volumetric_fog_temporal_reprojection_amount
	if ombre:
		ombre.set_physics_process(false)
		ombre.visible = false
	_hud = get_parent().get_node_or_null("Hud")
	if _hud:
		_hud.set(&"visible", false)
	# Les nuages de la tempête cachent la lune : moins de lumière, et presque
	# plus de voile dans le brouillard devant la fenêtre (qui noyait la vitre).
	if lune:
		_lune_energie = lune.light_energy
		_lune_brouillard = lune.light_volumetric_fog_energy
		if not attend:
			lune.light_energy = _lune_energie * 0.55
			lune.light_volumetric_fog_energy = _lune_brouillard * 0.1
	_preparer_vitre()
	_preparer_mobile()
	_preparer_enfant()
	_creer_eclair()
	_construire_calque()
	if attend:
		_patienter()
		return
	Son.ambiance(&"orage", -2.0, 1.5)
	Son.musique(&"", 0.0, 1.0)
	_derouler()


## Derrière le menu : la nuit est calme, la lune claire, il pleut sur la vitre.
func _patienter() -> void:
	_couper(attente_place, attente_vise, attente_champ)
	_voile.color.a = 0.0
	_passer.visible = false
	_vitesse_tourbillon = 0.06
	_tempete.set_shader_parameter(&"calme", 1.0)
	_tempete.set_shader_parameter(&"intensite", 0.4)


## Du menu au prologue, sans coupure : la caméra va à la fenêtre, le ciel se couvre.
func demarrer() -> void:
	if not attend:
		return
	attend = false
	_t = 0.0
	Son.ambiance(&"orage", -2.0, duree_lever)
	Son.musique(&"", 0.0, duree_lever)
	_passer.visible = true
	_couper(_cam.global_position, attente_vise, attente_champ)
	_plan(Vector3(1.55, 1.4, -3.45), FENETRE + Vector3(0.05, 0.07, 0.0), duree_lever, 46.0)
	_tween(self, "_vitesse_tourbillon", 0.35, duree_lever)
	var t := _tw().set_parallel(true)
	t.tween_method(func(x: float):
		_tempete.set_shader_parameter(&"calme", 1.0 - x)
		_tempete.set_shader_parameter(&"intensite", lerpf(0.4, 1.0, x)), 0.0, 1.0, duree_lever)
	if lune:
		t.tween_property(lune, "light_energy", _lune_energie * 0.55, duree_lever)
		t.tween_property(lune, "light_volumetric_fog_energy", _lune_brouillard * 0.1, duree_lever)
	if not await _attendre(duree_lever): return
	_derouler(true)


## La fenêtre à l'écran : c'est par là que l'ombre du titre s'enfuit.
func fenetre_a_l_ecran() -> Vector2:
	return _cam.unproject_position(FENETRE)


# --- Déroulé ------------------------------------------------------------------

## `enchaine` : la caméra est déjà à la fenêtre (elle vient du menu).
func _derouler(enchaine := false) -> void:
	# 1. La fenêtre : la tempête tourne autour de la lune.
	if not enchaine:
		_couper(Vector3(1.55, 1.4, -3.45), FENETRE + Vector3(0.05, 0.07, 0.0), 46.0)
	_plan(Vector3(1.5, 1.44, -3.2), FENETRE + Vector3(0.04, 0.05, 0.0), 4.5, 50.0)
	_tween(_voile, "color:a", 0.0, 2.5)
	_vitesse_tourbillon = 0.35
	if not await _attendre(2.6): return
	_lueur(0.9, 0.08)
	_flash_vitre(0.55, 0.5)
	if not await _attendre(0.7): return
	Son.jouer(&"tonnerre_loin", null, -4.0, 0.03)
	if not await _attendre(1.0): return

	# Le vol : de la fenêtre au mobile, qui se met à tourner tout seul, puis
	# vers le lit.
	_mobile_vitesse = 0.0
	_tw().tween_property(self, "_mobile_vitesse", 1.1, 2.5)
	# Le vol finit sur le mur derrière le lit, où la lampe de chevet pose
	# l'ombre de sa tête.
	var lit := Vector3(1.3, 1.15, -1.9)
	_voler([_cam.global_position, points[1], points[2], lit],
			[_c1, cibles[1], cibles[2], Vector3(0.2, 0.72, -2.55)], 6.0, 50.0, 46.0)
	_tween(self, "_vitesse_tourbillon", 0.8, 6.0)
	if not await _attendre(3.0): return
	_lueur(0.6, 0.1)
	_flash_vitre(0.35, 0.4)
	if not await _attendre(3.0): return

	# 2. Gros plan : il dort ; la lueur du tourbillon passe sur son visage.
	_couper(tete + Vector3(0.98, 0.5, 0.2), tete + Vector3(0.0, -0.01, 0.02), 33.0)
	_plan(tete + Vector3(0.84, 0.43, 0.17), tete + Vector3(0.0, 0.0, 0.02), 3.4, 31.0)
	_tween(self, "_pulsation", 1.0, 1.0)
	_tween(self, "_vitesse_tourbillon", 1.8, 3.0)
	Son.jouer(&"tonnerre_loin", null, -1.0, 0.05)
	if not await _attendre(3.2): return

	# 3. L'éclair ouvre la fenêtre : la tempête entre dans la pièce.
	_pulsation = 0.0
	Son.jouer(&"tonnerre", null, 0.0, 0.0)
	Son.jouer(&"rafale", null, -4.0, 0.0)
	_flash(0.9)
	_chaise_dans_la_lampe(true)
	_foudre_vitre()
	_eclair.light_energy = 1.5 + GraphicsConfig.eclair(5.5)
	_lacher_la_piece()
	_ouvrir_la_fenetre()
	_couper(Vector3(1.92, 1.42, -2.3), FENETRE + Vector3(0.05, -0.03, 0.0), 47.0)
	_plan(Vector3(2.02, 1.4, -2.0), FENETRE + Vector3(0.05, -0.04, 0.0), 0.9, 50.0)
	_secousse = 0.03
	_vitesse_tourbillon = 5.0
	_tempete.set_shader_parameter(&"intensite", 2.4)
	_rester_eclaire(14.0)
	var souffle := _tw()
	souffle.tween_interval(0.2)
	souffle.tween_property(self, "_vent", 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _attendre(0.85): return
	# Tout décolle, et lui avec, endormi.
	_couper(Vector3(4.2, 1.6, -0.5), Vector3(1.35, 1.1, -2.8), 60.0)
	_plan(Vector3(3.7, 1.4, -0.7), Vector3(1.05, 1.25, -2.6), 2.6, 55.0)
	_secousse = 0.035
	_tween(self, "_secousse", 0.01, 2.2)
	_tw().tween_property(self, "_envol", 1.0, 2.0)
	_enfant.poser(&"souleve", 1.4)
	_tween(_enfant, "flotte", 1.0, 1.2)
	# Le temps de la scène, la lampe éclaire plus haut : son ombre a ses oreilles.
	if _lampe:
		_tween(_lampe, "spot_angle", _lampe_angle + OUVRE_LAMPE, 0.6)
	_tw().tween_property(self, "_mobile_couche", 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw().tween_property(self, "_leve", 1.0, 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw().tween_property(self, "_creux", 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not await _attendre(1.4): return
	# Ses pieds restent collés à son ombre.
	_tween(self, "_lien", 1.0, 0.8)
	if not await _attendre(1.1): return
	# Sur le mur, elle ouvre les yeux ; elle le voit partir.
	_ombres_du_vent(false)      # la sienne se lit seule
	var mur := _ombre_au_mur(0.8)
	_couper(mur + Vector3(2.0, 0.02, 1.4), mur + Vector3(0.0, -0.1, -0.12), 40.0)
	_plan(mur + Vector3(1.8, 0.02, 1.3), mur + Vector3(0.0, -0.08, -0.1), 2.0, 37.0)
	if not await _attendre(0.3): return
	_ouvrir_les_yeux()
	if not await _attendre(1.3): return

	# 4. Il part ; elle, collée au mur, s'étire comme un élastique.
	Son.jouer(&"etirer", null, -4.0, 0.0)
	_creer_esprit()
	_enfant.faire_ombre(false)      # son ombre n'est plus sur le mur : c'est elle
	_enfant.poser(&"retenu", 0.9)
	_tw().tween_property(self, "_tire", 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_couper(Vector3(2.75, 1.3, -0.55), Vector3(0.5, 1.12, -2.15), 48.0)
	_plan(Vector3(2.55, 1.25, -0.6), Vector3(0.55, 1.15, -2.2), 1.2, 45.0)
	if not await _attendre(1.05): return
	# Elle s'arrache du mur et saute sur le lit.
	Son.jouer(&"separation", null, -3.0, 0.0)
	Son.jouer(&"tonnerre", null, -5.0, 0.08)
	_flash(0.35)
	_foudre_vitre()
	_secousse = 0.03
	_tween(self, "_secousse", 0.012, 0.8)
	_tween(self, "_mur_rompu", 1.0, 0.3)
	_perdre_des_gouttes(_ombre_au_mur(0.6) + Vector3(0.1, 0.0, 0.0), 10)
	_sauter(Vector3(0.58, dessus_lit, -1.62), 0.42)
	if not await _attendre(0.16): return
	_couper(Vector3(3.15, 1.35, -1.75), Vector3(0.85, 1.12, -2.35), 46.0)
	_plan(Vector3(3.05, 1.35, -1.8), Vector3(0.85, 1.14, -2.4), 1.0, 45.0)
	if not await _attendre(0.16): return
	# Elle lui attrape la main.
	_tw().tween_property(self, "_prise", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _attendre(0.16): return
	Son.jouer(&"accroche", null, -2.0, 0.0)
	_esprit.call(&"jouer_poses", RETIENT)
	if not await _attendre(0.45): return
	# Tout près : elle, lui qui dort toujours, et leurs mains.
	_yeux(&"peur", 0.2)
	_couper(Vector3(2.05, 1.5, -1.75), Vector3(0.78, 1.24, -2.0), 40.0)
	_plan(Vector3(1.95, 1.48, -1.8), Vector3(0.78, 1.25, -2.05), 1.4, 38.0)
	if not await _attendre(1.3): return
	# La tempête tire : ses bras s'allongent, ses pattes glissent, le lien se tend.
	Son.jouer(&"rafale", null, -2.0, 0.0)
	Son.jouer(&"etirer", null, -4.0, 0.0)
	_oeil_prevu = Vector3(2.75, 0.98, -1.3)
	_couper(Vector3(3.3, 1.35, -1.7), Vector3(0.98, 1.12, -2.45), 52.0)
	_plan(Vector3(3.1, 1.25, -1.75), Vector3(1.05, 1.15, -2.55), 2.2, 50.0)
	_tw().tween_property(self, "_loin", 1.0, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween(self, "_force_vent", 1.7, 2.0)
	_tween(self, "_secousse", 0.03, 2.0)
	_glisser(Vector3(0.62, dessus_lit, -1.95), 0.16)
	if not await _attendre(2.1): return

	# 5. Tout s'arrête : plus un bruit, les choses restent en l'air. Elle le regarde.
	_figer(true)
	_plan(_oeil_prevu, Vector3(1.1, 1.18, -2.55), 1.15, 47.0)
	_yeux(&"triste", 0.5)
	if not await _attendre(1.05): return
	# L'éclair tranche le lien entre l'enfant et son ombre.
	_trancher()
	if not await _attendre(0.42): return
	# Tout près : l'encre s'étire entre les deux bouts, comme du slime, et lâche.
	var coupure := (_coupe_ici[0] + _coupe_ici[1]) * 0.5
	var de_cote := _coupe_axe[0].cross(Vector3.UP).normalized() * -1.0
	_couper(coupure + de_cote * 0.95 + Vector3(0.0, 0.1, 0.0), coupure, 36.0)
	_plan(coupure + de_cote * 0.85 + Vector3(0.0, 0.08, 0.0), coupure, 0.75, 38.0)
	_tw().tween_property(self, "_recul", 0.42, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if not await _attendre(0.6): return
	Son.jouer(&"separation", null, -3.0, 0.0)
	_tw().tween_property(self, "_filets", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not await _attendre(0.14): return
	_couper(_oeil_prevu, Vector3(1.0, 1.15, -2.5), 47.0)
	_plan(Vector3(2.85, 1.02, -1.35), Vector3(1.05, 1.17, -2.5), 1.0, 48.0)
	# Le temps repart d'un coup. Plus rien ne le retient : il se défait en poussière,
	# des pieds jusqu'à la main qu'elle tient.
	_figer(false)
	_oeil_prevu = Vector3.INF
	Son.jouer(&"rafale", null, 0.0, 0.0)
	Son.jouer(&"disparition", null, -4.0, 0.0)
	_secousse = 0.06
	_tween(self, "_secousse", 0.012, 0.9)
	_tween(self, "_aspire", 1.0, 1.6)
	_tw().tween_property(self, "_loin", 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Ses bras ne tirent plus sur rien : les bouts claquent, elle part en arrière.
	Son.jouer(&"etirer", null, -6.0, 0.0)
	_tw().tween_property(self, "_recul", 1.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tw().tween_property(self, "_prise", 0.0, 0.25).set_delay(0.55)
	_sauter(Vector3(0.45, dessus_lit, -1.68), 0.35)
	_yeux(&"peur", 0.05)
	_poussiere.emitting = true
	_tw().tween_property(_enfant, "emporte", 0.55, 0.95)
	if not await _attendre(0.95): return
	# Tout près : sa main, la dernière, s'en va. Celles de l'ombre, tranchées, la tiennent encore.
	_tw().tween_property(_enfant, "emporte", 1.0, 1.5)
	_couper(_main_tenue + Vector3(0.8, 0.2, 0.42), _main_tenue + Vector3(0.0, 0.03, 0.0), 36.0)
	_plan(_main_tenue + Vector3(0.7, 0.17, 0.4), _main_tenue + Vector3(0.0, 0.02, 0.03), 1.5, 33.0)
	if not await _attendre(0.95): return
	# Il n'y a plus rien à tenir : elles se mettent en boule. Ce sont les morceaux qu'on
	# retrouvera dans la maison.
	_poussiere.emitting = false
	_creer_les_morceaux()
	Son.jouer(&"separation", null, -6.0, 0.05)
	_perdre_des_gouttes(_main_tenue, 8)
	_tw().tween_property(self, "_boule", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _attendre(0.6): return
	# La tempête les balaie dans la pièce.
	_tween(self, "_balaye", 1.0, 0.24)
	if not await _attendre(0.24): return
	_mains.visible = false
	# Sa poussière garde un instant sa forme : il passe la fenêtre et s'en va dans la nuit.
	# Elle claque derrière lui : le vent s'arrête net.
	_poussiere.visible = false
	_montrer_les_morceaux(false)
	_couper(Vector3(1.72, 1.34, -1.7), FENETRE + Vector3(-0.02, -0.04, 0.0), 50.0)
	_plan(Vector3(1.7, 1.38, -2.0), FENETRE + Vector3(0.0, 0.0, 0.0), 2.2, 46.0)
	_tw().tween_property(self, "_part", 1.0, 1.55)
	if not await _attendre(1.4): return
	_tw().tween_property(self, "_ouverte", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _attendre(0.2): return
	Son.jouer(&"placard", FENETRE, 2.0, 0.0)
	_flash_vitre(0.5, 0.5)
	_secousse = 0.03
	_tween(self, "_vent", 0.0, 1.1)
	if not await _attendre(0.5): return
	# Elle tombe, et chaque chose retombe à sa place : il ne manque que lui.
	_esprit.call(&"arreter_action")
	_sauter(place_esprit, 0.6)
	_couper(Vector3(3.95, 1.25, -0.6), Vector3(1.45, 0.95, -2.15), 50.0)
	_plan(Vector3(3.8, 1.15, -0.65), Vector3(1.75, 0.68, -1.95), 1.5, 48.0)
	_tween(self, "_vitesse_tourbillon", 0.5, 1.5)
	_tween(self, "_mobile_couche", 0.0, 1.6)
	_tween(self, "_secousse", 0.0, 0.6)
	_tw().tween_property(self, "_envol", 0.0, 1.5)
	_ombres_du_vent(true)
	if _lampe:
		_tween(_lampe, "spot_angle", _lampe_angle, 1.0)
	_tempete.set_shader_parameter(&"intensite", 0.8)
	if not await _attendre(0.75): return
	Son.jouer(&"livre_choc", null, -8.0, 0.1)
	if not await _attendre(0.4): return
	Son.jouer(&"livre_choc", null, -12.0, 0.1)
	if not await _attendre(0.45): return
	_ranger_la_piece()

	# Ses morceaux ont peur : ils filent se cacher dans la maison, par-dessous la porte.
	_montrer_les_morceaux(true)
	_fuite = 0.0
	Son.jouer(&"glisse_flaque", Vector3(2.55, 0.0, -3.7), -4.0, 0.0)
	_couper(Vector3(2.8, 0.15, -3.3), Vector3(2.58, 0.035, -4.0), 40.0)
	_plan(Vector3(2.76, 0.12, -3.38), Vector3(2.57, 0.04, -4.0), 1.7, 37.0)
	if not await _attendre(1.7): return
	_montrer_les_morceaux(false)
	_fuite = -1.0

	# 6. Elle n'a plus de mains : elles repoussent. Puis le plomb saute, et il fait noir.
	if _tw_eclair and _tw_eclair.is_valid():
		_tw_eclair.kill()
	_tween(_eclair, "light_energy", 0.0, 0.4)
	_yeux(&"triste", 0.4)
	for q: Array in [["_repousse:x", 0.75], ["_repousse:y", 0.98]]:
		var pousse := _tw()
		pousse.tween_interval(q[1])
		pousse.tween_callback(func() -> void: Son.jouer(&"accroche", null, -9.0, 0.1))
		pousse.tween_property(self, q[0], 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cible_base = _face_a(Vector3(1.95, 0.0, 0.15), _corps_esprit.global_position)
	_esprit.call(&"jouer_poses", MAINS_VIDES)
	# Toutes les vues sont prises du côté ouvert de la pièce : dans l'autre sens, on verrait
	# le vide à la place du mur que le jeu ne montre pas.
	_couper(Vector3(1.95, 0.62, 0.2), Vector3(2.1, 0.62, -1.5), 43.0)
	_plan(Vector3(1.98, 0.6, 0.0), Vector3(2.12, 0.62, -1.5), 3.0, 41.0)
	if not await _attendre(1.6): return
	_faire_sauter_le_plomb()
	if not await _attendre(0.3): return
	_yeux(&"peur", 0.08)
	if not await _attendre(0.9): return

	# 7. Un éclair, au loin : son rayon entre par la fenêtre et tombe à côté d'elle. C'est par
	# là qu'il est parti : elle s'avance et tend la main.
	_faire_jour(RAYON_MAIN)
	Son.jouer(&"tonnerre_loin", null, 0.0, 0.05)
	_flash_vitre(0.6, 0.6)
	_eclairer(3.0, 3.4)
	_yeux(&"calme", 0.3)
	_marcher(place_esprit + Vector3(-0.05, 0.0, -0.22), 0.35)
	_esprit.call(&"jouer_poses", VERS_LUI)
	_couper(Vector3(3.95, 1.0, -2.0), Vector3(1.86, 0.71, -2.48), 52.0)
	_plan(Vector3(3.8, 0.96, -1.98), Vector3(1.9, 0.69, -2.42), 2.2, 50.0)
	if not await _attendre(0.75): return
	# Sa main entre dans la lumière.
	_tw().tween_property(self, "_tend", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _attendre(0.25): return
	# Par-dessus son épaule : la fenêtre, et sa main qui passe dans le rayon.
	_couper(Vector3(2.62, 1.38, -1.2), Vector3(2.15, 0.86, -3.07), 62.0)
	_plan(Vector3(2.62, 1.33, -1.28), Vector3(2.18, 0.82, -3.07), 1.2, 58.0)
	if not await _attendre(0.6): return
	_yeux(&"peur", 0.1)
	if not await _attendre(0.55): return
	# Elle la retire d'un coup, et la regarde fumer.
	_tw().tween_property(self, "_tend", 0.0, 0.12)
	_esprit.call(&"jouer_poses", MAIN_BRULEE)
	_mouv = Mouv.SOL
	_vise_sol = _corps_esprit.global_position
	_cible_base = _face_a(Vector3(3.6, 0.0, -1.9), _corps_esprit.global_position)
	_couper(Vector3(3.38, 0.8, -1.66), Vector3(2.3, 0.67, -1.74), 45.0)
	_plan(Vector3(3.25, 0.78, -1.64), Vector3(2.3, 0.66, -1.74), 1.4, 42.0)
	if not await _attendre(1.3): return

	# L'éclair d'après la prend toute, en pleine figure : la lumière la brûle et la ronge.
	_faire_jour(RAYON_ELLE)
	Son.jouer(&"tonnerre", null, -2.0, 0.08)
	_flash(0.12)
	_flash_vitre(0.9, 0.5)
	_eclairer(4.2, 6.0)
	if not await _attendre(0.4): return
	_secousse = 0.02
	_tween(self, "_secousse", 0.0, 0.7)
	# Elle se protège, et rétrécit.
	_cible_base = _face_a(Vector3(FENETRE.x, 0.0, FENETRE.z), _corps_esprit.global_position)
	_esprit.call(&"jouer_action", &"brule")
	_couper(Vector3(3.95, 1.0, -2.0), Vector3(1.86, 0.69, -2.48), 52.0)
	_plan(Vector3(3.3, 0.62, -1.5), Vector3(2.25, 0.2, -1.78), 2.0, 40.0)
	if not await _attendre(0.25): return
	_retrecir(ombre.echelle if ombre else 0.2, 1.6)
	if not await _attendre(1.6): return
	# Toute petite, elle court se cacher dans le noir. Hors du rayon, elle ne brûle plus.
	var cachette := ombre.global_position if ombre else place_esprit + Vector3(0.2, 0, -0.5)
	_esprit.call(&"arreter_action")
	var duree_fuite := _marcher(cachette, 1.0)
	_couper(Vector3(3.0, 0.62, -1.3), Vector3(2.0, 0.08, -2.0), 44.0)
	_plan(Vector3(2.55, 0.46, -1.65), cachette + Vector3(0.0, 0.08, 0.0), duree_fuite + 0.3, 40.0)
	if not await _attendre(duree_fuite * 0.62): return
	# À l'abri, elle redevient noire : l'éclair faiblit, il ne voile plus l'image.
	if _tw_eclair and _tw_eclair.is_valid():
		_tw_eclair.kill()
	_tween(_eclair, "light_energy", 0.7, 0.35)
	for m in _encre:
		if m.shader == ENCRE:
			_tween(m, "shader_parameter/rim_strength", 0.4, 0.5)
	if not await _attendre(duree_fuite * 0.38 + 0.15): return
	_fondre(0.6)
	if not await _attendre(0.7): return

	# 8. La tempête se calme ; le courant revient. La pièce, puis l'ombre et la caméra de jeu.
	_rallumer_la_lampe()
	Son.ambiance(&"chambre_nuit", volume_ambiance, 4.0)
	Son.musique(&"chambre", volume_musique, 4.0)
	if _tw_eclair and _tw_eclair.is_valid():
		_tw_eclair.kill()
	_tween(_eclair, "light_energy", 0.0, LAMPE_REVIENT * 0.8)
	_tween(self, "_vitesse_tourbillon", 0.12, 5.0)
	var calme := _tw().set_parallel(true)
	calme.tween_method(func(x: float):
		_tempete.set_shader_parameter(&"calme", x)
		_tempete.set_shader_parameter(&"intensite", lerpf(0.8, 0.4, x)), 0.0, 1.0, 6.0)
	calme.tween_property(self, "_mobile_vitesse", 0.0, 4.0)
	if lune:
		calme.tween_property(lune, "light_energy", _lune_energie, 5.0)
		calme.tween_property(lune, "light_volumetric_fog_energy", _lune_brouillard, 5.0)
	_afficher_titres()
	var fin := camera_jeu.global_transform
	_voler([_cam.global_position, Vector3(2.3, 1.3, -1.3), points[3], points[4], Vector3(2.1, 1.7, -1.1), fin.origin],
			[_c1, cibles[3].lerp(cachette, 0.5), cibles[3], cibles[4], cachette, fin.origin - fin.basis.z * 3.5],
			11.0, _cam.fov, camera_jeu.fov)
	if not await _attendre(11.0): return
	_terminer()


## Fin (normale ou passée) : la pièce reprend son état, l'ombre est jouable.
func _terminer() -> void:
	if _fini:
		return
	_fini = true
	for t in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
	if _corps_esprit:
		_corps_esprit.queue_free()
	if _brulure:
		_brulure.queue_free()
	if _eclair:
		_eclair.queue_free()
	_figer(false)
	_ranger_la_piece()
	if _ecran_coupe:
		_ecran_coupe.visible = false
	if _fils:
		_fils.visible = false
	if _env:
		_env.tonemap_exposure = _exposition
	_lisser_la_brume(true)
	if _vitre:
		_vitre.material_override = _vitre_avant
	if _enfant:
		_enfant.visible = false
	if _lampe:
		_regler_pour_le_jeu()
		_lampe.spot_angle = _lampe_angle
		if _lampe_energie >= 0.0:
			_lampe.light_energy = _lampe_energie
	for q in _brillants:
		(q[0] as MeshInstance3D).set_surface_override_material(0, q[1])
	_brillants.clear()
	if _rayon:
		_rayon.visible = false
	_chaise_dans_la_lampe(true)
	if _couverture:
		_couverture.visible = true
	if _drap:
		_drap.visible = false
	if lune:
		lune.light_energy = _lune_energie
		lune.light_volumetric_fog_energy = _lune_brouillard
	for i in _mobile.size():
		_mobile[i].global_transform = _mobile_avant[i]
	if ombre:
		ombre.visible = true
		ombre.debloquer_commandes()
		ombre.set_physics_process(true)
	if _hud:
		_hud.set(&"visible", true)
	Son.ambiance(&"chambre_nuit", volume_ambiance, 2.0)
	Son.musique(&"chambre", volume_musique, 3.0)
	camera_jeu.make_current()
	finished.emit()
	var t := create_tween().set_parallel(true)
	for n in [_titre, _sous_titre, _passer]:
		t.tween_property(n, "modulate:a", 0.0, 0.3)
	t.tween_property(self, "_ouverture_bandes", 0.0, 0.4)
	t.tween_property(_voile, "color:a", 0.0, 0.8)
	t.chain().tween_callback(queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if _fini or attend or _t < 0.4:
		return
	if event.is_action_pressed(&"jump") or event.is_action_pressed(&"interact") \
			or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		skipped.emit()
		_voile.color = Color(0, 0, 0, 1)
		_terminer()


func _exit_tree() -> void:
	_figer(false)
	if _env:
		_env.tonemap_exposure = _exposition
	_lisser_la_brume(true)


## Attend `s` secondes réelles ; faux si le prologue a été passé entre-temps.
func _attendre(s: float) -> bool:
	await get_tree().create_timer(s, true, false, true).timeout
	return not _fini


# --- Tempête : vitre, éclair, mobile ------------------------------------------------

func _preparer_vitre() -> void:
	_tempete = ShaderMaterial.new()
	_tempete.shader = TEMPETE
	_tempete.set_shader_parameter(&"pluie", 0.7)
	_vitre = get_parent().find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	if _vitre:
		_vitre_avant = _vitre.material_override
		_vitre_place = _vitre.global_transform
		_vitre.material_override = _tempete


## Deux battants à la place de la croisée du décor : fermés, ils ont son allure. La nuit,
## peinte sur la vitre, recule derrière eux ; il n'y a plus de verre, donc plus de gouttes.
func _ouvrir_la_fenetre() -> void:
	if _vitre == null or not _battants.is_empty():
		return
	var bois: Material
	for nom: String in ["SET_Fenetre_Cadre_Montant", "SET_Fenetre_Cadre_Traverse"]:
		var o := get_parent().find_child(nom, true, false) as MeshInstance3D
		if o:
			bois = o.get_active_material(0)
			o.visible = false
			_caches.append(o)
	var verre := StandardMaterial3D.new()
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.albedo_color = Color(0.6, 0.68, 0.85, 0.1)
	verre.roughness = 0.08
	var haut := 1.14
	for cote: float in [-1.0, 1.0]:
		var gond := Node3D.new()
		gond.name = "Battant"
		add_child(gond)
		gond.global_position = FENETRE + Vector3(BATTANT * cote, 0.0, 0.03)
		# [largeur, hauteur, épaisseur, à quelle distance du gond, à quelle hauteur]
		for b: Array in [[0.03, haut, 0.05, 0.015, 0.0], [0.03, haut, 0.06, BATTANT - 0.015, 0.0],
				[BATTANT, 0.035, 0.05, BATTANT * 0.5, haut * 0.5 - 0.0175], [BATTANT, 0.035, 0.05, BATTANT * 0.5, 0.0175 - haut * 0.5],
				[BATTANT, 0.04, 0.045, BATTANT * 0.5, 0.0], [BATTANT, haut, 0.004, BATTANT * 0.5, 0.0]]:
			var m := MeshInstance3D.new()
			var boite := BoxMesh.new()
			boite.size = Vector3(b[0], b[1], b[2])
			m.mesh = boite
			m.position = Vector3(-cote * float(b[3]), b[4], 0.0)
			m.layers = _vitre.layers
			var est_verre: bool = b[2] < 0.01
			m.material_override = verre if est_verre else bois
			if est_verre:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gond.add_child(m)
		_battants.append(gond)
	_vitre.global_transform = Transform3D(_vitre_place.basis.scaled(Vector3(1.6, 1.6, 1.0)), _vitre_place.origin + Vector3(-0.15, 0.0, -0.35))
	_tempete.set_shader_parameter(&"pluie", 0.0)
	# Le blanc de l'éclair retombe un peu : on les voit claquer.
	var t := _tw()
	t.tween_interval(0.2)
	t.tween_callback(func() -> void: Son.jouer(&"placard", FENETRE, 0.0, 0.0))
	t.tween_property(self, "_ouverte", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## De la pièce à la lune de la tempête, par le milieu de la fenêtre.
func _tracer_le_chemin() -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.02
	c.add_point(Vector3(1.3, 1.2, -3.1), Vector3.ZERO, Vector3(0.12, 0.08, -0.3))
	c.add_point(Vector3(1.57, 1.45, -4.02), Vector3(-0.05, -0.04, 0.25), Vector3(0.03, 0.05, -0.1))
	c.add_point(Vector3(1.75, 1.75, -4.33), Vector3(-0.08, -0.12, 0.08))
	return c


## Le vent fait battre la fenêtre ouverte.
func _battre() -> void:
	for i in _battants.size():
		var cote := -1.0 if i == 0 else 1.0
		var bat := 0.07 * _vent * _ouverte * sin(_temps * 9.0 + 1.7 * i)
		_battants[i].rotation.y = cote * (GRANDE_OUVERTE * _ouverte + bat)


## Le mobile au-dessus du lit : tourne autour de son fil (vent qui ne vient
## de nulle part).
func _preparer_mobile() -> void:
	var boite := AABB()
	var premier := true
	for n in get_parent().find_children("SET_Mobile*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		_mobile.append(m)
		_mobile_avant.append(m.global_transform)
		var b := m.global_transform * m.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	_mobile_pivot = Vector3(boite.get_center().x, boite.end.y, boite.get_center().z)


func _creer_eclair() -> void:
	_eclair = DirectionalLight3D.new()
	_eclair.name = "Eclair"
	_eclair.light_color = COULEUR_ECLAIR
	_eclair.light_energy = 0.0
	_eclair.shadow_enabled = true
	_eclair.shadow_blur = 0.5
	_eclair.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_eclair.directional_shadow_max_distance = 9.0
	_eclair.light_volumetric_fog_energy = 2.5
	add_child(_eclair)
	if lune:
		_eclair.global_transform = lune.global_transform
		_eclair.light_cull_mask = lune.light_cull_mask
	else:
		_eclair.look_at_from_position(Vector3(1.55, 3.0, -6.0), Vector3(0.8, 0.5, -2.5))


## Lueur brève (éclair lointain) : monte d'un coup, retombe un peu moins vite.
func _lueur(energie: float, duree: float) -> void:
	var t := _tw()
	t.tween_property(_eclair, "light_energy", energie, duree * 0.3)
	t.tween_property(_eclair, "light_energy", 0.0, duree).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _flash_vitre(force: float, duree: float) -> void:
	var t := _tw()
	t.tween_method(func(x: float): _tempete.set_shader_parameter(&"eclair", x), GraphicsConfig.eclair(force), 0.0, duree) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Grand éclair dans la vitre : trait de foudre et blanc.
func _foudre_vitre() -> void:
	_tempete.set_shader_parameter(&"graine", randf() * 10.0)
	var t := _tw().set_parallel(true)
	t.tween_method(func(x: float): _tempete.set_shader_parameter(&"trait", x), 1.0, 0.0, 0.9) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_method(func(x: float): _tempete.set_shader_parameter(&"eclair", x), GraphicsConfig.eclair(1.0), 0.0, 1.2) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Flash blanc à l'écran et surexposition, qui retombent.
func _flash(force: float) -> void:
	_voile.color = Color(1, 1, 1, GraphicsConfig.eclair(force))
	var t := _tw().set_parallel(true)
	t.tween_property(_voile, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if _env:
		_env.tonemap_exposure = _exposition * (1.0 + GraphicsConfig.eclair(2.0))
		t.tween_property(_env, "tonemap_exposure", _exposition, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Pendant l'arrachement, la lumière de la tempête vacille et reste.
func _rester_eclaire(duree: float) -> void:
	var t := _tw()
	_tw_eclair = t
	t.tween_property(_eclair, "light_energy", 1.8, 0.25)
	for k in 8:
		t.tween_property(_eclair, "light_energy", 1.5 + GraphicsConfig.eclair(randf_range(-0.7, 1.1)), 0.07)
		t.tween_property(_eclair, "light_energy", 1.5 + GraphicsConfig.eclair(randf_range(-0.5, 0.3)), 0.16)
	t.tween_property(_eclair, "light_energy", 0.25, maxf(duree - 2.1, 0.3))


# --- La tempête dans la pièce ----------------------------------------------------------

## Les objets décollent : des copies, que l'on fait tourner ; les vrais, cachés, gardent
## leur place et leurs collisions. Les livres sortent par-dessus la tête du lit.
func _lacher_la_piece() -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 7
	var lots := Array(VOLANTS).duplicate()
	for m in get_parent().find_children("SET_Biblio_Livre_*", "MeshInstance3D", true, false):
		if String(m.name).get_slice("_", 3).to_int() >= 2:
			lots.append(String(m.name))
	for lot: String in lots:
		var pieces: Array[Array] = []
		var boite := AABB()
		for nom in lot.split(" "):
			var o := get_parent().find_child(nom, true, false) as MeshInstance3D
			if o == null or not o.is_visible_in_tree():
				continue
			var n := MeshInstance3D.new()
			n.mesh = o.mesh
			n.material_override = o.material_override
			for s in o.get_surface_override_material_count():
				n.set_surface_override_material(s, o.get_surface_override_material(s))
			n.layers = o.layers
			n.cast_shadow = o.cast_shadow
			n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(n)
			n.global_transform = o.global_transform
			var b := o.global_transform * o.get_aabb()
			boite = b if pieces.is_empty() else boite.merge(b)
			pieces.append([n, o.global_transform])
			o.visible = false
			_caches.append(o)
		if pieces.is_empty():
			continue
		var chez := boite.get_center()
		var livre := lot.begins_with("SET_Biblio")
		var via := chez + Vector3(0.0, 0.7, 0.0)
		if livre:
			via = Vector3(chez.x + 0.5, 2.2, -3.25)
		elif chez.x < 0.1:
			via = chez + Vector3(0.7, 0.2, 0.0)
		_volants.append({"pieces": pieces, "chez": chez, "via": via, "gros": boite.size.length() * 0.5,
			"retard": hasard.randf_range(0.15, 0.7) if livre else hasard.randf_range(0.0, 0.5),
			"angle": atan2(chez.z + 1.9, chez.x - 2.5) - hasard.randf_range(-0.3, 0.9),
			"rayon": hasard.randf_range(0.72, 1.0), "haut": hasard.randf_range(-0.95, 0.95),
			"vitesse": -hasard.randf_range(1.5, 2.6), "axe": Vector3(hasard.randfn(), hasard.randfn(), hasard.randfn()).normalized(),
			"toupie": hasard.randf_range(1.5, 5.0), "tour": 0.0})
	for nom: String in ["SET_Rideau_G", "SET_Rideau_D"]:
		var r := get_parent().find_child(nom, true, false) as MeshInstance3D
		if r == null:
			continue
		for s in r.mesh.get_surface_count():
			var avant := r.get_active_material(s) as BaseMaterial3D
			if avant == null:
				continue
			var mat := ShaderMaterial.new()
			mat.shader = RIDEAU
			mat.set_shader_parameter(&"couleur", avant.albedo_texture)
			mat.set_shader_parameter(&"teinte", avant.albedo_color)
			mat.set_shader_parameter(&"relief", avant.normal_texture)
			mat.set_shader_parameter(&"grain", avant.roughness_texture)
			mat.set_shader_parameter(&"rugosite", avant.roughness)
			mat.set_shader_parameter(&"echelle_uv", avant.uv1_scale)
			_rideaux_avant.append([r, s, r.get_surface_override_material(s)])
			r.set_surface_override_material(s, mat)
			_rideaux.append(mat)


## Ce qui vole fait de l'ombre, ou non : sur le mur et sur l'enfant, elles brouilleraient tout.
func _ombres_du_vent(oui: bool) -> void:
	for v in _volants:
		for q: Array in v["pieces"]:
			(q[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tout est à sa place : les vrais objets reviennent.
func _ranger_la_piece() -> void:
	for v in _volants:
		for q: Array in v["pieces"]:
			(q[0] as Node).queue_free()
	_volants.clear()
	for o in _caches:
		o.visible = true
	_caches.clear()
	for q in _rideaux_avant:
		(q[0] as MeshInstance3D).set_surface_override_material(q[1], q[2])
	_rideaux_avant.clear()
	_rideaux.clear()
	for b in _battants:
		b.queue_free()
	_battants.clear()
	if _vitre:
		_vitre.global_transform = _vitre_place
		_tempete.set_shader_parameter(&"pluie", 0.7)


## Le tourbillon, à chaque image : chacun quitte sa place à son heure, tourne, et y retourne.
func _faire_voler(delta: float) -> void:
	_battre()
	_partir()
	for mat in _rideaux:
		mat.set_shader_parameter(&"vent", _vent)
		mat.set_shader_parameter(&"temps", _temps)
	var centre := Vector3(2.5, 1.35, -1.9).lerp(Vector3(1.9, 1.5, -3.0), _aspire)
	var serre := lerpf(1.0, 0.45, _aspire)
	for v in _volants:
		var k := smoothstep(0.0, 1.0, clampf(_envol * 1.7 - float(v["retard"]), 0.0, 1.0))
		if k > 0.0:
			v["angle"] = float(v["angle"]) + float(v["vitesse"]) * _force_vent * delta
			v["tour"] = float(v["tour"]) + float(v["toupie"]) * _force_vent * delta
		var a: float = v["angle"]
		var r: float = float(v["rayon"]) * serre
		var la := centre + Vector3(cos(a) * 1.35 * r, float(v["haut"]) * serre + 0.14 * sin(a * 2.0 + float(v["toupie"])), sin(a) * 1.4 * r)
		la = _hors_du_champ(la, v["gros"]).clamp(Vector3(0.35, 0.2, -3.55), Vector3(4.7, 2.5, -0.15))
		var chez: Vector3 = v["chez"]
		var p := chez.lerp(v["via"], k).lerp((v["via"] as Vector3).lerp(la, k), k)
		var tourne := Basis(Quaternion.IDENTITY.slerp(Quaternion(v["axe"], fposmod(v["tour"], TAU)), k))
		for q: Array in v["pieces"]:
			(q[0] as Node3D).global_transform = Transform3D(tourne, p) * Transform3D(Basis(), -chez) * (q[1] as Transform3D)


## Ce qu'on doit voir : l'œil de la caméra, puis ce qu'elle vise, elle et lui.
func _degager_la_vue(delta: float) -> void:
	var vise := _c0.lerp(_c1, _tc)
	var voir := PackedVector3Array([_cam.global_position, vise, vise, vise])
	if is_instance_valid(_corps_esprit):
		voir[2] = _corps_esprit.global_position + Vector3.UP * 0.6
	if _enfant.visible:
		voir[3] = _enfant.global_transform * Vector3(0.0, 0.7, 0.0)
	# D'un plan à l'autre, tout de suite ; sinon en douceur, les objets ne sautent pas.
	var k := 1.0 if _couloir_net else 1.0 - exp(-5.0 * delta)
	_couloir_net = false
	for i in 4:
		_couloir[i] = _couloir[i].lerp(voir[i], k)


## Écarte ce qui passerait devant ce qu'on regarde : le tourbillon s'ouvre autour.
func _hors_du_champ(p: Vector3, gros: float) -> Vector3:
	var libre := 0.34 + gros
	for oeil in ([_couloir[0]] if _oeil_prevu == Vector3.INF else [_couloir[0], _oeil_prevu]):
		for i in range(1, 4):
			var axe := _couloir[i] - (oeil as Vector3)
			var long := axe.length()
			if long < 0.01:
				continue
			axe /= long
			var s := (p - (oeil as Vector3)).dot(axe)
			if s < -0.4 or s > long + 0.4:
				continue
			var c := (oeil as Vector3) + axe * s
			var d := (p - c).length()
			if d < libre * 1.7:
				p = c + ((p - c) / d if d > 0.001 else Vector3.UP) * lerpf(libre, libre * 1.7, d / (libre * 1.7))
	return p


# --- Le lien, et l'éclair qui le tranche -----------------------------------------------

## L'encre entre ses pieds et ceux de l'enfant ; et, tant qu'elle est au mur, celle qui l'y colle.
func _tracer_les_fils() -> void:
	if _fils == null:
		_fils = MeshInstance3D.new()
		_fils.name = "Lien"
		_fils.mesh = ImmediateMesh.new()
		_fils.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = ENCRE
		mat.set_shader_parameter(&"ripple", 0.0)
		_matifier(mat)
		_fils.material_override = mat
		add_child(_fils)
		_fils.global_transform = Transform3D.IDENTITY
	var m := _fils.mesh as ImmediateMesh
	m.clear_surfaces()
	if _lien > 0.01 and _lien_coupe < 1.0:
		var bouts := _bouts_du_lien()
		for i in 2:
			_fil(m, bouts[i * 2], bouts[i * 2 + 1], 0.05 * _lien, 0.017 * _lien, _lien_coupe, float(i) * 2.4)
	if _tranchee and _boule < 1.0:
		_tracer_les_mains(m)
	if _mur_rompu < 1.0 and is_instance_valid(_corps_esprit):
		for q in _attaches:
			var os := _squelette.global_transform * _squelette.get_bone_global_pose(_squelette.find_bone(q[1])).origin
			_fil(m, q[0], os, 0.06, 0.016, _mur_rompu, (q[0] as Vector3).y * 9.0)


## Les deux fils : [son pied à elle, son pied à lui] pour chaque côté.
func _bouts_du_lien() -> PackedVector3Array:
	var r := PackedVector3Array()
	for c: String in ["L", "R"]:
		if is_instance_valid(_corps_esprit):
			r.append(_squelette.global_transform * _squelette.get_bone_global_pose(_squelette.find_bone("Foot_" + c)).origin)
		else:
			r.append(_ombre_au_mur(0.05) + Vector3(0.0, 0.0, 0.08 if c == "L" else -0.08))
		r.append(_enfant.pied_dans_le_monde(c))
	return r


## Un fil d'encre tendu de `a` à `b`, épais aux deux bouts, fin au milieu ; `coupe` : il a
## lâché au milieu, et chaque moitié rentre chez elle.
func _fil(m: ImmediateMesh, a: Vector3, b: Vector3, gros: float, fin: float, coupe: float, graine: float) -> void:
	if a.distance_to(b) < 0.03:
		return
	var axe := (b - a).normalized()
	var x := axe.cross(Vector3.UP if absf(axe.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := axe.cross(x)
	var moities := [[0.0, 1.0]] if coupe <= 0.0 else [[0.0, 0.5 * (1.0 - coupe)], [1.0, 1.0 - 0.5 * (1.0 - coupe)]]
	for part: Array in moities:
		var anneaux: Array[PackedVector3Array] = []
		for i in 15:
			var f := i / 14.0
			var u := lerpf(part[0], part[1], f)
			var tremble := sin(PI * u) * (0.012 * sin(_temps * 23.0 + u * 9.0 + graine) + 0.05 * sin(graine + u * 3.0) + 0.16 * coupe * f * sin(_t * 30.0 + graine))
			var c := a.lerp(b, u) + y * tremble + x * tremble * 0.6
			var r := lerpf(fin, gros, pow(absf(2.0 * u - 1.0), 2.6))
			if coupe > 0.0:
				r *= 1.0 - 0.85 * f * f
			var ronde := PackedVector3Array()
			for k in 7:
				var t := TAU * k / 6.0
				ronde.append(c)
				ronde.append((x * cos(t) + y * sin(t)) * r)
			anneaux.append(ronde)
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 14:
			for k in 7:
				for j in 2:
					var ronde := anneaux[i + j]
					m.surface_set_normal(ronde[k * 2 + 1].normalized())
					m.surface_add_vertex(ronde[k * 2] + ronde[k * 2 + 1])
		m.surface_end()


## Tout s'arrête (ou repart) : la pièce, la tempête, les bruits. Seule la caméra bouge encore.
func _figer(oui: bool) -> void:
	if oui == _fige:
		return
	_fige = oui
	Engine.time_scale = 0.012 if oui else 1.0
	if _tw_eclair and _tw_eclair.is_valid():
		if oui:
			_tw_eclair.pause()
		else:
			_tw_eclair.play()
	if oui:
		_eclair.light_energy = 2.6
		for nom: StringName in [&"Ambiance", &"Effets"]:
			var i := AudioServer.get_bus_index(nom)
			if i >= 0 and not AudioServer.is_bus_mute(i):
				AudioServer.set_bus_mute(i, true)
				_muets.append(i)
	else:
		_rendre_le_son()


func _rendre_le_son() -> void:
	for i in _muets:
		AudioServer.set_bus_mute(i, false)
	_muets.clear()


## L'éclair tranche : l'image en noir et blanc, un trait de foudre en travers du lien,
## qui lâche. Un seul éclat, puis la couleur revient (pas de clignotement).
func _trancher() -> void:
	_rendre_le_son()
	Son.jouer(&"tonnerre", null, 2.0, 0.0)
	Son.jouer(&"separation", null, 0.0, 0.0)
	var bouts := _bouts_du_lien()
	var a := _cam.unproject_position((bouts[0] + bouts[2]) * 0.5)
	var b := _cam.unproject_position((bouts[1] + bouts[3]) * 0.5)
	var taille := get_viewport().get_visible_rect().size
	var sens := (b - a).normalized().orthogonal().rotated(0.35)
	var milieu := (a + b) * 0.5
	# Le trait passe en travers de ses bras, tendus au-dessus du lien, et du lien ensuite.
	_couper_les_bras()
	var bras := _cam.unproject_position((_coupe_ici[0] + _coupe_ici[1]) * 0.5)
	var le_long := _cam.unproject_position(_main_tenue) - bras
	if le_long.length() > taille.y * 0.05:
		sens = le_long.normalized().orthogonal().rotated(-0.28)
		milieu = bras
	_coupure.set_shader_parameter(&"milieu", milieu / taille)
	_coupure.set_shader_parameter(&"sens", sens if sens.y > 0.0 else -sens)
	_coupure.set_shader_parameter(&"rapport", taille.x / taille.y)
	_coupure.set_shader_parameter(&"force", 1.0)
	_coupure.set_shader_parameter(&"negatif", 1.0)
	_ecran_coupe.visible = true
	var regle := func(x: float, nom: StringName) -> void: _coupure.set_shader_parameter(nom, x)
	var t := _tw()
	t.tween_method(regle.bind(&"lame"), 0.0, 1.0, 0.07)
	t.parallel().tween_method(regle.bind(&"epais"), 0.02, 0.05, 0.07)
	t.tween_interval(0.05)
	t.tween_callback(func(): _coupure.set_shader_parameter(&"negatif", 0.0))
	t.tween_method(regle.bind(&"epais"), 0.05, 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_method(regle.bind(&"force"), 1.0, 0.0, 0.3).set_delay(0.18)
	t.tween_callback(func(): _ecran_coupe.visible = false)
	_tw().tween_property(self, "_lien_coupe", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.12)
	_perdre_des_gouttes((bouts[0] + bouts[1] + bouts[2] + bouts[3]) * 0.25, 14)
	_perdre_des_gouttes((_coupe_ici[0] + _coupe_ici[1]) * 0.5, 16, 1.7)


## Ses bras sont tranchés au milieu, comme du slime : les mains restent sur celle de l'enfant.
func _couper_les_bras() -> void:
	for i in 2:
		var epaule := _epaule("L" if i == 0 else "R")
		_coupe_ici[i] = _main_tenue.lerp(epaule, 0.5)
		_coupe_axe[i] = (epaule - _main_tenue).normalized()
		_coupe_long = _main_tenue.distance_to(epaule) * 0.5
	_detacher_les_mains()
	_tranchee = true
	_tween(self, "_recul", 0.12, 0.3)


func _epaule(c: String) -> Vector3:
	return _squelette.global_transform * _squelette.get_bone_global_pose(_squelette.find_bone("UpperArm_" + c)).origin


## Ses deux moignons : ils se rétractent, puis suivent sa pose. Les mains repoussent (`_repousse`).
func _tenir_les_moignons() -> void:
	var vers_os := _squelette.global_transform.affine_inverse()
	for i in 2:
		var c := "L" if i == 0 else "R"
		var s := -1.0 if i == 0 else 1.0
		_squelette.set_bone_pose_scale(_squelette.find_bone("Hand_" + c), Vector3.ONE * lerpf(0.16, 1.0, _repousse[i]))
		if _prise > 0.01:
			var epaule := _epaule(c)
			var but := _coupe_ici[i].lerp(epaule - _coupe_axe[i] * 0.13, _recul)
			_esprit.call(&"mener_la_main", c, vers_os * but, vers_os.basis * (_corps_esprit.global_basis * Vector3(0.9 * s, -0.4, 0.2)), clampf(_prise, 0.0, 1.0))
		elif _tenait:
			_esprit.call(&"lacher_la_main", c)
	_tenait = _prise > 0.01


## Ses vraies mains restent serrées sur la sienne : le même modèle, réduit à elles.
func _detacher_les_mains() -> void:
	_mains = MODELE_ESPRIT.instantiate() as Node3D
	_mains.name = "MainsTranchees"
	add_child(_mains)
	var modele := _esprit.get_node("Model") as Node3D
	_mains.global_transform = modele.global_transform
	for m: MeshInstance3D in _mains.find_children("*", "MeshInstance3D", true, false):
		m.visible = m.name == &"Spirit_Body"
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.visible:
			m.material_override = (modele.find_child("Spirit_Body", true, false) as MeshInstance3D).material_override
	var os := _mains.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	var main := {}
	for c: String in ["L", "R"]:
		main[c] = _squelette.get_bone_global_pose(_squelette.find_bone("Hand_" + c))
		_poignets["LR".find(c)] = _squelette.global_transform * (main[c] as Transform3D).origin - _main_tenue
	# Tout le reste du corps tient dans un point, à l'intérieur du poignet.
	for i in os.get_bone_count():
		var nom := os.get_bone_name(i)
		var c := "R" if nom.ends_with("_R") and nom.contains("arm") or nom == "UpperArm_R" else "L"
		os.set_bone_global_pose(i, main[nom.right(1)] if nom.begins_with("Hand_") else Transform3D(Basis.from_scale(Vector3.ONE * 0.01), (main[c] as Transform3D).origin))
	_mains_base = Transform3D(Basis(), -_main_tenue) * _mains.global_transform


## Les mains suivent celle de l'enfant ; ce qui leur reste de bras se rétracte et goutte.
func _tracer_les_mains(m: ImmediateMesh) -> void:
	var fond := 1.0 - clampf(_boule, 0.0, 1.0)
	var r := clampf(_recul, 0.0, 1.0)
	_mains.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(fond, 0.001)), _main_tenue) * _mains_base
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var axe := _coupe_axe[i]
		var cote := axe.cross(Vector3.UP).normalized()
		var long := maxf(lerpf(_coupe_long * 0.97 - _poignets[i].length(), 0.15 + 0.05 * i, r), 0.05) * maxf(fond, 0.1)
		var points := PackedVector3Array()
		var rayons := PackedFloat32Array()
		for k in 30:
			var u := k / 29.0
			var d := long * u
			var mou := u * u * r
			points.append(_main_tenue + _poignets[i] * fond + cote * mou * (0.03 * s + 0.025 * sin(_temps * 9.0 + u * 5.0 + s)) + axe * d * (1.0 - 0.45 * mou)
					+ Vector3.DOWN * mou * (0.1 + 0.02 * sin(_temps * 7.0 + s * 2.0)))
			# Net juste après la coupure, un bout rond ; puis une coulure et sa goutte.
			var net := lerpf(0.026, 0.022, u) if d < long - 0.024 else 0.024 * sqrt(maxf(1.0 - pow((d - long + 0.024) / 0.024, 2.0), 0.0))
			var coule := lerpf(0.024, 0.0035, pow(u, 0.6)) + 0.009 * exp(-pow((u - 0.9) / 0.055, 2.0))
			rayons.append(lerpf(net, coule if k < 29 else 0.0, r) * fond)
		if fond > 0.02:
			_boudin(m, points, rayons)
		if _filets < 1.0 and is_instance_valid(_corps_esprit):
			var bout := _squelette.global_transform * _squelette.get_bone_global_pose(_squelette.find_bone("Hand_" + ("L" if i == 0 else "R"))).origin
			_boule_d_encre(m, bout, 0.03, _coupe_axe[i])
			for g in 2:
				_filet(m, points[27] + Vector3.UP * (0.005 - 0.01 * g), bout + Vector3.UP * (0.005 - 0.01 * g), g + 2 * i)


## Un fil gluant entre les deux bouts d'un bras : il pend, s'amincit en s'étirant, porte une
## perle, et lâche en son milieu (`_filets`).
func _filet(m: ImmediateMesh, a: Vector3, b: Vector3, graine: int) -> void:
	var tendu := smoothstep(0.02, 0.5, a.distance_to(b))
	var fin := lerpf(0.02, 0.0045 + 0.002 * (graine % 3), tendu)
	var perle := 0.32 + 0.17 * (graine % 3)
	var pend := (0.02 + 0.035 * (graine % 3)) * tendu
	var reste := 0.42 * pow(1.0 - _filets, 2.0)
	for bout: Array in ([[0.0, 1.0]] if _filets <= 0.0 else [[0.0, reste], [1.0, 1.0 - reste * 0.8]]):
		var points := PackedVector3Array()
		var rayons := PackedFloat32Array()
		for k in 20:
			var f := k / 19.0
			var u := lerpf(bout[0], bout[1], f)
			points.append(a.lerp(b, u) + Vector3.DOWN * pend * sin(PI * u) * (1.0 + 2.0 * _filets))
			var r := lerpf(fin, 0.03, pow(absf(2.0 * u - 1.0), 3.5)) + 0.009 * tendu * exp(-pow((u - perle) / 0.05, 2.0))
			if _filets > 0.0:
				r = maxf(r * (1.0 - 0.5 * f), 0.011 * sqrt(maxf(1.0 - pow((f - 0.9) / 0.1, 2.0), 0.0)))
			rayons.append(r)
		if points[0].distance_to(points[19]) > 0.002:
			_boudin(m, points, rayons)


## Le bout d'un moignon : rond, pas une pointe.
func _boule_d_encre(m: ImmediateMesh, ou: Vector3, rayon: float, axe: Vector3) -> void:
	var points := PackedVector3Array()
	var rayons := PackedFloat32Array()
	for k in 18:
		var x := cos(PI * k / 17.0)
		points.append(ou - axe * rayon * x)
		rayons.append(rayon * sqrt(maxf(1.0 - x * x, 0.0)))
	_boudin(m, points, rayons)


## Un tube d'encre qui suit `points` ; `rayons` lui donne sa forme.
func _boudin(m: ImmediateMesh, points: PackedVector3Array, rayons: PackedFloat32Array) -> void:
	var n := points.size()
	var ronds: Array[Array] = []
	for i in n:
		var avant := maxi(i - 1, 0)
		var apres := mini(i + 1, n - 1)
		var axe := points[apres] - points[avant]
		var pas := maxf(axe.length(), 1e-4)
		axe /= pas
		var x := axe.cross(Vector3.UP if absf(axe.y) < 0.9 else Vector3.RIGHT).normalized()
		ronds.append([x, axe.cross(x), axe * clampf((rayons[apres] - rayons[avant]) / pas, -4.0, 4.0)])
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n - 1:
		for k in 17:
			var t := TAU * k / 16.0
			for j in 2:
				var r := ronds[i + j]
				var dehors: Vector3 = (r[0] as Vector3) * cos(t) + (r[1] as Vector3) * sin(t)
				m.surface_set_normal((dehors - (r[2] as Vector3)).normalized())
				m.surface_add_vertex(points[i + j] + dehors * rayons[i + j])
	m.surface_end()


# --- Ses morceaux -----------------------------------------------------------------------

## Les mêmes gouttes que dans le jeu (Morceau), sans leur vie.
func _creer_les_morceaux() -> void:
	for i in MORCEAUX:
		var g := Morceau.allure(0.035)
		g.scale = Vector3.ONE * 0.001
		# Encre mate, comme elle : sous l'éclair, celle du jeu fait bille de verre.
		var encre := (g.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		_matifier(encre)
		encre.set_shader_parameter(&"rim_power", 4.0)
		for oeil: Node3D in g.get_child(0).get_children():
			oeil.scale = Vector3(1.7, 2.6, 1.0)
		add_child(g)
		_morceaux.append(g)


func _montrer_les_morceaux(oui: bool) -> void:
	for g in _morceaux:
		g.visible = oui


## D'abord autour de la main qu'ils ne tiennent plus ; ensuite, l'un après l'autre, sous la
## porte. Le dernier se retourne.
func _animer_les_morceaux() -> void:
	for i in _morceaux.size():
		var g := _morceaux[i]
		var goutte := g.get_child(0) as Node3D
		var souffle := 0.07 * sin(_temps * 8.0 + i * 1.9)
		if _fuite < 0.0:
			var place: Vector3 = [Vector3(0.0, 0.05, 0.09), Vector3(0.05, -0.045, 0.02), Vector3(-0.03, 0.03, -0.05), Vector3(0.0, -0.03, -0.13)][i]
			g.global_position = _main_tenue + place * _boule + Vector3(0.0, 0.012 * sin(_temps * 5.0 + i * 2.0) - 0.035, 0.0) \
					+ Vector3(0.35 + 0.1 * i, -0.25 + 0.12 * i, -0.75) * _balaye * _balaye
			var oeil := _cam.global_position - g.global_position
			g.rotation = Vector3(0.0, atan2(-oeil.x, -oeil.z) + 0.5 * sin(_temps * 3.0 + i * 2.4), 0.0)
			g.scale = Vector3.ONE * maxf(_boule * (0.85 + 0.12 * i), 0.001)
			goutte.scale = Vector3(1.0 + souffle, 1.0 - souffle, 1.0 + souffle)
			continue
		var x: float = [2.5, 2.74, 2.62, 2.57][i]
		var part: float = [0.0, 0.14, 0.3, 0.42][i]
		var u := clampf((_fuite - part) / 0.5, 0.0, 1.0)
		var z := lerpf(-3.25, -4.25, u)
		var tour := 0.25 * sin(_fuite * 9.0 + i)
		var vite := 1.0 if u > 0.0 and u < 1.0 else 0.0
		if i == MORCEAUX - 1:
			# Elle s'arrête au seuil, regarde derrière elle, et file.
			var va := smoothstep(0.0, 0.4, _fuite - part)
			var part2 := smoothstep(0.0, 0.22, _fuite - 1.35)
			z = lerpf(lerpf(-3.25, -3.8, va), -4.25, part2)
			tour = -PI * 0.87 * smoothstep(0.42, 0.55, _fuite - part) * (1.0 - smoothstep(1.24, 1.36, _fuite))
			vite = 1.0 if (va > 0.0 and va < 1.0) or part2 > 0.0 else 0.0
		var bas := smoothstep(-3.86, -3.98, z)
		g.global_position = Vector3(x + 0.02 * sin(_fuite * 14.0 + i * 2.0) * vite, 0.0, z)
		g.rotation = Vector3(0.0, tour, 0.0)
		g.scale = Vector3.ONE
		goutte.scale = Vector3(1.0 + 0.45 * bas + souffle * 0.5, lerpf(0.78 - 0.15 * vite, 0.24, bas) - souffle * (1.0 - bas), 1.0 + 0.4 * vite)
		goutte.position.y = 0.035 * goutte.scale.y
	if _fuite >= 0.0:
		_fuite += get_process_delta_time()


# --- L'ombre qui se sépare -----------------------------------------------------

## Esprit d'encre animé (même animateur que celui du joueur) porté par un
## corps sans collision, mené par script (`_bouger`).
func _creer_esprit() -> void:
	# Le corps porte `echelle` comme l'ombre du jeu : l'animateur en tire la
	# longueur des foulées.
	var script := GDScript.new()
	script.source_code = "extends CharacterBody3D\nvar echelle := 1.0\n"
	script.reload()
	_corps_esprit = CharacterBody3D.new()
	_corps_esprit.set_script(script)
	_corps_esprit.name = "OmbreQuiSeSepare"
	_corps_esprit.collision_layer = 0
	_corps_esprit.collision_mask = 0
	_taille = taille_esprit
	_corps_esprit.set(&"echelle", _taille)
	_esprit = Node3D.new()
	_esprit.name = "Spirit"
	_esprit.set_script(ANIMATEUR_ESPRIT)
	var modele := MODELE_ESPRIT.instantiate()
	modele.name = "Model"
	_esprit.add_child(modele)
	_esprit.scale = Vector3.ONE * _taille
	_corps_esprit.add_child(_esprit)
	add_child(_corps_esprit)
	# Encre mate : sous l'éclair, la version brillante du jeu fait plastique.
	for m in _esprit.find_children("*", "MeshInstance3D", true, false):
		var mat := (m as MeshInstance3D).material_override as ShaderMaterial
		if mat and not _encre.has(mat):
			_encre.append(mat)
			_matifier(mat)
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_squelette = _esprit.find_children("*", "Skeleton3D", true, false).front()
	# À plat sur le mur, à la place de l'ombre de l'enfant ; puis elle prend du volume.
	var gros := _grandeur_au_mur()
	_corps_esprit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_corps_esprit.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2.0),
			_ombre_au_mur(0.8) - Vector3.UP * 0.8 * EnfantEndormi.TAILLE * gros)
	_esprit.scale = Vector3(gros, gros, 0.03) * _taille
	# Tirée, retenue, tirée encore : l'élastique, puis elle a son vrai volume.
	var t := _tw()
	t.tween_property(_esprit, "scale", Vector3(gros * 0.94, gros * 0.96, 1.7) * _taille, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_esprit, "scale", Vector3(gros * 1.04, gros, 0.65) * _taille, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_esprit, "scale", Vector3(gros * 0.88, gros * 0.95, 2.1) * _taille, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(_esprit, "scale", Vector3.ONE * _taille, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_esprit.call(&"jouer_poses", ARRACHE)
	for q: Array in [["Head", 0.8, 0.0], ["Forearm_L", 0.55, 0.2], ["Forearm_R", 0.55, -0.2], ["Spine", 0.45, 0.06], ["Hips", 0.32, -0.06], ["Shin_L", 0.15, 0.1], ["Shin_R", 0.15, -0.1]]:
		_attaches.append([_ombre_au_mur(q[1]) + Vector3(-0.01, 0.0, float(q[2]) * gros), q[0]])
	_preparer_le_feu()
	_mouv = Mouv.MUR
	_cible_base = _corps_esprit.global_basis
	_vitesse = Vector3.ZERO
	_yeux(&"peur", 0.0)
	_yeux_mur.queue_free()


func _matifier(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter(&"rugosite", 0.75)
	mat.set_shader_parameter(&"speculaire", 0.15)
	mat.set_shader_parameter(&"rim_strength", 0.9)


## Debout, tournée vers `point` (depuis `depuis`).
func _face_a(point: Vector3, depuis: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(-(point.x - depuis.x), -(point.z - depuis.z)))


## Un saut en cloche jusqu'à `sol`, en se tournant vers l'enfant (ou vers le lit).
func _sauter(sol: Vector3, duree: float) -> void:
	var depart := _corps_esprit.global_position
	var g := 9.0
	_corps_esprit.set_meta(&"au_sol", false)
	_vitesse = Vector3((sol.x - depart.x) / duree,
			(sol.y - depart.y + 0.5 * g * duree * duree) / duree, (sol.z - depart.z) / duree)
	_vise_sol = sol
	_cible_base = _face_a(Vector3(1.1, 0.0, -3.0), sol)
	_mouv = Mouv.CHUTE


func _atterrir() -> void:
	_mouv = Mouv.SOL
	_vitesse = Vector3.ZERO
	_corps_esprit.velocity = Vector3.ZERO
	_corps_esprit.set_meta(&"au_sol", true)
	_vise_sol = _corps_esprit.global_position
	Son.jouer(&"atterrissage_humain", _vise_sol, -2.0)
	# Écrasement à l'arrivée, puis il se redresse.
	var s := _taille
	var t := _tw()
	t.tween_property(_esprit, "scale", Vector3(s * 1.12, s * 0.8, s * 1.12), 0.07).set_ease(Tween.EASE_OUT)
	t.tween_property(_esprit, "scale", Vector3.ONE * s, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Au sol : va jusqu'à `but` (accélère, ralentit à l'arrivée) ; renvoie une
## estimation de la durée du trajet.
func _marcher(but: Vector3, vitesse: float) -> float:
	_mouv = Mouv.SOL
	_traine = false
	_vise_sol = Vector3(but.x, _corps_esprit.global_position.y, but.z)
	_vitesse_sol = vitesse
	_cible_base = _face_a(Vector3(corps.x, 0, corps.z), _vise_sol)
	return _corps_esprit.global_position.distance_to(_vise_sol) / vitesse + 0.35


## Traînée par ce qu'elle tient, sans marcher ni se tourner.
func _glisser(but: Vector3, vitesse: float) -> void:
	_marcher(but, vitesse)
	_cible_base = _face_a(Vector3(1.1, 0.0, -3.0), but)
	_traine = true


## Mouvement de l'ombre, à chaque image.
func _bouger(delta: float) -> void:
	if not is_instance_valid(_corps_esprit) or delta <= 0.0:
		return
	var p := _corps_esprit.global_position
	var k_rot := 5.0
	match _mouv:
		Mouv.MUR:
			pass
		Mouv.CHUTE:
			_vitesse.y -= 9.0 * delta
			p += _vitesse * delta
			_corps_esprit.velocity = _vitesse
			k_rot = 8.0
			if p.y <= _vise_sol.y:
				p.y = _vise_sol.y
				_corps_esprit.global_position = p
				_atterrir()
				return
		Mouv.SOL:
			var d := Vector3(_vise_sol.x - p.x, 0.0, _vise_sol.z - p.z)
			var dist := d.length()
			var voulue := Vector3.ZERO
			if dist > 0.01:
				voulue = d / dist * minf(_vitesse_sol, dist * 2.5)
			_vitesse = _vitesse.lerp(voulue, 1.0 - exp(-6.0 * delta))
			p += _vitesse * delta
			_corps_esprit.velocity = _vitesse
			k_rot = 9.0
			if _vitesse.length() > 0.08 and not _traine:
				_cible_base = _face_a(p + _vitesse, p)
	_corps_esprit.global_position = p
	var q := _corps_esprit.global_basis.get_rotation_quaternion()
	var q2 := _cible_base.get_rotation_quaternion()
	_corps_esprit.global_basis = Basis(q.slerp(q2, 1.0 - exp(-k_rot * delta)))


## La lumière la ronge : elle rapetisse (taille de l'ombre du jeu).
func _retrecir(cible: float, duree: float) -> void:
	_tw().tween_method(func(x: float):
		_taille = x
		if is_instance_valid(_corps_esprit):
			_esprit.scale = Vector3.ONE * x
			_corps_esprit.set(&"echelle", x), _taille, cible, duree) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


# --- La lumière la brûle ----------------------------------------------------------------

## L'éclair entre par la fenêtre selon `pente` (x et y parcourus par mètre de z).
func _faire_jour(pente: Vector2) -> void:
	_pente = pente
	_eclair.light_energy = 0.0
	_eclair.global_basis = Basis.looking_at(Vector3(pente.x, pente.y, 1.0).normalized())
	_eclair.light_volumetric_fog_energy = 0.45
	_feu.set_shader_parameter(&"pente", pente)
	# Le rayon dans l'air : quatre faces, de l'ouverture au sol ou au mur d'en face.
	var m := ImmediateMesh.new()
	var coins: Array[Vector2] = [Vector2(OUVERTURE.x, OUVERTURE.z), Vector2(OUVERTURE.y, OUVERTURE.z), Vector2(OUVERTURE.y, OUVERTURE.w), Vector2(OUVERTURE.x, OUVERTURE.w)]
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var bouts: Array[Vector3] = []
		for c: Vector2 in [coins[i], coins[(i + 1) % 4]]:
			var long := minf(-c.y / pente.y, -0.02 - PLAN_FENETRE)
			bouts.append(Vector3(c.x, c.y, PLAN_FENETRE))
			bouts.append(Vector3(c.x + pente.x * long, c.y + pente.y * long, PLAN_FENETRE + long))
		for k: int in [0, 1, 3, 0, 3, 2]:
			m.surface_set_uv(Vector2(k % 2, k >> 1))
			m.surface_add_vertex(bouts[k])
	m.surface_end()
	_rayon.mesh = m
	_rayon.visible = true


## Le rayon s'allume d'un coup, vacille comme un éclair, et tient `duree` secondes.
func _eclairer(energie: float, duree: float) -> void:
	if _tw_eclair and _tw_eclair.is_valid():
		_tw_eclair.kill()
	var t := _tw()
	_tw_eclair = t
	t.tween_property(_eclair, "light_energy", energie * (1.0 + GraphicsConfig.eclair(0.25)), 0.07)
	t.tween_property(_eclair, "light_energy", energie * (1.0 - GraphicsConfig.eclair(0.5)), 0.09)
	t.tween_property(_eclair, "light_energy", energie, 0.08)
	for k in int((duree - 0.24) / 0.4):
		t.tween_property(_eclair, "light_energy", energie * randf_range(0.82, 0.95), 0.2)
		t.tween_property(_eclair, "light_energy", energie, 0.2)


## Le plomb saute : la lampe grésille, brille trop fort, et plus rien, même sous la porte.
## Seule la fenêtre éclaire encore. L'ampoule rougeoie un instant.
func _faire_sauter_le_plomb() -> void:
	if _lampe == null:
		return
	Son.jouer(&"lampe_gresille", _lampe.global_position, -4.0, 0.02)
	_lampe_energie = _lampe.light_energy
	for nom: String in ["OBJ_Lampe_Ampoule", "OBJ_Lampe_Abatjour", "LUM_Fente_Couloir"]:
		var o := get_parent().find_child(nom, true, false) as MeshInstance3D
		var avant := o.get_active_material(0) as BaseMaterial3D if o else null
		if avant:
			var mat := avant.duplicate() as BaseMaterial3D
			_brillants.append([o, o.get_surface_override_material(0), mat, avant.emission_energy_multiplier])
			o.set_surface_override_material(0, mat)
	var t := _tw()
	for x: float in [0.55, 1.1, 0.4, 1.25]:
		var y := 1.0 + GraphicsConfig.eclair(x - 1.0)
		t.tween_method(_mettre_le_courant, y, y, 0.055)
	t.tween_method(_mettre_le_courant, 1.0 + GraphicsConfig.eclair(0.6), 1.0 + GraphicsConfig.eclair(1.4), 0.06)
	t.tween_callback(func() -> void: Son.jouer(&"fusible", null, 0.0, 0.0))
	# La brume garde la lumière des images d'avant : sans cela, le noir met une demi-seconde.
	t.tween_method(_mettre_le_courant, 0.0, 0.0, 0.02)
	t.tween_callback(_oublier_la_brume)
	t.tween_method(func(x: float) -> void: _faire_briller(0, x), 0.12, 0.0, 0.7).set_ease(Tween.EASE_OUT)


func _regler_pour_le_jeu() -> void:
	if not regler_lampe.is_valid():
		return
	regler_lampe.call()
	regler_lampe = Callable()
	_lampe_angle = _lampe.spot_angle
	_lampe_energie = _lampe.light_energy


## Il revient : un déclic au loin, le dessous de la porte, puis la lampe. Elle hésite, tout bas,
## et remonte lentement. L'énergie se multiplie au lieu de s'ajouter : à l'œil, la pièce se
## réchauffe d'un pas égal, sans saut du bleu au jaune.
func _rallumer_la_lampe() -> void:
	if _lampe == null:
		return
	_regler_pour_le_jeu()
	_lampe.light_energy = 0.0
	Son.jouer(&"fusible", null, -10.0, 0.0)
	_tw().tween_method(func(x: float) -> void: _faire_briller(2, x), 0.0, 1.0, 0.5)
	var t := _tw()
	t.tween_interval(0.35)
	t.tween_callback(func() -> void: Son.jouer(&"lampe_gresille", _lampe.global_position, -12.0, 0.02))
	for x: float in [0.05, 0.0, 0.08, 0.02]:
		t.tween_method(_allumer, x, x, 0.07)
	t.tween_method(func(x: float) -> void: _allumer(pow(LAMPE_BASSE, 1.0 - x)), 0.0, 1.0, LAMPE_REVIENT - 0.65) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Trois images sans mémoire : comptées en images dessinées, pour que ce soit vrai aussi sur un
## PC lent (une seconde au plus : sans fenêtre, rien n'est dessiné).
func _oublier_la_brume() -> void:
	_lisser_la_brume(false)
	var dessinees := Engine.get_frames_drawn()
	var fin := _t + 1.0
	while Engine.get_frames_drawn() < dessinees + 3 and _t < fin:
		await get_tree().process_frame
	_lisser_la_brume(true)


## La brume se souvient des images d'avant, ou les oublie.
func _lisser_la_brume(oui: bool) -> void:
	if _env:
		_env.volumetric_fog_temporal_reprojection_amount = _brume_memoire if oui else 0.0


## `x` : la part de courant, partout.
func _mettre_le_courant(x: float) -> void:
	_allumer(x)
	_faire_briller(2, minf(x, 1.0))


func _allumer(x: float) -> void:
	_lampe.light_energy = _lampe_energie * x
	_faire_briller(0, x)
	_faire_briller(1, x)


func _faire_briller(i: int, x: float) -> void:
	if i < _brillants.size():
		(_brillants[i][2] as BaseMaterial3D).emission_energy_multiplier = float(_brillants[i][3]) * x


## Combien le rayon éclaire ce point (0 : il est dans le noir). C'est tout ce qui la brûle.
func _au_jour(p: Vector3) -> float:
	if _pente == Vector2.ZERO or not is_instance_valid(_eclair):
		return 0.0
	var a := Vector2(p.x, p.y) - _pente * (p.z - PLAN_FENETRE)
	if a.x < OUVERTURE.x or a.x > OUVERTURE.y or a.y < OUVERTURE.z - 0.05 or a.y > OUVERTURE.w:
		return 0.0
	return clampf(_eclair.light_energy / 3.0, 0.0, 1.0)


## À chaque image : ce que la lumière touche rougeoie, fume et grésille ; le reste, non.
func _bruler(delta: float) -> void:
	if _feu == null or _pente == Vector2.ZERO:
		return
	(_rayon.material_override as ShaderMaterial).set_shader_parameter(&"force", _eclair.light_energy * 0.0024)
	if not is_instance_valid(_corps_esprit) or not _corps_esprit.visible:
		return
	var main := _ou_est("Hand_R")
	var ventre := _corps_esprit.global_position + Vector3.UP * 0.75 * _taille
	_brule_main = _au_jour(main)
	_brule_corps = maxf(maxf(_au_jour(ventre), _au_jour(_ou_est("Head"))), _au_jour(_corps_esprit.global_position + Vector3.UP * 0.2 * _taille))
	# Sa main fume encore un peu après.
	_fume_main = maxf(_fume_main - 0.45 * delta, _brule_main) if _brule_corps < 0.1 and _taille > 0.9 * taille_esprit else 0.0
	_feu.set_shader_parameter(&"force", maxf(_eclair.light_energy * 0.36, 1.1 * _fume_main))
	_feu.set_shader_parameter(&"reste", Vector4(main.x, main.y, main.z, _fume_main))
	_fumee_main.global_position = main
	_fumee_main.emitting = _fume_main > 0.05
	_braises_main.global_position = main
	_braises_main.emitting = _brule_main > 0.3 and _brule_corps < 0.1
	for p: GPUParticles3D in [_fumee, _braises]:
		p.global_position = ventre
		p.scale = Vector3.ONE * _taille / taille_esprit
	_fumee.emitting = _brule_corps > 0.3
	_braises.emitting = _brule_corps > 0.3
	for m in _encre:
		m.set_shader_parameter(&"ripple", 0.003 + 0.017 * _brule_corps)
		if m.shader != ENCRE:      # l'écharpe
			m.set_shader_parameter(&"rim_color", Color(0.34, 0.39, 0.72).lerp(Color(0.75, 0.24, 0.1), _brule_corps))
			m.set_shader_parameter(&"clarte", lerpf(0.105, 0.13, _brule_corps))
	if _brulure:
		var fort := maxf(0.6 * _brule_main, _brule_corps)
		_brulure.volume_db = lerpf(_brulure.volume_db, _brulure_gain - 4.0 if fort > 0.3 else -60.0, 1.0 - exp(-(18.0 if fort > 0.3 else 5.0) * delta))


## Où est cet os (monde).
func _ou_est(nom: String) -> Vector3:
	return _squelette.global_transform * _squelette.get_bone_global_pose(_squelette.find_bone(nom)).origin


## Ce qui la fera brûler : la braise sur son encre, la fumée, les étincelles, le grésillement.
func _preparer_le_feu() -> void:
	_feu = ShaderMaterial.new()
	_feu.shader = BRULURE
	_feu.set_shader_parameter(&"plan", PLAN_FENETRE)
	_feu.set_shader_parameter(&"ouverture", OUVERTURE)
	for m: MeshInstance3D in _esprit.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		if mat and mat.shader == ENCRE:
			m.material_overlay = _feu
	_rayon = MeshInstance3D.new()
	_rayon.name = "Rayon"
	_rayon.visible = false
	_rayon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var air := ShaderMaterial.new()
	air.shader = RAYON
	air.set_shader_parameter(&"couleur", COULEUR_ECLAIR)
	_rayon.material_override = air
	add_child(_rayon)
	_fumee = _creer_fumee(Vector3(0.16, 0.36, 0.12), 90, Color(0.16, 0.15, 0.19, 0.24))
	_fumee_main = _creer_fumee(Vector3(0.025, 0.03, 0.025), 60, Color(0.3, 0.28, 0.33, 0.3))
	_braises = _creer_braises(Vector3(0.14, 0.34, 0.1), 60)
	_braises_main = _creer_braises(Vector3(0.03, 0.03, 0.03), 22)
	for p: GPUParticles3D in [_fumee, _fumee_main, _braises, _braises_main]:
		_corps_esprit.add_child(p)
	var s := Son.boucle_effet(&"brulure")
	if s[0]:
		_brulure_gain = float((s[1] as Dictionary).get("gain", 0.0))
		_brulure = AudioStreamPlayer.new()
		_brulure.stream = s[0]
		_brulure.bus = &"Effets"
		_brulure.volume_db = -60.0
		add_child(_brulure)
		_brulure.play()


## Des étincelles arrachées par le rayon, dans son sens.
func _creer_braises(boite: Vector3, nombre: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = nombre
	p.lifetime = 0.8
	p.local_coords = false
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = boite
	pm.direction = Vector3(0.2, 0.7, 0.8)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.0, 0.5, 0.0)
	pm.scale_min = 0.4
	pm.scale_max = 1.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.5, 0.14, 1.0))
	g.set_color(1, Color(0.6, 0.06, 0.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.01, 0.01)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _texture_rond()
	quad.material = mat
	p.draw_pass_1 = quad
	return p


func _creer_fumee(boite: Vector3, nombre: int, couleur: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = nombre
	p.lifetime = 1.3
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = boite
	pm.direction = Vector3.UP
	# Celle de sa main est un filet, plus fin et plus vif.
	var gros := 1.0 if boite.y > 0.1 else 0.4
	pm.spread = 25.0 * gros
	pm.initial_velocity_min = 0.15 if gros == 1.0 else 0.35
	pm.initial_velocity_max = 0.4 if gros == 1.0 else 0.6
	pm.gravity = Vector3(0, 0.35, 0)
	pm.scale_min = 0.35 * gros
	pm.scale_max = 0.9 * gros
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.4))
	courbe.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = courbe
	pm.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, couleur)
	g.set_color(1, Color(couleur * 0.6, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.1)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _texture_rond()
	quad.material = mat
	p.draw_pass_1 = quad
	p.emitting = false
	return p


func _texture_rond() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Elle se fond en flaque à sa cachette : l'ombre jouable prend sa place.
func _fondre(duree: float) -> void:
	_vitesse = Vector3.ZERO
	_corps_esprit.velocity = Vector3.ZERO
	var t := _tw()
	var s := _taille
	t.tween_property(_esprit, "scale", Vector3(s * 1.6, s * 0.04, s * 1.6), duree) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func():
		if is_instance_valid(_corps_esprit):
			_corps_esprit.visible = false
		if ombre:
			ombre.visible = true)
	# L'ombre jouable se pose déjà : sinon elle se montre en goutte, comme en plein saut.
	if ombre:
		ombre.bloquer_commandes(60.0)
		ombre.set_physics_process(true)
	Son.jouer(&"transformation_retombe", _corps_esprit.global_position, -2.0)


# --- L'enfant emporté --------------------------------------------------------------

## L'enfant dort sous sa couverture, qui garde la forme de son corps (clé « Corps »).
func _preparer_enfant() -> void:
	_enfant = EnfantEndormi.new()
	add_child(_enfant)
	_lampe = get_parent().find_child("LUM_Lampe", true, false) as SpotLight3D
	if _lampe:
		_lampe_angle = _lampe.spot_angle
	_poussiere = _creer_poussiere()
	add_child(_poussiere)
	_depart = _creer_depart()
	add_child(_depart)
	_porter()
	_couvrir()
	# Le dossier de la chaise, entre la lampe et l'oreiller, coupait son visage en deux.
	_chaise_dans_la_lampe(false)
	_yeux_mur = Node3D.new()
	_yeux_mur.name = "YeuxDuMur"
	_yeux_mur.visible = false
	add_child(_yeux_mur)
	for c: float in [-1.0, 1.0]:
		var o := MeshInstance3D.new()
		Humeur.oeil(o, 0.05, 0.0, c)
		o.position = Vector3(0.068 * c, 0.0, 0.0)
		_yeux_mur.add_child(o)
	_mat_goutte = ShaderMaterial.new()
	_mat_goutte.shader = ENCRE
	_mat_goutte.set_shader_parameter(&"ripple", 0.0)


func _chaise_dans_la_lampe(oui: bool) -> void:
	for m: MeshInstance3D in get_parent().find_children("SET_Chaise_*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## La couverture du décor, plate, se tend sur son corps : elle se pose sur lui.
func _couvrir() -> void:
	_couverture = get_parent().find_child("SET_Lit_Couverture", true, false) as MeshInstance3D
	if _couverture == null or _couverture.mesh == null:
		return
	var tissu := _tendre(_enfant.boudins())
	var la := _couverture.global_transform
	var retour := la.affine_inverse()
	var tendue := ArrayMesh.new()
	tendue.add_blend_shape(&"Corps")
	tendue.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in _couverture.mesh.get_surface_count():
		var plat := _couverture.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = (plat[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var normales: PackedVector3Array = (plat[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		var fils: PackedFloat32Array = (plat[Mesh.ARRAY_TANGENT] as PackedFloat32Array).duplicate()
		for k in points.size():
			var p := la * points[k]
			var h := _souleve(tissu, p) if p.y > 0.5 and p.x < 1.06 else 0.0
			# Le bord du haut est remonté jusqu'à son capuchon, sur toute la largeur : il est bordé.
			points[k] = retour * (p + Vector3(0.0, h, -REMONTE * smoothstep(-2.3, -2.58, p.z)))
			if h <= 0.0:
				continue
			# La pente du tissu à cet endroit penche ses normales et ses fils.
			var px := (_souleve(tissu, p + Vector3(0.01, 0, 0)) - h) / 0.01
			var pz := (_souleve(tissu, p + Vector3(0, 0, 0.01)) - h) / 0.01
			var n := la.basis * normales[k]
			normales[k] = (retour.basis * Vector3(n.x - px * n.y, n.y, n.z - pz * n.y)).normalized()
			var f := la.basis * Vector3(fils[k * 4], fils[k * 4 + 1], fils[k * 4 + 2])
			f = (retour.basis * Vector3(f.x, f.y + px * f.x + pz * f.z, f.z)).normalized()
			for q in 3:
				fils[k * 4 + q] = f[q]
		var forme := []
		forme.resize(Mesh.ARRAY_MAX)
		forme[Mesh.ARRAY_VERTEX] = points
		forme[Mesh.ARRAY_NORMAL] = normales
		forme[Mesh.ARRAY_TANGENT] = fils
		tendue.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plat, [forme])
		tendue.surface_set_material(i, _couverture.get_active_material(i))
	_drap = MeshInstance3D.new()
	_drap.name = "Drap"
	_drap.mesh = tendue
	_drap.layers = _couverture.layers
	add_child(_drap)
	_drap.global_transform = la
	_drap.set_blend_shape_value(0, 1.0)
	_couverture.visible = false


## De combien le tissu se soulève, sur une grille au-dessus du lit. On l'adoucit : une
## couverture ne fait pas de pointe à l'épaule.
func _tendre(boudins: Array) -> PackedFloat32Array:
	var haut := PackedFloat32Array()
	haut.resize(MAILLES.x * MAILLES.y)
	for j in MAILLES.y:
		for i in MAILLES.x:
			haut[j * MAILLES.x + i] = _bosse(Vector3(i * MAILLE, 0.0, COIN_TISSU + j * MAILLE), boudins)
	for passe in 5:
		for sens: int in [1, MAILLES.x]:
			var avant := haut.duplicate()
			for k in range(sens, haut.size() - sens):
				haut[k] = 0.25 * avant[k - sens] + 0.5 * avant[k] + 0.25 * avant[k + sens]
	return haut


func _souleve(tissu: PackedFloat32Array, p: Vector3) -> float:
	var u := clampf(p.x / MAILLE, 0.0, MAILLES.x - 1.001)
	var v := clampf((p.z - COIN_TISSU) / MAILLE, 0.0, MAILLES.y - 1.001)
	var k := int(v) * MAILLES.x + int(u)
	return lerpf(lerpf(tissu[k], tissu[k + 1], fposmod(u, 1.0)), lerpf(tissu[k + MAILLES.x], tissu[k + MAILLES.x + 1], fposmod(u, 1.0)), fposmod(v, 1.0))


## De combien le tissu se soulève en `p` (monde) : posé sur les boudins du corps, il
## redescend en pente douce autour. Le dessus et le dessous montent autant : il garde
## son épaisseur.
func _bosse(p: Vector3, boudins: Array) -> float:
	var h := 0.0
	for b: Array in boudins:
		var a: Vector3 = b[0]
		var c: Vector3 = b[1]
		var r: float = b[2]
		var le_long := Vector2(c.x - a.x, c.z - a.z)
		var u := clampf(Vector2(p.x - a.x, p.z - a.z).dot(le_long) / maxf(le_long.length_squared(), 1e-6), 0.0, 1.0)
		var q := a.lerp(c, u)
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		var haut := maxf(q.y + r + 0.028 - dessus_lit, 0.0)
		# Plus c'est haut, plus il tombe de loin, comme une tente ; mais pas au-delà du bord du lit.
		var portee := maxf(2.5 * r, minf(0.95 * haut, 1.04 - q.x))
		var monte := haut * (1.0 - smoothstep(0.8 * r / portee, 1.0, d / portee))
		var k := maxf(0.05 - absf(h - monte), 0.0) / 0.05
		h = maxf(h, monte) + k * k * 0.0125 * minf(monte, h) / maxf(maxf(monte, h), 1e-4)
	return h


## Où il est : couché, puis debout dans l'air, puis tiré par les pieds vers la fenêtre.
## Il ne se réveille jamais.
func _porter() -> void:
	if not _enfant.visible:
		return
	var e := EnfantEndormi.TAILLE
	# Couché sur le côté, la tête sur l'oreiller, le visage vers la pièce et un peu vers le haut.
	var couche := Basis(Vector3.RIGHT, 0.13) * Basis(Vector3.BACK, 0.42) * Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)
	var t := Transform3D(couche, tete - couche.y * 0.8 * e)
	# Debout dans l'air, la tête en arrière : face à la pièce, dos au mur.
	var souffle := Vector3(sin(_temps * 1.9), sin(_temps * 2.7 + 1.0), cos(_temps * 1.5)) * 0.03
	var debout := Basis(Vector3.UP, -PI / 2.0 + 0.2 + 0.12 * sin(_temps * 1.3)) * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, 0.1 * sin(_temps * 1.7))
	t = _entre(t, Transform3D(debout, Vector3(0.78, 0.74, -2.15) + souffle), _leve)
	if _tire > 0.0:
		# Sa main droite, au-dessus de sa tête, reste vers elle.
		var main := Vector3(0.86, 1.22, -2.12).lerp(Vector3(1.16, 1.46, -2.72), _loin)
		var vers := (FENETRE - main).normalized()
		var secoue := (0.02 + 0.03 * _loin) * _tire
		main += Vector3(sin(_temps * 17.0), sin(_temps * 13.0 + 2.0), 0.6 * sin(_temps * 21.0)) * secoue * 0.5 + souffle * 0.6
		var ventre := (Vector3(0.8, 0.75, 0.0) - vers * vers.dot(Vector3(0.8, 0.75, 0.0))).normalized()
		var plat := Basis((-vers).cross(-ventre), -vers, -ventre).orthonormalized() * Basis(Vector3.UP, 0.15 * sin(_temps * 2.1))
		t = _entre(t, Transform3D(plat, main - plat * Vector3(0.14, 0.95, -0.04) * e), _tire)
	_enfant.global_transform = t.scaled_local(Vector3.ONE * e)
	if _drap:
		_drap.set_blend_shape_value(0, (1.0 + 0.025 * sin(_t * 1.7)) * (1.0 - _creux))
	# La poussière part de ce qui se défait : des pieds vers la tête.
	_poussiere.global_transform = Transform3D(t.basis, t * Vector3(0.0, lerpf(0.1, 0.95, _enfant.emporte), 0.0))
	_main_tenue = _enfant.main_dans_le_monde()


func _entre(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	if k <= 0.0:
		return a
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)), a.origin.lerp(b.origin, k))


## Où tombe, sur le mur du lit, l'ombre d'un point de l'enfant (à `haut` dans son modèle).
func _ombre_au_mur(haut: float) -> Vector3:
	var p := _enfant.global_transform * Vector3(0.0, haut, 0.0)
	if _lampe == null:
		return Vector3(0.02, p.y, p.z)
	var l := _lampe.global_position
	return l + (p - l) * (l.x - 0.02) / maxf(l.x - p.x, 0.1)


## De combien la lampe l'agrandit en le posant sur le mur.
func _grandeur_au_mur() -> float:
	if _lampe == null:
		return 1.0
	return (_lampe.global_position.x - 0.02) / maxf(_lampe.global_position.x - _enfant.global_position.x, 0.1)


## Dans l'ombre du mur, deux yeux : ils s'ouvrent, clignent, et s'écarquillent.
func _ouvrir_les_yeux() -> void:
	_yeux_mur.visible = true
	Son.jouer(&"action_cle", null, -8.0, 0.0)
	for o: MeshInstance3D in _yeux_mur.get_children():
		var mat := o.material_override as ShaderMaterial
		_former_l_oeil(mat, 0 if o.position.x < 0.0 else 1, &"calme", 0.0)
		o.scale.y = 0.02
		var t := _tw()
		t.tween_property(o, "scale:y", 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.22)
		t.tween_property(o, "scale:y", 0.08, 0.06)
		t.tween_property(o, "scale:y", 1.0, 0.09)
		t.tween_interval(0.16)
		t.tween_callback(_former_l_oeil.bind(mat, 0 if o.position.x < 0.0 else 1, &"peur", 0.12))


## Les yeux du mur suivent l'ombre de sa tête.
func _suivre_l_ombre() -> void:
	if not is_instance_valid(_yeux_mur) or not _yeux_mur.visible:
		return
	var ici := _ombre_au_mur(0.785) + Vector3(0.035, 0.0, 0.0)      # devant les dessins accrochés là
	var haut := (_ombre_au_mur(0.95) - ici).normalized()
	_yeux_mur.global_transform = Transform3D(Basis(Vector3.RIGHT.cross(haut), haut, Vector3.LEFT).orthonormalized(), ici).scaled_local(
			Vector3.ONE * EnfantEndormi.TAILLE * _grandeur_au_mur())


## Ses yeux prennent la forme d'une humeur (Humeur), en `duree` secondes.
func _yeux(nom: StringName, duree: float) -> void:
	var mats: Array = _esprit.get(&"_mats_yeux")
	for i in mats.size():
		_former_l_oeil(mats[i], i, nom, duree)


func _former_l_oeil(mat: ShaderMaterial, i: int, nom: StringName, duree: float) -> void:
	var forme: Dictionary = Humeur.HUMEURS[nom]["yeux"][i]
	for cle: String in Humeur.YEUX:
		var but: float = forme.get(cle, Humeur.OEIL[cle])
		if duree <= 0.0:
			mat.set_shader_parameter(cle, but)
		else:
			_tw().tween_property(mat, "shader_parameter/" + cle, but, duree)


## Poussière de lumière qui part du corps vers la fenêtre (du côté de ses pieds).
func _creer_poussiere() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Poussiere"
	p.amount = 260
	p.lifetime = 1.5
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 4, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.13, 0.16, 0.1)
	pm.direction = Vector3.DOWN
	pm.spread = 22.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3.ZERO
	pm.linear_accel_min = 0.6
	pm.linear_accel_max = 1.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 1.5
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 1.0, 0.0))
	g.add_point(0.15, Color(0.95, 0.88, 1.0, 1.0))
	g.set_color(g.get_point_count() - 1, Color(0.6, 0.45, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.022, 0.022)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _texture_rond()
	mat.albedo_color = Color(1.4, 1.3, 1.6)
	quad.material = mat
	p.draw_pass_1 = quad
	return p


## Ce qui reste de lui : des grains de lumière posés sur son corps.
func _creer_depart() -> MeshInstance3D:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 3
	var triangles := PackedVector3Array()
	for m: MeshInstance3D in _enfant.os.find_children("*", "MeshInstance3D", true, false):
		triangles.append_array(m.mesh.get_faces())
	var cumul := PackedFloat32Array()
	var aire := 0.0
	for i in range(0, triangles.size(), 3):
		aire += (triangles[i + 1] - triangles[i]).cross(triangles[i + 2] - triangles[i]).length()
		cumul.append(aire)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in GRAINS:
		var i := mini(cumul.bsearch(hasard.randf() * aire), cumul.size() - 1) * 3
		var u := hasard.randf()
		var v := hasard.randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		var ou := triangles[i] + (triangles[i + 1] - triangles[i]) * u + (triangles[i + 2] - triangles[i]) * v
		var sort := Color(hasard.randf(), hasard.randf(), hasard.randf())
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(sort)
			st.set_uv(c)
			st.add_vertex(ou)
	var n := MeshInstance3D.new()
	n.name = "Depart"
	n.mesh = st.commit()
	n.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = DEPART
	n.material_override = mat
	# Une lueur pleine derrière les grains : on reconnaît ses oreilles et ses bras.
	_lueur_depart = StandardMaterial3D.new()
	_lueur_depart.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lueur_depart.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lueur_depart.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for m: MeshInstance3D in _enfant.os.find_children("*", "MeshInstance3D", true, false):
		var corps := MeshInstance3D.new()
		corps.mesh = m.mesh
		corps.material_override = _lueur_depart
		corps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(corps)
	return n


## Il passe la fenêtre et rapetisse jusqu'à la lune (`_part`, de 0 à 1).
func _partir() -> void:
	_depart.visible = _part > 0.0 and _part < 1.0
	if not _depart.visible:
		return
	var dehors := smoothstep(0.5, 1.0, _part)
	var ici := _chemin.sample_baked(_part * _chemin.get_baked_length())
	var avant := _chemin.sample_baked(maxf(_part - 0.3, 0.0) * _chemin.get_baked_length())
	var e := EnfantEndormi.TAILLE * lerpf(1.0, 0.05, dehors)
	var b := Basis(Vector3.UP, 0.25 * sin(_t * 1.6)) * Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.BACK, 0.16 * sin(_t * 2.1))
	_depart.global_transform = Transform3D(b.scaled(Vector3.ONE * e), ici - b * Vector3(0.0, 0.62, 0.0) * e)
	var mat := _depart.material_override as ShaderMaterial
	mat.set_shader_parameter(&"temps", _t)
	var forme := smoothstep(0.0, 0.22, _part)
	mat.set_shader_parameter(&"defait", 1.0 - forme)
	mat.set_shader_parameter(&"traine", avant - ici - Vector3(0.12, 0.05, 0.0) * (1.0 - dehors))
	var eclat := smoothstep(0.0, 0.08, _part) * (1.0 - smoothstep(0.9, 1.0, _part))
	mat.set_shader_parameter(&"eclat", eclat)
	_lueur_depart.albedo_color = Color(0.62, 0.55, 0.85, 0.42 * forme * eclat)


# --- Ses mains sur la sienne, et ce qu'elle y laisse -----------------------------------

## Ses deux mains vont à celle de l'enfant ; trop loin, ses bras s'allongent.
func _tenir() -> void:
	if not is_instance_valid(_corps_esprit):
		return
	if _tranchee:
		_tenir_les_moignons()
		return
	if _prise <= 0.01:
		if _tenait:
			_tenait = false
			_esprit.call(&"lacher_la_main", "L")
			_esprit.call(&"lacher_la_main", "R")
		return
	_tenait = true
	var vers_os := _squelette.global_transform.affine_inverse()
	for c: String in ["L", "R"]:
		var s := -1.0 if c == "L" else 1.0
		var but := vers_os * (_main_tenue + _corps_esprit.global_basis * Vector3(0.024 * s, -0.012 * s, 0.03))
		var epaule := _squelette.get_bone_global_pose(_squelette.find_bone("UpperArm_" + c)).origin
		_esprit.call(&"mener_la_main", c, but, vers_os.basis * (_corps_esprit.global_basis * Vector3(0.9 * s, -0.4, 0.2)), clampf(_prise, 0.0, 1.0))
		_esprit.call(&"_viser", "Hand_" + c, but - epaule, clampf(_prise, 0.0, 1.0))


## Sa main droite va dans le rayon, juste derrière son bord.
func _tendre_la_main() -> void:
	if not is_instance_valid(_corps_esprit) or _pente == Vector2.ZERO or _prise > 0.01:
		return
	if _tend <= 0.01:
		if _tendait:
			_tendait = false
			_esprit.call(&"lacher_la_main", "R")
		return
	_tendait = true
	var z := _corps_esprit.global_position.z - 0.45
	var but := Vector3(OUVERTURE.x + _pente.x * (z - PLAN_FENETRE) + 0.09, 0.74, z)
	var vers_os := _squelette.global_transform.affine_inverse()
	_esprit.call(&"mener_la_main", "R", vers_os * but, vers_os.basis * (_corps_esprit.global_basis * Vector3(0.6, -0.8, 0.1)), _tend)


## La tempête lui arrache des gouttes d'encre, qui partent vers la fenêtre avec lui.
func _perdre_des_gouttes(ou := Vector3.INF, combien := 16, gros := 1.0) -> void:
	for k in combien:
		var g := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		var r := randf_range(0.007, 0.02) * gros
		sphere.radius = r
		sphere.height = r * 2.0
		sphere.radial_segments = 12
		sphere.rings = 6
		g.mesh = sphere
		g.material_override = _mat_goutte
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		var ici := _corps_esprit.global_position + Vector3.UP * 0.55
		var de := _main_tenue.lerp(ici, randf_range(0.0, 0.6)) if ou == Vector3.INF else ou + Vector3(0.0, randf_range(-0.35, 0.35), randf_range(-0.2, 0.2))
		g.global_position = de + Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), 0.0)
		var vers := (FENETRE - g.global_position).normalized()
		_gouttes.append({"n": g, "v": vers * randf_range(0.6, 2.2) + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.9), randf_range(-0.3, 0.3)),
				"vie": randf_range(0.6, 1.1)})


func _gouttes_tomber(reel: float) -> void:
	for g in _gouttes.duplicate():
		var n := g["n"] as Node3D
		g["vie"] = float(g["vie"]) - reel
		if float(g["vie"]) <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_gouttes.erase(g)
			continue
		var v: Vector3 = g["v"]
		v.y -= 1.6 * reel
		g["v"] = v
		n.global_position += v * reel
		n.scale = Vector3.ONE * clampf(float(g["vie"]) / 0.3, 0.0, 1.0)


# --- Caméra et écran -------------------------------------------------------------

func _couper(pos: Vector3, cible: Vector3, fov: float) -> void:
	_couloir_net = true
	_vol_t = -1.0
	_p0 = pos
	_p1 = pos
	_c0 = cible
	_c1 = cible
	_fov0 = fov
	_fov1 = fov
	_tc = 1.0
	_cam.fov = fov
	_cam.look_at_from_position(pos, cible)


func _plan(pos: Vector3, cible: Vector3, duree: float, fov: float) -> void:
	if _vol_t >= 0.0:
		_couper(_cam.global_position, _c1, _cam.fov)
	var e := _tc * _tc * (3.0 - 2.0 * _tc)
	_p0 = _p0.lerp(_p1, e)
	_c0 = _c0.lerp(_c1, e)
	_fov0 = _cam.fov
	_p1 = pos
	_c1 = cible
	_fov1 = fov
	_duree_c = maxf(duree, 0.01)
	_tc = 0.0


## Vol continu sur une spline (Catmull-Rom) qui passe par `pts`, en regardant
## une spline qui passe par `cbl`.
func _voler(pts: Array, cbl: Array, duree: float, fov_a: float, fov_b: float) -> void:
	_vol_p = PackedVector3Array(pts)
	_vol_c = PackedVector3Array(cbl)
	_vol_fov = Vector2(fov_a, fov_b)
	_vol_duree = duree
	_vol_t = 0.0


func _spline(p: PackedVector3Array, s: float) -> Vector3:
	var n := p.size() - 1
	var x := s * n
	var i := mini(floori(x), n - 1)
	var f := x - i
	return p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, n)], f)


func _process(delta: float) -> void:
	var reel := delta / maxf(Engine.time_scale, 0.001)
	_t += reel
	if _fini or _cam == null:
		return
	_temps += delta
	if _vol_t >= 0.0:
		_vol_t += reel
		var u := clampf(_vol_t / _vol_duree, 0.0, 1.0)
		var s := u - 0.6 * sin(TAU * u) / TAU
		var pos := _spline(_vol_p, s)
		_c1 = _spline(_vol_c, s)
		if pos.distance_squared_to(_c1) > 1e-6:
			_cam.look_at_from_position(pos, _c1)
		_cam.fov = lerpf(_vol_fov.x, _vol_fov.y, smoothstep(0.0, 1.0, s))
	else:
		_tc = minf(_tc + reel / _duree_c, 1.0)
		var e := _tc * _tc * (3.0 - 2.0 * _tc)
		_cam.look_at_from_position(_p0.lerp(_p1, e), _c0.lerp(_c1, e))
		_cam.fov = lerpf(_fov0, _fov1, e)
	if not _fige:
		_degager_la_vue(delta)
		if _secousse > 0.0:
			_cam.global_position += _cam.global_basis * Vector3(sin(_t * 47.0) + sin(_t * 31.0 + 1.0), sin(_t * 41.0 + 2.0) + sin(_t * 29.0), 0.0) * 0.5 * _secousse
			_cam.rotate_object_local(Vector3.BACK, 0.25 * _secousse * sin(_t * 37.0))
	# Bandes : entrent au début, sortent à la toute fin.
	if attend:
		# La caméra respire.
		_cam.global_position = attente_place + Vector3(0.05 * sin(_t * 0.21), 0.025 * sin(_t * 0.33), 0.0)
	else:
		_ouverture_bandes = minf(_ouverture_bandes + reel / 0.8, 1.0)
	var h := get_viewport().get_visible_rect().size.y * bandes * _ouverture_bandes
	_haut.size.y = h
	_bas.offset_top = -h
	# Tempête, mobile, lueur sur le visage, l'enfant, elle, ses gouttes.
	_phase += _vitesse_tourbillon * delta
	_tempete.set_shader_parameter(&"phase", _phase)
	if _pulsation > 0.0:
		var p := 0.5 + 0.5 * sin(_t * 2.6) * sin(_t * 1.1 + 0.6)
		_eclair.light_energy = _pulsation * (0.15 + 0.55 * p)
		_tempete.set_shader_parameter(&"intensite", 1.0 + 1.2 * p * _pulsation)
	_mobile_angle += _mobile_vitesse * delta
	if not _mobile.is_empty():
		var aspire := Vector3.DOWN.cross((FENETRE - _mobile_pivot) * Vector3(1, 0, 1)).normalized()
		var balance := Basis(aspire, _mobile_couche * (1.15 + 0.09 * sin(_temps * 7.0))) * Basis(Vector3.RIGHT, 0.06 * _mobile_vitesse * sin(_temps * 1.7)) * Basis(Vector3.UP, _mobile_angle)
		var tour := Transform3D(Basis(), _mobile_pivot) * Transform3D(balance, Vector3.ZERO) \
				* Transform3D(Basis(), -_mobile_pivot)
		for i in _mobile.size():
			_mobile[i].global_transform = tour * _mobile_avant[i]
	_porter()
	_suivre_l_ombre()
	_bouger(delta)
	_tenir()
	_tendre_la_main()
	_bruler(delta)
	_gouttes_tomber(delta)
	_faire_voler(delta)
	_tracer_les_fils()
	_animer_les_morceaux()


func _tween(objet: Object, propriete: String, valeur: Variant, duree: float) -> void:
	if duree <= 0.0:
		objet.set_indexed(propriete, valeur)
		return
	_tw().tween_property(objet, propriete, valeur, duree)


## Tween en temps réel, arrêté si le prologue est passé.
func _tw() -> Tween:
	var t := create_tween().set_ignore_time_scale(true)
	_tweens.append(t)
	return t


func _construire_calque() -> void:
	_calque = CanvasLayer.new()
	_calque.layer = 6
	add_child(_calque)
	_ecran_coupe = _rect(Color.WHITE, Control.PRESET_FULL_RECT)
	_ecran_coupe.visible = false
	_coupure = ShaderMaterial.new()
	_coupure.shader = COUPURE
	_ecran_coupe.material = _coupure
	_haut = _rect(Color.BLACK, Control.PRESET_TOP_WIDE)
	_bas = _rect(Color.BLACK, Control.PRESET_BOTTOM_WIDE)
	_titre = _texte(titre, 44, 0.62)
	_sous_titre = _texte(sous_titre, 20, 0.70)
	_voile = _rect(Color.BLACK, Control.PRESET_FULL_RECT)
	_passer = Label.new()
	# La touche et son action, comme ailleurs.
	_ecrire_passer()
	Manette.installer().change.connect(_ecrire_passer)
	_passer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_passer.add_theme_font_override(&"font", StyleMenu.ECRITURE)
	_passer.add_theme_font_size_override(&"font_size", 20)
	_passer.modulate = Color(1, 1, 1, 0.0)
	_passer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_passer.offset_left = -220
	_passer.offset_right = -24
	_passer.offset_top = -40
	_calque.add_child(_passer)
	create_tween().tween_property(_passer, "modulate:a", 0.55, 1.0).set_delay(2.0)


func _ecrire_passer() -> void:
	_passer.text = "%s : passer" % Hud.key_label(&"jump")


func _afficher_titres() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_titre, "modulate:a", 1.0, 1.6).set_delay(0.8)
	t.tween_property(_titre, "modulate:a", 0.0, 1.4).set_delay(5.0)
	t.tween_property(_sous_titre, "modulate:a", 0.75, 1.6).set_delay(1.6)
	t.tween_property(_sous_titre, "modulate:a", 0.0, 1.4).set_delay(5.2)


func _rect(couleur: Color, preset: Control.LayoutPreset) -> ColorRect:
	var r := ColorRect.new()
	r.color = couleur
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(preset)
	_calque.add_child(r)
	return r


func _texte(contenu: String, taille: int, hauteur: float) -> Label:
	var l := Label.new()
	l.text = contenu
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", taille)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.anchor_top = hauteur
	l.anchor_bottom = hauteur
	l.modulate = Color(1, 1, 1, 0.0)
	_calque.add_child(l)
	return l
