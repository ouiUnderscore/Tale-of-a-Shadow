extends RefCounted
## Carte de marche de la flaque, pour le pilote de la vidéo (pilote_demo.gd).
##
## La pièce est quadrillée (pas `pas`) ; dans chaque case, on garde toutes les
## surfaces où la flaque tient (le sol, le dessous d'une table, le dessus d'un
## meuble), avec la lumière qu'y mesure le vrai capteur de l'ombre. Un A*
## cherche ensuite le chemin le moins exposé : marcher d'une case à sa
## voisine, sauter sur une surface plus haute (au plus `saut`), tomber d'un
## bord. La lumière se paie au temps passé dedans, comme l'encre fond.

## Ce sur quoi on marche, ce qui bloque : le masque de collision de l'ombre
## (le monde, mais aussi les livres tombés, les objets qu'on pousse).
var masque := 1
const NORMALE_MIN := 0.7

var pas := 0.05
## Hauteur d'une marche franchie sans sauter, et d'un saut (m).
var marche := 0.05
var saut := 0.215                  # la flaque monte à 0,22 ; une marche fait 0,2
## Le corps : un cylindre de ce rayon et de cette hauteur doit tenir sur la
## surface (m). Flaque par défaut ; humanoïde : voir pilote_demo.gd.
var rayon := 0.08
var garde := 0.05
var _corps: PhysicsShapeQueryParameters3D
var _corps_fin: PhysicsShapeQueryParameters3D
var bornes: AABB
var nx := 0
var nz := 0
## cases[i + k * nx] = tableau de surfaces : Vector2(y, lumière).
var cases: Array = []
var _espace: PhysicsDirectSpaceState3D
var _capteur: Node
var _seuil := 0.1
var _reference := 1.5
var _exclus: Array[RID] = []


## Quadrille `zone` (x, z ; y : du plafond au sol) avec le capteur de `ombre`.
func construire(ombre: ShadowController, zone: AABB, pas_case := 0.05) -> void:
	pas = pas_case
	bornes = zone
	_espace = ombre.get_world_3d().direct_space_state
	masque = ombre.collision_mask
	_capteur = ombre.get_node("LightSensor")
	_seuil = ombre.seuil_brulure
	_reference = ombre.lumiere_reference
	_exclus = [ombre.get_rid()]
	var cyl := CylinderShape3D.new()
	cyl.radius = rayon * 0.92
	cyl.height = garde
	_corps = PhysicsShapeQueryParameters3D.new()
	_corps.shape = cyl
	_corps.collision_mask = masque
	_corps.exclude = _exclus
	var fin := CylinderShape3D.new()
	fin.radius = rayon * 0.5
	fin.height = garde
	_corps_fin = PhysicsShapeQueryParameters3D.new()
	_corps_fin.shape = fin
	_corps_fin.collision_mask = masque
	_corps_fin.exclude = _exclus
	nx = int(ceil(zone.size.x / pas))
	nz = int(ceil(zone.size.z / pas))
	cases.resize(nx * nz)
	for k in nz:
		for i in nx:
			cases[i + k * nx] = _surfaces(_centre(i, k))


## Retire les surfaces dans `zone` (un piège que la carte ne voit pas : un
## rebord où le corps se coince).
func interdire(zone: AABB) -> void:
	for c in cases.size():
		var p := _centre(c % nx, c / nx)
		var liste: Array = cases[c]
		for s in range(liste.size() - 1, -1, -1):
			if zone.has_point(Vector3(p.x, (liste[s] as Vector2).x, p.y)):
				liste.remove_at(s)


## Remesure la lumière seulement (après un changement d'éclairage).
func remesurer() -> void:
	for c in cases.size():
		var i := c % nx
		var k := c / nx
		var liste: Array = cases[c]
		for s in liste.size():
			var v: Vector2 = liste[s]
			var p := _centre(i, k)
			liste[s] = Vector2(v.x, _capteur.measure_at(Vector3(p.x, v.x, p.y)))


func _centre(i: int, k: int) -> Vector2:
	return Vector2(bornes.position.x + (i + 0.5) * pas, bornes.position.z + (k + 0.5) * pas)


func _rayon(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, masque, _exclus)
	return _espace.intersect_ray(q)


