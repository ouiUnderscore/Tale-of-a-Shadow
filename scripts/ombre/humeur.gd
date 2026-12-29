class_name Humeur
extends Node
## Ce qu'elle ressent (25/12), créé par ShadowController pour ses deux formes. C'est
## un petit enfant curieux, maladroit, un peu peureux : six humeurs, qui changent la
## forme de ses yeux et la tenue de son corps. Rien d'écrit, rien qui bloque : au
## premier pas, le corps repart et seuls les yeux gardent l'humeur.
##
## L'humeur vient de ce qui se passe vraiment :
## - peur : la lumière la brûle, ou vient de la brûler, ou commence juste à côté ;
## - soulagée : sortie d'une grosse brûlure, elle s'ébroue comme un petit chien, une fois
##   à l'arrêt (29/12) ;
## - triste : elle vient de mourir, elle revient timidement ;
## - curieuse : un objet utile est à portée ; elle le regarde, puis nous regarde ;
## - contente, fière : une pièce le demande (`montrer`) quand une énigme avance ou
##   après un gros effort ;
## - calme : le reste du temps ; et si l'on ne touche à rien, ses petites manies (Manies).
##
## Le corps debout est posé par spirit_animator.gd, la tête de la flaque par
## TeteFlaque ; les deux lisent ici.

signal changee(nom: StringName)

const YEUX := ["large", "haut", "bas", "courbe", "pente", "rond"]
## Au repos : deux grands ovales tranquilles.
const OEIL := {"large": 0.72, "haut": 0.64, "bas": 0.62, "courbe": 0.0, "pente": 0.0, "rond": 0.5}

