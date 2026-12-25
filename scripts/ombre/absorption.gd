class_name Absorption
extends Node
## Retour d'un morceau de soi, pour tous les morceaux du jeu : une courte
## cinématique (même style que la lampe et le robinet), sans un mot.
##   0. Elle reconnaît la goutte et la serre contre elle (25/12).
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
## Debout, elle la prend dans ses bras et la berce (spirit_animator.gd).
const SERRE := {
	"duree": 2.6,
	"cles": [
		{"t": 0.0, "lean": -0.3, "bas": -0.05, "Spine": Vector3(0.25, 0, 0), "Head": Vector3(-0.2, 0, 0.12), "UpperArm_": Vector3(0.7, 0, 0.1), "Forearm_": Vector3(0.5, 0, -0.2),
			"Thigh_": Vector3(0.5, 0, 0), "Shin_": Vector3(-0.8, 0, 0), "Foot_": Vector3(0.3, 0, 0)},
		{"t": 0.55, "lean": -0.12, "Spine": Vector3(0.1, 0, 0), "Head": Vector3(-0.25, 0, 0.2), "UpperArm_": Vector3(0.35, 0, -0.05), "Forearm_": Vector3(1.4, 0, -0.35)},
		{"t": 0.9, "lean": 0.05, "bas": 0.02, "Spine": Vector3(-0.05, 0, 0.08), "Head": Vector3(-0.12, 0, 0.32), "UpperArm_": Vector3(0.1, 0, -0.18), "Forearm_": Vector3(1.75, 0, -0.55)},
		{"t": 1.5, "lean": 0.05, "Spine": Vector3(-0.05, 0, -0.08), "Head": Vector3(-0.12, 0, 0.18), "UpperArm_": Vector3(0.05, 0, -0.2), "Forearm_": Vector3(1.85, 0, -0.6)},
		{"t": 2.1, "lean": 0.05, "bas": 0.02, "Spine": Vector3(-0.05, 0, 0.08), "Head": Vector3(-0.12, 0, 0.34), "UpperArm_": Vector3(0.1, 0, -0.18), "Forearm_": Vector3(1.75, 0, -0.55)},
		{"t": 2.6, "lean": 0.0, "UpperArm_": Vector3(0.2, 0, 0.1), "Forearm_": Vector3(0.4, 0, 0)},
	],
}

var ombre: ShadowController
var capacite: StringName = &""
## La goutte, tant qu'elle n'est pas bue.
var morceau: Morceau
## Un dessin d'enfant dans une bulle, à la place de la démonstration (étape 3).
var pensee: StringName = &""
var _oeil_jeu := Vector3.ZERO


func jouer() -> void:
	if ombre == null:
		_finir()
		return
	ombre.bloquer_commandes(15.0 if pensee == &"" else 23.0)
	var cin := _cinematique()
	if cin and is_instance_valid(morceau):
		await _serrer_contre_elle(cin)
		_plonger(cin)
	if is_instance_valid(morceau):
		morceau.se_laisser_boire()
	await _attendre(ASPIRATION)
	Son.jouer(&"morceau", ombre.global_position, -4.0, 0.0)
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
	_oeil_jeu = cam.global_position
	if morceau == null:
		_plonger(cin)
	return cin


func _plonger(cin: Cinematique) -> void:
	var centre := ombre.global_position + Vector3.UP * 0.03
	var vers_cam := _oeil_jeu - centre
	vers_cam.y = 0.0
	vers_cam = vers_cam.normalized()
	var suivre := func(): return ombre.global_position + Vector3.UP * 0.03 if is_instance_valid(ombre) else centre
	cin.couper(centre + vers_cam * 0.5 + Vector3.UP * 0.6, suivre)
	cin.plan(centre + vers_cam * 0.28 + Vector3.UP * 0.42, suivre, 2.0, 40.0)


## Un morceau d'elle : elle le regarde, le reconnaît, le prend dans ses bras. Il
## arrête de trembler.
func _serrer_contre_elle(cin: Cinematique) -> void:
	# On arrive souvent d'un saut : qu'elle se pose d'abord.
	var chute := 0.0
	while not ombre.is_on_floor() and chute < 0.8:
		await get_tree().physics_frame
		chute += get_physics_process_delta_time()
	if not is_instance_valid(ombre) or not is_instance_valid(morceau):
		return
	# La goutte ne bouge pas (sa place est libre), elle vient tout contre ; la caméra
	# se met de côté : on voit ses yeux, la goutte et ses bras.
	var debout := ombre.form == ShadowController.Form.HUMAN
	var e := ombre.echelle
	var goutte := morceau.global_position
	var vers := (goutte - ombre.global_position) * Vector3(1, 0, 1)
	vers = vers.normalized() if vers.length() > 0.01 else Vector3.LEFT
	var jeu := ((_oeil_jeu - goutte) * Vector3(1, 0, 1)).normalized()
	var devant := vers.cross(Vector3.UP)
	if devant.dot(jeu) < 0.0:
		devant = -devant
	if debout:
		devant = (devant + vers * 0.75).normalized()
	var ici := goutte - vers * (0.38 if debout else 0.42) * e
	ici.y = ombre.global_position.y
	var contre := goutte + Vector3.UP * 0.74 * e if debout else goutte
	ombre.placer(ici, goutte if debout else ici + devant)
	ombre.humeur.sens = signf(devant.cross(Vector3.UP).dot(vers))
	morceau.regarder((devant - vers).normalized())
	ombre.ressentir(&"curieuse", 1.2, goutte + Vector3.UP * 0.03)
	if debout:
		ombre.get_node(^"Spirit").jouer_poses(SERRE)
	cin.sur_elle(ombre, 0.62 if debout else 0.44, 0.02 if debout else 0.12, jeu.signed_angle_to(devant, Vector3.UP), 36.0)
	await _attendre(0.7 if debout else 0.95)      # à plat, le temps de lever la tête
	if not is_instance_valid(morceau) or not is_instance_valid(ombre):
		return
	ombre.ressentir(&"tendre", 2.6, ici + devant + vers * 0.4)
	morceau.se_calmer()
	var t := create_tween()
	t.tween_property(morceau, "global_position", contre, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var bras: Array[BrasEncre] = []
	if not debout:
		# Un bras par-devant, l'autre par-derrière.
		for ou: Array in [[-1.0, devant * 0.18 + Vector3.UP * 0.17, devant * 0.9], [1.0, vers * 0.17 + Vector3.UP * 0.22, Vector3.UP * 0.9 - devant * 0.5]]:
			var b := BrasEncre.tendre(self, ombre, ou[0] * ombre.humeur.sens, contre + ou[1] * e)
			b.arrivee = ou[2]
			b.agite = 0.05
			b.paume = 0.5
			b.serre = 0.4
			b.aller(1.0, 0.35)
			bras.append(b)
	await _attendre(1.45)
	for b in bras:
		b.rentrer(0.25)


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
	Son.jouer(&"morceau", double.global_position, -12.0, 0.2)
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
