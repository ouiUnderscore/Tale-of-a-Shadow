class_name EcranPassage
extends CanvasLayer
## Le chargement d'une pièce (27/12) : l'écran est noir, puis l'ombre, en encre molle,
## saute sur place pendant que la pièce se prépare à côté (chargement en parallèle : rien
## ne se fige). Quand tout est prêt, elle ferme les yeux et redevient flaque : l'image
## peut s'arrêter le temps d'installer la pièce, ça ne se voit pas. Puis l'encre s'ouvre.
##
##     EcranPassage.aller(get_tree(), "res://scenes/levels/jardin.tscn")
##
## Une pièce vite chargée (le tuyau) ne la montre pas : on reste dans le noir. Le tuyau
## a son propre passage vers la cuisine, l'éclat blanc du robinet (tuyau_refonte.gd).

## Avant ce délai (s), on reste dans le noir ; une fois là, elle reste au moins MONTREE.
const DELAI := 0.2
const MONTREE := 1.3
## Images de la nouvelle pièce qu'on laisse passer derrière l'encre : les premières
## saccadent, la carte graphique prépare ses matières.
const IMAGES := 4
## Un saut (s), sa hauteur (en tailles d'elle), et sa taille au début et à la fin.
const SAUT := 0.52
const PAUSE := 0.62
const HAUTEUR := 1.15
const TAILLE := Vector2(0.12, 0.175)

## Sans fenêtre (les tests), on change de pièce tout de suite, sauf si on le demande.
static var toujours := false

var scene := ""
## Elle est à l'écran.
var montree := false

var _niveau: Script
var _mat := ShaderMaterial.new()
var _temps := 0.0
var _chemin := 0.0
var _taille := TAILLE.x
var _phase := 0.0
var _etire := 1.0
var _ressort := 0.0
var _saute := false
var _au_sol := true
var _plat := 1.0
var _clin := 1.4


static func aller(arbre: SceneTree, vers: String) -> void:
	if DisplayServer.get_name() == "headless" and not toujours:
		arbre.change_scene_to_file(vers)
		return
	var e := EcranPassage.new()
	e.scene = vers
	arbre.root.add_child(e)


## Une pièce arrive derrière l'encre : elle n'a pas à s'ouvrir elle-même du noir.
static func en_cours(arbre: SceneTree) -> bool:
	var e := arbre.root.get_node_or_null(^"EcranPassage") as EcranPassage
	return e != null and e.montree


func _init() -> void:
	name = "EcranPassage"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_mat.shader = preload("res://shaders/passage.gdshader")
	var fond := ColorRect.new()
	fond.material = _mat
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fond)
	_charger()


## Rien ne répond pendant ce temps : ni le menu de pause, ni « recommencer ».
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _charger() -> void:
	var arbre := get_tree()
	var racine := arbre.root
	# La pièce qu'on quitte ne se voit plus : la carte graphique se repose.
	racine.disable_3d = true
	var depuis := Time.get_ticks_msec()
	var ecoule := func() -> float: return (Time.get_ticks_msec() - depuis) / 1000.0
	var avance: Array = [0.0]
	# Le niveau et le menu de pause se réclament l'un l'autre : chargés à côté pour la
	# première fois, l'un des deux manque. Ici, d'abord (tout de suite s'ils sont déjà là).
	_niveau = load("res://scripts/levels/test_level.gd")
	var ok := ResourceLoader.load_threaded_request(scene) == OK
	while ok and ResourceLoader.load_threaded_get_status(scene, avance) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_chemin = avance[0]
		if not montree and ecoule.call() > DELAI:
			_paraitre()
		await arbre.process_frame
	_chemin = 1.0
	if montree:
		while ecoule.call() < DELAI + MONTREE or not _au_sol:
			await arbre.process_frame
		await _se_coucher()
	var piece := ResourceLoader.load_threaded_get(scene) as PackedScene if ok else null
	racine.disable_3d = false
	var avant := arbre.current_scene
	if piece:
		arbre.change_scene_to_packed(piece)
	else:
		arbre.change_scene_to_file(scene)
	while arbre.current_scene == null or arbre.current_scene == avant:
		await arbre.process_frame
	if not montree:
		queue_free()      # la pièce s'ouvre elle-même du noir
		return
	for i in IMAGES:
		await arbre.process_frame
	var t := create_tween()
	t.tween_method(func(x: float): _mat.set_shader_parameter(&"ouvre", x), 0.001, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	queue_free()


## Elle sort de sa flaque.
func _paraitre() -> void:
	montree = true
	var t := create_tween()
	t.tween_method(func(x: float): _mat.set_shader_parameter(&"vue", x), 0.0, 1.0, 0.25)
	t.parallel().tween_property(self, "_plat", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): _saute = true)


## Les yeux fermés, à plat : l'image peut se figer.
func _se_coucher() -> void:
	_saute = false
	_clin = -1.0
	var t := create_tween()
	t.tween_property(self, "_plat", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	await get_tree().process_frame


func _process(delta: float) -> void:
	# Une image qui traîne ne la fait pas sauter d'un coup.
	var d := minf(delta, 0.05)
	_temps += d
	_taille = lerpf(_taille, lerpf(TAILLE.x, TAILLE.y, _chemin), 1.0 - exp(-3.0 * d))
	# Elle se tasse, saute, s'étire, s'écrase en arrivant, et tremblote.
	var haut := 0.0
	var vite := 0.0
	var voulu := 1.0
	if _saute or not _au_sol:
		_phase += d
		if _phase < PAUSE:
			voulu = 1.0 if _phase < PAUSE - 0.2 else 0.66
		else:
			var u := (_phase - PAUSE) / SAUT
			if _au_sol:
				_au_sol = false
				_ressort = 5.5
			haut = 4.0 * u * (1.0 - u) * HAUTEUR
			vite = 1.0 - 2.0 * u
			voulu = 1.0 + 0.28 * absf(vite)
			if u >= 1.0:
				haut = 0.0
				_au_sol = true
				_phase = 0.0
				_ressort = -7.5
	_ressort += ((voulu - _etire) * 320.0 - _ressort * 15.0) * d
	_etire = clampf(_etire + _ressort * d, 0.5, 1.6)
	# Elle cligne des yeux, et regarde autour d'elle.
	_clin = _clin - d if _clin > -0.5 else _clin
	if _clin < -0.12 and _clin > -0.5:
		_clin = randf_range(1.2, 2.6)
	var ouverts := 1.0 if _clin > 0.0 else 0.0
	var regard := Vector2(sin(_temps * 1.3) * smoothstep(0.2, 0.8, absf(sin(_temps * 0.65))), 0.5 * vite)
	var w := get_viewport().get_visible_rect().size
	for x: Array in [[&"aspect", w.x / maxf(w.y, 1.0)], [&"temps", _temps], [&"taille", _taille], [&"haut", haut], [&"etire", _etire],
			[&"plat", _plat], [&"oreilles", clampf(vite, -0.5, 1.0)], [&"yeux", ouverts], [&"regard", regard]]:
		_mat.set_shader_parameter(x[0], x[1])
