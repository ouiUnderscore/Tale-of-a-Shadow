class_name Plongee
extends RefCounted
## Comment elle sort de sa flaque, et y replonge (26/12). Son corps ne grandit plus : il
## est sous l'encre, et il en sort. Les oreilles d'abord, la capuche, les yeux qui
## s'ouvrent ; puis ses mains se posent au bord, elle se hisse, sort un genou, et se
## dresse. En sens inverse, elle se laisse glisser dedans, les bras en l'air.
##
## En flaque, à l'arrêt, c'est la même créature qui sort la tête (TeteFlaque dit de
## combien) : se lever ne fait que continuer le mouvement.
##
## Ce n'est qu'une image. La collision, la lumière reçue et la vitesse suivent
## `ShadowController.morph`, comme avant ; bouger ou agir presse le mouvement.
## Créé par ShadowController, lu par spirit_animator.gd. Longueurs à l'échelle 1 (m).

## Ses pattes sous la surface : quand on ne voit plus rien, et quand seule la tête sort.
const SOUS := 1.78
const TETE := 0.93
## La surface de l'encre au-dessus du sol.
const SURFACE := 0.02
const LEVER := 0.85
const PLONGER := 0.36
const PRESSEE := 1.9
## Elle essaie de se lever sans y arriver : jusqu'où elle monte avant de retomber.
const RATE := 0.62
## La profondeur au fil du mouvement (de 0 à 1).
const MONTE := [[0.0, SOUS], [0.2, 0.86], [0.31, 0.95], [0.44, 0.91], [0.7, 0.36], [0.86, 0.0], [1.0, 0.0]]
const DESCEND := [[0.0, 0.0], [0.18, 0.06], [0.6, 1.0], [1.0, SOUS]]
## Ses gestes au fil du mouvement (clés de spirit_animator.gd ; « t » de 0 à 1).
const SORT := [
	{"t": 0.0, "lean": 0.0, "Head": Vector3(-0.3, 0, 0), "UpperArm_": Vector3(0.6, 0, 0.1), "Forearm_": Vector3(0.8, 0, 0),
		"Thigh_L": Vector3.ZERO, "Shin_L": Vector3.ZERO, "Foot_L": Vector3.ZERO, "Thigh_R": Vector3.ZERO, "Shin_R": Vector3.ZERO, "Foot_R": Vector3.ZERO,
		"Ear_1_": Vector3(0.9, 0, -0.15), "Ear_2_": Vector3(0.5, 0, 0)},
	{"t": 0.22, "lean": 0.0, "Head": Vector3(0.3, 0, 0), "UpperArm_": Vector3(0.8, 0, 0.15), "Forearm_": Vector3(1.2, 0, 0),
		"Thigh_L": Vector3.ZERO, "Shin_L": Vector3.ZERO, "Foot_L": Vector3.ZERO, "Thigh_R": Vector3.ZERO, "Shin_R": Vector3.ZERO, "Foot_R": Vector3.ZERO,
		"Ear_1_": Vector3(-0.15, 0, 0), "Ear_2_": Vector3.ZERO},
	{"t": 0.44, "lean": -0.12, "Head": Vector3(0.12, 0, 0.1), "UpperArm_": Vector3(0.9, 0, 0.3), "Forearm_": Vector3(0.9, 0, 0),
		"Thigh_L": Vector3(0.3, 0, 0), "Shin_L": Vector3(-0.4, 0, 0), "Foot_L": Vector3.ZERO, "Thigh_R": Vector3.ZERO, "Shin_R": Vector3.ZERO, "Foot_R": Vector3.ZERO,
		"Ear_1_": Vector3(0.1, 0, -0.1), "Ear_2_": Vector3.ZERO},
	{"t": 0.7, "lean": -0.4, "Head": Vector3(0.35, 0, -0.1), "UpperArm_": Vector3(0.7, 0, 0.35), "Forearm_": Vector3(0.2, 0, 0),
		"Thigh_L": Vector3(1.45, 0, -0.1), "Shin_L": Vector3(-1.7, 0, 0), "Foot_L": Vector3(0.25, 0, 0), "Thigh_R": Vector3(-0.2, 0, 0), "Shin_R": Vector3(-0.3, 0, 0), "Foot_R": Vector3(0.2, 0, 0),
		"Ear_1_": Vector3(0.5, 0, -0.1), "Ear_2_": Vector3(0.2, 0, 0)},
	{"t": 0.86, "lean": -0.2, "Head": Vector3(0.05, 0, 0), "UpperArm_": Vector3(-0.4, 0, 0.35), "Forearm_": Vector3(0.3, 0, 0),
		"Thigh_L": Vector3(0.6, 0, 0), "Shin_L": Vector3(-1.0, 0, 0), "Foot_L": Vector3(0.35, 0, 0), "Thigh_R": Vector3(0.5, 0, 0), "Shin_R": Vector3(-0.9, 0, 0), "Foot_R": Vector3(0.35, 0, 0),
		"Ear_1_": Vector3(0.6, 0, -0.25), "Ear_2_": Vector3(0.3, 0, 0)},
	{"t": 1.0, "lean": 0.0, "Head": Vector3.ZERO, "UpperArm_": Vector3(0.1, 0, 0.2), "Forearm_": Vector3(0.2, 0, 0),
		"Thigh_L": Vector3.ZERO, "Shin_L": Vector3.ZERO, "Foot_L": Vector3.ZERO, "Thigh_R": Vector3.ZERO, "Shin_R": Vector3.ZERO, "Foot_R": Vector3.ZERO,
		"Ear_1_": Vector3.ZERO, "Ear_2_": Vector3.ZERO},
]
const RENTRE := [
	{"t": 0.0, "lean": 0.0, "Head": Vector3.ZERO, "UpperArm_": Vector3(0.1, 0, 0.2), "Forearm_": Vector3(0.2, 0, 0),
		"Thigh_": Vector3.ZERO, "Shin_": Vector3.ZERO, "Foot_": Vector3.ZERO, "Ear_1_": Vector3.ZERO, "Ear_2_": Vector3.ZERO},
	{"t": 0.2, "lean": -0.08, "Head": Vector3(-0.2, 0, 0), "UpperArm_": Vector3(0.9, 0, 0.8), "Forearm_": Vector3(0.5, 0, 0),
		"Thigh_": Vector3(0.6, 0, 0), "Shin_": Vector3(-1.0, 0, 0), "Foot_": Vector3(0.35, 0, 0), "Ear_1_": Vector3(0.3, 0, -0.2), "Ear_2_": Vector3.ZERO},
	{"t": 0.55, "lean": 0.05, "Head": Vector3(0.3, 0, 0), "UpperArm_": Vector3(2.75, 0, 0.35), "Forearm_": Vector3(0.3, 0, 0),
		"Thigh_": Vector3(0.1, 0, 0), "Shin_": Vector3(-0.2, 0, 0), "Foot_": Vector3(-0.3, 0, 0), "Ear_1_": Vector3(-0.2, 0, 0.1), "Ear_2_": Vector3.ZERO},
	{"t": 1.0, "lean": 0.05, "Head": Vector3(0.3, 0, 0), "UpperArm_": Vector3(2.95, 0, 0.2), "Forearm_": Vector3(0.15, 0, 0),
		"Thigh_": Vector3(0.1, 0, 0), "Shin_": Vector3(-0.2, 0, 0), "Foot_": Vector3(-0.3, 0, 0), "Ear_1_": Vector3(-0.2, 0, 0.1), "Ear_2_": Vector3.ZERO},
]
## Où ses mains s'appuient, au bord (à droite ; l'autre en miroir).
const BORD := Vector3(0.31, 0.045, -0.25)

