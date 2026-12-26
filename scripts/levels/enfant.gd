class_name EnfantEndormi
extends Node3D
## L'enfant (26/12) : il dort dans son pyjama de renard ; la tempête le soulève et
## l'emporte (PrologueEclair). Il a le squelette, la taille et la silhouette de l'ombre
## (blender/build_enfant.py) : c'est la sienne.
##
## Mêmes conventions que spirit_animator.gd : l'avant est -Z ; un angle positif autour
## de X envoie un membre vers l'avant ; « _ » désigne les deux côtés.

const MODELE := preload("res://assets/models/enfant.glb")
const MATIERE := preload("res://shaders/dissolution_enfant.gdshader")

## Son échelle dans la chambre : celle de l'ombre quand elle se sépare (0,68 × 1,4).
const TAILLE := 0.952

const POSES := {
	# Sur le côté, en boule, bordé : les deux mains sous la couverture.
	&"dort": {
		"Spine": Vector3(-0.12, 0, 0), "Neck": Vector3(-0.05, 0, 0), "Head": Vector3(-0.08, 0.0, 0.06),
		"UpperArm_L": Vector3(0.25, 0, 0.0), "Forearm_L": Vector3(0.6, 0, 0),
		"UpperArm_R": Vector3(0.6, 1.2, 0), "Forearm_R": Vector3(0.3, 0, 0),
		"Thigh_L": Vector3(0.85, 0, 0), "Shin_L": Vector3(-1.05, 0, 0),
		"Thigh_R": Vector3(0.55, 0, 0), "Shin_R": Vector3(-0.8, 0, 0),
		"Ear_1_L": Vector3(0.0, 0, 0.4), "Ear_2_R": Vector3(0.1, 0, -0.75)},
	# Soulevé, tout mou : la tête sur l'épaule, les membres qui pendent. Ses oreilles
	# restent droites : on les reconnaît dans son ombre.
	&"souleve": {
		"Spine": Vector3(0.2, 0, 0), "Neck": Vector3(0.05, 0, 0.05), "Head": Vector3(0.05, 0.05, 0.24),
		"UpperArm_L": Vector3(-0.5, 0, -0.5), "Forearm_L": Vector3(0.25, 0, 0), "Hand_L": Vector3(-0.3, 0, 0),
		"UpperArm_R": Vector3(-0.35, 0, 0.6), "Forearm_R": Vector3(0.35, 0, 0), "Hand_R": Vector3(-0.2, 0, 0),
		"Thigh_L": Vector3(-0.15, 0, 0), "Shin_L": Vector3(-0.35, 0, 0), "Foot_L": Vector3(-0.3, 0, 0),
		"Thigh_R": Vector3(0.25, 0, 0), "Shin_R": Vector3(-0.7, 0, 0), "Foot_R": Vector3(-0.3, 0, 0),
		"Ear_1_": Vector3(0.0, 0, 0.05), "Ear_2_": Vector3(0.05, 0, 0)},
	# Tiré par les pieds, retenu par la main : tout s'étire, le bras droit au-dessus de la tête.
	&"retenu": {
		"Spine": Vector3(0.1, 0, 0.08), "Neck": Vector3(0.05, 0, 0), "Head": Vector3(-0.1, -0.35, 0.3),
		"UpperArm_L": Vector3(-0.3, 0, -0.05), "Forearm_L": Vector3(0.3, 0, 0), "Hand_L": Vector3(-0.2, 0, 0),
		"UpperArm_R": Vector3(2.85, 0, 0.25), "Forearm_R": Vector3(0.1, 0, 0), "Hand_R": Vector3(-0.2, 0, 0),
		"Thigh_L": Vector3(-0.1, 0, 0), "Shin_L": Vector3(-0.3, 0, 0), "Foot_L": Vector3(-0.5, 0, 0),
		"Thigh_R": Vector3(0.2, 0, 0), "Shin_R": Vector3(-0.55, 0, 0), "Foot_R": Vector3(-0.5, 0, 0),
		"Ear_1_": Vector3(-0.3, 0, 0.2), "Ear_2_": Vector3(-0.3, 0, 0)},
}

## 0 : il est là ; 1 : il n'en reste rien.
var emporte := 0.0:
	set(x):
		emporte = x
		for m in _matieres:
			m.set_shader_parameter(&"progression", x)
		visible = x < 0.999
## La main que son ombre tient : ce qui disparaît en dernier.
var main_tenue := "Hand_R"
## Il flotte : ses membres balancent.
var flotte := 0.0

var os: Skeleton3D
var _echarpe: MeshInstance3D
var _matieres: Array[ShaderMaterial] = []
var _angles := {}
var _pose: Dictionary = POSES[&"dort"]
var _vite := 60.0
var _axes := {}
var _t := 0.0


