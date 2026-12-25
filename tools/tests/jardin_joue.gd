extends "res://tests/test_jardin.gd"
## Un joueur qui finit le jardin depuis n'importe quel état, sans se téléporter :
## la base des robots du jardin (voir LISEZMOI.md). Il attend le noir pour courir
## et le projecteur pour s'étirer. Coincé, il recommence (R) ; `recommence` le compte.

const Chemin := preload("res://tools/tests/chemin.gd")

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
## Vrai si l'on est à l'abri du projecteur (la porte n'en est pas un).
var _sous_un_abri := false


func preparer() -> void:
	Monde.chemin = "user://%s.cfg" % get_script().resource_path.get_file().get_basename()
	PenseeAVenir.actives = false
	Monde.reinitialiser()
	Monde.noter("jardin/vu", true)
	Monde.recuperer(&"goutte_hotte", &"etirer")
	Monde.passer(HALL, JARDIN, &"Entree_Hall")
	morts = {}
	etape = ""
	recommence = 0
	_morte = false
	_dehors = false
	_sous_un_abri = false
	_niveau = (load(JARDIN) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(20)
	_niveau.set(&"monde_continu", false)
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_ombre.died.connect(func():
		_morte = true
		_sous_un_abri = _ombre._spawn_transform.origin.distance_to(PORTE) > 1.0
		morts[etape] = int(morts.get(etape, 0)) + 1
		_dire("morte en %s, t %.1f" % [_ombre.global_position.snapped(Vector3.ONE * 0.01), _piece._t]))
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			_sortie = z
	_sortie.reached.connect(func(): _dehors = true)
	_nav.ombre = _ombre
	_nav.pas = 0.1
	_nav.zone = Rect2(0.0, 0.1, 11.4, 12.2)
	_nav.vers_monde = func(x: float, y: float, h: float) -> Vector3: return Vector3(x, h, -y)
	_nav.lumiere = func(x: float, y: float) -> float: return _capteur.measure_at(Vector3(x, 0.0, -y))
	_piece.appliquer(_piece.depart_cycle)


func ranger() -> void:
	_lacher_tout()
	_niveau.queue_free()
	await _frames(4)


func finir() -> bool:
	var fait := 0
	for essai in 24:
		await _revivre()
		if _dehors:
			return true
		var z := _ombre.global_position.z
		if z < -7.4:
			if _piece.chariot.position.distance_to(_piece.chariot_but) > 0.05:
				await _rouler_le_chariot()
			else:
				await _filer()
		elif _piece.brouette.position.distance_to(_piece.brouette_but) > 0.14:
			# Plus près du but, on ne tient plus debout derrière elle, mais son
			# ombre touche déjà la balançoire.
			await _tirer_la_brouette()
		else:
			await _longer_la_balancoire()
		fait += 1
		if fait == 10 and not _dehors:
			fait = 0
			recommence += 1
			_dire("coincé à « %s » : R" % etape)
			var e := InputEventAction.new()
			e.action = &"reset_room"
			e.pressed = true
			Input.parse_input_event(e)
			await _frames(60)
	return _dehors


func total_morts() -> int:
	var n := 0
	for e in morts:
		n += morts[e]
	return n


# --- Les étapes ---------------------------------------------------------------------

func _tirer_la_brouette() -> void:
	etape = "derrière la brouette"
	var ou: Vector3 = _piece.brouette.position + DERRIERE - _piece.brouette_depart
	if not await _courir(ou):
		return
	etape = "tirer la brouette"
	await _appui(&"transform")
	await _frames(40)
	await _hesiter()
	await _appui(&"grab")
	if _ombre.held != null:
		await _aller(Vector3(7.12, 0.0, -4.2), 260)
		await _appui(&"grab")
	if _ombre.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
	await _frames(30)
	_dire("brouette %s" % _piece.brouette.position.snapped(Vector3.ONE * 0.01))


func _longer_la_balancoire() -> void:
	etape = "à l'ombre de la brouette"
	if _ombre.global_position.distance_to(Vector3(7.0, 0, -3.8)) > 0.35 and not await _courir(Vector3(7.0, 0.0, -3.8)):
		return
	etape = "s'étirer le long de la balançoire"
	await _attendre_cycle(0.25)
	await _hesiter()
	if _morte:
		return
	await _etirer()
	_dire("bout de la balançoire %s" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	if _morte or _ombre.global_position.z > -8.0:
		return
	etape = "du bout de la balançoire à la niche"
	await _courir(NICHE)


func _rouler_le_chariot() -> void:
	etape = "jusqu'à la niche"
	if _loin_de(NICHE) > 0.12 and not await _courir(NICHE):
		return
	etape = "rouler le chariot"
	await _attendre_cycle(0.25)
	await _hesiter()
	Input.action_press(&"etirer")
	await _frames(6)
	var c: Vector3 = _piece.chariot.position
	await _aller(c + Vector3(0.35, 0.0, 0.0), 260)
	await _hesiter(0.3)
	await _appui(&"grab")
	await _aller(Vector3(4.1, 0.0, -10.9), 330)
	await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(60)
	_dire("chariot %s" % _piece.chariot.position.snapped(Vector3.ONE * 0.01))


func _filer() -> void:
	etape = "jusqu'à la niche"
	if _loin_de(NICHE) > 0.12 and not await _courir(NICHE):
		return
	etape = "s'étirer sous le portillon"
	await _attendre_cycle(0.25)
	await _hesiter()
	Input.action_press(&"etirer")
	await _frames(6)
	await _aller(Vector3(3.75, 0.0, -10.4), 300)
	await _aller(Vector3(3.0, 0.0, -12.5), 400)
	Input.action_release(&"etirer")
	await _frames(40)
	_dire("dehors %s, en %s" % [_dehors, _ombre.global_position.snapped(Vector3.ONE * 0.01)])


# --- Les gestes ---------------------------------------------------------------------

func _loin_de(p: Vector3) -> float:
	return Vector2(_ombre.global_position.x - p.x, _ombre.global_position.z - p.z).length()


## Attend le noir, puis court par le plus court chemin. Vrai s'il y arrive vivant.
func _courir(but: Vector3) -> bool:
	# Là où l'on brûlerait, on n'attend pas le noir suivant.
	var abri: bool = _piece._projecteur.visible and not _ombre.is_lit or _sous_un_abri
	if _piece._t < _piece.duree_projecteur or (abri and _piece._t > _piece.duree_projecteur + 1.2):
		await _attendre_cycle(_piece.duree_projecteur + 0.05)
	if _morte:
		return false
	if _ombre.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
		await _frames(20)
	await _hesiter(0.6)
	var ici := Vector2(_ombre.global_position.x, -_ombre.global_position.z)
	var chemin := _nav.trouver(ici, Vector2(but.x, -but.z), false)
	if chemin.is_empty():
		_dire("pas de chemin de %s à %s" % [ici, but])
		return false
	for k in range(3, chemin.size(), 4):
		var q := chemin[k]
		if maladresse > 0.0:
			q += Vector2(alea.randfn(0.0, 0.06), alea.randfn(0.0, 0.06)) * maladresse
			if alea.randf() < 0.04 * maladresse:
				await _frames(alea.randi_range(8, 35))
		await _aller(Vector3(q.x, 0.0, -q.y), 60)
	await _aller(but, 90)
	_sous_un_abri = not _morte and _loin_de(but) < 0.2
	return _sous_un_abri


## Attend d'être revenu d'une mort, ou la fin d'un plan.
func _revivre() -> void:
	for i in 900:
		if not _ombre.is_dead and not _ombre.is_in_action():
			break
		await physics_frame
	_morte = false
	_ombre.reformer()
	await _frames(3)


func _hesiter(part := 1.0) -> void:
	if maladresse > 0.0:
		await _frames(int(alea.randf_range(5.0, 45.0) * maladresse * part))


func _lacher_tout() -> void:
	for a in [&"move_right", &"move_left", &"move_back", &"move_forward", &"etirer", &"jump", &"grab", &"interact", &"transform"]:
		Input.action_release(a)


func _dire(quoi: String) -> void:
	if bavard:
		print("      %4d s  t %4.1f  %s" % [Time.get_ticks_msec() / 1000, _piece._t, quoi])
