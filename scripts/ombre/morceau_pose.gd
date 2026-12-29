class_name MorceauPose
extends Morceau
## Un morceau qui n'a pas peur : perché, il attend qu'on monte le chercher
## (la cuisine refaite, sur le buffet). Il nous suit des yeux.
## De loin, il passait pour l'ombre elle-même : il est plus petit, tout rond, et il bat
## comme un cœur. Quand elle s'approche, elle bat avec lui : il est à elle.

## Un battement (s), et jusqu'où elle le sent (m, à plat).
const BATTEMENT := 1.15
const SENTI := 1.1


func _physics_process(delta: float) -> void:
	if etat == Etat.RECUPERE:
		return
	_t += delta
	var joueur := _joueur()
	if joueur:
		var ecart := joueur.global_position - global_position
		if absf(ecart.y) < 0.08 and Vector2(ecart.x, ecart.z).length() < _portee_capture(joueur) + 0.03 and not joueur.is_lit:
			joueur.coeur = 1.0
			_recuperer(joueur)
			return
		ecart.y = 0.0
		if ecart.length() > 0.05:
			_cap = _cap.slerp(ecart.normalized(), 1.0 - exp(-3.0 * delta)).normalized()
	_animer(delta)
	if joueur:
		var pres := smoothstep(SENTI, SENTI * 0.5, Vector2(global_position.x - joueur.global_position.x, global_position.z - joueur.global_position.z).length())
		joueur.coeur = 1.0 + 0.1 * pres * battement(_t)


## Boum-boum, puis rien : de 0 à 1.
static func battement(t: float) -> float:
	var p := fposmod(t, BATTEMENT)
	return sin(PI * clampf(p / 0.24, 0.0, 1.0)) + 0.6 * sin(PI * clampf((p - 0.3) / 0.24, 0.0, 1.0))


func _animer(_delta: float) -> void:
	var b := battement(_t)
	_goutte.scale = Vector3.ONE * (0.78 + 0.24 * b)
	_goutte.position.y = rayon * _goutte.scale.y
	(_goutte.material_override as ShaderMaterial).set_shader_parameter(&"rim_strength", 0.7 + 1.5 * b)
	_visuel.rotation.y = atan2(-_cap.x, -_cap.z)


## Repris, ou la pièce quittée : son cœur se calme.
func _exit_tree() -> void:
	for n in get_tree().get_nodes_in_group(&"shadow_player"):
		if n is ShadowController:
			n.coeur = 1.0
