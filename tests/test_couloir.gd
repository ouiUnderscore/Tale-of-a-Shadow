extends SceneTree
## Test du vrai couloir (décor Blender `couloir.glb`), sans fenêtre :
##   godot --headless --path . -s res://tests/test_couloir.gd
## Repère maison : le couloir va de x = 1 à 6 (mur du fond z = -5,35, mur
## fantôme côté caméra z = -4,15), l'escalier descend de x = 6 à 9.
## Caméra face au mur du fond : droite = +x, avant = -z.

const COULOIR := "res://scenes/levels/couloir.tscn"

var _failures := 0
var _ombre: ShadowController
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_couloir.cfg"
	Monde.reinitialiser()
	var piece: Node3D = (load(COULOIR) as PackedScene).instantiate()
	root.add_child(piece)
	current_scene = piece
	await _frames(10)
	_ombre = piece.get_node("Shadow")
	_ombre.died.connect(func(): _morte = true)

	# --- La goutte du mur, piégée dans le halo ---
	var goutte: Morceau = piece.find_child("Goutte_Couloir", true, false)
	_check(goutte != null and goutte.capacite == &"mur", "la goutte du mur est dans le couloir")
	await _frames(30)
	_check(goutte.est_piegee(), "elle est piégée dans le halo de la veilleuse")
	var barriere := piece.find_child("SET_Barriere_Escalier", true, false)
	var corps := barriere.find_children("*", "StaticBody3D", true, false) if barriere else []
	_check(corps.size() > 0 and corps[0].is_in_group(&"non_adherent"), "la barrière est non adhérente")

	# --- La barrière arrête la flaque ---
	await _poser(Vector3(5.6, 0.0, -5.0))
	await _tenir(&"move_right", 90)
	_check(_ombre.global_position.x < 6.03, "la barrière arrête la flaque (x %.2f)" % _ombre.global_position.x)
	_check(_ombre.global_position.y > -0.05, "elle reste sur le palier")

	# --- Par le mur, on passe au-dessus ---
	_ombre.peut_monter_murs = true
	await _poser(Vector3(5.5, 0.0, -5.26))
	await _appui(&"grab")
	_check(_ombre.sur_mur, "plaquée au mur du fond")
	await _tenir(&"move_forward", 140)
	_check(_ombre.global_position.y > 0.8, "elle monte plus haut que la barrière (y %.2f)" % _ombre.global_position.y)
	await _tenir(&"move_right", 130)
	_check(_ombre.sur_mur and _ombre.global_position.x > 6.15,
			"elle longe le mur au-dessus de la barrière (x %.2f)" % _ombre.global_position.x)
	# Descente : la caméra regarde un peu de biais, on corrige à la main pour
	# rester entre la barrière et la fenêtre de l'escalier (x 7,2).
	Input.action_press(&"move_back")
	for i in 400:
		if not _ombre.sur_mur:
			break
		if _ombre.global_position.x > 6.7:
			Input.action_press(&"move_left")
		else:
			Input.action_release(&"move_left")
		await physics_frame
	Input.action_release(&"move_back")
	Input.action_release(&"move_left")
	await _frames(20)
	_check(not _ombre.sur_mur and _ombre.is_on_floor(), "elle redescend sur une marche (%s)" % _ombre.global_position)
	_check(_ombre.global_position.x > 6.05 and _ombre.global_position.y < 0.0,
			"derrière la barrière, dans l'escalier (%s)" % _ombre.global_position)
	_check(not _morte, "sans brûler")

	# --- On éteint la veilleuse : la goutte se libère ---
	var inter: LightSwitch = piece.find_child("Interrupteur", true, false)
	inter._interact(_ombre)
	await _frames(40)
	_check(not goutte.est_piegee(), "veilleuse éteinte : la goutte n'est plus piégée")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


func _poser(p: Vector3) -> void:
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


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
