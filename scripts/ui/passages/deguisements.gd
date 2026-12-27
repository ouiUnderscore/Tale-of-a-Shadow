class_name PassageDeguisements
extends EncreMolle
## Les déguisements : une ombre peut prendre toutes les formes. Elle essaie le canard, la
## théière, le cactus, l'escargot… et ses yeux la trahissent à chaque fois.

const S := 0.3
const TENUE := 0.95
const NR := 6
const NP := 8

## Ronds [x, y, rx, ry], pointes [x1, y1, x2, y2, r1, r2], yeux [x, y, rx, ry], visage.
const FORMES := [
	{ # elle
		"r": [[0, .74, .6, .53], [0, .26, .36, .24], [0, .055, .62, .075], [-.44, .16, .1, .095], [.44, .16, .1, .095]],
		"p": [[-.36, 1.1, -.47, 1.53, .19, .04], [.36, 1.1, .44, 1.41, .19, .1], [.44, 1.41, .68, 1.39, .095, .035], [-.2, .33, -.5, .36, .09, .06], [-.5, .36, -.77, .43, .06, .012]],
		"v": [0, .71, .435, .375], "y": [[-.17, .72, .105, .15], [.17, .72, .105, .15]],
	},
	{ # le canard
		"r": [[-.12, .37, .64, .36], [.34, 1.06, .37, .35], [.26, .66, .2, .25], [-.2, .05, .17, .055], [.14, .05, .17, .055]],
		"p": [[-.55, .48, -.94, .86, .18, .04], [.6, 1.0, .98, .99, .1, .07], [.6, .9, .92, .84, .09, .045], [.3, 1.36, .2, 1.56, .06, .025], [.32, 1.36, .36, 1.6, .05, .022]],
		"v": [.38, 1.08, .27, .24], "y": [[.29, 1.11, .078, .115], [.5, 1.11, .078, .115]],
	},
	{ # la théière
		"r": [[0, .5, .62, .5], [0, .05, .4, .06], [0, 1.0, .34, .075], [0, 1.17, .1, .095]],
		"p": [[.48, .34, .8, .56, .15, .1], [.8, .56, .98, .98, .1, .075], [.95, .96, 1.07, .98, .07, .05], [-.5, .78, -.86, .82, .065, .06], [-.86, .82, -.96, .56, .06, .06], [-.96, .56, -.5, .26, .06, .065]],
		"v": [0, .52, .4, .32], "y": [[-.16, .54, .1, .145], [.16, .54, .1, .145]],
	},
	{ # le cactus, dans son pot
		"r": [[0, .95, .4, .55], [0, .12, .38, .12], [0, .3, .47, .07], [0, 1.52, .1, .09]],
		"p": [[0, .5, 0, 1.15, .36, .38], [.3, .72, .66, .74, .12, .12], [.66, .74, .69, 1.14, .12, .115], [-.3, .84, -.62, .86, .11, .11], [-.62, .86, -.65, 1.18, .11, .105], [0, 1.5, .18, 1.63, .06, .055], [0, 1.5, -.18, 1.63, .06, .055], [0, 1.5, 0, 1.72, .06, .055]],
		"v": [0, 1.0, .3, .32], "y": [[-.125, 1.02, .085, .135], [.125, 1.02, .085, .135]],
	},
	{ # l'escargot : ses yeux sont au bout des cornes
		"r": [[-.2, .66, .56, .54], [.6, .4, .24, .26], [.48, 1.2, .17, .18], [.88, 1.15, .17, .18]],
		"p": [[-.95, .05, .7, .11, .04, .13], [.55, .5, .48, 1.1, .065, .05], [.64, .5, .88, 1.05, .065, .05]],
		"v": [-.2, .66, .15, .145], "y": [[.48, 1.21, .115, .13], [.88, 1.16, .115, .13]],
	},
]

var _forme := 0
var _reste := 0.7
var _de := {}
var _vers := {}
var _mue := Ressort.new(1.0, 230.0, 10.5)
var _saut := 0.0
var _change := false


