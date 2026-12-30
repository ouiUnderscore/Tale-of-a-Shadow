class_name PenseeDessin
extends CanvasLayer
## La flaque réfléchit (Reflexion) : une feuille à l'encre sort du gribouillis, au-dessus d'elle, où se rejoue ce
## qui la bloque ou ce qu'elle vient de comprendre. Sans un mot.
## Le problème, quand on bute (jamais la solution) :
##   &"poignee_haute" : la poignée du frigo est trop loin, le bras trop court.
##   &"porte_eclairee" : la porte de la cave, au bout d'un sol en pleine lumière.
##   &"miroir" : la lune, renvoyée par le miroir, barre le chemin du lavabo.
##   &"pouf_eclaire" : debout sur le pouf, la lumière nous fait fondre.
##   &"antenne_haute" : la main s'arrête trop bas sur la bibliothèque.
##   &"porte_noire" : la porte d'entrée, son jour trop fin pour la flaque.
##   &"porte_lampe" : dans la chambre, on brûle avant la porte ; c'est la lampe qui l'éclaire.
## L'idée, plus tard :
##   &"bras" : un morceau revient, le bras atteint la poignée.
##   &"etirer" : trop large pour l'ombre du balai ; on s'étire, et l'on passe.
##   &"seau" : la main tire le seau, son ombre mène sous la porte.
##   &"noir" : l'image de la télé, le noir, l'image, le noir : on se redresse, on ouvre.
##   &"fauteuil" : le fauteuil avance, son ombre grandit, la main monte.
##   &"ombre_pale" : au pied de la porte, notre main pâlit ; là-haut, il y a une antenne.
##   &"ombre_porte" : la télé éclaire le hall, l'ombre du portemanteau mène à la porte.
##   &"livres" : on pousse la pile sur la lampe, la porte est dans le noir, on y file.
##   &"bonde" : la maison en coupe ; on coule dans le lavabo, on ressort au robinet de la cuisine.
## La feuille est la vraie pièce, rendue par tools/blender/pensees.py et encrée par
## tools/textures/pensees.py, une image par état ; seule l'ombre est dessinée ici.
##   await pensee.jouer(&"etirer", ombre)
## Pressé : une touche d'action, et la fin défile plus vite. Rien n'est sauté, l'idée se
## voit quand même. Se déplacer ne compte pas : on le fait sans y penser.

## Le temps de voir de quoi il s'agit (s), puis l'allure qu'une touche donne.
const AVANT_PRESSE := 1.5
const PRESSE := 4.0
const TOUCHES: Array[StringName] = [&"jump", &"transform", &"interact", &"grab", &"etirer", &"ui_accept"]
const PAPIER := Color(0.95, 0.92, 0.83)
const ENCRE := Color(0.05, 0.045, 0.1)
const BRULE := Color(0.86, 0.27, 0.1)
## Les parties à l'ombre, sur les feuilles.
const OMBRE := Color(0.5, 0.5, 0.62)
## Ses oreilles (en rayons de tête, depuis son centre) : la gauche pliée, la droite droite.
const OREILLE_PLIEE: PackedVector2Array = [Vector2(-0.12, -0.9), Vector2(-0.38, -1.5), Vector2(-0.74, -1.74), Vector2(-1.12, -1.56), Vector2(-1.4, -1.02), Vector2(-1.02, -1.24), Vector2(-0.84, -1.16), Vector2(-0.84, -0.42)]
const OREILLE_DROITE: PackedVector2Array = [Vector2(0.84, -0.42), Vector2(0.94, -1.2), Vector2(0.98, -1.95), Vector2(0.5, -1.45), Vector2(0.12, -0.9)]
const LUNE := Color(1.0, 0.86, 0.5)

