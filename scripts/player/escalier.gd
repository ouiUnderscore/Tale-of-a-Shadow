class_name Escalier
extends RefCounted
## Le profil d'un escalier, mesuré une fois sur ses collisions : du sol au palier, une
## ligne brisée qui suit chaque marche. SurMarches y fait couler l'ombre.
##
## Repère : x avance dans le sens de la montée, y est la hauteur du monde.

const GROUPE := &"marches"
## Les objets des pièces qui sont des marches.
const NOMS := ["SET_Escalier", "SET_Marches"]
## Un ressaut plus petit se franchit déjà seul ; un pas de mesure (m).
const RESSAUT := 0.07
const PAS := 0.02
## Ce qu'on mesure du sol et du palier, au-delà des marches (m).
const AUTOUR := 0.5
## L'encre passe à un cheveu du bois, et par-dessus le nez des marches s'il dépasse.
const CHEVEU := 0.011
const NEZ := 0.031
## Sur l'arête, un peu plus haut : le dessin y coupe le coin au lieu de le suivre.
const ARETE := 0.004
## L'épaisseur du tapis posé sur les marches, sans collision.
const TAPIS := 0.0095

var origine := Vector3.ZERO
var sens := Vector3.FORWARD
var large := Vector3.RIGHT
var demi_largeur := 0.0
## Les contremarches : (avancée, hauteur du bas, hauteur du haut).
var ressauts: Array[Vector3] = []
## La ligne brisée, et la distance parcourue le long à chaque sommet.
var ligne := PackedVector2Array()
var parcours := PackedFloat32Array()
## De combien le dessin passe au-dessus du bois, à chaque sommet.
var dessus := PackedFloat32Array()


## Marque les marches d'une pièce qu'on vient de charger.
static func marquer(piece: Node) -> void:
	for nom: String in NOMS:
		for n in piece.find_children(nom + "*", "MeshInstance3D", true, false):
			if String(n.name).trim_prefix(nom).trim_prefix("_").is_valid_int() or n.name == nom:
				for corps in n.get_children():
					if corps is StaticBody3D:
						corps.add_to_group(GROUPE)


## L'escalier de ces marches (mesuré la première fois), ou null si ça n'en est pas un.
static func de(corps: StaticBody3D) -> Escalier:
	if not corps.has_meta(&"escalier"):
		var e := Escalier.new()
		corps.set_meta(&"escalier", e if e._mesurer(corps) else null)
	return corps.get_meta(&"escalier") as Escalier


