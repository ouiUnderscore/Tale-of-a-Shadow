extends SceneTree
## Test de la lumière dans la pièce 2, sans fenêtre :
##   godot --headless --path . -s res://tests/test_light.gd
## Vérifie le capteur (cône, ombres portées), le rétrécissement, le game over,
## le redémarrage et le regonflement dans le noir.

const LIT := Vector3(2.0, 0.05, -1.0)          # près de la lampe, à découvert
const SPAWN_DARK := Vector3(-6.5, 0.05, 0.0)   # hors du cône
const BEHIND_WARDROBE := Vector3(0.0, 0.05, 3.6)
const UNDER_STOOL := Vector3(-3.3, 0.05, -1.8)

var _failures := 0
var _room: Node3D
var _shadow: ShadowController
var _hud: Hud


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_room = load("res://scenes/levels/test_room_2.tscn").instantiate()
	root.add_child(_room)
	_shadow = _room.get_node("Shadow")
	_hud = _room.get_node("Hud")
	await _frames(20)

	_check(not _shadow.is_lit and is_equal_approx(_shadow.ink, 1.0), "départ dans le noir, taille normale")
	_check(is_equal_approx(_shadow.get_node("LightSensor").size, _shadow.min_scale), "capteur = taille minimale de l'ombre (%.2f m)" % _shadow.get_node("LightSensor").size)

	await _place(BEHIND_WARDROBE, 10)
	_check(not _shadow.is_lit, "à l'abri dans l'ombre de l'armoire")
	await _place(UNDER_STOOL, 10)
	_check(not _shadow.is_lit, "à l'abri sous le tabouret")
	_shadow.respawn()
	await _frames(2)

	# Rétrécissement : 0,5 s dans la lumière -> environ la moitié de l'encre.
	await _place(LIT, 30)
	_check(_shadow.is_lit, "éclairée à découvert près de la lampe")
	var vibre := _shadow.get_node("Vibrations") as VibrationsOmbre
	_check(vibre.force().x > 0.15, "la manette grésille (%s)" % vibre.force())
	_check(_shadow.form == ShadowController.Form.FLAT, "forme plate dans la lumière")
	_check(_shadow.ink > 0.35 and _shadow.ink < 0.65, "0,5 s de lumière : encre ≈ 0,5 (%.2f)" % _shadow.ink)
	var v := _shadow.get_node("Visual") as Node3D
	_check(v.scale.x < 0.7, "la tache a rétréci (échelle %.2f)" % v.scale.x)

	_check(_shadow._vapeur != null and _shadow._vapeur.volent() >= 4, "on voit l'encre la quitter (%d gouttes)" % (_shadow._vapeur.volent() if _shadow._vapeur else 0))

	# Regonflement : 0,6 s dans le noir -> taille normale.
	await _place(SPAWN_DARK, 36)
	_check(_shadow.ink > 0.95, "0,6 s de noir : taille revenue (%.2f)" % _shadow.ink)
	await _frames(40)
	_check(_shadow._vapeur.volent() == 0, "à l'abri, plus une goutte ne part")
	_check(vibre.force() == Vector2.ZERO, "et la manette se tait")
	_check(not _shadow.is_room_dark(), "pièce 2 : la lampe est une source de lumière active")
	# Transformation : selon la lumière reçue, pas selon la pièce.
	_check(_shadow.can_transform(), "à l'abri de la lampe (noir total) : transformation possible")
	var refused := [""]
	_shadow.transform_refused.connect(func(r): refused[0] = r)
	await _place(LIT, 3)
	_shadow.toggle_form()
	await _frames(2)
	_check(_shadow.form == ShadowController.Form.FLAT and refused[0] != "", "dans la lumière : transformation refusée (%s)" % refused[0])
	_shadow.set_form(ShadowController.Form.HUMAN, true)
	await _frames(2)
	_check(_shadow.form == ShadowController.Form.HUMAN, "humanoïde forcé : un éclat bref ne le défait pas tout de suite")
	# `delai_retombee` (0,35 s) : au-delà, la lumière le remet à plat.
	await _frames(40)
	_check(_shadow.form == ShadowController.Form.FLAT, "humanoïde forcé : redevient flaque dans la lumière")
	_shadow.respawn()
	await _frames(2)

	# Son halo a la même force à l'écran dans une pièce sombre (œil très ouvert) ou non.
	_check(absf(ShadowController.force_halo(3.0) * 3.0 - ShadowController.force_halo(1.6) * 1.6) < 0.001
			and ShadowController.force_halo(7.0) > 0.0, "le halo est aussi doux dans une pièce sombre")

	# Le côté que la lumière touche se rétracte, et elle se serre de l'autre. Les dégâts,
	# eux, viennent toujours des cinq mêmes points.
	var capteur: LightSensor = _shadow.get_node("LightSensor")
	_shadow.invincible = true
	var bord := BEHIND_WARDROBE
	for i in 200:
		var p := BEHIND_WARDROBE.lerp(LIT, i / 199.0)
		if capteur.lumiere_en(p) > _shadow.seuil_brulure * 2.0:
			bord = p
			break
	await _place(bord, 40)
	var fuite: Vector3 = _shadow.bord.fuite()
	var devant := (LIT - BEHIND_WARDROBE).normalized()
	_check(fuite.length() > 0.25 and fuite.dot(devant) < 0.0, "à moitié dans la lumière : elle se rétracte de ce côté-là (%s)" % fuite.snapped(Vector3.ONE * 0.01))
	var moyenne := 0.0
	for q in capteur.get_sample_points(capteur.get_ground_point()):
		moyenne += capteur.lumiere_en(q - Vector3.UP * capteur.sample_height) / 5.0
	_check(absf(moyenne - _shadow.light_level) < 0.0005, "la lumière qui brûle est la même qu'avant (%.4f, %.4f)" % [_shadow.light_level, moyenne])
	await _place(BEHIND_WARDROBE, 60)
	_check(_shadow.bord.fuite().length() < 0.02, "à l'abri, elle redevient ronde")
	_shadow.invincible = false
	_shadow.respawn()
	await _frames(2)

	# Une scène nous arrête en pleine lumière : on ne brûle pas, puis on a un répit.
	_shadow.bloquer_commandes(20.0)
	await _place(LIT, 120)
	_check(not _shadow.is_lit and not _shadow.is_dead and _shadow.ink > 0.99, "arrêtée par une scène en pleine lumière, 2 s : elle ne brûle pas (encre %.2f)" % _shadow.ink)
	_shadow.debloquer_commandes()
	await _frames(int(_shadow.repit_apres_scene * 60.0) - 6)
	_check(_shadow.is_lit and _shadow.ink > 0.99, "la main rendue : ça brûle, mais le temps de partir (encre %.2f)" % _shadow.ink)
	await _frames(24)
	_check(_shadow.ink < 0.95, "le répit passé, la lumière reprend (encre %.2f)" % _shadow.ink)
	_shadow.respawn()
	await _frames(2)

	# Game over : la durée dépend de l'intensité (light_death_time / burn).
	await _place(LIT, 2)
	var duree := _shadow.light_death_time / maxf(_shadow.burn, 0.001)
	await _frames(ceili(duree * 60.0) + 4)
	_check(_shadow.is_dead, "disparue après %.2f s de lumière (fonte ×%.2f)" % [duree, _shadow.burn])
	var fx: InkExplosion = null
	for c in _room.get_children():
		if c is InkExplosion:
			fx = c
	_check(fx != null and fx.fragments.size() >= 8, "explosion : l'ombre éclate en mini-ombres (%d)" % (fx.fragments.size() if fx else 0))
	await _frames(20)
	var flying := 0
	for f in fx.fragments:
		if f.global_position.y > 0.5:
			flying += 1
	_check(flying >= fx.fragments.size() / 2, "les mini-ombres volent dans la pièce (%d en l'air)" % flying)
	_check(_shadow.is_dead and _room.get_node_or_null("RetourMort") == null, "pendant l'explosion : pas encore de fondu")
	# Pas d'écran de game over : fondu au noir, puis retour à l'entrée tout seul.
	var waited := 20
	var fondu_vu := false
	while _shadow.is_dead and waited < 360:
		await _frames(2)
		waited += 2
		fondu_vu = fondu_vu or _room.get_node_or_null("RetourMort") != null
	_check(fondu_vu, "fondu au noir avant le retour")
	_check(not _shadow.is_dead and is_equal_approx(_shadow.ink, 1.0), "retour automatique : l'ombre revient, taille normale (%.1f s)" % (waited / 60.0))
	_check(_shadow.global_position.distance_to(SPAWN_DARK) < 0.3, "retour automatique : au début de la pièce")
	_check(not is_instance_valid(fx), "les mini-ombres sont effacées au retour")
	_check(_hud.find_children("*", "Label", true, false).all(func(l): return not (l as Label).is_visible_in_tree() or l.name in [&"Key", &"Action"]), "mort et retour : rien d'écrit")
	await _frames(60)
	_check(_room.get_node_or_null("RetourMort") == null, "le fondu se rouvre et disparaît")

	# R : redémarrage, toujours possible.
	await _place(SPAWN_DARK + Vector3(1.0, 0, 0), 5)
	var ev := InputEventAction.new()
	ev.action = &"reset_room"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(5)
	_check(not _shadow.is_dead and is_equal_approx(_shadow.ink, 1.0), "R : l'ombre revient, taille normale")
	_check(_shadow.global_position.distance_to(SPAWN_DARK) < 0.3, "R : retour au début de la pièce")

	# Pendant une scène jouée, R attend : sinon l'ombre partait et la caméra restait.
	var la := SPAWN_DARK + Vector3(1.0, 0, 0)
	await _place(la, 5)
	_shadow.bloquer_commandes(30.0)
	Input.parse_input_event(ev)
	await _frames(5)
	_check(_shadow.is_in_action() and _shadow.global_position.distance_to(la) < 0.2, "R pendant une scène : elle va jusqu'au bout")
	_shadow.debloquer_commandes()
	Input.parse_input_event(ev)
	await _frames(5)
	_check(_shadow.global_position.distance_to(SPAWN_DARK) < 0.3, "la scène finie, R marche de nouveau")

	# La constante de durée est réglable.
	_shadow.light_death_time = 2.0
	await _place(LIT, 72)
	_check(not _shadow.is_dead, "avec light_death_time = 2 s, encore en vie après 1,2 s")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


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