func _surfaces(p: Vector2) -> Array:
	var liste: Array = []
	var haut := bornes.end.y
	var bas := bornes.position.y - 0.05
	var y := haut
	for n in 6:
		var h := _rayon(Vector3(p.x, y, p.y), Vector3(p.x, bas, p.y))
		if h.is_empty():
			break
		var hp: Vector3 = h.position
		var nrm: Vector3 = h.normal
		if nrm.y > NORMALE_MIN and _libre(hp):
			liste.append(Vector2(hp.y, _capteur.measure_at(hp)))
		y = hp.y - 0.004
		if y <= bas:
			break
	return liste


## Le corps tient-il posé en `p` ? (Les meubles sont des boîtes creuses pour
## la physique : posé dedans, le corps ne touche aucune face ; ces surfaces
## intérieures ne sont jamais reliées au reste, voir `_passe`.)
func _libre(p: Vector3) -> bool:
	_corps.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (garde * 0.5 + 0.006))
	return _espace.intersect_shape(_corps, 1).is_empty()


## La case et la surface les plus proches de `p` (surface : la plus proche en
## y ; si la case est vide, celle d'une case voisine, jusqu'à 3 cases).
func noeud(p: Vector3) -> Vector3i:
	var i0 := clampi(int((p.x - bornes.position.x) / pas), 0, nx - 1)
	var k0 := clampi(int((p.z - bornes.position.z) / pas), 0, nz - 1)
	var meilleur := Vector3i(i0, k0, -1)
	var ecart := INF
	for r in 4:
		for k in range(maxi(k0 - r, 0), mini(k0 + r, nz - 1) + 1):
			for i in range(maxi(i0 - r, 0), mini(i0 + r, nx - 1) + 1):
				if maxi(absi(i - i0), absi(k - k0)) != r:
					continue
				var liste: Array = cases[i + k * nx]
				for s in liste.size():
					var d := absf((liste[s] as Vector2).x - p.y) + r * pas
					if d < ecart:
						ecart = d
						meilleur = Vector3i(i, k, s)
		if meilleur.z >= 0 and ecart < 0.08:
			break
	return meilleur


func position(n: Vector3i) -> Vector3:
	var c := _centre(n.x, n.y)
	var v: Vector2 = (cases[n.x + n.y * nx] as Array)[n.z]
	return Vector3(c.x, v.x, c.y)


func lumiere(n: Vector3i) -> float:
	return ((cases[n.x + n.y * nx] as Array)[n.z] as Vector2).y


## Coût d'une case : le temps qu'on y passe, alourdi par la brûlure
## (l'encre fond en proportion de l'excès de lumière), un peu par la pénombre.
func _cout_case(l: float) -> float:
	var exces := maxf(l - _seuil, 0.0) / (_reference - _seuil)
	return 1.0 + 600.0 * exces + 2.0 * clampf(l / _seuil, 0.0, 1.0)


## Les voisins atteignables d'un nœud, avec le genre de passage :
## 0 marcher, 1 sauter, 2 tomber.
func _voisins(n: Vector3i) -> Array:
	var r: Array = []
	var pa := position(n)
	for dk in range(-3, 4):
		for di in range(-3, 4):
			if di == 0 and dk == 0:
				continue
			# Marcher : d'une case à sa voisine ; sauter, tomber : jusqu'à
			# trois cases (le bord d'une marche, où le corps ne tient pas).
			var loin := absi(di) > 1 or absi(dk) > 1
			var i := n.x + di
			var k := n.y + dk
			if i < 0 or k < 0 or i >= nx or k >= nz:
				continue
			var liste: Array = cases[i + k * nx]
			for s in liste.size():
				var m := Vector3i(i, k, s)
				var pb := position(m)
				var dy := pb.y - pa.y
				var genre := -1
				if absf(dy) <= marche and not loin:
					if _vue_d_en_haut(pb, pb.y + garde + 0.02) and _passe(pa, pb, maxf(dy, 0.0)):
						genre = 0
				elif dy > marche and dy <= saut:
					if _vue_d_en_haut(pb, pa.y + saut + garde) and _vue_d_en_haut(pa, pa.y + saut + garde) \
						and _passe(pa + Vector3.UP * saut, Vector3(pb.x, pa.y + saut, pb.z), 0.0) \
						and _passe(Vector3(pb.x, pa.y + saut, pb.z), pb, 0.0, _corps_fin) \
							and _rayon(pa + Vector3.UP * 0.02, pa + Vector3.UP * (saut + garde + 0.02)).is_empty() \
						and _rayon(pb + Vector3.UP * 0.02, pb + Vector3.UP * (saut + garde)).is_empty():
						genre = 1
				elif dy < -marche:
					if _vue_d_en_haut(pb, pa.y + garde) and _passe(pa, Vector3(pb.x, pa.y, pb.z), 0.0) and _passe(Vector3(pb.x, pa.y, pb.z), pb, 0.0, _corps_fin):
						genre = 2
				if genre >= 0:
					r.append([m, genre])
	return r


