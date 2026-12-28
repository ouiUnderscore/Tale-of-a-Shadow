extends SceneTree
## Test de la possession dans la pièce 4, sans fenêtre :
##   godot --headless --path . -s res://tests/test_possession.gd

var _failures := 0
var _room: Node3D
var _shadow: ShadowController
var _hud: Hud


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_room = load("res://scenes/levels/test_room_4.tscn").instantiate()
	root.add_child(_room)
	_shadow = _room.get_node("Shadow")
	_hud = _room.get_node("Hud")
	var cat: PossessableHost = _room.get_node("Cat")
	var guard: PossessableHost = _room.get_node("Guard")
	var lamp: Light3D = _room.get_node("Lamp")
	var lock: LockedDoor = _room.get_node("Door/Lock")
	await _frames(20)

	# --- Le buffet bloque la flaque ---
	_check(_shadow.focus_host == null, "loin des hôtes : rien à posséder")
	await _place(Vector3(-2.2, 0.05, 0.0), 3)
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	_check(_shadow.global_position.x < -0.6, "la flaque ne passe pas le buffet (x=%.2f)" % _shadow.global_position.x)
	_check(not lock.can_interact(_shadow), "sans hôte, la porte ne s'ouvre pas")

	# --- Petites hauteurs : la flaque gravit seule le coussin (15 cm) ---
	cat.global_position = Vector3(-6.0, 0.05, -3.0)
	await _place(Vector3(-5.6, 0.05, 2.0), 5)
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	await _frames(5)
	_check(_shadow.global_position.y > 0.12, "la flaque monte seule sur le coussin (y=%.2f)" % _shadow.global_position.y)
	cat.reset_to_home()
	await _frames(10)

	# --- Posséder le chat ---
	await _place(cat.global_position + Vector3(0.3, -0.15, 0.2), 5)
	_check(_shadow.focus_host == cat, "sur la trace du chat : il peut être possédé")
	await _frames(2)
	_check(_hud.is_host_prompt_visible() and _hud.get_host_prompt_key() == Hud.key_label(&"possess") and not _hud.is_host_prompt_dim(), "HUD : touche P seule au-dessus du chat (%s)" % _hud.get_host_prompt_key())
	# Annulation : on quitte l'ombre du chat avant la fin du noircissement.
	var touch := _shadow.global_position
	await _action(&"possess")
	await _frames(15)
	_check(_shadow.possessed == null and cat.get_possession_fill() > 0.1, "P : l'ombre du chat commence à noircir (%.2f)" % cat.get_possession_fill())
	await _frames(2)
	_check(_hud.is_host_prompt_visible() and _hud.is_host_prompt_dim(), "HUD : pendant la possession, la touche P s'estompe")
	await _place(Vector3(-6.5, 0.05, 2.0), 5)
	_check(_shadow.possessed == null and cat.get_possession_fill() == 0.0, "sortir de l'ombre annule la possession")
	await _place(touch, 5)
	await _action(&"possess")
	await _frames(30)
	_check(_shadow.possessed == null, "pas encore possédé pendant l'animation")
	await _frames(25)
	_check(_shadow.possessed == cat and cat.controlled, "fin du noircissement : le chat est possédé")
	_check(cat.get_possession_fill() >= 0.99, "son ombre reste noircie")
	await _frames(2)
	_check(_hud.is_ink_gauge_visible(), "HUD : jauge d'encre affichée")
	_check(not (_shadow.get_node("Visual") as Node3D).visible, "l'ombre est cachée dans le chat")

	# --- Le chat saute par-dessus le buffet ---
	cat.global_position = Vector3(-3.2, 0.05, 0.0)
	await _frames(3)
	Input.action_press(&"move_right")
	await _frames(2)
	await _action(&"jump")
	var peak := 0.0
	for i in 150:
		await physics_frame
		peak = maxf(peak, cat.global_position.y)
	Input.action_release(&"move_right")
	await _frames(20)
	_check(peak > 2.8, "le chat saute plus haut que le buffet (%.2f m)" % peak)
	_check(cat.global_position.x > 0.8, "le chat a franchi le buffet (x=%.2f)" % cat.global_position.x)
	_check(_shadow.global_position.distance_to(cat.global_position) < 0.05, "l'ombre suit le chat")
	_check(_shadow.ink < 0.85, "posséder coûte de l'encre (%.2f)" % _shadow.ink)
	_check(_hud.get_ink_gauge_value() < 85.0, "la jauge baisse (%.0f %%)" % _hud.get_ink_gauge_value())

	# Le chat ne touche pas la lumière.
	cat.global_position = Vector3(6.9, 0.05, -0.5)
	await _frames(5)
	_check(_shadow.focus_activate is LightSwitch and not _shadow.focus_activate.can_interact(_shadow), "le chat ne peut pas toucher l'interrupteur")
	cat.global_position = Vector3(2.0, 0.05, 1.5)
	await _frames(5)

	# --- Quitter le chat ---
	await _action(&"possess")
	await _frames(2)
	_check(_shadow.possessed == null and not cat.controlled, "P : l'ombre quitte le chat")
	_check(_shadow.global_position.x > 0.7, "l'ombre ressort de l'autre côté du buffet")
	_check(not _shadow.is_lit, "elle ressort dans le noir")
	_check(cat.is_returning_home(), "libéré, le chat repart vers sa place de départ")

	# --- Sortie la moins éclairée ---
	guard.global_position = Vector3(5.0, 0.05, -3.4)
	await _frames(3)
	var ex: Array[RID] = [guard.get_rid()]
	var sensor: LightSensor = _shadow.get_node("LightSensor")
	var here := sensor.lit_count_at(guard.global_position, ex)
	var spot := _shadow.find_exit_spot(guard)
	# Le gardien reste sur place : son ombre projetée compte (comme en jeu).
	var there := sensor.lit_count_at(spot)
	_check(here > 0 and there < here, "sortie : endroit moins éclairé que sous le gardien (%d < %d)" % [there, here])

	# --- Posséder le gardien ---
	guard.global_position = Vector3(2.5, 0.05, 2.5)
	await _frames(3)
	await _place(guard.global_position + Vector3(0.4, 0, 0), 5)
	_check(_shadow.focus_host == guard, "sur la trace du gardien")
	guard.behaviour = PossessableHost.Behaviour.SLEEP
	await _action(&"possess")
	await _frames(55)
	_check(_shadow.possessed == guard, "P : le gardien est possédé")
	# Il traverse la lumière sans danger et éteint la lampe.
	guard.global_position = Vector3(6.9, 0.05, -0.5)
	await _frames(10)
	var sc: Vector3 = guard.get_node("ShadowTrace").scale
	_check(sc.z > sc.x * 1.3, "sous la lampe : l'ombre du gardien est projetée, étirée (%.1f × %.1f)" % [sc.x, sc.z])
	_check(not _shadow.is_dead, "dans le gardien, la lumière ne blesse pas l'ombre")
	_check(_shadow.focus_activate is LightSwitch and _shadow.focus_activate.can_interact(_shadow), "le gardien peut toucher l'interrupteur")
	await _action(&"interact")
	_check(not lamp.visible, "E (gardien) : la lampe s'éteint")
	# Il ouvre la porte avec sa clé.
	guard.global_position = Vector3(5.0, 0.05, -3.4)
	await _frames(5)
	_check(_shadow.focus_activate == lock and lock.can_interact(_shadow), "devant la porte : le gardien a la clé")
	await _action(&"interact")
	await _frames(60)
	_check(lock.is_open and (_room.get_node("Door/Hinge") as Node3D).rotation.y > 1.4, "E (gardien) : la porte s'ouvre")

	# --- Encre épuisée : éjection affaiblie ---
	_shadow.possession_time = 0.5
	for i in 90:
		await physics_frame
		if _shadow.possessed == null:
			break
	_check(_shadow.possessed == null, "encre épuisée : l'ombre est éjectée")
	_check(not _shadow.is_dead and absf(_shadow.ink - _shadow.eject_ink) < 0.05, "éjectée affaiblie, sans mourir (encre %.2f)" % _shadow.ink)
	_shadow.possession_time = 8.0

	# --- Le chat est rentré tout seul (par-dessus le buffet) ---
	for i in 300:
		if not cat.is_returning_home():
			break
		await physics_frame
	_check(cat.global_position.distance_to(Vector3(-4, 0.15, 2)) < 0.6, "le chat est revenu à sa place (%s)" % cat.global_position)

	# --- Retour vers le chat : caisses empilées, forme humanoïde ---
	_shadow.ink = 1.0
	var big: Node3D = _room.get_node("Crate")
	var small: Node3D = _room.get_node("SmallCrate")
	big.global_position = Vector3(1.65, 0, 0)
	small.global_position = Vector3(3.2, 0, 0)
	await _place(Vector3(5.0, 0.05, 0.0), 10)
	await _action(&"transform")
	await _frames(40)
	_check(_shadow.form == ShadowController.Form.HUMAN, "lampe éteinte : forme humanoïde")
	Input.action_press(&"move_left")
	for i in 240:
		if i % 25 == 0:
			Input.action_press(&"jump")
		elif i % 25 == 3:
			Input.action_release(&"jump")
		# Corrige la dérive due à la caméra de biais.
		if _shadow.global_position.z > 0.15: Input.action_press(&"move_forward")
		else: Input.action_release(&"move_forward")
		if _shadow.global_position.z < -0.15: Input.action_press(&"move_back")
		else: Input.action_release(&"move_back")
		await physics_frame
		if _shadow.global_position.x < -1.0:
			break
	Input.action_release(&"move_left")
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	Input.action_release(&"move_back")
	await _frames(60)
	_check(_shadow.global_position.x < -0.7, "par les caisses, l'esprit repasse le buffet (x=%.2f)" % _shadow.global_position.x)

	# --- Sortie ---
	await _place(Vector3(5.0, 0.05, -6.6), 5)
	_check(_hud.find_children("*", "Label", true, false).all(func(l): return not (l as Label).is_visible_in_tree() or l.name in [&"Key", &"Action"]), "derrière la porte : rien d'écrit")

	# --- Chat laissé sur le buffet : il en redescend et rentre seul ---
	cat.reset_to_home()
	cat.global_position = Vector3(0.0, 2.9, 1.0)
	cat.set_controlled(true)
	await _frames(10)
	cat.set_controlled(false)
	for i in 300:
		if not cat.is_returning_home():
			break
		await physics_frame
	_check(cat.global_position.distance_to(Vector3(-4, 0.15, 2)) < 0.6, "chat laissé sur le buffet : il rentre à sa place (%s)" % cat.global_position)

	# --- R : les hôtes reviennent ---
	cat.global_position = Vector3(3, 0.05, 3)
	await _action(&"reset_room")
	await _frames(3)
	_check(cat.global_position.distance_to(Vector3(-4, 0.15, 2)) < 0.3, "R : le chat revient à sa place")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _action(action: StringName) -> void:
	if action == &"reset_room":
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = true
		Input.parse_input_event(ev)
		await _frames(2)
		return
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)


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
