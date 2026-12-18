extends Piece
## La cuisine (rez-de-chaussée) : le frigo et « s'étirer ».
## Conception : docs/maison_tutoriel.md.
##
## Décor : `assets/levels/cuisine/cuisine.glb` (Blender, `tools/blender/cuisine.py`).
## On arrive par le robinet, dans le bac de l'évier (Entree_Evier).
##
## - Sur le plan, les ombres des objets posés côté pièce mènent à
##   l'interrupteur de la crédence : il éteint la hotte, sous laquelle brille
##   le morceau de soi « s'étirer » (le faitout la cache alors de la suspension).
## - La suspension, basse et forte, et le frigo entrouvert brûlent tout le sol
##   découvert : contourner le buffet à pied tue. Sous la table (noir total),
##   en forme humaine, on pousse le tabouret entre la table et le buffet,
##   jusqu'à ce que l'ombre de son assise touche celle du buffet ; du bord de
##   la table, on glisse alors jusque sous la porte de la cave.
## - Les éclairs, par la fenêtre, montrent un instant toutes les ombres.
## Aucun texte : le morceau se prend sans bandeau.

## Jour sous la porte de la cave (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Rayon de la prise du tabouret (où l'on peut le saisir).
@export var prise_tabouret := 0.35

@export_group("Éclairs")
## Les éclairs par la fenêtre : une lumière comme les autres, mais un éclat
## est trop bref pour brûler vraiment.
@export var eclairs_actifs := true
## Temps entre deux orages d'éclairs, en secondes.
@export var periode_eclair := 7.0
## Suite d'éclats (allumé, éteint, allumé...), en secondes.
@export var motif_eclair: PackedFloat32Array = [0.12, 0.1, 0.25]

## Sur le circuit de la cuisine (tableau de la cave).
const LUMIERES_COURANT := ["LUM_Suspension", "LUM_Frigo", "LUM_Hotte", "LUM_Renvoi_Piece"]
const OBJETS_ALLUMES := ["SET_Suspension_Ampoule", "SET_Hotte_Ampoule", "SET_Frigo_Interieur", "OBJ_Four_Horloge"]
## La vitre, perron éteint (tools/textures/vue_perron.py).
const VUE_SANS_PERRON := preload("res://assets/levels/cuisine/cuisine_vue_nuit_diff_1k.jpg")

var _eclair: Light3D
var _t_eclair := 0.0


## Le frigo et le néon ronronnent tant que la cuisine a le courant.
func _entrer() -> void:
	Son.ambiance(&"cuisine" if Monde.courant(&"cuisine") else &"", 0.0, 1.5)


func _preparer() -> void:
	var bouton := find_child("OBJ_Interrupteur_Hotte", true, false) as MeshInstance3D
	var hotte := find_child("LUM_Hotte", true, false) as Light3D
	if bouton and hotte:
		var inter := poser_interrupteur("Interrupteur_Hotte", [hotte], "la hotte", centre(bouton))
		inter.courant = Monde.courant(&"cuisine")
	poser_morceau("Goutte_Hotte", &"goutte_hotte", &"etirer", "", "Morceau_Hotte")
	degager_dessous(find_child("OBJ_Porte_Cave", true, false) as MeshInstance3D, jour_porte)
	_preparer_tabouret()
	separer_fantomes([find_child("LUM_Renvoi_Piece", true, false)])
	_eclair = find_child("LUM_Eclair", true, false) as Light3D
	if _eclair:
		_eclair.visible = false
	if not Monde.courant(&"cuisine"):
		_couper_courant()


## Le fusible n'est plus sur la cuisine (tableau de la cave) : tout ce qui est
## électrique s'éteint, et dehors la lampe du perron (sa lueur quitte la
## vitre). Seuls les éclairs éclairent encore.
func _couper_courant() -> void:
	for nom in LUMIERES_COURANT:
		var l := find_child(nom, true, false) as Light3D
		if l:
			l.visible = false
	for nom in OBJETS_ALLUMES:
		eteindre_emission(find_child(nom, true, false) as MeshInstance3D)
	var vitre := find_child("SET_Fenetre_Vitre", true, false) as MeshInstance3D
	if vitre and vitre.mesh:
		var m := vitre.mesh.surface_get_material(0) as StandardMaterial3D
		if m:
			var nuit := m.duplicate() as StandardMaterial3D
			nuit.emission_texture = VUE_SANS_PERRON
			nuit.albedo_texture = VUE_SANS_PERRON if m.albedo_texture else null
			vitre.set_surface_override_material(0, nuit)


func _sortir() -> void:
	if _eclair:
		_eclair.visible = false


func _process(delta: float) -> void:
	if _eclair == null or not active:
		return
	if not eclairs_actifs:
		_eclair.visible = false
		return
	_t_eclair = fmod(_t_eclair + delta, periode_eclair)
	_eclair.visible = eclair_allume(_t_eclair)


## Vrai si, `t` secondes après le début d'un cycle, l'éclair est allumé.
func eclair_allume(t: float) -> bool:
	var debut := 0.0
	for i in motif_eclair.size():
		var fin := debut + motif_eclair[i]
		if t >= debut and t < fin:
			return i % 2 == 0
		debut = fin
	return false


# --- Le tabouret ----------------------------------------------------------------

## Le tabouret devient un objet qu'on pousse (Grabbable, forme humaine) :
## un corps qui se déplace (cylindre, pour buter contre les meubles), et son
## maillage garde sa collision exacte (pieds, assise) pour les ombres, qu'il
## emporte avec lui.
func _preparer_tabouret() -> void:
	var maillage := find_child("OBJ_Tabouret", true, false) as MeshInstance3D
	var marque := find_child("Tabouret", true, false) as Node3D
	if maillage == null or marque == null:
		return
	var corps := CharacterBody3D.new()
	corps.name = "Tabouret_Corps"
	corps.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	corps.collision_layer = PHYS_MONDE
	corps.collision_mask = PHYS_MONDE
	add_child(corps)
	corps.global_position = marque.global_position
	maillage.reparent(corps)
	# La collision importée ne sert plus qu'aux ombres (le capteur).
	for c in maillage.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = PHYS_OCCULTEUR
		(c as CollisionObject3D).collision_mask = 0
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = 0.17
	cylindre.height = 0.6
	forme.shape = cylindre
	forme.position.y = 0.32
	corps.add_child(forme)
	var prise := Grabbable.new()
	prise.name = "Prise"
	prise.prompt_height = 0.6
	var zone := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = prise_tabouret
	zone.shape = sphere
	zone.position.y = 0.2
	prise.add_child(zone)
	corps.add_child(prise)
