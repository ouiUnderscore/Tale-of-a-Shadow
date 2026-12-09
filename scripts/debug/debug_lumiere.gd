class_name DebugLumiere
extends Node
## Outils de debug de la lumière, à ajouter à une pièce (la salle 5 l'installe).
##
## Les pièces de test l'installent toutes, masqué : F1 l'affiche (test_level.gd).
## Les raccourcis ne marchent que panneau affiché ; le masquer coupe les outils.
##
##   F2 : invincible (la brûlure est mesurée et affichée, l'encre ne baisse pas)
##   F3 : carte de lumière au sol (bleu = noir total, gris sombre = pénombre,
##        jaune -> rouge = brûlure de plus en plus rapide ; se met à jour en
##        continu, suit les réglages du panneau)
##   F4 : rayons du capteur (vert = la lampe atteint le point, rouge = bloqué)
##
## Le panneau montre la lumière reçue, l'état, l'encre, une courbe des
## dernières secondes, la part de chaque lampe (et combien de points du
## capteur elle atteint), et permet de régler à la souris les seuils de
## l'ombre, l'énergie de chaque lampe (ou l'éteindre), et de se téléporter.
##
## Usage :
##     var debug := DebugLumiere.new()
##     debug.ombre = _shadow
##     debug.zone_carte = Rect2(-8, -5, 16, 10)   # x, z, largeur, profondeur
##     debug.postes = {"Abri": Vector3(-5, 0, -1)}
##     add_child(debug)

@export var ombre: ShadowController
## Zone couverte par la carte de lumière (x, z, largeur, profondeur), en mètres.
@export var zone_carte := Rect2(-8, -5, 16, 10)
## Côté d'une case de la carte, en mètres.
@export var cellule_carte := 0.4
## Hauteur d'où l'on cherche le sol de chaque case (rayon vers le bas).
@export var hauteur_carte := 6.0
## Postes de téléportation : nom -> position.
@export var postes: Dictionary = {}
## Durée affichée par la courbe, en secondes.
@export var duree_courbe := 6.0
## Panneau affiché (et outils actifs).
var panneau_visible := false:
	set(value):
		panneau_visible = value
		if _panneau:
			_panneau.visible = value
			if not value:
				for c: CheckBox in _cases_outils.values():
					c.button_pressed = false

const COULEUR_NOIR := Color(0.12, 0.18, 0.75)
const COULEUR_PENOMBRE := Color(0.22, 0.23, 0.27)
const COULEUR_BRULE_MIN := Color(1.0, 0.85, 0.2)
const COULEUR_BRULE_MAX := Color(1.0, 0.1, 0.05)

var _capteur: LightSensor
var _couche: CanvasLayer
var _panneau: Control
var _jauge: Control
var _courbe: Control
var _etat: Label
var _lignes_lampes := {}  ## Light3D ou RenvoiPiece -> {check, slider, valeur, part}
var _cases_outils := {}   ## nom -> CheckBox
var _historique_lumiere := PackedFloat32Array()
var _historique_encre := PackedFloat32Array()

var _carte: MultiMeshInstance3D
var _carte_points: Array[Vector3] = []
var _carte_index := 0
## Dernière intensité mesurée par case (-1 = pas de sol), lisible par les tests.
var carte_valeurs := PackedFloat32Array()
## Nombre de rayons tracés à la dernière image.
var rayons_dessines := 0
var _rayons: MeshInstance3D
var _rayons_mesh: ImmediateMesh


func _ready() -> void:
	if ombre == null:
		push_warning("DebugLumiere : pas d'ombre.")
		return
	_capteur = ombre.get_node("LightSensor") as LightSensor
	_construire_panneau()
	_construire_carte()
	_construire_rayons()
	panneau_visible = panneau_visible


func _unhandled_input(event: InputEvent) -> void:
	if not panneau_visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_F2: _basculer("Invincible")
		KEY_F3: _basculer("Carte de lumière")
		KEY_F4: _basculer("Rayons du capteur")
		_: return
	get_viewport().set_input_as_handled()


func _basculer(nom: String) -> void:
	var c: CheckBox = _cases_outils[nom]
	c.button_pressed = not c.button_pressed


func _physics_process(_delta: float) -> void:
	if ombre == null or not panneau_visible:
		return
	_historique_lumiere.append(ombre.light_level)
	_historique_encre.append(ombre.ink)
	var max_points := int(duree_courbe * Engine.physics_ticks_per_second)
	if _historique_lumiere.size() > max_points:
		_historique_lumiere = _historique_lumiere.slice(-max_points)
		_historique_encre = _historique_encre.slice(-max_points)
	if _carte.visible:
		_rafraichir_carte(maxi(_carte_points.size() / 30, 1))


