extends SceneTree
## Test des morceaux de soi dans le couloir (maquette), sans fenêtre :
##   godot --headless --path . -s res://tests/test_morceau.gd
## Goutte piégée dans le halo de la veilleuse, libérée à la multiprise, puis
## poursuivie au clavier jusqu'à l'acculer et la récupérer.

const COULOIR := "res://scenes/levels/test_couloir.tscn"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_morceau.cfg"
	Monde.reinitialiser()
	var piece: Node3D = (load(COULOIR) as PackedScene).instantiate()
	root.add_child(piece)
	current_scene = piece
	await _frames(10)
	var ombre: ShadowController = piece.get_node("Shadow")
	var goutte: Morceau = piece.get_node("Goutte_Couloir")
	var interrupteur: LightSwitch = piece.get_node("Interrupteur")
	var hud: Hud = piece.get_node("Hud")
	var echelle_avant := ombre.echelle

	# --- Piégée dans le halo ---
	var depart := goutte.global_position
	await _frames(40)
	_check(goutte.est_piegee(), "la goutte est piégée dans le halo de la veilleuse")
	_check(goutte.global_position.distance_to(depart) < 0.03, "piégée, elle ne bouge pas")

	# --- La multiprise, dans le noir, coupe la veilleuse ---
	ombre.poser_depart(Transform3D(Basis.IDENTITY, Vector3(5.3, 0.0, -0.3)))
	await _frames(10)
	_check(not ombre.is_lit, "la multiprise est dans le noir")
	_check(ombre.focus_activate == interrupteur, "la flaque peut atteindre la multiprise")
	interrupteur.interact(ombre)
	_check(ombre.is_in_action(), "la flaque tend un pseudopode vers la multiprise")
	await create_timer(0.65).timeout   # le contact suit le geste
	await _frames(10)
	_check(not goutte.est_piegee(), "veilleuse éteinte : la goutte est libre")

	# --- Elle fuit l'ombre ---
	ombre.poser_depart(Transform3D(Basis.IDENTITY, goutte.global_position + Vector3(0.45, 0.0, 0.1)))
	var x0 := goutte.global_position.x
	await _frames(30)
	_check(goutte.global_position.x < x0 - 0.1, "la goutte fuit l'ombre (x %.2f → %.2f)" % [x0, goutte.global_position.x])

	# --- Poursuite : on la pousse vers le bout du couloir et on l'accule ---
	var etat := {"recuperee": false, "temps": 0.0}
	goutte.recupere.connect(func(_m): etat.recuperee = true)
	var images := 0
	while images < 60 * 25 and not etat.recuperee and is_instance_valid(goutte):
		_viser(goutte.global_position - ombre.global_position)
		await physics_frame
		images += 1
	etat.temps = images / 60.0
	_relacher()
	await _frames(60)
	_check(etat.recuperee, "acculée, la goutte est récupérée (en %.1f s)" % etat.temps)
	_check(Monde.a(&"mur"), "le mur est retrouvé")
	_check(&"goutte_couloir" in Monde.morceaux, "le morceau est noté")
	# (salle de test, hors de la maison : la taille revient tout de suite)
	_check(ombre.echelle > echelle_avant * 1.1, "l'ombre a grandi (%.3f → %.3f)" % [echelle_avant, ombre.echelle])
	_check(is_equal_approx(Monde.facteur_taille("res://scenes/levels/cuisine.tscn"), 1.0),
			"dans la maison, la taille ne revient pas")
	_check(hud.find_children("*", "Label", true, false).all(func(l): return not (l as Label).is_visible_in_tree() or l.name in [&"Key", &"Action"]), "aucun message à l'écran")

	# --- Déjà récupéré : il ne revient pas ---
	piece.queue_free()
	await _frames(2)
	var encore: Node3D = (load(COULOIR) as PackedScene).instantiate()
	root.add_child(encore)
	current_scene = encore
	await _frames(3)
	_check(encore.get_node_or_null("Goutte_Couloir") == null, "un morceau récupéré ne réapparaît pas")
	var ombre2: ShadowController = encore.get_node("Shadow")
	_check(is_equal_approx(ombre2.echelle, 0.2 * Monde.facteur_taille()),
			"la taille retrouvée reste à la pièce suivante (%.3f)" % ombre2.echelle)

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


## Caméra du couloir face au mur du fond : droite = +x, avant = -z.
func _viser(d: Vector3) -> void:
	_relacher()
	if d.x > 0.02:
		Input.action_press(&"move_right")
	elif d.x < -0.02:
		Input.action_press(&"move_left")
	if d.z < -0.02:
		Input.action_press(&"move_forward")
	elif d.z > 0.02:
		Input.action_press(&"move_back")


func _relacher() -> void:
	for a in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(a)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
