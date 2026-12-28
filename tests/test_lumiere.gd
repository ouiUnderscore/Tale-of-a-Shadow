extends SceneTree
## Test de la lumière graduée dans la pièce de test 5, sans fenêtre :
##   godot --headless --path . -s res://tests/test_lumiere.gd
## Vérifie que tout dépend de l'intensité : noir total sous l'abri,
## pénombre sans danger, brûlure d'autant plus rapide que la lumière est forte.

const ABRI := Vector3(-5.2, 0.05, -1.0)
const PENOMBRE := Vector3(-2.5, 0.05, 2.5)
const SOUS_LAMPE := Vector3(0.0, 0.05, -1.0)
const BORD_LAMPE := Vector3(-2.2, 0.05, -1.0)
const PROJECTEUR := Vector3(5.2, 0.05, -1.0)
const BORD_PROJECTEUR := Vector3(6.9, 0.05, -1.0)

var _failures := 0
var _room: Node3D
var _shadow: ShadowController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_room = load("res://scenes/levels/test_lumiere.tscn").instantiate()
	root.add_child(_room)
	_shadow = _room.get_node("Shadow")
	await _frames(10)

	var abri := await _mesure(ABRI)
	_check(_shadow.is_in_total_darkness() and _shadow.can_transform(), "abri : noir total, transformation possible (%.3f)" % abri)
	var penombre := await _mesure(PENOMBRE)
	_check(not _shadow.is_lit and not _shadow.is_in_total_darkness(), "à découvert : pénombre, ni brûlure ni transformation (%.3f)" % penombre)
	_check(not _shadow.can_transform(), "pénombre : transformation refusée")

	var centre := await _mesure(SOUS_LAMPE)
	var burn_centre := _shadow.burn
	var bord := await _mesure(BORD_LAMPE)
	var burn_bord := _shadow.burn
	_check(centre > bord and bord > penombre, "dégradé : centre %.3f > bord %.3f > pénombre" % [centre, bord])
	_check(burn_centre > burn_bord, "plus de lumière, fonte plus rapide (×%.2f > ×%.2f)" % [burn_centre, burn_bord])

	var lampe: OmniLight3D = _room.get_node("LampeVariateur")
	lampe.light_energy *= 2.0
	await _mesure(SOUS_LAMPE)
	_check(_shadow.burn > burn_centre * 1.5, "variateur ×2 : fonte bien plus rapide (×%.2f)" % _shadow.burn)
	lampe.light_energy = 0.0
	await _mesure(SOUS_LAMPE)
	_check(not _shadow.is_lit, "variateur à 0 : plus de brûlure")

	var proj := await _mesure(PROJECTEUR)
	var burn_proj := _shadow.burn
	_check(burn_proj > 2.0, "projecteur : fonte très rapide (×%.2f, lumière %.2f)" % [burn_proj, proj])
	await _mesure(BORD_PROJECTEUR)
	_check(_shadow.burn < burn_proj, "bord du projecteur : fonte plus lente (×%.2f)" % _shadow.burn)

	# Durée réelle : sous le projecteur, disparition en light_death_time / brulure_max.
	_shadow.respawn()
	_shadow.global_position = PROJECTEUR
	var t := 0
	while not _shadow.is_dead and t < 200:
		await physics_frame
		t += 1
	var attendu := _shadow.light_death_time / burn_proj * 60.0
	_check(absf(t - attendu) <= 3.0, "projecteur : disparue en %d images (≈ %.0f attendues)" % [t, attendu])

	# --- Outils de debug ---
	_shadow.respawn()
	await _mesure(SOUS_LAMPE)
	var capteur: LightSensor = _shadow.get_node("LightSensor")
	lampe.light_energy = 1.0
	await _frames(2)
	var details := []
	var v := capteur.measure_at(capteur.get_ground_point(), details)
	var somme := 0.0
	for d in details:
		somme += d.level
	_check(is_equal_approx(v, _shadow.light_level) and absf(somme - v) < 0.0001, "measure_at = lumière reçue = somme des parts (%.3f)" % v)
	var debug: DebugLumiere = _room.get_node("DebugLumiere")
	_check(debug != null, "salle 5 : outils de debug installés")

	var burns := []
	for i in 5:
		await _mesure(Vector3(-4.0 + i * 2.0, 0.05, 3.9))
		burns.append(_shadow.burn)
	_check(burns[0] < burns[1] and burns[1] < burns[2] and burns[2] < burns[3] and burns[3] <= burns[4], "rampe : fonte croissante %s" % str(burns.map(func(b): return snappedf(b, 0.01))))

	_shadow.invincible = true
	await _mesure(PROJECTEUR)
	await _frames(30)
	_check(_shadow.is_lit and is_equal_approx(_shadow.ink, 1.0) and not _shadow.is_dead, "invincible : brûlure mesurée, encre intacte")
	_shadow.invincible = false

	(debug._cases_outils["Carte de lumière"] as CheckBox).button_pressed = true
	await _frames(2)
	var v_abri := debug.carte_valeurs[_case(debug, ABRI)]
	var v_proj := debug.carte_valeurs[_case(debug, PROJECTEUR)]
	_check(v_abri >= 0.0 and v_abri < _shadow.seuil_ombre_totale and v_proj > _shadow.lumiere_reference,
			"carte : abri noir total (%.3f), projecteur brûlant (%.2f)" % [v_abri, v_proj])
	_check(debug._couleur_lumiere(v_abri).b > debug._couleur_lumiere(v_abri).r
			and debug._couleur_lumiere(v_proj).r > debug._couleur_lumiere(v_proj).b, "carte : bleu au noir, rouge en brûlure")
	(debug._cases_outils["Rayons du capteur"] as CheckBox).button_pressed = true
	await _mesure(BORD_LAMPE)
	for i in 3:
		await process_frame
	_check(debug.rayons_dessines > 0, "rayons du capteur tracés (%d)" % debug.rayons_dessines)

	# --- Chambre : le panneau est là aussi, masqué, ouvert par F1 ---
	_room.queue_free()
	await _frames(2)
	_room = load("res://scenes/levels/chambre.tscn").instantiate()
	_room.intro_active = false
	root.add_child(_room)
	_shadow = _room.get_node("Shadow")
	await _frames(5)
	var dbg: DebugLumiere = _room.get_node("DebugLumiere")
	_check(dbg != null and not dbg.panneau_visible, "chambre : panneau installé, masqué")
	await _touche(KEY_F2)
	_check(not _shadow.invincible, "panneau masqué : F2 sans effet")
	await _action(&"debug_light")
	_check(dbg.panneau_visible, "F1 : panneau affiché")
	var noms := dbg._lignes_lampes.keys().map(func(l): return String(l.name))
	_check(noms.has("LUM_Lune") and noms.has("LUM_Lampe") and noms.has("LUM_Renvoi_Piece"), "chambre : les 3 lumières qui comptent sont listées %s" % str(noms))
	await _touche(KEY_F2)
	_check(_shadow.invincible, "panneau affiché : F2 rend invincible")
	_check(is_equal_approx(dbg.cellule_carte, 0.4 * _shadow.echelle) or dbg.cellule_carte > 0.08, "carte à l'échelle de l'ombre (cases de %.2f m)" % dbg.cellule_carte)
	await _action(&"debug_light")
	_check(not dbg.panneau_visible and not _shadow.invincible, "F1 : panneau masqué, outils coupés")

	# --- Chambre : noir total sous les meubles seulement ---
	var coin := await _mesure(Vector3(4.7, 0.02, -0.5))
	_check(coin >= _shadow.seuil_ombre_totale and coin <= _shadow.seuil_brulure, "coin à découvert (derrière le coffre) : pénombre (%.3f)" % coin)
	var ilot := await _mesure(Vector3(3.46, 0.02, -2.8))
	_check(ilot >= _shadow.seuil_ombre_totale and ilot <= _shadow.seuil_brulure, "à l'abri d'un îlot, à découvert : pénombre, pas de noir total (%.3f)" % ilot)
	var bureau := await _mesure(Vector3(4.4, 0.02, -3.8))
	_check(bureau < _shadow.seuil_ombre_totale, "dessous du bureau : noir total (%.3f)" % bureau)

	# --- Chambre : en sautant vers les tiroirs, devant le bureau, l'ombre passe dans un coin
	# de faisceau de la lampe qui ne touche rien (invisible à l'écran) : c'est la
	# surface sous elle qui compte, la forme humaine ne retombe pas en flaque.
	_shadow.respawn()
	var capteur_ch: LightSensor = _shadow.get_node("LightSensor")
	var en_l_air := Vector3(4.1, 0.45, -3.1)
	_shadow.global_position = en_l_air
	var air := capteur_ch.measure_at(en_l_air)
	var vu := capteur_ch.get_light_level()
	_check(air > _shadow.seuil_brulure and vu <= _shadow.seuil_brulure,
		"saut devant le bureau : l'air est éclairé (%.3f), pas le sol sous l'ombre (%.3f)" % [air, vu])

	# --- Chambre : zéro texte à la porte (refus au son, on passe dessous) ---
	var message := _room.get_node_or_null(^"Recit/Message") as Label
	_shadow.form = ShadowController.Form.HUMAN
	_room._sur_zone_entree(_shadow, "ZONE_Sortie")
	await _frames(30)
	_check(not _room._fini and (message == null or message.text == "" or message.modulate.a < 0.01),
			"en forme humaine à la porte : refusée, sans texte")
	_shadow.form = ShadowController.Form.FLAT
	_shadow.respawn()
	_shadow.invincible = false
	# La lampe est par terre, face au mur : sans ça, le devant de la porte brûle.
	(_room._lampe as Node3D).global_transform = Transform3D(Basis.from_euler(
			_room.pose_finale_rotation_deg * (PI / 180.0)), _room.pose_finale_position)
	_shadow.global_position = Vector3(2.5, 0.02, -3.72)
	await _frames(30)
	_check(not _room._fini, "en flaque devant la porte, sans la toucher : rien ne part")
	Input.action_press(&"move_forward")
	var expo := 0.0
	var devant := 0.0      # le noir quand elle est encore devant la porte
	var dessous := false   # le noir n'est pas encore tombé qu'elle est déjà dessous
	for i in 90:
		await physics_frame
		expo = maxf(expo, _shadow.light_level)
		var noir := _room.get_node_or_null(^"Passage")
		var a := (noir.get_child(0) as ColorRect).color.a if noir else 0.0
		if _shadow.global_position.z > -4.02:
			devant = maxf(devant, a)
		elif _shadow.global_position.z < -4.13 and a < 0.4:
			dessous = true
		if a > 0.6:
			break
	Input.action_release(&"move_forward")
	_check(_room._fini and not _shadow.is_dead and expo <= _shadow.seuil_brulure, "elle passe sous la porte sans brûler (%.3f)" % expo)
	_check(devant < 0.05 and dessous, "le noir ne vient qu'une fois qu'elle est dessous (%.2f devant)" % devant)
	_check(message == null or message.text == "" or message.modulate.a < 0.01, "sans texte")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(1 if _failures else 0)


func _mesure(pos: Vector3) -> float:
	_shadow.respawn()
	_shadow.global_position = pos
	await _frames(2)
	return _shadow.light_level


## Index de la case de la carte qui contient `pos`.
func _case(debug: DebugLumiere, pos: Vector3) -> int:
	var nx := ceili(debug.zone_carte.size.x / debug.cellule_carte)
	var ix := floori((pos.x - debug.zone_carte.position.x) / debug.cellule_carte)
	var iz := floori((pos.z - debug.zone_carte.position.y) / debug.cellule_carte)
	return iz * nx + ix


## Distribue l'événement tout de suite : sinon il attend l'image suivante, et
## sur une machine chargée Godot enchaîne plusieurs pas physiques avant de la
## faire (le test vérifierait avant que la touche soit arrivée).
func _envoyer(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _touche(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	_envoyer(e)
	await _frames(2)
	e = e.duplicate()
	e.pressed = false
	_envoyer(e)
	await _frames(1)


func _action(nom: StringName) -> void:
	Input.action_press(nom)
	var e := InputEventAction.new()
	e.action = nom
	e.pressed = true
	_envoyer(e)
	await _frames(2)
	Input.action_release(nom)
	await _frames(1)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		_failures += 1
