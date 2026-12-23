extends Piece
## Les canalisations, de la bonde de la salle de bain à l'évier de la cuisine :
## suivre la lumière. Conception : docs/maison_tutoriel.md (« Canalisations »).
##
## Décor : `assets/levels/canalisations/canalisations.glb` (Blender,
## `tools/blender/canalisations.py`). Les tuyaux, vus en coupe, dans le noir
## total. On arrive par la bonde (Entree_Bonde) et on tombe dans le tuyau haut.
##
## - Deux embranchements. À chacun, un cul-de-sac sous une grille où tombe la
##   lune (froide) ; l'autre côté mène plus loin. Le dernier finit par une
##   montée vers l'évier : la lumière chaude de la cuisine tombe du siphon,
##   avec le ronron du frigo.
## - Ces filets sont faibles (la pénombre) : on les suit sans danger.
## - La lumière et le ronron de la cuisine n'y sont que si la cuisine a le
##   courant (le fusible de la cave).
## Aucun texte.

## Volume du ronron de la cuisine, entendu par le siphon.
@export var volume_cuisine_db := -10.0
## Volume du glouglou de l'eau qui court dans le réseau.
@export var volume_glouglou_db := -8.0

## Gouttes de pluie qui tombent par chaque grille (il pleut dehors), par
## seconde. Décor : le capteur de lumière ignore les particules.
@export var gouttes_par_grille := 1.2

const RONRON := "res://assets/audio/ambiance/cuisine.ogg"
## Les grilles : (repère du sol en dessous, hauteur de la grille). Mêmes
## mesures que tools/blender/canalisations.py.
const GRILLES := [["Tuyau_Haut_Grille", 3.3], ["Tuyau_Bas_Grille", 3.3]]


func _entrer() -> void:
	Son.ambiance(&"", 0.0, 1.5)


func _preparer() -> void:
	_preparer_glouglou()
	var courant := Monde.fusible() == &"cuisine"
	var lum := find_child("LUM_Cuisine_Evier", true, false) as Light3D
	if lum:
		lum.visible = courant
	if courant:
		_preparer_ronron()
	for g in GRILLES:
		_preparer_gouttes(g[0], g[1])


## Des gouttes qui tombent de la grille jusqu'au fond du tuyau, dans le filet
## de lune : on voit la pluie du dehors, sans rien changer au jeu.
func _preparer_gouttes(repere: String, haut: float) -> void:
	var sol := find_child(repere, true, false) as Node3D
	if sol == null:
		return
	var chute := haut - sol.global_position.y
	var p := GPUParticles3D.new()
	p.name = "Gouttes_" + repere
	p.lifetime = sqrt(2.0 * chute / 9.8)
	p.amount = maxi(2, ceili(gouttes_par_grille * p.lifetime * 2.0))
	p.amount_ratio = 0.5
	p.randomness = 1.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-0.2, -chute - 0.2, -0.2), Vector3(0.4, chute + 0.4, 0.4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.06, 0.0, 0.04)
	m.direction = Vector3.DOWN
	m.spread = 0.0
	m.initial_velocity_min = 0.0
	m.initial_velocity_max = 0.0
	m.gravity = Vector3(0.0, -9.8, 0.0)
	p.process_material = m
	# Une goutte : un trait fin et clair, étiré par la vitesse.
	var forme := QuadMesh.new()
	forme.size = Vector2(0.006, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.82, 0.95, 0.55)
	mat.roughness = 0.1
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	forme.material = mat
	p.draw_pass_1 = forme
	add_child(p)
	p.global_position = Vector3(sol.global_position.x, haut, sol.global_position.z)


## Le glouglou de l'eau dans le réseau, au milieu des tuyaux.
func _preparer_glouglou() -> void:
	var tuyaux := find_child("SET_Tuyaux", true, false) as MeshInstance3D
	if tuyaux:
		Son.poser_boucle("ambiance/glouglou", self, (tuyaux.global_transform * tuyaux.get_aabb()).get_center(),
				volume_glouglou_db, 2.5)


## Le ronron du frigo et le bourdonnement de la cuisine, en haut du siphon.
func _preparer_ronron() -> void:
	var marque := find_child("ZONE_Sortie_Evier", true, false) as Node3D
	if marque == null or not ResourceLoader.exists(RONRON):
		return
	var flux := load(RONRON) as AudioStream
	if flux is AudioStreamOggVorbis:
		(flux as AudioStreamOggVorbis).loop = true
	var son := AudioStreamPlayer3D.new()
	son.name = "RonronCuisine"
	son.stream = flux
	son.volume_db = volume_cuisine_db
	son.unit_size = 1.5
	son.bus = Son.BUS_AMBIANCE if AudioServer.get_bus_index(Son.BUS_AMBIANCE) >= 0 else &"Master"
	son.autoplay = true
	add_child(son)
	son.global_position = marque.global_position + Vector3(0.0, 0.8, 0.0)
