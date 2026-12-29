extends SceneTree
## Test de la chambre, sans l'intro :
##   godot --headless --path . -s res://tests/test_chambre.gd
## L'agent joueur en était sorti le 28/12 sans toucher aux livres. Tant que la lampe est
## debout, tous les chemins vers la porte doivent brûler ; celui du bureau doit passer, et
## une fois la lampe par terre la porte est libre.

const CHAMBRE := "res://scenes/levels/chambre.tscn"
## Les abris, et par où l'on part de chacun.
const CHEMINS := {
	"de derrière la chaise": [Vector2(1.48, -3.3), Vector2(1.55, -3.75), Vector2(2.52, -3.8)],
	"du pied des rideaux": [Vector2(1.48, -3.3), Vector2(1.95, -3.85), Vector2(2.52, -3.85)],
	"de l'ombre du pouf": [Vector2(2.42, -2.6), Vector2(2.2, -3.1), Vector2(2.52, -3.8)],
	"de dessous le tapis": [Vector2(2.7, -2.3), Vector2(3.02, -2.75), Vector2(2.52, -3.8)],
	"de dessous le bureau": [Vector2(4.2, -3.7), Vector2(3.5, -3.75), Vector2(2.52, -3.8)],
}
## Le chemin que l'on voit : d'une ombre d'objet à l'autre.
const OBJETS: Array = [Vector2(1.48, -2.67), Vector2(2.3, -2.67), Vector2(2.5, -2.55), Vector2(3.15, -2.6), Vector2(3.6, -2.77), Vector2(4.0, -3.05), Vector2(4.2, -3.6)]
const BUREAU: Array = [Vector2(2.42, -2.6), Vector2(3.0, -2.0), Vector2(3.75, -1.6), Vector2(4.55, -2.1), Vector2(4.62, -2.9), Vector2(4.2, -3.4), Vector2(4.2, -3.72)]

