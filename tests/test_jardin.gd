extends SceneTree
## Test du jardin (décor Blender `jardin.glb`), sans fenêtre :
##   godot --headless --path . -s res://tests/test_jardin.gd
## Repère maison : on sort de la cuisine (pignon x = 15,8) vers l'est, jusqu'à
## la clôture de la lisière (x = 27,6). Sol y = -2,6. Les éclairs viennent de
## l'est : l'ombre des choses s'étend vers la maison (-x).

const JARDIN := "res://scenes/levels/jardin.tscn"
const SOL := -2.6
## Abris d'ouest en est : sacs de terreau, cabane, composteur, clôture.
const ABRIS := [Vector3(20.25, SOL, -4.75), Vector3(22.2, SOL, -4.4), Vector3(24.6, SOL, -4.8),
		Vector3(26.6, SOL, -4.6)]

var _failures := 0
var _niveau: Node3D
var _piece: Piece
var _ombre: ShadowController
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_jardin.cfg"
	Monde.reinitialiser()
	_niveau = (load(JARDIN) as PackedScene).instantiate()
	_piece = _niveau.get_node("Piece")
	_piece.set(&"eclairs_actifs", false)
	_piece.set(&"pluie", false)
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_ombre.died.connect(func(): _morte = true)
	var capteur: LightSensor = _ombre.get_node("LightSensor")
	var entree := (_piece.find_child("Entree_Cuisine", true, false) as Node3D).global_position
	_check(_ombre.global_position.distance_to(entree) < 0.08, "on arrive sous la porte de la cuisine")
	_check(_niveau.find_child("Chat", true, false) == null, "pas de chat : pas de possession pour l'instant")
	_check(_piece.get_node_or_null("Ciel") != null, "le ciel d'orage, l'œil de la tempête")
	var trainee := _piece.get_node_or_null("Trainee")
	_check(trainee != null and trainee.get_child_count() >= 5, "la traînée lumineuse montre le chemin")
	var bout := (trainee.get_child(trainee.get_child_count() - 1) as Node3D).global_position if trainee else Vector3.ZERO
	_check(bout.x > 26.5, "elle mène au portillon (%s)" % bout)
	_check(is_equal_approx(_piece.call(&"calme_a", 22.0), 1.0) and is_equal_approx(_piece.call(&"calme_a", 31.0), 0.0),
			"l'œil de la tempête est calme : passé la clôture, plus d'éclairs")

	# --- Le motif des éclairs ---
	var n := func(t: float) -> int: return _piece.call(&"niveau_eclair", t)
	_check(n.call(0.04) == 1 and n.call(0.15) == 0 and n.call(0.8) == 2 and n.call(0.9) == 0 and n.call(1.1) == 2
			and n.call(3.0) == 0, "une lueur annonce l'éclair, puis deux éclats, puis le noir")

	# --- Éclat : la pelouse brûle, les abris protègent ---
	var eclair: DirectionalLight3D = _piece.find_child("LUM_Eclair_Jardin", true, false)
	_piece.set_process(false)
	eclair.visible = true
	var force: float = _piece.get(&"_energie_eclair")
	eclair.light_energy = force
	await _frames(1)
	var decouvert := capteur.measure_at(Vector3(22.0, SOL + 0.01, -3.3))
	_check(decouvert > 3.0, "à découvert, l'éclat brûle fort (%.2f)" % decouvert)
	_check(capteur.measure_at(entree) < _ombre.seuil_brulure, "la vigne de la pergola abrite la terrasse")
	for abri in ABRIS:
		var l := capteur.measure_at(abri + Vector3.UP * 0.01)
		_check(l < _ombre.seuil_brulure, "abri en %s (%.3f)" % [abri, l])
	eclair.light_energy = force * float(_piece.get(&"part_annonce"))
	await _frames(1)
	var annonce := capteur.measure_at(Vector3(22.0, SOL + 0.01, -3.3))
	_check(annonce < _ombre.seuil_brulure, "la lueur d'annonce ne brûle pas (%.3f)" % annonce)
	eclair.visible = false
	_piece.set_process(true)

	# Pris à découvert pendant un éclair : c'est fini.
	_piece.set(&"eclairs_actifs", true)
	await _poser(Vector3(22.0, SOL, -3.3))
	_piece.set(&"_t_eclair", 0.6)
	await _frames(60)
	_check(_morte or _ombre.ink < 0.25, "pris par l'éclair à découvert (encre %.2f)" % _ombre.ink)
	_ombre.respawn()
	_morte = false
	await _poser(entree)   # respawn ramène au dernier départ posé
	await _frames(30)

	# --- La traversée, d'abri en abri, entre deux éclairs ---
	_piece.set(&"_t_eclair", 2.0)
	# [cible, on attend la fin d'un éclair avant d'y aller]. Derrière la
	# vigne on attend, puis on file par l'ouverture jusqu'aux sacs.
	var chemin := [[Vector3(16.7, SOL, -5.0), false], [Vector3(17.5, SOL, -5.3), false],
			[Vector3(18.3, SOL, -5.8), true], [ABRIS[0], false],
			[Vector3(20.45, SOL, -4.2), true], [ABRIS[1], false], [Vector3(23.15, SOL, -4.8), false], [ABRIS[2], true], [Vector3(24.8, SOL, -5.05), false],
			[Vector3(25.6, SOL, -5.05), false], [ABRIS[3], false]]
	for i in chemin.size():
		var cible: Vector3 = chemin[i][0]
		if chemin[i][1]:
			await _apres_eclair()
		await _aller(cible)
		_check(not _morte and _ombre.global_position.distance_to(cible) < 0.15,
				"étape %d : %s (encre %.2f, t %.2f)" % [i, cible, _ombre.ink, _piece.get(&"_t_eclair")])
		if _morte:
			break
	# Le portillon : on se glisse dessous, en flaque.
	var sortie: ExitZone = _piece.find_child("ZONE_Sortie_Foret", true, false)
	_check(sortie != null and sortie.flaque_seulement and sortie.scene_suivante.ends_with("foret.tscn"),
			"la sortie mène à la forêt, sous le portillon")
	await _apres_eclair()
	await _aller(Vector3(28.1, SOL, -4.6), sortie)
	_check(not _morte, "sans brûler")
	_check(sortie.done, "on passe sous le portillon (%s)" % _ombre.global_position)

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


