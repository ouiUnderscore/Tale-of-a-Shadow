extends SceneTree
## La salle de bain refaite (refonte du 23/12), à l'étage du hall :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_bain_refonte.gd
## De la chambre à la bonde : le tour du hall, la fuite qui vient, la porte, le
## reflet qui barre l'alcôve, la bouffée de vapeur, le noir derrière le rideau,
## l'eau chaude, la buée, le lavabo.
## Cotes de la carte : y vers la façade ; `_b` : cotes de la salle de bain.

const SCENE := "res://scenes/prototypes/salon_refonte.tscn"

var _failures := 0
var _niveau: Node
var _piece: Node
var _ombre: ShadowController
var _capteur: LightSensor


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_bain_refonte.cfg"
	Monde.reinitialiser()
	_niveau = (load(SCENE) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	await _frames(70)
	var bain: Node = _piece.bain

	print("== De la chambre à la salle de bain")
	_check(_piece.lieu == &"hall" and _ombre.global_position.y > 2.75 and _x() < 1.0, "on arrive à l'étage, devant la chambre")
	_check(not _ombre.is_lit, "à l'abri (%.3f)" % _ombre.light_level)
	_check(_eclaire(bain) == 0, "de loin, rien n'éclaire dans la salle de bain")

	print("== La fuite ne vient qu'après le tour du hall")
	var eau: Array = _piece._fuites
	_check(not _piece.fuite_venue and eau[0].front < 0.0 and eau[2].front < 0.0, "au début, pas d'eau dans le hall")
	_check(not bain.eau and not bain.get_node("GouttesPommeau").emitting and not bain._mitigeur.monitorable, "l'eau est coupée : la douche ne donne rien")
	_poser(4.05, 4.2)
	await _frames(60)
	_check(not _piece.fuite_venue, "loin de la porte, toujours rien")
	_poser(4.2, 5.4)
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	await _frames(20)
	_check(_piece.fuite_venue and _niveau.find_child("CinematiqueFuite", true, false) != null, "près de la porte d'entrée, un plan")
	_check(_ombre.form == ShadowController.Form.FLAT, "debout, elle se remet en flaque pour y aller")
	var perron: float = _piece._perron.light_energy
	await _frames(170)
	_check(_piece._perron.light_energy < 0.3 * perron, "la poussière du corps voile le perron")
	var volant: Node3D = _piece.find_child("OBJ_Vanne", true, false)
	var grimpe := false
	for i in 900:
		if bain._force_jet == 1.0:
			break
		if _ombre.global_position.y > 0.25 and not grimpe:
			grimpe = true
			_check(absf(volant.rotation.z) < 0.3, "elle se hisse à la vanne, encore fermée")
		await physics_frame
	_check(grimpe and absf(volant.rotation.z) > 4.0, "la vanne cède sous son poids")
	_check(_ombre.visible and not _ombre.is_dead and _ombre.global_position.y < 0.1, "et elle retombe au sol, en flaque")
	_check(is_equal_approx(_piece._perron.light_energy, perron), "la lumière est revenue")
	await _frames(20)
	_check(bain._jet.emitting and bain._force_jet == 1.0 and eau[1].front > 0.0 and eau[0].front < 0.0, "d'abord là-haut : le raccord du tuyau lâche, l'eau part de là")
	_check(_piece.lieu == &"hall" and _eclaire(bain) > 0, "la salle de bain s'éclaire le temps du plan")
	for i in 900:
		if eau[0].front > 0.0:
			break
		await physics_frame
	_check(_eclaire(bain) == 0 and _piece._lune.visible, "puis s'éteint : retour au hall")
	await _frames(110)
	var mi: float = eau[0].front
	_check(mi > 1.0 and mi < eau[0].chemin_au_pied, "marche après marche (%.1f m sur %.1f)" % [mi, eau[0].bout])
	await _attendre_la_main()
	_check(eau[0].front > eau[0].bout and eau[2].front > 90.0, "jusque sous la porte de la cave")
	_ombre.global_position = _piece.ETAGE
	_ombre.velocity = Vector3.ZERO
	await _frames(60)
	print("== La salle de bain")
	await _aller(5.9, 5.45, 700)
	await _aller(6.98, 5.45, 200)
	_check(_piece.lieu == &"bain" and not _ombre.is_dead, "en flaque, sous sa porte (x %.2f, encre %.2f)" % [_x(), _ombre.ink])
	await _frames(20)
	_check(_niveau.find_child("CinematiqueBain", true, false) != null, "un plan montre le grand reflet, puis la bonde")
	var grand := 1.0
	var petit := [9.0, 0.0]
	for i in 900:
		await physics_frame
		grand = minf(grand, bain._reflet.light_energy / bain._energie_nette)
		petit = [minf(petit[0], bain._reflet_petit.light_energy), maxf(petit[1], bain._reflet_petit.light_energy)]
	_check(grand > 0.98, "le grand reflet ne bouge pas : pas de solution donnée (%.3f)" % grand)
	_check(petit[0] < 0.1 and petit[1] > 1.2, "le petit miroir se voile et redevient net (reflet de %.2f à %.2f)" % petit)
	await _attendre_la_main()
	_check(not _piece._perron.visible and not _piece._lune.visible and _eclaire(bain) == 5, "ici n'éclairent que la lune, ses deux reflets et leur renvoi")

	print("== Le petit miroir")
	bain.eau = false        # on tient le voile à la main
	var rond := [0.0, 0.0]
	for k in 2:
		bain.poser_petit_voile(float(k))
		await _frames(2)
		for i in 9:
			for j in 12:
				rond[k] = maxf(rond[k], _l(1.6 + 0.1 * i, 0.0, -1.0 - 0.1 * j))
	_check(rond[0] > 0.6 and rond[1] < 0.1, "net, son rond brûle (%.2f) ; voilé, c'est la pénombre (%.3f)" % rond)
	for k in 2:
		bain.poser_petit_voile(float(k))
		await _poser_b(Vector3(1.4, 0.0, -1.6))
		_ombre.ink = 1.0
		await _frames(20)
		var bas_encre := 1.0
		for i in 300:
			if _local().x > 2.5 or _ombre.is_dead:
				break
			_diriger(_b(Vector3(2.7, 0.0, -1.6)) - _ombre.global_position)
			await physics_frame
			bas_encre = minf(bas_encre, _ombre.ink)
		_relacher()
		if k == 0:
			_check(not _ombre.is_dead and bas_encre < 0.9 and bas_encre > 0.3, "le traverser net fait mal sans tuer (encre %.2f)" % bas_encre)
		else:
			_check(bas_encre > 0.98, "voilé, on passe sans rien perdre (encre %.2f)" % bas_encre)

	print("== La lumière")
	var trou := 9.0
	for k in 22:
		var l := 0.0
		for i in 13:
			l = maxf(l, _l(3.0 + 0.1 * i, 0.0, -1.33 - 0.05 * k))
		trou = minf(trou, l)
	_check(trou > 0.5, "le reflet ferme toute l'entrée de l'alcôve (au moins %.2f)" % trou)
	var large := 0
	for i in 30:
		large += 1 if _l(2.8 + 0.05 * i, 0.0, -1.85) > 0.1 else 0
	_check(large * 0.05 >= 0.7, "la bande est large (%.2f m)" % (large * 0.05))
	var haut := 0.0
	var bas := 1.0
	var noirs: PackedStringArray = []
	for i in 14:
		for j in 15:
			var p := Vector3(0.12 + 0.21 * i, 0.0, -0.15 - 0.21 * j)
			if (p.x > 1.1 and p.z < -2.3) or _sol_sous(p + Vector3.UP * 2.0) > 0.05:
				continue
			var l := _l(p.x, 0.0, p.z)
			haut = maxf(haut, l)
			bas = minf(bas, l)
			if l < 0.02:
				noirs.append("(%.2f, %.2f)" % [p.x, -p.z])
	_check(haut < 0.1, "hors de la bande, rien ne brûle (%.3f au plus)" % haut)
	_check(noirs.is_empty(), "et pas de noir total hors de la baignoire (%.3f ; %s)" % [bas, " ".join(noirs)])
	var fond := 0.0
	for i in 3:
		for j in 3:
			fond = maxf(fond, _l(2.55 + 0.15 * i, 0.2, -2.55 - 0.25 * j))
	_check(fond < 0.02, "derrière le rideau, le noir total (%.3f au plus)" % fond)

	print("== Le grand reflet brûle")
	var morts: Array[Vector3] = []
	_ombre.died.connect(func() -> void: morts.append(_local()))
	await _poser_b(Vector3(2.4, 0.0, -1.5))
	await _vers(_b(Vector3(4.5, 0.0, -1.85)), 300)
	_check(morts.size() == 1 and morts[0].x > 2.9, "la traverser tue (%s)" % [morts])
	bain.eau = true
	bain._attente_pensee = bain.delai_pensee - 1.0
	var pense := false
	for i in 500:
		await physics_frame
		pense = pense or _niveau.find_child("Pensee", true, false) != null
	_check(pense, "elle y repense : la bulle montre le problème")
	bain.eau = false
	bain.poser_petit_voile(1.0)
	await _attendre_la_main()
	_check(not _ombre.is_dead and _piece.lieu == &"bain", "une mort ramène près de la porte (%s)" % _local())
	_ombre.ink = 1.0

	print("== La baignoire et l'eau chaude")
	await _poser_b(Vector3(0.6, 0.0, -1.7))
	await _vers(_b(Vector3(1.47, 0.0, -1.95)), 300)
	for z in [-2.2, -2.38, -2.5]:
		Input.action_press(&"jump")
		await _vers(_b(Vector3(1.47, 0.0, z)), 40)
		Input.action_release(&"jump")
		await _frames(15)
	await _vers(_b(Vector3(2.7, 0.0, -2.85)), 200)
	await _frames(60)
	_check(absf(_local().y - 0.2) < 0.05 and not _ombre.is_dead, "la flaque monte dans la baignoire (%s)" % _local())
	_check(_ombre.light_level < 0.02, "noir total (%.3f)" % _ombre.light_level)
	await _appui(&"transform")
	await _frames(40)
	await _vers(_b(Vector3(1.65, 0.0, -2.85)), 150)
	_check(_ombre.form == ShadowController.Form.HUMAN and _ombre.focus_activate != null and _ombre.focus_activate.name == "Mitigeur",
			"debout, le mitigeur est à portée")
	await _appui(&"interact")
	var reflet := bain.find_child("LUM_Reflet_Miroir", true, false) as Light3D
	var avant := reflet.light_energy
	var baisses := 0
	for k in 14:
		await _frames(30)
		baisses += 1 if reflet.light_energy < avant - 0.001 else 0
		avant = reflet.light_energy
	_check(bain.buee > 0.99 and baisses >= 8, "le miroir s'embue, le reflet pâlit peu à peu (%d baisses)" % baisses)
	_check(not bool(Monde.lire("bain/douche", false)), "sans toucher à la partie du joueur")
	var idee: PenseeDessin = null
	for i in 480:
		await physics_frame
		idee = bain.get_node_or_null("Pensee") as PenseeDessin
		if idee:
			break
	_check(bain.has_node("Sourire") and bain.get_node("Sourire").material_override.get_shader_parameter(&"avance") == 1.0,
			"dans la buée du petit miroir, elle a dessiné un sourire")
	_check(_ombre.is_physics_processing() and _ombre.get_node("Halo").layers == 1, "elle est redescendue du rebord")
	_check(idee != null and idee._dessin == &"bonde", "puis la flaque se dessine dans le tuyau, jusqu'au robinet")

	await _attendre_la_main()
	_check(not _ombre.is_in_action() and not is_instance_valid(idee), "le dessin fini, elle rend la main")

	print("== Jusqu'à la bonde")
	var bande := 0.0
	for i in 12:
		for j in 3:
			bande = maxf(bande, _l(3.0 + 0.1 * i, 0.0, -1.45 - 0.4 * j))
	_check(bande < 0.1, "la bande est dans la pénombre (%.3f au plus)" % bande)
	Input.action_press(&"jump")
	await _vers(_b(Vector3(1.5, 0.0, -2.3)), 60)
	Input.action_release(&"jump")
	await _vers(_b(Vector3(1.9, 0.0, -1.85)), 150)
	await _vers(_b(Vector3(4.0, 0.0, -1.85)), 400)
	_check(_ombre.form == ShadowController.Form.HUMAN and not _ombre.is_dead, "on la traverse debout (encre %.2f)" % _ombre.ink)
	for x in [4.3, 4.55, 4.72, 4.85]:
		Input.action_press(&"jump")
		await _vers(_b(Vector3(x, 0.0, -1.85)), 40)
		Input.action_release(&"jump")
		await _frames(15)
	_check(_local().y > 0.65, "on grimpe au lavabo (%s)" % _local())
	await _appui(&"transform")
	await _frames(25)
	await _vers(_b(Vector3(4.96, 0.0, -1.85)), 120)
	await _frames(140)
	_check(current_scene != null and current_scene.scene_file_path.ends_with("tuyau_refonte.tscn"), "en flaque, on coule dans la bonde : le tuyau")
	# La cuisine se charge en temps réel, l'horloge du test va bien plus vite :
	# on borne l'attente à la montre.
	var limite := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limite:
		await physics_frame
		if current_scene and current_scene.scene_file_path.ends_with("cuisine_refonte.tscn"):
			break
	_check(current_scene != null and current_scene.scene_file_path.ends_with("cuisine_refonte.tscn"), "au bout du tuyau, la cuisine")
	if current_scene and current_scene.has_node("Piece"):
		var cuisine := current_scene.get_node("Piece")
		var jet := current_scene.get_node("Shadow") as ShadowController
		await _frames(10)
		_check(cuisine.arrivee == &"Entree_Bonde" and not jet.visible, "l'ombre est encore dans le robinet")
		for i in 1500:
			await physics_frame
			if jet.visible and not jet.is_in_action():
				break
		await _frames(30)
		_check(cuisine.robinet.ouvert and cuisine.robinet.eau.emitting, "le bras a ouvert l'eau")
		_check(jet.visible and not jet.is_dead and absf(jet.global_position.y - 0.75) < 0.06, "elle tombe dans le bac (%s)" % jet.global_position)
		_check(root.get_node_or_null("EclatTuyau") == null, "le blanc est levé")
		# R : on repart du bac, sans revoir le robinet.
		reload_current_scene()
		await _frames(60)
		cuisine = current_scene.get_node("Piece")
		jet = current_scene.get_node("Shadow") as ShadowController
		_check(cuisine.arrivee == &"Entree_Bonde" and jet.visible and not jet.is_in_action(), "R : elle repart du bac, libre")
		_check(cuisine.robinet.eau.emitting and cuisine.robinet.get_node_or_null("CinematiqueRobinet") == null, "l'eau coule déjà, sans la cinématique")
		await _frames(30)
		current_scene.get_node("Piece")._arrivee()
		await _frames(200)
		_check(current_scene != null and current_scene.scene_file_path == SCENE and current_scene.get_node("Piece").lieu == &"palier",
				"et la cuisine finie ramène au palier de la cave")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(0 if _failures == 0 else 1)


## Des cotes de la salle de bain (repère Godot de bain_refonte.py) au monde.
func _b(p: Vector3) -> Vector3:
	return p + Vector3(6.53, 2.8, -2.8)


func _local() -> Vector3:
	return (_ombre.global_position - Vector3(6.53, 2.8, -2.8)).snapped(Vector3.ONE * 0.01)


func _l(x: float, y: float, z: float) -> float:
	return _capteur.measure_at(_b(Vector3(x, y, z)))


func _poser_b(p: Vector3) -> void:
	_ombre.global_position = _b(p) + Vector3.UP * 0.01
	_ombre.velocity = Vector3.ZERO
	await _frames(10)


func _eclaire(bain: Node) -> int:
	return bain.find_children("LUM_*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.visible).size()


func _attendre_la_main() -> void:
	for i in 1200:
		await physics_frame
		if not _ombre.is_in_action():
			break
	await _frames(5)


## Hauteur du sol (cotes de la salle de bain) sous `p`.
func _sol_sous(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(_b(p), _b(p) + Vector3.DOWN * 3.0, 1)
	var t := _ombre.get_world_3d().direct_space_state.intersect_ray(q)
	return t.position.y - 2.8 if t else -1.0


# --- Outils (cotes de la carte) -----------------------------------------------------

func _x() -> float:
	return _ombre.global_position.x


func _y() -> float:
	return -_ombre.global_position.z


func _lumiere(x: float, y: float) -> float:
	return _capteur.measure_at(_piece._m(x, y))


## Se redresser en (x, y) ; vrai si l'on est debout.
func _debout(x: float, y: float) -> bool:
	await _forme_plate()
	_poser(x, y)
	await _frames(75)
	await _appui(&"transform")
	await _frames(40)
	return _ombre.form == ShadowController.Form.HUMAN


func _poser(x: float, y: float) -> void:
	_ombre.global_position = _piece._m(x, y, 0.01)
	_ombre.velocity = Vector3.ZERO


func _forme_plate() -> void:
	if _ombre.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
	await _frames(40)


## Appuie sur les directions qui mènent vers `dir` (monde), selon la caméra.
func _diriger(dir: Vector3) -> void:
	var cam := root.get_camera_3d()
	var avant := -cam.global_basis.z
	avant.y = 0.0
	avant = avant.normalized()
	var droite := avant.cross(Vector3.UP)
	var d := dir.normalized()
	_axe(&"move_right", &"move_left", d.dot(droite))
	_axe(&"move_forward", &"move_back", d.dot(avant))


func _axe(plus: StringName, moins: StringName, v: float) -> void:
	Input.action_release(moins if v > 0.0 else plus)
	Input.action_press(plus if v > 0.0 else moins, absf(v))


func _relacher() -> void:
	for a in [&"move_right", &"move_left", &"move_forward", &"move_back"]:
		Input.action_release(a)


func _aller(x: float, y: float, images := 200) -> void:
	await _vers(_piece._m(x, y), images)


## Avance en sautant dès qu'une marche arrête ; renvoie l'encre au plus bas.
func _grimper(but: Vector2) -> float:
	var bas := 1.0
	for i in 1200:
		var d: Vector3 = _piece._m(but.x, but.y) - _ombre.global_position
		d.y = 0.0
		bas = minf(bas, _ombre.ink)
		if d.length() < 0.05 or _ombre.is_dead:
			break
		_diriger(d)
		if i % 24 == 12:
			Input.action_press(&"jump")
		elif i % 24 == 18:
			Input.action_release(&"jump")
		await physics_frame
	Input.action_release(&"jump")
	_relacher()
	await _frames(10)
	return bas


func _vers(cible: Vector3, images: int) -> void:
	for i in images:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.03:
			break
		_diriger(d)
		await physics_frame
	_relacher()
	await _frames(3)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + quoi)
	if not ok:
		_failures += 1
