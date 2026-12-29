extends SceneTree
## Ce qu'elle ressent (Humeur, 25/12) et sa tête hors de la flaque (TeteFlaque), dans
## le hall :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_humeur.gd
## L'humeur vient de ce qui se passe (la lumière, un objet, la mort, une énigme), et ne
## change rien au jeu : même lumière reçue, même vitesse, elle part au premier pas.

const SCENE := "res://scenes/prototypes/salon_refonte.tscn"

var _failures := 0
var _ombre: ShadowController
var _piece: Node
var _capteur: LightSensor


func _initialize() -> void:
	_run.call_deferred()


## Le hall, dans le noir, sans ses mises en scène.
func _ouvrir(sauvegarde: String) -> void:
	Monde.chemin = sauvegarde
	PenseeAVenir.actives = false
	Monde.reinitialiser()
	var niveau: Node = (load(SCENE) as PackedScene).instantiate()
	niveau.monde_continu = false
	root.add_child(niveau)
	current_scene = niveau
	_piece = niveau.get_node("Piece")
	_ombre = niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_piece._plan_perron_vu = true
	_piece.fuite_venue = true
	await _attendre(0.5)


func _run() -> void:
	await _ouvrir("user://test_humeur.cfg")

	print("— Calme, dans le noir : la tête sort de la flaque")
	var noir := _chercher(func(v: float) -> bool: return v < 0.01)
	_poser(noir)
	await _attendre(0.1)
	var avant := _ombre.light_level
	_check(_ombre._tete.sortie == 0.0, "à peine posée, elle est à plat")
	await _attendre(1.6)
	_check(_ombre.humeur.nom == &"calme", "rien ne se passe : calme (%s)" % _ombre.humeur.nom)
	_check(_ombre._tete.sortie > 0.9 and _ombre._tete.visible, "arrêtée, elle lève la tête (%.2f)" % _ombre._tete.sortie)
	_check(not _ombre._eyes.visible, "ses yeux sont sur sa tête")
	_check(is_equal_approx(avant, _ombre.light_level), "tête levée, elle reçoit la même lumière")

	print("— Au premier pas")
	Input.action_press(&"move_right")
	await _attendre(0.12)
	_check(_ombre._tete.sortie == 0.0, "elle est à plat en un dixième de seconde (%.2f)" % _ombre._tete.sortie)
	_check(_ombre._eyes.visible, "ses yeux sont revenus sur la flaque")
	await _attendre(0.3)
	var allure := Vector2(_ombre.velocity.x, _ombre.velocity.z).length()
	_check(allure > 0.9 * _ombre.flat_speed * _ombre.allure_ici(), "elle va aussi vite qu'avant (%.2f m/s)" % allure)
	Input.action_release(&"move_right")

	print("— Au bord de la lumière")
	var bord := _chercher_bord()
	_poser(bord)
	await _attendre(1.0)
	_check(_ombre.burn == 0.0, "elle est dans l'ombre (%.2f)" % _ombre.light_level)
	_check(_ombre.humeur.nom == &"peur", "la lumière est juste à côté : peur (%s)" % _ombre.humeur.nom)
	var vers := _ombre.humeur.vers
	var clair := _capteur.measure_at(_ombre.global_position + Vector3(vers.x, 0, vers.z).normalized() * 0.2)
	_check(clair > _ombre.seuil_brulure, "elle regarde la lumière")
	await _attendre(4.2)
	_check(_ombre.humeur.nom != &"peur", "la lumière ne bouge pas : elle s'y fait")

	print("— Brûlée")
	var ou := _chercher(func(v: float) -> bool: return v > _ombre.seuil_brulure * 1.5)
	_poser(ou)
	await _attendre(0.2)
	_check(_ombre.is_lit and _ombre.humeur.nom == &"peur", "la lumière la brûle : peur")
	_poser(noir)
	await _attendre(1.0)
	_check(_ombre.humeur.nom == &"peur", "encore peur, juste après")
	await _attendre(2.0)
	_check(_ombre.humeur.nom == &"calme", "puis elle se calme (%s)" % _ombre.humeur.nom)

	print("— Sortie d'une grosse brûlure, elle s'ébroue")
	for pas in [false, true]:
		_poser(ou)
		for i in 700:
			await physics_frame
			if _ombre.ink < 0.55:
				break
		var encre := _ombre.ink
		_poser(noir)
		var vue := false
		for i in 150:
			await physics_frame
			if _ombre.humeur.nom == &"ebroue":
				vue = true
				break
		if not pas:
			await _attendre(0.3)
			_check(vue and _ombre.humeur._gouttes.volent() > 2, "elle s'ébroue, des gouttes partent (encre %.2f, %d gouttes)" % [encre, _ombre.humeur._gouttes.volent()])
			await _attendre(1.2)
			_check(_ombre.humeur.nom != &"ebroue" and _ombre.humeur.nom != &"peur", "puis elle est soulagée (%s)" % _ombre.humeur.nom)
			await _attendre(1.0)
			_check(_ombre.humeur._gouttes.volent() == 0 and _ombre.humeur.nom != &"ebroue", "une seule fois, et les gouttes ont séché")
		else:
			Input.action_press(&"move_right")
			await _attendre(0.15)
			_check(vue and _ombre.humeur.ebrouement() == 0.0, "le premier pas l'interrompt")
			Input.action_release(&"move_right")
			_poser(noir)
			await _attendre(1.5)
			_check(_ombre.humeur.nom != &"ebroue", "elle n'y revient pas (%s)" % _ombre.humeur.nom)

	print("— Un grand bruit")
	_poser(noir)
	await _attendre(1.0)
	var place := _ombre.global_position
	_ombre.sursauter()
	await _attendre(0.2)
	_check(_ombre.humeur.nom == &"sursaut", "elle sursaute (%s)" % _ombre.humeur.nom)
	await _attendre(1.0)
	_check(_ombre.humeur.nom == &"peur" and _ombre.global_position.distance_to(place) < 0.01 and not _ombre.is_in_action(),
			"puis elle a un peu peur, sans avoir bougé, et on garde la main (%s)" % _ombre.humeur.nom)
	await _attendre(2.5)
	_ombre.sursauter(0.5)
	await _attendre(0.2)
	_check(_ombre.humeur.nom == &"calme", "un bruit qu'elle connaît : elle tressaille, sans plus (%s)" % _ombre.humeur.nom)
	_ombre.bloquer_commandes(0.5)
	_ombre.sursauter()
	await _attendre(0.2)
	_check(_ombre.humeur.nom != &"sursaut", "jamais pendant une scène")
	_ombre.debloquer_commandes()
	await _attendre(0.5)

	print("— Un objet utile")
	var objet: Interactable = null
	for a in current_scene.find_children("*", "Area3D", true, false):
		if a is Interactable and a.monitorable and a.global_position.y > -0.2 and a.global_position.y < 1.2:
			var p := _pres_de(a.global_position)
			if p == Vector3.INF:
				continue
			_poser(p)
			await _attendre(0.2)
			if _ombre.humeur.objet() == a:
				objet = a
				break
	_check(objet != null, "il y a un objet utile à portée (%s)" % (objet.name if objet else &"aucun"))
	await _attendre(5.0)
	_check(_ombre.humeur.objet() != null and _ombre.humeur.nom == &"curieuse", "curieuse (%s)" % _ombre.humeur.nom)
	var vu := false
	var nous := false
	var dos := false
	for i in 240:
		await physics_frame
		var h := _ombre.humeur
		vu = vu or h.objet() != null and h.vers.dot(h._de_face(h.objet().global_position - h._tete())) > 0.98 and h._ecart > 0.0
		var cam := root.get_camera_3d()
		nous = nous or h._ecart == 0.0 and h.vers.dot((cam.global_position - _ombre.global_position).normalized()) > 0.98
		var ecart := absf((h.vers * Vector3(1, 0, 1)).signed_angle_to((cam.global_position - _ombre.global_position) * Vector3(1, 0, 1), Vector3.UP))
		dos = dos or ecart > Humeur.DE_FACE + 0.1
	_check(vu and nous, "elle le regarde, puis nous regarde")
	_check(not dos, "sans jamais nous tourner le dos")

	print("— Une énigme avance, un effort, un refus")
	_poser(noir)
	await _attendre(1.0)
	_ombre.ressentir(&"contente", 1.5)
	await _attendre(0.8)
	_check(_ombre.humeur.nom == &"contente", "contente quand une pièce le demande")
	_check(_ombre.humeur._yeux[0][3] > 0.6, "ses yeux rient")
	await _attendre(1.6)
	_check(_ombre.humeur.nom == &"calme", "puis calme")
	_ombre.etirement_fini.emit(true)
	await _attendre(0.3)
	_check(_ombre.humeur.nom == &"fiere", "fière quand elle s'est étirée jusqu'au bout")
	await _attendre(3.0)

	print("— Debout")
	_ombre.set_form(ShadowController.Form.HUMAN)
	await _attendre(1.0)
	_check(not _ombre._tete.visible, "debout, plus de tête de flaque")
	_ombre.ressentir(&"contente", 9.0)
	await _attendre(1.0)
	var esprit := _ombre.get_node("Spirit")
	_check(esprit._poids > 0.95, "son corps suit l'humeur")
	_check(esprit._angles["UpperArm_L"].x > 2.0, "contente, les bras en l'air")
	Input.action_press(&"move_right")
	await _attendre(0.35)
	_check(esprit._poids < 0.05, "au premier pas, le corps repart (%.2f)" % esprit._poids)
	Input.action_release(&"move_right")
	_ombre.set_form(ShadowController.Form.FLAT, true)

	print("— Sous un meuble")
	var bas := _sous_un_meuble()
	_check(bas != Vector3.INF, "il y a un meuble bas où elle passe")
	if bas != Vector3.INF:
		_poser(bas)
		await _attendre(1.5)
		_check(_ombre._tete.sortie == 0.0, "dessous, elle reste à plat")

	print("— Elle meurt, elle revient")
	_poser(noir)
	await _attendre(0.5)
	_ombre._die()
	await _attendre(0.5)
	_check(not _ombre._tete.visible, "morte, plus rien d'elle")
	if _ombre.is_dead:
		_ombre.respawn()
	await _attendre(1.5)
	if _ombre.is_dead:
		_ombre.respawn()
		await _attendre(0.5)
	_check(_ombre.humeur.nom in [&"triste", &"peur"], "elle revient triste (%s)" % _ombre.humeur.nom)

	print("— Dans une cinématique")
	await _dans_une_cinematique(noir)

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _poser(p: Vector3) -> void:
	_ombre.reformer()
	_ombre.global_position = p + Vector3.UP * 0.01
	_ombre.velocity = Vector3.ZERO


