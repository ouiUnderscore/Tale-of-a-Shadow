extends "res://tests/test_cuisine_refonte.gd"
## Un joueur qui finit la cuisine depuis n'importe quel état, sans se téléporter :
## la base des robots de la cuisine (voir LISEZMOI.md). S'il est coincé, il
## recommence la pièce (R), comme on le ferait ; `recommence` le compte.

const Chemin := preload("res://tools/tests/chemin.gd")
const DEVANT_BUFFET := Vector2(7.02, 3.2)
const POIGNEE := Vector2(9.8, 3.75)
const A_L_ABRI := Vector2(8.92, 4.54)

var alea := RandomNumberGenerator.new()
## 0 : gestes parfaits ; 1 : en retard, à côté, hésitant (moufles).
var maladresse := 0.0
var etape := ""
## étape → nombre de morts.
var morts := {}
var recommence := 0
var bavard := false
var _nav := Chemin.new()
var _vise_juste := false


func preparer() -> void:
	Monde.chemin = "user://%s.cfg" % get_script().resource_path.get_file().get_basename()
	PenseeAVenir.actives = false
	Monde.reinitialiser()
	morts = {}
	etape = ""
	recommence = 0
	await _charger()


func _charger() -> void:
	_niveau = (load(SCENE) as PackedScene).instantiate()
	_niveau.monde_continu = false
	root.add_child(_niveau)
	current_scene = _niveau
	_piece = _niveau.get_node("Piece")
	_ombre = _niveau.get_node("Shadow")
	_capteur = _ombre.get_node("LightSensor")
	_ombre.died.connect(func(): morts[etape] = int(morts.get(etape, 0)) + 1)
	_nav.ombre = _ombre
	_nav.zone = Rect2(_piece.ORIGINE, _piece.TAILLE)
	_nav.vers_monde = func(x: float, y: float, h: float) -> Vector3: return _piece._m(x, y, h)
	_nav.lumiere = _lumiere
	await _frames(40)


func ranger() -> void:
	_lacher_tout()
	_niveau.queue_free()
	await _frames(4)


func finir() -> bool:
	for essai in 7:
		await _libre()
		if not Monde.a(&"etirer"):
			await _prendre_le_morceau()
		if Monde.a(&"etirer") and not _piece.frigo_ouvert:
			await _ouvrir_le_frigo()
		if _piece.frigo_ouvert and not _piece.placard_ouvert:
			await _entrer_au_placard()
		if _piece.placard_ouvert and not _piece.ombre_sous_la_porte():
			await _tirer_le_seau()
		if _piece.placard_ouvert and _piece.ombre_sous_la_porte():
			await _filer_a_la_cave()
		if _piece.reussi:
			return true
		if essai % 2 == 1:
			_dire("coincé à « %s » : R" % etape)
			recommence += 1
			# Comme la touche R : la pièce rechargée, ce qu'on a appris gardé.
			await ranger()
			await _charger()
	return false


func total_morts() -> int:
	var n := 0
	for e in morts:
		n += morts[e]
	return n


# --- Les étapes ---------------------------------------------------------------------

## Hors du bac et du plan de travail.
func _descendre() -> void:
	if _ombre.global_position.y < 0.3:
		return
	Input.action_press(&"jump")
	await _aller(8.85, 5.42, 60)
	Input.action_release(&"jump")
	await _frames(20)
	await _aller(8.55, 5.15)
	await _frames(40)


func _prendre_le_morceau() -> void:
	etape = "le banc vers le buffet"
	await _banc_vers(DEVANT_BUFFET)
	etape = "monter au buffet"
	for essai in 3:
		var b := _carte(_piece.banc)
		if not await _marcher(b + Vector2(0.34, 0.0)) or not await _se_dresser():
			return
		await _hesiter()
		await _sauter(b.x, b.y)
		if _ombre.global_position.y < 0.3:
			continue
		await _hesiter()
		await _sauter(6.64, 3.07)
		await _frames(40)
		await _libre()
		if Monde.a(&"etirer"):
			break
	await _aller(7.4, 3.0, 90)
	_dire("morceau %s" % Monde.a(&"etirer"))


