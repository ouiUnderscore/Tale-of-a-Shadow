extends Piece
## Le hall : palier, escalier et hall, sur deux niveaux.
## Conception : docs/maison_tutoriel.md (« Palier, escalier et hall »).
##
## Décor : `assets/levels/hall/hall.glb` (Blender, `tools/blender/hall.py`).
## On y passe trois fois (docs/maison_tutoriel.md) :
##   1. de la chambre, sous sa porte, sur le palier (Entree_Chambre) : on
##      descend par les bandes de lune et l'on découvre le perron allumé ;
##   2. on remonte, et l'on passe sous la porte de la salle de bain (pas
##      encore faite : en attendant, elle mène à l'évier de la cuisine) ;
##   3. du salon, sous sa porte (Entree_Salon), la lampe de secours ; on sort
##      sous la porte d'entrée, vers le jardin.
##
## - La lune entre par la fenêtre du palier ; la balustrade et la rampe la
##   découpent en bandes sur les marches.
## - Le fusible (Monde.fusible()) :
##     cuisine : le perron est allumé (par la vitre de la porte d'entrée et
##               dessous) ; la cuisine allumée passe sous la porte du salon ;
##     salon, cave : la cuisine n'a plus le courant, le perron s'éteint.
## - La lampe de secours, posée au sol près de la porte, s'allume quand sa
##   prise n'a plus le courant (sinon elle charge : sa diode verte). Elle
##   vise le bas de la porte d'entrée : à pied, on y meurt. Trois solutions
##   (troisième passage), toutes en forme humaine :
##     tourner la lampe vers le mur (depuis son arrière, dans son ombre) ;
##     la rebrancher au pied de l'escalier (circuit de la cave, son
##               pictogramme au-dessus) : elle charge, donc s'éteint, quand
##               le fusible est sur la cave (deuxième aller-retour) ;
##     pousser une botte dans le faisceau : son ombre géante couvre la porte,
##               on s'y étire jusque dessous.
## - La cinématique du palier (la première fois qu'on arrive de la chambre) :
##   par la fenêtre, un éclair révèle l'œil de la tempête, au-dessus de la
##   forêt ; la fenêtre le montre ensuite toujours ; puis la caméra recule et
##   cadre, en bas, la porte d'entrée et le perron qui brûle dessous ; une
##   pensée de l'ombre (23/12).

## Jour sous la porte du salon (la collision commence d'autant plus haut). La
## porte d'entrée a son jour dans le décor (hall.py), à cause de sa vitre.
## Part du faisceau de la lampe de secours dans la brume (1 = réglage de Godot).
@export var brume_secours := 0.35
## Force de l'image de la fenêtre du palier (la pièce est exposée).
@export var force_palier := 0.5
@export var jour_porte := 0.05
## Rayon des zones où l'on agit sur la lampe, les prises et les bottes.
@export var rayon_lampe := 0.22
@export var rayon_prise := 0.25
@export var rayon_botte := 0.3
## La lampe tournée vers le mur : de combien elle pivote (degrés, autour de
## la verticale), et en combien de temps.
@export var angle_mur := -75.0
@export var duree_rotation := 0.6

const LUMIERES_CUISINE := ["LUM_Perron", "LUM_Sous_Porte_Entree", "LUM_Sous_Porte_Salon"]
## Ce qui tourne avec la lampe (le socle reste).
const LAMPE := ["OBJ_Lampe_Secours", "OBJ_Verre_Secours", "OBJ_Diode_Secours", "LUM_Secours"]
## Le circuit de chaque prise.
## La prise de l'escalier est sur la cave (22/12) : le deuxième aller-retour
## au tableau (voir scripts/pieces/cave.gd, la tirette).
const CIRCUIT_PRISE := {&"porte": &"cuisine", &"escalier": &"cave"}
## Le fil montré pour chaque état de la fiche.
const FILS := {&"porte": "OBJ_Fil_Secours", &"escalier": "OBJ_Fil_Secours_Escalier", &"main": "OBJ_Fil_Secours_Libre"}
const BOTTES := ["OBJ_Botte_1", "OBJ_Botte_2"]
const TEMPETE := preload("res://shaders/tempete_vitre.gdshader")
## La nuit par la fenêtre du palier (tools/textures/vue_palier.py, peinte
## sans pluie) : shaders/vue_fenetre.gdshader la met en profondeur et y fait
## tomber la pluie.
const FOND_PALIER := preload("res://assets/levels/hall/hall_vue_palier_diff_1k.jpg")
## La fenêtre du palier (Blender : x 3,0 à 4,4, z 3,3 à 5,0, mur du fond ; la
## vitre au milieu des montants, à 6,05) ; l'œil de la tempête, dans la
## fenêtre (part de sa largeur, de sa hauteur).
const FENETRE_CENTRE := Vector3(3.7, 4.15, -6.05)
const FENETRE_TAILLE := Vector2(1.4, 1.7)
const OEIL_FENETRE := Vector2(0.5, 0.6)

