class_name Absorption
extends Node
## Retour d'un morceau de soi, pour tous les morceaux du jeu : une courte
## cinématique (même style que la lampe et le robinet), sans un mot.
##   1. La caméra se rapproche de l'ombre pendant que la goutte est aspirée.
##   2. Arrêt sur image ; la flaque bat trois fois, l'obscurité autour d'elle
##      est aspirée à chaque battement.
##   3. Pour « s'étirer », la démonstration (22/12 : on ne comprenait pas ce
##      que faisait le pouvoir) : un double de l'ombre se fond dans l'ombre
##      portée la plus proche et la suit jusqu'au bout, en y traçant la
##      traînée lumineuse de l'aperçu ; l'ombre, elle, ne bouge pas.
##   4. Retour au cadrage de jeu ; la touche du pouvoir apparaît en grand sur
##      l'ombre, puis vole se ranger dans son emplacement (HUD, Capacites).
## Les commandes sont bloquées jusqu'au bout.
##
## Posée par Morceau, comme enfant du niveau (là où est le HUD).

signal fini

## Durée de l'aspiration de la goutte (Morceau), avant l'arrêt sur image.
const ASPIRATION := 0.7

var ombre: ShadowController
var capacite: StringName = &""
## Un dessin d'enfant dans une bulle, à la place de la démonstration (étape 3).
var pensee: StringName = &""


func jouer() -> void:
	if ombre == null:
		_finir()
		return
	ombre.bloquer_commandes(12.0 if pensee == &"" else 20.0)
	var cin := _cinematique()
	await _attendre(ASPIRATION)
	Son.jouer(&"action_cle", ombre.global_position, -4.0)
	if cin:
		cin.impact(0.35, 0.35, 0.7)
	ombre.pulser(3, 1.1)
	await _attendre(1.3)
	if pensee != &"" and cin and is_instance_valid(ombre):
		# On recule, elle en bas de l'image : la bulle ne doit pas la cacher.
		var ici := ombre.global_position
		var recul := ((get_viewport().get_camera_3d().global_position - ici) * Vector3(1, 0, 1)).normalized()
		cin.plan(ici + recul * 0.75 + Vector3.UP * 0.6, ici - recul * 0.1 + Vector3.UP * 0.12, 0.7, 45.0)
		await _attendre(0.5)
		var bulle := PenseeDessin.new()
		bulle.name = "Pensee"
		add_child(bulle)
		await bulle.jouer(pensee, ombre)
	elif capacite == &"etirer" and cin and is_instance_valid(ombre):
		await _demontrer_etirement(cin)
	if cin and is_instance_valid(cin):
		await cin.terminer(0.8)
	var hud := get_parent().get_node_or_null("Hud") as Hud
	if hud and is_instance_valid(ombre) and capacite != &"":
		await hud.reveler_capacite(capacite, ombre)
	_finir()


## Plan rapproché et plongeant sur l'ombre, du côté de la caméra de jeu :
## d'en haut, un objet bas (le faitout qui cache la goutte) ne s'interpose
## pas. La caméra suit l'ombre.
func _cinematique() -> Cinematique:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var cin := Cinematique.new()
	cin.name = "CinematiqueMorceau"
	get_parent().add_child(cin)
	cin.demarrer(cam)
	var centre := ombre.global_position + Vector3.UP * 0.03
	var vers_cam := cam.global_position - centre
	vers_cam.y = 0.0
	vers_cam = vers_cam.normalized()
	var suivre := func(): return ombre.global_position + Vector3.UP * 0.03 if is_instance_valid(ombre) else centre
	cin.couper(centre + vers_cam * 0.5 + Vector3.UP * 0.6, suivre)
	cin.plan(centre + vers_cam * 0.28 + Vector3.UP * 0.42, suivre, 2.0, 40.0)
	return cin


## Le double glisse le long de l'ombre portée que prendrait un étirement
## depuis ici ; la caméra le suit d'en haut. Rien si aucune ombre n'est à
## portée (le pouvoir se découvre alors au jeu, avec l'aperçu).
func _demontrer_etirement(cin: Cinematique) -> void:
	var chemin := await _chemin_depuis_ombre()
	if chemin.size() < 3:
		return
	var depart := ombre.global_position
	var trajet := PackedVector3Array([depart]) + chemin
	var trace := TraceEtirement.new()
	add_child(trace)
	trace.montrer(trajet, ShadowController.BLOB_DIAMETER * ombre.min_scale * ombre.echelle * 0.8)
	trace.apparaitre(0.0)
	var double := (ombre.get_node("Visual") as Node3D).duplicate() as Node3D
	add_child(double)
	double.top_level = true
	double.global_transform = (ombre.get_node("Visual") as Node3D).global_transform
	var echelle0 := double.scale
	var duree := clampf(trace.longueur / 1.1, 0.9, 2.2)
	var vers_cam := (get_viewport().get_camera_3d().global_position - depart) * Vector3(1, 0, 1)
	var milieu := trajet[trajet.size() / 2]
	cin.plan(milieu + vers_cam.normalized() * 0.45 + Vector3.UP * 0.75, milieu, 0.6, 45.0)
	await _attendre(0.5)
	# Le double se fond : il s'aplatit et s'allonge, puis file.
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(double, "scale", Vector3(echelle0.x * 0.6, echelle0.y, echelle0.z * 1.8), 0.25)
	await t.finished
	var avance := func(x: float):
		var d := x * trace.longueur
		var acc := 0.0
		for i in range(1, trajet.size()):
			var l := trajet[i].distance_to(trajet[i - 1])
			if acc + l >= d:
				var p := trajet[i - 1].lerp(trajet[i], (d - acc) / maxf(l, 1e-4))
				double.global_position = p + Vector3.UP * 0.01
				var dir := (trajet[i] - trajet[i - 1]) * Vector3(1, 0, 1)
				if dir.length() > 1e-3:
					double.global_basis = Basis.looking_at(dir.normalized(), Vector3.UP).scaled(double.scale)
				break
			acc += l
		trace.apparaitre(x)
	t = create_tween().set_ignore_time_scale(true)
	t.tween_method(avance, 0.0, 1.0, duree).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	Son.jouer(&"action_cle", double.global_position, -12.0, 0.2)
	t = create_tween().set_ignore_time_scale(true)
	t.tween_property(double, "scale", Vector3(echelle0.x, echelle0.y, echelle0.z) * 0.05, 0.4)
	await t.finished
	double.queue_free()
	await _attendre(0.6)
	trace.queue_free()


## Le chemin d'un étirement depuis l'ombre, calculé sur quelques images.
func _chemin_depuis_ombre() -> PackedVector3Array:
	var capteur := ombre.get_node_or_null("LightSensor") as LightSensor
	if capteur == null:
		return PackedVector3Array()
	var c := CheminOmbre.new(capteur, ombre.seuil_brulure, ombre.collision_mask,
			ombre.max_step_height, [ombre.get_rid()] as Array[RID], ombre.echelle)
	var ici := capteur.get_ground_point()
	var lumiere := c.lumiere_dominante(ici)
	var debut: Variant = null if lumiere == null else c.depart(lumiere, ici)
	if debut == null:
		return PackedVector3Array()
	c.commencer(lumiere, debut)
	while not c.avancer(8000):
		await get_tree().process_frame
	return c.chemin()


func _attendre(duree: float) -> void:
	await get_tree().create_timer(duree, true, false, true).timeout


func _finir() -> void:
	if is_instance_valid(ombre):
		ombre.debloquer_commandes()
	fini.emit()
	queue_free()
