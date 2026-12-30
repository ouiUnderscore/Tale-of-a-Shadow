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
##
## Sans choix du joueur, c'est « Auto » : la carte graphique donne la qualité
## de départ (`conseiller`), puis JaugeImages mesure la vraie vitesse et baisse
## d'un cran si ça rame (`baisser`). Les outils (tests, films, captures) ont
## toujours le rendu prévu, quel que soit le PC.

const SECTION := "graphisme"

enum Qualite { BAS, MOYEN, HAUT }
const NOMS_QUALITE := ["Bas", "Moyen", "Haut"]

## Par qualité :
##   rendu      résolution de rendu 3D (fraction de la fenêtre)
##   agrandi    agrandissement à la taille de la fenêtre : FSR (net) ou
##              bilinéaire (plus doux : à basse résolution, FSR fait des
##              escaliers sur les bords)
##   msaa       anticrénelage des bords (avec fxaa, il fait double emploi)
##   contact    ombres de contact dans les coins (SSAO), là où la pièce en a
##   fxaa       anticrénelage léger, lisse les bords (presque gratuit)
##   brouillard brouillard volumétrique (faisceau de la lampe, rayons de lune)
##   grille     taille de la grille du brouillard [largeur, profondeur] (plus petite = moins chère)
##   halo       halo lumineux autour des lumières (glow)
##   ombres     taille des cartes d'ombres (px)
##   douceur    filtrage des bords d'ombre (0 = net, le moins cher)
##   lod        seuil de simplification des objets lointains (plus haut = plus simple)
const PREREGLAGES := {
	Qualite.BAS: {"rendu": 0.5, "agrandi": Viewport.SCALING_3D_MODE_BILINEAR, "fxaa": true,
			"msaa": false, "contact": false,
			"brouillard": false, "grille": [32, 32], "halo": false,
			"ombres": 1024, "douceur": 0, "lod": 4.0},
	Qualite.MOYEN: {"rendu": 0.62, "agrandi": Viewport.SCALING_3D_MODE_FSR, "fxaa": true,
			"msaa": true, "contact": false,
			"brouillard": true, "grille": [48, 32], "halo": true,
			"ombres": 2048, "douceur": 1, "lod": 2.0},
	Qualite.HAUT: {"rendu": 0.75, "agrandi": Viewport.SCALING_3D_MODE_FSR, "fxaa": false,
			"msaa": true, "contact": true,
			"brouillard": true, "grille": [64, 64], "halo": true,
			"ombres": 4096, "douceur": 2, "lod": 1.0},
}

static var qualite: Qualite = Qualite.HAUT
## Résolution de rendu choisie (le préréglage la règle, le curseur l'ajuste).
static var rendu: float = 0.75
static var plein_ecran := false
## Luminosité de l'image, pour s'accorder à l'écran du joueur (1 : le rendu prévu). Bornes
## serrées : plus bas, le noir total avale tout ; plus haut, la pénombre ne se voit plus.
const LUMINOSITE_MIN := 0.8
const LUMINOSITE_MAX := 1.3
static var luminosite := 1.0
## Pour les yeux sensibles : les éclairs montent moins haut et ne vacillent plus. Seul le
## ciel et le blanc à l'écran changent, jamais une lumière qui brûle, ni son rythme.
static var eclairs_doux := false
const DOUCEUR_ECLAIR := 0.3
## Images par seconde au plus (0 : autant que l'écran en montre). La synchronisation avec
## l'écran reste toujours là : l'image ne se déchire pas. À 30, le PC chauffe moins.
const LIMITES: Array[int] = [30, 60, 0]
static var limite := 60
## Images par seconde quand la fenêtre du jeu n'est plus devant : le PC se repose.
const LIMITE_DERRIERE := 15
static var devant := true
## Le jeu choisit lui-même la qualité, selon le PC.
static var auto := false
## Où les choix sont gardés (les tests en changent).
static var chemin := "user://graphisme.cfg"
static var _charge := false


## Le joueur choisit une qualité : elle ne bougera plus toute seule.
static func choisir_qualite(q: Qualite) -> void:
	auto = false
	_prendre(q)


## Retour au choix du jeu, en repartant de ce que vaut la carte graphique.
static func choisir_auto() -> void:
	auto = true
	_prendre(conseiller(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name()))


## La résolution de rendu reprend celle du préréglage.
static func _prendre(q: Qualite) -> void:
	qualite = q
	rendu = PREREGLAGES[q]["rendu"]


## Ça rame : un cran de moins. Faux s'il n'y a rien à baisser.
static func baisser() -> bool:
	if not auto or qualite == Qualite.BAS:
		return false
	_prendre((qualite - 1) as Qualite)
	return true


## La qualité de départ pour une carte graphique.
static func conseiller(type: int, nom: String) -> Qualite:
	if type == RenderingDevice.DEVICE_TYPE_CPU:
		return Qualite.BAS         # pas de carte : le processeur dessine tout
	if type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU and not est_integree(nom):
		return Qualite.HAUT
	return Qualite.MOYEN