func _process(_delta: float) -> void:
	if ombre == null or not panneau_visible:
		return
	var details := []
	_capteur.measure_at(ombre.global_position, details)
	_mettre_a_jour_textes(details)
	if _rayons.visible:
		_dessiner_rayons(details)
	_jauge.queue_redraw()
	_courbe.queue_redraw()


# --- Panneau ----------------------------------------------------------------

func _construire_panneau() -> void:
	_couche = CanvasLayer.new()
	_couche.name = "DebugLumiere"
	_couche.layer = 5
	add_child(_couche)
	var fond := PanelContainer.new()
	fond.anchor_left = 1.0
	fond.anchor_right = 1.0
	fond.anchor_bottom = 1.0
	fond.offset_left = -400.0
	fond.offset_right = -12.0
	fond.offset_top = 12.0
	fond.offset_bottom = -12.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.62)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	fond.add_theme_stylebox_override(&"panel", style)
	_couche.add_child(fond)
	_panneau = fond
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fond.add_child(defile)
	var boite := VBoxContainer.new()
	boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boite.add_theme_constant_override(&"separation", 4)
	defile.add_child(boite)

	_titre(boite, "LUMIÈRE  (F1 : masquer)")
	_jauge = Control.new()
	_jauge.custom_minimum_size = Vector2(0, 20)
	_jauge.draw.connect(_dessiner_jauge)
	boite.add_child(_jauge)
	_etat = Label.new()
	_etat.add_theme_font_size_override(&"font_size", 15)
	boite.add_child(_etat)
	_courbe = Control.new()
	_courbe.custom_minimum_size = Vector2(0, 90)
	_courbe.draw.connect(_dessiner_courbe)
	boite.add_child(_courbe)

	_titre(boite, "OUTILS")
	for nom in ["Invincible", "Carte de lumière", "Rayons du capteur"]:
		var c := CheckBox.new()
		c.text = "%s  (%s)" % [nom, {"Invincible": "F2", "Carte de lumière": "F3", "Rayons du capteur": "F4"}[nom]]
		c.focus_mode = Control.FOCUS_NONE
		c.add_theme_font_size_override(&"font_size", 14)
		c.toggled.connect(_sur_outil.bind(nom))
		boite.add_child(c)
		_cases_outils[nom] = c
	if not postes.is_empty():
		var ligne := HFlowContainer.new()
		for nom in postes:
			var b := Button.new()
			b.text = nom
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override(&"font_size", 13)
			b.pressed.connect(_teleporter.bind(postes[nom]))
			ligne.add_child(b)
		boite.add_child(ligne)

	_titre(boite, "SEUILS DE L'OMBRE")
	_curseur(boite, "Noir total sous", ombre, &"seuil_ombre_totale", 0.0, 0.2, 0.002)
	_curseur(boite, "Brûle au-dessus de", ombre, &"seuil_brulure", 0.0, 1.0, 0.01)
	_curseur(boite, "Lumière de référence", ombre, &"lumiere_reference", 0.05, 5.0, 0.05)
	_curseur(boite, "Mort en (s) à la référence", ombre, &"light_death_time", 0.1, 5.0, 0.1)
	_curseur(boite, "Fonte max (×)", ombre, &"brulure_max", 1.0, 10.0, 0.5)
	_curseur(boite, "Regonflement (s)", ombre, &"regen_time", 0.1, 5.0, 0.1)

	_titre(boite, "LAMPES  (part · points du capteur atteints)")
	for light in get_tree().get_nodes_in_group(LightSensor.LIGHT_GROUP):
		if light is Light3D or light is RenvoiPiece:
			_ligne_lampe(boite, light as Node3D)


func _titre(parent: Control, texte: String) -> void:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override(&"font_size", 13)
	l.add_theme_color_override(&"font_color", Color(0.65, 0.75, 1.0))
	parent.add_child(l)


## Curseur lié à une propriété d'un objet (lecture et écriture directes).
func _curseur(parent: Control, nom: String, cible: Object, propriete: StringName,
		mini: float, maxi: float, pas: float) -> HSlider:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", 13)
	parent.add_child(l)
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxf(maxi, float(cible.get(propriete)))
	s.step = pas
	s.value = float(cible.get(propriete))
	s.focus_mode = Control.FOCUS_NONE
	var maj := func(v: float) -> void:
		cible.set(propriete, v)
		l.text = "%s : %.3f" % [nom, v]
	s.value_changed.connect(maj)
	maj.call(s.value)
	parent.add_child(s)
	return s