func _ouvrir_le_frigo() -> void:
	etape = "ouvrir le frigo"
	if not await _marcher(POIGNEE) or not await _se_dresser():
		return
	await _aller(POIGNEE.x, POIGNEE.y, 90)
	await _hesiter()
	await _appui(&"interact")
	await _frames(60)
	await _libre()
	_dire("frigo %s" % _piece.frigo_ouvert)


func _entrer_au_placard() -> void:
	etape = "jusqu'à l'abri du balai"
	if not await _marcher(A_L_ABRI):
		return
	await _frames(70)
	etape = "s'étirer dans le placard"
	await _hesiter()
	Input.action_press(&"etirer")
	await _frames(4)
	for i in 420:
		if _carte(_ombre).y < 5.45:
			_diriger(_piece._m(7.65, 5.55) - _ombre.global_position)
		else:
			_diriger(Vector3.ZERO)
		await physics_frame
		if not _ombre.etiree:
			break
	_relacher()
	await _frames(60)
	Input.action_release(&"etirer")
	await _frames(40)
	if _carte(_ombre).y < 5.42:
		return
	etape = "ouvrir le placard du dedans"
	await _aller(7.66, 5.8, 90)
	await _se_dresser()
	for q: Vector2 in [Vector2(7.92, 5.88), Vector2(8.16, 5.78), Vector2(8.16, 5.6)]:
		await _aller(q.x, q.y, 90)
	await _appui(&"interact")
	await _frames(40)
	await _libre()
	_dire("placard %s" % _piece.placard_ouvert)


func _tirer_le_seau() -> void:
	etape = "retour à l'abri"
	if not await _marcher(Vector2(8.95, 4.6)):
		return
	await _frames(70)
	etape = "tirer le seau"
	await _hesiter()
	Input.action_press(&"etirer")
	await _frames(4)
	var s := _carte(_piece.seau)
	await _tendre_vers(s.x - 0.04, s.y - 0.18, 200)
	await _hesiter(0.3)
	await _appui(&"grab")
	for i in 260:
		if _carte(_piece.seau).y < 4.82 or not _ombre.etiree:
			break
		_diriger(Vector3(0, 0, 1))
		await physics_frame
	_relacher()
	await _appui(&"grab")
	Input.action_release(&"etirer")
	await _frames(90)
	await _libre()
	_dire("seau en %s, son ombre à la porte %s" % [_carte(_piece.seau).snapped(Vector2.ONE * 0.01), _piece.ombre_sous_la_porte()])


func _filer_a_la_cave() -> void:
	etape = "s'étirer jusqu'à la cave"
	if not await _marcher(Vector2(8.95, 4.6)):
		return
	await _frames(70)
	await _hesiter()
	Input.action_press(&"etirer")
	await _frames(4)
	await _tendre_vers(6.1, 5.8, 600)
	await _frames(60)
	Input.action_release(&"etirer")
	await _frames(40)
	await _aller(6.0, 5.7, 60)
	_dire("sortie %s" % _piece.reussi)


# --- Mettre la pièce dans un état -----------------------------------------------------

func _avoir_le_morceau() -> void:
	Monde.recuperer(&"etirer", &"etirer")
	_ombre.peut_etirer = true
	Monde.noter("cuisine/compris", true)
	if is_instance_valid(_piece.morceau):
		_piece.morceau.queue_free()


func _frigo_ouvert() -> void:
	_piece.frigo_ouvert = true
	_piece._poignee.monitorable = false
	_piece.poser_angle(_piece.angle_ouvert)
	_piece._guette_but = true
	_ombre.sonder_etirement = true


func _placard_ouvert() -> void:
	_piece.placard_ouvert = true
	_piece._loquet.monitorable = false
	_piece._corps_placard.collision_layer = _piece.PHYS_OCCULTEUR
	_piece._porte_placard.rotation.y = deg_to_rad(176.0)
	_placer(_piece.seau, _piece.SEAU_DEHORS)
	_piece.retenir_depart(_piece.seau)
	_piece._guider_le_seau()


