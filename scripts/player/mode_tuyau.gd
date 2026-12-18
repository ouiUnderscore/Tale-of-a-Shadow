class_name ModeTuyau
extends Node
## L'ombre dans les tuyaux (les canalisations, vues en coupe), créé par
## `ShadowController` quand `en_tuyau` est vrai.
##
## - Le visuel : ni flaque ni humanoïde, l'ombre prend la forme du tuyau, un
##   boudin d'encre qui en remplit toute la section, couché dans les tuyaux
##   couchés (incliné dans la montée), debout dans les tuyaux verticaux. Ses
##   yeux et son halo regardent la caméra.
## - Le mouvement : dans un tuyau vertical, on monte (haut) et on descend
##   (bas) ; sans touche, l'encre reste accrochée aux parois. Au pied d'un
##   tuyau vertical, haut fait entrer dedans. Les touches avant/arrière ne
##   déplacent plus en profondeur (le tuyau n'en a pas).
## Pour le jeu, c'est toujours la flaque (forme FLAT, même collision).

var ombre: ShadowController
## Accrochée dans un tuyau vertical (pas de gravité).
var agrippee := false

var _boudin: MeshInstance3D
var _mat: ShaderMaterial
## Le maillage de la flaque (ses yeux sont ses enfants : on éteint ses
## couches de rendu au lieu de le cacher).
var _blob: MeshInstance3D
var _couches_blob := 1
var _axe := Vector3.RIGHT
var _debout := 0.0
var _centre := Vector3.ZERO
var _longueur := 0.3
## Sens de la coulée, couché (l'avant du boudin, où sont les yeux).
var _face := Vector3.RIGHT


func _ready() -> void:
	_boudin = MeshInstance3D.new()
	_boudin.name = "BoudinTuyau"
	var m := CapsuleMesh.new()
	m.radial_segments = 24
	m.rings = 8
	_boudin.mesh = m
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/encre_tuyau.gdshader")
	_boudin.material_override = _mat
	_boudin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boudin.top_level = true
	add_child(_boudin)
	_blob = ombre.get_node("Visual").find_child("ShadowBlob", true, false) as MeshInstance3D
	if _blob:
		_couches_blob = _blob.layers


## Le mouvement dans les tuyaux, avant la gravité. Renvoie l'entrée à
## appliquer au déplacement horizontal.
func physique(delta: float, entree: Vector2) -> Vector2:
	var monte := -entree.y
	entree.y = 0.0
	if ombre.form != ShadowController.Form.FLAT or ombre.is_dead:
		_lacher()
		return entree
	var droite := _droite()
	var pied := ombre.global_position
	var puits: Variant = _centre_puits(pied + Vector3.UP * 0.12, droite)
	var dessus: Variant = _centre_puits(pied + Vector3.UP * 0.3, droite)
	if not agrippee and monte > 0.3 and (puits != null or dessus != null):
		agrippee = true
	if not agrippee:
		return entree
	var vy := 0.0
	if monte > 0.3:
		vy = vitesse() * monte
	elif monte < -0.3:
		vy = vitesse() * monte
	elif puits == null:
		# Sorti par le haut, dans un tuyau couché : on se pose.
		vy = -vitesse()
	ombre.velocity.y = vy
	# Au centre du tuyau vertical : le boudin y entre sans buter sur le bord.
	var c: Variant = puits if puits != null else dessus
	if c != null and absf(monte) > 0.3 or puits != null:
		var ecart := ((c as Vector3) - pied).dot(droite) if c != null else 0.0
		ombre.global_position += droite * ecart * minf(1.0, 15.0 * delta)
	if puits != null:
		entree.x = 0.0
	if ombre.is_on_floor() and monte <= 0.3:
		_lacher()
	else:
		# Mesurer la lumière là où est l'encre, pas au fond du puits : une
		# normale à peine penchée (le capteur ne la prend plus pour le sol) ;
		# c'est le dessus de l'encre qui reçoit la lumière d'en haut.
		ombre.get_node("LightSensor").set(&"normale", (Vector3.UP + droite * 0.1).normalized())
	return entree


func vitesse() -> float:
	return ombre.vitesse_tuyau


func _lacher() -> void:
	if agrippee:
		agrippee = false
		ombre.get_node("LightSensor").set(&"normale", Vector3.UP)


func _droite() -> Vector3:
	var cam := ombre.get_viewport().get_camera_3d()
	var d := cam.global_basis.x if cam else Vector3.RIGHT
	d.y = 0.0
	return d.normalized() if d.length_squared() > 1e-6 else Vector3.RIGHT


## Centre d'un tuyau vertical autour de `p` (parois des deux côtés, à moins
## d'un rayon et demi), ou null.
func _centre_puits(p: Vector3, droite: Vector3) -> Variant:
	var espace := ombre.get_world_3d().direct_space_state
	var portee := ombre.rayon_tuyau * 1.5
	var touches: Array[Vector3] = []
	for s in [1.0, -1.0]:
		var q := PhysicsRayQueryParameters3D.create(p, p + droite * s * portee, ombre.collision_mask,
				[ombre.get_rid()])
		var h := espace.intersect_ray(q)
		if h.is_empty():
			return null
		touches.append(h.position)
	return (touches[0] + touches[1]) * 0.5


