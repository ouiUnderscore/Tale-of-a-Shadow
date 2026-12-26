class_name PrologueEclair
extends Node
## Ouverture de la chambre, d'un seul tenant (remplace le vol d'intro) :
##   1. la fenêtre : une tempête pas naturelle tourne en spirale autour de la
##      lune ; la caméra quitte la fenêtre, passe sur le mobile qui se met à
##      tourner tout seul et descend sur le lit ;
##   2. gros plan : l'enfant dort, la lueur violette du tourbillon passe sur
##      son visage ;
##   3. l'éclair arrache son ombre de son corps ; puis la tempête emporte le
##      corps lui-même : il se défait en poussière de lumière aspirée par la
##      fenêtre, la couverture retombe à plat. L'ombre s'y accroche par des
##      filaments d'encre, est tirée vers la fenêtre, les filaments cassent ;
##   4. lâchée, l'ombre tombe à côté du lit vide, se relève, s'en approche ;
##   5. un dernier éclair : la lumière la brûle et la ronge — elle fume et
##      rétrécit jusqu'à sa taille de jeu — puis elle court se cacher dans le
##      noir et s'y fond en flaque : c'est l'ombre jouable ;
##   6. la tempête se calme ; la caméra se relève et présente la pièce (la
##      lampe, la porte) avec le titre, puis rejoint la caméra de jeu.
## Espace / action / Entrée : passer (`skipped`). `finished` à la fin.
##
## Usage (dans le script du niveau) :
##     var p := PrologueEclair.new()
##     p.camera_jeu = cam ; p.ombre = _shadow ; p.lune = lune
##     p.points = ... ; p.cibles = ...   # repères du vol (voir chambre.gd)
##     add_child(p)

signal finished
signal skipped

@export var camera_jeu: Camera3D
@export var ombre: ShadowController
## Lumière de la lune : l'éclair entre par la même fenêtre, dans le même axe.
@export var lune: DirectionalLight3D
## Repères du vol (0 fenêtre, 1 mobile, 2 lit, 3 lampe, 4 porte, 5 plongée
## sur l'ombre) et points regardés ; le dernier est remplacé par l'ombre.
@export var points: PackedVector3Array
@export var cibles: PackedVector3Array
## Tête de l'enfant endormi et milieu de son corps sous la couverture.
@export var tete := Vector3(0.62, 0.76, -2.715)
@export var corps := Vector3(0.56, 0.7, -2.3)
## Où l'ombre retombe, lâchée par la tempête (dans la lumière de l'éclair) :
## devant la chaise collée au lit (assise x 1,29..1,87, z -2,26..-2,84), côté
## pièce. La cachette de jeu est sous l'assise.
@export var place_esprit := Vector3(1.36, 0.0, -1.85)
## Taille de l'esprit (1 = celle du modèle, ~1,5 m) : celle d'un enfant.
@export var taille_esprit := 0.68
## Aucun texte (règle « zéro texte », audit du 22/12) : titre et sous-titre
## vides ; les garder ici permet d'en remettre pour une démo commentée.
@export var titre := ""
@export var sous_titre := ""
@export var volume_ambiance := -4.0
@export var volume_musique := -2.0
@export var bandes := 0.11

@export_group("Menu du début")
## Vrai : la scène est prête (l'enfant dort, il pleut, la tempête dort encore) mais
## attend `demarrer`, appelé par le menu.
@export var attend := false
## Derrière le mur avant, comme la caméra du jeu : l'armoire fait un fond sombre
## aux boutons, l'enfant dort juste à côté, la lampe est à l'autre bout.
@export var attente_place := Vector3(2.3, 1.35, 0.55)
@export var attente_vise := Vector3(1.16, 1.08, -3.6)
@export var attente_champ := 51.0
## Le temps d'aller du menu à la fenêtre, pendant que la tempête se lève.
@export var duree_lever := 3.6

const MODELE_ESPRIT := preload("res://assets/models/shadow_creature.glb")
const ANIMATEUR_ESPRIT := preload("res://scripts/player/spirit_animator.gd")
const ENCRE := preload("res://shaders/spirit_ink.gdshader")
const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")
const DISSOLUTION := preload("res://shaders/dissolution_enfant.gdshader")
const COULEUR_ECLAIR := Color(0.78, 0.74, 1.0)
const FENETRE := Vector3(1.55, 1.5, -4.05)
const NB_FILAMENTS := 6

var _cam: Camera3D
var _calque: CanvasLayer
var _voile: ColorRect
var _haut: ColorRect
var _bas: ColorRect
var _passer: Label
var _titre: Label
var _sous_titre: Label
var _hud: Node
var _eclair: DirectionalLight3D
var _env: Environment
var _exposition := 1.0
var _lune_energie := 1.0
var _lune_brouillard := 1.0
var _fini := false
var _t := 0.0
var _ouverture_bandes := 0.0

# La vitre et sa tempête.
var _vitre: MeshInstance3D
var _vitre_avant: Material
var _tempete: ShaderMaterial
var _vitesse_tourbillon := 0.3
var _phase := 0.0
var _pulsation := 0.0          # lueur du tourbillon qui passe sur le visage

# Le mobile qui tourne tout seul.
var _mobile: Array[Node3D] = []
var _mobile_avant: Array[Transform3D] = []
var _mobile_pivot := Vector3.ZERO
var _mobile_vitesse := 0.0
var _mobile_angle := 0.0

# L'ombre qui se sépare.
var _corps_esprit: CharacterBody3D
var _esprit: Node3D
var _encre: Array[ShaderMaterial] = []
var _fumee: GPUParticles3D
var _brulure: AudioStreamPlayer
var _filaments: MeshInstance3D
var _mat_filament: ShaderMaterial
var _casse: Array[float] = []          # instant de la casse (s réelles), -1 = intact
var _squelette: Skeleton3D
var _os_ombre: Array[int] = []
var _gouttes: Array[Dictionary] = []
var _tweens: Array[Tween] = []

# L'enfant, que la tempête emporte, et sa couverture.
var _enfant: MeshInstance3D
var _mats_enfant: Array[ShaderMaterial] = []
var _enfant_ombre_avant := GeometryInstance3D.SHADOW_CASTING_SETTING_ON  # rendue à la fin
var _couverture: MeshInstance3D
var _idx_corps := -1
var _emporte := 0.0             # 0 = là, 1 = emporté
var _poussiere: GPUParticles3D

# Mouvement de l'ombre, mené en continu : ressort (en l'air), chute, au sol.
enum Mouv { RESSORT, CHUTE, SOL }
var _mouv := Mouv.RESSORT
var _cible := Vector3.ZERO
var _cible_base := Basis()
var _vitesse := Vector3.ZERO
var _raideur := 30.0
var _agite := 0.0               # amplitude de la lutte au bout des filaments
var _vise_sol := Vector3.ZERO
var _vitesse_sol := 1.0
var _taille := 0.68

