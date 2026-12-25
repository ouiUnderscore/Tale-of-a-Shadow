extends "res://tools/tests/jardin_joue.gd"
## La gruge au jardin (voir gruge.gd). Elle dresse la carte des abris (là où l'on
## survit au projecteur) et cherche où l'on va en courant de l'un à l'autre dans le
## noir. Puis elle joue ce qu'elle a trouvé : la niche sans tirer la brouette, la
## sortie sans rouler le chariot.
##     bash tools/tests/personnage.sh gruge_jardin 1 60
## (graine ; secondes réelles)

const PAS := 0.1
## Par la clôture de droite : l'ombre du banc, celle du tronc, celle de la poutre.
const PAR_LA_CLOTURE: Array[Vector3] = [
	Vector3(9.6, 0, -1.5), Vector3(10.9, 0, -4.6), Vector3(9.6, 0, -8.4), NICHE]

var _abris := {}               # case -> vrai
var _ilots: Array = []         # listes de cases d'un même abri
var _triches := {}
var _essais := {"courir": 0, "étirer vers la niche": 0, "sortir": 0}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	alea.seed = int(args[0])
	var fin := Time.get_ticks_msec() + int(args[1]) * 1000
	await _se_controler()
	await preparer()
	var chaine := await _carte_des_abris()
	print("      %d abris ; en courant du perron, on en atteint %d, au plus loin z %.1f (la niche est à %.1f)" % [_ilots.size(), chaine.size(), _fond(chaine), NICHE.z])
	print("      sans la brouette, le plus long bond jusqu'à la niche fait %.1f m (on en court 4 dans un noir)" % _plus_long_bond())
	await _suivre(PAR_LA_CLOTURE)
	while Time.get_ticks_msec() < fin:
		var x := alea.randf()
		var ilot: Array = _ilots[chaine[alea.randi() % chaine.size()]]
		var depart: Vector2i = ilot[alea.randi() % ilot.size()]
		await _remettre()
		if x < 0.35:
			await _courir_loin(depart)
		elif x < 0.6:
			await _s_etirer_loin(depart)
		else:
			await _sortir_sans_chariot(depart, chaine)
	for t in _triches:
		print("TRICHE x%d %s\n      %s" % [_triches[t][0], t, _triches[t][1]])
	print("GRUGE : %s, %d raccourci(s)" % [_essais, _triches.size()])
	quit()


## La vraie solution avec les gestes de la triche.
func _se_controler() -> void:
	await preparer()
	_piece.chariot.position = _piece.chariot_but
	await _poser_au(NICHE, 0.2)
	await _vers_la_sortie(Vector3(3.75, 0, -10.4))
	print("%s ses gestes : la sortie %s, une fois le chariot en place" % ["OK   " if _dehors else "ÉCHEC", "atteinte" if _dehors else "ratée"])
	await ranger()


## Les cases où l'on survit au projecteur, groupées ; rend celles qu'on atteint du
## perron en courant pendant les noirs.
func _carte_des_abris() -> Array[int]:
	_piece.active = false
	_piece.appliquer(1.0)
	await _frames(3)
	for i in 112:
		for j in 121:
			var p := _place(Vector2i(i, j))
			if _capteur.measure_at(p) < _ombre.seuil_brulure and _ombre._tient_en(p + Vector3.UP * 0.02, 0.95):
				_abris[Vector2i(i, j)] = true
	_piece.active = true
	var vus := {}
	for c: Vector2i in _abris:
		if c in vus:
			continue
		var ilot: Array = []
		var file: Array[Vector2i] = [c]
		vus[c] = true
		while not file.is_empty():
			var k: Vector2i = file.pop_back()
			ilot.append(k)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if k + d in _abris and not k + d in vus:
					vus[k + d] = true
					file.append(k + d)
		_ilots.append(ilot)
	# À vol d'oiseau, donc plutôt trop généreux : l'essai joué tranchera.
	var portee: float = 0.8 * (_piece.periode - _piece.duree_projecteur) + 0.3
	var atteints: Array[int] = []
	for k in _ilots.size():
		if _ecart(_ilots[k], [_case(PORTE)]) < portee:
			atteints.append(k)
	var i := 0
	while i < atteints.size():
		for k in _ilots.size():
			if not k in atteints and _ecart(_ilots[k], _ilots[atteints[i]]) < portee:
				atteints.append(k)
		i += 1
	return atteints


## De la porte à la niche d'abri en abri (3 cases au moins : on doit pouvoir s'y
## poser) : le trajet dont le plus long bond est le plus court.
func _plus_long_bond() -> float:
	var lieux: Array = [[_case(PORTE)]]
	for ilot: Array in _ilots:
		if ilot.size() >= 3:
			lieux.append(ilot)
	var cout := {0: 0.0}
	var fait := {}
	while true:
		var m := -1
		for k: int in cout:
			if not k in fait and (m < 0 or cout[k] < cout[m]):
				m = k
		if m < 0:
			return INF
		if m > 0 and _ecart(lieux[m], [_case(NICHE)]) < 0.16:
			return cout[m]
		fait[m] = true
		for k in lieux.size():
			if not k in fait:
				cout[k] = minf(cout.get(k, INF), maxf(cout[m], _ecart(lieux[m], lieux[k])))
	return INF


