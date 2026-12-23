extends Piece
## Le salon : le ventilateur et la télé.
## Conception : docs/maison_tutoriel.md (« Salon : le ventilateur et la télé »).
##
## Décor : `assets/levels/salon/salon.glb` (Blender, `tools/blender/salon.py`).
## On arrive par l'arche, depuis la cuisine (Entree_Cuisine), à l'ombre du
## fauteuil ; on sort sous la porte du hall, derrière le canapé, au fond
## d'un renfoncement entre deux placards.
##
## - Le ventilateur est entre le canapé et la porte. Le lustre pend juste
##   au-dessus des pales : leurs ombres, une dizaine de fois plus grandes,
##   balaient la pièce, mais pas le sol autour du lustre, sous les pieds des
##   pales : du canapé à la porte, le lustre brûle sans relâche.
## - La télé éclaire au ras du sol, depuis le mur droit : l'ombre du canapé,
##   dos à la porte du hall, part vers elle. Sous le canapé, le noir total.
## - Le jeu : « s'étirer » suit l'ombre de la lumière qui domine. Le lustre
##   domine sous le canapé, et son ombre part vers la télé ; avec la neige
##   seulement, la télé domine, et l'ombre du canapé mène sous la porte. La
##   flaque y passe en brûlant (le lustre), mais vite ; à pied, elle meurt.
## - La télécommande est sur l'accoudoir : de dessous le canapé, la flaque
##   tend un pseudopode et appuie (E). Chaque appui passe à la chaîne
##   suivante (film de nuit → météo → dessin animé → neige) ; chacune a son
##   image et sa lumière. La chaîne est notée dans le monde (salon/chaine).
## - Le fusible (Monde.fusible()) :
##     salon   : le lustre, le ventilateur et la télé marchent ;
##     cuisine : le salon est éteint, la cuisine éclaire un peu par l'arche ;
##     cave    : tout est noir ici.
## Aucun texte.

## Jour sous la porte du hall (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Force de l'image de la baie (la pièce est exposée : le dehors reste sombre).
@export var force_baie := 0.45
## Vitesse du ventilateur, en tours par seconde.
@export var tours_par_seconde := 0.25
## Durée du plan de l'arche, la première fois qu'on entre du hall.
@export var duree_plan_arche := 10.0

const FOND_BAIE := preload("res://assets/levels/salon/salon_vue_baie_fond_diff_1k.jpg")
const PROCHE_BAIE := preload("res://assets/levels/salon/salon_vue_baie_proche_1k.png")
const LUMIERES_SALON := ["LUM_Lustre", "LUM_Tele"]
## Les chaînes, dans l'ordre du zapping ; la première est celle du départ.
## La météo (l'œil de la tempête) avant la neige, la solution : on la voit
## forcément en zappant (audit du 22/12 : elle venait après, jamais vue).
const CHAINES: Array[StringName] = [&"film", &"meteo", &"dessin", &"neige"]
## Pour chaque chaîne : l'énergie et la couleur de la lumière de la télé,
## la luminosité de l'écran, son image (tools/textures/chaines_tele.py).
const REGLAGES := {
	&"film": {"energie": 0.6, "couleur": Color(0.4, 0.5, 1.0), "ecran": 0.35,
			"image": preload("res://assets/levels/salon/salon_chaine_film_diff.jpg")},
	&"dessin": {"energie": 3.0, "couleur": Color(1.0, 0.85, 0.6), "ecran": 0.6,
			"image": preload("res://assets/levels/salon/salon_chaine_dessin_diff.jpg")},
	&"neige": {"energie": 18.0, "couleur": Color(0.92, 0.95, 1.0), "ecran": 0.9,
			"image": preload("res://assets/levels/salon/salon_chaine_neige_diff.jpg")},
	&"meteo": {"energie": 3.0, "couleur": Color(0.6, 0.8, 0.95), "ecran": 0.6,
			"image": preload("res://assets/levels/salon/salon_chaine_meteo_diff.jpg")},
}
## Les couleurs que prend le dessin animé, l'une après l'autre.
const COULEURS_DESSIN := [Color(1.0, 0.85, 0.6), Color(0.6, 0.85, 1.0), Color(0.75, 1.0, 0.6), Color(1.0, 0.6, 0.6)]

var _ventilo: Node3D
var _tourne := false
var _tele: Light3D
var _ecran: MeshInstance3D
var _materiau_ecran: StandardMaterial3D
var _telecommande: Interactable
var _en_geste := false
var _temps := 0.0


