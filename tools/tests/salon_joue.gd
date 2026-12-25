extends "res://tests/test_salon_refonte.gd"
## Un joueur qui finit le hall et le salon depuis n'importe quel état : la base
## du relou et de moufles. Il ne se téléporte pas : il cherche son chemin (cases
## de 10 cm), contourne les meubles et préfère l'ombre. Seul le fusible, à la
## cave, est posé pour lui.

const PAS := 0.1
const ZONE := Rect2(-7.0, 0.3, 12.6, 5.9)     # cotes de la carte : x, y
const TELECOMMANDE := Vector2(-2.75, 2.75)
const FAUTEUIL := Vector2(-5.8, 5.0)
const HALL := Vector2(4.9, 5.2)
const POUF := Vector2(-0.38, 4.6)

var alea := RandomNumberGenerator.new()
## 0 : gestes parfaits ; 1 : en retard, à côté, hésitant (moufles).
var maladresse := 0.0
var etape := ""
## étape → nombre de morts.
var morts := {}
var bavard := false
## Faux : le chemin le plus court, sans regarder la lumière (bien plus rapide).
var compte_la_lumiere := true


func preparer() -> void:
	Monde.chemin = "user://%s.cfg" % get_script().resource_path.get_file().get_basename()
	PenseeAVenir.actives = false
	Monde.reinitialiser()
	Monde.recuperer(&"etirer", &"etirer")
	_niveau = (load(SCENE) as PackedScene).instantiate()
	_niveau.monde_continu = false
	root.add_child(_niveau)
	current_scene = _niveau
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_ombre.died.connect(func(): morts[etape] = int(morts.get(etape, 0)) + 1)
	_piece._plan_perron_vu = true
	_piece._plan_courant_vu = true
	_piece._aide_vue = true
	_piece.fuite_venue = true
	_poser(HALL.x, HALL.y)
	await _frames(40)


func ranger() -> void:
	for a in [&"etirer", &"jump", &"grab", &"interact", &"transform"]:
		Input.action_release(a)
	_relacher()
	_niveau.queue_free()
	await _frames(4)
	morts = {}


## Finit la pièce ; faux si, après plusieurs essais, on n'est pas dehors.
func finir() -> bool:
	for essai in 4:
		if not _piece.porte_ouverte:
			await _ouvrir_la_porte()
		if _piece.porte_ouverte and not _piece.antenne_tombee:
			await _faire_tomber_l_antenne()
		if _piece.porte_ouverte and _piece.antenne_tombee:
			await _sortir()
		if _piece.reussi:
			return true
	return false


func total_morts() -> int:
	var n := 0
	for e in morts:
		n += morts[e]
	return n


# --- Les étapes ---------------------------------------------------------------------

## Fusible sur la cave : tout est noir. L'écharpe depuis le pouf, puis le pouf ôté.
func _ouvrir_la_porte() -> void:
	_piece.poser_fusible(&"cave")
	await _libre()
	if not _piece.deverrouillee:
		etape = "le pouf sous l'écharpe"
		await _pouf_vers(POUF, 0.1)
		etape = "l'écharpe"
		for essai in 3:
			if await _monter_sur_le_pouf():
				await _appui(&"interact")
				await _frames(80)
			if _piece.deverrouillee:
				break
	etape = "le pouf hors de la porte"
	for but in [Vector2(-0.5, 3.4), Vector2(-1.6, 4.3), Vector2(-1.4, 3.2)]:
		if _piece.porte_ouverte or not _piece.deverrouillee:
			break
		await _pouf_vers(but, 0.25)
		await _frames(100)
	await _libre()
	_dire("porte ouverte %s, pouf %s" % [_piece.porte_ouverte, _pouf()])


func _faire_tomber_l_antenne() -> void:
	await _degager([TELECOMMANDE, FAUTEUIL, HALL])
	etape = "du hall à la télécommande"
	await _marcher(HALL)
	_piece.poser_fusible(&"salon")
	await _libre()
	if _roule() < 1.15:
		await _mettre(&"dessin")
		etape = "derrière le fauteuil"
		await _marcher(FAUTEUIL)
		etape = "rouler le fauteuil"
		await _rouler()
	await _mettre(&"meteo")
	etape = "derrière le fauteuil"
	await _marcher(FAUTEUIL)
	etape = "la main vers l'antenne"
	await _hesiter()
	var touche := false
	Input.action_press(&"etirer")
	await _frames(10)
	for i in 900:
		_diriger(Vector3(0, 0, -1))
		await physics_frame
		if _ombre.main_etiree() == Vector3.INF:
			break
		var g: Grabbable = _ombre._dirige._cible
		if g and g.arrachable:
			touche = true
			break
	_relacher()
	if touche:
		await _hesiter(0.25)
		await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(130)
	await _libre()
	_dire("antenne tombée %s" % _piece.antenne_tombee)


