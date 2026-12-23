class_name FinDemo
extends Node
## Fin de la démo, sous le portillon du jardin (la forêt n'est pas encore
## faite). Zéro texte, deux plans :
## 1. l'ombre est passée ; la caméra quitte le cadrage du jeu, monte un peu
##    et lève les yeux vers la forêt : l'œil de la tempête luit entre les
##    arbres ; noir ;
## 2. le dernier plan (prévu dans docs/maison_tutoriel.md) : l'œil de la
##    tempête, de face, qui se rapproche lentement ; l'orage s'éloigne, noir,
##    puis la démo repart du début (la chambre).
##
## Lancé par test_level.gd quand une sortie mène à une pièce qui n'existe pas
## encore, dans le monde continu.

signal fini

## Plan 1 : durée du regard vers la forêt, montée de la caméra.
@export var duree_regard := 4.5
@export var hausse_regard := 1.2
## Plan 1 : on vise un peu sous l'œil, pour ne pas voir le haut du ciel.
@export var sous_oeil_regard := 2.0
## Noir entre les deux plans.
@export var duree_coupe := 1.2
## Plan 2 : durée, distance à l'œil au début et à la fin, champ de vision.
@export var duree_oeil := 7.0
@export var recul_oeil := Vector2(17.0, 12.0)
@export var fov_oeil := Vector2(34.0, 28.0)
## Plan 2 : l'image ne montre que ce qui est à moins de cette distance du
## ciel : la lisière, plus près, n'est pas dessinée (ses cimes coupées
## flotteraient devant l'œil).
@export var profondeur_visible := 3.0
## Fondu au noir final, puis noir tenu avant de repartir.
@export var duree_fondu := 2.5
## Tenu longtemps : la démo est finie, ce n'est pas une coupure (audit du
## 22/12 : le retour au prologue faisait croire à un bug).
@export var noir_tenu := 4.5
## Scène où repart la démo ("" : rester sur le noir, pour les tests).
@export_file("*.tscn") var scene_retour := ""

var camera: Camera3D
## 1 ou 2 : le plan en cours (0 avant de commencer).
var plan := 0
var _noir: ColorRect
var _pos_depart: Vector3
var _pos_fin: Vector3
var _vise_depart: Vector3
var _oeil: Vector3
var _fov_depart: float


func _init() -> void:
	name = "FinDemo"
	scene_retour = ProjectSettings.get_setting("application/run/main_scene", "")


## `oeil` : l'œil de la tempête, sur le ciel.
func jouer(oeil: Vector3) -> void:
	_oeil = oeil
	var depart := get_viewport().get_camera_3d()
	# Les zones de caméra du niveau ne reprennent plus la main.
	for zone in get_parent().find_children("*", "CameraZone", true, false):
		zone.process_mode = Node.PROCESS_MODE_DISABLED
	camera = Camera3D.new()
	camera.name = "CameraFin"
	add_child(camera)
	_vise_depart = oeil
	if depart:
		camera.global_transform = depart.global_transform
		camera.fov = depart.fov
		camera.near = depart.near
		camera.far = maxf(depart.far, 200.0)
		_vise_depart = depart.global_position - depart.global_basis.z * 10.0
	camera.make_current()
	_pos_depart = camera.global_position
	_pos_fin = _pos_depart + Vector3.UP * hausse_regard
	_fov_depart = camera.fov

	var calque := CanvasLayer.new()
	calque.layer = 50
	_noir = ColorRect.new()
	_noir.color = Color(0, 0, 0, 0)
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(_noir)
	add_child(calque)

	plan = 1
	var t := create_tween()
	t.tween_method(_regarder, 0.0, 1.0, duree_regard)
	t.parallel().tween_property(_noir, "color:a", 1.0, duree_coupe * 0.5).set_delay(duree_regard - duree_coupe * 0.5)
	t.tween_callback(_plan_oeil)
	t.tween_property(_noir, "color:a", 0.0, duree_coupe * 0.5)
	t.parallel().tween_method(_approcher, 0.0, 1.0, duree_oeil)
	# L'orage s'éloigne pendant que l'image s'éteint.
	t.parallel().tween_callback(func(): Son.ambiance(&"", 0.0, duree_fondu + noir_tenu)).set_delay(duree_oeil - duree_fondu)
	t.parallel().tween_property(_noir, "color:a", 1.0, duree_fondu).set_trans(Tween.TRANS_SINE).set_delay(duree_oeil - duree_fondu)
	t.tween_interval(noir_tenu)
	t.tween_callback(_terminer)


## Plan 1 (0 : le cadrage du jeu, 1 : les yeux levés vers la forêt).
func _regarder(k: float) -> void:
	var e := smoothstep(0.0, 1.0, k)
	camera.global_position = _pos_depart.lerp(_pos_fin, e)
	var vise := _vise_depart.lerp(_oeil + Vector3.DOWN * sous_oeil_regard, e)
	if not camera.global_position.is_equal_approx(vise):
		camera.look_at(vise, Vector3.UP)
	camera.fov = lerpf(_fov_depart, fov_oeil.x, e)


## Coupe, dans le noir : le plan 2 commence.
func _plan_oeil() -> void:
	plan = 2
	_approcher(0.0)
	# Le point d'orgue : un coup de tonnerre sur l'œil, puis l'orage s'éloigne
	# et le silence tient pendant le noir.
	Son.jouer(&"tonnerre", null, 0.0, 0.0)


## Plan 2 (0 : l'œil de loin, 1 : plus proche). Face au ciel : de biais, on
## en verrait le bord.
func _approcher(k: float) -> void:
	var e := smoothstep(0.0, 1.0, k)
	var recul := lerpf(recul_oeil.x, recul_oeil.y, e)
	camera.global_position = _oeil + Vector3(0.0, 0.0, recul)
	camera.look_at(_oeil, Vector3.UP)
	camera.fov = lerpf(fov_oeil.x, fov_oeil.y, e)
	camera.near = maxf(recul - profondeur_visible, 0.05)


func _terminer() -> void:
	fini.emit()
	if scene_retour == "":
		return
	# La démo repart de zéro : la chambre, son intro, aucun pouvoir.
	Monde.reinitialiser()
	get_tree().change_scene_to_file(scene_retour)
