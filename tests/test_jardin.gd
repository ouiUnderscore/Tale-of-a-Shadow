extends SceneTree
## Test du jardin (décor Blender `jardin.glb`, tools/blender/jardin.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_jardin.gd
## Repère de la pièce (Godot) : façade à z = 0 (la porte d'entrée), clôture et
## portillon à z = -12, sol à y = 0. Conception : docs/maison_tutoriel.md
## (« Jardin : l'examen »).

const JARDIN := "res://scenes/levels/jardin.tscn"
const HALL := "res://scenes/levels/hall.tscn"
## L'arrivée, sous la porte d'entrée.
const PORTE := Vector3(6.05, 0.0, -0.3)
## Les abris en noir total : sous le banc, sous la brouette, dans la niche.
const SOUS_BANC := Vector3(7.25, 0.0, -0.35)
const SOUS_BROUETTE := Vector3(7.2, 0.0, -2.6)
const NICHE := Vector3(4.83, 0.0, -8.12)
## Debout, derrière la brouette : dans son ombre.
const DERRIERE := Vector3(7.12, 0.0, -3.18)
## À découvert : le perron devant la porte, le milieu de la pelouse.
const PERRON := Vector3(6.05, 0.0, -0.8)
const PELOUSE := Vector3(5.0, 0.0, -6.0)
## Le bout de l'ombre de la balançoire (projecteur allumé), devant la niche.
const BOUT_BALANCOIRE := Vector3(5.56, 0.0, -8.98)
## Instants du cycle (jardin.gd, 20 s) : projecteur allumé, noir, éclat au loin.
const T_PROJECTEUR := 1.0
const T_NOIR := 13.0
const T_ECLAT := 14.7

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _piece: Node
var _morte := false
var _sortie: ExitZone
var _dehors := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_jardin.cfg"
	Monde.reinitialiser()
	# Comme en jouant : la goutte de la cuisine ; dehors, elle rend sa taille.
	Monde.recuperer(&"goutte_hotte", &"etirer")
	Monde.passer(HALL, JARDIN, &"Entree_Hall")
	_niveau = (load(JARDIN) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)
	_piece = _niveau.get_node("Piece")
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			_sortie = z
	_sortie.reached.connect(func(): _dehors = true)

	# --- L'arrivée : où aller, puis ce qui se passe ; une seule fois ---
	await _frames(10)
	_check(_niveau.has_node("CinematiqueJardin") and _ombre.is_in_action() and not _ombre.visible,
			"un plan d'arrivée, l'ombre encore derrière la porte")
	var vue := 0.0
	var allume := false
	var but := (_niveau.find_child("Portillon", true, false) as Node3D).global_position + Vector3.UP
	for i in 1200:
		await physics_frame
		if not _ombre.is_in_action():
			break
		var c := _niveau.get_viewport().get_camera_3d()
		vue = maxf(vue, (-c.global_basis.z).dot((but - c.global_position).normalized()))
		allume = allume or _piece._projecteur.visible
	_check(vue > 0.98, "il montre le portillon (%.3f)" % vue)
	_check(allume, "il montre le projecteur qui s'allume")
	_check(_ombre.visible and not _ombre.invincible and not _ombre.is_in_action(), "puis l'on reprend la main")
	_check(Monde.lire("jardin/vu", false), "une seule fois")
	await _frames(3)
	var p := _ombre.global_position
	_check(absf(p.x - PORTE.x) < 0.4 and p.z > -0.8 and p.z < 0.1, "on arrive sous la porte d'entrée, sur le perron (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte and _ombre.ink > 0.95, "on y arrive vivant (encre %.2f)" % _ombre.ink)
	_check(is_equal_approx(_ombre.echelle, 0.2 * (1.0 + Monde.GAIN_PAR_MORCEAU)), "dehors, l'ombre a retrouvé la taille du morceau (échelle %.3f)" % _ombre.echelle)
	_check(not _piece.projecteur_allume(_piece._t) and _piece.periode - _piece._t > 4.5,
			"à l'arrivée, le projecteur vient de s'éteindre : le temps de gagner un abri")

	# --- L'allure : plus vite à l'ombre, jamais là où l'on brûle ---
	var lumiere_ici := _ombre.light_level
	_ombre.light_level = 0.0
	_check(is_equal_approx(_ombre.allure_ici(), _piece.allure) and _piece.allure > 1.2, "à l'ombre, on va plus vite (× %.2f)" % _ombre.allure_ici())
	_ombre.light_level = _ombre.seuil_brulure
	_check(is_equal_approx(_ombre.allure_ici(), 1.0), "à la lumière qui brûle, l'allure est celle de partout")
	_ombre.light_level = lumiere_ici

	# --- Le décor, la caméra ---
	for nom in ["SET_Facade", "SET_Toit", "SET_Pelouse", "SET_Perron", "SET_Banc", "OBJ_Porte_Entree",
			"SET_Balancoire_Portique", "SET_Balancoire_Sieges", "OBJ_Brouette_Caisse", "OBJ_Brouette_Roue",
			"SET_Niche", "OBJ_Chariot_Plateau", "SET_Bac_Rondins", "SET_Etendoir", "SET_Nain", "SET_Haie", "SET_Cloture", "OBJ_Portillon", "OBJ_Branche", "OBJ_Projecteur",
			"SET_Lampe_Perron"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)
	# Les pans du toit : hauts au faîte, bas au bord.
	var toit := _niveau.find_child("SET_Niche_Toit", true, false) as MeshInstance3D
	var faite := -1.0
	var bord := 9.0
	for s in toit.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var q: Vector3 = toit.global_transform * s
		if absf(q.x - 4.8) < 0.05:
			faite = maxf(faite, q.y)
		elif absf(q.x - 4.8) > 0.35:
			bord = minf(bord, q.y)
	_check(faite > bord + 0.2, "le toit de la niche est à l'endroit (faîte %.2f m, bord %.2f m)" % [faite, bord])
	var cam := _niveau.get_viewport().get_camera_3d() as FixedCamera
	_check(cam != null and cam.follow_on_rail and cam.rail_moves_aim, "un travelling : la caméra, de côté, suit l'ombre sur un rail")
	var cam_depart := cam.global_position

	# --- Les lumières : le projecteur, rien d'autre ---
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var projecteur := _niveau.find_child("LUM_Projecteur", true, false) as Light3D
	_check(projecteur != null and projecteur.is_in_group(&"shadow_light"), "le projecteur est une lumière du jeu")
	var autres := 0
	for l in get_nodes_in_group(&"shadow_light"):
		if l != projecteur:
			autres += 1
	_check(autres == 0, "dehors, aucune autre lumière : ni l'éclair, ni la lampe du perron (%d)" % autres)

	_piece.active = false   # le cycle est figé : le test choisit l'instant
	_piece.appliquer(T_NOIR)
	await _frames(3)
	_check(not projecteur.visible, "entre deux rafales, le projecteur est éteint")
	_check(capteur.measure_at(PELOUSE) < _ombre.seuil_ombre_totale, "entre deux rafales, la pelouse est noire")

	_piece.appliquer(T_PROJECTEUR)
	await _frames(3)
	_check(projecteur.visible, "la rafale : le projecteur s'allume")
	for q in [PERRON, PELOUSE]:
		var l := capteur.measure_at(q)
		_check(l > _ombre.lumiere_reference, "le projecteur brûle très fort à découvert en %s (%.2f)" % [q, l])
	for q in [SOUS_BANC, SOUS_BROUETTE, NICHE]:
		_check(capteur.measure_at(q) < _ombre.seuil_ombre_totale, "projecteur allumé, le noir total en %s" % q)
	_check(capteur.measure_at(BOUT_BALANCOIRE) < _ombre.seuil_brulure, "l'ombre de la balançoire s'étire jusque devant la niche")

	_piece.appliquer(T_ECLAT)
	await _frames(3)
	_check(_piece.niveau_eclair(T_ECLAT) == 2 and capteur.measure_at(PELOUSE) < _ombre.seuil_ombre_totale,
			"l'éclair reste dans le ciel : la pelouse est noire")

	# --- L'échec : tout droit vers le portillon, on brûle ---
	_piece.active = true
	await _poser(PORTE)
	await create_timer(0.9).timeout
	_check(_piece._tonnerres > 0, "le tonnerre arrive après l'éclair, et la fait sursauter")
	var ciel := {}
	for doux: bool in [false, true]:
		GraphicsConfig.eclairs_doux = doux
		_piece.appliquer(T_ECLAT)
		ciel[doux] = float(_piece._ciel.get_shader_parameter(&"eclair"))
		_piece.appliquer(T_PROJECTEUR)
		_check(_piece._projecteur.visible, "le projecteur garde son rythme")
	GraphicsConfig.eclairs_doux = false
	_check(ciel[false] == 1.0 and ciel[true] < 0.4, "éclairs doux : le ciel blanchit moins (%.2f au lieu de %.2f)" % [ciel[true], ciel[false]])
	_piece.appliquer(_piece.depart_cycle)
	await _aller(Vector3(3.0, 0.0, -12.6), int(_piece.periode * 60.0) * 2)
	_check(_morte and not _dehors, "tout droit de la porte au portillon, on brûle")

	# --- La même ombre, à pied : trop mince pour la flaque ---
	await _poser(Vector3(7.0, 0.0, -3.85))
	_piece.appliquer(0.0)
	for q in [Vector3(7.05, 0, -4.1), Vector3(6.8, 0, -5.0), Vector3(6.45, 0, -7.0), BOUT_BALANCOIRE]:
		await _aller(q, 400)
	_check(_morte and _ombre.global_position.z > -6.5, "à pied le long de l'ombre d'un tube, on brûle : il faut s'étirer (z %.1f)" % _ombre.global_position.z)

	# --- La solution, au rythme du jardin ---
	_ombre.respawn()
	await _frames(3)
	_check(not _ombre.is_dead and not projecteur.visible, "après une mort, le projecteur vient de s'éteindre (t = %.1f s)" % _piece._t)
	await _poser(PORTE)
	_piece.appliquer(_piece.depart_cycle)
	# 1. Dans le noir, de la porte jusque derrière la brouette ; debout, on la tire.
	await _aller(Vector3(6.6, 0.0, -2.9), 500)
	await _aller(DERRIERE, 300)
	_check(not _morte and not projecteur.visible, "dans le noir, de la porte derrière la brouette (t = %.1f s)" % _piece._t)
	await _appui(&"transform")
	await _attendre_cycle(0.3)
	await _frames(20)
	_check(not _morte and _ombre.form == ShadowController.Form.HUMAN and _ombre.ink > 0.95, "projecteur allumé, elle tient debout dans l'ombre de la brouette (encre %.2f)" % _ombre.ink)
	_check(_ombre._spawn_transform.origin.distance_to(_ombre.global_position) < 0.1, "cet abri devient le point de retour")
	await _appui(&"grab")
	_check(_ombre.held != null, "elle tient la brouette")
	await _aller(Vector3(7.12, 0.0, -4.2), 240)
	_check(not _morte and _piece.brouette.position.distance_to(_piece.brouette_but) < 0.02 and _ombre.ink > 0.95,
			"elle la tire en pleine lumière, à l'abri derrière elle (%s)" % _piece.brouette.position.snapped(Vector3.ONE * 0.01))
	await _appui(&"grab")
	await _appui(&"transform")
	await _frames(30)
	# 2. On s'étire le long de la balançoire.
	await _etirer()
	var bout := _ombre.global_position
	_check(not _morte and bout.z < -8.7 and _ombre.ink > 0.95,
			"on s'étire de la brouette le long de la balançoire (%s, encre %.2f, t = %.1f s)" % [bout.snapped(Vector3.ONE * 0.01), _ombre.ink, _piece._t])
	_check(cam.global_position.z < cam_depart.z - 2.0, "la caméra a suivi l'ombre (z %.1f → %.1f)" % [cam_depart.z, cam.global_position.z])
	# 3. Le projecteur éteint, à pied jusqu'à la niche.
	await _attendre_cycle(_piece.duree_projecteur + 0.1)
	await _aller(NICHE, 600)
	_check(not _morte and not projecteur.visible, "dans le noir, du bout de l'ombre à la niche (t = %.1f s)" % _piece._t)
	# 4. Au projecteur, la main attrape le chariot et le roule devant le portillon.
	await _attendre_cycle(0.2)
	_check(not _morte and _ombre.ink > 0.9, "dans la niche, à l'abri (encre %.2f)" % _ombre.ink)
	Input.action_press(&"etirer")
	await _frames(6)
	await _aller(Vector3(3.95, 0.0, -9.6), 260)
	await _appui(&"grab")
	await _aller(Vector3(4.1, 0.0, -10.9), 330)
	var roule: Vector3 = _piece.chariot.position
	await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(60)
	_check(not _morte and roule.distance_to(_piece.chariot_but) < 0.05 and projecteur.visible,
			"la main roule le chariot devant le portillon (%s, t = %.1f s)" % [roule.snapped(Vector3.ONE * 0.01), _piece._t])
	# 5. Au cycle suivant, son ombre mène dessous.
	await _attendre_cycle(0.3)
	_check(_piece.chariot.get_meta(&"depart").origin.distance_to(_piece.chariot.global_position) < 0.01, "une mort ne le ramènerait pas au départ")
	Input.action_press(&"etirer")
	await _frames(6)
	await _aller(Vector3(3.75, 0.0, -10.4), 300)
	await _aller(Vector3(3.0, 0.0, -12.5), 400)
	Input.action_release(&"etirer")
	await _frames(20)
	_check(_dehors and not _morte, "étirée dans son ombre, on passe sous le portillon : sorti (%s, encre %.2f)" % [_ombre.global_position.snapped(Vector3.ONE * 0.01), _ombre.ink])

	# --- Les raccourcis ---
	remettre()
	for x in [2.75, 3.0, 3.25]:
		await _poser(Vector3(x, 0.02, -11.6))
		_piece.appliquer(12.2)
		await _aller(Vector3(x, 0.0, -12.8), 240)
		_check(not _dehors, "dans le noir, la flaque ne passe pas sous le portillon fermé (x %.2f)" % x)
	await _poser(Vector3(7.2, 0.02, -2.7))
	_piece.appliquer(0.2)
	await _etirer()
	_check(_ombre.global_position.z > -4.0, "sans tirer la brouette, son ombre ne mène pas à la balançoire (z %.1f)" % _ombre.global_position.z)
	await _poser(NICHE)
	_piece.appliquer(0.2)
	await _etirer()
	_check(not _dehors and _ombre.global_position.z > -11.5, "sans rouler le chariot, l'ombre de la niche ne mène pas au portillon (z %.1f)" % _ombre.global_position.z)
	# La main ne se glisse pas entre les piquets, d'un bout à l'autre de la clôture.
	var trous := 0
	for k in 380:
		var x := 0.02 + 0.03 * k
		if x > 2.5 and x < 3.5:
			continue
		var rayon := PhysicsRayQueryParameters3D.create(Vector3(x, 0.05, -10.95), Vector3(x, 0.05, -12.4), 0xFFFFFFFF)
		trous += 1 if _niveau.get_world_3d().direct_space_state.intersect_ray(rayon).is_empty() else 0
	_check(trous == 0, "la clôture est pleine au pied, sauf au portillon (%d trou(s))" % trous)
	# Entre la brouette et la balançoire, rien ne sert de relais : on irait à la
	# niche sans tirer la brouette (tools/tests/gruge_jardin.gd).
	_piece.appliquer(T_PROJECTEUR)
	await _frames(3)
	for relais: Vector3 in [Vector3(10.9, 0.0, -4.6), Vector3(8.8, 0.0, -4.9), Vector3(7.7, 0.0, -4.9), Vector3(10.1, 0.0, -7.0), Vector3(2.4, 0.0, -3.5)]:
		var recue: float = (_ombre.get_node("LightSensor") as LightSensor).measure_at(relais)
		_check(recue > _ombre.seuil_brulure, "pas d'abri en %s (lumière %.2f)" % [relais, recue])

	# --- La sortie mène à la forêt ; le hall mène ici ---
	_check(_sortie.scene_suivante.ends_with("foret.tscn") and _sortie.flaque_seulement,
			"derrière le portillon, on sort vers la forêt (flaque seulement)")
	var hall_ok := false
	var hall := (load(HALL) as PackedScene).instantiate()
	for z in hall.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante == JARDIN and (z as ExitZone).entree_suivante == &"Entree_Hall":
			hall_ok = true
	hall.free()
	_check(hall_ok, "le hall mène au jardin, à l'entrée Entree_Hall")

	# --- La fin de la démo : la forêt n'existe pas encore ---
	_check(not ResourceLoader.exists(_sortie.scene_suivante), "la forêt n'est pas encore faite")
	var cam_jeu := _niveau.get_viewport().get_camera_3d()
	_niveau.set(&"monde_continu", true)
	await _poser(_sortie.global_position + Vector3(0, 0.02, 0))
	_ombre.etiree = true       # on y arrive en s'étirant
	var fin := _niveau.get_node_or_null("FinDemo") as FinDemo
	_check(fin != null, "sous le portillon : la fin de la démo commence")
	if fin:
		fin.scene_retour = ""   # rester ici pour la suite du test
		var finie := [false]
		fin.fini.connect(func(): finie[0] = true)
		await _frames(30)
		_check(not _ombre.is_physics_processing() and not _niveau.get_node("Hud").visible,
				"l'ombre s'arrête, le HUD s'efface")
		_check(fin.plan == 1 and _niveau.get_viewport().get_camera_3d() == fin.camera and fin.camera != cam_jeu,
				"plan 1 : la caméra de fin a la main, les zones de caméra ne la reprennent pas")
		var oeil: Vector3 = _piece.call(&"point_oeil")
		var vu_plan2 := false
		var face := 0.0
		var corps := false
		var tete := 0.0
		for i in 60 * 24:
			await physics_frame
			if fin.plan == 1 and fin._silhouette.size() > 0 and fin._noir.color.a < 0.1:
				corps = corps or fin.camera.is_position_in_frustum(fin.corps + Vector3.UP) and fin.camera.is_position_in_frustum(_ombre.global_position)
				tete = maxf(tete, _ombre._tete.sortie)
			if fin.plan == 2 and not vu_plan2:
				vu_plan2 = true
				await _frames(10)
				face = (-fin.camera.global_basis.z).dot((oeil - fin.camera.global_position).normalized())
			if finie[0]:
				break
		_check(corps, "plan 1 : la flaque et, à la lisière, son corps en poussière dans la même image")
		_check(tete > 0.9, "plan 1 : elle lève la tête hors de la flaque pour le regarder (%.2f)" % tete)
		_check(vu_plan2 and face > 0.999, "plan 2 : la caméra regarde l'œil de la tempête, de face (%.4f)" % face)
		_check(finie[0], "la fin se termine (noir), sans texte")
		_check(_niveau.find_children("*", "Label", true, false).all(func(l): return not (l as Label).is_visible_in_tree() or l.name in [&"Key", &"Action"]),
				"rien d'écrit pendant la fin")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures > 0 else 0)


