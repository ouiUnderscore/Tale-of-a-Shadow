class_name Voyage
extends RefCounted
## Les étapes du voyage déjà atteintes, pour « Choisir une pièce ». Gardées à part
## de la partie : une nouvelle partie ne les efface pas.

## Dans l'ordre du jeu : arrivée (« scène#Entrée », comme les raccourcis 1 à 9),
## nom, image (assets/ui/pieces/).
const ETAPES: Array[Array] = [
	["res://scenes/levels/chambre.tscn", "La chambre", "chambre"],
	["res://scenes/prototypes/salon_refonte.tscn#Entree_Chambre", "Le palier", "palier"],
	["res://scenes/prototypes/salon_refonte.tscn#Entree_Bain", "La salle de bain", "bain"],
	["res://scenes/prototypes/tuyau_refonte.tscn", "Le tuyau", "tuyau"],
	["res://scenes/prototypes/cuisine_refonte.tscn#Entree_Bonde", "La cuisine", "cuisine"],
	["res://scenes/prototypes/salon_refonte.tscn#Entree_Cuisine", "La cave", "cave"],
	["res://scenes/prototypes/salon_refonte.tscn#Entree_Cave", "Le hall", "hall"],
	["res://scenes/levels/jardin.tscn", "Le jardin", "jardin"],
]
const SECTION := "voyage"

## Un raccourci de debug ne fait pas avancer le voyage : la prochaine arrivée ne
## compte pas.
static var ignorer_la_prochaine := false


## À côté de la partie (les tests changent `Monde.chemin`).
static func chemin() -> String:
	return Monde.chemin.get_basename() + "_voyage.cfg"


## L'étape la plus avancée (la chambre au moins).
static func atteinte() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(chemin()) != OK:
		return 0
	return clampi(int(cfg.get_value(SECTION, "etape", 0)), 0, ETAPES.size() - 1)


## L'ombre arrive dans `scene` par `entree`.
static func noter(scene: String, entree: StringName) -> void:
	if ignorer_la_prochaine:
		ignorer_la_prochaine = false
		return
	var etape := trouver(scene, entree)
	if etape <= atteinte():
		return
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "etape", etape)
	cfg.save(chemin())


## Le nom d'un lieu (« scène#Entrée »), "" s'il n'est pas une étape.
static func nom_de(lieu: String) -> String:
	var i := trouver(lieu.get_slice("#", 0), StringName(lieu.get_slice("#", 1)) if "#" in lieu else &"")
	return "" if i < 0 else String(ETAPES[i][1]).to_lower()


static func trouver(scene: String, entree: StringName) -> int:
	for i in ETAPES.size():
		var ou: String = ETAPES[i][0]
		if ou.get_slice("#", 0) == scene and (not "#" in ou or ou.get_slice("#", 1) == String(entree)):
			return i
	return -1
