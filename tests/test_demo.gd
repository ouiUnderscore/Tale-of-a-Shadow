extends SceneTree
## La traversée complète de la démo, pièce après pièce, dans l'ordre du jeu
## (A_FAIRE.md, « La démo ») : chambre, palier, salon (fausse piste), palier,
## salle de bain, canalisations, cuisine, cave, cuisine, salon, hall, jardin.
##
## Chaque pièce a déjà sa suite, qui joue sa solution. Celle-ci vérifie les
## raccords : on arrive par l'entrée prévue, avec l'état du monde qu'aurait le
## joueur (pouvoirs, fusible, ce qu'il a ouvert) ; l'ombre est posée sur
## l'entrée, y survit sans bouger, les cinématiques se jouent une seule fois ;
## et la sortie qu'on prend ensuite existe et mène bien à la pièce suivante,
## dont l'entrée existe.
##
##     godot --headless --path . -s res://tests/test_demo.gd
## Avec un dossier, une capture à chaque arrivée (sans --headless) :
##     godot --path . -s res://tests/test_demo.gd -- <dossier>

const L := "res://scenes/levels/"

## Les étapes : la pièce, l'entrée par laquelle on y arrive, ce que le joueur
## a fait juste avant d'y entrer (`avant`), et la sortie qu'il prend ensuite
## (pièce et entrée suivantes).
const ETAPES := [
	{"piece": "chambre", "entree": "", "vers": "hall", "par": "Entree_Chambre"},
	{"piece": "hall", "entree": "Entree_Chambre", "vers": "salon", "par": "Entree_Hall", "cinematique": "CinematiquePalier"},
	{"piece": "salon", "entree": "Entree_Hall", "vers": "hall", "par": "Entree_Salon", "cinematique": "arche"},
	{"piece": "hall", "entree": "Entree_Salon", "vers": "salle_de_bain", "par": "Entree_Palier"},
	{"piece": "salle_de_bain", "entree": "Entree_Palier", "vers": "descente", "par": "Entree_Bonde"},
	# La descente par la bonde : une cinématique en vue subjective, sans ombre
	# à jouer (22/12, à la place du niveau des canalisations).
	{"piece": "descente", "entree": "Entree_Bonde", "vers": "cuisine", "par": "Entree_Evier", "avant": "douche",
		"cinematique_seule": true},
	{"piece": "cuisine", "entree": "Entree_Evier", "vers": "cave", "par": "Entree_Cuisine", "cinematique": "CinematiqueRobinet"},
	{"piece": "cave", "entree": "Entree_Cuisine", "vers": "cuisine", "par": "Entree_Cave", "avant": "etirer"},
	# Le seul raccord qu'aucune suite ne joue : de la porte de la cave à
	# l'arche, à travers la cuisine éteinte (on y marche pour de bon).
	{"piece": "cuisine", "entree": "Entree_Cave", "vers": "salon", "par": "Entree_Cuisine", "avant": "fusible",
		"chemin": [Vector3(3.0, 0.0, -0.5), Vector3(0.6, 0.0, -0.85), Vector3(-0.5, 0.0, -0.85)]},
	{"piece": "salon", "entree": "Entree_Cuisine", "vers": "hall", "par": "Entree_Salon"},
	# La lampe de secours brille : un plan la montre, avec ses prises (23/12).
	{"piece": "hall", "entree": "Entree_Salon", "vers": "jardin", "par": "Entree_Hall", "cinematique": "lampe"},
	{"piece": "jardin", "entree": "Entree_Hall", "vers": "foret", "par": "Entree_Jardin"},
]

