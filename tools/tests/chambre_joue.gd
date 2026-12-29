extends "res://tests/test_chambre.gd"
## Un joueur qui finit la chambre depuis n'importe quel état, sans se téléporter : la
## base des robots de la chambre (voir LISEZMOI.md). S'il est coincé, il recommence
## (R) ; `recommence` le compte. Les points sont en (x, z) du monde.

const Chemin := preload("res://tools/tests/chemin.gd")
const Carte := preload("res://tools/video/navigation.gd")
const ZONE := AABB(Vector3(0.0, -0.05, -4.15), Vector3(5.1, 2.2, 4.15))
const SOUS_BUREAU := Vector2(4.3, -3.62)
const DEVANT_TIROIRS := Vector2(4.62, -3.07)
const PILE := Vector3(4.4, 0.77, -3.66)
const DEVANT_PORTE := Vector2(2.55, -3.75)
const STICK: Array[StringName] = [&"move_right", &"move_left", &"move_back", &"move_forward"]

var alea := RandomNumberGenerator.new()
## 0 : gestes parfaits ; 1 : en retard, à côté, hésitant (moufles).
var maladresse := 0.0
var etape := ""
## étape → nombre de morts.
var morts := {}
var recommence := 0
var bavard := false
var _nav := Chemin.new()
var _capteur: LightSensor


func preparer() -> void:
	Monde.chemin = "user://%s.cfg" % get_script().resource_path.get_file().get_basename()
	PenseeAVenir.actives = false
	morts = {}
	etape = ""
	recommence = 0
	await _ouvrir()
	_capteur = _o.get_node("LightSensor")
	_o.died.connect(func():
		morts[etape] = int(morts.get(etape, 0)) + 1
		_dire("morte en %s" % _o.global_position.snapped(Vector3.ONE * 0.01)))
	_nav.ombre = _o
	_nav.zone = Rect2(ZONE.position.x, ZONE.position.z, ZONE.size.x, ZONE.size.z)
	_nav.vers_monde = func(x: float, z: float, h: float) -> Vector3: return Vector3(x, h, z)
	_nav.lumiere = func(x: float, z: float) -> float: return _capteur.measure_at(Vector3(x, 0.0, z))


func ranger() -> void:
	_lacher_tout()
	await _fermer()


func finir() -> bool:
	for essai in 18:
		await _revivre()
		if _n._fini:
			return true
		if _n._pile_renversee:
			await _filer()
		else:
			await _renverser_les_livres()
		if _n._fini:
			return true
		if essai % 6 == 5:
			recommence += 1
			_dire("coincé à « %s » : R" % etape)
			await appuyer_sur_r()
	return false


## La carte de la pièce, meubles compris, pour la flaque ou pour elle debout.
func carte_plate() -> Carte:
	var c := Carte.new()
	c.construire(_o, ZONE, 0.05)
	return c


func carte_debout() -> Carte:
	var c := Carte.new()
	c.rayon = 0.03
	c.garde = 0.2
	c.saut = 0.42
	c.marche = 0.06
	c.construire(_o, ZONE, 0.05)
	return c


func total_morts() -> int:
	var n := 0
	for e in morts:
		n += morts[e]
	return n


## Ce qui doit être revenu à la normale une fois la scène des livres finie. « » si tout va.
func de_travers() -> String:
	if not is_equal_approx(Engine.time_scale, 1.0):
		return "le temps est resté à %.2f" % Engine.time_scale
	if _n.find_child("Cinematique*", true, false) != null:
		return "la scène n'est pas finie"
	var cam := root.get_viewport().get_camera_3d()
	if cam == null or cam.name != &"CAM_Chambre":
		return "la caméra est restée sur %s" % (cam.name if cam else "rien")
	if _n._pile_renversee and not _n._lampe_tombee:
		return "les livres sont tombés, pas la lampe"
	return ""


# --- Les étapes ---------------------------------------------------------------------

