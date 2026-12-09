extends Node3D
## Script commun aux pièces de test.
##
## F1    : lumière ambiante de debug + affichage du capteur de lumière.
## R     : renvoie l'ombre au début de la pièce (et efface le game over).
## H     : affiche / masque les commandes.
## 1-4   : charge la pièce de test 1 à 4.
## Échap : menu pause (Options, Quitter...).

const ROOMS := {
	KEY_1: "res://scenes/levels/test_room.tscn",
	KEY_2: "res://scenes/levels/test_room_2.tscn",
	KEY_3: "res://scenes/levels/test_room_3.tscn",
	KEY_4: "res://scenes/levels/test_room_4.tscn",
}

@export var debug_ambient_energy: float = 3.5
## Explosion jouée à la mort de l'ombre.
@export var death_fx: PackedScene = preload("res://scenes/fx/ink_explosion.tscn")
## Délai avant l'écran de game over, pour voir l'explosion.
@export var game_over_delay: float = 1.2

var _death_fx_instance: Node3D

var _base_ambient_energy: float
var _debug_light: bool = false

@onready var _env: Environment = $WorldEnvironment.environment
@onready var _shadow: ShadowController = $Shadow
@onready var _hud: Hud = get_node_or_null("Hud")
var _pause_menu: PauseMenu


func _ready() -> void:
	_base_ambient_energy = _env.ambient_light_energy
	_pause_menu = get_node_or_null("PauseMenu")
	if _pause_menu == null:
		_pause_menu = preload("res://scenes/ui/pause_menu.tscn").instantiate()
		add_child(_pause_menu)
	_shadow.died.connect(_on_shadow_died)
	if _hud:
		_hud.shadow = _shadow
		_shadow.transform_refused.connect(_hud.show_transform_refused)
		for zone in find_children("*", "Area3D", true, false):
			if zone is ExitZone:
				zone.reached.connect(func(): _hud.show_banner("Sortie atteinte !", 4.0))
		# Le HUD s'efface derrière le menu et se met à jour (touches réaffectées).
		_pause_menu.opened.connect(func(): _hud.visible = false)
		_pause_menu.closed.connect(func():
			_hud.visible = true
			_hud.refresh_controls_text())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_light"):
		_debug_light = not _debug_light
		_env.ambient_light_energy = debug_ambient_energy if _debug_light else _base_ambient_energy
		_shadow.get_node("LightSensor").show_debug = _debug_light
	elif event.is_action_pressed(&"reset_room"):
		_shadow.respawn()
		for host in get_tree().get_nodes_in_group(PossessableHost.GROUP):
			(host as PossessableHost).reset_to_home()
		if is_instance_valid(_death_fx_instance):
			_death_fx_instance.queue_free()
		if _hud:
			_hud.hide_game_over()
	elif event.is_action_pressed(&"toggle_controls"):
		if _hud:
			_hud.toggle_controls()
	elif event is InputEventKey and event.pressed and not event.echo \
			and ROOMS.has(event.physical_keycode):
		get_tree().change_scene_to_file(ROOMS[event.physical_keycode])


func _on_shadow_died() -> void:
	if death_fx:
		_death_fx_instance = death_fx.instantiate()
		_death_fx_instance.transform = Transform3D(Basis.IDENTITY, to_local(_shadow.global_position))
		add_child(_death_fx_instance)
	if _hud:
		await get_tree().create_timer(game_over_delay).timeout
		if _shadow.is_dead:
			_hud.show_game_over()