func _ligne_lampe(parent: Control, light: Node3D) -> void:
	var tete := HBoxContainer.new()
	var c := CheckBox.new()
	c.text = String(light.name)
	c.button_pressed = light.visible
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override(&"font_size", 13)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.toggled.connect(func(on: bool): light.visible = on)
	tete.add_child(c)
	var part := Label.new()
	part.add_theme_font_size_override(&"font_size", 13)
	tete.add_child(part)
	parent.add_child(tete)
	var maxi := maxf(float(light.get(&"light_energy")) * 3.0, 1.0)
	var s := _curseur(parent, "  énergie", light, &"light_energy", 0.0, maxi, maxi / 100.0)
	_lignes_lampes[light] = {"check": c, "slider": s, "part": part}


func _mettre_a_jour_textes(details: Array) -> void:
	var s := ombre
	var etat: String
	if s.is_dead:
		etat = "DISPARUE  (R pour recommencer)"
	elif s.is_lit:
		etat = "BRÛLE  ×%.2f  (disparition en %.1f s)" % [s.burn, s.light_death_time / maxf(s.burn, 0.0001)]
	elif s.is_in_total_darkness():
		etat = "NOIR TOTAL  (transformation possible)"
	else:
		etat = "PÉNOMBRE  (sans danger)"
	if s.invincible:
		etat += "  [invincible]"
	_etat.text = "Lumière reçue  %.3f\n%s\nEncre  %d %%   ·   forme %s" % [
		s.light_level, etat, roundi(s.ink * 100.0),
		"humaine" if s.form == ShadowController.Form.HUMAN else "flaque"]
	for d in details:
		var ligne: Dictionary = _lignes_lampes.get(d.light, {})
		if ligne.is_empty():
			continue
		(ligne.part as Label).text = "%.3f · %d/5" % [d.level, d.points]
		var c: CheckBox = ligne.check
		var lampe := d.light as Node3D
		if c.button_pressed != lampe.visible:
			c.set_pressed_no_signal(lampe.visible)
		var sl: HSlider = ligne.slider
		var energie := float(lampe.get(&"light_energy"))
		if not is_equal_approx(sl.value, energie):
			sl.max_value = maxf(sl.max_value, energie)
			sl.set_value_no_signal(energie)


func _sur_outil(on: bool, nom: String) -> void:
	match nom:
		"Invincible":
			ombre.invincible = on
		"Carte de lumière":
			_carte.visible = on
			if on:
				_rafraichir_carte(_carte_points.size())
		"Rayons du capteur":
			_rayons.visible = on
			if not on:
				_rayons_mesh.clear_surfaces()


func _teleporter(pos: Vector3) -> void:
	if ombre.is_dead:
		ombre.respawn()
	ombre.global_position = pos
	ombre.velocity = Vector3.ZERO


# --- Jauge et courbe ----------------------------------------------------------

## Position (0..1) d'une intensité sur l'échelle logarithmique 0,001 -> 10.
static func _echelle(v: float) -> float:
	return clampf((log(maxf(v, 0.001)) / log(10.0) + 3.0) / 4.0, 0.0, 1.0)


func _dessiner_jauge() -> void:
	var w := _jauge.size.x
	var h := _jauge.size.y
	var x_noir := _echelle(ombre.seuil_ombre_totale) * w
	var x_brule := _echelle(ombre.seuil_brulure) * w
	var x_ref := _echelle(ombre.lumiere_reference) * w
	_jauge.draw_rect(Rect2(0, 0, x_noir, h), COULEUR_NOIR.darkened(0.4))
	_jauge.draw_rect(Rect2(x_noir, 0, x_brule - x_noir, h), COULEUR_PENOMBRE.darkened(0.3))
	_jauge.draw_rect(Rect2(x_brule, 0, w - x_brule, h), COULEUR_BRULE_MIN.lerp(COULEUR_BRULE_MAX, 0.5).darkened(0.2))
	_jauge.draw_line(Vector2(x_ref, 0), Vector2(x_ref, h), Color(1, 1, 1, 0.5), 1.0)
	var x := _echelle(ombre.light_level) * w
	_jauge.draw_rect(Rect2(x - 2, -3, 4, h + 6), Color.WHITE)


## Courbe des dernières secondes : lumière (blanc, échelle logarithmique,
## lignes des seuils) et encre (bleu, 0 en bas, 1 en haut).
func _dessiner_courbe() -> void:
	var w := _courbe.size.x
	var h := _courbe.size.y
	_courbe.draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.05))
	for seuil in [ombre.seuil_ombre_totale, ombre.seuil_brulure]:
		var y := h * (1.0 - _echelle(seuil))
		_courbe.draw_line(Vector2(0, y), Vector2(w, y), Color(1, 1, 1, 0.2), 1.0)
	var n := _historique_lumiere.size()
	if n < 2:
		return
	var max_points := duree_courbe * Engine.physics_ticks_per_second
	var lumiere := PackedVector2Array()
	var encre := PackedVector2Array()
	for i in n:
		var x := w - (n - 1 - i) / max_points * w
		lumiere.append(Vector2(x, h * (1.0 - _echelle(_historique_lumiere[i]))))
		encre.append(Vector2(x, h * (1.0 - _historique_encre[i])))
	_courbe.draw_polyline(encre, Color(0.4, 0.6, 1.0, 0.9), 2.0)
	_courbe.draw_polyline(lumiere, Color.WHITE, 1.5)