# Caméra : plan fixe / mouvement simple, ou vol sur spline.
var _p0: Vector3
var _p1: Vector3
var _c0: Vector3
var _c1: Vector3
var _fov0 := 40.0
var _fov1 := 40.0
var _tc := 1.0
var _duree_c := 1.0
var _vol_p := PackedVector3Array()
var _vol_c := PackedVector3Array()
var _vol_fov := Vector2(50, 50)
var _vol_t := -1.0
var _vol_duree := 1.0


func _ready() -> void:
	if camera_jeu == null:
		queue_free()
		return
	_cam = Camera3D.new()
	_cam.name = "CameraPrologue"
	_cam.cull_mask = camera_jeu.cull_mask
	_cam.environment = camera_jeu.environment
	_cam.attributes = camera_jeu.attributes
	_cam.near = 0.02
	_cam.far = camera_jeu.far
	add_child(_cam)
	_cam.make_current()
	var we := get_parent().find_child("WorldEnvironment", true, false) as WorldEnvironment
	_env = we.environment if we else null
	if _env:
		_exposition = _env.tonemap_exposure
	if ombre:
		ombre.set_physics_process(false)
		ombre.visible = false
	_hud = get_parent().get_node_or_null("Hud")
	if _hud:
		_hud.set(&"visible", false)
	# Les nuages de la tempête cachent la lune : moins de lumière, et presque
	# plus de voile dans le brouillard devant la fenêtre (qui noyait la vitre).
	if lune:
		_lune_energie = lune.light_energy
		_lune_brouillard = lune.light_volumetric_fog_energy
		if not attend:
			lune.light_energy = _lune_energie * 0.55
			lune.light_volumetric_fog_energy = _lune_brouillard * 0.1
	_preparer_vitre()
	_preparer_mobile()
	_preparer_enfant()
	_creer_eclair()
	_construire_calque()
	if attend:
		_patienter()
		return
	Son.ambiance(&"orage", -2.0, 1.5)
	Son.musique(&"", 0.0, 1.0)
	_derouler()


## Derrière le menu : la nuit est calme, la lune claire, il pleut sur la vitre.
func _patienter() -> void:
	_couper(attente_place, attente_vise, attente_champ)
	_voile.color.a = 0.0
	_passer.visible = false
	_vitesse_tourbillon = 0.06
	_tempete.set_shader_parameter(&"calme", 1.0)
	_tempete.set_shader_parameter(&"intensite", 0.4)
	_tempete.set_shader_parameter(&"pluie", 0.7)


## Du menu au prologue, sans coupure : la caméra va à la fenêtre, le ciel se couvre.
func demarrer() -> void:
	if not attend:
		return
	attend = false
	_t = 0.0
	Son.ambiance(&"orage", -2.0, duree_lever)
	Son.musique(&"", 0.0, duree_lever)
	_passer.visible = true
	_couper(_cam.global_position, attente_vise, attente_champ)
	_plan(Vector3(1.55, 1.4, -3.45), FENETRE + Vector3(0.05, 0.07, 0.0), duree_lever, 46.0)
	_tween(self, "_vitesse_tourbillon", 0.35, duree_lever)
	var t := _tw().set_parallel(true)
	t.tween_method(func(x: float):
		_tempete.set_shader_parameter(&"calme", 1.0 - x)
		_tempete.set_shader_parameter(&"intensite", lerpf(0.4, 1.0, x)), 0.0, 1.0, duree_lever)
	if lune:
		t.tween_property(lune, "light_energy", _lune_energie * 0.55, duree_lever)
		t.tween_property(lune, "light_volumetric_fog_energy", _lune_brouillard * 0.1, duree_lever)
	if not await _attendre(duree_lever): return
	_derouler(true)


## La fenêtre à l'écran : c'est par là que l'ombre du titre s'enfuit.
func fenetre_a_l_ecran() -> Vector2:
	return _cam.unproject_position(FENETRE)


# --- Déroulé ------------------------------------------------------------------

