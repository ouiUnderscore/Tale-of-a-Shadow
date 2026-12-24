class_name CheminOmbre
extends RefCounted
## « S'étirer » : le chemin qu'une ombre portée ouvre à la flaque.
##
## On suit l'ombre portée de la lumière qui domine là où est la flaque (celle
## qui l'éclairerait le plus sans obstacle). Une ombre portée s'étend à
## l'opposé de sa lumière. On explore donc le sol par petits pas (une grille
## de `PAS`), toujours en s'éloignant de la lumière (droit devant ou en
## diagonale, jamais de côté ni en arrière), tant que le sol est caché d'elle
## par un obstacle (la flaque étirée, mesurée en ligne, voir LightSensor.ligne,
## n'en reçoit rien). Les autres lumières ne l'arrêtent pas : elle brûle en
## les traversant, mais vite (voir `tient`). On glisse jusqu'au point exploré le plus
## loin de la lumière : le bout de l'ombre, ou celui d'une autre ombre qui la
## touche (les ombres s'enchaînent).
##
## Plus la lumière est rasante, plus l'ombre portée est longue, plus on va loin.
## Rien n'est posé à la main : tout vient des vraies lumières et des vrais
## obstacles, comme ce qu'on voit à l'écran.

## Longueur d'un pas du chemin à l'échelle 1, en mètres (voir `pas`).
const PAS := 0.08
## Pas minimal : en dessous, l'exploration d'une grande ombre coûte trop cher.
const PAS_MIN := 0.04
## Un pas n'est permis que s'il s'éloigne assez de la lumière : cosinus de
## l'angle maximal avec la direction de l'ombre (≈ 70°, diagonales comprises).
const COS_ECART := 0.34
## Surface maximale explorée, en m² (4000 points de `PAS`). Les ombres des
## meubles ne rapetissent pas avec la flaque : la surface reste la même.
const SURFACE_MAX := 25.6
## Nombre maximal de points explorés : `SURFACE_MAX` sur la grille de `pas`
## (une petite flaque explore à pas plus fins, donc plus de points).
var points_max: int = 4000
## Distances où l'on cherche une ombre portée à toucher, autour de la flaque
## (à l'échelle 1 ; × `echelle`).
const CONTACT: Array[float] = [0.12, 0.24, 0.36, 0.48]
## Directions essayées sur chaque cercle de contact.
const DIRECTIONS_CONTACT := 16
## Composante horizontale minimale d'une lumière directionnelle : un astre
## à la verticale ne fait pas d'ombre qui s'étire.
const RASANCE_MIN := 0.05

var capteur: LightSensor
## Seuil de brûlure de l'ombre (ShadowController.seuil_brulure).
var seuil: float = 0.1
## Ce sur quoi la flaque marche et se cogne.
var masque_sol: int = 1
## Hauteur de marche franchissable.
var marche: float = 0.3
## Corps à ignorer pour les rayons de marche (la flaque elle-même).
var exclure: Array[RID] = []
## Taille de la flaque (ShadowController.echelle).
var echelle: float = 1.0
## Pas de la grille d'exploration, en mètres.
var pas: float = PAS
## Explorer aussi en travers et vers la lumière, en commençant par le plus loin
## de la lumière : on trouve vite le bout, même par un détour. Il est sûr quand
## `SANS_MIEUX` cases de suite n'ont rien trouvé de plus loin (`bout_sur`).
var tout_autour := false
const SANS_MIEUX := 300
## Les cases à voir, rangées par éloignement (tranches de 5 cm).
var _tranches := {}
var _tranche_max := -1000000
var _depuis_mieux := 0
## Épaisseur de la flaque étirée (m) : elle passe sous ce qui est plus haut
## (un jour trop fin pour la flaque). 0 : l'épaisseur de la flaque entière.
var epaisseur: float = 0.0


