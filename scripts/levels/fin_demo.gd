class_name FinDemo
extends Node
## Fin de la démo, sous le portillon du jardin (la forêt n'est pas encore
## faite). Zéro texte, deux plans :
## 1. l'ombre est passée. À la lisière, son corps est là, debout, en poussière,
##    comme derrière la vitre de la porte. Il se défait et file entre les arbres,
##    vers l'œil de la tempête ; on le suit des yeux, l'œil brille ; noir. (Sans
##    `corps`, la caméra quitte le cadrage du jeu et lève les yeux.)
## 2. le dernier plan (prévu dans docs/maison_tutoriel.md) : l'œil de la
##    tempête, de face, qui se rapproche lentement ; l'orage s'éloigne, noir,
##    puis la démo repart du début (la chambre).
##
## Lancé par test_level.gd quand une sortie mène à une pièce qui n'existe pas
## encore, dans le monde continu.

signal fini

## Plan 1 : le corps tient debout, puis il file jusqu'à l'œil.
@export var duree_corps := 4.6
@export var duree_vol := 4.3
## Où la caméra se pose, depuis la flaque : bas, juste derrière elle.
@export var recul_corps := 0.95
@export var hauteur_corps := 0.34
## Dans le noir, la flaque se retrouve à cette distance du corps, côté portillon :
## la même image, où que le joueur soit sorti.
@export var face_au_corps := Vector3(-0.65, 0.02, 1.8)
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

## Les pieds du corps, dans le monde (INF : pas de corps).
var corps := Vector3.INF
var camera: Camera3D
## 1 ou 2 : le plan en cours (0 avant de commencer).
var plan := 0
var _noir: ColorRect
var _pos_depart: Vector3
var _pos_fin: Vector3
var _vise_depart: Vector3
var _oeil: Vector3
var _ombre: Node3D
var _silhouette: Array[GPUParticles3D] = []
var _trainee: GPUParticles3D
var _bras: Array[BrasEncre] = []
var _fov_depart: float


func _init() -> void:
	name = "FinDemo"
	scene_retour = ProjectSettings.get_setting("application/run/main_scene", "")


## `oeil` : l'œil de la tempête, sur le ciel.
func jouer(oeil: Vector3, ombre: Node3D = null) -> void:
	_oeil = oeil
	_ombre = ombre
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
	Son.musique(&"fin", 0.0, 4.0)
	var t := create_tween()
	if corps != Vector3.INF and _ombre:
		t.tween_property(_noir, "color:a", 1.0, 0.25)
		t.tween_callback(_poser_corps)
		t.tween_interval(0.35)      # la poussière prend forme dans le noir
		t.tween_property(_noir, "color:a", 0.0, 0.6)
		t.tween_interval(duree_corps - 0.6)
		t.tween_callback(_defaire)
		t.tween_method(_suivre, 0.0, 1.0, duree_vol)
		t.parallel().tween_property(_noir, "color:a", 1.0, duree_coupe * 0.5).set_delay(duree_vol - duree_coupe * 0.5)
	else:
		t.tween_method(_regarder, 0.0, 1.0, duree_regard)
		t.parallel().tween_property(_noir, "color:a", 1.0, duree_coupe * 0.5).set_delay(duree_regard - duree_coupe * 0.5)
	t.tween_callback(_plan_oeil)
	t.tween_property(_noir, "color:a", 0.0, duree_coupe * 0.5)
	t.parallel().tween_method(_approcher, 0.0, 1.0, duree_oeil)
	# L'orage s'éloigne pendant que l'image s'éteint.
	t.parallel().tween_callback(func():
		Son.ambiance(&"", 0.0, duree_fondu + noir_tenu)
		Son.musique(&"", 0.0, duree_fondu + noir_tenu)).set_delay(duree_oeil - duree_fondu)
	t.parallel().tween_property(_noir, "color:a", 1.0, duree_fondu).set_trans(Tween.TRANS_SINE).set_delay(duree_oeil - duree_fondu)
	t.tween_interval(noir_tenu)
	t.tween_callback(_terminer)


