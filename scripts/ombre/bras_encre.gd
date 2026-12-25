class_name BrasEncre
extends "res://scripts/pieces/bras_robinet.gd"
## Un petit bras d'encre qu'elle tend dans une cinématique (25/12) : vers son corps
## derrière la vitre, autour d'un morceau d'elle, vers la buée d'un miroir. Le tube et
## la main sont ceux du robinet, à sa taille à elle.
##
## En flaque, il part du flanc de sa tête sortie ; debout, il prolonge sa main.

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
	if ombre.form == ShadowController.Form.HUMAN:
		_os = ombre.get_node(^"Spirit").find_children("*", "Skeleton3D", true, false).front()


## Un bras de plus pour `elle`, posé dans `parent`.
static func tendre(parent: Node, elle: ShadowController, quel_cote: float, vers: Vector3) -> BrasEncre:
	var b := BrasEncre.new()
	b.ombre = elle
	b.cote = quel_cote
	b.cible = vers
	parent.add_child(b)
	return b


## Le bras se tend (ou rentre) jusqu'à `x`, d'un ressort.
func aller(x: float, duree: float) -> Tween:
	var t := create_tween()
	t.tween_property(self, "part", x, duree).set_trans(Tween.TRANS_BACK if x > part else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if x > part else Tween.EASE_IN_OUT)
	return t


## Il rentre, et n'est plus là.
func rentrer(duree := 0.35) -> void:
	aller(0.0, duree).tween_callback(queue_free)


func depart() -> Vector3:
	if _os:
		return _os.global_transform * _os.get_bone_global_pose(_os.find_bone("Hand_L" if cote < 0.0 else "Hand_R")).origin
	return ombre._tete.epaule(cote)


func _process(delta: float) -> void:
	if not is_instance_valid(ombre):
		queue_free()
		return
	_t += delta
	_maj(_t)


func _maj(_quand: float) -> void:
	_im.clear_surfaces()
	_masse.visible = false
	_main.visible = false
	if ombre == null or part <= 0.01:
		return
	var a := depart()
	_bras(a, a.lerp(cible, part), agite, gros.x, gros.y, true, serre, paume, arrivee, part_vers)
	if index > 0.0:
		for i in [0, 2]:
			_doigts[i].rotation.x = lerpf(_doigts[i].rotation.x, 2.1, index)
		_doigts[1].rotation.x = lerpf(_doigts[1].rotation.x, 0.0, index)
	_tube.visible = _im.get_surface_count() > 0
