extends SceneTree
## Le chronomètre : ce que coûte chaque endroit du jeu. À lancer avant et après une
## amélioration de vitesse, pour savoir si elle sert à quelque chose.
##     bash tools/tests/mesure_vitesse.sh maison        (ou chambre, cuisine, jardin)
##
## Sans fenêtre, il mesure le code : la durée d'une image (une image de jeu et un pas
## de physique, sans attendre l'écran), puis ce que prend chaque script, et une mesure
## du capteur de lumière. Avec une fenêtre, il compte ce que la carte doit dessiner et
## la mémoire vidéo, en qualité « Haut » comme tous les outils. Le temps de la carte n'a
## de sens que sur la vraie carte.
##
## Avec `carte`, il cherche où part ce temps : il retire un effet à la fois, en qualité
## « Moyen », et dit ce que chacun coûte.

const BelleMere := preload("res://tools/tests/belle_mere.gd")
const CHAMBRE := "res://scenes/levels/chambre.tscn"
## La belle-mère ne va pas dans la chambre : sur le tapis, et derrière le coffre.
const VUES_CHAMBRE := {"tapis": Vector3(2.7, 0.02, -2.3), "coffre": Vector3(1.48, 0.02, -3.3)}
## Images mesurées à l'arrêt, puis en marchant.
const IMAGES := 480
## Appels de chaque script, et du capteur.
const APPELS := 60
const MESURES := 2000
const UNE_IMAGE := 1.0 / 60.0
## En dessous, un script ne compte pas (µs).
const NEGLIGEABLE := 5.0

var niveau: Node
var ombre: ShadowController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var nom := OS.get_cmdline_user_args()[0]
	var fenetre := DisplayServer.get_name() != "headless"
	seed(7)
	Monde.chemin = "user://mesure.cfg"
	Monde.reinitialiser()
	if nom != "chambre":
		Monde.recuperer(&"etirer", &"etirer")
	Monde.noter("cave/palier_vu", true)
	Monde.noter("jardin/vu", true)
	PenseeAVenir.actives = false
	if fenetre:
		root.set_disable_3d(true)          # la carte ne dessine que ce qu'on compte
	niveau = (load(CHAMBRE if nom == "chambre" else BelleMere.SCENES[nom]) as PackedScene).instantiate()
	niveau.monde_continu = false
	if nom == "chambre":
		niveau.intro_active = false
	root.add_child(niveau)
	current_scene = niveau
	await _images(30)
	ombre = niveau.get_node("Shadow")
	var piece := niveau.get_node_or_null("Piece")
	if nom == "maison":
		for v in [&"_plan_perron_vu", &"fuite_venue", &"_plan_vu", &"_plan_ampoule_vu", &"_plan_courant_vu"]:
			piece.set(v, true)
	await _attendre()
	ombre.invincible = true
	var vues: Dictionary = VUES_CHAMBRE if nom == "chambre" else BelleMere.VUES[nom]
	var seule := OS.get_cmdline_user_args().slice(1)          # un seul endroit, si on le nomme
	var detail := "carte" in seule
	seule.erase("carte")
	if detail:
		GraphicsConfig._charge = true
		GraphicsConfig._prendre(GraphicsConfig.Qualite.MOYEN)
		GraphicsConfig.appliquer(self, niveau)
	for vue: String in vues:
		if not seule.is_empty() and vue not in seule:
			continue
		var p: Variant = vues[vue]
		ombre.global_position = p if p is Vector3 else piece.to_global(piece._m(p.x, p.y))
		ombre.velocity = Vector3.ZERO
		await _images(60)
		await _attendre()
		print("MESURE %s, %s" % [nom, vue])
		if detail:
			await _detail()
		elif fenetre:
			await _affichage()
		else:
			await _code()
	quit()


# --- Le code (sans fenêtre) ------------------------------------------------------------

func _code() -> void:
	_dire("une image, à l'arrêt", await _chronometrer(false))
	_dire("une image, en marchant", await _chronometrer(true))
	await physics_frame
	var capteur := ombre.get_node("LightSensor") as LightSensor
	var la := ombre.global_position
	var t := Time.get_ticks_usec()
	for i in MESURES:
		capteur.measure_at(la)
	print("      capteur de lumière : %.1f µs par mesure, %d lampes" % [
			float(Time.get_ticks_usec() - t) / MESURES, get_nodes_in_group(LightSensor.LIGHT_GROUP).size()])
	await _scripts()


## Les durées de chaque image (µs), triées.
func _chronometrer(marche: bool) -> PackedFloat64Array:
	var durees := PackedFloat64Array()
	var touches: Array[StringName] = [&"move_left", &"move_right"]
	await physics_frame
	var avant := Time.get_ticks_usec()
	for i in IMAGES:
		if marche and i % 40 == 0:         # un pas d'un côté, un pas de l'autre : elle reste là
			Input.action_release(touches[(i / 40 + 1) % 2])
			Input.action_press(touches[(i / 40) % 2])
		await physics_frame
		var ici := Time.get_ticks_usec()
		durees.append(ici - avant)
		avant = ici
	for a in touches:
		Input.action_release(a)
	durees.sort()
	return durees


func _dire(quoi: String, d: PackedFloat64Array) -> void:
	print("      %s : %.2f ms d'habitude, %.2f ms une fois sur vingt" % [
			quoi, d[d.size() / 2] / 1000.0, d[d.size() * 95 / 100] / 1000.0])