## Un trajet joué d'un bout à l'autre, un bond par noir.
func _suivre(trajet: Array[Vector3]) -> void:
	await _remettre()
	await _poser_au(PORTE, _piece.duree_projecteur + 0.02)
	var debut := Engine.get_physics_frames()
	for but in trajet:
		await _courir(but)
		await _attendre_cycle(3.0)
		if _morte:
			return
	if _loin_de(NICHE) < 0.4:
		_noter("à la niche d'abri en abri, par la clôture, sans la brouette", "en %.0f s de jeu" % ((Engine.get_physics_frames() - debut) / 60.0))


func _ecart(a: Array, b: Array) -> float:
	var r := INF
	for p: Vector2i in a:
		for q: Vector2i in b:
			r = minf(r, Vector2(p - q).length() * PAS)
	return r


func _fond(ilots: Array[int]) -> float:
	var z := 0.0
	for k in ilots:
		for c: Vector2i in _ilots[k]:
			z = minf(z, _place(c).z)
	return z


## D'un abri, dans le noir, vers l'abri suivant le plus près de la niche.
func _courir_loin(depart: Vector2i) -> void:
	_essais["courir"] += 1
	var p := _place(depart)
	await _poser_au(p, _piece.duree_projecteur + 0.02)
	var but := NICHE
	if alea.randf() < 0.4:
		var ilot: Array = _ilots[alea.randi() % _ilots.size()]
		but = _place(ilot[alea.randi() % ilot.size()])
	await _courir(but)
	await _attendre_cycle(1.5)          # y survit-on ?
	if not _morte and _loin_de(NICHE) < 0.4 and p.z > -7.0:
		_noter("à la niche en courant, sans la brouette", "de %s" % p.snapped(Vector3.ONE * 0.01))


func _s_etirer_loin(depart: Vector2i) -> void:
	_essais["étirer vers la niche"] += 1
	var p := _place(depart)
	await _poser_au(p, 0.1)
	Input.action_press(&"etirer")
	await _frames(6)
	var bout := Vector3(alea.randf_range(4.5, 7.0), 0, alea.randf_range(-9.0, -6.0))
	for q: Vector3 in [bout, NICHE]:
		if _ombre.etiree:
			await _aller(q, 260)
	Input.action_release(&"etirer")
	await _frames(60)
	var fin := _ombre.global_position
	if not _morte and p.z > -5.0 and fin.z < -8.0:
		_noter("jusqu'à la niche en s'étirant, sans la brouette", "de %s à %s" % [p.snapped(Vector3.ONE * 0.01), fin.snapped(Vector3.ONE * 0.01)])


func _sortir_sans_chariot(depart: Vector2i, _chaine: Array[int]) -> void:
	_essais["sortir"] += 1
	# Une fois à la niche, tous les abris du fond sont permis.
	var p := _place(depart)
	for i in 80:
		var c: Vector2i = _abris.keys()[alea.randi() % _abris.size()]
		if _place(c).z < -7.0:
			p = _place(c)
			break
	await _poser_au(p, 0.1 if alea.randf() < 0.8 else _piece.periode - 0.6)
	await _vers_la_sortie(Vector3(alea.randf_range(2.4, 4.4), 0, alea.randf_range(-11.4, -9.8)))
	if _dehors:
		_noter("dehors sans rouler le chariot", "de %s" % p.snapped(Vector3.ONE * 0.01))


func _vers_la_sortie(par: Vector3) -> void:
	Input.action_press(&"etirer")
	await _frames(6)
	for q: Vector3 in [par, Vector3(3.0, 0, -12.5)]:
		if _ombre.etiree:
			await _aller(q, 320)
	Input.action_release(&"etirer")
	await _frames(40)
	if not _dehors and not _morte:
		await _aller(Vector3(3.0, 0, -12.8), 120)


func _remettre() -> void:
	_lacher_tout()
	await _revivre()
	remettre()
	for o in [_piece.brouette, _piece.chariot]:
		_piece.retenir_depart(o)


func _poser_au(p: Vector3, t: float) -> void:
	await _poser(p + Vector3.UP * 0.02)
	_piece.appliquer(t)
	await _frames(3)


func _noter(quoi: String, detail: String) -> void:
	if quoi in _triches:
		_triches[quoi][0] += 1
	else:
		_triches[quoi] = [1, detail]


func _place(c: Vector2i) -> Vector3:
	return Vector3(c.x * PAS, 0.0, -c.y * PAS)


func _case(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / PAS), roundi(-p.z / PAS))
