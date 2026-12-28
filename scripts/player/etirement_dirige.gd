class_name EtirementDirige
extends Node3D
## « S'étirer », version « maintenir et diriger » (décidée le 23/12, voir
## docs/refonte_maison.md). Activée par ShadowController.etirer_dirige.
##
## On maintient la touche et l'on avance soi-même dans une ombre portée. Une
## partie de la flaque reste au départ (l'ancre), un fil d'encre la relie à la
## tête, tendu comme un élastique :
## - on relâche là où toute la flaque tient à l'ombre : elle y passe ;
## - on relâche ailleurs : la tête revient à l'ancre, sans perte ;
## - la lumière baisse, l'ombre pâlit : pareil, la tête revient ;
## - au bout de l'ombre (plus rien devant, en s'éloignant de la lumière), ou
##   de l'autre côté d'un jour trop fin : toute la flaque y passe.
## Étirée, elle n'a plus que `EPAISSEUR` : elle passe là où la flaque bute.
##
## On ne dirige qu'à peu près : la main prend la branche d'ombre la plus proche de
## la direction demandée, une seule touche suffit pour une ombre en biais.
##
## La main posée dans l'ombre d'un objet qui se pousse (Grabbable), ou contre
## lui, le saisit (touche « saisir ») : tant qu'on tient, il copie nos gestes, et
## la main reste dans son ombre. Le fil, lui, doit rester à l'abri : il casse si
## l'objet qu'on emporte le découvre.
##
## Au pied d'un mur où l'ombre grimpe (`ombre.etirer_murs`), la main grimpe avec
## elle : pousser vers le mur monte, tirer redescend. Si l'ombre baisse, la main
## redescend avec elle. La flaque, elle, ne passe pas au bout : en haut, la main
## ne peut que toucher ou faire tomber quelque chose.
##
## Il faut une ombre franche : là où l'on part, la lumière cachée brûlerait, et
## l'ombre se découpe (de la lumière des deux côtés, à moins de `ombre.etirer_demi_largeur`).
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
## Bloquée, la tête se décale de cette distance au plus, si l'ombre continue là (m).
const DETOUR := 0.5
const PAS_DETOUR := 0.04
## Un pas du chemin éclairé d'avance (m).
const PAS_APERCU := 0.05
## Pas de la recherche du bord de l'ombre (m) : plus fin que la plus mince
## bande de lumière entre deux ombres.
const PAS_BORD := 0.015
## Une ombre bordée par un mur se découpe si elle est étroite : du mur à la
## lumière, pas plus que ça (m). Au pied de la porte d'entrée, 0,51 ; le grand
## noir de la porte du frigo, 0,59, n'en est pas une.
const LARGEUR_BORDEE := 0.55
## Pour partir du pied d'un mur : la flaque en est à cette distance au plus, et la
## lumière y mord à cette hauteur au plus (m).
const PIED_PORTEE := 0.22
const PIED_HAUT := 0.6
## Le fil s'arrête un peu avant le mur, sinon il croirait le traverser (m).
const RECUL_PIED := 0.03
## On ne tient un objet par son ombre que si la lumière est calme : plus vite que
## ça (m/s), l'ombre se dérobe sous la main ; il faut ensuite un moment de calme (s).
const LUMIERE_CALME := 0.06
const CALME_MIN := 0.6
## Au bout, la flaque entière se pose à cette distance du bord, au plus (m).
const RETRAIT := 0.3
## La main lâchée peut se reformer jusqu'à cette distance en arrière (m).
const RECUL_MAIN := 0.15
## La main regarde jusqu'où l'ombre continue (m), et dans quelles directions (degrés).
const REGARD: Array[float] = [0.05, 0.1]
const TOUR := 15
## À quel point une branche doit répondre à la touche (cosinus).
const REPOND := 0.15
## Le chemin exploré de l'ombre guide la main quand elle bute. S'il en reste moins
## que ça (m), elle est au bout.
const RAIL_RESTE := 0.12
## Images sans avancer avant de chercher ailleurs.
const BLOQUEE := 10
const RAIL_BUDGET_US := 2000
## Le rail ne se recalcule pas deux fois à moins de cette distance (m).
const RELANCE := 0.03
## Le pas de cette exploration (m) : plus fin que la plus mince ombre où l'on passe.
const RAIL_PAS := 0.025
## La main saisit ce qu'elle touche à cette distance (échelle 1, m).
const PORTEE_PRISE := 0.75
## Vitesse d'un objet tenu, sur celle de la main.
const LENTEUR_PRISE := 0.45
## Sur un mur : vitesse et largeur du fil, sur celles du sol ; creux permis dans la
## paroi (des livres en retrait), et distance où la main touche le mur (m).
const LENTEUR_MUR := 0.45
const LARGEUR_MUR := 1.7
const CREUX_MUR := 0.13
const CONTACT_MUR := 0.05
## Un vide entre deux morceaux de paroi, l'un dessus, l'autre dessous (le haut d'une
## rangée de livres), n'arrête pas la main s'il ne dépasse pas ça (m).
const VIDE_MUR := 0.4
## L'ombre baisse : la main descend au plus de cela en une image (m).
const MAREE := 0.12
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
## Où va la tête (la main la précède).
var _cap := Vector3.FORWARD
## Par où la main avance (ZERO : elle n'a pas encore bougé).
var _marche := Vector3.ZERO
var _au_bout := 0.0
## L'exploration de l'ombre (la même que l'aperçu automatique).
var _explore: CheminOmbre
var _rail_fini := false
## Ce que la main suit, et depuis combien d'images elle n'avance plus.
var _route := PackedVector3Array()
var _bloquee := 0
var _repere := Vector3.INF
## La direction où suivre l'ombre n'a mené à rien.
var _vaine := Vector3.ZERO
## La direction demandée quand la main s'est mise à suivre ce chemin (ZERO : elle ne le suit pas).
var _suivi := Vector3.ZERO
## Où le rail a été recalculé, la main bloquée.
var _relance := Vector3.INF
## L'objet à portée de la main, et celui qu'elle tient.
var _cible: Grabbable
var _prise: Grabbable
## Le point de l'objet qui fait l'ombre où est la main (repère monde) ; INF : elle le touche.
var _point_prise := Vector3.INF
var _source_prise := Vector3.ZERO
## Depuis quand `_lumiere` ne bouge plus (s), et où elle était.
var _calme := 0.0
var _lumiere_avant := Vector3.INF
var _contour: ShaderMaterial
var _entoure: Node3D
## Le mur où la main grimpe : sa normale (ZERO : elle est au sol), et le point du
## sol d'où elle est partie, dernier coude du fil.
var _mur := Vector3.ZERO
var _pied := Vector3.ZERO
var _cote_garde := 0.0               # le côté choisi pour contourner un obstacle, au mur
var _doigt_mur := Vector3.ZERO        # le mur où l'aperçu grimpe (nul : au sol)
var _du_pied := false                # partie du pied d'un mur, sans ombre au sol
## Dernier point avant un jour trop fin (INF : pas dans un jour).
var _avant_jour := Vector3.INF
var _jour_franchi := false   # la flaque entière a eu la place, de l'autre côté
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
	_contour = ShaderMaterial.new()
	_contour.shader = preload("res://shaders/contour_prise.gdshader")


