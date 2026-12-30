extends SceneTree
## Son corps debout (26/12) : la petite créature encapuchonnée, sa démarche, son écharpe.
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_corps.gd
## Ce n'est qu'une image : on vérifie qu'elle se tient bien (les pattes au sol et qui ne
## glissent pas, l'écharpe à sa place), et que sa taille et sa vitesse n'ont pas changé.

var _failures := 0
var _ombre: ShadowController
var _esprit: Node3D
var _os: Skeleton3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sol := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	(forme.shape as BoxShape3D).size = Vector3(200, 1, 200)
	sol.add_child(forme)
	sol.position.y = -0.5
	root.add_child(sol)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.6, 1.6)
	root.add_child(cam)
	cam.make_current()
	_ombre = (load("res://scenes/player/shadow.tscn") as PackedScene).instantiate()
	_ombre.echelle = 0.2
	root.add_child(_ombre)
	_ombre.position = Vector3(0, 0.02, 0)
	_esprit = _ombre.get_node("Spirit")
	_os = _esprit._skel
	await _attendre(0.3)
	_ombre.set_form(ShadowController.Form.HUMAN)
	await _attendre(1.2)

	print("— Son corps")
	for nom in ["Ear_1_L", "Ear_2_L", "Ear_1_R", "Ear_2_R", "Hand_L", "Hand_R", "Foot_L", "Foot_R"]:
		_check(_os.find_bone(nom) >= 0, "elle a l'os %s" % nom)
	_check(_esprit._eyes.size() == 2, "deux yeux")
	var haut := _point("Head", Vector3(0, 0.95, 0)).y / 0.2
	_check(haut > 1.15 and haut < 1.6, "le haut de sa tête : %.2f m à l'échelle 1 (ancien corps : 1,5)" % haut)
	_check(absf(_patte("L").y) < 0.012 and absf(_patte("R").y) < 0.012, "ses deux pattes touchent le sol (%.3f, %.3f)" % [_patte("L").y, _patte("R").y])

	print("— Elle marche")
	Input.action_press(&"move_right")
	await _attendre(0.6)
	_check(absf(_vitesse() - _ombre.human_speed) < 0.05, "même vitesse qu'avant (%.2f m/s)" % _vitesse())
	await _regarder_les_pattes(false)

	print("— Elle court")
	Input.action_press(&"sprint")
	await _attendre(0.6)
	_check(absf(_vitesse() - _ombre.sprint_speed) < 0.05, "même vitesse qu'avant (%.2f m/s)" % _vitesse())
	await _regarder_les_pattes(true)
	_check(_esprit._angles["UpperArm_L"].x < -0.8, "les bras en arrière (%.2f)" % _esprit._angles["UpperArm_L"].x)
	_check(_esprit._oreilles[0].x > 0.6, "les oreilles couchées (%.2f)" % _esprit._oreilles[0].x)
	var q: PackedVector3Array = _esprit._echarpe._pos[0]
	_check(q[0].x - q[8].x > 0.7, "l'écharpe file derrière elle (%.2f)" % (q[0].x - q[8].x))
	Input.action_release(&"sprint")
	Input.action_release(&"move_right")
	var derape := 0.0
	for i in 30:
		await physics_frame
		derape = maxf(derape, _esprit._derape)
	_check(derape > 0.5, "arrêtée net, elle dérape (%.2f)" % derape)
	await _attendre(1.0)
	_check(_esprit._derape < 0.05 and absf(_patte("L").y) < 0.012, "puis elle se tient")

	print("— Presque plus d'encre, elle se traîne")
	Input.action_press(&"move_left")
	await _attendre(0.6)
	var frais := await _levee()
	var oreille: Vector3 = _esprit._oreilles_pose["Ear_1_L"]
	_ombre.regen_time = 1e6
	_ombre._set_ink(0.08)
	await _attendre(0.8)
	var lasse := await _levee()
	_check(absf(_vitesse() - _ombre.human_speed) < 0.05, "même vitesse qu'avant (%.2f m/s)" % _vitesse())
	_check(lasse < 0.6 * frais, "ses pattes rasent le sol (%.3f m, au lieu de %.3f)" % [lasse, frais])
	_check(_esprit._angles["Spine"].x < -0.2, "le dos rond (%.2f)" % _esprit._angles["Spine"].x)
	_check((_esprit._oreilles_pose["Ear_1_L"] as Vector3).distance_to(oreille) > 0.6, "les oreilles pendent")
	Input.action_release(&"move_left")
	_ombre.regen_time = 1.0
	await _attendre(3.0)
	_check(_ombre.ink == 1.0 and _esprit._las == 0.0, "l'encre revenue, elle se redresse")

	print("— Ses humeurs dans les oreilles")
	for h in [[&"peur", 1.0, "couchées par la peur"], [&"curieuse", -0.2, "dressées par la curiosité"]]:
		_ombre.humeur.montrer(h[0], 1.5)
		await _attendre(1.0)
		var x: float = _esprit._oreilles_pose["Ear_1_L"].x
		_check(x > 0.7 if h[1] > 0.0 else x < h[1], "%s (%.2f)" % [h[2], x])
		await _attendre(1.0)

	print("— L'écharpe, dans tous les sens")
	# Son propre hasard : celui du jeu est partagé, les touches changeaient à chaque fois.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 3
	var faux := 0
	var loin := 0.0
	var grosse := 0.0
	for i in 700:
		if i % 25 == 0:
			for a in [&"move_left", &"move_right", &"move_back", &"move_forward", &"sprint", &"jump"]:
				# Immobile dans sa première flaque : sa tête en sort, plus grosse.
				if hasard.randf() < 0.35 and not (i >= 200 and i < 260):
					Input.action_press(a)
				else:
					Input.action_release(a)
		if i in [200, 450]:
			_ombre.set_form(ShadowController.Form.FLAT)
		if i in [260, 520]:
			_ombre.set_form(ShadowController.Form.HUMAN)
		if i == 350:
			_ombre.global_position = Vector3(9, 0.05, 4)
		await physics_frame
		# Vue plus grosse, son écharpe s'allonge d'autant : ce n'est pas un étirement.
		var part: float = _esprit._echarpe._part
		grosse = maxf(grosse, part)
		for p: PackedVector3Array in _esprit._echarpe._pos:
			for j in p.size():
				faux += 0 if p[j].is_finite() else 1
				loin = maxf(loin, p[j].distance_to(p[0]) / part)
	_check(faux == 0, "aucun point perdu")
	_check(grosse > 1.4, "sa tête sort de la flaque, plus grosse (%.2f)" % grosse)
	_check(loin < 1.3, "elle ne s'étire pas (%.2f m pour 1,05)" % loin)

	print("\nRESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


## Pendant une seconde : une patte posée reste où elle est, chacune passe devant l'autre.
func _regarder_les_pattes(court: bool) -> void:
	var avant := {}
	var glisse := 0.0
	var devant := {"L": -INF, "R": -INF}
	var derriere := {"L": INF, "R": INF}
	var enfonce := 0.0
	var poses := 0
	for i in 60:
		await process_frame
		var d: Demarche = _esprit._demarche
		for c: String in ["L", "R"]:
			var p := _patte(c)
			var x := (p.x - _ombre.global_position.x) / 0.2
			devant[c] = maxf(devant[c], x)
			derriere[c] = minf(derriere[c], x)
			enfonce = minf(enfonce, p.y)
			var ou := fposmod(d.phase + (0.0 if c == "L" else 0.5), 1.0) / d._appui
			if ou < 0.95 and avant.has(c):
				glisse = maxf(glisse, absf(p.x - (avant[c] as Vector3).x) / 0.2)
				poses += 1
			if ou < 0.95:
				avant[c] = p
			else:
				avant.erase(c)
	_check(poses > 5 and glisse < 0.09, "une patte posée ne glisse pas (%.3f m, %d mesures)" % [glisse, poses])
	_check(minf(devant["L"], devant["R"]) > 0.15, "chacune passe devant elle (%.2f, %.2f)" % [devant["L"], devant["R"]])
	_check(maxf(derriere["L"], derriere["R"]) < (0.05 if court else -0.1), "puis derrière (%.2f, %.2f)" % [derriere["L"], derriere["R"]])
	_check(enfonce > -0.012, "elles n'entrent pas dans le sol (%.3f)" % enfonce)


## Pendant une seconde de marche : à quelle hauteur monte une patte, à l'échelle 1.
func _levee() -> float:
	var haut := 0.0
	for i in 60:
		await process_frame
		haut = maxf(haut, maxf(_patte("L").y, _patte("R").y) / 0.2)
	return haut


## Le dessous d'une patte (monde).
func _patte(c: String) -> Vector3:
	return _point("Foot_" + c, Vector3(-0.092 if c == "L" else 0.092, 0.0, -0.035))


## Un point du modèle au repos, porté par un os (monde).
func _point(os: String, p: Vector3) -> Vector3:
	var i := _os.find_bone(os)
	return _os.global_transform * _os.get_bone_global_pose(i) * _os.get_bone_global_rest(i).affine_inverse() * p


func _vitesse() -> float:
	return Vector2(_ombre.velocity.x, _ombre.velocity.z).length()


func _attendre(s: float) -> void:
	for i in ceili(s * 60.0):
		await physics_frame


func _check(ok: bool, texte: String) -> void:
	print("  %s %s" % ["OK    " if ok else "ÉCHEC ", texte])
	if not ok:
		_failures += 1
