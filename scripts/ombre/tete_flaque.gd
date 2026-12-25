class_name TeteFlaque
extends Node3D
## La tête qui sort de la flaque quand elle s'arrête (25/12), créée par
## ShadowController : un dôme d'encre, ses yeux dessus, qui regarde et respire selon
## son humeur (Humeur). Dès qu'on bouge, elle se remet à plat.
##
## Ce n'est qu'une image : ni la lumière reçue ni les collisions ne changent, pour le
## jeu elle reste plate. Sous un meuble ou une porte, elle ne se lève pas.

## À l'échelle 1 (m) : sa tête, ses yeux.
const RAYON := 0.25
const HAUTEUR := 0.45
const DEMI_OEIL := 0.0775
const DEVANT := 0.0175
## La place des yeux : part de la hauteur, écart de chaque côté (rad).
const HAUT_YEUX := 0.66
const ECART_YEUX := 0.56
## La flaque a les yeux plus ouverts que l'ombre debout.
const PLUS_OUVERTS := 1.45
## Vue de loin, une tête de dessin animé : elle grossit pour qu'on lise ses yeux. Sa
## hauteur voulue à l'écran (part de l'image), et jusqu'où elle peut grossir.
const A_L_ECRAN := 0.045
const GROSSIE := 1.65
## Arrêtée depuis (s), elle lève la tête ; au premier pas, elle se couche en :
const ATTENTE := 0.35
const COUCHER := 0.09

var ombre: ShadowController
## 0 : à plat ; 1 : levée (elle dépasse un peu en se levant, comme un ressort).
var sortie := 0.0

var _elan := 0.0
var _arret := 0.0
var _avant := Vector3.INF
var _place := true
var _verif := 0.0
var _lacet := 0.0
var _dome: MeshInstance3D
var _yeux: Array[MeshInstance3D] = []
var _mats: Array = []
var _forme := CapsuleShape3D.new()
var _gros := 1.0
var _nom: StringName = &"calme"


func _init() -> void:
	name = &"TeteFlaque"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func _ready() -> void:
	_dome = MeshInstance3D.new()
	_dome.name = "Dome"
	_dome.mesh = _modeler()
	var encre := ShaderMaterial.new()
	encre.shader = preload("res://shaders/spirit_ink.gdshader")
	_dome.material_override = encre
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dome)
	for i in 2:
		var o := MeshInstance3D.new()
		o.name = "Oeil_" + ("L" if i == 0 else "R")
		add_child(o)
		_yeux.append(o)
		_mats.append(Humeur.oeil(o, 1.0, 0.0, -1.0 if i == 0 else 1.0))


## Plus de tête du tout (elle est entrée dans un objet).
func effacer() -> void:
	sortie = 0.0
	_arret = 0.0
	visible = false


## Appelé par l'ombre à chaque image ; `couches` : ses deux yeux à plat, d'où
## partent ceux de la tête.
func visuel(delta: float, couches: Array) -> void:
	var libre := ombre.peut_lever_la_tete()
	if ombre.global_position.distance_squared_to(_avant) > 1e-8 or not libre \
			or (not ombre.is_in_action() and Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.1):
		_arret = 0.0
	else:
		_arret += delta
	_avant = ombre.global_position
	if ombre.humeur.nom != _nom:
		_nom = ombre.humeur.nom
		if _nom == &"sursaut":
			_elan += 7.0      # elle jaillit
	_grossir(delta)
	_verif -= delta
	if _arret > ATTENTE * 0.5 and _verif <= 0.0:
		_verif = 0.15
		_place = _a_la_place()
	if _arret > ATTENTE and _place:
		# Timide ou effrayée, elle se lève doucement ; sinon, d'un bond.
		var doux: bool = ombre.humeur.nom == &"triste" or ombre.humeur.nom == &"peur"
		var pas := minf(delta, 1.0 / 30.0)
		_elan += ((1.0 - sortie) * (45.0 if doux else 170.0) - _elan * (13.0 if doux else 14.0)) * pas
		sortie = maxf(sortie + _elan * pas, 0.0)
	else:
		_elan = 0.0
		sortie = move_toward(sortie, 0.0, delta / COUCHER)
	visible = sortie > 0.01 and (ombre.get_node(^"Visual") as Node3D).visible
	if visible:
		_poser(delta, couches)
	else:
		_lacet = (ombre.get_node(^"Visual") as Node3D).rotation.y


## Où commence un bras (monde) : `cote` -1 à gauche, 1 à droite, un peu en avant.
func epaule(cote: float) -> Vector3:
	var e := ombre.echelle * ombre.get_blob_scale() * _gros
	var az := 1.05 * cote
	var r := RAYON * 0.86 * ombre.humeur.tete.y
	return ombre.global_position + Basis(Vector3.UP, _lacet) \
			* Vector3(sin(az) * r, HAUTEUR * 0.42 * ombre.humeur.tete.x * clampf(sortie, 0.15, 1.2), ombre.humeur.manies.recul() - cos(az) * r) * e


