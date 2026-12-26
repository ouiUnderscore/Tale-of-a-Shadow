class_name Manies
extends Node
## Ses petites manies (25/12), créées par Humeur : ce qu'elle fait pour passer le temps
## quand on ne touche à rien et que rien ne la préoccupe.
##
## - debout : elle attrape la pointe de sa capuche, la fait tourner entre ses doigts et
##   la lâche ; plus tard elle s'assoit, les jambes devant elle, et remue les pieds ;
## - en flaque : elle fait des ronds du bout du doigt à la surface de sa flaque.
##
## C'est la dernière des humeurs : la peur, un objet utile, une pièce qui demande
## quelque chose passent avant. La moindre touche l'arrête tout de suite. Ce n'est
## qu'une image : ni la lumière reçue, ni les collisions, ni la vitesse ne changent.
##
## Si l'on ne touche toujours à rien, la caméra s'approche d'elle (Approche).

## Combien de temps sans rien toucher avant la première (s), puis entre deux.
const ATTENTE := 7.0
const ENTRE := 6.0
## Les temps de la capuche : elle la prend, la fait tourner, la lâche.
const PREND := 0.85
const LACHE := 4.5
const FIN_CAPUCHE := 5.6
const TOUR_CAPUCHE := 1.15
## Ceux des ronds.
const FIN_RONDS := 7.0
const RENTRE := 5.7
const TOUR_ROND := 1.5
## De combien sa tête recule pour laisser la place à son doigt (échelle 1, m).
const RECUL := 0.13
## Un rond dans l'eau : combien en même temps, et combien de temps il vit (s).
const NB_RONDS := 4
const VIE_ROND := 1.9
## Son trait (en largeurs de flaque) : de près, et au plus épais quand la caméra est loin.
const TRAIT := 0.015
const TRAIT_LOIN := 0.05

const YEUX_RIEURS := [{"large": 1.0, "courbe": 0.75, "haut": 0.22, "bas": 0.14, "rond": 0.4, "pente": 0.0}, {"large": 1.0, "courbe": 0.75, "haut": 0.22, "bas": 0.14, "rond": 0.4, "pente": 0.0}]
## Ses yeux et sa tête (comme Humeur.HUMEURS ; le corps vient de `corps`).
const FORMES := {
	&"capuche": {"yeux": [{"haut": 0.42, "bas": 0.42}, {"haut": 0.6, "bas": 0.5}], "tete": Vector3(0.85, 1.0, 0.0)},
	&"assise": {"yeux": [{"large": 0.8, "haut": 0.4, "bas": 0.44}, {"large": 0.8, "haut": 0.4, "bas": 0.44}], "tete": Vector3(0.85, 1.0, 0.0)},
	&"ronds": {"yeux": [{"large": 0.95, "haut": 0.3, "bas": 0.34, "rond": 0.6, "pente": -0.42}, {"large": 0.95, "haut": 0.3, "bas": 0.34, "rond": 0.6, "pente": -0.42}], "tete": Vector3(0.92, 0.84, 0.14)},
}

