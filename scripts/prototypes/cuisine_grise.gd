extends PieceGrise
## Prototype gris de la cuisine refaite (refonte du 23/12) : des blocs, la
## vraie lumière du frigo et le nouveau « s'étirer » (maintenir et diriger).
## Rien n'est définitif sauf les cotes, prises de la carte de la maison
## (tools/plans/carte_maison.py, voir docs/refonte_maison.md).
##
## Parcours (refait le 23/12, après essai) :
##   1. un morceau de nous attend sur le buffet : debout dans le noir, on pousse
##      le petit banc, on monte, on saute. Il nous rend un bras assez long pour la poignée ;
##   2. le bras assez long, on ouvre le frigo : la lumière rasante allonge les
##      ombres. Celle du balai, un simple trait, mène sous la porte du placard :
##      elle déborde, se brûle, réfléchit (PenseeDessin), et l'on s'y étire ;
##   3. dans le placard, le seau. On ouvre de l'intérieur, on le pousse dehors,
##      près du trait du balai. De l'abri, étirée, la main le saisit par son ombre
##      et le tire en pleine lumière : son ombre file sous la porte de la cave.
##
## Les cotes sont dans le repère de la carte (x vers la droite, y vers la
## façade, en mètres) ; `_m` les passe dans celui de la pièce.

## Où mène la porte de la cave.
const MAISON := "res://scenes/prototypes/salon_refonte.tscn"
const ORIGINE := Vector2(6.4, 2.0)
const TAILLE := Vector2(4.6, 4.0)
const HAUTEUR := 2.5

const PORTE_CAVE := Vector2(5.3, 5.9)      # y du bas et du haut de l'ouverture
const LAMPE := Vector3(10.5, 3.7, 0.34)    # x, y, hauteur
const CHARNIERE := Vector2(10.33, 4.05)
const BATTANT := 0.68
## Le placard sous l'évier : x0, x1, façade ; et le bas de sa porte (le jour).
const PLACARD := Vector3(7.5, 8.3, 5.4)
const PLACARD_HAUT := 0.65
const BUFFET := [6.4, 6.86, 2.55, 3.65, 0.8]
const MORCEAU := Vector2(6.64, 3.07)
const BANC := Vector2(7.3, 4.3)
const BANC_TAILLE := Vector3(0.3, 0.4, 0.24)
## Le balai appuyé au plan de travail : sa brosse fait un petit abri, son manche
## un trait d'ombre jusque sous le placard, trop mince pour la flaque entière.
const BALAI := Vector2(9.1, 4.45)
const ABRI := Vector2(8.92, 4.54)
## Le seau de zinc, rangé dans le placard ; puis dehors, trop loin dans la lumière
## pour les mains : on ne l'atteint qu'étiré, par son ombre.
const SEAU := Vector2(7.95, 5.62)
const SEAU_DEHORS := Vector2(8.4, 5.1)
## Dehors, il ne glisse que droit vers la lumière, de tant (m) : tiré à fond, son
## ombre atteint la porte de la cave, et on ne peut pas le perdre. Plus loin
## (0,34), elle se détache du trait du balai : la main n'y passe plus.
const COURSE_SEAU := 0.28
const SEAU_RAYON := 0.11
const SEAU_HAUTEUR := 0.3

## Jour sous la porte de la cave (m). La flaque en fait 6 cm, étirée 8 mm.
@export var jour: float = 0.015
@export var angle_entrouvert: float = 35.0
@export var angle_ouvert: float = 110.0
@export var energie_frigo: float = 16.0

var frigo_ouvert := false
var reussi := false
var banc: CharacterBody3D
var seau: CharacterBody3D
var morceau: MorceauPose
var placard_ouvert := false
var lampe: OmniLight3D

var _battant: Node3D
var _corps_battant: StaticBody3D
var _poignee: Interactable
var _porte_placard: Node3D
var _corps_placard: StaticBody3D
var _loquet: Interactable
## Le frigo ouvert, on attend que l'ombre du seau atteigne la porte.
var _guette_but := false
var _attente_but := 0.0
## Ce qu'on pense de la poignée du frigo, puis de la porte de la cave.
var _pensee_frigo: PenseeAVenir
var _pensee_cave: PenseeAVenir
var _attente_cave := 0.0


