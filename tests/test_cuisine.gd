extends SceneTree
## Test de la cuisine (décor Blender `cuisine.glb`), sans fenêtre :
##   godot --headless --path . -s res://tests/test_cuisine.gd
## Repère maison : rez-de-chaussée (sol y = -2,6), x = 10,7 à 15,7, mur du
## fond z = -5,35, côté caméra z = -3,15. Caméra face au fond : droite = +x.

const CUISINE := "res://scenes/levels/cuisine.tscn"
const SOL := -2.6

var _failures := 0
var _piece: Node3D
var _ombre: ShadowController
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cuisine.cfg"
	Monde.reinitialiser()
	Monde.recuperer(&"goutte_couloir", &"mur")   # on arrive du couloir
	_piece = (load(CUISINE) as PackedScene).instantiate()
	_piece.set(&"eclairs_actifs", false)
	root.add_child(_piece)
	current_scene = _piece
	await _frames(10)
	_ombre = _piece.get_node("Shadow")
	_ombre.died.connect(func(): _morte = true)
	var entree := (_piece.find_child("Entree_Couloir", true, false) as Node3D).global_position
	_check(_ombre.global_position.distance_to(entree) < 0.08, "on arrive du bas de l'escalier")
	_check(_ombre.peut_monter_murs, "le mur est acquis")
	await _frames(20)
	_check(not _ombre.is_lit, "l'entrée est dans le noir")

	# --- Éclairs ---
	_check(_piece.call(&"eclair_allume", 0.05) and not _piece.call(&"eclair_allume", 0.15)
			and _piece.call(&"eclair_allume", 0.3) and not _piece.call(&"eclair_allume", 3.0),
			"les éclairs : deux éclats, puis le noir")

	# --- La nappe du frigo barre la pièce ---
	await _poser(Vector3(11.5, SOL, -3.45))
	await _tenir(&"move_right", 100)
	_check(_morte or _ombre.ink < 0.5, "à plat, la nappe du frigo brûle (encre %.2f)" % _ombre.ink)
	_ombre.respawn()
	_morte = false
	await _frames(30)

	# --- Par le flanc du frigo, au-dessus de la lumière ---
	var goutte: Morceau = _piece.find_child("Goutte_Hotte", true, false)
	_check(goutte != null and goutte.est_piegee(), "le morceau est piégé sous la hotte")
	await _poser(Vector3(11.62, SOL, -5.0))
	await _appui(&"grab")
	_check(_ombre.sur_mur and _ombre.mur_normale.distance_to(Vector3.LEFT) < 0.1,
			"plaquée au flanc du frigo (%s)" % _ombre.mur_normale)
	await _tenir(&"move_right", 300)
	_check(not _ombre.sur_mur and _ombre.global_position.y > SOL + 1.7,
			"elle passe sur le dessus du frigo (%s)" % _ombre.global_position)
	await _tenir(&"move_right", 90)
	await _frames(40)
	var p := _ombre.global_position
	_check(p.x > 12.5 and absf(p.y - (SOL + 0.9)) < 0.05, "puis descend sur le plan de travail (%s)" % p)
	_check(not _morte, "sans brûler")

	# --- La hotte : l'éteindre, puis récupérer le morceau ---
	var inter: LightSwitch = _piece.find_child("Interrupteur_Hotte", true, false)
	_check(inter != null and inter.is_on, "l'interrupteur de la hotte est sur la crédence")
	await _poser(Vector3(12.8, SOL + 0.9, -5.15))
	_check(_ombre.focus_activate == inter, "sur le plan de travail, on l'atteint (E)")
	await _appui(&"interact")
	_check(not inter.is_on, "la hotte est éteinte")
	await _frames(30)
	_check(not goutte.est_piegee(), "le morceau n'est plus piégé")
	for i in 600:
		if Monde.a(&"etirer"):
			break
		if is_instance_valid(goutte):
			var vers := goutte.global_position - _ombre.global_position
			_presser(&"move_right", vers.x > 0.03)
			_presser(&"move_left", vers.x < -0.03)
			_presser(&"move_forward", vers.z < -0.03)
			_presser(&"move_back", vers.z > 0.03)
		await physics_frame
	for a in [&"move_right", &"move_left", &"move_forward", &"move_back"]:
		Input.action_release(a)
	await _frames(120)
	_check(Monde.a(&"etirer"), "le morceau récupéré rend « s'étirer »")
	_check(is_equal_approx(_ombre.echelle, 0.2 * (1.0 + 2.0 * Monde.GAIN_PAR_MORCEAU)),
			"deux morceaux : l'ombre a grandi (%.3f)" % _ombre.echelle)

	# --- Le chat : la lumière ne brûle pas dans un corps ---
	var chat: PossessableHost = _piece.get_node("Chat")
	var panier := (_piece.find_child("Panier_Chat", true, false) as Node3D).global_position
	_check(chat.global_position.distance_to(panier) < 0.05, "le chat dort dans son panier")
	await _poser(chat.global_position + Vector3(0.12, 0.0, 0.0))
	_check(_ombre.focus_host == chat, "sur l'ombre du chat, on peut le posséder")
	_check(not _ombre.is_lit, "le panier est à l'abri de la lumière du frigo")
	await _appui(&"possess")
	await _frames(70)
	_check(_ombre.possessed == chat, "on possède le chat")
	var sortie: ExitZone = _piece.find_child("ZONE_Sortie_Jardin", true, false)
	_check(sortie != null and sortie.par_hote, "la chatière n'accepte qu'un hôte")
	# Autour de la porte du frigo, par sa nappe, puis entre la table et le plan de travail.
	for cible in [Vector3(12.2, SOL, -3.7), Vector3(12.6, SOL, -4.4), Vector3(15.5, SOL, -4.3)]:
		for i in 300:
			if sortie.done:
				break
			var vers: Vector3 = cible - chat.global_position
			if Vector2(vers.x, vers.z).length() < 0.08:
				break
			_presser(&"move_right", vers.x > 0.04)
			_presser(&"move_left", vers.x < -0.04)
			_presser(&"move_forward", vers.z < -0.04)
			_presser(&"move_back", vers.z > 0.04)
			await physics_frame
	for a in [&"move_right", &"move_left", &"move_forward", &"move_back"]:
		Input.action_release(a)
	_check(not _morte, "possédé, on traverse la lumière sans brûler")
	_check(sortie.done, "le chat passe la chatière (%s, possédé %s, encre %.2f)"
			% [chat.global_position, _ombre.possessed != null, _ombre.ink])
	await _frames(60)

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


func _presser(action: StringName, oui: bool) -> void:
	if oui:
		Input.action_press(action)
	else:
		Input.action_release(action)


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
