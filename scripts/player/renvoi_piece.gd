class_name RenvoiPiece
extends Node3D
## Lumière renvoyée par la pièce : celle que les murs, le sol éclairé et le
## plafond se renvoient, sans direction propre. À l'écran, c'est la lumière
## ambiante de l'environnement, assombrie sous les meubles par l'occlusion
## ambiante (SSAO).
##
## Pour le capteur (LightSensor), un point en reçoit `light_energy` ×
## luminance de `light_color` × son OUVERTURE : la part de la demi-sphère
## au-dessus de lui qui n'est pas couverte par un dessous de meuble (surface
## tournée vers le bas : plateau, sommier, tapis…). Un mur ne couvre pas :
## il renvoie lui aussi la lumière, s'il est lui-même à découvert (le fond
## d'un bureau, sous le plateau, ne renvoie rien). Résultat : pénombre
## partout à découvert, coins compris ; noir total seulement sous les meubles.
##
## À mettre dans le groupe `shadow_light` (LightSensor.LIGHT_GROUP), comme les
## autres lumières. Métadonnée `capteur_ignore` : comme pour une lumière
## (plafond et murs fantômes, qui ne couvrent rien à l'écran).

@export var light_energy: float = 0.05
@export var light_color: Color = Color.WHITE
## Distance jusqu'où on cherche un dessous de meuble au-dessus du point.
@export var portee: float = 1.5
## Nombre de directions testées (réparties en cosinus sur la demi-sphère).
@export_range(4, 64) var directions: int = 16:
	set(value):
		directions = value
		_directions = PackedVector3Array()

var _directions := PackedVector3Array()


## Directions vers le haut, réparties comme la lumière reçue par un sol :
## plus serrées vers le zénith (une lumière rasante éclaire peu).
func get_directions() -> PackedVector3Array:
	if _directions.is_empty():
		var angle_or := PI * (3.0 - sqrt(5.0))
		for i in directions:
			var u := (i + 0.5) / directions
			var r := sqrt(u)
			var phi := i * angle_or
			_directions.append(Vector3(r * cos(phi), sqrt(1.0 - u), r * sin(phi)))
	return _directions


## Force à découvert (ouverture 1).
func get_force() -> float:
	if not is_visible_in_tree():
		return 0.0
	return light_energy * light_color.get_luminance()
