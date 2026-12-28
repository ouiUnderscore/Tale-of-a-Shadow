extends SceneTree
## Le hall et le salon refaits (refonte du 23/12), joués en entier (la cave :
## tests/test_cave_refonte.gd) :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_salon_refonte.gd
## Deux allers-retours au fusible : sur la cave, la lanterne et la télé éteintes,
## on ouvre la porte dans le noir ; sur le salon, on cherche la chaîne dont
## l'ombre atteint l'entrée : la neige, en faisant tomber l'antenne. Et les raccourcis qui ne doivent pas marcher.
## Cotes de la carte : y vers la façade.

const SCENE := "res://scenes/prototypes/salon_refonte.tscn"

## Du canapé au hall, la porte ouverte et la neige allumée.
## À pied, d'ombre en ombre : la malle, puis les livres tombés.
const AU_FAUTEUIL := [Vector2(-3.5, 2.8), Vector2(-3.6, 3.05), Vector2(-4.0, 3.2), Vector2(-4.6, 3.42), Vector2(-4.55, 3.9),
		Vector2(-4.6, 4.25), Vector2(-4.95, 4.38), Vector2(-5.6, 4.62), Vector2(-5.8, 5.0)]
const AU_CANAPE := [Vector2(-4.55, 4.2), Vector2(-4.6, 3.6), Vector2(-4.4, 3.25), Vector2(-4.0, 3.2), Vector2(-3.6, 3.05),
		Vector2(-3.5, 2.8), Vector2(-2.75, 2.75)]
const CHEMIN_RETOUR := [Vector2(-2.7, 2.6), Vector2(-0.9, 3.3), Vector2(-0.3, 3.65), Vector2(-0.18, 4.25), Vector2(0.5, 4.2)]