## La pointe droite de sa capuche, son oreille pliée, et le bras qui la tient : au milieu
## du petit cercle, puis à ses quatre bords. Angles calculés pour que la main soit dessus.
const POINTE := {
	"centre": {"Ear_1_R": Vector3(0.47, 0.26, -1.54), "Ear_2_R": Vector3(-1.05, 0.0, -0.64), "UpperArm_R": Vector3(2.18, 0.0, 0.52), "Forearm_R": Vector3(0.93, 0.0, -0.42)},
	"haut": {"Ear_1_R": Vector3(0.49, 0.13, -1.75), "Ear_2_R": Vector3(-1.06, 0.0, -0.05), "UpperArm_R": Vector3(2.35, 0.0, 0.36), "Forearm_R": Vector3(0.7, 0.0, -0.3)},
	"dehors": {"Ear_1_R": Vector3(0.99, 0.28, -1.72), "Ear_2_R": Vector3(-0.08, 0.0, -0.12), "UpperArm_R": Vector3(2.12, 0.0, 0.41), "Forearm_R": Vector3(0.97, 0.0, -0.2)},
	"bas": {"Ear_1_R": Vector3(0.78, 0.05, -1.83), "Ear_2_R": Vector3(-0.67, 0.0, -0.63), "UpperArm_R": Vector3(2.0, 0.0, 0.77), "Forearm_R": Vector3(1.18, 0.0, -0.58)},
	"dedans": {"Ear_1_R": Vector3(0.27, 0.33, -2.15), "Ear_2_R": Vector3(-1.06, 0.0, 0.7), "UpperArm_R": Vector3(2.15, 0.0, 0.61), "Forearm_R": Vector3(1.06, 0.0, -0.65)},
}
## Sa tête penchée vers la pointe : les angles ci-dessus en dépendent.
const TETE_CAPUCHE := Vector3(-0.12, -0.12, 0.26)

## Elle s'assoit : elle s'accroupit, tombe sur les fesses, étend les jambes.
const DUREE_ASSOIT := 1.15
const ASSOIT := [
	{"t": 0.0},
	{"t": 0.4, "bas": -0.24, "lean": -0.16, "Spine": Vector3(0.2, 0, 0), "Head": Vector3(-0.1, 0, 0),
		"UpperArm_": Vector3(0.7, 0, 0.25), "Forearm_": Vector3(0.5, 0, 0),
		"Thigh_": Vector3(1.0, 0, 0.12), "Shin_": Vector3(-1.35, 0, 0), "Foot_": Vector3(0.5, 0, 0)},
	{"t": 0.7, "bas": -0.56, "lean": 0.0, "Spine": Vector3(0.22, 0, 0), "Head": Vector3(-0.15, 0, 0),
		"UpperArm_": Vector3(0.3, 0, 0.7), "Forearm_": Vector3(0.4, 0, 0), "Hand_": Vector3(-0.5, 0, 0),
		"Thigh_": Vector3(1.5, 0, 0.25), "Shin_": Vector3(-0.2, 0, 0), "Foot_": Vector3(0.2, 0, 0)},
	{"t": 1.15, "bas": -0.52, "lean": 0.0, "Spine": Vector3(0.05, 0, 0), "Head": Vector3(0.05, 0, 0),
		"UpperArm_": Vector3(0.5, 0, 0.02), "Forearm_": Vector3(0.45, 0, -0.25), "Hand_": Vector3(-0.2, 0, 0),
		"Thigh_": Vector3(0.95, 0, 0.26), "Shin_": Vector3(1.1, 0, 0), "Foot_": Vector3(-0.8, 0, 0)},
]

var ombre: ShadowController
var approche := Approche.new()

## Sans rien toucher depuis (s), et quand vient la prochaine.
var _rien := 0.0
var _prochaine := ATTENTE
## Ce qu'elle fait (rien, capuche, ronds), depuis `_t` ; assise ou non, depuis `_s`.
var _fait: StringName = &""
var _t := 0.0
var _assise := false
var _s := 0.0
var _faites := 0
var _forme_avant := ShadowController.Form.FLAT
## Vers où son corps est tourné, debout (lacet du monde).
var _cap := 0.0
var _bras: BrasEncre
var _cote := 1.0
var _recul := 0.0
## Les ronds : [où (monde), âge].
var _ronds: Array = []
var _dernier := 0.0
var _encres: Array[MeshInstance3D] = []


func _init() -> void:
	name = &"Manies"
	approche.manies = self
	add_child(approche)


## Ce qu'elle fait en ce moment (`calme` : rien de spécial).
func nom() -> StringName:
	if _fait != &"":
		return _fait
	return &"assise" if _assise else &"calme"


## Sans rien toucher, et rien ne la préoccupe, depuis (s).
func sans_rien() -> float:
	return _rien


