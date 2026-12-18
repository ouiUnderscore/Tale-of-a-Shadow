@tool
extends EditorScenePostImport
## Post-import générique des pièces de la maison (couloir, cuisine...),
## exportées par tools/blender/export_piece.py. La chambre garde le sien
## (chambre_post_import.gd).
##
## Tout se règle dans Blender, par les propriétés personnalisées des objets
## (extras glTF, métadonnée « extras » côté Godot) :
##   fantome        murs / plafond côté caméra : ombres seulement, invisibles ;
##   sans_ombre     ne projette pas d'ombre (vitre, abat-jour...) ;
##   sans_collision décor seulement (cadres, plinthes, rampe, câbles...) ;
##   non_adherent   l'ombre ne peut pas s'y plaquer (vitre, barrière...) ;
##   traversable    tissu (rideau) : fait de l'ombre, aussi pour le capteur,
##                  mais l'ombre passe au travers (couche occulteur seule) ;
##   coupe          n : rendu sur la couche de coupe n (bit COUCHE_COUPE + n) ;
##                  les caméras qui l'excluent de leur cull_mask voient à
##                  travers (le mur garde son ombre et sa collision) ;
##   hors_maison    doublon d'une pièce voisine (mur, porte) : retiré quand
##                  les pièces sont assemblées dans la maison (méta) ;
##   lumiere        lumière du jeu (groupe shadow_light, mesurée par
##                  LightSensor) ; energie, portee, attenuation, brouillard ;
##   scene_suivante, entree (ZONE_Sortie_*) : sortie vers la pièce suivante ;
##                  flaque_seulement, par_hote : qui peut la prendre.
## Les ZONE_* (plans au sol) deviennent des Area3D ; une sortie reçoit le
## script ExitZone. Couches physiques : les mêmes que la chambre.

const PHYS_MONDE := 1       # l'ombre se cogne dedans
const PHYS_OCCULTEUR := 2   # bloque les rayons lumière -> ombre
const PHYS_JOUEUR := 4      # le corps de l'ombre
const PHYS_DECOR := 8       # décor fixe

## Plus fin que ça et posé au sol (tapis) : on marche dessus par ses bords.
const EPAISSEUR_FRANCHISSABLE := 0.03
const RAMPE_BORD := 0.08
const HAUTEUR_ZONE := 0.4
## Couches de rendu des coupes : coupe n -> bit (COUCHE_COUPE + n).
const COUCHE_COUPE := 10
const SORTIE := preload("res://scripts/levels/exit_zone.gd")


func _post_import(scene: Node) -> Object:
	var zones: Array[Node3D] = []
	_traiter(scene, scene, zones)
	for z in zones:
		_convertir_zone(z, scene)
	return scene


func _extras(node: Node) -> Dictionary:
	var ex: Variant = node.get_meta(&"extras", {})
	return ex if ex is Dictionary else {}


func _vrai(ex: Dictionary, cle: String) -> bool:
	return ex.has(cle) and bool(ex[cle])


func _traiter(node: Node, racine: Node, zones: Array[Node3D]) -> void:
	var nom := String(node.name)
	var ex := _extras(node)
	var enfants := node.get_children()

	if nom.begins_with("ZONE_") and node is Node3D:
		zones.append(node)
		return

	if _vrai(ex, "hors_maison"):
		node.set_meta(&"hors_maison", true)
	if node is MeshInstance3D:
		var geo := node as MeshInstance3D
		if ex.has("coupe"):
			geo.layers = 1 << (COUCHE_COUPE + int(ex["coupe"]))
		if _vrai(ex, "fantome"):
			geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if _vrai(ex, "sans_ombre"):
			geo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _vrai(ex, "traversable"):
			_ajouter_occulteur(geo, racine)
		elif not _vrai(ex, "sans_collision"):
			_ajouter_collision(geo, racine, not _vrai(ex, "sans_ombre"), _vrai(ex, "non_adherent"))

	if nom.begins_with("OBJ_") and node.get_parent() and not String(node.get_parent().name).begins_with("OBJ_"):
		node.add_to_group(&"manipulables", true)

	if node is Light3D:
		# L'exportateur glTF peut poser les propriétés sur un nœud parent.
		var lex := ex if not ex.is_empty() else _extras(node.get_parent())
		_regler_lumiere(node as Light3D, lex)

	for enfant in enfants:
		_traiter(enfant, racine, zones)