var ombre: ShadowController
## De combien ses pattes sont sous la surface ; 0 : elle est debout.
var fond := SOUS
## Sa tête de dessin animé, vue de loin en flaque (TeteFlaque) : 1 debout.
var gros := 1.0
## Où en est le mouvement, de 0 à 1.
var u := 1.0

var _debout := false
var _avant := 1.0
var _yeux_fermes := false
var _essaie := false


## D'un coup, sans mouvement (une pièce la place, elle revient d'une mort).
func poser(debout: bool) -> void:
	_essaie = false
	_debout = debout
	u = 1.0
	_avant = 1.0
	gros = 1.0
	fond = 0.0 if debout else SOUS


## Il ne fait pas assez noir : elle se hisse à moitié, et l'encre la reprend. Une image
## seulement, elle reste une flaque.
func essayer() -> void:
	_essaie = not _debout and u >= 1.0


## Une image de plus.
func avancer(delta: float, tete: TeteFlaque) -> void:
	if _essaie and _debout and u > RATE:
		_essaie = false
		tete.effacer()      # elle a coulé toute entière ; sa tête reviendra
	var debout := ombre.form == ShadowController.Form.HUMAN or _essaie
	_avant = u
	if debout != _debout:
		_debout = debout
		u = _ou_reprendre(MONTE if debout else DESCEND)
		_avant = u
		_yeux_fermes = debout and u < 0.1
		ombre.ecraser(0.4 if debout else 0.25)
	if u < 1.0:
		var presse := ombre.is_in_action() or not ombre.is_on_floor() or Vector2(ombre.velocity.x, ombre.velocity.z).length() > 0.3 * ombre.human_speed
		u = minf(u + delta * (PRESSEE if presse else 1.0) / (LEVER if debout else PLONGER), 1.0)
		if u >= 1.0 and not debout:
			ombre.ecraser(0.5)      # la surface se referme
	if debout or u < 1.0:
		fond = _courbe(MONTE if debout else DESCEND, u)
		gros = lerpf(gros, 1.0, 1.0 - exp(-7.0 * delta))
	elif tete.visible:
		fond = lerpf(SOUS, TETE - (ombre.humeur.tete.x - 0.85) * (0.42 if ombre.humeur.tete.x > 0.85 else 0.2), tete.sortie)
		gros = tete.gros()
	else:
		fond = SOUS


