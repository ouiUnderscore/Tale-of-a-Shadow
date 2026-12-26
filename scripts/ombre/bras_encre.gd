class_name BrasEncre
extends "res://scripts/pieces/bras_robinet.gd"
## Un bras qu'elle tend (25/12) : vers son corps derrière la vitre, autour d'un morceau
## d'elle, vers la buée d'un miroir, à la surface de sa flaque. Le tube et la main sont
## ceux du robinet, à sa taille à elle ; il prolonge sa main, ou sort de l'encre.
##
## Tout près (`le_sien`), pas de bras en plus : c'est le sien qui y va (spirit_animator.gd).

var ombre: ShadowController
## -1 : à gauche, 1 : à droite.
var cote := 1.0
## Où va la main (monde), et ce qu'elle a fait du chemin (0 : rentrée, 1 : elle y est).
var cible := Vector3.ZERO
var part := 0.0
var agite := 0.25
## La main se ferme (0 à 1), ou ne garde que l'index tendu.
var serre := 0.0
var index := 0.0
## Le tube : son rayon à l'épaule et au poignet (m) ; la taille de la main.
var gros := Vector2(0.013, 0.007)
var paume := 0.62
## D'où le bras arrive sur la cible (en part de sa longueur).
var arrivee := Vector3(0.0, 0.12, 0.0)
## Vers où il quitte l'épaule.
var part_vers := Vector3.UP

## Son vrai bras fait le geste ; rien d'autre n'est dessiné.
var le_sien := false

var _os: Skeleton3D


func _init() -> void:
	name = &"BrasEncre"
	process_priority = 20      # après son corps


func _ready() -> void:
	super()
	var encre := ShaderMaterial.new()
	encre.shader = preload("res://shaders/spirit_ink.gdshader")
	encre.set_shader_parameter(&"ripple", 0.0)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.material_override = encre
	_os = ombre.get_node(^"Spirit").find_children("*", "Skeleton3D", true, false).front()


## Un bras de plus pour `elle`, posé dans `parent`.
static func tendre(parent: Node, elle: ShadowController, quel_cote: float, vers: Vector3) -> BrasEncre:
	var b := BrasEncre.new()
	b.ombre = elle
	b.cote = quel_cote
	b.cible = vers
	parent.add_child(b)
	return b


## Pareil, avec le bras qu'elle a déjà : pour ce qui est à sa portée.
static func tendre_le_sien(parent: Node, elle: ShadowController, quel_cote: float, vers: Vector3) -> BrasEncre:
	var b := tendre(parent, elle, quel_cote, vers)
	b.le_sien = true
	elle.get_node(^"Spirit").bras_tendus["L" if quel_cote < 0.0 else "R"] = b
	return b


## Le bras se tend (ou rentre) jusqu'à `x`, d'un ressort.
func aller(x: float, duree: float) -> Tween:
	var t := create_tween()
	t.tween_property(self, "part", x, duree).set_trans(Tween.TRANS_BACK if x > part else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if x > part else Tween.EASE_IN_OUT)
	return t


## Il rentre, et n'est plus là.
func rentrer(duree := 0.35) -> void:
	aller(0.0, duree).tween_callback(queue_free)


## Debout, de sa main ; en flaque, du milieu de son avant-bras : la rallonge le recouvre.
func depart() -> Vector3:
	var c := "L" if cote < 0.0 else "R"
	var main := _os.get_bone_global_pose(_os.find_bone("Hand_" + c)).origin
	if ombre.form == ShadowController.Form.FLAT:
		main = main.lerp(_os.get_bone_global_pose(_os.find_bone("Forearm_" + c)).origin, 0.5)
	return _os.global_transform * main


func _process(delta: float) -> void:
	if not is_instance_valid(ombre):
		queue_free()
		return
	_t += delta
	_maj(_t)


## Sa main à elle se fond dans le bras qui la prolonge : sinon, une boule en son milieu.
func _fondre_la_main(reste: float) -> void:
	if is_instance_valid(_os) and is_instance_valid(ombre) and not le_sien and (reste >= 1.0 or ombre.form == ShadowController.Form.FLAT):
		_os.set_bone_pose_scale(_os.find_bone("Hand_L" if cote < 0.0 else "Hand_R"), Vector3.ONE * maxf(reste, 0.05))


func _exit_tree() -> void:
	_fondre_la_main(1.0)


func _maj(_quand: float) -> void:
	_im.clear_surfaces()
	_masse.visible = false
	_main.visible = false
	_fondre_la_main(1.0 - clampf(part * 5.0, 0.0, 1.0))
	if ombre == null or part <= 0.01 or le_sien:
		return
	var a := depart()
	_bras(a, a.lerp(cible, part), agite, gros.x, gros.y, true, serre, paume, arrivee, part_vers)
	if ombre.form == ShadowController.Form.FLAT:      # le raccord, arrondi
		_masse.visible = true
		_masse.global_position = a
		_masse.scale = Vector3.ONE * gros.x * 0.88
	if index > 0.0:
		for i in [0, 2]:
			_doigts[i].rotation.x = lerpf(_doigts[i].rotation.x, 2.1, index)
		_doigts[1].rotation.x = lerpf(_doigts[1].rotation.x, 0.0, index)
	_tube.visible = _im.get_surface_count() > 0