## Le visuel, après celui de la flaque (il le remplace).
func visuel(delta: float) -> void:
	var o := ombre
	var plat := o.form == ShadowController.Form.FLAT and o.morph < 0.05 and not o.is_dead and not o.possessed
	_boudin.visible = plat
	if _blob:
		_blob.layers = 0 if plat else _couches_blob
	if not plat:
		return
	# En l'air (accrochée), la flaque cacherait $Visual, et ses yeux avec.
	(o.get_node("Visual") as Node3D).visible = true
	var air_drop := o.get_node("AirDrop") as Node3D
	air_drop.visible = false
	(o.get_node("Silhouette") as Node3D).visible = false
	var cam := o.get_viewport().get_camera_3d()
	var vers_cam := cam.global_basis.z if cam else Vector3.BACK
	# Couché (au sol) ou debout (accroché, en chute).
	var au_sol := o.is_on_floor() and not agrippee
	_debout = move_toward(_debout, 0.0 if au_sol else 1.0, delta * 6.0)
	var n := o.get_floor_normal() if o.is_on_floor() else Vector3.UP
	var avant := Basis(Vector3.UP, (o.get_node("Visual") as Node3D).rotation.y) * Vector3.FORWARD
	# Le long du tuyau (l'axe de l'écran), du côté où l'ombre regarde.
	var droite := _droite()
	var cote := droite if avant.dot(droite) >= 0.0 else -droite
	var couche := (cote - n * cote.dot(n)).normalized()
	_face = couche
	var cible := couche.slerp(Vector3.UP, _debout).normalized()
	# La capsule est symétrique : le sens le plus proche, sans demi-tour (une
	# interpolation entre deux sens opposés passerait face à la caméra).
	if cible.dot(_axe) < 0.0:
		cible = -cible
	_axe = _axe.slerp(cible, 1.0 - exp(-14.0 * delta)).normalized()
	# Section du tuyau ; longueur selon l'encre et la coulée.
	var r := o.rayon_tuyau * 0.9
	var vitesse_h := Vector2(o.velocity.x, o.velocity.z).length()
	var coulee := clampf(maxf(vitesse_h, absf(o.velocity.y) * 0.6) / maxf(o.flat_speed * sqrt(o.echelle), 0.01), 0.0, 1.0)
	var l := o.longueur_tuyau * lerpf(0.6, 1.0, o.get_blob_scale()) * (1.0 + coulee * 0.35)
	_longueur = lerpf(_longueur, maxf(l, 2.0 * r + 0.01), 1.0 - exp(-10.0 * delta))
	var m := _boudin.mesh as CapsuleMesh
	m.radius = r
	m.height = _longueur
	var pied := o.global_position
	_centre = pied + (n * o.rayon_tuyau).lerp(Vector3.UP * 0.02, _debout)
	var y := _axe
	var z := (vers_cam - y * vers_cam.dot(y)).normalized()
	if z.length_squared() < 0.5:
		z = Vector3.BACK
	_boudin.global_transform = Transform3D(Basis(y.cross(z), y, z), _centre)
	_mat.set_shader_parameter(&"coulee", coulee)
	_mat.set_shader_parameter(&"agitation", clampf(o.burn, 0.0, 1.0))
	_mat.set_shader_parameter(&"demi_longueur", _longueur * 0.5)
	_yeux(cam, r)
	_halo(cam, r)


## Les yeux, face à la caméra, à l'avant du boudin (en haut, debout).
func _yeux(cam: Camera3D, r: float) -> void:
	var yeux := ombre.get_node("Visual").find_child("ShadowEyes", true, false) as Node3D
	if yeux == null or cam == null:
		return
	yeux.visible = true
	var cb := cam.global_basis.orthonormalized()
	var avant := _face.slerp(Vector3.UP, _debout).normalized()
	var c := _centre + avant * _longueur * 0.27 + Vector3.UP * r * 0.25 + cb.z * r * 1.02
	var s := ombre.get_blob_scale() * ombre.echelle
	yeux.global_transform = Transform3D(cb.scaled_local(Vector3.ONE * s), c)


## Le halo : un anneau allongé, face caméra, autour du boudin.
func _halo(cam: Camera3D, r: float) -> void:
	var halo := ombre.get_node("Halo") as MeshInstance3D
	if not halo.visible or cam == null:
		return
	var cb := cam.global_basis.orthonormalized()
	var x := (_axe - cb.z * _axe.dot(cb.z)).normalized()
	var z := cb.z.cross(x)
	# Le plan du halo fait 2,5 m.
	var long := (_longueur + r * 1.6) / 2.5
	var large := r * 3.2 / 2.5
	halo.global_transform = Transform3D(Basis(x, cb.z, -z).scaled_local(Vector3(long, 1.0, large)),
			_centre - cb.z * r * 1.2)
	var mat := halo.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"face_camera", 0.0)