## Cinématique du palier : combien de temps l'ombre attend (la cinématique
## dure 8,8 s ; on reprend la main pendant que la caméra revient au jeu).
@export var duree_cinematique := 9.6

## Durée de la cinématique de l'interrupteur (le câble, puis le tuyau).
@export var duree_cinematique_interrupteur := 11.0
## Durée du plan de la lampe de secours, au troisième passage.
@export var duree_plan_lampe := 10.0
## L'interrupteur du perron : combien de fois on l'a actionné (pour rien).
var essais_interrupteur := 0
var _pivot: Node3D
var _tourner: Interactable
var _prises := {}
var _en_geste := false
## La tempête par la fenêtre du palier (révélée par l'éclair de la cinématique).
var _tempete: MeshInstance3D
var _ciel_tempete: ShaderMaterial
var _phase := 0.0


## Pas encore d'ambiance à soi : on coupe celle du salon. De la chambre, la
## première fois : la cinématique du palier.
func _entrer() -> void:
	Son.ambiance(&"", 0.0, 1.5)
	if Monde.entree == &"Entree_Chambre" and not Monde.lire("hall/cinematique", false):
		_cinematique_palier.call_deferred()
	elif Monde.entree == &"Entree_Salon" and lampe_allumee() and not Monde.lire("hall/plan_lampe", false):
		_plan_lampe.call_deferred()


func _process(delta: float) -> void:
	_phase += delta * 0.05
	if _ciel_tempete and _tempete.visible:
		_ciel_tempete.set_shader_parameter(&"phase", _phase)


func _preparer() -> void:
	var palier := find_child("SET_Fenetre_Palier_Vitre", true, false) as MeshInstance3D
	if palier:
		poser_vue(palier, FOND_PALIER, null, force_palier).set_shader_parameter(&"profondeur", 6.0)
	degager_dessous(find_child("OBJ_Porte_Salon", true, false) as MeshInstance3D, jour_porte)
	degager_dessous(find_child("OBJ_Porte_Bain", true, false) as MeshInstance3D, jour_porte)
	# La lune est un petit disque : ses ombres sont nettes. Avec le flou
	# réglé à l'import (1,5°), les barreaux, à 3 m des marches, ne faisaient
	# plus d'ombre du tout ; le capteur de l'ombre, lui, les voit nettes.
	var lune := find_child("LUM_Lune", true, false) as DirectionalLight3D
	if lune:
		lune.light_angular_distance = 0.0
	_preparer_lampe()
	_preparer_prises()
	_preparer_interrupteur()
	_preparer_tempete()
	for nom in BOTTES:
		_preparer_botte(nom)
	appliquer_fusible()


# --- État (enregistré dans le monde) ---------------------------------------------

## Où est branchée la lampe : &"porte", &"escalier", ou &"main" (débranchée,
## la fiche dans la main de l'ombre).
func prise_lampe() -> StringName:
	return StringName(Monde.lire("hall/prise", "porte"))


func lampe_tournee() -> bool:
	return Monde.lire("hall/lampe", "porte") == "mur"


## La lampe brille quand sa prise n'a pas de courant (débranchée aussi).
func lampe_allumee() -> bool:
	var p := prise_lampe()
	return not (CIRCUIT_PRISE.has(p) and Monde.courant(CIRCUIT_PRISE[p]))


