extends "res://scripts/levels/chambre.gd"
## La maison : la chambre, le couloir, la cuisine et le jardin dans une seule
## scène, à leur vraie place. On passe d'une pièce à l'autre sans chargement :
## on glisse vraiment sous la porte de la chambre, puis sous celle du jardin.
##
## maison.tscn hérite de chambre.tscn (la chambre est le niveau : ombre, HUD,
## récit) et y ajoute les pièces (Pieces/*, scènes scenes/pieces/*.tscn).
##
## La maison suit dans quelle pièce est l'ombre (Piece.etendue ; ailleurs,
## c'est la chambre) et, à chaque changement :
## - caméra de la pièce (puis ses zones de plan) ;
## - environnement de la pièce ;
## - lumières directionnelles (lune, éclairs) : seulement celles de la pièce ;
## - la chambre n'est affichée que quand on y est : les caméras du couloir
##   sont dans son volume. Dans le couloir, son mur fantôme (qui ne fait que
##   de l'ombre) reprend le rôle du mur de la chambre ;
## - point de retour (mort, touche R) : l'entrée de la pièce.
##
## Les doublons d'une pièce voisine (marqués `hors_maison` dans Blender) et
## les sorties qui mènent à une pièce déjà là sont retirés.

const CHAMBRE_SEULE := "res://scenes/levels/chambre.tscn"
## Le mur fantôme du couloir, derrière la chambre.
const FANTOME_COULOIR := "SET_Mur_Avant_Fantome_Chambre"

## Jour sous la porte de la chambre : sa collision remonte d'autant.
@export var jour_porte_chambre := 0.05

var pieces: Array[Piece] = []
## Pièce où est l'ombre (null : la chambre).
var piece_courante: Piece = null
var _env_chambre: Environment
var _cam_chambre: Camera3D
var _depart_chambre: Transform3D
var _fantomes_couloir: Array[Node3D] = []
var _titres_vus: Array[Piece] = []
## Lumières directionnelles éteintes par la maison, et leur état d'avant.
var _directionnelles := {}


func _ready() -> void:
	for p in $Pieces.get_children():
		if p is Piece:
			pieces.append(p)
	_retirer_doublons()
	(_shadow.get_node("LightSensor") as LightSensor).occluder_mask = Piece.PHYS_OCCULTEUR | Piece.PHYS_HOTES
	for p in pieces:
		p.preparer(self, _shadow)
	super()
	_env_chambre = ($WorldEnvironment as WorldEnvironment).environment
	_cam_chambre = _decor.find_child("CAM_Chambre", true, false) as Camera3D
	_depart_chambre = _shadow.get(&"_spawn_transform")
	Piece.degager_dessous(_decor.find_child("SET_Porte", true, false) as MeshInstance3D, jour_porte_chambre)
	for p in pieces:
		_eteindre_directionnelles(p)
	_appliquer_chambre(true)


func _physics_process(_delta: float) -> void:
	var p := piece_de(_shadow.global_position)
	if p != piece_courante:
		changer_de_piece(p)


## La pièce qui contient `pos` (null : la chambre).
func piece_de(pos: Vector3) -> Piece:
	for p in pieces:
		if p.contient(pos):
			return p
	return null


func changer_de_piece(p: Piece) -> void:
	var avant := piece_courante
	if avant:
		avant.sortir()
		_eteindre_directionnelles(avant)
	piece_courante = p
	_appliquer_chambre(p == null)
	var env := ($WorldEnvironment as WorldEnvironment)
	if p == null:
		env.environment = _env_chambre
		_env = _env_chambre
		if _cam_chambre:
			_cam_chambre.make_current()
		_shadow.noter_depart(_depart_chambre)
		Monde.arriver(CHAMBRE_SEULE)
		Son.ambiance(&"chambre_nuit", volume_ambiance)
		return
	if p.environnement:
		env.environment = p.environnement
	_env = env.environment
	_rallumer_directionnelles(p)
	var cam := p.camera_pour(_shadow.global_position)
	if cam:
		cam.make_current()
		if cam.has_method(&"snap"):
			cam.call(&"snap")
	var marque := p.repere(p.entree)
	if marque:
		_shadow.noter_depart(Transform3D(marque.global_basis.orthonormalized(), marque.global_position))
	Monde.arriver(p.scene_seule)
	p.entrer()
	if _hud and p.titre != "" and not p in _titres_vus:
		_titres_vus.append(p)
		_hud.show_banner(p.titre, 3.0)


## La chambre n'est visible que quand on y est ; ailleurs, le mur fantôme du
## couloir fait l'ombre qu'elle faisait.
func _appliquer_chambre(dedans: bool) -> void:
	_decor.visible = dedans
	var appoints := get_node_or_null("Appoints") as Node3D
	if appoints:
		appoints.visible = dedans
	for mur in _fantomes_couloir:
		mur.visible = not dedans


func _eteindre_directionnelles(p: Piece) -> void:
	for l in p.find_children("*", "DirectionalLight3D", true, false):
		if not _directionnelles.has(l):
			_directionnelles[l] = l.visible
		l.visible = false


func _rallumer_directionnelles(p: Piece) -> void:
	for l in p.find_children("*", "DirectionalLight3D", true, false):
		if _directionnelles.has(l):
			l.visible = _directionnelles[l]
			_directionnelles.erase(l)


## Doublons d'une pièce voisine, sorties vers une pièce déjà là.
func _retirer_doublons() -> void:
	var presentes: Array[String] = []
	for p in pieces:
		presentes.append(p.scene_seule)
	for p in pieces:
		for n in p.find_children("*", "Node3D", true, false):
			if n is ExitZone and (n as ExitZone).scene_suivante in presentes:
				n.get_parent().remove_child(n)
				n.queue_free()
			elif n.has_meta(&"hors_maison"):
				if n.name == FANTOME_COULOIR:
					# Il garde son ombre (dans le couloir), sans collision : la
					# porte de la chambre est dedans.
					for corps in n.find_children("*", "CollisionObject3D", true, false):
						corps.get_parent().remove_child(corps)
						corps.queue_free()
					_fantomes_couloir.append(n as Node3D)
				elif n.is_inside_tree():
					n.get_parent().remove_child(n)
					n.queue_free()


## Dans la maison, la porte de la chambre se passe pour de vrai : pas de fin
## de pièce. Debout, on est trop grande.
func _sur_zone_entree(corps: Node3D, nom_zone: String) -> void:
	if corps != _shadow or nom_zone != "ZONE_Sortie":
		return
	if _shadow.form == ShadowController.Form.HUMAN:
		_afficher(MESSAGE_TROP_GRANDE)


func _postes_debug() -> Dictionary:
	var postes := super()
	for p in pieces:
		postes.merge(p.postes_debug(), true)
	return postes