func _init() -> void:
	origine = ORIGINE


func _preparer() -> void:
	_murs()
	_meubles()
	_frigo()
	_banc()
	_seau()
	_placard()
	_morceau()
	_sortie()
	_camera()
	ombre.poser_depart(Transform3D(Basis.IDENTITY, _m(8.85, 5.6, 0.92)))
	ombre.died.connect(_sur_mort)
	# L'idée du bras vient avec le morceau (_morceau).
	_pensee_frigo = PenseeAVenir.creer(ombre, &"poignee_haute", &"", func(): return not ombre.peut_etirer)
	add_child(_pensee_frigo)
	_pensee_cave = PenseeAVenir.creer(ombre, &"porte_eclairee", &"seau", func(): return _guette_but and not reussi)
	add_child(_pensee_cave)
	ombre.etirement_fini.connect(func(passe: bool):
		if passe:
			ombre.sonder_etirement = false)


func _entrer() -> void:
	ombre.peut_etirer = false
	ombre.sonder_etirement = false


# --- Le frigo ---------------------------------------------------------------------

func angle_battant() -> float:
	return -rad_to_deg(_battant.rotation.y)


func poser_angle(angle: float) -> void:
	_battant.rotation.y = -deg_to_rad(angle)


## Point à `r` m de la charnière, à l'angle `angle` du battant.
func _autour(angle: float, r: float) -> Vector3:
	var a := deg_to_rad(angle)
	return _m(CHARNIERE.x - r * sin(a), CHARNIERE.y - r * cos(a))