func _mesurer(corps: StaticBody3D) -> bool:
	var geo := corps.get_parent() as MeshInstance3D
	if geo == null:
		return false
	var b := geo.global_transform * geo.get_aabb()
	var c := b.get_center()
	var en_x := b.size.x > b.size.z
	var axe := Vector3.RIGHT if en_x else Vector3.BACK
	var demi := (b.size.x if en_x else b.size.z) * 0.5
	demi_largeur = (b.size.z if en_x else b.size.x) * 0.5
	var espace := corps.get_world_3d().direct_space_state
	var sol := func(x: float, haut: float) -> float:
		var p := c + axe * x
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, haut, p.z), Vector3(p.x, b.position.y - 0.4, p.z), corps.collision_layer & 1)
		var r := espace.intersect_ray(q)
		return r.position.y if not r.is_empty() else NAN
	var debut: float = sol.call(-demi + 0.03, b.end.y + 0.08)
	var fin: float = sol.call(demi - 0.03, b.end.y + 0.08)
	if is_nan(debut) or is_nan(fin) or absf(fin - debut) < 0.3:
		return false
	sens = axe if fin > debut else -axe
	large = sens.cross(Vector3.UP)
	origine = Vector3(c.x, 0.0, c.z) - sens * demi
	var signe := 1.0 if fin > debut else -1.0
	# De juste au-dessus de la marche où l'on est : un autre sol passe parfois plus haut.
	var a := func(x: float, y: float) -> float: return sol.call((x - demi) * signe, y + 0.3)
	# On monte pas à pas ; à chaque ressaut, on cherche où il est, au dixième de millimètre.
	var nez := NEZ if geo.get_parent().has_node(NodePath(String(geo.name) + "_Nez")) else CHEVEU
	var tapis := TAPIS if geo.get_parent().has_node(NodePath(String(geo.name) + "_Tapis")) else 0.0
	var x := -AUTOUR
	var y := NAN
	while x < demi * 2.0 + AUTOUR:
		var y2: float = a.call(x + PAS, b.position.y if is_nan(y) else y)
		if is_nan(y):
			y = y2
			if not is_nan(y):
				ligne.append(Vector2(x + PAS, y))
		elif not is_nan(y2) and y2 - y > RESSAUT:
			var g := x
			var d := x + PAS
			for i in 9:
				var m := (g + d) * 0.5
				var ym: float = a.call(m, y)
				if not is_nan(ym) and ym - y > RESSAUT:
					d = m
				else:
					g = m
			# La contremarche dépasse parfois un peu de sa marche : la vraie hauteur est après.
			y2 = a.call(d + 0.05, y)
			ressauts.append(Vector3(d, y, y2))
			ligne.append(Vector2(d - CHEVEU, y))
			ligne.append(Vector2(d - nez, y2))
			y = y2
		elif is_nan(y2):
			break
		x += PAS
	ligne.append(Vector2(x, y))
	if ressauts.size() < 2:
		return false
	parcours.append(0.0)
	for i in range(1, ligne.size()):
		parcours.append(parcours[i - 1] + ligne[i].distance_to(ligne[i - 1]))
	for i in ligne.size():
		var arete := ARETE if i > 1 and i % 2 == 0 else 0.0
		dessus.append(arete + (tapis if i > 1 and i < ligne.size() - 2 else 0.0))
	return true


## Là où est `p` : (avancée, hauteur, écart au milieu).
func vers_ici(p: Vector3) -> Vector3:
	var r := p - origine
	return Vector3(r.dot(sens), p.y, r.dot(large))


func vers_monde(ici: Vector2, ecart: float) -> Vector3:
	var p := origine + sens * ici.x + large * ecart
	return Vector3(p.x, ici.y, p.z)


## Le point du profil à la distance `s` ; il se prolonge à plat aux deux bouts.
func point(s: float) -> Vector2:
	var i := clampi(parcours.bsearch(s) - 1, 0, ligne.size() - 2)
	var a := ligne[i]
	return a + (ligne[i + 1] - a).normalized() * (s - parcours[i])


## De combien le dessin passe au-dessus du bois à la distance `s`.
func _dessus(s: float) -> float:
	var i := clampi(parcours.bsearch(s) - 1, 0, ligne.size() - 2)
	return lerpf(dessus[i], dessus[i + 1], clampf((s - parcours[i]) / (parcours[i + 1] - parcours[i]), 0.0, 1.0))


## La distance de l'avancée `x`, pour qui est posé sur une marche.
func distance(x: float) -> float:
	for i in range(0, ligne.size() - 1, 2):      # à plat : un tronçon sur deux
		if x <= ligne[i + 1].x or i == ligne.size() - 2:
			return parcours[i] + maxf(x - ligne[i].x, 0.0)
	return parcours[parcours.size() - 1]


## La hauteur des marches à l'avancée `x`.
func hauteur(x: float) -> float:
	var y := ligne[0].y
	for r in ressauts:
		if x < r.x:
			break
		y = r.z
	return y


## Le profil autour de `s`, pour le pli : la distance depuis `s`, puis l'avancée et la
## hauteur depuis `ici`, là où est affiché ce qui se plie.
func autour(s: float, portee: float, ici: Vector2) -> PackedVector3Array:
	var l := PackedVector3Array()
	var p := point(s - portee)
	l.append(Vector3(-portee, p.x - ici.x, p.y - ici.y + _dessus(s - portee)))
	for i in ligne.size():
		if parcours[i] > s - portee and parcours[i] < s + portee:
			l.append(Vector3(parcours[i] - s, ligne[i].x - ici.x, ligne[i].y - ici.y + dessus[i]))
	p = point(s + portee)
	l.append(Vector3(portee, p.x - ici.x, p.y - ici.y + _dessus(s + portee)))
	return l
