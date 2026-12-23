extends SceneTree
## Test des canalisations (décor Blender `canalisations.glb`,
## tools/blender/canalisations.py), sans fenêtre :
##   godot --headless --path . -s res://tests/test_canalisations.gd
## Repère (Godot) : les tuyaux vus en coupe, axe à z = 0 (intérieur de
## z -0,11 à 0,11). Tuyau du haut : sol à y = 2,4, de x 0,19 à 3,41, trou de
## la descente vers x 0,41, grille du ciel vers x 3,3. Tuyau du bas : sol à
## y = 1,0, de x -1,01 à 3,2, grille vers x -0,9 ; montée jusqu'au siphon
## (x 3,95, y 1,32), sortie vers l'évier de la cuisine. Conception :
## docs/maison_tutoriel.md (« Canalisations »).

const CANAL := "res://scenes/levels/canalisations.tscn"

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _capteur: LightSensor
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# La bonde de la salle de bain mène ici.
	var bain := (load("res://scenes/levels/salle_de_bain.tscn") as PackedScene).instantiate()
	root.add_child(bain)
	await _frames(2)
	var bonde := bain.find_child("ZONE_Sortie_Bonde", true, false) as ExitZone
	# Depuis le 22/12, la bonde mène à la descente (un film, scenes/levels/
	# descente.tscn) : ce niveau reste jouable seul, hors du parcours.
	_check(bonde != null and bonde.entree_suivante == &"Entree_Bonde",
			"la bonde de la salle de bain garde l'entrée Entree_Bonde")
	bain.free()

	Monde.chemin = "user://test_canalisations.cfg"
	Monde.reinitialiser()
	Monde.passer("res://scenes/levels/salle_de_bain.tscn", CANAL, &"Entree_Bonde")
	_niveau = (load(CANAL) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)

	for nom in ["LUM_Lune_Grille_Haute", "LUM_Lune_Grille_Basse", "LUM_Cuisine_Evier", "ZONE_Sortie_Evier",
			"Tuyau_Haut_Grille", "Pied_Descente", "Tuyau_Bas_Grille", "Pied_Montee"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est dans le décor" % nom)

	# --- L'arrivée : on tombe de la bonde dans le tuyau du haut ---
	await _frames(60)
	var p := _ombre.global_position
	_check(absf(p.y - 2.4) < 0.1 and _ombre.is_on_floor(),
			"on tombe de la bonde dans le tuyau du haut (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte and _capteur.get_light_level() < 0.02, "dans le tuyau, le noir total (%.3f)" % _capteur.get_light_level())
	var cam := _niveau.get_viewport().get_camera_3d()
	_check(cam != null and cam.name == &"CamTuyaux", "la caméra des tuyaux")
	# Dans le tuyau, l'ombre prend la forme du tuyau : un boudin d'encre qui
	# en remplit la section, couché ici, incliné dans la montée.
	var boudin := _ombre.find_child("BoudinTuyau", true, false) as MeshInstance3D
	var blob := _ombre.find_child("ShadowBlob", true, false) as MeshInstance3D
	_check(boudin != null and boudin.visible and blob.layers == 0, "dans le tuyau, l'ombre est un boudin (plus de flaque)")
	var yeux := _ombre.find_child("ShadowEyes", true, false) as Node3D
	_check(yeux.is_visible_in_tree(), "ses yeux restent visibles")
	var rayon := (boudin.mesh as CapsuleMesh).radius
	_check(rayon > 0.08 and rayon < 0.11, "le boudin a la section du tuyau (rayon %.3f)" % rayon)
	_check(absf(boudin.global_basis.y.normalized().y) < 0.2, "couché dans le tuyau couché")
	_check(not (_ombre.get_node("Silhouette") as Node3D).visible, "pas de disque de silhouette dans le tuyau")
	await _poser(Vector3(3.55, 1.25, 0))
	await _frames(40)
	var pente := rad_to_deg(asin(clampf(absf(boudin.global_basis.y.normalized().y), 0.0, 1.0)))
	_check(pente > 15.0 and pente < 35.0, "dans la montée, le boudin suit la pente (%.0f°)" % pente)

	# On remonte : du tuyau du bas, par la descente, jusqu'au tuyau du haut.
	await _poser(Vector3(0.45, 1.02, 0))
	await _tenir([&"move_forward"], 40)
	_check(_ombre.global_position.y > 1.3 and absf(boudin.global_basis.y.normalized().y) > 0.9,
			"haut, au pied de la descente : on y monte, debout (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	var y_accroche := _ombre.global_position.y
	await _frames(40)
	_check(absf(_ombre.global_position.y - y_accroche) < 0.02, "sans touche, l'encre reste accrochée")
	await _tenir([&"move_forward"], 150)
	await _tenir([&"move_forward", &"move_right"], 20)
	await _tenir([&"move_right"], 30)
	await _frames(30)
	var p_haut := _ombre.global_position
	_check(absf(p_haut.y - 2.4) < 0.05 and p_haut.x > 0.6 and _ombre.is_on_floor(),
			"on ressort dans le tuyau du haut (%s)" % p_haut.snapped(Vector3.ONE * 0.01))
	# La bonde est fermée par sa crépine : on ne remonte pas dans la salle de bain.
	await _poser(Vector3(1.6, 2.42, 0))
	await _tenir([&"move_forward"], 200)
	_check(_ombre.global_position.y < 3.3, "en haut de l'arrivée, la crépine de la bonde arrête (%.2f)" % _ombre.global_position.y)
	await _tenir([&"move_back"], 200)
	await _frames(20)
	_check(absf(_ombre.global_position.y - 2.4) < 0.05, "bas : on redescend dans le tuyau")

	# Hors du tuyau vertical de l'arrivée (où l'on tient debout, sans en sortir).
	await _poser(Vector3(2.4, 2.42, 0))
	await _frames(10)
	_check(_ombre.get_transform_block_reason() == "pas assez de place pour se redresser",
			"dans le tuyau, impossible de se redresser (%s)" % _ombre.get_transform_block_reason())
	await _appui(&"transform")
	await _frames(20)
	_check(_ombre.form == ShadowController.Form.FLAT, "la touche de transformation ne fait rien")

	# --- Les lumières : une pénombre sous chaque ouverture, le noir ailleurs ---
	for nom in ["LUM_Lune_Grille_Haute", "LUM_Lune_Grille_Basse", "LUM_Cuisine_Evier"]:
		var l := _niveau.find_child(nom, true, false) as Light3D
		_check(l.is_in_group(&"shadow_light"), "%s est une lumière du jeu" % nom)
	for cas in [["sous la grille du haut", Vector3(3.3, 2.42, 0)],
			["sous la grille du bas", Vector3(-0.9, 1.02, 0)]]:
		await _poser(cas[1])
		await _frames(10)
		var v: float = _capteur.get_light_level()
		_check(v > 0.02 and v < 0.1 and not _morte, "%s, la pénombre sans brûler (%.3f)" % [cas[0], v])
	for cas in [["milieu du tuyau du haut", Vector3(1.8, 2.42, 0)],
			["milieu du tuyau du bas", Vector3(1.4, 1.02, 0)]]:
		await _poser(cas[1])
		await _frames(10)
		_check(_capteur.get_light_level() < 0.02, "%s, le noir total (%.3f)" % [cas[0], _capteur.get_light_level()])

	# --- Les impasses : au bout du tuyau du haut, on revient sans perte ---
	await _poser(Vector3(1.6, 2.42, 0))
	await _aller(Vector3(3.6, 2.42, 0), 400)
	p = _ombre.global_position
	_check(p.x > 3.2 and absf(p.y - 2.4) < 0.1 and not _morte,
			"le bout du tuyau du haut (sous la grille) est atteint (%s)" % p.snapped(Vector3.ONE * 0.01))
	await _aller(Vector3(1.2, 2.42, 0), 400)
	_check(absf(_ombre.global_position.x - 1.2) < 0.1 and _ombre.ink > 0.99,
			"on revient de l'impasse, l'encre intacte (%.2f)" % _ombre.ink)

	# --- La descente : à gauche, on tombe dans le tuyau du bas ---
	await _aller(Vector3(0.0, 2.42, 0), 400)
	await _frames(60)
	p = _ombre.global_position
	_check(absf(p.y - 1.0) < 0.1 and not _morte,
			"à gauche, on tombe dans le tuyau du bas (%s)" % p.snapped(Vector3.ONE * 0.01))

	# L'impasse du bas, sous la grille.
	await _aller(Vector3(-1.2, 1.02, 0), 400)
	p = _ombre.global_position
	_check(p.x < -0.8 and not _morte, "le bout du tuyau du bas est atteint (%s)" % p.snapped(Vector3.ONE * 0.01))

	# --- La montée : à droite, jusqu'à l'évier de la cuisine ---
	var sortie := _niveau.find_child("ZONE_Sortie_Evier", true, false) as ExitZone
	_check(sortie.scene_suivante == "res://scenes/levels/cuisine.tscn" and sortie.entree_suivante == &"Entree_Evier",
			"la sortie mène à l'évier de la cuisine")
	var dedans := [false]
	sortie.reached.connect(func(): dedans[0] = true)
	await _aller(Vector3(4.3, 1.34, 0), 900)
	_check(dedans[0] and not _morte,
			"la montée mène à la sortie de l'évier (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))

	Monde.reinitialiser()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Monde.chemin))
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


func _tenir(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await _frames(n)
	for a in actions:
		Input.action_release(a)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(2)


## Va vers `cible` (sur le plan) en `n` images au plus.
func _aller(cible: Vector3, n: int) -> void:
	var actions := [&"move_right", &"move_left", &"move_back", &"move_forward"]
	for i in n:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.04 or _morte:
			break
		var cam := _niveau.get_viewport().get_camera_3d()
		var droite := cam.global_basis.x
		var avant := -cam.global_basis.z
		droite.y = 0.0
		avant.y = 0.0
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


func _poser(p: Vector3) -> void:
	if _ombre.form != ShadowController.Form.FLAT:
		_ombre.set_form(ShadowController.Form.FLAT, true)
	_ombre.reformer()
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if ok:
		print("  ok  ", message)
	else:
		_failures += 1
		print("ÉCHEC ", message)