## `enchaine` : la caméra est déjà à la fenêtre (elle vient du menu).
func _derouler(enchaine := false) -> void:
	# 1. La fenêtre : la tempête tourne autour de la lune.
	if not enchaine:
		_couper(Vector3(1.55, 1.4, -3.45), FENETRE + Vector3(0.05, 0.07, 0.0), 46.0)
	_plan(Vector3(1.5, 1.44, -3.2), FENETRE + Vector3(0.04, 0.05, 0.0), 4.5, 50.0)
	_tween(_voile, "color:a", 0.0, 2.5)
	_vitesse_tourbillon = 0.35
	if not await _attendre(2.6): return
	_lueur(0.9, 0.08)
	_flash_vitre(0.55, 0.5)
	if not await _attendre(0.7): return
	Son.jouer(&"tonnerre_loin", null, -4.0, 0.03)
	if not await _attendre(1.0): return

	# Le vol : de la fenêtre au mobile, qui se met à tourner tout seul, puis
	# vers le lit.
	_mobile_vitesse = 0.0
	_tw().tween_property(self, "_mobile_vitesse", 1.1, 2.5)
	# Le vol finit sur le mur derrière le lit, où la lampe de chevet pose
	# l'ombre de sa tête.
	var lit := Vector3(1.3, 1.15, -1.9)
	_voler([_cam.global_position, points[1], points[2], lit],
			[_c1, cibles[1], cibles[2], Vector3(0.2, 0.72, -2.55)], 6.0, 50.0, 46.0)
	_tween(self, "_vitesse_tourbillon", 0.8, 6.0)
	if not await _attendre(3.0): return
	_lueur(0.6, 0.1)
	_flash_vitre(0.35, 0.4)
	if not await _attendre(3.0): return

	# 2. Gros plan : il dort ; la lueur du tourbillon passe sur son visage.
	_couper(tete + Vector3(0.5, 0.16, 0.06), tete + Vector3(0.0, -0.01, 0.0), 30.0)
	_plan(tete + Vector3(0.42, 0.13, 0.05), tete + Vector3(0.0, -0.005, 0.0), 3.4, 28.0)
	_tween(self, "_pulsation", 1.0, 1.0)
	_tween(self, "_vitesse_tourbillon", 1.8, 3.0)
	Son.jouer(&"tonnerre_loin", null, -1.0, 0.05)
	if not await _attendre(3.2): return

	# 3. L'éclair arrache l'ombre de son corps : elle se redresse au-dessus de
	# lui, reliée par des filaments d'encre.
	_pulsation = 0.0
	Son.jouer(&"tonnerre", null, 0.0, 0.0)
	Son.jouer(&"separation", null, -3.0, 0.0)
	_flash(0.9)
	_foudre_vitre()
	_eclair.light_energy = 7.0
	# Plan depuis la pièce : le lit, le mur où était son ombre, et la fenêtre.
	_couper(Vector3(2.5, 1.3, -1.1), Vector3(0.6, 0.95, -2.8), 60.0)
	_plan(Vector3(2.45, 1.22, -1.0), Vector3(0.75, 1.1, -2.85), 7.5, 58.0)
	_ralenti(0.5, 0.35)
	_vitesse_tourbillon = 5.0
	_tempete.set_shader_parameter(&"intensite", 2.4)
	# Son ombre portée quitte le mur à l'instant où la créature se dresse :
	# c'est elle.
	if _enfant:
		_enfant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_creer_esprit()
	_creer_filaments()
	_rester_eclaire(6.0)
	_mener(Vector3(0.92, 0.62, -2.3), _face_a(Vector3(corps.x, 0, corps.z), Vector3(0.92, 0, -2.3)), 22.0, 0.0)
	if not await _attendre(1.2): return

	# Puis la tempête emporte le corps : il se défait en lumière, aspiré par
	# la fenêtre ; l'ombre s'y accroche et se fait tirer.
	Son.jouer(&"separation", null, -5.0, 0.05)
	_poussiere.emitting = true
	_tw().tween_method(_poser_emporte, 0.0, 1.0, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_esprit.call(&"jouer_action", &"arrache")
	_mener(Vector3(1.1, 0.92, -3.0), _face_a(Vector3(corps.x, 0, corps.z), Vector3(1.1, 0, -3.0)), 7.0, 0.05)
	if not await _attendre(1.6): return
	_casser(4)
	if not await _attendre(0.35): return
	_casser(0)
	if not await _attendre(0.6): return
	_casser(2)
	if not await _attendre(0.5): return
	_casser(1)
	_casser(5)
	if not await _attendre(0.55): return
	_casser(3)
	_poussiere.emitting = false

	# 4. Lâchée : la tempête retombe, l'ombre tombe à côté du lit vide.
	_ralenti(1.0, 0.6)
	_tween(self, "_vitesse_tourbillon", 0.5, 1.5)
	_tempete.set_shader_parameter(&"intensite", 0.8)
	_lacher(place_esprit)
	_plan(Vector3(2.55, 0.95, -0.7), place_esprit + Vector3(-0.15, 0.4, -0.3), 1.6, 46.0)
	if not await _attendre(1.5): return
	# Elle cherche le garçon : le pied du lit, puis l'oreiller. Il n'y a plus
	# que le lapin.
	var ici := _corps_esprit.global_position
	_cible_base = _face_a(Vector3(0.6, 0.0, -1.5), ici)
	_couper(Vector3(1.85, 1.35, -0.7), Vector3(0.75, 0.45, -2.6), 50.0)
	_plan(Vector3(1.6, 1.22, -0.9), Vector3(0.75, 0.48, -2.7), 2.2, 46.0)
	if not await _attendre(0.6): return
	_cible_base = _face_a(Vector3(0.6, 0.0, -2.75), ici)
	if not await _attendre(1.6): return
	# Elle se relève, s'approche du lit vide.
	_plan(Vector3(2.45, 0.85, -0.85), place_esprit.lerp(corps, 0.4) + Vector3(0.0, 0.2, 0.0), 2.8, 44.0)
	# Un pas le long du lit, sans y entrer (le bord du lit est vers x = 1,1).
	_marcher(Vector3(maxf(place_esprit.x, 1.3), 0.0, place_esprit.z - 0.18), 0.35)
	if not await _attendre(2.2): return

	# 5. Un dernier éclair : la lumière la brûle et la ronge — elle rétrécit.
	Son.jouer(&"tonnerre", null, -5.0, 0.08)
	_flash_vitre(0.8, 0.3)
	var t := _tw()
	t.tween_property(_eclair, "light_energy", 3.2, 0.08)
	t.tween_property(_eclair, "light_energy", 2.2, 0.15)
	t.tween_property(_eclair, "light_energy", 2.8, 0.1)
	t.tween_interval(1.6)
	t.tween_property(_eclair, "light_energy", 1.2, 0.8)
	if not await _attendre(0.12): return
	_bruler(true)
	_esprit.call(&"jouer_action", &"brule")
	_retrecir(ombre.echelle if ombre else 0.2, 1.7)
	_plan(Vector3(2.2, 0.55, -1.15), _corps_esprit.global_position + Vector3(0.0, 0.28, 0.0), 1.8, 40.0)
	if not await _attendre(1.75): return
	# Toute petite, elle court se cacher dans le noir.
	var cachette := ombre.global_position if ombre else place_esprit + Vector3(0.2, 0, -0.5)
	_esprit.call(&"arreter_action")
	var duree_fuite := _marcher(cachette, 0.9)
	_plan(Vector3(2.15, 0.5, -1.35), cachette + Vector3(0.0, 0.08, 0.0), duree_fuite + 0.4, 40.0)
	if not await _attendre(duree_fuite * 0.5): return
	_bruler(false)
	if not await _attendre(duree_fuite * 0.5 + 0.15): return
	_fondre(0.6)
	if not await _attendre(0.7): return

	# 6. La tempête se calme ; la pièce, puis l'ombre et la caméra de jeu.
	Son.ambiance(&"chambre_nuit", volume_ambiance, 4.0)
	Son.musique(&"chambre", volume_musique, 4.0)
	_tween(_eclair, "light_energy", 0.0, 3.0)
	_tween(self, "_vitesse_tourbillon", 0.12, 5.0)
	var calme := _tw().set_parallel(true)
	calme.tween_method(func(x: float):
		_tempete.set_shader_parameter(&"calme", x)
		_tempete.set_shader_parameter(&"intensite", lerpf(0.8, 0.4, x)), 0.0, 1.0, 6.0)
	calme.tween_property(self, "_mobile_vitesse", 0.0, 4.0)
	if lune:
		calme.tween_property(lune, "light_energy", _lune_energie, 5.0)
		calme.tween_property(lune, "light_volumetric_fog_energy", _lune_brouillard, 5.0)
	_afficher_titres()
	var fin := camera_jeu.global_transform
	_voler([_cam.global_position, Vector3(2.3, 1.3, -1.3), points[3], points[4], Vector3(2.1, 1.7, -1.1), fin.origin],
			[_c1, cibles[3].lerp(cachette, 0.5), cibles[3], cibles[4], cachette, fin.origin - fin.basis.z * 3.5],
			11.0, _cam.fov, camera_jeu.fov)
	if not await _attendre(11.0): return
	_terminer()


## Fin (normale ou passée) : la pièce reprend son état, l'ombre est jouable.
func _terminer() -> void:
	if _fini:
		return
	_fini = true
	Engine.time_scale = 1.0
	for t in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
	if _corps_esprit:
		_corps_esprit.queue_free()
	if _filaments:
		_filaments.queue_free()
	if _brulure:
		_brulure.queue_free()
	if _eclair:
		_eclair.queue_free()
	if _env:
		_env.tonemap_exposure = _exposition
	if _vitre:
		_vitre.material_override = _vitre_avant
	if _enfant:
		_enfant.visible = false
		_enfant.cast_shadow = _enfant_ombre_avant
		for i in _enfant.mesh.get_surface_count():
			_enfant.set_surface_override_material(i, null)
	if _couverture and _idx_corps >= 0:
		_couverture.set_blend_shape_value(_idx_corps, 0.0)
	if lune:
		lune.light_energy = _lune_energie
		lune.light_volumetric_fog_energy = _lune_brouillard
	for i in _mobile.size():
		_mobile[i].global_transform = _mobile_avant[i]
	if ombre:
		ombre.visible = true
		ombre.set_physics_process(true)
	if _hud:
		_hud.set(&"visible", true)
	Son.ambiance(&"chambre_nuit", volume_ambiance, 2.0)
	Son.musique(&"chambre", volume_musique, 3.0)
	camera_jeu.make_current()
	finished.emit()
	var t := create_tween().set_parallel(true)
	for n in [_titre, _sous_titre, _passer]:
		t.tween_property(n, "modulate:a", 0.0, 0.3)
	t.tween_property(self, "_ouverture_bandes", 0.0, 0.4)
	t.tween_property(_voile, "color:a", 0.0, 0.8)
	t.chain().tween_callback(queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if _fini or attend or _t < 0.4:
		return
	if event.is_action_pressed(&"jump") or event.is_action_pressed(&"interact") \
			or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		skipped.emit()
		_voile.color = Color(0, 0, 0, 1)
		_terminer()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _env:
		_env.tonemap_exposure = _exposition


## Attend `s` secondes réelles ; faux si le prologue a été passé entre-temps.
func _attendre(s: float) -> bool:
	await get_tree().create_timer(s, true, false, true).timeout
	return not _fini


# --- Tempête : vitre, éclair, mobile ------------------------------------------------

func _preparer_vitre() -> void:
	_tempete = ShaderMaterial.new()
	_tempete.shader = TEMPETE
	_vitre = get_parent().find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	if _vitre:
		_vitre_avant = _vitre.material_override
		_vitre.material_override = _tempete


## Le mobile au-dessus du lit : tourne autour de son fil (vent qui ne vient
## de nulle part).
func _preparer_mobile() -> void:
	var boite := AABB()
	var premier := true
	for n in get_parent().find_children("SET_Mobile*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		_mobile.append(m)
		_mobile_avant.append(m.global_transform)
		var b := m.global_transform * m.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	_mobile_pivot = Vector3(boite.get_center().x, boite.end.y, boite.get_center().z)


func _creer_eclair() -> void:
	_eclair = DirectionalLight3D.new()
	_eclair.name = "Eclair"
	_eclair.light_color = COULEUR_ECLAIR
	_eclair.light_energy = 0.0
	_eclair.shadow_enabled = true
	_eclair.shadow_blur = 0.5
	_eclair.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_eclair.directional_shadow_max_distance = 9.0
	_eclair.light_volumetric_fog_energy = 2.5
	add_child(_eclair)
	if lune:
		_eclair.global_transform = lune.global_transform
		_eclair.light_cull_mask = lune.light_cull_mask
	else:
		_eclair.look_at_from_position(Vector3(1.55, 3.0, -6.0), Vector3(0.8, 0.5, -2.5))


## Lueur brève (éclair lointain) : monte d'un coup, retombe un peu moins vite.
func _lueur(energie: float, duree: float) -> void:
	var t := _tw()
	t.tween_property(_eclair, "light_energy", energie, duree * 0.3)
	t.tween_property(_eclair, "light_energy", 0.0, duree).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _flash_vitre(force: float, duree: float) -> void:
	var t := _tw()
	t.tween_method(func(x: float): _tempete.set_shader_parameter(&"eclair", x), force, 0.0, duree) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Grand éclair dans la vitre : trait de foudre et blanc.
func _foudre_vitre() -> void:
	_tempete.set_shader_parameter(&"graine", randf() * 10.0)
	var t := _tw().set_parallel(true)
	t.tween_method(func(x: float): _tempete.set_shader_parameter(&"trait", x), 1.0, 0.0, 0.9) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_method(func(x: float): _tempete.set_shader_parameter(&"eclair", x), 1.0, 0.0, 1.2) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Flash blanc à l'écran et surexposition, qui retombent.
func _flash(force: float) -> void:
	_voile.color = Color(1, 1, 1, force)
	var t := _tw().set_parallel(true)
	t.tween_property(_voile, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if _env:
		_env.tonemap_exposure = _exposition * 3.0
		t.tween_property(_env, "tonemap_exposure", _exposition, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Pendant l'arrachement, la lumière de la tempête vacille et reste.
func _rester_eclaire(duree: float) -> void:
	var t := _tw()
	t.tween_property(_eclair, "light_energy", 1.8, 0.25)
	for k in 8:
		t.tween_property(_eclair, "light_energy", randf_range(0.8, 2.6), 0.07)
		t.tween_property(_eclair, "light_energy", randf_range(1.0, 1.8), 0.16)
	t.tween_property(_eclair, "light_energy", 0.25, maxf(duree - 2.1, 0.3))


# --- L'ombre qui se sépare -----------------------------------------------------

## Esprit d'encre animé (même animateur que celui du joueur) porté par un
## corps sans collision, mené par script (`_bouger`).
func _creer_esprit() -> void:
	# Le corps porte `echelle` comme l'ombre du jeu : l'animateur en tire la
	# longueur des foulées.
	var script := GDScript.new()
	script.source_code = "extends CharacterBody3D\nvar echelle := 1.0\n"
	script.reload()
	_corps_esprit = CharacterBody3D.new()
	_corps_esprit.set_script(script)
	_corps_esprit.name = "OmbreQuiSeSepare"
	_corps_esprit.collision_layer = 0
	_corps_esprit.collision_mask = 0
	_taille = taille_esprit
	_corps_esprit.set(&"echelle", _taille)
	_esprit = Node3D.new()
	_esprit.name = "Spirit"
	_esprit.set_script(ANIMATEUR_ESPRIT)
	var modele := MODELE_ESPRIT.instantiate()
	modele.name = "Model"
	_esprit.add_child(modele)
	_esprit.scale = Vector3.ONE * _taille
	_corps_esprit.add_child(_esprit)
	add_child(_corps_esprit)
	# Encre mate : sous l'éclair, la version brillante du jeu fait plastique.
	for m in _esprit.find_children("*", "MeshInstance3D", true, false):
		var mat := (m as MeshInstance3D).material_override as ShaderMaterial
		if mat and not _encre.has(mat):
			_encre.append(mat)
			_matifier(mat)
	# Couchée dans le corps de l'enfant : la tête vers l'oreiller, le visage
	# vers la pièce, comme lui.
	var couche := Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0))
	var pos := Vector3(corps.x, corps.y - 0.02, tete.z + 1.5 * _taille)
	_corps_esprit.global_transform = Transform3D(couche, pos)
	_mouv = Mouv.RESSORT
	_cible = pos
	_cible_base = couche
	_vitesse = Vector3.ZERO


func _matifier(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter(&"rugosite", 0.75)
	mat.set_shader_parameter(&"speculaire", 0.15)
	mat.set_shader_parameter(&"rim_strength", 0.9)


## Debout, tournée vers `point` (depuis `depuis`).
func _face_a(point: Vector3, depuis: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(-(point.x - depuis.x), -(point.z - depuis.z)))


## En l'air : l'ombre rejoint `cible` au bout d'un ressort (raideur), en se
## tournant peu à peu ; `agite` = amplitude de la lutte.
func _mener(cible: Vector3, base: Basis, raideur: float, agite: float) -> void:
	_mouv = Mouv.RESSORT
	_cible = cible
	_cible_base = base
	_raideur = raideur
	_agite = agite


## Lâchée : chute en cloche jusqu'à `sol`.
func _lacher(sol: Vector3) -> void:
	_esprit.call(&"arreter_action")
	var depart := _corps_esprit.global_position
	var duree := 0.6
	var g := 9.0
	_vitesse = Vector3((sol.x - depart.x) / duree,
			(sol.y - depart.y + 0.5 * g * duree * duree) / duree, (sol.z - depart.z) / duree)
	_vise_sol = sol
	_cible_base = _face_a(Vector3(corps.x, 0, corps.z), sol)
	_mouv = Mouv.CHUTE


func _atterrir() -> void:
	_mouv = Mouv.SOL
	_vitesse = Vector3.ZERO
	_corps_esprit.velocity = Vector3.ZERO
	_corps_esprit.set_meta(&"au_sol", true)
	_vise_sol = _corps_esprit.global_position
	Son.jouer(&"atterrissage_humain", _vise_sol, -2.0)
	# Écrasement à l'arrivée, puis il se redresse.
	var s := _taille
	var t := _tw()
	t.tween_property(_esprit, "scale", Vector3(s * 1.12, s * 0.8, s * 1.12), 0.07).set_ease(Tween.EASE_OUT)
	t.tween_property(_esprit, "scale", Vector3.ONE * s, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Au sol : va jusqu'à `but` (accélère, ralentit à l'arrivée) ; renvoie une
## estimation de la durée du trajet.
func _marcher(but: Vector3, vitesse: float) -> float:
	_mouv = Mouv.SOL
	_vise_sol = Vector3(but.x, _corps_esprit.global_position.y, but.z)
	_vitesse_sol = vitesse
	_cible_base = _face_a(Vector3(corps.x, 0, corps.z), _vise_sol)
	return _corps_esprit.global_position.distance_to(_vise_sol) / vitesse + 0.35


## Mouvement de l'ombre, à chaque image (en temps de jeu : le ralenti joue).
func _bouger(delta: float) -> void:
	if not is_instance_valid(_corps_esprit) or delta <= 0.0:
		return
	var p := _corps_esprit.global_position
	var k_rot := 5.0
	match _mouv:
		Mouv.RESSORT:
			var but := _cible + Vector3(sin(_t * 5.3), 0.6 * sin(_t * 4.1 + 1.0), cos(_t * 4.7)) * _agite
			var amorti := 2.0 * sqrt(_raideur) * 0.75
			_vitesse += ((but - p) * _raideur - _vitesse * amorti) * delta
			p += _vitesse * delta
			_corps_esprit.velocity = _vitesse
		Mouv.CHUTE:
			_vitesse.y -= 9.0 * delta
			p += _vitesse * delta
			_corps_esprit.velocity = _vitesse
			k_rot = 8.0
			if p.y <= _vise_sol.y:
				p.y = _vise_sol.y
				_corps_esprit.global_position = p
				_atterrir()
				return
		Mouv.SOL:
			var d := Vector3(_vise_sol.x - p.x, 0.0, _vise_sol.z - p.z)
			var dist := d.length()
			var voulue := Vector3.ZERO
			if dist > 0.01:
				voulue = d / dist * minf(_vitesse_sol, dist * 2.5)
			_vitesse = _vitesse.lerp(voulue, 1.0 - exp(-6.0 * delta))
			p += _vitesse * delta
			_corps_esprit.velocity = _vitesse
			k_rot = 9.0
			if _vitesse.length() > 0.08:
				_cible_base = _face_a(p + _vitesse, p)
	_corps_esprit.global_position = p
	var q := _corps_esprit.global_basis.get_rotation_quaternion()
	var q2 := _cible_base.get_rotation_quaternion()
	_corps_esprit.global_basis = Basis(q.slerp(q2, 1.0 - exp(-k_rot * delta)))


## Ralenti qui s'installe (ou s'en va) en douceur.
func _ralenti(cible: float, duree: float) -> void:
	_tw().tween_property(Engine, "time_scale", cible, duree).set_trans(Tween.TRANS_SINE)


## La lumière la ronge : elle rapetisse (taille de l'ombre du jeu).
func _retrecir(cible: float, duree: float) -> void:
	_tw().tween_method(func(x: float):
		_taille = x
		if is_instance_valid(_corps_esprit):
			_esprit.scale = Vector3.ONE * x
			_corps_esprit.set(&"echelle", x), _taille, cible, duree) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## La lumière la brûle : fumée, liseré brûlant, encre qui frémit, grésillement.
func _bruler(oui: bool) -> void:
	if oui:
		_fumee = _creer_fumee()
		_esprit.add_child(_fumee)
		var s := Son.boucle_effet(&"brulure")
		if s[0]:
			_brulure = AudioStreamPlayer.new()
			_brulure.stream = s[0]
			_brulure.bus = &"Effets"
			_brulure.volume_db = float((s[1] as Dictionary).get("gain", 0.0)) - 30.0
			add_child(_brulure)
			_brulure.play()
			_tw().tween_property(_brulure, "volume_db", _brulure.volume_db + 26.0, 0.2)
		for m in _encre:
			m.set_shader_parameter(&"rim_color", Color(1.0, 0.55, 0.3))
			m.set_shader_parameter(&"rim_strength", 0.95)
			m.set_shader_parameter(&"clarte", 0.3)       # l'écharpe
			m.set_shader_parameter(&"ripple", 0.02)
		return
	if _fumee:
		_fumee.emitting = false
	if _brulure:
		_tw().tween_property(_brulure, "volume_db", -60.0, 0.5)
	for m in _encre:
		var t := _tw()
		t.tween_method(func(x: float): m.set_shader_parameter(&"rim_strength", x), 0.95, 0.9, 0.6)
		m.set_shader_parameter(&"rim_color", Color(0.32, 0.38, 0.7))
		m.set_shader_parameter(&"clarte", 0.105)
		m.set_shader_parameter(&"ripple", 0.006)


func _creer_fumee() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 56
	p.lifetime = 1.3
	p.local_coords = false
	p.position = Vector3(0, 0.8, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.2, 0.5, 0.14)
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.4
	pm.gravity = Vector3(0, 0.35, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.4))
	courbe.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = courbe
	pm.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(0.32, 0.3, 0.36, 0.55))
	g.set_color(1, Color(0.2, 0.2, 0.24, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.1)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _texture_rond()
	quad.material = mat
	p.draw_pass_1 = quad
	p.emitting = true
	return p


func _texture_rond() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Elle se fond en flaque à sa cachette : l'ombre jouable prend sa place.
func _fondre(duree: float) -> void:
	_vitesse = Vector3.ZERO
	_corps_esprit.velocity = Vector3.ZERO
	var t := _tw()
	var s := _taille
	t.tween_property(_esprit, "scale", Vector3(s * 1.6, s * 0.04, s * 1.6), duree) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func():
		if is_instance_valid(_corps_esprit):
			_corps_esprit.visible = false
		if ombre:
			ombre.visible = true)
	Son.jouer(&"transformation_retombe", _corps_esprit.global_position, -2.0)


# --- L'enfant emporté --------------------------------------------------------------

## L'enfant (caché en jeu) est montré, avec des matériaux qui savent se
## dissoudre ; la couverture garde la forme de son corps (clé « Corps »).
func _preparer_enfant() -> void:
	_enfant = get_parent().find_child("SET_Lit_Enfant", true, false) as MeshInstance3D
	if _enfant and _enfant.mesh:
		_enfant.visible = true
		_enfant_ombre_avant = _enfant.cast_shadow
		for i in _enfant.mesh.get_surface_count():
			var src := _enfant.mesh.surface_get_material(i) as BaseMaterial3D
			var m := ShaderMaterial.new()
			m.shader = DISSOLUTION
			if src:
				m.set_shader_parameter(&"couleur", src.albedo_color)
				m.set_shader_parameter(&"rugosite", src.roughness)
				m.set_shader_parameter(&"couleurs_sommet", src.resource_name == "M_Peau")
			_enfant.set_surface_override_material(i, m)
			_mats_enfant.append(m)
	_couverture = get_parent().find_child("SET_Lit_Couverture", true, false) as MeshInstance3D
	if _couverture:
		_idx_corps = _couverture.find_blend_shape_by_name(&"Corps")
	_poussiere = _creer_poussiere()
	add_child(_poussiere)
	_poussiere.global_position = Vector3(corps.x + 0.04, corps.y + 0.08, corps.z + 0.05)
	_poser_emporte(0.0)


## 0 = l'enfant est là ; 1 = emporté (dissous, couverture à plat).
func _poser_emporte(x: float) -> void:
	_emporte = x
	for m in _mats_enfant:
		m.set_shader_parameter(&"progression", x)
	if _couverture and _idx_corps >= 0:
		_couverture.set_blend_shape_value(_idx_corps, 1.0 - smoothstep(0.2, 0.95, x))


## Poussière de lumière qui part du corps vers la fenêtre.
func _creer_poussiere() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Poussiere"
	p.amount = 260
	p.lifetime = 1.5
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 4, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.12, 0.07, 0.5)
	var vers := (FENETRE - corps).normalized()
	pm.direction = vers
	pm.spread = 22.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3.ZERO
	pm.linear_accel_min = 0.6
	pm.linear_accel_max = 1.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 1.5
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 1.0, 0.0))
	g.add_point(0.15, Color(0.95, 0.88, 1.0, 1.0))
	g.set_color(g.get_point_count() - 1, Color(0.6, 0.45, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.022, 0.022)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _texture_rond()
	mat.albedo_color = Color(1.4, 1.3, 1.6)
	quad.material = mat
	p.draw_pass_1 = quad
	return p


# --- Filaments d'encre (corps de l'enfant ↔ ombre) ----------------------------------

func _creer_filaments() -> void:
	# Encre mate : cœur noir, fin liseré lavande sur les bords.
	_mat_filament = ShaderMaterial.new()
	_mat_filament.shader = ENCRE
	_mat_filament.set_shader_parameter(&"rugosite", 0.65)
	_mat_filament.set_shader_parameter(&"speculaire", 0.25)
	_mat_filament.set_shader_parameter(&"rim_color", Color(0.75, 0.70, 1.0))
	_mat_filament.set_shader_parameter(&"rim_strength", 2.5)
	_mat_filament.set_shader_parameter(&"rim_power", 3.0)
	_mat_filament.set_shader_parameter(&"ripple", 0.0)
	_filaments = MeshInstance3D.new()
	_filaments.name = "Filaments"
	_filaments.mesh = ImmediateMesh.new()
	_filaments.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_filaments)
	_casse.clear()
	for i in NB_FILAMENTS:
		_casse.append(-1.0)
	# Les filaments partent des mains et du torse de l'ombre (os du squelette).
	var squelettes := _esprit.find_children("*", "Skeleton3D", true, false)
	_squelette = squelettes.front() as Skeleton3D if not squelettes.is_empty() else null
	_os_ombre.clear()
	for nom in ["Hand_L", "Hand_R", "Spine", "Forearm_L", "Forearm_R", "Spine"]:
		_os_ombre.append(_squelette.find_bone(nom) if _squelette else -1)