var _failures := 0
var _dossier := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dossier = args[0]
		DirAccess.make_dir_recursive_absolute(_dossier)
	Monde.chemin = "user://test_demo.cfg"
	Monde.reinitialiser()
	var precedente := ""
	var vues := {}
	for k in ETAPES.size():
		var e: Dictionary = ETAPES[k]
		var scene: String = L + e["piece"] + ".tscn"
		var nom := "%d. %s" % [k + 1, e["piece"] + ("" if e["entree"] == "" else " par " + e["entree"])]
		print("--- ", nom)
		_avant(String(e.get("avant", "")))
		if e["entree"] != "":
			Monde.passer(precedente, scene, StringName(e["entree"]))
		var niveau := (load(scene) as PackedScene).instantiate()
		var piece := niveau.get_node_or_null("Piece")
		if piece and &"eclairs_actifs" in piece:
			piece.set(&"eclairs_actifs", false)
		root.add_child(niveau)
		current_scene = niveau
		await _frames(3)
		if e.get("cinematique_seule", false):
			var c: Dictionary = (niveau.get_script() as GDScript).get_script_constant_map()
			_check(c.get("SUIVANTE") == L + e["vers"] + ".tscn" and c.get("ENTREE") == StringName(e["par"]),
					"%s : la descente mène à %s, %s" % [nom, e["vers"], e["par"]])
			_check(root.get_viewport().get_camera_3d() != null and niveau.is_processing(),
					"%s : la vue subjective joue" % nom)
			# Elle s'arrête d'elle-même : on ne laisse pas la scène changer.
			niveau.set_process(false)
			precedente = scene
			niveau.queue_free()
			await _frames(3)
			continue
		var ombre := niveau.get_node("Shadow") as ShadowController
		var morte := [false]
		ombre.died.connect(func(): morte[0] = true)

		# Posée sur l'entrée prévue.
		if e["entree"] != "":
			var repere := niveau.find_child(String(e["entree"]), true, false) as Node3D
			_check(repere != null, "%s : l'entrée existe" % nom)
			if repere:
				var d := ombre.global_position - repere.global_position
				_check(Vector2(d.x, d.z).length() < 0.15, "%s : l'ombre arrive sur l'entrée (écart %.2f m)" % [nom, Vector2(d.x, d.z).length()])

		# Les cinématiques : une seule fois, la première arrivée.
		var vu_cin := false
		var ink0 := ombre.ink
		for i in 900:
			await physics_frame
			vu_cin = vu_cin or niveau.find_child("Cinematique*", true, false) != null
			if i > 90 and not ombre.is_in_action() and niveau.find_child("Cinematique*", true, false) == null:
				break
		var cin := String(e.get("cinematique", ""))
		if cin != "":
			var deja: bool = vues.get(cin, false)
			_check(vu_cin != deja, "%s : %s" % [nom, "cinématique jouée une fois" if not deja else "pas de cinématique la seconde fois"])
			vues[cin] = true
		elif e["piece"] in ["hall", "cuisine"]:
			_check(not vu_cin, "%s : pas de cinématique rejouée" % nom)

		# Elle survit sans bouger : l'arrivée est un abri.
		ink0 = minf(ink0, ombre.ink)
		await _frames(180)
		_check(not morte[0] and not ombre.is_dead, "%s : on survit à l'arrivée" % nom)
		_check(ombre.ink >= ink0 - 0.02,
				"%s : l'arrivée est à l'abri (encre %.2f → %.2f, lumière %.3f)" % [nom, ink0, ombre.ink, ombre.light_level])
		_check(not ombre.is_in_action(), "%s : on reprend la main" % nom)

		if _dossier != "":
			await process_frame
			root.get_viewport().get_texture().get_image().save_png(_dossier.path_join("%02d_%s.png" % [k + 1, e["piece"]]))

		# La sortie suivante.
		var vers: String = L + e["vers"] + ".tscn"
		var par := StringName(e["par"])
		if e.has("chemin"):
			var sortie: ExitZone = null
			for z in niveau.find_children("*", "ExitZone", true, false):
				if (z as ExitZone).scene_suivante == vers and (z as ExitZone).entree_suivante == par:
					sortie = z
			for c in e["chemin"]:
				await _aller(niveau, ombre, c, 400, morte, sortie)
			_check(sortie != null and sortie.done and not morte[0],
					"%s : on va jusqu'à la sortie vers %s sans mourir (%s, encre %.2f)"
					% [nom, e["vers"], ombre.global_position.snapped(Vector3.ONE * 0.01), ombre.ink])
			# La pièce passe ensuite à la suivante (fondu) : on ne l'attend pas.
			ombre.set_physics_process(false)
		if e["piece"] == "chambre":
			var constantes: Dictionary = (load("res://scripts/levels/chambre.gd") as GDScript).get_script_constant_map()
			_check(constantes.get("SUITE") == vers and constantes.get("ENTREE_SUITE") == par,
					"%s : la sortie mène à %s, %s" % [nom, e["vers"], par])
		else:
			var trouvee := false
			for z in niveau.find_children("*", "ExitZone", true, false):
				if (z as ExitZone).scene_suivante == vers and (z as ExitZone).entree_suivante == par:
					trouvee = true
			_check(trouvee, "%s : une sortie mène à %s, %s" % [nom, e["vers"], par])
		if ResourceLoader.exists(vers):
			var suivante := (load(vers) as PackedScene).instantiate()
			# La descente n'a pas de points d'entrée : c'est un film.
			if e["vers"] != "descente":
				_check(suivante.find_child(String(par), true, false) != null, "%s : %s existe dans %s" % [nom, par, e["vers"]])
			suivante.free()
		else:
			_check(e["vers"] == "foret", "%s : seule la forêt manque (fin de la démo)" % nom)

		precedente = scene
		if is_instance_valid(niveau):
			niveau.queue_free()
		await _frames(3)

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


## Ce que le joueur a fait juste avant d'entrer : l'eau chaude ouverte dans
## la salle de bain, la goutte « s'étirer » prise dans la cuisine, le fusible
## posé sur le salon dans la cave.
func _avant(quoi: String) -> void:
	match quoi:
		"douche":
			Monde.noter("bain/douche", true)
		"etirer":
			Monde.recuperer(&"goutte_hotte", &"etirer")
		"fusible":
			Monde.poser_fusible(&"salon")


## Pousse le stick vers `cible` (selon la caméra) jusqu'à y être.
func _aller(niveau: Node, ombre: ShadowController, cible: Vector3, n: int, morte: Array, sortie: ExitZone) -> void:
	var cam := niveau.get_viewport().get_camera_3d()
	var droite := cam.global_basis.x
	var avant := -cam.global_basis.z
	droite.y = 0.0
	avant.y = 0.0
	var actions := [&"move_right", &"move_left", &"move_back", &"move_forward"]
	for i in n:
		var d := cible - ombre.global_position
		d.y = 0.0
		if d.length() < 0.06 or morte[0] or (sortie and sortie.done):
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


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
