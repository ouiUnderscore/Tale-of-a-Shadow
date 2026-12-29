class_name GouttesEncre
extends Node3D
## De petites gouttes d'encre qui la quittent et retombent (29/12) : quand elle s'ébroue.
## Quelques billes noires réutilisées, posées dans le monde ; aucune quand rien ne vole.

const NOMBRE := 28
const PESANTEUR := 9.0

## Leur taille, et le sol où elles s'écrasent (m).
var echelle := 1.0
var sol := -INF

var _billes: Array[MeshInstance3D] = []
var _vitesses := PackedVector3Array()
var _ages := PackedFloat32Array()
var _durees := PackedFloat32Array()
var _suivante := 0


func _init() -> void:
	name = &"GouttesEncre"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(false)


func _ready() -> void:
	var boule := SphereMesh.new()
	boule.radius = 0.5
	boule.height = 1.0
	boule.radial_segments = 10
	boule.rings = 5
	var encre := StandardMaterial3D.new()
	encre.albedo_color = Color(0.004, 0.004, 0.007)
	encre.roughness = 0.08
	encre.disable_fog = true
	boule.material = encre
	for i in NOMBRE:
		var b := MeshInstance3D.new()
		b.mesh = boule
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		add_child(b)
		_billes.append(b)
	_vitesses.resize(NOMBRE)
	_ages.resize(NOMBRE)
	_durees.resize(NOMBRE)


## Une goutte part de `d_ou` à la vitesse `v` (monde).
func lancer(d_ou: Vector3, v: Vector3, duree := 0.7) -> void:
	var b := _billes[_suivante]
	b.global_position = d_ou
	b.visible = true
	b.set_meta(&"taille", randf_range(0.022, 0.045) * echelle)
	_vitesses[_suivante] = v
	_ages[_suivante] = 0.0
	_durees[_suivante] = duree
	_suivante = (_suivante + 1) % NOMBRE
	set_process(true)


func volent() -> int:
	return _billes.filter(func(b: MeshInstance3D) -> bool: return b.visible).size()


func _process(delta: float) -> void:
	var reste := false
	for i in NOMBRE:
		var b := _billes[i]
		if not b.visible:
			continue
		_ages[i] += delta
		var u := _ages[i] / _durees[i]
		if u >= 1.0:
			b.visible = false
			continue
		reste = true
		_vitesses[i] += Vector3.DOWN * PESANTEUR * echelle * delta
		var p := b.global_position + _vitesses[i] * delta
		var taille: float = b.get_meta(&"taille")
		if p.y < sol + taille * 0.3:
			# Au sol, elle s'étale et sèche.
			p.y = sol + taille * 0.2
			_vitesses[i] = Vector3.ZERO
			b.global_basis = Basis.from_scale(Vector3(1.5, 0.35, 1.5) * taille * (1.0 - smoothstep(0.6, 1.0, u)))
		else:
			b.global_basis = Basis.from_scale(Vector3.ONE * taille * (1.0 - smoothstep(0.8, 1.0, u)))
		b.global_position = p
	if not reste:
		set_process(false)
