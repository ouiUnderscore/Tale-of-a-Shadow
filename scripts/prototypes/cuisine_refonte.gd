extends "res://scripts/prototypes/cuisine_grise.gd"
## La cuisine refaite (refonte du 23/12), avec son décor
## (tools/blender/cuisine_refonte.py). Le jeu est celui du prototype gris,
## validé : la lampe, le battant, le tabouret et leurs collisions en viennent.
## Ici on ne fait qu'habiller, et arriver dans le bac de l'évier.

const FOND_PERRON := preload("res://assets/levels/cuisine/cuisine_vue_fond_diff_1k.jpg")
const FOND_NUIT := preload("res://assets/levels/cuisine/cuisine_vue_fond_nuit_diff_1k.jpg")
## Au fond du bac, sous le robinet.
const EVIER := Vector3(8.85, 5.67, 0.76)

## L'œil (exposition) et la nuit de la pièce (ambiance), frigo entrouvert puis
## grand ouvert. Rendu seulement : le capteur n'en dépend pas.
@export var oeil_entrouvert := Vector2(1.7, 0.16)
@export var oeil_ouvert := Vector2(0.85, 0.24)

var _env: Environment


func _preparer() -> void:
	super()
	_env = (niveau.get_node("WorldEnvironment") as WorldEnvironment).environment
	_regler_oeil(1.0)
	ombre.poser_depart(Transform3D(Basis.IDENTITY, _m(EVIER.x, EVIER.y, EVIER.z)))
	poser_vue(find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D, FOND_PERRON, FOND_NUIT)


func _entrer() -> void:
	ombre.peut_etirer = false
	ombre.sonder_etirement = false
	Son.ambiance(&"cuisine", 0.0, 1.5)
	_message("La cuisine refaite.  R : tout recommencer", Control.PRESET_TOP_RIGHT, 16)


## Les murs et les meubles sont dans le décor.
func _murs() -> void:
	pass


func _meubles() -> void:
	pass


func _frigo() -> void:
	super()
	for nom in ["Frigo_Haut", "Frigo_Bas", "Frigo_Cote_1", "Frigo_Cote_2"]:
		get_node(nom).free()
	# Le bloc de la porte garde sa collision, qui fait l'ombre du capteur.
	(_corps_battant.get_parent() as MeshInstance3D).mesh = null
	_battant.get_node("Barre").free()
	_habiller(_battant, ["OBJ_Frigo_Porte", "OBJ_Frigo_Poignee", "OBJ_Frigo_Dessin"])


func _tabouret() -> void:
	super()
	(tabouret.get_node("Visuel") as MeshInstance3D).mesh = null
	_habiller(tabouret, ["OBJ_Tabouret", "OBJ_Tabouret_Cercles", "OBJ_Tabouret_Coussin"])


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
	_env.tonemap_exposure = lerpf(_env.tonemap_exposure, vise.x, part)
	_env.ambient_light_energy = lerpf(_env.ambient_light_energy, vise.y, part)


func _process(delta: float) -> void:
	if _env:
		_regler_oeil(1.0 - exp(-4.0 * delta))


## Son bruit ne la suit pas dans la cave.
func _exit_tree() -> void:
	Son.ambiance(&"", 0.0, 1.0)