## Les lumières selon le circuit qui a le courant, et la lampe selon sa prise
## et sa direction.
func appliquer_fusible() -> void:
	var cuisine := Monde.courant(&"cuisine")
	for nom in LUMIERES_CUISINE:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = cuisine
	var allumee := lampe_allumee()
	var secours := find_child("LUM_Secours", true, false) as Light3D
	if secours:
		secours.visible = allumee
	eteindre_emission(find_child("OBJ_Verre_Secours", true, false) as MeshInstance3D, not allumee)
	eteindre_emission(find_child("OBJ_Diode_Secours", true, false) as MeshInstance3D, allumee)
	var p := prise_lampe()
	for etat in FILS:
		var fil := find_child(FILS[etat], true, false) as Node3D
		if fil:
			fil.visible = etat == p
	# Une prise sert à brancher quand la fiche est dans la main, à débrancher
	# là où la lampe est branchée.
	for nom in _prises:
		var zone := _prises[nom] as Interactable
		zone.monitorable = p == &"main" or p == nom
		# Chaque prise dit son circuit (23/12 : le pictogramme, dans le noir,
		# ne se lisait pas).
		var circuit := " (circuit de la %s)" % CIRCUIT_PRISE[nom] if CIRCUIT_PRISE.has(nom) else ""
		zone.prompt = ("Brancher la lampe" if p == &"main" else "Débrancher la lampe") + circuit
	if _pivot:
		_pivot.rotation.y = deg_to_rad(angle_mur) if lampe_tournee() else 0.0


# --- La lampe : la tourner vers le mur ---------------------------------------------

## La lampe, son verre, sa diode et sa lumière pivotent ensemble autour de
## son axe ; on la tourne depuis son arrière (dans son ombre).

func _preparer_lampe() -> void:
	var marque := find_child("Lampe_Secours", true, false) as Node3D
	var lumiere := find_child("LUM_Secours", true, false) as Node3D
	if marque == null or lumiere == null:
		return
	# Le faisceau dans la brume : visible sans être brûlé (rendu seulement,
	# le capteur de lumière ne voit pas la brume).
	(lumiere as Light3D).light_volumetric_fog_energy = brume_secours
	_pivot = Node3D.new()
	_pivot.name = "Pivot_Secours"
	add_child(_pivot)
	_pivot.global_position = marque.global_position
	for nom in LAMPE:
		var n := find_child(nom, true, false) as Node3D
		if n:
			n.reparent(_pivot)
	# Le faisceau part vers -z local de la lumière : l'arrière est vers +z.
	var arriere := lumiere.global_basis.z
	arriere.y = 0.0
	_tourner = Interactable.new()
	_tourner.name = "Tourner_Lampe"
	_tourner.prompt = "Tourner la lampe"
	_tourner.requires_human_form = true
	_tourner.prompt_height = 0.4
	_tourner.add_child(_sphere(rayon_lampe))
	add_child(_tourner)
	_tourner.global_position = marque.global_position + arriere.normalized() * 0.25 + Vector3.UP * 0.1
	_tourner.interacted.connect(_sur_tourner)


func _sur_tourner(shadow: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	var contact := shadow.geste_vers(_pivot.global_position + Vector3.UP * 0.1) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	Monde.noter("hall/lampe", "porte" if lampe_tournee() else "mur")
	var t := create_tween()
	t.tween_property(_pivot, "rotation:y", deg_to_rad(angle_mur) if lampe_tournee() else 0.0, duree_rotation) \
			.set_trans(Tween.TRANS_SINE)
	await t.finished
	_en_geste = false


## Tourne la lampe sans geste (tests).
func tourner_lampe(vers_mur: bool) -> void:
	Monde.noter("hall/lampe", "mur" if vers_mur else "porte")
	appliquer_fusible()


# --- Les prises : rebrancher la lampe ----------------------------------------------

func _preparer_prises() -> void:
	for nom in [&"porte", &"escalier"]:
		var prise := find_child("OBJ_Prise_" + String(nom).capitalize(), true, false) as MeshInstance3D
		if prise == null:
			continue
		var zone := Interactable.new()
		zone.name = "Prise_" + String(nom).capitalize()
		zone.requires_human_form = true
		zone.prompt_height = 0.3
		zone.add_child(_sphere(rayon_prise))
		add_child(zone)
		var c := centre(prise)
		zone.global_position = Vector3(c.x, 0.15, c.z) + _vers_piece(c) * 0.12
		zone.interacted.connect(_sur_prise.bind(nom))
		_prises[nom] = zone


# --- La cinématique du palier ---------------------------------------------------

## La tempête, à la place de la vitre peinte du palier, entre les montants du
## cadre (un plan qui ne fait pas d'ombre ; une émission n'éclaire rien).
## Cachée tant que l'éclair ne l'a pas révélée.
func _preparer_tempete() -> void:
	var quad := QuadMesh.new()
	quad.size = FENETRE_TAILLE
	_ciel_tempete = ShaderMaterial.new()
	_ciel_tempete.shader = TEMPETE
	_ciel_tempete.set_shader_parameter(&"taille", FENETRE_TAILLE)
	_ciel_tempete.set_shader_parameter(&"oeil", OEIL_FENETRE)
	_ciel_tempete.set_shader_parameter(&"intensite", 1.2)
	_tempete = MeshInstance3D.new()
	_tempete.name = "Fenetre_Tempete"
	_tempete.mesh = quad
	_tempete.material_override = _ciel_tempete
	_tempete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tempete)
	_tempete.position = FENETRE_CENTRE
	_montrer_tempete(Monde.lire("hall/oeil_vu", false))


