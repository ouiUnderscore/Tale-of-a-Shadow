class_name SurMarches
extends RefCounted
## L'ombre dans un escalier (27/12) : plus besoin de sauter à chaque marche. On avance,
## elle monte ou descend toute seule.
##
## En flaque, l'encre suit le bois : elle se plie sur la marche et coule le long de la
## contremarche. Debout, elle grimpe d'un petit bond. Entre deux marches, la physique
## ordinaire reprend ; le saut marche toujours.

## Des marches un peu plus hautes que son saut resteraient des obstacles (en taille).
const PLUS_HAUTE := 1.15
## Ce qu'elle regarde de part et d'autre pour se plier (m, en taille d'elle).
const PORTEE := 1.7
## Le chemin d'un bond, debout, et sa hauteur en plus de la marche (en taille d'elle).
const BOND := 1.5
const ELAN := 0.16
## D'une marche à l'autre, on va plus vite qu'à plat : un escalier prend à peine plus de
## temps que la même distance au sol.
const VIF := 2.4
const VIF_DEBOUT := 1.7
## On ne prend une marche qu'en allant vers elle (à moins de 60°) : qui longe le pied de
## l'escalier passe à côté.
const FRANC := 0.5

var ombre: ShadowController
var escalier: Escalier
## Entre deux marches : c'est elle qui se déplace, pas la physique.
var en_passage := false
## Ce qu'on a demandé pendant ce temps (se transformer), fait à l'arrivée.
var attend: StringName = &""

var _s := 0.0
var _s_avant := 0.0            # au pas de physique d'avant : l'affichage est entre les deux
var _ecart := 0.0
var _ecart_entree := 0.0
var _bas := 0.0
var _haut := 0.0
var _x := Vector2.ZERO        # l'avancée en bas et en haut du passage
var _y := Vector2.ZERO
var _bond := 0.0
var _cap := 1.0
var _attendu := Vector3.ZERO
var _place := 0.0
var _plis := PackedVector3Array()


## Une image de déplacement. Vrai si c'est l'escalier qui la joue.
func avancer(direction: Vector3, vitesse: float, delta: float) -> bool:
	var o := ombre
	if en_passage and o.global_position.distance_to(_attendu) > 0.06 * o.echelle:
		en_passage = false          # on l'a posée ailleurs
	if not en_passage and not _entrer(direction):
		return false
	_s_avant = _s
	var allant := direction.dot(escalier.sens)
	# Lâchée en route, elle finit son geste.
	if absf(allant) > 0.05:
		_cap = signf(allant)
	else:
		allant = _cap * 0.8
	var d := allant * vitesse * delta * (VIF_DEBOUT if o.form == ShadowController.Form.HUMAN else VIF)
	_ecart += direction.dot(escalier.large) * vitesse * delta
	var bord := maxf(escalier.demi_largeur - o._flat_radius * 1.1, 0.0)
	_ecart = clampf(_ecart, minf(-bord, _ecart_entree), maxf(bord, _ecart_entree))
	var p: Vector2
	var fini := false
	if o.form == ShadowController.Form.HUMAN:
		_bond = clampf(_bond + d / (BOND * o.echelle), 0.0, 1.0)
		p = Vector2(lerpf(_x.x, _x.y, _bond), lerpf(_y.x, _y.y, smoothstep(0.02, 0.72, _bond)) + ELAN * o.echelle * sin(_bond * PI))
		fini = (_bond >= 1.0 and _cap > 0.0) or (_bond <= 0.0 and _cap < 0.0)
	else:
		_s = clampf(_s + d, _bas, _haut)
		p = escalier.point(_s)
		fini = (_s >= _haut and _cap > 0.0) or (_s <= _bas and _cap < 0.0)
	if fini:
		en_passage = false
		p = Vector2(_x.y, _y.y) if _cap > 0.0 else Vector2(_x.x, _y.x)
	o.global_position = escalier.vers_monde(p, _ecart)
	if fini:
		o.global_position.y += 0.002 * o.echelle
	_attendu = o.global_position
	o.velocity = (escalier.sens * allant + escalier.large * direction.dot(escalier.large)) * vitesse
	return true