func _attendre(s: float) -> void:
	for i in ceili(s * 60.0):
		await physics_frame


## Une grille sur le sol du hall : le premier endroit dégagé dont la lumière plaît.
func _grille() -> Array[Vector3]:
	var la: Array[Vector3] = []
	var z := -2.2
	while z > -4.6:
		var x := 1.4
		while x < 5.2:
			la.append(Vector3(x, 0.0, z))
			x += 0.1
		z -= 0.1
	return la


func _libre(p: Vector3, haut := 0.4) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.3, haut, 0.3)
	q.shape = b
	q.transform.origin = p + Vector3.UP * (haut * 0.5 + 0.03)
	q.exclude = [_ombre.get_rid()]
	return root.world_3d.direct_space_state.intersect_shape(q, 1).is_empty()


## Loin de toute lumière et de tout objet utile, si la valeur plaît.
func _chercher(plait: Callable) -> Vector3:
	for p in _grille():
		if not plait.call(_capteur.measure_at(p)) or not _libre(p):
			continue
		var net := true
		for i in 6:
			net = net and plait.call(_capteur.measure_at(p + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0) * 0.25))
		for a in _piece.find_children("*", "Area3D", true, false):
			net = net and not (a is Interactable and a.global_position.distance_to(p) < 0.8)
		if net:
			return p
	return Vector3.INF