var _failures := 0
var _niveau: Node
var _piece: Node
var _ombre: ShadowController
var _capteur: LightSensor
var _fins: Array[bool] = []
var _haut := 0.0
## Par où passe la flaque quand elle réfléchit (Reflexion.Phase).
var _phases: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_salon_refonte.cfg"
	PenseeAVenir.actives = false        # une par une, là où on les attend
	Monde.reinitialiser()
	Monde.recuperer(&"etirer", &"etirer")       # appris dans la cuisine
	_niveau = (load(SCENE) as PackedScene).instantiate()
	_niveau.monde_continu = false            # la pièce seule : on ne la quitte pas
	root.add_child(_niveau)
	current_scene = _niveau
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_ombre.etirement_fini.connect(func(passe: bool): _fins.append(passe))
	_piece._plan_perron_vu = true       # vu dans test_cave_refonte
	_piece.fuite_venue = true          # vue dans test_bain_refonte
	_poser(4.9, 5.2)
	await _frames(40)

	print("== L'escalier et la lune")
	var claires := 0
	for i in 60:
		claires += 1 if _lumiere(5.2 + 0.02 * i, 0.5) > 0.08 else 0
	_check(claires > 8 and claires < 45, "la lune tombe en bandes au pied de l'escalier (%d points sur 60)" % claires)
	_poser(5.05, 2.6)
	await _frames(20)
	var bas := 1.0
	for but in [Vector2(5.1, 0.55), Vector2(5.95, 0.6), Vector2(5.95, 5.35)]:
		bas = minf(bas, await _grimper(but))
	_check(_ombre.global_position.y > 2.75 and not _ombre.is_dead, "on monte jusqu'au palier (hauteur %.2f, encre au plus bas %.2f)" % [_ombre.global_position.y, bas])
	await _aller(6.7, 5.45, 150)
	_check(_x() > 6.55 and _piece.lieu == &"bain", "on passe sous la porte de la salle de bain (x %.2f)" % _x())
	for i in 900:                       # le plan du miroir
		await physics_frame
		if not _ombre.is_in_action():
			break
	await _aller(6.2, 5.45, 150)
	for but in [Vector2(5.95, 5.1), Vector2(5.95, 0.6)]:
		await _aller(but.x, but.y, 700)
	_check(_ombre.global_position.y < 0.05 and not _ombre.is_dead, "et l'on redescend (encre %.2f)" % _ombre.ink)
	_poser(4.9, 5.2)
	await _frames(60)

	print("== Fusible sur l'entrée")
	_check(_ombre.light_level < 0.02, "le hall, devant la cave : noir total (%.3f)" % _ombre.light_level)
	_poser(4.05, 5.6)
	await _aller(4.05, 6.4, 80)
	_check(_y() < 5.95, "la porte d'entrée : le jour est trop fin pour la flaque")
	await _tenter_entree("perron allumé")
	var haut := _haut_pouf()
	_check(haut > 0.13, "la lanterne de la terrasse éclaire le dessus du pouf (%.3f)" % haut)
	_check(not await _sur_le_pouf(), "on n'y tient pas debout")
	_check(not _piece.deverrouillee, "la porte reste fermée")

	print("== Du hall au salon, en flaque")
	await _forme_plate()
	_poser(0.5, 4.6)
	await _aller(-0.18, 4.6, 120)
	_check(_x() < -0.12, "on passe sous la porte du salon (x %.2f)" % _x())

	print("== Fusible sur le salon : la télé allumée")
	_piece.poser_fusible(&"salon")
	await _frames(5)
	for c in _piece.CHAINES:
		_piece.chaine = c
		_piece._temps = _piece.film_noir + 0.1 if c == &"film" else 0.0      # pendant une scène
		_piece.appliquer()
		await _frames(3)
		haut = _haut_pouf()
		if c == &"meteo":                # où que soit le soleil
			for k in 8:
				_piece._temps = k
				await _frames(2)
				haut = minf(haut, _haut_pouf())
		_check(haut > 0.12, "chaîne « %s » : le dessus du pouf brûle (%.3f)" % [c, haut])
	_piece.chaine = &"film"
	_piece.appliquer()
	PenseeAVenir.actives = true
	_piece._temps = _piece.film_noir - 1.0
	_check(not await _sur_le_pouf(), "on n'y tient pas debout non plus, pendant une scène du film")
	await _forme_plate()
	_poser(-0.2, 4.6)
	_check(await _pensee() == &"pouf_eclaire", "revenue à l'ombre, elle dessine le pouf en pleine lumière")
	_check(_phases == ([0, 1, 2, 3] as Array[int]), "un problème : elle bute, réfléchit, regarde, soupire (%s)" % [_phases])
	_check(not _ombre.yeux_caches and not _ombre.reflechit, "puis ses vrais yeux et les touches reviennent")
	PenseeAVenir.actives = false
	await _frames(60)
	_check(_ombre.light_level < 0.02, "derrière le pouf, noir total (%.3f)" % _ombre.light_level)
	await _aller(-1.3, 3.55)
	await _aller(-2.75, 2.75)
	_check(not _ombre.is_dead and _ombre.ink > 0.4, "du pouf au canapé, on y arrive (encre %.2f)" % _ombre.ink)
	_check(_ombre.focus_activate != null and _ombre.focus_activate.name == "Telecommande", "la télécommande est à portée")
	_piece._temps_salon = 99.0
	await _frames(30)
	_check(_niveau.find_child("Pensee", true, false) != null, "au bout d'un moment, la flaque a une idée")
	_phases.clear()
	for i in 700:
		await physics_frame
		var bulle := _niveau.find_child("Pensee", true, false) as PenseeDessin
		if bulle:
			_noter_phase(bulle)
		if not _ombre.is_in_action():
			break
	_check(_phases == ([1, 2, 3] as Array[int]) and _niveau.find_child("Pensee", true, false) == null, "une idée : elle ne bute pas, et va au bout (%s)" % [_phases])
	_piece.chaine = &"neige"
	_piece.appliquer()
	await _tenter_entree("neige, porte du salon fermée")
	_poser(-2.75, 2.75)
	_piece.chaine = &"film"
	_piece.appliquer()
	await _frames(60)
	for i in 3:
		await _appui(&"interact")
		await _frames(50)
		_check(_piece._tele.visible, "la télécommande change de chaîne sans éteindre (%s)" % _piece.chaine)
	_check(_piece.chaine == &"film" and not _piece.antenne_tombee, "trois appuis : on est revenu au film")

	print("== Le film : entre deux scènes, le noir")
	await _forme_plate()
	_poser(-0.2, 4.6)
	await _noir_du_film()
	_check(_haut_pouf() < 0.001 and _piece._tele.visible, "entre deux scènes, le salon est dans le noir total, télé allumée")
	_check(await _debout(-0.35, 4.2), "au pied de la porte, on se redresse")
	_check(_ombre.focus_activate == null, "du sol, l'écharpe est trop haute")
	Input.action_press(&"jump")
	for i in 50:
		if i % 4 == 0:
			Input.action_press(&"interact")
		elif i % 4 == 2:
			Input.action_release(&"interact")
		await physics_frame
	Input.action_release(&"jump")
	Input.action_release(&"interact")
	await _frames(60)
	_check(not _piece.deverrouillee, "ni en sautant du sol")
	await _forme_plate()
	_poser(-0.2, 4.6)
	await _noir_du_film()
	_check(await _sur_le_pouf(), "debout sur le pouf (y %.2f)" % _ombre.global_position.y)
	_check(_ombre.focus_activate != null and _ombre.focus_activate.can_interact(_ombre), "l'écharpe est à portée")
	await _appui(&"interact")
	await _frames(80)
	_check(_piece.jour_du_film() == 0.0, "le tout dans un seul noir (il reste %.1f s)" % (_piece.film_noir - fmod(_piece._temps, _piece.film_noir + _piece.film_jour)))
	_check(_piece.deverrouillee and not _piece.porte_ouverte, "la porte s'entrouvre et bute sur le pouf (%.0f°)" % _piece.angle_porte)
	_piece.chaine = &"neige"
	_piece.poser_fusible(&"salon")
	await _frames(5)
	var s := _seuil()
	_check(s.max() < 0.1, "entrouverte, rien n'arrive à l'entrée (%.3f)" % s.max())
	_piece.chaine = &"film"
	_piece.appliquer()
	await _forme_plate()
	_poser(-0.2, 4.6)
	await _noir_du_film()
	_check(await _debout(-0.6, 5.05), "derrière le pouf, côté baie")
	await _appui(&"grab")
	_check(_ombre.held != null, "on saisit le pouf")
	for i in 240:
		if -(_piece.pouf as Node3D).global_position.z < 3.65:
			break
		_diriger(Vector3(0, 0, 1))
		await physics_frame
	_relacher()
	await _appui(&"grab")
	await _frames(100)
	print("        reste de noir : %.1f s" % (_piece.film_noir - fmod(_piece._temps, _piece.film_noir + _piece.film_jour)))
	_check(_piece.porte_ouverte, "le pouf poussé, la porte s'ouvre en grand (%.0f°)" % _piece.angle_porte)
	_check(absf(_ombre.global_position.y) < 0.05 and not _ombre.is_dead, "sans coincer l'ombre")

	print("== Fusible sur le salon : trouver la chaîne")
	await _forme_plate()
	_poser(0.5, 4.2)
	_piece.poser_fusible(&"salon")
	_piece._temps = 0.0
	var creux := 1.0
	for but in [Vector2(-0.18, 4.25), Vector2(-0.3, 3.65), Vector2(-0.9, 3.3), Vector2(-2.75, 2.75)]:
		await _aller(but.x, but.y, 400)
		creux = minf(creux, _ombre.ink)
	_check(not _ombre.is_dead and _ombre.focus_activate != null and _ombre.focus_activate.name == "Telecommande",
			"pendant un noir, du hall à la télécommande (encre au plus bas %.2f)" % creux)
	var nuit := [0.0, 0.0]
	for k in 2:
		_piece._temps = [0.5, _piece.film_noir + 0.2][k]
		await _frames(3)
		nuit[k] = _lumiere(-1.0, 4.2)
	_check(nuit[0] < 0.001 and nuit[1] > 0.3, "le film : le noir %.2f, la scène %.2f sur le passage" % nuit)
	# Au soleil du film, à découvert : de la télécommande à la porte, tout droit.
	_poser(-2.75, 2.75)
	_piece.chaine = &"neige"
	_piece._plan_vu = true
	_piece.appliquer()
	await _frames(90)
	creux = 1.0
	# On note la mort quand elle arrive : l'ombre peut être déjà revenue à la fin.
	var brulee := [false]
	var noter := func(): brulee[0] = true
	_ombre.died.connect(noter)
	for but in [Vector2(-1.3, 4.3), Vector2(-0.5, 4.55), Vector2(0.4, 4.6)]:
		await _aller(but.x, but.y, 400)
		creux = minf(creux, _ombre.ink)
	_ombre.died.disconnect(noter)
	_check(brulee[0], "sur la neige, tout droit à découvert, on brûle (encre au plus bas %.2f)" % creux)
	await _frames(150)
	_piece._plan_vu = false
	for c in [&"film", &"dessin", &"meteo"]:
		_check(not await _sortir_par_l_ombre(c), "chaîne « %s » : on n'atteint pas la porte d'entrée" % c)
		_check(not await _sortir_par_l_ombre(c, Vector2(3.9, 5.85)), "chaîne « %s » : ni du pied de la porte" % c)
	# Partout sous la porte ; pour la météo, à tous les moments du soleil : le 25/12,
	# un joueur sortait par la gauche, le soleil au milieu de sa course.
	for c in [&"film", &"dessin", &"meteo"]:
		var essais := 0
		var sorties := 0
		for x in [3.55, 3.7, 3.85, 4.1, 4.4]:
			for t in ([1.8, 2.6, 3.4, 4.2, 5.0] if c == &"meteo" else [_piece.film_noir + 0.5]):
				essais += 1
				sorties += int(await _glisser_dehors(c, x, t))
		_check(sorties == 0, "chaîne « %s » : %d essais sur toute la porte, %d sortie(s), la main au plus loin à %.2f" % [c, essais, sorties, _haut])
	print("== Trop pâle : elle pense à l'antenne")
	PenseeAVenir.actives = true
	await _chaine(&"meteo")
	_poser(2.75, 5.7)
	await _frames(10)
	_piece._temps = 2.4
	Input.action_press(&"etirer")
	await _frames(3)
	await _aller(3.7, 5.9, 90)
	Input.action_release(&"etirer")
	_check(_piece._pensee_pale._demande or _piece._main_au_seuil, "sur la météo, la main va jusqu'au pied de la porte")
	_check(await _pensee() == &"ombre_pale", "revenue, elle dessine sa main qui pâlit, et l'antenne")
	_check(not _ombre.is_dead and _ombre.ink > 0.9, "pendant ce temps, le soleil attend (encre %.2f)" % _ombre.ink)
	_poser(2.75, 5.7)
	_piece._pensee_pale.buter()
	_check(await _pensee() == &"", "une seule fois")
	PenseeAVenir.actives = false
	print("== L'antenne")
	await _chaine(&"film")
	_poser(-4.2, 2.5)
	await _frames(60)
	_piece._temps = 0.0
	await _aller(-4.45, 2.7)
	await _aller(-4.35, 3.7)
	await _frames(70)
	_check(_ombre.light_level < 0.02 and not _ombre.is_dead, "du canapé, la nuit, à l'abri de la malle (encre %.2f)" % _ombre.ink)
	_piece._temps = 0.0
	creux = 1.0
	for but in [Vector2(-4.7, 4.4), Vector2(-5.0, 4.7), Vector2(-5.8, 5.0)]:
		await _aller(but.x, but.y)
		creux = minf(creux, _ombre.ink)
	_check(not _ombre.is_dead and _x() < -5.6, "la nuit d'après, derrière le fauteuil (encre au plus bas %.2f)" % creux)
	print("== Du canapé au fauteuil et retour, à pied, chaîne par chaîne")
	for c in [&"dessin", &"meteo"]:
		_poser(-2.75, 2.75)
		await _chaine(c)
		await _frames(60)
		_check(await _a_pied(AU_FAUTEUIL) == 0 and _place(-5.8, 5.0), "« %s » : du canapé au fauteuil, sans mourir" % c)
		_check(await _a_pied(AU_CANAPE) == 0 and _place(-2.75, 2.75), "« %s » : et retour" % c)
	await _chaine(&"film")
	_poser(-5.8, 5.0)
	await _frames(60)
	PenseeAVenir.actives = true
	_check((await _tendre_la_main(&"meteo", 700)).x < 1.3, "le fauteuil à sa place, la météo ne suffit pas (main à %.2f m)" % _haut)
	_check(await _pensee() == &"antenne_haute", "la main revenue, elle dessine l'antenne trop haute")
	_piece._pensee_antenne._temps = 99.0
	_check(await _pensee() == &"fauteuil", "bien plus tard, l'idée du fauteuil")
	PenseeAVenir.actives = false
	for c in [&"film", &"meteo"]:
		var gagne := await _s_obstiner(c)
		_check(gagne < 0.45, "chaîne « %s » : l'ombre du fauteuil se dérobe (%.2f m en 20 s d'acharnement)" % [c, gagne])
	await _chaine(&"film")
	_check(await _debout(-5.8, 5.0), "dans le noir du film, debout derrière le fauteuil")
	await _appui(&"grab")
	_check(_ombre.held == null, "à la main, il est trop lourd")
	await _forme_plate()
	_poser(-5.8, 5.0)
	await _chaine(&"dessin")
	Input.action_press(&"etirer")
	await _frames(45)
	await _appui(&"grab")
	_check(_ombre._dirige._prise != null, "par son ombre, on saisit le fauteuil")
	_check(_ombre.focus_move == _ombre._dirige._prise and _ombre.focus_move.get_prompt() == "Lâcher", "et la même touche le lâche")
	for i in 260:
		_diriger(Vector3(0, 0, 1))
		await physics_frame
	_relacher()
	var roule: float = _piece.fauteuil.global_position.z - _piece.fauteuil.get_node("Prise").origine.z
	_check(roule > 1.15 and roule < 1.21, "il roule vers la télé, et s'arrête (%.2f m)" % roule)
	await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(60)
	_check((await _tendre_la_main(&"film", 200)).x < 1.0, "sur le film, son ombre ne grimpe pas (main à %.2f m)" % _haut)
	print("        lâchée au pied de la bibliothèque : (%.2f, %.2f)" % [_x(), _y()])
	await _noir_du_film()
	await _aller(-5.8, 5.0, 400)
	_check(not _ombre.is_dead and _ombre.global_position.distance_to(_piece._m(-5.8, 5.0)) < 0.15, "de là, on revient derrière le fauteuil (encre %.2f)" % _ombre.ink)
	var m := await _tendre_la_main(&"dessin", 260)
	_check(m.x > 1.35 and m.x < 1.6 and m.y == 0.0, "sur le dessin animé, elle grimpe, pas assez (main à %.2f m)" % m.x)
	m = await _tendre_la_main(&"meteo", 800)
	_check(m.y == 1.0, "sur la météo, au plus haut, la main touche l'antenne (%.2f m)" % m.x)
	_check(m.z > 0.2, "entre-temps, l'ombre a baissé et la main avec elle (de %.2f m)" % m.z)
	await _frames(70)
	_check(_piece.antenne_tombee and _piece.chaine == &"neige", "l'antenne tombe : la télé n'a plus que de la neige")
	_check(_capteur.normale == Vector3.UP and not _ombre.etiree, "la main est revenue")
	for i in 60:
		await physics_frame
		if _ombre.is_in_action():
			break
	_check(_ombre.is_in_action() and _niveau.has_node("CinematiqueAntenne") and not _piece._plan_vu, "d'abord elle, de près : le bruit la fait sursauter")
	var vues := {}
	for i in 240:
		await physics_frame
		vues[_ombre.humeur.nom] = true
		if _piece._plan_vu:
			break
	_check(vues.has(&"fiere"), "puis elle fait la fière (%s)" % str(vues.keys()))
	_check(_piece._plan_vu and _ombre.is_in_action(), "ensuite, un plan court montre l'ombre du portemanteau")
	await _frames(10)
	var oeil := root.get_viewport().get_camera_3d().global_position
	_check(oeil.x > _piece._m(-1.0, 0.0).x, "sans passer d'abord par la télé : on est déjà à la porte du hall (x %.2f)" % oeil.x)
	for i in 700:
		await physics_frame
		if not _ombre.is_in_action():
			break
	_check(not _ombre.is_in_action(), "puis les commandes reviennent")
	var encre := 1.0
	_check(await _a_pied(AU_CANAPE) == 0 and _place(-2.75, 2.75) and _ombre.focus_activate != null, "du fauteuil au canapé, sur la neige, sans mourir")
	await _appui(&"interact")
	await _frames(60)
	_check(_piece.chaine == &"neige", "sans antenne, la télécommande n'y change rien")
	encre = 1.0
	for but in CHEMIN_RETOUR:
		await _aller(but.x, but.y, 400)
		encre = minf(encre, _ombre.ink)
	_check(not _ombre.is_dead and _x() > 0.3, "de la télécommande au hall, porte ouverte, à pied (x %.2f, y %.2f, encre au plus bas %.2f)" % [_x(), _y(), encre])
	s = _seuil()
	_check(s.min() < 0.001 or s.count(0.0) > 8, "l'ombre du portemanteau couvre le seuil (%d points sur 19)" % s.count(0.0))
	await _aller(1.8, 4.3, 300)         # à pied depuis la porte du salon, sans rien sauter
	await _aller(2.5, 4.75)
	await _aller(2.62, 5.48)
	_check(not _ombre.is_dead and _ombre.ink > 0.4, "on rejoint l'ombre du portemanteau (encre %.2f)" % _ombre.ink)
	await _frames(60)
	_check(_ombre.light_level < 0.02, "on y est à l'abri (%.3f)" % _ombre.light_level)
	for q in [Vector2(3.4, 5.6), Vector2(3.7, 5.8), Vector2(3.9, 5.85), Vector2(4.2, 5.85), Vector2(2.62, 5.48)]:
		_poser(q.x, q.y)
		await _frames(20)
		_check(_ombre._dirige.possible(), "on peut s'étirer depuis (%.2f, %.2f)" % [q.x, q.y])
	_fins.clear()
	Input.action_press(&"etirer")
	await _frames(3)
	_check(_ombre.etiree, "l'ombre se découpe : on s'y étire")
	await _aller(3.95, 5.93, 250)
	await _aller(4.35, 6.6, 200)
	await _frames(40)
	Input.action_release(&"etirer")
	_check(_fins == ([true] as Array[bool]) and _y() > 6.1, "sous la porte d'entrée, toute la flaque passe (y %.2f)" % _y())
	_check(_piece.reussi, "dehors")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(0 if _failures == 0 else 1)


