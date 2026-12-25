extends "res://tools/tests/cuisine_joue.gd"
## Le relou à la cuisine (voir relou.gd) :
##     bash tools/tests/personnage.sh relou_cuisine 0 9
## (premier cas ; nombre de cas ; un mot de plus et il raconte). « R » : il a dû
## recommencer la pièce, donc un joueur peut s'y retrouver coincé.

const CAS := [
	"rien touché", "banc contre la porte de la cave", "banc derrière la porte du frigo, à la poignée",
	"banc à l'abri du balai, frigo ouvert", "banc sur le trait du balai, frigo ouvert",
	"banc devant le placard, frigo ouvert", "seau lâché loin en pleine lumière", "morceau déjà pris, pièce neuve",
	"tout ouvert, on revient de mourir",
	"banc à l'abri du balai, frigo à ouvrir", "banc sur le trait du balai, frigo à ouvrir",
	"banc devant le placard, frigo à ouvrir", "banc où tourne la porte du frigo",
]
var _places: Array[Vector2] = []


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	bavard = args.size() > 2
	var rates := 0
	var coinces := 0
	var debut := int(args[0])
	for k in range(debut, debut + int(args[1])):
		var t := Time.get_ticks_msec()
		await preparer()
		if _places.is_empty():
			var forme := BoxShape3D.new()
			forme.size = _piece.BANC_TAILLE - Vector3(0, 0.1, 0)
			_places = _nav.ou_va(forme, _carte(_piece.banc), 0.22, [_piece.banc.get_rid(), _ombre.get_rid()])
		var quoi := await _installer(k)
		var ok := await finir()
		rates += 0 if ok else 1
		coinces += 1 if recommence > 0 else 0
		print("%s cas %d, %s : %d mort(s) %s%s (%.0f s)" % ["OK   " if ok else "ÉCHEC", k, quoi, total_morts(), morts,
				", R %d fois" % recommence if recommence else "", (Time.get_ticks_msec() - t) / 1000.0])
		if not ok:
			print("      arrêté à « %s » ; %s ; ombre %s" % [etape, _etat(), _carte(_ombre)])
		await ranger()
	print("RELOU : %s cas, %d échec(s), coincé %d fois (sorti avec R)" % [args[1], rates, coinces])
	quit()


func _installer(k: int) -> String:
	alea.seed = 1000 + k
	match k:
		1: _banc_a(Vector2(6.6, 5.5))
		2: _banc_a(Vector2(9.9, 3.8))
		3, 4, 5:
			_banc_a([Vector2(8.9, 4.5), Vector2(8.4, 4.85), Vector2(7.85, 5.2)][k - 3])
			_avoir_le_morceau()
			_frigo_ouvert()
		6, 8:
			_avoir_le_morceau()
			_frigo_ouvert()
			_placard_ouvert()
			if k == 6:
				_placer(_piece.seau, Vector2(7.6, 4.2))
			else:
				_poser(8.4, 3.75)
				await _frames(200)
		7: _avoir_le_morceau()
		9, 10, 11, 12:
			_banc_a([Vector2(8.9, 4.5), Vector2(8.4, 4.85), Vector2(7.85, 5.2), Vector2(9.7, 4.3)][k - 9])
			_avoir_le_morceau()
	if k >= CAS.size():
		_banc_a(_places[alea.randi() % _places.size()])
		var fait := alea.randi() % 4
		if fait > 0:
			_avoir_le_morceau()
		if fait > 1:
			_frigo_ouvert()
		if fait > 2:
			_placard_ouvert()
			if alea.randf() < 0.6:      # lâché où la main a pu l'emmener
				_placer(_piece.seau, _piece.SEAU_DEHORS + Vector2(alea.randf_range(-0.5, 0.3), alea.randf_range(-0.6, 0.1)))
	await _frames(20)
	await _libre()
	return (CAS[k] if k < CAS.size() else "au hasard") + " (" + _etat() + ")"


func _banc_a(p: Vector2) -> void:
	var mieux := p
	var loin := INF
	for q in _places:
		if q.distance_to(p) < loin:
			loin = q.distance_to(p)
			mieux = q
	_placer(_piece.banc, mieux)


func _etat() -> String:
	return "banc %s, seau %s, morceau %s, frigo %s, placard %s" % [_carte(_piece.banc).snapped(Vector2.ONE * 0.01),
			_carte(_piece.seau).snapped(Vector2.ONE * 0.01), "pris" if Monde.a(&"etirer") else "là-haut",
			"ouvert" if _piece.frigo_ouvert else "fermé", "ouvert" if _piece.placard_ouvert else "fermé"]
