extends "res://scripts/prototypes/cuisine_grise.gd"
## La cuisine refaite (refonte du 23/12), avec son décor
## (tools/blender/cuisine_refonte.py). Le jeu est celui du prototype gris,
## validé : la lampe, le battant, le seau et leurs collisions en viennent.
## Ici on ne fait qu'habiller, et arriver dans le bac de l'évier. Venu de la
## salle de bain par le tuyau, on jaillit du robinet (robinet.gd).

const Robinet := preload("res://scripts/prototypes/robinet.gd")
const Tuyau := preload("res://scripts/prototypes/tuyau_refonte.gd")
const FOND_PERRON := preload("res://assets/levels/cuisine/cuisine_vue_fond_diff_1k.jpg")
const FOND_NUIT := preload("res://assets/levels/cuisine/cuisine_vue_fond_nuit_diff_1k.jpg")
## Au fond du bac, sous le robinet.
const EVIER := Vector3(8.85, 5.67, 0.76)
## Où tools/blender/cuisine_refonte.py dessine le seau.
const SEAU_DECOR := Vector2(7.7, 3.6)
const SEAU_LARGE := 1.22

## L'œil (exposition) et la nuit de la pièce (ambiance), frigo entrouvert puis
## grand ouvert. Rendu seulement : le capteur n'en dépend pas.
@export var oeil_entrouvert := Vector2(1.7, 0.16)
@export var oeil_ouvert := Vector2(0.55, 0.37)
## Le halo autour de ce qui éblouit, de même : grand ouvert, le blanc du frigo
## mangeait l'ombre du balai.
@export var eclat := Vector2(0.25, 0.06)

## Pendant qu'elle tire la porte : on doit voir de l'encre noire dans le noir.
@export var oeil_effort := Vector2(1.45, 0.85)

## Sur le robinet, au sortir du tuyau : assez clair pour lire l'encre du bras.
@export var oeil_robinet := Vector2(3.2, 0.3)

## Sur la porte de la cave, dans l'ombre du seau.
@export var oeil_but := Vector2(1.15, 0.8)

var robinet: Robinet
var _sur_la_porte := false
var _sur_le_morceau := false
var _env: Environment
var _jaillit := false


