class_name EtirementDirige
extends Node3D
## « S'étirer », version « maintenir et diriger » (décidée le 23/12, voir
## docs/refonte_maison.md). Activée par ShadowController.etirer_dirige.
##
## On maintient la touche et l'on avance soi-même dans une ombre portée. Une
## partie de la flaque reste au départ (l'ancre), un fil d'encre la relie à la
## tête, tendu comme un élastique :
## - on relâche avant le bout : la tête revient à l'ancre, sans perte ;
## - la lumière baisse, l'ombre pâlit : pareil, la tête revient ;
## - au bout de l'ombre (plus rien devant, en s'éloignant de la lumière), ou
##   de l'autre côté d'un jour trop fin : toute la flaque y passe.
## Étirée, elle n'a plus que `EPAISSEUR` : elle passe là où la flaque bute.
##
## Il faut une ombre franche : là où l'on part, la lumière cachée brûlerait, et
## l'ombre se découpe (de la lumière des deux côtés, à moins de `DEMI_LARGEUR`).
## L'ombre d'un objet, oui ; le noir d'une pièce derrière son mur, non : sinon,
## la télé allumée ferait de tout le hall une « ombre portée ».
## Rien n'est posé à la main, tout vient des lumières et des obstacles
## (CheminOmbre, LightSensor).

## Toute la flaque est passée au bout (vrai) ou revenue au départ (faux).
signal fini(passe: bool)

enum Phase { REPOS, ENTRER, TENDRE, REVENIR, PASSER }

## Hauteur de la flaque étirée, à l'échelle 1 (m) : 8 mm dans la maison.
const EPAISSEUR := 0.04
## Hauteur où l'on cherche ce qui arrêterait la flaque entière (échelle 1).
const HAUTEUR_FLAQUE := 0.25
## Écarts essayés autour de la direction voulue, pour longer un bord (degrés).
const ECARTS: Array[float] = [0.0, 25.0, -25.0, 50.0, -50.0, 75.0, -75.0]
## Directions où l'on regarde s'il reste de l'ombre devant (degrés).
const DEVANT: Array[float] = [0.0, 30.0, -30.0, 60.0, -60.0]
## Distance entre deux points vérifiés le long du fil (m).
const PAS_FIL := 0.08
## De quel côté qu'on regarde, l'ombre finit avant cette distance (m).
const DEMI_LARGEUR := 0.7
## Temps passé au bout avant que la flaque y passe.
const DELAI_BOUT := 0.12

var ombre: ShadowController
var capteur: LightSensor
var phase := Phase.REPOS
## Mise en scène : la tête va d'elle-même vers ce point, sans la touche. INF : au joueur.
var guide := Vector3.INF

var _chemin: CheminOmbre
var _lumiere: Light3D
## Les coudes du fil, de l'ancre à l'avant-dernier point ; la tête suit.
var _fil := PackedVector3Array()
var _tete := Vector3.ZERO
var _hauteur_sol := 0.0
var _sens := Vector3.FORWARD
var _au_bout := 0.0
## Dernier point avant un jour trop fin (INF : pas dans un jour).
var _avant_jour := Vector3.INF
## Parcours du retour ou du passage : le fil figé, et l'avancée dessus (m).
var _trajet := PackedVector3Array()
var _parcouru := 0.0
var _vitesse_trajet := 1.0
var _segment := 0
var _rompu := 0
var _attente_sonde := 0.0

var _ruban: MeshInstance3D
var _ancre: MeshInstance3D
var _materiau: ShaderMaterial


func _ready() -> void:
	top_level = true
	_materiau = ShaderMaterial.new()
	_materiau.shader = preload("res://shaders/fil_encre.gdshader")
	_ruban = MeshInstance3D.new()
	_ruban.name = "Fil"
	_ruban.mesh = ImmediateMesh.new()
	_ruban.material_override = _materiau
	_ruban.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ruban)
	_ancre = MeshInstance3D.new()
	_ancre.name = "Ancre"
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE
	_ancre.mesh = plan
	var rond := _materiau.duplicate() as ShaderMaterial
	rond.set_shader_parameter(&"rond", true)
	_ancre.material_override = rond
	_ancre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ancre)
	_ruban.visible = false
	_ancre.visible = false


