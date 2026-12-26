extends SceneTree
## Elle sort de sa flaque et y replonge (Plongee, 26/12) : la capuche d'abord, puis les
## mains au bord. En flaque, c'est la même créature qui sort la tête.
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_plongee.gd

const E := 0.2

var _failures := 0
var _ombre: ShadowController
var _esprit: Node3D
var _os: Skeleton3D
var _p: Plongee


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sol := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	(forme.shape as BoxShape3D).size = Vector3(200, 1, 200)
	sol.add_child(forme)
	sol.position.y = -0.5
	root.add_child(sol)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.6, 1.6)
	root.add_child(cam)
	cam.make_current()
	_ombre = (load("res://scenes/player/shadow.tscn") as PackedScene).instantiate()
	_ombre.echelle = E
	root.add_child(_ombre)
	_ombre.position = Vector3(0, 0.02, 0)
	_esprit = _ombre.get_node("Spirit")
	_os = _esprit._skel
	_p = _ombre.plongee

	print("— En flaque, la tête dehors")
	await _images(6)
	_check(not _esprit.visible and _p.fond == Plongee.SOUS, "à peine posée, rien ne dépasse")
	await _images(90)
	_check(_esprit.visible and absf(_p.fond - Plongee.TETE) < 0.1, "arrêtée, elle sort la tête (%.2f)" % _p.fond)
	_check(not _ombre._eyes.visible, "ses yeux à plat sont partis : sa tête a les siens")
	_check(_ecart_au_bord() < 0.03, "accoudée au bord (%.3f m)" % _ecart_au_bord())
	for h: StringName in [&"peur", &"triste", &"eblouie", &"un_oeil", &"curieuse", &"contente", &"tendre", &"fiere"]:
		_ombre.ressentir(h, 1.6)
		await _images(75)
		var bas := _yeux()
		_check(bas > 0.03, "%s : les yeux au-dessus de l'encre (%.2f)" % [h, bas])
		await _images(30)

	print("— Des ronds, de sa vraie main")
	for i in 900:
		await process_frame
		if _ombre.humeur.nom == &"ronds" and _esprit.bras_tendus.size() > 0:
			break
	await _images(120)
	var pire := 0.0
	var loin := 0.0
	for i in 100:
		await process_frame
		for c: String in _esprit.bras_tendus:
			var b: BrasEncre = _esprit.bras_tendus[c]
			var main := _os.global_transform * (_os.get_bone_global_pose(_os.find_bone("Hand_" + c)))
			loin = maxf(loin, main.origin.distance_to(b.cible) / E)
			pire = maxf(pire, (_os.get_bone_global_pose(_os.find_bone("Hand_" + c)).basis.get_scale() - Vector3.ONE).length())
	_check(loin > 0.0 and loin < 0.2, "sa main suit le rond (%.2f)" % loin)
	_check(pire < 0.02, "et garde sa forme (%.3f)" % pire)

	print("— Un long bras, vers ce qui est loin")
	var long := BrasEncre.tendre(root, _ombre, 1.0, _ombre.global_position + Vector3(0.1, 0.2, 0.5))
	long.part = 1.0
	await _images(4)
	var main_d := _os.find_bone("Hand_R")
	var coude := (_os.global_transform * _os.get_bone_global_pose(_os.find_bone("Forearm_R"))).origin
	var poignet := (_os.global_transform * _os.get_bone_global_pose(main_d)).origin
	_check(absf(long.depart().distance_to(coude) - long.depart().distance_to(poignet)) < 0.003, "il part du milieu de son avant-bras")
	_check(_os.get_bone_pose_scale(main_d).x < 0.1, "sa main s'y fond : pas de boule au milieu")
	long.rentrer(0.1)
	await _images(12)
	_check(not is_instance_valid(long) and _os.get_bone_pose_scale(main_d).is_equal_approx(Vector3.ONE), "rentré, elle retrouve sa main")

	print("— Elle sort")
	_ombre.set_form(ShadowController.Form.HUMAN)
	var t := 0
	var bord := INF
	var saut := 0.0
	var avant := _p.fond
	while _p.u < 1.0 or t < 3:
		await process_frame
		t += 1
		saut = maxf(saut, absf(_p.fond - avant))
		avant = _p.fond
		if _p.appui() > 0.95:
			bord = minf(bord, _ecart_au_bord())
		if t > 200:
			break
	_check(t < 56, "en moins d'une seconde (%.2f s)" % (t / 60.0))
	_check(bord < 0.03, "en poussant sur le bord (%.3f m)" % bord)
	_check(saut < 0.16, "sans à-coup (%.2f)" % saut)
	await _images(20)
	_check(_p.fond == 0.0 and _ombre.morph == 1.0 and absf(_patte("L")) < 0.012 and absf(_patte("R")) < 0.012, "debout, les pattes au sol (%.3f, %.3f)" % [_patte("L"), _patte("R")])
	_check(not _ombre._tete.visible and not _ombre._eyes.visible, "plus rien d'elle dans la flaque")

	print("— Elle replonge")
	_ombre.set_form(ShadowController.Form.FLAT)
	await _images(4)
	_check(_esprit.visible, "elle se laisse glisser")
	await _images(20)
	_check(not _esprit.visible and _ombre._eyes.visible, "puis plus rien ne dépasse, que ses yeux à plat")

	print("— En marchant, plus vite")
	Input.action_press(&"move_right")
	await _images(30)
	_ombre.set_form(ShadowController.Form.HUMAN)
	t = 0
	while (_p.u < 1.0 or t < 3) and t < 200:
		await process_frame
		t += 1
	_check(t < 32, "debout en %.2f s" % (t / 60.0))

	# Lissé une deuxième fois, il s'affichait en retard sur l'encre, qui le coupait trop
	# haut. Le retard ne se voit qu'au rendu : on vérifie le réglage.
	_check(_esprit.is_physics_interpolated() and not _esprit._model.is_physics_interpolated(), "son corps suit l'ombre sans être lissé deux fois")

	print("— Elle change d'avis en route")
	saut = 0.0
	avant = _p.fond
	for i in 90:
		if i % 9 == 0:
			_ombre.set_form(ShadowController.Form.FLAT if _ombre.form == ShadowController.Form.HUMAN else ShadowController.Form.HUMAN)
		await process_frame
		saut = maxf(saut, absf(_p.fond - avant))
		avant = _p.fond
	_check(saut < 0.35, "elle repart d'où elle en est (%.2f)" % saut)
	Input.action_release(&"move_right")

	print("— D'un coup")
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	_check(_p.fond == 0.0 and _p.u == 1.0 and _esprit.visible, "une pièce la pose debout")
	_ombre.set_form(ShadowController.Form.FLAT, true)
	_check(_p.fond == Plongee.SOUS and not _esprit.visible, "ou en flaque")

	print("\nRESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


## La hauteur du plus bas de ses deux yeux au-dessus de l'encre (à l'échelle 1).
func _yeux() -> float:
	var bas := INF
	for o: Node3D in _esprit._eyes:
		bas = minf(bas, (o as MeshInstance3D).to_global((o as MeshInstance3D).get_aabb().get_center()).y)
	return (bas - _ombre.global_position.y) / E - Plongee.SURFACE


## De ses mains au bord de la flaque, au pire (à l'échelle 1).
func _ecart_au_bord() -> float:
	var pire := 0.0
	for c: String in ["L", "R"]:
		var ou := Vector3(Plongee.BORD.x * (-1.0 if c == "L" else 1.0), Plongee.BORD.y, Plongee.BORD.z) * _p.gros
		var main := (_os.global_transform * _os.get_bone_global_pose(_os.find_bone("Hand_" + c))).origin
		pire = maxf(pire, main.distance_to(_esprit.global_transform * (Basis(Vector3.UP, _esprit._tour) * ou)) / E)
	return pire


## La hauteur du dessous d'une patte (monde).
func _patte(c: String) -> float:
	var i := _os.find_bone("Foot_" + c)
	var p := Vector3(-0.092 if c == "L" else 0.092, 0.0, -0.035)
	return (_os.global_transform * _os.get_bone_global_pose(i) * _os.get_bone_global_rest(i).affine_inverse() * p).y


func _images(n: int) -> void:
	for i in n:
		await process_frame


func _check(ok: bool, texte: String) -> void:
	print("  %s %s" % ["OK    " if ok else "ÉCHEC ", texte])
	if not ok:
		_failures += 1
