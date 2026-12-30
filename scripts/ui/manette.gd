class_name Manette
extends Node
## Le dernier appareil utilisé : clavier ou manette. L'écran montre ses touches à lui.
## Le nœud se crée tout seul sous la racine (`installer`, appelé quand les touches se
## chargent) et reste d'une pièce à l'autre.

## On vient de passer du clavier à la manette, ou l'inverse.
signal change

## En dessous, un stick qui tremble au repos ne compte pas.
const STICK_MIN := 0.5

## Ce qui est écrit sur le bouton, selon la marque. Godot les numérote par leur place :
## 0 est celui du bas partout, qu'il s'appelle A, Croix ou B.
const BOUTONS := {
	&"xbox": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
			JOY_BUTTON_BACK: "Select", JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
			JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3"},
	&"playstation": {JOY_BUTTON_A: "Croix", JOY_BUTTON_B: "Rond", JOY_BUTTON_X: "Carré", JOY_BUTTON_Y: "Triangle",
			JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
			JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3"},
	&"nintendo": {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X",
			JOY_BUTTON_BACK: "-", JOY_BUTTON_START: "+", JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
			JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3"},
}
## Les deux gâchettes, gauche et droite : ce sont des axes, on leur donne un numéro à part.
const GACHETTE_G := 100
const GACHETTE_D := 101
const GACHETTES := {&"xbox": ["LT", "RT"], &"playstation": ["L2", "R2"], &"nintendo": ["ZL", "ZR"]}

static var active := false
static var marque: StringName = &"xbox"
## Réglage du joueur : la manette vibre, ou pas (enregistré par ControlsConfig).
static var vibre := true
static var _appareil := 0
static var _ici: Manette


static func installer() -> Manette:
	if is_instance_valid(_ici):
		return _ici
	_ici = Manette.new()
	_ici.name = "Manette"
	_ici.process_mode = Node.PROCESS_MODE_ALWAYS
	# Différé : on est souvent appelé depuis un _ready, racine occupée.
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_ici)
	return _ici


func _ready() -> void:
	Input.joy_connection_changed.connect(func(_n: int, la: bool):
		if not la and Input.get_connected_joypads().is_empty():
			_passer(false))


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		if event.is_pressed():
			_passer(false)
	elif event is InputEventJoypadButton and event.is_pressed() \
			or event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > STICK_MIN:
		_appareil = event.device
		marque = marque_de(Input.get_joy_name(event.device))
		_passer(true)


func _passer(manette: bool) -> void:
	if manette == active:
		return
	active = manette
	change.emit()


## Fait vibrer la manette du joueur, si c'est elle qu'il a en main. `force` : le petit
## moteur (x) et le gros (y).
static func vibrer(force: Vector2, duree: float) -> void:
	if active and vibre:
		Input.start_joy_vibration(_appareil, clampf(force.x, 0.0, 1.0), clampf(force.y, 0.0, 1.0), duree)


static func marque_de(nom: String) -> StringName:
	var n := nom.to_lower()
	for m in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"]:
		if m in n:
			return &"playstation"
	for m in ["nintendo", "switch", "joy-con", "pro controller"]:
		if m in n:
			return &"nintendo"
	return &"xbox"


## Le nom du bouton de `action`, ou rien s'il n'y en a pas à la manette.
static func libelle(action: StringName) -> String:
	return nom_de(bouton(action))


## Le numéro du bouton de `action` ; -1 s'il n'y en a pas à la manette.
static func bouton(action: StringName) -> int:
	if not InputMap.has_action(action):
		return -1
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton:
			return (ev as InputEventJoypadButton).button_index
		var axe := ev as InputEventJoypadMotion
		if axe and axe.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			return GACHETTE_D if axe.axis == JOY_AXIS_TRIGGER_RIGHT else GACHETTE_G
	return -1


static func nom_de(numero: int) -> String:
	if numero >= GACHETTE_G:
		return GACHETTES[marque][numero - GACHETTE_G]
	return BOUTONS[marque].get(numero, "")