## Le pouf gêne un passage ou une place : retour au fusible, le noir, et on l'ôte.
func _degager(places: Array) -> void:
	var gene := false
	for p: Vector2 in places:
		if _pouf().distance_to(p) < 0.55 or _chemin(HALL, p).is_empty():
			gene = true
	if not gene:
		return
	etape = "ôter le pouf du passage"
	if _piece.fusible != &"cave":
		if not await _marcher(HALL):
			_dire("impossible de revenir au fusible")
			return
		_piece.poser_fusible(&"cave")
		await _libre()
	for but in [Vector2(-1.6, 3.2), Vector2(1.6, 4.0)]:
		await _pouf_vers(but, 0.25)
		if _pouf().distance_to(but) < 0.3:
			break


func _sortir() -> void:
	await _degager([HALL, Vector2(2.62, 5.48)])
	if _piece.fusible != &"salon":
		await _marcher(HALL)
		_piece.poser_fusible(&"salon")
		await _libre()
	etape = "jusqu'au portemanteau"
	await _marcher(Vector2(2.62, 5.48))
	await _frames(30)
	etape = "sous la porte d'entrée"
	await _hesiter()
	Input.action_press(&"etirer")
	await _frames(4)
	await _aller(3.95, 5.93, 300)
	await _aller(4.35, 6.6, 250)
	await _frames(40)
	Input.action_release(&"etirer")
	await _frames(50)
	_dire("dehors %s" % _piece.reussi)


# --- Les gestes ---------------------------------------------------------------------

## Va à la télécommande et appuie jusqu'à la chaîne voulue.
func _mettre(chaine: StringName) -> void:
	if _piece.chaine == chaine or _piece.antenne_tombee:
		return
	etape = "jusqu'à la télécommande"
	await _marcher(TELECOMMANDE)
	for i in 5:
		if _piece.chaine == chaine:
			break
		await _hesiter()
		await _appui(&"interact")
		await _frames(50)
	_dire("chaîne %s" % _piece.chaine)


func _rouler() -> void:
	Input.action_press(&"etirer")
	await _frames(45)
	await _hesiter()
	await _appui(&"grab")
	for i in 300:
		if _roule() > 1.17 or _ombre.is_dead:
			break
		_diriger(Vector3(0, 0, 1))
		await physics_frame
	_relacher()
	await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(60)
	_dire("fauteuil roulé de %.2f m" % _roule())


func _roule() -> float:
	return _piece.fauteuil.global_position.z - _piece.fauteuil.get_node("Prise").origine.z


func _pouf() -> Vector2:
	var p: Vector3 = _piece.pouf.global_position
	return Vector2(p.x, -p.z).snapped(Vector2.ONE * 0.01)


## Amène le pouf à `marge` m du but, un tronçon droit à la fois, en contournant
## les meubles.
func _pouf_vers(but: Vector2, marge: float) -> void:
	var rate := 0
	for essai in 16:
		var p := _pouf()
		if p.distance_to(but) < marge or rate > 4:
			break
		var d := _troncon(p, but)
		if d == Vector2.ZERO:
			d = but - p
			d = Vector2(d.x, 0) if (absf(d.x) > absf(d.y)) != (rate % 2 == 1) else Vector2(0, d.y)
		var axe := d.normalized()
		var arrivee := p + d
		if d.length() < 0.03:
			rate += 1
			continue
		var saisi := false
		for cote in [-axe, axe, Vector2(axe.y, axe.x), -Vector2(axe.y, axe.x)]:
			var ici: Vector2 = p + cote * 0.42
			if not await _marcher(ici):
				_dire("    côté %s : pas pu y aller, en %.2f %.2f, chemin %d" % [cote, _x(), _y(), _chemin(Vector2(_x(), _y()), ici).size()])
				continue
			if not await _se_dresser():
				_dire("    côté %s : pas debout" % cote)
				continue
			_diriger(_monde(p) - _ombre.global_position)
			await _frames(5)
			_relacher()
			await _appui(&"grab")
			if _ombre.held != null:
				saisi = true
				break
			_dire("    côté %s : rien pris" % cote)
			await _forme_plate()
		if not saisi:
			_dire("  pouf %s, pas saisi" % p)
			rate += 1
			continue
		var avant := _pouf()
		for i in 700:
			if (arrivee - _pouf()).dot(axe) < 0.03:
				break
			if i % 90 == 89:
				if _pouf().distance_to(avant) < 0.05:
					break           # ça bloque
				avant = _pouf()
			_diriger(Vector3(axe.x, 0, -axe.y))
			await physics_frame
		_relacher()
		await _appui(&"grab")
		await _forme_plate()
		_dire("  pouf %s, poussé vers %s : %s" % [p, arrivee.snapped(Vector2.ONE * 0.01), _pouf()])
		if _pouf().distance_to(p) < 0.03:
			rate += 1
	_dire("pouf en %s (voulu %s)" % [_pouf(), but])