func _init() -> void:
	name = &"Enfant"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var modele := MODELE.instantiate()
	add_child(modele)
	os = modele.find_children("*", "Skeleton3D", true, false).front()
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		var mat := ShaderMaterial.new()
		mat.shader = MATIERE
		var laine := m.name.contains("Corps") or m.name.contains("Echarpe")
		mat.set_shader_parameter(&"rugosite", 0.95 if laine else 0.62)
		mat.set_shader_parameter(&"duvet", 0.16 if laine else 0.05)
		m.material_override = mat
		_matieres.append(mat)
	for i in os.get_bone_count():
		var inv := os.get_bone_global_rest(i).basis.orthonormalized().inverse()
		_axes[os.get_bone_name(i)] = [(inv * Vector3.RIGHT).normalized(), (inv * Vector3.UP).normalized(), (inv * Vector3.BACK).normalized()]
		_angles[os.get_bone_name(i)] = Vector3.ZERO
	_echarpe = modele.find_child("Enfant_Echarpe", true, false) as MeshInstance3D
	poser(&"dort", 0.0)
	_process(0.0)


## Prend une pose (POSES), en `duree` secondes environ. Couché, son écharpe est rentrée :
## son nœud traversait la couverture à l'épaule. L'éclair blanc cache le changement.
func poser(nom: StringName, duree := 0.6) -> void:
	_echarpe.visible = nom != &"dort"
	_pose = POSES[nom]
	_vite = 3.0 / maxf(duree, 0.001)
	if duree <= 0.0:
		for n: String in _angles:
			_angles[n] = _valeur(n)


## Son ombre sur le mur : elle y est, ou elle s'en est allée.
func faire_ombre(oui: bool) -> void:
	for m: MeshInstance3D in os.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Son corps en boudins [de, à, rayon] (monde) : ce que sa couverture recouvre.
func boudins() -> Array:
	var L := []
	for q: Array in [["Hips", "Spine", 0.125], ["Spine", "Neck", 0.12], ["UpperArm_L", "Forearm_L", 0.05], ["UpperArm_R", "Forearm_R", 0.055],
			["Forearm_L", "Hand_L", 0.05], ["Thigh_L", "Shin_L", 0.075], ["Thigh_R", "Shin_R", 0.075], ["Shin_L", "Foot_L", 0.062],
			["Shin_R", "Foot_R", 0.062],
			["Forearm_R", "Hand_R", 0.055], ["Foot_L", "Foot_L", 0.1], ["Foot_R", "Foot_R", 0.1], ["Hand_L", "Hand_L", 0.07], ["Hand_R", "Hand_R", 0.075]]:
		L.append([_os_ici(q[0]), _os_ici(q[1]), float(q[2]) * TAILLE])
	return L


func _os_ici(n: String) -> Vector3:
	return os.global_transform * os.get_bone_global_pose(os.find_bone(n)).origin


## Où est sa main (monde).
func main_dans_le_monde(cote := "R") -> Vector3:
	var i := os.find_bone("Hand_" + cote)
	return os.global_transform * (os.get_bone_global_pose(i) * Vector3(0, 0.045, 0))


## Où est son pied (monde) : le bout du lien avec son ombre.
func pied_dans_le_monde(cote: String) -> Vector3:
	return _os_ici("Foot_" + cote)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var k := 1.0 - exp(-_vite * delta)
	var souffle := sin(_t * 1.7)
	for n: String in _angles:
		_angles[n] = (_angles[n] as Vector3).lerp(_valeur(n), k)
		var a: Vector3 = _angles[n]
		if n == "Spine":
			a.x += 0.03 * souffle
		elif n == "Head":
			a.x += 0.018 * sin(_t * 1.7 - 0.5)
		if flotte > 0.0 and n != "Hips":
			# Chacun à son rythme, les bouts plus que la racine.
			var g := float(n.hash() % 100) * 0.1
			a += Vector3(sin(_t * 2.3 + g), 0.0, 0.6 * sin(_t * 1.9 + g * 1.7)) * 0.13 * flotte
		var axes: Array = _axes[n]
		var i := os.find_bone(n)
		os.set_bone_pose_rotation(i, os.get_bone_rest(i).basis.get_rotation_quaternion()
				* Quaternion(axes[1], a.y) * Quaternion(axes[0], a.x) * Quaternion(axes[2], a.z))
	if emporte > 0.0:
		var la := os.get_bone_global_pose(os.find_bone(main_tenue)).origin
		for m in _matieres:
			m.set_shader_parameter(&"garde", la)


func _valeur(n: String) -> Vector3:
	if _pose.has(n):
		return _pose[n]
	var sym := n.substr(0, n.length() - 1)
	if (n.ends_with("_L") or n.ends_with("_R")) and _pose.has(sym):
		var v: Vector3 = _pose[sym]
		return Vector3(v.x, v.y, -v.z if n.ends_with("_L") else v.z)
	return Vector3.ZERO
