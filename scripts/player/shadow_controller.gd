class_name ShadowController
extends CharacterBody3D
## Déplacement de base de l'ombre (tache d'encre).
##
## - Les directions sont relatives à la caméra active : avec des plans fixes
##   (inspiration Resident Evil 1996), "haut" s'éloigne toujours de la caméra.
## - Quand la caméra change pendant qu'on tient une direction, on garde
##   l'ancienne référence jusqu'à ce que le joueur relâche le stick/les touches,
##   pour éviter que l'ombre fasse demi-tour à chaque changement de plan.
## - Deux formes :
##     FLAT  : flaque d'encre ; se déplace, saute (en goutte), active (E).
##     HUMAN : esprit d'encre humanoïde, plus grand ; saute plus haut, sprinte,
##             déplace les objets (A).
##   On se transforme avec la touche F, SEULEMENT si la pièce n'a aucune source
##   de lumière active (demande de Kévin). Si une lumière s'allume ou si l'ombre
##   est éclairée, elle redevient flaque aussitôt.
## - Encre (GDD) : dans la lumière, la tache rétrécit jusqu'à sa taille minimale
##   en `light_death_time` secondes, puis disparaît (signal `died`, game over).
##   Dans le noir, elle reprend sa taille en `regen_time` secondes.

signal form_changed(new_form: Form)
## Émis quand une demande de transformation est refusée (raison lisible).
signal transform_refused(reason: String)
## Émis quand l'ombre a entièrement fondu dans la lumière.
signal died
## Émis à chaque variation de l'encre (0 = disparue, 1 = taille normale).
signal ink_changed(ink: float)
## Émis quand l'élément interactif le plus proche change (null = aucun).
signal focus_changed(interactable: Interactable)
## Émis à l'atterrissage après un saut ou une chute (force 0..1).
signal landed(strength: float)
## Émis quand l'ombre entre dans un hôte ou en sort (null).
signal possession_changed(host: PossessableHost)

enum Form { FLAT, HUMAN }

@export_group("Déplacement")
## Vitesse max au sol, en m/s, forme plate.
@export var flat_speed: float = 3.5
## Vitesse max au sol, en m/s, forme humaine.
@export var human_speed: float = 2.8
## Accélération en m/s² (temps de montée ≈ vitesse / accélération).
@export var acceleration: float = 18.0
## Décélération quand il n'y a plus d'entrée, en m/s².
@export var deceleration: float = 22.0
## Vitesse de rotation de la tache vers la direction de marche, en rad/s.
@export var turn_speed: float = 10.0

@export_group("Forme humanoïde")
## Vitesse de sprint (forme humanoïde, touche Maj), en m/s.
@export var sprint_speed: float = 5.5
## Impulsion de saut de la forme humanoïde (plus haut que la flaque).
@export var human_jump_velocity: float = 6.5
## Hauteur de la forme humanoïde (collision), en mètres.
@export var human_height: float = 1.6
## Durée de la transformation, en secondes.
@export var morph_time: float = 0.45

@export_group("Saut")
## Impulsion de saut de la flaque.
@export var jump_velocity: float = 4.5
## Temps de grâce après avoir quitté le sol pendant lequel on peut encore sauter.
@export var coyote_time: float = 0.1
## Un appui sur saut juste avant d'atterrir est mémorisé pendant ce délai.
@export var jump_buffer: float = 0.12

@export_group("Lumière")
## Temps passé dans la lumière avant de disparaître, en secondes.
## Constante de test : à régler ici ou dans l'inspecteur.
@export var light_death_time: float = 1.0
## Temps pour reprendre sa taille normale dans le noir, en secondes.
@export var regen_time: float = 1.0
## Échelle de la tache juste avant le game over. Fixe aussi la taille
## de la boîte du capteur de lumière.
@export_range(0.05, 1.0) var min_scale: float = 0.15:
	set(value):
		min_scale = value
		if is_node_ready():
			_sensor.size = min_scale * BLOB_DIAMETER

@export_group("Possession")
## Durée maximale d'une possession : l'encre se vide en ce temps, en secondes.
@export var possession_time: float = 8.0
## Durée de l'animation d'entrée : l'encre noircit l'ombre de l'hôte, il faut
## rester sur elle jusqu'au bout.
@export var possess_charge_time: float = 0.8
## Hauteur des petites marches (coussin, rebord) que l'ombre gravit seule.
@export var max_step_height: float = 0.3
## Encre restante quand l'ombre est éjectée d'un hôte, encre épuisée.
@export_range(0.05, 1.0) var eject_ink: float = 0.2

