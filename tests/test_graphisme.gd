extends SceneTree
## Test de la qualité automatique, sans fenêtre :
##   godot --headless --path . -s res://tests/test_graphisme.gd

const Q := GraphicsConfig.Qualite
const VRAIE := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
const PUCE := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
const LOGICIEL := RenderingDevice.DEVICE_TYPE_CPU

const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const PIECES := ["chambre", "hall_refonte", "salon_refonte", "bain_refonte", "cave_refonte", "cuisine_refonte", "canalisations", "jardin"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	GraphicsConfig.chemin = "user://test_graphisme.cfg"
	Monde.chemin = "user://test_graphisme_monde.cfg"
	_oublier()

	# --- Les outils gardent le rendu prévu ---
	GraphicsConfig.charger()
	_check(GraphicsConfig.qualite == Q.HAUT and not GraphicsConfig.auto, "un test ou un film : toujours « Haut »")
	_check(not JaugeImages.utile(), "et pas de jauge")

	# --- La carte graphique donne le départ ---
	for cas: Array in [
			[VRAIE, "NVIDIA GeForce RTX 3060", Q.HAUT],
			[VRAIE, "AMD Radeon RX 6600 XT", Q.HAUT],
			[VRAIE, "Intel(R) Arc(TM) A770 Graphics", Q.HAUT],
			[VRAIE, "Intel(R) UHD Graphics", Q.MOYEN],      # prise pour une vraie carte
			[PUCE, "Intel(R) Iris(R) Xe Graphics", Q.MOYEN],
			[VRAIE, "Intel(R) Arc(TM) Graphics", Q.MOYEN],
			[VRAIE, "AMD Radeon(TM) Graphics", Q.MOYEN],
			[VRAIE, "AMD Radeon 780M Graphics", Q.MOYEN],
			[PUCE, "Apple M2", Q.MOYEN],
			[LOGICIEL, "Microsoft Basic Render Driver", Q.BAS]]:
		_check(GraphicsConfig.conseiller(cas[0], cas[1]) == cas[2], "%s : %s" % [cas[1], GraphicsConfig.NOMS_QUALITE[cas[2]]])

	# --- Ce qui est gardé d'une fois sur l'autre ---
	GraphicsConfig.lire()
	_check(GraphicsConfig.auto, "premier lancement : le jeu choisit")
	GraphicsConfig.auto = true
	GraphicsConfig.qualite = Q.HAUT
	_check(GraphicsConfig.baisser() and GraphicsConfig.qualite == Q.MOYEN and is_equal_approx(GraphicsConfig.rendu, 0.62), "ça rame : de Haut à Moyen")
	_check(GraphicsConfig.baisser() and GraphicsConfig.qualite == Q.BAS, "encore : Bas")
	_check(not GraphicsConfig.baisser() and GraphicsConfig.qualite == Q.BAS, "pas plus bas que Bas")
	GraphicsConfig.sauver()
	GraphicsConfig.qualite = Q.HAUT
	GraphicsConfig.lire()
	_check(GraphicsConfig.auto and GraphicsConfig.qualite == Q.BAS, "au lancement suivant, il repart de là")
	var cfg := ConfigFile.new()
	cfg.load(GraphicsConfig.chemin)
	cfg.set_value("graphisme", "carte", "une autre carte")
	cfg.save(GraphicsConfig.chemin)
	GraphicsConfig.lire()
	_check(GraphicsConfig.auto and GraphicsConfig.qualite == GraphicsConfig.conseiller(
			RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name()), "carte changée : il repart d'elle")
	cfg = ConfigFile.new()
	cfg.set_value("graphisme", "qualite", int(Q.HAUT))
	cfg.save(GraphicsConfig.chemin)
	GraphicsConfig.lire()
	_check(not GraphicsConfig.auto and GraphicsConfig.qualite == Q.HAUT, "un choix fait avant « Auto » est respecté")

	# --- La jauge ---
	_check(_jouer(60.0, 40.0) == Q.HAUT, "60 images/s : rien ne change")
	_check(_jouer(30.0, 40.0) == Q.HAUT, "30 images/s : rien ne change")
	_check(_jouer(20.0, 7.0) == Q.HAUT, "20 images/s : on mesure d'abord")
	_check(_jouer(20.0, 9.0) == Q.MOYEN, "puis un cran de moins")
	_check(_jouer(20.0, 18.0) == Q.BAS, "toujours lent : deux crans")
	_check(_jouer(60.0, 40.0, 0.8) == Q.HAUT, "un à-coup de temps en temps ne compte pas")
	_check(_jouer(20.0, 40.0, 0.0, false) == Q.HAUT, "qualité choisie à la main : elle ne bouge pas")

	# --- Dans les réglages ---
	_oublier()
	GraphicsConfig.choisir_auto()
	var panneau := MenuReglages.new()
	root.add_child(panneau)
	await process_frame
	panneau.ouvrir(MenuReglages.IMAGE)
	var auto := panneau.find_child("Auto", true, false) as Button
	var moyen := panneau.find_child("Moyen", true, false) as Button
	var aide := panneau.find_child("Status", true, false) as Label
	_check(auto.button_pressed and auto.has_focus() and not moyen.button_pressed, "réglages : « Auto » est choisi")
	_check(aide.text.begins_with("S'adapte à ton PC. En ce moment : "), aide.text)
	moyen.pressed.emit()
	_check(moyen.button_pressed and not auto.button_pressed and not GraphicsConfig.auto and GraphicsConfig.qualite == Q.MOYEN, "un clic sur Moyen : c'est le joueur qui décide")
	GraphicsConfig.qualite = Q.HAUT
	GraphicsConfig.lire()
	_check(not GraphicsConfig.auto and GraphicsConfig.qualite == Q.MOYEN, "et c'est gardé")
	panneau.find_child("Defaults", true, false).emit_signal(&"pressed")
	_check(GraphicsConfig.auto and auto.button_pressed, "« Par défaut » revient à Auto")
	(panneau.find_child("Rendu", true, false) as HSlider).value = 0.9
	_check(not GraphicsConfig.auto and is_equal_approx(GraphicsConfig.rendu, 0.9), "la finesse réglée à la main aussi est gardée")

	# --- La limite d'images ---
	_check(GraphicsConfig.limite == 60 and (panneau.find_child("60", true, false) as Button).button_pressed, "60 images par seconde au départ")
	(panneau.find_child("30", true, false) as Button).pressed.emit()
	_check(GraphicsConfig.limite == 30 and aide.text.begins_with("Le PC chauffe moins"), "30 : %s" % aide.text)
	GraphicsConfig.limite = 0
	GraphicsConfig.lire()
	_check(GraphicsConfig.limite == 30, "et c'est gardé")
	_check(not GraphicsConfig.auto and is_equal_approx(GraphicsConfig.rendu, 0.9), "sans toucher au reste")
	panneau.find_child("Defaults", true, false).emit_signal(&"pressed")
	_check(GraphicsConfig.limite == 60, "« Par défaut » revient à 60")
	for cas: Array in [[30, 60.0, 30], [60, 59.94, 0], [60, 144.0, 60], [0, 60.0, 0], [60, -1.0, 60]]:
		_check(GraphicsConfig.images_max(cas[0], cas[1]) == cas[2], "limite %d sur un écran à %s Hz : %d" % cas)
	_check(Engine.max_fps == 0, "un test ou un film n'est pas freiné")

	# --- La luminosité ---
	var curseur := panneau.find_child("Luminosite", true, false) as HSlider
	_check(is_equal_approx(curseur.value, 1.0), "luminosité à 100 % au départ")
	GraphicsConfig.choisir_auto()
	curseur.value = 2.0
	_check(is_equal_approx(GraphicsConfig.luminosite, 1.3) and GraphicsConfig.auto, "au plus 130 %, sans quitter « Auto »")
	GraphicsConfig.luminosite = 1.0
	GraphicsConfig.lire()
	_check(is_equal_approx(GraphicsConfig.luminosite, 1.3), "et c'est gardé")

	# --- Les éclairs doux ---
	var doux := panneau.find_child("EclairsDoux", true, false) as CheckBox
	_check(not doux.button_pressed and GraphicsConfig.eclair(1.0) == 1.0, "les éclairs, comme prévus au départ")
	doux.button_pressed = true
	GraphicsConfig.eclairs_doux = false
	GraphicsConfig.lire()
	_check(GraphicsConfig.eclairs_doux and GraphicsConfig.eclair(1.0) < 0.4, "éclairs doux : trois fois moins forts, et c'est gardé")
	panneau.find_child("Defaults", true, false).emit_signal(&"pressed")
	_check(not GraphicsConfig.eclairs_doux and is_equal_approx(GraphicsConfig.luminosite, 1.0), "« Par défaut » remet les éclairs et la luminosité")
	GraphicsConfig.luminosite = 1.3

	panneau.queue_free()
	await process_frame
	var pres := Environment.new()
	pres.tonemap_exposure = 2.4
	GraphicsConfig._appliquer_environnement(pres, GraphicsConfig.PREREGLAGES[Q.HAUT])
	_check(pres.adjustment_enabled and is_equal_approx(pres.adjustment_brightness, 1.3) and is_equal_approx(pres.tonemap_exposure, 2.4),
			"l'image s'éclaircit, l'exposition de la pièce ne bouge pas")
	GraphicsConfig.luminosite = 1.0
	GraphicsConfig._appliquer_environnement(pres, GraphicsConfig.PREREGLAGES[Q.HAUT])
	_check(not pres.adjustment_enabled, "à 100 %, c'est le rendu prévu")
	_oublier()

	# --- Ce que chaque qualité allège, et ce qui ne doit plus alourdir le jeu ---
	var maison := (load(MAISON) as PackedScene).instantiate()
	root.add_child(maison)
	current_scene = maison
	await process_frame
	var env := (maison.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	for cas: Array in [[Q.BAS, false, false], [Q.MOYEN, true, false], [Q.HAUT, true, true]]:
		GraphicsConfig.choisir_qualite(cas[0])
		GraphicsConfig.appliquer(self, maison)
		_check((root.msaa_3d != Viewport.MSAA_DISABLED) == cas[1] and env.ssao_enabled == cas[2],
				"%s : bords lissés %s, ombres de contact %s" % [GraphicsConfig.NOMS_QUALITE[cas[0]], cas[1], cas[2]])
	_check(root.positional_shadow_atlas_quad_0 != Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
			and root.positional_shadow_atlas_quad_1 != Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1,
			"la maison ne réserve pas la carte d'ombres à une seule lampe")
	var portent := maison.get_node("Shadow").find_children("*", "MeshInstance3D", true, false).filter(
			func(m: MeshInstance3D) -> bool: return m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_check(portent.is_empty(), "l'ombre ne projette pas d'ombre %s" % str(portent.map(func(m: Node) -> String: return m.name)))
	var lourdes: Array[String] = []
	for piece: String in PIECES:
		for f in DirAccess.get_files_at("res://assets/levels/" + piece):
			if f.ends_with(".jpg.import") and not f.begins_with("chaine_"):
				var imp := ConfigFile.new()
				imp.load("res://assets/levels/%s/%s" % [piece, f])
				if int(imp.get_value("params", "compress/mode", 0)) != 2:
					lourdes.append(f)
	_check(lourdes.is_empty(), "les textures des pièces sont compressées pour la carte graphique %s" % str(lourdes))
	maison.queue_free()
	await process_frame
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Joue `secondes` à `vitesse` images/s, avec un arrêt de `a_coup` s toutes
## les 2 s ; rend la qualité à la fin, en partant de Haut.
func _jouer(vitesse: float, secondes: float, a_coup := 0.0, auto := true) -> GraphicsConfig.Qualite:
	GraphicsConfig.choisir_qualite(Q.HAUT)
	GraphicsConfig.auto = auto
	var jauge := JaugeImages.new()
	var t := 0.0
	var i := 0
	while t < secondes:
		i += 1
		var d := a_coup if a_coup > 0.0 and i % 120 == 0 else 1.0 / vitesse
		jauge.noter(d)
		t += d
	jauge.free()
	return GraphicsConfig.qualite


func _oublier() -> void:
	if FileAccess.file_exists(GraphicsConfig.chemin):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GraphicsConfig.chemin))


func _check(ok: bool, quoi: String) -> void:
	print("  %s %s" % ["ok  " if ok else "ÉCHEC", quoi])
	if not ok:
		_failures += 1
