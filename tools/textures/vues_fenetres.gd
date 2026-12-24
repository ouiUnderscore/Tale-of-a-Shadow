extends SceneTree
## Photographie le vrai jardin (scenes/levels/jardin.tscn) pour ce qu'on voit par
## les fenêtres de la maison : des plans séparés, que shaders/vue_fenetre.gdshader
## fait glisser l'un devant l'autre. Avec une fenêtre (pas --headless), hors écran :
##   godot --path . --audio-driver Dummy --position -6000,-6000 --resolution 320x180 -s res://tools/textures/vues_fenetres.gd
## L'œil est dans la pièce, à `recul` m de la vitre ; chaque plan est une tranche
## du jardin (de, à, profondeur dans le shader, en m depuis la vitre, puis
## l'exposition), coupée par la caméra. Le cadre du plan, à sa
## profondeur d, fait MARGE × (recul + d) / recul fois la vitre : c'est l'`etendue`
## à donner au shader (elle est affichée).
const MARGE := 2.2
const VUES := {
	&"baie": {vitre = Vector3(2.4, 1.35, 0.0), taille = Vector2(2.9, 1.8), oeil = Vector3(0.0, 0.75, 6.0), largeur = 1280,
		lanterne = Vector3(0.95, 0.6, -1.0), dossier = "res://assets/levels/salon_refonte/",
		plans = {loin = [13.0, 60.0, 14.0, 3.0], milieu = [0.3, 12.5, 6.0, 0.8]}},
	# Du palier, la caméra du jeu est à 8 m : l'œil d'ici, plus près, fait tenir
	# dans la vitre la clôture et le ciel (`recul_jeu` rend sa taille au plan). Le
	# ciel n'est pas photographié : il tourne (salon_refonte.gd, _ciel_du_palier).
	&"palier": {vitre = Vector3(6.05, 4.15, 0.0), taille = Vector2(1.4, 1.7), oeil = Vector3(0.0, 0.05, 4.0), largeur = 900,
		recul_jeu = 8.0, dossier = "res://assets/levels/hall_refonte/",
		plans = {foret = [13.0, 24.0, 14.0, 3.0], jardin = [1.2, 12.5, 10.0, 0.8]}},
}

var _jardin: Node


func _initialize() -> void:
	_tout.call_deferred()


func _tout() -> void:
	Monde.chemin = "user://vues_fenetres.cfg"
	Monde.reinitialiser()
	Monde.noter("jardin/vu", true)
	_jardin = (load("res://scenes/levels/jardin.tscn") as PackedScene).instantiate()
	root.add_child(_jardin)
	for i in 20:
		await process_frame
	var piece := _jardin.get_node("Piece")
	piece.call(&"finir")
	_jardin.process_mode = Node.PROCESS_MODE_DISABLED
	(_jardin.get_node("Shadow") as Node3D).visible = false
	for n in _jardin.find_children("*", "GPUParticles3D", true, false) + _jardin.find_children("*", "Light3D", true, false):
		(n as Node3D).visible = false
	for nom in VUES:
		await _vue(nom, VUES[nom])
	quit()


func _vue(nom: StringName, v: Dictionary) -> void:
	var cadre: Vector2 = v.taille * MARGE
	var sv := SubViewport.new()
	sv.size = Vector2i(v.largeur, roundi(v.largeur * cadre.y / cadre.x))
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	# La lune derrière la forêt : elle ourle les choses, le reste est bleu nuit.
	var lune := DirectionalLight3D.new()
	lune.light_color = Color(0.62, 0.7, 1.0)
	lune.light_energy = 0.5
	lune.shadow_enabled = true
	root.add_child(lune)
	lune.look_at_from_position(Vector3(6, 12, -20), Vector3(0, 0, -4))
	var lampe := OmniLight3D.new()
	lampe.light_color = Color(1.0, 0.76, 0.45)
	lampe.light_energy = 5.0
	lampe.omni_range = 9.0
	lampe.shadow_enabled = true
	root.add_child(lampe)
	if v.has("lanterne"):
		lampe.global_position = v.vitre + v.lanterne
	var cam := Camera3D.new()
	sv.add_child(cam)
	cam.global_position = v.vitre + v.oeil
	var recul: float = v.oeil.z
	for plan in v.plans:
		var p: Array = v.plans[plan]
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.36, 0.46, 0.75)
		env.ambient_light_energy = 0.55
		env.tonemap_exposure = p[3]
		cam.environment = env
		var pres := recul + float(p[0])
		# Le cadre est celui de la vitre, vu de l'œil, ramené au plan proche.
		var k := pres / recul
		cam.set_frustum(cadre.y * k, Vector2(-v.oeil.x, -v.oeil.y) * k, pres, recul + float(p[1]))
		for allumee in ([true, false] if plan == &"milieu" else [false]):
			lampe.visible = allumee
			lune.light_energy = 0.5 if plan in [&"milieu", &"jardin"] else 0.2
			env.background_color = Color.BLACK
			var im := await _photo(sv)
			var suite := "" if plan != &"milieu" else ("_allumee" if allumee else "_eteinte")
			if plan == &"loin":
				im.convert(Image.FORMAT_RGB8)
			else:
				env.background_color = Color.WHITE
				env.background_energy_multiplier = 1.0 / float(p[3])      # blanc pur, une fois exposé
				im = _detourer(im, await _photo(sv))
				env.background_energy_multiplier = 1.0
			var chemin: String = "%svue_%s_%s%s_1k.png" % [v.dossier, nom, plan, suite]
			im.save_png(chemin)
			print("L ", chemin, "  etendue ", snappedf(MARGE * (v.get("recul_jeu", recul) + p[2]) / v.get("recul_jeu", recul), 0.001), "  profondeur ", p[2])
	sv.queue_free()
	lune.queue_free()
	lampe.queue_free()


func _photo(sv: SubViewport) -> Image:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	return sv.get_texture().get_image()


## L'alpha, par différence : ce qui change entre fond noir et fond blanc est vide.
func _detourer(noir: Image, blanc: Image) -> Image:
	var im := Image.create(noir.get_width(), noir.get_height(), false, Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var n := noir.get_pixel(x, y).srgb_to_linear()
			var a := clampf(1.0 - (blanc.get_pixel(x, y).srgb_to_linear().g - n.g), 0.0, 1.0)
			if a > 0.02:
				var c := Color(n.r / a, n.g / a, n.b / a).linear_to_srgb()
				im.set_pixel(x, y, Color(c.r, c.g, c.b, a))
			else:
				im.set_pixel(x, y, Color(0.1, 0.12, 0.2, 0.0))      # la teinte des bords, une fois réduite
	return im