## Appelé par Humeur à chaque image ; `calme` : rien ne la préoccupe.
func suivre(delta: float, calme: bool) -> void:
	_vivre_ronds(delta)
	_recul = lerpf(_recul, RECUL if _fait == &"ronds" and _t < RENTRE else 0.0, 1.0 - exp(-6.0 * delta))
	var change := ombre.form != _forme_avant      # une pièce la change aussi sans qu'on touche à rien
	_forme_avant = ombre.form
	if not calme or change or not _tranquille():
		arreter()
		return
	_rien += delta
	_t += delta
	_s += delta
	match _fait:
		&"ronds":
			_faire_des_ronds()
			if _t > FIN_RONDS:
				_finir()
		&"capuche":
			if _t > FIN_CAPUCHE:
				_finir()
		_:
			if _rien > _prochaine:
				_commencer()


## Tout s'arrête, elle est disponible.
func arreter() -> void:
	_rien = 0.0
	_prochaine = ATTENTE
	_faites = 0
	_fait = &""
	_assise = false
	_ranger_le_bras(0.09)


func _finir() -> void:
	_fait = &""
	_faites += 1
	_prochaine = _rien + ENTRE * (2.0 if _assise else 1.0)
	_ranger_le_bras(0.3)


func _tranquille() -> bool:
	if Input.is_anything_pressed() or Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.1:
		return false
	if ombre.is_dead or ombre.is_in_action() or ombre.held != null or ombre.possessed != null \
			or ombre.reflechit or not ombre.is_on_floor() or ombre.velocity.length_squared() > 1e-4:
		return false
	if ombre.form == ShadowController.Form.FLAT:
		return ombre.peut_lever_la_tete()
	return ombre.morph > 0.99 and ombre.get_floor_normal().y > 0.96


func _commencer() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var nous := cam.global_position - ombre.global_position
	var face := atan2(-nous.x, -nous.z)
	_t = 0.0
	if ombre.form == ShadowController.Form.FLAT:
		if ombre._tete.sortie < 0.9:
			return
		_fait = &"ronds"
		_cote = 1.0 if _faites % 2 == 0 else -1.0
		_dernier = 0.0
		return
	# La capuche d'abord ; puis elle s'assoit, si ses jambes ont la place.
	if _faites > 0 and not _assise:
		var ou := _ou_s_asseoir(face)
		if is_finite(ou):
			_cap = ou
			_assise = true
			_s = 0.0
			_prochaine = _rien + ENTRE * 2.0
			return
	_fait = &"capuche"
	if not _assise:
		_cap = face + 0.1      # de face : on voit la capuche tirée sur le côté


## De quel côté s'asseoir : vers nous, sinon là où ses jambes ne touchent rien.
func _ou_s_asseoir(face: float) -> float:
	var e := ombre.echelle
	var espace := ombre.get_world_3d().direct_space_state
	for ecart: float in [0.25, -0.35, 0.8, -0.8, 1.4, -1.4, 2.0, -2.0]:
		var b := Basis(Vector3.UP, face + ecart)
		var libre := true
		for x: float in [-0.25, 0.0, 0.25]:
			for y: float in [0.1, 0.35]:
				var d := ombre.global_position + Vector3.UP * y * e
				var q := PhysicsRayQueryParameters3D.create(d, d + b * Vector3(x, 0, -0.85) * e, ombre.collision_mask | 1, [ombre.get_rid()])
				libre = libre and espace.intersect_ray(q).is_empty()
		if libre:
			return face + ecart
	return INF


# --- Son visage et son corps --------------------------------------------------------

## Ses yeux et sa tête du moment (comme Humeur.HUMEURS).
func forme() -> Dictionary:
	var f: Dictionary = FORMES[nom()] if FORMES.has(nom()) else Humeur.HUMEURS[&"calme"]
	if (_fait == &"capuche" and _t > LACHE) or (_fait == &"ronds" and _t > RENTRE):
		return {"yeux": YEUX_RIEURS, "tete": f["tete"]}      # « tu as vu ? »
	return f


## Vers où son corps est tourné, debout.
func cap() -> float:
	return _cap


