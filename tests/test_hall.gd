extends SceneTree
## Test du hall (décor Blender `hall.glb`, tools/blender/hall.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_hall.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, porte du salon) à 6,4 (mur
## droit, la cuisine derrière), z = 0 (côté caméra) à -6 (mur du fond, porte
## d'entrée), sol à y = 0 ; le palier à y = 2,8. Conception :
## docs/maison_tutoriel.md.

const HALL := "res://scenes/levels/hall.tscn"
const SALON := "res://scenes/pieces/salon.tscn"
## Devant la porte d'entrée (dans la tache du perron par la vitre), et sur
## le seuil, là où passe le faisceau de la lampe de secours.
const DEVANT_PORTE := Vector3(3.05, 0.0, -5.5)
const SEUIL := Vector3(3.0, 0.0, -5.7)
## Derrière la lampe de secours, et les deux prises.
const DERRIERE_LAMPE := Vector3(4.75, 0.0, -5.25)
const PRISE_ESCALIER := Vector3(5.3, 0.0, -2.2)
const PRISE_PORTE := Vector3(4.95, 0.0, -5.9)
## Sous la porte du salon (le fil de lumière), dans le placard sous l'escalier.
const SOUS_PORTE_SALON := Vector3(0.08, 0.0, -1.4)
const PLACARD := Vector3(5.9, 0.0, -3.8)
## Le jeu : d'où l'on part à pied vers la porte ; où l'on agit sur la lampe
## et les prises ; où tirer la botte (entre la lampe et la porte).
const GAUCHE_PORTE := Vector3(2.0, 0.0, -4.9)
const DROITE_PORTE := Vector3(3.9, 0.0, -5.0)
const DEVANT_PRISE_PORTE := Vector3(4.95, 0.0, -5.72)
const DEVANT_PRISE_ESCALIER := Vector3(5.15, 0.0, -2.2)
const BOTTE_DANS_FAISCEAU := Vector3(3.6, 0.0, -5.8)
## On tire la botte à cette distance, dans son ombre (à l'opposé de la lampe).
const COTE_BOTTE := 0.17
const LAMPE_SECOURS := Vector3(4.55, 0.0, -5.35)

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _piece: Node
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_hall.cfg"
	Monde.reinitialiser()
	# Troisième passage : on arrive du salon, le fusible sur le salon.
	Monde.poser_fusible(&"salon")
	Monde.passer("res://scenes/levels/salon.tscn", HALL, &"Entree_Salon")
	_niveau = (load(HALL) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	# Les sorties sont vérifiées par leur signal : pas de vrai passage de pièce.
	_niveau.set(&"monde_continu", false)
	_ombre.died.connect(func(): _morte = true)
	_piece = _niveau.get_node("Piece")

	# --- L'arrivée : sous la porte du salon, dans l'ombre ---
	# La lampe brille : la première fois, un plan la montre, avec ses deux
	# prises (23/12).
	var vu_lampe := false
	for i in 1200:
		await physics_frame
		var cin := _niveau.find_child("CinematiqueLampe", true, false)
		vu_lampe = vu_lampe or cin != null
		if vu_lampe and cin == null:
			break
	await _frames(10)
	_check(vu_lampe and not _ombre.is_in_action(), "la première fois, un plan montre la lampe de secours et ses deux prises, puis la main revient")
	var p := _ombre.global_position
	_check(p.x < 0.6 and p.z < -1.0 and p.z > -1.8, "on arrive par la porte du salon (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte and _ombre.ink > 0.95, "on y arrive vivant, dans l'ombre (encre %.2f)" % _ombre.ink)

	# --- Les murs, le palier, l'escalier ---
	for nom in ["SET_Plafond", "SET_Mur_Camera_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Mur_Gauche", "SET_Mur_Droit", "SET_Mur_Fond", "SET_Palier", "SET_Escalier", "SET_Balustrade",
			"SET_Rampe", "OBJ_Porte_Salon", "OBJ_Porte_Entree", "OBJ_Porte_Placard", "OBJ_Lampe_Secours",
			"OBJ_Socle_Secours", "OBJ_Fil_Secours", "OBJ_Botte_1", "OBJ_Botte_2", "SET_Portemanteau",
			"OBJ_Prise_Porte", "OBJ_Prise_Escalier", "OBJ_Interrupteur_Perron", "SET_Cable_Perron",
			"SET_Fenetre_Palier_Vitre", "SET_Porte_Chambre", "SET_Porte_Parents", "OBJ_Porte_Bain"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)
	# Le tuyau apparent est retiré (23/12) : pas crédible dans une maison.
	_check(_niveau.find_child("SET_Tuyau", true, false) == null, "plus de tuyau apparent dans le hall")
	var haut := _sol_sous(Vector3(3.0, 4.0, -5.4))
	_check(absf(haut - 2.8) < 0.02, "le palier est à 2,8 m (%.2f)" % haut)
	var marches_ok := true
	for i in 14:
		var y := _sol_sous(Vector3(5.9, 3.5, -(1.0 + 0.2714 * (i + 0.5))))
		marches_ok = marches_ok and absf(y - 0.2 * (i + 1)) < 0.02
	_check(marches_ok, "l'escalier monte au palier en quatorze marches de 0,2 m")

	# --- Les lumières, fusible sur le salon : la lampe de secours ---
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var lune := _niveau.find_child("LUM_Lune", true, false) as Light3D
	var perron := _niveau.find_child("LUM_Perron", true, false) as Light3D
	var secours := _niveau.find_child("LUM_Secours", true, false) as Light3D
	var sous_salon := _niveau.find_child("LUM_Sous_Porte_Salon", true, false) as Light3D
	var sous_entree := _niveau.find_child("LUM_Sous_Porte_Entree", true, false) as Light3D
	for l in [lune, perron, secours, sous_salon, sous_entree]:
		_check(l != null and l.is_in_group(&"shadow_light"), "%s est une lumière du jeu" % (l.name if l else "?"))
	_check(lune.visible and secours.visible and not perron.visible and not sous_salon.visible and not sous_entree.visible,
			"fusible sur le salon : la lune et la lampe de secours ; ni perron ni cuisine")
	_check(_emissif("OBJ_Verre_Secours") and not _emissif("OBJ_Diode_Secours"),
			"le verre de la lampe de secours brille, sa diode de charge est éteinte")
	await _frames(3)
	var l_seuil := capteur.measure_at(SEUIL)
	_check(l_seuil > _ombre.seuil_brulure, "la lampe de secours éclaire le seuil de la porte d'entrée (%.2f)" % l_seuil)
	var l_dos := 0.0
	for q in [DERRIERE_LAMPE, PRISE_ESCALIER, PRISE_PORTE]:
		l_dos = maxf(l_dos, capteur.measure_at(q))
	_check(l_dos < _ombre.seuil_brulure, "derrière la lampe et aux deux prises, l'ombre (%.3f)" % l_dos)
	var l_placard := capteur.measure_at(PLACARD)
	_check(l_placard < _ombre.seuil_ombre_totale, "dans le placard sous l'escalier, le noir total (%.3f)" % l_placard)
	_check(capteur.measure_at(SOUS_PORTE_SALON) < _ombre.seuil_brulure, "la cuisine éteinte ne passe plus sous la porte du salon")

	# --- La lune, en bandes au pied de l'escalier ---
	var claires := 0
	var sombres := 0
	for i in 22:
		var l := capteur.measure_at(Vector3(4.2 + i * 0.1, 0.0, -0.6))
		if l > _ombre.seuil_brulure:
			claires += 1
		elif l < 0.06:
			sombres += 1
	_check(claires >= 3 and sombres >= 3, "la balustrade découpe la lune en bandes au pied de l'escalier (%d claires, %d sombres)" % [claires, sombres])

	# --- Fusible sur la cuisine : le perron et la cuisine ---
	Monde.poser_fusible(&"cuisine")
	_piece.appliquer_fusible()
	await _frames(3)
	_check(perron.visible and sous_salon.visible and sous_entree.visible and not secours.visible,
			"fusible sur la cuisine : le perron, la cuisine sous la porte du salon ; la lampe de secours éteinte")
	_check(not _emissif("OBJ_Verre_Secours") and _emissif("OBJ_Diode_Secours"), "la lampe de secours charge (diode verte)")
	var l_perron := capteur.measure_at(DEVANT_PORTE)
	_check(l_perron > _ombre.lumiere_reference, "par la vitre de la porte, le perron brûle très fort (%.2f)" % l_perron)
	# Sous la porte du salon, un fil faible : on le voit, il ne brûle pas
	# (le salon est une fausse piste au premier passage).
	var l_fil := 0.0
	for i in 10:
		for dz in [-0.3, 0.0, 0.3]:
			l_fil = maxf(l_fil, capteur.measure_at(Vector3(0.02 + i * 0.05, 0.0, -1.4 + dz)))
	_check(l_fil >= _ombre.seuil_ombre_totale and l_fil < _ombre.seuil_brulure,
			"un fil de lumière sous la porte du salon, faible : il ne brûle pas (%.3f au plus)" % l_fil)
	var vers_salon_1: ExitZone
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante.ends_with("salon.tscn"):
			vers_salon_1 = z
	var au_salon := [false]
	vers_salon_1.done = false
	vers_salon_1.reached.connect(func(): au_salon[0] = true)
	await _poser(Vector3(0.6, 0.0, -1.4))
	_morte = false
	_ombre.ink = 1.0
	# (Au-delà de la sortie, on change de pièce : l'encre se lit là.)
	var encre := 0.0
	for i in 600:
		if au_salon[0] or _morte:
			break
		encre = _ombre.ink
		await _aller(Vector3(-0.45, 0.0, -1.4), 4)
	_check(au_salon[0] and not _morte and encre > 0.9,
			"fusible sur la cuisine, la flaque entre au salon, intacte (encre %.2f)" % encre)
	vers_salon_1.done = false
	_check(capteur.measure_at(Vector3(3.0, 0.0, -3.0)) < _ombre.seuil_brulure, "le milieu du hall est dans l'ombre")
	Monde.poser_fusible(&"cave")
	_piece.appliquer_fusible()
	await _frames(3)
	_check(secours.visible and not perron.visible, "fusible sur la cave : la cuisine aussi est coupée, la lampe de secours s'allume")
	Monde.poser_fusible(&"salon")
	_piece.appliquer_fusible()

	# --- Le jeu : la lampe de secours garde la porte ---
	Monde.poser_fusible(&"salon")
	_piece.appliquer_fusible()
	var vers_porte: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante.ends_with("jardin.tscn"):
			vers_porte = z
	var dehors := [false]
	vers_porte.reached.connect(func(): dehors[0] = true)
	# À pied, de la gauche comme de la droite, le faisceau tue.
	for depart in [GAUCHE_PORTE, DROITE_PORTE]:
		await _poser(depart)
		_morte = false
		dehors[0] = false
		vers_porte.done = false
		await _aller(Vector3(2.9 if depart.x < 3.0 else 3.3, 0.0, -6.5), 400)
		_check(_morte and not dehors[0], "lampe allumée : à pied, de %s à la porte, on meurt" % depart)
		_ombre.respawn()
		await _frames(5)
		_morte = false

	# 1. La tourner vers le mur, depuis son arrière (dans son ombre).
	var tourner := _niveau.find_child("Tourner_Lampe", true, false) as Interactable
	_check(tourner != null and tourner.requires_human_form, "tourner la lampe demande la forme humaine")
	await _humain(DERRIERE_LAMPE)
	_check(_ombre.form == ShadowController.Form.HUMAN, "derrière la lampe, dans son ombre, on prend forme humaine")
	_check(_ombre.focus_activate == tourner, "derrière la lampe, on peut la tourner")
	await _appui(&"interact")
	await _frames(90)
	_check(_piece.lampe_tournee() and not _morte, "la lampe est tournée vers le mur, et l'ombre est intacte")
	_check(capteur.measure_at(SEUIL) < _ombre.seuil_ombre_totale and capteur.measure_at(GAUCHE_PORTE) < _ombre.seuil_ombre_totale,
			"tournée : la porte et son approche sont dans le noir (%.3f)" % capteur.measure_at(SEUIL))
	await _passer_la_porte(GAUCHE_PORTE, dehors, vers_porte, "lampe tournée")
	_piece.tourner_lampe(false)

	# 2. La rebrancher au pied de l'escalier, sur le circuit de la cave (22/12 :
	# le deuxième aller-retour au tableau).
	await _humain(DEVANT_PRISE_PORTE)
	var prise_porte := _niveau.find_child("Prise_Porte", true, false) as Interactable
	var prise_escalier := _niveau.find_child("Prise_Escalier", true, false) as Interactable
	_check(_ombre.form == ShadowController.Form.HUMAN and _ombre.focus_activate == prise_porte,
			"devant la prise de la porte, en forme humaine, on peut débrancher la lampe")
	await _appui(&"interact")
	await _frames(60)
	_check(_piece.prise_lampe() == &"main" and _piece.lampe_allumee(), "débranchée, la lampe brille toujours (sur sa batterie)")
	await _aller(DEVANT_PRISE_ESCALIER, 900)
	_check(not _morte and _ombre.form == ShadowController.Form.HUMAN,
			"on porte la fiche jusqu'au pied de l'escalier, dans l'ombre (%s, encre %.2f, forme %d)"
			% [_ombre.global_position.snapped(Vector3.ONE * 0.01), _ombre.ink, _ombre.form])
	_check(_ombre.focus_activate == prise_escalier, "devant la prise de l'escalier, on peut brancher la lampe")
	await _appui(&"interact")
	await _frames(60)
	_check(_piece.prise_lampe() == &"escalier" and _piece.lampe_allumee(),
			"fusible sur le salon, la prise de l'escalier n'a pas de courant : la lampe brille toujours")
	var etiquette := _niveau.find_child("SET_Etiquette_Prise_Cave", true, false) as MeshInstance3D
	_check(etiquette != null and (etiquette.global_transform * etiquette.get_aabb()).get_center()
			.distance_to(prise_escalier.global_position) < 0.4,
			"au-dessus de la prise de l'escalier, le pictogramme de la cave")
	# On redescend mettre le fusible sur la cave.
	Monde.poser_fusible(&"cave")
	_piece.appliquer_fusible()
	_check(not _piece.lampe_allumee(), "fusible sur la cave : la lampe charge et s'éteint")
	_check(_emissif("OBJ_Diode_Secours") and not _emissif("OBJ_Verre_Secours"), "sa diode verte se rallume")
	await _passer_la_porte(GAUCHE_PORTE, dehors, vers_porte, "lampe rebranchée")
	Monde.poser_fusible(&"salon")
	_piece.brancher(&"porte")

	# 3. Pousser une botte dans le faisceau, et s'étirer dans son ombre.
	var botte := _niveau.find_child("Botte_1_Corps", true, false) as CharacterBody3D
	var prise_botte := botte.get_node("Prise") as Grabbable
	var origine := botte.global_position
	await _humain(botte.global_position + Vector3(-COTE_BOTTE, 0.0, 0.0))
	_check(_ombre.form == ShadowController.Form.HUMAN, "à côté des bottes, dans l'ombre de l'une, on prend forme humaine")
	_ombre.grab(prise_botte)
	_check(_ombre.held == prise_botte, "debout, on saisit une botte")
	# En deux fois : d'abord par sa gauche (le haut est dans la lune) ; puis,
	# la lampe étant de biais, on se replace dans l'ombre de la botte avant
	# de la tirer jusqu'au mur.
	for z in [-5.5, BOTTE_DANS_FAISCEAU.z]:
		if _ombre.held == null:
			await _aller(_derriere(botte), 200)
			_ombre.grab(prise_botte)
		await _aller(_ombre.global_position + Vector3(0.0, 0.0, z - botte.global_position.z), 400)
		_check(not _morte and _ombre.form == ShadowController.Form.HUMAN and _ombre.held == prise_botte,
				"on tire la botte jusqu'à z %.2f en restant dans son ombre (%s ; morte %s, forme %d, tenue %s, L %.2f)"
				% [z, botte.global_position.snapped(Vector3.ONE * 0.01), _morte, _ombre.form, _ombre.held != null,
				_ombre.light_level])
		_ombre.release()
	var b := botte.global_position
	_check(absf(b.z - BOTTE_DANS_FAISCEAU.z) < 0.12, "la botte est dans le faisceau (%s)" % b.snapped(Vector3.ONE * 0.01))
	var ombre_botte := 0.0
	var vers_ombre := (b - LAMPE_SECOURS)
	vers_ombre.y = 0.0
	for k in 4:
		ombre_botte = maxf(ombre_botte, capteur.measure_at(b + vers_ombre.normalized() * (0.15 + 0.1 * k)))
	_check(ombre_botte < _ombre.seuil_brulure, "son ombre géante file vers la porte (%.3f)" % ombre_botte)
	_ombre.peut_etirer = true
	_ombre.set_form(ShadowController.Form.FLAT, true)
	await _frames(20)
	dehors[0] = false
	vers_porte.done = false
	await _poser(b + vers_ombre.normalized() * 0.15)
	_ombre.ink = 1.0
	_morte = false
	Input.action_press(&"etirer")
	await _frames(2)
	Input.action_release(&"etirer")
	for i in 600:   # le chemin se calcule par morceaux (budget de temps par image)
		await physics_frame
		if dehors[0] or _morte or (i > 10 and not _ombre.etiree):
			break
	_check(dehors[0] and not _morte and _ombre.ink > 0.5,
			"de l'ombre de la botte, on s'étire jusque sous la porte (%s, encre %.2f)"
			% [_ombre.global_position.snapped(Vector3.ONE * 0.01), _ombre.ink])
	_ombre.reformer()
	botte.global_position = origine
	await _frames(3)

	# --- Les sorties ---
	var vers_salon: ExitZone = null
	var vers_jardin: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			if (z as ExitZone).scene_suivante.ends_with("salon.tscn"):
				vers_salon = z
			elif (z as ExitZone).scene_suivante.ends_with("jardin.tscn"):
				vers_jardin = z
	_check(vers_salon != null and vers_salon.entree_suivante == &"Entree_Hall" and vers_salon.flaque_seulement,
			"sous la porte du salon, on retourne au salon (flaque seulement)")
	_check(vers_jardin != null and vers_jardin.flaque_seulement, "sous la porte d'entrée, on sort vers le jardin (flaque seulement)")
	var salon := (load(SALON) as PackedScene).instantiate()
	var depuis_salon := false
	for z in salon.find_children("*", "Area3D", true, false):
		if z is ExitZone and (z as ExitZone).scene_suivante == HALL and (z as ExitZone).entree_suivante == &"Entree_Salon":
			depuis_salon = true
	_check(depuis_salon, "le salon mène au hall, à l'entrée Entree_Salon")
	salon.free()
	var passee := [false, false]
	vers_salon.done = false
	vers_jardin.done = false
	vers_salon.reached.connect(func(): passee[0] = true)
	vers_jardin.reached.connect(func(): passee[1] = true)
	await _poser(Vector3(0.4, 0.0, -1.4))
	await _aller(Vector3(-0.45, 0.0, -1.4), 120)
	_check(passee[0], "la flaque se glisse sous la porte du salon")
	_ombre.invincible = true
	await _poser(Vector3(3.05, 0.0, -5.3))
	await _aller(Vector3(3.05, 0.0, -6.5), 150)
	_check(passee[1], "la flaque se glisse sous la porte d'entrée (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	_ombre.invincible = false

	await _premier_passage()
	await _cinematique_palier()

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


## Premier et deuxième passages : de la chambre, sous sa porte, sur le palier
## (le perron allumé) ; on descend par l'ombre, on remonte d'un saut par
## marche, on passe sous la porte de la salle de bain.
func _premier_passage() -> void:
	Monde.poser_fusible(&"cuisine")
	_piece.appliquer_fusible()
	if _ombre.form != ShadowController.Form.FLAT:
		_ombre.set_form(ShadowController.Form.FLAT, true)
	await _frames(3)
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var entree := _niveau.find_child("Entree_Chambre", true, false) as Node3D
	_check(entree != null and absf(entree.global_position.y - 2.8) < 0.02 and entree.global_position.x < 0.5,
			"l'entrée de la chambre est sur le palier, devant sa porte")
	# Le long du mur du fond, le palier est à l'ombre : la lune n'en touche
	# que le milieu.
	var l_fond := 0.0
	for i in 21:
		l_fond = maxf(l_fond, capteur.measure_at(Vector3(0.3 + i * 0.25, 2.8, -5.75)))
	_check(l_fond < _ombre.seuil_brulure, "le long du mur du fond, le palier est à l'ombre (%.3f au plus)" % l_fond)
	var l_marches := 0.0
	for k in range(2, 15):
		l_marches = maxf(l_marches, capteur.measure_at(_marche_hall(k)))
	_check(l_marches < _ombre.seuil_brulure, "l'escalier, au milieu des marches, est à l'ombre (%.3f au plus)" % l_marches)

	# Descendre : de la porte de la chambre au pied de l'escalier.
	await _poser(entree.global_position)
	_morte = false
	_ombre.ink = 1.0
	await _aller(Vector3(5.9, 2.8, -5.6), 600)
	await _aller(Vector3(5.9, 0.0, -0.7), 900)
	await _frames(20)
	var p := _ombre.global_position
	_check(p.y < 0.05 and p.z > -1.2 and not _morte, "on descend du palier au pied de l'escalier, vivant (%s, encre %.2f)" % [p.snapped(Vector3.ONE * 0.01), _ombre.ink])

	# L'interrupteur du perron : la touche, un clic, et le perron reste allumé.
	var inter := _niveau.find_child("Interrupteur_Perron", true, false) as Interactable
	_check(inter != null, "l'interrupteur du perron peut être actionné")
	if inter:
		var pied := Vector3(inter.global_position.x, 0.0, inter.global_position.z)
		var l_pied := capteur.measure_at(pied)
		_check(l_pied < _ombre.seuil_brulure, "au pied de l'interrupteur, on ne brûle pas (%.3f)" % l_pied)
		await _poser(pied)
		await _frames(5)
		_check(_ombre.focus_activate == inter, "au pied du mur, la touche de l'interrupteur s'affiche")
		_check(absf(inter.get_prompt_position().y - 1.05) < 0.15, "la touche est à la hauteur de l'interrupteur (%.2f)" % inter.get_prompt_position().y)
		var perron := _niveau.find_child("LUM_Perron", true, false) as Light3D
		await _appui(&"interact")
		# La première fois, une cinématique : le perron vacille, la caméra
		# suit le câble jusqu'au mur de la cuisine, puis le tuyau (22/12).
		var vue := false
		for i in 1200:
			await physics_frame
			var cin := _niveau.find_child("CinematiqueInterrupteur", true, false)
			vue = vue or cin != null
			if vue and cin == null:
				break
		await _frames(10)
		_check(vue and not _ombre.is_in_action(), "la première fois, la cinématique du câble et du tuyau, puis la main revient")
		_check(_piece.essais_interrupteur == 1 and perron.visible and Monde.fusible() == &"cuisine",
				"E : clic, le perron vacille et reste allumé")

	# Remonter : un saut par marche.
	await _poser(Vector3(5.9, 0.0, -0.87))   # au pied de la première marche
	_morte = false
	_ombre.ink = 1.0
	await _frames(20)   # posée : le premier saut part
	var ratés := 0
	for k in range(1, 15):
		for essai in 2:
			await _appui(&"jump")
			await _aller(_marche_hall(k), 60)
			await _frames(25)   # bien retombée sur la marche avant le saut suivant
			if _ombre.global_position.y > 0.2 * k - 0.05:
				break
			ratés += 1
	_check(ratés == 0, "aucun saut raté dans l'escalier (%d)" % ratés)
	await _aller(Vector3(5.9, 2.8, -5.3), 200)
	p = _ombre.global_position
	_check(p.y > 2.75 and not _morte, "en flaque, d'un saut par marche, on remonte au palier (%s)" % p.snapped(Vector3.ONE * 0.01))

	# Sous la porte de la salle de bain.
	var bain: ExitZone = _niveau.find_child("ZONE_Sortie_Bain", true, false)
	var passee := [false]
	bain.reached.connect(func(): passee[0] = true)
	await _aller(Vector3(6.95, 2.8, -5.45), 300)
	_check(passee[0] and not _morte, "la flaque passe sous la porte de la salle de bain (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))


## La cinématique du palier : la première fois qu'on arrive de la chambre,
## et seulement celle-là.
func _cinematique_palier() -> void:
	_niveau.queue_free()
	await _frames(2)
	Monde.reinitialiser()
	for fois in 2:
		Monde.passer("res://scenes/levels/chambre.tscn", HALL, &"Entree_Chambre")
		_niveau = (load(HALL) as PackedScene).instantiate()
		root.add_child(_niveau)
		current_scene = _niveau
		await _frames(5)
		_ombre = _niveau.get_node("Shadow")
		_piece = _niveau.get_node("Piece")
		var cin := _niveau.get_node_or_null("CinematiquePalier")
		if fois == 1:
			_check(cin == null, "la seconde fois, pas de cinématique")
			break
		var tempete := _niveau.find_child("Fenetre_Tempete", true, false) as Node3D
		var vitre := _niveau.find_child("SET_Fenetre_Palier_Vitre", true, false) as Node3D
		_check(cin != null and _ombre.is_in_action(), "de la chambre : la cinématique du palier, l'ombre attend")
		_check(tempete != null and not tempete.visible and vitre.visible, "avant l'éclair, la fenêtre montre la nuit peinte")
		var vu_cam := false
		var vu_oeil := false
		for i in 60 * 12:
			await physics_frame
			var cam := _niveau.get_viewport().get_camera_3d()
			vu_cam = vu_cam or (cam != null and cam.name == "CameraCinematique")
			vu_oeil = vu_oeil or (tempete.visible and not vitre.visible)
			if not is_instance_valid(cin):
				break
		_check(vu_cam, "la caméra de la cinématique a la main (les zones de caméra ne la reprennent pas)")
		_check(vu_oeil and Monde.lire("hall/oeil_vu", false), "l'éclair révèle l'œil de la tempête dans la fenêtre")
		_check(not is_instance_valid(cin), "la cinématique se termine")
		await _frames(5)
		var cam_fin := _niveau.get_viewport().get_camera_3d()
		_check(cam_fin != null and cam_fin.name != "CameraCinematique" and _niveau.get_node("Hud").visible and not _ombre.is_in_action(),
				"puis la caméra de jeu, le HUD, et l'ombre reprend la main (%s %s %s)" % [cam_fin.name if cam_fin else "?", _niveau.get_node("Hud").visible, _ombre.is_in_action()])
		_check(tempete.visible, "ensuite, la fenêtre montre toujours l'œil de la tempête")
		_niveau.queue_free()
		await _frames(2)


## Le milieu de la marche `k` (1 en bas, 14 en haut) de l'escalier du hall.
func _marche_hall(k: int) -> Vector3:
	return Vector3(5.9, 0.2 * k, -(1.0 + 0.2714 * (k - 0.5)))


## Derrière la botte vue de la lampe : dans son ombre.
func _derriere(botte: Node3D) -> Vector3:
	var d := botte.global_position - LAMPE_SECOURS
	d.y = 0.0
	return botte.global_position + d.normalized() * COTE_BOTTE


## Prend forme humaine en `p` (dans le noir total).
func _humain(p: Vector3) -> void:
	await _poser(p)
	_morte = false
	_ombre.ink = 1.0
	await _appui(&"transform")
	await _frames(40)


## La flaque va à pied de `depart` à sous la porte d'entrée : elle passe, vivante.
func _passer_la_porte(depart: Vector3, dehors: Array, zone: ExitZone, quoi: String) -> void:
	await _poser(depart)
	_morte = false
	_ombre.ink = 1.0
	dehors[0] = false
	zone.done = false
	await _aller(Vector3(2.9, 0.0, -6.5), 500)
	_check(dehors[0] and not _morte, "%s : à pied, on passe sous la porte d'entrée (encre %.2f)" % [quoi, _ombre.ink])


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(2)


## Hauteur du sol sous `p` (rayon vers le bas), ou -1.
func _sol_sous(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 6.0, 1)
	var h := _niveau.get_world_3d().direct_space_state.intersect_ray(q)
	return (h.position as Vector3).y if h else -1.0


func _emissif(nom: String) -> bool:
	var m := _niveau.find_child(nom, true, false) as MeshInstance3D
	var mat := m.get_active_material(0) as StandardMaterial3D if m else null
	return mat != null and mat.emission_enabled


func _poser(p: Vector3) -> void:
	if _ombre.held:
		_ombre.release()
	if _ombre.form != ShadowController.Form.FLAT:
		_ombre.set_form(ShadowController.Form.FLAT, true)
	_ombre.reformer()
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _aller(cible: Vector3, n: int) -> void:
	var cam := _niveau.get_viewport().get_camera_3d()
	var droite := cam.global_basis.x
	var avant := -cam.global_basis.z
	droite.y = 0.0
	avant.y = 0.0
	var actions := [&"move_right", &"move_left", &"move_back", &"move_forward"]
	for i in n:
		var d := cible - _ombre.global_position
		d.y = 0.0
		if d.length() < 0.05 or _morte:
			break
		d = d.normalized()
		var v := Vector2(d.dot(droite.normalized()), -d.dot(avant.normalized())).normalized()
		var forces := [maxf(v.x, 0.0), maxf(-v.x, 0.0), maxf(v.y, 0.0), maxf(-v.y, 0.0)]
		for k in 4:
			Input.action_release(actions[k])
			if forces[k] > 0.0:
				Input.action_press(actions[k], forces[k])
		await physics_frame
	for a in actions:
		Input.action_release(a)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)
