class_name PassageVitre
extends EncreMolle
## La vitre : elle prend son élan, nous saute dessus, s'écrase contre l'écran et glisse
## jusqu'en bas en laissant sa trace. Puis elle recommence.

const TOUR := 3.5
const S := 0.25
const CHOC := 0.95
const LACHE := 2.75
const EN_HAUT := 0.1

var _tour := 0.0
var _pate := Ressort.new(1.0, 190.0, 8.0)
var _choc := false
var _refait := false
var _y := EN_HAUT


func peut_finir() -> bool:
	# Partout sauf en l'air ; la première fois, il faut l'avoir vue s'écraser.
	return (_tour > CHOC + 0.35 and _tour < LACHE) or _tour > LACHE + 0.3 or (_refait and _tour < 0.55)


func coeur() -> Vector2:
	return Vector2(0.0, _y) if _tour > CHOC and _tour < LACHE else super()


func jouer(d: float) -> void:
	if plein <= 0.0:
		_tour += d
	if _tour > TOUR:
		_tour -= TOUR
		_refait = true
		_choc = false
	regler(&"trace", Vector4.ZERO)
	regler(&"devant", _tour > 0.8 and _tour < LACHE)
	if _tour < CHOC:
		_elan()
	elif _tour < LACHE:
		_collee(d)
	else:
		_tombee()


func _elan() -> void:
	if _tour < 0.62:
		# Elle nous vise, se tasse, remue le derrière.
		var k := smoothstep(0.0, 0.4, _tour)
		elle(Vector2(sin(_tour * 34.0) * 0.008 * k, SOL), S, lerpf(1.0, 0.68, k), {"oreilles": 0.6 * k, "grands": 1.0 + 0.15 * k, "regard": Vector2(0.0, 0.3)})
		return
	var k := (_tour - 0.62) / (CHOC - 0.62)
	var haut := SOL + (EN_HAUT - 0.2 - SOL) * sin(k * PI * 0.5) + 0.05 * sin(k * PI)
	elle(Vector2(0.0, haut), S * lerpf(1.0, 1.9, k * k), lerpf(1.45, 1.0, k), {"oreilles": 1.0, "grands": 1.25, "flaque": 0.0, "mains": 1.0})


func _collee(d: float) -> void:
	if not _choc:
		_choc = true
		_pate.x = 0.55
		_pate.v = 9.0
		_pate.but = 1.0
	var e := _pate.avancer(d)
	var k := _tour - CHOC
	# Elle tient, puis glisse par à-coups, puis lâche.
	var glisse := maxf(k - 0.45, 0.0)
	_y = EN_HAUT - 0.17 * glisse - 0.02 * sin(glisse * 9.0) - 0.26 * glisse * glisse * glisse * 0.35
	var c := Vector2(sin(k * 7.0) * 0.004, _y)
	var large := 0.36 * e
	var haut := 0.26 / maxf(e, 0.5) + 0.03 * minf(glisse, 1.0)
	rond(c, Vector2(large, haut))
	rond(c + Vector2(0.0, -haut * 0.72), Vector2(large * 0.8, 0.12))
	for s: float in [-1.0, 1.0]:
		# Les mains à plat, les doigts écartés ; elles traînent derrière elle.
		var main := Vector2(s * (0.44 * e + 0.05), _y + 0.09 + 0.06 * minf(glisse, 1.2))
		pointe(c + Vector2(s * large * 0.7, 0.0), main, 0.06, 0.045)
		rond(main, Vector2(0.06, 0.056))
		for a in 3:
			var ang := PI * 0.5 - s * (a - 0.35) * 0.62
			pointe(main, main + Vector2(cos(ang), sin(ang)) * 0.088, 0.021, 0.026)
	# Les oreilles s'aplatissent, l'une pliée.
	pointe(c + Vector2(-0.2 * e, haut * 0.82), c + Vector2(-0.3 * e, haut * 0.82 + 0.1), 0.085, 0.035)
	pointe(c + Vector2(0.2 * e, haut * 0.82), c + Vector2(0.27 * e, haut * 0.82 + 0.085), 0.085, 0.045)
	pointe(c + Vector2(0.27 * e, haut * 0.82 + 0.085), c + Vector2(0.37 * e, haut * 0.82 + 0.06), 0.045, 0.02)
	visage(c + Vector2(0.0, 0.0), Vector2(large * 0.76, haut * 0.7))
	# Un œil plus écrasé que l'autre.
	var louche := 0.014 * sin(k * 3.0)
	oeil(c + Vector2(-0.12 * e, 0.03 + louche), Vector2(0.074, 0.086))
	oeil(c + Vector2(0.125 * e, 0.005 - louche), Vector2(0.05, 0.046))
	# Des gouttes parties au choc.
	for i in 6:
		var a := TAU * (i + 0.35) / 6.0
		var loin := 0.36 + 0.09 * fmod(i * 0.618, 1.0)
		var o := minf(k * 7.0, 1.0)
		var goutte := Vector2(cos(a) * 1.35, sin(a)) * loin * o + Vector2(0.0, EN_HAUT - 0.03 * k * (1.0 + i % 3))
		nouveau_corps()
		rond(goutte, Vector2.ONE * 0.017 * (1.0 + 0.5 * (i % 2)) * (1.0 - smoothstep(1.2, 1.75, k)))
	regler(&"trace", Vector4(0.0, EN_HAUT + 0.16, _y, 0.3 * smoothstep(0.0, 0.3, glisse)))


func _tombee() -> void:
	# Elle tombe, reste sonnée une seconde, se secoue.
	var k := _tour - LACHE
	if k < 0.16:
		elle(Vector2(0.0, lerpf(_y - 0.12, SOL, k / 0.16)), S * lerpf(1.6, 1.0, k / 0.16), 1.25, {"oreilles": -0.4})
		return
	var r := k - 0.16
	var plat := lerpf(0.42, 1.0, 1.0 - exp(-r * 7.0) * cos(r * 24.0))
	elle(Vector2(0.0, SOL), S, plat, {"penche": 0.12 * sin(r * 30.0) * smoothstep(0.55, 0.3, r) * smoothstep(0.15, 0.3, r), "oreilles": 0.7 * (1.0 - r)})
	regler(&"trace", Vector4(0.0, EN_HAUT + 0.16, -0.5, 0.3 * (1.0 - smoothstep(0.0, 0.3, k))))


