extends "res://tests/test_humeur.gd"
## Ses petites manies quand on ne touche à rien (Manies, 25/12), dans le hall :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_manies.gd
## Elles viennent seulement au calme, s'arrêtent à la première touche, et ne changent
## rien au jeu : même lumière reçue, même place, même vitesse.


func _run() -> void:
	await _ouvrir("user://test_manies.cfg")
	var noir := _chercher(func(v: float) -> bool: return v < 0.01)
	var h := _ombre.humeur
	var esprit := _ombre.get_node("Spirit")

	print("— En flaque : des ronds")
	_poser(noir)
	await _attendre(5.0)
	_check(h.nom == &"calme", "pas tout de suite (%s)" % h.nom)
	var avant := [_ombre.light_level, _ombre.global_position]
	await _jusqu_a(&"ronds", 4.0)
	_check(h.nom == &"ronds", "sans rien toucher, elle fait des ronds (%s)" % h.nom)
	await _attendre(2.0)
	_check(h.manies._bras != null and h.manies._bras.part > 0.9, "du bout du doigt")
	var loin := h.manies._doigt().distance_to(_ombre.global_position)
	_check(loin < 0.5 * _ombre.echelle * _ombre.get_blob_scale(), "dans sa flaque, pas à côté (%.3f m)" % loin)
	_check(h.manies._ronds.size() >= 2, "les ronds s'élargissent (%d)" % h.manies._ronds.size())
	_check(is_equal_approx(avant[0], _ombre.light_level) and _ombre.global_position.is_equal_approx(avant[1]), "même lumière, même place")
	Input.action_press(&"move_right")
	await _attendre(0.2)
	_check(h.nom == &"calme" and h.manies._bras == null, "au premier pas, elle s'arrête (%s)" % h.nom)
	_check(_ombre._tete.sortie == 0.0, "et se remet à plat")
	await _attendre(0.3)
	var allure := Vector2(_ombre.velocity.x, _ombre.velocity.z).length()
	_check(allure > 0.9 * _ombre.flat_speed * _ombre.allure_ici(), "elle va aussi vite qu'avant (%.2f m/s)" % allure)
	_check(h.manies.get_children().all(func(n: Node) -> bool: return not n is BrasEncre), "son petit bras est rentré")
	Input.action_release(&"move_right")

	print("— Ce qui passe avant")
	_poser(noir)
	await _attendre(1.0)
	await _jusqu_a(&"ronds", 8.0)
	_ombre.ressentir(&"contente", 1.0)
	await _attendre(0.1)
	_check(h.nom == &"contente", "une pièce lui demande autre chose : servie (%s)" % h.nom)
	await _attendre(1.2)
	_ombre.bloquer_commandes(9.0)
	await _attendre(8.5)
	_check(h.nom == &"calme", "pendant une cinématique, rien (%s)" % h.nom)
	_ombre.debloquer_commandes()

	print("— Debout : sa capuche")
	_poser(noir)
	_ombre.set_form(ShadowController.Form.HUMAN)
	await _attendre(1.0)
	await _jusqu_a(&"capuche", 9.0)
	_check(h.nom == &"capuche", "elle joue avec sa capuche (%s)" % h.nom)
	await _attendre(2.0)
	var sq: Skeleton3D = esprit._skel
	var pointe: Vector3 = sq.global_transform * (sq.get_bone_global_pose(sq.find_bone("Ear_2_R")) * Vector3(0, 0.1, 0))
	var main: Vector3 = sq.global_transform * (sq.get_bone_global_pose(sq.find_bone("Hand_R")) * Vector3(0, 0.07, 0))
	var haut := 1.5 * _ombre.echelle
	_check(pointe.distance_to(main) < 0.1 * haut, "sa main est sur sa pointe pliée (%.3f m)" % pointe.distance_to(main))
	await _attendre(5.0)
	_check(esprit._capuche_tenue == 0.0, "puis elle la lâche")

	print("— Debout : elle s'assoit")
	await _jusqu_a(&"assise", 9.0)
	_check(h.nom == &"assise", "plus tard, elle s'assoit (%s)" % h.nom)
	await _attendre(2.0)
	var hanches: Vector3 = sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Hips")).origin
	_check(hanches.y - _ombre.global_position.y < 0.2 * haut, "par terre (%.3f m)" % (hanches.y - _ombre.global_position.y))
	var pied: Vector3 = sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Foot_L")).origin
	_check(pied.y > _ombre.global_position.y - 0.01, "ses pieds ne passent pas sous le sol (%.3f m)" % (pied.y - _ombre.global_position.y))
	await _attendre(14.0)
	_check(h.manies._assise, "elle reste assise tant qu'on ne touche à rien")
	_ombre.set_form(ShadowController.Form.FLAT, true)
	await _attendre(0.2)
	_check(h.nom == &"calme" and not h.manies._assise, "une pièce la remet en flaque : plus assise (%s)" % h.nom)
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	await _attendre(1.0)
	h.manies._faites = 1
	await _jusqu_a(&"assise", 9.0)
	await _attendre(1.5)
	Input.action_press(&"move_right")
	await _attendre(0.35)
	hanches = sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Hips")).origin
	_check(h.nom == &"calme" and hanches.y - _ombre.global_position.y > 0.4 * haut * 0.6, "au premier pas, elle est debout (%.3f m)" % (hanches.y - _ombre.global_position.y))
	var vite := Vector2(_ombre.velocity.x, _ombre.velocity.z).length()
	_check(vite > 0.1, "et déjà en marche (%.2f m/s)" % vite)
	Input.action_release(&"move_right")

	print("— La caméra s'approche")
	_ombre.set_form(ShadowController.Form.FLAT, true)
	_poser(noir)
	await _attendre(1.0)
	var ap := h.manies.approche
	var cam := root.get_camera_3d()
	_ombre.ink = 1.0
	await _attendre(12.0)
	_check(ap.part == 0.0, "pas avant quinze secondes")
	await _attendre(8.5)
	_check(ap.part == 1.0, "puis elle vient (%.2f)" % ap.part)
	var ecart := cam.global_position.distance_to(_ombre.global_position)
	_check(ap.distance < 0.4 * ecart, "tout près d'elle à l'image (%.2f m au lieu de %.2f)" % [ap.distance, ecart])
	_check(root.get_camera_3d() == cam and ecart > 2.0, "pour le jeu, la caméra n'a pas bougé")
	var plan := cam.global_transform
	var souris := InputEventMouseMotion.new()
	souris.screen_relative = Vector2(1, 1)
	for i in 30:
		Input.parse_input_event(souris.duplicate())
		await _attendre(0.05)
	_check(ap.part == 1.0, "une souris qui tremble toute seule ne compte pas")
	souris.screen_relative = Vector2(60, 0)
	Input.parse_input_event(souris)
	await _attendre(0.7)
	_check(ap.part == 0.0 and h.nom != &"", "un mouvement de souris la fait repartir")
	await _attendre(20.0)
	_check(ap.part == 1.0, "elle revient si l'on ne touche à rien")
	# Le sens des touches : le même que sans l'approche.
	var droite := (cam.global_basis.x * Vector3(1, 0, 1)).normalized()
	Input.action_press(&"move_right")
	await _attendre(0.25)
	var va := (_ombre.velocity * Vector3(1, 0, 1)).normalized()
	_check(va.dot(droite) > 0.99, "« droite » reste à droite (%.3f)" % va.dot(droite))
	await _attendre(0.45)
	_check(ap.part == 0.0, "à la première touche, la pièce entière revient")
	Input.action_release(&"move_right")
	_check(cam.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_INHERIT, "la caméra est rendue comme avant")

	print("— Une cinématique pendant l'approche")
	_poser(noir)
	await _attendre(20.5)
	_check(ap.part == 1.0, "elle est venue")
	plan = cam.global_transform
	_ombre.bloquer_commandes(3.0)
	var cin := Cinematique.new()
	current_scene.add_child(cin)
	cin.demarrer(root.get_camera_3d())
	cin.couper(plan.origin + Vector3.UP * 0.2, _ombre.global_position)
	await _attendre(0.2)
	_check(ap.part == 0.0 and cam.global_transform.is_equal_approx(plan), "elle lui laisse la place")
	await cin.terminer(0.3)
	await _attendre(0.2)
	_check(root.get_camera_3d() == cam and cam.global_position.distance_to(plan.origin) < 0.05, "et le plan du jeu revient au même endroit")
	_ombre.debloquer_commandes()

	print("— Ses dessins, quand on est pressé")
	var long := await _dessin(&"")
	_check(long > 7.0, "sans rien toucher, on a tout le temps de le lire (%.1f s)" % long)
	var court := await _dessin(&"jump")
	_check(court > 3.5 and court < long - 3.0, "une touche d'action : il défile (%.1f s)" % court)
	_check(absf(await _dessin(&"move_left") - long) < 0.3, "se déplacer n'y change rien")

	print("— Cachée par un meuble")
	_poser(noir)
	await _attendre(0.3)
	_check(ap._place(cam) > 0.0, "rien devant elle : la caméra peut venir")
	var meuble := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	(forme.shape as BoxShape3D).size = Vector3.ONE * 0.3
	var bois := MeshInstance3D.new()
	bois.mesh = BoxMesh.new()
	meuble.add_child(bois)
	meuble.add_child(forme)
	current_scene.add_child(meuble)
	meuble.global_position = _ombre.global_position.lerp(cam.global_position, 0.5 / ecart)
	await _attendre(0.2)
	_check(ap._place(cam) == 0.0, "un meuble devant elle : elle ne vient pas")
	bois.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_check(ap._place(cam) > 0.0, "un mur qui n'est pas dessiné ne compte pas")
	meuble.queue_free()

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Combien de temps dure un dessin (s), si l'on tapote `touche` tout du long.
func _dessin(touche: StringName) -> float:
	var bulle := PenseeDessin.new()
	current_scene.add_child(bulle)
	bulle.jouer(&"bras", _ombre)
	var n := 0
	while is_instance_valid(bulle) and n < 1200:
		if touche != &"" and n % 20 == 0:
			var e := InputEventAction.new()
			e.action = touche
			e.pressed = n % 40 == 0
			Input.parse_input_event(e)
		n += 1
		await physics_frame
	return n / 60.0


## Attend qu'elle fasse `quoi`, au plus `s` secondes.
func _jusqu_a(quoi: StringName, s: float) -> void:
	for i in ceili(s * 60.0):
		if _ombre.humeur.nom == quoi:
			return
		await physics_frame