func _init(p_capteur: LightSensor, p_seuil: float, p_masque: int, p_marche: float,
		p_exclure: Array[RID], p_echelle: float = 1.0) -> void:
	capteur = p_capteur
	seuil = p_seuil
	masque_sol = p_masque
	marche = p_marche
	exclure = p_exclure
	echelle = p_echelle
	pas = clampf(PAS * echelle, PAS_MIN, PAS)
	points_max = int(SURFACE_MAX / (pas * pas))


## La lumière qui domine au sol en `position` (la plus forte sans obstacle),
## ou null s'il n'y en a aucune.
func lumiere_dominante(position: Vector3) -> Light3D:
	var meilleure: Light3D = null
	var forte := 0.0
	for l in capteur.get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		if not l is Light3D:
			continue
		var f := capteur.apport_libre(l as Light3D, position)
		if f > forte:
			forte = f
			meilleure = l as Light3D
	return meilleure


## Les lumières qui donneraient au moins `mini` au sol en `position` sans
## obstacle, de la plus forte à la plus faible.
func lumieres(position: Vector3, mini: float) -> Array[Light3D]:
	var forces := {}
	for l in capteur.get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		if l is Light3D:
			var f := capteur.apport_libre(l as Light3D, position)
			if f >= mini:
				forces[l] = f
	var liste: Array[Light3D] = []
	liste.assign(forces.keys())
	liste.sort_custom(func(a: Light3D, b: Light3D) -> bool: return forces[a] > forces[b])
	return liste


## Direction (horizontale, unitaire) dans laquelle l'ombre portée par
## `lumiere` s'étend en `position` ; ZERO si elle ne s'étend pas.
func sens(lumiere: Light3D, position: Vector3) -> Vector3:
	var d: Vector3
	if lumiere is DirectionalLight3D:
		d = -lumiere.global_basis.z.normalized()
		d.y = 0.0
		if d.length() < RASANCE_MIN:
			return Vector3.ZERO
	else:
		d = position - lumiere.global_position
		d.y = 0.0
		if d.length() < 0.001:
			return Vector3.ZERO
	return d.normalized()


## Vrai si la flaque étirée dans le sens `dir` (celui de l'ombre, voir `sens`)
## peut se tenir en `position` : dans l'ombre portée de `lumiere`, que
## `lumiere` n'y éclaire pas (mesurée en ligne).
##
## Les AUTRES lumières ne comptent pas : on suit l'ombre de la lumière qui
## domine, même là où une plus faible éclaire. La flaque y brûle comme
## partout (ShadowController mesure la lumière pendant le glissement), mais
## elle y passe vite. Plus de lumière, c'est un chemin plus long, mais plus
## de danger (salon : la neige de la télé).
func tient(lumiere: Light3D, position: Vector3, dir: Vector3) -> bool:
	if not capteur.dans_ombre_de(lumiere, position):
		return false
	var avant := capteur.ligne
	capteur.ligne = dir
	var details := []
	capteur.measure_at(position, details)
	capteur.ligne = avant
	for d in details:
		if d.light == lumiere:
			return d.level < seuil
	return true


## Le point du sol où l'on arrive en allant de `depuis` vers `vers` (au ras du
## sol), ou null si un mur barre la route ou s'il n'y a pas de sol (vide,
## marche trop haute).
func poser(depuis: Vector3, vers: Vector3) -> Variant:
	var espace := capteur.get_world_3d().direct_space_state
	var haut := Vector3.UP * (epaisseur if epaisseur > 0.0 else minf(marche, 0.12))
	var q := PhysicsRayQueryParameters3D.create(depuis + haut, vers + haut, masque_sol, exclure)
	if not espace.intersect_ray(q).is_empty():
		return null
	# Sous un jour, le rayon part de sous la porte, pas de l'intérieur.
	var dessus := haut if epaisseur > 0.0 else Vector3.UP * marche
	q = PhysicsRayQueryParameters3D.create(vers + dessus, vers + Vector3.DOWN * marche,
			masque_sol, exclure)
	var sol := espace.intersect_ray(q)
	if sol.is_empty():
		return null
	return sol.position


