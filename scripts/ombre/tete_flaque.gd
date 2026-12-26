class_name TeteFlaque
extends Node3D
## La tête qui sort de la flaque quand elle s'arrête (25/12), créée par
## ShadowController. Elle dit quand la tête se lève et de combien ; ce qu'on voit est la
## créature elle-même, encore dans l'encre jusqu'au cou (Plongee, spirit_animator.gd).
## Dès qu'on bouge, elle se remet à plat.
##
## Ce n'est qu'une image : ni la lumière reçue ni les collisions ne changent, pour le
## jeu elle reste plate. Sous un meuble ou une porte, elle ne se lève pas.

## À l'échelle 1 (m) : sa tête, oreilles comprises.
const RAYON := 0.27
const HAUTEUR := 0.6
## Elle a les yeux plus ouverts que ne le disent les humeurs : ils se lisent de loin.
const PLUS_OUVERTS := 1.45
## Vue de loin, une tête de dessin animé : elle grossit pour qu'on lise ses yeux. Sa
## hauteur voulue à l'écran (part de l'image), et jusqu'où elle peut grossir.
const A_L_ECRAN := 0.055
const GROSSIE := 1.6
## Arrêtée depuis (s), elle lève la tête ; au premier pas, elle se couche en :
const ATTENTE := 0.35
const COUCHER := 0.09

var ombre: ShadowController
## 0 : à plat ; 1 : levée (elle dépasse un peu en se levant, comme un ressort).
var sortie := 0.0

var _elan := 0.0
var _arret := 0.0
var _avant := Vector3.INF
var _place := true
var _verif := 0.0
var _forme := CapsuleShape3D.new()
var _gros := 1.0
var _nom: StringName = &"calme"


func _init() -> void:
	name = &"TeteFlaque"
	visible = false


## Plus de tête du tout (elle est entrée dans un objet, elle s'est levée d'un coup).
func effacer() -> void:
	sortie = 0.0
	_arret = 0.0
	visible = false


## Appelé par l'ombre à chaque image.
func visuel(delta: float) -> void:
	var libre := ombre.peut_lever_la_tete()
	if ombre.global_position.distance_squared_to(_avant) > 1e-8 or not libre \
			or (not ombre.is_in_action() and Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.1):
		_arret = 0.0
	else:
		_arret += delta
	_avant = ombre.global_position
	if ombre.form == ShadowController.Form.HUMAN:
		effacer()       # elle se lève : le mouvement continue de là (Plongee)
		return
	if ombre.humeur.nom != _nom:
		_nom = ombre.humeur.nom
		if _nom == &"sursaut":
			_elan += 7.0      # elle jaillit
	_grossir(delta)
	_verif -= delta
	if _arret > ATTENTE * 0.5 and _verif <= 0.0:
		_verif = 0.15
		_place = _a_la_place()
	if _arret > ATTENTE and _place:
		# Timide ou effrayée, elle se lève doucement ; sinon, d'un bond.
		var doux: bool = ombre.humeur.nom == &"triste" or ombre.humeur.nom == &"peur"
		var pas := minf(delta, 1.0 / 30.0)
		_elan += ((1.0 - sortie) * (45.0 if doux else 170.0) - _elan * (13.0 if doux else 14.0)) * pas
		sortie = maxf(sortie + _elan * pas, 0.0)
	else:
		_elan = 0.0
		sortie = move_toward(sortie, 0.0, delta / COUCHER)
	visible = sortie > 0.01 and (ombre.get_node(^"Visual") as Node3D).visible


## De combien elle est grossie : la caméra, et l'encre qu'il lui reste.
func gros() -> float:
	return _gros * ombre.get_blob_scale()


## De combien grossir pour cette caméra ; un plan coupé change d'un coup.
func _grossir(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var loin := cam.global_position.distance_to(ombre.global_position)
	var a_l_ecran := HAUTEUR * ombre.echelle / maxf(2.0 * loin * tan(deg_to_rad(cam.fov) * 0.5), 0.001)
	var voulu := clampf(A_L_ECRAN / a_l_ecran, 1.0, GROSSIE)
	_gros = voulu if absf(voulu - _gros) > 0.25 or not visible else lerpf(_gros, voulu, 1.0 - exp(-4.0 * delta))


## Y a-t-il la place au-dessus d'elle ? (Ni meuble, ni porte, ni objet.)
func _a_la_place() -> bool:
	var e := ombre.echelle * gros()
	_forme.radius = RAYON * 0.85 * e
	_forme.height = maxf(HAUTEUR * 1.05 * e, _forme.radius * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forme
	q.transform = Transform3D(Basis.IDENTITY, ombre.global_position + Vector3.UP * (_forme.height * 0.5 + 0.06 * ombre.echelle))
	q.collision_mask = ombre.collision_mask | 1 | (1 << 6)
	q.exclude = [ombre.get_rid()]
	return ombre.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