## S'étirer dans l'ombre du portemanteau, sur la chaîne `c`, sans craindre la
## lumière : vrai si l'on passe sous la porte d'entrée.
func _sortir_par_l_ombre(c: StringName, depart := Vector2(2.62, 5.48)) -> bool:
	_ombre.invincible = true
	_piece.chaine = c
	_piece._temps = _piece.film_noir + 0.1      # au début d'une scène de jour
	_piece.appliquer()
	_piece.reussi = false
	_poser(depart.x, depart.y)
	await _frames(20)
	_piece._temps = _piece.film_noir
	Input.action_press(&"etirer")
	await _frames(3)
	print("        %s : étirée %s" % [c, _ombre.etiree])
	await _aller(3.95, 5.93, 250)
	await _aller(4.35, 6.6, 200)
	await _frames(40)
	Input.action_release(&"etirer")
	await _frames(60)
	_ombre.invincible = false
	return _y() > 6.0 or _piece.reussi


## Du portemanteau, s'étirer tout droit sous la porte d'entrée, en `x`, à l'instant
## `t` de la chaîne `c`. Vrai si l'on sort ; `_haut` : la main au plus loin (y).
func _glisser_dehors(c: StringName, x: float, t: float) -> bool:
	if x == 3.55 and t < 2.0 or c != &"meteo" and x == 3.55:
		_haut = 0.0
	_ombre.invincible = true
	_piece.chaine = c
	_piece.appliquer()
	_piece.reussi = false
	_poser(2.75, 5.7)
	_piece._temps = t - 0.1
	await _frames(6)
	Input.action_press(&"etirer")
	await _frames(3)
	for but in [Vector2(x, 5.88), Vector2(x, 6.5)]:
		for i in 60:
			var main: Vector3 = _ombre.main_etiree() if _ombre.etiree else Vector3.INF
			if main == Vector3.INF:
				break
			_haut = maxf(_haut, -main.z)
			var vers: Vector3 = (_piece._m(but.x, but.y) - main) * Vector3(1, 0, 1)
			if vers.length() < 0.05:
				break
			_diriger(vers)
			await physics_frame
	_relacher()
	Input.action_release(&"etirer")
	await _frames(30)
	_ombre.invincible = false
	return _y() > 6.0 or _piece.reussi


