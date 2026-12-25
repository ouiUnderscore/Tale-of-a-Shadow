extends "res://tools/tests/jardin_joue.gd"
## Le relou au jardin (voir relou.gd) :
##     bash tools/tests/personnage.sh relou_jardin 0 8
## (premier cas ; nombre de cas ; un mot de plus et il raconte). « R » : il a dû
## recommencer la pièce, donc un joueur peut s'y retrouver coincé.

const CAS := [
	"rien touché", "à la porte, le projecteur s'allume", "brouette tirée à moitié", "chariot roulé à moitié",
	"à la niche, brouette revenue au départ", "chariot en place, on repart de la porte",
	"mort en tirant la brouette", "abri noté sous le banc",
]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	bavard = args.size() > 2
	var rates := 0
	var coinces := 0
	var debut := int(args[0])
	for k in range(debut, debut + int(args[1])):
		var t := Time.get_ticks_msec()
		await preparer()
		var quoi := await _installer(k)
		var ok := await finir()
		rates += 0 if ok else 1
		coinces += 1 if recommence > 0 else 0
		print("%s cas %d, %s : %d mort(s) %s%s (%.0f s)" % ["OK   " if ok else "ÉCHEC", k, quoi, total_morts(), morts,
				", R %d fois" % recommence if recommence else "", (Time.get_ticks_msec() - t) / 1000.0])
		if not ok:
			print("      arrêté à « %s » ; %s" % [etape, _etat()])
		await ranger()
	print("RELOU : %s cas, %d échec(s), coincé %d fois (sorti avec R)" % [args[1], rates, coinces])
	quit()


func _installer(k: int) -> String:
	alea.seed = 1000 + k
	match k:
		1: _piece.appliquer(0.1)
		2: _rouler(_piece.brouette, 0.5)
		3:
			_rouler(_piece.brouette, 1.0)
			_rouler(_piece.chariot, 0.5)
			await _a_l_abri(NICHE)
		4: await _a_l_abri(NICHE)
		5:
			_rouler(_piece.brouette, 1.0)
			_rouler(_piece.chariot, 1.0)
		6:
			await _a_l_abri(DERRIERE)
			_rouler(_piece.brouette, 0.6)
			await _poser_vite(PELOUSE)
			await _frames(200)
		7: await _a_l_abri(SOUS_BANC)
	if k >= CAS.size():
		_rouler(_piece.brouette, alea.randf())
		_rouler(_piece.chariot, alea.randf() if alea.randf() < 0.5 else 0.0)
		_piece.appliquer(1.0)
		await _frames(3)
		for i in 60:
			var p := Vector3(alea.randf_range(0.4, 11.0), 0.02, alea.randf_range(-11.5, -0.6))
			if _capteur.measure_at(p) < _ombre.seuil_ombre_totale and _ombre._tient_en(p, 1.0):
				await _a_l_abri(p)
				break
		_piece.appliquer(alea.randf() * _piece.periode)
	return (CAS[k] if k < CAS.size() else "au hasard") + " (" + _etat() + ")"


func _rouler(corps: Node3D, part: float) -> void:
	var a: Vector3 = _piece.brouette_depart if corps == _piece.brouette else _piece.chariot_depart
	var b: Vector3 = _piece.brouette_but if corps == _piece.brouette else _piece.chariot_but
	corps.position = a.lerp(b, part)
	_piece.retenir_depart(corps)


## Dans cet abri quand le projecteur s'allume : il devient le point de retour.
func _a_l_abri(p: Vector3) -> void:
	_piece.appliquer(_piece.periode - 0.3)
	_poser_vite(p)
	await _frames(40)


func _poser_vite(p: Vector3) -> void:
	_ombre.global_position = p + Vector3.UP * 0.02
	_ombre.velocity = Vector3.ZERO


func _etat() -> String:
	return "ombre %s, brouette %.2f, chariot %.2f, t %.1f" % [_ombre.global_position.snapped(Vector3.ONE * 0.1),
			_piece.brouette.position.distance_to(_piece.brouette_depart), _piece.chariot.position.distance_to(_piece.chariot_depart), _piece._t]
