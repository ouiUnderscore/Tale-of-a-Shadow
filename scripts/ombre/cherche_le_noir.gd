class_name ChercheLeNoir
extends Node
## À l'essai dans la chambre (29/12). On lui demande de se redresser là où il ne fait pas
## assez noir. Avant, la touche se grisait, et l'on croyait manquer de place. Maintenant
## elle essaie : elle se hisse à moitié, l'encre la reprend ; puis elle s'allonge et
## regarde vers le noir le plus proche. On peut la bouger à tout moment, elle laisse tomber.

## Jusqu'où elle le cherche (m, à l'échelle 1), et tous les combien.
const PORTEE := 7.0
const PAS := 0.4
const MESURES_PAR_IMAGE := 12
const REGARD := 2.2

var ombre: ShadowController
## Le noir trouvé au dernier refus (INF : aucun).
var noir := Vector3.INF
var _occupee := false


static func creer(o: ShadowController) -> ChercheLeNoir:
	var c := ChercheLeNoir.new()
	c.name = "ChercheLeNoir"
	c.ombre = o
	return c


func _ready() -> void:
	ombre.transform_refused.connect(func(_raison: String): _refus())


func _refus() -> void:
	# Brûlée, ou sous un tissu, ce n'est pas le noir qui manque le plus.
	if _occupee or ombre.is_lit or ombre.is_in_total_darkness() or ombre.under_cover or not ombre.is_on_floor():
		return
	_occupee = true
	var ici := ombre.global_position
	ombre.plongee.essayer()
	noir = await _le_plus_proche(ici)
	for i in 90:
		if ombre.plongee.u >= 1.0:
			break
		await get_tree().physics_frame
	if _tranquille(ici):
		if noir.is_finite():
			ombre.tendre_vers(noir, 0.7)
			await get_tree().create_timer(0.35).timeout
			if _tranquille(ici):
				ombre.humeur.montrer(&"curieuse", REGARD, noir, true)
		else:
			ombre.ressentir(&"triste", 1.2)
	_occupee = false


func _tranquille(ici: Vector3) -> bool:
	return ombre.form == ShadowController.Form.FLAT and not ombre.is_dead and ombre.global_position.distance_to(ici) < 0.3 * ombre.echelle \
			and Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() < 0.1


## De proche en proche, un endroit où elle tient debout dans le noir total. Quelques
## mesures par image : rien ne saccade.
func _le_plus_proche(ici: Vector3) -> Vector3:
	var e := ombre.echelle
	var capteur := ombre.get_node("LightSensor") as LightSensor
	var n := 0
	for k in range(1, int(PORTEE / PAS) + 1):
		var r := k * PAS * e
		var tours := maxi(8, 4 * k)
		for i in tours:
			n += 1
			if n % MESURES_PAR_IMAGE == 0:
				await get_tree().physics_frame
			var p := ici + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / tours) * r
			if capteur.measure_at(p) < ombre.seuil_ombre_totale and _debout_en(p) and _on_y_va(ici, p):
				return p
	return Vector3.INF


## Rien entre les deux, et le même sol : pas le noir de derrière le mur.
func _on_y_va(ici: Vector3, p: Vector3) -> bool:
	var espace := ombre.get_world_3d().direct_space_state
	var haut := Vector3.UP * 0.1 * ombre.echelle
	var sauf: Array[RID] = [ombre.get_rid()]
	return espace.intersect_ray(PhysicsRayQueryParameters3D.create(ici + haut, p + haut, ombre.collision_mask, sauf)).is_empty() \
			and not espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + haut, p - haut, ombre.collision_mask, sauf)).is_empty()


func _debout_en(p: Vector3) -> bool:
	var forme := CylinderShape3D.new()
	forme.radius = ombre._flat_radius * 0.9
	forme.height = ombre.human_height * 0.92
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.transform.origin = p + Vector3.UP * (forme.height * 0.5 + 0.05 * ombre.echelle)
	q.collision_mask = ombre.collision_mask
	q.exclude = [ombre.get_rid()]
	return ombre.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
