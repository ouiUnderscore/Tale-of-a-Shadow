extends SceneTree
## La belle-mère : elle remarque tout ce qui a changé. Elle photographie chaque
## pièce depuis ses caméras, toujours au même instant ; belle_mere.py compare aux
## photos de référence.
##     bash tools/tests/belle_mere.sh maison         (ou cuisine, jardin)
## Il faut une fenêtre pour avoir la lumière : petite, hors de l'écran.

const SCENES := {
	"maison": "res://scenes/prototypes/salon_refonte.tscn",
	"cuisine": "res://scenes/prototypes/cuisine_refonte.tscn",
	"jardin": "res://scenes/levels/jardin.tscn",
}
## Où poser l'ombre : la caméra de l'endroit vient d'elle-même.
const VUES := {
	"maison": {
		"hall": Vector3(4.9, 0.01, -5.2), "etage": Vector3(0.6, 2.83, -5.4), "salon": Vector3(-2.75, 0.01, -2.75),
		"palier_cave": Vector3(6.12, 0.01, -5.6), "cave": Vector3(8.5, -2.37, -5.4), "bain": Vector3(7.2, 2.83, -4.4),
	},
	"cuisine": {"porte": Vector2(8.85, 5.42), "milieu": Vector2(7.35, 3.3), "fond": Vector2(9.6, 2.6)},
	"jardin": {"perron": Vector3(6.75, 0.01, -0.4), "allee": Vector3(6.45, 0.01, -7.0), "fond": Vector3(3.0, 0.01, -11.6)},
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var nom := args[0]
	seed(7)
	Monde.chemin = "user://belle_mere.cfg"
	Monde.reinitialiser()
	Monde.recuperer(&"etirer", &"etirer")
	Monde.noter("cave/palier_vu", true)
	Monde.noter("jardin/vu", true)
	PenseeAVenir.actives = false
	var niveau := (load(SCENES[nom]) as PackedScene).instantiate()
	niveau.monde_continu = false
	root.add_child(niveau)
	current_scene = niveau
	await _images(30)
	var piece := niveau.get_node("Piece")
	var ombre: ShadowController = niveau.get_node("Shadow")
	if nom == "maison":
		for v in [&"_plan_perron_vu", &"fuite_venue", &"_plan_vu", &"_plan_ampoule_vu", &"_plan_courant_vu"]:
			piece.set(v, true)
	for i in 1200:
		if not ombre.is_in_action():
			break
		await _images(1)
	ombre.invincible = true
	for vue in VUES[nom]:
		var p: Variant = VUES[nom][vue]
		ombre.global_position = p if p is Vector3 else piece.to_global(piece._m(p.x, p.y))
		ombre.velocity = Vector3.ZERO
		await _images(60)
		if ombre.is_in_action():        # le plan d'arrivée d'une pièce : après lui
			for i in 1200:
				if not ombre.is_in_action():
					break
				await _images(1)
			await _images(60)
		if nom == "maison":
			piece._temps = piece.film_noir + 0.1
			await _images(2)
		# Les gouttes et la poussière tombent au hasard : pas de photo d'elles.
		for g in niveau.find_children("*", "GPUParticles3D", true, false) + niveau.find_children("*", "CPUParticles3D", true, false):
			g.visible = false
		for n in root.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		Engine.time_scale = 0.0
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [args[1], nom, vue])
		print("      photo ", vue)
		Engine.time_scale = 1.0
	quit()


func _images(n: int) -> void:
	for i in n:
		await physics_frame