@export_group("Interactions")
## Vitesse quand l'ombre pousse ou tire un objet, en m/s.
@export var grab_speed: float = 1.6

## Diamètre de la tache à l'échelle 1 (modèle shadow_blob.glb).
const BLOB_DIAMETER := 1.0
const FLAT_RADIUS := 0.42
const HUMAN_RADIUS := 0.28

var form: Form = Form.FLAT
## Encre restante : 1 = taille normale, 0 = disparue.
var ink: float = 1.0
var is_dead: bool = false
var is_lit: bool = false
## Éléments interactifs les plus proches, par famille d'action (affichés par le HUD).
var focus_activate: Interactable
var focus_move: Interactable
var is_sprinting: bool = false
## Progression de la transformation : 0 = flaque, 1 = humanoïde.
var morph: float = 0.0
## Objet saisi (poussé / tiré), ou null.
var held: Grabbable
## Hôte possédé, ou null. `focus_host` : hôte dont on touche la trace d'ombre.
var possessed: PossessableHost
var focus_host: PossessableHost
## Hôte en cours de noircissement (entrée en possession), ou null.
var possess_target: PossessableHost
var _charge: float = 0.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _input_basis: Basis = Basis.IDENTITY
var _last_camera: Camera3D
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _spawn_transform: Transform3D

@onready var _visual: Node3D = $Visual
@onready var _sensor: LightSensor = $LightSensor
@onready var _interact_area: Area3D = $InteractArea
@onready var _haze: MeshInstance3D = $HeatHaze
@onready var _air_drop: MeshInstance3D = $AirDrop
@onready var _spirit: Node3D = $Spirit
@onready var _absorb: Node3D = $Absorb
@onready var _collision: CollisionShape3D = $Collision

var _flat_height: float
var _morph_tween: Tween

var _ink_material: ShaderMaterial
var _stretch: float = 0.0
var _agitation: float = 0.0
var _gather: float = 0.0
var _splat: float = 0.0
var _air_time: float = 0.0
## Phase de vol : &"ground", &"rise" (montée), &"apex" (sommet), &"fall" (descente).
var air_phase: StringName = &"ground"
var _drop_elongation: float = 0.0
var _drop_up: Vector3 = Vector3.UP


func _ready() -> void:
	_spawn_transform = global_transform
	add_to_group(&"shadow_player")
	# Couche 2 « ombre » : l'ombre heurte le monde (masque 1) mais rien ne
	# se pose sur elle (un hôte ne la prend pas pour une plateforme).
	collision_layer = 1 << 1
	collision_mask = 1
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = Interactable.LAYER
	_sensor.size = min_scale * BLOB_DIAMETER
	_collision.shape = _collision.shape.duplicate()
	_flat_height = (_collision.shape as CylinderShape3D).height
	_setup_ink_material()
	_apply_morph(0.0)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if possessed:
		_physics_possessed(delta)
		return
	_update_light(delta)
	if is_dead:
		return
	_update_focus()
	if form == Form.HUMAN and (is_lit or not is_room_dark()):
		set_form(Form.FLAT)
	if held and form != Form.HUMAN:
		release()
	if Input.is_action_just_pressed(&"transform"):
		toggle_form()
	if focus_activate and Input.is_action_just_pressed(&"interact"):
		focus_activate.interact(self)
	if focus_move and Input.is_action_just_pressed(&"grab"):
		focus_move.interact(self)
	_update_possess_charge(delta)
	if possessed:
		return

	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	_refresh_input_basis(input)

	# Gravité
	if is_on_floor():
		_coyote_left = coyote_time
	else:
		velocity.y -= _gravity * delta
		_coyote_left = maxf(_coyote_left - delta, 0.0)

	# Saut (les deux formes ; plus haut en humanoïde), avec coyote time et buffer.
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_left = jump_buffer
	else:
		_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)
	if _jump_buffer_left > 0.0 and _coyote_left > 0.0 and held == null:
		velocity.y = human_jump_velocity if form == Form.HUMAN else jump_velocity
		_jump_buffer_left = 0.0
		_coyote_left = 0.0

	# Déplacement horizontal relatif à la caméra.
	var direction := _input_basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	direction = direction.normalized() * minf(input.length(), 1.0)

	is_sprinting = form == Form.HUMAN and held == null and Input.is_action_pressed(&"sprint") and direction != Vector3.ZERO
	var target_speed := human_speed if form == Form.HUMAN else flat_speed
	if is_sprinting:
		target_speed = sprint_speed
	if held:
		target_speed = grab_speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate := acceleration if direction != Vector3.ZERO else deceleration
	horizontal = horizontal.move_toward(direction * target_speed, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	_move_held(delta)
	var fall_speed := -velocity.y
	var was_on_floor := is_on_floor()
	var wanted := Vector3(velocity.x, 0.0, velocity.z) * delta
	move_and_slide()
	if was_on_floor and is_on_wall() and wanted.length_squared() > 1e-6:
		_try_step_up(wanted)
	_track_landing(delta, fall_speed)

	# Orienter la tache dans le sens de la marche (lisible même vue de dessus).
	if direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, turn_speed * delta)
	_spirit.rotation.y = _visual.rotation.y


