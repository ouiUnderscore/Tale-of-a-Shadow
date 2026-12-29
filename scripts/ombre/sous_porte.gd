class_name SousPorte
extends RefCounted
## Le geste principal du jeu : passer sous une porte. Elle bute contre le bois, se tasse
## et plisse les yeux ; puis elle s'affine, s'allonge et file sous le jour. De l'autre
## côté, si on l'y voit, elle regonfle d'un coup (`regonfler`).
## Rendu seulement (ShadowController.glissade) : ni la lumière reçue, ni la place ne changent.

## Le temps de se tasser, puis celui de s'affiner (s).
const TASSE := 0.13
const AFFINE := 0.16


## Elle va d'où elle est jusqu'à `derriere`. `elan` : sa vitesse moyenne (m/s).
static func passer(ombre: ShadowController, derriere: Vector3, elan: float) -> Tween:
	var t := ombre.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(ombre, "glissade", -0.4, TASSE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(ombre.tourner_vers.bind(derriere), 0.0, 1.0, TASSE)
	t.tween_property(ombre, "glissade", 1.0, AFFINE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# D'une allure égale : elle s'allonge vers l'avant, sa queue ne recule pas.
	t.parallel().tween_property(ombre, "global_position", derriere, duree(ombre.global_position, derriere, elan))
	return t


static func duree(ici: Vector3, derriere: Vector3, elan: float) -> float:
	return ici.distance_to(derriere) / elan


## Quand (s) elle aura fait `part` du trajet, de 0 à 1.
static func instant(ici: Vector3, derriere: Vector3, elan: float, part: float) -> float:
	return TASSE + duree(ici, derriere, elan) * clampf(part, 0.0, 1.0)


static func regonfler(ombre: ShadowController) -> void:
	ombre.create_tween().tween_property(ombre, "glissade", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ombre.ecraser(0.7)
