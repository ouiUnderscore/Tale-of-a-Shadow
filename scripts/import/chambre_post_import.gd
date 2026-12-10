@tool
extends EditorScenePostImport
## Post-import de chambre.glb (exporté par tools/blender/export_chambre.py).
##
## Reproduit côté Godot ce que le glTF ne transporte pas :
## - murs / plafond « fantômes » : projettent des ombres mais invisibles caméra ;
## - objets sans ombre dans Blender (vitre, abat-jour, ampoule...) ;
## - light linking Blender : les objets au sol passent sur la couche de rendu 2,
##   que les lumières d'appoint (light_cull_mask = 1) n'éclairent pas ;
## - collisions : un StaticBody3D par mesh du décor (couche MONDE pour l'ombre,
##   couche OCCULTEUR pour les rayons de détection de lumière) ;
## - tiroirs du bureau : un volume plein par tiroir, pour servir de marches ;
## - objets physiques : chaque livre de la pile est un RigidBody3D libre,
##   la lampe entière en est un aussi (elle tombe avec son spot) ;
## - zones ZONE_* converties en Area3D ;
## - réglages de la lampe (2700K) et de la lune.

const COUCHE_SOL := 2  # bit 2 de VisualInstance3D.layers

const PHYS_MONDE := 1       # l'ombre se cogne dedans
const PHYS_OCCULTEUR := 2   # bloque les rayons lumière -> ombre
const PHYS_JOUEUR := 4      # le corps de l'ombre
const PHYS_DECOR := 8       # décor fixe (la lampe en chute ne collisionne qu'avec lui)
const PHYS_LAMPE := 16      # la lampe : ni les livres ni l'ombre-goutte ne la poussent

## Murs et plafond qui ne doivent servir qu'à bloquer la lumière.
const FANTOMES := ["SET_Plafond", "SET_Mur_Avant_Fantome", "SET_Mur_Droit_Fantome"]

## visible_shadow = False dans Blender.
const SANS_OMBRE := [
	"SET_Fenetre_Vitre", "OBJ_Lampe_Abatjour", "OBJ_Lampe_Ampoule",
	"OBJ_Ombre", "LUM_Fente_Couloir",
]

## Pas de collision du tout (l'ombre elle-même, la fente lumineuse, l'enfant
## endormi, qui n'existe que dans le prologue : la tempête l'emporte).
const SANS_COLLISION := ["OBJ_Ombre", "LUM_Fente_Couloir", "SET_Lit_Enfant"]

## En dessous de cette épaisseur, un objet posé au sol (tapis, feuille)
## ne bloque pas l'ombre : elle monte dessus par ses bords en pente douce.
## (Sans ça, la tache, plus fine que le tapis, glisserait dessous et
## disparaîtrait à l'écran.)
const EPAISSEUR_FRANCHISSABLE := 0.03
## Largeur de la pente au bord d'un objet franchissable (8 cm pour 1,2 cm de
## tapis : ~9°, l'ombre la monte comme un sol).
const RAMPE_BORD := 0.08

## Hauteur des volumes de zone (les ZONE_* sont des plans au sol).
const HAUTEUR_ZONE := 0.4

## Objets exclus de LUM_Recepteurs_Silhouettes dans Blender :
## les contre-jours ne les touchent pas, pour garder les ombres au sol nettes.
const HORS_RECEPTEURS := [
	"SET_Sol", "SET_Tapis", "SET_Jouet_Toupie", "SET_Vetement_Pull",
	"SET_Bureau_Feuille_2", "OBJ_Ombre", "LUM_Fente_Couloir",
]

## Objets physiques.
const PILE := "OBJ_PileLivres"
const LAMPE := "OBJ_Lampe"
const MASSE_LIVRE := 0.45
const MASSE_LAMPE := 1.4
const TIROIR := "SET_Bureau_Tiroir_"

const COULEUR_2700K := Color(1.0, 0.65, 0.38)
const COULEUR_LUNE := Color(0.55, 0.66, 1.0)