## Le point où commence le glissement : là où est la flaque si elle est déjà
## dans l'ombre portée, sinon l'ombre portée qu'elle touche (la plus proche).
## null si elle n'en touche aucune.
func depart(lumiere: Light3D, position: Vector3) -> Variant:
	var dir := sens(lumiere, position)
	if dir == Vector3.ZERO:
		return null
	if tient(lumiere, position, dir):
		return position
	for r0 in CONTACT:
		var r := r0 * echelle
		var meilleur: Variant = null
		var aligne := -INF
		for k in DIRECTIONS_CONTACT:
			var d := dir.rotated(Vector3.UP, TAU * k / DIRECTIONS_CONTACT)
			var p: Variant = poser(position, position + d * r)
			if p == null:
				continue
			var s := sens(lumiere, p)
			if s == Vector3.ZERO or not tient(lumiere, p, s):
				continue
			# À distance égale, on préfère l'ombre qui part déjà dans le bon sens.
			if d.dot(dir) > aligne:
				aligne = d.dot(dir)
				meilleur = p
		if meilleur != null:
			return meilleur
	return null


## Le chemin depuis `debut` (déjà dans l'ombre) jusqu'au point de l'ombre
## portée le plus loin de la lumière, ombres qui se touchent comprises, d'un
## seul coup (voir `commencer` pour l'étaler sur plusieurs images).
func tracer(lumiere: Light3D, debut: Vector3) -> PackedVector3Array:
	commencer(lumiere, debut)
	avancer(-1)
	return chemin()


## Exploration en cours (voir `commencer`, `avancer`, `chemin`).
const _VOISINS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
var _lumiere: Light3D
var _debut: Vector3
var _points := {}
var _parents := {}
var _file: Array[Vector2i] = []
var _lu := 0
## Cases déjà jugées hors de l'ombre (la lumière ne dépend pas d'où l'on vient).
var _exclues := {}
var _loin := Vector2i.ZERO
var _loin_val := 0.0


## Pour les tests à temps fixe (tools/tests/lancer_tests.sh) : un nombre de cases
## par appel à la place du budget de temps, sinon le calcul s'étale sur plus
## d'images quand la machine est chargée. 0 : le budget de temps, comme en jeu.
static var _cases_par_appel := int(OS.get_environment("OMBRE_CASES"))


## Commence l'exploration de l'ombre portée depuis `debut`.
func commencer(lumiere: Light3D, debut: Vector3) -> void:
	_lumiere = lumiere
	_debut = debut
	_points = {Vector2i.ZERO: debut}
	_parents = {Vector2i.ZERO: Vector2i.ZERO}
	_file = [Vector2i.ZERO]
	_lu = 0
	_exclues = {}
	_loin = Vector2i.ZERO
	_loin_val = _eloignement(lumiere, debut)
	_tranches = {}
	_tranche_max = -1000000
	_depuis_mieux = 0
	_ranger(Vector2i.ZERO, _loin_val)


func _ranger(c: Vector2i, e: float) -> void:
	var t := floori(e / 0.05)
	if not _tranches.has(t):
		_tranches[t] = []
	_tranches[t].append(c)
	_tranche_max = maxi(_tranche_max, t)


func bout_sur() -> bool:
	return _depuis_mieux > SANS_MIEUX or _lu >= _file.size()


## De combien le bout exploré est plus loin de la lumière que `position` (m).
func gain(position: Vector3) -> float:
	return _loin_val - _eloignement(_lumiere, position)


## La case à voir la plus loin de la lumière.
func _suivante() -> Vector2i:
	while not _tranches.has(_tranche_max):
		_tranche_max -= 1
	var pile: Array = _tranches[_tranche_max]
	var c: Vector2i = pile.pop_back()
	if pile.is_empty():
		_tranches.erase(_tranche_max)
	return c