## Retour au début de la pièce (GDD : la mort coûte peu).
func respawn() -> void:
	_drop_possession()
	release()
	set_form(Form.FLAT, true)
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	is_dead = false
	_set_ink(1.0)
	_visual.visible = true


## Taille de la tache selon l'encre restante.
func get_blob_scale() -> float:
	return lerpf(min_scale, 1.0, ink)


func _update_light(delta: float) -> void:
	is_lit = _sensor.is_lit()
	if is_lit:
		_set_ink(ink - delta / maxf(light_death_time, 0.001))
		if ink <= 0.0:
			_die()
	elif ink < 1.0:
		_set_ink(ink + delta / maxf(regen_time, 0.001))


func _set_ink(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if is_equal_approx(value, ink):
		ink = value
		return
	ink = value
	_refresh_visual_scale()
	ink_changed.emit(ink)


func _die() -> void:
	_drop_possession()
	release()
	set_form(Form.FLAT, true)
	is_dead = true
	velocity = Vector3.ZERO
	_visual.visible = false
	died.emit()


func _refresh_input_basis(input: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# On ne change de référence que si la caméra n'a pas changé, ou si le
	# joueur a relâché les commandes.
	if camera != _last_camera and input != Vector2.ZERO and _last_camera != null:
		return
	_last_camera = camera
	var forward := -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		# Caméra parfaitement verticale : on se rabat sur son axe "haut".
		forward = -camera.global_basis.y
		forward.y = 0.0
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	# Colonnes : x = droite, y = haut, z = arrière (convention Godot).
	_input_basis = Basis(right, Vector3.UP, -forward)


## Saisit un objet pour le pousser ou le tirer (forme humaine).
func grab(target: Grabbable) -> void:
	if form != Form.HUMAN or target == null or target.get_body() == null:
		return
	release()
	held = target
	var body := held.get_body()
	add_collision_exception_with(body)
	body.add_collision_exception_with(self)


func release() -> void:
	if held == null:
		return
	var body := held.get_body()
	if is_instance_valid(body):
		remove_collision_exception_with(body)
		body.remove_collision_exception_with(self)
	held = null


## L'objet saisi bouge avec l'ombre. S'il bute contre un obstacle, l'ombre
## est retenue d'autant : elle ne traverse pas l'objet.
func _move_held(delta: float) -> void:
	if held == null:
		return
	var body := held.get_body()
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion == Vector3.ZERO:
		return
	var collision := body.move_and_collide(motion)
	if collision:
		var done := motion - collision.get_remainder()
		velocity.x = done.x / delta
		velocity.z = done.z / delta


# --- Formes -----------------------------------------------------------------

## Vrai si aucune source de lumière de la pièce n'est allumée (lampes,
## projecteurs, jour par la fenêtre : tout nœud du groupe des lumières).
func is_room_dark() -> bool:
	for node in get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		var light := node as Light3D
		if light and light.is_visible_in_tree() and light.light_energy > 0.0:
			return false
	return true


## Raison pour laquelle la transformation est impossible ("" = possible).
func get_transform_block_reason() -> String:
	if possessed:
		return "pendant une possession"
	if form != Form.FLAT or is_dead:
		return "déjà transformée"
	if not is_room_dark():
		return "une lumière est allumée dans la pièce"
	if is_lit:
		return "l'ombre est dans la lumière"
	if held:
		return "un objet est tenu"
	if not is_on_floor():
		return "pas au sol"
	# Place au-dessus pour se redresser (pas sous un meuble bas).
	var up := Transform3D(global_basis, global_position)
	if test_move(up, Vector3.UP * (human_height - _flat_height)):
		return "pas assez de place pour se redresser"
	return ""


func can_transform() -> bool:
	return get_transform_block_reason() == ""


## Touche de transformation : flaque ↔ humanoïde.
func toggle_form() -> void:
	if form == Form.HUMAN:
		set_form(Form.FLAT)
		return
	var reason := get_transform_block_reason()
	if reason == "":
		set_form(Form.HUMAN)
	else:
		transform_refused.emit(reason)


## Change de forme, avec l'animation de transformation (ou d'un coup si
## `instant`). Ne vérifie pas les conditions : voir `toggle_form`.
func set_form(new_form: Form, instant: bool = false) -> void:
	if _morph_tween:
		_morph_tween.kill()
		_morph_tween = null
	var target := 1.0 if new_form == Form.HUMAN else 0.0
	if new_form != form:
		form = new_form
		if form == Form.FLAT:
			release()
		form_changed.emit(form)
	if instant or morph_time <= 0.0 or not is_inside_tree():
		_apply_morph(target)
		return
	# Se redresser prend le temps de "boire" l'obscurité ; redevenir flaque
	# est plus rapide (l'encre retombe).
	var duration := morph_time * absf(target - morph) * (1.0 if target > morph else 0.6)
	_morph_tween = create_tween()
	_morph_tween.tween_method(_apply_morph, morph, target, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Applique l'état intermédiaire de la transformation (0 = flaque, 1 = humanoïde).
func _apply_morph(m: float) -> void:
	morph = clampf(m, 0.0, 1.0)
	# Collision : du disque plat au corps debout.
	var shape := _collision.shape as CylinderShape3D
	var h := lerpf(_flat_height, human_height, morph)
	shape.height = h
	shape.radius = lerpf(FLAT_RADIUS, HUMAN_RADIUS, morph)
	_collision.position.y = h * 0.5
	_refresh_visual_scale()
	# L'esprit sort de la flaque : il pousse vers le haut puis s'élargit.
	_spirit.visible = morph > 0.01
	var grow := ease(morph, 0.6)
	_spirit.scale = Vector3(lerpf(0.35, 1.0, grow), maxf(morph, 0.01), lerpf(0.35, 1.0, grow))


func _refresh_visual_scale() -> void:
	var s := get_blob_scale()
	# La flaque se résorbe dans le corps (un peu de flaque reste aux pieds).
	var k := lerpf(1.0, 0.45, morph)
	_visual.scale = Vector3(s * k, 1.0, s * k)


## Choisit l'élément le plus proche pour chaque famille d'action
## (E = activer, A = déplacer). Un objet tenu reste la cible de A.
func _update_focus() -> void:
	var best_activate: Interactable = null
	var best_move: Interactable = held
	var d_activate := INF
	var d_move := INF
	for area in _interact_area.get_overlapping_areas():
		if not area is Interactable:
			continue
		var it := area as Interactable
		var d := global_position.distance_squared_to(it.global_position)
		if it.action == Interactable.Action.ACTIVATE:
			if d < d_activate:
				d_activate = d
				best_activate = it
		elif held == null and d < d_move:
			d_move = d
			best_move = it
	var best_host: PossessableHost = null
	if possessed == null and form == Form.FLAT and not is_dead:
		for node in get_tree().get_nodes_in_group(PossessableHost.GROUP):
			if (node as PossessableHost).trace_contains(global_position):
				best_host = node
				break
	focus_host = best_host
	var changed := best_activate != focus_activate or best_move != focus_move
	focus_activate = best_activate
	focus_move = best_move
	if changed:
		focus_changed.emit(focus_activate if focus_activate else focus_move)

# --- Rendu liquide ----------------------------------------------------------

func _setup_ink_material() -> void:
	_ink_material = ShaderMaterial.new()
	_ink_material.shader = preload("res://shaders/ink_blob.gdshader")
	for mesh in _visual.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = _ink_material


func _process(delta: float) -> void:
	if possessed:
		_visual.visible = false
		_air_drop.visible = false
		_haze.visible = false
		return
	# Coulée : étirement selon la vitesse ; agitation et mirage selon la lumière.
	var speed := Vector2(velocity.x, velocity.z).length()
	var k := 1.0 - exp(-8.0 * delta)
	_stretch = lerpf(_stretch, clampf(speed / flat_speed, 0.0, 1.0), k)
	_agitation = lerpf(_agitation, 1.0 if is_lit and not is_dead else 0.0, 1.0 - exp(-6.0 * delta))
	_ink_material.set_shader_parameter(&"stretch", _stretch)
	_ink_material.set_shader_parameter(&"agitation", _agitation)
	# Saut : se ramasse en goutte en l'air, s'écrase à l'atterrissage.
	# (seulement la flaque : l'esprit humanoïde saute avec son corps).
	var airborne := not is_on_floor() and not is_dead and form == Form.FLAT and morph < 0.5
	_gather = lerpf(_gather, 1.0 if airborne else 0.0, 1.0 - exp(-(14.0 if airborne else 30.0) * delta))
	_splat = move_toward(_splat, 0.0, delta * 3.0)
	_ink_material.set_shader_parameter(&"gather", _gather)
	_ink_material.set_shader_parameter(&"splat", _splat)
	_update_air_drop(delta)
	var haze_mat := _haze.material_override as ShaderMaterial
	if haze_mat:
		haze_mat.set_shader_parameter(&"strength", _agitation)
	_haze.visible = _agitation > 0.01
	_haze.scale = Vector3.ONE * get_blob_scale()


func _track_landing(delta: float, fall_speed: float) -> void:
	if not is_on_floor():
		_air_time += delta
		return
	if _air_time > 0.12:
		var strength := clampf(fall_speed / jump_velocity, 0.3, 1.0)
		_splat = strength
		landed.emit(strength)
	_air_time = 0.0


## Valeurs d'animation (lecture seule, pour les tests et le debug).
func get_jump_gather() -> float:
	return _gather


func get_landing_splat() -> float:
	return _splat


## Goutte de vol : la flaque se résorbe en une goutte dont la forme suit la
## trajectoire (aérodynamique) : étirée pointe en bas à la montée, ronde au
## sommet, étirée pointe en haut à la descente.
func _update_air_drop(delta: float) -> void:
	var v := velocity
	if _gather < 0.02 or is_dead:
		_air_drop.visible = false
		# En humanoïde, la flaque résiduelle aux pieds ne suit pas le saut.
		_visual.visible = not is_dead and not (morph > 0.5 and not is_on_floor())
		air_phase = &"ground"
		return
	var apex_speed := jump_velocity * 0.25
	if v.y > apex_speed:
		air_phase = &"rise"
	elif v.y < -apex_speed:
		air_phase = &"fall"
	else:
		air_phase = &"apex"
	# Étirement proportionnel à la vitesse (un peu plus en chute, qui accélère).
	var target_e := clampf(v.length() / (jump_velocity * 1.1), 0.0, 1.0)
	if air_phase == &"fall":
		target_e = minf(target_e * 1.15, 1.0)
	elif air_phase == &"apex":
		target_e *= 0.1
	var k := 1.0 - exp(-18.0 * delta)
	_drop_elongation = lerpf(_drop_elongation, target_e, k)
	if v.length() > 0.3:
		_drop_up = _drop_up.slerp(v.normalized(), k)
	(_air_drop.material_override as ShaderMaterial).set_shader_parameter(&"elongation", _drop_elongation)

	# Repère : +Y dans le sens du mouvement.
	var y := _drop_up.normalized()
	var ref := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	var r := 0.27 * get_blob_scale() * sqrt(_gather)
	_air_drop.basis = Basis(x, y, z).scaled(Vector3.ONE * r)
	_air_drop.position = Vector3(0, r * (1.0 + _drop_elongation * 0.9), 0)
	_air_drop.visible = true
	# La flaque (et ses gouttelettes satellites) disparaît une fois résorbée.
	_visual.visible = _gather < 0.85


## Forme actuelle de la goutte de vol (pour les tests et le debug).
func get_air_drop_state() -> Dictionary:
	return {
		"phase": air_phase,
		"elongation": _drop_elongation,
		"axis": _drop_up.normalized(),
		"visible": _air_drop.visible,
	}


# --- Possession -------------------------------------------------------------

## Entre dans un hôte (en flaque, sur sa trace d'ombre).
func possess(host: PossessableHost) -> void:
	if possessed or host == null or form != Form.FLAT or is_dead:
		return
	release()
	possessed = host
	host.set_controlled(true)
	_collision.disabled = true
	velocity = Vector3.ZERO
	is_lit = false
	global_position = host.global_position
	possession_changed.emit(host)


## Sort de l'hôte, à l'endroit le moins éclairé autour de lui. `forced` :
## l'encre est épuisée, l'ombre est éjectée affaiblie.
func unpossess(forced: bool = false) -> void:
	if possessed == null:
		return
	var host := possessed
	var spot := find_exit_spot(host)
	host.set_controlled(false)
	possessed = null
	global_position = spot
	velocity = Vector3.ZERO
	_collision.disabled = false
	if forced:
		_set_ink(maxf(ink, eject_ink))
	possession_changed.emit(null)


## Part de la possession écoulée : 1 = encre pleine, 0 = éjection.
func get_possession_left() -> float:
	return ink


func _physics_possessed(delta: float) -> void:
	global_position = possessed.global_position
	velocity = Vector3.ZERO
	is_lit = false
	_update_focus()
	if focus_activate and Input.is_action_just_pressed(&"interact"):
		focus_activate.interact(self)
	if Input.is_action_just_pressed(&"possess"):
		unpossess()
		return
	_set_ink(ink - delta / maxf(possession_time, 0.01))
	if ink <= 0.0:
		unpossess(true)


func _drop_possession() -> void:
	_cancel_charge()
	if possessed:
		possessed.set_controlled(false)
		possessed = null
		_collision.disabled = false
		possession_changed.emit(null)


## Endroit libre, au sol, le moins éclairé autour de l'hôte (à score égal,
## le plus proche).
func find_exit_spot(host: PossessableHost) -> Vector3:
	var space := get_world_3d().direct_space_state
	var origin := host.global_position
	var exclude: Array[RID] = [get_rid(), host.get_rid()]
	var probe := SphereShape3D.new()
	probe.radius = FLAT_RADIUS
	var shape_query := PhysicsShapeQueryParameters3D.new()
	shape_query.shape = probe
	shape_query.collision_mask = 1
	shape_query.exclude = exclude
	var best := origin
	var best_score := INF
	for r in [host.trace_radius + 0.5, host.trace_radius + 1.3, host.trace_radius + 2.2]:
		for i in 16:
			var a := TAU * i / 16.0
			var p: Vector3 = origin + Vector3(cos(a) * r, 0.0, sin(a) * r)
			var sight := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.5, p + Vector3.UP * 0.5, 1, exclude)
			if not space.intersect_ray(sight).is_empty():
				continue
			var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.5, 1, exclude)
			var hit := space.intersect_ray(down)
			if hit.is_empty():
				continue
			p = hit.position + Vector3.UP * 0.02
			shape_query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (FLAT_RADIUS + 0.05))
			if not space.intersect_shape(shape_query, 1).is_empty():
				continue
			# L'hôte reste sur place : son ombre projetée protège (non exclu).
			var score: float = _sensor.lit_count_at(p) * 10.0 + r
			if score < best_score:
				best_score = score
				best = p
	return best