func _post_import(scene: Node) -> Object:
	var zones: Array[MeshInstance3D] = []
	_traiter(scene, scene, zones)
	for z in zones:
		_convertir_zone(z, scene)
	_creer_marches_tiroirs(scene)
	var pile := scene.find_child(PILE, true, false)
	if pile:
		for livre in pile.get_children():
			if livre is MeshInstance3D:
				_livre_en_corps_rigide(livre as MeshInstance3D, scene)
	var lampe := scene.find_child(LAMPE, true, false)
	if lampe:
		_lampe_en_corps_rigide(lampe as Node3D, scene)
	return scene


func _traiter(node: Node, racine: Node, zones: Array[MeshInstance3D]) -> void:
	var nom := String(node.name)
	var enfants := node.get_children()

	if nom.begins_with("ZONE_") and node is MeshInstance3D:
		zones.append(node)
		return

	if node is MeshInstance3D:
		var geo := node as MeshInstance3D
		if nom in FANTOMES:
			geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if _commence_par(nom, SANS_OMBRE):
			geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _commence_par(nom, HORS_RECEPTEURS):
			geo.layers = COUCHE_SOL
		var physique := _commence_par(nom, [PILE, LAMPE]) or nom.begins_with(TIROIR)
		if not physique and not _commence_par(nom, SANS_COLLISION):
			_ajouter_collision(geo, racine, not _commence_par(nom, SANS_OMBRE))

	if nom.begins_with("OBJ_") and node.get_parent() and not String(node.get_parent().name).begins_with("OBJ_"):
		# Seulement la racine de chaque objet manipulable (OBJ_Lampe, OBJ_PileLivres, ...).
		node.add_to_group("manipulables", true)

	if node is SpotLight3D and nom == "LUM_Lampe":
		var spot := node as SpotLight3D
		spot.light_color = COULEUR_2700K
		spot.light_energy = 6.0
		spot.spot_range = 6.0
		spot.spot_attenuation = 1.2
		spot.spot_angle = 60.0
		spot.spot_angle_attenuation = 0.6
		spot.light_size = 0.04
		spot.shadow_enabled = true
		spot.shadow_bias = 0.02
		spot.shadow_blur = 1.0
		spot.light_volumetric_fog_energy = 6.0
		spot.add_to_group("lumieres_mortelles", true)
		spot.add_to_group("shadow_light", true)  # LightSensor (ShadowController)

	if node is DirectionalLight3D and nom == "LUM_Lune":
		var lune := node as DirectionalLight3D
		lune.light_color = COULEUR_LUNE
		lune.light_energy = 0.35
		lune.light_angular_distance = 1.5
		lune.shadow_enabled = true
		lune.shadow_blur = 1.0
		# Une seule cascade : la pièce est petite et la caméra fixe (gain GPU).
		lune.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		lune.directional_shadow_max_distance = 9.0
		lune.light_volumetric_fog_energy = 1.0
		lune.add_to_group("lumieres_mortelles", true)
		lune.add_to_group("shadow_light", true)  # LightSensor (ShadowController)

	if node is Camera3D and nom == "CAM_Chambre":
		(node as Camera3D).current = true

	for enfant in enfants:
		_traiter(enfant, racine, zones)


func _ajouter_collision(geo: MeshInstance3D, racine: Node, occulteur: bool) -> void:
	if geo.mesh == null:
		return
	var aabb := geo.mesh.get_aabb()
	var couches := 0
	if aabb.size.y * _transform_global(geo).basis.get_scale().y >= EPAISSEUR_FRANCHISSABLE:
		couches |= PHYS_MONDE | PHYS_DECOR
	elif (_transform_global(geo) * aabb).position.y < 0.02:
		# Posé au sol (tapis, traîne de rideau) : on marche dessus. Les objets
		# fins en hauteur (étagères, feuilles) restent traversables, comme avant.
		_ajouter_dessus_franchissable(geo, racine)
	if occulteur:
		couches |= PHYS_OCCULTEUR
	if couches == 0:
		return
	var corps := StaticBody3D.new()
	corps.name = "Collision"
	corps.collision_layer = couches
	corps.collision_mask = 0
	var forme := CollisionShape3D.new()
	forme.name = "Forme"
	forme.shape = geo.mesh.create_trimesh_shape()
	corps.add_child(forme)
	geo.add_child(corps)
	corps.owner = racine
	forme.owner = racine