## Commence l'étirement si la flaque touche une ombre franche.
func commencer() -> bool:
	var ici := capteur.get_ground_point()
	var debut: Variant = _depart(ici)
	var mur := {} if debut != null else _depart_au_mur(ici)
	if not mur.is_empty():
		debut = ici
	if debut == null:
		return false
	_hauteur_sol = ombre.global_position.y - ici.y
	_fil = PackedVector3Array([debut])
	_lumiere_avant = Vector3.INF
	_tete = ici
	_sens = _chemin.sens(_lumiere, debut)
	_cap = _sens
	_marche = Vector3.ZERO
	_explorer(debut)
	_au_bout = 0.0
	_avant_jour = Vector3.INF
	_rompu = 0
	_mur = Vector3.ZERO
	_du_pied = not mur.is_empty()
	phase = Phase.ENTRER
	if not mur.is_empty():
		_mur = mur.normale
		_pied = mur.pied + _mur * RECUL_PIED
		_fil.append(_pied)
		_tete = mur.pied + Vector3.UP * 0.02
		_cap = Vector3.UP
		_cote_garde = 0.0
		phase = Phase.TENDRE
	return true


## Vrai si l'on pourrait s'étirer d'ici (pour montrer la touche).
func possible() -> bool:
	var ici := capteur.get_ground_point()
	return phase == Phase.REPOS and (_depart(ici) != null or not _depart_au_mur(ici).is_empty())


## Longueur du fil (m), de l'ancre à la tête.
func longueur() -> float:
	return _mesurer(_points()) if phase != Phase.REPOS else 0.0


## Où est la main, ou INF si l'ombre n'est pas étirée.
func main() -> Vector3:
	return _tete if phase != Phase.REPOS else Vector3.INF


## L'objet tenu par son ombre, ou rien.
func tenu() -> Grabbable:
	return _prise if is_instance_valid(_prise) else null


func ancre() -> Vector3:
	return _fil[0] if _fil.size() > 0 else ombre.global_position


## Une image d'étirement. Faux quand la flaque a repris sa forme.
func physique(delta: float) -> bool:
	capteur.normale = Vector3.UP
	match phase:
		Phase.ENTRER:
			_tete = _tete.move_toward(_fil[0], ombre.vitesse_tension * 3.0 * delta)
			if _tete.distance_to(_fil[0]) < 0.001:
				phase = Phase.TENDRE
		Phase.TENDRE:
			_tendre(delta)
		Phase.REVENIR, Phase.PASSER:
			# Un élastique : lent à partir, puis il claque.
			_vitesse_trajet *= 1.0 + 7.0 * delta
			_parcouru += _vitesse_trajet * delta
			if _parcouru >= _mesurer(_trajet):
				_terminer()
				return false
			if phase == Phase.REVENIR:
				_tete = _point_du_trajet(_mesurer(_trajet) - _parcouru)
	var n := _mur if _au_mur(_tete) else Vector3.UP
	ombre.global_position = _tete + n * _hauteur_sol
	ombre.orienter_etirement(_sens, n)
	capteur.normale = n      # la lumière que reçoit la main, sur son mur
	_dessiner()
	return true


## Coupe court (mort, retour au départ) : la flaque reste où elle est.
func arreter() -> void:
	phase = Phase.REPOS
	_mur = Vector3.ZERO
	capteur.normale = Vector3.UP
	ombre.orienter_etirement(_sens)
	_decrocher()
	_viser(null)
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
	# La plus forte d'abord ; si son ombre ne se découpe pas ici, la suivante (la
	# lune, au pied de la porte d'entrée, cachait l'ombre que fait la télé).
	for l in _chemin.lumieres(ici, ombre.seuil_brulure):
		_lumiere = l
		var debut: Variant = _decoupe(ici)
		if debut != null:
			return debut
	return null


## Le mur le plus proche dont on peut partir : son pied est dans l'ombre, et la
## même lumière mord plus haut. {normale, pied}, vide s'il n'y en a pas.
func _depart_au_mur(ici: Vector3) -> Dictionary:
	if not ombre.etirer_du_pied:
		return {}
	var espace := capteur.get_world_3d().direct_space_state
	var bas := ici + Vector3.UP * 0.04
	var proche := {}
	for k in 16:
		var q := PhysicsRayQueryParameters3D.create(bas, bas + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 16.0) * PIED_PORTEE,
				ombre.collision_mask, [ombre.get_rid()])
		var t := espace.intersect_ray(q)
		if not t.is_empty() and absf(t.normal.y) < 0.3 \
				and (proche.is_empty() or bas.distance_to(t.position) < bas.distance_to(proche.position)):
			proche = t
	if proche.is_empty():
		return {}
	var n := ((proche.normal as Vector3) * Vector3(1, 0, 1)).normalized()
	# Droit devant la flaque, pas de côté.
	var pied := ici - n * (bas - (proche.position as Vector3)).dot(n)
	for l in capteur.get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		if not l is Light3D or not (l as Light3D).is_visible_in_tree():
			continue
		_lumiere = l
		if _tient_au_mur(pied + Vector3.UP * 0.02, n) and _mord_au_dessus(pied, n):
			return {"normale": n, "pied": pied}
	return {}