## Au pied d'une marche en montant, au bord d'une autre en descendant.
func _entrer(direction: Vector3) -> bool:
	var o := ombre
	if not o.is_on_floor() or o.held or o.velocity.y > 0.01 or direction.is_zero_approx():
		return false
	if not _trouver():
		return false
	var allant := direction.dot(escalier.sens)
	if absf(allant) < FRANC * direction.length():
		return false
	var ici := escalier.vers_ici(o.global_position)
	var r := (o._collision.shape as CylinderShape3D).radius
	for m in escalier.ressauts:
		if m.z - m.y > PLUS_HAUTE * o.echelle:
			continue
		var bas := m.x - maxf(r, o._flat_radius) - 0.05 * o.echelle
		var haut := m.x + 0.1 * o.echelle
		var monte := allant > 0.0 and absf(ici.y - m.y) < 0.15 * o.echelle and ici.x >= bas - 0.01 * o.echelle and ici.x < m.x
		var descend := allant < 0.0 and absf(ici.y - m.z) < 0.15 * o.echelle and ici.x <= haut and ici.x > bas
		if not monte and not descend:
			continue
		_x = Vector2(bas, haut)
		_y = Vector2(m.y, m.z)
		_ecart = ici.z
		_ecart_entree = ici.z
		_cap = signf(allant)
		# Debout, il faut la place d'arriver.
		if o.form == ShadowController.Form.HUMAN:
			var la := escalier.vers_monde(Vector2(haut, m.z) if monte else Vector2(bas, m.y), _ecart)
			if not o._tient_en(la + Vector3.UP * 0.05 * o.echelle, 0.9):
				return false
			_bond = 0.0 if monte else 1.0
			_x = Vector2(minf(ici.x, bas) if monte else bas, haut if monte else ici.x)
		_bas = escalier.distance(bas)
		_haut = escalier.distance(haut)
		_s = clampf(escalier.distance(ici.x), _bas, _haut)
		en_passage = true
		return true
	return false


## L'escalier où elle est, s'il y en a un.
func _trouver() -> bool:
	var p := ombre.global_position
	if escalier and _y_est(escalier, p):
		return true
	escalier = null
	for corps in ombre.get_tree().get_nodes_in_group(Escalier.GROUPE):
		var e := Escalier.de(corps as StaticBody3D)
		if e and _y_est(e, p):
			escalier = e
			return true
	return false


func _y_est(e: Escalier, p: Vector3) -> bool:
	var ici := e.vers_ici(p)
	if absf(ici.z) > e.demi_largeur + 0.1 * ombre.echelle:
		return false
	if ici.x < e.ligne[0].x or ici.x > e.ligne[e.ligne.size() - 1].x:
		return false
	return en_passage or absf(ici.y - e.hauteur(ici.x)) < 0.2 * ombre.echelle


# --- Le dessin : ce qui est à plat se plie ------------------------------------------

## Plie la flaque, son halo et sa silhouette sur les marches qu'elle touche.
func plier(matieres: Array[ShaderMaterial]) -> void:
	var l := PackedVector3Array()
	if (en_passage or ombre.is_on_floor()) and not ombre.sur_mur and ombre._gather < 0.05 and _trouver():
		# Là où elle est affichée, entre deux pas de physique : calculé sur sa vraie place,
		# le pli s'enfonçait d'un centimètre dans le bois à chaque marche.
		var ici := escalier.vers_ici(ombre.get_global_transform_interpolated().origin)
		var centre := Vector2(ici.x, ici.y)
		if en_passage and ombre.form == ShadowController.Form.FLAT:
			_place = lerpf(_s_avant, _s, Engine.get_physics_interpolation_fraction())
		else:
			_place = escalier.distance(ici.x)
			if ombre.form == ShadowController.Form.HUMAN:
				centre.y = escalier.point(_place).y      # debout, son halo saute avec elle
		l = escalier.autour(_place, PORTEE * ombre.echelle, centre)
	# Un seul tronçon, à plat et sans tapis : rien à plier.
	var plie := l.size() > 2 or (l.size() == 2 and l[0].z > 0.001)
	_plis = l if plie else PackedVector3Array()
	for m in matieres:
		if m == null:
			continue
		m.set_shader_parameter(&"n_plis", mini(l.size(), 10) if plie else 0)
		if plie:
			var tout := l.duplicate()
			tout.resize(10)
			m.set_shader_parameter(&"plis", tout)
			m.set_shader_parameter(&"plis_sens", Vector2(escalier.sens.x, escalier.sens.z))



## La place et l'inclinaison de ce qui est posé sur elle (ses yeux), une fois pliée.
func poser(t: Transform3D, centre: Vector3) -> Transform3D:
	if _plis.size() < 2:
		return t
	var r := t.origin - centre
	var u := r.dot(escalier.sens)
	var i := 0
	while i < _plis.size() - 2 and u > _plis[i + 1].x:
		i += 1
	var a := _plis[i]
	var long := Vector2(_plis[i + 1].y - a.y, _plis[i + 1].z - a.z).normalized()
	var p := Vector2(a.y, a.z) + long * (u - a.x)
	var dehors := Vector3.UP * long.x - escalier.sens * long.y
	var ou := centre + r - escalier.sens * u - Vector3.UP * r.y + escalier.sens * p.x + Vector3.UP * p.y + dehors * r.y
	return Transform3D(Basis(escalier.large, long.angle()) * t.basis, ou)
