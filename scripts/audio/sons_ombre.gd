class_name SonsOmbre
extends Node
## Sons de l'ombre (créé par ShadowController) : déplacement, saut,
## atterrissage, transformation et brûlure dans la lumière. Fichiers dans
## assets/audio/effets/ (voir scripts/audio/son.gd), un nom sans fichier ne
## joue rien.
##
##   glisse_flaque          boucle, la flaque qui coule (volume = vitesse)
##   pas                    un pied de l'esprit se pose (variantes _1 … _8)
##   saut_flaque / saut_humain                décollage
##   atterrissage_flaque / atterrissage_humain (volume = hauteur de chute)
##   transformation_monte   flaque -> humanoïde (l'encre se redresse)
##   transformation_retombe humanoïde -> flaque
##   etirer                 boucle, la main avance (volume = sa vitesse)
##   refus                  transformation ou étirement impossible
##   brulure                boucle, dans la lumière (volume = brûlure)
##   disparition            l'ombre est dissoute par la lumière

@export var volume_glisse := -12.0
@export var volume_pas := -10.0
@export var volume_brulure := -2.0
@export var volume_etirer := -8.0

var _ombre: ShadowController
var _glisse: AudioStreamPlayer3D
var _brulure: AudioStreamPlayer3D
var _niveau_glisse := 0.0
var _niveau_brulure := 0.0
var _etirer: BoucleSon
var _main := Vector3.INF
var _depart_main := Vector3.ZERO


func _ready() -> void:
	_ombre = get_parent() as ShadowController
	if _ombre == null:
		return
	_ombre.jumped.connect(_sur_saut)
	_ombre.landed.connect(_sur_atterrissage)
	_ombre.morph_started.connect(_sur_transformation)
	_ombre.transform_refused.connect(func(_r): _jouer(&"refus", -6.0))
	_ombre.etirement_refuse.connect(func(): _jouer(&"refus", -6.0))
	_ombre.action_refusee.connect(func(_quoi): _jouer(&"refus", -6.0))
	_ombre.died.connect(func(): _jouer(&"disparition", -2.0))
	var esprit := _ombre.get_node_or_null("Spirit")
	if esprit and esprit.has_signal(&"pas_pose"):
		esprit.connect(&"pas_pose", _sur_pas)
	_glisse = _lecteur_boucle(&"glisse_flaque")
	_brulure = _lecteur_boucle(&"brulure")
	_etirer = BoucleSon.creer("effets/etirer", self, volume_etirer)
	var oreille := Oreille.new()
	oreille.name = "Oreille"
	oreille.ombre = _ombre
	add_child(oreille)


func _lecteur_boucle(nom: StringName) -> AudioStreamPlayer3D:
	var r := Son.boucle_effet(nom)
	if r[0] == null:
		return null
	var l := AudioStreamPlayer3D.new()
	l.name = String(nom)
	l.stream = r[0]
	var reglage: Dictionary = r[1]
	l.set_meta(&"gain", float(reglage.get("gain", 0.0)))
	var boucle: Array = reglage.get("boucle", [0.0, (r[0] as AudioStream).get_length()])
	l.set_meta(&"boucle", boucle)
	l.bus = Son.BUS_EFFETS
	l.unit_size = 3.0
	# Le plafond monte avec le gain : sinon un fichier très faible reste inaudible.
	l.max_db = maxf(0.0, float(l.get_meta(&"gain")))
	l.volume_db = -80.0
	add_child(l)
	return l


func _process(delta: float) -> void:
	if _ombre == null:
		return
	var v := _ombre.velocity
	var vitesse := Vector2(v.x, v.z).length()
	var cible_glisse := 0.0
	if _ombre.form == ShadowController.Form.FLAT and _ombre.is_on_floor() and not _ombre.is_dead:
		cible_glisse = clampf(vitesse / maxf(_ombre.flat_speed, 0.001), 0.0, 1.0)
	_niveau_glisse = move_toward(_niveau_glisse, cible_glisse, delta * 4.0)
	_regler(_glisse, _niveau_glisse, volume_glisse, lerpf(0.85, 1.1, _niveau_glisse))

	var cible_brulure := 0.0
	if _ombre.is_lit and not _ombre.is_dead:
		cible_brulure = clampf(0.4 + 0.6 * _ombre.burn, 0.0, 1.0)
	# Monte vite (on sent tout de suite le danger), retombe plus doucement.
	_niveau_brulure = move_toward(_niveau_brulure, cible_brulure,
			delta * (6.0 if cible_brulure > _niveau_brulure else 2.0))
	_regler(_brulure, _niveau_brulure, volume_brulure, lerpf(0.9, 1.25, 1.0 - _ombre.ink))
	_suivre_la_main(delta)
	# Ce nœud n'a pas de place dans la pièce : les boucles suivent l'ombre à la main.
	for l in [_glisse, _brulure, _etirer]:
		if l:
			l.global_position = _ombre.global_position


## On l'entend quand la main bouge, de plus en plus tendue à mesure qu'elle s'éloigne.
func _suivre_la_main(delta: float) -> void:
	var main := _ombre.main_etiree()
	_etirer.cible = 0.0
	if main == Vector3.INF:
		_main = Vector3.INF
		return
	if _main == Vector3.INF:
		_depart_main = main
	else:
		_etirer.cible = clampf(main.distance_to(_main) / maxf(_ombre.vitesse_tension * delta, 1e-5), 0.0, 1.0)
	_main = main
	_etirer.pitch_scale = 0.9 + 0.1 * minf(main.distance_to(_depart_main), 3.0)


## Boucle jouée seulement quand on l'entend (pas de lecteur qui tourne à vide).
func _regler(l: AudioStreamPlayer3D, niveau: float, volume: float, hauteur: float) -> void:
	if l == null:
		return
	if niveau <= 0.01:
		if l.playing:
			l.stop()
		return
	var boucle: Array = l.get_meta(&"boucle")
	if not l.playing:
		# Repart d'un endroit au hasard : pas deux glissades identiques.
		l.play(randf_range(boucle[0], maxf(boucle[0], boucle[1] - 1.0)))
	elif l.get_playback_position() >= boucle[1]:
		l.seek(boucle[0])
	l.volume_db = volume + float(l.get_meta(&"gain")) + linear_to_db(niveau)
	l.pitch_scale = hauteur


func _jouer(nom: StringName, volume := 0.0, variation := 0.06) -> void:
	# L'oreille est plus près que la caméra de la chambre, où ils ont été réglés.
	Son.jouer(nom, _ombre.global_position, volume - 3.0, variation)


func _humain() -> bool:
	return _ombre.form == ShadowController.Form.HUMAN


func _sur_saut() -> void:
	_jouer(&"saut_humain" if _humain() else &"saut_flaque", -6.0, 0.1)


func _sur_atterrissage(force: float) -> void:
	var nom := &"atterrissage_humain" if _humain() else &"atterrissage_flaque"
	_jouer(nom, -8.0 + linear_to_db(force), 0.1)


func _sur_transformation(forme: ShadowController.Form) -> void:
	var monte := forme == ShadowController.Form.HUMAN
	_jouer(&"transformation_monte" if monte else &"transformation_retombe", -8.0, 0.04)


func _sur_pas(allure: float) -> void:
	if _ombre.is_on_floor() and _humain():
		_jouer(&"pas", volume_pas + lerpf(-3.0, 2.0, allure), 0.12)