## Vrai si `_lumiere` éclaire le mur au-dessus de `pied`, ou tout près de côté.
func _mord_au_dessus(pied: Vector3, n: Vector3) -> bool:
	var travers := Vector3.UP.cross(n)
	var mord := false
	capteur.normale = n
	for k in range(-4, 5):
		for h in range(1, int(PIED_HAUT / 0.05) + 1):
			var p := pied + travers * k * 0.05 + Vector3.UP * h * 0.05
			mord = mord or (capteur.apport_libre(_lumiere, p) >= ombre.seuil_brulure and not capteur.dans_ombre_de(_lumiere, p))
	capteur.normale = Vector3.UP
	return mord


## Où entrer, depuis `ici`, dans l'ombre que fait `_lumiere`, si elle se découpe.
func _decoupe(ici: Vector3) -> Variant:
	var debut: Variant = _chemin.depart(_lumiere, ici)
	if debut == null or capteur.apport_libre(_lumiere, debut) < ombre.seuil_brulure:
		return null
	var cote := _chemin.sens(_lumiere, debut).cross(Vector3.UP)
	var mur_g := _mur_vers(debut, cote)
	var mur_d := _mur_vers(debut, -cote)
	var g := _eclaire_vers(debut, cote, mur_g)
	var d := _eclaire_vers(debut, -cote, mur_d)
	if maxf(g, d) < INF:
		return debut
	# Un mur vaut un bord : l'ombre qui longe une porte se découpe entre elle et
	# la lumière (celle du portemanteau, au pied de la porte d'entrée).
	var largeur := minf(g + mur_d, d + mur_g)
	return debut if largeur <= LARGEUR_BORDEE else null


## À quelle distance `_lumiere` éclaire le sol vers `cote` ; INF si c'est à plus
## de `ombre.etirer_demi_largeur`, ou derrière le mur (à `mur`) : du palier de la cave, le
## perron allumé dehors passait pour le bord d'une ombre, et l'on filait sous les portes.
func _eclaire_vers(p: Vector3, cote: Vector3, mur: float) -> float:
	var d := PAS_BORD
	while d <= minf(ombre.etirer_demi_largeur, mur):
		var q := p + cote * d
		if capteur.apport_libre(_lumiere, q) >= ombre.seuil_brulure and not capteur.dans_ombre_de(_lumiere, q):
			return d
		d += PAS_BORD
	return INF


## À quelle distance un mur (ou une porte) borde le sol vers `cote` ; INF s'il
## est plus loin que tout ce que l'on regarde.
func _mur_vers(p: Vector3, cote: Vector3) -> float:
	var haut := Vector3.UP * ombre.max_step_height * 1.5
	var q := PhysicsRayQueryParameters3D.create(p + haut, p + haut + cote * maxf(LARGEUR_BORDEE, ombre.etirer_demi_largeur),
			ombre.collision_mask, [ombre.get_rid()] as Array[RID])
	var touche := capteur.get_world_3d().direct_space_state.intersect_ray(q)
	return INF if touche.is_empty() else (p + haut).distance_to(touche.position)


func _tendre(delta: float) -> void:
	_chemin.epaisseur = EPAISSEUR * ombre.echelle
	var guidee := guide != Vector3.INF
	if not guidee and not Input.is_action_pressed(&"etirer"):
		_lacher(_bout_atteint() or _peut_rester())
		return
	if _mur != Vector3.ZERO:
		_suivre_la_maree()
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
	elif voulu == Vector3.ZERO and _dans_le_jour() and not _jour_traverse() and _dans_le_jour():
		# Engagée sous une porte, la main finit de passer d'elle-même. (Revenue du
		# même côté, `_jour_traverse` vient de l'oublier : d'où le second test.)
		voulu = ((_tete - _avant_jour) * Vector3(1, 0, 1)).normalized()
	if not _rail_fini and _explore.avancer(RAIL_BUDGET_US if not _explore.bout_sur() else RAIL_BUDGET_US / 2):
		_rail_fini = true
	if not guidee:
		_sentir_la_lumiere(delta)
		_choisir_prise()
		if _prise:
			_au_bout = 0.0
			_tirer(voulu, ombre.vitesse_tension * LENTEUR_PRISE * delta)
			return
	if _mur == Vector3.ZERO and ombre.etirer_murs and not guidee and voulu != Vector3.ZERO:
		_toucher_le_mur(voulu.normalized())
	if _mur != Vector3.ZERO:
		_au_bout = 0.0
		if phase == Phase.TENDRE:
			_grimper(voulu, ombre.vitesse_tension * LENTEUR_MUR * delta)
		return
	if voulu != Vector3.ZERO:
		var pas := ombre.vitesse_tension * delta * minf(voulu.length(), 1.0)
		var par := voulu if guidee else _par_ou(voulu.normalized())
		if par != Vector3.ZERO:
			_marche = par
			_avancer(par, pas)
		elif voulu.dot(_sens) > -REPOND:
			_marche = _sens
			_avancer(voulu, pas)
		# Elle peut trembler contre un bord : on regarde si elle avance vraiment.
		_bloquee += 1
		if _tete.distance_to(_repere) > pas * 3.0:
			_repere = _tete
			_bloquee = 0
	var arrive := _jour_traverse() or (voulu != Vector3.ZERO and _bout_atteint())
	_au_bout = _au_bout + delta if arrive else 0.0
	if _au_bout >= DELAI_BOUT:
		_lacher(true)


