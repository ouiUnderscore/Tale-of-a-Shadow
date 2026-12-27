class_name PassagePaille
extends EncreMolle
## La paille : elle boit le verre d'encre. Il se vide et elle gonfle à mesure que la pièce
## se charge ; à la fin elle ne tient plus.

const S := 0.25
const GORGEE := 0.62

var _bu := 0.0
var _k := 0.0
var _ventre := Ressort.new(0.0, 210.0, 9.0)


func peut_finir() -> bool:
	return _bu > 0.985


func coeur() -> Vector2:
	return Vector2(-0.2, SOL + 0.2)


func jouer(d: float) -> void:
	# Elle boit au plus vite un verre en une seconde, et suit le chargement.
	_bu = move_toward(_bu, clampf(avance, 0.0, 1.0), d * 0.95)
	var boit := _bu < avance - 0.001 or _bu < 0.97
	_k += d / GORGEE if boit else 0.0
	if _k >= 1.0:
		_k -= 1.0
		_ventre.v += 2.2          # la gorgée arrive : tout le ventre tremble
	_ventre.but = _bu
	var v := _ventre.avancer(d)
	var plein_ventre := smoothstep(0.86, 1.0, _bu)
	var s := S * (0.82 + 0.3 * v)
	var bas := Vector2(-0.16 - 0.035 * v, SOL)
	if plein_ventre > 0.0:
		bas.x += sin(t * 46.0) * 0.004 * plein_ventre
	elle(bas, s, 1.0 - 0.06 * v + 0.015 * sin(t * 5.0), {
		"joues": clampf(v, 0.0, 1.2) * 0.85,
		"regard": Vector2(0.85 * (1.0 - plein_ventre), -0.35 + 0.5 * plein_ventre),
		"grands": 1.0 + 0.32 * plein_ventre,
		"oreilles": -0.35 * v,
		"penche": 0.05 * (1.0 - v),
	})
	# Le verre, la paille jusqu'à sa bouche.
	var bouche := bas + Vector2(0.3 - 0.12 * plein_ventre, 0.5) * s
	var pied := Vector2(0.285, SOL + 0.03)
	regler(&"verre", Vector4(0.27, SOL, 0.095, 0.29))
	regler(&"niveau", 1.0 - _bu)
	regler(&"paille", Vector4(pied.x, pied.y, bouche.x, bouche.y))
	regler(&"gorgee", _k if boit else -1.0)