## Les scripts les plus chers, appelés un par un comme le ferait une image.
func _scripts() -> void:
	var cout := {}
	for n in root.find_children("*", "", true, false):
		if not is_instance_valid(n) or n.get_script() == null or not n.can_process():
			continue
		for f in [[&"_process", n.is_processing()], [&"_physics_process", n.is_physics_processing()]]:
			if not f[1] or not n.has_method(f[0]):
				continue
			await physics_frame
			if not is_instance_valid(n):
				break
			var t := Time.get_ticks_usec()
			for i in APPELS:
				n.call(f[0], UNE_IMAGE)
			var cle := "%s %s" % [(n.get_script() as Script).resource_path.get_file(), f[0]]
			cout[cle] = cout.get(cle, 0.0) + float(Time.get_ticks_usec() - t) / APPELS
	var noms := cout.keys()
	noms.sort_custom(func(a: String, b: String) -> bool: return cout[a] > cout[b])
	var total := 0.0
	for c in cout.values():
		total += c
	print("      tous les scripts : %.0f µs, dont" % total)
	for c in noms.slice(0, 6):
		if cout[c] > NEGLIGEABLE:
			print("        %5.0f µs  %s" % [cout[c], c])


# --- L'affichage (avec une fenêtre) ----------------------------------------------------

func _affichage() -> void:
	var vue := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vue, true)
	root.set_disable_3d(false)
	# Une ombre portée ne se redessine que si quelque chose bouge dans sa lampe : après
	# la première image, il ne devrait presque rien rester.
	var ombres: Array[String] = []
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
		ombres.append(str(_compte(vue, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)))
	print("      vu par la caméra : %d objets, %d milliers de triangles" % [
			_compte(vue, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
			_compte(vue, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
	print("      redessinés pour les ombres portées, sur quatre images : %s objets" % ", ".join(ombres))
	print("      mémoire vidéo : %.0f Mo, dont %.0f de textures" % [
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	print("      temps de la carte : %.1f ms (%s)" % [
			RenderingServer.viewport_get_measured_render_time_gpu(vue), RenderingServer.get_video_adapter_name()])
	root.set_disable_3d(true)


## Ce que coûte chaque effet : le temps de la carte avec tout, puis sans lui. Deux tours,
## pour voir si les chiffres se tiennent.
func _detail() -> void:
	var vue := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vue, true)
	root.set_disable_3d(false)
	var env := (niveau.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var lampes := niveau.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree())
	var ombrees := lampes.filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	var reflets := lampes.filter(func(l: Light3D) -> bool: return not l.is_in_group(LightSensor.LIGHT_GROUP))
	var regler := func(objets: Array, quoi: StringName, valeur: Variant) -> void:
		for o: Object in objets:
			o.set(quoi, valeur)
	var brume := env.volumetric_fog_enabled
	var halo := env.glow_enabled
	var lissage := root.msaa_3d
	var finesse := root.scaling_3d_scale
	var effets := {
		"les ombres portées": func(oui: bool) -> void: regler.call(ombrees, &"shadow_enabled", oui),
		"la brume": func(oui: bool) -> void: env.volumetric_fog_enabled = brume and oui,
		"le halo": func(oui: bool) -> void: env.glow_enabled = halo and oui,
		"le lissage des bords": func(oui: bool) -> void: root.msaa_3d = lissage if oui else Viewport.MSAA_DISABLED,
		"les reflets d'appoint": func(oui: bool) -> void: regler.call(reflets, &"visible", oui),
		"un tiers de la finesse": func(oui: bool) -> void: root.scaling_3d_scale = finesse if oui else finesse * 0.667,
	}
	print("      %s, %d × %d, finesse %.2f" % [RenderingServer.get_video_adapter_name(), root.size.x, root.size.y, finesse])
	var lente := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU
	await _temps_carte(vue, lente)          # à blanc : les premières images chargent encore
	for tour in 1 if lente else 2:
		var touts := PackedFloat64Array()
		var lignes: Array[String] = []
		for nom: String in effets:
			var tout := await _temps_carte(vue, lente)
			touts.append(tout)
			effets[nom].call(false)
			lignes.append("        %5.1f ms  %s" % [tout - await _temps_carte(vue, lente), nom])
			effets[nom].call(true)
		touts.sort()
		print("      tour %d, avec tout : %.1f ms (de %.1f à %.1f), dont" % [tour + 1, touts[touts.size() / 2], touts[0], touts[-1]])
		for l in lignes:
			print(l)
	root.set_disable_3d(true)


## Le temps de la carte d'habitude (ms), une fois l'image installée.
func _temps_carte(vue: RID, lente: bool) -> float:
	var d := PackedFloat64Array()
	for i in 4 if lente else 36:
		await process_frame
		await RenderingServer.frame_post_draw
		if i >= (1 if lente else 10):
			d.append(RenderingServer.viewport_get_measured_render_time_gpu(vue))
	d.sort()
	return d[d.size() / 2]


func _compte(vue: RID, quoi: RenderingServer.ViewportRenderInfoType, info: RenderingServer.ViewportRenderInfo) -> int:
	return RenderingServer.viewport_get_render_info(vue, quoi, info)


# --- Outils ----------------------------------------------------------------------------

func _attendre() -> void:
	for i in 1200:
		if not ombre.is_in_action():
			return
		await _images(1)


func _images(n: int) -> void:
	for i in n:
		await physics_frame