func _montrer_tempete(oui: bool) -> void:
	_tempete.visible = oui
	var vitre := find_child("SET_Fenetre_Palier_Vitre", true, false) as Node3D
	if vitre:
		vitre.visible = not oui


## L'œil de la tempête, au milieu de la fenêtre.
func point_oeil() -> Vector3:
	return to_global(FENETRE_CENTRE + Vector3((OEIL_FENETRE.x - 0.5) * FENETRE_TAILLE.x,
			(OEIL_FENETRE.y - 0.5) * FENETRE_TAILLE.y, 0.0))


## L'éclair : la tempête apparaît derrière la vitre, un trait de foudre, le
## tonnerre. Ensuite, la fenêtre la montre toujours.
func reveler_oeil() -> void:
	Monde.noter("hall/oeil_vu", true)
	_montrer_tempete(true)
	_ciel_tempete.set_shader_parameter(&"eclair", 1.0)
	_ciel_tempete.set_shader_parameter(&"trait", 1.0)
	_ciel_tempete.set_shader_parameter(&"graine", randf() * 10.0)
	Son.jouer(&"tonnerre", point_oeil(), 0.0, 0.0)
	var t := create_tween()
	t.tween_method(func(v: float): _ciel_tempete.set_shader_parameter(&"trait", v), 1.0, 0.0, 0.25)
	t.parallel().tween_method(func(v: float): _ciel_tempete.set_shader_parameter(&"eclair", v), 1.0, 0.0, 0.6) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## En sortant de la chambre (conception : « La cinématique ») : l'ombre sur
## le palier, la fenêtre ; l'éclair révèle l'œil de la tempête ; la caméra
## s'en approche, puis recule et cadre, en bas, la porte d'entrée et le
## perron qui brûle dessous.
func _cinematique_palier() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or ombre == null:
		return
	Monde.noter("hall/cinematique", true)
	ombre.bloquer_commandes(duree_cinematique)
	var cin := Cinematique.new()
	cin.name = "CinematiquePalier"
	niveau.add_child(cin)
	var attendre := func(d: float): return get_tree().create_timer(d).timeout
	await attendre.call(0.6)                     # le fondu d'arrivée
	cin.demarrer(cam)
	var oeil := point_oeil()
	# Au ras du palier, derrière l'ombre : elle au premier plan, la fenêtre
	# au fond. La caméra reste sur le palier (au-delà, la balustrade).
	var o := ombre.global_position
	cin.couper(o + Vector3(-0.15, 0.12, 0.32), oeil + Vector3(0, -0.6, 0))
	cin.plan(o + Vector3(0.25, 0.3, 0.3), oeil + Vector3(0, -0.4, 0), 2.2, 44.0)
	await attendre.call(1.6)
	reveler_oeil()
	await attendre.call(0.4)
	# Vers l'œil, en restant sur le palier.
	cin.plan(Vector3(2.9, 3.6, -4.95), oeil, 2.2, 36.0)
	await attendre.call(2.6)
	# Recul : en bas, sous le palier, la porte d'entrée et la lumière du
	# perron dessous.
	var porte := Vector3(3.05, 0.5, -6.0)
	cin.plan(Vector3(3.0, 1.5, -2.2), porte, 2.0, 46.0)
	# La situation, sans la solution (22/12) : le mur de lumière du perron.
	cin.texte("Mon corps est parti par là… mais la lumière du perron me barre le chemin.", 3.6)
	await attendre.call(3.6)
	await cin.terminer(1.2)


# --- L'interrupteur du perron : il le fait vaciller, sans l'éteindre ---------------

