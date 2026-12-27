extends SceneTree
## Les sons du jeu, sans fenêtre :
##   godot --headless --path . -s res://tests/test_sons.gd
## Chaque son demandé a son fichier, chaque fichier sa ligne dans CREDITS.md, et
## les boucles suivent ce qui se passe (la télé, les lieux, ce qu'on pousse).

const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const JARDIN := "res://scenes/levels/jardin.tscn"
const CUISINE := "res://scenes/prototypes/cuisine_refonte.tscn"

var _failures := 0
var _niveau: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_sons.cfg"
	PenseeAVenir.actives = false
	_fichiers()
	_credits()
	await _coups()
	await _depart()
	await _limiteur()
	await _ouverture()
	_chambre()
	await _maison()
	await _cuisine()
	await _jardin()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(0 if _failures == 0 else 1)


## Tous les noms écrits dans le code ont un fichier.
func _fichiers() -> void:
	var motifs := {
		"Son\\.jouer\\(&\"(\\w+)\"": "effets/", "Son\\.ambiance\\(&\"(\\w+)\"": "ambiance/", "Son\\.musique\\(&\"(\\w+)\"": "musique/",
		"musique = &\"(\\w+)\"": "musique/", "\"((?:effets|ambiance|musique)/\\w+)\"": "", "son: StringName = &\"(\\w+)\"": "effets/",
		"\\.son = &\"(\\w+)\"": "effets/",
	}
	var noms := {}
	for f in _scripts("res://scripts"):
		var texte := FileAccess.get_file_as_string(f)
		for motif: String in motifs:
			for m in RegEx.create_from_string(motif).search_all(texte):
				noms[motifs[motif] + m.get_string(1)] = f
	var manque := PackedStringArray()
	for n: String in noms:
		if Son.instance()._charger(n).is_empty():
			manque.append("%s (%s)" % [n, (noms[n] as String).get_file()])
	_check(manque.is_empty() and noms.size() > 45, "les %d sons demandés par le jeu ont un fichier %s" % [noms.size(), ", ".join(manque)])


func _scripts(dossier: String) -> PackedStringArray:
	var r := PackedStringArray()
	for f in DirAccess.get_files_at(dossier):
		if f.ends_with(".gd"):
			r.append(dossier + "/" + f)
	for d in DirAccess.get_directories_at(dossier):
		r.append_array(_scripts(dossier + "/" + d))
	return r


## « x_1.wav à _6.wav » compte pour les six.
func _credits() -> void:
	var texte := FileAccess.get_file_as_string("res://CREDITS.md")
	var manque := PackedStringArray()
	var lus := 0
	for d in ["ambiance", "effets", "musique"]:
		for f in DirAccess.get_files_at("res://assets/audio/" + d):
			if f.ends_with(".import"):
				continue
			lus += 1
			var suite := RegEx.create_from_string("_\\d\\.").search(f)
			var nom := f.left(suite.get_start()) + "_1." + f.get_extension() if suite else f
			if not texte.contains("assets/audio/%s/%s`" % [d, nom]):
				manque.append(d + "/" + f)
	_check(manque.is_empty() and lus > 50, "les %d fichiers de son ont leur ligne dans CREDITS.md %s" % [lus, ", ".join(manque)])


## Une boucle jouée en coup isolé s'arrête (25/12 : la glisse durait 30 s).
func _coups() -> void:
	var son := Son.instance()
	await process_frame
	Son.jouer(&"glisse_flaque")
	await process_frame
	var lecteur := son.get_child(son.get_child_count() - 1) as AudioStreamPlayer
	await create_timer(1.3).timeout
	_check(not is_instance_valid(lecteur), "un à-coup de glisse ne dure qu'un instant")


## Deux ambiances demandées avant que le lecteur soit prêt : une seule joue.
func _depart() -> void:
	var neuf := Son.new()
	neuf._boucle(Son.BUS_AMBIANCE, "ambiance/", &"chambre_nuit", 0.0, 0.1)
	neuf._boucle(Son.BUS_AMBIANCE, "ambiance/", &"orage", 0.0, 0.1)
	root.add_child(neuf)
	await process_frame
	var joues := neuf.get_children().map(func(l: Node): return (l.get_meta(&"source") as AudioStream).resource_path.get_file())
	_check(joues == ["orage.ogg"], "au lancement, seule la dernière ambiance demandée démarre (%s)" % ", ".join(joues))
	neuf.free()