## yeux : [gauche, droit], ce qui change d'un œil au repos (OEIL).
## corps : la pose debout, comme les clés de spirit_animator.gd (« Ear_ » : ses oreilles,
## z < 0 vers le dehors, x > 0 vers l'arrière).
## tete : la tête hors de la flaque [hauteur, largeur, penchée].
const HUMEURS := {
	&"calme": {"yeux": [{}, {}], "corps": {}, "tete": Vector3(0.85, 1.0, 0.0)},
	&"curieuse": {
		"yeux": [{"haut": 0.9, "bas": 0.75, "large": 0.86}, {"haut": 0.6, "bas": 0.5}],
		"corps": {"lean": -0.16, "Head": Vector3(0.1, 0, 0.42), "dresse": 1.0, "Ear_1_": Vector3(-0.35, 0, 0.18),
			"UpperArm_R": Vector3(0.95, 0, -0.25), "Forearm_R": Vector3(1.9, 0, 0),
			"UpperArm_L": Vector3(-0.2, 0, -0.15), "Forearm_L": Vector3(0.3, 0, 0),
			"Thigh_L": Vector3(0.25, 0, 0), "Shin_L": Vector3(-0.3, 0, 0)},
		"tete": Vector3(1.25, 0.9, 0.32)},
	&"peur": {
		"yeux": [{"haut": 0.9, "bas": 0.9, "large": 0.7, "rond": 0.5}, {"haut": 0.9, "bas": 0.9, "large": 0.7, "rond": 0.5}],
		"corps": {"lean": 0.16, "bas": -0.07, "Spine": Vector3(-0.1, 0, 0), "Ear_1_": Vector3(1.0, 0, -0.75), "Ear_2_": Vector3(0.5, 0, 0),
			"UpperArm_": Vector3(1.2, 0, -0.2), "Forearm_": Vector3(2.1, 0, 0), "Hand_": Vector3(0.3, 0, 0),
			"Thigh_": Vector3(0.5, 0, -0.08), "Shin_": Vector3(-0.9, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
		"tete": Vector3(0.62, 1.12, 0.0)},
	&"contente": {
		"yeux": [{"large": 1.0, "courbe": 0.75, "haut": 0.22, "bas": 0.14, "rond": 0.4, "pente": 0.0}, {"large": 1.0, "courbe": 0.75, "haut": 0.22, "bas": 0.14, "rond": 0.4, "pente": 0.0}],
		"corps": {"lean": 0.06, "Head": Vector3(0.12, 0, 0.12), "dresse": 0.6, "Ear_1_": Vector3(0.1, 0, -0.12),
			"UpperArm_": Vector3(2.75, 0, 0.55), "Forearm_": Vector3(0.35, 0, 0),
			"Thigh_L": Vector3(0.9, 0, 0), "Shin_L": Vector3(-1.3, 0, 0),
			"Thigh_R": Vector3(-0.1, 0, 0), "Shin_R": Vector3(-0.35, 0, 0)},
		"tete": Vector3(1.2, 0.94, 0.0)},
	&"triste": {
		"yeux": [{"large": 0.95, "haut": 0.36, "bas": 0.34, "pente": -0.5, "rond": 0.6}, {"large": 0.95, "haut": 0.36, "bas": 0.34, "pente": -0.5, "rond": 0.6}],
		"corps": {"lean": -0.12, "bas": -0.03, "Spine": Vector3(-0.1, 0, 0), "Head": Vector3(-0.1, 0.12, 0.22), "Ear_1_": Vector3(0.35, 0, -1.0), "Ear_2_": Vector3(0, 0, -0.75),
			"UpperArm_": Vector3(0.35, 0, -0.02), "Forearm_": Vector3(0.05, 0, 0),
			"Thigh_": Vector3(0.15, 0, 0), "Shin_": Vector3(-0.25, 0, 0)},
		"tete": Vector3(0.74, 1.08, -0.12)},
	&"fiere": {
		"yeux": [{"large": 0.92, "haut": 0.12, "bas": 0.46, "pente": -0.15, "rond": 0.5}, {"large": 0.92, "haut": 0.12, "bas": 0.46, "pente": -0.15, "rond": 0.5}],
		"corps": {"lean": 0.12, "Spine": Vector3(0.12, 0, 0), "Head": Vector3(0.22, 0.2, -0.1), "dresse": 0.8, "Ear_1_": Vector3(0.3, 0, 0.12),
			"UpperArm_": Vector3(-0.25, 0, 0.75), "Forearm_": Vector3(0.9, 0, -1.3), "Hand_": Vector3(0.2, 0, 0),
			"Thigh_L": Vector3(0.2, 0, 0), "Shin_L": Vector3(-0.1, 0, 0)},
		"tete": Vector3(1.2, 1.06, 0.0)},
}

## Ses mimiques (25/12), en plus des humeurs : les cinématiques les demandent, le jeu
## jamais, sauf « ebroue ». `montrer` les prend de la même façon.
const MIMIQUES := {
	# Elle s'ébroue : les yeux serrés, tout le corps qui tourne et retourne.
	&"ebroue": {
		"yeux": [{"haut": 0.1, "bas": 0.12, "large": 0.85, "courbe": 0.2, "pente": 0.12}, {"haut": 0.1, "bas": 0.12, "large": 0.85, "courbe": 0.2, "pente": 0.12}],
		"corps": {"lean": -0.2, "bas": -0.05, "Head": Vector3(-0.15, 0, 0), "Ear_1_": Vector3(0.1, 0, -0.5),
			"UpperArm_": Vector3(0.25, 0, 0.75), "Forearm_": Vector3(0.5, 0, 0),
			"Thigh_": Vector3(0.4, 0, 0.1), "Shin_": Vector3(-0.75, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
		"tete": Vector3(1.0, 1.05, 0.0)},
	# Elle sursaute (aussi en jeu, au tonnerre) : tout ronds, et la tête qui jaillit.
	&"sursaut": {
		"yeux": [{"haut": 1.0, "bas": 0.95, "large": 0.82, "rond": 0.5, "pente": 0.0}, {"haut": 1.0, "bas": 0.95, "large": 0.82, "rond": 0.5, "pente": 0.0}],
		"corps": {"lean": 0.2, "bas": 0.05, "Head": Vector3(0.12, 0, 0), "dresse": 1.0, "Ear_1_": Vector3(-0.1, 0, 0.3), "Ear_2_": Vector3(-0.1, 0, 0.1),
			"UpperArm_": Vector3(0.9, 0, 0.9), "Forearm_": Vector3(1.1, 0, 0), "Hand_": Vector3(-0.7, 0, 0),
			"Thigh_": Vector3(0.2, 0, 0.12), "Shin_": Vector3(-0.35, 0, 0)},
		"tete": Vector3(1.42, 0.84, 0.0)},
	# Éblouie : les paupières serrées, tassée.
	&"eblouie": {
		"yeux": [{"haut": 0.07, "bas": 0.09, "large": 0.8, "courbe": -0.12, "pente": -0.32}, {"haut": 0.07, "bas": 0.09, "large": 0.8, "courbe": -0.12, "pente": -0.32}],
		"corps": {"lean": 0.22, "bas": -0.06, "Head": Vector3(-0.3, 0.2, 0), "Ear_1_": Vector3(0.9, 0, -0.85), "Ear_2_": Vector3(0.4, 0, 0),
			"UpperArm_": Vector3(1.35, 0, 0.25), "Forearm_": Vector3(2.0, 0, 0), "Hand_": Vector3(0.4, 0, 0),
			"Thigh_": Vector3(0.45, 0, 0), "Shin_": Vector3(-0.8, 0, 0)},
		"tete": Vector3(0.5, 1.2, 0.16)},
	# Elle rouvre un œil, l'autre encore serré.
	&"un_oeil": {
		"yeux": [{"haut": 0.07, "bas": 0.09, "large": 0.8, "courbe": -0.12, "pente": -0.32}, {"haut": 0.62, "bas": 0.5, "large": 0.8}],
		"corps": {"lean": 0.14, "bas": -0.04, "Head": Vector3(-0.1, 0, 0.18), "dresse": 1.0, "Ear_1_L": Vector3(0.9, 0, 0.8), "Ear_1_R": Vector3(-0.2, 0, 0.1),
			"UpperArm_L": Vector3(1.35, 0, -0.25), "Forearm_L": Vector3(2.0, 0, 0),
			"UpperArm_R": Vector3(0.9, 0, 0.2), "Forearm_R": Vector3(1.5, 0, 0),
			"Thigh_": Vector3(0.35, 0, 0), "Shin_": Vector3(-0.6, 0, 0)},
		"tete": Vector3(0.78, 1.1, 0.24)},
	# Attendrie : les yeux fermés, la tête posée contre ce qu'elle serre.
	&"tendre": {
		"yeux": [{"large": 1.0, "courbe": 0.55, "haut": 0.13, "bas": 0.1, "rond": 0.4, "pente": -0.08}, {"large": 1.0, "courbe": 0.55, "haut": 0.13, "bas": 0.1, "rond": 0.4, "pente": -0.08}],
		"corps": {},
		"tete": Vector3(1.05, 1.0, 0.42)},
	# Tendue de tout son corps vers ce qu'elle voudrait toucher.
	&"elan": {
		"yeux": [{"large": 0.85, "haut": 0.8, "bas": 0.6, "pente": -0.12}, {"large": 0.85, "haut": 0.8, "bas": 0.6, "pente": -0.12}],
		"corps": {"lean": -0.22, "Head": Vector3(0.2, 0, 0), "dresse": 1.0, "Ear_1_": Vector3(-0.3, 0, 0),
			"UpperArm_": Vector3(1.9, 0, 0.05), "Forearm_": Vector3(0.15, 0, 0), "Hand_": Vector3(-0.4, 0, 0),
			"Foot_": Vector3(-0.35, 0, 0)},
		"tete": Vector3(1.4, 0.88, 0.0)},
}

## Combien de temps durent celles qui passent (s).
const DUREE_TRISTE := 4.5
const DUREE_PEUR := 2.2         # après la brûlure
const DUREE_BORD := 4.0         # au bord d'une lumière qui ne bouge pas : elle s'y fait
const MIN_HUMEUR := 0.6         # pas de grimace qui clignote
const CADENCE_SAUTS := 6.5      # contente : ses petits bonds (rad/s)
const DUREE_EBROUE := 0.85      # elle s'ébroue (s)
const FORTE_BRULURE := 0.3      # l'encre perdue à partir de laquelle elle s'ébroue
const ATTENTE_EBROUE := 0.45    # à l'abri depuis (s) ; passé 5 s, elle n'y pense plus
const DUREE_NON := 0.75         # elle fait non de la tête (s) : deux allers-retours
## Où commence « juste à côté », en rayons de flaque.
const RAYONS_BORD := 2.1
const DIRECTIONS := 6
## De combien elle se détourne de nous, au plus (rad) : on voit toujours un œil.
const DE_FACE := 1.3
const DE_FACE_DEBOUT := 0.5      # la capuche cache ses yeux de profil

var ombre: ShadowController
var manies := Manies.new()
var nom: StringName = &"calme"
## Direction où elle regarde (monde, normalisée).
var vers := Vector3.FORWARD
## Les paupières : 0 fermées, 1 ouvertes (un clignement passe d'une humeur à l'autre).
var ouvert := 1.0
## La forme de sa tête hors de la flaque, lissée.
var tete := Vector3(0.85, 1.0, 0.0)
## Attendrie, de quel côté elle penche la tête (1 : à sa droite, -1 : à sa gauche).
var sens := 1.0

var _demandee: StringName = &""
var _demande := 0.0
var _demande_vers := Vector3.INF
var _dos := false
var _triste := 0.0
var _peur := 0.0
var _bord := 0.0
var _depuis := 0.0
var _vie := 0.0
var _morte := false
var _lueurs := PackedFloat32Array()
var _tour := 0
var _mesure := 0.0
var _au_bord := false
var _non := 0.0
var _ebroue := 0.0
var _perdue := 0.0              # l'encre perdue dans la lumière d'où elle sort
var _abri := 0.0
var _gouttes := GouttesEncre.new()
var _prochaine_goutte := 0.0
var _brulure := Vector3.INF
var _clin := 0.0
var _prochain_clin := 2.0
var _coup_d_oeil := 0.0
var _ecart := 0.0
var _hausse := 0.0
var _yeux: Array[PackedFloat32Array] = []
var _miroir := {}


func _init() -> void:
	name = &"Humeur"
	_lueurs.resize(DIRECTIONS)
	for i in 2:
		_yeux.append(PackedFloat32Array(OEIL.values()))
	# Contente, elle saute d'un pied sur l'autre.
	for os: String in HUMEURS[&"contente"]["corps"]:
		var autre := os
		if os.ends_with("_L"):
			autre = os.trim_suffix("L") + "R"
		elif os.ends_with("_R"):
			autre = os.trim_suffix("R") + "L"
		_miroir[autre] = HUMEURS[&"contente"]["corps"][os]
	_miroir["Head"] = Vector3(0.12, 0, -0.12)


func _ready() -> void:
	manies.ombre = ombre
	add_child(manies)
	add_child(_gouttes)
	# Une ombre étirée jusqu'au bout, c'est un effort ; un refus, une petite peine.
	ombre.etirement_fini.connect(func(passe: bool):
		if passe:
			montrer(&"fiere", 2.4))
	ombre.etirement_refuse.connect(func(): montrer(&"triste", 1.3))
	ombre.transform_refused.connect(func(_raison: String): montrer(&"peur", 1.3))
	# Une touche grisée : elle nous regarde et fait non.
	ombre.action_refusee.connect(func(_quoi: Interactable):
		montrer(&"triste", 1.2)
		if _non <= 0.0:
			_non = DUREE_NON)


## Une pièce lui fait ressentir `quoi` pendant `duree` secondes ; elle regarde
## `cible` (rien : elle nous regarde), et peut alors nous tourner le dos (`de_dos`).
func montrer(quoi: StringName, duree := 3.0, cible := Vector3.INF, de_dos := false) -> void:
	_demandee = quoi
	_demande = duree
	_demande_vers = cible
	_dos = de_dos


## Un grand bruit (ShadowController.sursauter) : les yeux ronds, puis un peu peur.
func sursauter(force: float) -> void:
	if force < 1.0:
		_clin = 0.3
		return
	montrer(&"sursaut", 0.7)
	_peur = 2.0


## Ce qu'elle regarde bouge.
func viser(cible: Vector3) -> void:
	_demande_vers = cible


## L'humeur ou la mimique du moment.
func _forme() -> Dictionary:
	if Manies.FORMES.has(nom):
		return manies.forme()
	return MIMIQUES[nom] if MIMIQUES.has(nom) else HUMEURS[nom]


# --- Ce qu'elle ressent -------------------------------------------------------------

func _process(delta: float) -> void:
	_vie += delta
	_depuis += delta
	if not ombre.reflechit:      # ce qu'elle ressent l'attend, après la bulle
		_demande = maxf(_demande - delta, 0.0)
	_triste = maxf(_triste - delta, 0.0)
	_non = maxf(_non - delta, 0.0)
	_peur = maxf(_peur - delta, 0.0)
	_bord = maxf(_bord - delta, 0.0)
	if _morte and not ombre.is_dead:
		_triste = DUREE_TRISTE
		_demande = 0.0
		_peur = 0.0
	_morte = ombre.is_dead
	if ombre.is_lit:
		_peur = DUREE_PEUR
		_brulure = ombre.global_position
	_s_ebrouer(delta)
	_guetter_la_lumiere(delta)
	var voulue := _voulue()
	manies.suivre(delta, voulue == &"calme")
	if voulue == &"calme":
		voulue = manies.nom()
	# Une pièce qui demande est servie tout de suite ; une manie s'arrête de même.
	if voulue != nom and (_depuis > MIN_HUMEUR or voulue == &"peur" or voulue == &"ebroue" or Manies.FORMES.has(nom) or (_demande > 0.0 and voulue == _demandee)):
		nom = voulue
		_depuis = 0.0
		_coup_d_oeil = 0.0
		_clin = maxf(_clin, 0.16)
		changee.emit(nom)
	_former(delta)
	_regarder(delta)


func _voulue() -> StringName:
	if ombre.is_dead:
		return &"calme"
	if ombre.is_lit:
		return &"peur"
	if _demande > 0.0:
		return _demandee
	if _triste > 0.0:
		return &"triste"
	if _ebroue > 0.0:
		return &"ebroue"
	if _peur > 0.0 or _bord > 0.0:
		return &"peur"
	if objet() != null:
		return &"curieuse"
	return &"calme"


## Sortie d'une forte brûlure et arrêtée à l'abri, elle s'ébroue. Le premier pas
## l'interrompt, et elle n'y revient pas.
func _s_ebrouer(delta: float) -> void:
	if ombre.is_dead or ombre.en_scene():
		_perdue = 0.0
		_ebroue = 0.0
		return
	if ombre.is_lit:
		_perdue = maxf(_perdue, 1.0 - ombre.ink)
		_abri = 0.0
		_ebroue = 0.0
		return
	_abri += delta
	var arretee := Vector2(ombre.velocity.x, ombre.velocity.z).length() < 0.1 and ombre.is_on_floor()
	if _ebroue > 0.0:
		_ebroue = maxf(_ebroue - delta, 0.0) if arretee else 0.0
		_prochaine_goutte -= delta
		if _prochaine_goutte <= 0.0 and _ebroue > 0.25:
			_prochaine_goutte = 0.045
			_gouttes.echelle = ombre.echelle
			_gouttes.sol = ombre.global_position.y
			var d := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
			_gouttes.lancer(_tete() + d * 0.12 * ombre.echelle, (d * randf_range(1.0, 1.9) + Vector3.UP * randf_range(0.9, 1.9)) * ombre.echelle)
		if _ebroue <= 0.0:
			_peur = 0.0      # c'est passé
	elif _perdue > FORTE_BRULURE and arretee and _abri > ATTENTE_EBROUE \
			and (ombre.form == ShadowController.Form.HUMAN or ombre.tete_levee()):
		_perdue = 0.0
		_ebroue = DUREE_EBROUE
	if _abri > 5.0:
		_perdue = 0.0


## L'objet utile à portée (celui que le jeu propose de toucher).
func objet() -> Interactable:
	if ombre.held != null:
		return null
	if is_instance_valid(ombre.focus_activate):
		return ombre.focus_activate
	return ombre.focus_move if is_instance_valid(ombre.focus_move) else null


## Une mesure de lumière tous les dixièmes de seconde, tour à tour autour d'elle :
## la même que celle du jeu, un peu plus loin que la flaque.
func _guetter_la_lumiere(delta: float) -> void:
	_mesure -= delta
	if _mesure > 0.0 or ombre.is_dead or ombre.possessed != null or not ombre.is_inside_tree():
		return
	_mesure = 0.1
	_tour = (_tour + 1) % DIRECTIONS
	var ici := ombre.global_position + Vector3.UP * 0.1 * ombre.echelle
	var la := ici + Vector3.FORWARD.rotated(Vector3.UP, TAU * _tour / DIRECTIONS) \
			* ShadowController.FLAT_RADIUS * ombre.echelle * RAYONS_BORD
	# Pas la lumière de la pièce d'à côté.
	var rayon := PhysicsRayQueryParameters3D.create(ici, la, 1, [ombre.get_rid()])
	var cache := not ombre.get_world_3d().direct_space_state.intersect_ray(rayon).is_empty()
	_lueurs[_tour] = 0.0 if cache else (ombre.get_node(^"LightSensor") as LightSensor).measure_at(
			Vector3(la.x, ombre.global_position.y, la.z))
	var bord := false
	for v in _lueurs:
		bord = bord or v > ombre.seuil_brulure
	if bord and not _au_bord:
		_bord = DUREE_BORD
	elif not bord:
		_bord = 0.0
	_au_bord = bord


## D'où vient la lumière qui l'inquiète.
func _vers_la_lueur() -> Vector3:
	var d := Vector3.ZERO
	for i in DIRECTIONS:
		if _lueurs[i] > ombre.seuil_brulure:
			d += Vector3.FORWARD.rotated(Vector3.UP, TAU * i / DIRECTIONS)
	if d.length_squared() < 0.01 and _brulure.is_finite():
		d = _brulure - ombre.global_position
		d.y = 0.0
	return d.normalized() if d.length_squared() > 1e-4 else Vector3.ZERO


# --- Où elle regarde ----------------------------------------------------------------

func _regarder(delta: float) -> void:
	_coup_d_oeil -= delta
	var nouveau := _coup_d_oeil <= 0.0
	var cible := Vector3.INF
	if Manies.FORMES.has(nom) and manies.regard() != Vector3.ZERO:
		vers = manies.regard()
		return
	if _demande > 0.0 and nom == _demandee and _demande_vers.is_finite():
		cible = _demande_vers
	elif nom == &"curieuse":
		# L'objet, puis nous : « tu as vu ? »
		if nouveau:
			_ecart = 0.0 if _ecart > 0.0 else 1.0
			_coup_d_oeil = 2.4 if _ecart > 0.0 else 0.9
		var quoi := objet()
		if _ecart > 0.0 and quoi:
			cible = quoi.global_position
	elif nom == &"peur":
		var d := _vers_la_lueur()
		var cam_peur := get_viewport().get_camera_3d()
		if d != Vector3.ZERO and cam_peur:
			# Vers la lumière, mais on voit encore ses yeux.
			var nous := (cam_peur.global_position - ombre.global_position) * Vector3(1, 0, 1)
			vers = _de_face(d + nous.normalized() * 0.75)
			return
	elif nouveau:
		# Autour d'elle, et souvent vers nous.
		_coup_d_oeil = randf_range(1.3, 3.2)
		_ecart = 0.0 if randf() < 0.45 or not (nom == &"calme" or nom == &"assise") else randf_range(-1.3, 1.3)
		_hausse = 0.0 if _ecart == 0.0 else randf_range(-0.2, 0.3)
	if cible.is_finite():
		vers = (cible - _tete()).normalized() if _dos and nom == _demandee else _de_face(cible - _tete())
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := (cam.global_position - _tete()).normalized()
	if nom == &"calme" or nom == &"assise":
		d = (d.rotated(Vector3.UP, _ecart) + Vector3.UP * _hausse).normalized()
	elif nom == &"triste":
		d = (d.rotated(Vector3.UP, 0.15) * Vector3(1, 0, 1) - Vector3.UP * 0.3).normalized()
	vers = d


## Vers `d`, mais sans jamais nous tourner tout à fait le dos.
func _de_face(d: Vector3) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var plat := Vector3(d.x, 0.0, d.z)
	if cam == null or plat.length_squared() < 1e-6:
		return d.normalized()
	var nous := (cam.global_position - _tete()) * Vector3(1, 0, 1)
	var ecart := nous.signed_angle_to(plat, Vector3.UP)
	var plus := lerpf(DE_FACE, DE_FACE_DEBOUT, ombre.morph)
	plat = plat.rotated(Vector3.UP, clampf(ecart, -plus, plus) - ecart)
	return Vector3(plat.x, d.y, plat.z).normalized()


func _tete() -> Vector3:
	return ombre.global_position + Vector3.UP * ombre.echelle * lerpf(0.3, 1.2, ombre.morph)


## Vers où son corps est tourné, debout à l'arrêt : là où elle regarde, sauf quand une
## manie l'installe.
func cap() -> float:
	return manies.cap() if Manies.FORMES.has(nom) else lacet()


## Le lacet (repère du monde) et le tangage de son regard.
func lacet() -> float:
	return atan2(-vers.x, -vers.z)


func tangage() -> float:
	return asin(clampf(vers.y, -1.0, 1.0))


## De combien sa tête est tournée pour dire non (rad), en plus de son regard.
func non() -> float:
	var reste := _non / DUREE_NON
	return 0.6 * sin((1.0 - reste) * 2.0 * TAU) * minf(reste * 2.0, 1.0)


## De combien elle tourne quand elle s'ébroue (rad), de la tête puis du corps.
func ebrouement(retard := 0.0) -> float:
	if _ebroue <= 0.0:
		return 0.0
	var t := DUREE_EBROUE - _ebroue
	return sin((t - retard) * 40.0) * smoothstep(0.0, 0.12, t) * smoothstep(0.0, 0.3, _ebroue)


# --- Ce que ça fait à son visage et à son corps -------------------------------------

func _former(delta: float) -> void:
	var k := 1.0 - exp(-16.0 * delta)
	var h := _forme()
	for i in 2:
		var o: Dictionary = h["yeux"][i]
		for j in YEUX.size():
			_yeux[i][j] = lerpf(_yeux[i][j], o.get(YEUX[j], OEIL[YEUX[j]]), k)
	var forme: Vector3 = h["tete"]
	if nom == &"tendre":
		forme.z *= sens
	tete = tete.lerp(forme, 1.0 - exp(-9.0 * delta))
	_prochain_clin -= delta
	if _prochain_clin <= 0.0:
		_clin = 0.14
		_prochain_clin = randf_range(2.0, 5.5) * (0.5 if nom == &"peur" else 1.0)
	_clin = maxf(_clin - delta, 0.0)
	ouvert = 1.0 - sin(clampf(_clin / 0.15, 0.0, 1.0) * PI) * 0.92


## Donne aux deux yeux la forme du moment (`plus` : la flaque les a plus ouverts).
func regler(yeux: Array, plus := 1.0) -> void:
	for i in mini(yeux.size(), 2):
		var mat := yeux[i] as ShaderMaterial
		for j in YEUX.size():
			mat.set_shader_parameter(YEUX[j], _yeux[i][j] * (plus if YEUX[j] == "haut" or YEUX[j] == "bas" else 1.0))


## La pose debout de l'instant.
func corps() -> Dictionary:
	if Manies.FORMES.has(nom):
		return manies.corps()
	if nom == &"contente" and _bond_impair():
		return _miroir
	return _forme()["corps"]


## Ses petits bonds, contente : 0 au sol, 1 en haut.
func bond() -> float:
	return absf(sin(_vie * CADENCE_SAUTS)) if nom == &"contente" else 0.0


func _bond_impair() -> bool:
	return floori(_vie * CADENCE_SAUTS / PI) % 2 == 1


## Elle tremble : un écart qui va très vite, de -1 à 1.
func tremblement() -> float:
	return sin(_vie * 57.0) * (0.6 + 0.4 * sin(_vie * 7.0)) if nom == &"peur" or nom == &"eblouie" else 0.0


## Son souffle : lent et lourd quand elle est triste, gonflé quand elle est fière.
func souffle() -> float:
	match nom:
		&"triste": return sin(_vie * 1.3)
		&"fiere": return sin(_vie * 1.8)
		&"peur", &"sursaut", &"eblouie": return sin(_vie * 6.0)
	return sin(_vie * 2.2)


# --- Un œil -------------------------------------------------------------------------

## Donne à `m` l'œil qui change de forme : `demi` sa demi-largeur, `avance` devant la
## peau (vers -Z), `cote` -1 à gauche, 1 à droite. Rend sa matière, pour `regler`.
static func oeil(m: MeshInstance3D, demi: float, avance: float, cote: float) -> ShaderMaterial:
	var grille := PlaneMesh.new()
	grille.orientation = PlaneMesh.FACE_Z
	grille.size = Vector2.ONE * demi * 2.0
	grille.subdivide_width = 18
	grille.subdivide_depth = 0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/oeil.gdshader")
	mat.set_shader_parameter(&"demi", demi)
	mat.set_shader_parameter(&"avance", avance)
	mat.set_shader_parameter(&"cote", cote)
	m.mesh = grille
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat
