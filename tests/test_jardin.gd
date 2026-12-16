extends SceneTree
## Test du jardin (décor Blender `jardin.glb`, tools/blender/jardin.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_jardin.gd
## Repère de la pièce (Godot) : façade à z = 0 (côté caméra, la porte
## d'entrée), clôture et portillon à z = -12, sol à y = 0. Conception :
## docs/maison_tutoriel.md (« Jardin : l'examen »).

const JARDIN := "res://scenes/levels/jardin.tscn"
const HALL := "res://scenes/levels/hall.tscn"
## Sous le banc du perron, sous la brouette renversée.
const SOUS_BANC := Vector3(4.9, 0.0, -0.37)
const SOUS_BROUETTE := Vector3(4.3, 0.0, -7.6)
## À découvert : le perron devant la porte, le milieu de la pelouse.
const PERRON := Vector3(6.05, 0.0, -0.8)
const PELOUSE := Vector3(5.0, 0.0, -6.0)
## L'ombre de la barre de la balançoire (projecteur allumé), celle de la
## haie derrière le portillon (là où l'on sort).
const OMBRE_BARRE := Vector3(3.0, 0.0, -8.5)
const OMBRE_HAIE := Vector3(3.45, 0.0, -12.5)
## Instants du cycle (jardin.gd) : projecteur allumé, noir, éclat de l'éclair.
const T_PROJECTEUR := 1.0
const T_NOIR := 4.0
const T_ECLAT := 5.9

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _piece: Node
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_jardin.cfg"
	Monde.reinitialiser()
	# Comme en jouant : la goutte de la cuisine ; dehors, elle rend sa taille.
	Monde.recuperer(&"goutte_hotte", &"etirer")
	Monde.passer(HALL, JARDIN, &"Entree_Hall")
	_niveau = (load(JARDIN) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)
	_piece = _niveau.get_node("Piece")

	# --- L'arrivée : sous la porte d'entrée, sur le perron ---
	await _frames(20)
	var p := _ombre.global_position
	_check(absf(p.x - 6.05) < 0.4 and p.z > -0.8 and p.z < 0.1, "on arrive sous la porte d'entrée, sur le perron (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte and _ombre.ink > 0.95, "on y arrive vivant (encre %.2f)" % _ombre.ink)
	_check(is_equal_approx(_ombre.echelle, 0.2 * (1.0 + Monde.GAIN_PAR_MORCEAU)), "dehors, l'ombre a retrouvé la taille du morceau (échelle %.3f)" % _ombre.echelle)
	_check(not _piece.projecteur_allume(_piece._t) and _piece.niveau_eclair(_piece._t) == 0,
			"à l'arrivée, ni projecteur ni éclair : le temps de gagner le banc")

	# --- Le décor ---
	for nom in ["SET_Facade_Fantome", "SET_Toit_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Pelouse", "SET_Perron", "SET_Banc", "OBJ_Porte_Entree", "SET_Balancoire_Portique",
			"SET_Balancoire_Sieges", "OBJ_Brouette_Caisse", "OBJ_Brouette_Roue", "SET_Nain", "SET_Haie",
			"SET_Cloture", "OBJ_Portillon", "OBJ_Branche", "OBJ_Projecteur", "SET_Lampe_Perron"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)

	# --- Les lumières : le projecteur et l'éclair, rien d'autre ---
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var projecteur := _niveau.find_child("LUM_Projecteur", true, false) as Light3D
	var eclair := _niveau.find_child("LUM_Eclair", true, false) as Light3D
	_check(projecteur != null and projecteur.is_in_group(&"shadow_light"), "le projecteur est une lumière du jeu")
	_check(eclair != null and eclair.is_in_group(&"shadow_light"), "l'éclair est une lumière du jeu")
	var autres := 0
	for l in get_nodes_in_group(&"shadow_light"):
		if l != projecteur and l != eclair:
			autres += 1
	_check(autres == 0, "dehors, aucune autre lumière du jeu : la lampe du perron est éteinte (%d)" % autres)

	_piece.active = false   # le cycle est figé : le test choisit l'instant
	_piece.appliquer(T_NOIR)
	await _frames(3)
	_check(not projecteur.visible and not eclair.visible, "entre deux rafales : ni projecteur ni éclair")
	_check(capteur.measure_at(PELOUSE) < _ombre.seuil_ombre_totale, "entre deux rafales, la pelouse est noire")

	_piece.appliquer(T_PROJECTEUR)
	await _frames(3)
	_check(projecteur.visible and not eclair.visible, "la rafale : le projecteur s'allume")
	for q in [PERRON, PELOUSE]:
		var l := capteur.measure_at(q)
		_check(l > _ombre.lumiere_reference, "le projecteur brûle très fort à découvert en %s (%.2f)" % [q, l])
	_check(capteur.measure_at(SOUS_BANC) < _ombre.seuil_ombre_totale, "sous le banc, le noir total")
	_check(capteur.measure_at(SOUS_BROUETTE) < _ombre.seuil_ombre_totale, "sous la brouette, le noir total")
	var barre := capteur.measure_at(OMBRE_BARRE)
	_check(barre < _ombre.seuil_brulure, "l'ombre de la balançoire s'étire loin vers le portillon (%.3f)" % barre)
	var haie := capteur.measure_at(OMBRE_HAIE)
	_check(haie < _ombre.seuil_brulure, "l'ombre de la haie couvre le dessous du portillon, côté forêt (%.3f)" % haie)

	_piece.appliquer(T_ECLAT)
	await _frames(3)
	_check(eclair.visible and not projecteur.visible, "l'éclat de l'éclair, projecteur éteint")
	for q in [PERRON, PELOUSE]:
		var l := capteur.measure_at(q)
		_check(l > _ombre.lumiere_reference, "l'éclair brûle à découvert en %s (%.2f)" % [q, l])
	_check(capteur.measure_at(SOUS_BANC) < _ombre.seuil_ombre_totale and capteur.measure_at(SOUS_BROUETTE) < _ombre.seuil_ombre_totale,
			"sous le banc et sous la brouette, l'éclair ne passe pas")

	# --- Le rythme, en jeu : de la porte, on gagne le banc avant l'éclair ---
	_piece.active = true
	await _poser(Vector3(6.05, 0.0, -0.3))
	_ombre.ink = 1.0
	_morte = false
	_piece.appliquer(_piece.depart_cycle)
	await _aller(SOUS_BANC, 300)
	await _frames(int(_piece.periode * 60.0) + 30)    # un cycle entier sous le banc
	_check(not _morte and _ombre.ink > 0.9, "de la porte au banc avant l'éclair, puis un cycle entier dessous (encre %.2f)" % _ombre.ink)
	await _poser(PELOUSE)
	_morte = false
	_ombre.ink = 1.0
	_piece.appliquer(T_ECLAT - 0.2)
	await _frames(60)
	_check(_ombre.ink < 0.9, "à découvert, l'éclair brûle (encre %.2f)" % _ombre.ink)

	# --- La sortie : sous le portillon, flaque seulement ---
	var sortie: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			sortie = z
	_check(sortie != null and sortie.scene_suivante.ends_with("foret.tscn") and sortie.flaque_seulement,
			"sous le portillon, on sort vers la forêt (flaque seulement)")
	var dehors := [false]
	sortie.reached.connect(func(): dehors[0] = true)
	_piece.rythme_actif = false
	_piece.appliquer(T_NOIR)
	await _poser(Vector3(3.0, 0.0, -11.5))
	_morte = false
	_ombre.ink = 1.0
	await _aller(Vector3(3.0, 0.0, -12.6), 300)
	_check(dehors[0] and not _morte, "la flaque passe sous le portillon")
	var hall_ok := false
	var hall := (load(HALL) as PackedScene).instantiate()
	for z in hall.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante == JARDIN and (z as ExitZone).entree_suivante == &"Entree_Hall":
			hall_ok = true
	hall.free()
	_check(hall_ok, "le hall mène au jardin, à l'entrée Entree_Hall")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


func _poser(p: Vector3) -> void:
	if _ombre.is_dead:
		_ombre.respawn()
	if _ombre.form != ShadowController.Form.FLAT:
		_ombre.set_form(ShadowController.Form.FLAT, true)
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
