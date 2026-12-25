extends "res://tools/tests/salon_joue.gd"
## Le relou : il met le hall et le salon dans un état bizarre mais possible (pouf
## dans un coin ou contre la porte, fauteuil à moitié roulé, partie quittée puis
## reprise), puis il insiste jusqu'à finir. S'il n'y arrive pas, on tient peut-être un
## point de non-retour, ou une faiblesse de son jeu : à regarder à la main.
##     godot --headless --fixed-fps 60 --path . -s res://tools/tests/relou.gd -- 0 4
## (premier cas ; nombre de cas ; un mot de plus et il raconte). De 0 à 9, des cas choisis ; ensuite, au hasard,
## toujours les mêmes pour un même numéro.

const CAS := [
	"rien touché", "pouf dans le coin de la façade", "pouf dans le coin du fond", "pouf contre la porte, déjà déverrouillée",
	"pouf passé dans le hall", "fauteuil à moitié roulé", "fauteuil au bout, pouf derrière lui",
	"antenne tombée avant d'ouvrir", "tout fait, mais fusible sur l'entrée", "partie quittée et reprise au milieu",
]
var _places: Array[Vector2] = []


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var rates := 0
	bavard = args.size() > 2
	var debut := int(args[0])
	for k in range(debut, debut + int(args[1])):
		var t := Time.get_ticks_msec()
		await preparer()
		if _places.is_empty():
			_places = _ou_va_le_pouf()
		var quoi := await _installer(k)
		var ok := await finir()
		rates += 0 if ok else 1
		print("%s cas %d, %s : %d mort(s) %s (%.0f s)" % ["OK   " if ok else "ÉCHEC", k, quoi, total_morts(), morts, (Time.get_ticks_msec() - t) / 1000.0])
		if not ok:
			print("      arrêté à « %s » ; %s ; ombre %.2f %.2f" % [etape, _etat(), _x(), _y()])
		await ranger()
	print("RELOU : %d cas, %d échec(s)" % [int(args[1]), rates])
	quit()


func _installer(k: int) -> String:
	alea.seed = 1000 + k
	match k:
		1: _placer(Vector2(-6.4, 5.6))
		2: _placer(Vector2(-6.4, 0.8))
		3:
			_placer(Vector2(-0.35, 4.3))
			_piece.deverrouillee = true
		4:
			_piece.deverrouillee = true
			_placer(Vector2(-1.5, 3.0))
			await _frames(150)
			_piece.pouf.global_position = _piece._m(1.5, 4.6, _piece.pouf.global_position.y)
		5: _fauteuil(0.6)
		6:
			_fauteuil(1.2)
			_placer(FAUTEUIL)
		7: _piece._tomber_antenne()
		8:
			_piece.deverrouillee = true
			_placer(Vector2(-1.5, 3.0))
			_fauteuil(1.2)
			_piece._tomber_antenne()
		9: await _reprendre()
	if k >= CAS.size():
		_piece.deverrouillee = alea.randf() < 0.4
		_placer(_places[alea.randi() % _places.size()])
		_fauteuil(alea.randf() * 1.2 if alea.randf() < 0.6 else 0.0)
		if alea.randf() < 0.25:
			_piece._tomber_antenne()
		else:
			_piece.chaine = _piece.CHAINES[alea.randi() % 3]
		_piece.fusible = [&"entree", &"salon", &"cave"][alea.randi() % 3]
		_piece.appliquer()
		if alea.randf() < 0.3:
			await _reprendre()
	await _frames(130)
	await _libre()
	return (CAS[k] if k < CAS.size() else "au hasard") + " (" + _etat() + ")"


## On part par la bonde, on revient par la cuisine : la pièce est refaite, et
## retrouve ce qu'elle avait noté.
func _reprendre() -> void:
	_piece._laisser()
	var etat: Dictionary = Monde.lire("maison/etat", {}).duplicate(true)
	_niveau.queue_free()
	await _frames(4)
	await preparer()
	_piece._retrouver(etat)
	_piece.appliquer()


func _placer(p: Vector2) -> void:
	var mieux := p
	var loin := INF
	for q in _places:
		if q.distance_to(p) < loin:
			loin = q.distance_to(p)
			mieux = q
	_piece.pouf.global_position = _piece._m(mieux.x, mieux.y, _piece.pouf.global_position.y)


func _fauteuil(z: float) -> void:
	_piece.fauteuil.global_position.z = _piece.fauteuil.get_node("Prise").origine.z + z


## Partout où l'on peut pousser le pouf depuis sa place, porte fermée.
func _ou_va_le_pouf() -> Array[Vector2]:
	var q := _forme_du_pouf()
	var espace := _ombre.get_world_3d().direct_space_state
	var depart := Vector2i((_pouf() / PAS).round())
	var vus := {depart: true}
	var file: Array[Vector2i] = [depart]
	var r: Array[Vector2] = []
	while not file.is_empty():
		var c: Vector2i = file.pop_back()
		r.append(Vector2(c) * PAS)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if n in vus:
				continue
			vus[n] = true
			if _tient(espace, q, n):
				file.append(n)
	return r


func _etat() -> String:
	return "pouf %s, fauteuil %.2f, porte %s, antenne %s, fusible %s, chaîne %s" % [_pouf(), _roule(),
			"ouverte" if _piece.porte_ouverte else ("à %.0f°" % _piece.angle_porte if _piece.deverrouillee else "fermée"),
			"tombée" if _piece.antenne_tombee else "en place", _piece.fusible, _piece.chaine]