## Le ventilateur ne tourne (et ne s'entend) que si le salon a le courant.
func _entrer() -> void:
	Son.ambiance(&"ventilateur" if Monde.courant(&"salon") else &"", 0.0, 1.5)
	if Monde.entree == &"Entree_Hall" and Monde.courant(&"cuisine") and not Monde.lire("salon/plan_arche", false):
		_plan_arche.call_deferred()


## La fausse piste, la première fois (23/12 : le joueur doit vouloir la
## cuisine, ne pas pouvoir y entrer, et penser lui-même aux tuyaux) : la
## caméra glisse vers l'arche, la cuisine allumée derrière, sa lumière qui
## barre le passage. Une pensée de l'ombre, qui ne dit pas où aller.
func _plan_arche() -> void:
	var cam := get_viewport().get_camera_3d()
	var arche := find_child("LUM_Cuisine_Arche", true, false) as Node3D
	var entree := find_child("Entree_Cuisine", true, false) as Node3D
	if cam == null or ombre == null or arche == null or entree == null:
		return
	Monde.noter("salon/plan_arche", true)
	ombre.bloquer_commandes(duree_plan_arche)
	var cin := Cinematique.new()
	cin.name = "CinematiqueArche"
	niveau.add_child(cin)
	var attendre := func(d: float): return get_tree().create_timer(d).timeout
	await attendre.call(0.6)
	cin.demarrer(cam)
	var e := entree.global_position
	var depuis := (ombre.global_position - e)
	depuis.y = 0.0
	depuis = depuis.normalized()
	# Haut, au-dessus du fauteuil qui cache l'arche à hauteur d'ombre.
	cin.plan(e + depuis * 2.2 + Vector3(0.0, 2.0, 0.0), e + Vector3(0.3, 0.3, 0.0), 2.4, 50.0)
	await attendre.call(2.0)
	cin.texte("La cuisine est juste là… mais sa lumière barre l'arche.", 2.8)
	await attendre.call(3.0)
	cin.texte("L'eau, elle, arrive bien jusqu'à l'évier.", 2.8)
	await attendre.call(3.0)
	await cin.terminer(1.0)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Hall", true, false) as MeshInstance3D, jour_porte)
	_ventilo = find_child("OBJ_Ventilateur", true, false) as Node3D
	_tele = find_child("LUM_Tele", true, false) as Light3D
	_ecran = find_child("OBJ_Ecran_Tele", true, false) as MeshInstance3D
	# L'écran montre l'image telle quelle, sans reflet de la pièce (une image
	# qui brille n'éclaire rien : la lumière de la télé, c'est LUM_Tele).
	_materiau_ecran = StandardMaterial3D.new()
	_materiau_ecran.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preparer_telecommande()
	_regler_ombre_lustre()
	# La baie : le ciel et les arbres lointains au fond, les grands arbres et
	# la haie plus près (ils se balancent), la pluie entre les deux.
	var baie := find_child("SET_Baie_Vitre", true, false) as MeshInstance3D
	if baie:
		var vue := poser_vue(baie, FOND_BAIE, null, force_baie, PROCHE_BAIE)
		vue.set_shader_parameter(&"profondeur", 4.0)
		vue.set_shader_parameter(&"profondeur_proche", 1.5)
	appliquer_fusible()


## Le lustre est une petite ampoule tout près des pales : une ampoule de la
## taille réglée par l'import (2 cm) fait, onze fois agrandie, des bords
## d'ombre larges et grenus. Ses ombres sont nettes, comme le capteur de
## l'ombre les voit.
func _regler_ombre_lustre() -> void:
	var lustre := find_child("LUM_Lustre", true, false) as OmniLight3D
	if lustre:
		lustre.light_size = 0.0


## La télécommande devient interactive : la zone tient tout le bout de
## l'accoudoir, du sol à son dessus ; de dessous le canapé, la flaque y
## tend un pseudopode.
func _preparer_telecommande() -> void:
	var objet := find_child("OBJ_Telecommande", true, false) as MeshInstance3D
	var accoudoir := find_child("Accoudoir", true, false) as Node3D
	if objet == null or accoudoir == null:
		return
	var zone := Interactable.new()
	_telecommande = zone
	zone.name = "Telecommande"
	zone.prompt = "Zapper"
	zone.prompt_height = 0.15
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.95, 0.66, 0.35)
	forme.shape = boite
	forme.position = Vector3(0.0, -0.33, 0.0)
	zone.add_child(forme)
	add_child(zone)
	zone.global_position = centre(objet) + Vector3(-0.15, 0.0, 0.0)
	zone.interacted.connect(_sur_telecommande)


