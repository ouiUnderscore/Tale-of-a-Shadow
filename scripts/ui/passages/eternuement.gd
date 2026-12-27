class_name PassageEternuement
extends EncreMolle
## L'éternuement : ça la chatouille, elle se retient, elle éternue… et la voilà en six
## petites. Elles se regardent, sautillent, et reviennent se fondre en une seule.

const TOUR := 4.4
const S := 0.27
const ATCHOUM := 1.15
const RETOUR := 2.9
const PETITES := 6
const OU: Array[float] = [-0.68, -0.42, -0.17, 0.12, 0.38, 0.66]
const TOURS: Array[int] = [4, 2, 0, 1, 3, 5]

var _tour := 0.0
var _corps := Ressort.new(1.0, 230.0, 9.0)
var _la := 0
var _refait := false


func peut_finir() -> bool:
	# Une fois qu'elles sont retombées ; jamais pendant qu'elle éternue.
	return _tour > ATCHOUM + 0.65 or (_refait and _tour < ATCHOUM * 0.8)


func jouer(d: float) -> void:
	if plein <= 0.0:
		_tour += d
	if _tour > TOUR:
		_tour -= TOUR
		_refait = true
	# Les petites se fondent de moins près, sinon elles n'ont plus de cou.
	fondu = 0.022 if _tour > ATCHOUM and _tour < RETOUR + 0.95 else move_toward(fondu, 0.05, d * 0.12)
	if _tour < ATCHOUM:
		_la = 0
		_retient()
	else:
		_en_morceaux(d)


func _retient() -> void:
	# A… a… : deux inspirations, chaque fois plus grosses.
	var k := _tour / ATCHOUM
	var souffle := 0.5 * smoothstep(0.1, 0.35, k) - 0.25 * smoothstep(0.38, 0.5, k) + 0.75 * smoothstep(0.52, 0.86, k)
	var part := smoothstep(0.93, 1.0, k)
	elle(Vector2(sin(t * 50.0) * 0.003 * souffle, SOL), S * (1.0 + 0.14 * souffle), 1.0 + 0.2 * souffle - 0.55 * part, {
		"joues": 0.55 * souffle, "penche": -0.12 * souffle + 0.5 * part, "regard": Vector2(0.0, 1.1 * souffle),
		"oreilles": 0.6 * souffle, "grands": 1.0 - 0.45 * smoothstep(0.55, 0.8, k)})


func _en_morceaux(d: float) -> void:
	var k := _tour - ATCHOUM
	var reste := 0        # celles qui ne sont pas encore revenues
	for i in PETITES:
		# Chacune part d'un bond, puis revient à son tour.
		var vole := clampf(k / (0.42 + 0.05 * absf(OU[i]) * 4.0), 0.0, 1.0)
		var x := OU[i] * (1.0 - (1.0 - vole) * (1.0 - vole))
		var y := 0.34 * (0.55 + 0.45 * fmod(i * 0.618, 1.0)) * sin(vole * PI)
		var s := 0.105 + 0.022 * fmod(i * 0.414, 1.0)
		var sy := 1.0 + 0.35 * sin(vole * PI)
		var regard := Vector2(-signf(OU[i]) * 0.9, 0.2)
		if vole >= 1.0:
			var pose := k - 0.45
			sy = 1.0 - 0.45 * exp(-pose * 9.0) * cos(pose * 26.0)
			# Elles se regardent, puis sautillent sur place, chacune à son rythme.
			regard = Vector2(sin(pose * 5.0 + i * 2.1), 0.1)
			var bond := absf(sin((pose + i * 0.13) * 7.5)) * smoothstep(0.35, 0.6, pose)
			y = 0.05 * bond
			sy += 0.16 * bond - 0.06
		var depart := RETOUR - ATCHOUM + 0.13 * TOURS[i]
		if k > depart:
			var r := clampf((k - depart) / 0.3, 0.0, 1.0)
			x = lerpf(OU[i], 0.0, r)
			y = 0.2 * sin(r * PI) + 0.1 * r
			sy = 1.3
			regard = Vector2(-signf(OU[i]), 0.0)
			if r >= 1.0:
				if _la < reste + 1 and _tour - d - ATCHOUM < depart + 0.3:
					_corps.v += 5.0        # celle-là vient de se fondre : elle gonfle d'un cran
				continue
		reste += 1
		nouveau_corps()
		elle(Vector2(x, SOL + y), s, sy, {"regard": regard, "grands": 1.25, "oreilles": 0.7 * (1.0 - vole)})
	var revenues := PETITES - reste
	_la = revenues
	if revenues > 0:
		_corps.but = 1.0
		var c := _corps.avancer(d)
		nouveau_corps()
		var grosse := sqrt(float(revenues) / PETITES)
		var fini := smoothstep(TOUR - ATCHOUM - 0.55, TOUR - ATCHOUM - 0.4, k)
		elle(Vector2(0.0, SOL), S * grosse, c, {"regard": Vector2(0.0, 0.2), "joie": fini * smoothstep(TOUR - ATCHOUM, TOUR - ATCHOUM - 0.12, k), "grands": 1.05})
	else:
		_corps.x = 0.7
		_corps.v = 0.0
