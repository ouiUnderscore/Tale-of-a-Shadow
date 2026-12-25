extends SceneTree
## L'insomnie : elle ne dort jamais. Elle passe d'une pièce à l'autre en boucle,
## en appuyant sur tout, et surveille ce qui grossit : la mémoire, les objets, les
## nœuds oubliés, le temps de calcul. À lancer quand le PC est libre.
##     godot --headless --fixed-fps 60 --path . -s res://tools/tests/insomnie.gd -- 60
## (minutes ; accepte 0.5)

const SCENES: Array[String] = [
	"res://scenes/levels/chambre.tscn", "res://scenes/prototypes/salon_refonte.tscn",
	"res://scenes/prototypes/cuisine_refonte.tscn", "res://scenes/prototypes/tuyau_refonte.tscn",
	"res://scenes/levels/jardin.tscn",
]
const TOUCHES: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back",
		&"jump", &"transform", &"interact", &"grab", &"etirer", &"possess"]
const IMAGES := 600                 # dix secondes de jeu par pièce

var _tours: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var fin := Time.get_ticks_msec() + int(float(args[0]) * 60000.0)
	Monde.chemin = "user://insomnie.cfg"
	PenseeAVenir.actives = false
	seed(1)
	while Time.get_ticks_msec() < fin or _tours.size() < 3:
		var t := Time.get_ticks_usec()
		for s in SCENES:
			await _une_piece(s)
		_tours.append({
			"mémoire (Mo)": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"objets": Performance.get_monitor(Performance.OBJECT_COUNT),
			"ressources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			"nœuds oubliés": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			"secondes": (Time.get_ticks_usec() - t) / 1e6,
		})
		print("      tour %d : %s" % [_tours.size(), _dit(_tours[-1])])
	_conclure()
	quit()


func _une_piece(chemin: String) -> void:
	Monde.reinitialiser()
	Monde.recuperer(&"etirer", &"etirer")
	var niveau := (load(chemin) as PackedScene).instantiate()
	if &"monde_continu" in niveau:
		niveau.monde_continu = false
	root.add_child(niveau)
	current_scene = niveau
	for i in IMAGES:
		if i % 8 == 0:
			var a := TOUCHES[randi() % TOUCHES.size()]
			if Input.is_action_pressed(a):
				Input.action_release(a)
			else:
				Input.action_press(a)
		await physics_frame
	for a in TOUCHES:
		Input.action_release(a)
	# Le jeu a pu passer de lui-même dans une autre pièce : on ferme tout.
	for n in root.get_children():
		if n.scene_file_path != "":
			n.queue_free()
	for i in 10:
		await physics_frame


## Le premier tour charge tout : on compare le dernier au deuxième.
func _conclure() -> void:
	var a := _tours[1]
	var b := _tours[-1]
	var n := _tours.size() - 2
	var fuites: Array[String] = []
	for k in a:
		var par_tour: float = (b[k] - a[k]) / n
		var seuil: float = {"mémoire (Mo)": 0.5, "objets": 20.0, "ressources": 5.0, "nœuds oubliés": 0.5, "secondes": a["secondes"] * 0.05}[k]
		if par_tour > seuil:
			fuites.append("%s : +%.1f par tour" % [k, par_tour])
	for f in fuites:
		print("CASSE ça grossit, ", f)
	print("INSOMNIE : %d tours, %s" % [_tours.size(), "rien ne grossit" if fuites.is_empty() else "%d chose(s) qui grossissent" % fuites.size()])


func _dit(t: Dictionary) -> String:
	var r: Array[String] = []
	for k in t:
		r.append("%s %.1f" % [k, t[k]])
	return ", ".join(r)
