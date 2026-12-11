extends SceneTree
## Test de « s'étirer » (glisser le long d'une ombre portée) :
##   godot --headless --path . -s res://tests/test_etirer.gd
## Un sol, une lumière rasante (20° au-dessus de l'horizon, vers +x) et des
## caisses de 40 cm : l'ombre d'une caisse s'étend vers +x sur
## 0,4 / tan 20° ≈ 1,10 m. La flaque est à l'échelle `ECHELLE` (≈ 10 cm de
## rayon) : le bout atteint est celui de l'ombre à la hauteur de mesure, moins
## la demi-longueur du trait de mesure (voir `_bout`).

const OMBRE := "res://scenes/player/shadow.tscn"
const PENTE := 20.0
const ECHELLE := 0.25

var _failures := 0
var _ombre: ShadowController
var _lune: DirectionalLight3D
var _piece: Node3D
var _refus := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_etirer.cfg"
	Monde.reinitialiser()
	_piece = Node3D.new()
	_piece.name = "Piece"
	_piece.add_child(_boite("Sol", Vector3(0, -0.05, 0), Vector3(30, 0.1, 30)))
	var cam := Camera3D.new()
	cam.position = Vector3(1.5, 6, 6)
	_piece.add_child(cam)
	_lune = DirectionalLight3D.new()
	_lune.add_to_group(&"shadow_light")
	_lune.light_energy = 1.0
	_orienter(0.0)
	_piece.add_child(_lune)
	# Caisse 1 : son ombre va de x = 1,15 à x ≈ 2,25 (z dans ±0,15).
	var caisse := _boite("Caisse", Vector3(1.0, 0.2, 0.0), Vector3(0.3, 0.4, 0.3))
	_piece.add_child(caisse)
	# Un piquet fin (2,5 cm), loin des autres : ombre plus fine que la flaque.
	_piece.add_child(_boite("Piquet", Vector3(0.875, 0.2, 4.0), Vector3(0.05, 0.4, 0.025)))
	_ombre = (load(OMBRE) as PackedScene).instantiate()
	_ombre.name = "Shadow"
	_ombre.echelle = ECHELLE
	_piece.add_child(_ombre)
	root.add_child(_piece)
	current_scene = _piece
	cam.look_at(Vector3(1.5, 0, 0))
	cam.current = true
	_ombre.invincible = true
	_ombre.etirement_refuse.connect(func(): _refus += 1)
	await _frames(10)

	# --- Sans le pouvoir ---
	await _poser(Vector3(1.3, 0, 0))
	await _appui(&"etirer")
	_check(not _ombre.etiree, "sans le pouvoir, la touche ne fait rien")
	_check(_refus == 0, "sans le pouvoir, pas même un refus (rien ne se révèle)")

	_ombre.peut_etirer = true
	# --- Dans l'ombre de la caisse : on glisse jusqu'à son bout ---
	await _poser(Vector3(1.3, 0, 0))
	_check(not _ombre.is_lit, "derrière la caisse, la flaque est à l'abri")
	await _appui(&"etirer")
	_check(_ombre.etiree, "la touche fond la flaque dans l'ombre portée")
	await _fin_glissement()
	var x := _ombre.global_position.x
	var bout := _bout(1.15, PENTE)
	_check(absf(x - bout) < 0.06, "elle glisse jusqu'au bout de l'ombre (x = %.2f, bout ≈ %.2f)" % [x, bout])
	_check(absf(_ombre.global_position.z) < 0.15, "elle reste dans l'ombre (z = %.2f)" % _ombre.global_position.z)
	_check(_ombre.light_level < _ombre.seuil_brulure, "au bout, étirée, elle ne brûle pas (%.3f)" % _ombre.light_level)
	await _frames(20)
	_check(_ombre.etiree and absf(_ombre.global_position.x - x) < 0.01, "au repos, elle reste étirée là")
	await _tenir(&"move_back", 3)
	_check(not _ombre.etiree, "bouger lui rend sa forme de flaque")

	# --- Plus rasante, plus loin ---
	_orienter(0.0, 12.0)
	await _poser(Vector3(1.3, 0, 0))
	await _appui(&"etirer")
	await _fin_glissement()
	x = _ombre.global_position.x
	bout = _bout(1.15, 12.0)
	_check(absf(x - bout) < 0.06, "lumière plus rasante : ombre plus longue (x = %.2f, bout ≈ %.2f)" % [x, bout])
	await _tenir(&"move_back", 3)
	_orienter(0.0)

	# --- Au bord : la flaque touche l'ombre sans y être ---
	await _poser(Vector3(1.4, 0, 0.24))  # bord de l'ombre à z = 0,15 : la flaque (r ≈ 0,1) le touche
	_check(_ombre.is_lit, "à côté de l'ombre, la flaque est dans la lumière")
	await _appui(&"etirer")
	_check(_ombre.etiree, "au bord d'une ombre portée, la touche l'y fait entrer")
	await _fin_glissement()
	x = _ombre.global_position.x
	_check(absf(x - _bout(1.15, PENTE)) < 0.06 and absf(_ombre.global_position.z) < 0.15, "puis elle glisse jusqu'au bout (%.2f, %.2f)" % [x, _ombre.global_position.z])
	await _tenir(&"move_back", 3)

	# --- Loin de toute ombre portée : refus ---
	await _poser(Vector3(5.0, 0, -3.0))
	var refus := _refus
	await _appui(&"etirer")
	_check(not _ombre.etiree and _refus == refus + 1, "loin de toute ombre portée : refus, rien ne bouge")

	# --- Une ombre fine (piquet de 6 cm) suffit, étirée en ligne ---
	await _poser(Vector3(1.05, 0, 4.0))
	_check(_ombre.is_lit, "sur l'ombre du piquet, la flaque entière déborde dans la lumière")
	await _appui(&"etirer")
	await _fin_glissement()
	x = _ombre.global_position.x
	_check(_ombre.etiree and absf(x - _bout(0.9, PENTE)) < 0.06, "elle glisse le long de l'ombre fine (x = %.2f, bout ≈ %.2f)" % [x, _bout(0.9, PENTE)])
	await _frames(3)
	_check(not _ombre.is_lit, "étirée en trait, l'ombre fine la protège (%.3f)" % _ombre.light_level)
	await _tenir(&"move_back", 3)

	# --- Enchaîner : une deuxième caisse dont l'ombre touche la première ---
	var caisse2 := _boite("Caisse2", Vector3(1.65, 0.2, 0.3), Vector3(0.3, 0.4, 0.3))
	_piece.add_child(caisse2)
	await _frames(3)
	await _poser(Vector3(1.3, 0, 0))
	await _appui(&"etirer")
	await _fin_glissement()
	x = _ombre.global_position.x
	var z := _ombre.global_position.z
	_check(x > 2.6 and z > 0.15 and z < 0.45, "deux ombres qui se touchent s'enchaînent (%.2f, %.2f ; bout ≈ 2,90)" % [x, z])
	await _tenir(&"move_back", 3)
	caisse2.queue_free()
	await _frames(3)

	# --- L'ombre disparaît pendant le glissement : arrêt au dernier point sûr ---
	await _poser(Vector3(1.3, 0, 0))
	Input.action_press(&"etirer")
	await _frames(1)
	Input.action_release(&"etirer")
	await _frames(3)
	caisse.position.z = 10.0
	await _frames(2)
	var arret := _ombre.global_position.x
	await _fin_glissement()
	_check(not _ombre.glisse() and absf(_ombre.global_position.x - arret) < 0.15,
			"l'ombre s'efface : elle s'arrête où elle était (x = %.2f)" % _ombre.global_position.x)
	await _tenir(&"move_back", 3)
	caisse.position.z = 0.0
	await _frames(3)

	# --- Maintenir la touche : se laisser porter par une ombre qui bouge ---
	await _poser(Vector3(1.3, 0, 0))
	Input.action_press(&"etirer")
	await _frames(2)
	await _fin_glissement()
	var depart := _ombre.global_position
	var toujours := true
	for i in 40:
		_orienter(i * 0.4)  # l'ombre tourne lentement (jusqu'à 16°)
		await physics_frame
		toujours = toujours and _ombre.etiree and not _ombre.is_lit
	var bouge := _ombre.global_position.distance_to(depart)
	_check(toujours, "touche maintenue : elle reste fondue dans l'ombre qui tourne, sans brûler")
	_check(bouge > 0.08, "l'ombre qui tourne la porte (%.2f m)" % bouge)
	Input.action_release(&"etirer")
	await _frames(5)
	_check(_ombre.etiree, "touche relâchée : elle reste où l'ombre l'a menée")
	await _tenir(&"move_back", 3)
	_orienter(0.0)

	# --- Ni en forme humaine, ni sur un mur ---
	await _poser(Vector3(1.3, 0, 0))
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	refus = _refus
	await _appui(&"etirer")
	_check(not _ombre.etiree and _refus == refus + 1, "en forme humaine, on ne s'étire pas")
	_ombre.set_form(ShadowController.Form.FLAT, true)

	# --- Le pouvoir vient du Monde ---
	Monde.recuperer(&"test_etirer", &"etirer")
	_check(Monde.a(&"etirer"), "le morceau « etirer » est noté dans le Monde")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


## La lumière vient de -x (pente `pente` au-dessus de l'horizon), tournée de
## `azimut` degrés autour de la verticale.
func _orienter(azimut: float, pente: float = PENTE) -> void:
	var a := deg_to_rad(pente)
	var d := Vector3(cos(a), -sin(a), 0.0).rotated(Vector3.UP, deg_to_rad(azimut))
	_lune.transform = Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(0, 5, 0))


## Où s'arrête la flaque dans l'ombre d'une caisse de 40 cm dont l'arête
## arrière est en x = `arete`, sous une lumière de pente `pente`.
func _bout(arete: float, pente: float) -> float:
	var h := 0.05 * ECHELLE  # hauteur des points de mesure
	var demi := 0.15 * ECHELLE * 0.5  # demi-trait de mesure
	return arete + (0.4 - h) / tan(deg_to_rad(pente)) - demi


func _fin_glissement() -> void:
	for i in 300:
		await physics_frame
		if not _ombre.glisse():
			break
	await _frames(2)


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


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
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