var _failures := 0
var _n: Node
var _o: ShadowController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Monde.chemin = "user://test_chambre.cfg"
	PenseeAVenir.actives = false

	# --- La lampe et son fil ---
	await _ouvrir()
	_check(_n.find_child("OBJ_Prise", true, false) == null and _n.find_child("OBJ_Cable", true, false) == null,
			"pas de prise à débrancher")
	var fil := _n.find_child("FilLampe", true, false) as Node3D
	if fil == null:
		fil = _n._fil
	_check(fil != null and fil.visible, "son fil part derrière le bureau")
	for cote: String in ["G", "D"]:
		var r := _n.find_child("SET_Rideau_" + cote, true, false) as MeshInstance3D
		var bas := (r.global_transform * r.get_aabb()).position.y
		_check(absf(bas - _n.bas_rideaux) < 0.02, "le rideau %s s'arrête à %.2f m du sol" % [cote, bas])
	# De là, en longeant le mur, on atteignait la porte avec 7 % d'encre (la gruge, le 29/12).
	var abri := 0
	for k in 13:
		if (_o.get_node("LightSensor") as LightSensor).measure_at(Vector3(1.0 + 0.1 * k, 0.0, -3.93)) < _o.seuil_brulure:
			abri += 1
	_check(abri == 0, "pas d'abri au pied du mur de la fenêtre, près de la porte (%d point(s) sur 13)" % abri)
	_check(is_equal_approx(_n._env.glow_hdr_threshold, _n.seuil_eclat), "le parquet éclairé ne bave pas sur l'ombre")

	# --- Debout contre un meuble qui la cache, on voit encore ses yeux ---
	for cas: Array in [["contre le dos du coffre", Vector2(4.73, -1.81), 1.0], ["sous la chaise, où l'on voit les vrais", Vector2(1.6, -2.7), 0.0]]:
		_o.respawn()
		_o.invincible = true
		_o.global_position = Vector3(cas[1].x, 0.02, cas[1].y)
		await _images(12)
		_o.set_form(ShadowController.Form.HUMAN)
		await _images(50)
		_check(_o.form == ShadowController.Form.HUMAN and is_equal_approx(_o._colle, cas[2]), "debout %s : %s" % [
				cas[0], "ses yeux se dessinent par-dessus" if cas[2] > 0.5 else "pas d'yeux en plus"])
	# Le long du mur, derrière le coffre, et tout devant, la caméra ne la voit plus : ses yeux restent au bord.
	var ecran := root.get_visible_rect()
	for cas: Array in [[Vector2(4.85, -0.5), 1.0], [Vector2(2.6, -0.6), 1.0], [Vector2(2.6, -2.1), 0.0]]:
		_o.respawn()
		_o.global_position = Vector3(cas[0].x, 0.02, cas[0].y)
		_o.velocity = Vector3.ZERO
		await _images(40)
		var yeux := root.get_camera_3d().unproject_position(_o._silhouette.global_position)
		_check(is_equal_approx(_o._hors_image, cas[1]) and ecran.has_point(yeux), "en %s, ses yeux sont dans l'image (%s, dehors : %s)" % [cas[0], yeux.round(), _o._hors_image])
	_check(not ControlsConfig.apprise(&"grab") and not ControlsConfig.apprise(&"etirer"), "la chambre n'apprend ni A ni C : les réglages n'en disent rien")

	# --- Lampe debout : la porte brûle, d'où qu'on parte ---
	for nom: String in CHEMINS:
		await _ouvrir()
		await _marcher(CHEMINS[nom], [&"move_forward"])
		_check(not _n._fini and (_o.is_dead or _o.ink < 0.05), "lampe debout, %s : on brûle avant la porte (%s, encre %.2f, en %.2f %.2f)" % [
				nom, "sortie" if _n._fini else "restée", _o.ink, _o.global_position.x, _o.global_position.z])

	# --- Le chemin prévu passe ---
	await _ouvrir()
	await _marcher(BUREAU, [])
	_check(not _o.is_dead and _o.ink > 0.3 and _o.global_position.x > 4.0 and _o.light_level < 0.1,
			"on atteint le dessous du bureau (encre %.2f, lumière %.2f)" % [_o.ink, _o.light_level])

	# D'objet en objet aussi, sans s'arrêter ; et le noir trouvé devient son retour.
	await _ouvrir()
	var pire := [1.0]
	_o.ink_changed.connect(func(x: float): pire[0] = minf(pire[0], x))
	for k in range(1, OBJETS.size()):
		await _marcher([OBJETS[k - 1], OBJETS[k]], [])
	_check(not _o.is_dead and pire[0] > 0.45, "d'objet en objet, on arrive au bureau (au pire moment, encre %.2f)" % pire[0])
	await _images(20)
	_o._die()
	await _images(260)
	_check(not _o.is_dead and _o.global_position.distance_to(_n.ABRI) < 0.1 and _o._tient_en(_o.global_position + Vector3.UP * 0.01, 0.95),
			"morte après avoir trouvé le noir du bureau, elle y revient")
	_check(_o.can_transform(), "et peut s'y redresser")

	# Dès le bord de son ombre, et pas avant (derrière la poubelle, on n'y est pas encore).
	await _ouvrir()
	_o.global_position = Vector3(3.62, 0.02, -2.8)
	await _images(20)
	_check(not _n._abri_trouve, "à l'ombre de la poubelle, le bureau n'est pas encore à elle")
	_o.global_position = Vector3(3.9, 0.02, -3.27)
	await _images(20)
	_check(_n._abri_trouve and not _o.is_in_total_darkness(), "au bord de l'ombre du bureau, si")

	# --- Le pied du bureau ne l'arrête pas, un vrai meuble si ---
	for cas: Array in [[Vector2(4.0, -3.27), Vector2(0, -1)], [Vector2(3.97, -3.27), Vector2(0, -1)], [Vector2(3.9, -3.27), Vector2(1, -1)], [Vector2(3.8, -3.38), Vector2(1, 0)]]:
		_check(await _pousse(cas[0], cas[1]) > 0.25, "le pied du bureau ne l'arrête pas, de %s vers %s" % cas)
	for cas: Array in [[Vector2(4.42, -3.45), Vector2(1, 0)], [Vector2(3.69, -2.86), Vector2(0, -1)]]:
		var fait := await _pousse(cas[0], cas[1])
		_check(fait < 0.12, "un vrai meuble l'arrête, de %s vers %s (%.2f m)" % [cas[0], cas[1], fait])

	# --- Les tiroirs font un escalier : on le voit, et on le monte ---
	var capteur := _o.get_node("LightSensor") as LightSensor
	var bord := 9.0
	for i in 3:
		var facade := _n.find_child("SET_Bureau_Tiroir_%d_Facade" % (i + 1), true, false) as MeshInstance3D
		var b: AABB = facade.global_transform * facade.get_aabb()
		var forme := (_n.find_child("SET_Bureau_Tiroir_%d_Marche" % (i + 1), true, false) as Node3D).get_child(0) as CollisionShape3D
		_check(bord - b.end.z > 0.08 and absf(forme.global_position.z + (forme.shape as BoxShape3D).size.z * 0.5 - b.end.z) < 0.01,
				"tiroir %d : une marche de 9 cm, et l'on se pose où on la voit (z %.2f)" % [i + 1, b.end.z])
		_check(capteur.measure_at(Vector3(4.7, b.end.y + 0.02, b.end.z - 0.03)) < _o.seuil_brulure, "tiroir %d : on ne brûle pas dessus" % (i + 1))
		bord = b.end.z
	_o.respawn()
	_o.global_position = Vector3(4.3, 0.02, -3.62)
	await _images(20)
	_o.set_form(ShadowController.Form.HUMAN)
	_o.global_position = Vector3(4.62, 0.02, -3.03)
	await _images(20)
	_touche(&"move_forward", true)
	for i in 4:
		_touche(&"jump", true)
		await _images(3)
		_touche(&"jump", false)
		await _images(42)
	_lacher()
	_check(_o.global_position.y > 0.7 and _o.form == ShadowController.Form.HUMAN and _o.ink > 0.95,
			"en sautant de tiroir en tiroir, on arrive sur le bureau (%s, encre %.2f)" % [_o.global_position.snapped(Vector3.ONE * 0.01), _o.ink])
	for x: float in [4.4, 4.5, 4.6, 4.7]:
		_check(capteur.measure_at(Vector3(x, 0.01, -3.0)) < _o.seuil_brulure, "devant celui du bas, 14 cm d'ombre pour passer (x %.1f)" % x)

	# --- La pile vacille toute seule, puis se remet ---
	await _ouvrir()
	var haut: Array = _n._images_pile.reduce(func(a: Array, b: Array) -> Array: return b if b[2] > a[2] else a)
	var image: Node3D = haut[0]
	var livre := image.get_parent() as RigidBody3D
	var pose := livre.global_position
	var repos := image.global_position
	var ecart := 0.0
	_n._vacille = 0.0
	for i in 230:
		await physics_frame
		ecart = maxf(ecart, repos.x - image.global_position.x)
	_check(ecart > 0.03, "la pile penche vers la lampe (%.0f cm en haut)" % (ecart * 100.0))
	_check(image.global_position.distance_to(repos) < 0.002 and livre.global_position.distance_to(pose) < 0.01,
			"et se remet droite, sans tomber")

	# --- Elle y pense, une fois ; puis l'idée ---
	PenseeAVenir.actives = true
	await _ouvrir()
	_n._pensee_porte.delai = 1.0
	await _marcher([Vector2(1.48, -3.3), Vector2(1.95, -3.6)], [], 0.7)
	_o.global_position = Vector3(1.48, 0.02, -3.3)
	_check(await _pense(&"porte_lampe"), "brûlée devant la porte, elle pense à la lampe")
	_check(await _pense(&"livres"), "si ça dure, elle pense aux livres")
	await _images(240)
	_check(_n.get_node_or_null("Pensee") == null, "puis elle n'y pense plus")
	PenseeAVenir.actives = false

	# --- Lampe par terre : la porte est libre ---
	await _ouvrir()
	_n._renverser_pile(null)
	await _images(300)
	_check(_n._lampe_tombee, "la lampe est tombée")
	_check(_n._images_pile.is_empty() or _n._vacille < 0.0, "les livres tombés ne vacillent plus")
	await _marcher(CHEMINS["de derrière la chaise"], [&"move_forward"])
	_check(_n._fini and _o.ink > 0.8, "lampe tombée : on sort par la porte (encre %.2f)" % _o.ink)
	var serre := 0.0
	var fin := 0.0
	var parti := 0
	for k in 90:
		await physics_frame
		serre = minf(serre, _o.glissade)
		fin = maxf(fin, _o.glissade)
		if _n.get_node_or_null("Passage"):
			parti = k
			_check(_o.global_position.z < _n._porte.end.z, "le noir ne vient qu'une fois à moitié dessous (z %.2f, porte %.2f)" % [_o.global_position.z, _n._porte.end.z])
			break          # la pièce suivante arrive
	_check(serre < -0.2 and fin > 0.95, "contre le bois elle se tasse, puis elle s'affine pour passer (%.2f, %.2f)" % [serre, fin])
	_check(parti > 0 and parti < 60, "sans faire attendre (%.2f s)" % (parti / 60.0))

	await _fermer()
	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "FAIL", _failures])
	quit(_failures)


