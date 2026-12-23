class_name TraceEtirement
extends MeshInstance3D
## L'aperçu de « s'étirer » : un ruban posé au sol le long du chemin que
## prendrait la flaque (calculé par la sonde de ShadowController, ou par la
## démonstration d'Absorption). Indépendant de son parent (top_level).

const SHADER := preload("res://shaders/trace_etirement.gdshader")
## Hauteur au-dessus du sol (évite le scintillement avec le sol).
const DECOLLE := 0.012

var _materiau: ShaderMaterial
var _chemin := PackedVector3Array()
var longueur := 0.0


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_materiau = ShaderMaterial.new()
	_materiau.shader = SHADER
	material_override = _materiau
	visible = false


## Trace le ruban le long de `chemin` (vide : le cache).
func montrer(chemin: PackedVector3Array, largeur: float) -> void:
	if chemin == _chemin:
		return
	_chemin = chemin
	if chemin.size() < 2:
		visible = false
		mesh = null
		longueur = 0.0
		return
	var sommets := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var u := 0.0
	for i in chemin.size():
		var a := chemin[maxi(i - 1, 0)]
		var b := chemin[mini(i + 1, chemin.size() - 1)]
		var dir := b - a
		dir.y = 0.0
		if dir.length() < 1e-4:
			dir = Vector3.FORWARD
		var cote := dir.normalized().cross(Vector3.UP) * largeur * 0.5
		if i > 0:
			u += chemin[i].distance_to(chemin[i - 1])
		var p := chemin[i] + Vector3.UP * DECOLLE
		sommets.append(p - cote)
		sommets.append(p + cote)
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 1.0))
		if i > 0:
			var k := (i - 1) * 2
			indices.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_TEX_UV] = uvs
	tableaux[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	mesh = m
	longueur = u
	_materiau.set_shader_parameter(&"longueur", u)
	_materiau.set_shader_parameter(&"apparition", 1.0)
	global_transform = Transform3D.IDENTITY
	visible = true


## Part du trajet tracée (0..1), pour la démonstration.
func apparaitre(part: float) -> void:
	_materiau.set_shader_parameter(&"apparition", part)
