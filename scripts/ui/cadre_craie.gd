@tool
class_name CadreCraie
extends StyleBox
## Un cadre dessiné à la main : un fond d'encre et un trait de craie qui tremble,
## repassé une seconde fois. Sert aux panneaux, aux touches et aux curseurs.

@export var fond := Color(0.04, 0.045, 0.09, 0.93)
@export var craie := Color(0.85, 0.83, 0.77, 0.75)
@export var epaisseur := 2.0
## Écart du trait par rapport à la ligne droite, en pixels.
@export var tremble := 2.0
@export var rayon := 12.0
@export var graine := 1
## Seulement une ligne, au milieu de la hauteur (les curseurs) ou en bas (les onglets).
@export_enum("Cadre", "Milieu", "Bas") var forme := 0


static func creer(f: Color, t: Color, marge := Vector2(16, 8), g := 1, e := 2.0) -> CadreCraie:
	var c := CadreCraie.new()
	c.fond = f
	c.craie = t
	c.graine = g
	c.epaisseur = e
	c.content_margin_left = marge.x
	c.content_margin_right = marge.x
	c.content_margin_top = marge.y
	c.content_margin_bottom = marge.y
	return c


func _draw(ou: RID, r: Rect2) -> void:
	if r.size.x < 2.0 or r.size.y < 2.0:
		return
	if forme != 0:
		var y := r.position.y + r.size.y * (0.5 if forme == 1 else 1.0)
		_ligne(ou, _main_levee([Vector2(r.position.x, y), Vector2(r.end.x, y)], false, 0.0), 1.0)
		return
	var a := minf(rayon, minf(r.size.x, r.size.y) * 0.4)
	var coins := PackedVector2Array()
	for k in 4:
		var c := Vector2(r.end.x - a if k == 1 or k == 2 else r.position.x + a, r.end.y - a if k >= 2 else r.position.y + a)
		for i in 5:
			coins.append(c + Vector2.from_angle(PI + k * PI / 2.0 + i * PI / 8.0) * a)
	var bord := _main_levee(coins, true, 0.0)
	if fond.a > 0.0:
		RenderingServer.canvas_item_add_polygon(ou, bord, PackedColorArray([fond]))
	if craie.a > 0.0:
		bord.append(bord[0])
		_ligne(ou, bord, 1.0)
		var second := _main_levee(coins, true, 37.0)
		second.append(second[0])
		_ligne(ou, second, 0.4)


func _ligne(ou: RID, points: PackedVector2Array, force: float) -> void:
	var c := craie
	c.a *= force
	RenderingServer.canvas_item_add_polyline(ou, points, PackedColorArray([c]), epaisseur, true)


## Coupe chaque segment en petits bouts, chacun un peu à côté.
func _main_levee(points: PackedVector2Array, ferme: bool, decalage: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	var n := points.size()
	for i in (n if ferme else n - 1):
		var p := points[i]
		var q := points[(i + 1) % n]
		var bouts := maxi(1, roundi(p.distance_to(q) / 34.0))
		for k in bouts:
			r.append(_a_cote(p.lerp(q, float(k) / bouts), decalage))
	if not ferme:
		r.append(_a_cote(points[n - 1], decalage))
	return r


## Toujours le même écart au même endroit : le trait ne grouille pas.
func _a_cote(p: Vector2, decalage: float) -> Vector2:
	var s := graine * 12.9898 + decalage
	return p + Vector2(sin(p.x * 0.071 + p.y * 0.113 + s), sin(p.x * 0.097 - p.y * 0.083 + s * 1.7)) * tremble * 0.5
