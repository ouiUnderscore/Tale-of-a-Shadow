class_name Piece
extends Node3D
## Une pièce de la maison (couloir, cuisine, jardin) : son décor, ses caméras,
## ses zones de plan et ce qui s'y joue.
##
## Elle vit dans son niveau (scenes/levels/<piece>.tscn, niveau_piece.gd) ;
## on passe d'une pièce à l'autre en changeant de scène.
##
## Le niveau appelle preparer() avant son propre _ready : les morceaux de soi
## et interrupteurs que la pièce pose existent alors quand il les branche.

const PHYS_MONDE := 1
const PHYS_OCCULTEUR := 2
const PHYS_HOTES := 1 << 6
## Couche de rendu des murs fantômes (bit 3 de VisualInstance3D.layers).
const COUCHE_FANTOMES := 4

@export var titre := ""
## Ambiance de la pièce (appliquée par le niveau à l'arrivée).
@export var environnement: Environment
## Volume de la pièce (repère de la pièce) : où la maison reconnaît que l'ombre y est.
@export var etendue := AABB()
## Repère où l'ombre revient (mort, touche R) quand elle est dans la pièce.
@export var entree: StringName = &""
## Scène seule de la pièce : Monde s'en sert pour l'avancée du voyage.
@export_file("*.tscn") var scene_seule := ""
## Repères proposés au debug (postes de téléportation).
@export var reperes_debug: PackedStringArray = []

var ombre: ShadowController
## Le niveau qui contient la pièce (test_level.gd) : HUD, bandeaux...
var niveau: Node
var active := false
## Ce qu'on y joue en fond (assets/audio/musique/). Vide : rien.
var musique: StringName = &""
var _preparee := false
var _visees_placees := false


## La pièce peut être posée tournée dans la maison (le jardin) : les visées des
## caméras, écrites dans le repère de la pièce, passent en global avant que
## les caméras ne s'orientent (leur _ready suit celui-ci).
func _enter_tree() -> void:
	if _visees_placees:
		return
	_visees_placees = true
	if global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	for cam in find_children("*", "Camera3D", true, false):
		if cam is FixedCamera:
			(cam as FixedCamera).aim_point = global_transform * (cam as FixedCamera).aim_point


## Branche la pièce sur l'ombre du niveau. Une seule fois.
func preparer(p_niveau: Node, p_ombre: ShadowController) -> void:
	if _preparee:
		return
	_preparee = true
	niveau = p_niveau
	ombre = p_ombre
	for cam in find_children("*", "Camera3D", true, false):
		if cam is FixedCamera:
			(cam as FixedCamera).target = ombre
		(cam as Camera3D).current = false
	_preparer()


## L'ombre arrive dans la pièce.
func entrer() -> void:
	# La musique de la chambre ne suit pas l'ombre dans la maison (audit du
	# 22/12). D'une pièce à l'autre, la même musique continue sans coupure.
	Son.musique(musique, 0.0, 3.0)
	active = true
	_entrer()


## L'ombre la quitte (la maison continue de l'afficher).
func sortir() -> void:
	active = false
	_sortir()


func contient(p: Vector3) -> bool:
	return etendue.has_point(to_local(p))


## La caméra de la zone où est `p` (sinon la première de la pièce).
func camera_pour(p: Vector3) -> Camera3D:
	for zone in find_children("*", "Area3D", true, false):
		if zone is CameraZone and (zone as CameraZone).contains_point(p) and zone.camera:
			return zone.camera
	var cams := find_children("*", "Camera3D", true, false)
	return cams[0] as Camera3D if not cams.is_empty() else null


func postes_debug() -> Dictionary:
	var postes := {}
	for n in reperes_debug:
		var marque := find_child(n, true, false) as Node3D
		if marque:
			postes[n] = marque.global_position
	return postes


func repere(nom: StringName) -> Node3D:
	return find_child(String(nom), true, false) as Node3D


func hud() -> Hud:
	return niveau.get(&"_hud") as Hud if niveau else null


# --- À compléter par chaque pièce -------------------------------------------

func _preparer() -> void:
	pass


func _entrer() -> void:
	pass


func _sortir() -> void:
	pass


# --- Outils communs -----------------------------------------------------------

## Un interrupteur (E) qui coupe `lumieres`, posé en `position`.
func poser_interrupteur(nom: String, lumieres: Array, cible: String, position: Vector3,
		rayon := 0.3) -> LightSwitch:
	var inter := LightSwitch.new()
	inter.name = nom
	inter.lights.assign(lumieres)
	inter.target_name = cible
	inter.prompt_height = 0.15
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var sphere := SphereShape3D.new()
	sphere.radius = rayon
	forme.shape = sphere
	inter.add_child(forme)
	add_child(inter)
	inter.position = to_local(position)
	return inter


## Un morceau de soi, posé sur le repère `nom_repere`.
func poser_morceau(nom: String, id: StringName, capacite: StringName, message: String,
		nom_repere: String) -> Morceau:
	var marque := find_child(nom_repere, true, false) as Node3D
	if marque == null or find_child(nom, true, false):
		return null
	var goutte := Morceau.new()
	goutte.name = nom
	goutte.id = id
	goutte.capacite = capacite
	goutte.message = message
	add_child(goutte)
	goutte.global_position = marque.global_position
	return goutte


## Une porte laisse un jour en bas : sa collision devient une boîte pleine
## (une surface fine se laisse traverser) qui commence `jeu` au-dessus du bas
## de la porte. Le visuel garde un jour fin ; la flaque, plate, s'y glisse.
## Un objet qu'on pousse retient sa place de départ : la touche R l'y remet
## (poussé dans la lumière, on ne pourrait plus le saisir, la partie serait
## bloquée). Une mort ne le déplace pas.
const GROUPE_DEPLACABLES := &"objets_deplacables"


