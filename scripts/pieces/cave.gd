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
##   pénombre ailleurs ; un peu de la cuisine passe sous la porte. L'ampoule
##   de la cave est éteinte : le fusible est sur la cuisine.
## - Derrière le ballon, le seul noir total (de l'ampoule aussi) : on y prend
##   forme humaine pour déplacer le fusible (étape du jeu, à venir).
## Aucun texte.

## Jour sous la porte de la cuisine (la collision commence d'autant plus haut).
@export var jour_porte := 0.05


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Cuisine", true, false) as MeshInstance3D, jour_porte)
	separer_fantomes([find_child("LUM_Renvoi_Piece", true, false)])
	allumer_ampoule(false)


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