# --- Carte de lumière ---------------------------------------------------------

func _construire_carte() -> void:
	var nx := maxi(ceili(zone_carte.size.x / cellule_carte), 1)
	var nz := maxi(ceili(zone_carte.size.y / cellule_carte), 1)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * cellule_carte * 0.92
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = nx * nz
	_carte = MultiMeshInstance3D.new()
	_carte.name = "CarteLumiere"
	_carte.multimesh = mm
	_carte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carte.visible = false
	add_child(_carte)
	for iz in nz:
		for ix in nx:
			var p := Vector3(zone_carte.position.x + (ix + 0.5) * cellule_carte, 0.0,
					zone_carte.position.y + (iz + 0.5) * cellule_carte)
			_carte_points.append(p)
			carte_valeurs.append(-1.0)
			mm.set_instance_transform(_carte_points.size() - 1, Transform3D(Basis(), p))
			mm.set_instance_color(_carte_points.size() - 1, Color(0, 0, 0, 0))


## Met à jour `nombre` cases (à tour de rôle, pour étaler le coût sur plusieurs
## images). Chaque case se pose sur la surface la plus basse trouvée sous elle.
func _rafraichir_carte(nombre: int) -> void:
	var space := ombre.get_world_3d().direct_space_state
	var mm := _carte.multimesh
	var exclus: Array[RID] = [ombre.get_rid()]
	for i in mini(nombre, _carte_points.size()):
		var k := _carte_index
		_carte_index = (_carte_index + 1) % _carte_points.size()
		var p := _carte_points[k]
		# Surface la plus basse sous la case (le sol, pas le toit d'un abri).
		var ignores := exclus.duplicate()
		var trouve := false
		var sol := Vector3.ZERO
		for essai in 4:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * hauteur_carte, p + Vector3.DOWN, 0xFFFFFFFF, ignores)
			var r := space.intersect_ray(q)
			if r.is_empty():
				break
			trouve = true
			sol = r.position
			ignores.append(r.rid)
		if not trouve:
			carte_valeurs[k] = -1.0
			mm.set_instance_color(k, Color(0, 0, 0, 0))
			continue
		var v := _capteur.measure_at(sol)
		carte_valeurs[k] = v
		mm.set_instance_transform(k, Transform3D(Basis(), sol + Vector3.UP * 0.02))
		mm.set_instance_color(k, _couleur_lumiere(v))


func _couleur_lumiere(v: float) -> Color:
	var c: Color
	if v < ombre.seuil_ombre_totale:
		c = COULEUR_NOIR
	elif v <= ombre.seuil_brulure:
		c = COULEUR_PENOMBRE
	else:
		var exces := (v - ombre.seuil_brulure) / maxf(ombre.lumiere_reference - ombre.seuil_brulure, 0.0001)
		# Racine : les brûlures faibles se distinguent aussi entre elles.
		c = COULEUR_BRULE_MIN.lerp(COULEUR_BRULE_MAX, sqrt(clampf(exces / ombre.brulure_max, 0.0, 1.0)))
	c.a = 0.55
	return c


# --- Rayons du capteur --------------------------------------------------------

func _construire_rayons() -> void:
	_rayons_mesh = ImmediateMesh.new()
	_rayons = MeshInstance3D.new()
	_rayons.name = "RayonsCapteur"
	_rayons.mesh = _rayons_mesh
	_rayons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	_rayons.material_override = mat
	_rayons.visible = false
	add_child(_rayons)


func _dessiner_rayons(details: Array) -> void:
	_rayons_mesh.clear_surfaces()
	var lignes := 0
	for d in details:
		lignes += (d.rayons as Array).size()
	rayons_dessines = lignes
	if lignes == 0:
		return
	_rayons_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for d in details:
		for r in d.rayons:
			var point: Vector3 = r[0]
			var origine: Vector3 = r[1]
			# Lumière directionnelle : son rayon part de très loin, on en montre 3 m.
			if point.distance_to(origine) > 20.0:
				origine = point + (origine - point).normalized() * 3.0
			_rayons_mesh.surface_set_color(Color(0.2, 1.0, 0.3) if r[2] else Color(1.0, 0.2, 0.2))
			_rayons_mesh.surface_add_vertex(point)
			_rayons_mesh.surface_add_vertex(origine)
	_rayons_mesh.surface_end()
