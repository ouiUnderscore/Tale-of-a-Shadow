class_name EcharpeOmbre
extends Node3D
## Les deux pans de l'écharpe au vent (26/12), créés par SpiritAnimator.
##
## Chaque pan est une chaîne de points qui traîne derrière elle : il file quand elle
## court, monte quand elle tombe, et flotte tout seul à l'arrêt, comme de l'encre dans
## l'eau. Ce n'est qu'une image : ni la lumière ni les collisions ne la voient.
##
## Calculs à l'échelle 1 (m), quelle que soit sa taille dans la pièce.

const N := 9
## Où les pans sortent du tour de cou (modèle, m), leur longueur et leur largeur.
const PANS := [
	{"depart": Vector3(0.055, 0.655, 0.105), "long": 1.05, "large": 0.1, "graine": 12, "vers": Vector3(0.35, 0.2, 1.0)},
	{"depart": Vector3(-0.02, 0.63, 0.115), "long": 0.74, "large": 0.088, "graine": 17, "vers": Vector3(-0.15, -0.35, 1.0)},
]
## L'air la freine ; son poids ; le petit vent qui la porte à l'arrêt.
const AIR := 7.0
const POIDS := 2.2
const VENT := 1.5
const PAS := 1.0 / 90.0

## Le squelette qui la porte, et l'échelle du modèle.
var os: Skeleton3D
var taille := 1.4
## Sa taille dans la pièce (`echelle` de l'ombre).
var echelle := 1.0
## La surface de l'encre quand elle est dans sa flaque (Plongee) ; rien : elle est debout.
var surface := Vector3.INF

var _pans: Array[MeshInstance3D] = []
var _pos: Array[PackedVector3Array] = []
var _avant: Array[PackedVector3Array] = []
var _t := 0.0
var _reste := 0.0
var _part := 1.0
var _cou := -1
var _repos_cou := Transform3D.IDENTITY
static var _grille: ArrayMesh


func _init() -> void:
	name = &"Echarpe"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10      # après la pose du corps


func _ready() -> void:
	_cou = os.find_bone("Neck")
	_repos_cou = os.get_bone_global_rest(_cou).affine_inverse()
	for p: Dictionary in PANS:
		var m := MeshInstance3D.new()
		m.mesh = _tisser()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		var mat := matiere()
		mat.set_shader_parameter(&"pan", true)
		mat.set_shader_parameter(&"lambeaux", _user(p["graine"]))
		m.material_override = mat
		add_child(m)
		_pans.append(m)
		_pos.append(PackedVector3Array())
		_avant.append(PackedVector3Array())


## La matière de l'écharpe (le tour de cou prend la même).
static func matiere() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/echarpe.gdshader")
	return mat


## La grille d'un pan : u le long, v en travers ; le shader la met en place.
static func _tisser() -> ArrayMesh:
	if _grille:
		return _grille
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 33:
		for j in 5:
			st.set_uv(Vector2(i / 32.0, j / 4.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(i / 32.0, j / 4.0, 0))
	for i in 32:
		for j in 4:
			var a := i * 5 + j
			for q in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				st.add_index(q)
	_grille = st.commit()
	return _grille


## Ce que le temps a laissé du tissu : des bouts en longues mèches, des bords mangés,
## quelques trous (1 : il en reste).
static func _user(graine: int) -> ImageTexture:
	var hasard := FastNoiseLite.new()
	hasard.seed = graine
	hasard.frequency = 1.0
	hasard.fractal_type = FastNoiseLite.FRACTAL_NONE
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var trous := []
	for i in 3:
		trous.append([Vector2(rng.randf_range(0.3, 0.8), rng.randf_range(-0.5, 0.5)), Vector2(rng.randf_range(0.014, 0.026), rng.randf_range(0.1, 0.22))])
	var im := Image.create_empty(192, 32, true, Image.FORMAT_L8)
	for y in 32:
		var v := (y + 0.5) / 16.0 - 1.0
		var bout := 0.82 + 0.4 * hasard.get_noise_1d(v * 1.7 + 5.0) + 0.05 * hasard.get_noise_1d(v * 6.0 + 40.0)
		for x in 192:
			var u := (x + 0.5) / 192.0
			var mange := 0.12 + 0.34 * hasard.get_noise_1d(u * 7.0 + (20.0 if v > 0.0 else 60.0)) + 0.1 * hasard.get_noise_1d(u * 23.0 + 90.0)
			var reste := minf((minf(bout, 0.985) - u) * 14.0, (1.0 - maxf(mange, 0.03) * smoothstep(0.05, 0.45, u) - absf(v)) * 5.0)
			for t: Array in trous:
				reste = minf(reste, ((Vector2(u, v) - t[0]) / t[1]).length() * 1.2 - 1.2)
			im.set_pixel(x, y, Color.WHITE * clampf(reste + 0.5, 0.0, 1.0))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _process(delta: float) -> void:
	visible = os.is_visible_in_tree()
	if not visible:
		_pos[0] = PackedVector3Array()
		return
	_t += delta
	var corps := os.get_global_transform_interpolated()
	var cou := corps * os.get_bone_global_pose(_cou) * _repos_cou
	var e := echelle
	# Tête de flaque, elle est vue plus grosse : l'écharpe aussi.
	_part = clampf(corps.basis.get_scale().x / (taille * e), 0.05, 1.8)
	var droit := corps.basis.orthonormalized()
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE * e), cou * Vector3(0, 0.65, 0.0))
	_reste = minf(_reste + delta, 0.05)
	var tours := floori(_reste / PAS)
	_reste -= tours * PAS
	for i in PANS.size():
		_suivre(i, cou, e, droit, tours)


