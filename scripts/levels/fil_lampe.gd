class_name FilLampe
extends MeshInstance3D
## Le fil de la lampe du bureau. Il court sur le plateau et disparaît derrière les
## tiroirs : on voit qu'elle est branchée, mais on ne voit ni la prise ni un fil à tirer
## (l'agent joueur, puis nous, avons cru qu'il fallait la débrancher).
## Il reste accroché à la lampe pendant sa chute : elle brille encore, au sol.
##
## Un tube, refait à chaque pas de la chute (`suivre`). Il ne fait pas d'ombre et n'arrête
## pas la lumière : le capteur de l'ombre et l'écran disent la même chose.

const RAYON := 0.0045
const COTES := 6
const PAS := 0.03
## Le chemin fixe : derrière les tiroirs, le bord du fond, puis devant le pot à crayons.
const DEPART: Array[Vector3] = [
	Vector3(4.64, 0.3, -3.976), Vector3(4.64, 0.68, -3.976), Vector3(4.62, 0.768, -3.94),
	Vector3(4.47, 0.766, -3.885), Vector3(4.32, 0.766, -3.807),
]
## Une fois la lampe au sol : le bord gauche du plateau, le fil qui pend, le parquet.
const BORD := Vector3(3.955, 0.768, -3.86)
const PEND := Vector3(3.915, 0.38, -3.875)
const SOL := Vector3(3.72, 0.008, -3.90)
const PLATEAU := 0.76

var _lampe: Node3D
var _attache: Vector3            # dans le repère de la lampe


static func creer(lampe: Node3D, matiere: Material) -> FilLampe:
	var f := FilLampe.new()
	f.name = "FilLampe"
	f._lampe = lampe
	f.material_override = matiere
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	# Il sort du socle par l'arrière, du côté des tiroirs.
	_attache = _lampe.to_local(_lampe.global_position + Vector3(0.075, 0.014, -0.085))
	suivre()


func suivre() -> void:
	var points := DEPART.duplicate()
	var ici := _lampe.to_global(_attache)
	if ici.x < BORD.x:
		var bas := clampf((PLATEAU - ici.y) / 0.6, 0.0, 1.0)
		points.append(BORD)
		points.append(BORD.lerp(ici, 0.4).lerp(PEND, bas))
		points.append(BORD.lerp(ici, 0.7).lerp(SOL, bas))
	points.append(ici)
	mesh = _tube(points)


func _tube(points: Array[Vector3]) -> ArrayMesh:
	var courbe := Curve3D.new()
	courbe.bake_interval = 0.01
	for i in points.size():
		var avant: Vector3 = points[maxi(i - 1, 0)]
		var apres: Vector3 = points[mini(i + 1, points.size() - 1)]
		var sens := (apres - avant).normalized()
		courbe.add_point(points[i], -sens * points[i].distance_to(avant) * 0.33, sens * points[i].distance_to(apres) * 0.33)
	var n := maxi(ceili(courbe.get_baked_length() / PAS), 2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		var t := courbe.sample_baked_with_rotation(courbe.get_baked_length() * i / n)
		for c in COTES:
			var a := TAU * c / COTES
			t.origin.y = maxf(t.origin.y, RAYON)
			var dehors := t.basis.x * cos(a) + t.basis.y * sin(a)
			st.set_normal(dehors)
			st.add_vertex(t.origin + dehors * RAYON)
	for i in n:
		for c in COTES:
			var a := i * COTES + c
			var b := i * COTES + (c + 1) % COTES
			for k: int in [a, b, a + COTES, b, b + COTES, a + COTES]:
				st.add_index(k)
	return st.commit()