func _init() -> void:
	super()
	_de = _copie(0)
	_vers = _copie(0)


## Jamais au milieu d'une mue, et pas avant d'avoir vu un premier déguisement.
func peut_finir() -> bool:
	return _change and _reste < TENUE - 0.35


func jouer(d: float) -> void:
	_reste -= d
	if _reste <= 0.0 and plein <= 0.0:
		_reste = TENUE
		_forme = (_forme + 1) % FORMES.size()
		_de = _melange(clampf(_mue.x, 0.0, 1.0))
		_vers = _copie(_forme)
		_mue.x = 0.0
		_mue.v = 0.0
		_mue.but = 1.0
		_saut = 1.0
		_change = true
	_saut = maxf(_saut - d * 2.6, 0.0)
	var k := _mue.avancer(d)
	var f := _melange(k)
	# Un petit bond pendant qu'elle change ; elle se tasse avant de tenir la pose.
	var haut := 0.055 * sin(_saut * PI)
	var sy := 1.0 + 0.16 * sin((k - 1.0) * 5.0) - 0.12 * smoothstep(0.16, 0.0, _reste)
	var sx := 1.0 / sqrt(sy)
	var bas := Vector2(-0.01, SOL + haut)
	var ici := func(x: float, y: float) -> Vector2: return bas + Vector2(x * sx, y * sy) * S
	for r: Vector4 in f.r:
		rond(ici.call(r.x, r.y), Vector2(r.z * sx, r.w * sy) * S)
	for i in NP:
		var p: Vector4 = f.p[i]
		pointe(ici.call(p.x, p.y), ici.call(p.z, p.w), f.g[i].x * S, f.g[i].y * S)
	var v: Vector4 = f.v
	visage(ici.call(v.x, v.y), Vector2(v.z * sx, v.w * sy) * S)
	# En pose, ses yeux filent sur le côté, voir si on y croit.
	var guette := Vector2(0.028 * sin(t * 4.2), 0.0) if _forme > 0 and _saut <= 0.0 else Vector2.ZERO
	for y: Vector4 in f.y:
		oeil(ici.call(y.x + guette.x, y.y), Vector2(y.z, y.w * ouverts()) * S * (1.0 + 0.2 * _saut))


func _copie(n: int) -> Dictionary:
	var f: Dictionary = FORMES[n]
	var r: Array[Vector4] = []
	for i in NR:
		# Ce que la forme n'a pas reste caché dans son ventre.
		var a: Array = f.r[i] if i < f.r.size() else [f.r[0][0], f.r[0][1], .004, .004]
		r.append(Vector4(a[0], a[1], a[2], a[3]))
	var p: Array[Vector4] = []
	var g: Array[Vector2] = []
	for i in NP:
		var a: Array = f.p[i] if i < f.p.size() else [f.r[0][0], f.r[0][1], f.r[0][0], f.r[0][1], .004, .004]
		p.append(Vector4(a[0], a[1], a[2], a[3]))
		g.append(Vector2(a[4], a[5]))
	var y: Array[Vector4] = []
	for a: Array in f.y:
		y.append(Vector4(a[0], a[1], a[2], a[3]))
	return {"r": r, "p": p, "g": g, "y": y, "v": Vector4(f.v[0], f.v[1], f.v[2], f.v[3])}


func _melange(k: float) -> Dictionary:
	var r: Array[Vector4] = []
	var p: Array[Vector4] = []
	var g: Array[Vector2] = []
	var y: Array[Vector4] = []
	for i in NR:
		r.append(_de.r[i].lerp(_vers.r[i], k))
	for i in NP:
		p.append(_de.p[i].lerp(_vers.p[i], k))
		g.append(_de.g[i].lerp(_vers.g[i], clampf(k, 0.0, 1.1)))
	for i in 2:
		y.append(_de.y[i].lerp(_vers.y[i], k))
	return {"r": r, "p": p, "g": g, "y": y, "v": _de.v.lerp(_vers.v, k)}
