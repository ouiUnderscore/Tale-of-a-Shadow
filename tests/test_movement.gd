extends SceneTree
## Test de fumée du déplacement, sans fenêtre :
##   godot --headless --path . -s res://tests/test_movement.gd
## Charge la salle de test, simule des entrées et vérifie que l'ombre
## avance, s'arrête contre un mur saute, se transforme (F), saute plus haut et sprinte.

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	root.add_child(room)
	var shadow: ShadowController = room.get_node("Shadow")
	await _frames(30)
	_check(shadow.is_on_floor(), "l'ombre repose sur le sol")
	var start := shadow.global_position

	# Avancer = s'éloigner de la caméra active (projeté au sol).
	var cam := root.get_viewport().get_camera_3d()
	var cam_fwd := -cam.global_basis.z
	cam_fwd.y = 0.0
	cam_fwd = cam_fwd.normalized()
	Input.action_press(&"move_forward")
	await _frames(30)
	Input.action_release(&"move_forward")
	var moved := shadow.global_position - start
	moved.y = 0.0
	_check(moved.length() > 0.5, "l'ombre avance (%.2f m)" % moved.length())
	_check(get_nodes_in_group(&"ink_drip").size() > 0, "coulée : des gouttes d'encre restent derrière l'ombre (%d)" % get_nodes_in_group(&"ink_drip").size())
	_check(moved.normalized().dot(cam_fwd) > 0.9, "avancer s'éloigne de la caméra (dot=%.2f)" % moved.normalized().dot(cam_fwd))

	# Zones de caméra : jamais de chevauchement.
	var zl: CameraZone = room.get_node("CameraZones/ZoneLeft")
	var zr: CameraZone = room.get_node("CameraZones/ZoneRight")
	_check(not zl.get_global_aabb().intersects(zr.get_global_aabb()), "les zones de caméra ne se chevauchent pas")

	# Allers-retours entre les plans, avec le couloir neutre au milieu (x = 0).
	_check(cam.name == &"CamLeft", "plan de gauche au départ")
	var steps := [
		[Vector3(0, 0.05, -1.2), &"CamLeft", "couloir neutre : on garde le plan de gauche"],
		[Vector3(1.2, 0.05, -1.2), &"CamRight", "entrée zone droite : plan de droite"],
		[Vector3(0, 0.05, -1.2), &"CamRight", "retour au couloir : on garde le plan de droite"],
		[Vector3(-0.6, 0.05, -1.2), &"CamRight", "bord de l'ombre dans la zone gauche, centre hors zone : pas de bascule"],
		[Vector3(-1.2, 0.05, -1.2), &"CamLeft", "centre dans la zone gauche : plan de gauche"],
		[Vector3(1.2, 0.05, -1.2), &"CamRight", "nouvel aller vers la droite : plan de droite"],
		[Vector3(-1.2, 0.05, -1.2), &"CamLeft", "nouveau retour à gauche : plan de gauche"],
	]
	for s in steps:
		shadow.global_position = s[0]
		await _frames(6)
		_check(root.get_viewport().get_camera_3d().name == s[1], s[2])
	shadow.global_position = start
	await _frames(6)

	# Courir longtemps dans une direction fixe : doit buter sur le mur droit (x = 8).
	shadow.global_position = Vector3(5, 0.05, -1.2)
	await _frames(5)
	shadow.velocity = Vector3.ZERO
	for i in 300:
		shadow.velocity.x = 3.0
		await physics_frame
	var x := shadow.global_position.x
	_check(x > 6.0 and x < 8.0, "bloquée par le mur droit (x=%.2f)" % x)

	# Saut de la flaque (goutte aérodynamique).
	await _frames(20)
	_check(shadow.form == ShadowController.Form.FLAT, "départ en flaque")
	var y0 := shadow.global_position.y
	var flat_peak := y0
	Input.action_press(&"jump")
	await _frames(10)
	Input.action_release(&"jump")
	_check(shadow.global_position.y > y0 + 0.3, "le saut décolle (dy=%.2f)" % (shadow.global_position.y - y0))
	_check(shadow.get_jump_gather() > 0.5, "animation de saut : la flaque se résorbe en goutte (%.2f)" % shadow.get_jump_gather())
	var drips_before := get_nodes_in_group(&"ink_drip").size()
	var got_splat := false
	var seen := {}
	for i in 90:
		await physics_frame
		flat_peak = maxf(flat_peak, shadow.global_position.y)
		var st := shadow.get_air_drop_state()
		if st.visible and not seen.has(st.phase):
			seen[st.phase] = st
		if shadow.get_landing_splat() > 0.2:
			got_splat = true
	_check(seen.has(&"rise") and seen[&"rise"].axis.y > 0.5, "montée : goutte orientée vers le haut (pointe en bas)")
	_check(seen.has(&"apex"), "sommet : goutte ronde")
	_check(seen.has(&"fall") and seen[&"fall"].axis.y < 0.0, "descente : goutte orientée vers le bas (pointe en haut)")
	_check(got_splat, "atterrissage : l'encre s'écrase")
	_check(get_nodes_in_group(&"ink_drip").size() > drips_before, "atterrissage : éclaboussure de gouttes")

	# Transformation (touche F) : la pièce 1 n'a aucune lumière.
	await _frames(30)
	_check(shadow.is_room_dark(), "pièce 1 : aucune source de lumière")
	Input.action_press(&"transform")
	await _frames(2)
	Input.action_release(&"transform")
	await _frames(40)
	_check(shadow.form == ShadowController.Form.HUMAN and shadow.morph > 0.99, "F : transformation en humanoïde")
	var col := (shadow.get_node("Collision") as CollisionShape3D).shape as CylinderShape3D
	_check(col.height > 1.5, "l'humanoïde est plus grand que la flaque (%.2f m)" % col.height)
	_check((shadow.get_node("Spirit") as Node3D).visible, "le modèle d'esprit est affiché")
	var absorb := shadow.get_node("Absorb")
	_check(absorb.get_strength() > 0.05, "effet d'absorption de l'obscurité actif (%.2f)" % absorb.get_strength())
	_check(shadow.find_children("*", "Light3D", true, false).all(func(l: Light3D) -> bool: return not l.light_negative),
			"pas de lumière négative : elle ferait un rond noir et éteindrait le halo")

	# Saut plus haut.
	y0 = shadow.global_position.y
	var peak := y0
	Input.action_press(&"jump")
	await _frames(3)
	Input.action_release(&"jump")
	for i in 90:
		await physics_frame
		peak = maxf(peak, shadow.global_position.y)
	_check(peak - y0 > (flat_peak - y0) * 1.5, "saut humanoïde plus haut (%.2f m contre %.2f m)" % [peak - y0, flat_peak - y0])
	_check(not shadow.get_air_drop_state().visible, "pas de goutte en forme humanoïde")

	# Sprint.
	shadow.global_position = Vector3(-3.5, 0.05, 2.0)
	shadow.velocity = Vector3.ZERO
	await _frames(5)
	Input.action_press(&"move_right")
	await _frames(30)
	var walk := Vector2(shadow.velocity.x, shadow.velocity.z).length()
	Input.action_press(&"sprint")
	await _frames(20)
	var run := Vector2(shadow.velocity.x, shadow.velocity.z).length()
	_check(shadow.is_sprinting and run > walk + 1.5, "Maj : sprint (%.1f m/s contre %.1f)" % [run, walk])
	Input.action_release(&"sprint")
	Input.action_release(&"move_right")
	await _frames(30)

	# Retour en flaque.
	Input.action_press(&"transform")
	await _frames(2)
	Input.action_release(&"transform")
	await _frames(40)
	_check(shadow.form == ShadowController.Form.FLAT and shadow.morph < 0.01, "F : retour en flaque")
	_check(col.height < 0.4, "collision de flaque rétablie (%.2f m)" % col.height)

	shadow.respawn()
	await _frames(2)
	_check(shadow.global_position.distance_to(start) < 0.2, "respawn au point de départ")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		_failures += 1