## Points d'attache sur l'enfant : son flanc côté pièce (n°0 et 3) et sa
## poitrine sous la couverture ; à l'écart du lapin, assis juste derrière
## dans l'axe de la caméra.
func _ancre_enfant(i: int) -> Vector3:
	var a: Vector3 = [Vector3(0.74, 0.68, -2.48), Vector3(0.6, 0.82, -2.39), Vector3(0.57, 0.83, -2.3),
			Vector3(0.74, 0.68, -2.54), Vector3(0.58, 0.81, -2.36), Vector3(0.63, 0.79, -2.35)][i]
	# Les attaches restent sur le garçon (ou dans la poussière qu'il devient) :
	# c'est lui que l'ombre retient, pas la fenêtre.
	return a


## Points d'attache sur l'ombre : ses mains, ses avant-bras, son torse.
func _ancre_ombre(i: int) -> Vector3:
	var os: int = _os_ombre[i] if i < _os_ombre.size() else -1
	if _squelette and os >= 0:
		var p := _squelette.global_transform * _squelette.get_bone_global_pose(os).origin
		if i == 5:
			p += _corps_esprit.global_basis.y * 0.08 * _taille
		return p
	return _corps_esprit.global_transform * (Vector3(0.0, 0.6, -0.05) * _taille / 0.68)