func _renverser_les_livres() -> void:
	var debout := _o.form == ShadowController.Form.HUMAN
	if not (debout and _o.global_position.y > 0.7 and _o.global_position.x > 3.6):
		if _o.global_position.y > 0.1 and not await _descendre():
			return
		etape = "jusque sous le bureau"
		# Un joueur suit les objets ; le détour par le bord du tapis, plus sûr, ne se voit pas.
		if maladresse > 0.0 and not await _d_objet_en_objet():
			return
		if not await _aller_a(SOUS_BUREAU):
			return
		etape = "se dresser sous le bureau"
		await _hesiter()
		if _o.form == ShadowController.Form.FLAT:
			await _appui(&"transform")
			await _images(40)
		if _o.form != ShadowController.Form.HUMAN:
			_dire("refusé : %s" % _o.get_transform_block_reason())
			return
		etape = "grimper par les tiroirs"
		await _droit(DEVANT_TIROIRS, 150)
		await _hesiter()
		for saut in 9:
			if _o.global_position.y > 0.7 or _o.is_dead:
				break
			_pousser(Vector2(0.0, -1.0).rotated(alea.randfn(0.0, 0.2) * maladresse))
			await _appui(&"jump")
			await _images(9)
			for i in 90:
				if _o.is_on_floor():
					break
				await physics_frame
			await _images(3)
		_lacher_tout()
		if _o.global_position.y < 0.7:
			_dire("pas monté : %s" % _o.global_position.snapped(Vector3.ONE * 0.01))
			return
	etape = "renverser les livres"
	await _hesiter()
	for ecart in [0.0, 0.05, 0.1, -0.05]:
		await _droit(Vector2(PILE.x + ecart, PILE.z), 120, 0.03)
		if _o.focus_activate == _n._interaction_pile:
			break
	if _o.focus_activate != _n._interaction_pile:
		_dire("pas de touche près des livres, en %s" % _o.global_position.snapped(Vector3.ONE * 0.01))
		return
	await _appui(&"interact")
	await _images(30)


## Tout droit d'une ombre à l'autre, en soufflant dans chacune.
func _d_objet_en_objet() -> bool:
	for k in 5:
		var ombre_de: Vector2 = OBJETS[k + 1]
		if _o.global_position.x > ombre_de.x - 0.05:
			continue
		etape = ["de la chaise au tambour", "à l'ombre du tambour", "du tambour au cube", "du cube à la poubelle", "de la poubelle au bureau"][k]
		var but := ombre_de + Vector2(alea.randfn(0.0, 0.03), alea.randfn(0.0, 0.03)) * maladresse
		await _droit(but, 260)
		if _fini():
			return false
		await _images(alea.randi_range(15, 90))
		if _fini():
			return false
	etape = "jusque sous le bureau"
	return true


func _filer() -> void:
	if _o.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
		await _images(30)
	# Les livres finissent de tomber.
	for i in 300:
		if _fini():
			return
		if _n._lampe_tombee and i > 60:
			break
		await physics_frame
	if _o.global_position.y > 0.1 and not await _descendre():
		return
	etape = "de là jusqu'à la porte"
	await _hesiter()
	if not await _aller_a(DEVANT_PORTE):
		return
	for i in 150:
		if _fini():
			break
		_pousser(Vector2(0.0, -1.0))
		await physics_frame
	_lacher_tout()


## D'un meuble au sol : du côté du plus court saut dans l'ombre, puis des autres.
func _descendre() -> bool:
	etape = "descendre d'un meuble"
	var ici := Vector2(_o.global_position.x, _o.global_position.z)
	var cotes: Array[Vector2] = []
	for k in 8:
		cotes.append(Vector2.from_angle(k * TAU / 8.0))
	cotes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _danger(ici, a) < _danger(ici, b))
	for c in cotes:
		for i in 130:
			if _fini() or _o.global_position.y < 0.1:
				break
			_pousser(c)
			await physics_frame
		_lacher_tout()
		await _images(20)
		if _o.is_dead:
			return false
		if _o.global_position.y < 0.1:
			return true
	_dire("reste perchée en %s" % _o.global_position.snapped(Vector3.ONE * 0.01))
	return false


