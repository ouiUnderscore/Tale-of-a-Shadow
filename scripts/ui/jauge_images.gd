class_name JaugeImages
extends Node
## En qualité « Auto », mesure la vraie vitesse du jeu sur ce PC et baisse la
## qualité d'un cran quand ça rame. Une jauge par pièce (test_level.gd) : elle
## tourne dès le menu du début, derrière lequel la chambre est déjà dessinée.
##
## La carte graphique ne dit pas tout (batterie, PC chaud, autre programme
## ouvert) : seule la durée des images compte. On ne remonte jamais tout seul,
## pour que l'image ne change pas sans arrêt ; « Auto » dans les réglages
## repart de zéro.

## Temps laissé à la pièce, ou à la nouvelle qualité, pour se mettre en route.
const ATTENTE := 3.0
## Temps de mesure.
const DUREE := 5.0
## Durée d'image à partir de laquelle ça rame (28 images par seconde).
const TROP_LONG := 1.0 / 28.0

var _durees: Array[float] = []
var _avant := 0
var _passe := 0.0
var _devant := true


## Rien à mesurer sans écran, dans un outil ou pendant qu'on filme.
static func utile() -> bool:
	return DisplayServer.get_name() != "headless" and not GraphicsConfig.est_un_outil() \
			and Engine.get_write_movie_path() == ""


func _init() -> void:
	name = "JaugeImages"
	process_mode = Node.PROCESS_MODE_ALWAYS


## Jeu en arrière-plan : Windows le ralentit, la mesure ne vaudrait rien.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_devant = false
	elif quoi == NOTIFICATION_APPLICATION_FOCUS_IN:
		_devant = true
		_repartir()


## L'heure réelle, pas `delta` : le jeu a des ralentis et des arrêts sur image.
func _process(_delta: float) -> void:
	var t := Time.get_ticks_usec()
	var duree := (t - _avant) / 1e6 if _avant > 0 else 0.0
	_avant = t
	if _devant and GraphicsConfig.auto and noter(duree):
		GraphicsConfig.appliquer(get_tree(), get_parent())
		GraphicsConfig.sauver()


## Compte une image ; vrai quand la qualité vient de baisser.
func noter(duree: float) -> bool:
	_passe += duree
	if _passe < ATTENTE:
		return false
	_durees.append(duree)
	if _passe < ATTENTE + DUREE:
		return false
	var lent := milieu(_durees) > TROP_LONG
	_repartir()
	if not lent:
		_passe = ATTENTE           # tout va bien : on continue de mesurer
		return false
	return GraphicsConfig.baisser()


## La durée du milieu : un à-coup (chargement, sauvegarde) ne compte pas.
static func milieu(durees: Array[float]) -> float:
	if durees.is_empty():
		return 0.0
	var l := durees.duplicate()
	l.sort()
	return l[l.size() / 2]


func _repartir() -> void:
	_durees.clear()
	_passe = 0.0
