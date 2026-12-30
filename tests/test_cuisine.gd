extends SceneTree
## Test de la cuisine (décor Blender `cuisine.glb`, tools/blender/cuisine.py),
## sans fenêtre :   godot --headless --path . -s res://tests/test_cuisine.gd
## Repère de la pièce (Godot) : x = 0 (mur gauche, arche) à 4,6 (mur droit,
## porte de la cave), z = 0 (côté salon, caméra) à -4 (mur avant, fenêtre),
## sol à y = 0. Conception : docs/maison_tutoriel.md.

const CUISINE := "res://scenes/levels/cuisine.tscn"
## Sous la table, en noir total.
const SOUS_TABLE := Vector3(2.6, 0.0, -2.3)
## Sous le bord de la table côté buffet : d'ici, on s'étire vers le buffet.
const BORD_TABLE := Vector3(2.9, 0.0, -2.0)
## Où pousser le tabouret pour que son ombre rejoigne celle du buffet.
const TABOURET_BIEN_PLACE := Vector3(3.25, 0.0, -1.65)

var _failures := 0
var _niveau: Node3D
var _piece: Piece
var _ombre: ShadowController
var _capteur: LightSensor
var _morte := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_cuisine.cfg"
	Monde.reinitialiser()
	# On arrive des canalisations, par le robinet de l'évier.
	Monde.passer("res://scenes/levels/canalisations.tscn", CUISINE, &"Entree_Evier")
	_niveau = (load(CUISINE) as PackedScene).instantiate()
	_piece = _niveau.get_node("Piece")
	_piece.set(&"eclairs_actifs", false)
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_ombre.died.connect(func(): _morte = true)

	# --- L'arrivée : cinématique, un bras d'encre sort du bec et ouvre le
	# mitigeur, l'eau chasse le reste de l'ombre dans le bac ---
	var poignee := _niveau.find_child("OBJ_Robinet_Poignee", true, false) as Node3D
	var eau := _niveau.find_child("EauRobinet", true, false) as GPUParticles3D
	var a0 := poignee.rotation.y
	_check(not eau.emitting and not _ombre.visible, "à l'arrivée, robinet fermé, l'ombre est dans le robinet")
	var vu_cin := false
	var vu_bras := false
	var haut := 0.0
	for i in 600:
		await physics_frame
		vu_cin = vu_cin or _niveau.find_child("CinematiqueRobinet", true, false) != null
		vu_bras = vu_bras or _niveau.find_child("BrasRobinet", true, false) != null
		if _ombre.visible:
			haut = maxf(haut, _ombre.global_position.y)
		if i > 60 and _ombre.visible and not _ombre.is_in_action() and _niveau.find_child("CinematiqueRobinet", true, false) == null:
			break
	_check(vu_cin and vu_bras, "une cinématique : le bras d'encre sort du bec")
	_check(absf(poignee.rotation.y - a0 - PI / 2.0) < 0.01, "il tourne la poignée d'un quart de tour")
	_check(eau.emitting and bool(Monde.lire("cuisine/robinet", false)), "l'eau coule et le robinet reste ouvert")
	_check(_niveau.find_child("BrasRobinet", true, false) == null and not _ombre.is_in_action()
			and _ombre.form == ShadowController.Form.FLAT,
			"le bras est rentré, l'ombre reprend la main")
	var p := _ombre.global_position
	_check(haut > 1.0, "l'eau chasse le reste de l'ombre par le bec (%.2f)" % haut)
	_check(p.y > 0.6 and p.y < 0.75 and p.x > 2.1 and p.x < 2.8 and p.z < -3.5,
			"et retombe dans le bac de l'évier (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _ombre.is_lit and not _morte, "dans le bac, à l'abri (%.3f)" % _ombre.light_level)
	_check(_niveau.find_children("*", "Label", true, false).all(func(l): return not (l as Label).is_visible_in_tree() or (l as Label).text == "" or l.name in [&"Key", &"Action"]),
			"aucun bandeau de texte à l'arrivée")
	# La vitre : le dehors en profondeur, la pluie animée, le perron allumé.
	var vue0 := (_niveau.find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D).material_override as ShaderMaterial
	_check(vue0 != null and vue0.shader.resource_path.ends_with("vue_fenetre.gdshader")
			and is_equal_approx(float(vue0.get_shader_parameter(&"perron")), 1.0),
			"la vitre montre le dehors (pluie animée, perron allumé)")

	# --- Les lumières ---
	_check(_niveau.get_tree().get_nodes_in_group(&"shadow_light").size() >= 5, "suspension, hotte, frigo, renvoi, éclair comptent")
	_check(_mesure(SOUS_TABLE) < _ombre.seuil_ombre_totale, "sous la table : noir total (%.3f)" % _mesure(SOUS_TABLE))
	_check(_mesure(Vector3(3.45, 0.9, -3.85)) > _ombre.seuil_brulure, "le plan entre les bocaux brûle (%.3f)" % _mesure(Vector3(3.45, 0.9, -3.85)))
	_check(_mesure(Vector3(3.1, 0.9, -3.9)) < _ombre.seuil_brulure, "l'ombre de la boîte à pain protège (%.3f)" % _mesure(Vector3(3.1, 0.9, -3.9)))
	_check(_mesure(Vector3(1.2, 0.0, -2.6)) > _ombre.seuil_brulure, "le frigo brûle au sol (%.3f)" % _mesure(Vector3(1.2, 0.0, -2.6)))
	for nom in ["SET_Plafond", "SET_Mur_Salon_Fantome"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "%s ne fait que de l'ombre" % nom)
	for nom in ["SET_Mur_Avant", "SET_Mur_Gauche", "SET_Mur_Droit"]:
		var m := _niveau.find_child(nom, true, false) as GeometryInstance3D
		_check(m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and m.visible, "%s est visible" % nom)

	# --- La hotte et le morceau « s'étirer » ---
	var goutte := _niveau.find_child("Goutte_Hotte", true, false) as Node3D
	var hotte := _niveau.find_child("LUM_Hotte", true, false) as Light3D
	_check(goutte != null and hotte != null and hotte.visible, "la goutte attend sous la hotte allumée")
	var sur_plaque := goutte.global_position
	_check(_mesure(sur_plaque) > _ombre.seuil_brulure, "hotte allumée, la goutte est dans la lumière (%.3f)" % _mesure(sur_plaque))
	await _poser(Vector3(3.18, 0.9, -3.88))   # dans l'ombre de la boîte à pain, sous l'interrupteur
	_check(not _ombre.is_lit, "sous l'interrupteur, à l'ombre de la boîte à pain")
	_check(_ombre.focus_activate != null and _ombre.focus_activate.name == "Interrupteur_Hotte",
			"l'interrupteur de la hotte est à portée")
	await _appui(&"interact")
	await _frames(60)
	_check(not hotte.visible, "l'interrupteur éteint la hotte")
	_check(_mesure(sur_plaque) < _ombre.seuil_ombre_totale, "hotte éteinte, le faitout cache la goutte (%.3f)" % _mesure(sur_plaque))
	_check(not _ombre.peut_etirer and not Monde.a(&"etirer"), "avant la goutte, pas de « s'étirer »")
	var hud := _niveau.get_node("Hud") as Hud
	_check(not hud.get_capacites().visible, "avant la goutte, aucun morceau en haut à gauche")
	await _poser(sur_plaque + Vector3(0, 0.02, 0))
	var vu_cin_morceau := false
	var bloquee := false
	for i in 900:
		await physics_frame
		vu_cin_morceau = vu_cin_morceau or _niveau.find_child("CinematiqueMorceau", true, false) != null
		bloquee = bloquee or (_ombre.is_in_action() and Monde.a(&"etirer"))
		if i > 30 and _niveau.find_child("Absorption", true, false) == null:
			break
	_check(Monde.a(&"etirer") and _ombre.peut_etirer, "la goutte rend « s'étirer »")
	_check(vu_cin_morceau and bloquee, "une courte cinématique, commandes bloquées")
	_check(_niveau.find_child("Absorption", true, false) == null and not _ombre.is_in_action()
			and Engine.time_scale == 1.0, "puis l'ombre reprend la main")
	var capa := hud.get_capacites()
	# La touche vole jusqu'à son emplacement après la cinématique : on lui
	# laisse le temps d'arriver, et d'être écrite (les étiquettes existent
	# toujours, vides : c'est leur texte qui compte).
	for i in 240:
		if capa.visible and capa.find_children("Key", "Label", false, false).any(func(l): return (l as Label).text != ""):
			break
		await process_frame
	_check(capa.visible and capa.montrees().size() == 1 and capa.montrees()[0] == &"etirer"
			and capa.find_children("Key", "Label", false, false).any(func(l): return (l as Label).text == Hud.key_label(&"etirer")),
			"en haut à gauche : la goutte d'« s'étirer », pleine, avec sa touche (%s)" % [capa.montrees()])
	_check(Capacites.EMPLACEMENTS > 1, "et des emplacements en creux pour les morceaux à retrouver")
	var ouverts := 0.0
	var fin := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < fin:
		var tous := 1.0
		for i in range(1, Capacites.EMPLACEMENTS):
			tous = minf(tous, capa.ouverture(i))
		ouverts = maxf(ouverts, tous)
		await process_frame
	_check(ouverts > 0.9 and capa.ouverture(0) == 0.0, "les yeux des creux s'ouvrent un instant (%.2f)" % ouverts)
	_check(capa.ouverture(1) == 0.0 and capa.ouverture(Capacites.EMPLACEMENTS - 1) == 0.0, "puis se rendorment")
	# La goutte prise, une mort ramène au pied de la chaise, pas à l'évier.
	_ombre.respawn()
	await _frames(20)
	p = _ombre.global_position
	_check(absf(p.x - 3.3) < 0.15 and absf(p.z + 3.05) < 0.15 and p.y < 0.2 and not _ombre.is_lit,
			"la goutte prise, on reprend au pied de la chaise, à l'ombre (%s, %.3f)" % [p.snapped(Vector3.ONE * 0.01), _ombre.light_level])

	# --- Sans le tabouret : l'ombre de la table s'arrête contre le buffet ---
	await _poser(BORD_TABLE)
	await _frames(90)
	_check(not _ombre.indice_etirer and not hud.is_etirer_prompt_visible(),
			"sans le tabouret, pas de touche : l'étirement ne mène pas à une sortie")
	await _etirer()
	p = _ombre.global_position
	_check(p.x > 3.5 and not _ombre.is_lit and not _morte,
			"du bord de la table, on glisse jusqu'au buffet (%s)" % p.snapped(Vector3.ONE * 0.01))
	_check(not _sortie().done and (p.x < 3.85 or p.z < -1.05), "sans le tabouret, on n'atteint pas la porte de la cave")

	# --- Le passage est fermé : contourner le buffet à pied, c'est mourir ---
	await _poser(Vector3(3.0, 0.0, -2.2))
	for c in [Vector3(3.7, 0.0, -1.35), Vector3(3.85, 0.0, -0.95), Vector3(4.35, 0.0, -0.6)]:
		await _aller(c, 150)
	_check(_morte, "contourner le buffet à pied, dans la lumière de la suspension, tue (encre %.2f)" % _ombre.ink)
	_ombre.respawn()
	_morte = false
	await _poser(Vector3(3.0, 0.0, -2.2))
	for c in [Vector3(3.0, 0.0, -0.4), Vector3(4.35, 0.0, -0.4)]:
		await _aller(c, 150)
	_check(_morte, "passer par devant, dans la lumière du frigo, tue aussi")
	_ombre.respawn()
	_morte = false

	# --- Sous la table : forme humaine, on saisit le tabouret ---
	await _poser(SOUS_TABLE)
	_check(_ombre.can_transform(), "sous la table, on peut prendre forme humaine")
	await _appui(&"transform")
	await _frames(40)
	_check(_ombre.form == ShadowController.Form.HUMAN, "forme humaine sous la table")
	var corps := _niveau.find_child("Tabouret_Corps", true, false) as CharacterBody3D
	var prise := corps.get_node("Prise") as Grabbable
	_check(corps != null and prise != null, "le tabouret se pousse (Grabbable)")
	_ombre.grab(prise)
	_check(_ombre.held == prise, "debout, on saisit le tabouret")
	_ombre.release()
	_ombre.set_form(ShadowController.Form.FLAT, true)

	# --- Le vrai usage : tabouret bien placé, on enchaîne jusqu'à la cave ---
	corps.global_position = TABOURET_BIEN_PLACE
	await _frames(5)
	await _poser(BORD_TABLE)
	_check(not bool(Monde.lire(ShadowController.CLE_ETIRER_APPRIS, false)), "« s'étirer » n'a encore mené nulle part")
	for i in 600:
		await physics_frame
		if hud.is_etirer_prompt_visible():
			break
	_check(_ombre.indice_etirer and hud.is_etirer_prompt_visible() and hud.get_etirer_prompt_key() == Hud.key_label(&"etirer"),
			"tabouret bien placé : la touche de « s'étirer » paraît au-dessus de l'ombre (indice %s, visible %s, sonde %s, forme %d, éclairée %s)"
			% [_ombre.indice_etirer, hud.is_etirer_prompt_visible(), _ombre.sonder_etirement, _ombre.form, _ombre.is_lit])
	await _etirer()
	_check(bool(Monde.lire(ShadowController.CLE_ETIRER_APPRIS, false)), "l'étirement a mené à la sortie : appris")
	await _frames(3)
	_check(not hud.is_etirer_prompt_visible(), "la touche ne revient plus")
	p = _ombre.global_position
	_check(p.x > 4.2 and p.z > -0.95 and p.z < -0.25 and not _ombre.is_lit,
			"tabouret bien placé : table, tabouret, buffet, jusqu'au seuil de la porte de la cave (%s)" % p.snapped(Vector3.ONE * 0.01))
	# Puis on se glisse sous la porte, comme sous toutes les portes.
	await _vers(Vector3.RIGHT, 60)
	_check(_sortie().done, "on se glisse sous la porte de la cave (%s)" % _ombre.global_position.snapped(Vector3.ONE * 0.01))
	_check(not _morte, "sans mourir")

	# --- Le fusible n'est plus sur la cuisine (tableau de la cave) ---
	Monde.poser_fusible(&"salon")
	for n in root.get_children():
		if n is Node3D:
			n.queue_free()
	await _frames(3)
	_niveau = (load(CUISINE) as PackedScene).instantiate()
	_niveau.get_node("Piece").set(&"eclairs_actifs", false)
	root.add_child(_niveau)
	current_scene = _niveau
	await _frames(10)
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	for nom in ["LUM_Suspension", "LUM_Frigo", "LUM_Hotte", "LUM_Renvoi_Piece"]:
		var l := _niveau.find_child(nom, true, false) as Light3D
		_check(l != null and not l.visible, "sans courant, %s est éteinte" % nom)
	_check(_mesure(Vector3(1.2, 0.0, -2.6)) < _ombre.seuil_ombre_totale,
			"sans courant, le sol devant le frigo est noir (%.3f)" % _mesure(Vector3(1.2, 0.0, -2.6)))
	var inter := _niveau.find_child("Interrupteur_Hotte", true, false) as LightSwitch
	var hotte_off := _niveau.find_child("LUM_Hotte", true, false) as Light3D
	inter._interact(_ombre)
	inter._interact(_ombre)
	_check(not inter.courant and not hotte_off.visible, "sans courant, l'interrupteur de la hotte n'allume rien")
	var vitre := _niveau.find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	var vue := vitre.material_override as ShaderMaterial
	_check(vue != null and is_zero_approx(float(vue.get_shader_parameter(&"perron"))),
			"la vitre ne montre plus la lueur du perron")
	var p2 := _niveau.find_child("OBJ_Robinet_Poignee", true, false) as Node3D
	_check(p2.rotation.y > 1.0 and (_niveau.find_child("EauRobinet", true, false) as GPUParticles3D).emitting
			, "au retour, le robinet est resté ouvert")
	var ampoule := _niveau.find_child("SET_Suspension_Ampoule", true, false) as MeshInstance3D
	var froid := ampoule.get_surface_override_material(0) as StandardMaterial3D
	_check(froid != null and not froid.emission_enabled, "l'ampoule de la suspension est froide")

	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


func _sortie() -> ExitZone:
	for z in _niveau.find_children("*", "Area3D", true, false):
		if z is ExitZone:
			return z
	return null


func _mesure(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.3, 1)
	var h := _capteur.get_world_3d().direct_space_state.intersect_ray(q)
	return _capteur.measure_at(h.position if not h.is_empty() else p)


func _etirer() -> void:
	Input.action_press(&"etirer")
	await _frames(1)
	Input.action_release(&"etirer")
	for i in 600:
		await physics_frame
		if not _ombre.glisse():
			break
	await _frames(2)


## Pousse le stick dans la direction du monde `dir` (selon la caméra).
func _vers(dir: Vector3, n: int) -> void:
	var cam := _niveau.get_viewport().get_camera_3d()
	var droite := cam.global_basis.x
	var avant := -cam.global_basis.z
	droite.y = 0.0
	avant.y = 0.0
	var v := Vector2(dir.dot(droite.normalized()), -dir.dot(avant.normalized())).normalized()
	var actions := {&"move_right": maxf(v.x, 0.0), &"move_left": maxf(-v.x, 0.0),
			&"move_back": maxf(v.y, 0.0), &"move_forward": maxf(-v.y, 0.0)}
	for a in actions:
		if actions[a] > 0.0:
			Input.action_press(a, actions[a])
	await _frames(n)
	for a in actions:
		Input.action_release(a)
	await _frames(2)


## Marche vers `cible` (au plus `n` images), en corrigeant la direction à
## chaque image ; s'arrête à l'arrivée ou à la mort.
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


func _poser(p: Vector3) -> void:
	_ombre.reformer()
	_ombre.poser_depart(Transform3D(Basis.IDENTITY, p))
	await _frames(8)


func _appui(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
