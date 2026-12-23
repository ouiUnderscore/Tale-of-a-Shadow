extends SceneTree
## Test de la cave (décor Blender `cave.glb`, tools/blender/cave.py), sans
## fenêtre :   godot --headless --path . -s res://tests/test_cave.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, cage d'escalier) à 5 (mur
## droit), z = 0 (côté caméra) à -4 (mur avant, soupirail), sol à y = 0 ;
## le palier et la porte de la cuisine sont à y = 2,4. Conception :
## docs/maison_tutoriel.md.

const CAVE := "res://scenes/levels/cave.tscn"
const CUISINE := "res://scenes/pieces/cuisine.tscn"
## Le coin du tableau, derrière le ballon d'eau chaude, au pied du marchepied.
const COIN := Vector3(4.8, 0.0, -3.44)
## Le dessus des trois marches du marchepied, sous le tableau.
const MARCHES := [Vector3(4.8, 0.27, -3.58), Vector3(4.8, 0.54, -3.7), Vector3(4.8, 0.81, -3.84)]

var _failures := 0
var _niveau: Node3D
var _ombre: ShadowController
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cave.cfg"
	Monde.reinitialiser()
	# On arrive de la cuisine, sous la porte.
	Monde.passer("res://scenes/levels/cuisine.tscn", CAVE, &"Entree_Cuisine")
	_niveau = (load(CAVE) as PackedScene).instantiate()
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_ombre.died.connect(func(): _morte = true)

	# --- L'arrivée : sur le palier, devant la porte de la cuisine ---
	await _frames(60)
	var p := _ombre.global_position
	_check(p.y > 2.3 and p.y < 2.6 and p.x > 0.1 and p.x < 0.95 and p.z < -3.15,
			"on arrive sur le palier, en haut de l'escalier (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _morte, "on y arrive vivant")

	# --- Les murs et les lumières ---
	for nom in ["SET_Plafond", "SET_Mur_Camera_Fantome", "SET_Plafond_Cage", "SET_Cage_Cloison_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Mur_Avant", "SET_Mur_Gauche", "SET_Mur_Droit"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.visible and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
				"%s est visible" % nom)
	var perron := _niveau.find_child("LUM_Perron", true, false) as Light3D
	var ampoule := _niveau.find_child("LUM_Ampoule_Cave", true, false) as Light3D
	_check(perron != null and perron.visible and perron.is_in_group(&"shadow_light"),
			"la lampe du perron éclaire par le soupirail")
	_check(ampoule != null and not ampoule.visible and ampoule.is_in_group(&"shadow_light"),
			"l'ampoule de la cave est éteinte (le fusible est sur la cuisine)")
	for nom in ["OBJ_Tableau", "SET_Ballon", "SET_Marches", "OBJ_Porte_Cuisine"]:
		_check(_niveau.find_child(nom, true, false) != null, "%s est là" % nom)

	# --- La lumière : la bande du perron, l'ombre du ballon, le coin ---
	var capteur := _ombre.get_node("LightSensor") as LightSensor
	var l_bande := capteur.measure_at(Vector3(3.0, 0.0, -2.9))
	_check(l_bande > 2.5, "la bande du perron, en travers de la cave, brûle fort (%.2f)" % l_bande)
	var l_ballon := capteur.measure_at(Vector3(4.35, 0.0, -2.8))
	_check(l_ballon < _ombre.seuil_brulure, "l'ombre du ballon coupe la bande (%.3f)" % l_ballon)
	var l_coin := capteur.measure_at(COIN)
	_check(l_coin < _ombre.seuil_ombre_totale, "le coin du tableau est dans le noir total (%.3f)" % l_coin)
	var l_penombre := capteur.measure_at(Vector3(3.0, 0.0, -1.5))
	_check(l_penombre > _ombre.seuil_ombre_totale and l_penombre < _ombre.seuil_brulure,
			"ailleurs, la pénombre du renvoi, sans danger (%.3f)" % l_penombre)

	# La bande va de la cloison de l'escalier au ballon : pas de passage le
	# long des murs. Et pas de mur à longer au-dessus : le pouvoir « mur »
	# n'est pas donné dans la maison (le couloir qui le donnait est supprimé).
	for x in [1.0, 1.5, 3.9]:
		var l := capteur.measure_at(Vector3(x, 0.0, -2.8))
		_check(l > _ombre.seuil_brulure, "la bande brûle aussi en x = %.1f (%.2f)" % [x, l])
	_check(not _ombre.peut_monter_murs, "arrivée par la cuisine : la flaque ne sait pas tenir au mur")
	await _poser(Vector3(4.6, 0.0, -2.0))
	await _aller(Vector3(5.4, 0.0, -2.0), 120)
	_check(_ombre.global_position.y < 0.1 and not _morte,
			"poussée contre le mur droit, dans la pénombre, elle reste au sol (y %.2f)" % _ombre.global_position.y)
	await _poser(Vector3(1.3, 0.0, -2.0))
	await _aller(Vector3(0.5, 0.0, -2.0), 120)
	_check(_ombre.global_position.y < 0.1 and not _morte,
			"poussée contre la cloison de l'escalier, elle reste au sol (y %.2f)" % _ombre.global_position.y)

	# Traverser la bande à pied tue ; par l'ombre du ballon, on arrive au coin.
	await _poser(Vector3(2.6, 0.0, -2.0))
	await _aller(Vector3(2.6, 0.0, -3.7), 200)
	_check(_morte, "traverser la bande du perron à pied tue (encre %.2f)" % _ombre.ink)
	_ombre.respawn()
	_morte = false
	await _poser(Vector3(4.35, 0.0, -2.0))
	for c in [Vector3(4.35, 0.0, -2.95), Vector3(4.75, 0.0, -3.0), COIN]:
		await _aller(c, 200)
	p = _ombre.global_position
	_check(not _morte and p.distance_to(COIN) < 0.15 and _ombre.ink > 0.95,
			"par l'ombre du ballon, on gagne le coin du tableau sans brûler (%s)" % p.snapped(Vector3.ONE * 0.01))
	await _frames(10)
	_check(_ombre.light_level < _ombre.seuil_ombre_totale, "dans le coin, le noir total (forme humaine possible)")

	# --- Le tableau : on monte le marchepied en forme humaine ---
	for m in MARCHES:
		_check(capteur.measure_at(m) < _ombre.seuil_ombre_totale,
				"la marche à %.2f m est dans le noir (%.3f)" % [m.y, capteur.measure_at(m)])
	var piece := _niveau.get_node("Piece")
	var tableau := _niveau.find_child("Tableau", true, false) as Interactable
	_check(tableau != null and tableau.requires_human_form, "le tableau demande la forme humaine")
	_check(_ombre.can_transform(), "au pied du marchepied, on peut prendre forme humaine")
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "forme humaine au pied du marchepied")
	_check(_ombre.focus_activate != tableau, "du sol, le tableau est hors d'atteinte")
	await _grimper()
	p = _ombre.global_position
	_check(p.y > 0.78 and p.z < -3.76 and _ombre.form == ShadowController.Form.HUMAN and not _morte,
			"trois sauts : en haut du marchepied, en forme humaine (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(_ombre.focus_activate == tableau, "d'en haut, le tableau est à portée")

	# Ordre des appuis (audit du 22/12) : cuisine → cave → salon → cuisine. Le
	# premier appui allume la cave sur le joueur : l'erreur sans danger, qui
	# montre la règle avant la solution.
	var perron_l := _niveau.find_child("LUM_Perron", true, false) as Light3D
	_check(Monde.fusible() == &"cuisine" and perron_l.visible, "au départ, le fusible est sur la cuisine")
	_check(_voyant("Cuisine") and not _voyant("Salon") and not _voyant("Cave"), "seul le voyant de la cuisine brille")
	var fus := _niveau.find_child("OBJ_Fusible", true, false) as Node3D
	var x_cuisine := fus.global_position.x

	# Cuisine → cave : l'ampoule brûle toute la cave, sauf le coin et le marchepied.
	# La première fois, un plan suit son câble jusqu'à la tirette (22/12).
	await _appui(&"interact")
	var vu := false
	for i in 900:
		await physics_frame
		var cin := _niveau.find_child("CinematiqueAmpoule", true, false)
		vu = vu or cin != null
		if vu and cin == null:
			break
	await _frames(10)
	_check(vu and not _ombre.is_in_action(), "la première fois, la caméra suit le câble de l'ampoule jusqu'à sa tirette, puis la main revient")
	_check(Monde.fusible() == &"cave" and ampoule.visible, "le premier appui passe sur la cave : l'ampoule s'allume")
	var l_cave := capteur.measure_at(Vector3(3.0, 0.0, -1.5))
	_check(l_cave > 0.5, "ampoule allumée : la cave brûle (%.2f)" % l_cave)
	_check(capteur.measure_at(COIN) < _ombre.seuil_ombre_totale, "le coin reste noir (%.3f)" % capteur.measure_at(COIN))
	_check(not _ombre.is_lit and _ombre.form == ShadowController.Form.HUMAN and not _morte,
			"en haut du marchepied, l'ampoule ne l'atteint pas (%.3f)" % _ombre.light_level)
	_check(absf(fus.global_position.x - x_cuisine) > 0.05, "le fusible a changé d'emplacement")

	# Cave → salon : le perron et l'ampoule éteints, toute la cave est noire.
	await _appui(&"interact")
	await _frames(60)
	_check(Monde.fusible() == &"salon", "le deuxième appui passe sur le salon")
	_check(not perron_l.visible and not ampoule.visible, "fusible sur le salon : perron et ampoule éteints")
	_check(capteur.measure_at(Vector3(3.0, 0.0, -2.9)) < _ombre.seuil_ombre_totale,
			"fusible sur le salon : la bande du perron a disparu (%.3f)" % capteur.measure_at(Vector3(3.0, 0.0, -2.9)))
	_check(_voyant("Salon") and not _voyant("Cuisine"), "le voyant du salon brille")
	var vitre := _niveau.find_child("SET_Soupirail_Vitre", true, false) as MeshInstance3D
	var vue := vitre.material_override as ShaderMaterial
	_check(vue != null and float(vue.get_shader_parameter(&"perron")) == 0.0,
			"le soupirail ne montre plus la lueur du perron")

	# Cave → cuisine : retour à l'état de départ.
	await _appui(&"interact")
	await _frames(60)
	_check(Monde.fusible() == &"cuisine" and perron_l.visible and not ampoule.visible,
			"remis sur la cuisine : on revient au départ")
	_check(float(vue.get_shader_parameter(&"perron")) == 1.0, "le soupirail retrouve la lueur du perron")

	# L'état survit au changement de pièce : la cave relit le tableau.
	Monde.poser_fusible(&"salon")
	piece.appliquer_fusible()
	_check(not perron_l.visible and _voyant("Salon"), "la cave relit le fusible noté dans le monde")
	Monde.poser_fusible(&"cuisine")
	piece.appliquer_fusible()

	# --- Remonter l'escalier : un saut par marche (contremarches de 0,2 m) ---
	# Ampoule allumée (fusible sur la cave), le milieu de l'escalier brûle : on
	# ne sort pas, sauf à revenir au tableau.
	Monde.poser_fusible(&"cave")
	piece.appliquer_fusible()
	await _frames(3)
	var l_marche := capteur.measure_at(_marche(6))
	_check(l_marche > _ombre.seuil_brulure, "ampoule allumée, le milieu de l'escalier brûle (%.2f)" % l_marche)
	Monde.poser_fusible(&"cuisine")
	piece.appliquer_fusible()
	await _frames(3)
	var l_max := 0.0
	for k in range(1, 12):
		l_max = maxf(l_max, capteur.measure_at(_marche(k)))
	_check(l_max < _ombre.seuil_brulure, "fusible sur la cuisine, tout l'escalier est à l'abri (%.3f au plus)" % l_max)
	if _ombre.form == ShadowController.Form.HUMAN:
		await _appui(&"transform")
		await _frames(40)
	await _poser(Vector3(0.475, 0.0, -0.1))
	_check(_ombre.form == ShadowController.Form.FLAT, "en flaque au pied de l'escalier")
	for k in range(11, -1, -1):
		await _appui(&"jump")
		await _aller(_marche(k) if k > 0 else Vector3(0.475, 2.4, -3.5), 60)
		await _frames(15)
	p = _ombre.global_position
	_check(p.y > 2.35 and p.z < -3.2 and not _morte, "en flaque, d'un saut par marche, on remonte au palier (%s)" % p.snapped(Vector3.ONE * 0.01))

	# --- La tirette, en haut de l'escalier (22/12, deuxième aller-retour) ---
	# Fusible sur le salon (la cave est noire), on prend forme humaine sur le
	# palier et l'on tire la cordelette ; puis fusible sur la cave : l'ampoule
	# reste éteinte, l'escalier aussi, on remonte.
	var tirette := _niveau.find_child("Tirette", true, false) as Interactable
	_check(tirette != null and tirette.requires_human_form, "la tirette de l'ampoule demande la forme humaine")
	if tirette:
		Monde.poser_fusible(&"salon")
		piece.appliquer_fusible()
		var pied_t := Vector3(tirette.global_position.x, 2.4, tirette.global_position.z + 0.12)
		await _poser(pied_t)
		await _frames(5)
		_check(_ombre.can_transform(), "fusible sur le salon, sous la tirette, le noir total (%.3f)" % _ombre.light_level)
		await _appui(&"transform")
		await _frames(40)
		_check(_ombre.form == ShadowController.Form.HUMAN and _ombre.focus_activate == tirette,
				"debout sur le palier, la tirette est à portée (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
		await _appui(&"interact")
		await _frames(60)
		_check(Monde.lire("cave/tirette", false), "on tire la cordelette : la tirette est coupée")
		Monde.poser_fusible(&"cave")
		piece.appliquer_fusible()
		await _frames(3)
		var ampoule_t := _niveau.find_child("LUM_Ampoule_Cave", true, false) as Light3D
		var l_t := 0.0
		for k in range(1, 12):
			l_t = maxf(l_t, capteur.measure_at(_marche(k)))
		_check(not ampoule_t.visible and l_t < _ombre.seuil_brulure,
				"tirette coupée, fusible sur la cave : l'ampoule reste éteinte, l'escalier à l'abri (%.3f)" % l_t)
		await _appui(&"interact")
		await _frames(60)
		_check(not Monde.lire("cave/tirette", true) and ampoule_t.visible, "on la retire : l'ampoule se rallume")
		Monde.poser_fusible(&"cuisine")
		piece.appliquer_fusible()
		await _appui(&"transform")
		await _frames(40)
		await _poser(Vector3(0.475, 2.4, -3.5))

	# --- La sortie : sous la porte, vers la cuisine ---
	var sortie: ExitZone = null
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			sortie = z
	_check(sortie != null and sortie.scene_suivante == "res://scenes/levels/cuisine.tscn"
			and sortie.entree_suivante == &"Entree_Cave" and sortie.flaque_seulement,
			"sous la porte, on remonte vers la cuisine (flaque seulement)")
	var cuisine := (load(CUISINE) as PackedScene).instantiate()
	_check(cuisine.find_child("Entree_Cave", true, false) != null, "la cuisine a son arrivée depuis la cave")
	cuisine.free()
	# Et on y passe vraiment, en flaque, depuis le palier (la pièce change
	# ensuite : plus rien ne touche au niveau après).
	var passee := [false]
	sortie.reached.connect(func(): passee[0] = true)
	await _aller(Vector3(-0.4, 2.4, -3.6), 120)
	_check(passee[0], "du palier, la flaque se glisse sous la porte de la cuisine")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


func _poser(p: Vector3) -> void:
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


## En forme humaine, pousse vers le mur du tableau et saute trois fois :
## une marche par saut.
func _grimper() -> void:
	for i in 3:
		Input.action_press(&"jump")
		await _frames(2)
		Input.action_release(&"jump")
		await _aller(Vector3(4.8, 0.0, -3.95), 45)
		await _frames(20)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(2)


## Le milieu de la marche n° k (1 en haut, 11 en bas ; cave.py : 12 marches,
## 0,2 m de haut, 0,26 m de giron, le palier à 2,4 m).
func _marche(k: int) -> Vector3:
	return Vector3(0.475, 2.4 - 0.2 * k, -(3.15 - 0.26 * k + 0.13))


## Vrai si le voyant du circuit `nom` brille.
func _voyant(nom: String) -> bool:
	var v := _niveau.find_child("OBJ_Voyant_" + nom, true, false) as MeshInstance3D
	var m := v.get_surface_override_material(0) as StandardMaterial3D if v else null
	return m != null and m.emission_enabled


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)