func _casser(i: int) -> void:
	if i >= _casse.size():
		return
	_casse[i] = _t
	var a := _ancre_enfant(i)
	var b := _ancre_ombre(i)
	var m := a.lerp(b, 0.5)
	Son.jouer(&"livre_choc" if i % 2 == 0 else &"saut_flaque", m, -10.0, 0.2)
	for k in 5:
		var g := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		var r := randf_range(0.004, 0.009)
		sphere.radius = r
		sphere.height = r * 2.0
		sphere.radial_segments = 10
		sphere.rings = 6
		g.mesh = sphere
		g.material_override = _mat_filament
		add_child(g)
		g.global_position = m
		_gouttes.append({"n": g, "v": Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 0.8), randf_range(-0.5, 0.5)),
				"vie": randf_range(0.5, 0.9)})


## Filaments d'encre : bombés à leurs attaches, très fins au milieu, une onde
## qui les parcourt ; plus tendus, plus fins. Cassés, chaque moitié se
## rétracte en fouettant vers son attache.
func _dessiner_filaments() -> void:
	if _filaments == null or not is_instance_valid(_corps_esprit):
		return
	var im := _filaments.mesh as ImmediateMesh
	im.clear_surfaces()
	var commence := false
	for i in NB_FILAMENTS:
		var s0 := 0.0
		var s1 := 1.0
		var fouet := 0.0
		if _casse[i] >= 0.0:
			var k := clampf((_t - _casse[i]) / 0.4, 0.0, 1.0)
			if k >= 1.0:
				continue
			var reste := 0.5 * (1.0 - k * k)
			s0 = reste
			s1 = 1.0 - reste
			fouet = sin(k * PI) * 0.6
		if not commence:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_filament)
			commence = true
		var a := _ancre_enfant(i)
		var b := _ancre_ombre(i)
		var l := a.distance_to(b)
		var tension := clampf(0.6 / maxf(l, 0.01), 0.4, 1.2)
		var epais: float = [1.0, 1.0, 1.25, 0.75, 0.75, 0.9][i] * 0.03 * tension
		if _casse[i] >= 0.0:
			_tube(im, a, b, 0.0, s0, epais, i, fouet)
			_tube(im, a, b, s1, 1.0, epais, i, fouet)
		else:
			_tube(im, a, b, 0.0, 1.0, epais, i, 0.0)
	if commence:
		im.surface_end()


