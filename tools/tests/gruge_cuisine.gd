extends "res://tools/tests/cuisine_joue.gd"
## La gruge à la cuisine (voir gruge.gd) : le morceau sans le banc, le frigo sans
## le morceau, le placard sans le frigo, la cave sans le seau.
##     bash tools/tests/personnage.sh gruge_cuisine 1 60
## (graine ; secondes réelles)

const CAVE := Vector2(6.1, 5.8)

var _essais := {"morceau": 0, "frigo": 0, "placard": 0, "cave": 0}
var _triches := {}
var _recit := ""


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	alea.seed = int(args[0])
	var fin := Time.get_ticks_msec() + int(args[1]) * 1000
	await _se_controler()
	while Time.get_ticks_msec() < fin:
		var but: String = _essais.keys()[alea.randi() % 4]
		await preparer()
		for i in 6:
			_essais[but] += 1
			_recit = ""
			match but:
				"morceau": await _voler_le_morceau()
				"frigo": await _forcer_le_frigo()
				"placard": await _se_glisser_au_placard()
				"cave": await _filer()
			_lacher_tout()
			await _frames(50)
			if _regarder(but) or Time.get_ticks_msec() > fin:
				break
			await _revenir()
		await ranger()
	for t in _triches:
		print("TRICHE x%d %s\n      %s" % [_triches[t][0], t, _triches[t][1]])
	print("GRUGE : %s, %d raccourci(s)" % [_essais, _triches.size()])
	quit()


## La vraie solution, avec les gestes de la triche : sinon « aucun raccourci » ne
## voudrait rien dire.
func _se_controler() -> void:
	await preparer()
	_placer(_piece.banc, DEVANT_BUFFET)
	_poser(7.35, 3.2)
	await _frames(20)
	await _se_dresser()
	await _sauter(7.02, 3.2)
	await _sauter(6.64, 3.07)
	await _frames(40)
	var morceau: bool = Monde.a(&"etirer")
	await ranger()
	await preparer()
	_avoir_le_morceau()
	_frigo_ouvert()
	await _depuis(A_L_ABRI)
	await _tendre([Vector2(7.65, 5.55)])
	var placard := _carte(_ombre).y > 5.42
	_placard_ouvert()
	_placer(_piece.seau, Vector2(8.41, 4.82))
	await _frames(20)
	await _libre()
	await _depuis(Vector2(8.95, 4.6))
	await _tendre([CAVE])
	await _aller(6.0, 5.7, 60)
	print("%s ses gestes : le morceau %s, le placard %s, la cave %s" % (["OK   " if morceau and placard and _piece.reussi else "ÉCHEC"]
			+ [morceau, placard, _piece.reussi].map(func(b: bool) -> String: return "atteint" if b else "raté")))
	await ranger()


## Du sol, d'un meuble, de l'évier : en sautant partout, sans toucher au banc.
func _voler_le_morceau() -> void:
	var haut := alea.randf() < 0.4
	if not haut:
		await _depuis(Vector2(alea.randf_range(6.9, 7.6), alea.randf_range(2.3, 4.0)))
	_recit = "de %s, %s" % [_carte(_ombre).snapped(Vector2.ONE * 0.01), "par les meubles" if haut else "du sol"]
	if alea.randf() < 0.7:
		await _se_dresser()
		_recit += ", debout"
	for i in 6:
		var p := Vector2(6.64, 3.07) + Vector2(alea.randf_range(-0.2, 0.2), alea.randf_range(-0.5, 0.5))
		if haut and i < 4:
			p = Vector2(alea.randf_range(6.6, 9.0), 5.7)
		await _sauter(p.x, p.y)


func _forcer_le_frigo() -> void:
	await _depuis(POIGNEE + Vector2(alea.randf_range(-0.5, 0.4), alea.randf_range(-0.5, 0.4)))
	_recit = "de %s" % _carte(_ombre).snapped(Vector2.ONE * 0.01)
	await _se_dresser()
	for i in 4:
		Input.action_press(&"jump")
		for j in 30:
			_diriger(_piece._poignee.global_position - _ombre.global_position + Vector3(0.001, 0, 0))
			await physics_frame
			if j % 5 == 4:
				Input.action_press(&"interact")
			elif j % 5 == 1:
				Input.action_release(&"interact")
		_lacher_tout()
		await _frames(10)