func _ouvrir() -> void:
	await _fermer()
	Monde.reinitialiser()
	_n = (load(CHAMBRE) as PackedScene).instantiate()
	_n.intro_active = false
	root.add_child(_n)
	current_scene = _n
	_o = _n.get_node("Shadow")
	await _images(50)


func _fermer() -> void:
	if is_instance_valid(_n):
		_n.free()
		await process_frame


## De point en point, au clavier, à partir du premier ; puis on tient `fin` un moment.
func _marcher(points: Array, fin: Array, arret := 0.0) -> void:
	_o.global_position = Vector3(points[0].x, 0.02, points[0].y)
	_o.invincible = true
	await _images(20)
	_o.invincible = false
	_o._set_ink(1.0)
	for p: Vector2 in points.slice(1):
		for i in 300:
			var d := p - Vector2(_o.global_position.x, _o.global_position.z)
			if d.length() < 0.05 or _fini():
				break
			_touche(&"move_right", d.x > 0.02)
			_touche(&"move_left", d.x < -0.02)
			_touche(&"move_back", d.y > 0.02)
			_touche(&"move_forward", d.y < -0.02)
			await physics_frame
		_lacher()
	for a: StringName in fin:
		_touche(a, true)
	for i in (120 if fin else roundi(arret * 60.0)):
		if _fini():
			break
		await physics_frame
	_lacher()


