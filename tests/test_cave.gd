extends SceneTree
## Test de la cave (décor Blender `cave.glb`, tools/blender/cave.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_cave.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, cage d'escalier) à 5 (mur
## droit), z = 0 (côté caméra) à -4 (mur avant, soupirail), sol à y = 0 ;
## le palier et la porte de la cuisine sont à y = 2,4. Conception :
## docs/maison_tutoriel.md.

const CAVE := "res://scenes/levels/cave.tscn"
const CUISINE := "res://scenes/pieces/cuisine.tscn"
## Le coin du tableau, derrière le ballon d'eau chaude.
const COIN := Vector3(4.8, 0.0, -3.8)

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cave.cfg"
	Monde.reinitialiser()
	# On arrive de la cuisine, sous la porte.
	Monde.passer("res://scenes/levels/cuisine.tscn", CAVE, &"Entree_Cuisine")
	_niveau = (load(CAVE) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_ombre.died.connect(func(): _morte = true)

	# --- L'arrivée : sur le palier, devant la porte de la cuisine ---
	await _frames(60)
	var p := _ombre.global_position
	_check(p.y > 2.3 and p.y < 2.6 and p.x > 0.1 and p.x < 0.95 and p.z < -3.15,
			"on arrive sur le palier, en haut de l'escalier (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte, "on y arrive vivant")

	# --- Les murs et les lumières ---
	for nom in ["SET_Plafond", "SET_Mur_Camera_Fantome", "SET_Plafond_Cage", "SET_Cage_Cloison_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Mur_Avant", "SET_Mur_Gauche", "SET_Mur_Droit"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.visible and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
				"%s est visible" % nom)
	var perron := _niveau.find_child("LUM_Perron", true, false) as Light3D
	var ampoule := _niveau.find_child("LUM_Ampoule_Cave", true, false) as Light3D
	_check(perron != null and perron.visible and perron.is_in_group(&"shadow_light"),
			"la lampe du perron éclaire par le soupirail")
	_check(ampoule != null and not ampoule.visible and ampoule.is_in_group(&"shadow_light"),
			"l'ampoule de la cave est éteinte (le fusible est sur la cuisine)")
	for nom in ["OBJ_Tableau", "SET_Ballon", "SET_Marches", "OBJ_Porte_Cuisine"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)

	# --- La lumière : la bande du perron, l'ombre du ballon, le coin ---
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var l_bande := capteur.measure_at(Vector3(3.0, 0.0, -2.9))
	_check(l_bande > 2.5, "la bande du perron, en travers de la cave, brûle fort (%.2f)" % l_bande)
	var l_ballon := capteur.measure_at(Vector3(4.35, 0.0, -2.8))
	_check(l_ballon < _ombre.seuil_brulure, "l'ombre du ballon coupe la bande (%.3f)" % l_ballon)
	var l_coin := capteur.measure_at(COIN)
	_check(l_coin < _ombre.seuil_ombre_totale, "le coin du tableau est dans le noir total (%.3f)" % l_coin)
	var l_penombre := capteur.measure_at(Vector3(3.0, 0.0, -1.5))
	_check(l_penombre > _ombre.seuil_ombre_totale and l_penombre < _ombre.seuil_brulure,
			"ailleurs, la pénombre du renvoi, sans danger (%.3f)" % l_penombre)

	# Traverser la bande à pied tue ; par l'ombre du ballon, on arrive au coin.
	await _poser(Vector3(2.6, 0.0, -2.0))
	await _aller(Vector3(2.6, 0.0, -3.7), 200)
	_check(_morte, "traverser la bande du perron à pied tue (encre %.2f)" % _ombre.ink)
	_ombre.respawn()
	_morte = false
	await _poser(Vector3(4.35, 0.0, -2.0))
	for c in [Vector3(4.35, 0.0, -2.95), Vector3(4.75, 0.0, -3.0), COIN]:
		await _aller(c, 200)
	p = _ombre.global_position
	_check(not _morte and p.distance_to(COIN) < 0.15 and _ombre.ink > 0.95,
			"par l'ombre du ballon, on gagne le coin du tableau sans brûler (%s)" % p.snapped(Vector3.ONE * 0.01))
	await _frames(10)
	_check(_ombre.light_level < _ombre.seuil_ombre_totale, "dans le coin, le noir total (forme humaine possible)")

	# Fusible sur la cave : l'ampoule s'allume, le perron s'éteint ; le coin
	# reste noir, le reste de la cave brûle.
	var piece := _niveau.get_node("Piece")
	piece.allumer_ampoule(true)
	for nom in ["LUM_Perron", "LUM_Renvoi_Piece", "LUM_Sous_Porte"]:
		(_niveau.find_child(nom, true, false) as Light3D).visible = false
	await _frames(5)
	l_coin = capteur.measure_at(COIN)
	var l_cave := capteur.measure_at(Vector3(3.0, 0.0, -1.5))
	_check(l_coin < _ombre.seuil_ombre_totale and l_cave > 0.5,
			"ampoule allumée : le coin reste noir (%.3f), la cave brûle (%.2f)" % [l_coin, l_cave])
	piece.allumer_ampoule(false)
	for nom in ["LUM_Perron", "LUM_Renvoi_Piece", "LUM_Sous_Porte"]:
		(_niveau.find_child(nom, true, false) as Light3D).visible = true

	# --- La sortie : sous la porte, vers la cuisine ---
	var sortie: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			sortie = z
	_check(sortie != null and sortie.scene_suivante == "res://scenes/levels/cuisine.tscn"
			and sortie.entree_suivante == &"Entree_Cave" and sortie.flaque_seulement,
			"sous la porte, on remonte vers la cuisine (flaque seulement)")
	var cuisine := (load(CUISINE) as PackedScene).instantiate()
	_check(cuisine.find_child("Entree_Cave", true, false) != null, "la cuisine a son arrivée depuis la cave")
	cuisine.free()

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


func _poser(p: Vector3) -> void:
	_ombre.reformer()
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _aller(cible: Vector3, n: int) -> void:
	var cam := _niveau.get_viewport().get_camera_3d()
	var droite := cam.global_basis.x
	var avant := -cam.global_basis.z
	droite.y = 0.0
	avant.y = 0.0
	var actions := [&"move_right", &"move_left", &"move_back", &"move_forward"]
	for i in n:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.05 or _morte:
			break
		d = d.normalized()
		var v := Vector2(d.dot(droite.normalized()), -d.dot(avant.normalized())).normalized()
		var forces := [maxf(v.x, 0.0), maxf(-v.x, 0.0), maxf(v.y, 0.0), maxf(-v.y, 0.0)]
		for k in 4:
			Input.action_release(actions[k])
			if forces[k] > 0.0:
				Input.action_press(actions[k], forces[k])
		await physics_frame
	for a in actions:
		Input.action_release(a)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)
