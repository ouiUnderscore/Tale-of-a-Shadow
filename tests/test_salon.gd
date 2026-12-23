extends SceneTree
## Test du salon (décor Blender `salon.glb`, tools/blender/salon.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_salon.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, porte du hall) à 7 (mur
## droit, arche de la cuisine), z = 0 (côté caméra) à -5 (mur du fond, baie),
## sol à y = 0. Conception : docs/maison_tutoriel.md.

const SALON := "res://scenes/levels/salon.tscn"
const CUISINE := "res://scenes/pieces/cuisine.tscn"
## Sous le canapé, et juste derrière son dossier (côté porte du hall).
const SOUS_CANAPE := Vector3(2.85, 0.0, -2.1)
const DERRIERE_CANAPE := Vector3(2.2, 0.0, -2.1)
## Sous le canapé, au bout, contre l'accoudoir où est la télécommande.
const BOUT_CANAPE := Vector3(2.8, 0.0, -2.8)
## À côté du canapé, dans son ombre par le lustre (côté télé).
const PRES_CANAPE := Vector3(3.5, 0.0, -3.35)
## Entre le canapé et la porte du hall, sous le lustre ; et le renfoncement
## de la porte, entre les placards.
const CHEMIN_PORTE := Vector3(1.0, 0.0, -2.1)
const RENFONCEMENT := Vector3(0.25, 0.0, -2.1)
## Assez loin du ventilateur pour que les pales y fassent de l'ombre.
const SOUS_PALES := Vector3(3.0, 0.0, -4.3)

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _piece: Node
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_salon.cfg"
	Monde.reinitialiser()
	# On arrive de la cuisine éteinte, par l'arche : le fusible est sur le salon.
	Monde.poser_fusible(&"salon")
	Monde.passer("res://scenes/levels/cuisine.tscn", SALON, &"Entree_Cuisine")
	_niveau = (load(SALON) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	# Les sorties sont vérifiées par leur signal : pas de vrai passage de pièce.
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)
	_piece = _niveau.get_node("Piece")

	# --- L'arrivée : dans l'arche, à l'ombre du fauteuil ---
	await _frames(60)
	var p := _ombre.global_position
	_check(p.x > 6.4 and p.z < -3.5 and p.z > -4.7, "on arrive par l'arche de la cuisine (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte and _ombre.ink > 0.95, "on y arrive vivant, à l'abri (encre %.2f)" % _ombre.ink)

	# --- Les murs et les lumières ---
	for nom in ["SET_Plafond", "SET_Mur_Camera_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Mur_Gauche", "SET_Mur_Droit", "SET_Mur_Fond"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.visible and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
				"%s est visible" % nom)
	for nom in ["SET_Canape", "SET_Canape_Jupe", "SET_Tele", "OBJ_Ecran_Tele", "OBJ_Telecommande",
			"OBJ_Ventilateur", "OBJ_Globe_Lustre", "OBJ_Porte_Hall", "SET_Fauteuil"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)
	var lustre := _niveau.find_child("LUM_Lustre", true, false) as Light3D
	var tele := _niveau.find_child("LUM_Tele", true, false) as Light3D
	var arche := _niveau.find_child("LUM_Cuisine_Arche", true, false) as Light3D
	_check(lustre != null and lustre.visible and lustre.is_in_group(&"shadow_light"), "le lustre est allumé")
	_check(tele != null and tele.visible and tele.is_in_group(&"shadow_light"), "la télé marche")
	_check(arche != null and not arche.visible and arche.is_in_group(&"shadow_light"),
			"la cuisine, sans courant, n'éclaire pas par l'arche")
	_check(_emissif("OBJ_Globe_Lustre") and _ecran_allume(), "le globe du lustre brille, l'écran montre une image")
	var ventilo := _niveau.find_child("OBJ_Ventilateur", true, false) as Node3D
	var b0 := ventilo.basis
	await _frames(10)
	_check(not ventilo.basis.is_equal_approx(b0), "le ventilateur tourne")
	var axe := ventilo.global_position
	_check(absf(axe.x - 1.25) < 0.01 and absf(axe.z + 2.1) < 0.01 and absf(axe.y - 2.0) < 0.01,
			"il tourne autour de son axe (%s)" % axe.snapped(Vector3.ONE * 0.01))
	var dessous := lustre.global_position.y - axe.y
	_check(dessous > 0.1 and dessous < 0.3, "le lustre est juste au-dessus des pales (%.2f m)" % dessous)

	# --- La lumière : les pales balaient la pièce, sauf autour du lustre ---
	_piece.set(&"_tourne", false)
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var l_min := 99.0
	var l_max := 0.0
	var l_porte := 99.0
	var l_canape := 0.0
	for i in 12:
		_piece.poser_pales(TAU / 5.0 * i / 12.0)
		await _frames(2)
		var l := capteur.measure_at(SOUS_PALES)
		l_min = minf(l_min, l)
		l_max = maxf(l_max, l)
		for q in [CHEMIN_PORTE, RENFONCEMENT, DERRIERE_CANAPE]:
			l_porte = minf(l_porte, capteur.measure_at(q))
		l_canape = maxf(l_canape, capteur.measure_at(SOUS_CANAPE))
	_check(l_max > _ombre.seuil_brulure and l_min < _ombre.seuil_brulure,
			"loin du lustre, les pales font passer de la lumière à l'ombre (%.2f → %.3f)" % [l_max, l_min])
	_check(l_porte > 0.5, "du canapé à la porte, sous le lustre, aucune pale ne fait d'ombre (%.2f au moins)" % l_porte)
	_check(l_canape < _ombre.seuil_ombre_totale, "sous le canapé, le noir total, quelles que soient les pales (%.3f)" % l_canape)
	var l_fort := capteur.measure_at(Vector3(1.25, 0.0, -2.1))
	_check(l_fort > 0.6 and l_fort < 1.5, "sous le ventilateur, le lustre brûle, sans dépasser la référence (%.2f)" % l_fort)

	# --- Sous le canapé : la flaque s'y glisse par le côté ---
	await _poser(PRES_CANAPE)
	_check(_ombre.form == ShadowController.Form.FLAT and _ombre.light_level < _ombre.seuil_brulure,
			"en flaque à côté du canapé, dans son ombre (%.3f)" % _ombre.light_level)
	await _aller(Vector3(2.85, 0.0, -3.35), 120)
	await _aller(SOUS_CANAPE, 120)
	p = _ombre.global_position
	_check(not _morte and p.distance_to(SOUS_CANAPE) < 0.15, "la flaque se glisse sous le canapé (%s)" % p.snapped(Vector3.ONE * 0.01))
	await _frames(10)
	_check(_ombre.light_level < _ombre.seuil_ombre_totale, "dessous, le noir total (%.3f)" % _ombre.light_level)

	# --- La télécommande et les chaînes ---
	var telecommande := _niveau.find_child("Telecommande", true, false) as Interactable
	_check(telecommande != null and not telecommande.requires_human_form, "la télécommande se prend en flaque")
	_check(_chaine() == &"film" and absf(tele.light_energy - 0.6) < 0.03, "au départ, la télé passe le film de nuit, faible (%s, %.2f)" % [_chaine(), tele.light_energy])
	_check(_ombre.focus_activate != telecommande, "du milieu du canapé, la télécommande est hors d'atteinte")
	await _aller(BOUT_CANAPE, 80)
	await _frames(5)
	_check(_ombre.focus_activate == telecommande and _ombre.form == ShadowController.Form.FLAT,
			"au bout du canapé, sous l'accoudoir, la flaque atteint la télécommande")
	_check(_ombre.light_level < _ombre.seuil_ombre_totale, "et elle y reste dans le noir total (%.3f)" % _ombre.light_level)
	var lustre_domine := capteur.apport_libre(lustre, SOUS_CANAPE) > capteur.apport_libre(tele, SOUS_CANAPE)
	_check(lustre_domine, "avec le film de nuit, le lustre domine sous le canapé")
	var vues := []
	for attendue in [&"meteo", &"dessin", &"neige", &"film"]:
		await _appui(&"interact")
		await _frames(45)
		vues.append(_chaine())
		_check(_chaine() == attendue, "un appui : la télé passe à « %s » (%s)" % [attendue, _chaine()])
		if attendue == &"neige":
			var e_neige := tele.light_energy
			var ok := true
			for q in [SOUS_CANAPE, BOUT_CANAPE, Vector3(2.5, 0.0, -1.3)]:
				ok = ok and capteur.apport_libre(tele, q) > capteur.apport_libre(lustre, q) * 1.5
			_check(e_neige > 15.0 and ok,
					"la neige, très forte, domine le lustre sous tout le canapé (énergie %.1f)" % e_neige)
			_check(capteur.measure_at(Vector3(5.8, 0.0, -2.1)) > 2.0, "devant la télé, la neige brûle très fort")
		if attendue == &"dessin" or attendue == &"meteo":
			_check(tele.light_energy > 2.0 and tele.light_energy < 4.0, "« %s » éclaire moyennement (%.2f)" % [attendue, tele.light_energy])
			_check(capteur.apport_libre(lustre, Vector3(2.5, 0.0, -2.1)) > capteur.apport_libre(tele, Vector3(3.2, 0.0, -2.1)),
					"avec « %s », le lustre domine encore sous le canapé" % attendue)
	_check(not _morte and _ombre.light_level < _ombre.seuil_ombre_totale, "zapper ne fait pas sortir l'ombre du noir")
	# Blocage du 22/12 : la chaîne changée, une mort ramène sous le canapé (à
	# l'arche, la neige barrait le chemin de la télécommande).
	Monde.noter("salon/chaine", "neige")
	_piece.appliquer_chaine()
	_ombre.respawn()
	await _frames(20)
	var r := _ombre.global_position
	_check(Vector2(r.x, r.z).distance_to(Vector2(SOUS_CANAPE.x, SOUS_CANAPE.z)) < 0.2 and not _ombre.is_lit,
			"après avoir zappé, une mort ramène sous le canapé, dans le noir (%s, %.3f)" % [r.snapped(Vector3.ONE * 0.01), _ombre.light_level])
	Monde.noter("salon/chaine", "film")
	_piece.appliquer_chaine()
	Monde.noter("salon/chaine", "neige")
	_piece.appliquer_chaine()
	_check(is_equal_approx(tele.light_energy, 18.0), "la chaîne notée dans le monde est relue par le salon")
	Monde.noter("salon/chaine", "film")
	_piece.appliquer_chaine()

	# --- Le fusible ailleurs ---
	Monde.poser_fusible(&"cuisine")
	_piece.appliquer_fusible()
	await _frames(3)
	_check(not lustre.visible and not tele.visible and arche.visible,
			"fusible sur la cuisine : le salon s'éteint, la cuisine éclaire par l'arche")
	_check(not _emissif("OBJ_Globe_Lustre") and not _ecran_allume(), "le globe et l'écran s'éteignent")
	b0 = ventilo.basis
	await _frames(10)
	_check(ventilo.basis.is_equal_approx(b0), "le ventilateur s'arrête")
	var l_arche := capteur.measure_at(Vector3(6.6, 0.0, -4.1))
	_check(l_arche > _ombre.seuil_brulure, "l'entrée de l'arche brûle tant que la cuisine est allumée (%.2f)" % l_arche)
	Monde.poser_fusible(&"cave")
	_piece.appliquer_fusible()
	await _frames(3)
	var l_noir := 0.0
	for q in [Vector3(4.5, 0.0, -2.1), Vector3(6.6, 0.0, -4.1), CHEMIN_PORTE, RENFONCEMENT]:
		l_noir = maxf(l_noir, capteur.measure_at(q))
	_check(l_noir < _ombre.seuil_ombre_totale, "fusible sur la cave : le salon est tout noir (%.3f)" % l_noir)
	Monde.poser_fusible(&"salon")
	_piece.appliquer_fusible()
	_piece.set(&"_tourne", false)

	# --- Les sorties ---
	var vers_hall: ExitZone = null
	var vers_cuisine: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			if (z as ExitZone).scene_suivante.ends_with("hall.tscn"):
				vers_hall = z
			elif (z as ExitZone).scene_suivante.ends_with("cuisine.tscn"):
				vers_cuisine = z
	_check(vers_hall != null and vers_hall.entree_suivante == &"Entree_Salon" and vers_hall.flaque_seulement,
			"sous la porte du hall, on sort vers le hall (flaque seulement)")
	_check(vers_cuisine != null and vers_cuisine.entree_suivante == &"Entree_Arche" and not vers_cuisine.flaque_seulement,
			"par l'arche, on revient à la cuisine")
	var cuisine := (load(CUISINE) as PackedScene).instantiate()
	var depuis_cuisine := false
	for z in cuisine.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante == SALON and (z as ExitZone).entree_suivante == &"Entree_Cuisine":
			depuis_cuisine = true
	_check(depuis_cuisine, "la cuisine mène au salon par l'arche")
	cuisine.free()
	var passee := [false]
	vers_hall.reached.connect(func(): passee[0] = true)
	await _poser(Vector3(0.3, 0.0, -2.1))
	await _aller(Vector3(-0.45, 0.0, -2.1), 120)
	_check(passee[0], "la flaque se glisse sous la porte du hall")

	# --- Le jeu : seule la neige ouvre la porte du hall ---
	_ombre.peut_etirer = true
	_piece.set(&"_tourne", true)
	for c in [&"film", &"dessin", &"meteo"]:
		passee[0] = false
		vers_hall.done = false
		await _etirer_depuis(SOUS_CANAPE, c)
		p = _ombre.global_position
		_check(not passee[0] and p.x > 2.5,
				"avec « %s », le lustre domine : l'ombre s'étire à l'opposé de la porte (%s)" % [c, p.snapped(Vector3.ONE * 0.01)])
	for depart in [SOUS_CANAPE, BOUT_CANAPE, Vector3(3.15, 0.0, -1.5)]:
		passee[0] = false
		vers_hall.done = false
		var encre := await _etirer_depuis(depart, &"neige", passee)
		_check(passee[0] and not _morte and encre > 0.3,
				"avec la neige, l'ombre du canapé mène sous la porte du hall, en y laissant de l'encre (départ %s, encre %.2f)" % [depart, encre])
	# À pied, on brûle avant d'arriver.
	Monde.noter("salon/chaine", "neige")
	_piece.appliquer_chaine()
	await _poser(DERRIERE_CANAPE)
	_morte = false
	passee[0] = false
	vers_hall.done = false
	await _aller(RENFONCEMENT, 600)
	_check(_morte and not passee[0], "à pied, du canapé à la porte, le lustre tue")
	_ombre.respawn()
	await _frames(5)
	_morte = false

	# --- Au premier passage, une fausse piste (décidé le 17/12) ---
	# On arrive du hall, fusible sur la cuisine (pas encore de « s'étirer ») :
	# le salon est noir, l'arche brûle. On voit la cuisine sans pouvoir y aller.
	Monde.poser_fusible(&"cuisine")
	_piece.appliquer_fusible()
	_ombre.peut_etirer = false
	var entree := _niveau.find_child("Entree_Hall", true, false) as Node3D
	await _poser(entree.global_position)
	await _frames(30)
	_check(not _morte and not _ombre.is_lit, "du hall, fusible sur la cuisine : on arrive dans le noir (%.3f)" % _ombre.light_level)
	var en_cuisine := [false]
	vers_cuisine.done = false
	vers_cuisine.reached.connect(func(): en_cuisine[0] = true)
	# Trois façons d'essayer : en flaque par le fond, en flaque le long du
	# mur de la caméra puis du mur droit, et debout en courant (tout le salon
	# est dans le noir : on peut s'y redresser).
	for essai in [["en flaque, par le fond", [Vector3(1.0, 0.0, -4.3), Vector3(6.2, 0.0, -4.3), Vector3(7.4, 0.0, -4.1)], false],
			["en flaque, le long du mur droit", [Vector3(1.0, 0.0, -0.4), Vector3(6.7, 0.0, -0.4), Vector3(6.75, 0.0, -3.4), Vector3(7.4, 0.0, -4.1)], false],
			["debout, en courant", [Vector3(1.0, 0.0, -4.3), Vector3(4.6, 0.0, -4.3), Vector3(7.4, 0.0, -4.1)], true]]:
		await _poser(entree.global_position)
		_morte = false
		_ombre.ink = 1.0
		en_cuisine[0] = false
		vers_cuisine.done = false
		if essai[2]:
			_ombre.set_form(ShadowController.Form.HUMAN, true)
			Input.action_press(&"sprint")
		for cible in essai[1]:
			if _morte or en_cuisine[0]:
				break
			await _aller(cible, 600)
		Input.action_release(&"sprint")
		_check(not en_cuisine[0], "%s, la lumière de l'arche barre la cuisine (morte %s, %s, encre %.2f)"
				% [essai[0], _morte, _ombre.global_position.snapped(Vector3.ONE * 0.01), _ombre.ink])
		_ombre.respawn()
		await _frames(5)
		_morte = false
	# Et l'on repart par où l'on est venu.
	passee[0] = false
	vers_hall.done = false
	await _poser(Vector3(0.3, 0.0, -2.1))
	await _aller(Vector3(-0.45, 0.0, -2.1), 120)
	_check(passee[0] and not _morte, "on repasse sous la porte du hall")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


## « S'étirer » depuis `depart` (sous le canapé, encre pleine) avec la chaîne
## `c`. Rend l'encre au moment où la flaque atteint la sortie du hall (si
## `passee` est donné), sinon à la fin du glissement.
func _etirer_depuis(depart: Vector3, c: StringName, passee: Variant = null) -> float:
	Monde.noter("salon/chaine", c)
	_piece.appliquer_chaine()
	await _poser(depart)
	_morte = false
	_ombre.ink = 1.0
	Input.action_press(&"etirer")
	await _frames(2)
	Input.action_release(&"etirer")
	var encre := -1.0
	# Le chemin se calcule avec un budget de temps par image : sur une machine
	# chargée, il faut plus d'images avant que la flaque parte.
	for i in 600:
		await physics_frame
		if passee is Array and (passee as Array)[0]:
			encre = _ombre.ink
			break
		if _morte:
			break
		if i > 10 and not _ombre.etiree:
			break
	if encre < 0.0:
		encre = _ombre.ink
	_ombre.reformer()
	return encre


func _chaine() -> StringName:
	return StringName(Monde.lire("salon/chaine", "film"))


## L'écran montre l'image d'une chaîne (matériau sans ombrage, avec image).
func _ecran_allume() -> bool:
	var m := _niveau.find_child("OBJ_Ecran_Tele", true, false) as MeshInstance3D
	var mat := m.get_surface_override_material(0) as StandardMaterial3D if m else null
	return mat != null and mat.albedo_texture != null


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(2)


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
