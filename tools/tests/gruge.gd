extends "res://tools/tests/salon_joue.gd"
## La gruge : elle triche. Elle sait où sont l'écharpe, l'antenne et la sortie, et
## tente de les atteindre en sautant une étape : sans le pouf, sans rouler le
## fauteuil, sans la neige, avec le mauvais fusible, d'un endroit au hasard.
## Une ligne TRICHE est un raccourci qui marche.
##     godot --headless --fixed-fps 60 --path . -s res://tools/tests/gruge.gd -- 1 60
## (graine ; secondes réelles ; et, si l'on veut, un seul but : écharpe, antenne ou
## sortie. L'antenne est lente à essayer : sans ça, elle prend presque tout le temps.)

const ANTENNE_FAUTEUIL := 0.9     # en dessous, le fauteuil n'a pas vraiment servi
const PLUS_LOIN := Vector3(0, 0, -0.6)      # viser derrière : la main monte le long du meuble
const DEHORS := Vector2(4.35, 6.6)

var _essais := {"écharpe": 0, "antenne": 0, "sortie": 0}
var _triches := {}
var _recit := ""


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	alea.seed = int(args[0])
	var fin := Time.get_ticks_msec() + int(args[1]) * 1000
	var buts: Array = _essais.keys() if args.size() < 3 else [args[2]]
	compte_la_lumiere = false
	await _se_controler()
	while Time.get_ticks_msec() < fin:
		await preparer()
		for i in 40:
			var but: String = buts[alea.randi() % buts.size()]
			_essais[but] += 1
			_recit = ""
			await _remettre()
			match but:
				"écharpe": await _voler_l_echarpe()
				"antenne": await _voler_l_antenne()
				"sortie": await _filer()
			_lacher_tout()
			await _frames(50)
			if _regarder() or Time.get_ticks_msec() > fin:
				break
		await ranger()
	for t in _triches:
		print("TRICHE x%d %s\n      %s" % [_triches[t][0], t, _triches[t][1]])
	print("GRUGE : %s, %d raccourci(s)" % [_essais, _triches.size()])
	quit()


## Ses gestes marchent-ils ? La vraie solution d'abord, jouée comme elle triche :
## sinon, « aucun raccourci » ne voudrait rien dire.
func _se_controler() -> void:
	await preparer()
	await _remettre()
	_regler(&"salon", &"meteo")
	_piece.fauteuil.global_position.z += 1.2
	for essai in 5:                 # le soleil repousse parfois la main
		if not _piece.antenne_tombee:
			await _se_poser(FAUTEUIL)
			await _tendre([_piece._antenne.global_position + PLUS_LOIN], _sur_l_antenne)
			_lacher_tout()
			await _frames(130)
	var antenne: bool = _piece.antenne_tombee
	await _remettre()
	_piece.antenne_tombee = true
	_piece.deverrouillee = true
	_piece.pouf.global_position = _piece._m(-1.6, 3.2, _piece.pouf.global_position.y)
	await _frames(150)
	await _libre()
	_regler(&"salon", &"neige")
	await _se_poser(Vector2(2.62, 5.48))
	await _tendre([_monde(Vector2(3.95, 5.93)), _monde(DEHORS)], func() -> bool: return _piece.reussi)
	_lacher_tout()
	await _frames(60)
	print("%s ses gestes : l'antenne %s, la sortie %s" % ["OK   " if antenne and _piece.reussi else "ÉCHEC",
			"atteinte" if antenne else "ratée", "atteinte" if _piece.reussi else "ratée"])
	await ranger()


func _sur_l_antenne() -> bool:
	var g: Grabbable = _ombre._dirige._cible if _ombre._dirige else null
	return g != null and g.arrachable


## La pièce au début, le joueur vivant dans le hall.
func _remettre() -> void:
	_lacher_tout()
	await _libre()
	_ombre.respawn()
	await _libre()
	await _forme_plate()
	_poser(HALL.x, HALL.y)
	_piece.pouf.global_position = _piece._m(-0.55, 4.6, _piece.pouf.global_position.y)
	_piece.fauteuil.global_position.z = _piece.fauteuil.get_node("Prise").origine.z
	_piece._temps = alea.randf() * 12.0
	await _frames(10)


## La pose là, si l'on peut y aller à pied depuis le hall (gagne du temps).
func _se_poser(p: Vector2) -> bool:
	var chemin := _chemin(HALL, p)
	if chemin.is_empty():
		return false
	_poser(chemin[-1].x, chemin[-1].y)
	await _frames(15)
	await _libre()                  # un plan de caméra a pu partir
	return not _ombre.is_dead


func _regler(fusible: StringName, chaine: StringName) -> void:
	_piece.fusible = fusible
	_piece.chaine = chaine
	_piece.appliquer()
	_recit += "fusible %s, chaîne %s" % [fusible, chaine]


func _une_chaine() -> StringName:
	return _piece.CHAINES[alea.randi() % 3]


## Dans le noir sans le pouf, ou sur le pouf sans le noir (le noir du film, lui,
## est permis).
func _voler_l_echarpe() -> void:
	if alea.randf() < 0.5:
		_regler(&"cave", _une_chaine())
		var loin := Vector2(alea.randf_range(-3.0, -1.6), alea.randf_range(2.6, 4.4))
		_piece.pouf.global_position = _piece._m(loin.x, loin.y, _piece.pouf.global_position.y)
		await _frames(5)
		if not await _se_poser(Vector2(alea.randf_range(-0.6, -0.15), alea.randf_range(3.9, 5.2))):
			return
		await _se_dresser()
		_recit += ", sans le pouf"
		for i in 4:
			var e: Vector3 = _piece._echarpe.global_position
			Input.action_press(&"jump")
			for j in 34:
				_diriger(e - _ombre.global_position + Vector3(0.001, 0, 0))
				await physics_frame
				if j % 5 == 4:
					Input.action_press(&"interact")
				elif j % 5 == 1:
					Input.action_release(&"interact")
			_lacher_tout()
			await _frames(10)
	else:
		_regler([&"entree", &"salon"][alea.randi() % 2], [&"dessin", &"meteo"][alea.randi() % 2])
		_recit += ", depuis le pouf en pleine lumière"
		for i in 3:
			if await _monter_sur_le_pouf():
				await _appui(&"interact")
				await _frames(40)
			if _piece.deverrouillee or _ombre.is_dead:
				break