## Explore l'ombre depuis `debut`, un peu à chaque image (voir `_tendre`).
func _explorer(debut: Vector3) -> void:
	_explore = CheminOmbre.new(capteur, ombre.seuil_brulure, ombre.collision_mask,
			ombre.max_step_height, [ombre.get_rid()] as Array[RID], ombre.echelle)
	_explore.epaisseur = EPAISSEUR * ombre.echelle
	_explore.tout_autour = true
	_explore.pas = minf(_explore.pas, RAIL_PAS)
	_explore.commencer(_lumiere, debut)
	_rail_fini = false
	_route = PackedVector3Array()
	_bloquee = 0
	_vaine = Vector3.ZERO
	_suivi = Vector3.ZERO
	_relance = Vector3.INF


## Ce qui reste à parcourir de l'ombre, de la main jusqu'à son bout (m). 0 si l'on
## ne sait pas, si l'ombre a changé, ou si elle ne fait plus que filer de côté.
func _reste() -> float:
	var route := _explore.chemin_depuis(_tete)
	if route.is_empty() or not _chemin.tient(_lumiere, route[0], _chemin.sens(_lumiere, route[0])):
		return 0.0
	var l := _mesurer(route)
	return l if _explore.gain(_tete) > l * 0.3 else 0.0


## Tout droit si l'ombre y continue ; sinon, la branche qui répond bien à la
## touche ; sinon, le chemin de l'ombre, si la touche pousse à peu près vers son
## bout. Une fois dessus, on y reste tant que la touche ne change pas.
func _par_ou(voulu: Vector3) -> Vector3:
	if voulu.dot(_suivi) > 0.94:
		while _route.size() > 0 and ((_route[0] - _tete) * Vector3(1, 0, 1)).length() < 0.012:
			_route.remove_at(0)
		if _route.size() > 0 and _bloquee < BLOQUEE:
			return ((_route[0] - _tete) * Vector3(1, 0, 1)).normalized()
		# Le chemin exploré du départ ne passe pas d'ici (elle s'est décalée au
		# bord) : il repart de la main, une fois par endroit.
		if _route.size() > 0 and (_relance == Vector3.INF or _tete.distance_to(_relance) > RELANCE):
			_explorer(_tete)
			_relance = _tete
			return _branche(voulu)
		_vaine = voulu
	_suivi = Vector3.ZERO
	var par := _branche(voulu)
	if (par.dot(voulu) > 0.75 and _bloquee < BLOQUEE) or voulu.dot(_vaine) > 0.94:
		return par
	var route := _explore.chemin_depuis(_tete)
	if route.is_empty() and _bloquee >= BLOQUEE:
		_explorer(_tete)   # un endroit que l'exploration n'a pas vu : elle repart d'ici
		return par
	if _reste() > RAIL_RESTE:
		var bout := ((route[route.size() - 1] - _tete) * Vector3(1, 0, 1)).normalized()
		if voulu.dot(bout) > -REPOND:
			_suivi = voulu
			_route = route
			_bloquee = 0            # le temps d'essayer
			return ((_route[0] - _tete) * Vector3(1, 0, 1)).normalized() if _route[0].distance_to(_tete) > 0.012 else par
	return par


## Par où avancer quand on demande `voulu` : tout droit si l'ombre y continue,
## sinon la branche la plus proche, plutôt du côté où l'on allait. ZERO : aucune.
func _branche(voulu: Vector3) -> Vector3:
	if _ouverte(voulu):
		return voulu
	var allant := _marche if _marche != Vector3.ZERO else _sens
	var choix := Vector3.ZERO
	var note := -INF
	for k in 360 / TOUR:
		var d := _sens.rotated(Vector3.UP, deg_to_rad(k * TOUR))
		var repond := d.dot(voulu)
		var suite := d.dot(allant)
		if repond < REPOND:
			continue
		var n := repond + 0.35 * suite
		if n > note and _ouverte(d):
			note = n
			choix = d
	return choix


## Vrai si l'ombre continue vers `dir`, assez loin pour s'y engager.
func _ouverte(dir: Vector3) -> bool:
	for r in REGARD:
		if _pas_sur(_tete, dir * r) == null:
			return false
	return true


# --- Grimper à un mur ------------------------------------------------------------------

## Vrai si `p` est sur le mur, pas au sol.
func _au_mur(p: Vector3) -> bool:
	return _mur != Vector3.ZERO and p.y > _pied.y + 0.01


## La main bute contre un mur où l'ombre continue : elle s'y pose.
func _toucher_le_mur(dir: Vector3) -> void:
	var espace := capteur.get_world_3d().direct_space_state
	var ici := _tete + Vector3.UP * 0.03
	var q := PhysicsRayQueryParameters3D.create(ici, ici + dir * CONTACT_MUR, ombre.collision_mask, [ombre.get_rid()])
	var touche := espace.intersect_ray(q)
	if touche.is_empty() or absf(touche.normal.y) > 0.3:
		return
	var n := ((touche.normal as Vector3) * Vector3(1, 0, 1)).normalized()
	if dir.dot(-n) < 0.6:
		return
	var p: Vector3 = touche.position
	for h: float in [0.0, 0.1, 0.3]:      # un mur, pas une marche
		if not _tient_au_mur(p + Vector3.UP * h, n):
			return
	_fil.append(_tete)
	_pied = _tete
	_mur = n
	_cote_garde = 0.0
	_tete = p
	_cap = Vector3.UP


## Vrai si la main tient en `p` sur le mur de normale `n` : une paroi derrière, et
## l'ombre portée dessus.
func _tient_au_mur(p: Vector3, n: Vector3) -> bool:
	if _paroi(p, n) == null and not (_paroi_pres(p, n, 1.0) and _paroi_pres(p, n, -1.0)):
		return false
	capteur.normale = n
	var tient := capteur.apport_libre(_lumiere, p) >= ombre.seuil_brulure and _chemin.tient(_lumiere, p, n)
	capteur.normale = Vector3.UP
	return tient


func _paroi_pres(p: Vector3, n: Vector3, sens: float) -> bool:
	var d := 0.04
	while d <= VIDE_MUR:
		if _paroi(p + Vector3.UP * sens * d, n) != null:
			return true
		d += 0.04
	return false