## Commence l'étirement si la flaque touche une ombre franche.
func commencer() -> bool:
	var ici := capteur.get_ground_point()
	var debut: Variant = _depart(ici)
	if debut == null:
		return false
	_hauteur_sol = ombre.global_position.y - ici.y
	_fil = PackedVector3Array([debut])
	_tete = ici
	_sens = _chemin.sens(_lumiere, debut)
	_au_bout = 0.0
	_avant_jour = Vector3.INF
	_rompu = 0
	phase = Phase.ENTRER
	return true


## Vrai si l'on pourrait s'étirer d'ici (pour montrer la touche).
func possible() -> bool:
	return phase == Phase.REPOS and _depart(capteur.get_ground_point()) != null


## Longueur du fil (m), de l'ancre à la tête.
func longueur() -> float:
	return _mesurer(_points()) if phase != Phase.REPOS else 0.0


func ancre() -> Vector3:
	return _fil[0] if _fil.size() > 0 else ombre.global_position


## Une image d'étirement. Faux quand la flaque a repris sa forme.
func physique(delta: float) -> bool:
	match phase:
		Phase.ENTRER:
			_tete = _tete.move_toward(_fil[0], ombre.vitesse_tension * 3.0 * delta)
			if _tete.distance_to(_fil[0]) < 0.001:
				phase = Phase.TENDRE
		Phase.TENDRE:
			_tendre(delta)
		Phase.REVENIR, Phase.PASSER:
			_parcouru += _vitesse_trajet * delta
			if _parcouru >= _mesurer(_trajet):
				_terminer()
				return false
			if phase == Phase.REVENIR:
				_tete = _point_du_trajet(_mesurer(_trajet) - _parcouru)
	ombre.global_position = _tete + Vector3.UP * _hauteur_sol
	ombre.orienter_etirement(_sens)
	_dessiner()
	return true


## Coupe court (mort, retour au départ) : la flaque reste où elle est.
func arreter() -> void:
	phase = Phase.REPOS
	guide = Vector3.INF
	_ruban.visible = false
	_ancre.visible = false


# --- Avancer -------------------------------------------------------------------

func _depart(ici: Vector3) -> Variant:
	if _chemin == null or not is_equal_approx(_chemin.echelle, ombre.echelle):
		_chemin = CheminOmbre.new(capteur, ombre.seuil_brulure, ombre.collision_mask,
				ombre.max_step_height, [ombre.get_rid()] as Array[RID], ombre.echelle)
	# On entre dans l'ombre avec l'épaisseur de la flaque : pas question
	# d'attraper, à travers un jour, le noir de l'autre côté d'une porte.
	_chemin.epaisseur = 0.0
	_lumiere = _chemin.lumiere_dominante(ici)
	if _lumiere == null:
		return null
	var debut: Variant = _chemin.depart(_lumiere, ici)
	if debut == null or capteur.apport_libre(_lumiere, debut) < ombre.seuil_brulure:
		return null
	var cote := _chemin.sens(_lumiere, debut).cross(Vector3.UP)
	return debut if _eclaire_vers(debut, cote) and _eclaire_vers(debut, -cote) else null


## Vrai si `_lumiere` éclaire le sol à moins de `DEMI_LARGEUR` vers `cote`.
func _eclaire_vers(p: Vector3, cote: Vector3) -> bool:
	var d := 0.04
	while d <= DEMI_LARGEUR:
		var q := p + cote * d
		if capteur.apport_libre(_lumiere, q) >= ombre.seuil_brulure and not capteur.dans_ombre_de(_lumiere, q):
			return true
		d += 0.04
	return false


func _tendre(delta: float) -> void:
	_chemin.epaisseur = EPAISSEUR * ombre.echelle
	var guidee := guide != Vector3.INF
	if not guidee and not Input.is_action_pressed(&"etirer"):
		_lacher(_bout_atteint())
		return
	if not _fil_tient() or _trop_pale():
		_rompu += 1
		if _rompu > 3:
			_lacher(false)
			return
	else:
		_rompu = 0
	var voulu := ombre.direction_voulue()
	if guidee:
		voulu = ((guide - _tete) * Vector3(1, 0, 1) / 0.05).limit_length()
	if voulu != Vector3.ZERO:
		_avancer(voulu, ombre.vitesse_tension * delta * minf(voulu.length(), 1.0))
	var arrive := _jour_traverse() or (voulu != Vector3.ZERO and _bout_atteint())
	_au_bout = _au_bout + delta if arrive else 0.0
	if _au_bout >= DELAI_BOUT:
		_lacher(true)


