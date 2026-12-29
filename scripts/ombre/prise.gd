class_name Prise
extends RefCounted
## Le geste pour saisir un objet et pour le lâcher. Il se pose par-dessus l'animation de
## l'ombre (SpiritAnimator), sur le haut du corps seulement : les jambes continuent, et la
## poussée n'attend pas la fin du geste.
##
## Saisir : elle recule le buste, les bras ouverts, puis ses deux mains claquent sur l'objet.
## Lâcher : ses mains décollent d'un coup, puis elle les secoue.

## Mêmes clés que SpiritAnimator.ACTIONS ; « part » : ce que le geste pèse sur le reste.
const SAISIR := {
	"duree": 0.46,
	"contact": 0.2,
	"cles": [
		{"t": 0.0, "part": 0.0, "lean": 0.0, "UpperArm_": Vector3(0.6, 0, 0.5), "Forearm_": Vector3(0.6, 0, 0)},
		{"t": 0.11, "part": 1.0, "lean": 0.2, "Spine": Vector3(-0.2, 0, 0), "Head": Vector3(0.06, 0, 0),
			"UpperArm_": Vector3(1.75, 0, 0.95), "Forearm_": Vector3(0.9, 0, 0), "Hand_": Vector3(0.35, 0, 0)},
		{"t": 0.2, "part": 1.0, "lean": -0.2, "Spine": Vector3(0.1, 0, 0), "Head": Vector3(0.1, 0, 0),
			"UpperArm_": Vector3(1.72, 0, 0.02), "Forearm_": Vector3(0.1, 0, 0), "Hand_": Vector3(-1.1, 0, 0)},
		{"t": 0.3, "part": 0.8, "lean": -0.18, "Spine": Vector3(0.08, 0, 0), "Head": Vector3(0.06, 0, 0),
			"UpperArm_": Vector3(1.6, 0, 0.06), "Forearm_": Vector3(0.35, 0, 0), "Hand_": Vector3(-1.0, 0, 0)},
		{"t": 0.46, "part": 0.0, "lean": -0.14, "UpperArm_": Vector3(1.55, 0, 0.1), "Forearm_": Vector3(0.4, 0, 0), "Hand_": Vector3(-1.0, 0, 0)},
	],
}
const LACHER := {
	"duree": 0.72,
	"contact": 0.02,
	"cles": [
		{"t": 0.0, "part": 0.6, "lean": -0.1, "UpperArm_": Vector3(1.5, 0, 0.1), "Forearm_": Vector3(0.4, 0, 0), "Hand_": Vector3(-1.0, 0, 0)},
		{"t": 0.12, "part": 1.0, "lean": 0.16, "Spine": Vector3(-0.14, 0, 0), "Head": Vector3(-0.05, 0, 0),
			"UpperArm_": Vector3(1.3, 0, 0.6), "Forearm_": Vector3(1.35, 0, 0), "Hand_": Vector3(0.5, 0, 0)},
		{"t": 0.26, "part": 1.0, "lean": 0.05, "Spine": Vector3(0.04, 0, 0), "Head": Vector3(-0.2, 0, 0),
			"UpperArm_": Vector3(0.75, 0, 0.35), "Forearm_": Vector3(1.0, 0, 0), "Hand_": Vector3(-0.7, 0, 0), "secoue": 1.0},
		{"t": 0.52, "part": 0.9, "lean": 0.02, "Spine": Vector3(0.05, 0, 0), "Head": Vector3(-0.16, 0, 0),
			"UpperArm_": Vector3(0.6, 0, 0.32), "Forearm_": Vector3(0.85, 0, 0), "Hand_": Vector3(-0.3, 0, 0), "secoue": 0.7},
		{"t": 0.72, "part": 0.0, "lean": 0.0, "UpperArm_": Vector3(0.1, 0, 0.12), "Forearm_": Vector3(0.25, 0, 0)},
	],
}

## Ce que le geste pèse en ce moment (0 : rien), et le penché du corps qu'il veut.
var part := 0.0
var lean := 0.0

var _tenait := false
var _geste := {}
var _t := 0.0
var _a := {}
var _b := {}
var _f := 0.0


## Oublie le geste, sans en lancer un autre : elle ne se voit pas, ou joue une action.
func taire(tient: bool) -> void:
	_tenait = tient
	_geste = {}
	part = 0.0


## Avance le geste ; vrai à l'instant où ses mains touchent l'objet, ou le quittent.
func suivre(delta: float, tient: bool) -> bool:
	if tient != _tenait:
		_tenait = tient
		_geste = SAISIR if tient else LACHER
		_t = 0.0
	if _geste.is_empty():
		return false
	var avant := _t
	_t += delta
	if _t >= float(_geste["duree"]):
		_geste = {}
		part = 0.0
		return false
	var cles: Array = _geste["cles"]
	var i := 0
	while i < cles.size() - 2 and _t > float(cles[i + 1]["t"]):
		i += 1
	_a = cles[i]
	_b = cles[i + 1]
	_f = smoothstep(float(_a["t"]), float(_b["t"]), _t)
	part = lerpf(_a["part"], _b["part"], _f)
	lean = lerpf(_a["lean"], _b["lean"], _f)
	var contact: float = _geste["contact"]
	return avant < contact and _t >= contact


## Quel geste elle fait : &"saisir", &"lacher", ou rien.
func nom() -> StringName:
	return &"" if _geste.is_empty() else (&"saisir" if _tenait else &"lacher")


## L'angle voulu pour un os, `valeur` lisant une clé (SpiritAnimator._valeur).
func angle(os: String, valeur: Callable) -> Vector3:
	var v: Vector3 = (valeur.call(_a, os) as Vector3).lerp(valeur.call(_b, os), _f)
	if os.begins_with("Hand_"):
		v.x += 0.75 * lerpf(_a.get("secoue", 0.0), _b.get("secoue", 0.0), _f) * sin(_t * 44.0 + (0.9 if os.ends_with("_L") else 0.0))
	return v


## Les os qu'il mène : le haut du corps.
static func mene(os: String) -> bool:
	return os == "Spine" or os == "Head" or os.begins_with("UpperArm") or os.begins_with("Forearm") or os.begins_with("Hand")