## Vingt secondes à saisir et pousser le fauteuil dès que c'est possible, sur la
## chaîne `c`. Renvoie ce qu'il a roulé (m), et le remet à sa place.
func _s_obstiner(c: StringName) -> float:
	var depart: Vector3 = _piece.fauteuil.global_position
	_ombre.invincible = true
	_piece.chaine = c
	_piece._temps = _piece.film_noir
	_piece.appliquer()
	for i in 1200:
		if not _ombre.etiree:
			if i % 4 == 0:
				Input.action_release(&"etirer")
			elif i % 4 == 2:
				Input.action_press(&"etirer")
		elif _ombre._dirige._prise == null and _ombre._dirige._cible != null and i % 4 == 0:
			Input.action_press(&"grab")
		else:
			Input.action_release(&"grab")
		if _ombre._dirige._prise:
			_diriger(Vector3(0, 0, 1))
		else:
			_relacher()
		await physics_frame
	Input.action_release(&"grab")
	Input.action_release(&"etirer")
	_relacher()
	await _frames(60)
	var gagne: float = _piece.fauteuil.global_position.z - depart.z
	_piece.fauteuil.global_position = depart
	_ombre.invincible = false
	_poser(-5.8, 5.0)
	await _frames(30)
	return gagne


## Marche de point en point. Combien de fois elle est morte en route : après une
## mort elle réapparaît, et le but est parfois atteint quand même.
func _a_pied(points: Array) -> int:
	var morts := [0]
	var compter := func() -> void: morts[0] += 1
	_ombre.died.connect(compter)
	for but: Vector2 in points:
		await _aller(but.x, but.y, 300)
		await _frames(30)
	_ombre.died.disconnect(compter)
	return morts[0]


