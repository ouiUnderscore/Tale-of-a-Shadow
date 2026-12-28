extends SceneTree
## La traversée complète de la démo, dans l'ordre du jeu : chambre, maison
## (étage, hall, salle de bain), tuyau, cuisine, maison (cave, salon, hall),
## jardin. Chaque pièce a sa suite, qui joue sa solution ; celle-ci vérifie les
## raccords, en changeant vraiment de scène : on arrive au bon endroit, vivant,
## à l'abri, avec les bons pouvoirs, et R y ramène.
##     godot --headless --fixed-fps 60 --path . -s res://tests/test_demo.gd

const CHAMBRE := "res://scenes/levels/chambre.tscn"
const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const TUYAU := "res://scenes/prototypes/tuyau_refonte.tscn"
const CUISINE := "res://scenes/prototypes/cuisine_refonte.tscn"
const JARDIN := "res://scenes/levels/jardin.tscn"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_demo.cfg"
	Monde.reinitialiser()
	change_scene_to_file(CHAMBRE)
	await _frames(20)
	print("--- 1. De la chambre à l'étage")
	# La flaque arrive contre la porte : la pièce la fait passer dessous.
	(current_scene.get_node("Shadow") as Node3D).global_position = Vector3(2.55, 0.02, -3.94)
	if not await _attendre(MAISON):
		return _fin()
	await _arrivee("Entree_Chambre", false)
	await _recommencer("Entree_Chambre", false)

	print("--- 2. De la bonde au tuyau, du tuyau à la cuisine")
	current_scene.get_node("Piece")._plonger()
	if not await _attendre(TUYAU):
		return _fin()
	_check(root.get_viewport().get_camera_3d() != null, "la vue subjective joue")
	if not await _attendre(CUISINE):
		return _fin()
	await _frames(5)
	_check(not (current_scene.get_node("Shadow") as Node3D).visible, "l'ombre est encore dans le robinet")
	await _arrivee("Entree_Bonde", false)
	await _recommencer("Entree_Bonde", false)

	print("--- 3. Le morceau, puis de la cuisine au palier de la cave")
	var elle := current_scene.get_node("Shadow") as ShadowController
	current_scene.get_node("Piece").morceau._recuperer(elle)
	for i in 1800:
		await physics_frame
		if elle.peut_etirer and not elle.is_in_action():
			break
	_check(elle.peut_etirer and Monde.a(&"etirer"), "le morceau du buffet apprend à s'étirer")
	current_scene.get_node("Piece")._arrivee()
	if not await _attendre(MAISON):
		return _fin()
	await _arrivee("Entree_Cuisine", true)
	await _recommencer("Entree_Cuisine", true)

	print("--- 3 bis. Repartir par la bonde n'efface pas la maison")
	var maison := current_scene.get_node("Piece")
	maison.poser_fusible(&"salon")
	maison.cave_ouverte = true
	maison.deverrouillee = true
	maison.pouf.global_position += Vector3(0.0, 0.0, 0.6)
	maison.fauteuil.global_position.z += 0.8
	maison.antenne_tombee = true
	maison.chaine = &"neige"
	await _frames(120)
	var place: Vector3 = maison.pouf.global_position
	var recul: float = maison.fauteuil.global_position.z
	maison._plonger()
	if not await _attendre(TUYAU) or not await _attendre(CUISINE):
		return _fin()
	await _frames(20)
	current_scene.get_node("Piece")._arrivee()
	if not await _attendre(MAISON):
		return _fin()
	await _frames(20)
	maison = current_scene.get_node("Piece")
	_check(maison.fusible == &"salon" and maison.cave_ouverte and maison.deverrouillee and maison.antenne_tombee and maison.chaine == &"neige",
			"le fusible, les portes et l'antenne sont comme on les a laissés")
	_check(maison.pouf.global_position.distance_to(place) < 0.05 and absf(maison.fauteuil.global_position.z - recul) < 0.05, "le pouf et le fauteuil aussi")

	print("--- 4. De la porte d'entrée au jardin")
	current_scene.get_node("Piece")._arrivee()
	if not await _attendre(JARDIN):
		return _fin()
	await _arrivee("Entree_Hall", true)
	var ombre := current_scene.get_node("Shadow") as ShadowController
	_check(is_equal_approx(ombre.echelle, 0.225), "dehors, un peu de la taille revient (%.3f)" % ombre.echelle)
	var foret := false
	for z in current_scene.find_children("*", "ExitZone", true, false):
		foret = foret or String(z.scene_suivante).ends_with("foret.tscn")
	_check(foret, "le portillon mène à la forêt (fin de la démo)")
	for s in [CHAMBRE, MAISON, TUYAU, CUISINE]:
		_check(s in Monde.pieces_faites, "%s est notée faite" % s.get_file())
	_fin()


