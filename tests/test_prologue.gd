extends SceneTree
## Test du prologue de la chambre (la séparation), sans fenêtre :
##   godot --headless --path . -s res://tests/test_prologue.gd
## Il le regarde en entier, puis le passe deux fois : pendant que tout vole, et pendant
## que le temps est arrêté.

const CHAMBRE := "res://scenes/levels/chambre.tscn"
const BORD_COUVERTURE := -2.6

var _failures := 0
var _niveau: Node
var _p: PrologueEclair
var _ombre: ShadowController
var _vitre: Transform3D
var _porte: Material      # le dessous de la porte, allumé
var _brume := 0.0         # sa mémoire d'une image à l'autre
var _vides: Array[float] = []      # quand un plan montre le côté ouvert de la pièce
var _visibles := 0      # combien d'objets du décor se voient avant la tempête


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_prologue.cfg"
	PenseeAVenir.actives = false
	await _ouvrir()
	var enfant := _p.get_node("Enfant") as EnfantEndormi
	var drap := _p.get_node("Drap") as MeshInstance3D
	var couverture := _niveau.find_child("SET_Lit_Couverture", true, false) as MeshInstance3D
	var lampe := _niveau.find_child("LUM_Lampe", true, false) as SpotLight3D
	var angle := lampe.spot_angle
	var vitre := _niveau.find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	_vitre = vitre.global_transform
	_brume = _air().volumetric_fog_temporal_reprojection_amount
	_porte = (_niveau.find_child("LUM_Fente_Couloir", true, false) as MeshInstance3D).get_active_material(0)
	await _images(3)      # le panneau de réglage arrondit la lampe
	process_frame.connect(_regarder)
	_visibles = _decor_visible()
	_check(not is_equal_approx(lampe.light_energy, _niveau.lampe_energie) and not is_equal_approx(lampe.spot_attenuation, _niveau.lampe_decroissance)
			and _air().glow_hdr_threshold < _niveau.seuil_eclat, "l'intro garde son éclairage à elle (lampe %.1f, en jeu %.1f)" % [lampe.light_energy, _niveau.lampe_energie])

	# --- Il dort, bordé ---
	await _jusqu_a(func() -> bool: return _p._t > 10.0)
	_check(enfant.visible and not _ombre.visible, "l'enfant dort, l'ombre n'est pas là")
	_check(drap.visible and not couverture.visible and drap.get_blend_shape_value(0) > 0.9, "sa couverture est tendue sur lui")
	_check(_depasse(enfant, drap) < 0.01, "rien de son corps ne traverse la couverture (%.3f m)" % _depasse(enfant, drap))
	_check(not (_niveau.find_child("SET_Lit_Enfant", true, false) as Node3D).visible, "l'ancien enfant n'est plus montré")

	# --- La tempête le soulève ; son ombre ouvre les yeux sur le mur ---
	await _jusqu_a(func() -> bool: return _p._yeux_mur.visible)
	var tete := enfant.global_transform * Vector3(0, 0.8, 0)
	_check(tete.y > 1.3, "il est soulevé (tête à %.2f m)" % tete.y)
	await _images(20)
	var yeux := _p._yeux_mur.global_position
	var attendu := _p._ombre_au_mur(0.785)
	_check(yeux.x < 0.08 and yeux.distance_to(attendu) < 0.05, "les yeux sont sur le mur, dans l'ombre de sa tête")
	_check(lampe.spot_angle > angle + 5.0, "la lampe monte assez pour les oreilles de son ombre")

	_check(_p._volants.size() >= 45, "la pièce décolle (%d objets)" % _p._volants.size())

	_check(_p._battants.size() == 2 and _p._ouverte > 0.99 and absf(_p._battants[0].rotation.y) > PI / 2.0, "la fenêtre est grande ouverte")

	# --- Elle lui tient la main ---
	await _jusqu_a(func() -> bool: return _p._prise >= 0.999 and _p._corps_esprit.get_meta(&"au_sol", false))
	await _images(6)
	var repos := _bras()
	var pire := 0.0
	var long := 0.0
	var haut := 0.0
	var figees := 0
	var bouge := 0.0
	var avant := Vector3.INF
	while not _p._tranchee and not _p._fini:
		if _p._fige:
			var livre := (_p._volants.back()["pieces"][0][0] as Node3D).global_position
			if figees > 0:
				bouge = maxf(bouge, livre.distance_to(avant))
			avant = livre
			figees += 1
		pire = maxf(pire, _ecart_des_mains())
		long = maxf(long, _bras())
		haut = maxf(haut, absf(_p._corps_esprit.global_position.y - _p.dessus_lit))
		await process_frame
	_check(pire < 0.1, "ses mains ne lâchent pas la sienne (au pire %.3f m)" % pire)
	_check(long > repos * 1.4, "ses bras s'allongent (%.2f m, puis %.2f)" % [repos, long])
	_check(haut < 0.02, "elle garde les pattes sur le lit")
	_check(figees > 30 and bouge < 0.01, "le temps s'arrête : %d images, un livre bouge de %.4f m au plus" % [figees, bouge])
	await _jusqu_a(func() -> bool: return _p._lien_coupe >= 1.0 and not _p._fige)
	_check(_p._lien_coupe >= 1.0, "l'éclair a tranché le lien")
	_check(Engine.time_scale == 1.0, "le temps est reparti")

	# --- Le même éclair lui a tranché les bras : ses mains restent, puis deviennent des morceaux ---
	await _jusqu_a(func() -> bool: return _p._filets >= 1.0)
	_check(_ecart_des_mains() > 0.25 and _p._boule == 0.0, "ses bras sont tranchés, ses mains tiennent encore la sienne (%.2f m plus loin)" % _ecart_des_mains())
	await _jusqu_a(func() -> bool: return _p._boule >= 1.0)
	_check(_p._morceaux.size() == PrologueEclair.MORCEAUX and _p._morceaux[0].visible, "elles se mettent en boule : %d morceaux" % _p._morceaux.size())

	# --- Il passe la fenêtre ouverte, qui claque derrière lui ---
	await _jusqu_a(func() -> bool: return _p._part > 0.02)
	_check(_p._gouttes.size() > 0, "la tempête a pris des gouttes à son ombre")
	var ouverte := 1.0
	var la := Vector3.ZERO
	while _p._part < 0.9:
		ouverte = minf(ouverte, _p._ouverte)
		la = _p._depart.global_position
		await process_frame
	_check(not enfant.visible and ouverte > 0.99 and la.z < PrologueEclair.FENETRE.z, "il sort par la fenêtre, encore ouverte (z = %.2f)" % la.z)
	await _jusqu_a(func() -> bool: return _p._ouverte <= 0.0)
	await _images(2)
	_check(not _p._depart.visible and absf(_p._battants[0].rotation.y) < 0.01, "elle claque quand il est dehors")

	# --- Il n'est plus là ; elle regarde ses mains vides ---
	await _jusqu_a(func() -> bool: return _p._mouv == PrologueEclair.Mouv.SOL and _p._corps_esprit.global_position.y < _p.dessus_lit - 0.2)
	_check(_p._corps_esprit.global_position.distance_to(_p.place_esprit) < 0.1, "il a disparu, elle est tombée à côté du lit")
	_check(drap.get_blend_shape_value(0) < 0.01, "la couverture est à plat")
	await _jusqu_a(func() -> bool: return _p._volants.is_empty())
	_check(_decor_visible() == _visibles, "chaque chose est revenue à sa place")
	_check(_p._battants.is_empty() and vitre.global_transform.is_equal_approx(_vitre), "la fenêtre du jeu est revenue, fermée")

	# --- Ses morceaux filent sous la porte ; ses mains repoussent ; le plomb saute ---
	await _jusqu_a(func() -> bool: return _p._fuite > 1.62)
	var dehors := _p._morceaux.filter(func(g: Node3D) -> bool: return g.global_position.z < -4.15)
	_check(dehors.size() == PrologueEclair.MORCEAUX, "ils sont tous passés sous la porte (%d)" % dehors.size())
	await _jusqu_a(func() -> bool: return lampe.light_energy == 0.0)
	_check(_p._repousse == Vector2.ONE, "ses mains ont repoussé")
	await _images(3)
	var fente := (_niveau.find_child("LUM_Fente_Couloir", true, false) as MeshInstance3D).get_active_material(0) as BaseMaterial3D
	_check(fente != _porte and fente.emission_energy_multiplier == 0.0, "le plomb a sauté : plus de lumière, même sous la porte")

	# --- La lumière la brûle : sa main d'abord, elle toute ensuite, et seulement dans le rayon ---
	await _jusqu_a(func() -> bool: return _p._brule_main > 0.5)
	await _images(6)
	_check(_p._brule_corps == 0.0, "sa main brûle, le reste d'elle est encore dans le noir")
	_check(_a_decouvert(_p._ou_est("Hand_R")), "rien ne sépare sa main de la fenêtre")
	await _jusqu_a(func() -> bool: return _p._tend <= 0.01)
	await _images(4)
	_check(_p._brule_main == 0.0 and _p._fumee_main.emitting, "elle la retire : elle ne brûle plus, elle fume")
	await _jusqu_a(func() -> bool: return _p._brule_corps > 0.5)
	_check(_a_decouvert(_p._corps_esprit.global_position + Vector3.UP * 0.5), "rien ne la sépare de la fenêtre")
	var petite := _p._taille
	await _jusqu_a(func() -> bool: return _p._taille < 0.25)
	_check(petite > 0.6 and _p._brule_corps > 0.5, "la lumière la ronge jusqu'à sa taille de jeu")
	_check(_a_decouvert(_p._corps_esprit.global_position + Vector3.UP * 0.12), "toute petite, elle est encore dans le rayon")
	await _jusqu_a(func() -> bool: return _p._brule_corps == 0.0)
	_check(_p._eclair.light_energy > 2.0, "elle sort du rayon, qui éclaire toujours : elle ne brûle plus")

	# --- Elle devient l'ombre du jeu ---
	await _jusqu_a(func() -> bool: return _ombre.visible)
	await _images(20)
	_check(not (_ombre.get_node("AirDrop") as Node3D).visible, "elle est posée en flaque, pas en goutte")
	_check(_ombre.is_in_action(), "on ne la mène pas encore")
	await _images(240)
	var air := (_p._rayon.material_override as ShaderMaterial).get_shader_parameter(&"force") as float
	_check(air < 0.0005 and _p._eclair.light_energy < 0.05, "le rayon s'éteint avec l'éclair (%.4f)" % air)
	await _jusqu_a(func() -> bool: return not is_instance_valid(_p) or _p._fini)
	await _rendue("jusqu'au bout", couverture, lampe)
	_check(_vides.is_empty(), "aucun plan ne montre le côté ouvert de la pièce (à %s s)" % str(_vides))

	# --- Passé en route : le même état ---
	await _passer("passé quand tout vole", func() -> bool: return _p._prise >= 0.999)
	await _passer("passé pendant l'arrêt", func() -> bool: return _p._fige)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Monde.chemin))
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _air() -> Environment:
	return (_niveau.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment


func _regarder() -> void:
	if is_instance_valid(_p) and not _p._fini and _voit_le_vide() and (_vides.is_empty() or _p._t - _vides.back() > 0.5):
		_vides.append(snappedf(_p._t, 0.1))


func _ouvrir() -> void:
	_niveau = (load(CHAMBRE) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await process_frame
	_p = _niveau.get_node("Prologue") as PrologueEclair
	_ombre = _niveau.get_node("Shadow") as ShadowController


func _passer(quand: String, moment: Callable) -> void:
	_niveau.queue_free()
	await process_frame
	await _ouvrir()
	await _jusqu_a(moment)
	await _images(12)
	var e := InputEventAction.new()
	e.action = &"jump"
	e.pressed = true
	Input.parse_input_event(e)
	await _images(4)
	await _rendue(quand, _niveau.find_child("SET_Lit_Couverture", true, false) as MeshInstance3D, _niveau.find_child("LUM_Lampe", true, false) as SpotLight3D)


## Combien d'objets du décor se voient (sans ceux que la scène ajoute).
func _decor_visible() -> int:
	var n := 0
	for m: MeshInstance3D in _niveau.find_children("SET_*", "MeshInstance3D", true, false):
		if m.visible and m.name != &"SET_Lit_Couverture":
			n += 1
	return n


## Ce que le prologue doit rendre à la pièce.
func _rendue(quand: String, couverture: MeshInstance3D, lampe: SpotLight3D) -> void:
	await _images(10)
	_check(couverture.visible, "%s : la couverture est comme avant" % quand)
	_check(is_equal_approx(lampe.spot_angle, _niveau.lampe_ouverture) and is_equal_approx(lampe.light_energy, _niveau.lampe_energie) and is_equal_approx(lampe.spot_attenuation, _niveau.lampe_decroissance) and is_equal_approx(_air().glow_hdr_threshold, _niveau.seuil_eclat),
			"%s : la lampe garde la porte (réglage du jeu)" % quand)
	_check(_ombre.visible and _ombre.is_physics_processing() and not _ombre.is_in_action() and not _ombre.is_dead, "%s : on mène l'ombre" % quand)
	_check(_decor_visible() == _visibles, "%s : livres, jouets et cadres sont là (%d sur %d)" % [quand, _decor_visible(), _visibles])
	_check((_niveau.find_child("SET_Rideau_G", true, false) as MeshInstance3D).get_active_material(0) is BaseMaterial3D, "%s : les rideaux ont leur matière" % quand)
	var muets := range(AudioServer.bus_count).filter(func(i: int) -> bool: return AudioServer.is_bus_mute(i))
	_check(Engine.time_scale == 1.0 and muets.is_empty(), "%s : ni ralenti, ni son coupé" % quand)
	_check(root.get_camera_3d().name == &"CAM_Chambre", "%s : la caméra du jeu" % quand)
	_check((_niveau.find_child("LUM_Fente_Couloir", true, false) as MeshInstance3D).get_active_material(0) == _porte, "%s : le courant est revenu sous la porte" % quand)
	_check(is_equal_approx(_air().volumetric_fog_temporal_reprojection_amount, _brume), "%s : la brume est comme avant" % quand)
	var carreau := _niveau.find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	_check(carreau.global_transform.is_equal_approx(_vitre), "%s : la vitre est à sa place" % quand)
	var vitre := carreau.material_override as ShaderMaterial
	_check(vitre != null and vitre.get_shader_parameter(&"calme") == 1.0 and vitre.get_shader_parameter(&"pluie") > 0.0, "%s : il pleut à la fenêtre, la lune est là" % quand)
	for m: MeshInstance3D in _niveau.find_children("SET_Chaise_*", "MeshInstance3D", true, false):
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_check(false, "%s : la chaise fait de nouveau son ombre" % quand)
			break


## De combien son corps dépasse au-dessus du tissu, au pire (m) : chaque point de son
## pyjama, jusqu'au bord de la couverture. L'épaule compte.
func _depasse(enfant: EnfantEndormi, drap: MeshInstance3D) -> float:
	var tissu := {}
	for q in (drap.mesh.surface_get_blend_shape_arrays(0)[0] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		var p := drap.global_transform * q
		var c := Vector2i(roundi(p.x / 0.03), roundi(p.z / 0.03))
		tissu[c] = maxf(tissu.get(c, -INF), p.y)
	var pire := -INF
	for m: MeshInstance3D in enfant.os.find_children("*", "MeshInstance3D", true, false):
		if not m.visible:
			continue
		var os: Array[Transform3D] = []
		var tete: Array[int] = []
		for i in m.skin.get_bind_count():
			var n := m.skin.get_bind_bone(i)
			if n < 0:
				n = enfant.os.find_bone(m.skin.get_bind_name(i))
			os.append(enfant.os.global_transform * enfant.os.get_bone_global_pose(n) * m.skin.get_bind_pose(i))
			var nom := enfant.os.get_bone_name(n)
			if nom == "Head" or nom.begins_with("Ear"):
				tete.append(i)
		var a := m.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var parts := (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() / points.size()
		for i in range(0, points.size(), 2):
			var p := Vector3.ZERO
			var dehors := 0.0
			for k in parts:
				var poids: float = a[Mesh.ARRAY_WEIGHTS][i * parts + k]
				if poids > 0.0:
					p += os[a[Mesh.ARRAY_BONES][i * parts + k]] * points[i] * poids
					if tete.has(a[Mesh.ARRAY_BONES][i * parts + k]):
						dehors += poids
			# Son capuchon est sur l'oreiller, dehors : c'est tout ce qui doit dépasser.
			if p.z > BORD_COUVERTURE and dehors < 0.4:
				pire = maxf(pire, p.y - float(tissu.get(Vector2i(roundi(p.x / 0.03), roundi(p.z / 0.03)), INF)))
	return pire


## Un bord de l'image donne-t-il sur le côté ouvert de la pièce (z = 0), que le jeu ne montre
## jamais de l'intérieur ? La caméra du jeu est derrière.
func _voit_le_vide() -> bool:
	var cam := root.get_camera_3d()
	var taille := root.get_visible_rect().size
	if cam == null or cam.global_position.z >= 0.0:
		return false
	for x: float in [0.0, 1.0]:
		var d := cam.project_ray_normal(Vector2(x * taille.x, taille.y * 0.5))
		if d.z > 0.0:
			var la := cam.global_position + d * (-cam.global_position.z / d.z)
			if la.x > 0.75 and la.x < 5.0:      # avant, l'armoire le cache
				return true
	return false


## Rien entre ce point et la fenêtre, à rebours du rayon.
func _a_decouvert(p: Vector3) -> bool:
	var vers := Vector3(_p._pente.x, _p._pente.y, 1.0)
	var but := p - vers * (p.z - PrologueEclair.PLAN_FENETRE)
	var q := PhysicsRayQueryParameters3D.create(p, but, 0xFFFFFFFF, [_ombre.get_rid()])
	return _niveau.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _ecart_des_mains() -> float:
	var os: Skeleton3D = _p._squelette
	var pire := 0.0
	for c: String in ["L", "R"]:
		var main := os.global_transform * os.get_bone_global_pose(os.find_bone("Hand_" + c)).origin
		pire = maxf(pire, main.distance_to(_p._main_tenue))
	return pire


func _bras() -> float:
	var os: Skeleton3D = _p._squelette
	var a := os.global_transform * os.get_bone_global_pose(os.find_bone("UpperArm_R")).origin
	return a.distance_to(os.global_transform * os.get_bone_global_pose(os.find_bone("Hand_R")).origin)


func _jusqu_a(quoi: Callable, limite := 3600) -> void:
	for k in limite:
		if quoi.call():
			return
		await process_frame
	_check(false, "attendu trop longtemps")


func _images(n: int) -> void:
	for k in n:
		await process_frame


func _check(ok: bool, quoi: String) -> void:
	print("  %s %s" % ["OK " if ok else "ÉCHEC", quoi])
	if not ok:
		_failures += 1
