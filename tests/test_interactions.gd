extends SceneTree
## Test des interactions et du HUD dans la pièce 3, sans fenêtre :
##   godot --headless --path . -s res://tests/test_interactions.gd

var _failures := 0
var _room: Node3D
var _shadow: ShadowController
var _hud: Hud


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_room = load("res://scenes/levels/test_room_3.tscn").instantiate()
	root.add_child(_room)
	_shadow = _room.get_node("Shadow")
	_hud = _room.get_node("Hud")
	await _frames(20)

	# --- HUD : zéro texte, seulement des touches ---
	_check(_textes_visibles().is_empty(), "HUD : aucun texte à l'écran (%s)" % ", ".join(_textes_visibles()))
	_check(not _hud.is_prompt_visible(), "pas d'icône loin du décor interactif")

	# --- Interrupteur (E) ---
	var lamp: Light3D = _room.get_node("HangingLight")
	await _place(Vector3(0, 0.05, 1.5), 3)
	_check(_shadow.is_lit, "lampe suspendue allumée : le centre est éclairé")
	await _action(&"transform")
	await _frames(2)
	_check(_shadow.form == ShadowController.Form.FLAT, "F refusé dans la lumière")
	# Le HUD se met à jour à l'image d'affichage, pas à l'image physique.
	await process_frame
	await process_frame
	_check(_hud.is_form_prompt_visible() and _hud.is_form_prompt_dim() and _hud.get_form_prompt_key() == Hud.key_label(&"transform"), "HUD : refus = touche F grisée")
	_check(_hud.get_form_prompt_action() == "Se redresser", "avec son action (%s)" % _hud.get_form_prompt_action())
	await _frames(150)      # le refus d'avant s'efface
	_shadow.respawn()
	await _place(Vector3(0.1, 0.05, 0.3), 5)
	await process_frame
	await process_frame
	_check(_shadow.is_lit and _hud.is_move_prompt_visible() and _hud.is_move_prompt_dim() and not _hud.is_form_prompt_visible(), "sous la lampe, près de la caisse : A grisée")
	_check(_hud._move_prompt.modulate.a == 1.0 and _hud._move_prompt.self_modulate.a > 1.0, "grisée, sa plaque reste pleine : lisible sur un fond clair")
	await _action(&"grab")
	await process_frame
	await process_frame
	_check(_hud.is_form_prompt_dim() and not _hud.is_form_prompt_beating(), "A en pleine lumière : F paraît, grisée elle aussi")
	_shadow.respawn()
	await _place(Vector3(-7.0, 0.05, -1.0), 5)
	_check(_shadow.focus_activate is LightSwitch, "près de l'interrupteur : focus E dessus")
	await _frames(2)
	_check(_hud.is_prompt_visible() and _hud.get_prompt_key() == Hud.key_label(&"interact") and not _hud.is_prompt_dim(), "HUD : touche E, active (%s)" % _hud.get_prompt_key())
	_check(_hud.get_prompt_action().begins_with("Éteindre"), "HUD : ce qu'elle fait est écrit à côté (%s)" % _hud.get_prompt_action())
	_check(_textes_visibles().is_empty(), "HUD : rien d'autre d'écrit (%s)" % ", ".join(_textes_visibles()))
	# Un bouton de la manette, et l'écran parle d'elle ; une touche, et il revient au clavier.
	var bouton := InputEventJoypadButton.new()
	bouton.button_index = JOY_BUTTON_DPAD_UP
	bouton.pressed = true
	Input.parse_input_event(bouton)
	await _frames(3)
	_check(_hud.get_prompt_key() == "X" and Hud.key_label(&"transform") == "B" and Hud.key_label(&"etirer") == "RT",
			"à la manette, ses boutons s'affichent (%s, %s, %s)" % [_hud.get_prompt_key(), Hud.key_label(&"transform"), Hud.key_label(&"etirer")])
	bouton = bouton.duplicate()
	bouton.pressed = false
	Input.parse_input_event(bouton)
	Manette.marque = Manette.marque_de("PS5 Controller")
	_check(Hud.key_label(&"jump") == "Croix" and Manette.marque_de("Xbox Series Controller") == &"xbox", "sur une PlayStation, « Croix »")
	var touche := InputEventKey.new()
	touche.physical_keycode = KEY_F9
	touche.pressed = true
	Input.parse_input_event(touche)
	await _frames(3)
	_check(_hud.get_prompt_key() == "E", "au clavier, la touche revient (%s)" % _hud.get_prompt_key())
	await _action(&"interact")
	_check(not lamp.visible, "E : la lampe s'éteint (forme flaque)")
	await _frames(2)
	_check(_hud.is_prompt_visible() and not _hud.is_prompt_dim() and _hud.get_prompt_action().begins_with("Allumer"), "HUD : la touche E reste, pour rallumer (%s)" % _hud.get_prompt_action())
	await _place(Vector3(0, 0.05, 1.5), 3)
	_check(not _shadow.is_lit, "lampe éteinte : le centre est sombre")

	# --- Projecteur : deux actions ---
	var refus: Array[Interactable] = []
	_shadow.action_refusee.connect(func(quoi: Interactable): refus.append(quoi))
	var proj: CharacterBody3D = _room.get_node("Projector")
	var beam: Light3D = proj.get_node("Beam")
	await _place(Vector3(5.5, 0.05, 4.5), 10)
	_check(not _shadow.is_room_dark(), "projecteur allumé : la pièce n'est pas noire")
	_check(_shadow.focus_activate is LightSwitch and _shadow.focus_activate.get_parent() == proj, "projecteur : focus E sur son interrupteur")
	_check(_shadow.focus_move is Grabbable and _shadow.focus_move.get_body() == proj, "projecteur : focus A pour le déplacer")
	_check(_hud.is_prompt_visible() and _hud.is_move_prompt_visible(), "HUD : deux icônes, E et A")
	_check(not _hud.is_prompt_dim(), "HUD : E actif sur le projecteur")
	_check(_hud.get_move_prompt_key() == Hud.key_label(&"grab") and _hud.is_move_prompt_dim(), "HUD : A grisé en flaque")
	await _action(&"grab")
	_check(_shadow.held == null, "A en flaque : impossible de déplacer")
	await _frames(2)
	_check(refus.size() == 1 and refus[0] == _shadow.focus_move and _shadow.humeur.nom == &"triste", "mais la touche grisée répond : l'ombre fait non")
	_check(_shadow.can_transform() and _hud.is_form_prompt_beating(), "et F bat : il fait assez noir pour se redresser")
	await _action(&"interact")
	_check(not beam.visible, "E : le projecteur s'éteint")
	await _frames(2)
	_check(_shadow.is_room_dark(), "lampe, projecteur et volet coupés : pièce noire")
	_check(_hud.is_form_prompt_visible() and not _hud.is_form_prompt_dim(), "HUD : touche F active")
	await _frames(260)
	_check(not _hud.is_form_prompt_visible(), "elle s'efface au bout de quelques secondes")
	await _action(&"grab")
	await _frames(2)
	_check(refus.size() == 2 and _hud.is_form_prompt_beating() and not _hud.is_form_prompt_dim(), "A grisée, dans le noir : F revient et bat (redresse-toi d'abord)")
	var tete := 0.0
	for i in 30:
		tete = maxf(tete, absf(_shadow.humeur.non()))
		await process_frame
	_check(tete > 0.3 and _textes_visibles().is_empty(), "elle secoue la tête (%.2f rad), sans un mot de plus" % tete)

	# --- Transformation (F) ---
	await _action(&"transform")
	await _frames(40)
	_check(_shadow.form == ShadowController.Form.HUMAN and not _hud.is_form_prompt_beating(), "F : forme humanoïde dans la pièce noire")

	# --- Déplacer le projecteur (A) ---
	await _frames(2)
	_check(_hud.is_move_prompt_visible() and not _hud.is_move_prompt_dim(), "HUD : A actif en humanoïde")
	_check(_hud.get_move_prompt_action() == "Déplacer" and _hud.get_form_prompt_action() == "S'aplatir", "HUD : A déplace, F aplatit (%s, %s)" % [_hud.get_move_prompt_action(), _hud.get_form_prompt_action()])
	_check(_textes_visibles().is_empty(), "HUD : toujours rien d'autre (%s)" % ", ".join(_textes_visibles()))
	await _action(&"grab")
	_check(_shadow.held != null and _shadow.held.get_body() == proj, "A : projecteur saisi")
	await process_frame
	await process_frame
	_check(_hud.is_move_prompt_visible() and _hud.get_move_prompt_action() == "Lâcher", "HUD : tenu, la même touche le lâche (%s)" % _hud.get_move_prompt_action())
	var b0 := beam.global_position
	Input.action_press(&"move_left")
	await _frames(40)
	Input.action_release(&"move_left")
	_check(beam.global_position.distance_to(b0) > 0.5, "le projecteur (et son faisceau) se déplace")
	await _action(&"grab")
	_check(_shadow.held == null, "A : projecteur lâché")

	# --- Saisir / pousser la caisse ---
	var crate: CharacterBody3D = _room.get_node("Crate")
	await _place(Vector3(-1.0, 0.05, 2.2), 5)
	_check(_shadow.focus_move is Grabbable and _shadow.focus_move.get_body() == crate, "près de la caisse : focus A dessus")
	await _action(&"interact")
	_check(_shadow.held == null, "E ne saisit pas la caisse")
	await _action(&"grab")
	_check(_shadow.held != null, "A : la caisse est saisie")
	var c0 := crate.global_position
	var s0 := _shadow.global_position
	Input.action_press(&"move_left")
	await _frames(8)
	await process_frame
	var prise: Prise = _shadow.get_node("Spirit")._prise
	_check(prise.nom() == &"saisir" and crate.global_position.distance_to(c0) > 0.05,
			"ses mains claquent dessus, et la caisse part sans attendre (%s, %.2f m)" % [prise.nom(), crate.global_position.distance_to(c0)])
	await _frames(32)
	Input.action_release(&"move_left")
	await _frames(10)
	var dc := crate.global_position - c0
	var ds := _shadow.global_position - s0
	dc.y = 0
	ds.y = 0
	_check(dc.length() > 0.5, "la caisse suit l'ombre (%.2f m)" % dc.length())
	_check(dc.distance_to(ds) < 0.05, "caisse et ombre bougent ensemble (caisse %s, ombre %s)" % [dc, ds])
	await _action(&"grab")
	_check(_shadow.held == null, "A : la caisse est lâchée")
	await process_frame
	await process_frame
	_check(prise.nom() == &"lacher", "elle décolle ses mains (%s)" % prise.nom())
	c0 = crate.global_position
	Input.action_press(&"move_back")
	await _frames(30)
	Input.action_release(&"move_back")
	_check(crate.global_position.distance_to(c0) < 0.05, "lâchée, la caisse ne bouge plus")

	# --- Bute contre le mur ---
	crate.global_position = Vector3(-5.0, 0, -2.5)
	await _place(Vector3(-5.0, 0.05, -1.0), 5)
	await _action(&"grab")
	for i in 120:
		_shadow.velocity.x = -2.0
		await physics_frame
	_check(crate.global_position.x > -8.0 + 0.9 - 0.05, "la caisse bute contre le mur (x=%.2f)" % crate.global_position.x)
	_check(_shadow.global_position.x > crate.global_position.x - 0.1, "l'ombre ne traverse pas la caisse")
	_shadow.release()

	# --- Tirée vers soi, dos au mur : elle ne coince pas l'ombre ---
	crate.global_position = Vector3(-6.2, 0, -2.5)
	await _place(Vector3(-7.45, 0.05, -2.5), 5)
	await _action(&"grab")
	_check(_shadow.held != null, "entre le mur et la caisse : saisie")
	var ecart: float = crate.global_position.x - _shadow.global_position.x
	for i in 90:
		_shadow.velocity.x = -2.0
		await physics_frame
	_check(crate.global_position.x - _shadow.global_position.x > ecart - 0.03, "dos au mur, la caisse s'arrête avec l'ombre (écart %.2f, puis %.2f)" % [ecart, crate.global_position.x - _shadow.global_position.x])
	_shadow.release()

	# --- Volet : la lumière du jour rend la forme flaque ---
	var sun_spot := Vector3(3, 0.05, -0.65)
	await _place(Vector3(3, 0.05, -3.6), 5)
	_check(_shadow.focus_activate is Shutter, "sous la fenêtre : focus E sur le volet")
	await _action(&"interact")
	await _frames(55)
	_check((_room.get_node("Room/Shutter") as Node3D).position.y > 4.5, "E : le volet coulisse vers le haut")
	_check(_shadow.form == ShadowController.Form.HUMAN, "hors du rayon de soleil : l'humanoïde reste debout")
	await _place(sun_spot, 3)
	_check(_shadow.is_lit, "volet ouvert : la tache de soleil éclaire le sol")
	await _frames(40)   # delai_retombee : 0,35 s éclairé avant de retomber
	_check(_shadow.form == ShadowController.Form.FLAT, "dans le rayon de soleil : l'humanoïde redevient flaque")
	_shadow.respawn()
	await _frames(5)

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Les textes visibles sous le HUD, hors libellés des touches.
## Ce qui est écrit, hors des touches et de leur action.
func _textes_visibles() -> PackedStringArray:
	var out := PackedStringArray()
	for l in _hud.find_children("*", "Label", true, false):
		var label := l as Label
		if label.is_visible_in_tree() and label.text != "" and not label.name in [&"Key", &"Action"]:
			out.append(label.text)
	return out


func _action(action: StringName) -> void:
	# action_press : pris en compte à la prochaine image physique, sans
	# dépendre du rythme des images d'affichage (plus fiable sans fenêtre).
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)
	if action == &"interact":
		# Le geste (bras ou pseudopode) précède le contact.
		await create_timer(0.65).timeout


func _place(pos: Vector3, frames: int) -> void:
	_shadow.global_position = pos
	_shadow.velocity = Vector3.ZERO
	await _frames(frames)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		_failures += 1
