class_name Grabbable
extends Interactable
## Objet que l'ombre saisit (touche A) pour le pousser ou le tirer.
## Action physique : forme humanoïde requise.
## Le parent doit être un CharacterBody3D : c'est lui qui est déplacé,
## avec ses collisions (il bute contre les murs et les meubles).

## La main étirée le touche et lui donne un coup (voir `arrachable`).
signal arrache

## Trop léger pour être tenu : la main étirée le fait tomber.
var arrachable := false
## Trop lourd pour ses mains : il ne se pousse que par son ombre.
var par_son_ombre := false
## Il ne roule que le long de `axe` (unitaire), de 0 à `course` mètres depuis
## `origine`. ZERO : il va partout.
var axe := Vector3.ZERO
var course := 0.0
var origine := Vector3.ZERO
## Ce qu'on entend tant qu'il glisse (boucle « effets/<son> »).
var son: StringName = &"meuble"
var _glisse: BoucleSon
var _avant := Vector3.INF


func _init() -> void:
	self.action = Action.MOVE
	self.requires_human_form = true
	self.prompt = "Déplacer"


## À la main, par son ombre ou dans une cinématique : s'il bouge, on l'entend.
func _physics_process(delta: float) -> void:
	var corps := get_body()
	if corps == null or arrachable:
		return
	var pas := corps.global_position.distance_to(_avant)
	_avant = corps.global_position
	var vitesse := pas / delta if pas < 0.2 else 0.0      # au-delà, il est remis à sa place
	if _glisse == null:
		if vitesse < 0.03:
			return
		_glisse = BoucleSon.creer("effets/" + String(son), self, -4.0)
	_glisse.cible = sqrt(clampf(vitesse / 0.5, 0.0, 1.0)) if vitesse > 0.03 else 0.0


func get_prompt() -> String:
	return "Lâcher" if _holder() else prompt


func get_body() -> CharacterBody3D:
	return get_parent() as CharacterBody3D


## L'endroit permis le plus proche de `p`.
func borner(p: Vector3) -> Vector3:
	return p if axe == Vector3.ZERO else origine + axe * clampf((p - origine).dot(axe), 0.0, course)


## Debout, avec les mains ; ou de loin, par son ombre (EtirementDirige).
func can_interact(shadow: ShadowController) -> bool:
	return shadow.etiree or (not par_son_ombre and super(shadow))


## De loin, par son ombre : se redresser n'y ferait rien, il faut s'étirer.
func manque(shadow: ShadowController) -> StringName:
	if par_son_ombre:
		return &"etirer" if shadow.peut_etirer else &""
	return super(shadow)


func _interact(shadow: ShadowController) -> void:
	if shadow.held == self:
		shadow.release()
	else:
		shadow.grab(self)


func _holder() -> ShadowController:
	for node in get_tree().get_nodes_in_group(&"shadow_player"):
		if node is ShadowController and node.tient(self):
			return node
	return null
