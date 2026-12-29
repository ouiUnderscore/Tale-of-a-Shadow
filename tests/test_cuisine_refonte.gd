extends SceneTree
## La cuisine refaite (refonte du 23/12), jouée en entier :
##   godot --headless --path . -s res://tests/test_cuisine_refonte.gd
## Le robinet, le morceau sur le buffet (banc, sauts), le frigo ouvert sans
## brûler, un premier étirement sous la porte du placard, le seau poussé dehors
## puis saisi par son ombre, et l'étirement sous la porte de la cave.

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
	PenseeAVenir.actives = false        # une par une, là où on les attend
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
	await _aller(8.55, 5.15)
	await _frames(40)
	_check(_ombre.global_position.y < 0.1 and not _ombre.is_dead, "on descend du plan de travail")
	await _appui(&"etirer")
	_check(not _ombre.etiree, "« s'étirer » n'est pas encore connu")

	print("== La porte de la cave, en flaque")
	_poser(6.65, 5.6)
	await _aller(6.2, 5.6, 60)
	_check(_x() > 6.45, "le jour est trop fin pour la flaque (x %.2f)" % _x())

	_poser(7.8, 5.2)
	await _aller(7.8, 5.7, 60)
	_check(2.0 - _ombre.global_position.z < 5.4, "la porte du placard non plus ne la laisse pas passer")

	print("== Sans le morceau, le frigo ne s'ouvre pas")
	_poser(9.75, 4.1)
	await _frames(5)
	await _appui(&"interact")
	_check(not _piece.frigo_ouvert, "en flaque, la poignée est hors d'atteinte")
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "derrière le battant, noir total : on se redresse")
	await _aller(9.8, 3.75, 90)
	PenseeAVenir.actives = true
	await _appui(&"interact")
	_check(await _pensee() == &"poignee_haute", "elle bute : un dessin du problème")
	_check(not _piece.frigo_ouvert and not _ombre.is_in_action(), "debout, le bras est trop court")
	await _appui(&"interact")
	_check(await _pensee() == &"", "la fois suivante, plus de dessin")
	PenseeAVenir.actives = false

	print("== Le morceau, sur le buffet")
	_poser(8.6, 3.3)
	var loin := await _coeur()
	_poser(7.2, 3.1)
	var pres := await _coeur()
	_check(loin < 1.001 and pres > 1.05, "de loin, rien ; tout près, la flaque bat avec lui (%.3f, %.3f)" % [loin, pres])
	_poser(7.35, 3.3)
	await _frames(30)
	_check(_ombre.form == ShadowController.Form.HUMAN and _ombre.light_level < 0.02, "devant le buffet, noir total (%.3f)" % _ombre.light_level)
	await _sauter(6.7, 3.1)
	_check(_ombre.global_position.y < 0.5 and not Monde.a(&"etirer"), "du sol, le buffet est trop haut (%.2f)" % _ombre.global_position.y)
	_poser(7.45, 4.52)
	await _frames(20)
	await _appui(&"grab")
	_check(_ombre.held == _piece.banc or _ombre.held != null, "on saisit le banc")
	await _pousser(_piece.banc, Vector2(7.3, 3.2), 600)
	await _pousser(_piece.banc, Vector2(7.02, 3.2), 600)
	await _appui(&"grab")
	var b := _carte(_piece.banc)
	_check(b.distance_to(Vector2(7.02, 3.2)) < 0.12, "il va jusqu'au buffet (%.2f ; %.2f)" % [b.x, b.y])
	_poser(b.x + 0.32, b.y)
	await _frames(20)
	await _sauter(b.x, b.y)
	_check(absf(_ombre.global_position.y - 0.4) < 0.05, "on monte sur le banc (%.2f)" % _ombre.global_position.y)
	await _sauter(6.64, 3.07)
	var pensee := false
	var volee := false
	for i in 1500:
		await physics_frame
		pensee = pensee or _niveau.find_child("Pensee", true, false) != null
		volee = volee or _niveau.find_child("CapaciteEnVol", true, false) != null
		if i > 60 and not _ombre.is_in_action():
			break
	_check(Monde.a(&"etirer") and _ombre.peut_etirer, "sur le buffet, on retrouve le morceau (%.2f)" % _ombre.global_position.y)
	_check(pensee, "la flaque réfléchit : un dessin")
	_check(_ombre.coeur == 1.0, "retrouvé, son cœur se calme")
	_check(volee, "la touche du pouvoir se montre, puis se range")
	_check(not _ombre.is_in_action(), "puis on reprend la main")

	print("== Ouvrir le frigo")
	_poser(9.8, 3.8)
	await _frames(20)
	if _ombre.form != ShadowController.Form.HUMAN:
		await _appui(&"transform")
		await _frames(40)
	await _aller(9.8, 3.75, 90)
	await _appui(&"interact")
	_check(_piece.frigo_ouvert, "le bras est assez long : on ouvre")
	var pire := 0.0
	var encre := 1.0
	var etapes: Array[String] = []
	var mains := 0.0
	var bras := 0.0
	var angles := [_piece.angle_battant()]
	for i in 2700:
		await physics_frame
		var porte := _piece.get_node_or_null("PorteLourde")
		if porte and porte._t > 0.4 and porte._t < 3.9:
			mains = maxf(mains, porte.ecart_des_mains())
			bras = maxf(bras, porte._longs["R"])
		if porte and absf(porte._t - 2.2) < 0.02:
			angles.append(_piece.angle_battant())
		if _ombre.form == ShadowController.Form.HUMAN:
			pire = maxf(pire, _ombre.light_level)
			encre = minf(encre, _ombre.ink)
		var etape := "pense" if _piece.has_node("Pensee") else "essaie" if _ombre.etiree else "deborde" if _ombre.ink < 0.75 else ""
		if etape != "" and not etape in etapes:
			etapes.append(etape)
		if i > 60 and not _ombre.is_in_action():
			break
	_check(not _ombre.is_in_action(), "la mise en scène rend les commandes")
	_check(mains < 0.02, "elle la tire vraiment : ses mains ne quittent pas la poignée (%.3f m au pire)" % mains)
	_check(angles.size() > 1 and absf(angles[-1] - angles[0]) < 1.0, "c'est lourd : au bout de deux secondes, rien n'a bougé (%s)" % [angles])
	_check(bras > 3.0, "la poignée est haute : ses bras s'allongent, %.1f fois leur taille" % bras)
	_check(pire < 0.02 and encre > 0.99, "le battant protège tout du long (lumière max %.3f)" % pire)
	_check(etapes == (["deborde", "pense", "essaie"] as Array[String]), "elle déborde du trait et se brûle, réfléchit, puis essaie (%s)" % [etapes])
	_check(not _ombre.is_dead and not _ombre.invincible, "la mise en scène ne la rend pas invincible ensuite")
	_check(_fins == ([false] as Array[bool]) and 2.0 - _ombre.global_position.z < 5.0, "elle revient : le passage reste à faire")
	_fins.clear()
	_check(_ombre.ink > 0.6 and _ombre.light_level < 0.1, "on reprend la main à l'abri de la brosse (encre %.2f, lumière %.3f)" % [_ombre.ink, _ombre.light_level])
	_check(absf(_piece.angle_battant() - 110.0) < 1.0, "le frigo est grand ouvert")
	_check(not _piece.ombre_sous_la_porte(), "aucune ombre ne mène encore à la porte de la cave")
	seuil = _seuil()
	_check(seuil.min() > 0.1, "la porte de la cave est éclairée partout (%.2f à %.2f)" % [seuil.min(), seuil.max()])
	_check(_lumiere(8.7, 4.0) > 1.0, "le milieu de la pièce est mortel (%.2f)" % _lumiere(8.7, 4.0))

	print("== S'étirer : refus sans ombre portée")
	_ombre.invincible = true
	await _forme_plate()
	_poser(6.55, 5.6)
	await _frames(5)
	var refus := _refus
	Input.action_press(&"etirer")
	await _frames(3)
	_check(not _ombre.etiree and _refus == refus + 1, "contre la porte éclairée, sans ombre portée : refus")
	Input.action_release(&"etirer")
	_poser(8.9, 5.25)
	await _frames(70)
	refus = _refus
	await _appui(&"etirer")
	_check(not _ombre.etiree and _refus == refus + 1, "dans le grand noir de la porte du frigo, rien ne se découpe : refus")
	_ombre.invincible = false

	print("== Le trait d'ombre du balai : trop mince pour la flaque")
	_poser(9.3, 4.85)
	await _frames(70)
	_check(_ombre.light_level < 0.1 and not _ombre.is_dead, "on part du noir de la porte du frigo (%.3f)" % _ombre.light_level)
	await _aller(8.92, 4.54, 90)
	await _frames(70)
	_check(_ombre.ink > 0.95 and _ombre.light_level < 0.1, "derrière la brosse, un abri (encre %.2f, lumière %.3f)" % [_ombre.ink, _ombre.light_level])
	_check(_ombre.apercu_chemin.size() > 8 and _ombre._trace.visible, "le trait s'éclaire : on voit où s'étirer (%d points)" % _ombre.apercu_chemin.size())
	_ombre.invincible = true
	var lits := 0
	for p: Vector2 in [Vector2(8.6, 4.78), Vector2(8.43, 4.87), Vector2(8.25, 4.99), Vector2(8.11, 5.08)]:
		_poser(p.x, p.y)
		await _frames(4)
		lits += int(_ombre.is_lit)
	_check(lits == 4, "entière, elle déborde du trait et brûle partout (%d sur 4)" % lits)
	_ombre.invincible = false

	print("== Une seule touche suffit pour une ombre en biais")
	for touche: StringName in [&"move_left", &"move_forward"]:
		_poser(8.92, 4.54)
		await _frames(70)
		Input.action_press(&"etirer")
		await _frames(3)
		Input.action_press(touche)
		await _frames(110)
		var ici := _carte(_ombre)
		_check(_ombre.etiree and ici.x < 8.35 and _ombre.ink > 0.99, "%s : la main suit le trait (x %.2f)" % [touche, ici.x])
		Input.action_release(touche)
		Input.action_release(&"etirer")
		await _frames(70)

	print("== De tout l'abri, même mal placée, la main trouve le trait")
	for depart: Vector2 in [Vector2(8.89, 4.69), Vector2(8.92, 4.66), Vector2(8.98, 4.63), Vector2(8.94, 4.618)]:
		_poser(depart.x, depart.y)
		await _frames(70)
		Input.action_press(&"etirer")
		await _frames(3)
		await _tendre_vers(7.65, 5.55, 130)
		_check(_carte(_ombre).x < 8.45, "de %s, elle ne se coince pas contre la porte du frigo (x %.2f)" % [depart, _carte(_ombre).x])
		Input.action_release(&"etirer")
		await _frames(90)

	_fins.clear()

	print("== Un premier étirement, jusque dans le placard")
	_poser(8.92, 4.54)
	await _frames(70)
	Input.action_press(&"etirer")
	await _frames(3)
	_check(_ombre.etiree, "derrière la brosse, on s'étire")
	_check(_ombre.has_node("Onde"), "un rond se referme là où elle se fond")
	var cam := root.get_camera_3d()
	var champ := cam.fov
	var serre := champ
	pire = 0.0
	for i in 420:
		# Une fois la main sous la porte, on ne dirige plus : elle finit seule.
		if _ombre.global_position.z > _piece._m(0.0, 5.45).z:
			_diriger(_piece._m(7.65, 5.55) - _ombre.global_position)
		else:
			_diriger(Vector3.ZERO)
		await physics_frame
		pire = maxf(pire, _ombre.light_level)
		serre = minf(serre, cam.fov)
		if not _ombre.etiree:
			break
	_relacher()
	_check(serre < champ - 15.0, "la caméra s'approche pendant l'étirement (%.0f° à %.0f°)" % [champ, serre])
	_check(pire < 0.1 and _ombre.ink > 0.99, "étirée, elle tient dans le trait (lumière max %.3f)" % pire)
	await _frames(60)
	Input.action_release(&"etirer")
	await _frames(30)
	_check(_fins == ([true] as Array[bool]) and 2.0 - _ombre.global_position.z > 5.42, "sous la porte, toute la flaque passe (y %.2f)" % (2.0 - _ombre.global_position.z))
	_fins.clear()

	print("== Dans le placard")
	await _aller(7.66, 5.8, 90)
	await _frames(60)
	_check(_ombre.light_level < 0.02, "noir total (%.3f)" % _ombre.light_level)
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "on s'y redresse")
	await _aller(7.92, 5.88, 90)
	await _aller(8.16, 5.78, 90)
	await _aller(8.16, 5.6, 90)
	await _appui(&"interact")
	_check(_piece.placard_ouvert, "du dedans, on pousse la porte")
	pire = 0.0
	for i in 700:
		await physics_frame
		pire = maxf(pire, _ombre.light_level)
		if i > 30 and not _ombre.is_in_action():
			break
	_check(pire < 0.02 and _ombre.form == ShadowController.Form.HUMAN, "sans se faire éclairer (%.3f)" % pire)
	_check(_carte(_piece.seau).distance_to(_piece.SEAU_DEHORS) < 0.03, "elle a poussé le seau dehors (%s)" % _carte(_piece.seau))
	_check(not _piece.ombre_sous_la_porte(), "de là, son ombre ne mène pas encore à la cave")

	print("== À pied, du placard à l'abri de la brosse")
	await _forme_plate()
	for q: Vector2 in [Vector2(8.2, 5.5), Vector2(8.3, 5.31), Vector2(8.8, 5.25), Vector2(9.1, 4.9), Vector2(8.95, 4.6)]:
		await _aller(q.x, q.y, 150)
	_check(not _ombre.is_dead and _ombre.ink > 0.6 and _carte(_ombre).distance_to(Vector2(8.95, 4.6)) < 0.1, "on y revient (encre %.2f, %s)" % [_ombre.ink, _carte(_ombre)])
	await _frames(90)
	PenseeAVenir.actives = true
	_piece._attente_cave = 99.0
	_check(await _pensee() == &"porte_eclairee", "sans savoir où aller, elle pense à la porte de la cave en pleine lumière")
	_check(await _pensee() == &"", "l'idée ne vient pas tout de suite")
	_piece._pensee_cave._temps = 99.0
	_check(await _pensee() == &"seau", "bien plus tard, l'idée du seau")
	PenseeAVenir.actives = false

	print("== Le seau, saisi par son ombre")
	var depart := _ombre.global_position
	Input.action_press(&"etirer")
	await _frames(3)
	_check(_ombre.etiree and _ombre.focus_move == null, "de l'abri, rien à saisir")
	await _tendre_vers(8.36, 4.92, 150)
	_check(_ombre.focus_move != null and _ombre.focus_move.can_interact(_ombre), "près du seau, la touche s'affiche")
	Input.action_release(&"etirer")
	await _frames(70)
	_check(not _ombre.etiree and _ombre.global_position.distance_to(depart) < 0.12, "relâcher ramène au départ")
	Input.action_press(&"etirer")
	await _tendre_vers(8.36, 4.92, 150)
	await _appui(&"grab")
	for cote: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		for i in 60:
			_diriger(cote)
			await physics_frame
	_check(absf(_carte(_piece.seau).x - _piece.SEAU_DEHORS.x) < 0.01, "tiré de côté, il reste sur sa ligne (%s)" % _carte(_piece.seau))
	for i in 300:                       # à fond : la course l'arrête au bon endroit
		_diriger(Vector3(0, 0, 1))
		await physics_frame
	_diriger(Vector3.ZERO)
	_check(absf(_carte(_piece.seau).y - (_piece.SEAU_DEHORS.y - _piece.COURSE_SEAU)) < 0.01, "tiré à fond, il s'arrête au bout de sa course")
	_check(_ombre.etiree and _carte(_piece.seau).y < 4.83, "tenu, il copie nos gestes (y %.2f)" % _carte(_piece.seau).y)
	_check(_ombre.ink > 0.6 and _ombre.light_level < 0.1, "la main reste dans son ombre (lumière %.3f)" % _ombre.light_level)
	await _appui(&"grab")
	_check(_piece.ombre_sous_la_porte(), "son ombre atteint la porte de la cave")
	Input.action_release(&"etirer")
	var plan := false
	for i in 900:
		await physics_frame
		plan = plan or _niveau.find_child("CinematiqueBut", true, false) != null
		if i > 90 and not _ombre.is_in_action():
			break
	_check(not _ombre.etiree and _carte(_piece.seau).y < 4.83, "on lâche tout : la main revient, le seau reste")
	_check(plan, "un plan suit cette ombre jusque sous la porte")

	print("== L'ombre s'en va pendant qu'on s'étire")
	_ombre.invincible = true
	Input.action_press(&"etirer")
	await _tendre_vers(7.7, 5.07, 300)
	_check(_ombre.etiree and _x() < 7.9, "de l'abri, on suit l'ombre du seau (x %.2f)" % _x())
	var place := (_piece.seau as Node3D).global_position
	_piece.seau.global_position = _piece._m(9.6, 2.4)
	await _frames(60)
	_check(not _ombre.etiree and _ombre.global_position.distance_to(depart) < 0.15, "le fil casse, la flaque revient au départ")
	Input.action_release(&"etirer")
	_piece.seau.global_position = place
	_ombre.global_position = depart
	await _frames(70)
	_ombre.invincible = false
	_fins.clear()

	print("== Jusqu'au bout")
	Input.action_press(&"etirer")
	await _frames(3)
	await _tendre_vers(6.1, 5.8, 500)
	await _frames(60)
	Input.action_release(&"etirer")
	_check(_fins == ([true] as Array[bool]), "sous la porte, toute la flaque passe")
	await _aller(6.0, 5.7, 60)
	_check(_x() < 6.35 and not _ombre.etiree, "elle est de l'autre côté (x %.2f)" % _x())
	_check(_piece.reussi, "la sortie est atteinte")
	_poser(6.22, 5.7)
	await _frames(30)
	_check(_ombre.global_position.y > -0.02, "passé tout juste sous la porte, on ne tombe pas (%.2f)" % _ombre.global_position.y)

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
	_check(_carte(_piece.seau).distance_to(_piece.SEAU_DEHORS) < 0.03 and _piece.frigo_ouvert and _piece.placard_ouvert, "le seau reprend sa place, tout reste ouvert")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(0 if _failures == 0 else 1)


