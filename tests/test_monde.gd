extends SceneTree
## Test du monde continu (Monde, passages de pièce), sans fenêtre :
##   godot --headless --path . -s res://tests/test_monde.gd

const COULOIR := "res://scenes/levels/couloir.tscn"
const CHAMBRE := "res://scenes/levels/chambre.tscn"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_monde.cfg"
	Monde.reinitialiser()

	# --- État et sauvegarde ---
	_check(not Monde.a(&"mur"), "au départ, l'ombre ne sait pas tenir au mur")
	_check(is_equal_approx(Monde.facteur_taille(), 1.0), "au départ, taille d'origine")
	_check(Monde.recuperer(&"goutte_couloir", &"mur"), "récupérer un morceau")
	_check(not Monde.recuperer(&"goutte_couloir", &"mur"), "un morceau ne se récupère qu'une fois")
	_check(Monde.a(&"mur"), "le morceau rend le mur")
	_check(Monde.lire("cave/fusible", "cuisine") == "cuisine", "état de la maison : valeur par défaut")
	Monde.noter("cave/fusible", "salon")
	Monde.noter("hall/lampe_tournee", true)
	Monde.passer(CHAMBRE, COULOIR, &"Entree_Chambre")
	# Relecture du fichier, comme au lancement suivant du jeu.
	Monde.morceaux.clear()
	Monde.capacites.clear()
	Monde.pieces_faites.clear()
	Monde.piece = ""
	Monde.entree = &""
	Monde.etat = {}
	Monde._charge = false
	Monde.charger()
	_check(Monde.a(&"mur") and Monde.morceaux.size() == 1, "morceaux et capacités relus du fichier")
	_check(CHAMBRE in Monde.pieces_faites, "la chambre est notée faite")
	_check(Monde.piece == COULOIR and Monde.entree == &"Entree_Chambre", "on reprend au couloir, entrée chambre")
	_check(Monde.lire("cave/fusible") == "salon" and Monde.lire("hall/lampe_tournee") == true,
			"état de la maison relu du fichier")
	_check(Monde.avancee() > 0.0, "la tempête s'éloigne (avancée %.2f)" % Monde.avancee())

	# --- La chambre mène au couloir ---
	var chambre_gd: GDScript = load("res://scripts/levels/chambre.gd")
	_check(chambre_gd.get_script_constant_map().get("SUITE") == COULOIR, "la sortie de la chambre mène au couloir")
	_check(ResourceLoader.exists(COULOIR), "la scène du couloir existe")

	# --- Arrivée au couloir : taille et entrée ---
	var piece: Node3D = (load(COULOIR) as PackedScene).instantiate()
	root.add_child(piece)
	current_scene = piece
	await _frames(5)
	var entree := (piece.find_child("Entree_Chambre", true, false) as Node3D).global_position
	var ombre: ShadowController = piece.get_node("Shadow")
	_check(is_equal_approx(ombre.echelle, 0.2),
			"un morceau récupéré : dans la maison, l'ombre garde sa taille (%.3f)" % ombre.echelle)
	_check(is_equal_approx(Monde.facteur_taille("res://scenes/levels/jardin.tscn"), 1.0 + Monde.GAIN_PAR_MORCEAU),
			"dehors, elle sera plus grande (×%.3f)" % Monde.facteur_taille("res://scenes/levels/jardin.tscn"))
	_check(ombre.global_position.distance_to(entree) < 0.08,
			"l'ombre apparaît sur l'entrée (%s)" % ombre.global_position)
	_check(piece.find_child("Goutte_Couloir", true, false) == null, "un morceau déjà récupéré ne revient pas")
	var arrivee := piece.get_node_or_null(^"Arrivee") as CanvasLayer
	_check(arrivee != null, "arrivée par un passage : la pièce apparaît depuis le noir")
	await create_timer(piece.duree_arrivee + 0.3).timeout
	_check(not is_instance_valid(arrivee), "le fondu d'arrivée s'efface")
	await _frames(20)
	_check(not ombre.is_lit, "l'entrée est dans le noir (lumière %.3f)" % ombre.light_level)
	ombre.respawn()
	await _frames(2)
	_check(ombre.global_position.distance_to(entree) < 0.08, "R ramène à l'entrée")

	# Un chemin de pénombre longe le mur droit du couloir (la veilleuse est au
	# pied du mur gauche, son halo couvre le reste de la largeur).
	var capteur: LightSensor = ombre.get_node("LightSensor")
	var pire := 0.0
	for i in 14:
		pire = maxf(pire, capteur.measure_at(Vector3(3.36, 0.015, -4.3 - i * 0.2)))
	_check(pire < ombre.seuil_brulure, "on traverse le couloir dans la pénombre (max %.3f)" % pire)
	var halo := capteur.measure_at(Vector3(2.5, 0.015, -5.75))
	_check(halo > ombre.seuil_brulure, "le halo de la veilleuse brûle (%.3f)" % halo)
	var inter: LightSwitch = piece.find_child("Interrupteur", true, false)
	_check(inter != null, "la multiprise a son interrupteur")
	if inter:
		inter._interact(ombre)
		await _frames(2)
		halo = capteur.measure_at(Vector3(2.5, 0.015, -5.75))
		_check(halo < ombre.seuil_brulure, "la multiprise éteint la veilleuse (%.3f)" % halo)

	# --- Passage par une sortie (en bas de l'escalier) ---
	var sortie: ExitZone = piece.find_child("ZONE_Sortie_Cuisine", true, false)
	_check(sortie != null and sortie.scene_suivante.ends_with("cuisine.tscn"), "l'escalier mène à la cuisine")
	sortie.scene_suivante = COULOIR
	sortie.entree_suivante = &"Entree_Chambre"
	ombre.poser_depart(Transform3D(Basis.IDENTITY, sortie.global_position + Vector3(0, -0.15, 0)))
	await _frames(5)
	_check(sortie.done, "la sortie détecte l'ombre")
	_check(not ombre.is_physics_processing(), "l'ombre s'arrête pendant le passage")
	await create_timer(2.0).timeout
	await _frames(3)
	_check(COULOIR in Monde.pieces_faites, "le couloir est noté fait")
	_check(current_scene != null and current_scene != piece and current_scene.scene_file_path == COULOIR,
			"la scène suivante est chargée")

	Monde.reinitialiser()
	_check(Monde.etat.is_empty(), "nouvelle partie : l'état de la maison est vide")
	_check(ProjectSettings.get_setting("application/run/main_scene") == CHAMBRE, "le jeu commence dans la chambre")

	# --- Les raccourcis 1-7 : chaque pièce de la maison, dans l'état d'arrivée ---
	var tl := load("res://scripts/levels/test_level.gd")
	for scene in Monde.PIECES:
		_check(scene in tl.ROOMS.values(), "un raccourci mène à %s" % scene.get_file())
	tl.preparer_arrivee("res://scenes/levels/hall.tscn")
	_check(Monde.a(&"etirer") and Monde.a(&"mur") and Monde.fusible() == &"salon" and Monde.morceaux == [&"goutte_hotte"]
			and is_equal_approx(Monde.facteur_taille("res://scenes/levels/hall.tscn"), 1.0),
			"raccourci du hall : s'étirer et monter aux murs, la goutte de la cuisine, fusible sur le salon, taille du départ")
	tl.preparer_arrivee("res://scenes/levels/jardin.tscn")
	_check(is_equal_approx(Monde.facteur_taille("res://scenes/levels/jardin.tscn"), 1.0 + Monde.GAIN_PAR_MORCEAU),
			"raccourci du jardin : dehors, la taille du morceau de la cuisine revient")
	tl.preparer_arrivee("res://scenes/levels/cuisine.tscn")
	_check(Monde.a(&"mur") and not Monde.a(&"etirer") and Monde.fusible() == &"cuisine",
			"raccourci de la cuisine : monter aux murs seulement (la goutte est dans la cuisine)")
	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