## Point du filament i au paramètre s (0 = enfant, 1 = ombre) : courbe qui
## pend un peu, parcourue d'une onde.
func _point_filament(a: Vector3, b: Vector3, s: float, i: int, fouet: float) -> Vector3:
	var l := a.distance_to(b)
	var d := (b - a) / maxf(l, 1e-4)
	var cote := d.cross(Vector3.UP)
	if cote.length_squared() < 1e-4:
		cote = d.cross(Vector3.RIGHT)
	cote = cote.normalized()
	var dessus := cote.cross(d)
	var enveloppe := sin(PI * s)
	var phase := s * PI * 2.4 - _t * 6.5 + i * 1.3
	var p := a.lerp(b, s)
	p += Vector3.DOWN * 0.05 * l * enveloppe
	p += cote * sin(phase) * (0.018 + fouet * 0.05) * enveloppe
	p += dessus * cos(phase * 0.8 + i) * 0.012 * enveloppe
	return p


func _tube(im: ImmediateMesh, a: Vector3, b: Vector3, s0: float, s1: float, r0: float, i: int,
		fouet: float) -> void:
	const SEG := 22
	const COTES := 10
	var anneaux: Array = []
	var normales: Array = []
	var bout_libre_debut := s0 > 0.0
	var bout_libre_fin := s1 < 1.0
	for j in SEG + 1:
		var u := float(j) / SEG
		var s := lerpf(s0, s1, u)
		var p := _point_filament(a, b, s, i, fouet)
		var d := (_point_filament(a, b, minf(s + 0.01, 1.0), i, fouet)
				- _point_filament(a, b, maxf(s - 0.01, 0.0), i, fouet)).normalized()
		var x := d.cross(Vector3.UP)
		if x.length_squared() < 1e-4:
			x = d.cross(Vector3.RIGHT)
		x = x.normalized()
		var y := d.cross(x)
		# Profil : bombé aux attaches, fin au milieu ; arrondi aux bouts.
		var r := r0 * (0.45 + 0.55 * pow(absf(2.0 * s - 1.0), 2.2))
		var bord := minf(u, 1.0 - u) * SEG
		if (j == 0 and not bout_libre_debut) or (j == SEG and not bout_libre_fin):
			r *= 0.55
		if (bout_libre_debut and j == 0) or (bout_libre_fin and j == SEG):
			r *= 0.15
		elif bord < 1.5:
			r *= 0.8
		var anneau: Array = []
		var nrm: Array = []
		for k in COTES:
			var ang := TAU * k / COTES
			var n := x * cos(ang) + y * sin(ang)
			anneau.append(p + n * r)
			nrm.append(n)
		anneaux.append(anneau)
		normales.append(nrm)
	for j in SEG:
		for k in COTES:
			var k2 := (k + 1) % COTES
			for idx in [[j, k], [j + 1, k], [j + 1, k2], [j, k], [j + 1, k2], [j, k2]]:
				im.surface_set_normal(normales[idx[0]][idx[1]])
				im.surface_add_vertex(anneaux[idx[0]][idx[1]])


