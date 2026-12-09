extends "res://scripts/levels/test_level.gd"
## Pièce de test de la lumière (touche 5) : tout se joue sur l'intensité reçue.
##
##   Abri (gauche)      : toit sur poteaux, dessous le noir total -> F possible.
##   Variateur (centre) : lampe suspendue réglable (Page haut / Page bas) ; du
##                        centre au bord, de la brûlure à la pénombre.
##   Projecteur (droite): faisceau très fort : l'ombre y fond en un éclair, plus
##                        lentement sur le bord du cône.
##   Rampe (devant)     : cinq spots d'intensité croissante (×1 à ×16), pour
##                        comparer les vitesses de fonte côte à côte.
##   Partout ailleurs   : pénombre (lumière d'ambiance faible, sans danger).
##
## Le panneau de debug de la lumière (F1 dans toutes les pièces) est ouvert
## dès l'arrivée : F2 invincible, F3 carte de lumière au sol, F4 rayons du
## capteur ; seuils et lampes réglables à la souris, part de chaque lampe,
## courbe, téléportation vers les postes.

const COULEUR_SOL := Color(0.42, 0.42, 0.45)
const COULEUR_DECOR := Color(0.2, 0.19, 0.22)

## Énergie de la lampe du variateur au départ, et pas d'un appui.
@export var variateur_depart := 1.0
@export var variateur_pas := 0.25
@export var variateur_max := 6.0

## Postes de téléportation du panneau de debug.
const POSTES := {
	"Abri": Vector3(-5.2, 0.05, -1.0),
	"Pénombre": Vector3(-2.5, 0.05, 2.5),
	"Variateur": Vector3(0.0, 0.05, -1.0),
	"Projecteur": Vector3(5.2, 0.05, -1.0),
	"Rampe ×1": Vector3(-4.0, 0.05, 3.9),
	"Rampe ×16": Vector3(4.0, 0.05, 3.9),
}
## Énergie du premier spot de la rampe (les suivants doublent).
@export var rampe_base := 0.6

var _lampe_variateur: OmniLight3D


func _ready() -> void:
	super()
	_construire_salle()
	_construire_lumieres()
	_construire_rampe()
	debug_lumiere_ouvert = true
	# Ici, F1 ne fait qu'afficher / masquer le panneau : pas d'éclairage de
	# debug, qui fausserait ce qu'on vient regarder.
	debug_ambient_energy = _env.ambient_light_energy


func _postes_debug() -> Dictionary:
	return POSTES


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match (event as InputEventKey).physical_keycode:
			KEY_PAGEUP:
				_regler_variateur(variateur_pas)
				return
			KEY_PAGEDOWN:
				_regler_variateur(-variateur_pas)
				return
	super(event)


func _regler_variateur(delta_energie: float) -> void:
	var e := clampf(_lampe_variateur.light_energy + delta_energie, 0.0, variateur_max)
	_lampe_variateur.light_energy = e
	_lampe_variateur.visible = e > 0.0


# --- Construction -----------------------------------------------------------

func _construire_salle() -> void:
	_boite("Sol", Vector3(16, 0.2, 10), Vector3(0, -0.1, 0), COULEUR_SOL)
	_boite("MurFond", Vector3(16, 3.0, 0.3), Vector3(0, 1.5, -5.15), COULEUR_DECOR)
	_boite("MurGauche", Vector3(0.3, 3.0, 10), Vector3(-8.15, 1.5, 0), COULEUR_DECOR)
	# Abri : toit à 2,2 m (la forme humaine, 1,6 m, s'y redresse).
	var abri := Vector3(-5.2, 0, -1.0)
	_boite("AbriToit", Vector3(3.2, 0.15, 3.2), abri + Vector3(0, 2.25, 0), COULEUR_DECOR)
	for c in [Vector3(-1.45, 0, -1.45), Vector3(1.45, 0, -1.45), Vector3(-1.45, 0, 1.45), Vector3(1.45, 0, 1.45)]:
		_boite("AbriPoteau", Vector3(0.15, 2.2, 0.15), abri + c + Vector3(0, 1.1, 0), COULEUR_DECOR)
	# Un tabouret sous la lampe du variateur : une petite ombre portée dans le dégradé.
	_boite("Tabouret", Vector3(0.8, 0.6, 0.8), Vector3(1.2, 0.3, 0.6), COULEUR_DECOR)
	_etiquette("ABRI\nnoir total", abri + Vector3(0, 2.8, 0))
	_etiquette("VARIATEUR\nPage haut / Page bas", Vector3(0, 3.9, -1.0))
	_etiquette("PROJECTEUR", Vector3(5.2, 3.2, -1.0))


