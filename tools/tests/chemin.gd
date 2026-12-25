extends RefCounted
## Le chemin d'un robot dans une pièce, sur une grille : il contourne les meubles
## et préfère l'ombre. Cotes de la pièce (x, y), rendues en monde par `vers_monde`.

var ombre: ShadowController
var zone: Rect2
var pas := 0.05
var vers_monde: Callable        # (x, y, hauteur) -> Vector3
var lumiere: Callable           # (x, y) -> float


func trouver(de: Vector2, a: Vector2, compte_la_lumiere := true) -> PackedVector2Array:
	var grille := AStarGrid2D.new()
	var cases := Vector2i((zone.size / pas).ceil())
	grille.region = Rect2i(Vector2i.ZERO, cases)
	grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grille.update()
	var forme := CylinderShape3D.new()
	forme.radius = ombre._flat_radius * 0.95
	forme.height = 0.03
	var q := _requete(forme, [ombre.get_rid()])
	for y in cases.y:
		for x in cases.x:
			var c := Vector2i(x, y)
			var p := centre(c)
			if _touche(q, p, 0.035):
				grille.set_point_solid(c)
			elif compte_la_lumiere:
				var l: float = maxf(lumiere.call(p.x, p.y) - ombre.seuil_brulure, 0.0)
				grille.set_point_weight_scale(c, 1.0 + 60.0 * l)
	var d := _case_libre(grille, de)
	var f := _case_libre(grille, a)
	var r := PackedVector2Array()
	if d.x < 0 or f.x < 0:
		return r
	for c in grille.get_id_path(d, f):
		r.append(centre(c))
	return r


## Partout où l'on peut pousser un objet de cette forme depuis `de`.
func ou_va(forme: Shape3D, de: Vector2, hauteur: float, sauf: Array[RID]) -> Array[Vector2]:
	var q := _requete(forme, sauf)
	var r: Array[Vector2] = []
	var file: Array[Vector2i] = [Vector2i(((de - zone.position) / pas).floor())]
	var vus := {file[0]: true}
	while not file.is_empty():
		var c: Vector2i = file.pop_back()
		r.append(centre(c))
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if n in vus or not zone.has_point(centre(n)):
				continue
			vus[n] = true
			if not _touche(q, centre(n), hauteur):
				file.append(n)
	return r


## Par où pousser un objet de cette forme, de `de` à `a` : les coins du trajet.
func trajet(forme: Shape3D, de: Vector2, a: Vector2, hauteur: float, sauf: Array[RID]) -> Array[Vector2]:
	var q := _requete(forme, sauf)
	var depart := Vector2i(((de - zone.position) / pas).floor())
	var but := Vector2i(((a - zone.position) / pas).floor())
	var vient := {depart: depart}
	var file: Array[Vector2i] = [depart]
	var i := 0
	while i < file.size() and but not in vient:
		var c := file[i]
		i += 1
		for d: Vector2i in [c - (vient[c] as Vector2i), Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if n in vient or not zone.has_point(centre(n)) or _touche(q, centre(n), hauteur):
				continue
			vient[n] = c
			file.append(n)
	var r: Array[Vector2] = []
	if but not in vient:
		return r
	r.append(a)
	var c := but
	while c != depart:
		var p: Vector2i = vient[c]
		if p != depart and c - p != p - (vient[p] as Vector2i):
			r.push_front(centre(p))
		c = p
	return r


func centre(c: Vector2i) -> Vector2:
	return zone.position + (Vector2(c) + Vector2.ONE * 0.5) * pas


func _requete(forme: Shape3D, sauf: Array[RID]) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.collision_mask = ombre.collision_mask
	q.exclude = sauf
	return q


func _touche(q: PhysicsShapeQueryParameters3D, p: Vector2, hauteur: float) -> bool:
	q.transform.origin = vers_monde.call(p.x, p.y, hauteur)
	return not ombre.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _case_libre(grille: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i(((p - zone.position) / pas).floor())
	var mieux := Vector2i(-1, -1)
	var loin := 0.3
	for y in range(-6, 7):
		for x in range(-6, 7):
			var k := c + Vector2i(x, y)
			if grille.is_in_boundsv(k) and not grille.is_point_solid(k) and centre(k).distance_to(p) < loin:
				loin = centre(k).distance_to(p)
				mieux = k
	return mieux