## Tout ce qu'on atteint à pied, en sautant et en tombant, sans compter la lumière.
func atteints(depart: Vector3) -> Array[Vector3i]:
	var file: Array[Vector3i] = [noeud(depart)]
	var vus := {file[0]: true}
	var i := 0
	while i < file.size():
		for v in _voisins(file[i]):
			if not v[0] in vus:
				vus[v[0]] = true
				file.append(v[0])
		i += 1
	return file


## Vrai si, vue d'en haut (depuis la hauteur `depuis`), la première surface
## au-dessus de `p` est `p` elle-même : rien entre (ni le dessus d'un
## placard dont `p` serait l'étagère intérieure).
func _vue_d_en_haut(p: Vector3, depuis: float) -> bool:
	var h := _rayon(Vector3(p.x, depuis, p.z), Vector3(p.x, p.y - 0.02, p.z))
	return not h.is_empty() and absf((h.position as Vector3).y - p.y) < 0.012


## Le corps passe-t-il de `a` à `b` ? On fait glisser son cylindre, posé
## `marge` plus haut (un peu décollé du sol pour ne pas le frotter).
## Pour une chute, un corps de moitié moins large : le vrai glisse du bord.
func _passe(a: Vector3, b: Vector3, marge: float, corps: PhysicsShapeQueryParameters3D = null) -> bool:
	if corps == null:
		corps = _corps
	var lever := Vector3.UP * (garde * 0.5 + marge + 0.012)
	# Des rayons au centre d'abord : eux voient les faces par l'envers (une
	# paroi de meuble, quittée ou gagnée par l'intérieur).
	for h in [0.015 + marge, lever.y]:
		if not _rayon(a + Vector3.UP * h, b + Vector3.UP * h).is_empty():
			return false
	corps.transform = Transform3D(Basis.IDENTITY, a + lever)
	corps.motion = b - a
	var r := _espace.cast_motion(corps)
	corps.motion = Vector3.ZERO
	return r.size() > 0 and r[0] >= 0.999


## Le chemin le moins exposé de `depart` à `arrivee` : une suite de
## [position, genre du passage pour y arriver]. Vide si aucun.
func chemin(depart: Vector3, arrivee: Vector3, rayon_arrivee := 0.08) -> Array:
	var a := noeud(depart)
	var b := noeud(arrivee)
	if a.z < 0 or b.z < 0:
		push_warning("nav : départ %s (%d surf.) ou arrivée %s (%d surf.) hors carte" % [a, (cases[a.x + a.y * nx] as Array).size(), b, (cases[b.x + b.y * nx] as Array).size()])
		return []
	var pb := position(b)
	var ouverts := {a: 0.0}
	var g := {a: 0.0}
	var venu := {}
	var genre_de := {a: 0}
	var fermes := {}
	var trouve := Vector3i(-1, -1, -1)
	var tours := 0
	while not ouverts.is_empty() and tours < 200000:
		tours += 1
		var cur: Vector3i
		var f_min := INF
		for o in ouverts:
			if ouverts[o] < f_min:
				f_min = ouverts[o]
				cur = o
		ouverts.erase(cur)
		var pc := position(cur)
		if Vector2(pc.x - pb.x, pc.z - pb.z).length() <= rayon_arrivee and absf(pc.y - arrivee.y) < 0.06:
			trouve = cur
			break
		fermes[cur] = true
		for v in _voisins(cur):
			var m: Vector3i = v[0]
			if fermes.has(m):
				continue
			var pm := position(m)
			var d := Vector2(pm.x - pc.x, pm.z - pc.z).length() / pas
			var c: float = g[cur] + d * _cout_case(lumiere(m)) + (3.0 if v[1] == 1 else 0.0)
			if c < g.get(m, INF):
				g[m] = c
				venu[m] = cur
				genre_de[m] = v[1]
				ouverts[m] = c + Vector2(pm.x - pb.x, pm.z - pb.z).length() / pas
	if trouve.z < 0:
		return []
	var r: Array = []
	var n := trouve
	while true:
		r.push_front([position(n), genre_de[n], lumiere(n)])
		if not venu.has(n):
			break
		n = venu[n]
	return r