# --- Outils (cotes de la carte) -----------------------------------------------------

func _x() -> float:
	return _ombre.global_position.x + 6.4


## La main étirée, vers un point (carte), jusqu'à y être ou jusqu'à ce qu'elle passe.
func _tendre_vers(x: float, y: float, images: int) -> void:
	for i in images:
		var d := (_piece._m(x, y) as Vector3) - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.03 or (i > 4 and not _ombre.etiree):
			break
		_diriger(d)
		await physics_frame
	_diriger(Vector3.ZERO)
	await _frames(3)


func _carte(o: Node3D) -> Vector2:
	return Vector2(o.global_position.x + 6.4, 2.0 - o.global_position.z)


## Ce qu'on tient, jusqu'à `but` (carte).
func _pousser(o: Node3D, but: Vector2, images: int) -> void:
	for i in images:
		var d := but - _carte(o)
		if d.length() < 0.03 or _ombre.held == null:
			break
		_diriger(Vector3(d.x, 0.0, -d.y))
		await physics_frame
	_relacher()
	await _frames(3)


func _sauter(x: float, y: float) -> void:
	Input.action_press(&"jump")
	await _vers(_piece._m(x, y), 50)
	Input.action_release(&"jump")
	await _frames(30)


func _lumiere(x: float, y: float) -> float:
	return _capteur.measure_at(_piece._m(x, y))


## La lumière au pied de la porte de la cave, tous les 5 cm.
## Le plus fort battement de sa flaque, sur deux battements de cœur.
func _coeur() -> float:
	var haut := 0.0
	for i in 140:
		await physics_frame
		haut = maxf(haut, _ombre.coeur)
	return haut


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