func _place(x: float, y: float) -> bool:
	return _ombre.global_position.distance_to(_piece._m(x, y)) < 0.12


## Le film, à l'instant où l'écran devient noir.
func _noir_du_film() -> void:
	await _frames(20)
	_piece._temps = 0.0
	await _frames(2)


## Se met sur la chaîne `c`, au début de son tour.
func _chaine(c: StringName) -> void:
	_piece.chaine = c
	_piece._temps = 0.0
	_piece.appliquer()
	await _frames(20)
	_piece._temps = 0.0


## De derrière le fauteuil, sur la chaîne `c`, pousse la main vers la bibliothèque
## pendant `images`. x : sa hauteur au plus haut ; y : 1 si elle a touché
## l'antenne (elle la fait tomber) ; z : la plus grande baisse en route.
func _tendre_la_main(c: StringName, images: int) -> Vector3:
	await _chaine(c)
	Input.action_press(&"etirer")
	await _frames(10)
	var r := Vector3.ZERO
	for i in images:
		_diriger(Vector3(0, 0, -1))
		await physics_frame
		var main: Vector3 = _ombre.main_etiree()
		if main == Vector3.INF:
			break
		r.x = maxf(r.x, main.y)
		r.z = maxf(r.z, r.x - main.y)
		var g: Grabbable = _ombre._dirige._cible
		if g and g.arrachable:
			r.y = 1.0
			break
	_relacher()
	if r.y == 1.0:
		await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(50)
	_haut = r.x
	return r


