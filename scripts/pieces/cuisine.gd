extends Piece
## Pièce 3 : la cuisine (rez-de-chaussée).
##
## Décor : `assets/levels/cuisine/cuisine.glb` (Blender, `tools/blender/cuisine.py`).
## On arrive du bas de l'escalier (Entree_Couloir).
##
## - Le frigo entrouvert barre la pièce d'une nappe de lumière ; il est pris
##   dans une colonne jusqu'au plafond, on ne passe pas par-dessus. Debout, à
##   l'abri de sa porte, on la pousse (déplacer, touche A) : elle se referme,
##   la lumière s'éteint.
## - Sous la hotte allumée, le deuxième morceau de soi (s'étirer) est piégé ;
##   on monte au plan de travail par la façade des meubles, et l'interrupteur
##   de la crédence éteint la hotte.
## - La porte du jardin laisse un jour en bas : la flaque glisse dessous. Les
##   éclairs, par sa vitre, balaient le sol devant elle.

@export_multiline var message_morceau := "Un morceau de toi revient.\nTu te souviens : à la lumière rasante, une ombre s'étire."
@export var invite_frigo := "Refermer le frigo"
## Moment où les mains touchent la porte, dans l'animation « pousser ».
@export var contact_poussee := 0.42
## Ouverture de la porte du frigo, en degrés (celle du décor Blender).
@export var ouverture_frigo := 75.0
## Jour sous la porte du jardin (collision remontée d'autant).
@export var jour_porte := 0.05

@export_group("Éclairs")
## Les éclairs par la vitre de la porte du jardin (mortels pendant l'éclat).
@export var eclairs_actifs := true
## Temps entre deux orages d'éclairs, en secondes.
@export var periode_eclair := 7.0
## Suite d'éclats (allumé, éteint, allumé...), en secondes.
@export var motif_eclair: PackedFloat32Array = [0.12, 0.1, 0.25]

var frigo_ferme := false
var _eclair: Light3D
var _t_eclair := 0.0
var _frigo: Light3D
var _charniere: Node3D
var _poussee: Interactable


func _preparer() -> void:
	var bouton := find_child("OBJ_Interrupteur_Hotte", true, false) as MeshInstance3D
	var hotte := find_child("LUM_Hotte", true, false) as Light3D
	if bouton and hotte:
		poser_interrupteur("Interrupteur_Hotte", [hotte], "la hotte", centre(bouton))
	poser_morceau("Goutte_Hotte", &"goutte_hotte", &"etirer", message_morceau, "Morceau_Hotte")
	_eclair = find_child("LUM_Eclair", true, false) as Light3D
	if _eclair:
		_eclair.visible = false
	degager_dessous(find_child("SET_Porte_Jardin", true, false) as MeshInstance3D, jour_porte)
	_preparer_frigo()


func _sortir() -> void:
	if _eclair:
		_eclair.visible = false


func _process(delta: float) -> void:
	if _eclair == null or not active:
		return
	if not eclairs_actifs:
		_eclair.visible = false
		return
	_t_eclair = fmod(_t_eclair + delta, periode_eclair)
	_eclair.visible = eclair_allume(_t_eclair)


## Vrai si, `t` secondes après le début d'un cycle, l'éclair est allumé.
func eclair_allume(t: float) -> bool:
	var debut := 0.0
	for i in motif_eclair.size():
		var fin := debut + motif_eclair[i]
		if t >= debut and t < fin:
			return i % 2 == 0
		debut = fin
	return false


# --- La porte du frigo ---------------------------------------------------------

func _preparer_frigo() -> void:
	_frigo = find_child("LUM_Frigo", true, false) as Light3D
	var porte := find_child("OBJ_Frigo_Porte", true, false) as Node3D
	var marque := find_child("Charniere_Frigo", true, false) as Node3D
	if porte == null or marque == null:
		return
	# La porte (et sa poignée) tourne autour de sa charnière.
	_charniere = Node3D.new()
	_charniere.name = "Charniere_Porte_Frigo"
	add_child(_charniere)
	_charniere.global_position = marque.global_position
	porte.reparent(_charniere)
	var poignee := find_child("OBJ_Frigo_Poignee", true, false) as Node3D
	if poignee:
		poignee.reparent(_charniere)
	# On pousse sa face extérieure, côté entrée (à l'abri de la lumière).
	_poussee = Interactable.new()
	_poussee.name = "Pousser_Frigo"
	_poussee.action = Interactable.Action.MOVE
	_poussee.prompt = invite_frigo
	_poussee.requires_human_form = true
	_poussee.prompt_height = 0.45
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.32
	forme.shape = sphere
	forme.position.y = 0.1
	_poussee.add_child(forme)
	add_child(_poussee)
	_poussee.global_position = point_poussee()
	_poussee.interacted.connect(_pousser_frigo)


## Où pousser la porte : devant le milieu de sa face extérieure (tournée
## vers l'entrée), au sol.
func point_poussee() -> Vector3:
	var c := centre(find_child("OBJ_Frigo_Porte", true, false) as MeshInstance3D)
	var o := deg_to_rad(ouverture_frigo)
	var dehors := Vector3(-sin(o), 0.0, cos(o))
	return Vector3(c.x, _charniere.global_position.y, c.z) + dehors * 0.12


func _pousser_frigo(qui: ShadowController = null) -> void:
	if frigo_ferme:
		return
	frigo_ferme = true
	_poussee.set_deferred(&"monitorable", false)
	var cible := centre(find_child("OBJ_Frigo_Porte", true, false) as MeshInstance3D)
	if qui and qui.play_action(&"pousser", cible) > 0.0:
		Son.jouer(&"elan", qui.global_position, -6.0)
		await get_tree().create_timer(contact_poussee, true, true).timeout
	var t := create_tween()
	t.tween_property(_charniere, "rotation:y", deg_to_rad(ouverture_frigo), 0.55) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_frigo_eteint)


func _frigo_eteint() -> void:
	if _frigo:
		_frigo.visible = false
	var interieur := find_child("SET_Frigo_Interieur", true, false) as Node3D
	if interieur:
		interieur.visible = false
