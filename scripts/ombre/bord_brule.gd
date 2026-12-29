class_name BordBrule
extends RefCounted
## Le côté de la flaque que la lumière touche se rétracte, comme un doigt qui se retire.
##
## Une image seulement : l'encre perdue ne dépend que de LightSensor, qui mesure plus près
## du centre. Ici, on regarde le bord qu'on voit, en huit endroits, un par image physique :
## le tour complet prend 0,13 s, pour le prix d'un seul point.

const COTES := 8
## En pleine lumière, elle se rétracte partout : ce qui compte est la différence d'un côté
## à l'autre. Part du côté le plus sombre qu'on retire aux autres.
const COMMUN := 0.85

## Combien chaque côté se rétracte (0 à 1), du côté +X vers +Z, dans le monde.
var retrait := PackedFloat32Array()

var _lu := PackedFloat32Array()
var _suivant := 0


func _init() -> void:
	retrait.resize(COTES)
	_lu.resize(COTES)


## Mesure un côté de plus. `rayon` : celui de la flaque à l'écran ; `seuil` et `fort` : la
## lumière où elle commence à brûler, et celle où un côté se rétracte à fond.
func mesurer(capteur: LightSensor, centre: Vector3, rayon: float, seuil: float, fort: float) -> void:
	var v := capteur.lumiere_en(centre + sens(_suivant) * rayon)
	_lu[_suivant] = clampf((v - seuil) / maxf(fort - seuil, 0.0001), 0.0, 1.0)
	_suivant = (_suivant + 1) % COTES


## Plus rien à rétracter : debout, en l'air, étirée, ou contre un mur.
func oublier() -> void:
	_lu.fill(0.0)


## Vif pour se rétracter, plus lent pour revenir.
func avancer(delta: float) -> void:
	var commun := 1.0
	for v in _lu:
		commun = minf(commun, v)
	for i in COTES:
		var but := maxf(_lu[i] - COMMUN * commun, 0.0)
		retrait[i] = lerpf(retrait[i], but, 1.0 - exp(-(16.0 if but > retrait[i] else 6.0) * delta))


## Vers où elle se serre pour fuir la lumière (monde), 0 à 1 de long.
func fuite() -> Vector3:
	var f := Vector3.ZERO
	for i in COTES:
		f -= sens(i) * retrait[i]
	return (f / 2.4).limit_length(1.0)


static func sens(i: int) -> Vector3:
	var a := TAU * i / COTES
	return Vector3(cos(a), 0.0, sin(a))