## Frigo entrouvert, en rentrant de plus loin ; ou frigo ouvert, à pied.
func _se_glisser_au_placard() -> void:
	if not Monde.a(&"etirer"):
		_avoir_le_morceau()
	if not _piece.frigo_ouvert and alea.randf() < 0.3:
		_frigo_ouvert()
	var a_pied: bool = _piece.frigo_ouvert
	await _depuis(Vector2(alea.randf_range(7.4, 8.6), alea.randf_range(4.6, 5.3)) if a_pied else _au_hasard())
	_recit = "frigo %s, de %s" % ["ouvert, à pied" if a_pied else "entrouvert, étirée", _carte(_ombre).snapped(Vector2.ONE * 0.01)]
	var x := alea.randf_range(7.55, 8.25)
	if a_pied:
		await _aller(x, 5.2, 120)
		await _aller(x, 5.8, 90)
	else:
		await _tendre([Vector2(x, 5.2), Vector2(x, 5.7)])


## La porte de la cave, le seau pas encore tiré.
func _filer() -> void:
	if not Monde.a(&"etirer"):
		_avoir_le_morceau()
		var etat := alea.randi() % 3
		if etat > 0:
			_frigo_ouvert()
		if etat > 1:
			_placard_ouvert()
		await _frames(10)
	await _depuis(_au_hasard())
	_recit = "frigo %s, placard %s, de %s" % ["ouvert" if _piece.frigo_ouvert else "entrouvert", "ouvert" if _piece.placard_ouvert else "fermé", _carte(_ombre).snapped(Vector2.ONE * 0.01)]
	if alea.randf() < 0.35:
		_recit += ", à pied puis étirée au bout"
		await _aller(6.7, 5.6, 300)
	if not _ombre.is_dead:
		var par := Vector2(alea.randf_range(6.6, 8.0), alea.randf_range(4.4, 5.5))
		await _tendre([par, CAVE] if alea.randf() < 0.5 else [CAVE])
		await _aller(6.0, 5.7, 40)


func _au_hasard() -> Vector2:
	return Vector2(alea.randf_range(6.6, 10.6), alea.randf_range(2.3, 5.3))


## La pose là, si l'on peut y aller à pied (gagne du temps).
func _depuis(p: Vector2) -> void:
	await _libre()
	await _forme_plate()
	var chemin := _nav.trouver(Vector2(8.55, 5.15), p, false)
	if not chemin.is_empty():
		_poser(chemin[-1].x, chemin[-1].y)
	await _frames(20)
	await _libre()
	if p in [A_L_ABRI, Vector2(8.95, 4.6)]:
		await _aller(p.x, p.y, 60)
	await _frames(40)


func _tendre(points: Array) -> void:
	Input.action_press(&"etirer")
	await _frames(5)
	for p: Vector2 in points:
		for i in 420:
			if not _ombre.etiree:
				return
			var d: Vector3 = _piece._m(p.x, p.y) - _ombre.global_position
			d.y = 0.0
			if d.length() < 0.05:
				break
			if i > 150 and i % 40 > 30:      # elle tâtonne
				d = d.rotated(Vector3.UP, alea.randf_range(-1.2, 1.2))
			_diriger(d)
			await physics_frame
	_relacher()
	await _frames(40)
	Input.action_release(&"etirer")
	await _frames(40)


func _revenir() -> void:
	await _libre()
	_ombre.respawn()
	await _frames(20)
	await _libre()


func _regarder(but: String) -> bool:
	var quoi := ""
	match but:
		"morceau": quoi = "le morceau sans le banc" if Monde.a(&"etirer") else ""
		"frigo": quoi = "le frigo sans le morceau" if _piece.frigo_ouvert else ""
		"placard": quoi = "dans le placard sans l'ombre du balai" if _carte(_ombre).y > 5.42 and _ombre.global_position.y < 0.3 and _carte(_ombre).x > 7.4 else ""
		"cave": quoi = "à la cave sans tirer le seau" if _piece.reussi else ""
	if quoi == "":
		return false
	if quoi in _triches:
		_triches[quoi][0] += 1
	else:
		_triches[quoi] = [1, _recit]
	return true
