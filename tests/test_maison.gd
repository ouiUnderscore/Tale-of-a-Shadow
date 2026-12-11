extends SceneTree
## Test de la maison (chambre, couloir, cuisine et jardin dans une seule
## scène), sans fenêtre :   godot --headless --path . -s res://tests/test_maison.gd

const MAISON := "res://scenes/levels/maison.tscn"
const SOL := -2.6

var _failures := 0
var _maison: Node3D
var _ombre: ShadowController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Une sauvegarde existe (mur acquis)... mais chaque lancement repart à neuf.
	Monde.chemin = "user://test_maison.cfg"
	Monde.reinitialiser()
	Monde.recuperer(&"goutte_couloir", &"mur")
	Monde.morceaux.clear()
	Monde.capacites.clear()
	Monde._charge = true   # comme au lancement du jeu
	_maison = (load(MAISON) as PackedScene).instantiate()
	_maison.set(&"intro_active", false)
	root.add_child(_maison)
	current_scene = _maison
	await _frames(20)
	_ombre = _maison.get_node("Shadow")
	_check(not _ombre.peut_monter_murs and not Monde.a(&"mur"), "nouveau lancement : la capacité du mur n'est pas gardée")
	Monde.reprendre()
	_check(Monde.a(&"mur"), "la sauvegarde reste là, pour un futur « Continuer »")
	Monde.reinitialiser()

	var pieces: Array = _maison.get(&"pieces")
	_check(pieces.size() == 3, "trois pièces autour de la chambre")
	_check(_maison.get(&"piece_courante") == null, "on commence dans la chambre")
	var cam_chambre := _maison.find_child("CAM_Chambre", true, false) as Camera3D
	_check(cam_chambre.current, "caméra de la chambre")

	# --- Doublons retirés ---
	_check(_maison.find_child("SET_Mur_Fin", true, false) == null, "le mur de fin du couloir laisse place à la porte de la cuisine")
	_check(_maison.find_child("SET_Porte_Cuisine", true, false) == null, "une seule porte du jardin")
	for z in _maison.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			_check(not (z as ExitZone).scene_suivante.ends_with("cuisine.tscn")
					and not (z as ExitZone).scene_suivante.ends_with("jardin.tscn"),
					"pas de chargement entre les pièces (%s)" % z.name)
	var fantome := _maison.find_child("SET_Mur_Avant_Fantome_Chambre", true, false)
	_check(fantome != null and fantome.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"le mur fantôme du couloir ne bloque pas la porte de la chambre")

	# --- Debout, trop grande pour la porte ---
	# (Près de la porte, la lueur du couloir passe dessous : debout, l'esprit
	# redevient flaque. On teste donc la collision de la porte directement.)
	await _poser(Vector3(2.55, 0.0, -3.9))
	var depart := Transform3D(Basis.IDENTITY, Vector3(2.55, 0.01, -3.9))
	var choc := KinematicCollision3D.new()
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	var bloque := _ombre.test_move(depart, Vector3(0, 0, -0.5), choc)
	_check(bloque and choc.get_collider().get_parent().name == "SET_Porte", "debout, la porte de la chambre arrête l'ombre")
	_ombre.set_form(ShadowController.Form.FLAT, true)
	_check(not _ombre.test_move(depart, Vector3(0, 0, -0.5)), "à plat, elle passe dessous")
	await _frames(10)

	# --- En flaque, on glisse sous la porte : le couloir ---
	await _poser(Vector3(2.55, 0.0, -3.75))
	var couloir: Piece = _maison.get_node("Pieces/Couloir")
	for i in 240:
		if _ombre.global_position.z < -4.3:
			break
		Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	await _frames(5)
	_check(_ombre.global_position.z < -4.2 and _ombre.global_position.y > -0.05,
			"la flaque glisse sous la porte, dans le couloir (%s)" % _ombre.global_position)
	_check(_maison.get(&"piece_courante") == couloir, "la maison sait qu'on est au couloir")
	_check(not _ombre.is_dead and _ombre.ink > 0.9, "sans brûler sous la porte (encre %.2f)" % _ombre.ink)
	var cam := _maison.get_viewport().get_camera_3d()
	_check(cam != cam_chambre and couloir.is_ancestor_of(cam), "caméra du couloir (%s)" % cam.name)
	_check(not (_maison.get_node("Decor") as Node3D).visible, "la chambre s'efface (les caméras du couloir sont dedans)")
	_check(fantome.visible, "le mur fantôme du couloir fait l'ombre de la chambre")
	var retour: Transform3D = _ombre.get(&"_spawn_transform")
	_check(retour.origin.distance_to(couloir.repere(&"Entree_Chambre").global_position) < 0.01,
			"on revient à l'entrée du couloir en cas de mort")

	# --- L'escalier, vu de côté depuis le jardin : le mur extérieur est coupé ---
	await _poser(Vector3(2.86, SOL, -11.2))
	var cam_esc := _maison.get_viewport().get_camera_3d()
	var facade := _maison.find_child("SET_Facade_Gauche_Escalier", true, false) as VisualInstance3D
	var mur := couloir.find_child("SET_Mur_Gauche_Escalier", true, false) as VisualInstance3D
	_check(cam_esc.name == "CamEscalier" and facade != null and mur != null
			and (cam_esc.cull_mask & facade.layers) == 0 and (cam_esc.cull_mask & mur.layers) == 0,
			"caméra de l'escalier : la façade et le mur du couloir sont coupés pour elle")
	_check(cam_chambre.cull_mask & facade.layers != 0, "la coupe ne vaut que pour elle")

	# --- Du hall à la cuisine ---
	var cuisine: Piece = _maison.get_node("Pieces/Cuisine")
	await _poser(Vector3(3.2, SOL, -10.7))
	await _aller(Vector3(3.85, SOL, -10.7))   # le coin à l'abri de la porte du frigo
	_check(_maison.get(&"piece_courante") == cuisine, "par la porte, la cuisine (%s)" % _ombre.global_position)
	_check(cuisine.is_ancestor_of(_maison.get_viewport().get_camera_3d()), "caméra de la cuisine")
	var lune_couloir := couloir.find_child("LUM_Lune", true, false) as Light3D
	_check(lune_couloir == null or not lune_couloir.visible, "la lune du couloir n'éclaire pas la cuisine")

	# --- Sous la porte du jardin ---
	var jardin: Piece = _maison.get_node("Pieces/Jardin")
	jardin.set(&"eclairs_actifs", false)
	cuisine.set(&"eclairs_actifs", false)   # l'éclair de la vitre tue devant la porte
	cuisine.call(&"_frigo_eteint")           # (la porte du frigo, refermée : test_cuisine)
	await _poser(Vector3(6.1, SOL, -11.7))
	await _aller(Vector3(6.1, SOL, -12.6))
	_check(_maison.get(&"piece_courante") == jardin, "sous la porte, le jardin (%s)" % _ombre.global_position)
	_check((_maison.get_node("WorldEnvironment") as WorldEnvironment).environment == jardin.environnement,
			"l'ambiance du jardin")
	_check(jardin.is_ancestor_of(_maison.get_viewport().get_camera_3d()), "caméra de la terrasse")
	var entree_jardin := jardin.repere(&"Entree_Cuisine").global_position
	_check(entree_jardin.distance_to(Vector3(6.1, SOL, -12.4)) < 0.2,
			"le jardin est tourné derrière la maison : son entrée est devant la porte (%s)" % entree_jardin)
	var ciel := jardin.get_node_or_null("Ciel") as Node3D
	_check(ciel != null and ciel.visible, "le ciel d'orage, vu du jardin")

	# --- Retour à la chambre ---
	await _poser(Vector3(2.5, 0.0, -2.0))
	await _frames(3)
	_check(_maison.get(&"piece_courante") == null and cam_chambre.current
			and (_maison.get_node("Decor") as Node3D).visible, "retour à la chambre")
	_check(lune_couloir == null or not lune_couloir.visible, "la lune du couloir n'éclaire pas la chambre")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


## Avance vers `cible` (au sol), en appuyant selon la caméra courante.
func _aller(cible: Vector3) -> void:
	var touches := [&"move_right", &"move_left", &"move_forward", &"move_back"]
	for i in 400:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.08:
			break
		var cam := _maison.get_viewport().get_camera_3d()
		var droite := Vector3(cam.global_basis.x.x, 0, cam.global_basis.x.z).normalized()
		var avant := Vector3(-cam.global_basis.z.x, 0, -cam.global_basis.z.z).normalized()
		var dir := d.normalized()
		var voulu := [dir.dot(droite) > 0.3, dir.dot(droite) < -0.3, dir.dot(avant) > 0.3, dir.dot(avant) < -0.3]
		for k in 4:
			if voulu[k]:
				Input.action_press(touches[k])
			else:
				Input.action_release(touches[k])
		await physics_frame
	for t in touches:
		Input.action_release(t)
	await _frames(5)


func _poser(p: Vector3) -> void:
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _tenir(action: StringName, n: int) -> void:
	Input.action_press(action)
	await _frames(n)
	Input.action_release(action)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
