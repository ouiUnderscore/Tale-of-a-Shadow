extends SceneTree
## Test du mur (morceau de soi « mur ») dans le couloir (maquette), sans
## fenêtre :   godot --headless --path . -s res://tests/test_mur.gd
## Caméra du couloir face au mur du fond (z = -0,6) : droite = +x,
## avant = -z (vers le mur du fond).

const COULOIR := "res://scenes/levels/test_couloir.tscn"

var _failures := 0
var _ombre: ShadowController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_mur.cfg"
	Monde.reinitialiser()
	var piece: Node3D = (load(COULOIR) as PackedScene).instantiate()
	# Une caisse au milieu du couloir (dessus à 30 cm) et une vitre.
	piece.add_child(_boite("Caisse", Vector3(2.0, 0.15, 0.2), Vector3(0.4, 0.3, 0.3)))
	var vitre := _boite("Vitre", Vector3(5.0, 0.5, -0.2), Vector3(0.05, 1.0, 0.6))
	vitre.add_to_group(&"non_adherent")
	piece.add_child(vitre)
	root.add_child(piece)
	current_scene = piece
	await _frames(10)
	_ombre = piece.get_node("Shadow")
	var veilleuse: Light3D = piece.get_node("LUM_Veilleuse")

	# --- Sans le pouvoir ---
	await _poser(Vector3(1.0, 0.0, -0.5))
	_check(not _ombre.peut_monter_murs, "au départ, la flaque ne sait pas tenir au mur")
	await _pousser(&"move_forward")
	_check(not _ombre.sur_mur, "sans le pouvoir, pousser contre le mur ne fait pas monter")

	# --- Se plaquer, monter, redescendre ---
	_ombre.peut_monter_murs = true
	await _poser(Vector3(1.0, 0.0, -0.5))
	await _pousser(&"move_forward")
	_check(_ombre.sur_mur, "pousser contre le mur : la flaque s'y plaque, sans touche")
	_check(_ombre.mur_normale.distance_to(Vector3.BACK) < 0.05, "normale du mur du fond (%s)" % _ombre.mur_normale)
	_check(_ombre.global_basis.y.distance_to(Vector3.BACK) < 0.05, "la flaque est à plat sur le mur")
	var y0 := _ombre.global_position.y
	await _tenir(&"move_forward", 60)
	_check(_ombre.sur_mur and _ombre.global_position.y > y0 + 0.15,
			"pousser vers le mur fait monter (y %.2f → %.2f)" % [y0, _ombre.global_position.y])
	_check(absf(_ombre.global_position.z - (-0.6)) < 0.03, "elle reste collée au mur (z %.3f)" % _ombre.global_position.z)
	_check(not _ombre.is_lit, "dans le noir, elle ne brûle pas sur le mur")
	var x0 := _ombre.global_position.x
	await _tenir(&"move_right", 30)
	_check(_ombre.global_position.x > x0 + 0.08, "droite : elle longe le mur")
	await _tenir(&"move_back", 120)
	_check(not _ombre.sur_mur, "en redescendant, elle retrouve le sol")
	await _frames(20)
	_check(_ombre.is_on_floor() and _ombre.global_basis.y.distance_to(Vector3.UP) < 0.01, "debout sur le sol, à plat")

	# --- Coin rentrant : mur du fond → mur de la chambre ---
	await _poser(Vector3(0.6, 0.0, -0.5))
	await _pousser(&"move_forward")
	await _tenir(&"move_forward", 25)
	await _tenir(&"move_left", 90)
	_check(_ombre.sur_mur and _ombre.mur_normale.distance_to(Vector3.RIGHT) < 0.05,
			"au coin, elle passe sur le mur de la chambre (%s)" % _ombre.mur_normale)
	_check(_ombre.global_position.x < 0.03, "plaquée au mur de la chambre (x %.3f)" % _ombre.global_position.x)

	# --- Saut : elle se décroche ---
	await _appui(&"jump")
	_check(not _ombre.sur_mur, "saut : elle se décroche du mur")
	await _frames(60)
	_check(_ombre.is_on_floor(), "puis retombe au sol")

	# --- La lumière la décroche ---
	await _poser(Vector3(2.7, 0.0, -0.5))
	await _pousser(&"move_forward")
	await _tenir(&"move_forward", 15)
	_check(_ombre.sur_mur, "plaquée près de la veilleuse")
	var tombee := false
	for i in 150:
		Input.action_press(&"move_right")
		await physics_frame
		if not _ombre.sur_mur:
			tombee = true
			break
	Input.action_release(&"move_right")
	_check(tombee, "dans le halo de la veilleuse, elle tombe du mur")
	await _frames(60)

	# --- Sur le dessus d'un meuble ---
	veilleuse.visible = false
	await _poser(Vector3(1.7, 0.0, 0.2))
	await _pousser(&"move_right")
	_check(_ombre.sur_mur and _ombre.mur_normale.distance_to(Vector3.LEFT) < 0.05, "plaquée au flanc de la caisse")
	for i in 90:
		Input.action_press(&"move_right")
		await physics_frame
		if not _ombre.sur_mur:
			break
	Input.action_release(&"move_right")
	await _frames(10)
	_check(not _ombre.sur_mur and _ombre.global_position.y > 0.28 and _ombre.global_position.x > 1.82,
			"en haut, elle passe sur le dessus de la caisse (%s)" % _ombre.global_position)

	# --- Surface interdite ---
	await _poser(Vector3(4.85, 0.0, -0.2))
	await _pousser(&"move_right")
	_check(not _ombre.sur_mur, "une vitre ne retient pas l'ombre")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


func _boite(nom: String, centre: Vector3, taille: Vector3) -> StaticBody3D:
	var corps := StaticBody3D.new()
	corps.name = nom
	corps.position = centre
	var forme := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = taille
	forme.shape = b
	corps.add_child(forme)
	return corps


func _poser(p: Vector3) -> void:
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


## Pousse dans une direction jusqu'à monter au mur (ou au plus `n` images).
func _pousser(action: StringName, n: int = 60) -> void:
	Input.action_press(action)
	for i in n:
		await physics_frame
		if _ombre.sur_mur:
			break
	Input.action_release(action)
	await _frames(2)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await _frames(2)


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
