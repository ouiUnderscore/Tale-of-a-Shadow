extends SceneTree
## Test de la cuisine (décor Blender `cuisine.glb`), sans fenêtre :
##   godot --headless --path . -s res://tests/test_cuisine.gd
## Repère maison : rez-de-chaussée (sol y = -2,6), x = 3,6 à 7,6, mur du
## fond z = -12, côté caméra z = -7,4. Caméra face au fond : droite = +x.
## Frigo au fond à gauche (x 4,15–4,85), plan de travail le long du mur droit
## (façade x = 7), porte du jardin au fond (x 5,7–6,5).

const CUISINE := "res://scenes/levels/cuisine.tscn"
const SOL := -2.6

var _failures := 0
var _niveau: Node3D
var _piece: Piece
var _ombre: ShadowController
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cuisine.cfg"
	Monde.reinitialiser()
	Monde.recuperer(&"goutte_couloir", &"mur")   # on arrive du couloir
	_niveau = (load(CUISINE) as PackedScene).instantiate()
	_piece = _niveau.get_node("Piece")
	_piece.set(&"eclairs_actifs", false)
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_ombre.died.connect(func(): _morte = true)
	_check(_ombre.peut_monter_murs, "le mur est acquis")
	_check(_niveau.find_child("Chat", true, false) == null, "pas de chat : pas de possession pour l'instant")
	await _frames(20)
	_check(not _ombre.is_lit, "l'entrée est dans le noir")

	# --- Éclairs ---
	_check(_piece.call(&"eclair_allume", 0.05) and not _piece.call(&"eclair_allume", 0.15)
			and _piece.call(&"eclair_allume", 0.3) and not _piece.call(&"eclair_allume", 3.0),
			"les éclairs : deux éclats, puis le noir")

	# --- La nappe du frigo barre la pièce ---
	await _poser(Vector3(3.8, SOL, -10.3))
	await _tenir(&"move_right", 100)
	_check(_morte or _ombre.ink < 0.5, "à plat, la nappe du frigo brûle (encre %.2f)" % _ombre.ink)
	_ombre.respawn()
	_morte = false
	await _frames(30)

	# --- Le frigo monte au plafond : pas de passage par-dessus ---
	await _poser(Vector3(3.95, SOL, -11.67))
	await _tenir(&"move_right", 40)
	_check(_ombre.sur_mur and _ombre.mur_normale.distance_to(Vector3.LEFT) < 0.1,
			"pousser contre le flanc du frigo : on y monte (%s)" % _ombre.mur_normale)
	await _tenir(&"move_right", 360)
	await _frames(40)
	_check(_ombre.global_position.x < 4.95, "la colonne du frigo arrête l'ombre (%s)" % _ombre.global_position)
	_check(not _morte, "sans brûler")
	_ombre.respawn()
	await _frames(20)

	# --- Debout, à l'abri de la porte, on la pousse : la lumière s'éteint ---
	var frigo: Light3D = _piece.find_child("LUM_Frigo", true, false)
	var place: Vector3 = _piece.call(&"point_poussee")
	await _poser(place + Vector3(-0.1, 0.0, 0.0))
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	await _frames(20)
	_check(not _ombre.is_lit, "derrière la porte du frigo, à l'abri (debout)")
	_check(_ombre.focus_move != null and _ombre.focus_move.name == "Pousser_Frigo",
			"on peut pousser la porte (focus %s)" % _ombre.focus_move)
	await _appui(&"grab")
	_check(_ombre.is_in_action(), "l'esprit pousse (animation)")
	await _frames(90)
	_check(_piece.get(&"frigo_ferme") and not frigo.is_visible_in_tree(), "la porte se referme, la lumière s'éteint")
	var porte := _piece.find_child("OBJ_Frigo_Porte", true, false) as MeshInstance3D
	var c := Piece.centre(porte)
	_check(c.x > 4.35 and c.z > -11.42 and c.z < -11.28, "la porte est fermée, contre le frigo (centre %s)" % c)
	_check(not _morte, "sans brûler")
	_ombre.set_form(ShadowController.Form.FLAT, true)
	await _frames(10)
	await _poser(Vector3(3.8, SOL, -10.3))
	await _tenir(&"move_right", 200)
	_check(not _morte and _ombre.ink > 0.9 and _ombre.global_position.x > 5.5,
			"frigo fermé, on traverse la pièce (%s, encre %.2f)" % [_ombre.global_position, _ombre.ink])

	# --- Par la façade des meubles, sur le plan de travail ---
	var goutte: Morceau = _piece.find_child("Goutte_Hotte", true, false)
	_check(goutte != null and goutte.est_piegee(), "le morceau est piégé sous la hotte")
	await _poser(Vector3(6.85, SOL, -9.9))
	await _tenir(&"move_right", 40)
	_check(_ombre.sur_mur, "plaquée à la façade des meubles")
	for i in 200:
		Input.action_press(&"move_right")
		await physics_frame
		if not _ombre.sur_mur:
			break
	Input.action_release(&"move_right")
	await _frames(30)
	var p := _ombre.global_position
	_check(absf(p.y - (SOL + 0.9)) < 0.05, "elle passe sur le plan de travail (%s)" % p)
	_check(not _morte, "sans brûler")

	# --- La hotte : l'éteindre, puis récupérer le morceau ---
	var inter: LightSwitch = _piece.find_child("Interrupteur_Hotte", true, false)
	_check(inter != null and inter.is_on, "l'interrupteur de la hotte est sur la crédence")
	await _poser(Vector3(7.35, SOL + 0.9, -8.35))
	_check(_ombre.focus_activate == inter, "sur le plan de travail, on l'atteint (E)")
	await _appui(&"interact")
	await create_timer(0.65).timeout   # le geste précède le contact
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

	# --- On glisse sous la porte du jardin ---
	var sortie: ExitZone = _piece.find_child("ZONE_Sortie_Jardin", true, false)
	_check(sortie != null and sortie.flaque_seulement and not sortie.par_hote, "la sortie est sous la porte, pour la flaque")
	await _poser(Vector3(6.1, SOL, -11.7))
	for i in 200:
		if sortie.done:
			break
		Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	_check(sortie.done, "la flaque glisse sous la porte du jardin (%s)" % _ombre.global_position)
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