## Où elle regarde (monde), ou rien : elle regarde autour d'elle.
func regard() -> Vector3:
	if _fait == &"capuche":
		return Vector3(-sin(_cap), 0.0, -cos(_cap))
	if _fait == &"ronds" and _t < RENTRE:
		return (_doigt() - ombre.global_position - Vector3.UP * 0.3 * ombre.echelle).normalized()
	return Vector3.ZERO


## De combien sa tête recule dans la flaque (échelle 1, m).
func recul() -> float:
	return _recul


## La pose debout de l'instant (clés de spirit_animator.gd). « seul » : ce qu'il ne
## reste pas de l'animation de repos.
func corps() -> Dictionary:
	var d := {}
	if _assise:
		d = _entre(ASSOIT, _s)
		var pose := smoothstep(0.9, 1.5, _s)
		# Elle remue les pieds, l'un puis l'autre.
		for c in ["L", "R"]:
			var bat := sin(_s * 3.1 + (0.0 if c == "L" else 1.9)) * (0.6 + 0.4 * sin(_s * 0.7))
			var p: Vector3 = d.get("Foot_", Vector3.ZERO)
			d["Foot_" + c] = Vector3(p.x + 0.32 * bat * pose, 0, 0.12 * bat * pose * (1.0 if c == "R" else -1.0))
	if _fait == &"capuche":
		_prendre_la_capuche(d)
	return d


func _prendre_la_capuche(d: Dictionary) -> void:
	var main := smoothstep(0.1, PREND, _t) * (1.0 - smoothstep(LACHE + 0.25, FIN_CAPUCHE, _t))
	var tete := smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(LACHE + 0.1, LACHE + 0.6, _t))
	d["seul"] = tete
	d["Head"] = (d.get("Head", Vector3.ZERO) as Vector3).lerp(TETE_CAPUCHE, tete)
	# Elle la fait tourner entre ses doigts.
	var tour := smoothstep(PREND + 0.1, PREND + 0.6, _t) * (1.0 - smoothstep(LACHE - 0.35, LACHE - 0.05, _t))
	var a := (_t - PREND) / TOUR_CAPUCHE * TAU
	var x := cos(a) * tour
	var y := sin(a) * tour
	for os: String in POINTE["centre"]:
		var c: Vector3 = POINTE["centre"][os]
		var p := c + ((POINTE["dehors" if x > 0.0 else "dedans"][os] as Vector3) - c) * absf(x) \
				+ ((POINTE["haut" if y > 0.0 else "bas"][os] as Vector3) - c) * absf(y)
		if os.begins_with("Ear"):
			# L'oreille retombe d'elle-même vers la main ; lâchée, elle rebondit.
			if _t < LACHE:
				d[os] = p * smoothstep(0.2, PREND - 0.05, _t)
				d["tient"] = 1.0
		else:
			d[os] = _un_cote(d, os).lerp(p, main)
	d["Hand_R"] = _un_cote(d, "Hand_R").lerp(Vector3(-0.3, 0, 0), main)
	if not _assise:
		# L'autre bras pend, un genou plié.
		d["UpperArm_L"] = Vector3(0.12, 0, -0.12) * main
		d["Forearm_L"] = Vector3(0.25, 0, 0) * main
		d["Thigh_L"] = Vector3(0.22, 0, 0) * main
		d["Shin_L"] = Vector3(-0.3, 0, 0) * main


## Ce que `d` donne à un os d'un côté (« _ » : les deux, écart Z en miroir).
func _un_cote(d: Dictionary, os: String) -> Vector3:
	if d.has(os):
		return d[os]
	var v: Vector3 = d.get(os.substr(0, os.length() - 1), Vector3.ZERO)
	return Vector3(v.x, v.y, -v.z if os.ends_with("_L") else v.z)


