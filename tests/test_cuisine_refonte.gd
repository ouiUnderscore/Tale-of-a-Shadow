extends SceneTree
## La cuisine refaite (refonte du 23/12), jouée en entier :
##   godot --headless --path . -s res://tests/test_cuisine_refonte.gd
## Le robinet, le frigo ouvert debout sans brûler, le tabouret poussé comme un
## bouclier, puis « s'étirer » (maintenir et diriger) sous la porte de la cave.

const SCENE := "res://scenes/prototypes/cuisine_refonte.tscn"

var _failures := 0
var _niveau: Node
var _piece: Node
var _ombre: ShadowController
var _capteur: LightSensor
var _refus := 0
var _fins: Array[bool] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cuisine_refonte.cfg"
	Monde.reinitialiser()
	_niveau = (load(SCENE) as PackedScene).instantiate()
	_niveau.monde_continu = false            # la pièce seule : on ne la quitte pas
	root.add_child(_niveau)
	current_scene = _niveau
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_ombre.etirement_refuse.connect(func(): _refus += 1)
	_ombre.etirement_fini.connect(func(passe: bool): _fins.append(passe))
	await _frames(40)

	print("== À l'arrivée, frigo entrouvert")
	_check(_ombre.global_position.y > 0.7, "on arrive dans le bac de l'évier")
	_check(_ombre.light_level < 0.02, "le bac est dans le noir (%.3f)" % _ombre.light_level)
	var seuil := _seuil()
	_check(seuil.max() < 0.001, "la porte de la cave n'est pas éclairée (%.3f)" % seuil.max())
	_check(_lumiere(9.6, 2.6) > 0.1, "le faisceau du frigo se voit au sol (%.2f)" % _lumiere(9.6, 2.6))
	Input.action_press(&"jump")
	await _aller(8.85, 5.42, 60)
	Input.action_release(&"jump")
	await _frames(20)
	_check(_ombre.global_position.y > 0.85, "on sort du bac d'un saut (%.2f)" % _ombre.global_position.y)
	await _aller(8.55, 5.15)   # à côté du tabouret, qui sert aussi de marche
	await _frames(40)
	_check(_ombre.global_position.y < 0.1 and not _ombre.is_dead, "on descend du plan de travail")
	await _appui(&"etirer")
	_check(not _ombre.etiree, "« s'étirer » n'est pas encore connu")

	print("== La porte de la cave, en flaque")
	_poser(6.65, 5.6)
	await _aller(6.2, 5.6, 60)
	_check(_x() > 6.45, "le jour est trop fin pour la flaque (x %.2f)" % _x())

	print("== Ouvrir le frigo")
	_poser(9.75, 4.1)
	await _frames(5)
	await _appui(&"interact")
	_check(not _piece.frigo_ouvert, "en flaque, la poignée est hors d'atteinte")
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "derrière le battant, noir total : on se redresse")
	await _aller(9.8, 3.75, 90)
	await _appui(&"interact")
	_check(_piece.frigo_ouvert, "debout, on ouvre")
	var pire := 0.0
	var encre := 1.0
	for i in 720:
		await physics_frame
		pire = maxf(pire, _ombre.light_level)
		encre = minf(encre, _ombre.ink)
		if i > 60 and not _ombre.is_in_action():
			break
	_check(not _ombre.is_in_action(), "la mise en scène rend les commandes")
	_check(pire < 0.02 and encre > 0.99, "le battant protège tout du long (lumière max %.3f)" % pire)
	_check(absf(_piece.angle_battant() - 110.0) < 1.0, "le frigo est grand ouvert")
	_check(_ombre.form == ShadowController.Form.HUMAN, "on est toujours debout")
	_check(_ombre.peut_etirer, "la lumière rasante apprend à s'étirer")
	seuil = _seuil()
	_check(seuil.min() > 0.1, "la porte de la cave est éclairée partout (%.2f à %.2f)" % [seuil.min(), seuil.max()])
	_check(_lumiere(8.7, 4.0) > 1.0, "le milieu de la pièce est mortel (%.2f)" % _lumiere(8.7, 4.0))

	print("== S'étirer : refus près de la porte, sans ombre")
	_ombre.invincible = true
	_poser(6.55, 5.6)
	await _forme_plate()
	_poser(6.55, 5.6)
	await _frames(5)
	var refus := _refus
	Input.action_press(&"etirer")
	await _frames(3)
	_check(not _ombre.etiree and _refus == refus + 1, "contre la porte éclairée, sans ombre portée : refus")
	Input.action_release(&"etirer")
	_ombre.invincible = false

	print("== Le tabouret, en bouclier")
	_poser(8.3, 5.25)
	await _frames(70)
	refus = _refus
	await _appui(&"etirer")
	_check(not _ombre.etiree and _refus == refus + 1, "dans le grand noir de la porte du frigo, rien ne se découpe : refus")
	_poser(8.72, 5.12)
	await _frames(70)
	_check(_ombre.light_level < 0.02, "à côté du tabouret, noir total (%.3f)" % _ombre.light_level)
	await _appui(&"transform")
	await _frames(40)
	await _appui(&"grab")
	_check(_ombre.held != null, "on saisit le tabouret")
	pire = 0.0
	for i in 400:
		if _ty() <= 4.42 or _ombre.held == null:
			break
		_diriger(Vector3(0, 0, 1))
		await physics_frame
		pire = maxf(pire, _ombre.light_level)
	_relacher()
	await _frames(10)
	_check(_ombre.held != null, "on le pousse sans retomber en flaque (y %.2f)" % _ty())
	_check(pire < 0.02, "caché derrière lui, noir total tout du long (max %.3f)" % pire)
	seuil = _seuil()
	_check(seuil.min() < 0.001, "son ombre atteint la porte de la cave")
	await _appui(&"grab")
	await _forme_plate()

	print("== S'étirer : maintenir, diriger, relâcher")
	var depart := _ombre.global_position
	var milieu := _piece._m(7.7, 5.0) as Vector3
	Input.action_press(&"etirer")
	await _frames(3)
	_check(_ombre.etiree, "maintenir la touche commence l'étirement")
	await _frames(40)
	_check(_ombre.global_position.distance_to(depart) < 0.05, "sans direction, rien ne bouge")
	await _vers(milieu, 120)
	_check(_ombre.global_position.distance_to(milieu) < 0.15, "on dirige la tête le long de l'ombre (x %.2f)" % _x())
	_check(_ombre.ink > 0.99, "sans brûler")
	Input.action_release(&"etirer")
	await _frames(60)
	_check(not _ombre.etiree and _ombre.global_position.distance_to(depart) < 0.08, "relâcher ramène au départ")
	_check(_fins == ([false] as Array[bool]), "et la flaque est entière")

	# De côté : la tête ne sort pas de l'ombre.
	Input.action_press(&"etirer")
	await _vers(milieu, 100)
	pire = 0.0
	for i in 60:
		_diriger(Vector3(0, 0, 1))
		await physics_frame
		pire = maxf(pire, _ombre.light_level)
	_relacher()
	_check(_ombre.etiree and pire < 0.1, "elle ne sort pas de l'ombre (lumière max %.3f)" % pire)

	Input.action_release(&"etirer")
	await _frames(60)

	print("== L'ombre s'en va pendant qu'on s'étire")
	_ombre.invincible = true
	Input.action_press(&"etirer")
	await _vers(milieu, 100)
	var place := (_piece.tabouret as Node3D).global_position
	_piece.tabouret.global_position = _piece._m(9.0, 2.6)
	await _frames(60)
	_check(not _ombre.etiree and _ombre.global_position.distance_to(depart) < 0.12, "le fil casse, la flaque revient au départ")
	Input.action_release(&"etirer")
	_piece.tabouret.global_position = place
	_ombre.invincible = false
	_poser(8.72, 4.55)
	await _frames(70)
	_fins.clear()
	_fins.append(false)

	print("== Jusqu'au bout")
	Input.action_press(&"etirer")
	await _frames(3)
	await _vers(_piece._m(6.6, 5.6), 200)
	await _vers(_piece._m(5.9, 5.6), 200)
	await _frames(60)
	Input.action_release(&"etirer")
	_check(_fins.size() == 2 and _fins[1], "sous la porte, toute la flaque passe")
	_check(_x() < 6.35 and not _ombre.etiree, "elle est de l'autre côté (x %.2f)" % _x())
	_check(_piece.reussi, "la sortie est atteinte")

	print("== La mort coûte peu")
	_ombre.debloquer_commandes()
	_poser(8.4, 3.75)
	var images := 0
	while not _ombre.is_dead and images < 200:
		await physics_frame
		images += 1
	_check(_ombre.is_dead, "en plein faisceau, on fond en %.1f s" % (images / 60.0))
	await _frames(200)
	_check(not _ombre.is_dead and _ombre.global_position.y > 0.7, "on revient dans l'évier")
	_check(absf(_ty() - 5.0) < 0.05 and _piece.frigo_ouvert, "le tabouret reprend sa place, le frigo reste ouvert")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(0 if _failures == 0 else 1)


# --- Outils (cotes de la carte) -----------------------------------------------------

func _x() -> float:
	return _ombre.global_position.x + 6.4


func _ty() -> float:
	return 2.0 - (_piece.tabouret as Node3D).global_position.z


func _lumiere(x: float, y: float) -> float:
	return _capteur.measure_at(_piece._m(x, y))


## La lumière au pied de la porte de la cave, tous les 5 cm.
func _seuil() -> Array[float]:
	var v: Array[float] = []
	for i in 13:
		v.append(_lumiere(6.45, 5.3 + 0.05 * i))
	return v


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


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + quoi)
	if not ok:
		_failures += 1
