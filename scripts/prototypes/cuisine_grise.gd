extends PieceGrise
## Prototype gris de la cuisine refaite (refonte du 23/12) : des blocs, la
## vraie lumière du frigo et le nouveau « s'étirer » (maintenir et diriger).
## Rien n'est définitif sauf les cotes, prises de la carte de la maison
## (tools/plans/carte_maison.py, voir docs/refonte_maison.md).
##
## Parcours : le robinet (sur le plan de travail) → le noir derrière la porte
## du frigo entrouvert → debout, on l'ouvre en grand (E) : la lumière rasante
## allonge toutes les ombres, on apprend à s'étirer → le tabouret, poussé dans
## la lumière en restant caché derrière lui → son ombre file sous la porte de
## la cave, au jour trop fin pour la flaque → on s'y étire.
##
## Les cotes sont dans le repère de la carte (x vers la droite, y vers la
## façade, en mètres) ; `_m` les passe dans celui de la pièce.

const ORIGINE := Vector2(6.4, 2.0)
const TAILLE := Vector2(4.6, 4.0)
const HAUTEUR := 2.5

const PORTE_CAVE := Vector2(5.3, 5.9)      # y du bas et du haut de l'ouverture
const LAMPE := Vector3(10.5, 3.7, 0.34)    # x, y, hauteur
const CHARNIERE := Vector2(10.33, 4.05)
const BATTANT := 0.68
const TABOURET := Vector2(9.0, 5.0)
const TABOURET_RAYON := 0.17
const TABOURET_HAUTEUR := 0.45

## Jour sous la porte de la cave (m). La flaque en fait 6 cm, étirée 8 mm.
@export var jour: float = 0.015
@export var angle_entrouvert: float = 35.0
@export var angle_ouvert: float = 110.0
@export var energie_frigo: float = 16.0

var frigo_ouvert := false
var reussi := false
var tabouret: CharacterBody3D
var lampe: OmniLight3D

var _battant: Node3D
var _corps_battant: StaticBody3D
var _poignee: Interactable


func _init() -> void:
	origine = ORIGINE


func _preparer() -> void:
	_murs()
	_meubles()
	_frigo()
	_tabouret()
	_sortie()
	_camera()
	ombre.poser_depart(Transform3D(Basis.IDENTITY, _m(8.85, 5.6, 0.92)))
	ombre.died.connect(_sur_mort)
	ombre.etirement_fini.connect(func(passe: bool):
		if passe:
			ombre.sonder_etirement = false)


func _entrer() -> void:
	ombre.peut_etirer = false
	ombre.sonder_etirement = false
	_message("Prototype gris de la cuisine.  R : tout recommencer", Control.PRESET_TOP_RIGHT, 16)


# --- Le frigo ---------------------------------------------------------------------

func angle_battant() -> float:
	return -rad_to_deg(_battant.rotation.y)


func poser_angle(angle: float) -> void:
	_battant.rotation.y = -deg_to_rad(angle)


## Point à `r` m de la charnière, à l'angle `angle` du battant.
func _autour(angle: float, r: float) -> Vector3:
	var a := deg_to_rad(angle)
	return _m(CHARNIERE.x - r * sin(a), CHARNIERE.y - r * cos(a))