func _construire_lumieres() -> void:
	# Lueur diffuse venue d'en haut (comme la lune renvoyée par le plafond de
	# la chambre) : comptée comme elle éclaire, assez faible pour n'être que
	# de la pénombre ; l'abri la bloque.
	var ambiance := DirectionalLight3D.new()
	ambiance.name = "Ambiance"
	ambiance.light_color = Color(0.45, 0.52, 0.75)
	ambiance.light_energy = 0.12
	ambiance.shadow_enabled = true
	ambiance.shadow_blur = 2.0
	ambiance.light_specular = 0.0
	ambiance.rotation_degrees = Vector3(-80, 15, 0)
	add_child(ambiance)
	ambiance.add_to_group(LightSensor.LIGHT_GROUP)

	_lampe_variateur = OmniLight3D.new()
	_lampe_variateur.name = "LampeVariateur"
	_lampe_variateur.light_color = Color(1.0, 0.78, 0.5)
	_lampe_variateur.light_energy = variateur_depart
	_lampe_variateur.omni_range = 6.0
	_lampe_variateur.omni_attenuation = 1.0
	_lampe_variateur.shadow_enabled = true
	_lampe_variateur.position = Vector3(0, 3.2, -1.0)
	add_child(_lampe_variateur)
	_lampe_variateur.add_to_group(LightSensor.LIGHT_GROUP)
	_boite("Ampoule", Vector3(0.2, 0.2, 0.2), _lampe_variateur.position + Vector3(0, 0.15, 0), Color(1, 0.9, 0.7), false)

	var projecteur := SpotLight3D.new()
	projecteur.name = "Projecteur"
	projecteur.light_color = Color(1.0, 0.95, 0.85)
	projecteur.light_energy = 30.0
	projecteur.spot_range = 9.0
	projecteur.spot_attenuation = 1.0
	projecteur.spot_angle = 22.0
	projecteur.spot_angle_attenuation = 1.5
	projecteur.shadow_enabled = true
	projecteur.position = Vector3(5.2, 5.5, -1.0)
	projecteur.rotation_degrees = Vector3(-90, 0, 0)
	add_child(projecteur)
	projecteur.add_to_group(LightSensor.LIGHT_GROUP)


## Cinq spots en ligne, chacun deux fois plus fort que le précédent.
func _construire_rampe() -> void:
	for i in 5:
		var spot := SpotLight3D.new()
		spot.name = "Rampe_x%d" % (1 << i)
		spot.light_color = Color(1.0, 0.85, 0.6)
		spot.light_energy = rampe_base * (1 << i)
		spot.spot_range = 5.0
		spot.spot_attenuation = 1.0
		spot.spot_angle = 14.0
		spot.spot_angle_attenuation = 1.0
		spot.shadow_enabled = false
		spot.position = Vector3(-4.0 + i * 2.0, 3.5, 3.9)
		spot.rotation_degrees = Vector3(-90, 0, 0)
		add_child(spot)
		spot.add_to_group(LightSensor.LIGHT_GROUP)
		_etiquette("×%d" % (1 << i), Vector3(-4.0 + i * 2.0, 0.6, 4.8))


func _boite(nom: String, taille: Vector3, pos: Vector3, couleur: Color, solide := true) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = nom
	var box := BoxMesh.new()
	box.size = taille
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.roughness = 0.85
	if not solide:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override = mat
	mesh.position = pos
	add_child(mesh)
	if solide:
		var corps := StaticBody3D.new()
		var forme := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = taille
		forme.shape = shape
		corps.add_child(forme)
		mesh.add_child(corps)


func _etiquette(texte: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texte
	l.font_size = 64
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.85, 0.85, 0.9, 0.8)
	l.position = pos
	add_child(l)
