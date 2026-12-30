extends SceneTree
## Test du menu pause et de la réaffectation des touches, sans fenêtre :
##   godot --headless --path . -s res://tests/test_menu.gd

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Le fichier de touches du joueur est sauvegardé puis restauré à la fin.
	var backup := FileAccess.get_file_as_bytes(ControlsConfig.SAVE_PATH) if FileAccess.file_exists(ControlsConfig.SAVE_PATH) else PackedByteArray()
	# Repartir des touches par défaut (sans toucher au fichier du joueur).
	ControlsConfig.reset_defaults()
	Monde.chemin = "user://test_menu.cfg"
	Monde.reinitialiser()
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	root.add_child(room)
	await _frames(10)
	var menu: PauseMenu = room.get_node("PauseMenu")
	_check(menu != null and not menu.is_open(), "menu présent et fermé au départ")

	await _key(KEY_ESCAPE)
	_check(menu.is_open() and paused, "Échap : menu ouvert, jeu en pause")
	var main: Node = menu.get_node("Root").find_child("Main", true, false)
	for nom in ["Reprendre", "Reglages", "MenuPrincipal", "Quitter"]:
		var b := main.find_child(nom, true, false) as Button
		_check(b != null and not b.disabled, "bouton « %s » présent et actif" % nom)

	# L'ombre ne bouge pas pendant la pause.
	var sh: ShadowController = room.get_node("Shadow")
	var p0 := sh.global_position
	Input.action_press(&"move_right")
	await _frames(20)
	Input.action_release(&"move_right")
	_check(sh.global_position.distance_to(p0) < 0.01, "pause : l'ombre est figée")

	(main.find_child("Reglages", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(menu.is_options_open(), "Options ouvertes")
	var tabs: TabContainer = menu.get_node("Root").find_child("Tabs", true, false)
	_check(tabs.get_tab_count() == 3 and tabs.get_tab_title(0) == "Son" and tabs.get_tab_title(1) == "Image"
			and tabs.get_tab_title(2) == "Touches", "trois onglets : Son, Image, Touches")

	# Le son : le curseur règle vraiment le bus, et « Par défaut » le remet.
	Son.instance()
	await _frames(2)
	var musique := AudioServer.get_bus_index(&"Musique")
	var prevu := AudioServer.get_bus_volume_db(musique)
	var niveaux := SonsConfig.niveaux.duplicate()
	(menu.get_node("Root").find_child("musique", true, false) as HSlider).value = 0.5
	_check(AudioServer.get_bus_volume_db(musique) < prevu - 6.0, "Musique à 50 %% : plus bas (%.1f dB)" % AudioServer.get_bus_volume_db(musique))
	(menu.get_node("Root").find_child("musique", true, false) as HSlider).value = 0.0
	_check(AudioServer.is_bus_mute(musique), "Musique à 0 % : muette")
	SonsConfig.niveaux = niveaux
	SonsConfig.appliquer()
	SonsConfig.sauver()
	_check(not AudioServer.is_bus_mute(musique) and is_equal_approx(AudioServer.get_bus_volume_db(musique), prevu), "le volume d'avant est revenu")
	menu.open_options(MenuReglages.TOUCHES)

	# Ce qu'elle n'a pas encore appris ne se lit pas dans les réglages.
	var ligne := func(action: String) -> Array:
		var b := menu.get_node("Root").find_child(action, true, false) as Button
		var nom := b.get_parent().get_child(b.get_index() - 1) as Label
		return [nom.text, b.text, b.disabled]
	_check(ligne.call("grab") == ["???", "?", true] and ligne.call("etirer") == ["???", "?", true], "A et C : « ??? » tant que le jeu ne les a pas montrées")
	_check(not ligne.call("jump")[2] and ligne.call("interact")[0] == "Activer / désactiver", "les autres touches se lisent")
	menu.begin_rebind(&"grab")
	_check(not menu.is_waiting_for_key(), "on ne change pas une touche qu'on ne connaît pas")
	ControlsConfig.apprendre(&"grab")
	menu.open_options(MenuReglages.TOUCHES)
	_check(ligne.call("grab") == ["Déplacer un objet (humanoïde)", "Q", false] and ligne.call("etirer")[2], "A montrée une fois : elle se lit, C toujours pas")
	Monde.recuperer(&"essai", &"etirer")
	menu.open_options(MenuReglages.TOUCHES)
	_check(not ligne.call("etirer")[2] and ControlsConfig.label_for_action(&"etirer") == ligne.call("etirer")[1], "le morceau retrouvé : C se lit")
	Monde.morceaux.clear()
	Monde.capacites.clear()
	Monde.etat = {}
	_check(ControlsConfig.apprise(&"grab") and ControlsConfig.apprise(&"etirer"), "au menu du début, la partie à reprendre suffit")
	Monde.reinitialiser()
	_check(not ControlsConfig.apprise(&"grab") and not ControlsConfig.apprise(&"etirer"), "nouvelle partie : tout est à réapprendre")
	ControlsConfig.apprendre(&"grab")

	# Les vibrations de la manette se coupent, et c'est gardé.
	var case_vibre := menu.get_node("Root").find_child("Vibrations", true, false) as CheckBox
	_check(case_vibre.button_pressed and Manette.vibre, "la manette vibre au départ")
	case_vibre.button_pressed = false
	Manette.vibre = true
	ControlsConfig.load_saved()
	_check(not Manette.vibre, "coupée, elle le reste au lancement suivant")
	Manette.vibre = true
	ControlsConfig.save()

	# --- À la manette, l'onglet Touches montre la manette ---
	var onglet := menu.get_node("Root").find_child("Touches", true, false)
	var schema := onglet.get_node("Manette") as SchemaManette
	var clavier := onglet.get_node("Clavier") as Control
	menu.open_options(MenuReglages.TOUCHES)
	await process_frame
	_check(clavier.visible and not schema.visible, "au clavier, la liste des touches")
	_presser_manette(JOY_BUTTON_A)
	await process_frame
	await process_frame
	_check(schema.is_visible_in_tree() and not clavier.visible, "un bouton de la manette, et elle s'affiche")
	_check(root.gui_get_focus_owner() == case_vibre and Manette.vibre, "la case des vibrations est choisie, et ce premier A ne l'a pas décochée")
	var mots := schema.mots()
	_check(mots[int(JOY_BUTTON_A)] == "Sauter" and mots[int(JOY_BUTTON_X)] == "Activer" and mots[int(JOY_BUTTON_B)] == "Se transformer"
			and mots[int(JOY_BUTTON_LEFT_SHOULDER)] == "Sprinter" and mots[int(JOY_BUTTON_START)] == "Pause", "chaque bouton dit ce qu'il fait")
	for bouton: int in mots:
		_check(bouton in SchemaManette.PLACES, "le bouton %d a sa place sur le dessin" % bouton)
	var su: Variant = Monde.etat.get("touche/etirer")
	Monde.etat.erase("touche/etirer")
	if not ControlsConfig.apprise(&"etirer"):
		_check(schema.mots()[Manette.GACHETTE_D] == ControlsConfig.PAS_ENCORE, "ce qu'elle n'a pas appris reste caché")
	Monde.etat["touche/etirer"] = true
	_check(schema.mots()[Manette.GACHETTE_D] == "S'étirer", "une fois appris, son nom paraît")
	if su == null:
		Monde.etat.erase("touche/etirer")
	var touche_clavier := InputEventKey.new()
	touche_clavier.physical_keycode = KEY_F9
	touche_clavier.pressed = true
	Input.parse_input_event(touche_clavier)
	await process_frame
	await process_frame
	_check(clavier.visible and not schema.visible and not Manette.active, "une touche du clavier, et la liste revient")
	case_vibre.button_pressed = true

	# Réaffecter « Sauter » sur J.
	menu.begin_rebind(&"jump")
	_check(menu.is_waiting_for_key(), "attend une touche")
	await _key(KEY_J)
	_check(ControlsConfig.get_key(&"jump") == KEY_J, "Sauter → J")
	_check(_has_key(&"jump", KEY_J) and not _has_key(&"jump", KEY_SPACE), "l'InputMap utilise J pour sauter")
	_check(_has_joy(&"jump"), "la manette reste affectée")
	_check(menu.is_options_open(), "la touche capturée ne ferme pas le menu")

	# Échange : « Activer » sur J → « Sauter » récupère E.
	menu.begin_rebind(&"interact")
	await _key(KEY_J)
	_check(ControlsConfig.get_key(&"interact") == KEY_J and ControlsConfig.get_key(&"jump") == KEY_E, "conflit : les deux touches sont échangées")

	# Échap annule, touche réservée refusée.
	menu.begin_rebind(&"grab")
	await _key(KEY_ESCAPE)
	_check(ControlsConfig.get_key(&"grab") == KEY_Q and menu.is_options_open(), "Échap annule la réaffectation")
	menu.begin_rebind(&"grab")
	await _key(KEY_F1)
	_check(ControlsConfig.get_key(&"grab") == KEY_Q, "F1 réservée : refusée")

	# Les flèches restent pour se déplacer.
	menu.begin_rebind(&"move_left")
	await _key(KEY_K)
	_check(_has_key(&"move_left", KEY_K) and _has_key(&"move_left", KEY_LEFT), "Aller à gauche → K, la flèche reste")

	# Enregistrement puis rechargement.
	var cfg := ConfigFile.new()
	_check(cfg.load(ControlsConfig.SAVE_PATH) == OK and cfg.get_value("clavier", "move_left") == KEY_K, "touches enregistrées dans user://controls.cfg")
	ControlsConfig.reset_defaults()
	ControlsConfig.load_saved()
	_check(ControlsConfig.get_key(&"move_left") == KEY_K, "touches rechargées au lancement")

	# Défauts.
	menu.get_node("Root").find_child("Defaults", true, false).emit_signal(&"pressed")
	_check(ControlsConfig.get_key(&"jump") == KEY_SPACE and ControlsConfig.get_key(&"move_left") == KEY_A, "Touches par défaut rétablies")

	# Échap : Options → page principale → jeu.
	await _key(KEY_ESCAPE)
	_check(menu.is_open() and not menu.is_options_open(), "Échap depuis les réglages : retour à la page principale")
	# Le carnet : rien tant qu'elle n'a pas dessiné, puis une page par dessin.
	var carnet := menu.get_node("Root").find_child("Carnet", true, false) as Button
	menu._show_main()
	_check(not carnet.visible, "pas de carnet avant le premier dessin")
	for d: StringName in [&"porte_lampe", &"livres", &"livres"]:
		Carnet.garder(d)
	menu._show_main()
	_check(carnet.visible and Carnet.vus().size() == 2, "deux dessins faits : deux pages, pas trois")
	carnet.pressed.emit()
	await _frames(3)
	var pages: Carnet = menu._carnet
	_check(pages.visible and pages.dessin() == &"livres", "il s'ouvre sur le dernier")
	await _key(KEY_RIGHT)
	_check(pages.dessin() == &"livres", "après lui, rien")
	await _key(KEY_LEFT)
	_check(pages.dessin() == &"porte_lampe", "à gauche, celui d'avant")
	var faux := 0
	for d: StringName in PenseeDessin.DUREES:
		Monde.etat[Carnet.NOTE] = [String(d)]
		pages.ouvrir()
		await _frames(2)
		faux += int(pages.dessin() != d or pages._plume._fonds.is_empty())
	_check(faux == 0, "tous les dessins se rejouent sur la page (%d)" % PenseeDessin.DUREES.size())
	await _key(KEY_ESCAPE)
	_check(menu.is_open() and not pages.visible, "Échap : du carnet au menu")
	await _key(KEY_ESCAPE)
	_check(not menu.is_open() and not paused, "Échap : menu fermé, le jeu reprend")

	# On quitte la fenêtre : la pause s'ouvre, mais jamais au milieu d'une scène.
	menu.fenetre_devant(false)
	await _frames(2)
	_check(menu.is_open() and paused, "fenêtre quittée : pause")
	menu.fenetre_devant(true)
	await _frames(2)
	_check(menu.is_open(), "au retour, la pause reste : on reprend quand on veut")
	menu.close()
	await _frames(5)
	_check(not menu.is_open(), "fenêtre devant : rien ne s'ouvre")
	sh.bloquer_commandes(0.5)
	menu.fenetre_devant(false)
	await _frames(5)
	_check(not menu.is_open(), "commandes bloquées par une scène : elle va d'abord au bout")
	sh.debloquer_commandes()
	await _frames(2)
	_check(menu.is_open(), "la scène finie, la pause s'ouvre")
	menu.close()
	sh.reflechit = true
	await _frames(5)
	_check(not menu.is_open(), "elle réfléchit : on ne coupe pas sa pensée")
	sh.reflechit = false
	menu.fenetre_devant(true)
	current_scene = room          # sinon ses zones de caméra reprennent l'image
	var plan := Cinematique.new()
	room.add_child(plan)
	plan.demarrer(root.get_camera_3d())
	menu.fenetre_devant(false)
	await _frames(5)
	_check(not menu.is_open(), "caméra d'une scène jouée : pas de pause")
	menu.fenetre_devant(true)
	plan.queue_free()
	await _frames(2)

	if backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ControlsConfig.SAVE_PATH))
	else:
		var f := FileAccess.open(ControlsConfig.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	ControlsConfig.reset_defaults()
	ControlsConfig.load_saved()

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await _frames(1)


func _has_key(action: StringName, code: Key) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == code:
			return true
	return false


func _has_joy(action: StringName) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		_failures += 1


func _presser_manette(numero: JoyButton) -> void:
	for appuye in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = numero
		e.pressed = appuye
		Input.parse_input_event(e)
