class_name PieceGrise
extends Piece
## Outils communs aux prototypes gris de la refonte (23/12) : des blocs pleins,
## posés aux cotes de la carte (tools/plans/carte_maison.py), et un message.
## Repère de la carte : x vers la droite, y vers la façade, en mètres ; `_m`
## le passe dans celui de la pièce (`origine` : le point de la carte où elle est).

var origine := Vector2.ZERO
## Par où l'on arrive dans la scène suivante de la refonte ; lu une fois.
static var venue: StringName = &""
var arrivee: StringName = &""


func _enter_tree() -> void:
	super()
	arrivee = venue
	venue = &""


## R recommence vraiment tout, d'où l'on est arrivé.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset_room"):
		get_viewport().set_input_as_handled()
		venue = arrivee
		get_tree().reload_current_scene()


## Passe à une autre scène de la refonte : un fondu, sans toucher à la partie.
func _changer_de_scene(scene: String, par: StringName) -> void:
	ombre.bloquer_commandes(3600.0)
	var calque := CanvasLayer.new()
	calque.layer = 50
	var noir := ColorRect.new()
	noir.color = Color(0, 0, 0, 0)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(noir)
	add_child(calque)
	var t := create_tween()
	t.tween_property(noir, "color:a", 1.0, 0.7)
	await t.finished
	venue = par
	get_tree().change_scene_to_file(scene)


func _m(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3(x - origine.x, h, -(y - origine.y))


func _message(texte: String, ancrage: Control.LayoutPreset, taille: int) -> Label:
	var calque := CanvasLayer.new()
	calque.layer = 6
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", taille)
	l.add_theme_color_override(&"font_color", Color(0.85, 0.87, 0.92))
	l.add_theme_color_override(&"font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override(&"outline_size", taille / 2)
	calque.add_child(l)
	add_child(calque)
	l.set_anchors_and_offsets_preset(ancrage, Control.PRESET_MODE_MINSIZE, 20)
	return l


## Un bloc plein entre deux coins (repère de la carte), de `h0` à `h1`.
func _bloc(nom: String, x0: float, x1: float, y0: float, y1: float, h0: float, h1: float,
		couleur: Color) -> MeshInstance3D:
	var b := _boite(nom, Vector3(x1 - x0, h1 - h0, y1 - y0), couleur)
	add_child(b)
	b.position = _m((x0 + x1) * 0.5, (y0 + y1) * 0.5, (h0 + h1) * 0.5)
	return b


func _boite(nom: String, taille: Vector3, couleur: Color, solide := true) -> MeshInstance3D:
	var maille := BoxMesh.new()
	maille.size = taille
	var forme := BoxShape3D.new()
	forme.size = taille
	return _objet(nom, maille, forme, couleur, (PHYS_MONDE | PHYS_OCCULTEUR) if solide else 0)


func _cylindre(nom: String, x: float, y: float, r: float, h: float, couleur: Color) -> void:
	var c := _rond(nom, r, h, couleur, PHYS_MONDE | PHYS_OCCULTEUR)
	add_child(c)
	c.position = _m(x, y, h * 0.5)


func _rond(nom: String, r: float, h: float, couleur: Color, couches: int) -> MeshInstance3D:
	var maille := CylinderMesh.new()
	maille.top_radius = r
	maille.bottom_radius = r
	maille.height = h
	var forme := CylinderShape3D.new()
	forme.radius = r
	forme.height = h
	return _objet(nom, maille, forme, couleur, couches)


func _objet(nom: String, maille: Mesh, forme: Shape3D, couleur: Color, couches: int) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.name = nom
	o.mesh = maille
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.roughness = 0.9
	o.material_override = mat
	if couches != 0:
		var corps := StaticBody3D.new()
		corps.collision_layer = couches
		corps.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = forme
		corps.add_child(cs)
		o.add_child(corps)
	return o


func _fantome(o: MeshInstance3D) -> void:
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _sphere(rayon: float) -> CollisionShape3D:
	var forme := CollisionShape3D.new()
	forme.name = "Shape"
	var s := SphereShape3D.new()
	s.radius = rayon
	forme.shape = s
	return forme
