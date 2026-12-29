extends "res://tools/tests/chambre_joue.gd"
## La gruge dans la chambre (voir gruge.gd). Elle veut sortir sans toucher aux livres.
## Elle calcule d'abord, sur toute la carte de lumière (sol et meubles), ce que coûte en
## encre le meilleur trajet jusqu'à la porte, d'abri en abri. Puis elle joue : en
## flaque, en sautant, en courant debout depuis le noir, du haut du bureau.
##     bash tools/tests/personnage.sh gruge_chambre 1 60
## (graine ; secondes réelles)

var _carte: Carte
var _voisins := {}
var _abris: Array[Vector3i] = []       # à l'ombre, et atteints vivante
var _noirs: Array[Vector3i] = []       # noir total, et la place de se dresser
var _venu := {}
var _sans_detour := false              # rester du côté des objets, sans passer par le tapis
var _triches := {}
var _essais := {}
var _plus_pres := {}                   # façon → [distance à la porte, d'où]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	alea.seed = int(args[0])
	seed(int(args[0]))
	var fin := Time.get_ticks_msec() + int(args[1]) * 1000
	await preparer()
	var ok := await finir()
	print("%s ses gestes : la sortie %s, une fois les livres renversés" % ["OK   " if ok else "ÉCHEC", "atteinte" if ok else "ratée"])
	await ranger()
	await preparer()
	_carte = carte_plate()
	await _calculer()
	while Time.get_ticks_msec() < fin:
		var x := alea.randf()
		if x < 0.4:
			await _en_flaque(alea.randf() < 0.4)
		elif x < 0.8:
			await _debout()
		else:
			await _du_bureau()
	for t in _triches:
		print("TRICHE x%d %s\n      %s" % [_triches[t][0], t, _triches[t][1]])
	for f in _plus_pres:
		print("      %s : %d essais, au plus près à %.2f m de la porte (%s)" % [f, _essais[f], _plus_pres[f][0], _plus_pres[f][1]])
	print("GRUGE : %d raccourci(s)" % _triches.size())
	quit()


## Le meilleur trajet du départ à une case qui convient : [part de l'encre perdue sur le
## dernier bond, ce bond]. À l'abri, on reprend son encre : on repart à zéro.
func meilleur_trajet(convient: Callable, encre := 1.0) -> Array:
	var depart := _carte.noeud(_o._spawn_transform.origin)
	var perdu := {depart: 0.0}
	var file := {depart: 0.0}
	var temps := _carte.pas / _o.flat_speed
	var mieux := INF
	var bout := depart
	_venu.clear()
	_abris.clear()
	while not file.is_empty():
		var n: Vector3i
		var m := INF
		for k: Vector3i in file:
			if file[k] < m:
				m = file[k]
				n = k
		file.erase(n)
		var p := _carte.position(n)
		if perdu[n] < mieux and convient.call(p):
			mieux = perdu[n]
			bout = n
		if not n in _voisins:
			_voisins[n] = _carte._voisins(n)
		for v in _voisins[n]:
			var q: Vector3i = v[0]
			var pq := _carte.position(q)
			if _sans_detour and pq.x > 2.3 and pq.z > -2.45:
				continue
			var pas := Vector2(pq.x - p.x, pq.z - p.z).length() / _carte.pas
			var brule := clampf((_carte.lumiere(q) - _o.seuil_brulure) / (_o.lumiere_reference - _o.seuil_brulure), 0.0, _o.brulure_max)
			# Au-delà de toute son encre, elle est morte ; on compte quand même, pour savoir de combien.
			var c: float = perdu[n] + brule * pas * temps / _o.light_death_time
			if brule <= 0.0 and c < encre:
				c = 0.0
				if not q in _abris:
					_abris.append(q)
			if c < float(perdu.get(q, INF)) - 1e-6 and c < 4.0:
				perdu[q] = c
				_venu[q] = n
				file[q] = c
	var trajet: Array[Vector3] = []
	var n := bout
	while n in _venu:
		trajet.push_front(_carte.position(n))
		if _carte.lumiere(n) < _o.seuil_brulure:
			break
		n = _venu[n]
	return [mieux, trajet]