## Le point de la paroi derrière `p`, ou null s'il n'y en a pas.
func _paroi(p: Vector3, n: Vector3) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(p + n * 0.03, p - n * CREUX_MUR, ombre.collision_mask, [ombre.get_rid()])
	var touche := capteur.get_world_3d().direct_space_state.intersect_ray(q)
	return null if touche.is_empty() else touche.position


## Vers le mur, on monte ; de côté, on longe ; en arrière, on redescend au pied.
func _grimper(voulu: Vector3, pas: float) -> void:
	if voulu == Vector3.ZERO:
		return
	var travers := Vector3.UP.cross(_mur).normalized()
	var monte := -voulu.dot(_mur)
	var cote := voulu.dot(travers)
	if absf(monte) > absf(cote) * 1.7:
		cote = 0.0      # la caméra est un peu de biais : une touche monte tout droit
	var vers := Vector3.UP * monte + travers * cote
	if monte < -0.3:
		if _tete.y - _pied.y < 0.05:
			_mur = Vector3.ZERO
			_tete = _pied
			_fil.remove_at(_fil.size() - 1)
			return
		if _tete.y - _pied.y < 0.4:
			vers = _pied - _tete      # on rejoint le pied, même parti de côté
			vers -= _mur * vers.dot(_mur)
			vers = vers.normalized()
	var essais: Array[Vector3] = [vers, Vector3.UP * monte, travers * cote]
	if monte > 0.5:
		essais.append(travers * _cote_plus_haut(travers))
	for v in essais:
		if v.length() < 0.2 or not _tient_au_mur(_tete + v * pas, _mur):
			continue
		if v.y > 0.0:
			_cote_garde = 0.0      # elle monte : l'obstacle est passé
		_tete += v * pas
		var sens := v.normalized()
		_cap = _cap.lerp(sens, 0.2).normalized() if _cap.dot(sens) > -0.9 else sens
		return


## De quel côté l'ombre monte plus haut, tout près : 1, -1, ou 0 si nulle part.
## Une fois choisi, on s'y tient : entre deux issues aussi proches, la main
## hésitait, un pas à gauche, un pas à droite, et n'avançait plus.
func _cote_plus_haut(travers: Vector3) -> float:
	if _cote_garde != 0.0:
		var garde := _issue(travers, [_cote_garde])
		if garde != 0.0:
			return garde
	_cote_garde = _issue(travers, [1.0, -1.0])
	return _cote_garde


func _issue(travers: Vector3, cotes: Array) -> float:
	var ouverts := {}
	for s: float in cotes:
		ouverts[s] = true
	for k in range(1, int(DETOUR / PAS_DETOUR) + 1):
		for s: float in ouverts.keys():
			var p := _tete + travers * s * k * PAS_DETOUR
			if not _tient_au_mur(p, _mur):
				ouverts.erase(s)
			elif _tient_au_mur(p + Vector3.UP * 0.05, _mur):
				return s
	return 0.0


## L'ombre du mur baisse avec la lumière qui bouge : la main descend avec elle.
func _suivre_la_maree() -> void:
	var d := 0.0
	while d <= MAREE:
		var p := _tete + Vector3.DOWN * d
		if p.y <= _pied.y or _tient_au_mur(p, _mur):
			_tete = p
			return
		d += 0.01


# --- Saisir un objet par son ombre -------------------------------------------------

## Cherche l'objet à portée de la main, et le saisit ou le lâche à la touche.
func _choisir_prise() -> void:
	if _prise and not is_instance_valid(_prise):
		_prise = null
	if _prise == null:
		var g := _a_portee()
		_viser(g if g == null or g.arrachable or _calme >= CALME_MIN else null)
	else:
		ombre.montrer_prise(_prise)      # la même touche le lâche
	if Input.is_action_just_pressed(&"grab"):
		if _prise:
			_decrocher()
		elif _cible:
			_accrocher()


## La lumière bouge : l'objet nous échappe.
func _sentir_la_lumiere(delta: float) -> void:
	var ici := _lumiere.global_position
	if _lumiere_avant == Vector3.INF:
		_calme = 0.0
	elif ici.distance_to(_lumiere_avant) > LUMIERE_CALME * delta:
		_calme = 0.0
	else:
		_calme += delta
	_lumiere_avant = ici
	if _prise and _calme == 0.0:
		_decrocher()
		ombre.etirement_refuse.emit()


## L'objet qui se pousse dont l'ombre couvre la main, ou qu'elle touche.
func _a_portee() -> Grabbable:
	var grimpe := _mur != Vector3.ZERO
	# Sur un mur, on ne saisit que ce qu'on touche.
	var cache := {} if grimpe else capteur.ce_qui_cache(_lumiere, _tete)
	var g := _grabbable_de(cache.get("collider"))
	if g:
		_point_prise = cache.position
		_source_prise = cache.origine
		return g
	var boule := SphereShape3D.new()
	boule.radius = PORTEE_PRISE * ombre.echelle
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = boule
	q.transform = Transform3D(Basis.IDENTITY, _tete + (Vector3.ZERO if grimpe else Vector3.UP * boule.radius))
	q.collision_mask = ombre.collision_mask
	q.exclude = [ombre.get_rid()]
	for r in capteur.get_world_3d().direct_space_state.intersect_shape(q, 64 if grimpe else 8):
		g = _grabbable_de(r.collider)
		if g and (g.arrachable or not grimpe):
			_point_prise = Vector3.INF
			return g
	return null


## Le Grabbable du corps poussable auquel appartient `n`, ou null.
static func _grabbable_de(n: Variant) -> Grabbable:
	var o := n as Node
	while o:
		if o is CharacterBody3D:
			for e in o.get_children():
				if e is Grabbable:
					return e
			return null
		o = o.get_parent()
	return null


