extends SceneTree
## Capture d'écran d'une pièce, avec le vrai rendu (pas en headless : il faut
## une fenêtre pour que la lumière soit calculée).
##   godot --path . --resolution 1920x1080 -s res://scripts/debug/capture.gd -- <scène> <sortie.png> [secondes] [--interface]
## <scène>      : chemin res:// ou nom court (« cave » → res://scenes/levels/cave.tscn)
## <sortie>     : chemin du PNG (relatif au projet, ou absolu)
## secondes     : attente avant la capture (fondu d'arrivée, intro), 2 par défaut.
## --interface  : garder l'interface (commandes, HUD) ; masquée par défaut.
## La sauvegarde du monde va dans user://capture.cfg : celle du jeu n'est pas touchée.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("Usage : -- <scène> <sortie.png> [secondes]")
		quit(1)
		return
	var scene := args[0]
	if not scene.begins_with("res://"):
		scene = "res://scenes/levels/%s.tscn" % scene
	var sortie := args[1]
	if not sortie.is_absolute_path():
		sortie = ProjectSettings.globalize_path("res://").path_join(sortie)
	var attente := 2.0
	if args.size() > 2 and args[2].is_valid_float():
		attente = float(args[2])

	if not ResourceLoader.exists(scene):
		printerr("Scène introuvable : ", scene)
		quit(1)
		return
	Monde.chemin = "user://capture.cfg"
	Monde.reinitialiser()
	var niveau := (load(scene) as PackedScene).instantiate()
	root.add_child(niveau)
	current_scene = niveau

	await create_timer(attente).timeout
	if not "--interface" in args:
		_masquer_interface(root)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(sortie.get_base_dir())
	var err := image.save_png(sortie)
	if err != OK:
		printerr("Échec de l'écriture : ", sortie, " (", err, ")")
		quit(1)
		return
	print("CAPTURE: ", sortie, " (", image.get_width(), "x", image.get_height(), ")")
	quit(0)


## Masque les calques d'interface (commandes, HUD, fondus) : seule la pièce reste.
func _masquer_interface(noeud: Node) -> void:
	if noeud is CanvasLayer:
		(noeud as CanvasLayer).visible = false
	for enfant in noeud.get_children():
		_masquer_interface(enfant)