const DUREES := {
	&"poignee_haute": 4.6, &"porte_eclairee": 4.6, &"miroir": 5.4, &"pouf_eclaire": 6.2,
	&"antenne_haute": 5.4, &"porte_noire": 4.6, &"porte_lampe": 5.4,
	&"bras": 6.0, &"etirer": 7.2, &"seau": 7.8, &"noir": 7.2, &"fauteuil": 7.6, &"ombre_porte": 7.0, &"bonde": 7.0, &"ombre_pale": 7.4, &"livres": 7.4,
}
## Ceux qui montrent ce qui bloque : la flaque s'y cogne d'abord, et soupire après.
const PROBLEMES: Array[StringName] = [&"poignee_haute", &"porte_eclairee", &"miroir", &"pouf_eclaire", &"antenne_haute", &"porte_noire", &"porte_lampe"]
## La feuille de chaque dessin et son nombre d'états ; ou ses feuilles, l'une après l'autre.
const FONDS := {
	&"poignee_haute": [&"bras", 1], &"bras": [&"bras", 2], &"etirer": [&"etirer", 1],
	&"porte_eclairee": [&"seau", 1], &"seau": [&"seau", 5], &"miroir": [&"miroir", 1],
	&"pouf_eclaire": [&"noir", 2], &"noir": [&"noir", 3],
	&"antenne_haute": [&"antenne", 1], &"fauteuil": [&"antenne", 6],
	&"porte_noire": [&"porte", 1], &"ombre_porte": [&"porte", 2],
	&"porte_lampe": [&"livres", 1], &"livres": [&"livres", 3],
	&"bonde": [&"bonde", 1], &"ombre_pale": [&"porte_2", &"antenne"],
}
## Où tombent, sur la feuille (large de 1, haute de 0,625), les points de la pièce.
const REPERES := {
	&"etirer": {&"abri": Vector2(0.6692, 0.4358), &"deborde": Vector2(0.5150, 0.3083), &"trait": Vector2(0.4338, 0.2428), &"porte": Vector2(0.3898, 0.1769), &"dedans": Vector2(0.3895, 0.1541)},
	&"bras": {&"pied": Vector2(0.443, 0.560), &"tete": Vector2(0.442, 0.401), &"poignee": Vector2(0.560, 0.190), &"recule": Vector2(0.235, 0.560), &"poignee_2": Vector2(0.383, 0.190)},
	&"seau": {&"abri": Vector2(0.862, 0.518), &"devant": Vector2(0.422, 0.250), &"main": Vector2(0.708, 0.358), &"main_2": Vector2(0.688, 0.415), &"trait": Vector2(0.760, 0.435), &"pied": Vector2(0.690, 0.400), &"ombre": Vector2(0.500, 0.280), &"ombre_2": Vector2(0.400, 0.225), &"porte": Vector2(0.300, 0.165), &"dedans": Vector2(0.277, 0.145)},
	&"miroir": {&"noir": Vector2(0.780, 0.500), &"bord": Vector2(0.590, 0.440), &"lavabo": Vector2(0.500, 0.170)},
	&"noir": {&"sol": Vector2(0.645, 0.555), &"sol_2": Vector2(0.585, 0.465), &"pouf": Vector2(0.450, 0.385), &"echarpe": Vector2(0.655, 0.215)},
	&"antenne": {&"nous": Vector2(0.503, 0.500), &"pied": Vector2(0.557, 0.461), &"bas": Vector2(0.561, 0.308), &"milieu": Vector2(0.562, 0.232), &"antenne": Vector2(0.571, 0.118), &"fauteuil": Vector2(0.431, 0.449), &"fauteuil_2": Vector2(0.285, 0.505)},
	&"porte": {&"nous": Vector2(0.664, 0.484), &"seuil": Vector2(0.659, 0.375), &"dehors": Vector2(0.656, 0.345), &"manteau": Vector2(0.375, 0.435), &"trait": Vector2(0.500, 0.400), &"bout": Vector2(0.605, 0.368)},
	&"livres": {&"abri": Vector2(0.300, 0.548), &"porte": Vector2(0.386, 0.385), &"dedans": Vector2(0.386, 0.355), &"lampe": Vector2(0.755, 0.088), &"bureau": Vector2(0.920, 0.232), &"pile": Vector2(0.905, 0.150), &"pousse": Vector2(0.850, 0.135), &"sol": Vector2(0.840, 0.500), &"trait": Vector2(0.600, 0.552), &"trait_2": Vector2(0.325, 0.535)},
	&"bonde": {&"nous": Vector2(0.342, 0.136), &"trou": Vector2(0.342, 0.158), &"plancher": Vector2(0.342, 0.341), &"coude": Vector2(0.690, 0.341), &"bas": Vector2(0.690, 0.535), &"pied": Vector2(0.629, 0.535), &"cou": Vector2(0.629, 0.414), &"nez": Vector2(0.573, 0.414), &"bec": Vector2(0.573, 0.432), &"bac": Vector2(0.527, 0.512)},
}

var _fonds: Array[Texture2D] = []
var _feuille: Control
var _reflexion: Reflexion
## Le repère du dessin sur l'écran.
var _repere := Transform2D.IDENTITY
var _dessin: StringName
var _qui: Node3D
var _t := 0.0
var _ouvert := 0.0
## L'encre tremble : redessinée autrement plusieurs fois par seconde.
var _graine := 0
## Notre bras, quand la lumière est trop faible : de l'encre (0) à la couleur de l'ombre (1).
var _pale := 0.0
var _allure := 1.0
var _marche: Tween