## La lumière sur le dessus du pouf, au centre.
func _haut_pouf() -> float:
	return _capteur.measure_at((_piece.pouf as Node3D).global_position + Vector3.UP * 0.38)


## Triche : s'étirer sous la porte d'entrée depuis le noir du hall.
func _tenter_entree(quand: String) -> void:
	_ombre.invincible = true
	for x in [3.7, 4.05, 4.4]:
		_poser(x, 5.86)
		await _frames(5)
		Input.action_press(&"etirer")
		await _frames(3)
		await _aller(x, 6.6, 60)
		await _frames(20)
		Input.action_release(&"etirer")
		await _frames(40)
	_check(_y() < 5.95 and not _piece.reussi, "pas de raccourci sous la porte d'entrée (%s)" % quand)
	_ombre.invincible = false


# --- Outils (cotes de la carte) -----------------------------------------------------

func _x() -> float:
	return _ombre.global_position.x


func _y() -> float:
	return -_ombre.global_position.z


func _lumiere(x: float, y: float) -> float:
	return _capteur.measure_at(_piece._m(x, y))


## La lumière au pied de la porte d'entrée, tous les 5 cm.
func _seuil() -> Array[float]:
	var v: Array[float] = []
	for i in 19:
		v.append(_lumiere(3.6 + 0.05 * i, 5.94))
	return v