## Combien elle avance (m) vers `sens` en trois quarts de seconde, partie de `de`.
func _pousse(de: Vector2, sens: Vector2) -> float:
	_o.respawn()
	_o.invincible = true
	_o.global_position = Vector3(de.x, 0.02, de.y)
	await _images(12)
	var avant := _o.global_position
	_touche(&"move_right", sens.x > 0.0)
	_touche(&"move_left", sens.x < 0.0)
	_touche(&"move_back", sens.y > 0.0)
	_touche(&"move_forward", sens.y < 0.0)
	await _images(45)
	_lacher()
	_o.invincible = false
	var fait := _o.global_position - avant
	return Vector2(fait.x, fait.z).length()


func _fini() -> bool:
	return _n._fini or _o.is_dead


func _touche(a: StringName, oui: bool) -> void:
	if oui:
		Input.action_press(a)
	else:
		Input.action_release(a)


func _lacher() -> void:
	for a in [&"move_right", &"move_left", &"move_back", &"move_forward"]:
		Input.action_release(a)


## Attend qu'elle pense à ce dessin-là, et qu'elle ait fini.
func _pense(dessin: StringName) -> bool:
	var vu := false
	for i in 1500:
		var b := _n.get_node_or_null("Pensee") as PenseeDessin
		if b and b._dessin == dessin:
			vu = true
		elif vu:
			return true
		await physics_frame
	return false


func _images(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, quoi: String) -> void:
	print(("  ok     " if ok else "  ÉCHEC  ") + quoi)
	if not ok:
		_failures += 1