## La flaque au premier plan, son corps à la lisière. Un enfant.
func _poser_corps() -> void:
	var ici := corps + face_au_corps
	# On passe le portillon en s'étirant : sans ça, sa tête reste dans la flaque.
	if _ombre is ShadowController:
		(_ombre as ShadowController).reformer()
	_ombre.placer(ici, Vector3(corps.x, ici.y, corps.z))
	var p := EssaiPorte.poussiere(Vector3.ONE, 3000)
	_silhouette_enfant(p.process_material as ParticleProcessMaterial)
	p.preprocess = 1.8
	p.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	add_child(p)
	p.global_position = corps
	p.look_at(p.global_position + (ici - corps) * Vector3(1, 0, 1), Vector3.UP)
	p.emitting = true
	_silhouette.append(p)
	var vers := (corps - ici) * Vector3(1, 0, 1)
	_pos_depart = ici - vers.normalized() * recul_corps + Vector3.UP * hauteur_corps
	# Un peu de côté : la flaque ne cache pas le corps.
	_pos_depart += vers.normalized().cross(Vector3.UP) * -0.35
	_pos_fin = _pos_depart + Vector3.UP * 0.25
	_vise_depart = corps + Vector3.UP * 0.4
	_fov_depart = 50.0
	camera.near = 0.02
	_suivre(0.0)
	_tendre_les_bras()


## Il est là, à trois pas : elle lève la tête et tend les deux bras.
func _tendre_les_bras() -> void:
	var elle := _ombre as ShadowController
	if elle == null:
		return
	var ici := elle.global_position
	for nom in ["Halo", "Silhouette"]:      # de près, une assiette
		(elle.get_node(nom) as VisualInstance3D).layers = 0
	var poitrine := corps + Vector3.UP * 0.7
	elle.humeur.montrer(&"elan", 60.0, poitrine, true)
	await get_tree().create_timer(1.6).timeout
	var vers := ((corps - ici) * Vector3(1, 0, 1)).normalized()
	var cote := vers.cross(Vector3.UP)
	for c: float in [-1.0, 1.0]:
		var b := BrasEncre.tendre(self, elle, c, ici + vers * 0.3 + cote * (0.17 if c > 0.0 else -0.13) + Vector3.UP * 0.2)
		b.gros = Vector2(0.017, 0.009)
		b.paume = 1.0
		# Bien droits, écartés : on les voit des deux côtés de sa tête.
		var droit := (b.cible - b.depart()).normalized()
		b.part_vers = droit * 0.5 + cote * c * 0.4 - Vector3.UP * 0.04
		b.arrivee = -droit * 0.8
		b.aller(1.0, 1.0 + 0.15 * c)
		_bras.append(b)


## Il s'en va : les mains le suivent un instant, trop tard, puis retombent.
func _baisser_les_bras() -> void:
	var elle := _ombre as ShadowController
	if elle == null:
		return
	var ici := elle.global_position
	var vers := ((corps - ici) * Vector3(1, 0, 1)).normalized()
	var cote := vers.cross(Vector3.UP)
	for b in _bras:
		var t := b.create_tween()
		t.tween_property(b, "cible", b.cible + vers * 0.14 + Vector3.UP * 0.12 - cote * b.cote * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.2)
		t.tween_property(b, "cible", ici + vers * 0.2 + cote * b.cote * 0.12, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.5).timeout
	elle.humeur.montrer(&"triste", 60.0, _oeil, true)


