extends Node3D
## Devant la porte d'entrée, elle veut la poignée. Un seul geste, une seule cause : elle
## saute, trop petite ; son bras s'étire, trop court ; alors elle attrape la vanne, s'y
## pend et tend l'autre bras. La poignée est à un doigt quand la vanne cède sous son
## poids : elle retombe, et l'eau arrive.
## (26/12 : c'est elle tout entière qui s'y pend. Avant, une goutte au bout d'un bras.)

## La vanne a tourné : l'eau arrive.
signal tourne
## Elle est retombée en flaque.
signal retombe
signal fini

const SAUTS := [0.3, 0.78]
const MONTE := 1.3        # son bras file vers la poignée
const PEINE := 2.05       # il tremble, trop court
const RENONCE := 2.75     # il rentre ; elle regarde la vanne
const JETTE := 3.2        # l'autre bras l'attrape
const HISSE := 3.7        # il la tire
const PENDUE := 4.3
const TEND := 4.55        # la main libre va vers la poignée
const CEDE := 5.75
const LACHE := 6.2
const CHUTE := 6.48
const FIN := 7.35
## Jusqu'où va son bras depuis le sol, et depuis la vanne (part du chemin).
const TROP_COURT := 0.62
const PRESQUE := 0.93
const RAYON_VOLANT := 0.07
## Pendue : ses pieds sous sa main (m), et à quelle distance du mur.
const LONG := 0.36
const DU_MUR := 0.17

var ombre: ShadowController
var haut := Vector3.ZERO          # la poignée
var volant: Node3D
## Où elle retombe.
var chute := Vector3.ZERO

var _t := 0.0
var _faits := {}
var _cherche: BrasEncre           # sa main gauche, vers la poignée
var _tient: BrasEncre             # la droite, sur la vanne
var _depart := Vector3.ZERO
var _lache := Vector3.ZERO
var _balance := 0.0
var _elan := 0.0
var _en_l_air := -1.0             # quand elle a quitté le sol


func _ready() -> void:
	ombre.humeur.montrer(&"elan", 9.0, haut, true)


func _exit_tree() -> void:
	if is_instance_valid(ombre):
		ombre.rotation = Vector3.ZERO
		ombre.set_physics_process(true)


## Vrai une seule fois, quand la scène passe `quand`.
func _passe(quand: float) -> bool:
	if _t < quand or _faits.has(quand):
		return false
	_faits[quand] = true
	return true


