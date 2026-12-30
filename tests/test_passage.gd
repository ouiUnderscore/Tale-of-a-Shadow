extends SceneTree
## Test de l'écran de chargement (EcranPassage), sans fenêtre :
##   godot --headless --path . -s res://tests/test_passage.gd
## Une pièce lourde le montre et s'ouvre derrière lui ; une pièce légère, non. Le
## chargement se fait en vrai temps : on attend des secondes, pas des images.

const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const TUYAU := "res://scenes/prototypes/tuyau_refonte.tscn"
const AUTRES := ["res://scenes/prototypes/cuisine_refonte.tscn", "res://scenes/levels/jardin.tscn", "res://scenes/levels/chambre.tscn"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_passage.cfg"
	Monde.reinitialiser()
	EcranPassage.toujours = true

	print("== Le lancement du jeu : l'ouverture, rien n'est encore chargé")
	for presse: bool in [false, true]:
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		var depuis := Time.get_ticks_msec()
		while (_ecran() == null or _ecran().numero == null) and Time.get_ticks_msec() - depuis < 5000:
			await process_frame
		var o := _ecran().numero as Ouverture
		_check(o != null, "les logos et nos noms, pas un numéro avec sa jauge")
		_appuyer()
		_check(o.t >= Ouverture.A and o.t < Ouverture.B, "une touche passe à la carte suivante, pas plus")
		var images := 0
		var fin := 0.0
		while _ecran() != null and Time.get_ticks_msec() - depuis < 40000:
			if presse:
				_appuyer()
			images += 1
			fin = maxf(fin, o.t)
			await process_frame
		_check(current_scene.scene_file_path == MenuTitre.CHAMBRE and fin >= Ouverture.FIN, "puis la chambre arrive (%d images)" % images)
		_check(is_zero_approx(current_scene._fondu.color.a), "l'encre s'ouvre sur elle, sans fondu en plus")
	var cites := true
	for nom in Ouverture.NOMS:
		cites = cites and nom in PageCredits.NOMS
	_check(cites and Ouverture.ECOLE == PageCredits.PROJET, "les mêmes noms que dans les crédits")

	print("== Une pièce légère : le noir, sans elle")
	var avant := Engine.max_fps
	# Déjà en mémoire : elle arrive tout de suite, quel que soit le PC. Sur une machine
	# lente, la charger prend plus de DELAI (0,23 s mesurées le 30/12) et l'écran se montre,
	# comme prévu : le test échouait sans que le jeu ait changé.
	var en_memoire := load(TUYAU) as PackedScene
	var r: Array = await _passer(TUYAU, &"")
	_check(en_memoire != null and r[0] and not r[1], "le tuyau arrive sans qu'on la voie")
	en_memoire = null
	_check(not root.disable_3d and _ecran() == null, "l'écran est parti, la 3D est revenue")

	_check(Engine.max_fps == avant, "et le nombre d'images aussi")

	print("== Les quatre numéros")
	_numeros()

	print("== Une pièce lourde : elle joue en attendant")
	r = await _passer(MAISON, &"Entree_Cuisine")
	_check(r[0] and r[1], "la maison arrive, et on l'a vue")
	_check(r[2] >= EcranPassage.MONTREE, "le temps de la voir (%.1f s)" % r[2])
	_check(r[3], "aucune touche ne passe pendant ce temps")
	_check(r[4], "la jauge avance sans reculer, et elle est pleine à la fin")
	_check(not root.disable_3d and _ecran() == null, "l'écran est parti, la 3D est revenue")
	_check(current_scene.get_node_or_null(^"Arrivee") == null, "l'encre s'ouvre sur la pièce, sans fondu en plus")
	_check(Monde.piece == MAISON, "et la partie est enregistrée là")
	_check(current_scene._pause_menu is PauseMenu, "avec son menu de pause")

	print("== Toutes les autres, chargées à côté")
	for scene: String in AUTRES:
		r = await _passer(scene, &"")
		_check(r[0] and current_scene._pause_menu is PauseMenu and current_scene.has_node(^"Shadow"), "%s (%.1f s)" % [scene.get_file(), r[2]])
	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Tirés au hasard sans se répéter ; chacun sait s'arrêter vite, et finit écran plein.
func _numeros() -> void:
	# Le lancement en a déjà tiré un : on repart d'un tour complet.
	EcranPassage._sac.clear()
	var tires: Array[int] = []
	for i in 40:
		tires.append(EcranPassage.tirer())
	var suite := false
	for i in range(1, tires.size()):
		suite = suite or tires[i] == tires[i - 1]
	_check(not suite, "jamais deux fois le même de suite")
	var tous := true
	for n in EcranPassage.NUMEROS.size():
		tous = tous and tires.count(n) == 10
	_check(tous, "les quatre passent aussi souvent")
	for sorte: GDScript in EcranPassage.NUMEROS:
		var n: EncreMolle = sorte.new()
		root.add_child(n)
		n.set_process(false)
		n.avance = 1.0
		# Sur douze secondes : le premier arrêt possible, puis la plus longue attente.
		var premier := -1.0
		var attente := 0.0
		var pire := 0.0
		for i in 360:
			n._process(1.0 / 30.0)
			attente = 0.0 if n.peut_finir() else attente + 1.0 / 30.0
			if premier < 0.0 and n.peut_finir():
				premier = i / 30.0
			if premier >= 0.0:
				pire = maxf(pire, attente)
		n.plein = 1.0
		n._process(1.0 / 30.0)
		_check(premier >= 0.0 and premier < 2.0 and pire < 1.6, "%s : prêt à %.1f s, puis au pire %.1f s d'attente" % [sorte.resource_path.get_file(), premier, pire])
		n.free()


## Change de pièce : [arrivée, elle s'est montrée, durée, touches prises, jauge juste].
func _passer(scene: String, entree: StringName) -> Array:
	var depuis := Time.get_ticks_msec()
	Monde.passer("", scene, entree, self)
	var vue := false
	var prises := true
	var jauge := 0.0
	var juste := true
	while _ecran() != null and Time.get_ticks_msec() - depuis < 30000:
		if _ecran().montree and not vue:
			vue = true
			var touche := InputEventKey.new()
			touche.keycode = KEY_ESCAPE
			touche.pressed = true
			root.push_input(touche)
			prises = root.is_input_handled()
		if _ecran().numero:
			juste = juste and _ecran().numero.avance >= jauge
			jauge = _ecran().numero.avance
		await process_frame
	var duree := (Time.get_ticks_msec() - depuis) / 1000.0
	return [current_scene != null and current_scene.scene_file_path == scene, vue, duree, prises, juste and (jauge >= 1.0 or not vue)]


func _appuyer() -> void:
	var touche := InputEventKey.new()
	touche.keycode = KEY_SPACE
	touche.pressed = true
	root.push_input(touche)


func _ecran() -> EcranPassage:
	return root.get_node_or_null(^"EcranPassage") as EcranPassage


func _check(ok: bool, texte: String) -> void:
	print("  ", "ok   " if ok else "ÉCHEC", " ", texte)
	if not ok:
		_failures += 1
