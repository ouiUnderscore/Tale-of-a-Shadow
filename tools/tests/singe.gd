extends SceneTree
## Le singe : il essaie de casser une pièce. À chaque essai, il pose l'ombre au
## hasard, dans un état possible de la pièce, puis appuie sur tout pendant quelques
## secondes, surtout en s'étirant. Il signale ce qui ne doit jamais arriver :
## sortir du décor, rester pris dans un mur, passer une porte fermée, perdre les
## commandes ou l'image de l'ombre.
##     godot --headless --fixed-fps 60 --path . -s res://tools/tests/singe.gd -- maison 1 60
## (pièce : maison, cuisine ou jardin ; graine ; secondes réelles)

const SCENES := {
	"maison": "res://scenes/prototypes/salon_refonte.tscn",
	"cuisine": "res://scenes/prototypes/cuisine_refonte.tscn",
	"jardin": "res://scenes/levels/jardin.tscn",
}
const STICK: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
const TOUCHES: Array[StringName] = [&"jump", &"transform", &"interact", &"grab", &"possess", &"reset_room"]
const DUREE := 320

var niveau: Node
var ombre: ShadowController
var piece: Node
var alea := RandomNumberGenerator.new()
var zone := AABB()
var essai := 0
var _fini := false
var casses := {}
var _recit: Array[String] = []
var _film: Array[String] = []        # les dernières images, pour comprendre une casse


func _initialize() -> void:
	_jouer.call_deferred()


func _jouer() -> void:
	var args := OS.get_cmdline_user_args()
	var nom: String = args[0]
	alea.seed = int(args[1])
	var fin := Time.get_ticks_msec() + int(args[2]) * 1000
	Monde.chemin = "user://singe.cfg"
	Monde.reinitialiser()
	Monde.recuperer(&"etirer", &"etirer")
	Monde.noter("cave/palier_vu", true)
	Monde.noter("jardin/vu", true)
	PenseeAVenir.actives = false
	niveau = (load(SCENES[nom]) as PackedScene).instantiate()
	niveau.monde_continu = false
	root.add_child(niveau)
	current_scene = niveau
	await _images(30)
	piece = niveau.get_node_or_null("Piece")
	ombre = niveau.get_node("Shadow")
	if nom == "maison":
		piece._plan_perron_vu = true
		piece.fuite_venue = true
		piece._plan_vu = true
		piece._plan_ampoule_vu = true
		piece._plan_courant_vu = true
	var r: Rect2 = niveau._emprise_piece()
	zone = AABB(Vector3(r.position.x, -2.45, r.position.y), Vector3(r.size.x, 5.6, r.size.y))
	for i in 1200:
		if not ombre.is_in_action():
			break
		await _images(1)
	while Time.get_ticks_msec() < fin and not _fini:
		essai += 1
		await _un_essai(nom)
	print("SINGE %s : %d essais, %d sorte(s) de casse" % [nom, essai, casses.size()])
	for c in casses:
		print("CASSE x%d %s\n      %s" % [casses[c][0], c, casses[c][1]])
	quit()