## Attend que le cycle du jardin arrive à l'instant `t` (au cycle suivant s'il
## est passé).
func _attendre_cycle(t: float) -> void:
	var avant: float = _piece._t
	for i in int(_piece.periode * 60.0) + 60:
		await physics_frame
		var maintenant: float = _piece._t
		var passe := (avant < t and maintenant >= t) or (maintenant < avant and t <= maintenant)
		avant = maintenant
		if passe or _morte:
			return


## Appuie sur « s'étirer » et attend que la flaque soit arrivée (ou sortie).
## Comme en jouant : maintenir la touche et pousser vers le portillon (la
## gauche de l'écran), jusqu'au bout de l'ombre.
func _etirer() -> void:
	Input.action_press(&"etirer")
	Input.action_press(&"move_left")
	for i in 700:
		await physics_frame
		if _morte or _dehors or (i > 4 and not _ombre.etiree):
			break
	Input.action_release(&"etirer")
	Input.action_release(&"move_left")
	await _frames(20)


func remettre() -> void:
	_piece.brouette.position = _piece.brouette_depart
	_piece.chariot.position = _piece.chariot_depart


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)


func _poser(p: Vector3) -> void:
	if _ombre.is_dead:
		_ombre.respawn()
	if _ombre.form != ShadowController.Form.FLAT:
		_ombre.set_form(ShadowController.Form.FLAT, true)
	_ombre.reformer()
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	_ombre.ink = 1.0
	_morte = false
	_dehors = false
	_sortie.done = false
	await _frames(8)


func _aller(cible: Vector3, n: int) -> void:
	var cam := _niveau.get_viewport().get_camera_3d()
	var actions := [&"move_right", &"move_left", &"move_back", &"move_forward"]
	for i in n:
		var droite := cam.global_basis.x
		var avant := -cam.global_basis.z
		droite.y = 0.0
		avant.y = 0.0
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.05 or _morte or _dehors:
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


func _check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)