## Objet fin : un sol à bords en pente (enveloppe convexe dont le dessus est
## rentré de RAMPE_BORD), sur lequel l'ombre marche.
func _ajouter_dessus_franchissable(geo: MeshInstance3D, racine: Node) -> void:
	var aabb := geo.mesh.get_aabb()
	var centre := aabb.get_center()
	var echelle := _transform_global(geo).basis.get_scale()
	var points := PackedVector3Array()
	for surface in geo.mesh.get_surface_count():
		for v: Vector3 in geo.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if v.y > centre.y:
				var d := Vector2(v.x - centre.x, v.z - centre.z)
				var longueur := Vector2(d.x * echelle.x, d.y * echelle.z).length()
				if longueur > 0.0001:
					var k := maxf(longueur - RAMPE_BORD, 0.0) / longueur
					v = Vector3(centre.x + d.x * k, v.y, centre.z + d.y * k)
			points.append(v)
	var corps := StaticBody3D.new()
	corps.name = "Dessus"
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = 0
	var forme := CollisionShape3D.new()
	forme.name = "Forme"
	var convexe := ConvexPolygonShape3D.new()
	convexe.points = points
	forme.shape = convexe
	corps.add_child(forme)
	geo.add_child(corps)
	corps.owner = racine
	forme.owner = racine


## Chaque tiroir ouvert devient un bloc plein (façade + côtés + fond) :
## une marche fiable pour la forme humaine, au lieu d'une boîte où tomber.
func _creer_marches_tiroirs(racine: Node) -> void:
	var blocs := {}
	for n in racine.find_children(TIROIR + "*", "MeshInstance3D", true, false):
		var numero := String(n.name).substr(TIROIR.length(), 1)
		var aabb: AABB = _transform_global(n) * (n as MeshInstance3D).mesh.get_aabb()
		blocs[numero] = (blocs[numero] as AABB).merge(aabb) if blocs.has(numero) else aabb
	for numero in blocs:
		var a: AABB = blocs[numero]
		var corps := StaticBody3D.new()
		corps.name = "SET_Bureau_Tiroir_%s_Marche" % numero
		corps.collision_layer = PHYS_MONDE | PHYS_OCCULTEUR | PHYS_DECOR
		corps.collision_mask = 0
		corps.position = a.get_center()
		var forme := CollisionShape3D.new()
		forme.name = "Forme"
		var boite := BoxShape3D.new()
		boite.size = a.size
		forme.shape = boite
		corps.add_child(forme)
		racine.add_child(corps)
		corps.owner = racine
		forme.owner = racine


func _livre_en_corps_rigide(livre: MeshInstance3D, racine: Node) -> void:
	var corps := _corps_rigide(livre.name, livre.transform, MASSE_LIVRE)
	var forme := CollisionShape3D.new()
	forme.name = "Forme"
	var aabb := livre.mesh.get_aabb()
	var boite := BoxShape3D.new()
	boite.size = aabb.size * Vector3(1.0, 0.985, 1.0)  # évite l'interpénétration initiale
	forme.shape = boite
	forme.position = aabb.get_center()
	corps.add_child(forme)
	corps.add_to_group("pile", true)
	corps.collision_mask = PHYS_MONDE | PHYS_LAMPE  # les livres rebondissent sur la lampe
	_remplacer(livre, corps, racine)
	livre.owner = null
	livre.transform = Transform3D.IDENTITY
	livre.name = "Mesh"
	corps.add_child(livre)
	_posseder(corps, racine)