## Attend que l'éclair vienne de finir (début de la longue accalmie).
func _apres_eclair() -> void:
	for i in 400:
		var t: float = _piece.get(&"_t_eclair")
		if t > 1.35 and t < 1.6:
			return
		await physics_frame


func _aller(cible: Vector3, sortie: ExitZone = null) -> void:
	for i in 400:
		if _morte or (sortie and sortie.done):
			break
		var vers := cible - _ombre.global_position
		vers.y = 0.0
		if vers.length() < 0.06:
			break
		# Comme un stick : la direction voulue, dans le repère des commandes de
		# l'ombre (celui de la caméra ; après une coupe, l'ancien tant qu'on
		# tient le stick).
		var repere: Basis = _ombre.get(&"_input_basis")
		var droite := repere.x
		var avant := -repere.z
		var d := vers.normalized()
		_doser(&"move_right", d.dot(droite))
		_doser(&"move_left", -d.dot(droite))
		_doser(&"move_forward", d.dot(avant))
		_doser(&"move_back", -d.dot(avant))
		await physics_frame
	for a in [&"move_right", &"move_left", &"move_forward", &"move_back"]:
		Input.action_release(a)
	await _frames(3)


func _doser(action: StringName, force: float) -> void:
	if force > 0.05:
		Input.action_press(action, clampf(force, 0.0, 1.0))
	else:
		Input.action_release(action)


func _poser(p: Vector3) -> void:
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