## Les cases (10 cm) où le pouf tient.
func _tient(espace: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, c: Vector2i) -> bool:
	var p := Vector2(c) * PAS
	if not ZONE.has_point(p):
		return false
	q.transform.origin = _piece._m(p.x, p.y, 0.15)
	return espace.intersect_shape(q, 1).is_empty()


func _forme_du_pouf() -> PhysicsShapeQueryParameters3D:
	var forme := CylinderShape3D.new()
	forme.radius = _piece.RAYON_POUF + 0.01
	forme.height = 0.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.collision_mask = _piece.pouf.collision_mask
	q.exclude = [_piece.pouf.get_rid(), _ombre.get_rid()]
	return q


const SENS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]


## Le premier tronçon droit du trajet du pouf, avec le moins de virages possible.
func _troncon(de: Vector2, a: Vector2) -> Vector2:
	var espace := _ombre.get_world_3d().direct_space_state
	var q := _forme_du_pouf()
	var but := Vector2i((a / PAS).round())
	var depart := Vector2i((de / PAS).round())
	var tient := {}
	# Du but vers le pouf : le dernier virage trouvé donne le premier tronçon.
	var files: Array = [[]]
	for s in 4:
		files[0].append(Vector3i(but.x, but.y, s))
	var vus := {}
	var n := 0
	while n < files.size():
		for e: Vector3i in files[n]:
			if e in vus:
				continue
			vus[e] = n
			var c := Vector2i(e.x, e.y)
			for s in 4:
				var v := Vector3i(c.x + SENS[s].x, c.y + SENS[s].y, s)
				var w := Vector2i(v.x, v.y)
				if v in vus:
					continue
				if w not in tient:
					tient[w] = w == depart or _tient(espace, q, w)
				if tient[w]:
					var cout := n + 1 + (0 if s == e.z else 12)
					while files.size() <= cout:
						files.append([])
					files[cout].append(v)
		n += 1
	var sens := -1
	for s in 4:
		var v := Vector3i(depart.x, depart.y, s)
		if v in vus and (sens < 0 or vus[v] < vus[Vector3i(depart.x, depart.y, sens)]):
			sens = s
	if sens < 0 or depart == but:
		return Vector2.ZERO
	# On redescend tout droit tant que le coût baisse d'une case.
	var c := depart
	while c != but:
		var suite := c - SENS[sens]
		var ici := Vector3i(c.x, c.y, sens)
		var apres := Vector3i(suite.x, suite.y, sens)
		c = suite
		if apres not in vus or vus[apres] != vus[ici] - 1:
			break
	var d := Vector2(c) * PAS - de
	return Vector2(d.x, 0) if SENS[sens].x != 0 else Vector2(0, d.y)


func _monter_sur_le_pouf() -> bool:
	var p := _pouf()
	for cote in [Vector2(-0.05, -0.42), Vector2(-0.42, 0.0), Vector2(-0.05, 0.42)]:
		if not await _marcher(p + cote) or not await _se_dresser():
			continue
		await _hesiter()
		Input.action_press(&"jump")
		for i in 60:
			var d := _monde(p + Vector2(0.08, -0.02)) - _ombre.global_position
			d.y = 0.0
			if d.length() > 0.03:
				_diriger(d)
			else:
				_relacher()
			await physics_frame
			if i == 4:
				Input.action_release(&"jump")
		_relacher()
		await _frames(30)
		if _ombre.form == ShadowController.Form.HUMAN and _ombre.global_position.y > 0.3:
			return true
		await _forme_plate()
	return false


func _se_dresser() -> bool:
	if _ombre.form != ShadowController.Form.HUMAN:
		await _appui(&"transform")
		await _frames(40)
	return _ombre.form == ShadowController.Form.HUMAN


## Attend la fin d'un plan ou d'une mort.
func _libre() -> void:
	for i in 1500:
		if not _ombre.is_in_action() and not _ombre.is_dead:
			break
		await physics_frame
	await _frames(5)


