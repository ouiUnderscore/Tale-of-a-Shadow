class_name GraphicsConfig
extends RefCounted
## Qualité graphique (menu Options > Graphisme), pour les PC peu puissants.
##
## Trois préréglages : Haut = le rendu prévu, Moyen et Bas allègent ce qui
## coûte le plus (brouillard volumétrique, résolution de rendu, ombres).
## Rien de tout ça ne touche au jeu : la lumière qui brûle l'ombre est
## calculée à part (LightSensor, par rayons), pas lue dans l'image.
## Choix enregistrés dans user://graphisme.cfg, appliqués au lancement de
## chaque pièce (`appliquer`, appelé par test_level.gd).

const SAVE_PATH := "user://graphisme.cfg"
const SECTION := "graphisme"

enum Qualite { BAS, MOYEN, HAUT }
const NOMS_QUALITE := ["Bas", "Moyen", "Haut"]

## Par qualité :
##   rendu      résolution de rendu 3D (fraction de la fenêtre)
##   agrandi    agrandissement à la taille de la fenêtre : FSR (net) ou
##              bilinéaire (plus doux : à basse résolution, FSR fait des
##              escaliers sur les bords)
##   fxaa       anticrénelage léger, lisse les bords (presque gratuit)
##   brouillard brouillard volumétrique (faisceau de la lampe, rayons de lune)
##   grille     taille de la grille du brouillard [largeur, profondeur] (plus petite = moins chère)
##   halo       halo lumineux autour des lumières (glow)
##   ombres     taille des cartes d'ombres (px)
##   douceur    filtrage des bords d'ombre (0 = net, le moins cher)
##   lod        seuil de simplification des objets lointains (plus haut = plus simple)
const PREREGLAGES := {
	Qualite.BAS: {"rendu": 0.5, "agrandi": Viewport.SCALING_3D_MODE_BILINEAR, "fxaa": true,
			"brouillard": false, "grille": [32, 32], "halo": false,
			"ombres": 1024, "douceur": 0, "lod": 4.0},
	Qualite.MOYEN: {"rendu": 0.62, "agrandi": Viewport.SCALING_3D_MODE_FSR, "fxaa": true,
			"brouillard": true, "grille": [48, 32], "halo": true,
			"ombres": 2048, "douceur": 1, "lod": 2.0},
	Qualite.HAUT: {"rendu": 0.75, "agrandi": Viewport.SCALING_3D_MODE_FSR, "fxaa": false,
			"brouillard": true, "grille": [64, 64], "halo": true,
			"ombres": 4096, "douceur": 2, "lod": 1.0},
}

static var qualite: Qualite = Qualite.HAUT
## Résolution de rendu choisie (le préréglage la règle, le curseur l'ajuste).
static var rendu: float = 0.75
static var plein_ecran := false
static var _charge := false


## Change de qualité : la résolution de rendu reprend celle du préréglage.
static func choisir_qualite(q: Qualite) -> void:
	qualite = q
	rendu = PREREGLAGES[q]["rendu"]


## `scene` : la pièce dont l'environnement est à régler (par défaut la scène
## courante).
static func appliquer(arbre: SceneTree, scene: Node = null) -> void:
	charger()
	var p: Dictionary = PREREGLAGES[qualite]
	var vue := arbre.root
	vue.scaling_3d_mode = p["agrandi"]
	vue.scaling_3d_scale = clampf(rendu, 0.25, 1.0)
	vue.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if p["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	vue.positional_shadow_atlas_size = p["ombres"]
	vue.mesh_lod_threshold = p["lod"]
	RenderingServer.directional_shadow_atlas_set_size(p["ombres"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(p["douceur"])
	RenderingServer.positional_soft_shadow_filter_set_quality(p["douceur"])
	RenderingServer.environment_set_volumetric_fog_volume_size(p["grille"][0], p["grille"][1])
	RenderingServer.environment_set_volumetric_fog_filter_active(qualite == Qualite.HAUT)
	if scene == null:
		scene = arbre.current_scene
	if scene:
		for n in scene.find_children("*", "WorldEnvironment", true, false):
			_appliquer_environnement((n as WorldEnvironment).environment, p)
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		var plein := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if plein != plein_ecran:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if plein_ecran
					else DisplayServer.WINDOW_MODE_WINDOWED)


## L'environnement de la pièce garde ses réglages d'origine (méta) : passer
## de Bas à Haut rend exactement le rendu prévu.
static func _appliquer_environnement(env: Environment, p: Dictionary) -> void:
	if env == null:
		return
	if not env.has_meta(&"origine_brouillard"):
		env.set_meta(&"origine_brouillard", env.volumetric_fog_enabled)
		env.set_meta(&"origine_halo", env.glow_enabled)
	env.volumetric_fog_enabled = bool(env.get_meta(&"origine_brouillard")) and p["brouillard"]
	env.glow_enabled = bool(env.get_meta(&"origine_halo")) and p["halo"]


static func sauver() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "qualite", int(qualite))
	cfg.set_value(SECTION, "rendu", rendu)
	cfg.set_value(SECTION, "plein_ecran", plein_ecran)
	cfg.save(SAVE_PATH)


static func charger() -> void:
	if _charge:
		return
	_charge = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	qualite = clampi(int(cfg.get_value(SECTION, "qualite", Qualite.HAUT)), 0, 2) as Qualite
	rendu = float(cfg.get_value(SECTION, "rendu", PREREGLAGES[qualite]["rendu"]))
	plein_ecran = bool(cfg.get_value(SECTION, "plein_ecran", false))
