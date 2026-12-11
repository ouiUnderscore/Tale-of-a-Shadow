extends "res://scripts/levels/test_level.gd"
## Une pièce de la maison, seule (pour la tester ou y sauter au debug) : le
## niveau (ombre, HUD, environnement) autour d'un nœud Piece.
##
## La vraie partie se joue dans la maison (maison.tscn), où les pièces sont
## assemblées. Ici, les sorties vers la pièce suivante changent de scène.
##
## Sert aussi aux maquettes en boîtes (test_couloir.tscn), sans Piece : le
## niveau n'y fait que le monde continu.

var piece: Piece


func _init() -> void:
	monde_continu = true


func _enter_tree() -> void:
	piece = _trouver_piece()
	if piece and piece.environnement:
		($WorldEnvironment as WorldEnvironment).environment = piece.environnement
	super()


func _ready() -> void:
	if piece:
		# Avant super() : le niveau branche les morceaux présents à son _ready,
		# et chaque morceau copie le masque d'occulteurs du joueur.
		(_shadow.get_node("LightSensor") as LightSensor).occluder_mask = Piece.PHYS_OCCULTEUR | Piece.PHYS_HOTES
		piece.preparer(self, _shadow)
	super()
	if piece == null:
		return
	piece.entrer()
	var cam := piece.camera_pour(_shadow.global_position)
	if cam:
		cam.make_current()
		if cam.has_method(&"snap"):
			cam.call(&"snap")
	if _hud and piece.titre != "":
		_hud.show_banner(piece.titre, 3.0)


func _trouver_piece() -> Piece:
	for enfant in get_children():
		if enfant is Piece:
			return enfant
	return null


func _postes_debug() -> Dictionary:
	var postes := super()
	if piece:
		postes.merge(piece.postes_debug(), true)
	return postes
