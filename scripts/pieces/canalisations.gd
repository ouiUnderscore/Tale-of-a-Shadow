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

const RONRON := "res://assets/audio/ambiance/cuisine.ogg"


func _entrer() -> void:
	Son.ambiance(&"", 0.0, 1.5)


func _preparer() -> void:
	var courant := Monde.fusible() == &"cuisine"
	var lum := find_child("LUM_Cuisine_Evier", true, false) as Light3D
	if lum:
		lum.visible = courant
	if courant:
		_preparer_ronron()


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
