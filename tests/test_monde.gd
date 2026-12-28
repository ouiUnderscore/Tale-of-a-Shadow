extends SceneTree
## Test du monde continu (Monde, passages de pièce), sans fenêtre :
##   godot --headless --path . -s res://tests/test_monde.gd

const CUISINE := "res://scenes/levels/cuisine.tscn"
const CHAMBRE := "res://scenes/levels/chambre.tscn"
const HALL := "res://scenes/levels/hall.tscn"
const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const BAIN := "res://scenes/levels/salle_de_bain.tscn"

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
	Monde.passer(CHAMBRE, CUISINE, &"Entree_Evier")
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
	_check(Monde.piece == CUISINE and Monde.entree == &"Entree_Evier", "on reprend à la cuisine, par l'évier")
	_check(Monde.lire("cave/fusible") == "salon" and Monde.lire("hall/lampe_tournee") == true,
			"état de la maison relu du fichier")
	Monde.piece = "res://scenes/prototypes/cuisine_refonte.tscn"
	_check(Monde.avancee() > 0.0, "la tempête s'éloigne (avancée %.2f)" % Monde.avancee())
	Monde.piece = CUISINE

	# --- La chambre mène à la nouvelle maison ; les anciennes pièces, entre elles ---
	var chambre_gd: GDScript = load("res://scripts/levels/chambre.gd")
	var suite: Dictionary = chambre_gd.get_script_constant_map()
	_check(suite.get("SUITE") == MAISON and suite.get("ENTREE_SUITE") == &"Entree_Chambre",
			"la sortie de la chambre mène à l'étage de la maison")
	var hall: Node3D = (load(HALL) as PackedScene).instantiate()
	var palier_ok := hall.find_child("Entree_Chambre", true, false) != null
	var bain: ExitZone = hall.find_child("ZONE_Sortie_Bain", true, false)
	_check(palier_ok, "le palier a l'entrée de la chambre")
	_check(bain != null and bain.scene_suivante == BAIN and bain.entree_suivante == &"Entree_Palier" and bain.flaque_seulement,
			"sous la porte de la salle de bain : la salle de bain, par la porte du palier")
	_check(hall.find_child("Entree_Bain", true, false) != null, "le palier a l'entrée de la salle de bain (pour en revenir)")
	hall.free()
	var sdb: Node3D = (load(BAIN) as PackedScene).instantiate()
	var bonde: ExitZone = sdb.find_child("ZONE_Sortie_Bonde", true, false)
	var retour: ExitZone = sdb.find_child("ZONE_Sortie_Palier", true, false)
	var sdb_ok := sdb.find_child("Entree_Palier", true, false) != null
	_check(sdb_ok, "la salle de bain a l'entrée du palier")
	_check(bonde != null and bonde.scene_suivante == "res://scenes/levels/descente.tscn" and bonde.entree_suivante == &"Entree_Bonde" and bonde.flaque_seulement,
			"la bonde mène à la descente (vue subjective)")
	var c: Dictionary = (load("res://scripts/levels/descente.gd") as GDScript).get_script_constant_map()
	_check(c.get("SUIVANTE") == CUISINE and c.get("ENTREE") == &"Entree_Evier",
			"la descente mène au robinet de la cuisine")
	_check(retour != null and retour.scene_suivante == HALL and retour.entree_suivante == &"Entree_Bain" and retour.flaque_seulement,
			"sous la porte de la salle de bain : retour au palier")
	sdb.free()
	_check(not ResourceLoader.exists("res://scenes/levels/couloir.tscn"), "le couloir n'existe plus")
	_check(not "res://scenes/levels/couloir.tscn" in Monde.PIECES, "le couloir n'est plus dans le voyage")

	# --- Arrivée à la cuisine : taille et entrée ---
	var piece: Node3D = (load(CUISINE) as PackedScene).instantiate()
	root.add_child(piece)
	current_scene = piece
	await _frames(5)
	var entree := (piece.find_child("Entree_Evier", true, false) as Node3D).global_position
	var ombre: ShadowController = piece.get_node("Shadow")
	_check(is_equal_approx(ombre.echelle, 0.2),
			"un morceau récupéré : dans la maison, l'ombre garde sa taille (%.3f)" % ombre.echelle)
	_check(is_equal_approx(Monde.facteur_taille("res://scenes/levels/jardin.tscn"), 1.0 + Monde.GAIN_PAR_MORCEAU),
			"dehors, elle sera plus grande (×%.3f)" % Monde.facteur_taille("res://scenes/levels/jardin.tscn"))
	# Elle arrive par le robinet (Entree_Evier, à la verticale du bec), cachée d'abord.
	var d := ombre.global_position - entree
	_check(Vector2(d.x, d.z).length() < 0.1 and d.y > -0.02,
			"l'ombre apparaît sur l'entrée (%s)" % ombre.global_position)
	var arrivee := piece.get_node_or_null(^"Arrivee") as CanvasLayer
	_check(arrivee != null, "arrivée par un passage : la pièce apparaît depuis le noir")
	await create_timer(piece.duree_arrivee + 0.3).timeout
	_check(not is_instance_valid(arrivee), "le fondu d'arrivée s'efface")
	await _frames(20)
	ombre.respawn()
	await _frames(2)
	_check(ombre.global_position.distance_to(entree) < 0.1, "R ramène à l'entrée")

	# --- Passage par une sortie (l'arche du salon) ---
	var sortie: ExitZone = piece.find_child("ZONE_Sortie_Salon", true, false)
	_check(sortie != null and sortie.scene_suivante.ends_with("salon.tscn"), "l'arche mène au salon")
	sortie.scene_suivante = CUISINE
	sortie.entree_suivante = &"Entree_Evier"
	ombre.poser_depart(Transform3D(Basis.IDENTITY, sortie.global_position + Vector3(0, -0.15, 0)))
	await _frames(5)
	_check(sortie.done, "la sortie détecte l'ombre")
	_check(not ombre.is_physics_processing(), "l'ombre s'arrête pendant le passage")
	await create_timer(2.0).timeout
	await _frames(3)
	_check(CUISINE in Monde.pieces_faites, "la cuisine est notée faite")
	_check(current_scene != null and current_scene != piece and current_scene.scene_file_path == CUISINE,
			"la scène suivante est chargée")

	Monde.reinitialiser()
	_check(Monde.etat.is_empty(), "nouvelle partie : l'état de la maison est vide")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await _frames(10)
	_check(current_scene != null and current_scene.scene_file_path == CHAMBRE, "le jeu commence dans la chambre")

	# --- Les raccourcis 1-9 : chaque étape du voyage, dans l'état d'arrivée ---
	var tl := load("res://scripts/levels/test_level.gd")
	var buts: Array = tl.ROOMS.values()
	for scene in Monde.PIECES:
		_check(buts.any(func(b: String) -> bool: return b.get_slice("#", 0) == scene), "un raccourci mène à %s" % scene.get_file())
	for but: String in buts:
		if not "#" in but:
			continue
		var nom := but.get_file()
		var sait: bool = nom in ["salon_refonte.tscn#Entree_Cuisine", "salon_refonte.tscn#Entree_Cave"]
		tl.preparer_arrivee(but)
		Monde.noter("cave/palier_vu", true)     # sans son plan d'arrivée (test_cave_refonte)
		change_scene_to_file(but.get_slice("#", 0))
		await _frames(20)
		var ou := current_scene.find_child(but.get_slice("#", 1), true, false) as Node3D
		var qui := current_scene.get_node("Shadow") as ShadowController
		_check(ou != null and qui.global_position.distance_to(ou.global_position) < 0.2 and qui.peut_etirer == sait,
				"%s : sur l'entrée, s'étirer %s" % [nom, "acquis" if sait else "pas encore"])
		if nom.ends_with("Entree_Bain"):
			_check(current_scene.get_node("Piece").lieu == &"bain", "%s : dans la salle de bain" % nom)
			var douche: Node = current_scene.get_node("Piece").bain
			_check(douche.eau and douche._mitigeur.monitorable and douche.get_node("GouttesPommeau").emitting, "%s : l'eau est déjà venue, le robinet répond" % nom)
		if nom.ends_with("Entree_Cave"):
			var maison := current_scene.get_node("Piece")
			_check(maison.cave_ouverte and maison.fusible == &"salon", "%s : verrou tiré, fusible sur le salon" % nom)
	tl.preparer_arrivee("res://scenes/levels/jardin.tscn")
	_check(is_equal_approx(Monde.facteur_taille("res://scenes/levels/jardin.tscn"), 1.0 + Monde.GAIN_PAR_MORCEAU),
			"raccourci du jardin : dehors, la taille retrouvée dans la cuisine revient")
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