## Poursuit l'exploration pendant au plus `budget_us` microsecondes (sans
## limite si négatif). Vrai quand elle est finie.
func avancer(budget_us: int) -> bool:
	var fin := Time.get_ticks_usec() + budget_us
	var cases := 0
	while _lu < _file.size() and _points.size() < points_max:
		if budget_us >= 0:
			if _cases_par_appel > 0:
				if cases >= _cases_par_appel:
					return false
				cases += 1
			elif Time.get_ticks_usec() > fin:
				return false
		var c := _suivante() if tout_autour else _file[_lu]
		_lu += 1
		_depuis_mieux += 1
		var p: Vector3 = _points[c]
		var dir := sens(_lumiere, p)
		if dir == Vector3.ZERO:
			continue
		for v in _VOISINS:
			var n := c + v
			if _points.has(n) or _exclues.has(n):
				continue
			var d := Vector3(v.x, 0.0, v.y).normalized()
			if d.dot(dir) < COS_ECART and not tout_autour:
				continue
			var cible := Vector3(_debut.x + n.x * pas, p.y, _debut.z + n.y * pas)
			var q: Variant = poser(p, cible)
			if q == null:
				continue
			var s := sens(_lumiere, q)
			if s == Vector3.ZERO or not tient(_lumiere, q, s):
				_exclues[n] = true
				continue
			_points[n] = q
			_parents[n] = c
			_file.append(n)
			var e := _eloignement(_lumiere, q)
			if tout_autour:
				_ranger(n, e)
			if e > _loin_val:
				_depuis_mieux = 0
				_loin_val = e
				_loin = n
	return true


## Le chemin du début jusqu'au point exploré le plus loin de la lumière.
func chemin() -> PackedVector3Array:
	var res := PackedVector3Array()
	if _points.is_empty():
		return res
	var k := _loin
	while true:
		res.append(_points[k])
		if k == Vector2i.ZERO:
			break
		k = _parents[k]
	res.reverse()
	return res


## Le chemin exploré depuis `position` jusqu'au point le plus loin de la lumière :
## on revient de case en case jusqu'au chemin principal, puis on le suit, sans
## quitter l'ombre. Vide si `position` n'est près d'aucune case explorée.
func chemin_depuis(position: Vector3) -> PackedVector3Array:
	var ici := Vector2i(roundi((position.x - _debut.x) / pas), roundi((position.z - _debut.z) / pas))
	var pres := INF
	var c := ici
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var k := ici + Vector2i(dx, dy)
			if _points.has(k):
				var e := (_points[k] as Vector3).distance_to(position)
				if e < pres:
					pres = e
					c = k
	if pres == INF:
		return PackedVector3Array()
	# Le chemin principal, de son bout au début.
	var principal: Array[Vector2i] = [_loin]
	while principal[-1] != Vector2i.ZERO:
		principal.append(_parents[principal[-1]])
	var res := PackedVector3Array()
	var rang := principal.find(c)
	while rang < 0:
		res.append(_points[c])
		c = _parents[c]
		rang = principal.find(c)
	for i in range(rang, -1, -1):
		res.append(_points[principal[i]])
	return res


## Distance à la lumière le long de son ombre (mesure du « plus loin »).
func _eloignement(lumiere: Light3D, p: Vector3) -> float:
	if lumiere is DirectionalLight3D:
		var d := -lumiere.global_basis.z
		return Vector2(d.x, d.z).normalized().dot(Vector2(p.x, p.z))
	var o := lumiere.global_position
	return Vector2(p.x - o.x, p.z - o.z).length()


## Où se laisser porter quand l'ombre bouge : `position` si elle y tient
## encore, sinon le point de l'ombre le plus proche (à `portee` au plus),
## sinon null (l'ombre est partie).
func porter(lumiere: Light3D, position: Vector3, portee: float) -> Variant:
	var dir := sens(lumiere, position)
	if dir == Vector3.ZERO:
		return null
	if tient(lumiere, position, dir):
		return position
	var r := pas * 0.5
	while r <= portee + 0.001:
		for k in DIRECTIONS_CONTACT:
			var d := dir.rotated(Vector3.UP, TAU * k / DIRECTIONS_CONTACT)
			var p: Variant = poser(position, position + d * r)
			if p == null:
				continue
			var s := sens(lumiere, p)
			if s != Vector3.ZERO and tient(lumiere, p, s):
				return p
		r += pas * 0.5
	return null