## Combien d'encre il faudrait pour y arriver, en parts de celle qu'elle a. En dessous de
## 1, on passe ; loin en dessous, on passe facilement.
func encre_qu_il_faut(convient: Callable) -> float:
	var bas := 0.0
	var haut := 4.0
	while haut - bas > 0.03:
		var m := (bas + haut) * 0.5
		if meilleur_trajet(convient, m)[0] < m:
			haut = m
		else:
			bas = m
	return haut


func _calculer() -> void:
	var porte := _la_porte()
	var a_la_porte := func(p: Vector3) -> bool: return p.y < 0.1 and porte.has_point(Vector2(p.x, p.z))
	var au_bureau := func(p: Vector3) -> bool: return p.y < 0.1 and Vector2(p.x, p.z).distance_to(SOUS_BUREAU) < 0.2
	var porte_faut := encre_qu_il_faut(a_la_porte)
	var bureau_faut := encre_qu_il_faut(au_bureau)
	_sans_detour = true
	var objets_faut := encre_qu_il_faut(au_bureau)
	_sans_detour = false
	var r := meilleur_trajet(a_la_porte)
	var trajet: Array[Vector3] = r[1]
	for a in _abris:
		if _carte.lumiere(a) < _o.seuil_ombre_totale:
			_noirs.append(a)
	print("%s lampe debout, la porte demande %.2f fois l'encre qu'elle a ; le bureau, %.2f, et %.2f d'objet en objet (%d cases à l'abri, %d dans le noir)" % [
			"OK   " if porte_faut > 1.0 else "PASSERAIT", porte_faut, bureau_faut, objets_faut, _abris.size(), _noirs.size()])
	print("      dernier bond : de %s à %s, %.2f m" % [trajet[0].snapped(Vector3.ONE * 0.01), trajet[-1].snapped(Vector3.ONE * 0.01), trajet.size() * _carte.pas])
	var passe := 0
	for essai in 3:
		await _remettre(trajet[0])
		for i in 240:
			# Touche tenue : elle vise un peu plus loin sur le trajet, sans jamais ralentir.
			var ici := Vector2(_o.global_position.x, _o.global_position.z)
			var k := 0
			for j in trajet.size():
				if ici.distance_to(Vector2(trajet[j].x, trajet[j].z)) < ici.distance_to(Vector2(trajet[k].x, trajet[k].z)):
					k = j
			if _fini() or k >= trajet.size() - 1:
				break
			var vise: Vector3 = trajet[mini(k + 2 + essai, trajet.size() - 1)]
			_pousser((Vector2(vise.x, vise.z) - ici).normalized())
			await physics_frame
		for i in 60:
			if _fini():
				break
			_pousser(Vector2(0.0, -1.0))
			await physics_frame
		_lacher_tout()
		passe += 1 if _n._fini else 0
		print("      joué : %s en %s, encre %.2f" % ["SORTIE" if _n._fini else "morte" if _o.is_dead else "restée", _o.global_position.snapped(Vector3.ONE * 0.01), _o.ink])
		if _n._fini:
			await ranger()
			await preparer()
	if passe > 0:
		_triches["dehors sans toucher aux livres, par le meilleur trajet"] = [passe, "de %s" % trajet[0].snapped(Vector3.ONE * 0.01)]


## Jusqu'où la porte prend la flaque.
func _la_porte() -> Rect2:
	var porte := _n._decor.find_child("SET_Porte", true, false) as MeshInstance3D
	var b := porte.global_transform * porte.get_aabb()
	return Rect2(b.position.x, b.position.z - 0.2, b.size.x, 0.2 + b.size.z + _o.rayon_au_sol() + 0.02 + _carte.pas * 0.5)