## À 1,05 m, à droite de la porte d'entrée. Au pied du mur, la touche s'affiche
## à sa hauteur ; la flaque y tend un pseudopode (debout, l'ombre tend le
## bras) : clic, et le perron reste allumé (détecteur de nuit, conception).
func _preparer_interrupteur() -> void:
	var inter := find_child("OBJ_Interrupteur_Perron", true, false) as MeshInstance3D
	if inter == null:
		return
	var c := centre(inter)
	var zone := Interactable.new()
	zone.name = "Interrupteur_Perron"
	zone.prompt_height = c.y - 0.1
	zone.add_child(_sphere(rayon_prise))
	add_child(zone)
	zone.global_position = Vector3(c.x, 0.1, c.z) + _vers_piece(c) * 0.12
	zone.interacted.connect(_sur_interrupteur.bind(c))


func _sur_interrupteur(shadow: ShadowController, c: Vector3) -> void:
	if _en_geste:
		return
	_en_geste = true
	var contact := shadow.geste_vers(c) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	essais_interrupteur += 1
	Son.jouer(&"lampe_choc", c, -10.0, 0.1)
	if Monde.courant(&"cuisine"):
		if essais_interrupteur == 1:
			await _cinematique_interrupteur(c)
		else:
			_vaciller_perron()
	_en_geste = false


## Le perron vacille et grésille, puis se rallume : l'interrupteur le
## touche, mais ce n'est pas lui qui le commande (rendu seulement : il ne
## s'éteint qu'un instant, ce qui ne fait qu'assombrir).
func _vaciller_perron() -> void:
	var perron := find_child("LUM_Perron", true, false) as Light3D
	if perron == null:
		return
	Son.jouer(&"lampe_gresille", perron.global_position, -6.0, 0.1)
	var t := create_tween()
	for d in [0.08, 0.12, 0.06, 0.2, 0.05]:
		t.tween_callback(func(): perron.visible = not perron.visible)
		t.tween_interval(d)
	t.tween_callback(func(): perron.visible = Monde.courant(&"cuisine"))