func jouer(dessin: StringName, qui: Node3D) -> void:
	_prendre(dessin)
	_qui = qui
	Carnet.garder(dessin)
	layer = 6
	_feuille = Control.new()
	_feuille.set_anchors_preset(Control.PRESET_FULL_RECT)
	_feuille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feuille.draw.connect(_dessiner)
	add_child(_feuille)
	_reflexion = Reflexion.creer(qui, dessin in PROBLEMES)
	add_child(_reflexion)
	await _reflexion.commencer()
	_t = 0.0
	var t := create_tween().set_ignore_time_scale(true)
	_marche = t
	t.tween_property(self, "_ouvert", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(DUREES.get(dessin, 5.0))
	t.tween_property(self, "_ouvert", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await t.finished
	_marche = null
	await _reflexion.finir()
	queue_free()


func _prendre(dessin: StringName) -> void:
	_dessin = dessin
	_pale = 0.0
	_fonds.clear()
	var noms: Array = FONDS[dessin]
	if noms[1] is int:
		noms = range(noms[1]).map(func(k: int) -> String: return "%s%s" % [FONDS[dessin][0], "" if k == 0 else "_%d" % (k + 1)])
	for nom in noms:
		_fonds.append(load("res://assets/pensees/%s_1k.png" % nom))


## Le Carnet le rejoue sur sa page `sur` : l'instant `t`, la feuille (large de 1) posée
## par `repere`.
func rejouer(sur: Control, dessin: StringName, t: float, repere: Transform2D) -> void:
	if dessin != _dessin:
		_prendre(dessin)
	_feuille = sur
	_t = t
	_graine = int(t * 7.0) % 4
	_repere = repere
	_peindre()


## Une feuille vide, dans la pénombre d'une pile.
func papier(sur: Control, repere: Transform2D, clair: float) -> void:
	if _fonds.is_empty():
		return
	sur.draw_set_transform_matrix(repere)
	sur.draw_texture_rect(_fonds[0], Rect2(0.0, 0.0, 1.0, float(_fonds[0].get_height()) / _fonds[0].get_width()), false, Color(clair, clair, clair))


func _input(event: InputEvent) -> void:
	if _marche == null or _t < AVANT_PRESSE or _allure > 1.0 or event.is_echo():
		return
	if TOUCHES.any(func(a: StringName) -> bool: return event.is_action_pressed(a)):
		_allure = PRESSE
		_marche.set_speed_scale(PRESSE)
		_reflexion.allure = PRESSE * 0.5      # sa réaction aussi, mais on la voit


func _process(delta: float) -> void:
	_t += delta * _allure / maxf(Engine.time_scale, 0.001)
	_graine = int(_t * 7.0) % 4
	if _feuille:
		_feuille.queue_redraw()
	if _reflexion:
		_reflexion.feuille = clampf(_ouvert, 0.0, 1.0)


## Où en est le dessin entre `a` et `b` secondes, de 0 à 1.
func _u(a: float, b: float) -> float:
	return smoothstep(a, b, _t)


## Une feuille au bord déchiré, posée sur l'image ; des gouttes y mènent.
func _dessiner() -> void:
	if _ouvert <= 0.01:
		return
	var ecran := _feuille.size
	var fond := _fonds[0]
	var l := minf(ecran.y * 0.8, ecran.x * 0.5)
	var h := l * fond.get_height() / fond.get_width()
	var pied := ecran * Vector2(0.5, 0.8)
	var cam := _feuille.get_viewport().get_camera_3d()
	if cam and is_instance_valid(_qui):
		pied = cam.unproject_position(_qui.global_position + Vector3.UP * 0.06)
	pied = pied.clamp(ecran * 0.12, ecran * 0.9)
	# Du côté où elle ne cache pas la flaque.
	var cote := -1.0 if pied.x > ecran.x * 0.5 else 1.0
	var centre := Vector2(clampf(pied.x + cote * l * 0.72, l * 0.54, ecran.x - l * 0.54), h * 0.5 + ecran.y * 0.09)
	var nuage := _reflexion.nuage()
	_reflexion.vers = centre
	var bas := centre + Vector2(-cote * l * 0.42, -h * 0.1)
	centre = nuage.lerp(centre, clampf(_ouvert, 0.0, 1.0))      # elle sort du gribouillis
	_feuille.draw_set_transform(Vector2.ZERO)
	for i in 3:
		_feuille.draw_circle(nuage.lerp(bas, 0.1 + 0.3 * i), l * (0.008 + 0.006 * i) * _ouvert, PAPIER, true, -1.0, true)
	_repere = Transform2D(0.012 * sin(_t * 0.9) - 0.02 * cote, Vector2.ONE * l * maxf(_ouvert, 0.001), 0.0, centre)
	_repere = _repere.translated_local(Vector2(-0.5, -0.5 * h / l))
	_peindre()


## La feuille, sa pièce, et nous dedans.
func _peindre() -> void:
	var tout := Rect2(0.0, 0.0, 1.0, float(_fonds[0].get_height()) / _fonds[0].get_width())
	_feuille.draw_set_transform_matrix(_repere)
	_feuille.draw_texture_rect(_fonds[0], Rect2(Vector2(0.012, 0.016), tout.size), false, Color(0, 0, 0, 0.35))
	_feuille.draw_texture_rect(_fonds[0], tout, false)
	# L'état de la pièce, et le suivant qui sèche par-dessus.
	var etat := clampf(_etat(), 0.0, _fonds.size() - 1.0)
	for k in range(1, _fonds.size()):
		if etat > k - 1 and etat < k + 1:
			_feuille.draw_texture_rect(_fonds[k], tout, false, Color(1, 1, 1, clampf(etat - k + 1, 0.0, 1.0)))
	call("_dessin_" + _dessin)


## L'état de la pièce à cet instant ; entre deux entiers, on passe de l'un à l'autre.
func _etat() -> float:
	match _dessin:
		&"bras":
			return _u(4.3, 5.0)
		&"seau":
			return _saccade(4.0 * _u(2.2, 4.0))
		&"pouf_eclaire":
			return _u(3.0, 3.4)
		&"noir":
			return 1.0 + _u(0.5, 0.65) - _u(1.2, 1.35) + _u(2.0, 2.15)
		&"fauteuil":
			return _saccade(4.0 * _u(1.6, 3.6)) + _u(4.0, 4.5)
		&"ombre_porte":
			return _u(1.8, 2.5)
		&"livres":
			return _u(2.0, 2.15) + _u(2.6, 2.75)
		&"ombre_pale":
			return _u(3.7, 3.95)
	return 0.0


## Un objet qui se déplace va d'une image à l'autre d'un coup : fondu, on en verrait deux.
func _saccade(x: float) -> float:
	return floorf(x) + smoothstep(0.42, 0.58, fposmod(x, 1.0))


## Des essais qui échouent, commencés aux instants `debuts` : x, jusqu'où l'on est
## allé (0 à 1) ; y, la force du choc au bout.
func _essais(debuts: Array, aller := 0.5) -> Vector2:
	var e := Vector2.ZERO
	for d: float in debuts:
		e.x = maxf(e.x, _u(d, d + aller) - _u(d + aller + 0.25, d + aller + 0.5))
		e.y = maxf(e.y, _u(d + aller - 0.15, d + aller + 0.05) * (1.0 - _u(d + aller + 0.3, d + aller + 0.6)))
	return e


# --- Le problème -------------------------------------------------------------------

## Le bras se tend deux fois vers la poignée, et n'y arrive pas.
func _dessin_poignee_haute() -> void:
	var r: Dictionary = REPERES[&"bras"]
	var essai := _essais([0.5, 2.1], 0.6).x
	_debout(r.pied, 0.16, 0.0, r.poignee)
	_bras(r.pied, 0.16, r.poignee, essai * 0.5)


## Au bout du sol, la porte. On s'élance dans la lumière, on brûle, on revient.
func _dessin_porte_eclairee() -> void:
	var r: Dictionary = REPERES[&"seau"]
	var essai := _essais([0.7, 2.4])
	_encre((r.abri as Vector2).lerp(r.devant, essai.x * 0.42), 0.046 * (1.0 - 0.3 * essai.x), essai.y, r.porte)


## La lune tombe du miroir jusque sur le sol ; on bute sur son bord, deux fois.
func _dessin_miroir() -> void:
	var r: Dictionary = REPERES[&"miroir"]
	var vient := _u(0.3, 1.1)
	var a := Vector2(0.405, 0.05)
	var b := Vector2(0.64, 0.05)
	if vient > 0.01:
		_feuille.draw_colored_polygon(PackedVector2Array([a, b, b.lerp(Vector2(0.655, 0.565), vient), a.lerp(Vector2(0.27, 0.565), vient)]),
				Color(LUNE, 0.24 + 0.03 * sin(_t * 3.0)))
	var essai := _essais([1.5, 3.2])
	_encre((r.noir as Vector2).lerp(r.bord, essai.x), 0.05 * (1.0 - 0.15 * essai.y), essai.y, r.lavabo)


## On monte sur le pouf, on fond ; sous l'autre lumière, pareil.
func _dessin_pouf_eclaire() -> void:
	var r: Dictionary = REPERES[&"noir"]
	for d in [0.4, 3.5]:
		if _t < d or _t > d + 2.5:
			continue
		var saute := _u(d + 0.4, d + 0.9)
		var fond := _u(d + 1.0, d + 1.7)
		var tombe := _u(d + 1.75, d + 2.2)
		# Chaque fois, on part de l'ombre du pouf.
		var ici := (r.sol if d < 1.0 else r.sol_2 as Vector2).lerp(r.pouf, saute - tombe) - Vector2(0.0, 0.07 * (sin(PI * saute) + sin(PI * tombe)))
		var haut := 0.17 * _u(d, d + 0.35) * (1.0 - fond)
		var choc := _u(d + 0.85, d + 1.0) * (1.0 - _u(d + 2.0, d + 2.3))
		_se_dresse(ici, haut, choc, r.echarpe)
		return
	_encre(r.sol if _t < 3.0 else r.sol_2, 0.043, 0.0, r.echarpe)


## La main monte le long des livres tant qu'il y a de l'ombre, et s'arrête.
func _dessin_antenne_haute() -> void:
	var r: Dictionary = REPERES[&"antenne"]
	var route: Array[Vector2] = [r.nous, r.pied, r.bas]
	var tend := maxf(_u(0.5, 1.6) - _u(2.3, 2.7), _u(2.9, 3.8) - _u(4.6, 5.1))
	# Au bout, elle cherche plus haut, et la lumière la mord.
	var choc := tend * (0.5 + 0.5 * sin(_t * 7.0)) if tend > 0.97 else 0.0
	_etire(route, tend, 0.0, 0.044, 0.012, r.antenne)
	if choc > 0.05:
		_fumee(r.bas, 0.03, choc)


## Dans le hall noir, le jour sous la porte est trop fin : on s'y écrase.
func _dessin_porte_noire() -> void:
	var r: Dictionary = REPERES[&"porte"]
	var essai := _essais([0.6, 2.3])
	_encre((r.nous as Vector2).lerp(r.seuil, essai.x) , 0.048 * (1.0 - 0.15 * essai.x), 0.0, r.dehors, essai.y)


## Deux fois on s'élance vers la porte, deux fois on brûle. On lève les yeux : la lampe.
func _dessin_porte_lampe() -> void:
	var r: Dictionary = REPERES[&"livres"]
	var essai := _essais([0.6, 2.2], 0.6)
	_encre((r.abri as Vector2).lerp(r.porte, essai.x * 0.72), 0.046 * (1.0 - 0.35 * essai.x), essai.y, r.porte if _t < 3.7 else r.lampe)


# --- L'idée ------------------------------------------------------------------------

## Debout sur le bureau, on pousse la pile : elle bascule sur la lampe, et la porte est
## dans le noir. On y file.
func _dessin_livres() -> void:
	var r: Dictionary = REPERES[&"livres"]
	if _t < 3.5:
		_debout(r.bureau, 0.15 * _u(0.1, 0.5) + 0.001, 0.0, r.pile if _t < 2.6 else r.porte)
		_bras(r.bureau, 0.15, (r.pile as Vector2).lerp(r.pousse, _u(1.7, 2.1)), _u(1.0, 1.6) - _u(2.6, 3.0))
		return
	var u := _u(3.9, 6.2)
	var entre := _u(6.2, 6.9)
	var ici := _sur([r.sol, r.trait, r.trait_2, r.porte] as Array[Vector2], u).lerp(r.dedans, entre)
	_encre(ici, 0.046 * lerpf(1.0, 0.75, u) * (1.0 - entre) + 0.0005, 0.0, r.porte, entre)

## Trop court ; un morceau de nous revient, et le bras atteint la poignée.
func _dessin_bras() -> void:
	var r: Dictionary = REPERES[&"bras"]
	var essai := _essais([0.4], 0.5).x * 0.5
	var ouvre := _u(4.3, 5.0)
	var pied := (r.pied as Vector2).lerp(r.recule, ouvre)
	var recu := _u(2.35, 2.5) * (1.0 - _u(2.5, 2.9))
	var poignee := (r.poignee as Vector2).lerp(r.poignee_2, ouvre)
	var morceau := Vector2(0.13, 0.40)
	_debout(pied, 0.16 * (1.0 + 0.12 * recu), 0.0, morceau if _t > 1.3 and _t < 2.4 else poignee)
	_bras(pied, 0.16, poignee, maxf(essai, _u(3.1, 3.9)))
	if _t > 1.0 and _t < 2.45:
		var va := _u(1.4, 2.4)
		var p := morceau.lerp(pied - Vector2(0.0, 0.08), va) - Vector2(0.0, 0.07 * sin(PI * va))
		_feuille.draw_circle(p, 0.028 * _u(1.0, 1.3), Color(PAPIER, 0.5))
		_feuille.draw_circle(p, 0.019 * _u(1.0, 1.3), ENCRE)


## La main tire le seau ; son ombre glisse jusqu'à la porte, et l'on y file.
func _dessin_seau() -> void:
	var r: Dictionary = REPERES[&"seau"]
	if _t < 4.7:
		var main := (r.main as Vector2).lerp(r.main_2, _u(2.2, 4.0))
		var tend := _u(0.8, 1.8) - _u(4.2, 4.6)
		_etire([r.abri, main] as Array[Vector2], tend, 0.0, 0.046, 0.013, main)
		return
	_etire([r.abri, r.trait, r.pied, r.ombre, r.ombre_2, r.porte, r.dedans] as Array[Vector2],
			_u(4.9, 6.4), _u(6.4, 7.3), 0.046, 0.012, r.porte)


## Une lumière s'éteint, puis l'autre ; dans le noir on se redresse, on grimpe, on tire.
func _dessin_noir() -> void:
	var r: Dictionary = REPERES[&"noir"]
	var haut := 0.17 * _u(2.5, 3.1)
	var saute := _u(3.5, 4.1)
	var ici := (r.sol as Vector2).lerp(r.pouf, saute) - Vector2(0.0, 0.07 * sin(PI * saute))
	_se_dresse(ici, haut, 0.0, r.echarpe)
	_bras(ici, haut, (r.echarpe as Vector2) + Vector2(0.0, 0.02 * _u(5.4, 5.7)), _u(4.5, 5.2))


## La main pousse le fauteuil vers la lumière ; son ombre grandit sur les livres.
func _dessin_fauteuil() -> void:
	var r: Dictionary = REPERES[&"antenne"]
	if _t < 4.4:
		var main := (r.fauteuil as Vector2).lerp(r.fauteuil_2, _u(1.6, 3.6))
		_etire([r.nous, main] as Array[Vector2], _u(0.6, 1.3) - _u(3.8, 4.3), 0.0, 0.044, 0.012, main)
		return
	_etire([r.nous, r.pied, r.bas, r.milieu, r.antenne] as Array[Vector2], _u(4.7, 6.5), 0.0, 0.044, 0.012, r.antenne)


## Au pied du portemanteau, la lumière de la télé entre ; on suit son ombre, jusque dehors.
func _dessin_ombre_porte() -> void:
	var r: Dictionary = REPERES[&"porte"]
	if _t < 3.2:
		_encre((r.nous as Vector2).lerp(r.manteau, _u(0.4, 1.5)), 0.044, 0.0, r.manteau if _t < 1.5 else r.bout)
		return
	_etire([r.manteau, r.trait, r.bout, r.dehors] as Array[Vector2], _u(3.6, 5.0), _u(5.2, 6.3), 0.044, 0.013, r.bout)


## Dans l'ombre du portemanteau, la main touche presque la porte ; elle pâlit, et
## revient. Puis une autre image : la bibliothèque, et l'antenne qu'on entoure.
func _dessin_ombre_pale() -> void:
	if _t < 3.8:
		var p: Dictionary = REPERES[&"porte"]
		_pale = 0.9 * _u(1.5, 2.4)
		_etire([p.manteau, p.trait, p.bout] as Array[Vector2], _u(0.4, 1.5) - _u(2.8, 3.4), 0.0, 0.044, 0.013, p.bout)
		return
	_pale = 0.0
	var r: Dictionary = REPERES[&"antenne"]
	_encre(r.nous, 0.044, 0.0, r.antenne)
	var ou: Vector2 = (r.antenne as Vector2) - Vector2(0.0, 0.013)
	var fait := _u(4.4, 5.4)
	var trait_ := PackedVector2Array()
	for i in roundi(50.0 * fait) + 1:
		var a := -1.2 + TAU * 1.03 * i / 50.0
		trait_.append(ou + Vector2(cos(a), sin(a) * 0.92) * (0.082 + 0.003 * sin(a * 3.0 + _graine)))
	if trait_.size() > 2:
		_feuille.draw_polyline(trait_, BRULE, 0.009)
	if fait == 1.0:
		for i in 6:
			var d := Vector2.RIGHT.rotated(0.45 * (i % 3 - 1) + (PI if i > 2 else 0.0))
			_feuille.draw_line(ou + d * 0.1, ou + d * (0.122 + 0.008 * sin(_t * 9.0)), BRULE, 0.007)


## La maison en coupe : du lavabo, elle coule dans le tuyau, traverse le plancher,
## remonte dans le robinet de la cuisine, et tombe en goutte dans l'évier.
func _dessin_bonde() -> void:
	var r: Dictionary = REPERES[&"bonde"]
	var tuyau: Array[Vector2] = [r.trou, r.plancher, r.coude, r.bas, r.pied]
	var robinet: Array[Vector2] = [r.pied, r.cou, r.nez, r.bec]
	_trace(tuyau, 0.040, ENCRE)
	_trace(robinet, 0.029, ENCRE)
	_trace(tuyau, 0.026, PAPIER)
	_trace(robinet, 0.017, PAPIER)
	var tete := clampf((_t - 1.3) / 2.9, 0.0, 1.0)
	var queue := clampf((_t - 2.1) / 2.9, 0.0, 1.0)
	if tete > 0.0 and queue < 1.0:
		var route: Array[Vector2] = tuyau + robinet.slice(1)
		var larges := 0.0
		var avant := _sur(route, queue)
		for i in range(1, 61):
			var u := lerpf(queue, tete, i / 60.0)
			var p := _sur(route, u)
			# Plus mince dans le robinet que dans le tuyau.
			larges = 0.011 if p.x < (r.pied as Vector2).x + 0.004 and p.x > 0.5 else 0.019
			larges *= 1.0 + 0.1 * sin(u * 60.0 - _t * 9.0)
			_feuille.draw_line(avant, p, ENCRE, larges)
			_feuille.draw_circle(p, larges * 0.5, ENCRE)
			avant = p
		if tete < 1.0:
			for d in [-1.0, 1.0]:
				_feuille.draw_circle(avant + Vector2(d * larges * 0.24, 0.0), larges * 0.16, PAPIER)
	# Dans le lavabo, elle regarde le trou, se ramasse, et s'y vide.
	var reste := 1.0 - _u(1.3, 2.3)
	if reste > 0.05:
		_encre((r.nous as Vector2).lerp(r.trou, 1.0 - reste), 0.044 * reste * (1.0 - 0.15 * sin(PI * _u(0.8, 1.3))), 0.0, r.plancher)
	# Au bec, la goutte gonfle, tombe, et redevient nous.
	var bout: Vector2 = r.bec
	var fond := Vector2(bout.x, r.bac.y)
	if _t > 4.2 and _t < 5.4:
		var chute := pow(clampf((_t - 5.05) / 0.35, 0.0, 1.0), 2.0)
		_feuille.draw_circle(bout.lerp(fond, chute) + Vector2(0.0, 0.008), 0.017 * _u(4.2, 5.0), ENCRE)
	elif _t >= 5.4:
		var etale := 1.0 - _u(5.4, 5.75)
		_encre(fond.lerp(r.bac, _u(5.4, 5.9)), 0.040 * lerpf(0.6, 1.0, _u(5.4, 5.6)), 0.0, r.nez if _t < 6.2 else Vector2.INF, etale)


## Trop large pour l'ombre du balai, elle s'y brûle, deux fois ; elle s'étire, passe
## tout entière dans le trait, et file sous la porte.
func _dessin_etirer() -> void:
	var r: Dictionary = REPERES[&"etirer"]
	var abri: Vector2 = r.abri
	var gros := 0.05
	var essai := 0.0
	var choc := 0.0
	for d in [0.5, 1.9]:
		essai = maxf(essai, _u(d, d + 0.5) - _u(d + 0.75, d + 1.0))
		choc = maxf(choc, _u(d + 0.35, d + 0.55) * (1.0 - _u(d + 0.8, d + 1.1)))
	if _t < 3.4:
		var ici := abri.lerp(r.deborde, essai)
		_encre(ici, gros * (1.0 - 0.18 * choc), choc)
		return
	# Elle se ramasse, puis la main part et le corps se vide dans le fil.
	var route: Array[Vector2] = [abri, r.trait, r.porte, r.dedans]
	var tend := _u(3.9, 5.7)
	var suit := _u(5.9, 6.8)
	var elan := sin(PI * _u(3.4, 3.9)) * 0.25
	var tete := _sur(route, tend)
	var queue := _sur(route, suit)
	var corps := gros * lerpf(1.0, 0.55, tend) * (1.0 - elan) * (1.0 - _u(6.5, 6.8))
	if tend > 0.02 and suit < 0.99:
		_fil(route, suit, tend, 0.014)
	if corps > 0.004:
		_encre(queue, corps, 0.0, tete if tend > 0.05 and suit < 0.05 else Vector2.INF)
	if tend > 0.02 and tend < 0.93:
		_doigts(tete, _sur(route, minf(tend + 0.03, 1.0)) - _sur(route, maxf(tend - 0.03, 0.0)))


# --- L'encre, sur une feuille --------------------------------------------------------
# (Sans lissage : dans ce repère, large de 1, il mangerait les petits traits.)

## Le point à `u` (0 à 1) le long de `route`.
func _sur(route: Array[Vector2], u: float) -> Vector2:
	var l := 0.0
	for i in range(1, route.size()):
		l += route[i].distance_to(route[i - 1])
	var s := u * l
	for i in range(1, route.size()):
		var d := route[i].distance_to(route[i - 1])
		if s <= d:
			return route[i - 1].lerp(route[i], s / d)
		s -= d
	return route[route.size() - 1]


## Nous : une tache d'encre au sol, vue de biais, son bord irrégulier et son
## reflet. `choc` : la lumière la mord, elle fume. Elle regarde vers `regard`.
## `ecrase` : elle s'aplatit contre un obstacle.
func _encre(p: Vector2, r: float, choc: float, regard := Vector2.INF, ecrase := 0.0) -> void:
	for lave in [[1.16, Color(ENCRE, 0.35)], [1.0, ENCRE]]:
		var pts := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			var onde := 0.05 * sin(a * 3.0 + _t * 1.6) + 0.035 * sin(a * 7.0 - _t * 2.3) + 0.03 * sin(a * 11.0 + _graine)
			onde += choc * 0.16 * maxf(sin(a * 9.0 + _graine * 2.0), 0.0)
			pts.append(p + Vector2(cos(a) * (1.0 + 0.3 * ecrase), sin(a) * 0.62 * (1.0 - 0.35 * ecrase)) * r * lave[0] * (1.0 + onde))
		_feuille.draw_colored_polygon(pts, lave[1])
		if lave[0] == 1.0 and choc > 0.05:
			pts.append(pts[0])
			_feuille.draw_polyline(pts, Color(BRULE, choc), 0.006)
	if choc > 0.05:
		_fumee(p, r, choc)
	var vers := Vector2.ZERO if regard == Vector2.INF else (regard - p).normalized() * r * 0.25
	var clin := 0.15 if choc > 0.3 or fposmod(_t, 2.7) < 0.1 else 1.0
	for s in [-1.0, 1.0]:
		_feuille.draw_set_transform_matrix(_repere * Transform2D(0.0, Vector2(1.0, clin * 0.9), 0.0, p + vers + Vector2(s * r * 0.3, -r * 0.12)))
		_feuille.draw_circle(Vector2.ZERO, r * 0.16, PAPIER)
	_feuille.draw_set_transform_matrix(_repere)


## Le fil d'encre de `a` à `b` (0 à 1) le long de `route`.
func _fil(route: Array[Vector2], a: float, b: float, e: float) -> void:
	var pts := PackedVector2Array()
	var larges := PackedFloat32Array()
	for i in 25:
		var u := i / 24.0
		pts.append(_sur(route, lerpf(a, b, u)))
		larges.append(e * lerpf(1.6, 0.7, sqrt(u)) * (1.0 + 0.12 * sin(u * 20.0 - _t * 9.0)))
	for i in 24:
		_feuille.draw_line(pts[i], pts[i + 1], ENCRE.lerp(OMBRE, _pale), larges[i])
		_feuille.draw_circle(pts[i + 1], larges[i] * 0.5, ENCRE.lerp(OMBRE, _pale))


## Un trait d'épaisseur `e`, coudes arrondis.
func _trace(route: Array[Vector2], e: float, couleur: Color) -> void:
	for i in range(1, route.size()):
		_feuille.draw_line(route[i - 1], route[i], couleur, e)
		if i < route.size() - 1:
			_feuille.draw_circle(route[i], e * 0.5, couleur)


## La petite main, au bout.
func _doigts(p: Vector2, dir: Vector2) -> void:
	for k in 3:
		var d := dir.normalized().rotated(0.55 * (k - 1))
		d.y *= 0.75
		_feuille.draw_line(p, p + d * (0.026 + 0.006 * sin(_t * 8.0 + k * 1.7)), ENCRE.lerp(OMBRE, _pale), 0.0065)


## Étirée de `queue` à `tete` (0 à 1) le long de `route` : le corps, le fil, la main.
## Le corps se vide dans le fil, et disparaît quand la queue arrive au bout.
func _etire(route: Array[Vector2], tete: float, queue: float, gros: float, e: float, regard: Vector2) -> void:
	if tete > 0.02 and queue < 0.99:
		_fil(route, queue, tete, e)
	var corps := gros * lerpf(1.0, 0.7, tete) * (1.0 - _uu(queue, 0.7, 1.0))
	if corps > 0.004:
		_encre(_sur(route, queue), corps, 0.0, regard)
	if tete > 0.02 and queue < 0.05:
		_doigts(_sur(route, tete), _sur(route, minf(tete + 0.03, 1.0)) - _sur(route, maxf(tete - 0.03, 0.0)))


func _uu(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x)


## Nous, debout, comme on nous voit dans le jeu : une grosse tête, une oreille
## pliée et l'autre droite, l'écharpe en lambeaux, les pieds dans leur flaque.
## `h` : la hauteur, sans les oreilles.
func _debout(pied: Vector2, h: float, choc: float, regard: Vector2) -> void:
	var r := h * 0.225
	var cou := pied - Vector2(0.0, h * 0.53)
	var tete := pied - Vector2(0.0, h * 0.74)
	var sens := clampf((regard.x - tete.x) * 12.0, -1.0, 1.0)
	tete += Vector2(0.02 * sens + 0.012 * sin(_t * 2.0), 0.0) * h
	var flaque := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		flaque.append(pied + Vector2(cos(a), sin(a) * 0.4) * h * 0.2 * (1.0 + 0.08 * sin(a * 5.0 + _graine)))
	_feuille.draw_colored_polygon(flaque, ENCRE)
	_lambeaux(cou, h, -1.0 if sens >= 0.0 else 1.0)
	# Le corps : une petite poire, et deux jambes.
	var corps := PackedVector2Array()
	for i in 21:
		var a := TAU * i / 20.0
		corps.append(pied + Vector2(sin(a) * h * (0.088 - 0.028 * cos(a)), -h * (0.375 + 0.165 * cos(a))))
	var dos := -1.0 if sens >= 0.0 else 1.0       # le bras qui ne sert pas, le long du corps
	var membres: Array = [[cou + Vector2(dos * 0.05, 0.06) * h, cou + Vector2(dos * 0.135, 0.17) * h, cou + Vector2(dos * 0.125, 0.28) * h] as Array[Vector2]]
	for s: float in [-1.0, 1.0]:
		membres.append([pied + Vector2(s * 0.055, -0.27) * h, pied + Vector2(s * 0.078, -0.13) * h, pied + Vector2(s * 0.062, -0.01) * h] as Array[Vector2])
	# La brûlure d'abord, un peu plus large : il n'en reste qu'un liseré.
	for brule in [true, false]:
		if brule and choc < 0.05:
			continue
		var couleur := Color(BRULE, choc) if brule else ENCRE
		var bord := 0.008 if brule else 0.0
		for k in 3:
			_trace(membres[k], h * (0.038 if k == 0 else 0.075) + bord, couleur)
		if brule:
			_feuille.draw_polyline(corps, couleur, bord)
		else:
			_feuille.draw_colored_polygon(corps.slice(0, 20), couleur)
	# La tête, d'un seul contour avec ses oreilles ; elles se couchent quand la lumière mord.
	var rond := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		rond.append(tete + Vector2(cos(a), sin(a) * 0.96) * r * (1.0 + 0.012 * sin(a * 5.0 + _graine * 2.0)))
	for gros: PackedVector2Array in [OREILLE_PLIEE, OREILLE_DROITE]:
		var un := Geometry2D.merge_polygons(rond, _oreille(gros, tete, r, sens, choc))
		if un.size() == 1:
			rond = un[0]
	_feuille.draw_colored_polygon(rond, ENCRE)
	if choc > 0.05:
		_feuille.draw_polyline(rond + PackedVector2Array([rond[0]]), Color(BRULE, choc), 0.005)
		_fumee(tete, r, choc)
	var vers := (regard - tete).normalized() * r * 0.3
	var clin := 0.15 if choc > 0.3 or fposmod(_t, 2.7) < 0.1 else 1.0
	for s in [-1.0, 1.0]:
		_feuille.draw_set_transform_matrix(_repere * Transform2D(0.0, Vector2(0.8, clin * 1.15), 0.0, tete + vers + Vector2(s * r * 0.34, r * 0.08)))
		_feuille.draw_circle(Vector2.ZERO, r * 0.19, PAPIER)
	_feuille.draw_set_transform_matrix(_repere)


## Une oreille, autour de la tête : elle traîne derrière le regard, et se couche avec `choc`.
func _oreille(gros: PackedVector2Array, tete: Vector2, r: float, sens: float, choc: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in gros.size():       # les coins coupés : une ligne souple
		var a := gros[i]
		var b := gros[(i + 1) % gros.size()]
		for q: Vector2 in [a.lerp(b, 0.22), a.lerp(b, 0.78)]:
			var loin := maxf(-q.y - 0.95, 0.0)
			q.x += (0.05 * sin(_t * 2.3 + gros[0].x * 9.0) - 0.14 * sens + 0.5 * choc * signf(q.x)) * loin
			q.y += 0.75 * choc * loin
			pts.append(tete + q * r)
	return pts


## Son écharpe, du côté `dos` : trois lambeaux qui flottent, et le tour du cou.
func _lambeaux(cou: Vector2, h: float, dos: float) -> void:
	for k in 3:
		var long: float = h * [0.3, 0.52, 0.4][k]
		for i in 14:
			var u := i / 14.0
			var pts: Array[Vector2] = []
			for v: float in [u, u + 1.0 / 14.0]:
				pts.append(cou + Vector2(dos * long * v, h * (0.075 * (k - 1) * v - 0.06 * v + 0.035 * sin(_t * 5.0 + k * 0.9 - v * 4.0) * v)))
			var large := h * 0.085 * (1.0 - 0.7 * u * u) * (0.72 if (i * 5 + _graine + k * 2) % 7 < 2 else 1.0)
			_feuille.draw_line(pts[0], pts[1], ENCRE, large)
			_feuille.draw_circle(pts[1], large * 0.42, ENCRE)
	_feuille.draw_line(cou - Vector2(h * 0.1, 0.0), cou + Vector2(h * 0.1, 0.0), ENCRE, h * 0.07)


## De la flaque à la silhouette : l'une se vide pendant que l'autre monte.
func _se_dresse(pied: Vector2, h: float, choc: float, regard: Vector2) -> void:
	if h < 0.09:
		_encre(pied, 0.043 * (1.0 - 3.0 * h), choc, regard)
	else:
		_debout(pied, h, choc, regard)


## Son bras, tendu de `u` (0 à 1) vers `cible`.
func _bras(pied: Vector2, h: float, cible: Vector2, u: float) -> void:
	if u < 0.03:
		return
	var epaule := pied - Vector2(0.0, h * 0.47)
	var milieu := epaule.lerp(cible, 0.5) + Vector2(0.0, 0.02)
	var route: Array[Vector2] = [epaule, milieu, cible]
	_fil(route, 0.0, u, 0.012)
	_doigts(_sur(route, u), cible - milieu)


## Des gouttes d'encre qui s'envolent : la lumière mord.
func _fumee(p: Vector2, r: float, choc: float) -> void:
	for i in 5:
		var monte := fposmod(_t * 1.7 + i * 0.37, 1.0)
		_feuille.draw_circle(p + Vector2((i - 2) * r * 0.45 + 0.008 * sin(_t * 9.0 + i), -r * 0.4 - monte * 0.09),
				0.0065 * (1.0 - monte), Color(ENCRE if i % 2 else BRULE, choc))