## Se redresser en (x, y) ; vrai si l'on est debout.
func _debout(x: float, y: float) -> bool:
	await _forme_plate()
	_poser(x, y)
	await _frames(75)
	await _appui(&"transform")
	await _frames(40)
	return _ombre.form == ShadowController.Form.HUMAN


## Debout devant le pouf, sauter dessus ; vrai si l'on y est, debout, une
## demi-seconde après.
func _sur_le_pouf() -> bool:
	var p := (_piece.pouf as Node3D).global_position
	if not await _debout(p.x - 0.05, -p.z - 0.4):
		return false
	Input.action_press(&"jump")
	for i in 60:
		var d := Vector3(p.x + 0.08, 0.0, p.z + 0.02) - _ombre.global_position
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
	return _ombre.form == ShadowController.Form.HUMAN and _ombre.global_position.y > 0.3


func _poser(x: float, y: float) -> void:
	_ombre.global_position = _piece._m(x, y, 0.01)
	_ombre.velocity = Vector3.ZERO


func _forme_plate() -> void:
	if _ombre.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
	await _frames(40)


## Appuie sur les directions qui mènent vers `dir` (monde), selon la caméra.
func _diriger(dir: Vector3) -> void:
	var cam := root.get_camera_3d()
	var avant := -cam.global_basis.z
	avant.y = 0.0
	avant = avant.normalized()
	var droite := avant.cross(Vector3.UP)
	var d := dir.normalized()
	_axe(&"move_right", &"move_left", d.dot(droite))
	_axe(&"move_forward", &"move_back", d.dot(avant))


