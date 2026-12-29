class_name TapisSouple
extends Node
## Tapis rond sous lequel la flaque peut se glisser : le tissu se soulève
## au-dessus d'elle, comme un chat sous une couverture.
##
## - Le disque importé (trop peu de sommets pour se déformer) est remplacé par
##   un disque dense de même taille ; le shader tapis_souple y creuse la bosse.
## - Le dessus marchable du tapis (corps « Dessus » créé au post-import) passe
##   sur `couche_dessus` : seule la forme humaine marche dessus, la flaque
##   passe dessous (ShadowController.human_only_layers).
## - Sous le tapis, l'ombre est cachée par le tissu : halo et silhouette
##   s'effacent (ShadowController.under_cover), son noir et ses yeux plissés se
##   voient à travers.
##   Le tapis est un occulteur, il la protège aussi de la lumière.
##
## Usage (dans le script du niveau) :
##     var tapis := TapisSouple.new()
##     tapis.tapis = $Decor/.../SET_Tapis
##     tapis.ombre = _shadow
##     add_child(tapis)

## Le tapis importé (disque plat, centré sur son origine).
@export var tapis: MeshInstance3D
@export var ombre: ShadowController
## Couche physique du dessus du tapis (marchable en forme humaine seulement).
@export_flags_3d_physics var couche_dessus: int = 64

@export_group("Bosse")
## Hauteur de la bosse pour une ombre à pleine encre, en mètres.
@export var hauteur_bosse: float = 0.105
## Rayon de la bosse pour une ombre à pleine encre, en mètres.
@export var rayon_bosse: float = 0.13
## Temps de réponse du tissu (la bosse traîne un peu derrière l'ombre).
@export var souplesse: float = 14.0
## Petit sursaut de la bosse quand on appuie sur saut sous le tapis.
@export var hauteur_sursaut: float = 0.03

@export_group("Maillage")
## Écart entre deux anneaux du disque dense, en mètres.
@export var pas_anneaux: float = 0.015
@export var segments: int = 288
## Largeur du cordon roulé qui borde le tapis, en mètres.
@export var largeur_bord: float = 0.04
## De combien le cordon du bord dépasse le dessus du tapis, en mètres.
@export var bombe_bord: float = 0.006

var _rayon: float
var _dessus: float
var _materiau: ShaderMaterial
var _centre := Vector2.ZERO
var _dir := Vector2.RIGHT
var _amplitude := 0.0
var _sursaut := 0.0
var _temps := 0.0
var _couvert := false
var _yeux := 0.0


func _ready() -> void:
	if tapis == null or tapis.mesh == null or ombre == null:
		push_warning("TapisSouple : tapis ou ombre manquant.")
		set_physics_process(false)
		return
	var aabb := tapis.mesh.get_aabb()
	_rayon = maxf(aabb.size.x, aabb.size.z) * 0.5
	_dessus = aabb.end.y
	_materiau = ShaderMaterial.new()
	_materiau.shader = preload("res://shaders/tapis_souple.gdshader")
	_materiau.set_shader_parameter(&"rayon_tapis", _rayon)
	var origine := tapis.get_active_material(0) as BaseMaterial3D
	if origine:
		_materiau.set_shader_parameter(&"albedo", origine.albedo_color)
		_materiau.set_shader_parameter(&"roughness", origine.roughness)
		if origine.albedo_texture:
			_materiau.set_shader_parameter(&"albedo_tex", origine.albedo_texture)
		if origine.roughness_texture:
			_materiau.set_shader_parameter(&"roughness_tex", origine.roughness_texture)
	tapis.mesh = _creer_disque(_rayon, aabb.position.y, _dessus)
	tapis.material_override = _materiau
	# Le tissu se soulève : il ne faut pas que Godot le coupe hors écran.
	tapis.extra_cull_margin = hauteur_bosse + hauteur_sursaut

	for corps in tapis.find_children("*", "StaticBody3D", false, false):
		if String(corps.name).begins_with("Dessus"):
			(corps as StaticBody3D).collision_layer = couche_dessus
	ombre.human_only_layers |= couche_dessus


func _physics_process(delta: float) -> void:
	_temps += delta
	var p := tapis.global_transform.affine_inverse() * ombre.global_position
	var pos := Vector2(p.x, p.z)
	var d := pos.length()
	var plate := ombre.form == ShadowController.Form.FLAT and ombre.morph < 0.5 and not ombre.is_dead
	var au_sol := p.y < _dessus + 0.01
	var s := ombre.get_blob_scale()
	var rayon := rayon_bosse * s

	# Bosse : dès que la flaque déborde sous le bord (le bord se soulève d'abord).
	var dessous := plate and au_sol and d < _rayon + rayon * 0.5
	var k := 1.0 - exp(-souplesse * delta)
	_amplitude = lerpf(_amplitude, 1.0 if dessous else 0.0, k)
	if dessous:
		_centre = _centre.lerp(pos, k) if _amplitude > 0.05 else pos

	var couvert := plate and au_sol and d < _rayon - rayon * 0.3
	if couvert != _couvert:
		_couvert = couvert
		ombre.under_cover = couvert
	if couvert and Input.is_action_just_pressed(&"jump"):
		_sursaut = 1.0
	_sursaut = move_toward(_sursaut, 0.0, delta * 4.0)

	# Marche : la bosse s'allonge dans le sens du mouvement et ondule à chaque pas.
	var v := Vector2(ombre.velocity.x, ombre.velocity.z)
	var vitesse := clampf(v.length() / maxf(ombre.flat_speed, 0.001), 0.0, 1.0)
	if v.length_squared() > 0.0001:
		var cible := v.normalized()
		_dir = _dir.slerp(cible, k).normalized() if _dir.dot(cible) > -0.99 else cible
	var pas := 1.0 + 0.08 * vitesse * sin(_temps * 16.0)
	var hop := hauteur_sursaut * sin(_sursaut * PI)

	_materiau.set_shader_parameter(&"bosse_centre", _centre)
	_materiau.set_shader_parameter(&"bosse_dir", _dir_locale(_dir))
	_materiau.set_shader_parameter(&"bosse_hauteur", (hauteur_bosse * s * pas + hop) * _amplitude)
	_materiau.set_shader_parameter(&"bosse_rayon", rayon)
	_materiau.set_shader_parameter(&"bosse_etirement", vitesse)
	_materiau.set_shader_parameter(&"hauteur_ref", hauteur_bosse)
	_yeux = move_toward(_yeux, 1.0 if couvert else 0.0, delta * 5.0)
	_materiau.set_shader_parameter(&"yeux", _yeux)


