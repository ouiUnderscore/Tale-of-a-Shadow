extends SceneTree
## La cave refaite (refonte du 23/12), à sa place sous le hall :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_cave_refonte.gd
## Le palier, le verrou, la descente, le tableau, la tirette, la remontée.
## Cotes de la carte : y vers la façade ; `_c` : cotes de la cave (cave.py).

const SCENE := "res://scenes/prototypes/salon_refonte.tscn"
## Le coin du tableau, derrière le ballon, au pied du marchepied.
const COIN := Vector3(4.8, 0.0, -3.44)
const MARCHES := [Vector3(4.8, 0.27, -3.58), Vector3(4.8, 0.54, -3.7), Vector3(4.8, 0.81, -3.84)]

var _failures := 0
var _niveau: Node
var _piece: Node
var _ombre: ShadowController
var _capteur: LightSensor


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cave_refonte.cfg"
	Monde.reinitialiser()
	Monde.passer("", SCENE, &"Entree_Cuisine")
	Monde.recuperer(&"etirer", &"etirer")       # appris dans la cuisine
	_niveau = (load(SCENE) as PackedScene).instantiate()
	_niveau.monde_continu = false            # la pièce seule : on ne la quitte pas
	root.add_child(_niveau)
	current_scene = _niveau
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	await _frames(20)

	print("== L'arrivée : de sous la porte de la cuisine, puis la porte du hall")
	var plan := _niveau.get_node_or_null("CinematiquePalier")
	_check(plan != null and _ombre.global_position.x > 6.4 and _ombre.is_in_action(),
			"le plan commence derrière la porte de la cuisine (x %.2f)" % _x())
	for i in 600:
		if not _ombre.is_in_action():
			break
		await _frames(1)
	_check(not _ombre.is_in_action() and _ombre.visible and not _ombre.under_cover and absf(_x() - 6.12) < 0.05,
			"elle est sortie, visible, et l'on reprend la main (x %.2f)" % _x())
	_check(Monde.lire("cave/palier_vu", false), "une seule fois")
	await _frames(10)

	print("== Le palier, fusible sur l'entrée")
	_check(_piece.lieu == &"palier" and _ombre.global_position.y > -0.05, "on arrive sur le palier (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	_check(_ombre.light_level < 0.02, "le palier est dans le noir total (%.3f)" % _ombre.light_level)
	await _aller(5.2, 5.55, 120)
	_check(_x() > 5.45, "la porte du hall est fermée (x %.2f)" % _x())
	_poser(4.9, 5.55)
	await _frames(10)
	await _aller(5.8, 5.55, 120)
	_check(_x() < 5.45, "du hall non plus, on ne passe pas (x %.2f)" % _x())

	print("== La cave : la lampe de l'allée")
	var bande := _l(3.0, 0.0, -2.9)
	_check(bande > 0.5, "la bande de l'allée barre la cave (%.2f)" % bande)
	var trous := 0
	for i in 60:
		var haut := 0.0
		for z in [-2.6, -2.8, -3.0]:
			haut = maxf(haut, _l(1.05 + 0.05 * i, 0.0, z))
		trous += 1 if haut < 0.1 else 0
	_check(trous == 0, "d'un mur au ballon, sans trou (%d)" % trous)
	_check(_l(4.35, 0.0, -2.8) < 0.1, "l'ombre du ballon la coupe (%.3f)" % _l(4.35, 0.0, -2.8))
	_check(_l_v(COIN) < 0.02, "le coin du tableau : noir total (%.3f)" % _l_v(COIN))
	var gris := _l(3.0, 0.0, -1.5)
	_check(gris > 0.02 and gris < 0.1, "ailleurs, la pénombre (%.3f)" % gris)
	_check(_marches().max() < 0.1, "l'escalier est à l'abri (%.3f au plus)" % _marches().max())

	print("== La descente et le tableau")
	_poser(5.93, 5.4)
	await _frames(5)
	await _aller(5.93, 1.9, 700)
	_check(_ombre.global_position.y < -2.3 and not _ombre.is_dead, "on descend l'escalier (hauteur %.2f)" % _ombre.global_position.y)
	_check(_piece.lieu == &"cave", "on est dans la cave")
	for c in [Vector3(1.4, 0, -0.35), Vector3(1.5, 0, -1.95), Vector3(4.35, 0, -2.0), Vector3(4.35, 0, -2.95), Vector3(4.75, 0, -3.0), COIN]:
		await _vers(_c(c), 300)
	_check(not _ombre.is_dead and _ombre.global_position.distance_to(_c(COIN)) < 0.15 and _ombre.ink > 0.9,
			"par l'ombre du ballon, on gagne le coin (encre %.2f)" % _ombre.ink)
	await _frames(40)
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "on s'y redresse")
	_check(_ombre.focus_activate == null, "du sol, le tableau est trop haut")
	await _marchepied()
	_check(_ombre.global_position.y > -1.65 and _ombre.form == ShadowController.Form.HUMAN, "trois sauts : en haut du marchepied (%.2f)" % _ombre.global_position.y)
	_check(_ombre.focus_activate != null and _ombre.focus_activate.name == "Tableau", "le tableau est à portée")
	var fus := _piece.find_child("OBJ_Fusible", true, false) as Node3D
	var x0 := fus.global_position.x
	_check(_voyant() == "Entree", "voyant de l'entrée")
	await _appui(&"interact")
	var vu := false
	for i in 900:
		await physics_frame
		var cin := _niveau.find_child("CinematiqueCourant", true, false)
		vu = vu or cin != null
		if vu and cin == null:
			break
	await _frames(10)
	_check(vu and not _ombre.is_in_action(), "la première fois, on voit le perron et la lanterne s'éteindre ensemble")
	_check(_piece.fusible == &"salon" and _voyant() == "Salon" and fus.global_position.x > x0 + 0.1, "premier appui : le salon")
	_check(_l(3.0, 0.0, -2.9) < 0.02 and _marches().max() < 0.02, "toute la cave est noire")
	await _appui(&"interact")
	vu = false
	for i in 900:
		await physics_frame
		var cin := _niveau.find_child("CinematiqueAmpoule", true, false)
		vu = vu or cin != null
		if vu and cin == null:
			break
	await _frames(10)
	_check(vu and not _ombre.is_in_action(), "puis la caméra suit le câble de l'ampoule jusqu'à la tirette")
	_check(_piece.fusible == &"cave" and _voyant() == "Cave" and fus.global_position.x > x0 + 0.2, "deuxième appui : la cave")
	_check(_l(3.0, 0.0, -1.5) > 0.3, "l'ampoule brûle la cave (%.2f)" % _l(3.0, 0.0, -1.5))
	_check(_l_v(COIN) < 0.02 and _l_v(MARCHES[2]) < 0.02 and not _ombre.is_dead, "le coin et le marchepied restent noirs")
	_check(_marches().max() > 0.1, "l'escalier brûle (%.2f)" % _marches().max())
	_check(_lumiere(6.12, 5.6) < 0.02 and _lumiere(5.7, 5.55) < 0.02, "le palier reste noir (%.3f)" % _lumiere(6.12, 5.6))
	await _appui(&"interact")
	await _frames(60)
	_check(_piece.fusible == &"entree" and _voyant() == "Entree", "troisième appui : l'entrée")

	print("== La remontée et la tirette")
	_piece.poser_fusible(&"salon")
	await _forme_plate()
	_ombre.global_position = _c(Vector3(0.53, 0.02, 0.05))
	await _frames(10)
	await _grimper(Vector2(5.93, 5.4))
	_check(_ombre.global_position.y > -0.05 and not _ombre.is_dead, "en flaque, un saut par marche, on remonte (%.2f)" % _ombre.global_position.y)
	var tir := (_piece._tirette as Node3D).global_position
	_check(await _debout(tir.x - 0.05, -tir.z), "sur le palier, on se redresse")
	_check(_ombre.focus_activate == _piece._tirette, "la cordelette est à portée (%s)" % _ombre.focus_activate)
	await _appui(&"interact")
	await _frames(60)
	_piece.poser_fusible(&"cave")
	await _frames(5)
	_check(_piece.tirette_coupee and _marches().max() < 0.02, "coupée à sa tirette, l'ampoule reste éteinte")
	await _appui(&"interact")
	await _frames(60)
	_check(_marches().max() > 0.1, "on la retire : elle se rallume")
	_piece.tirette_coupee = true
	_piece.poser_fusible(&"salon")

	print("== Le verrou")
	_check(await _debout(5.62, 5.45), "derrière la porte du hall, on se redresse")
	_check(_ombre.focus_activate == _piece._verrou, "le verrou est à portée (%s)" % _ombre.focus_activate)
	await _appui(&"interact")
	await _frames(200)
	_check(_piece.cave_ouverte and _piece.angle_cave >= 90.0, "tiré, la porte s'ouvre")
	_check(absf(_ombre.global_position.y) < 0.05 and not _ombre.is_dead, "sans coincer l'ombre (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	await _forme_plate()
	await _aller(5.65, 5.6, 60)
	await _aller(5.25, 5.6, 100)
	await _aller(4.9, 5.4, 200)
	_check(_x() < 5.15 and _piece.lieu == &"hall", "on sort dans le hall (x %.2f)" % _x())
	await _frames(10)
	_check(_niveau.find_child("CinematiquePerron", true, false) != null, "un plan court montre la porte d'entrée éteinte")
	for i in 700:
		await physics_frame
		if not _ombre.is_in_action():
			break
	_check(await _pensee() == &"porte_noire", "la flaque dessine la porte, et son jour trop fin")
	_piece._pensee_perron._temps = 99.0
	_check(await _pensee() == &"ombre_porte", "bien plus tard, l'idée de l'ombre du portemanteau")
	await _frames(5)
	_check(not _ombre.is_in_action(), "puis les commandes reviennent")
	_piece.tirette_coupee = false
	_piece.poser_fusible(&"cave")
	await _frames(5)
	var fuite := 0.0
	for i in 12:
		for k in 12:
			fuite = maxf(fuite, _lumiere(0.4 + 0.42 * i, 0.4 + 0.47 * k))
	_check(fuite < 0.02, "porte ouverte, l'ampoule de la cave n'éclaire pas le hall (%.3f)" % fuite)
	await _aller(5.3, 5.55, 100)
	await _aller(5.93, 5.55, 150)
	_check(_piece.lieu == &"palier" and not _ombre.is_dead, "et l'on revient au palier quand on veut")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(0 if _failures == 0 else 1)


## Des cotes de la cave (repère Godot de cave.py) au monde.
func _c(p: Vector3) -> Vector3:
	return p + Vector3(5.4, -2.4, -2.0)


func _l(x: float, y: float, z: float) -> float:
	return _l_v(Vector3(x, y, z))


func _l_v(p: Vector3) -> float:
	return _capteur.measure_at(_c(p))


## La lumière au milieu de chaque marche (1 en haut, 11 en bas).
func _marches() -> Array[float]:
	var v: Array[float] = []
	for k in range(1, 12):
		v.append(_l(0.53, 2.4 - 0.2 * k, -(3.15 - 0.26 * k + 0.13)))
	return v


func _marchepied() -> void:
	for i in 3:
		Input.action_press(&"jump")
		await _frames(2)
		Input.action_release(&"jump")
		await _vers(_c(Vector3(4.8, 0.0, -3.95)), 45)
		await _frames(20)


## Le circuit dont le voyant brille (« + » s'il y en a plusieurs).
func _voyant() -> String:
	var v: PackedStringArray = []
	for nom in ["Entree", "Salon", "Cave"]:
		var m := (_piece.find_child("OBJ_Voyant_" + nom, true, false) as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
		if m.emission_enabled:
			v.append(nom)
	return "+".join(v)


# --- Outils (cotes de la carte) -----------------------------------------------------

func _x() -> float:
	return _ombre.global_position.x


func _y() -> float:
	return -_ombre.global_position.z


func _lumiere(x: float, y: float) -> float:
	return _capteur.measure_at(_piece._m(x, y))


## Se redresser en (x, y) ; vrai si l'on est debout.
func _debout(x: float, y: float) -> bool:
	await _forme_plate()
	_poser(x, y)
	await _frames(75)
	await _appui(&"transform")
	await _frames(40)
	return _ombre.form == ShadowController.Form.HUMAN


func _poser(x: float, y: float) -> void:
	_ombre.global_position = _piece._m(x, y, 0.01)
	_ombre.velocity = Vector3.ZERO


func _forme_plate() -> void:
	if _ombre.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
	await _frames(40)


## Appuie sur les directions qui mènent vers `dir` (monde), selon la caméra.
func _diriger(dir: Vector3) -> void:
	var cam := root.get_camera_3d()
	var avant := -cam.global_basis.z
	avant.y = 0.0
	avant = avant.normalized()
	var droite := avant.cross(Vector3.UP)
	var d := dir.normalized()
	_axe(&"move_right", &"move_left", d.dot(droite))
	_axe(&"move_forward", &"move_back", d.dot(avant))


func _axe(plus: StringName, moins: StringName, v: float) -> void:
	Input.action_release(moins if v > 0.0 else plus)
	Input.action_press(plus if v > 0.0 else moins, absf(v))


func _relacher() -> void:
	for a in [&"move_right", &"move_left", &"move_forward", &"move_back"]:
		Input.action_release(a)


func _aller(x: float, y: float, images := 200) -> void:
	await _vers(_piece._m(x, y), images)


## Avance en sautant dès qu'une marche arrête ; renvoie l'encre au plus bas.
func _grimper(but: Vector2) -> float:
	var bas := 1.0
	for i in 1200:
		var d: Vector3 = _piece._m(but.x, but.y) - _ombre.global_position
		d.y = 0.0
		bas = minf(bas, _ombre.ink)
		if d.length() < 0.05 or _ombre.is_dead:
			break
		_diriger(d)
		if i % 24 == 12:
			Input.action_press(&"jump")
		elif i % 24 == 18:
			Input.action_release(&"jump")
		await physics_frame
	Input.action_release(&"jump")
	_relacher()
	await _frames(10)
	return bas


func _vers(cible: Vector3, images: int) -> void:
	for i in images:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.03:
			break
		_diriger(d)
		await physics_frame
	_relacher()
	await _frames(3)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


## Le dessin que la flaque fait maintenant (&"" : aucun) ; on attend qu'il se range.
func _pensee() -> StringName:
	var vu := &""
	for i in 1200:
		await physics_frame
		var bulle := _niveau.find_child("Pensee", true, false) as PenseeDessin
		if bulle:
			vu = bulle._dessin
		if (vu != &"" and not _ombre.is_in_action()) or (vu == &"" and i > 240):
			break
	return vu


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + quoi)
	if not ok:
		_failures += 1
