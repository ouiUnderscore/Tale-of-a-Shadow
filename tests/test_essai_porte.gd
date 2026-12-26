extends SceneTree
## Test de la scène devant la porte d'entrée, déclenchée de partout, sans fenêtre :
##   godot --headless --path . -s res://tests/test_essai_porte.gd
## Où qu'on la déclenche, l'ombre va à sa place en glissant, sans saut ni brûlure ; puis
## elle se pend vraiment à la vanne, et tout redevient comme avant.

const SCENE := "res://scenes/prototypes/salon_refonte.tscn"
## D'où : nom, place [x, y] (cotes du plan), hauteur, debout.
const DEPARTS := [
	["par la droite", Vector2(5.2, 5.2), 0.01, false],
	["contre l'escalier", Vector2(5.0, 4.85), 0.01, true],
	["par la gauche", Vector2(3.25, 5.45), 0.01, false],
	["au milieu, en plein saut", Vector2(4.2, 5.35), 0.35, false],
]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_essai_porte.cfg"
	for d: Array in DEPARTS:
		Monde.reinitialiser()
		var niveau := (load(SCENE) as PackedScene).instantiate()
		root.add_child(niveau)
		current_scene = niveau
		var piece := niveau.get_node("Piece")
		var ombre: ShadowController = niveau.get_node("Shadow")
		await _frames(30)
		print("== ", d[0])
		ombre.global_position = piece._m(d[1].x, d[1].y, d[2])
		ombre.velocity = Vector3.ZERO
		if d[3]:
			ombre.set_form(ShadowController.Form.HUMAN, true)
		var saut := 0.0
		var lumiere := 0.0
		var coupe := false
		var enfant := false
		var avant := ombre.global_position
		for i in 400:
			await physics_frame
			var p := ombre.global_position
			saut = maxf(saut, Vector2(p.x - avant.x, p.z - avant.z).length())
			lumiere = maxf(lumiere, ombre.light_level)
			avant = p
			var corps: Variant = piece._mat_vitre.get_shader_parameter(&"corps")      # rien, avant la scène
			enfant = enfant or (corps != null and corps > 0.9 and piece._mat_vitre.get_shader_parameter(&"enfant") != null
					and piece.find_children("*", "EnfantEndormi", true, false).size() == 1)
			if piece.find_child("BrasEncre*", true, false) or piece.find_children("*", "BrasEncre", true, false).size() > 0:
				coupe = true
				break
		_check(piece.fuite_venue and coupe, "la scène se joue jusqu'au contre-champ")
		_check(enfant, "derrière la vitre, c'est l'enfant qui passe")
		_check(saut < 0.06, "elle y va en glissant : %.3f m au plus d'une image à l'autre" % saut)
		_check(lumiere < ombre.seuil_brulure and not ombre.is_dead, "sans passer dans la lumière (%.3f)" % lumiere)
		_check(ombre.global_position.y < 0.05, "au sol")
		var sauts: Array[float] = []
		var volant := piece.find_child("OBJ_Vanne", true, false) as Node3D
		var vitre: ShaderMaterial = piece._mat_vitre
		var os: Skeleton3D = ombre.get_node(^"Spirit").find_children("*", "Skeleton3D", true, false).front()
		var haute := 0.0
		var tenue := 1.0
		var vu := false
		for i in 900:
			await physics_frame
			var p := ombre.global_position
			if p.distance_to(avant) > 0.06:
				sauts.append(p.distance_to(avant))
			avant = p
			lumiere = maxf(lumiere, ombre.light_level)
			if p.y > 0.2:
				haute = maxf(haute, p.y)
				var main := os.global_transform * os.get_bone_global_pose(os.find_bone("Hand_R")).origin
				tenue = minf(tenue, main.distance_to(volant.global_position))
			var geste := piece.find_child("GestePorte", true, false)
			vu = vu or geste != null
			if vu and geste == null:
				break
		_check(vu and sauts.size() <= 1, "un seul changement de place, sous le plan coupé de la vanne %s" % str(sauts))
		_check(haute > 0.2 and haute < 0.45 and tenue < 0.12, "pendue à la vanne : les pieds à %.2f m, la main à %.2f m du volant" % [haute, tenue])
		_check(lumiere < ombre.seuil_brulure and not ombre.is_dead and ombre.ink > 0.99, "jamais dans la lumière (%.3f)" % lumiere)
		_check(absf(volant.rotation.z - TAU * 0.75) < 0.05, "la vanne a tourné de trois quarts de tour")
		await _frames(100)
		_check(ombre.form == ShadowController.Form.FLAT and ombre.is_on_floor() and ombre.rotation.is_zero_approx() and ombre.is_physics_processing(), "retombée en flaque, au sol, d'aplomb")
		_check(ombre.get_node(^"Halo").layers == 1 and is_zero_approx(vitre.get_shader_parameter(&"corps")) and is_equal_approx(vitre.get_shader_parameter(&"lueur"), piece.lueur_vitre), "ses repères et la vitre comme avant")
		_check(piece.find_child("RayonPerron", true, false) == null and piece.find_children("*", "EnfantEndormi", true, false).is_empty()
				and vitre.get_shader_parameter(&"enfant") == null, "le rayon s'est effacé, l'enfant est parti")
		niveau.queue_free()
		await _frames(3)
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print("  %s %s" % ["ok  " if ok else "ÉCHEC", quoi])
	if not ok:
		_failures += 1