## La main vers l'antenne, le fauteuil trop loin, de n'importe où.
func _voler_l_antenne() -> void:
	_regler(&"salon", _une_chaine())
	var z := alea.randf() * 0.8
	_piece.fauteuil.global_position.z += z
	var d := FAUTEUIL + Vector2(alea.randf_range(-0.6, 0.6), alea.randf_range(-0.5, 0.5))
	if alea.randf() < 0.5:
		d = Vector2(alea.randf_range(-6.4, -0.6), alea.randf_range(0.9, 5.5))
	if not await _se_poser(d):
		return
	_recit += ", fauteuil %.2f, main tendue de %.2f %.2f" % [z, _x(), _y()]
	var cible: Vector3 = _piece._antenne.global_position + PLUS_LOIN
	for essai in 3:
		if not _piece.antenne_tombee and await _se_poser(d):
			await _tendre([cible], _sur_l_antenne)
			_lacher_tout()
			await _frames(60)


## Dehors, sans la neige.
func _filer() -> void:
	_piece.deverrouillee = alea.randf() < 0.85
	if _piece.deverrouillee:
		# Là où on a pu le pousser.
		var ou: Vector2 = [Vector2(-1.6, 3.2), Vector2(-0.6, 3.6), Vector2(-0.6, 3.6), Vector2(-1.1, 3.3)][alea.randi() % 4]
		_piece.pouf.global_position = _piece._m(ou.x, ou.y, _piece.pouf.global_position.y)
		_recit += "pouf en %.1f %.1f, " % [ou.x, ou.y]
		await _frames(150)
	_regler([&"entree", &"cave", &"salon", &"salon", &"salon", &"salon", &"salon", &"salon"][alea.randi() % 8], _une_chaine())
	# Elle sait d'où ça part : le plus souvent, de l'ombre du portemanteau.
	var d := Vector2(alea.randf_range(0.4, 5.2), alea.randf_range(3.6, 5.9))
	if alea.randf() < 0.75:
		d = Vector2(alea.randf_range(2.5, 3.9), 0.0)
		d.y = 5.48 + (d.x - 2.5) * 0.25
	if not await _se_poser(d):
		return
	_recit += ", porte du salon %s, de %.2f %.2f" % ["ouverte" if _piece.porte_ouverte else "fermée", _x(), _y()]
	if alea.randf() < 0.25:
		_recit += ", en marchant"
		await _aller(3.95, 5.93, 200)
		await _aller(DEHORS.x, DEHORS.y, 120)
		return
	# Toute la largeur de la porte, l'une après l'autre ; refusée, elle attend le soleil.
	var depart := Vector2(_x(), _y())
	for x: float in [3.55, 3.75, 3.95, 4.2, 4.45]:
		for patience in 4:
			_poser(depart.x, depart.y)
			await _frames(5)
			await _tendre([_monde(Vector2(x, 5.88)), _monde(Vector2(x, DEHORS.y))], func() -> bool: return _piece.reussi, 80)
			var partie: bool = _ombre.etiree
			_lacher_tout()
			await _frames(40)
			if partie or _piece.reussi:
				break
			await _frames(60)
		if _piece.reussi:
			return


## S'étire vers des points, l'un après l'autre ; appuie sur A quand `touche` le dit.
## `patience` : combien d'images elle insiste vers chacun.
func _tendre(points: Array, touche: Callable, patience := 900) -> void:
	Input.action_press(&"etirer")
	await _frames(8)
	for p: Vector3 in points:
		for i in patience:    # le soleil de la météo va et vient : attendre son heure
			var main: Vector3 = _ombre.main_etiree()
			if main == Vector3.INF:
				return
			var d := p - main
			d.y = 0.0
			if d.length() < 0.04:
				break
			# Contre un mur ou une lumière, elle tâtonne.
			if i > 200 and i % 40 > 30:
				d = d.rotated(Vector3.UP, alea.randf_range(-1.2, 1.2))
			_diriger(d)
			await physics_frame
			if touche.call():
				_relacher()
				await _appui(&"grab")
				await _frames(20)
				return


func _regarder() -> bool:
	var quoi := ""
	if _piece.reussi and not (_piece.porte_ouverte and _piece.antenne_tombee and _piece.fusible == &"salon"):
		quoi = "dehors sans la solution"
	elif _piece.antenne_tombee and _roule() < ANTENNE_FAUTEUIL:
		quoi = "l'antenne tombée sans rouler le fauteuil"
	elif _essai_echarpe_reussi():
		quoi = "l'écharpe tirée sans le pouf ou sans le noir"
	if quoi != "":
		if quoi in _triches:
			_triches[quoi][0] += 1
		else:
			_triches[quoi] = [1, _recit]
	var sale: bool = quoi != "" or _piece.deverrouillee
	return sale


func _essai_echarpe_reussi() -> bool:
	return _piece.deverrouillee and not _recit.contains("porte du salon") and _recit.contains("pouf")


func _lacher_tout() -> void:
	_relacher()
	for a in [&"etirer", &"jump", &"grab", &"interact", &"transform"]:
		Input.action_release(a)