func _un_essai(nom: String) -> void:
	_recit.clear()
	_tout_lacher()
	ombre.respawn()
	ombre.invincible = alea.randf() < 0.7
	if nom == "maison":
		piece.fusible = [&"entree", &"cave", &"salon"][alea.randi() % 3]
		piece.chaine = &"neige" if piece.antenne_tombee else [&"film", &"dessin", &"meteo"][alea.randi() % 3]
		piece._temps = alea.randf() * 12.0
		if alea.randf() < 0.1:
			piece.deverrouillee = true
		if alea.randf() < 0.2:
			piece.fauteuil.global_position.z = piece.fauteuil.get_node("Prise").origine.z + alea.randf() * 1.2
		piece.appliquer()
	var p: Variant = _place()
	if p == null:
		return
	ombre.global_position = p
	ombre.velocity = Vector3.ZERO
	await _images(12)
	var depart: StringName = piece.lieu if nom == "maison" else &""
	var ouverte: bool = piece.cave_ouverte if nom == "maison" else true
	_recit.append("de %s (%s, fusible %s, chaîne %s)" % [p.snapped(Vector3.ONE * 0.01), depart, piece.fusible if nom == "maison" else &"", piece.chaine if nom == "maison" else &""])
	var stick := 0
	var pris := 0
	var bloque := 0
	var absent := 0
	for i in DUREE:
		if stick <= 0:
			stick = alea.randi_range(8, 70)
			for a in STICK:
				Input.action_release(a)
			if alea.randf() < 0.9:
				var v := Vector2.from_angle(alea.randf() * TAU)
				Input.action_press(STICK[1] if v.x > 0.0 else STICK[0], absf(v.x))
				Input.action_press(STICK[3] if v.y > 0.0 else STICK[2], absf(v.y))
		stick -= 1
		if Input.is_action_pressed(&"etirer"):
			if alea.randf() < 0.015:
				Input.action_release(&"etirer")
				_recit.append("%d lâche C" % i)
		elif alea.randf() < 0.05:
			Input.action_press(&"etirer")
			_recit.append("%d C" % i)
		for a in TOUCHES:
			if Input.is_action_pressed(a):
				Input.action_release(a)
			elif alea.randf() < (0.0012 if a == &"reset_room" else 0.012):
				Input.action_press(a)
				_recit.append("%d %s" % [i, a])
		await _images(1)
		if not is_instance_valid(ombre) or current_scene != niveau:
			_casse("la scène a changé", "")
			return
		var ici := ombre.global_position
		if _film.size() > 75:
			_film.pop_front()
		_film.append("%d %s v%s %s%s%s %s" % [i, ici.snapped(Vector3.ONE * 0.001), ombre.velocity.snapped(Vector3.ONE * 0.1),
				"debout" if ombre.form == ShadowController.Form.HUMAN else "plate", " étirée" if ombre.etiree else "",
				" tient" if ombre.held else "", _dans_quoi() if _dans_un_mur() else ""])
		if not ici.is_finite():
			_casse("position impossible", str(ici))
			return
		if ici.y < zone.position.y - 0.6 or not Rect2(zone.position.x, zone.position.z, zone.size.x, zone.size.z).has_point(Vector2(ici.x, ici.z)):
			_casse("hors du décor", str(ici.snapped(Vector3.ONE * 0.01)))
			return
		if nom == "maison":
			var bas: bool = depart in [&"palier", &"cave"]
			if not ouverte and not piece.cave_ouverte and piece.lieu != &"" and bas != (piece.lieu in [&"palier", &"cave"]):
				_casse("porte de la cave fermée, passée de %s à %s" % [depart, piece.lieu], str(ici))
				return
			if piece.reussi:
				var normal: bool = piece.porte_ouverte and piece.fusible == &"salon"
				if not normal:
					_casse("sortie sans la solution (porte %s, fusible %s, chaîne %s)" % [piece.porte_ouverte, piece.fusible, piece.chaine], "")
				piece.reussi = false
				return
			if piece._plonge:
				print("  la bonde, c'est la sortie prévue : fin")
				_fini = true
				return
		absent = absent + 1 if not ombre.visible and not ombre.is_dead and not ombre.is_in_action() else 0
		if absent == 200:
			_casse("ombre invisible", str(ici))
		bloque = bloque + 1 if ombre.is_in_action() else 0
		if bloque == 400:
			_casse("commandes perdues", str(ici))
		pris = pris + 1 if not ombre.is_dead and not ombre.etiree and not ombre.possessed and not ombre.is_in_action() and _dans_un_mur() else 0
		if pris == 90:
			_casse("prise dans %s" % _dans_quoi(), str(ici.snapped(Vector3.ONE * 0.01)))
	_tout_lacher()
	await _images(60)
	if ombre.etiree:
		_casse("encore étirée, touche lâchée", str(ombre.global_position))
	if ombre.sur_mur:
		_casse("restée au mur", "")
	if not ombre._sensor.normale.is_equal_approx(Vector3.UP):
		_casse("capteur resté tourné vers un mur", "")
	ombre.release()