## Direction monde (xz) -> repère du tapis (s'il est tourné).
func _dir_locale(dir_monde: Vector2) -> Vector2:
	var l := tapis.global_basis.inverse() * Vector3(dir_monde.x, 0.0, dir_monde.y)
	var v := Vector2(l.x, l.z)
	return v.normalized() if v.length_squared() > 0.0001 else Vector2.RIGHT


## Disque épais, dessus maillé finement (anneaux concentriques), bord en
## cordon roulé, dessous simple. Faces avant dans le sens horaire (convention Godot).
func _creer_disque(rayon: float, bas: float, haut: float) -> ArrayMesh:
	var anneaux := maxi(ceili(rayon / pas_anneaux), 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var dirs: Array[Vector3] = []
	for j in segments + 1:
		var a := TAU * j / segments
		dirs.append(Vector3(cos(a), 0.0, sin(a)))

	# Dessus, jusqu'au cordon roulé du bord.
	var r_in := rayon - largeur_bord
	anneaux = maxi(ceili(r_in / pas_anneaux), 1)
	st.set_normal(Vector3.UP)
	var centre_haut := Vector3(0, haut, 0)
	for j in segments:
		var r1 := r_in / anneaux
		st.add_vertex(centre_haut)
		st.add_vertex(dirs[j] * r1 + centre_haut)
		st.add_vertex(dirs[j + 1] * r1 + centre_haut)
	for i in range(1, anneaux):
		var r0 := r_in * i / anneaux
		var r1 := r_in * (i + 1) / anneaux
		for j in segments:
			var a0 := dirs[j] * r0 + centre_haut
			var b0 := dirs[j + 1] * r0 + centre_haut
			var a1 := dirs[j] * r1 + centre_haut
			var b1 := dirs[j + 1] * r1 + centre_haut
			st.add_vertex(a0); st.add_vertex(a1); st.add_vertex(b0)
			st.add_vertex(b0); st.add_vertex(a1); st.add_vertex(b1)

	# Bord : un gros cordon tressé roulé, qui bombe au-dessus du dessus puis
	# redescend jusqu'au sol (profil r, y ; normales tirées du profil).
	var profil: Array[Vector2] = []
	var n_prof := 10
	for k in n_prof + 1:
		var a := PI * k / n_prof
		var r := r_in + largeur_bord * (1.0 - cos(a)) * 0.5
		var y := lerpf(haut, bas, smoothstep(0.35, 1.0, float(k) / n_prof)) + bombe_bord * sin(a)
		profil.append(Vector2(r, maxf(y, bas)))
	var normales: Array[Vector2] = []
	for k in profil.size():
		var t := profil[mini(k + 1, profil.size() - 1)] - profil[maxi(k - 1, 0)]
		normales.append(Vector2(-t.y, t.x).normalized())
	for k in profil.size() - 1:
		var p0 := profil[k]
		var p1 := profil[k + 1]
		var n0 := normales[k]
		var n1 := normales[k + 1]
		for j in segments:
			var a0 := dirs[j] * p0.x + Vector3(0, p0.y, 0)
			var b0 := dirs[j + 1] * p0.x + Vector3(0, p0.y, 0)
			var a1 := dirs[j] * p1.x + Vector3(0, p1.y, 0)
			var b1 := dirs[j + 1] * p1.x + Vector3(0, p1.y, 0)
			var na0 := dirs[j] * n0.x + Vector3(0, n0.y, 0)
			var nb0 := dirs[j + 1] * n0.x + Vector3(0, n0.y, 0)
			var na1 := dirs[j] * n1.x + Vector3(0, n1.y, 0)
			var nb1 := dirs[j + 1] * n1.x + Vector3(0, n1.y, 0)
			st.set_normal(na0); st.add_vertex(a0)
			st.set_normal(na1); st.add_vertex(a1)
			st.set_normal(nb0); st.add_vertex(b0)
			st.set_normal(nb0); st.add_vertex(b0)
			st.set_normal(na1); st.add_vertex(a1)
			st.set_normal(nb1); st.add_vertex(b1)

	# Dessous
	st.set_normal(Vector3.DOWN)
	var centre_bas := Vector3(0, bas, 0)
	for j in segments:
		st.add_vertex(centre_bas)
		st.add_vertex(dirs[j + 1] * rayon + centre_bas)
		st.add_vertex(dirs[j] * rayon + centre_bas)

	st.index()
	return st.commit()