func _accrocher() -> void:
	if _cible.arrachable:
		# Trop léger pour tenir : il tombe, et la main revient.
		var touche := _cible
		_lacher(false)
		Son.jouer(&"accroche", touche.global_position, -8.0, 0.1)
		touche.arrache.emit()
		return
	_prise = _cible
	_contour.set_shader_parameter(&"force", 1.6)
	Son.jouer(&"accroche", _prise.global_position, -6.0, 0.1)


func _decrocher() -> void:
	if _prise and phase == Phase.TENDRE:
		_explorer(_tete)   # les ombres ont bougé
	_prise = null
	_contour.set_shader_parameter(&"force", 0.5)


## L'objet copie nos gestes ; la main reste au même endroit de son ombre.
func _tirer(voulu: Vector3, pas: float) -> void:
	if voulu == Vector3.ZERO:
		return
	var corps := _prise.get_body()
	var avant := corps.global_position
	corps.move_and_collide(voulu * pas)
	var fait := (corps.global_position - avant) * Vector3(1, 0, 1)
	corps.global_position = _prise.borner(avant + fait)
	fait = corps.global_position - avant
	if fait.length() < 1e-5:
		return
	var vers := _tete + fait
	if _point_prise != Vector3.INF:
		# L'ombre va plus vite que l'objet : on la projette depuis la lumière.
		_point_prise += fait
		var haut := _source_prise.y - _point_prise.y
		if haut > 0.01:
			vers = _source_prise + (_point_prise - _source_prise) * ((_source_prise.y - _tete.y) / haut)
			vers.y = _tete.y
	var p: Variant = _place_autour(vers)
	if p == null and _a_portee() == _prise:
		p = _tete   # l'objet a glissé sous la main : elle le tient encore
	if p == null:
		_decrocher()
		return
	var ancienne := _tete
	_tete = p
	_sens = _chemin.sens(_lumiere, _tete)
	_tendre_fil(ancienne)
	if _point_prise == Vector3.INF:
		_a_portee()   # son ombre couvre peut-être la main, maintenant


## `vers`, ou l'endroit le plus proche où la main tient (à moins de 6 cm).
func _place_autour(vers: Vector3) -> Variant:
	for r: float in [0.0, 0.02, 0.04, 0.06]:
		for k in (1 if r == 0.0 else 8):
			var p: Variant = _pas_sur(_tete, vers - _tete + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0) * r)
			if p != null:
				return p
	return null


## Entoure l'objet visé, et montre sa touche.
func _viser(g: Grabbable) -> void:
	_cible = g
	ombre.montrer_prise(g)
	var corps: Node3D = g.get_body() if g else null
	if corps == _entoure:
		return
	for paire in [[_entoure, null], [corps, _contour]]:
		if is_instance_valid(paire[0]):
			for m in (paire[0] as Node).find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_overlay = paire[1]
	_entoure = corps


## Un pas de `d` mètres vers `voulu`, ou le long du bord de l'ombre.
func _avancer(voulu: Vector3, d: float) -> void:
	var dir := voulu.normalized()
	if _essayer(dir, d):
		return
	var cote := _contourner(dir)
	if cote != Vector3.ZERO:
		_essayer(cote, d)


func _essayer(dir: Vector3, d: float) -> bool:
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
			_jour_franchi = false
		var avant := _tete
		_tete = p
		_sens = s
		_tendre_fil(avant)
		var bouge := (_tete - avant) * Vector3(1, 0, 1)
		if bouge.length() > 1e-4:
			_cap = _cap.lerp(bouge.normalized(), 0.2).normalized() if _cap.dot(bouge) > -0.9 * bouge.length() else bouge.normalized()
		return true
	return false


## De quel côté l'ombre continue vers `dir`, tout près (un pied de meuble, le
## coin où deux ombres se touchent) ; ZERO si elle ne continue nulle part.
func _contourner(dir: Vector3, depuis := _tete) -> Vector3:
	var travers := dir.cross(Vector3.UP).normalized()
	var ici := {1.0: depuis, -1.0: depuis}
	for k in int(DETOUR / PAS_DETOUR):
		for s: float in ici.keys():
			var p: Variant = _pas_sur(ici[s], travers * s * PAS_DETOUR)
			if p == null:
				ici.erase(s)
				continue
			ici[s] = p
			var q: Variant = _pas_sur(p, dir * PAS_DETOUR)
			if q != null and _pas_sur(q, dir * PAS_DETOUR) != null:
				return travers * s
	return Vector3.ZERO


## Le point `pas` plus loin que `p`, si la tête y tient ; sinon null.
func _pas_sur(p: Vector3, avance: Vector3) -> Variant:
	var q: Variant = _chemin.poser(p, p + avance)
	if q == null:
		return null
	var s := _chemin.sens(_lumiere, q)
	return q if s != Vector3.ZERO and _chemin.tient(_lumiere, q, s) else null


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
	if _mur != Vector3.ZERO:
		if not _libre_au_mur(_tete):
			return false
		if _du_pied:
			# La lumière vient de dessous : elle ne touche pas ce sol, le fil n'y
			# craint que ce qui le couperait.
			return _rayon_libre(_fil[0], _pied, EPAISSEUR * ombre.echelle)
		pts.remove_at(pts.size() - 1)
		if pts.size() < 2:
			return true
		_segment %= pts.size() - 1
	if _rompu > 0:
		for i in pts.size() - 1:
			if not _libre(pts[i], pts[i + 1]):
				return false
		return true
	return _libre(pts[_segment], pts[_segment + 1])


## Vrai si le fil monte du pied à `p` sans quitter l'ombre du mur.
func _libre_au_mur(p: Vector3) -> bool:
	capteur.normale = _mur
	var bas := _pied + Vector3.UP * 0.03 + _mur * (p - _pied).dot(_mur)
	var n := int(bas.distance_to(p) / PAS_FIL)
	var libre := true
	for i in range(1, n + 1):
		libre = libre and capteur.dans_ombre_de(_lumiere, bas.lerp(p, float(i) / (n + 1)))
	capteur.normale = Vector3.UP
	return libre