## Un pas de `d` mètres vers `voulu`, ou le long du bord de l'ombre.
func _avancer(voulu: Vector3, d: float) -> void:
	var dir := voulu.normalized()
	for ecart in ECARTS:
		var vers := _tete + dir.rotated(Vector3.UP, deg_to_rad(ecart)) * d * cos(deg_to_rad(ecart))
		var p: Variant = _chemin.poser(_tete, vers)
		if p == null:
			continue
		var s := _chemin.sens(_lumiere, p)
		if s == Vector3.ZERO or not _chemin.tient(_lumiere, p, s):
			continue
		if _avant_jour == Vector3.INF and _barre(_tete, p):
			_avant_jour = _tete
		var avant := _tete
		_tete = p
		_sens = s
		_tendre_fil(avant)
		return


## Le fil reste tendu : un coude disparaît dès que la ligne droite passe, un
## autre naît quand elle ne passe plus.
func _tendre_fil(avant: Vector3) -> void:
	while _fil.size() >= 2 and _libre(_fil[_fil.size() - 2], _tete):
		_fil.remove_at(_fil.size() - 1)
	if not _libre(_fil[_fil.size() - 1], _tete) and avant.distance_to(_fil[_fil.size() - 1]) > 0.005:
		_fil.append(avant)


## Vrai si le fil peut aller tout droit de `a` à `b` sans quitter l'ombre.
func _libre(a: Vector3, b: Vector3) -> bool:
	if not _rayon_libre(a, b, EPAISSEUR * ombre.echelle):
		return false
	var n := int(a.distance_to(b) / PAS_FIL)
	for i in range(1, n + 1):
		if not capteur.dans_ombre_de(_lumiere, a.lerp(b, float(i) / (n + 1))):
			return false
	return true


## L'ombre portée a pu bouger sous le fil : un segment vérifié par image.
func _fil_tient() -> bool:
	var pts := _points()
	_segment = (_segment + 1) % (pts.size() - 1)
	if _rompu > 0:
		for i in pts.size() - 1:
			if not _libre(pts[i], pts[i + 1]):
				return false
		return true
	return _libre(pts[_segment], pts[_segment + 1])


## La lumière cachée ne brûlerait plus : l'ombre est trop pâle pour porter la
## tête (la même condition que pour partir). La lumière a baissé, ou l'on
## s'éloigne trop d'elle.
func _trop_pale() -> bool:
	return capteur.apport_libre(_lumiere, _tete) < ombre.seuil_brulure


## Plus d'ombre devant, en s'éloignant de la lumière : le bout.
func _bout_atteint() -> bool:
	if longueur() < ombre.etirement_min or _dans_le_jour():
		return _jour_traverse()
	for a in DEVANT:
		var p: Variant = _chemin.poser(_tete, _tete + _sens.rotated(Vector3.UP, deg_to_rad(a)) * _chemin.pas)
		if p == null:
			continue
		var s := _chemin.sens(_lumiere, p)
		if s != Vector3.ZERO and _chemin.tient(_lumiere, p, s):
			return false
	return true


func _dans_le_jour() -> bool:
	return _avant_jour != Vector3.INF


## Passée sous un jour trop fin, et assez de place pour la flaque entière.
func _jour_traverse() -> bool:
	if not _dans_le_jour() or not _tient_entiere(_tete):
		return false
	if _barre(_avant_jour, _tete):
		return true
	_avant_jour = Vector3.INF   # revenue du même côté
	return false


## Vrai si la flaque entière buterait entre `a` et `b`.
func _barre(a: Vector3, b: Vector3) -> bool:
	return not _rayon_libre(a, b, HAUTEUR_FLAQUE * ombre.echelle)


