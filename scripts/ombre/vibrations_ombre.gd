class_name VibrationsOmbre
extends Node
## Ce que la manette fait sentir (créé par ShadowController) : la brûlure, de plus en
## plus fort ; l'objet qu'elle pousse ; un coup sec quand elle retombe ou disparaît.
## Rien au clavier, ni si le joueur l'a coupé dans les réglages (Manette.vibre).
##
## Une force a deux parts, comme les deux moteurs : x le petit, qui grésille, y le gros,
## qui gronde.

const BRULURE := [Vector2(0.18, 0.0), Vector2(0.55, 0.35)]      # à peine, en plein
const POUSSEE := Vector2(0.06, 0.16)
const PRISE := Vector2(0.25, 0.1)
const CHUTE := Vector2(0.15, 0.55)
const CHUTE_MIN := 0.4                 # les petits bonds ne comptent pas
const DISPARITION := Vector2(0.5, 0.9)
## Une vibration demandée dure un peu plus que l'attente de la suivante : pas de trou.
const RYTHME := 0.08
const DUREE := 0.14

var _ombre: ShadowController
var _coup := Vector2.ZERO
var _reste := 0.0
var _dans := 0.0
var _tenait := false


func _ready() -> void:
	_ombre = get_parent() as ShadowController
	_ombre.landed.connect(func(force: float):
		if force >= CHUTE_MIN:
			_frapper(CHUTE * force, 0.12))
	_ombre.died.connect(func(): _frapper(DISPARITION, 0.35))


func _physics_process(delta: float) -> void:
	var tient := _ombre.held != null
	if tient and not _tenait:
		_frapper(PRISE, 0.08)
	_tenait = tient
	_reste = maxf(_reste - delta, 0.0)
	_dans -= delta
	if _dans > 0.0:
		return
	_dans = RYTHME
	var f := force()
	if f != Vector2.ZERO:
		Manette.vibrer(f, DUREE)


## Ce qu'on doit sentir en ce moment.
func force() -> Vector2:
	var f := _coup if _reste > 0.0 else Vector2.ZERO
	if _ombre.is_dead:
		return f
	if _ombre.is_lit:
		f = f.max((BRULURE[0] as Vector2).lerp(BRULURE[1], clampf(_ombre.burn, 0.0, 1.0)))
	if _ombre.held and Vector2(_ombre.velocity.x, _ombre.velocity.z).length() > 0.05:
		f = f.max(POUSSEE)
	return f


func _frapper(f: Vector2, duree: float) -> void:
	_coup = f
	_reste = duree
	_dans = 0.0
