extends "res://tests/test_humeur.gd"
## Ses petites manies quand on ne touche à rien (Manies, 25/12), dans le hall :
##   godot --headless --fixed-fps 60 --path . -s res://tests/test_manies.gd
## Elles viennent seulement au calme, s'arrêtent à la première touche, et ne changent
## rien au jeu : même lumière reçue, même place, même vitesse.


func _run() -> void:
	await _ouvrir("user://test_manies.cfg")
	var noir := _chercher(func(v: float) -> bool: return v < 0.01)
	var h := _ombre.humeur
	var esprit := _ombre.get_node("Spirit")

	print("— En flaque : des ronds")
	_poser(noir)
	await _attendre(5.0)
	_check(h.nom == &"calme", "pas tout de suite (%s)" % h.nom)
	var avant := [_ombre.light_level, _ombre.global_position]
	await _jusqu_a(&"ronds", 4.0)
	_check(h.nom == &"ronds", "sans rien toucher, elle fait des ronds (%s)" % h.nom)
	await _attendre(2.0)
	_check(h.manies._bras != null and h.manies._bras.part > 0.9, "du bout du doigt")
	var loin := h.manies._doigt().distance_to(_ombre.global_position)
	_check(loin < 0.5 * _ombre.echelle * _ombre.get_blob_scale(), "dans sa flaque, pas à côté (%.3f m)" % loin)
	_check(h.manies._ronds.size() >= 2, "les ronds s'élargissent (%d)" % h.manies._ronds.size())
	_check(is_equal_approx(avant[0], _ombre.light_level) and _ombre.global_position.is_equal_approx(avant[1]), "même lumière, même place")
	Input.action_press(&"move_right")
	await _attendre(0.2)
	_check(h.nom == &"calme" and h.manies._bras == null, "au premier pas, elle s'arrête (%s)" % h.nom)
	_check(_ombre._tete.sortie == 0.0, "et se remet à plat")
	await _attendre(0.3)
	var allure := Vector2(_ombre.velocity.x, _ombre.velocity.z).length()
	_check(allure > 0.9 * _ombre.flat_speed * _ombre.allure_ici(), "elle va aussi vite qu'avant (%.2f m/s)" % allure)
	_check(h.manies.find_children("*", "BrasEncre", false, false).is_empty() and h.manies.get_child_count() == 0, "son petit bras est rentré")
	Input.action_release(&"move_right")

	print("— Ce qui passe avant")
	_poser(noir)
	await _attendre(1.0)
	await _jusqu_a(&"ronds", 8.0)
	_ombre.ressentir(&"contente", 1.0)
	await _attendre(0.1)
	_check(h.nom == &"contente", "une pièce lui demande autre chose : servie (%s)" % h.nom)
	await _attendre(1.2)
	_ombre.bloquer_commandes(9.0)
	await _attendre(8.5)
	_check(h.nom == &"calme", "pendant une cinématique, rien (%s)" % h.nom)
	_ombre.debloquer_commandes()

	print("— Debout : sa capuche")
	_poser(noir)
	_ombre.set_form(ShadowController.Form.HUMAN)
	await _attendre(1.0)
	await _jusqu_a(&"capuche", 9.0)
	_check(h.nom == &"capuche", "elle joue avec sa capuche (%s)" % h.nom)
	await _attendre(2.0)
	var sq: Skeleton3D = esprit._skel
	var pointe: Vector3 = sq.global_transform * (sq.get_bone_global_pose(sq.find_bone("Hood_2")) * Vector3(0, 0.2, 0))
	var main: Vector3 = sq.global_transform * (sq.get_bone_global_pose(sq.find_bone("Hand_R")) * Vector3(0, 0.05, 0))
	var haut := 1.5 * _ombre.echelle
	_check(pointe.distance_to(main) < 0.1 * haut, "sa main est sur la pointe (%.3f m)" % pointe.distance_to(main))
	await _attendre(5.0)
	_check(esprit._capuche_tenue == 0.0, "puis elle la lâche")

	print("— Debout : elle s'assoit")
	await _jusqu_a(&"assise", 9.0)
	_check(h.nom == &"assise", "plus tard, elle s'assoit (%s)" % h.nom)
	await _attendre(2.0)
	var hanches: Vector3 = sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Hips")).origin
	_check(hanches.y - _ombre.global_position.y < 0.2 * haut, "par terre (%.3f m)" % (hanches.y - _ombre.global_position.y))
	var pied: Vector3 = sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Foot_L")).origin
	_check(pied.y > _ombre.global_position.y - 0.01, "ses pieds ne passent pas sous le sol (%.3f m)" % (pied.y - _ombre.global_position.y))
	await _attendre(14.0)
	_check(h.manies._assise, "elle reste assise tant qu'on ne touche à rien")
	_ombre.set_form(ShadowController.Form.FLAT, true)
	await _attendre(0.2)
	_check(h.nom == &"calme" and not h.manies._assise, "une pièce la remet en flaque : plus assise (%s)" % h.nom)
	_ombre.set_form(ShadowController.Form.HUMAN, true)
	await _attendre(1.0)
	h.manies._faites = 1
	await _jusqu_a(&"assise", 9.0)
	await _attendre(1.5)
	Input.action_press(&"move_right")
	await _attendre(0.35)
	hanches = sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Hips")).origin
	_check(h.nom == &"calme" and hanches.y - _ombre.global_position.y > 0.4 * haut * 0.6, "au premier pas, elle est debout (%.3f m)" % (hanches.y - _ombre.global_position.y))
	var vite := Vector2(_ombre.velocity.x, _ombre.velocity.z).length()
	_check(vite > 0.1, "et déjà en marche (%.2f m/s)" % vite)
	Input.action_release(&"move_right")

	print("RESULT: %s (%d échec(s))" % ["OK" if _failures == 0 else "ÉCHEC", _failures])
	quit(_failures)


## Attend qu'elle fasse `quoi`, au plus `s` secondes.
func _jusqu_a(quoi: StringName, s: float) -> void:
	for i in ceili(s * 60.0):
		if _ombre.humeur.nom == quoi:
			return
		await physics_frame