## Debout derrière la porte, on la tire en reculant : le battant fait écran
## tout du long. Puis un plan court : les ombres s'allongent, la nôtre aussi.
func _ouvrir_frigo(_o: ShadowController) -> void:
	if frigo_ouvert:
		return
	if not ombre.peut_etirer:
		# Le bras n'est pas assez long : il manque quelque chose de nous.
		ombre.geste_vers(_poignee.global_position)
		Son.jouer(&"refus", _poignee.global_position, -6.0)
		_pensee_frigo.buter()
		return
	frigo_ouvert = true
	_poignee.monitorable = false
	var contact := ombre.geste_vers(_poignee.global_position)
	ombre.bloquer_commandes(30.0)   # après le geste, qui fixe sa propre durée
	await get_tree().create_timer(contact).timeout
	Son.jouer(&"frigo", _poignee.global_position, -4.0, 0.04)
	_corps_battant.collision_layer = PHYS_OCCULTEUR
	var cin := Cinematique.new()
	cin.name = "CinematiqueFrigo"
	var cam := get_viewport().get_camera_3d()
	if cam:
		niveau.add_child(cin)
		cin.demarrer(cam)
		cin.plan(_m(7.1, 2.5, 1.0), _m(8.7, 3.7, 0.1), 1.0, 55.0)
		await get_tree().create_timer(1.0).timeout
	var depuis := ombre.global_position
	var t := create_tween()
	t.tween_method(func(x: float) -> void:
		var a := lerpf(angle_entrouvert, angle_ouvert, x)
		poser_angle(a)
		var arc := _autour(a + 22.0, 0.6)
		arc.y = depuis.y
		ombre.placer(depuis.lerp(arc, minf(x * 4.0, 1.0)), _poignee.global_position),
		0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	_corps_battant.collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
	if cam:
		await get_tree().create_timer(1.0).timeout
		cin.plan(_m(9.3, 4.35, 0.55) + Vector3(-0.15, 0, 0.2), func(): return ombre.global_position + Vector3.UP * 0.1, 1.0, 45.0)
		await get_tree().create_timer(1.0).timeout
	ombre.sonder_etirement = true
	if cam:
		if Monde.lire("cuisine/compris", false):
			await _montrer_le_geste(cin)
		else:
			Monde.noter("cuisine/compris", true)
			await _comprendre(cin)
		await cin.terminer(0.9)
	ombre.debloquer_commandes()
	_guette_but = true


## La première fois : elle déborde de l'ombre du balai et se brûle, elle
## réfléchit, puis s'y étire et revient. Le passage reste à faire par le joueur.
func _comprendre(cin: Cinematique) -> void:
	var mortelle := not ombre.invincible
	ombre.invincible = true
	ombre.set_form(ShadowController.Form.FLAT)
	# Elle essaie, entière, dans l'ombre du manche : elle déborde et se brûle.
	cin.plan(_m(8.85, 3.95, 0.75), _m(8.6, 4.85, 0.03), 1.0, 52.0)
	await _glisser(_m(9.3, 4.85), 0.6)
	await _glisser(_m(ABRI.x, ABRI.y), 0.7)
	for i in 2:
		await get_tree().create_timer(0.35).timeout
		await _glisser(_m(8.43, 4.87), 0.45)
		ombre.entamer(0.3)
		cin.secouer(0.005, 0.25)
		await get_tree().create_timer(0.12).timeout
		await _glisser(_m(ABRI.x, ABRI.y), 0.25, false)
	await get_tree().create_timer(0.5).timeout
	# Elle réfléchit.
	var bulle := PenseeDessin.new()
	bulle.name = "Pensee"
	add_child(bulle)
	await bulle.jouer(&"etirer", ombre)
	# Elle essaie autrement : étirée, elle tient dans le trait.
	cin.plan(_m(8.75, 3.75, 0.9), _m(8.52, 4.72, 0.02), 0.8, 52.0)
	await get_tree().create_timer(0.9).timeout
	if ombre.montrer_etirement(_m(8.11, 5.08)):
		await get_tree().create_timer(2.4).timeout
		ombre.lacher_etirement()
		while ombre.etiree:
			await get_tree().process_frame
	ombre.invincible = not mortelle
	# Et là où l'ombre du balai mène : sous la porte du placard.
	cin.plan(_m(7.95, 4.45, 0.55), _m(7.84, 5.4, 0.08), 1.1, 48.0)
	await get_tree().create_timer(1.7).timeout


## La flaque glisse seule jusqu'à `vers`, tournée de ce côté (ou à reculons).
func _glisser(vers: Vector3, duree: float, en_avant := true) -> void:
	var depuis := ombre.global_position
	vers.y = depuis.y
	var regard := vers if en_avant else depuis * 2.0 - vers
	var t := create_tween()
	t.tween_method(func(x: float) -> void:
		ombre.placer(depuis.lerp(vers, x), depuis.lerp(vers, x) + (regard - depuis)),
		0.0, 1.0, duree).set_trans(Tween.TRANS_SINE)
	await t.finished


## Les fois suivantes : l'ombre du balai, de sa brosse jusque sous le placard.
func _montrer_le_geste(cin: Cinematique) -> void:
	cin.plan(_m(8.5, 3.95, 0.8), _m(8.55, 4.95, 0.05), 1.0, 50.0)
	await get_tree().create_timer(1.3).timeout
	cin.plan(_m(7.95, 4.45, 0.55), _m(7.84, 5.4, 0.08), 1.4, 48.0)
	await get_tree().create_timer(2.2).timeout


# --- Le placard et le morceau -------------------------------------------------------

## Le loquet se pousse du dedans.
class Loquet extends Interactable:
	func can_interact(shadow: ShadowController) -> bool:
		return super(shadow) and shadow.global_position.z < global_position.z + 0.05


## La porte tourne vers la pièce et se rabat contre le meuble d'à côté : elle
## ne fait d'ombre à rien.
func _ouvrir_placard(_o: ShadowController) -> void:
	if placard_ouvert:
		return
	placard_ouvert = true
	_loquet.monitorable = false
	var contact := ombre.geste_vers(_loquet.global_position)
	ombre.bloquer_commandes(12.0)   # le geste seul rendrait la main plus tôt
	await get_tree().create_timer(contact).timeout
	Son.jouer(&"placard", _loquet.global_position, -6.0, 0.04)
	_corps_placard.collision_layer = PHYS_OCCULTEUR
	var t := create_tween()
	t.tween_property(_porte_placard, "rotation:y", deg_to_rad(176.0), 1.1).set_trans(Tween.TRANS_SINE)
	await t.finished
	await _pousser_le_seau()
	ombre.debloquer_commandes()


## La porte ouverte, on pousse le seau dehors : il glisse jusqu'à côté du trait
## d'ombre du balai. Désormais, c'est de là qu'il repart.
func _pousser_le_seau() -> void:
	var cin: Cinematique = null
	var cam := get_viewport().get_camera_3d()
	if cam:
		cin = Cinematique.new()
		cin.name = "CinematiqueSeau"
		niveau.add_child(cin)
		cin.demarrer(cam)
		cin.plan(_m(8.75, 3.75, 0.9), _m(8.35, 5.05, 0.05), 0.8, 50.0)
		await get_tree().create_timer(0.7).timeout
	var contact := ombre.geste_vers(seau.global_position + Vector3.UP * 0.15)
	ombre.bloquer_commandes(8.0)
	await get_tree().create_timer(contact).timeout
	var t := create_tween()
	t.tween_property(seau, "global_position", to_global(_m(SEAU_DEHORS.x, SEAU_DEHORS.y)), 0.9) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished
	retenir_depart(seau)
	_guider_le_seau()
	if cin:
		await get_tree().create_timer(1.0).timeout
		await cin.terminer(0.8)


func _guider_le_seau() -> void:
	var prise := seau.get_node("Prise") as Grabbable
	prise.origine = to_global(_m(SEAU_DEHORS.x, SEAU_DEHORS.y))
	prise.axe = global_basis * Vector3(0, 0, 1)
	prise.course = COURSE_SEAU


func _morceau() -> void:
	morceau = MorceauPose.new()
	morceau.name = "Morceau"
	morceau.id = &"etirer"
	morceau.capacite = &"etirer"
	morceau.pensee = &"bras"
	morceau.rayon = 0.05
	morceau.recupere.connect(func(_quoi: Morceau): ombre.peut_etirer = true)
	add_child(morceau)
	morceau.position = _m(MORCEAU.x, MORCEAU.y, BUFFET[4] + 0.002)


# --- Le but : l'ombre du seau sous la porte de la cave ---------------------------

func _physics_process(delta: float) -> void:
	if not _guette_but or ombre.is_in_action() or ombre.is_dead or ombre.etiree:
		return
	# Sorti du placard, on se brûle vers la porte de la cave, ou l'on ne sait qu'y faire.
	if placard_ouvert:
		_attente_cave += delta
		if _attente_cave > 25.0 or (ombre.is_lit and ombre.global_position.x + origine.x < 8.2):
			_pensee_cave.buter()
	_attente_but -= delta
	if _attente_but > 0.0:
		return
	_attente_but = 0.2
	if ombre_sous_la_porte():
		_guette_but = false
		_plan_but()


## L'ombre d'un objet couvre-t-elle le seuil, assez pour y passer étiré ?
func ombre_sous_la_porte() -> bool:
	var capteur := ombre.get_node("LightSensor") as LightSensor
	var suite := 0
	var y := PORTE_CAVE.x + 0.04
	while y < PORTE_CAVE.y - 0.04:
		suite = suite + 1 if capteur.dans_ombre_de(lampe, _m(6.47, y, 0.01)) else 0
		if suite >= 4:          # 12 cm
			return true
		y += 0.04
	return false


## L'œil s'ouvre sur la porte, dans l'ombre (voir cuisine_refonte.gd).
func _oeil_du_but(_oui: bool) -> void:
	pass


## On suit cette ombre, du seau jusqu'au jour sous la porte.
func _plan_but() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	ombre.bloquer_commandes(12.0)
	var cin := Cinematique.new()
	cin.name = "CinematiqueBut"
	niveau.add_child(cin)
	cin.demarrer(cam)
	var t := Vector2(seau.global_position.x + origine.x, origine.y - seau.global_position.z)
	cin.plan(_m(t.x - 0.2, t.y - 0.95, 0.75), _m(t.x - 0.45, t.y + 0.2, 0.05), 0.9, 50.0)
	await get_tree().create_timer(1.3).timeout
	_oeil_du_but(true)
	cin.plan(_m(8.1, 4.35, 0.8), _m(6.42, 5.45, 0.22), 1.9, 45.0)
	await get_tree().create_timer(3.0).timeout
	_oeil_du_but(false)
	await cin.terminer(0.9)
	ombre.debloquer_commandes()


# --- Fin, mort ----------------------------------------------------------------------

func _sur_mort() -> void:
	# Le seau resté n'importe où ne serait plus à portée.
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		remettre_les_objets(get_tree())


func _arrivee() -> void:
	if ombre.etiree:
		await ombre.etirement_fini
	reussi = true
	if niveau.monde_continu:
		niveau.passer(MAISON, &"Entree_Cuisine")


# --- Les blocs -----------------------------------------------------------------------

func _murs() -> void:
	var x0 := ORIGINE.x
	var x1 := x0 + TAILLE.x
	var y0 := ORIGINE.y
	var y1 := y0 + TAILLE.y
	var mur := Color(0.42, 0.44, 0.48)
	_bloc("Sol", x0 - 1.3, x1 + 0.1, y0 - 0.1, y1 + 0.1, -0.1, 0.0, Color(0.4, 0.38, 0.36))
	_bloc("Mur_Fond", x0 - 1.3, x1 + 0.1, y1, y1 + 0.12, 0.0, HAUTEUR, mur)
	_bloc("Mur_Droit", x1, x1 + 0.12, y0, y1, 0.0, HAUTEUR, mur)
	_bloc("Mur_Gauche", x0 - 0.12, x0, y0, PORTE_CAVE.x, 0.0, HAUTEUR, mur)
	_bloc("Mur_Gauche_Bout", x0 - 0.12, x0, PORTE_CAVE.y, y1, 0.0, HAUTEUR, mur)
	_bloc("Linteau", x0 - 0.12, x0, PORTE_CAVE.x, PORTE_CAVE.y, 2.0, HAUTEUR, mur)
	# Côté caméra : ils arrêtent la lumière et l'ombre, on ne les voit pas.
	_fantome(_bloc("Mur_Avant", x0, x1, y0 - 0.12, y0, 0.0, HAUTEUR, mur))
	_fantome(_bloc("Plafond", x0 - 1.3, x1, y0, y1, HAUTEUR, HAUTEUR + 0.1, mur))
	# Le palier de la cave, derrière la porte.
	_bloc("Palier_Fond", x0 - 1.12, x0 - 1.0, 5.15, y1, 0.0, HAUTEUR, mur)
	_bloc("Palier_Cote", x0 - 1.12, x0 - 0.12, 5.03, 5.15, 0.0, HAUTEUR, mur)
	# La porte de la cave et son jour trop fin.
	_bloc("Porte_Cave", x0 - 0.05, x0, PORTE_CAVE.x, PORTE_CAVE.y, jour, 2.0, Color(0.62, 0.5, 0.36))


func _meubles() -> void:
	var meuble := Color(0.3, 0.32, 0.36)
	_bloc("Plan_Travail", PLACARD.y, 11.0, 5.4, 6.0, 0.0, 0.9, meuble)
	_bloc("Placard_Dessus", PLACARD.x, PLACARD.y, 5.4, 6.0, PLACARD_HAUT + 0.01, 0.9, meuble)
	_bloc("Placard_Cote", PLACARD.x, PLACARD.x + 0.02, 5.4, 6.0, 0.0, PLACARD_HAUT + 0.01, meuble)
	_bloc("Buffet", BUFFET[0], BUFFET[1], BUFFET[2], BUFFET[3], 0.0, BUFFET[4], meuble)
	_bloc("Balai_Brosse", BALAI.x - 0.08, BALAI.x + 0.08, BALAI.y - 0.14, BALAI.y + 0.14, 0.0, 0.07, meuble)
	var manche := _boite("Balai_Manche", Vector3(0.024, 1.4, 0.024), meuble)
	add_child(manche)
	var sens := Vector3(-0.55, 0.84, -0.935).normalized()
	manche.position = _m(BALAI.x, BALAI.y, 0.06) + sens * 0.68
	manche.basis = Basis(Quaternion(Vector3.UP, sens))
	_bloc("Robinet", 8.82, 8.88, 5.82, 5.9, 0.9, 1.12, Color(0.6, 0.65, 0.7))
	# Deux objets dans le faisceau : leurs ombres s'allongent à l'ouverture.
	# Aucune ne va vers la porte de la cave.
	_cylindre("Bouteille", 8.9, 3.35, 0.045, 0.32, meuble)
	_bloc("Caisse", 7.8, 8.05, 2.7, 2.95, 0.0, 0.24, meuble)


func _frigo() -> void:
	var blanc := Color(0.4, 0.43, 0.48)
	_bloc("Frigo_Haut", 10.35, 11.0, 3.35, 4.05, 1.56, 1.6, blanc)
	_bloc("Frigo_Bas", 10.35, 11.0, 3.35, 4.05, 0.0, 0.05, blanc)
	_bloc("Frigo_Cote_1", 10.35, 11.0, 3.35, 3.39, 0.05, 1.56, blanc)
	_bloc("Frigo_Cote_2", 10.35, 11.0, 4.01, 4.05, 0.05, 1.56, blanc)
	lampe = OmniLight3D.new()
	lampe.name = "LUM_Frigo"
	lampe.add_to_group(LightSensor.LIGHT_GROUP)
	lampe.light_energy = energie_frigo
	lampe.light_color = Color(1.0, 0.92, 0.8)
	lampe.omni_range = 9.0
	lampe.omni_attenuation = 1.0
	lampe.shadow_enabled = true
	lampe.shadow_bias = 0.03
	add_child(lampe)
	lampe.position = _m(LAMPE.x, LAMPE.y, LAMPE.z)
	# L'ampoule qu'on voit (pas d'ombre : elle est la source).
	var verre := MeshInstance3D.new()
	verre.name = "Ampoule"
	var boule := SphereMesh.new()
	boule.radius = 0.03
	boule.height = 0.06
	verre.mesh = boule
	verre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = lampe.light_color
	mat.emission_energy_multiplier = 4.0
	verre.material_override = mat
	add_child(verre)
	verre.position = lampe.position
	# Le battant : un pivot, la porte le long de +z, la poignée côté -x (dehors).
	_battant = Node3D.new()
	_battant.name = "Battant"
	add_child(_battant)
	_battant.position = _m(CHARNIERE.x, CHARNIERE.y)
	var porte := _boite("Porte_Frigo", Vector3(0.04, 1.59, BATTANT + 0.03), blanc)
	_battant.add_child(porte)
	porte.position = Vector3(0.0, 0.805, (BATTANT - 0.03) * 0.5)
	_corps_battant = porte.get_child(0) as StaticBody3D
	var barre := _boite("Barre", Vector3(0.03, 0.3, 0.03), Color(0.85, 0.65, 0.2), false)
	_battant.add_child(barre)
	barre.position = Vector3(-0.05, 0.4, BATTANT - 0.07)
	_poignee = Interactable.new()
	_poignee.name = "Poignee"
	_poignee.requires_human_form = true
	_poignee.prompt = "Ouvrir"
	_poignee.prompt_height = 0.25
	_poignee.add_child(_sphere(0.28))
	_battant.add_child(_poignee)
	_poignee.position = Vector3(-0.08, 0.3, BATTANT - 0.1)
	_poignee.interacted.connect(_ouvrir_frigo)
	poser_angle(angle_entrouvert)


## Ce qu'on saisit et qu'on pousse ; sa forme reste à lui donner.
func _poussable(nom: String, ou: Vector2) -> CharacterBody3D:
	var corps := CharacterBody3D.new()
	corps.name = nom
	corps.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = PHYS_MONDE
	add_child(corps)
	corps.position = _m(ou.x, ou.y)
	retenir_depart(corps)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.5
	var zone := _sphere(0.22)
	zone.position.y = 0.15
	prise.add_child(zone)
	corps.add_child(prise)
	return corps


## Le seau : trop loin dans la lumière pour les mains, il se saisit par son ombre.
func _seau() -> void:
	seau = _poussable("Seau", SEAU)
	(seau.get_node("Prise") as Grabbable).son = &"seau"
	var visuel := _rond("Visuel", SEAU_RAYON, SEAU_HAUTEUR, Color(0.5, 0.53, 0.56), PHYS_OCCULTEUR)
	seau.add_child(visuel)
	visuel.position.y = SEAU_HAUTEUR * 0.5
	var forme := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = SEAU_RAYON * 0.95
	cyl.height = SEAU_HAUTEUR * 0.9
	forme.shape = cyl
	forme.position.y = SEAU_HAUTEUR * 0.5 + 0.01
	seau.add_child(forme)


## Un banc d'enfant : des pieds fins, qui ne font pas d'ombre utile (ni à
## l'écran, ni pour le capteur). Il ne sert que de marche.
func _banc() -> void:
	banc = _poussable("Banc", BANC)
	var visuel := _boite("Visuel", BANC_TAILLE, Color(0.55, 0.42, 0.28), false)
	visuel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	banc.add_child(visuel)
	visuel.position.y = BANC_TAILLE.y * 0.5
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = BANC_TAILLE - Vector3(0.0, 0.01, 0.0)
	forme.shape = boite
	forme.position.y = BANC_TAILLE.y * 0.5 + 0.005
	banc.add_child(forme)


func _placard() -> void:
	var large := PLACARD.y - PLACARD.x - 0.02
	_porte_placard = Node3D.new()
	_porte_placard.name = "PortePlacard"
	add_child(_porte_placard)
	_porte_placard.position = _m(PLACARD.y, PLACARD.z - 0.025)
	var porte := _boite("Battant", Vector3(large, PLACARD_HAUT - jour, 0.02), Color(0.36, 0.38, 0.42))
	_porte_placard.add_child(porte)
	porte.position = Vector3(-large * 0.5 - 0.01, (PLACARD_HAUT + jour) * 0.5, -0.01)
	_corps_placard = porte.get_child(0) as StaticBody3D
	_loquet = Loquet.new()
	_loquet.name = "Loquet"
	_loquet.requires_human_form = true
	_loquet.prompt = "Ouvrir"
	_loquet.prompt_height = 0.2
	_loquet.add_child(_sphere(0.2))
	add_child(_loquet)
	_loquet.position = _m(8.12, PLACARD.z + 0.06, 0.2)
	_loquet.interacted.connect(_ouvrir_placard)


func _sortie() -> void:
	var zone := ExitZone.new()
	zone.name = "Sortie_Cave"
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.88, 0.8, 0.8)
	forme.shape = boite
	zone.add_child(forme)
	add_child(zone)
	zone.position = _m(ORIGINE.x - 0.54, 5.58, 0.4)
	zone.reached.connect(_arrivee)


func _camera() -> void:
	var cam := FixedCamera.new()
	cam.name = "CamCuisine"
	cam.fov = 56.0
	cam.position = _m(9.95, 1.15, 2.75)
	cam.aim_point = _m(8.55, 4.15, 0.25)
	cam.max_drift = 0.3
	cam.target = ombre
	add_child(cam)
	var zone := CameraZone.new()
	zone.name = "ZoneCuisine"
	zone.camera = cam
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(6.2, 3.0, 4.6)
	forme.shape = boite
	zone.add_child(forme)
	zone.position = Vector3(1.8, 1.2, -2.0)
	add_child(zone)