func _lampe_en_corps_rigide(lampe: Node3D, racine: Node) -> void:
	var corps := _corps_rigide(lampe.name, lampe.transform, MASSE_LAMPE)
	# La lampe reste cinématique (sa chute est jouée par le niveau) ;
	# les livres et l'ombre la heurtent, elle ne réagit pas à leurs poussées.
	corps.collision_layer = PHYS_LAMPE | PHYS_OCCULTEUR
	corps.collision_mask = PHYS_DECOR
	for g in lampe.get_groups():
		corps.add_to_group(g, true)
	var enfants := lampe.get_children()
	_remplacer(lampe, corps, racine)
	for e in enfants:
		_desaproprier(e)
		e.get_parent().remove_child(e)
		corps.add_child(e)
		if e is MeshInstance3D and (e as MeshInstance3D).mesh:
			var forme := CollisionShape3D.new()
			forme.name = "Forme_" + String(e.name)
			forme.shape = (e as MeshInstance3D).mesh.create_convex_shape(true, true)
			forme.transform = (e as Node3D).transform
			corps.add_child(forme)
	lampe.free()
	_posseder(corps, racine)


func _corps_rigide(nom: StringName, t: Transform3D, masse: float) -> RigidBody3D:
	var corps := RigidBody3D.new()
	corps.name = nom
	corps.transform = t
	corps.mass = masse
	corps.collision_layer = PHYS_MONDE | PHYS_OCCULTEUR
	corps.collision_mask = PHYS_MONDE
	# Immobile tant que rien ne le touche (le niveau le libère au premier contact) :
	# une pile de 13 livres libres s'effondrerait toute seule au démarrage.
	corps.freeze = true
	corps.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	corps.continuous_cd = true
	var mat := PhysicsMaterial.new()
	mat.friction = 0.7
	mat.bounce = 0.05
	corps.physics_material_override = mat
	return corps


## Met « nouveau » à la place de « ancien » (même parent, même index).
## « ancien » est détaché mais pas libéré : l'appelant décide.
func _remplacer(ancien: Node, nouveau: Node, _racine: Node) -> void:
	var parent := ancien.get_parent()
	var index := ancien.get_index()
	var nom := ancien.name
	parent.remove_child(ancien)
	nouveau.name = nom
	parent.add_child(nouveau)
	parent.move_child(nouveau, index)


func _desaproprier(node: Node) -> void:
	node.owner = null
	for e in node.get_children():
		_desaproprier(e)


func _posseder(node: Node, racine: Node) -> void:
	node.owner = racine
	for e in node.get_children():
		_posseder(e, racine)


## Remplace un plan ZONE_* par une Area3D de même empreinte au sol.
func _convertir_zone(mesh: MeshInstance3D, racine: Node) -> void:
	var aabb := _transform_global(mesh) * mesh.mesh.get_aabb()
	var zone := Area3D.new()
	zone.name = mesh.name
	zone.collision_layer = 0
	zone.collision_mask = PHYS_JOUEUR
	zone.monitorable = false
	zone.position = aabb.get_center() + Vector3(0, HAUTEUR_ZONE * 0.5, 0)
	var forme := CollisionShape3D.new()
	forme.name = "Forme"
	var boite := BoxShape3D.new()
	boite.size = Vector3(aabb.size.x, HAUTEUR_ZONE, aabb.size.z)
	forme.shape = boite
	zone.add_child(forme)

	var parent := mesh.get_parent()
	var index := mesh.get_index()
	parent.remove_child(mesh)
	mesh.free()
	parent.add_child(zone)
	parent.move_child(zone, index)
	zone.owner = racine
	forme.owner = racine
	zone.add_to_group("zones", true)


## La scène n'est pas dans l'arbre pendant le post-import : global_transform
## n'est pas disponible, on remonte les parents à la main.
func _transform_global(node: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _commence_par(nom: String, prefixes: Array) -> bool:
	for p in prefixes:
		if nom == p or nom.begins_with(p + "_"):
			return true
	return false
