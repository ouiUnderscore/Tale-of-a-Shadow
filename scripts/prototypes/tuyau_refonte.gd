extends "res://scripts/levels/descente.gd"
## Le tuyau de la maison refaite : la descente en vue subjective, d'une bonde
## à un robinet, sans chargement visible. La pièce d'arrivée se charge pendant
## qu'on rampe ; au flash blanc de la sortie on bascule sur elle, et le blanc
## ne se lève que quand elle a dessiné ses premières images. Elle nous
## fait alors jaillir de son robinet (robinet.gd).
## Pour n'importe quelle bonde : Tuyau.partir(arbre, scène, son nœud d'entrée).

const SCENE := "res://scenes/prototypes/tuyau_refonte.tscn"

static var suivante := "res://scenes/prototypes/cuisine_refonte.tscn"
static var par: StringName = &"Entree_Bonde"
## On en sort à l'instant : la pièce d'arrivée joue son robinet (`sortie()`).
static var _sort := false


## Vrai une seule fois par passage : R recommence la pièce sans le robinet.
static func sortie() -> bool:
	var s := _sort
	_sort = false
	return s


static func partir(arbre: SceneTree, scene: String, entree: StringName) -> void:
	suivante = scene
	par = entree
	Monde.passer(arbre.current_scene.scene_file_path, SCENE, &"", arbre)


## Le blanc de la sortie, posé à la racine : il survit au changement de pièce.
class Eclat extends CanvasLayer:
	const IMAGES := 4
	var _images := 0
	var _part := false
	var _blanc := ColorRect.new()

	func _init() -> void:
		name = "EclatTuyau"
		layer = 60
		_blanc.color = Color(1.0, 0.93, 0.8)  # celui de vision_flaque.gdshader
		_blanc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_blanc.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_blanc)

	## La nouvelle pièce est là : on compte ses premières images.
	func lever() -> void:
		_part = true

	func _process(_delta: float) -> void:
		if not _part:
			return
		_images += 1
		if _images == IMAGES:
			var t := create_tween()
			t.tween_property(_blanc, "color:a", 0.0, 0.45)
			t.tween_callback(queue_free)


func _ready() -> void:
	super()
	ResourceLoader.load_threaded_request(suivante)
	# Du noir de la bonde aux parois du tuyau.
	var calque := CanvasLayer.new()
	calque.layer = 5
	var noir := ColorRect.new()
	noir.color = Color.BLACK
	noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(noir)
	add_child(calque)
	var t := create_tween()
	t.tween_property(noir, "color:a", 0.0, 0.6)
	t.tween_callback(calque.queue_free)


func _finir() -> void:
	var arbre := get_tree()
	var eclat := Eclat.new()
	arbre.root.add_child(eclat)
	while ResourceLoader.load_threaded_get_status(suivante) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await arbre.process_frame
	var piece := ResourceLoader.load_threaded_get(suivante) as PackedScene
	Monde.passer(SCENE, suivante, par)
	_sort = true
	eclat.lever()
	arbre.change_scene_to_packed(piece)