## L'ouverture du jeu : chaque bruit part une fois, à son instant ; une touche fait taire
## la carte qu'elle passe. Sa musique s'éteint peu à peu, jamais d'un coup.
func _ouverture() -> void:
	for touche: bool in [false, true]:
		var o := Ouverture.new()
		root.add_child(o)
		await process_frame
		o.set_process(false)
		o.t = 0.0
		var entendus := []
		var deja := Son.instance().get_children()
		while o.t < Ouverture.FIN:
			if touche and o.t > 0.5 and o.t < Ouverture.A:
				o.passer()
			o._process(0.02)
			for l in Son.instance().get_children():
				if not l in deja and l is AudioStreamPlayer and l.bus == Son.BUS_EFFETS:
					deja.append(l)
					entendus.append([(l.stream as AudioStream).resource_path.get_file().get_basename(), o.t])
		var attendus := Ouverture.BRUITS.filter(func(b: Array) -> bool: return not touche or b[0] < 0.5 or b[0] > Ouverture.A)
		var bon := entendus.size() == attendus.size()
		for i in mini(entendus.size(), attendus.size()):
			bon = bon and entendus[i][0] == String(attendus[i][1]) and absf(entendus[i][1] - attendus[i][0]) < 0.03
		_check(bon, "l'ouverture%s : %d bruits, chacun à son instant (%s)" % [", première carte passée" if touche else "", attendus.size(), ", ".join(entendus.map(func(e: Array) -> String: return "%s %.2f" % e))])
		var air := Son.instance()._boucles.get(Son.BUS_MUSIQUE) as AudioStreamPlayer
		var joue := air != null and (air.get_meta(&"source") as AudioStream).resource_path.get_file() == "ouverture.ogg"
		await create_timer(0.5).timeout
		o.plein = 0.1
		o._process(0.02)
		o.free()
		var niveaux := []
		for i in 3:
			niveaux.append(air.volume_db if joue and is_instance_valid(air) else -99.0)
			await create_timer(1.0).timeout
		_check(joue and niveaux[0] > -2.0 and niveaux[1] > -8.0 and niveaux[2] < niveaux[1] and niveaux[2] > -20.0,
				"sa musique s'éteint doucement (%s dB, de seconde en seconde)" % ", ".join(niveaux.map(func(n: float) -> String: return "%.0f" % n)))
		Son.musique(&"", 0.0, 0.05)
		await create_timer(5.0).timeout
	Son.ambiance(&"", 0.0, 0.0)
	await process_frame


## Le tonnerre, la séparation et la rafale par-dessus l'orage : trop fort à l'entrée du
## limiteur, jamais à la sortie. Mesuré en vrai temps, avec les volumes du jeu.
func _limiteur() -> void:
	Son._instance._preparer_bus()
	var combien := 0
	for e in AudioServer.get_bus_effect_count(0):
		combien += int(AudioServer.get_bus_effect(0, e) is AudioEffectHardLimiter)
	_check(combien == 1, "un limiteur sur le mélange, un seul")
	for b: StringName in [Son.BUS_AMBIANCE, Son.BUS_EFFETS]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), 0.0)
	var avant := AudioEffectCapture.new()
	var apres := AudioEffectCapture.new()
	for c: AudioEffectCapture in [avant, apres]:
		c.buffer_length = 1.0
	AudioServer.add_bus_effect(0, avant, 0)
	AudioServer.add_bus_effect(0, apres)
	Son.ambiance(&"orage", -2.0, 0.05)
	Son.jouer(&"tonnerre", null, 2.0, 0.0)
	Son.jouer(&"separation", null, 0.0, 0.0)
	Son.jouer(&"rafale", null, 0.0, 0.0)
	var pics := [0.0, 0.0]
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 2500:
		await process_frame
		for i in 2:
			var c: AudioEffectCapture = [avant, apres][i]
			for v in c.get_buffer(c.get_frames_available()):
				pics[i] = maxf(pics[i], maxf(absf(v.x), absf(v.y)))
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	AudioServer.remove_bus_effect(0, 0)
	Son.ambiance(&"", 0.0, 0.05)
	SonsConfig.appliquer()
	_check(pics[0] > 1.0, "le tonnerre du prologue dépasse avant lui (%+.1f dB)" % linear_to_db(maxf(pics[0], 0.0001)))
	_check(pics[1] > 0.5 and linear_to_db(pics[1]) <= Son.PLAFOND + 0.1, "et plus après (%+.1f dB)" % linear_to_db(maxf(pics[1], 0.0001)))
	await _images(10)


