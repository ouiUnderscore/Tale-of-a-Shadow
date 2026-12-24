class_name PenseeAVenir
extends Node
## Ce que la flaque pense d'un obstacle, au bon moment. `buter()` : elle vient de s'y
## heurter, elle dessine le problème, une seule fois. L'idée ne vient que si l'on
## y est encore après `delai` secondes utiles : on laisse d'abord chercher.
##   add_child(PenseeAVenir.creer(ombre, &"porte_eclairee", &"seau", func(): return pas_encore))

## Les suites de tests les coupent : une bulle rend la main plus tard.
static var actives := true

var ombre: ShadowController
var probleme: StringName
## Vide : le problème seul.
var idee: StringName
## Faux dès que l'obstacle est passé, ou quand on est ailleurs.
var utile: Callable
var delai := 75.0

var _demande := false
var _bute := false
var _fini := false
var _temps := 0.0


static func creer(qui: ShadowController, le_probleme: StringName, l_idee: StringName, est_utile: Callable) -> PenseeAVenir:
	var p := PenseeAVenir.new()
	p.name = "Pensees_" + le_probleme
	p.ombre = qui
	p.probleme = le_probleme
	p.idee = l_idee
	p.utile = est_utile
	return p


func buter() -> void:
	if actives and not _bute:
		_demande = true


func _process(delta: float) -> void:
	if not actives or _fini or not (_demande or _bute) or not utile.call():
		return
	if _bute:
		if idee == &"":
			_fini = true
			return
		_temps += delta
		if _temps < delai:
			return
	if not _libre():
		return
	if _bute:
		_fini = true
		_montrer(idee)
	else:
		_bute = true
		_montrer(probleme)


## Jamais pendant qu'on brûle, qu'on tombe ou qu'une scène joue : la bulle arrête tout.
func _libre() -> bool:
	return is_instance_valid(ombre) and not ombre.is_in_action() and not ombre.is_dead and not ombre.is_lit \
			and not ombre.etiree and ombre.is_on_floor()


func _montrer(dessin: StringName) -> void:
	ombre.bloquer_commandes(20.0)
	var bulle := PenseeDessin.new()
	bulle.name = "Pensee"
	get_parent().add_child(bulle)
	await bulle.jouer(dessin, ombre)
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()