func _fin() -> void:
	Monde.reinitialiser()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(1 if _failures > 0 else 0)


## La scène suivante arrive (à la montre : elle se charge en temps réel).
func _attendre(scene: String) -> bool:
	var limite := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limite:
		await physics_frame
		if current_scene and current_scene.scene_file_path == scene:
			_check(true, "on passe à %s" % scene.get_file())
			return true
	_check(false, "on passe à %s" % scene.get_file())
	return false


## Posée sur l'entrée, à l'abri, avec les bons pouvoirs, et sans texte.
func _arrivee(entree: String, etirer: bool) -> void:
	await _frames(5)
	var niveau := current_scene
	var ombre := niveau.get_node("Shadow") as ShadowController
	var mort := [false]
	ombre.died.connect(func(): mort[0] = true)
	# Deux plans peuvent se suivre (le robinet, puis le morceau) : on attend
	# qu'elle soit libre une demi-seconde d'affilée.
	var libre := 0
	for i in 1800:
		var prise := not ombre.visible or ombre.is_in_action() or niveau.find_child("Cinematique*", true, false) != null
		libre = 0 if prise else libre + 1
		if libre > 30:
			break
		await physics_frame
	var encre := ombre.ink
	await _frames(240)
	var repere := niveau.find_child(entree, true, false) as Node3D
	_check(repere != null, "%s existe" % entree)
	if repere:
		var d := ombre.global_position - repere.global_position
		_check(Vector2(d.x, d.z).length() < 0.15 and absf(d.y) < 0.15, "l'ombre y est (%s)" % d.snapped(Vector3.ONE * 0.01))
	_check(not mort[0] and ombre.ink >= encre - 0.02, "elle y est à l'abri (encre %.2f → %.2f, lumière %.3f)" % [encre, ombre.ink, ombre.light_level])
	_check(not ombre.is_in_action() and ombre.is_physics_processing(), "on a la main")
	_check(ombre.peut_etirer == etirer, "s'étirer : %s" % ("acquis" if etirer else "pas encore"))
	var textes := niveau.find_children("*", "Label", true, false).filter(
			func(l: Label) -> bool: return "recommencer" in l.text and l.is_visible_in_tree())
	_check(textes.is_empty(), "pas de texte de prototype")
	var vagues := niveau.find_children("*", "Interactable", true, false).filter(
			func(i: Interactable) -> bool: return i.get_prompt() in ["", "Interagir"])
	_check(vagues.is_empty(), "chaque touche dit ce qu'elle fait (%s)" % [vagues])


## R : la pièce repart de la même entrée, avec les mêmes pouvoirs.
func _recommencer(entree: String, etirer: bool) -> void:
	var avant := current_scene.get_instance_id()
	var touche := InputEventAction.new()
	touche.action = &"reset_room"
	touche.pressed = true
	Input.parse_input_event(touche)
	for i in 120:
		await physics_frame
		if current_scene and current_scene.get_instance_id() != avant:
			break
	_check(current_scene and current_scene.get_instance_id() != avant, "R recommence la pièce")
	await _arrivee(entree, etirer)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