## Dans l'ombre, la lumière à un pas.
func _chercher_bord() -> Vector3:
	for p in _grille():
		if _capteur.measure_at(p) > 0.02 or not _libre(p):
			continue
		for i in 4:
			if _capteur.measure_at(p + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0) * 0.14) > _ombre.seuil_brulure * 2.0:
				return p
	return Vector3.INF


func _pres_de(o: Vector3) -> Vector3:
	for i in 12:
		for r: float in [0.25, 0.4, 0.55]:
			var p := Vector3(o.x, 0.0, o.z) + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * r
			if _libre(p) and _capteur.measure_at(p) < 0.02:
				return p
	return Vector3.INF


## Un endroit au sol où la flaque tient, mais pas sa tête.
func _sous_un_meuble() -> Vector3:
	var espace := root.world_3d.direct_space_state
	for x in range(-60, 60):
		for z in range(0, 62):
			var p := Vector3(x * 0.1, 0.0, -z * 0.1)
			var haut := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.02, p + Vector3.UP * 0.1, 1))
			var sol := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.02, p + Vector3.DOWN * 0.05, 1))
			if haut.is_empty() or sol.is_empty() or haut.normal.y > -0.9 or haut.position.y < 0.05:
				continue
			if _libre(p, 0.02) and _capteur.measure_at(p) < 0.02:
				return p
	return Vector3.INF


