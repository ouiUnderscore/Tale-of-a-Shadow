class_name MorceauPose
extends Morceau
## Un morceau qui n'a pas peur : perché, il attend qu'on monte le chercher
## (la cuisine refaite, sur le buffet). Il tremble un peu et nous suit des yeux.


func _physics_process(delta: float) -> void:
	if etat == Etat.RECUPERE:
		return
	_t += delta
	var joueur := _joueur()
	if joueur:
		var ecart := joueur.global_position - global_position
		if absf(ecart.y) < 0.08 and Vector2(ecart.x, ecart.z).length() < _portee_capture(joueur) + 0.03 and not joueur.is_lit:
			_recuperer(joueur)
			return
		ecart.y = 0.0
		if ecart.length() > 0.05:
			_cap = _cap.slerp(ecart.normalized(), 1.0 - exp(-3.0 * delta)).normalized()
	_animer(delta)