func _danger(ici: Vector2, cote: Vector2) -> float:
	var somme := 0.0
	for k in range(1, 9):
		var p := ici + cote * 0.12 * k
		if not _nav.zone.has_point(p):
			return 1000.0 + somme - k
		var y := _o.global_position.y
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.05, p.y), Vector3(p.x, -0.1, p.y), _o.collision_mask, [_o.get_rid()])
		var h := _o.get_world_3d().direct_space_state.intersect_ray(q)
		var sol: float = h.position.y if h else y
		somme += _capteur.measure_at(Vector3(p.x, sol, p.y))
		if sol < 0.05:
			return somme
	return 100.0 + somme


# --- Les gestes ---------------------------------------------------------------------

## Au sol, par le chemin le moins éclairé. Vrai si elle y arrive vivante.
func _aller_a(but: Vector2) -> bool:
	var ici := Vector2(_o.global_position.x, _o.global_position.z)
	var chemin := _nav.trouver(ici, but)
	if chemin.is_empty():
		_dire("pas de chemin de %s à %s" % [ici.snapped(Vector2.ONE * 0.01), but])
		return false
	for k in range(2, chemin.size(), 3):
		var q := chemin[k]
		if maladresse > 0.0:
			q += Vector2(alea.randfn(0.0, 0.04), alea.randfn(0.0, 0.04)) * maladresse
			if alea.randf() < 0.05 * maladresse:
				await _images(alea.randi_range(8, 35))
		await _droit(q, 60)
		if _fini():
			return false
	return await _droit(but, 120)


func _droit(but: Vector2, images: int, assez := 0.05) -> bool:
	for i in images:
		var d := but - Vector2(_o.global_position.x, _o.global_position.z)
		if d.length() < assez or _fini():
			break
		_pousser(d.normalized() * clampf(d.length() / 0.08, 0.35, 1.0))
		await physics_frame
	_lacher_tout()
	return not _fini() and Vector2(_o.global_position.x, _o.global_position.z).distance_to(but) < maxf(assez, 0.1)


## Le stick vers (x, z) du monde, tel que la caméra le lit.
func _pousser(v: Vector2) -> void:
	var monde := Vector3(v.x, 0.0, v.y)
	var droite := _o._input_basis.x
	var arriere := _o._input_basis.z
	var s := Vector2(monde.dot(droite), monde.dot(arriere))
	for k in 4:
		var force: float = [s.x, -s.x, s.y, -s.y][k]
		if force > 0.01:
			Input.action_press(STICK[k], minf(force, 1.0))
		else:
			Input.action_release(STICK[k])


func _appui(a: StringName) -> void:
	Input.action_press(a)
	await _images(2)
	Input.action_release(a)
	await _images(1)


func appuyer_sur_r() -> void:
	var e := InputEventAction.new()
	e.action = &"reset_room"
	e.pressed = true
	Input.parse_input_event(e)
	await _images(20)


## Attend d'être revenue d'une mort, ou la fin d'une scène.
func _revivre() -> void:
	_lacher_tout()
	for i in 1100:
		if not _o.is_dead and not _o.is_in_action() and _n.find_child("Cinematique*", true, false) == null:
			break
		await physics_frame
	await _images(3)


func _hesiter(part := 1.0) -> void:
	if maladresse > 0.0:
		await _images(int(alea.randf_range(5.0, 45.0) * maladresse * part))


func _lacher_tout() -> void:
	for a in STICK + ([&"jump", &"sprint", &"grab", &"interact", &"transform", &"etirer"] as Array[StringName]):
		Input.action_release(a)


func _dire(quoi: String) -> void:
	if bavard:
		print("      %4.1f s  %s" % [Engine.get_physics_frames() / 60.0, quoi])
