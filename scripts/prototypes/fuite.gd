extends Node3D
## La fuite de la salle de bain (décor : tools/blender/fuite.py) : une nappe
## d'eau, et les gouttes qui tombent d'une marche à l'autre. Elle n'apparaît
## qu'à mesure que `front` avance (le chemin parcouru par l'eau, en mètres).

const NAPPE := preload("res://shaders/fuite_eau.gdshader")
const PLEINE := 100.0

var front := PLEINE:
	set(v):
		front = v
		for m in _matieres:
			m.set_shader_parameter(&"front", v)

## Le chemin de l'eau au bas de la dernière chute, et tout au bout (m).
var chemin_au_pied := 0.0
var bout := 0.0

var _matieres: Array[ShaderMaterial] = []
## [la bille, son rond dans l'eau, d'où elle tombe, chemin, chute, phase, période]
var _gouttes: Array = []
var _temps := 0.0


## `decor` : où sont les repères « Goutte_<chemin, cm>_<chute, cm> ».
func poser(nappe: MeshInstance3D, decor: Node) -> void:
	var eau := ShaderMaterial.new()
	eau.shader = NAPPE
	nappe.material_override = eau
	_matieres.append(eau)
	for uv: Vector2 in nappe.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		bout = maxf(bout, 1.0 - uv.y)
	var reperes := decor.find_children("Goutte_*", "Node3D", true, false)
	if reperes.is_empty():
		return
	# Des billes et des anneaux, au matériau standard : un shader de gouttes
	# en MultiMesh accompagnait un blocage de la puce graphique (23/12).
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.85, 0.92, 1.0)
	pale.roughness = 0.15
	var bille := SphereMesh.new()
	bille.radius = 0.0045
	bille.height = 0.009
	bille.radial_segments = 8
	bille.rings = 4
	bille.material = pale
	var rond := TorusMesh.new()
	rond.inner_radius = 0.036
	rond.outer_radius = 0.04
	rond.rings = 20
	rond.ring_segments = 4
	rond.material = pale
	for i in reperes.size():
		var mots := String(reperes[i].name).split("_")
		var chemin := mots[1].to_float() / 100.0
		var chute := mots[2].to_float() / 100.0
		chemin_au_pied = maxf(chemin_au_pied, chemin + chute)
		var g: Array = []
		for forme: Mesh in [bille, rond]:
			var v := MeshInstance3D.new()
			v.mesh = forme
			v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			v.visible = false
			add_child(v)
			g.append(v)
		g.append_array([(reperes[i] as Node3D).global_position, chemin, chute, fposmod(i * 0.618, 1.0), 0.7 + 0.45 * fposmod(i * 0.377, 1.0)])
		_gouttes.append(g)


## Sur un carrelage clair, l'eau se lit en sombre.
func sur_carrelage() -> void:
	_matieres[0].set_shader_parameter(&"force_reflet", 0.45)
	_matieres[0].set_shader_parameter(&"opacite", 0.75)


## Elle se forme sous le nez de la marche, tombe, et fait un rond dans la flaque.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_temps += delta
	for g: Array in _gouttes:
		var bille: MeshInstance3D = g[0]
		var rond: MeshInstance3D = g[1]
		var depart: Vector3 = g[2]
		var chute: float = g[4]
		var periode: float = g[6]
		var t := fposmod(_temps + g[5] * periode, periode)
		var gonfle := periode * 0.45
		var tombe := maxf(t - gonfle, 0.0)
		var duree := sqrt(2.0 * chute / 9.81)
		var venue: bool = g[3] <= front
		bille.visible = venue and t > 0.02 and tombe < duree
		if bille.visible:
			var taille := clampf(t / gonfle, 0.1, 1.0)
			bille.scale = Vector3(taille, taille * (1.0 + 5.0 * tombe), taille)
			bille.global_position = depart + Vector3.DOWN * (4.905 * tombe * tombe + 0.004)
		var age := (tombe - duree) / 0.3
		rond.visible = venue and age > 0.0 and age < 1.0
		if rond.visible:
			var large := 0.2 + 0.8 * sqrt(age)
			rond.scale = Vector3(large, 0.6 * (1.0 - age) + 0.05, large)
			rond.global_position = depart + Vector3.DOWN * (chute - 0.004)