## La lumière cachée ne brûlerait plus : l'ombre est trop pâle pour porter la
## tête (la même condition que pour partir). La lumière a baissé, ou l'on
## s'éloigne trop d'elle.
func _trop_pale() -> bool:
	if _mur != Vector3.ZERO:
		return not _tient_au_mur(_tete, _mur) and _tete.y > _pied.y + 0.04
	return capteur.apport_libre(_lumiere, _tete) < ombre.seuil_brulure


## Plus d'ombre devant : le bout. « Devant », c'est là où l'on pousse, si c'est à
## peu près à l'opposé de la lumière ; sinon, l'opposé de la lumière.
func _bout_atteint() -> bool:
	if _mur != Vector3.ZERO:
		return false   # la flaque ne tient pas là-haut : elle ne fait que tendre la main
	if longueur() < ombre.etirement_min or _dans_le_jour():
		return _jour_traverse()
	if _prise or _marche.dot(_sens) < -0.3:
		return false   # on tient un objet, ou l'on revient sur ses pas
	# Arrêtée dans un coin, alors que l'ombre continue ailleurs, ou qu'on ne le
	# sait pas encore : ce n'est pas le bout.
	if not _explore.bout_sur() or _reste() > RAIL_RESTE \
			or (not _rail_fini and _explore.chemin_depuis(_tete).is_empty()):
		return false
	return _bloquee >= BLOQUEE or _ferme(_marche if _marche.dot(_sens) > 0.6 else _sens)


## Vrai si toute la flaque tient là où est la main, sans brûler : on y est arrivé,
## même si l'ombre continue. Près d'un objet à saisir, non : la main était venue
## pour lui, et la flaque reste à son abri.
func _peut_rester() -> bool:
	if _mur != Vector3.ZERO or _dans_le_jour() or _prise or _cible or longueur() < ombre.etirement_min:
		return false
	# Collée à un mur, elle se reforme un peu en retrait (voir `_lacher`).
	_trajet = _points()
	var l := _mesurer(_trajet)
	var s := l
	while s > maxf(l - RECUL_MAIN, 0.0):
		var p := _point_du_trajet(s)
		if _tient_entiere(p) and not _brule(p):
			return true
		s -= 0.02
	return false


## Vrai si l'ombre ne continue pas vers `dir`, même en se décalant un peu.
func _ferme(dir: Vector3) -> bool:
	for a in DEVANT:
		if _pas_sur(_tete, dir.rotated(Vector3.UP, deg_to_rad(a)) * _chemin.pas) != null:
			return false
	return _contourner(dir) == Vector3.ZERO


func _dans_le_jour() -> bool:
	return _avant_jour != Vector3.INF


## Passée sous un jour trop fin, et assez de place pour la flaque entière.
func _jour_traverse() -> bool:
	if not _dans_le_jour():
		return false
	if not _tient_entiere(_tete):
		# Poussée ensuite dans un coin : `_lacher` la ramène là où elle tient.
		return _jour_franchi and _barre(_avant_jour, _tete)
	_jour_franchi = _barre(_avant_jour, _tete)
	if not _jour_franchi:
		_avant_jour = Vector3.INF   # revenue du même côté
	return _jour_franchi


## Vrai si la flaque entière buterait entre `a` et `b`. Sous un objet qui se pousse,
## non : ce n'est pas une porte, et la main ne fait que le traverser.
func _barre(a: Vector3, b: Vector3) -> bool:
	var haut := Vector3.UP * HAUTEUR_FLAQUE * ombre.echelle
	var q := PhysicsRayQueryParameters3D.create(a + haut, b + haut, ombre.collision_mask, [ombre.get_rid()])
	var touche := capteur.get_world_3d().direct_space_state.intersect_ray(q)
	return not touche.is_empty() and _grabbable_de(touche.collider) == null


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
	if not capteur.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		return false
	# Une porte est creuse pour la physique : entre ses deux faces, rien ne touche.
	# On n'y est pas pour autant : le bois passe au-dessus.
	return _rayon_libre(p, p + Vector3.UP * (forme.shape as CylinderShape3D).height, 0.003)


# --- Lâcher ----------------------------------------------------------------------

## Fin de la tension : la flaque passe au bout, ou revient à l'ancre.
func _lacher(passe: bool) -> void:
	_decrocher()
	_viser(null)
	_trajet = _points()
	var l := _mesurer(_trajet)
	if passe:
		# Collée à un mur, la flaque se reforme un peu en retrait.
		var s := l
		while s > 0.0 and not _tient_entiere(_point_du_trajet(s)):
			s -= 0.02
		# Entière, elle est plus large qu'étirée : un peu en retrait du bord aussi.
		var retrait := s
		while retrait > s - RETRAIT and retrait > 0.0 and _brule(_point_du_trajet(retrait)):
			retrait -= 0.02
		if retrait > 0.0 and not _brule(_point_du_trajet(retrait)) and _tient_entiere(_point_du_trajet(retrait)):
			s = retrait
		passe = s > 0.0
		if passe:
			_tete = _point_du_trajet(s)
	_parcouru = 0.0
	phase = Phase.PASSER if passe else Phase.REVENIR
	_vitesse_trajet = 0.45 * l / clampf(l * 0.22, 0.15, 0.55) if l > 0.0 else 1.0
	Son.jouer(&"saut_flaque" if passe else &"glisse_flaque", ombre.global_position, -10.0, 0.1)


## Vrai si la flaque entière brûlerait en `p`, ou un peu plus loin (une marge).
func _brule(p: Vector3) -> bool:
	var avant := capteur.ligne
	capteur.ligne = Vector3.ZERO
	var l := maxf(capteur.measure_at(p), capteur.measure_at(p + _sens * 0.4 * ombre.echelle))
	capteur.ligne = avant
	return l >= ombre.seuil_brulure


func _terminer() -> void:
	var passe := phase == Phase.PASSER
	if not passe:
		_tete = _fil[0]
	ombre.global_position = _tete + Vector3.UP * _hauteur_sol
	arreter()
	ombre.reformer()
	ombre.ecraser(0.8)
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


