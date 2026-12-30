class_name ControlsConfig
extends RefCounted
## Touches du clavier réaffectables (menu Options > Commandes).
##
## Chaque action a une touche principale (la première touche clavier de
## l'InputMap) que le joueur peut changer ; les autres touches (flèches) et la
## manette restent. Les choix sont enregistrés dans user://controls.cfg et
## rechargés au lancement de chaque pièce. Les touches de debug (F1, 1/2/3) et
## Échap (menu) ne sont pas réaffectables.

const SAVE_PATH := "user://controls.cfg"
const SECTION := "clavier"

## Actions affichées dans l'onglet Commandes, dans l'ordre, avec leur libellé.
const ACTIONS: Array[Array] = [
	[&"move_forward", "Avancer"],
	[&"move_back", "Reculer"],
	[&"move_left", "Aller à gauche"],
	[&"move_right", "Aller à droite"],
	[&"jump", "Sauter"],
	[&"sprint", "Sprinter (humanoïde)"],
	[&"interact", "Activer / désactiver"],
	[&"grab", "Déplacer un objet (humanoïde)"],
	[&"transform", "Se transformer"],
	[&"etirer", "S'étirer le long d'une ombre"],
	[&"reset_room", "Recommencer la pièce"],
]

## Ce qu'elle apprend en route : les réglages n'en disent rien avant que le jeu ait montré
## la touche. Lus dans la chambre, où ils ne servent pas, on perdait son temps à les
## essayer, et la surprise de la cuisine avec (agent joueur, 29/12).
const APPRISES_EN_ROUTE: Array[StringName] = [&"grab", &"etirer"]
const PAS_ENCORE := "???"

## Touches réservées : on ne peut pas les affecter à une action.
const RESERVED: Array[Key] = [KEY_ESCAPE, KEY_F1, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]


## Vrai si le joueur connaît déjà cette action dans sa partie (celle en cours, ou celle
## qu'il peut reprendre depuis le menu du début).
static func apprise(action: StringName) -> bool:
	if not action in APPRISES_EN_ROUTE or Monde.a(action):
		return true
	return Monde.lire("touche/" + action, false) or Monde.enregistre("touche/" + action, action)


## Le jeu vient de montrer cette touche. Noté dans la partie sans l'enregistrer tout de
## suite : au pire, le jeu la remontrera.
static func apprendre(action: StringName) -> void:
	if action in APPRISES_EN_ROUTE and not Monde.lire("touche/" + action, false):
		Monde.etat["touche/" + action] = true


## Touche principale (code physique) d'une action, ou KEY_NONE.
static func get_key(action: StringName) -> Key:
	var ev := _primary(action)
	return ev.physical_keycode if ev else KEY_NONE


## Change la touche principale d'une action. Si une autre action utilisait
## déjà cette touche, elle reçoit l'ancienne touche (échange). Renvoie le nom
## de l'action échangée, ou &"".
static func set_key(action: StringName, key: Key) -> StringName:
	var old := get_key(action)
	if key == old:
		return &""
	var swapped: StringName = &""
	for entry in ACTIONS:
		var other: StringName = entry[0]
		if other != action and get_key(other) == key:
			_assign(other, old)
			swapped = other
	_assign(action, key)
	return swapped


## Libellé d'une touche selon la disposition du clavier (AZERTY : Q physique → « A »).
static func key_label(key: Key) -> String:
	if key == KEY_NONE:
		return "—"
	var shown := key
	if DisplayServer.get_name() != "headless":
		var l := DisplayServer.keyboard_get_label_from_physical(key)
		if l != KEY_NONE:
			shown = l
	var text := OS.get_keycode_string(shown)
	match text:
		"Shift": return "Maj"
		"Space": return "Espace"
		"Ctrl": return "Ctrl"
		"Up": return "Haut"
		"Down": return "Bas"
		"Left": return "Gauche"
		"Right": return "Droite"
		"Enter": return "Entrée"
		"BackSpace": return "Retour arrière"
		"Tab": return "Tab"
	return text.to_upper() if text.length() == 1 else text


## Ce qu'il faut presser, sur le dernier appareil utilisé.
static func label_for_action(action: StringName) -> String:
	var bouton := Manette.libelle(action) if Manette.active else ""
	return bouton if bouton != "" else key_label(get_key(action))


## Remet les touches du projet (project.godot).
static func reset_defaults() -> void:
	for entry in ACTIONS:
		var action: StringName = entry[0]
		var setting = ProjectSettings.get_setting("input/" + action)
		if setting == null:
			continue
		InputMap.action_erase_events(action)
		for ev in setting["events"]:
			InputMap.action_add_event(action, ev.duplicate())


static func save() -> void:
	var cfg := ConfigFile.new()
	for entry in ACTIONS:
		cfg.set_value(SECTION, String(entry[0]), int(get_key(entry[0])))
	cfg.set_value("manette", "vibre", Manette.vibre)
	cfg.save(SAVE_PATH)


static func load_saved() -> void:
	Manette.installer()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	Manette.vibre = bool(cfg.get_value("manette", "vibre", true))
	for entry in ACTIONS:
		var key: int = cfg.get_value(SECTION, String(entry[0]), KEY_NONE)
		if key != KEY_NONE:
			_assign(entry[0], key as Key)


static func _primary(action: StringName) -> InputEventKey:
	if not InputMap.has_action(action):
		return null
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return ev
	return null


static func _assign(action: StringName, key: Key) -> void:
	var ev := _primary(action)
	if ev:
		InputMap.action_erase_event(action, ev)
	if key == KEY_NONE:
		return
	var nev := InputEventKey.new()
	nev.physical_keycode = key
	# La touche principale reste en tête de liste (affichage, HUD).
	var rest := InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, nev)
	for e in rest:
		InputMap.action_add_event(action, e)