## Debout derrière la porte, on la tire en reculant : le battant fait écran
## tout du long. Puis un plan court : les ombres s'allongent, la nôtre aussi.
func _ouvrir_frigo(_o: ShadowController) -> void:
	if frigo_ouvert:
		return
	frigo_ouvert = true
	_poignee.monitorable = false
	var contact := ombre.geste_vers(_poignee.global_position)
	ombre.bloquer_commandes(30.0)   # après le geste, qui fixe sa propre durée
	await get_tree().create_timer(contact).timeout
	_corps_battant.collision_layer = PHYS_OCCULTEUR
	var cin := Cinematique.new()
	cin.name = "CinematiqueFrigo"
	var cam := get_viewport().get_camera_3d()
	if cam:
		niveau.add_child(cin)
		cin.demarrer(cam)
		cin.plan(_m(7.1, 2.5, 1.0), _m(8.7, 3.7, 0.1), 1.0, 55.0)
		await get_tree().create_timer(1.0).timeout
	var depuis := ombre.global_position
	var t := create_tween()
	t.tween_method(func(x: float) -> void:
		var a := lerpf(angle_entrouvert, angle_ouvert, x)
		poser_angle(a)
		var arc := _autour(a + 22.0, 0.6)
		arc.y = depuis.y
		ombre.placer(depuis.lerp(arc, minf(x * 4.0, 1.0)), _poignee.global_position),
		0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	_corps_battant.collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
	if cam:
		await get_tree().create_timer(1.0).timeout
		cin.plan(_m(9.3, 4.35, 0.55) + Vector3(-0.15, 0, 0.2), func(): return ombre.global_position + Vector3.UP * 0.1, 1.0, 45.0)
		cin.texte("Plus la lumière est basse, plus une ombre est longue.", 3.4)
		await get_tree().create_timer(1.0).timeout
	ombre.pulser(2, 1.2)
	ombre.peut_etirer = true
	ombre.sonder_etirement = true
	if cam:
		await get_tree().create_timer(1.8).timeout
		await cin.terminer(0.9)
	ombre.debloquer_commandes()


# --- Fin, mort ----------------------------------------------------------------------

func _sur_mort() -> void:
	# Le tabouret resté en pleine lumière ne serait plus à portée.
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		remettre_les_objets(get_tree())


func _arrivee() -> void:
	if ombre.etiree:
		await ombre.etirement_fini
	reussi = true
	if arrivee == &"bonde":           # on joue la refonte à la suite
		_changer_de_scene("res://scenes/prototypes/salon_refonte.tscn", &"cuisine")
		return
	ombre.bloquer_commandes(3600.0)
	_message("La cave est derrière : le prototype s'arrête ici.\nR pour recommencer", Control.PRESET_CENTER, 30)


# --- Les blocs -----------------------------------------------------------------------

func _murs() -> void:
	var x0 := ORIGINE.x
	var x1 := x0 + TAILLE.x
	var y0 := ORIGINE.y
	var y1 := y0 + TAILLE.y
	var mur := Color(0.42, 0.44, 0.48)
	_bloc("Sol", x0 - 1.3, x1 + 0.1, y0 - 0.1, y1 + 0.1, -0.1, 0.0, Color(0.4, 0.38, 0.36))
	_bloc("Mur_Fond", x0 - 1.3, x1 + 0.1, y1, y1 + 0.12, 0.0, HAUTEUR, mur)
	_bloc("Mur_Droit", x1, x1 + 0.12, y0, y1, 0.0, HAUTEUR, mur)
	_bloc("Mur_Gauche", x0 - 0.12, x0, y0, PORTE_CAVE.x, 0.0, HAUTEUR, mur)
	_bloc("Mur_Gauche_Bout", x0 - 0.12, x0, PORTE_CAVE.y, y1, 0.0, HAUTEUR, mur)
	_bloc("Linteau", x0 - 0.12, x0, PORTE_CAVE.x, PORTE_CAVE.y, 2.0, HAUTEUR, mur)
	# Côté caméra : ils arrêtent la lumière et l'ombre, on ne les voit pas.
	_fantome(_bloc("Mur_Avant", x0, x1, y0 - 0.12, y0, 0.0, HAUTEUR, mur))
	_fantome(_bloc("Plafond", x0 - 1.3, x1, y0, y1, HAUTEUR, HAUTEUR + 0.1, mur))
	# Le palier de la cave, derrière la porte.
	_bloc("Palier_Fond", x0 - 1.12, x0 - 1.0, 5.15, y1, 0.0, HAUTEUR, mur)
	_bloc("Palier_Cote", x0 - 1.12, x0 - 0.12, 5.03, 5.15, 0.0, HAUTEUR, mur)
	# La porte de la cave et son jour trop fin.
	_bloc("Porte_Cave", x0 - 0.05, x0, PORTE_CAVE.x, PORTE_CAVE.y, jour, 2.0, Color(0.62, 0.5, 0.36))


func _meubles() -> void:
	var meuble := Color(0.3, 0.32, 0.36)
	_bloc("Plan_Travail", 7.5, 11.0, 5.4, 6.0, 0.0, 0.9, meuble)
	_bloc("Robinet", 8.82, 8.88, 5.82, 5.9, 0.9, 1.12, Color(0.6, 0.65, 0.7))
	# Trois objets dans le faisceau : leurs ombres s'allongent à l'ouverture.
	# Aucune ne va vers la porte de la cave.
	_cylindre("Bouteille", 8.9, 3.35, 0.045, 0.32, meuble)
	_bloc("Caisse", 7.8, 8.05, 2.7, 2.95, 0.0, 0.24, meuble)
	_cylindre("Seau", 7.7, 3.6, 0.09, 0.3, meuble)


func _frigo() -> void:
	var blanc := Color(0.4, 0.43, 0.48)
	_bloc("Frigo_Haut", 10.35, 11.0, 3.35, 4.05, 1.56, 1.6, blanc)
	_bloc("Frigo_Bas", 10.35, 11.0, 3.35, 4.05, 0.0, 0.05, blanc)
	_bloc("Frigo_Cote_1", 10.35, 11.0, 3.35, 3.39, 0.05, 1.56, blanc)
	_bloc("Frigo_Cote_2", 10.35, 11.0, 4.01, 4.05, 0.05, 1.56, blanc)
	lampe = OmniLight3D.new()
	lampe.name = "LUM_Frigo"
	lampe.add_to_group(LightSensor.LIGHT_GROUP)
	lampe.light_energy = energie_frigo
	lampe.light_color = Color(1.0, 0.92, 0.8)
	lampe.omni_range = 9.0
	lampe.omni_attenuation = 1.0
	lampe.shadow_enabled = true
	lampe.shadow_bias = 0.03
	add_child(lampe)
	lampe.position = _m(LAMPE.x, LAMPE.y, LAMPE.z)
	# L'ampoule qu'on voit (pas d'ombre : elle est la source).
	var verre := MeshInstance3D.new()
	verre.name = "Ampoule"
	var boule := SphereMesh.new()
	boule.radius = 0.03
	boule.height = 0.06
	verre.mesh = boule
	verre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = lampe.light_color
	mat.emission_energy_multiplier = 4.0
	verre.material_override = mat
	add_child(verre)
	verre.position = lampe.position
	# Le battant : un pivot, la porte le long de +z, la poignée côté -x (dehors).
	_battant = Node3D.new()
	_battant.name = "Battant"
	add_child(_battant)
	_battant.position = _m(CHARNIERE.x, CHARNIERE.y)
	var porte := _boite("Porte_Frigo", Vector3(0.04, 1.59, BATTANT + 0.03), blanc)
	_battant.add_child(porte)
	porte.position = Vector3(0.0, 0.805, (BATTANT - 0.03) * 0.5)
	_corps_battant = porte.get_child(0) as StaticBody3D
	var barre := _boite("Barre", Vector3(0.03, 0.3, 0.03), Color(0.85, 0.65, 0.2), false)
	_battant.add_child(barre)
	barre.position = Vector3(-0.05, 0.4, BATTANT - 0.07)
	_poignee = Interactable.new()
	_poignee.name = "Poignee"
	_poignee.requires_human_form = true
	_poignee.prompt = "Ouvrir"
	_poignee.prompt_height = 0.25
	_poignee.add_child(_sphere(0.28))
	_battant.add_child(_poignee)
	_poignee.position = Vector3(-0.08, 0.3, BATTANT - 0.1)
	_poignee.interacted.connect(_ouvrir_frigo)
	poser_angle(angle_entrouvert)


func _tabouret() -> void:
	tabouret = CharacterBody3D.new()
	tabouret.name = "Tabouret"
	tabouret.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	tabouret.collision_layer = PHYS_MONDE
	tabouret.collision_mask = PHYS_MONDE
	add_child(tabouret)
	tabouret.position = _m(TABOURET.x, TABOURET.y)
	retenir_depart(tabouret)
	# Plein : un tabouret à pieds laisserait passer la lumière sous l'assise.
	var visuel := _rond("Visuel", TABOURET_RAYON, TABOURET_HAUTEUR, Color(0.62, 0.45, 0.25), PHYS_OCCULTEUR)
	tabouret.add_child(visuel)
	visuel.position.y = TABOURET_HAUTEUR * 0.5
	var forme := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = TABOURET_RAYON * 0.95
	cyl.height = TABOURET_HAUTEUR * 0.9
	forme.shape = cyl
	forme.position.y = TABOURET_HAUTEUR * 0.5 + 0.01
	tabouret.add_child(forme)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.5
	var zone := _sphere(0.22)
	zone.position.y = 0.15
	prise.add_child(zone)
	tabouret.add_child(prise)


func _sortie() -> void:
	var zone := ExitZone.new()
	zone.name = "Sortie_Cave"
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.88, 0.8, 0.8)
	forme.shape = boite
	zone.add_child(forme)
	add_child(zone)
	zone.position = _m(ORIGINE.x - 0.54, 5.58, 0.4)
	zone.reached.connect(_arrivee)


func _camera() -> void:
	var cam := FixedCamera.new()
	cam.name = "CamCuisine"
	cam.fov = 56.0
	cam.position = _m(9.95, 1.15, 2.75)
	cam.aim_point = _m(8.55, 4.15, 0.25)
	cam.max_drift = 0.3
	cam.target = ombre
	add_child(cam)
	var zone := CameraZone.new()
	zone.name = "ZoneCuisine"
	zone.camera = cam
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(6.2, 3.0, 4.6)
	forme.shape = boite
	zone.add_child(forme)
	zone.position = Vector3(1.8, 1.2, -2.0)
	add_child(zone)