## La pose entre deux clés, à l'instant `t`.
static func _entre(cles: Array, t: float) -> Dictionary:
	var i := 0
	while i < cles.size() - 2 and t > float(cles[i + 1]["t"]):
		i += 1
	var a: Dictionary = cles[i]
	var b: Dictionary = cles[i + 1]
	var f := smoothstep(float(a["t"]), float(b["t"]), t)
	var d := {}
	for cle: String in b:
		if cle != "t":
			var de: Variant = a.get(cle, Vector3.ZERO if b[cle] is Vector3 else 0.0)
			d[cle] = lerp(de, b[cle], f)
	return d


# --- Les ronds dans sa flaque -------------------------------------------------------

## La taille de sa flaque (m pour 1).
func _taille() -> float:
	return ombre.echelle * ombre.get_blob_scale()


## Où est le bout de son doigt : il tourne devant elle, de notre côté.
func _doigt() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var nous := (cam.global_position - ombre.global_position) * Vector3(1, 0, 1) if cam else Vector3.BACK
	nous = nous.normalized()
	var droite := Vector3.UP.cross(nous)      # à sa droite : elle nous fait face
	var a := _t / TOUR_ROND * TAU * _cote
	var p := nous * (0.29 + 0.06 * sin(a)) - droite * _cote * (0.05 + 0.1 * cos(a))
	return ombre.global_position + (p + Vector3.UP * 0.05) * _taille()


func _faire_des_ronds() -> void:
	if _bras == null and _t < RENTRE:
		_bras = BrasEncre.tendre(self, ombre, _cote, _doigt())
		var s := _taille() / 0.2
		_bras.gros = Vector2(0.0085, 0.005) * s
		_bras.paume = 0.42 * s
		_bras.index = 1.0
		_bras.agite = 0.1
		_bras.arrivee = Vector3(0.0, 0.5, 0.0)
		_bras.aller(1.0, 0.5)
	elif _bras and _t >= RENTRE:
		_ranger_le_bras(0.4)
	if _bras:
		_bras.cible = _doigt()
	if _t > 0.5 and _t < RENTRE and _t - _dernier > VIE_ROND / NB_RONDS:
		_dernier = _t
		_ronds.append([_doigt(), 0.0])


func _ranger_le_bras(duree: float) -> void:
	if is_instance_valid(_bras):
		_bras.rentrer(duree)
	_bras = null


## Les ronds s'élargissent à la surface (ink_blob.gdshader), même une fois le doigt parti.
func _vivre_ronds(delta: float) -> void:
	if _ronds.is_empty():
		return
	var vite := 1.0 if _fait == &"ronds" else 4.0
	for r: Array in _ronds:
		r[1] += delta * vite / VIE_ROND
	_ronds = _ronds.filter(func(r: Array) -> bool: return r[1] < 1.0)
	if _encres.is_empty():
		for m: MeshInstance3D in ombre.get_node(^"Visual").find_children("*", "MeshInstance3D", true, false):
			if m.material_override is ShaderMaterial and not String(m.name).begins_with("ShadowEye"):
				_encres.append(m)
	var cam := get_viewport().get_camera_3d()
	var fin := TRAIT
	if cam:
		# Au moins un pixel et demi d'une image de 1080 lignes.
		var loin := approche.distance if approche.part > 0.0 else cam.global_position.distance_to(ombre.global_position)
		fin = clampf(1.5 * 2.0 * loin * tan(deg_to_rad(cam.fov) * 0.5) / 1080.0 / _taille(), TRAIT, TRAIT_LOIN)
	for m in _encres:
		var liste := PackedVector4Array()
		liste.resize(NB_RONDS)
		for i in NB_RONDS:
			liste[i] = Vector4(0, 0, 1, 0)
			if i < _ronds.size():
				var p := m.global_transform.affine_inverse() * (_ronds[i][0] as Vector3)
				liste[i] = Vector4(p.x, p.z, _ronds[i][1], 1.0)
		(m.material_override as ShaderMaterial).set_shader_parameter(&"ronds", liste)
		(m.material_override as ShaderMaterial).set_shader_parameter(&"trait_rond", fin)
