extends Piece
## La cave (sous la cuisine) : le tableau électrique, un seul fusible.
## Conception : docs/maison_tutoriel.md (« Cave : le disjoncteur »).
##
## Décor : `assets/levels/cave/cave.glb` (Blender, `tools/blender/cave.py`).
## On arrive sous la porte de la cuisine, sur le palier (Entree_Cuisine).
##
## - Le faisceau du perron, par le soupirail, fait une bande qui brûle en
##   travers de la cave ; le ballon d'eau chaude y découpe son ombre, qui mène
##   au coin du tableau. Le renvoi (le sol éclairé, par le plafond) fait la
##   pénombre ailleurs ; un peu de la cuisine passe sous la porte.
## - Derrière le ballon, le seul noir total (de l'ampoule aussi) : on y prend
##   forme humaine, on monte les trois marches du marchepied, et de la
##   dernière on déplace le fusible (E) : cuisine → salon → cave → cuisine.
## - Le fusible ne donne le courant qu'à un circuit (Monde.fusible()) :
##     cuisine : le perron (donc la bande et son renvoi), la lumière de la
##               cuisine sous la porte ;
##     salon   : rien ici, la cave est toute noire ;
##     cave    : l'ampoule, qui brûle toute la cave sauf le coin du tableau.
##   Le voyant du circuit vivant s'allume.
## Aucun texte.

## Jour sous la porte de la cuisine (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Rayon de la prise du tableau : on ne l'atteint que du haut du marchepied.
@export var rayon_tableau := 0.2
## Écart entre deux emplacements du tableau (x, en mètres ; cave.py).
@export var pas_emplacement := 0.35 / 3.0

## Les lumières du circuit de la cuisine, vues d'ici.
const LUMIERES_CUISINE := ["LUM_Perron", "LUM_Renvoi_Piece", "LUM_Sous_Porte"]
const VOYANTS := {&"cuisine": "OBJ_Voyant_Cuisine", &"salon": "OBJ_Voyant_Salon", &"cave": "OBJ_Voyant_Cave"}
## Le soupirail, perron éteint (tools/textures/vue_soupirail.py).
const VUE_SANS_PERRON := preload("res://assets/levels/cave/cave_vue_soupirail_nuit_diff_1k.jpg")

var _fusible: Array[Node3D] = []
var _fusible_x: Array[float] = []
var _voyant_allume: StandardMaterial3D
var _voyant_eteint: StandardMaterial3D
var _prise: Interactable
var _en_geste := false


## Pas encore d'ambiance à soi : on coupe celle de la cuisine.
func _entrer() -> void:
	Son.ambiance(&"", 0.0, 1.5)


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Cuisine", true, false) as MeshInstance3D, jour_porte)
	separer_fantomes([find_child("LUM_Renvoi_Piece", true, false)])
	_preparer_tableau()
	appliquer_fusible()


## Le tableau devient interactif (forme humaine, du haut du marchepied).
func _preparer_tableau() -> void:
	for nom in ["OBJ_Fusible", "OBJ_Fusible_Prise"]:
		var n := find_child(nom, true, false) as Node3D
		if n:
			_fusible.append(n)
			_fusible_x.append(n.position.x)
	_voyant_eteint = StandardMaterial3D.new()
	_voyant_eteint.albedo_color = Color(0.07, 0.09, 0.07)
	_voyant_eteint.roughness = 0.3
	_voyant_allume = StandardMaterial3D.new()
	_voyant_allume.albedo_color = Color(0.25, 1.0, 0.35)
	_voyant_allume.emission_enabled = true
	_voyant_allume.emission = Color(0.3, 1.0, 0.4)
	_voyant_allume.emission_energy_multiplier = 2.5
	var boite := find_child("OBJ_Tableau", true, false) as MeshInstance3D
	if boite == null:
		return
	var prise := Interactable.new()
	_prise = prise
	prise.name = "Tableau"
	prise.prompt = "Déplacer le fusible"
	prise.requires_human_form = true
	prise.prompt_height = 0.25
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = rayon_tableau
	forme.shape = sphere
	prise.add_child(forme)
	add_child(prise)
	# Devant les emplacements, un peu dans la pièce.
	prise.global_position = centre(boite) + Vector3(0.0, -0.03, 0.08)
	prise.interacted.connect(_sur_tableau)


## L'ombre tend le bras vers le fusible ; au contact, il passe au circuit
## suivant.
func _sur_tableau(shadow: ShadowController) -> void:
	if _en_geste:
		return
	_en_geste = true
	var cible := _prise.global_position
	var contact := shadow.geste_vers(cible) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	deplacer_fusible()
	Son.jouer(&"lampe_choc", cible, -6.0, 0.1)
	_en_geste = false


## Le fusible passe au circuit suivant (cuisine → salon → cave → cuisine).
func deplacer_fusible() -> void:
	var i := Monde.CIRCUITS.find(Monde.fusible())
	Monde.poser_fusible(Monde.CIRCUITS[(i + 1) % Monde.CIRCUITS.size()])
	appliquer_fusible()


## Met la cave dans l'état du tableau : où est le fusible, quel voyant
## brille, quelles lumières ont le courant.
func appliquer_fusible() -> void:
	var circuit := Monde.fusible()
	var i := maxi(Monde.CIRCUITS.find(circuit), 0)
	for k in _fusible.size():
		_fusible[k].position.x = _fusible_x[k] + pas_emplacement * i
	for c in VOYANTS:
		var v := find_child(VOYANTS[c], true, false) as MeshInstance3D
		if v:
			v.set_surface_override_material(0, _voyant_allume if c == circuit else _voyant_eteint)
	for nom in LUMIERES_CUISINE:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = circuit == &"cuisine"
	allumer_ampoule(circuit == &"cave")
	_eclairer_soupirail(circuit == &"cuisine")


## Le soupirail montre le perron : sa lueur quand la lampe a le courant, la
## nuit seule sinon (le retour d'action du tableau, vu de la cave).
func _eclairer_soupirail(allume: bool) -> void:
	var vitre := find_child("SET_Soupirail_Vitre", true, false) as MeshInstance3D
	if vitre == null or vitre.mesh == null:
		return
	if allume:
		vitre.set_surface_override_material(0, null)
		return
	var m := vitre.mesh.surface_get_material(0) as StandardMaterial3D
	if m:
		var nuit := m.duplicate() as StandardMaterial3D
		nuit.emission_texture = VUE_SANS_PERRON
		vitre.set_surface_override_material(0, nuit)


## Allume ou éteint l'ampoule de la cave : sa lumière et son verre.
func allumer_ampoule(allumee: bool) -> void:
	var lumiere := find_child("LUM_Ampoule_Cave", true, false) as Light3D
	if lumiere:
		lumiere.visible = allumee
	var verre := find_child("OBJ_Ampoule_Cave", true, false) as MeshInstance3D
	if verre == null or verre.mesh == null:
		return
	var m := verre.get_active_material(0) as StandardMaterial3D
	if m == null:
		return
	if not verre.has_meta(&"materiau_allume"):
		verre.set_meta(&"materiau_allume", m)
		var eteint := m.duplicate() as StandardMaterial3D
		eteint.emission_enabled = false
		eteint.albedo_color = Color(0.35, 0.33, 0.3)
		verre.set_meta(&"materiau_eteint", eteint)
	verre.set_surface_override_material(0, verre.get_meta(&"materiau_allume" if allumee else &"materiau_eteint"))