func _regler_lumiere(l: Light3D, ex: Dictionary) -> void:
	l.shadow_enabled = true
	l.shadow_blur = 1.0
	if ex.has("energie"):
		l.light_energy = float(ex["energie"])
	if ex.has("brouillard"):
		l.light_volumetric_fog_energy = float(ex["brouillard"])
	if l is OmniLight3D:
		var o := l as OmniLight3D
		if ex.has("portee"):
			o.omni_range = float(ex["portee"])
		if ex.has("attenuation"):
			o.omni_attenuation = float(ex["attenuation"])
		o.light_size = 0.02
	elif l is SpotLight3D:
		var s := l as SpotLight3D
		if ex.has("portee"):
			s.spot_range = float(ex["portee"])
		if ex.has("attenuation"):
			s.spot_attenuation = float(ex["attenuation"])
	elif l is DirectionalLight3D:
		var d := l as DirectionalLight3D
		d.light_angular_distance = 1.5
		d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		d.directional_shadow_max_distance = 16.0
	if _vrai(ex, "lumiere"):
		l.add_to_group(&"shadow_light", true)   # LightSensor (ShadowController)
		l.add_to_group(&"lumieres_mortelles", true)


func _ajouter_collision(geo: MeshInstance3D, racine: Node, occulteur: bool, non_adherent: bool) -> void:
	if geo.mesh == null:
		return
	var aabb := geo.mesh.get_aabb()
	var global := _transform_global(geo)
	var couches := 0
	if aabb.size.y * global.basis.get_scale().y >= EPAISSEUR_FRANCHISSABLE:
		couches |= PHYS_MONDE | PHYS_DECOR
	elif _pose_au_sol(geo, racine):
		_ajouter_dessus_franchissable(geo, racine)
	if occulteur:
		couches |= PHYS_OCCULTEUR
	if couches == 0:
		return
	var corps := StaticBody3D.new()
	corps.name = "Collision"
	corps.collision_layer = couches
	corps.collision_mask = 0
	if non_adherent:
		corps.add_to_group(&"non_adherent", true)
	var forme := CollisionShape3D.new()
	forme.name = "Forme"
	forme.shape = geo.mesh.create_trimesh_shape()
	corps.add_child(forme)
	geo.add_child(corps)
	corps.owner = racine
	forme.owner = racine


## Un tissu : il arrête les rayons du capteur (couche occulteur), pas l'ombre.
func _ajouter_occulteur(geo: MeshInstance3D, racine: Node) -> void:
	if geo.mesh == null:
		return
	var corps := StaticBody3D.new()
	corps.name = "Collision"
	corps.collision_layer = PHYS_OCCULTEUR
	corps.collision_mask = 0
	var forme := CollisionShape3D.new()
	forme.name = "Forme"
	forme.shape = geo.mesh.create_trimesh_shape()
	corps.add_child(forme)
	geo.add_child(corps)
	corps.owner = racine
	forme.owner = racine


## Objet fin : posé sur un sol (pas en l'air, comme une étagère) ?
func _pose_au_sol(geo: MeshInstance3D, racine: Node) -> bool:
	var bas := (_transform_global(geo) * geo.mesh.get_aabb()).position.y
	# Sol de l'étage (0) ou du rez-de-chaussée, à quelques centimètres près :
	# on cherche un autre maillage dont le dessus est juste sous l'objet.
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		if m == geo or (m as MeshInstance3D).mesh == null:
			continue
		var b := _transform_global(m) * (m as MeshInstance3D).mesh.get_aabb()
		if absf(b.end.y - bas) < 0.02 and b.size.y >= EPAISSEUR_FRANCHISSABLE:
			return true
	return false


## Un sol à bords en pente (enveloppe convexe dont le dessus est rentré de
## RAMPE_BORD), sur lequel l'ombre marche.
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


## Remplace un plan ZONE_* par une Area3D de même empreinte au sol ; une
## sortie (extras scene_suivante) reçoit le script ExitZone.
func _convertir_zone(plan: Node3D, racine: Node) -> void:
	var ex := _extras(plan)
	var aabb := AABB(_transform_global(plan).origin, Vector3.ZERO)
	if plan is MeshInstance3D and (plan as MeshInstance3D).mesh:
		aabb = _transform_global(plan) * (plan as MeshInstance3D).mesh.get_aabb()
	var zone := Area3D.new()
	zone.name = plan.name
	zone.collision_layer = 0
	zone.collision_mask = PHYS_JOUEUR
	zone.monitorable = false
	zone.position = aabb.get_center() + Vector3(0, HAUTEUR_ZONE * 0.5, 0)
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var boite := BoxShape3D.new()
	boite.size = Vector3(maxf(aabb.size.x, 0.1), HAUTEUR_ZONE, maxf(aabb.size.z, 0.1))
	forme.shape = boite
	zone.add_child(forme)
	if ex.has("scene_suivante"):
		zone.set_script(SORTIE)
		zone.monitoring = false
		zone.set(&"scene_suivante", String(ex["scene_suivante"]))
		zone.set(&"entree_suivante", StringName(String(ex.get("entree", ""))))
		zone.set(&"flaque_seulement", _vrai(ex, "flaque_seulement"))
		zone.set(&"par_hote", _vrai(ex, "par_hote"))
	var parent := plan.get_parent()
	var index := plan.get_index()
	parent.remove_child(plan)
	plan.free()
	parent.add_child(zone)
	parent.move_child(zone, index)
	zone.owner = racine
	forme.owner = racine
	zone.add_to_group(&"zones", true)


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
