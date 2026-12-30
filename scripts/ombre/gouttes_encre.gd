class_name GouttesEncre
extends Node3D
## De petites gouttes d'encre qui la quittent (29/12). Quand elle s'ébroue, elles
## retombent (`lancer`) ; quand la lumière la brûle, elles montent et s'évaporent
## (`evaporer`). Quelques billes noires réutilisées, posées dans le monde ; aucune quand
## rien ne vole.

const NOMBRE := 28
const PESANTEUR := 9.0

## Leur taille, et le sol où elles s'écrasent (m).
var echelle := 1.0
var sol := -INF
## Ce qui s'évapore ne se voit pas plus petit (m) : dans le salon, la caméra est loin.
var au_moins := 0.0

var _billes: Array[MeshInstance3D] = []
var _vitesses := PackedVector3Array()
var _ages := PackedFloat32Array()
var _durees := PackedFloat32Array()
var _poids := PackedFloat32Array()    # 1 : elle retombe ; sous 0 : elle monte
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
	_poids.resize(NOMBRE)


## Une goutte part de `d_ou` à la vitesse `v` (monde).
func lancer(d_ou: Vector3, v: Vector3, duree := 0.7) -> void:
	var b := _billes[_suivante]
	b.global_position = d_ou
	b.visible = true
	b.set_meta(&"taille", randf_range(0.022, 0.045) * echelle)
	_vitesses[_suivante] = v
	_ages[_suivante] = 0.0
	_durees[_suivante] = duree
	_poids[_suivante] = 1.0
	_suivante = (_suivante + 1) % NOMBRE
	set_process(true)


## Une goutte se détache en `d_ou`, monte en se tordant et disparaît.
func evaporer(d_ou: Vector3, vers: Vector3) -> void:
	var taille := randf_range(0.07, 0.13) * echelle
	var fois := maxf(au_moins / (0.1 * echelle), 1.0)      # plus grosse, elle monte aussi plus haut
	lancer(d_ou, (vers * 0.25 + Vector3.UP * randf_range(0.55, 0.95)) * echelle * fois, randf_range(0.7, 1.1))
	var i := (_suivante - 1 + NOMBRE) % NOMBRE
	_poids[i] = -0.07
	_billes[i].set_meta(&"taille", taille * fois)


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
		_vitesses[i] += Vector3.DOWN * PESANTEUR * _poids[i] * echelle * delta
		var p := b.global_position + _vitesses[i] * delta
		var taille: float = b.get_meta(&"taille")
		if _poids[i] < 0.0:
			# Elle s'étire en montant, et il n'en reste rien.
			p.x += 0.12 * echelle * sin(_ages[i] * 11.0 + i * 1.7) * delta
			b.global_basis = Basis.from_scale(Vector3(0.8, 1.25, 0.8) * taille * smoothstep(0.0, 0.12, u) * (1.0 - u))
		elif p.y < sol + taille * 0.3:
			# Au sol, elle s'étale et sèche.
			p.y = sol + taille * 0.2
			_vitesses[i] = Vector3.ZERO
			b.global_basis = Basis.from_scale(Vector3(1.5, 0.35, 1.5) * taille * (1.0 - smoothstep(0.6, 1.0, u)))
		else:
			b.global_basis = Basis.from_scale(Vector3.ONE * taille * (1.0 - smoothstep(0.8, 1.0, u)))
		b.global_position = p
	if not reste:
		set_process(false)
