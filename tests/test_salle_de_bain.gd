extends SceneTree
## Test de la salle de bain (décor Blender `salle_de_bain.glb`,
## tools/blender/salle_de_bain.py), sans fenêtre :
##   godot --headless --path . -s res://tests/test_salle_de_bain.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, porte du palier) à 4 (mur
## droit), l'alcôve du lavabo de x = 4 à 5,2 (z -1,3 à -2,4) ; z = 0 (côté
## caméra) à -3,2 (mur du fond) ; sol à y = 0. Conception :
## docs/maison_tutoriel.md (« Salle de bain : la buée »).

const BAIN := "res://scenes/levels/salle_de_bain.tscn"
## L'entrée de l'alcôve, où tombe le reflet (z de la pièce).
const ALCOVE_Z := Vector2(-1.35, -2.35)

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _capteur: LightSensor
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_salle_de_bain.cfg"
	Monde.reinitialiser()
	# Le plan d'entrée (le miroir, la vapeur) est vu par test_demo.
	Monde.noter("bain/plan_entree", true)
	Monde.passer("res://scenes/levels/hall.tscn", BAIN, &"Entree_Palier")
	_niveau = (load(BAIN) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)

	for nom in ["OBJ_Porte_Palier", "OBJ_Rideau", "OBJ_Miroir", "OBJ_Mitigeur", "OBJ_Bonde",
			"SET_Baignoire", "SET_Meuble_Lavabo", "SET_Plan_Lavabo", "SET_Marchepied", "SET_Tiroir_Ouvert",
			"SET_Velux_Vitre", "LUM_Lune", "LUM_Reflet_Miroir", "LUM_Renvoi_Piece"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est dans le décor" % nom)

	# --- L'arrivée : sous la porte du palier, dans la pénombre ---
	var entree := _niveau.find_child("Entree_Palier", true, false) as Node3D
	_check(entree != null and _ombre.global_position.distance_to(entree.global_position) < 0.1,
			"on arrive sous la porte du palier (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	await _frames(60)
	_check(not _morte and not _ombre.is_lit, "à l'arrivée, l'ombre est dans la pénombre (%.3f)" % _ombre.light_level)
	var cam := _niveau.get_viewport().get_camera_3d()
	_check(cam != null and cam.name == &"CamBain", "à l'arrivée, la caméra de la pièce")

	# --- La lumière ---
	var lune := _niveau.find_child("LUM_Lune", true, false) as Light3D
	var reflet := _niveau.find_child("LUM_Reflet_Miroir", true, false) as Light3D
	_check(lune.is_in_group(&"shadow_light") and reflet.is_in_group(&"shadow_light"),
			"la lune et son reflet sont des lumières du jeu")
	# Le reflet ferme toute l'entrée de l'alcôve : pour chaque passage, une
	# bande qui brûle.
	var trou := 0.0
	var z := ALCOVE_Z.x
	while z >= ALCOVE_Z.y:
		var l := 0.0
		for i in 12:
			l = maxf(l, _capteur.measure_at(Vector3(3.0 + i * 0.1, 0.0, z)))
		trou = l if z == ALCOVE_Z.x else minf(trou, l)
		z -= 0.05
	_check(trou > _ombre.lumiere_reference,
			"le reflet du miroir ferme l'entrée de l'alcôve (au moins %.2f sur chaque passage)" % trou)
	# Largeur de la bande au milieu : plus qu'un saut.
	var large := 0
	for i in 30:
		if _capteur.measure_at(Vector3(2.8 + i * 0.05, 0.0, -1.85)) > _ombre.seuil_brulure:
			large += 1
	_check(large * 0.05 >= 0.7, "la bande du reflet est large (%.2f m)" % (large * 0.05))
	# Ailleurs, la pénombre : ni brûlure, ni noir total (sauf la baignoire).
	var l_max := 0.0
	var l_min := 1.0
	for j in 12:
		for i in 14:
			var p := Vector3(0.15 + i * 0.2, 0.0, -0.15 - j * 0.2)
			if (p.x < 1.9 and p.z < -2.4) or _sol_sous(p + Vector3.UP * 2.0) > 0.05:
				continue                  # la baignoire ; sous un meuble
			var l := _capteur.measure_at(p)
			l_max = maxf(l_max, l)
			l_min = minf(l_min, l)
	_check(l_max < _ombre.seuil_brulure, "hors de la bande, la pièce ne brûle pas (%.3f au plus)" % l_max)
	# (Le rebord, au bord avant : juste sous le rideau commence le noir.)
	for p in [Vector3(0.22, 0.2, -2.18), Vector3(0.22, 0.4, -2.36), Vector3(0.22, 0.55, -2.455),
			Vector3(1.2, 0.55, -2.455), Vector3(4.28, 0.2, -1.85), Vector3(4.53, 0.4, -1.85), Vector3(4.7, 0.6, -1.85)]:
		l_min = minf(l_min, _capteur.measure_at(p))      # les marches, le rebord
	_check(l_min >= _ombre.seuil_ombre_totale, "hors de la baignoire, pas de noir total (%.3f au moins)" % l_min)
	# Dans la baignoire, derrière le rideau : le noir total.
	var l_bain := 0.0
	for j in 3:
		for i in 7:
			l_bain = maxf(l_bain, _capteur.measure_at(Vector3(0.15 + i * 0.22, 0.2, -2.55 - j * 0.25)))
	_check(l_bain < _ombre.seuil_ombre_totale, "dans la baignoire, le noir total (%.3f au plus)" % l_bain)
	# Le pied du meuble, la bonde : à l'ombre du plan.
	var l_pied := maxf(_capteur.measure_at(Vector3(4.52, 0.4, -1.85)), _capteur.measure_at(Vector3(4.96, 0.68, -1.85)))
	_check(l_pied < _ombre.seuil_brulure, "le haut du marchepied et la bonde sont à l'ombre du plan (%.3f)" % l_pied)

	# --- Les hauteurs du chemin : un saut de flaque (0,2) à chaque fois ---
	for h in [["la marche du bain, en bas", Vector3(0.22, 1.5, -2.18), 0.2],
			["la marche du bain, en haut", Vector3(0.22, 1.5, -2.36), 0.4],
			["le rebord de la baignoire", Vector3(0.22, 1.5, -2.485), 0.55],
			["le fond de la baignoire", Vector3(0.9, 1.5, -2.83), 0.2],
			["le marchepied, en bas", Vector3(4.28, 1.5, -1.85), 0.2],
			["le marchepied, en haut", Vector3(4.53, 1.5, -1.85), 0.4],
			["le tiroir ouvert", Vector3(4.7, 1.5, -1.85), 0.6],
			["le plan du lavabo", Vector3(4.79, 1.5, -1.85), 0.8],
			["le fond de la vasque", Vector3(4.96, 1.5, -1.85), 0.68]]:
		var y := _sol_sous(h[1])
		_check(absf(y - h[2]) < 0.03, "%s est à %.2f (%.3f)" % [h[0], h[2], y])
	# Le rideau : on le traverse, mais il fait de l'ombre.
	var rideau := _niveau.find_child("OBJ_Rideau", true, false)
	var corps := rideau.find_child("Collision", true, false) as StaticBody3D if rideau else null
	_check(corps != null and corps.collision_layer & Piece.PHYS_OCCULTEUR != 0 and corps.collision_layer & Piece.PHYS_MONDE == 0,
			"le rideau arrête la lumière, pas l'ombre")

	# --- La caméra de l'alcôve ---
	await _poser(Vector3(4.5, 0.0, -1.6))
	await _frames(10)
	cam = _niveau.get_viewport().get_camera_3d()
	_check(cam != null and cam.name == &"CamAlcove", "dans l'alcôve, sa caméra (%s)" % (cam.name if cam else "aucune"))

	await _bondir_la_bande()
	await _traversee()

	Monde.reinitialiser()
	# Le plan d'entrée (le miroir, la vapeur) est vu par test_demo.
	Monde.noter("bain/plan_entree", true)
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


## Avant la buée, la bande ne se saute pas : debout, en courant, on part de
## la pénombre et on saute par-dessus ; on retombe en flaque dedans, et on y
## meurt ou on recule.
func _bondir_la_bande() -> void:
	await _humain(Vector3(2.7, 0.0, -1.85))
	_check(_ombre.form == ShadowController.Form.HUMAN, "debout, au bord de la bande")
	var arrivee := Vector3(4.12, 0.0, -1.85)
	Input.action_press(&"sprint")
	var lancer := false
	var touche := false
	for i in 200:
		if not lancer and _ombre.global_position.x > 3.05:
			lancer = true
			Input.action_press(&"jump")
		touche = touche or _ombre.is_lit
		if _morte or _ombre.global_position.x > arrivee.x - 0.05:
			break
		await _aller(arrivee, 1)
	Input.action_release(&"jump")
	Input.action_release(&"sprint")
	await _frames(30)
	_check(touche, "en courant et en sautant, la bande touche quand même l'ombre")
	_check(_morte or _ombre.form == ShadowController.Form.FLAT,
			"on ne passe pas debout : on retombe en flaque (morte : %s)" % _morte)
	await _poser(Vector3(0.45, 0.0, -0.9))
	_morte = false
	_ombre.ink = 1.0


## Toute la pièce, à la manette : la flaque monte dans la baignoire, se
## redresse, ouvre l'eau chaude ; la bande pâlit d'elle-même ; on traverse,
## on grimpe jusqu'au lavabo et on coule dans la bonde.
func _traversee() -> void:
	var piece := _niveau.get_node("Piece")
	var reflet := _niveau.find_child("LUM_Reflet_Miroir", true, false) as Light3D
	var mitigeur := _niveau.find_child("Mitigeur", true, false) as Interactable
	_check(mitigeur != null and mitigeur.requires_human_form, "le mitigeur s'ouvre debout")
	await _poser(Vector3(0.45, 0.0, -0.9))
	# La marche du bain, le rebord, le fond.
	await _aller(Vector3(0.22, 0.0, -1.95), 300)
	for z in [-2.2, -2.38, -2.5]:
		Input.action_press(&"jump")
		await _aller(Vector3(0.22, 0.0, z), 40)
		Input.action_release(&"jump")
		await _frames(15)
	await _aller(Vector3(0.35, 0.0, -2.85), 120)
	await _frames(30)
	_check(absf(_ombre.global_position.y - 0.2) < 0.05 and not _morte,
			"la flaque est montée dans la baignoire (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	_check(_ombre.is_in_total_darkness(), "dans la baignoire, le noir total (%.3f)" % _ombre.light_level)
	# En flaque, le mitigeur ne s'ouvre pas.
	await _appui(&"interact")
	await _frames(10)
	_check(not bool(Monde.lire("bain/douche", false)), "en flaque, le mitigeur ne s'ouvre pas")
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "dans la baignoire, l'ombre se redresse")
	await _aller(Vector3(0.2, 0.0, -2.82), 60)
	_check(_ombre.focus_activate == mitigeur, "debout dans la baignoire, le mitigeur est à portée")
	var avant := reflet.light_energy
	await _appui(&"interact")
	await _frames(30)
	_check(bool(Monde.lire("bain/douche", false)), "debout, l'eau chaude s'ouvre")
	var eau := _niveau.find_child("EauDouche", true, false) as GPUParticles3D
	_check(eau != null and eau.emitting, "l'eau coule")
	# La bande pâlit, en continu : l'énergie baisse à chaque relevé.
	var releves: Array[float] = [avant]
	for k in 16:
		await _frames(30)
		releves.append(reflet.light_energy)
	var continu := true
	var marches := 0
	for k in range(1, releves.size()):
		continu = continu and releves[k] <= releves[k - 1] + 1e-4
		if releves[k] < releves[k - 1] - 1e-3:
			marches += 1
	_check(continu and marches >= 8, "le reflet pâlit en continu (%d baisses : %s)" % [marches,
			", ".join(releves.map(func(e): return "%.2f" % e))])
	_check(piece.buee > 0.99, "au bout de 8 s, le miroir est embué (%.2f)" % piece.buee)
	var bande := 0.0
	var fond_bande := 1.0
	for p in [Vector3(4.72, 0.8, -1.85), Vector3(4.28, 0.2, -1.85)]:
		bande = maxf(bande, _capteur.measure_at(p))
	for j in 3:
		for i in 12:
			var l := _capteur.measure_at(Vector3(3.0 + i * 0.1, 0.0, -1.4 - j * 0.45))
			bande = maxf(bande, l)
			fond_bande = minf(fond_bande, l)
	_check(bande < _ombre.seuil_brulure, "embuée, la bande est dans la pénombre (%.3f au plus)" % bande)
	_check(fond_bande >= _ombre.seuil_ombre_totale, "mais pas dans le noir total (%.3f au moins)" % fond_bande)
	# Hors de la baignoire, à travers la bande, jusqu'au lavabo.
	Input.action_press(&"jump")
	await _aller(Vector3(0.25, 0.0, -2.36), 60)
	Input.action_release(&"jump")
	await _aller(Vector3(0.6, 0.0, -1.85), 120)
	await _aller(Vector3(4.0, 0.0, -1.85), 400)
	_check(not _morte and _ombre.form == ShadowController.Form.HUMAN,
			"debout, on traverse la bande embuée (encre %.2f)" % _ombre.ink)
	for x in [4.3, 4.55, 4.72, 4.85]:
		Input.action_press(&"jump")
		await _aller(Vector3(x, 0.0, -1.85), 40)
		Input.action_release(&"jump")
		await _frames(15)
	_check(_ombre.global_position.y > 0.75 and not _morte,
			"on grimpe jusqu'au plan du lavabo (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	var sortie := _niveau.find_child("ZONE_Sortie_Bonde", true, false) as ExitZone
	var dedans := [false]
	sortie.reached.connect(func(): dedans[0] = true)
	await _appui(&"transform")
	await _frames(20)
	await _aller(Vector3(4.96, 0.0, -1.85), 120)
	await _frames(20)
	_check(dedans[0] and not _morte, "en flaque, on coule dans la bonde")
	# Revenir : la douche coule encore, le miroir reste embué.
	var autre: Node = (load("res://scenes/pieces/salle_de_bain.tscn") as PackedScene).instantiate()
	root.add_child(autre)
	autre.preparer(null, null)
	await _frames(2)
	_check(autre.buee > 0.99 and (autre.find_child("LUM_Reflet_Miroir", true, false) as Light3D).light_energy < 0.2,
			"en revenant, la douche coule encore et le miroir est embué")
	autre.queue_free()
	await _frames(2)


## Prend forme humaine en `p` (le test l'autorise hors du noir).
func _humain(p: Vector3) -> void:
	await _poser(p)
	_morte = false
	_ombre.ink = 1.0
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	await _frames(10)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(2)


## Va vers `cible` (sur le plan) en `n` images au plus ; la caméra peut
## changer en route, la direction est recalculée à chaque image.
func _aller(cible: Vector3, n: int) -> void:
	var actions := [&"move_right", &"move_left", &"move_back", &"move_forward"]
	for i in n:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.04 or _morte:
			break
		var cam := _niveau.get_viewport().get_camera_3d()
		var droite := cam.global_basis.x
		var avant := -cam.global_basis.z
		droite.y = 0.0
		avant.y = 0.0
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
	if n > 1:
		await _frames(2)


## Hauteur du sol sous `p` (rayon vers le bas), ou -1.
func _sol_sous(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 3.0, 1)
	var h: Dictionary = _niveau.get_world_3d().direct_space_state.intersect_ray(q)
	return (h.position as Vector3).y if h else -1.0


func _poser(p: Vector3) -> void:
	if _ombre.form != ShadowController.Form.FLAT:
		_ombre.set_form(ShadowController.Form.FLAT, true)
	_ombre.reformer()
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if ok:
		print("  ok  ", message)
	else:
		_failures += 1
		print("ÉCHEC ", message)