func _physics_process(delta: float) -> void:
	if _tourne and _ventilo:
		_ventilo.rotate_object_local(Vector3.UP, TAU * tours_par_seconde * delta)


func _process(delta: float) -> void:
	if not Monde.courant(&"salon") or _tele == null:
		return
	_temps += delta
	var chaine := chaine()
	var r: Dictionary = REGLAGES[chaine]
	match chaine:
		&"neige":
			# Les parasites grouillent ; la lumière tremble un peu.
			_materiau_ecran.uv1_offset = Vector3(randf(), randf(), 0.0)
			_tele.light_energy = r.energie * randf_range(0.92, 1.0)
		&"dessin":
			# Les couleurs changent d'un plan à l'autre ; l'éclat bouge.
			var i := int(_temps / 1.6) % COULEURS_DESSIN.size()
			_tele.light_color = COULEURS_DESSIN[i]
			_tele.light_energy = r.energie * (1.0 + 0.12 * sin(_temps * 2.3))


## La chaîne que montre la télé.
static func chaine() -> StringName:
	var c := StringName(Monde.lire("salon/chaine", String(CHAINES[0])))
	return c if c in CHAINES else CHAINES[0]


## La flaque tend un pseudopode vers la télécommande ; au contact, la télé
## passe à la chaîne suivante.
func _sur_telecommande(shadow: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	var cible := centre(find_child("OBJ_Telecommande", true, false) as MeshInstance3D)
	var contact := shadow.geste_vers(cible) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	zapper()
	noter_reprise()
	Son.jouer(&"action_cle", cible, -8.0, 0.1)
	_en_geste = false


## Une fois la chaîne changée, une mort ne renvoie plus à l'arche : avec la
## neige, la télé brûle toute la bande entre l'arche et le canapé, on ne
## pourrait plus revenir à la télécommande (blocage relevé le 22/12). On
## reprend sous le canapé, dans le noir quelle que soit la chaîne.
func noter_reprise() -> void:
	var repere := find_child("Sous_Canape", true, false) as Node3D
	if ombre == null or repere == null:
		return
	var t := ombre.global_transform
	t.origin = Vector3(repere.global_position.x, 0.05, repere.global_position.z)
	ombre.noter_depart(t)


## Passe à la chaîne suivante (même sans courant : la télécommande ne sait
## pas que la télé est éteinte).
func zapper() -> void:
	var i := CHAINES.find(chaine())
	Monde.noter("salon/chaine", String(CHAINES[(i + 1) % CHAINES.size()]))
	appliquer_chaine()


## La télé dans l'état de la chaîne : lumière, image et éclat de l'écran.
func appliquer_chaine() -> void:
	var r: Dictionary = REGLAGES[chaine()]
	if _tele:
		_tele.light_energy = r.energie
		_tele.light_color = r.couleur
	_materiau_ecran.albedo_texture = r.image
	_materiau_ecran.albedo_color = Color(r.ecran, r.ecran, r.ecran)
	_materiau_ecran.uv1_offset = Vector3.ZERO
	_allumer_ecran(Monde.courant(&"salon"))


func _allumer_ecran(allume: bool) -> void:
	if _ecran == null:
		return
	if allume:
		_ecran.set_surface_override_material(0, _materiau_ecran)
	else:
		var noir := StandardMaterial3D.new()
		noir.albedo_color = Color(0.02, 0.02, 0.025)
		noir.roughness = 0.15
		_ecran.set_surface_override_material(0, noir)


## Met le salon dans l'état du tableau de la cave.
func appliquer_fusible() -> void:
	var salon := Monde.courant(&"salon")
	for nom in LUMIERES_SALON:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = salon
	eteindre_emission(find_child("OBJ_Globe_Lustre", true, false) as MeshInstance3D, not salon)
	var arche := find_child("LUM_Cuisine_Arche", true, false) as Light3D
	if arche:
		arche.visible = Monde.courant(&"cuisine")
	_tourne = salon
	appliquer_chaine()


## Tourne le ventilateur d'un angle donné (les tests figent les pales).
func poser_pales(angle: float) -> void:
	if _ventilo:
		_ventilo.basis = Basis(Vector3.UP, angle)