static func _u(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


## Le quart de tour, avec effort : elle résiste, frémit, puis cède d'un coup.
static func _effort(u: float) -> float:
	if u < 0.35:
		return 0.05 * sin(u / 0.35 * PI * 4.0) * u / 0.35
	var v := (u - 0.35) / 0.65 - 1.0
	return 1.0 + 2.7 * v * v * v + 1.7 * v * v


## Sa prise sur le volant, du côté de la porte : son poids l'entraîne vers le bas.
func _prise() -> Vector3:
	var a := 2.3 + volant.rotation.z
	return volant.global_position + Vector3(cos(a), sin(a), 0.0) * RAYON_VOLANT + Vector3(0.0, 0.0, 0.02)


func _physics_process(delta: float) -> void:
	_t += delta
	# La vanne grince quand elle s'y pend, et cède d'un coup.
	volant.rotation.z = TAU * 0.75 * _effort(_u(_t, CEDE - 0.35, LACHE + 0.2)) \
			+ 0.05 * sin(_t * 22.0) * _u(_t, HISSE, PENDUE) * (1.0 - _u(_t, PENDUE, PENDUE + 0.35))
	for s: float in SAUTS:
		if _passe(s):
			ombre.velocity.y = ombre.human_jump_velocity * (0.55 if s == SAUTS[0] else 0.7)
	_chercher()
	_tenir()
	if _t >= HISSE and _t < LACHE:
		_pendre(delta)
	elif _t >= LACHE and _t < CHUTE:
		_tomber()
	if _passe(CEDE):
		ombre.humeur.montrer(&"sursaut", 1.6, volant.global_position)
	if _passe(CEDE + 0.2):
		tourne.emit()
	if _passe(CHUTE):
		ombre.rotation = Vector3.ZERO
		ombre.placer(chute, volant.global_position)
		ombre.set_physics_process(true)
		ombre.set_form(ShadowController.Form.FLAT, true)
		ombre.ecraser(1.0)
		retombe.emit()
	if _passe(CHUTE + 0.35):
		# Oups : elle lève les yeux vers ce qu'elle a fait.
		ombre.humeur.montrer(&"sursaut", 2.0, chute + Vector3(0.3, 0.55, 0.5))
	if _passe(FIN):
		fini.emit()
		queue_free()


## Sa main gauche va vers la poignée : du sol, trop court ; de la vanne, à un doigt.
func _chercher() -> void:
	if _passe(MONTE):
		_cherche = _tendre()
		_cherche.aller(TROP_COURT, PEINE - MONTE)
	elif _t >= PEINE and _t < RENONCE and _cherche:
		# Il se tend encore, par à-coups, sans y arriver.
		var u := _u(_t, PEINE, RENONCE)
		_cherche.part = TROP_COURT + 0.06 * absf(sin(u * PI * 3.0))
		_cherche.serre = 0.6 * maxf(0.0, sin(u * PI * 6.0))
	if _passe(RENONCE):
		_cherche.serre = 0.0
		_cherche.rentrer(0.4)
		_cherche = null
		ombre.humeur.montrer(&"curieuse", 0.9, volant.global_position)
	if _passe(TEND):
		_cherche = _tendre()
		_cherche.part_vers = Vector3(-0.75, -0.05, 0.2)      # devant elle, pas devant son visage
		_cherche.arrivee = Vector3(0.3, -0.35, 0.3)
		_cherche.aller(PRESQUE, 0.6)
		ombre.humeur.montrer(&"elan", 3.0, haut)
	elif _t >= TEND + 0.62 and _t < CEDE and _cherche:
		_cherche.part = PRESQUE + 0.025 * absf(sin((_t - TEND) * 9.0))
	if _passe(CEDE + 0.12):
		_cherche.agite = 1.2
		_cherche.rentrer(0.35)
		_cherche = null


func _tendre() -> BrasEncre:
	var b := BrasEncre.tendre(self, ombre, -1.0, haut)
	b.gros = Vector2(0.017, 0.01)
	b.paume = 0.85
	b.agite = 0.5
	b.arrivee = Vector3(0.35, -0.1, 0.35)
	b.part_vers = Vector3(-0.2, 0.6, 0.15)
	return b


## La droite, la sienne, attrape la vanne et ne la lâche que quand elle cède.
func _tenir() -> void:
	if _passe(JETTE):
		ombre.humeur.montrer(&"elan", 1.4, volant.global_position)
		_tient = BrasEncre.tendre_le_sien(self, ombre, 1.0, _prise())
		_tient.arrivee = Vector3(-0.25, -0.55, 0.45)
		_tient.aller(1.0, HISSE - JETTE)
	if is_instance_valid(_tient):
		_tient.cible = _prise()
	if _passe(LACHE):
		_lache = ombre.global_position
		_tient.rentrer(0.15)


## Elle pend à sa main, tournée vers la poignée ; elle balance, et bat des jambes.
func _pendre(delta: float) -> void:
	if _en_l_air < 0.0:
		# Elle saute ; dès qu'elle ne touche plus terre, son bras la mène.
		if ombre.is_on_floor():
			ombre.velocity.y = ombre.human_jump_velocity * 0.6
			return
		_en_l_air = _t
		_depart = ombre.global_position
		ombre.set_physics_process(false)
		_elan = 2.6
	var u := _u(_t, _en_l_air, _en_l_air + PENDUE - HISSE)
	# Son bras la tire : elle part doucement, dépasse un peu, puis se pose.
	var tire := smoothstep(0.0, 1.0, u) + 0.12 * sin(u * PI) * u
	_elan += (-_balance * 55.0 - _elan * 2.4) * delta
	if _t > CEDE:
		_elan += 7.0 * delta      # la vanne l'emporte en tournant
	elif _t > TEND:
		_elan -= 2.6 * delta      # elle se tend vers la poignée
	_balance += _elan * delta
	var prise := _prise()
	var bras := Vector3(0.0, -LONG, DU_MUR).rotated(Vector3.BACK, _balance)
	var ou := _depart.lerp(prise + bras, tire)
	ou.y = maxf(ou.y, chute.y)
	var vers := Vector3(haut.x - volant.global_position.x, 0.0, 0.3).normalized()
	var d := (haut - _depart) * Vector3(1, 0, 1)
	ombre.placer(ou, ou + d.normalized().slerp(vers, smoothstep(0.0, 1.0, u)))
	ombre.rotation.z = _balance * tire
	ombre.velocity.y = 1.5 * sin(_t * 10.0) * u


## Lâchée, elle tombe et s'étale.
func _tomber() -> void:
	var u := _u(_t, LACHE, CHUTE)
	var p := _lache.lerp(chute, u)
	p.y = lerpf(_lache.y, chute.y, u * u)
	ombre.placer(p, p + Vector3(-1.0, 0.0, 0.5))
	ombre.rotation.z = _balance * (1.0 - u)
	ombre.velocity.y = -2.0
	if _passe(LACHE + 0.12):
		ombre.set_form(ShadowController.Form.FLAT)