## Un pan : ses deux premiers points tiennent au cou, les autres suivent.
func _suivre(i: int, cou: Transform3D, e: float, droit: Basis, tours: int) -> void:
	var p: Dictionary = PANS[i]
	var ici := (cou * (p["depart"] as Vector3)) / e
	var dehors := (droit * (p["vers"] as Vector3)).normalized()
	var brin: float = p["long"] / (N - 1) * _part
	var q := _pos[i]
	var a := _avant[i]
	if q.is_empty() or q[0].distance_to(ici) > 1.5:
		q.resize(N)
		for j in N:
			q[j] = ici + dehors * brin * j - Vector3.UP * 0.02 * j * j * 0.3
		a = q.duplicate()
	var saut := ici - q[0]
	for tour in tours:
		q[0] += saut / tours
		q[1] = q[0] + dehors * brin
		for j in range(2, N):
			var u := float(j) / N
			# Le vent : derrière elle, un peu de côté, et il ondule.
			var onde := _t * 2.3 - u * 4.2 + i * 1.9
			var vent := droit * Vector3((0.55 if i == 0 else -0.3) + 0.9 * sin(onde), (0.6 if i == 0 else 0.0) + 0.8 * sin(onde * 0.8 + 1.0), 1.0) * VENT
			var v := (q[j] - a[j]) / PAS
			v += ((vent - v) * AIR - Vector3.UP * POIDS) * PAS
			a[j] = q[j]
			q[j] += v.limit_length(40.0) * PAS
		for k in 3:
			for j in range(2, N):
				var d := q[j] - q[j - 1]
				q[j] = q[j - 1] + d * minf(1.0, brin / maxf(d.length(), 1e-4))
			for j in range(2, N - 1):
				q[j] = q[j].lerp((q[j - 1] + q[j + 1]) * 0.5, 0.12)
		_ecarter(q, cou, e, droit)
	if tours == 0:
		q[0] = ici
		q[1] = ici + dehors * brin
	_pos[i] = q
	_avant[i] = a
	_montrer(i, droit, p["large"] * _part, e)


## Elle ne traverse ni son dos, ni sa tête, ni le sol.
func _ecarter(q: PackedVector3Array, cou: Transform3D, e: float, droit: Basis) -> void:
	if _part < 0.6:
		return
	var tete := cou * Vector3(0, 0.8, 0) / e
	var dos := cou * Vector3(0, 0.5, 0) / e
	# Elle traîne au sol, ou flotte sur l'encre ; le cou au fond, elle coule avec lui.
	var pieds := os.global_position.y / e + 0.03
	if surface.is_finite():
		pieds = surface.y / e + 0.03
		pieds -= maxf(pieds - q[0].y - 0.3 * _part, 0.0)
	for j in range(2, N):
		var d := q[j] - tete
		if d.length() < 0.33 * _part:
			q[j] = tete + d.normalized() * 0.33 * _part
		d = q[j] - dos
		d.y *= 0.45
		if d.length() < 0.19 * _part:
			q[j] += (droit.z * 0.4 + d.normalized()).normalized() * (0.19 * _part - d.length())
		q[j].y = maxf(q[j].y, pieds)


func _montrer(i: int, droit: Basis, large: float, e: float) -> void:
	var o := global_position / e
	var pts := PackedVector3Array()
	var tr := PackedVector3Array()
	var w := (droit * Vector3(0.25 if i == 0 else -0.35, 1.0, 0.1)).normalized()
	for j in N:
		var t := (_pos[i][mini(j + 1, N - 1)] - _pos[i][maxi(j - 1, 0)]).normalized()
		w = (w - t * w.dot(t)).normalized()
		pts.append(_pos[i][j] - o)
		tr.append(w.rotated(t, 0.5 * sin(_t * 1.7 - j * 0.6 + i * 2.0) * j / N))
	var mat := _pans[i].material_override as ShaderMaterial
	mat.set_shader_parameter(&"points", pts)
	mat.set_shader_parameter(&"travers", tr)
	mat.set_shader_parameter(&"largeur", large)
	if surface.is_finite():
		var s := surface / e - o
		mat.set_shader_parameter(&"plan_sol", Vector4(0, 1, 0, -s.y))
		mat.set_shader_parameter(&"haut_sol", Vector3.UP)
		mat.set_shader_parameter(&"centre_sol", s)
	else:
		mat.set_shader_parameter(&"plan_sol", Vector4(0, 0, 0, 1))
		mat.set_shader_parameter(&"haut_sol", Vector3.ZERO)