func _placer(o: Node3D, p: Vector2) -> void:
	o.global_position = _piece._m(p.x, p.y, 0.0)


# --- Les gestes ---------------------------------------------------------------------

## Prend le banc et l'amène au but, en suivant un chemin où il passe.
func _banc_vers(but: Vector2) -> void:
	var forme := BoxShape3D.new()
	forme.size = _piece.BANC_TAILLE + Vector3(0.02, -0.1, 0.02)
	for essai in 8:
		var p := _carte(_piece.banc)
		if p.distance_to(but) < 0.08:
			break
		var saisi := false
		for cote: Vector2 in [Vector2(0, 0.24), Vector2(0.3, 0), Vector2(0, -0.24), Vector2(-0.3, 0)].slice(essai % 4) + [Vector2(0.3, 0), Vector2(0, 0.24)]:
			if not await _marcher(p + cote) or not await _se_dresser():
				continue
			_diriger(_piece._m(p.x, p.y) - _ombre.global_position)
			await _frames(4)
			_relacher()
			await _appui(&"grab")
			if _ombre.held != null:
				saisi = true
				break
		if not saisi:
			_dire("banc en %s : pas saisi" % p)
			continue
		for q in _nav.trajet(forme, _carte(_piece.banc), but, 0.22, [_piece.banc.get_rid(), _ombre.get_rid()]):
			await _pousser(_piece.banc, q, 260)
		await _appui(&"grab")
		_dire("banc de %s à %s" % [p.snapped(Vector2.ONE * 0.01), _carte(_piece.banc).snapped(Vector2.ONE * 0.01)])


func _se_dresser() -> bool:
	if _ombre.form != ShadowController.Form.HUMAN:
		await _appui(&"transform")
		await _frames(40)
	return _ombre.form == ShadowController.Form.HUMAN


func _libre() -> void:
	for i in 2700:
		if not _ombre.is_in_action() and not _ombre.is_dead:
			break
		await physics_frame
	await _frames(5)


## Marche en flaque jusqu'à `but`, par l'ombre quand il y en a ; vrai s'il y est.
func _marcher(but: Vector2) -> bool:
	for essai in 4:
		await _libre()
		await _forme_plate()
		await _descendre()
		var ici := _carte(_ombre)
		if ici.distance_to(but) < 0.06:
			return true
		var chemin := _nav.trouver(ici, but)
		if chemin.is_empty():
			_dire("pas de chemin de %s à %s" % [ici.snapped(Vector2.ONE * 0.01), but])
			return false
		await _hesiter()
		for k in range(2, chemin.size(), 3):
			await _aller(chemin[k].x, chemin[k].y, 40)
			if _ombre.is_dead or _ombre.is_in_action():
				break
		if not _ombre.is_dead:
			_vise_juste = true
			await _aller(but.x, but.y, 60)
			_vise_juste = false
	return _carte(_ombre).distance_to(but) < 0.12


func _hesiter(part := 1.0) -> void:
	if maladresse > 0.0:
		await _frames(int(alea.randf_range(5.0, 45.0) * maladresse * part))


## Comme la base, mais moufles vise à côté et s'arrête parfois en route.
func _aller(x: float, y: float, images := 200) -> void:
	if maladresse > 0.0 and not _vise_juste:
		x += alea.randfn(0.0, 0.04) * maladresse
		y += alea.randfn(0.0, 0.04) * maladresse
		if alea.randf() < 0.05 * maladresse:
			await _frames(alea.randi_range(8, 35))
	await super(x, y, images)


func _lacher_tout() -> void:
	_relacher()
	for a in [&"etirer", &"jump", &"grab", &"interact", &"transform", &"reset_room"]:
		Input.action_release(a)


func _dire(quoi: String) -> void:
	if bavard:
		print("      %4d s  %s" % [Time.get_ticks_msec() / 1000, quoi])
