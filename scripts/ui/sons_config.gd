class_name SonsConfig
extends RefCounted
## Les volumes choisis par le joueur (menu Réglages > Son), de 0 à 1, enregistrés
## dans user://sons.cfg. Ils s'ajoutent aux niveaux du jeu : à 1, le mixage prévu.

const SAVE_PATH := "user://sons.cfg"
const SECTION := "sons"
## Libellé, bus audio, et niveau de ce bus dans le mixage du jeu (dB).
const VOLUMES := {
	&"general": ["Volume général", &"Master", 0.0],
	&"musique": ["Musique", &"Musique", -6.0],
	&"ambiance": ["Ambiance", &"Ambiance", 0.0],
	&"effets": ["Effets", &"Effets", 0.0],
}

static var niveaux := {&"general": 1.0, &"musique": 1.0, &"ambiance": 1.0, &"effets": 1.0}
static var _charge := false


static func regler(quoi: StringName, niveau: float) -> void:
	charger()
	niveaux[quoi] = clampf(niveau, 0.0, 1.0)
	appliquer()


## À la création des bus (voir Son), puis à chaque réglage.
static func appliquer() -> void:
	charger()
	for quoi: StringName in VOLUMES:
		var i := AudioServer.get_bus_index(VOLUMES[quoi][1])
		if i < 0:
			continue
		var n: float = niveaux[quoi]
		AudioServer.set_bus_mute(i, n <= 0.001)
		# Au carré : à l'oreille, la moitié du curseur sonne comme la moitié.
		AudioServer.set_bus_volume_db(i, float(VOLUMES[quoi][2]) + linear_to_db(maxf(n * n, 0.0001)))


static func sauver() -> void:
	var cfg := ConfigFile.new()
	for quoi: StringName in niveaux:
		cfg.set_value(SECTION, String(quoi), niveaux[quoi])
	cfg.save(SAVE_PATH)


static func charger() -> void:
	if _charge:
		return
	_charge = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for quoi: StringName in niveaux:
		niveaux[quoi] = clampf(float(cfg.get_value(SECTION, String(quoi), 1.0)), 0.0, 1.0)