## De combien grossir pour cette caméra ; un plan coupé change d'un coup.
func _grossir(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var loin := cam.global_position.distance_to(ombre.global_position)
	var a_l_ecran := HAUTEUR * ombre.echelle / maxf(2.0 * loin * tan(deg_to_rad(cam.fov) * 0.5), 0.001)
	var voulu := clampf(A_L_ECRAN / a_l_ecran, 1.0, GROSSIE)
	_gros = voulu if absf(voulu - _gros) > 0.25 or not visible else lerpf(_gros, voulu, 1.0 - exp(-4.0 * delta))


func _poser(delta: float, couches: Array) -> void:
	var h := ombre.humeur
	var s := ombre.echelle * ombre.get_blob_scale()
	var e := s * _gros
	var f := clampf(sortie, 0.0, 1.0)
	_lacet = lerp_angle(_lacet, h.lacet(), 1.0 - exp(-7.0 * delta))
	# Levée, elle respire, sautille, tremble ; ce qu'elle gagne en hauteur, elle le
	# perd en largeur.
	var bond := h.bond()
	var vie := 1.0 + 0.035 * h.souffle() + 0.22 * (bond - 0.45) * float(h.nom == &"contente")
	var haut := h.tete.x * vie * sortie
	# Grossie, elle garde un bord de flaque autour d'elle.
	var large := h.tete.y * lerpf(1.25, 1.0, f) / sqrt(maxf(vie, 0.3)) * pow(_gros, -0.3)
	var penche := h.tete.z * f
	if h.nom == &"curieuse":
		penche *= 0.75 + 0.35 * sin(h._vie * 1.7)
	basis = Basis(Vector3.UP, _lacet)
	position = (basis.x * h.tremblement() * 0.012 + basis.z * h.manies.recul() * f) * e
	_dome.basis = Basis(Vector3(large, 0, 0), Vector3(penche * 0.6 * haut, haut, 0), Vector3(0, 0, large)) \
			.scaled(Vector3.ONE * e)
	h.regler(_mats, PLUS_OUVERTS)
	# Les yeux glissent de la flaque à la tête.
	var t := HAUT_YEUX + 0.1 * h.tangage()
	var y := HAUTEUR * haut * t
	var r := RAYON * large * _profil(t) + DEVANT
	for i in 2:
		var az := ECART_YEUX * (-1.0 if i == 0 else 1.0)
		var leve := Transform3D(Basis(Vector3.BACK, -atan(penche * 0.6)) * Basis.from_euler(Vector3(0.25 + 0.3 * h.tangage(), -az, 0.0)),
				Vector3(sin(az) * r + penche * y * 0.6, y, -cos(az) * r) * e)
		var taille := DEMI_OEIL * e * clampf(large, 0.75, 1.0)
		if i < couches.size():
			var plat := global_transform.affine_inverse() * (couches[i] as Node3D).global_transform
			taille = lerpf(ombre.demi_oeil() * s, taille, f)
			leve = Transform3D(Basis(plat.basis.orthonormalized().get_rotation_quaternion().slerp(leve.basis.get_rotation_quaternion(), f)),
					plat.origin.lerp(leve.origin, f))
		_yeux[i].transform = Transform3D(leve.basis.scaled_local(Vector3(taille, taille * h.ouvert, taille)), leve.origin)


## Y a-t-il la place au-dessus d'elle ? (Ni meuble, ni porte, ni objet.)
func _a_la_place() -> bool:
	var e := ombre.echelle * ombre.get_blob_scale() * _gros
	var h := HAUTEUR * 1.35 * e
	_forme.radius = RAYON * 0.85 * e
	_forme.height = maxf(h, _forme.radius * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forme
	q.transform = Transform3D(Basis.IDENTITY, ombre.global_position + Vector3.UP * (_forme.height * 0.5 + 0.06 * ombre.echelle))
	q.collision_mask = ombre.collision_mask | 1 | (1 << 6)
	q.exclude = [ombre.get_rid()]
	return ombre.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Le galbe du dôme : son rayon (0 à 1) à la hauteur `t` (0 à 1).
static func _profil(t: float) -> float:
	var a := asin(pow(clampf(t, 0.0, 1.0), 1.0 / 0.72))
	return pow(maxf(cos(a), 0.0), 0.62) * (1.0 - 0.16 * sin(a))


## Le dôme, évasé au pied : il sort de la flaque, il n'est pas posé dessus.
static func _modeler() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := 32
	var m := 18
	for i in m + 1:
		var a := PI * 0.5 * i / m
		var y := pow(sin(a), 0.72) * HAUTEUR
		var r := pow(maxf(cos(a), 0.0), 0.62) * (1.0 - 0.16 * sin(a)) * RAYON * (1.0 + 0.4 * pow(1.0 - float(i) / m, 14.0))
		for j in n:
			st.add_vertex(Vector3(cos(TAU * j / n) * r, y + 0.02, sin(TAU * j / n) * r))
	for i in m:
		for j in n:
			var a0 := i * n + j
			var a1 := i * n + (j + 1) % n
			for x in [a0, a1, a0 + n, a1, a1 + n, a0 + n]:
				st.add_index(x)
	st.generate_normals()
	return st.commit()