## Les grains naissent dans la forme d'un enfant debout, les bras le long du
## corps : [milieu bas, milieu haut, rayon bas, rayon haut, part des grains].
func _silhouette_enfant(pm: ParticleProcessMaterial) -> void:
	var formes := [
		[Vector3(0, 1.04, 0), Vector3(0, 1.11, 0), 0.09, 0.115, 0.22],      # la tête
		[Vector3(0, 0.5, 0), Vector3(0, 0.82, 0), 0.1, 0.13, 0.3],          # le buste
		[Vector3(0, 0.82, 0), Vector3(0, 0.96, 0), 0.145, 0.045, 0.09],     # les épaules, le cou
		[Vector3(-0.2, 0.5, 0), Vector3(-0.145, 0.83, 0), 0.028, 0.042, 0.085],
		[Vector3(0.2, 0.5, 0), Vector3(0.145, 0.83, 0), 0.028, 0.042, 0.085],
		[Vector3(-0.075, 0.03, 0), Vector3(-0.06, 0.55, 0), 0.04, 0.06, 0.11],
		[Vector3(0.075, 0.03, 0), Vector3(0.06, 0.55, 0), 0.04, 0.06, 0.11]]
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 5
	var image := Image.create(64, 32, false, Image.FORMAT_RGBF)
	for i in 64 * 32:
		var tirage := hasard.randf()
		var f: Array = formes[-1]
		for g in formes:
			tirage -= g[4]
			if tirage <= 0.0:
				f = g
				break
		var h := hasard.randf()
		# Racine : réparti sur toute la largeur, pas ramassé au milieu.
		var r := lerpf(f[2], f[3], h) * sqrt(hasard.randf())
		var a := hasard.randf() * TAU
		var ou: Vector3 = (f[0] as Vector3).lerp(f[1], h) + Vector3(cos(a) * r, sin(a) * r * (1.0 if f == formes[0] else 0.25), 0.0)
		ou += Vector3(hasard.randfn(0.0, 0.012), hasard.randfn(0.0, 0.012), 0.0)      # un bord flou
		image.set_pixel(i % 64, i / 64, Color(ou.x, ou.y, ou.z))
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
	pm.emission_point_texture = ImageTexture.create_from_image(image)
	pm.emission_point_count = 64 * 32
	pm.scale_min = 0.3
	pm.scale_max = 0.85
	pm.initial_velocity_max = 0.02


## Il se défait : ce qui restait debout s'éteint, une traînée part vers l'œil.
func _defaire() -> void:
	for p in _silhouette:
		p.emitting = false
		(p.process_material as ParticleProcessMaterial).gravity = (_oeil - corps).normalized() * 1.6
	_trainee = EssaiPorte.poussiere(Vector3(0.16, 0.3, 0.12), 2600)
	_trainee.local_coords = false
	_trainee.lifetime = 1.3
	_trainee.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	add_child(_trainee)
	_trainee.global_position = corps + Vector3.UP * 0.8
	_trainee.emitting = true
	Son.jouer(&"disparition", corps, -8.0, 0.0)
	_baisser_les_bras()


## Le vol (0 : le corps, 1 : dans l'œil) ; le regard suit.
func _suivre(k: float) -> void:
	var depart := corps + Vector3.UP * 0.8
	# Il rase le sol entre les troncs, puis monte.
	var coude := depart.lerp(_oeil, 0.35)
	coude.y = depart.y + 0.7
	var e := k * k * (1.6 - 0.6 * k)
	var ou := depart.lerp(coude, e).lerp(coude.lerp(_oeil, e), e)
	if _trainee:
		_trainee.global_position = ou
		# Loin, des grains plus gros : on les perdrait.
		var m := _trainee.process_material as ParticleProcessMaterial
		m.scale_min = lerpf(0.6, 3.0, e)
		m.scale_max = lerpf(1.8, 7.0, e)
	# Il est parti : on reste un instant avec elle, puis on le suit.
	var regard := smoothstep(0.2, 1.0, k)
	camera.global_position = _pos_depart.lerp(_pos_fin, regard)
	camera.look_at(_vise_depart.lerp(ou if k < 1.0 else _oeil, smoothstep(0.24, 0.62, k)), Vector3.UP)
	camera.fov = _fov_depart
	_exalter(smoothstep(0.6, 1.0, k))


func _exalter(x: float) -> void:
	for piece in get_parent().find_children("*", "Node3D", false, false):
		if piece.has_method(&"exalter_oeil"):
			piece.call(&"exalter_oeil", x)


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
	_exalter(0.0)
	if _trainee:
		_trainee.visible = false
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
	# La démo repart de zéro : la chambre, le menu, aucun pouvoir.
	Monde.reinitialiser()
	MenuTitre.demander()
	get_tree().change_scene_to_file(scene_retour)
