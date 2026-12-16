extends SceneTree
## Test du hall (décor Blender `hall.glb`, tools/blender/hall.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_hall.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, porte du salon) à 6,4 (mur
## droit, la cuisine derrière), z = 0 (côté caméra) à -6 (mur du fond, porte
## d'entrée), sol à y = 0 ; le palier à y = 2,8. Conception :
## docs/maison_tutoriel.md.

const HALL := "res://scenes/levels/hall.tscn"
const SALON := "res://scenes/pieces/salon.tscn"
## Devant la porte d'entrée (dans la tache du perron par la vitre), et sur
## le seuil, là où passe le faisceau de la lampe de secours.
const DEVANT_PORTE := Vector3(3.05, 0.0, -5.5)
const SEUIL := Vector3(3.0, 0.0, -5.7)
## Derrière la lampe de secours, et les deux prises.
const DERRIERE_LAMPE := Vector3(4.75, 0.0, -5.25)
const PRISE_ESCALIER := Vector3(5.3, 0.0, -1.35)
const PRISE_PORTE := Vector3(4.95, 0.0, -5.9)
## Sous la porte du salon (le fil de lumière), dans le placard sous l'escalier.
const SOUS_PORTE_SALON := Vector3(0.08, 0.0, -1.4)
const PLACARD := Vector3(5.9, 0.0, -3.8)

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _piece: Node
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_hall.cfg"
	Monde.reinitialiser()
	# Troisième passage : on arrive du salon, le fusible sur le salon.
	Monde.poser_fusible(&"salon")
	Monde.passer("res://scenes/levels/salon.tscn", HALL, &"Entree_Salon")
	_niveau = (load(HALL) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	# Les sorties sont vérifiées par leur signal : pas de vrai passage de pièce.
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)
	_piece = _niveau.get_node("Piece")

	# --- L'arrivée : sous la porte du salon, dans l'ombre ---
	await _frames(60)
	var p := _ombre.global_position
	_check(p.x < 0.6 and p.z < -1.0 and p.z > -1.8, "on arrive par la porte du salon (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte and _ombre.ink > 0.95, "on y arrive vivant, dans l'ombre (encre %.2f)" % _ombre.ink)

	# --- Les murs, le palier, l'escalier ---
	for nom in ["SET_Plafond", "SET_Mur_Camera_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Mur_Gauche", "SET_Mur_Droit", "SET_Mur_Fond", "SET_Palier", "SET_Escalier", "SET_Balustrade",
			"SET_Rampe", "OBJ_Porte_Salon", "OBJ_Porte_Entree", "OBJ_Porte_Placard", "OBJ_Lampe_Secours",
			"OBJ_Socle_Secours", "OBJ_Fil_Secours", "OBJ_Botte_1", "OBJ_Botte_2", "SET_Portemanteau",
			"OBJ_Prise_Porte", "OBJ_Prise_Escalier", "OBJ_Interrupteur_Perron", "SET_Cable_Perron", "SET_Tuyau",
			"SET_Fenetre_Palier_Vitre", "SET_Porte_Chambre", "SET_Porte_Parents", "SET_Porte_Bain"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)
	var haut := _sol_sous(Vector3(3.0, 4.0, -5.4))
	_check(absf(haut - 2.8) < 0.02, "le palier est à 2,8 m (%.2f)" % haut)
	var marches_ok := true
	for i in 14:
		var y := _sol_sous(Vector3(5.9, 3.5, -(1.0 + 0.2714 * (i + 0.5))))
		marches_ok = marches_ok and absf(y - 0.2 * (i + 1)) < 0.02
	_check(marches_ok, "l'escalier monte au palier en quatorze marches de 0,2 m")

	# --- Les lumières, fusible sur le salon : la lampe de secours ---
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var lune := _niveau.find_child("LUM_Lune", true, false) as Light3D
	var perron := _niveau.find_child("LUM_Perron", true, false) as Light3D
	var secours := _niveau.find_child("LUM_Secours", true, false) as Light3D
	var sous_salon := _niveau.find_child("LUM_Sous_Porte_Salon", true, false) as Light3D
	var sous_entree := _niveau.find_child("LUM_Sous_Porte_Entree", true, false) as Light3D
	for l in [lune, perron, secours, sous_salon, sous_entree]:
		_check(l != null and l.is_in_group(&"shadow_light"), "%s est une lumière du jeu" % (l.name if l else "?"))
	_check(lune.visible and secours.visible and not perron.visible and not sous_salon.visible and not sous_entree.visible,
			"fusible sur le salon : la lune et la lampe de secours ; ni perron ni cuisine")
	_check(_emissif("OBJ_Verre_Secours") and not _emissif("OBJ_Diode_Secours"),
			"le verre de la lampe de secours brille, sa diode de charge est éteinte")
	await _frames(3)
	var l_seuil := capteur.measure_at(SEUIL)
	_check(l_seuil > _ombre.seuil_brulure, "la lampe de secours éclaire le seuil de la porte d'entrée (%.2f)" % l_seuil)
	var l_dos := 0.0
	for q in [DERRIERE_LAMPE, PRISE_ESCALIER, PRISE_PORTE]:
		l_dos = maxf(l_dos, capteur.measure_at(q))
	_check(l_dos < _ombre.seuil_brulure, "derrière la lampe et aux deux prises, l'ombre (%.3f)" % l_dos)
	var l_placard := capteur.measure_at(PLACARD)
	_check(l_placard < _ombre.seuil_ombre_totale, "dans le placard sous l'escalier, le noir total (%.3f)" % l_placard)
	_check(capteur.measure_at(SOUS_PORTE_SALON) < _ombre.seuil_brulure, "la cuisine éteinte ne passe plus sous la porte du salon")

	# --- La lune, en bandes au pied de l'escalier ---
	var claires := 0
	var sombres := 0
	for i in 22:
		var l := capteur.measure_at(Vector3(4.2 + i * 0.1, 0.0, -0.6))
		if l > _ombre.seuil_brulure:
			claires += 1
		elif l < 0.06:
			sombres += 1
	_check(claires >= 3 and sombres >= 3, "la balustrade découpe la lune en bandes au pied de l'escalier (%d claires, %d sombres)" % [claires, sombres])

	# --- Fusible sur la cuisine : le perron et la cuisine ---
	Monde.poser_fusible(&"cuisine")
	_piece.appliquer_fusible()
	await _frames(3)
	_check(perron.visible and sous_salon.visible and sous_entree.visible and not secours.visible,
			"fusible sur la cuisine : le perron, la cuisine sous la porte du salon ; la lampe de secours éteinte")
	_check(not _emissif("OBJ_Verre_Secours") and _emissif("OBJ_Diode_Secours"), "la lampe de secours charge (diode verte)")
	var l_perron := capteur.measure_at(DEVANT_PORTE)
	_check(l_perron > _ombre.lumiere_reference, "par la vitre de la porte, le perron brûle très fort (%.2f)" % l_perron)
	var l_fil := capteur.measure_at(SOUS_PORTE_SALON)
	_check(l_fil > _ombre.seuil_brulure, "un fil de lumière sous la porte du salon (%.2f)" % l_fil)
	_check(capteur.measure_at(Vector3(3.0, 0.0, -3.0)) < _ombre.seuil_brulure, "le milieu du hall est dans l'ombre")
	Monde.poser_fusible(&"cave")
	_piece.appliquer_fusible()
	await _frames(3)
	_check(secours.visible and not perron.visible, "fusible sur la cave : la cuisine aussi est coupée, la lampe de secours s'allume")
	Monde.poser_fusible(&"salon")
	_piece.appliquer_fusible()

	# --- Les sorties ---
	var vers_salon: ExitZone = null
	var vers_jardin: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			if (z as ExitZone).scene_suivante.ends_with("salon.tscn"):
				vers_salon = z
			elif (z as ExitZone).scene_suivante.ends_with("jardin.tscn"):
				vers_jardin = z
	_check(vers_salon != null and vers_salon.entree_suivante == &"Entree_Hall" and vers_salon.flaque_seulement,
			"sous la porte du salon, on retourne au salon (flaque seulement)")
	_check(vers_jardin != null and vers_jardin.flaque_seulement, "sous la porte d'entrée, on sort vers le jardin (flaque seulement)")
	var salon := (load(SALON) as PackedScene).instantiate()
	var depuis_salon := false
	for z in salon.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante == HALL and (z as ExitZone).entree_suivante == &"Entree_Salon":
			depuis_salon = true
	_check(depuis_salon, "le salon mène au hall, à l'entrée Entree_Salon")
	salon.free()
	var passee := [false, false]
	vers_salon.reached.connect(func(): passee[0] = true)
	vers_jardin.reached.connect(func(): passee[1] = true)
	await _poser(Vector3(0.4, 0.0, -1.4))
	await _aller(Vector3(-0.45, 0.0, -1.4), 120)
	_check(passee[0], "la flaque se glisse sous la porte du salon")
	_ombre.invincible = true
	await _poser(Vector3(3.05, 0.0, -5.3))
	await _aller(Vector3(3.05, 0.0, -6.5), 150)
	_check(passee[1], "la flaque se glisse sous la porte d'entrée (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	_ombre.invincible = false

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


## Hauteur du sol sous `p` (rayon vers le bas), ou -1.
func _sol_sous(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 6.0, 1)
	var h := _niveau.get_world_3d().direct_space_state.intersect_ray(q)
	return (h.position as Vector3).y if h else -1.0


func _emissif(nom: String) -> bool:
	var m := _niveau.find_child(nom, true, false) as MeshInstance3D
	var mat := m.get_active_material(0) as StandardMaterial3D if m else null
	return mat != null and mat.emission_enabled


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
