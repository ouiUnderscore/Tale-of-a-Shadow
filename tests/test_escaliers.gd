extends SceneTree
## Les deux escaliers de la maison, sans jamais sauter :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_escaliers.gd
## En flaque et debout, on monte et on descend rien qu'en avançant ; le mouvement est
## régulier, on peut s'arrêter ou changer d'avis en route.

const SCENE := "res://scenes/prototypes/salon_refonte.tscn"

var _failures := 0
var _niveau: Node
var _ombre: ShadowController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_escaliers.cfg"
	Monde.reinitialiser()
	_niveau = (load(SCENE) as PackedScene).instantiate()
	_niveau.monde_continu = false
	root.add_child(_niveau)
	current_scene = _niveau
	_ombre = _niveau.get_node("Shadow")
	_ombre.invincible = true
	await _frames(20)
	while _ombre.is_in_action():
		await _frames(1)

	var escaliers: Array[Escalier] = []
	for corps in get_nodes_in_group(Escalier.GROUPE):
		var e := Escalier.de(corps)
		if e:
			escaliers.append(e)
			var pire := 0.0
			for r in e.ressauts:
				pire = maxf(pire, absf(r.z - r.y - 0.2))
			print("   %s : %d marches, de %.2f à %.2f, large %.2f, sens %s, écart %.4f" % [corps.get_parent().name, e.ressauts.size(), e.ressauts[0].y, e.ressauts[-1].z, e.demi_largeur * 2.0, e.sens, pire])
			_check(pire < 0.01, "toutes les marches font 20 cm")
	_check(escaliers.size() == 2, "les deux escaliers sont mesurés (%d)" % escaliers.size())
	for e in escaliers:
		print("== L'escalier qui part de %.2f m" % e.ressauts[0].y)
		for debout: bool in [false, true]:
			await _essayer(e, debout)
	Monde.reinitialiser()
	print("   vitesses : %.2f à plat, %.2f debout" % [_ombre.flat_speed, _ombre.human_speed])
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _essayer(e: Escalier, debout: bool) -> void:
	var nom := "debout" if debout else "en flaque"
	var bas := e.ressauts[0].x - 0.15
	var haut := e.ressauts[-1].x + 0.2
	_ombre.set_form(ShadowController.Form.FLAT, true)
	_ombre.global_position = e.vers_monde(Vector2(bas, e.ressauts[0].y + 0.01), 0.0)
	_ombre.velocity = Vector3.ZERO
	await _frames(10)
	if debout:
		_ombre.set_form(ShadowController.Form.HUMAN, true)
		_ombre.delai_retombee = 1000.0
		await _frames(5)
	# Longer le pied de l'escalier ne fait pas monter ; y aller de biais, si.
	for biais: Array in [[70.0, false], [40.0, true]]:
		for cote: float in [-1.0, 1.0]:
			_ombre.global_position = e.vers_monde(Vector2(bas, e.ressauts[0].y + 0.01), -cote * 0.2)
			await _frames(5)
			var y := _ombre.global_position.y
			for i in 45:
				_diriger(e.sens.rotated(Vector3.UP, deg_to_rad(biais[0] * cote)))
				await _frames(1)
				y = maxf(y, _ombre.global_position.y)
			_relacher()
			_check((y > e.ressauts[0].z - 0.05) == biais[1], "%s, à %d° de l'escalier, %s" % [nom, biais[0], "on monte" if biais[1] else "on passe à côté"])
			await _frames(20)
	_ombre.global_position = e.vers_monde(Vector2(bas, e.ressauts[0].y + 0.01), 0.0)
	await _frames(10)
	var r: Array = await _marcher(e, haut, 1.0)
	_check(r[0], "%s, on monte sans sauter (%.1f s)" % [nom, r[1]])
	_check(r[2] < 0.06, "%s, sans à-coup : %.3f m au plus par image" % [nom, r[2]])
	_check(r[3] < 0.22, "%s, elle n'attend jamais au pied d'une marche (%.2f s)" % [nom, r[3]])
	r = await _marcher(e, bas, -1.0)
	_check(r[0], "%s, on redescend (%.1f s)" % [nom, r[1]])
	_check(r[2] < 0.06, "%s, sans tomber : %.3f m au plus par image" % [nom, r[2]])
	# S'arrêter au milieu : elle finit sa marche et se pose dessus.
	await _marcher(e, (bas + haut) * 0.5, 1.0)
	_relacher()
	await _frames(30)
	var ici := e.vers_ici(_ombre.global_position)
	_check(not _ombre.marches.en_passage and absf(ici.y - e.hauteur(ici.x)) < 0.01 and _ombre.is_on_floor(), "%s, lâchée au milieu, elle est posée sur une marche" % nom)
	# Changer d'avis à chaque instant ne la coince pas.
	for i in 24:
		_diriger(e.sens * (1.0 if i % 2 == 0 else -1.0))
		await _frames(4 + i % 5)
	r = await _marcher(e, haut, 1.0)
	_check(r[0], "%s, après avoir hésité, elle repart et arrive" % nom)
	_ombre.set_form(ShadowController.Form.FLAT, true)
	# Le saut marche toujours.
	if not debout:
		_ombre.global_position = e.vers_monde(Vector2(e.ressauts[3].x + 0.13, e.ressauts[3].z + 0.01), 0.0)
		await _frames(10)
		Input.action_press(&"jump")
		await _frames(6)
		Input.action_release(&"jump")
		_check(_ombre.global_position.y > e.ressauts[3].z + 0.08, "sur une marche, le saut marche toujours")
		await _frames(40)


## Avance dans l'escalier : [arrivée, durée, plus grand pas en une image, plus longue attente].
func _marcher(e: Escalier, but: float, sens: float) -> Array:
	var avant := _ombre.global_position
	var pire := 0.0
	var attente := 0.0
	var immobile := 0.0
	for i in 900:
		_diriger(e.sens * sens + e.large * clampf(-e.vers_ici(_ombre.global_position).z * 3.0, -0.3, 0.3))
		await _frames(1)
		var p := _ombre.global_position
		pire = maxf(pire, p.distance_to(avant))
		immobile = immobile + 1.0 / 60.0 if p.distance_to(avant) < 0.002 else 0.0
		attente = maxf(attente, immobile)
		avant = p
		if (e.vers_ici(p).x - but) * sens > 0.0:
			_relacher()
			return [absf(p.y - e.hauteur(but)) < 0.25, i / 60.0, pire, attente]
	_relacher()
	print("   arrêtée à ", e.vers_ici(_ombre.global_position))
	return [false, 15.0, pire, attente]


func _diriger(dir: Vector3) -> void:
	var cam := root.get_camera_3d()
	var devant := -cam.global_basis.z if absf(cam.global_basis.z.y) < 0.95 else cam.global_basis.y
	devant.y = 0.0
	devant = devant.normalized()
	var droite := devant.cross(Vector3.UP)
	_axe(&"move_right", &"move_left", dir.dot(droite))
	_axe(&"move_back", &"move_forward", -dir.dot(devant))


func _axe(plus: StringName, moins: StringName, v: float) -> void:
	Input.action_release(moins if v > 0.0 else plus)
	Input.action_press(plus if v > 0.0 else moins, absf(v))


func _relacher() -> void:
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(a)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, texte: String) -> void:
	print("  ", "ok   " if ok else "ÉCHEC", " ", texte)
	if not ok:
		_failures += 1