## Quelque chose d'elle dépasse.
func dehors() -> bool:
	return fond < SOUS - 0.005


## En flaque, seule la tête sort.
func en_flaque() -> bool:
	return not _debout and u >= 1.0


## En chemin : elle se lève (1), elle plonge (-1), ou ni l'un ni l'autre (0).
func sens() -> int:
	return 0 if u >= 1.0 else (1 if _debout else -1)


## Vrai à l'image où, en se levant, elle passe l'instant `x`.
func passe(x: float) -> bool:
	return _debout and _avant < x and u >= x


## Son geste, et ce qu'il prend du corps (0 à 1).
func geste() -> Dictionary:
	return Manies._entre(SORT if _debout else RENTRE, u) if u < 1.0 else {}


func poids() -> float:
	if u >= 1.0:
		return 0.0
	return 1.0 - smoothstep(0.86, 1.0, u) if _debout else smoothstep(0.0, 0.15, u)


## Ses mains au bord : quand elle se hisse, ou accoudée, la tête dehors.
func appui() -> float:
	if _debout:
		return smoothstep(0.26, 0.36, u) * (1.0 - smoothstep(0.58, 0.7, u)) if u < 1.0 else 0.0
	if u < 1.0:
		return 0.0
	var h := ombre.humeur
	var accoudee := (h.nom == &"calme" or h.nom == &"curieuse" or h.nom == &"triste") and h.manies.recul() < 0.005
	return clampf(1.0 - (fond - TETE - 0.05) / 0.2, 0.0, 1.0) * float(accoudee)


## Les yeux fermés tant qu'elle n'est pas dehors.
func paupieres() -> float:
	return 1.0 - smoothstep(0.24, 0.34, u) if _debout and _yeux_fermes else 0.0


## Ce que la flaque garde de sa taille : elle la boit en se levant.
func part_flaque() -> float:
	return lerpf(0.45, 1.0, smoothstep(0.0, 0.9, fond))


static func _courbe(cles: Array, x: float) -> float:
	var i := 0
	while i < cles.size() - 2 and x > float(cles[i + 1][0]):
		i += 1
	return lerpf(cles[i][1], cles[i + 1][1], smoothstep(float(cles[i][0]), float(cles[i + 1][0]), x))


## L'instant du mouvement où elle est déjà aussi loin que maintenant.
func _ou_reprendre(cles: Array) -> float:
	var mieux := 0.0
	var ecart := INF
	for i in 101:
		var e := absf(_courbe(cles, i / 100.0) - fond)
		if e < ecart - 0.004:
			ecart = e
			mieux = i / 100.0
	return minf(mieux, 0.99)