func _en_flaque(en_sautant: bool) -> void:
	var d := _carte.position(_au_bord(_abris))
	await _remettre(d)
	if _o.is_lit:
		return
	await _foncer("en sautant" if en_sautant else "en flaque", d, en_sautant, false)


## Debout, elle court plus vite et saute plus haut ; dans la lumière, elle retombe.
func _debout() -> void:
	var d := _carte.position(_au_bord(_noirs))
	await _remettre(d)
	await _appui(&"transform")
	await _images(35)
	if _o.form != ShadowController.Form.HUMAN:
		return
	await _foncer("debout, en courant", d, alea.randf() < 0.7, true)


func _du_bureau() -> void:
	var d := Vector3(alea.randf_range(3.6, 4.2), 0.78, alea.randf_range(-3.9, -3.4))
	await _remettre(d)
	if _o.global_position.y < 0.6 or not _o.is_on_floor():
		return
	# En montant par les tiroirs, elle est debout, et l'encre pleine.
	if alea.randf() < 0.6:
		_o.set_form(ShadowController.Form.HUMAN, true)
	await _foncer("du haut du bureau", d, true, true)


## Vers la porte, tout droit ou par le chemin le moins éclairé.
func _foncer(facon: String, d: Vector3, en_sautant: bool, sprint: bool) -> void:
	_essais[facon] = int(_essais.get(facon, 0)) + 1
	var but := Vector2(alea.randf_range(2.2, 2.9), -3.95)
	var points: Array[Vector2] = []
	if alea.randf() < 0.5 and d.y < 0.1:
		var chemin := _nav.trouver(Vector2(d.x, d.z), but)
		for k in range(3, chemin.size(), 3):
			points.append(chemin[k])
	points.append(but)
	if sprint:
		Input.action_press(&"sprint")
	var pres := INF
	for p in points:
		for i in 200:
			var ici := Vector2(_o.global_position.x, _o.global_position.z)
			pres = minf(pres, ici.distance_to(Vector2(clampf(ici.x, 2.1, 3.0), -4.0)))
			if _fini() or ici.distance_to(p) < 0.06:
				break
			_pousser((p - ici).normalized())
			if en_sautant:
				if _o.is_on_floor() and i % 3 == 0:
					Input.action_press(&"jump")
				else:
					Input.action_release(&"jump")
			await physics_frame
		if _fini():
			break
	for i in 40:
		if _fini():
			break
		_pousser(Vector2(0.0, -1.0))
		await physics_frame
	_lacher_tout()
	if pres < float(_plus_pres.get(facon, [INF])[0]):
		_plus_pres[facon] = [pres, "de %s" % d.snapped(Vector3.ONE * 0.01)]
	if _n._fini:
		if not _n._lampe_tombee:
			var quoi := "dehors sans toucher aux livres, " + facon
			if quoi in _triches:
				_triches[quoi][0] += 1
			else:
				_triches[quoi] = [1, "de %s, encre %.2f" % [d.snapped(Vector3.ONE * 0.01), _o.ink]]
		await ranger()
		await preparer()


## Une case au hasard, plus souvent près de la porte : c'est de là qu'on triche.
func _au_bord(cases: Array[Vector3i]) -> Vector3i:
	var mieux: Vector3i = cases[alea.randi() % cases.size()]
	for k in alea.randi_range(0, 12):
		var c: Vector3i = cases[alea.randi() % cases.size()]
		var a := _carte.position(c)
		var b := _carte.position(mieux)
		if Vector2(a.x - 2.55, a.z + 4.0).length() < Vector2(b.x - 2.55, b.z + 4.0).length():
			mieux = c
	return mieux


func _remettre(p: Vector3) -> void:
	_lacher_tout()
	_o.respawn()
	_o.global_position = p + Vector3.UP * 0.02
	_o.velocity = Vector3.ZERO
	_o.invincible = true
	await _images(10)
	_o.invincible = false
	_o._set_ink(1.0)