func _maison() -> void:
	Monde.reinitialiser()
	await _ouvrir(MAISON)
	var piece: Node = _niveau.get_node("Piece")
	var ombre: ShadowController = _niveau.get_node("Shadow")
	_check(_joue(Son.BUS_MUSIQUE) == "maison" and _joue(Son.BUS_AMBIANCE) == "maison_nuit", "à l'étage : la musique de la maison et la pluie")
	_check(_force(piece._sons_eau) == 0.0, "l'eau n'est pas venue : on ne l'entend pas")
	piece.fuite_venue = true
	piece._poser_fuite(piece.Fuite.PLEINE)
	piece._plan_vu = true
	piece._plan_perron_vu = true
	ombre.global_position = piece._m(4.9, 5.2, 0.02)
	await _images(40)
	_check(piece.lieu == &"hall" and piece._sons_eau[0].niveau > 0.9 and piece._sons_eau[2].niveau > 0.9, "dans le hall : l'eau sur l'escalier et dans le tuyau")

	piece.poser_fusible(&"salon")
	await _images(30)
	var tele: BoucleSon = piece._sons_tele[&"film"]
	_check(_joue(Son.BUS_MUSIQUE) == "" and tele.niveau > 0.1 and tele.niveau < 0.3, "la télé s'allume : étouffée derrière la porte, la musique se tait (%.2f)" % tele.niveau)
	ombre.global_position = piece.repere(&"Sous_Canape").global_position
	await _images(40)
	_check(piece.lieu == &"salon" and tele.niveau > 0.95 and tele.playing, "au salon, on l'entend en plein")
	piece.chaine = &"meteo"
	piece.appliquer()
	await _images(30)
	_check(tele.niveau == 0.0 and piece._sons_tele[&"meteo"].niveau > 0.95, "une chaîne, un son : la météo remplace le film")
	var pouf: CharacterBody3D = piece.pouf
	for i in 30:
		pouf.global_position.x -= 0.008
		await physics_frame
	var frotte: BoucleSon = pouf.get_node("Prise")._glisse
	_check(frotte != null and frotte.niveau > 0.6, "le pouf qu'on pousse frotte")
	await _images(40)
	_check(frotte.niveau == 0.0 and not frotte.playing, "arrêté, il se tait")

	piece.poser_fusible(&"cave")
	ombre.global_position = piece.PALIER_CAVE
	await _images(40)
	_check(piece.lieu == &"palier" and _joue(Son.BUS_MUSIQUE) == "cave" and _joue(Son.BUS_AMBIANCE) == "cave", "à la cave : sa musique, son fond")
	_check(_force(piece._sons_tele.values()) == 0.0, "et plus de télé")

	# La boucle de l'ombre est là où est l'ombre, pas au milieu du monde.
	var sons := ombre.find_children("*", "SonsOmbre", true, false)[0] as SonsOmbre
	_check(sons._glisse.global_position.distance_to(ombre.global_position) < 0.2, "les boucles de l'ombre la suivent")
	var bride := false
	for l: AudioStreamPlayer3D in [sons._glisse, sons._brulure]:
		bride = bride or l.max_db < float(l.get_meta(&"gain"))
	_check(not bride, "la glisse et la brûlure, très faibles, ne sont pas bridées")


## Les livres et la lampe : les sons d'origine, avec leurs découpes.
func _chambre() -> void:
	var bons := true
	for nom in ["livre_choc", "lampe_choc", "lampe_gresille"]:
		var flux := Son.instance()._charger("effets/" + nom)
		bons = bons and flux.size() == 1 and flux[0] is AudioStreamMP3
	_check(bons, "la chambre : les livres et la lampe ont leurs sons d'origine")


func _cuisine() -> void:
	await _ouvrir(CUISINE)
	var robinet: Node3D = _niveau.get_node("Piece").robinet
	if not robinet.ouvert:
		_check(robinet._coule.niveau == 0.0, "robinet fermé : pas d'eau")
		robinet.ouvrir()
	await _images(150)
	_check(robinet._coule.niveau > 0.9 and robinet._coule.playing, "robinet ouvert : l'eau coule, et on l'entend")


func _jardin() -> void:
	await _ouvrir(JARDIN)
	var piece: Node = _niveau.get_node("Piece")
	_check(_joue(Son.BUS_MUSIQUE) == "jardin" and _joue(Son.BUS_AMBIANCE) == "orage", "au jardin : sa musique sous l'orage")
	_check(piece._vent.size() == 2 and piece._vent[0].niveau > 0.9, "le portillon et la balançoire grincent")
	_check((piece.brouette.get_node("Prise") as Grabbable).son == &"roule", "la brouette roule")


func _ouvrir(scene: String) -> void:
	if _niveau:
		_niveau.queue_free()
		await process_frame
	_niveau = (load(scene) as PackedScene).instantiate()
	_niveau.set(&"monde_continu", false)
	root.add_child(_niveau)
	current_scene = _niveau
	await _images(40)


## Le son en cours sur un bus (« » : silence).
func _joue(bus: StringName) -> String:
	var l: AudioStreamPlayer = Son.instance()._boucles.get(bus)
	if l == null or not is_instance_valid(l):
		return ""
	return (l.get_meta(&"source") as AudioStream).resource_path.get_file().get_basename()


func _force(boucles: Array) -> float:
	return boucles.map(func(b: BoucleSon): return b.niveau).max()


func _images(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print("  [%s] %s" % ["ok" if ok else "ÉCHEC", quoi])
	if not ok:
		_failures += 1