func _axe(plus: StringName, moins: StringName, v: float) -> void:
	Input.action_release(moins if v > 0.0 else plus)
	Input.action_press(plus if v > 0.0 else moins, absf(v))


func _relacher() -> void:
	for a in [&"move_right", &"move_left", &"move_forward", &"move_back"]:
		Input.action_release(a)


func _aller(x: float, y: float, images := 200) -> void:
	await _vers(_piece._m(x, y), images)


## Avance en sautant dès qu'une marche arrête ; renvoie l'encre au plus bas.
func _grimper(but: Vector2) -> float:
	var bas := 1.0
	for i in 1200:
		var d: Vector3 = _piece._m(but.x, but.y) - _ombre.global_position
		d.y = 0.0
		bas = minf(bas, _ombre.ink)
		if d.length() < 0.05 or _ombre.is_dead:
			break
		_diriger(d)
		if i % 24 == 12:
			Input.action_press(&"jump")
		elif i % 24 == 18:
			Input.action_release(&"jump")
		await physics_frame
	Input.action_release(&"jump")
	_relacher()
	await _frames(10)
	return bas


func _vers(cible: Vector3, images: int) -> void:
	for i in images:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.03:
			break
		_diriger(d)
		await physics_frame
	_relacher()
	await _frames(3)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _noter_phase(bulle: PenseeDessin) -> void:
	var phase: int = bulle._reflexion.phase
	if _phases.is_empty() or _phases[-1] != phase:
		_phases.append(phase)


## Le dessin que la flaque fait maintenant (&"" : aucun) ; on attend qu'il se range.
func _pensee() -> StringName:
	var vu := &""
	_phases.clear()
	for i in 1200:
		await physics_frame
		var bulle := _niveau.find_child("Pensee", true, false) as PenseeDessin
		if bulle:
			vu = bulle._dessin
			_noter_phase(bulle)
		if (vu != &"" and not _ombre.is_in_action()) or (vu == &"" and i > 240):
			break
	return vu


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + quoi)
	if not ok:
		_failures += 1