## Une puce intégrée au processeur se reconnaît à son nom. Le type ne suffit
## pas : Windows réserve 128 Mo à la puce Intel, ce qui peut la faire passer
## pour une vraie carte.
static func est_integree(nom: String) -> bool:
	var n := nom.to_lower()
	if "intel" in n:
		return RegEx.create_from_string("arc.*\\b[ab]\\d{3}").search(n) == null   # Arc A770, B580 : vraies cartes
	if "radeon" in n:
		return "graphics" in n     # « Radeon 780M Graphics », pas « Radeon RX 6600 »
	return false


## Tests, films et captures ont leur propre boucle ; le jeu, non.
static func est_un_outil() -> bool:
	var boucle := Engine.get_main_loop()
	return boucle != null and boucle.get_script() != null


## `scene` : la pièce dont l'environnement est à régler (par défaut la scène
## courante).
static func appliquer(arbre: SceneTree, scene: Node = null) -> void:
	charger()
	var p: Dictionary = PREREGLAGES[qualite]
	var vue := arbre.root
	vue.scaling_3d_mode = p["agrandi"]
	vue.scaling_3d_scale = clampf(rendu, 0.25, 1.0)
	vue.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if p["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	vue.msaa_3d = Viewport.MSAA_2X if p["msaa"] else Viewport.MSAA_DISABLED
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
	limiter()
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		var plein := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if plein != plein_ecran:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if plein_ecran
					else DisplayServer.WINDOW_MODE_WINDOWED)


## La force d'un éclair de force `x`, selon ce que le joueur supporte.
static func eclair(x: float) -> float:
	return x * DOUCEUR_ECLAIR if eclairs_doux else x


## Applique la limite d'images. Un test, un film ou une capture va à sa propre vitesse.
static func limiter() -> void:
	if not est_un_outil():
		Engine.max_fps = LIMITE_DERRIERE if not devant else images_max(limite, DisplayServer.screen_get_refresh_rate())


## Ce qu'on demande au moteur. Un écran qui ne va pas plus vite que la limite suffit à
## retenir le jeu : deux freins à la fois donneraient des à-coups.
static func images_max(voulue: int, ecran: float) -> int:
	return 0 if ecran > 0.0 and voulue >= floori(ecran) else voulue


## L'environnement de la pièce garde ses réglages d'origine (méta) : passer
## de Bas à Haut rend exactement le rendu prévu.
static func _appliquer_environnement(env: Environment, p: Dictionary) -> void:
	if env == null:
		return
	if not env.has_meta(&"origine_brouillard"):
		env.set_meta(&"origine_brouillard", env.volumetric_fog_enabled)
		env.set_meta(&"origine_halo", env.glow_enabled)
		env.set_meta(&"origine_contact", env.ssao_enabled)
	env.volumetric_fog_enabled = bool(env.get_meta(&"origine_brouillard")) and p["brouillard"]
	env.glow_enabled = bool(env.get_meta(&"origine_halo")) and p["halo"]
	env.ssao_enabled = bool(env.get_meta(&"origine_contact")) and p["contact"]
	# Sur l'image finie : l'exposition, elle, appartient aux pièces, qui la font varier.
	env.adjustment_enabled = not is_equal_approx(luminosite, 1.0)
	env.adjustment_brightness = luminosite


static func sauver() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "auto", auto)
	cfg.set_value(SECTION, "carte", RenderingServer.get_video_adapter_name())
	cfg.set_value(SECTION, "qualite", int(qualite))
	cfg.set_value(SECTION, "rendu", rendu)
	cfg.set_value(SECTION, "plein_ecran", plein_ecran)
	cfg.set_value(SECTION, "images", limite)
	cfg.set_value(SECTION, "luminosite", luminosite)
	cfg.set_value(SECTION, "eclairs_doux", eclairs_doux)
	cfg.save(chemin)


static func charger() -> void:
	if _charge:
		return
	_charge = true
	if not est_un_outil():
		lire()


static func lire() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(chemin) != OK:
		choisir_auto()
		return
	plein_ecran = bool(cfg.get_value(SECTION, "plein_ecran", false))
	limite = int(cfg.get_value(SECTION, "images", 60))
	if limite not in LIMITES:
		limite = 60
	luminosite = clampf(float(cfg.get_value(SECTION, "luminosite", 1.0)), LUMINOSITE_MIN, LUMINOSITE_MAX)
	eclairs_doux = bool(cfg.get_value(SECTION, "eclairs_doux", false))
	auto = bool(cfg.get_value(SECTION, "auto", false))
	if auto and cfg.get_value(SECTION, "carte", "") != RenderingServer.get_video_adapter_name():
		choisir_auto()             # une autre carte : on repart d'elle
		return
	qualite = clampi(int(cfg.get_value(SECTION, "qualite", Qualite.HAUT)), 0, 2) as Qualite
	rendu = float(cfg.get_value(SECTION, "rendu", PREREGLAGES[qualite]["rendu"]))