func _rayon_libre(a: Vector3, b: Vector3, h: float) -> bool:
	var haut := Vector3.UP * h
	var q := PhysicsRayQueryParameters3D.create(a + haut, b + haut, ombre.collision_mask, [ombre.get_rid()])
	return capteur.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Vrai si la flaque, reformée en `p`, ne serait prise dans rien.
func _tient_entiere(p: Vector3) -> bool:
	var forme := ombre.get_node("Collision") as CollisionShape3D
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme.shape
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (_hauteur_sol + 0.02 * ombre.echelle) + forme.position)
	q.collision_mask = ombre.collision_mask
	q.exclude = [ombre.get_rid()]
	return capteur.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# --- Lâcher ----------------------------------------------------------------------

## Fin de la tension : la flaque passe au bout, ou revient à l'ancre.
func _lacher(passe: bool) -> void:
	_trajet = _points()
	var l := _mesurer(_trajet)
	if passe:
		# Collée à un mur, la flaque se reforme un peu en retrait.
		var s := l
		while s > 0.0 and not _tient_entiere(_point_du_trajet(s)):
			s -= 0.02
		passe = s > 0.0
		if passe:
			_tete = _point_du_trajet(s)
	_parcouru = 0.0
	phase = Phase.PASSER if passe else Phase.REVENIR
	_vitesse_trajet = l / clampf(l * 0.22, 0.15, 0.55) if l > 0.0 else 1.0


func _terminer() -> void:
	var passe := phase == Phase.PASSER
	if not passe:
		_tete = _fil[0]
	ombre.global_position = _tete + Vector3.UP * _hauteur_sol
	arreter()
	ombre.reformer()
	fini.emit(passe)


# --- Le fil ------------------------------------------------------------------------

func _points() -> PackedVector3Array:
	var pts := _fil.duplicate()
	pts.append(_tete)
	return pts


static func _mesurer(pts: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


func _point_du_trajet(s: float) -> Vector3:
	for i in range(1, _trajet.size()):
		var d := _trajet[i].distance_to(_trajet[i - 1])
		if s <= d and d > 0.0:
			return _trajet[i - 1].lerp(_trajet[i], maxf(s, 0.0) / d)
		s -= d
	return _trajet[_trajet.size() - 1]


## Le fil d'encre : large aux deux bouts, aminci au milieu, et d'autant plus
## fin qu'il est tendu loin.
func _dessiner() -> void:
	var pts := _points()
	if phase == Phase.PASSER:
		# L'ancre court le long du fil vers la tête.
		var reste := PackedVector3Array([_point_du_trajet(_parcouru)])
		var s := 0.0
		for i in range(1, _trajet.size()):
			s += _trajet[i].distance_to(_trajet[i - 1])
			if s > _parcouru:
				reste.append(_trajet[i])
		pts = reste
	var l := _mesurer(pts)
	var large := ombre.get_blob_scale() * ombre.echelle * 0.5
	var fin := large * lerpf(0.9, 0.5, clampf(l / 2.0, 0.0, 1.0))
	_ancre.visible = true
	_ancre.global_position = pts[0] + Vector3.UP * 0.006
	_ancre.scale = Vector3.ONE * large * lerpf(1.7, 1.2, clampf(l / 2.0, 0.0, 1.0))
	var m := _ruban.mesh as ImmediateMesh
	m.clear_surfaces()
	_ruban.visible = l > 0.02
	if not _ruban.visible:
		return
	_materiau.set_shader_parameter(&"longueur", l)
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var fait := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var d := a.distance_to(b)
		if d < 1e-4:
			continue
		var cote := (b - a).normalized().cross(Vector3.UP)
		var n := maxi(int(d / 0.05), 1)
		for k in n + 1:
			var s := fait + d * k / n
			var bord := minf(s, l - s)
			var w := lerpf(large * 0.9, fin, smoothstep(0.0, minf(0.18, l * 0.5), bord)) * 0.5
			var p := a.lerp(b, float(k) / n) + Vector3.UP * 0.007
			m.surface_set_uv(Vector2(s, 0.0))
			m.surface_add_vertex(p - cote * w)
			m.surface_set_uv(Vector2(s, 1.0))
			m.surface_add_vertex(p + cote * w)
		fait += d
	m.surface_end()