## Le fil d'encre : le corps reste au départ et se vide à mesure qu'on tire ;
## le fil s'amincit ; au bout, la tête et une petite main qui s'agrippe.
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
	var tendu := clampf(l / (6.0 * ombre.echelle), 0.0, 1.0)
	_ancre.visible = true
	_ancre.global_position = pts[0] + Vector3.UP * 0.006
	_ancre.scale = Vector3.ONE * large * lerpf(1.8, 0.9, tendu)
	var m := _ruban.mesh as ImmediateMesh
	m.clear_surfaces()
	_ruban.visible = l > 0.02
	if not _ruban.visible:
		return
	_materiau.set_shader_parameter(&"longueur", l)
	_bande(m, pts, large * 0.9, large * lerpf(0.7, 0.28, tendu), large * 0.5)
	if phase == Phase.TENDRE or phase == Phase.PASSER:
		_main(m, pts[pts.size() - 1], large)


## Trois doigts d'encre devant la tête : ils tâtent le sol, et s'y plantent
## quand le corps suit.
func _main(m: ImmediateMesh, tete: Vector3, large: float) -> void:
	var temps := Time.get_ticks_msec() / 1000.0
	var axe := _mur if _au_mur(tete) else Vector3.UP
	for k in 3:
		var a := deg_to_rad(30.0 * (k - 1))
		var d := _cap.rotated(axe, a)
		var long := large * (0.75 if phase == Phase.PASSER else 0.6 + 0.2 * sin(temps * 7.0 + k * 1.7))
		var base := tete + d * large * 0.25
		_bande(m, PackedVector3Array([base, base + d * long]), large * 0.2, large * 0.14, large * 0.05)


## Une bande d'encre au sol le long de `pts` : largeur au départ, au milieu, au bout.
func _bande(m: ImmediateMesh, pts: PackedVector3Array, debut: float, milieu: float, bout: float) -> void:
	var l := _mesurer(pts)
	if l < 1e-3:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var fait := 0.0
	var transition := minf(0.9 * ombre.echelle, l * 0.5)
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var d := a.distance_to(b)
		if d < 1e-4:
			continue
		# Au mur, la bande est dans son plan, et plus large : on la voit de loin.
		var mur := _au_mur(a) or _au_mur(b)
		var normale := _mur if mur else Vector3.UP
		var cote := (b - a).normalized().cross(normale)
		var n := maxi(int(d / 0.05), 2)
		for k in n + 1:
			var s := fait + d * k / n
			var w := lerpf(debut, milieu, smoothstep(0.0, transition, s))
			w = lerpf(w, bout, 1.0 - smoothstep(0.0, transition, l - s)) * (LARGEUR_MUR if mur else 1.0) * 0.5
			var p := a.lerp(b, float(k) / n) + normale * 0.007
			m.surface_set_uv(Vector2(s, 0.0))
			m.surface_add_vertex(p - cote * w)
			m.surface_set_uv(Vector2(s, 1.0))
			m.surface_add_vertex(p + cote * w)
		fait += d
	m.surface_end()


# --- Avant de s'étirer ----------------------------------------------------------------

## Là où l'on pourrait s'étirer d'ici : le chemin que suit l'ombre, sur `portee`
## mètres au plus (vide : on ne peut pas partir). Pour l'éclairer au sol.
func apercu(portee: float) -> PackedVector3Array:
	var res := PackedVector3Array()
	if phase != Phase.REPOS:
		return res
	var ici := capteur.get_ground_point()
	var debut: Variant = _depart(ici)
	_doigt_mur = Vector3.ZERO
	if debut == null:
		var mur := _depart_au_mur(ici)
		if not mur.is_empty():
			_doigt_mur = mur.normale
			res = PackedVector3Array([ici, mur.pied, mur.pied + Vector3.UP * PAS_APERCU * 2.0])
		return res
	_chemin.epaisseur = EPAISSEUR * ombre.echelle
	res.append(ici)
	var p: Vector3 = debut
	if p.distance_to(ici) > 0.005:
		res.append(p)
	var fait := 0.0
	while fait < portee:
		var dir := _chemin.sens(_lumiere, p)
		var q: Variant = null
		for ecart in ECARTS:
			q = _pas_sur(p, dir.rotated(Vector3.UP, deg_to_rad(ecart)) * PAS_APERCU)
			if q != null:
				break
		if q == null:
			var cote := _contourner(dir, p)
			q = _pas_sur(p, cote * PAS_APERCU) if cote != Vector3.ZERO else null
		if q == null:
			break
		p = q
		res.append(p)
		fait += PAS_APERCU
	return res


## Un petit filet d'encre part de la flaque vers l'ombre où elle peut s'étirer.
func tendre_un_doigt(chemin: PackedVector3Array) -> void:
	if phase != Phase.REPOS:
		return
	var m := _ruban.mesh as ImmediateMesh
	m.clear_surfaces()
	_ruban.visible = chemin.size() > 1
	if not _ruban.visible:
		return
	var large := ombre.get_blob_scale() * ombre.echelle * 0.5
	var souffle := sin(Time.get_ticks_msec() / 1000.0 * 3.5)
	if _doigt_mur != Vector3.ZERO:
		# Contre un mur, le filet y grimpe.
		_mur = _doigt_mur
		_pied = chemin[1] + _mur * RECUL_PIED
		_bande(m, PackedVector3Array([chemin[1] + Vector3.UP * 0.01, chemin[1] + Vector3.UP * large * (1.3 + 0.4 * souffle)]),
				large * 0.6, large * 0.35, large * 0.08)
		_mur = Vector3.ZERO
		return
	var loin := chemin[mini(4, chemin.size() - 1)] - chemin[0]
	loin.y = 0.0
	if loin.length() < 0.005:
		_ruban.visible = false
		return
	var dir := loin.normalized()
	var long := large * (1.25 + 0.3 * souffle)
	_bande(m, PackedVector3Array([chemin[0] + dir * large * 0.3, chemin[0] + dir * long]), large * 0.6, large * 0.3, large * 0.08)