static func retenir_depart(corps: Node3D) -> void:
	corps.set_meta(&"depart", corps.global_transform)
	corps.add_to_group(GROUPE_DEPLACABLES)


static func remettre_les_objets(arbre: SceneTree) -> void:
	for n in arbre.get_nodes_in_group(GROUPE_DEPLACABLES):
		var corps := n as Node3D
		if corps and corps.has_meta(&"depart"):
			corps.global_transform = corps.get_meta(&"depart")
			if corps is CharacterBody3D:
				(corps as CharacterBody3D).velocity = Vector3.ZERO


static func degager_dessous(porte: MeshInstance3D, jeu: float) -> void:
	if porte == null:
		return
	var b := porte.get_aabb()
	var boite := BoxShape3D.new()
	boite.size = Vector3(b.size.x, b.size.y - jeu, b.size.z)
	var milieu := b.get_center() + Vector3.UP * (jeu * 0.5)
	for forme in porte.find_children("*", "CollisionShape3D", true, false):
		var cs := forme as CollisionShape3D
		var corps := cs.get_parent() as Node3D
		cs.shape = boite
		cs.transform = Transform3D(Basis.IDENTITY, corps.transform.affine_inverse() * milieu)


## Les murs et plafond « fantômes » (extra Blender `fantome` : ombres
## seulement, côté caméra) ferment la pièce pour les lumières. Mais une
## lumière qui vient d'en haut sans source nette (le renvoi de la pièce)
## serait toute cachée par le plafond : pour `lumieres`, les fantômes ne font
## pas d'ombre, ni à l'écran (couche de rendu à part, exclue de leurs
## projeteurs d'ombre) ni pour le capteur (`capteur_ignore`).
func separer_fantomes(lumieres: Array) -> void:
	var ignores: Array = []
	for g in find_children("*", "GeometryInstance3D", true, false):
		var geo := g as GeometryInstance3D
		if geo.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			geo.layers = COUCHE_FANTOMES
			ignores.append_array(geo.find_children("*", "CollisionObject3D", false, false))
	for l in lumieres:
		var lumiere := l as Light3D
		if lumiere:
			lumiere.shadow_caster_mask = 0xFFFFF & ~COUCHE_FANTOMES
			lumiere.set_meta(&"capteur_ignore", ignores)


## Éteint (ou rallume) ce qui brille sur `mesh` : ses surfaces émissives
## passent à une copie sans émission, un peu plus sombre (une ampoule froide).
static func eteindre_emission(mesh: MeshInstance3D, eteint := true) -> void:
	if mesh == null or mesh.mesh == null:
		return
	for s in mesh.mesh.get_surface_count():
		var m := mesh.mesh.surface_get_material(s) as StandardMaterial3D
		if m == null or not m.emission_enabled:
			continue
		if not eteint:
			mesh.set_surface_override_material(s, null)
			continue
		var froid := m.duplicate() as StandardMaterial3D
		froid.emission_enabled = false
		froid.albedo_color = m.albedo_color.darkened(0.55)
		mesh.set_surface_override_material(s, froid)


## Pose shaders/vue_fenetre.gdshader sur une vitre du décor : le dehors en
## profondeur (parallaxe), la pluie qui tombe dehors et coule sur la vitre.
## La vitre est un pavé mince du mur du fond, ses UV couvrent la fenêtre ;
## sa face vers la pièce regarde +z (repère du maillage). Rendu seulement :
## une émission n'éclaire rien.
static func poser_vue(vitre: MeshInstance3D, fond: Texture2D, fond_eteint: Texture2D = null,
		force := 0.3, proche: Texture2D = null) -> ShaderMaterial:
	var vue := ShaderMaterial.new()
	vue.shader = preload("res://shaders/vue_fenetre.gdshader")
	vue.set_shader_parameter(&"fond", fond)
	vue.set_shader_parameter(&"fond_eteint", fond_eteint if fond_eteint else fond)
	vue.set_shader_parameter(&"perron", 1.0)
	vue.set_shader_parameter(&"force", force)
	var boite := vitre.get_aabb()
	vue.set_shader_parameter(&"taille", Vector2(boite.size.x, boite.size.y))
	var b := vitre.global_basis.orthonormalized()
	vue.set_shader_parameter(&"axe_droite", b.x)
	vue.set_shader_parameter(&"axe_haut", b.y)
	vue.set_shader_parameter(&"normale", b.z)
	vue.set_shader_parameter(&"centre_monde", centre(vitre))
	if proche:
		vue.set_shader_parameter(&"proche", proche)
		vue.set_shader_parameter(&"a_proche", true)
	vitre.material_override = vue
	_vitre_pleine(vitre)
	return vue


## On ne traverse pas une vitre. La lumière, si : ce corps n'est pas un occulteur.
static func _vitre_pleine(vitre: MeshInstance3D) -> void:
	var boite := vitre.get_aabb()
	var corps := StaticBody3D.new()
	corps.name = "Vitre_Pleine"
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = 0
	var forme := CollisionShape3D.new()
	var pave := BoxShape3D.new()
	pave.size = boite.size.max(Vector3.ONE * 0.04)
	forme.shape = pave
	forme.position = boite.get_center()
	corps.add_child(forme)
	vitre.add_child(corps)


## Centre global d'un MeshInstance3D.
static func centre(mesh: MeshInstance3D) -> Vector3:
	return mesh.global_transform * mesh.get_aabb().get_center()