## Entrée en possession : P sur l'ombre d'un hôte lance le noircissement ;
## il faut y rester jusqu'au bout (sortir de l'ombre ou rappuyer sur P annule).
func _update_possess_charge(delta: float) -> void:
	if possess_target == null:
		if focus_host and Input.is_action_just_pressed(&"possess"):
			possess_target = focus_host
			_charge = 0.0
		return
	if Input.is_action_just_pressed(&"possess") and _charge > 0.05:
		_cancel_charge()
		return
	if form != Form.FLAT or not possess_target.trace_contains(global_position):
		_cancel_charge()
		return
	_charge = minf(_charge + delta / maxf(possess_charge_time, 0.01), 1.0)
	possess_target.set_possession_fill(_charge, global_position)
	if _charge >= 1.0:
		var host := possess_target
		possess_target = null
		_charge = 0.0
		possess(host)


func _cancel_charge() -> void:
	if possess_target:
		possess_target.set_possession_fill(0.0, global_position)
	possess_target = null
	_charge = 0.0


## Avancement de l'animation d'entrée (0..1), 0 si aucune.
func get_possess_charge() -> float:
	return _charge if possess_target else 0.0


## Gravit seule une marche négligeable (≤ max_step_height) : monter, avancer,
## puis se reposer dessus. Rien ne se passe si l'obstacle est plus haut.
func _try_step_up(motion: Vector3) -> void:
	var up := Vector3.UP * max_step_height
	var xf := global_transform
	if test_move(xf, up):
		return
	var raised := xf.translated(up)
	var forward := motion.normalized() * maxf(motion.length(), 0.08)
	if test_move(raised, forward):
		return
	var stepped := raised.translated(forward)
	var hit := KinematicCollision3D.new()
	if not test_move(stepped, -up * 1.05, hit):
		return
	var top := stepped.origin.y + hit.get_travel().y
	if top - xf.origin.y < 0.01:
		return
	global_position = Vector3(stepped.origin.x, top, stepped.origin.z)
	apply_floor_snap()