func _preparer() -> void:
	super()
	musique = &"maison"
	_env = (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	_regler_oeil(1.0)
	_poser_entree(&"Entree_Bonde", _m(EVIER.x, EVIER.y, EVIER.z))
	ombre.poser_depart(Transform3D(Basis.IDENTITY, _m(EVIER.x, EVIER.y, EVIER.z)))
	robinet = Robinet.new()
	robinet.name = "Robinet"
	add_child(robinet)
	robinet.poser(find_child("Bec_Robinet", true, false), find_child("OBJ_Robinet_Poignee", true, false),
			find_child("SET_Evier_Bonde", true, false))
	poser_vue(find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D, FOND_PERRON, FOND_NUIT)


func _entrer() -> void:
	ombre.peut_etirer = Monde.a(&"etirer")   # appris ici, sur le buffet
	ombre.sonder_etirement = false
	Son.ambiance(&"cuisine", 0.0, 1.5)
	if arrivee == &"Entree_Bonde":
		if Tuyau.sortie():
			_jaillir.call_deferred()
		else:
			robinet.ouvrir()
		_plan_morceau.call_deferred()


## À la première arrivée : quelque chose de nous attend, là-haut, sur le buffet.
func _plan_morceau() -> void:
	# Une seule fois : après R, on repart du bac sans le revoir.
	if Monde.a(&"etirer") or Monde.lire("cuisine/morceau_vu", false):
		return
	Monde.noter("cuisine/morceau_vu", true)
	await get_tree().create_timer(0.8).timeout
	while is_inside_tree() and ombre.is_in_action():
		await get_tree().process_frame
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or not is_instance_valid(morceau):
		return
	ombre.bloquer_commandes(8.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueMorceauVu"
	niveau.add_child(cin)
	cin.demarrer(cam)
	_sur_le_morceau = true
	cin.plan(_m(8.0, 3.35, 1.35), _m(MORCEAU.x + 0.1, MORCEAU.y + 0.1, 0.72), 1.5, 42.0)
	await get_tree().create_timer(3.4).timeout
	_sur_le_morceau = false
	await cin.terminer(1.0)
	ombre.debloquer_commandes()


func _jaillir() -> void:
	_jaillit = true
	# On sort du blanc du tuyau, pas du noir d'une porte.
	var fondu := niveau.get_node_or_null(^"Arrivee") as CanvasLayer
	if fondu:
		fondu.visible = false
	_regler_oeil(1.0)
	robinet.chassee.connect(func(): _jaillit = false)
	robinet.jaillir(ombre)


func _oeil_du_but(oui: bool) -> void:
	_sur_la_porte = oui


## Les murs et les meubles sont dans le décor.
func _murs() -> void:
	pass


func _meubles() -> void:
	# Derrière la porte de la cave, un sol qu'on ne voit pas : passé tout juste,
	# on marche jusqu'à la sortie au lieu de tomber.
	_bloc("Sol_Palier", 5.1, 6.42, 5.1, 6.0, -0.1, 0.0, Color.BLACK).mesh = null


func _frigo() -> void:
	super()
	for nom in ["Frigo_Haut", "Frigo_Bas", "Frigo_Cote_1", "Frigo_Cote_2"]:
		get_node(nom).free()
	# Le bloc de la porte garde sa collision, qui fait l'ombre du capteur.
	(_corps_battant.get_parent() as MeshInstance3D).mesh = null
	_battant.get_node("Barre").free()
	_habiller(_battant, ["OBJ_Frigo_Porte", "OBJ_Frigo_Balconnets", "OBJ_Frigo_Poignee", "OBJ_Frigo_Dessin"])


func _seau() -> void:
	super()
	(seau.get_node("Visuel") as MeshInstance3D).mesh = null
	# Le décor le dessine à une autre place : on l'amène sur son corps, sans la
	# collision du décor (le corps a la sienne).
	for nom in ["SET_Seau", "SET_Serpilliere"]:
		var o := find_child(nom, true, false) as Node3D
		for c in o.find_children("*", "StaticBody3D", true, false):
			c.free()
		var ici := o.global_position - _m(SEAU_DECOR.x, SEAU_DECOR.y)
		o.reparent(seau, false)
		o.transform = Transform3D(Basis.IDENTITY, ici)
		# Le décor le fait un peu mince pour son ombre.
		o.transform = Transform3D(Basis.from_scale(Vector3(SEAU_LARGE, 1.0, SEAU_LARGE)), Vector3.ZERO) * o.transform


func _banc() -> void:
	super()
	banc.get_node("Visuel").free()
	_habiller(banc, ["OBJ_Banc"])


func _placard() -> void:
	super()
	(_corps_placard.get_parent() as MeshInstance3D).mesh = null
	_habiller(_porte_placard, ["OBJ_Placard_Porte"])


## Ces objets du décor ont leur origine sur celle de `porteur`.
func _habiller(porteur: Node3D, noms: Array) -> void:
	for nom: String in noms:
		var o := find_child(nom, true, false) as Node3D
		o.reparent(porteur, false)
		o.transform = Transform3D.IDENTITY


## Il s'habitue à mesure que la porte tourne.
func _regler_oeil(part: float) -> void:
	var x := smoothstep(angle_entrouvert, angle_ouvert, angle_battant())
	var vise := oeil_entrouvert.lerp(oeil_ouvert, x)
	if _jaillit:
		vise = oeil_robinet
	elif has_node(^"PorteLourde"):
		vise = oeil_effort
	elif _sur_le_morceau:
		vise = Vector2(oeil_robinet.x, 0.3)
	elif _sur_la_porte:
		vise = oeil_but
	_env.tonemap_exposure = lerpf(_env.tonemap_exposure, vise.x, part)
	_env.ambient_light_energy = lerpf(_env.ambient_light_energy, vise.y, part)
	_env.glow_intensity = lerpf(_env.glow_intensity, lerpf(eclat.x, eclat.y, x), part)


func _process(delta: float) -> void:
	if _env:
		_regler_oeil(1.0 - exp(-4.0 * delta))


## Son bruit ne la suit pas dans la cave.
func _exit_tree() -> void:
	Son.ambiance(&"", 0.0, 1.0)