## La première fois (22/12, refait le 23/12 sans le tuyau) : le perron
## vacille sans s'éteindre ; la caméra suit son câble le long de la plinthe
## jusqu'au mur de la cuisine, puis montre la porte du salon et le fil de
## lumière chaude dessous : la cuisine est derrière. Une pensée de l'ombre.
func _cinematique_interrupteur(c: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or ombre == null:
		_vaciller_perron()
		return
	ombre.bloquer_commandes(duree_cinematique_interrupteur)
	var cin := Cinematique.new()
	cin.name = "CinematiqueInterrupteur"
	niveau.add_child(cin)
	var attendre := func(d: float): return get_tree().create_timer(d).timeout
	cin.demarrer(cam)
	var porte := Vector3(3.05, 0.6, -6.0)
	cin.plan(c + Vector3(-0.5, 0.45, 1.6), porte + Vector3(0.25, 0.3, 0), 1.0, 44.0)
	await attendre.call(1.0)
	_vaciller_perron()
	await attendre.call(1.2)
	# Le câble, de l'interrupteur jusqu'au mur de la cuisine.
	var cable := find_child("SET_Cable_Perron", true, false) as MeshInstance3D
	var coin := Vector3(6.3, 0.15, -5.95)
	if cable:
		var b := cable.global_transform * cable.get_aabb()
		coin = Vector3(b.end.x - 0.1, b.position.y + 0.05, b.position.z + 0.05)
	cin.plan(coin + Vector3(-1.4, 0.8, 1.3), coin, 2.0, 40.0)
	cin.texte("Le câble file vers la cuisine. C'est là que ça se commande.", 3.4)
	await attendre.call(3.0)
	# La porte du salon, et le fil de lumière chaude dessous : la cuisine
	# allumée, derrière le salon.
	var p_salon := find_child("OBJ_Porte_Salon", true, false) as MeshInstance3D
	if p_salon:
		var bas := centre(p_salon)
		bas.y = 0.05
		cin.plan(bas + Vector3(1.6, 0.6, 0.9), bas + Vector3(0.0, 0.25, 0.0), 2.0, 42.0)
		await attendre.call(1.0)
		cin.texte("Et la cuisine… derrière le salon.", 2.6)
		await attendre.call(2.4)
	await cin.terminer(1.2)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


## Au troisième passage, la première fois que la lampe de secours brille
## (23/12 : on ne comprenait ni pourquoi elle s'allume ni quoi en faire) :
## la lampe et son faisceau sur la porte, sa fiche dans la prise près de la
## porte (sa diode est éteinte : plus de courant), puis l'autre prise, au
## pied de l'escalier, et le pictogramme de la cave au-dessus. Sans texte.
func _plan_lampe() -> void:
	var cam := get_viewport().get_camera_3d()
	var lampe := find_child("OBJ_Lampe_Secours", true, false) as MeshInstance3D
	if cam == null or ombre == null or lampe == null or not _prises.has(&"porte") \
			or not _prises.has(&"escalier"):
		return
	Monde.noter("hall/plan_lampe", true)
	ombre.bloquer_commandes(duree_plan_lampe)
	var cin := Cinematique.new()
	cin.name = "CinematiqueLampe"
	niveau.add_child(cin)
	var attendre := func(d: float): return get_tree().create_timer(d).timeout
	await attendre.call(0.6)
	cin.demarrer(cam)
	var l := centre(lampe)
	var porte := Vector3(3.05, 0.3, -6.0)
	cin.couper(l + Vector3(-1.4, 0.7, 1.5), (l + porte) * 0.5)
	cin.plan(l + Vector3(-1.0, 0.5, 1.1), (l + porte) * 0.5, 2.2, 46.0)
	await attendre.call(2.2)
	var pp := (_prises[&"porte"] as Node3D).global_position
	cin.plan(pp + Vector3(-0.6, 0.25, 0.7), pp, 1.6, 36.0)
	await attendre.call(2.2)
	var pe := (_prises[&"escalier"] as Node3D).global_position + Vector3(0.0, 0.06, 0.0)
	cin.plan(pe + Vector3(-0.6, 0.1, 0.12), pe, 2.0, 30.0)
	await attendre.call(2.8)
	await cin.terminer(1.0)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


## Débrancher (la fiche reste dans la main) ou brancher sur cette prise.
func _sur_prise(shadow: ShadowController, nom: StringName) -> void:
	if _en_geste:
		return
	_en_geste = true
	var zone := _prises[nom] as Interactable
	var contact := shadow.geste_vers(zone.global_position + Vector3.UP * 0.13) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	brancher(nom if prise_lampe() == &"main" else &"main")
	Son.jouer(&"lampe_choc", zone.global_position, -10.0, 0.1)
	_en_geste = false


## Branche la lampe sur `prise` (&"porte", &"escalier") ou la débranche
## (&"main").
func brancher(prise: StringName) -> void:
	Monde.noter("hall/prise", String(prise))
	appliquer_fusible()


## Horizontale, du mur le plus proche de `p` vers le milieu de la pièce.
func _vers_piece(p: Vector3) -> Vector3:
	var b := etendue
	var vers_x := minf(p.x - b.position.x, b.end.x - p.x)
	var vers_z := minf(p.z - b.position.z, b.end.z - p.z)
	if vers_x < vers_z:
		return Vector3(1 if p.x - b.position.x < b.end.x - p.x else -1, 0, 0)
	return Vector3(0, 0, 1 if p.z - b.position.z < b.end.z - p.z else -1)


# --- Les bottes : on les pousse ------------------------------------------------------

## Une botte devient un objet qu'on pousse (Grabbable, forme humaine), comme
## le tabouret de la cuisine : un corps qui bute contre les murs, et son
## maillage garde sa collision exacte pour les ombres, qu'il emporte avec lui.
func _preparer_botte(nom: String) -> void:
	var maillage := find_child(nom, true, false) as MeshInstance3D
	if maillage == null:
		return
	var b := maillage.global_transform * maillage.get_aabb()
	var corps := CharacterBody3D.new()
	corps.name = nom.replace("OBJ_", "") + "_Corps"
	corps.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = PHYS_MONDE
	add_child(corps)
	corps.global_position = Vector3(b.get_center().x, b.position.y, b.get_center().z)
	retenir_depart(corps)
	maillage.reparent(corps)
	for c in maillage.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = PHYS_OCCULTEUR
		(c as CollisionObject3D).collision_mask = 0
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = b.size * 0.9
	forme.shape = boite
	forme.position.y = b.size.y * 0.5 + 0.01
	corps.add_child(forme)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.45
	var zone := _sphere(rayon_botte)
	zone.position.y = 0.15
	prise.add_child(zone)
	corps.add_child(prise)


func _sphere(rayon: float) -> CollisionShape3D:
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = rayon
	forme.shape = sphere
	return forme