func _gouttes_tomber(reel: float) -> void:
	for g in _gouttes.duplicate():
		var n := g["n"] as Node3D
		g["vie"] = float(g["vie"]) - reel
		if float(g["vie"]) <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_gouttes.erase(g)
			continue
		var v: Vector3 = g["v"]
		v.y -= 4.0 * reel
		g["v"] = v
		n.global_position += v * reel
		n.scale = Vector3.ONE * clampf(float(g["vie"]) / 0.3, 0.0, 1.0)


# --- Caméra et écran -------------------------------------------------------------

func _couper(pos: Vector3, cible: Vector3, fov: float) -> void:
	_vol_t = -1.0
	_p0 = pos
	_p1 = pos
	_c0 = cible
	_c1 = cible
	_fov0 = fov
	_fov1 = fov
	_tc = 1.0
	_cam.fov = fov
	_cam.look_at_from_position(pos, cible)


func _plan(pos: Vector3, cible: Vector3, duree: float, fov: float) -> void:
	if _vol_t >= 0.0:
		_couper(_cam.global_position, _c1, _cam.fov)
	var e := _tc * _tc * (3.0 - 2.0 * _tc)
	_p0 = _p0.lerp(_p1, e)
	_c0 = _c0.lerp(_c1, e)
	_fov0 = _cam.fov
	_p1 = pos
	_c1 = cible
	_fov1 = fov
	_duree_c = maxf(duree, 0.01)
	_tc = 0.0