## Marche en flaque jusqu'à `but`, par l'ombre quand il y en a ; vrai s'il y est.
func _marcher(but: Vector2) -> bool:
	await _forme_plate()
	for essai in 6:
		await _libre()
		var ici := Vector2(_x(), _y())
		if ici.distance_to(but) < 0.07:
			return true
		if _ombre.global_position.y > 0.2 and ici.x < 0.0:
			await _descendre()
			ici = Vector2(_x(), _y())
		var chemin := _chemin(ici, but)
		if chemin.is_empty():
			return false
		# Le film : on part au début d'un noir.
		if _piece._tele.visible and _piece.chaine == &"film":
			for i in 900:
				if fmod(_piece._temps, _piece.film_noir + _piece.film_jour) < 0.1:
					break
				await physics_frame
		await _hesiter()
		for q in chemin:
			await _aller(q.x, q.y, 60)
			if _ombre.is_dead or _ombre.is_in_action():
				break
		if maladresse == 0.0 or not _ombre.is_dead:
			maladresse_en_pause = true
			if not _ombre.is_dead:
				await _aller(but.x, but.y, 60)
			maladresse_en_pause = false
	return Vector2(_x(), _y()).distance_to(but) < 0.12


## Du dessus du pouf au sol, par un côté où il y a de la place.
func _descendre() -> void:
	for d in [Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 0)]:
		await _aller(_pouf().x + d.x * 0.42, _pouf().y + d.y * 0.42, 70)
		await _frames(15)
		if _ombre.global_position.y < 0.1:
			return


var maladresse_en_pause := false


func _chemin(de: Vector2, a: Vector2) -> PackedVector2Array:
	var grille := AStarGrid2D.new()
	var cases := Vector2i((ZONE.size / PAS).ceil())
	grille.region = Rect2i(Vector2i.ZERO, cases)
	grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grille.update()
	var espace := _ombre.get_world_3d().direct_space_state
	var forme := CylinderShape3D.new()
	forme.radius = _ombre._flat_radius * 0.95
	forme.height = 0.03
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.collision_mask = _ombre.collision_mask
	q.exclude = [_ombre.get_rid()]
	var noir: bool = _piece._tele.visible and _piece.chaine == &"film"
	for y in cases.y:
		for x in cases.x:
			var p := _centre(Vector2i(x, y))
			q.transform.origin = _piece._m(p.x, p.y, 0.035)
			if not espace.intersect_shape(q, 1).is_empty():
				grille.set_point_solid(Vector2i(x, y))
			elif not noir and compte_la_lumiere:
				var l := maxf(_lumiere(p.x, p.y) - _ombre.seuil_brulure, 0.0)
				grille.set_point_weight_scale(Vector2i(x, y), 1.0 + 60.0 * l)
	var d := _case_libre(grille, de)
	var f := _case_libre(grille, a)
	if d.x < 0 or f.x < 0:
		return PackedVector2Array()
	var r := PackedVector2Array()
	for c in grille.get_id_path(d, f):
		r.append(_centre(c))
	return r


func _centre(c: Vector2i) -> Vector2:
	return ZONE.position + (Vector2(c) + Vector2.ONE * 0.5) * PAS


func _case_libre(grille: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i(((p - ZONE.position) / PAS).floor())
	var mieux := Vector2i(-1, -1)
	var loin := 0.3
	for y in range(-3, 4):
		for x in range(-3, 4):
			var k := c + Vector2i(x, y)
			if grille.is_in_boundsv(k) and not grille.is_point_solid(k) and _centre(k).distance_to(p) < loin:
				loin = _centre(k).distance_to(p)
				mieux = k
	return mieux


func _monde(p: Vector2) -> Vector3:
	return _piece._m(p.x, p.y)


## Moufles réfléchit, ou appuie en retard.
func _hesiter(part := 1.0) -> void:
	if maladresse > 0.0:
		await _frames(int(alea.randf_range(5.0, 45.0) * maladresse * part))


## Comme la base, mais il vise à côté, et s'arrête parfois en route.
func _aller(x: float, y: float, images := 200) -> void:
	if maladresse > 0.0 and not maladresse_en_pause:
		x += alea.randfn(0.0, 0.05) * maladresse
		y += alea.randfn(0.0, 0.05) * maladresse
		if alea.randf() < 0.03 * maladresse:
			await _frames(alea.randi_range(8, 35))
	await super(x, y, images)


func _dire(quoi: String) -> void:
	if bavard:
		print("      %4d s  %s" % [Time.get_ticks_msec() / 1000, quoi])