## Le gros plan, les mimiques et le bras d'encre qu'elles partagent.
func _dans_une_cinematique(noir: Vector3) -> void:
	_ombre.set_form(ShadowController.Form.FLAT, true)
	_poser(noir)
	await _attendre(1.2)
	var jeu := root.get_camera_3d()
	var cin := Cinematique.new()
	current_scene.add_child(cin)
	_ombre.bloquer_commandes(20.0)
	cin.demarrer(jeu)
	cin.sur_elle(_ombre)
	await _attendre(0.1)
	var cam := root.get_camera_3d()
	var visage := _ombre.global_position + Vector3.UP * 0.06
	_check(cam != jeu and cam.global_position.distance_to(visage) < 0.7 and cam.is_position_in_frustum(visage), "un gros plan sur elle")
	var rayon := PhysicsRayQueryParameters3D.create(visage, cam.global_position, 1, [_ombre.get_rid()])
	_check(root.world_3d.direct_space_state.intersect_ray(rayon).is_empty(), "rien ne la cache")
	_check(_ombre.get_node("Halo").layers == 0, "sans le halo du joueur")
	_ombre.ressentir(&"calme", 1.0)
	await _attendre(0.1)
	_ombre.ressentir(&"un_oeil", 1.0)
	await _attendre(0.05)
	_check(_ombre.humeur.nom == &"un_oeil", "la scène est servie tout de suite (%s)" % _ombre.humeur.nom)
	await _attendre(0.5)
	var y := _ombre.humeur._yeux
	_check(y[0][1] < 0.15 and y[1][1] > 0.5, "un œil serré, l'autre ouvert (%.2f, %.2f)" % [y[0][1], y[1][1]])
	var but := visage + Vector3(0.0, 0.2, 0.15)
	var bras := BrasEncre.tendre(current_scene, _ombre, 1.0, but)
	await _attendre(0.05)
	_check(not bras._main.visible, "le bras commence rentré")
	bras.aller(1.0, 0.3)
	await _attendre(0.4)
	_check(bras._main.visible and bras._main.global_position.distance_to(but) < 0.03 and bras.depart().distance_to(_ombre.global_position) < 0.1, "il part d'elle, sa main touche ce qu'elle vise")
	bras.rentrer(0.2)
	await _attendre(0.35)
	_check(not is_instance_valid(bras), "et il rentre")
	await cin.terminer(0.2)
	await _attendre(0.1)
	_check(root.get_camera_3d() == jeu and _ombre.get_node("Halo").layers == 1, "la caméra du jeu revient, le halo aussi")
	_ombre.debloquer_commandes()


func _check(ok: bool, quoi: String) -> void:
	print("  %s %s" % ["OK   " if ok else "ÉCHEC", quoi])
	_failures += int(not ok)