## Vol continu sur une spline (Catmull-Rom) qui passe par `pts`, en regardant
## une spline qui passe par `cbl`.
func _voler(pts: Array, cbl: Array, duree: float, fov_a: float, fov_b: float) -> void:
	_vol_p = PackedVector3Array(pts)
	_vol_c = PackedVector3Array(cbl)
	_vol_fov = Vector2(fov_a, fov_b)
	_vol_duree = duree
	_vol_t = 0.0


func _spline(p: PackedVector3Array, s: float) -> Vector3:
	var n := p.size() - 1
	var x := s * n
	var i := mini(floori(x), n - 1)
	var f := x - i
	return p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, n)], f)


func _process(delta: float) -> void:
	var reel := delta / maxf(Engine.time_scale, 0.001)
	_t += reel
	if _fini or _cam == null:
		return
	if _vol_t >= 0.0:
		_vol_t += reel
		var u := clampf(_vol_t / _vol_duree, 0.0, 1.0)
		var s := u - 0.6 * sin(TAU * u) / TAU
		var pos := _spline(_vol_p, s)
		_c1 = _spline(_vol_c, s)
		if pos.distance_squared_to(_c1) > 1e-6:
			_cam.look_at_from_position(pos, _c1)
		_cam.fov = lerpf(_vol_fov.x, _vol_fov.y, smoothstep(0.0, 1.0, s))
	else:
		_tc = minf(_tc + reel / _duree_c, 1.0)
		var e := _tc * _tc * (3.0 - 2.0 * _tc)
		_cam.look_at_from_position(_p0.lerp(_p1, e), _c0.lerp(_c1, e))
		_cam.fov = lerpf(_fov0, _fov1, e)
	# Bandes : entrent au début, sortent à la toute fin.
	if attend:
		# La caméra respire.
		_cam.global_position = attente_place + Vector3(0.05 * sin(_t * 0.21), 0.025 * sin(_t * 0.33), 0.0)
	else:
		_ouverture_bandes = minf(_ouverture_bandes + reel / 0.8, 1.0)
	var h := get_viewport().get_visible_rect().size.y * bandes * _ouverture_bandes
	_haut.size.y = h
	_bas.offset_top = -h
	# Tempête, mobile, lueur sur le visage, filaments, gouttes.
	_phase += _vitesse_tourbillon * reel
	_tempete.set_shader_parameter(&"phase", _phase)
	if _pulsation > 0.0:
		var p := 0.5 + 0.5 * sin(_t * 2.6) * sin(_t * 1.1 + 0.6)
		_eclair.light_energy = _pulsation * (0.15 + 0.55 * p)
		_tempete.set_shader_parameter(&"intensite", 1.0 + 1.2 * p * _pulsation)
	_mobile_angle += _mobile_vitesse * reel
	if not _mobile.is_empty():
		var balance := Basis(Vector3.RIGHT, 0.06 * _mobile_vitesse * sin(_t * 1.7)) * Basis(Vector3.UP, _mobile_angle)
		var tour := Transform3D(Basis(), _mobile_pivot) * Transform3D(balance, Vector3.ZERO) \
				* Transform3D(Basis(), -_mobile_pivot)
		for i in _mobile.size():
			_mobile[i].global_transform = tour * _mobile_avant[i]
	_bouger(delta)
	_dessiner_filaments()
	_gouttes_tomber(reel)


func _tween(objet: Object, propriete: String, valeur: Variant, duree: float) -> void:
	if duree <= 0.0:
		objet.set_indexed(propriete, valeur)
		return
	_tw().tween_property(objet, propriete, valeur, duree)


## Tween en temps réel, arrêté si le prologue est passé.
func _tw() -> Tween:
	var t := create_tween().set_ignore_time_scale(true)
	_tweens.append(t)
	return t


func _construire_calque() -> void:
	_calque = CanvasLayer.new()
	_calque.layer = 6
	add_child(_calque)
	_haut = _rect(Color.BLACK, Control.PRESET_TOP_WIDE)
	_bas = _rect(Color.BLACK, Control.PRESET_BOTTOM_WIDE)
	_titre = _texte(titre, 44, 0.62)
	_sous_titre = _texte(sous_titre, 20, 0.70)
	_voile = _rect(Color.BLACK, Control.PRESET_FULL_RECT)
	_passer = Label.new()
	# La touche seule, comme ailleurs (zéro texte).
	_passer.text = Hud.key_label(&"jump")
	_passer.add_theme_font_size_override(&"font_size", 15)
	_passer.modulate = Color(1, 1, 1, 0.0)
	_passer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_passer.offset_left = -90
	_passer.offset_top = -34
	_calque.add_child(_passer)
	create_tween().tween_property(_passer, "modulate:a", 0.55, 1.0).set_delay(2.0)


func _afficher_titres() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_titre, "modulate:a", 1.0, 1.6).set_delay(0.8)
	t.tween_property(_titre, "modulate:a", 0.0, 1.4).set_delay(5.0)
	t.tween_property(_sous_titre, "modulate:a", 0.75, 1.6).set_delay(1.6)
	t.tween_property(_sous_titre, "modulate:a", 0.0, 1.4).set_delay(5.2)


func _rect(couleur: Color, preset: Control.LayoutPreset) -> ColorRect:
	var r := ColorRect.new()
	r.color = couleur
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(preset)
	_calque.add_child(r)
	return r


func _texte(contenu: String, taille: int, hauteur: float) -> Label:
	var l := Label.new()
	l.text = contenu
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", taille)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.anchor_top = hauteur
	l.anchor_bottom = hauteur
	l.modulate = Color(1, 1, 1, 0.0)
	_calque.add_child(l)
	return l
