extends SceneTree
## Test de l'écran de chargement (EcranPassage), sans fenêtre :
##   godot --headless --path . -s res://tests/test_passage.gd
## Une pièce lourde le montre et s'ouvre derrière lui ; une pièce légère, non. Le
## chargement se fait en vrai temps : on attend des secondes, pas des images.

const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const TUYAU := "res://scenes/prototypes/tuyau_refonte.tscn"
const AUTRES := ["res://scenes/prototypes/cuisine_refonte.tscn", "res://scenes/levels/jardin.tscn", "res://scenes/levels/chambre.tscn"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_passage.cfg"
	Monde.reinitialiser()
	EcranPassage.toujours = true

	print("== Une pièce légère : le noir, sans elle")
	var r: Array = await _passer(TUYAU, &"")
	_check(r[0] and not r[1], "le tuyau arrive sans qu'on la voie")
	_check(not root.disable_3d and _ecran() == null, "l'écran est parti, la 3D est revenue")

	print("== Une pièce lourde : elle saute en attendant")
	r = await _passer(MAISON, &"Entree_Cuisine")
	_check(r[0] and r[1], "la maison arrive, et on l'a vue")
	_check(r[2] >= EcranPassage.MONTREE, "le temps de la voir (%.1f s)" % r[2])
	_check(r[3], "aucune touche ne passe pendant ce temps")
	_check(not root.disable_3d and _ecran() == null, "l'écran est parti, la 3D est revenue")
	_check(current_scene.get_node_or_null(^"Arrivee") == null, "l'encre s'ouvre sur la pièce, sans fondu en plus")
	_check(Monde.piece == MAISON, "et la partie est enregistrée là")
	_check(current_scene._pause_menu is PauseMenu, "avec son menu de pause")

	print("== Toutes les autres, chargées à côté")
	for scene: String in AUTRES:
		r = await _passer(scene, &"")
		_check(r[0] and current_scene._pause_menu is PauseMenu and current_scene.has_node(^"Shadow"), "%s (%.1f s)" % [scene.get_file(), r[2]])
	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Change de pièce : [arrivée, elle s'est montrée, durée, les touches sont prises].
func _passer(scene: String, entree: StringName) -> Array:
	var depuis := Time.get_ticks_msec()
	Monde.passer("", scene, entree, self)
	var vue := false
	var prises := true
	while _ecran() != null and Time.get_ticks_msec() - depuis < 30000:
		if _ecran().montree and not vue:
			vue = true
			var touche := InputEventKey.new()
			touche.keycode = KEY_ESCAPE
			touche.pressed = true
			root.push_input(touche)
			prises = root.is_input_handled()
		await process_frame
	var duree := (Time.get_ticks_msec() - depuis) / 1000.0
	return [current_scene != null and current_scene.scene_file_path == scene, vue, duree, prises]


func _ecran() -> EcranPassage:
	return root.get_node_or_null(^"EcranPassage") as EcranPassage


func _check(ok: bool, texte: String) -> void:
	print("  ", "ok   " if ok else "ÉCHEC", " ", texte)
	if not ok:
		_failures += 1