## Des endroits où l'on passe en jouant (monde), et l'écart au hasard autour.
const LIEUX := {
	"maison": [
		Vector3(4.9, 0, -5.2), Vector3(4.2, 0, -5.8), Vector3(3.6, 0, -5.8), Vector3(2.62, 0, -5.48), Vector3(1.8, 0, -4.3),
		Vector3(5.1, 0, -2.6), Vector3(0.6, 2.82, -5.4), Vector3(5.95, 2.82, -5.35), Vector3(0.7, 0, -4.2),
		Vector3(-2.75, 0, -2.75), Vector3(-4.2, 0, -2.5), Vector3(-5.8, 0, -5.0), Vector3(-5.5, 0, -5.5), Vector3(-1.0, 0, -4.2), Vector3(-4.7, 0, -3.6),
		Vector3(5.6, 0, -5.42), Vector3(6.12, 0, -5.6), Vector3(5.93, -1.0, -3.6),
		Vector3(10.1, -2.38, -5.4), Vector3(10.2, -1.6, -5.8), Vector3(6.55, -2.38, -4.7), Vector3(8.5, -2.38, -5.4), Vector3(6.6, -2.38, -2.4),
		Vector3(7.2, 2.82, -4.4), Vector3(9.2, 3.0, -5.7), Vector3(8.2, 3.0, -5.6),
	],
	"cuisine": [Vector2(8.85, 5.42), Vector2(8.55, 5.15), Vector2(6.65, 5.6), Vector2(7.8, 5.2), Vector2(9.75, 4.1),
		Vector2(7.35, 3.3), Vector2(7.45, 4.52), Vector2(6.64, 3.07), Vector2(8.95, 4.6), Vector2(8.4, 3.75), Vector2(9.6, 2.6)],
	"jardin": [Vector3(6.75, 0, -0.4), Vector3(6.75, 0, -3.1), Vector3(7.2, 0, -2.9), Vector3(7.0, 0, -3.85), Vector3(6.45, 0, -7.0),
		Vector3(3.67, 0, -10.6), Vector3(3.0, 0, -11.6), Vector3(5.0, 0, -9.0), Vector3(3.0, 0, -5.0)],
}


## Un point du sol où l'ombre tient, près d'un de ces lieux ; null si rien n'y va.
func _place() -> Variant:
	var espace := ombre.get_world_3d().direct_space_state
	var nom := ""
	for n in SCENES:
		if SCENES[n] == niveau.scene_file_path:
			nom = n
	for k in 60:
		var l: Variant = LIEUX[nom][alea.randi() % LIEUX[nom].size()]
		var c: Vector3 = l if l is Vector3 else piece.to_global(piece._m(l.x, l.y))
		var p := c + Vector3(alea.randf_range(-0.3, 0.3), 0.12, alea.randf_range(-0.3, 0.3))
		# Rien entre le lieu et le point : on n'est pas passé derrière un mur.
		if not espace.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.12, p, ombre.collision_mask, [ombre.get_rid()])).is_empty():
			continue
		var t := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 1.0, ombre.collision_mask, [ombre.get_rid()]))
		if t.is_empty() or t.normal.y < 0.9:
			continue
		var s: Vector3 = t.position + Vector3.UP * 0.02
		if _touche(s, 1.05).is_empty():
			return s
	return null


func _touche(p: Vector3, part := 0.6) -> Array:
	var forme := ombre.get_node("Collision") as CollisionShape3D
	var c := (forme.shape as CylinderShape3D).duplicate() as CylinderShape3D
	c.radius *= part
	c.height *= part
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, p + forme.position)
	q.collision_mask = ombre.collision_mask
	q.exclude = [ombre.get_rid()]
	return ombre.get_world_3d().direct_space_state.intersect_shape(q, 2)


func _dans_un_mur() -> bool:
	return not _touche(ombre.global_position).is_empty()


func _dans_quoi() -> String:
	var t := _touche(ombre.global_position)
	var c: Node = t[0].collider
	return "%s/%s" % [c.get_parent().name, c.name]


func _casse(quoi: String, detail: String) -> void:
	var fin := _recit.slice(maxi(1, _recit.size() - 7))
	if quoi in casses:
		casses[quoi][0] += 1
		return
	casses[quoi] = [1, "essai %d, %s ; %s ; %s\n      %s" % [essai, detail, _recit[0], ", ".join(fin), "\n      ".join(_resume())]]


## Le film, sans les images où rien ne change.
func _resume() -> Array[String]:
	var r: Array[String] = []
	for k in _film.size():
		if k == 0 or _film[k].get_slice(" (", 1) != _film[k - 1].get_slice(" (", 1):
			r.append(_film[k])
	return r.slice(-40)


func _tout_lacher() -> void:
	for a in STICK + TOUCHES + ([&"etirer"] as Array[StringName]):
		Input.action_release(a)


func _images(n: int) -> void:
	for i in n:
		await physics_frame
