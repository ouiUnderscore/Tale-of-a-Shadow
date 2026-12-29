class_name EcranPassage
extends CanvasLayer
## Le chargement d'une pièce (27/12) : l'écran est noir, puis l'ombre, en encre molle, joue
## un petit numéro pendant que la pièce se prépare à côté (chargement en parallèle : rien ne
## se fige). Une jauge d'encre, en bas, montre où ça en est. Quand tout est prêt, elle enfle
## jusqu'à remplir l'écran, il ne reste que ses yeux : l'image peut s'arrêter le temps
## d'installer la pièce, ça ne se voit pas. Puis l'encre s'ouvre.
##
## Quatre numéros (scripts/ui/passages/), tirés au hasard, jamais deux fois le même de suite.
##
##     EcranPassage.aller(get_tree(), "res://scenes/levels/jardin.tscn")
##
## Au lancement du jeu, c'est l'ouverture qui joue à la place d'un numéro (Ouverture) :
## les logos et nos noms, sans jauge, et une touche passe à la suite.
##
## Une pièce vite chargée (le tuyau) ne la montre pas : on reste dans le noir. Le tuyau
## a son propre passage vers la cuisine, l'éclat blanc du robinet (tuyau_refonte.gd).

## Avant ce délai (s), on reste dans le noir ; une fois là, elle reste au moins MONTREE.
const DELAI := 0.2
const MONTREE := 1.3
## Images de la nouvelle pièce qu'on laisse passer derrière l'encre : les premières
## saccadent, la carte graphique prépare ses matières.
const IMAGES := 4
## L'encre se calcule sur une image d'au plus cette hauteur, agrandie ensuite : le même
## travail pour la carte graphique, quel que soit l'écran.
const HAUTEUR := 720
const NUMEROS: Array[GDScript] = [
	preload("res://scripts/ui/passages/vitre.gd"),
	preload("res://scripts/ui/passages/paille.gd"),
	preload("res://scripts/ui/passages/deguisements.gd"),
	preload("res://scripts/ui/passages/eternuement.gd"),
]

## Sans fenêtre (les tests), on change de pièce tout de suite, sauf si on le demande.
static var toujours := false

var scene := ""
## Elle est à l'écran.
var montree := false

## Un EncreMolle, ou l'Ouverture.
var numero: Control

static var _sac: Array[int] = []
static var _dernier := -1

var _ouverture: GDScript
var _niveau: Script
var _noir := ColorRect.new()
var _vue: SubViewport
var _images_max := 0
## Ce qui est chargé, et ce que la jauge en montre (elle avance sans à-coups).
var _chemin := 0.0
var _montre := 0.0


static func aller(arbre: SceneTree, vers: String, ouverture: GDScript = null) -> void:
	if DisplayServer.get_name() == "headless" and not toujours:
		arbre.change_scene_to_file(vers)
		return
	var e := EcranPassage.new()
	e.scene = vers
	e._ouverture = ouverture
	arbre.root.add_child(e)


## Le numéro suivant : les quatre passent avant qu'un seul revienne.
static func tirer() -> int:
	if _sac.is_empty():
		_sac.assign(range(NUMEROS.size()))
		_sac.shuffle()
		if _sac.back() == _dernier:
			_sac.push_front(_sac.pop_back())
	_dernier = _sac.pop_back()
	return _dernier


## Une pièce arrive derrière l'encre : elle n'a pas à s'ouvrir elle-même du noir.
static func en_cours(arbre: SceneTree) -> bool:
	var e := arbre.root.get_node_or_null(^"EcranPassage") as EcranPassage
	return e != null and e.montree


func _init() -> void:
	name = "EcranPassage"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_noir.color = Color.BLACK
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_noir)
	_charger()


func _exit_tree() -> void:
	Engine.max_fps = _images_max
	GraphicsConfig.limiter()      # au lancement, les réglages arrivent pendant cet écran


## Rien ne répond pendant ce temps : ni le menu de pause, ni « recommencer ». Dans
## l'ouverture, une touche passe à la carte suivante.
func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var touche := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if touche and event.is_pressed() and not event.is_echo() and numero is Ouverture:
		(numero as Ouverture).passer()


func _charger() -> void:
	var arbre := get_tree()
	var racine := arbre.root
	# La pièce qu'on quitte ne se voit plus : la carte graphique se repose.
	racine.disable_3d = true
	_images_max = Engine.max_fps
	Engine.max_fps = 60 if _images_max <= 0 else mini(_images_max, 60)
	var depuis := Time.get_ticks_msec()
	var ecoule := func() -> float: return (Time.get_ticks_msec() - depuis) / 1000.0
	var avance: Array = [0.0]
	# Le niveau et le menu de pause se réclament l'un l'autre : chargés à côté pour la
	# première fois, l'un des deux manque. Ici, d'abord (tout de suite s'ils sont déjà là).
	_niveau = load("res://scripts/levels/test_level.gd")
	if _ouverture:
		_paraitre()
	var ok := ResourceLoader.load_threaded_request(scene) == OK
	while ok and ResourceLoader.load_threaded_get_status(scene, avance) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_chemin = avance[0]
		if not montree and ecoule.call() > DELAI:
			_paraitre()
		await arbre.process_frame
	_chemin = 1.0
	if montree:
		while ecoule.call() < DELAI + MONTREE or _montre < 1.0 or not numero.peut_finir():
			await arbre.process_frame
		await _remplir()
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
	_noir.hide()
	var t := create_tween()
	t.tween_method(func(x: float): numero.regler(&"ouvre", x), 0.001, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	queue_free()


## Elle entre en scène, dans son image à elle.
func _paraitre() -> void:
	montree = true
	if _ouverture:
		numero = _ouverture.new()
		add_child(numero)
		return
	numero = NUMEROS[tirer()].new()
	_vue = SubViewport.new()
	_vue.disable_3d = true
	_vue.transparent_bg = true
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vue.add_child(numero)
	add_child(_vue)
	var ecran := TextureRect.new()
	ecran.texture = _vue.get_texture()
	ecran.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	ecran.material = mat
	add_child(ecran)
	get_viewport().size_changed.connect(_tailler)
	_tailler()
	numero.regler(&"vue", 0.0)
	create_tween().tween_method(func(x: float): numero.regler(&"vue", x), 0.0, 1.0, 0.25)


func _tailler() -> void:
	var w := Vector2(get_window().size)
	_vue.size = Vector2i(w * minf(1.0, HAUTEUR / maxf(w.y, 1.0))).max(Vector2i(16, 16))


## L'encre remplit l'écran : l'image peut se figer.
func _remplir() -> void:
	var t := create_tween()
	t.tween_property(numero, "plein", 1.0, 0.5)
	await t.finished
	for i in 2:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if numero == null:
		return
	_montre = move_toward(_montre, _chemin, minf(delta, 0.05) * 1.1)
	numero.avance = _montre
