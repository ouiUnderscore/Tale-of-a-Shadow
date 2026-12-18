extends Piece
## La salle de bain (sur le palier, au-dessus de la cuisine) : la buée.
## Conception : docs/maison_tutoriel.md (« Salle de bain : la buée »).
##
## Décor : `assets/levels/salle_de_bain/salle_de_bain.glb` (Blender,
## `tools/blender/salle_de_bain.py`). On arrive sous la porte du palier
## (Entree_Palier).
##
## - La lune entre par la fenêtre de toit, au-dessus de l'alcôve du lavabo,
##   et frappe le grand miroir du fond ; le miroir la renvoie en un rectangle
##   vif sur le sol, en travers de l'entrée de l'alcôve (LUM_Reflet_Miroir,
##   le symétrique de la lune par le miroir). Le meuble du lavabo en garde le
##   pied dans l'ombre. Un faible renvoi fait la pénombre ailleurs.
## - Le noir total est dans la baignoire, derrière le rideau tiré.
## - Le jeu : debout dans la baignoire, l'ombre ouvre l'eau chaude (E sur le
##   mitigeur). L'eau coule, la vapeur monte et remplit la pièce, le miroir
##   s'embue ; le reflet pâlit en continu (environ 5 s) jusqu'à la pénombre,
##   et le chemin de la bonde s'ouvre. La douche reste ouverte (Monde :
##   « bain/douche »).
## - La bonde mène à l'évier de la cuisine (les canalisations viendront).
## Aucun texte.

## Jour sous la porte du palier (la collision commence d'autant plus haut).
@export var jour_porte := 0.05
## Énergie du reflet, miroir net (celle du décor) puis embué : la bande
## retombe dans la pénombre, sous le seuil de brûlure.
@export var energie_embuee := 0.05
## Le temps que la vapeur atteigne le miroir, puis celui de la buée.
@export var delai_vapeur := 1.0
@export var duree_buee := 5.0
## Densité de la vapeur, pièce pleine, et au-dessus de la baignoire.
@export var densite_vapeur := 0.25
@export var densite_panache := 0.8

## Où l'eau sort du pommeau, et le fond de la baignoire (repère de la pièce).
const POMMEAU := Vector3(0.17, 1.86, -2.82)
const FOND := 0.2

var _reflet: Light3D
var _energie_nette := 40.0
var _miroir: MeshInstance3D
var _verre_net: StandardMaterial3D
var _verre: StandardMaterial3D
var _mitigeur: Interactable
var _eau: GPUParticles3D
var _vapeur: FogVolume
var _brume: FogMaterial
var _panache: FogMaterial
var _tween: Tween
## Avancée de la buée, de 0 (miroir net) à 1 (embué).
var buee := 0.0


func _entrer() -> void:
	Son.ambiance(&"douche" if douche_ouverte() else &"", 0.0, 1.5)


func _preparer() -> void:
	degager_dessous(find_child("OBJ_Porte_Palier", true, false) as MeshInstance3D, jour_porte)
	separer_fantomes([find_child("LUM_Renvoi_Piece", true, false)])
	_reflet = find_child("LUM_Reflet_Miroir", true, false) as Light3D
	if _reflet:
		_energie_nette = _reflet.light_energy
	_preparer_miroir()
	_preparer_eau()
	_preparer_vapeur()
	_preparer_mitigeur()
	var ouverte := douche_ouverte()
	_couler(ouverte)
	poser_buee(1.0 if ouverte else 0.0)
	poser_vapeur(1.0 if ouverte else 0.0)


## Vrai une fois l'eau chaude ouverte.
static func douche_ouverte() -> bool:
	return bool(Monde.lire("bain/douche", false))


## Le mitigeur : on l'atteint debout, du fond de la baignoire (la zone tient
## le bout de la baignoire, du fond au robinet).
func _preparer_mitigeur() -> void:
	var objet := find_child("OBJ_Mitigeur", true, false) as MeshInstance3D
	if objet == null:
		return
	var zone := Interactable.new()
	_mitigeur = zone
	zone.name = "Mitigeur"
	zone.requires_human_form = true
	zone.prompt_height = 0.12
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.5, 0.7, 0.6)
	forme.shape = boite
	forme.position = Vector3(0.25, -0.3, 0.0)
	zone.add_child(forme)
	add_child(zone)
	zone.global_position = centre(objet)
	zone.interacted.connect(_sur_mitigeur)
	_activer_mitigeur(not douche_ouverte())


func _activer_mitigeur(oui: bool) -> void:
	if _mitigeur:
		_mitigeur.monitorable = oui
		_mitigeur.get_child(0).set_deferred(&"disabled", not oui)


func _sur_mitigeur(shadow: ShadowController) -> void:
	if douche_ouverte():
		return
	var cible := centre(find_child("OBJ_Mitigeur", true, false) as MeshInstance3D)
	var contact := shadow.geste_vers(cible) if shadow else 0.0
	if contact > 0.0:
		await get_tree().create_timer(contact).timeout
	ouvrir_douche()


## Ouvre l'eau chaude : l'eau coule, la vapeur monte, puis le miroir
## s'embue et le reflet pâlit.
func ouvrir_douche() -> void:
	if douche_ouverte():
		return
	Monde.noter("bain/douche", true)
	_activer_mitigeur(false)
	Son.jouer(&"robinet", centre(find_child("OBJ_Mitigeur", true, false) as MeshInstance3D), -4.0)
	Son.ambiance(&"douche", 0.0, 1.0)
	_couler(true)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_method(poser_vapeur, 0.0, 1.0, delai_vapeur + duree_buee * 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(poser_buee, buee, 1.0, duree_buee).set_delay(delai_vapeur)


## Pose la buée à `x` (0 : miroir net, 1 : embué) : le verre du miroir et
## le reflet. Le reflet baisse en proportion (échelle log) : on le
## voit pâlir d'un bout à l'autre, il ne s'éteint pas d'un coup à la fin.
func poser_buee(x: float) -> void:
	buee = clampf(x, 0.0, 1.0)
	if _reflet:
		_reflet.light_energy = _energie_nette * pow(energie_embuee / _energie_nette, buee)
	if _verre:
		_verre.roughness = lerpf(_verre_net.roughness, 0.75, buee)
		_verre.metallic = lerpf(_verre_net.metallic, 0.25, buee)
		_verre.albedo_color = _verre_net.albedo_color.lerp(Color(0.35, 0.36, 0.38), buee)


## La vapeur, de 0 (rien) à 1 (la pièce pleine) : elle sort d'abord de la
## baignoire (le panache, au-dessus du rideau), puis gagne toute la pièce.
func poser_vapeur(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if _panache:
		_panache.density = densite_panache * clampf(v * 3.0, 0.0, 1.0)
	if _brume:
		_brume.density = densite_vapeur * v


## Le verre du miroir : une copie qu'on embue.
func _preparer_miroir() -> void:
	_miroir = find_child("OBJ_Miroir", true, false) as MeshInstance3D
	if _miroir == null or _miroir.mesh == null:
		return
	_verre_net = _miroir.mesh.surface_get_material(0) as StandardMaterial3D
	if _verre_net == null:
		return
	_verre = _verre_net.duplicate() as StandardMaterial3D
	_miroir.set_surface_override_material(0, _verre)


## L'eau de la douche : des filets qui tombent du pommeau au fond.
func _preparer_eau() -> void:
	_eau = GPUParticles3D.new()
	_eau.name = "EauDouche"
	_eau.amount = 160
	_eau.lifetime = 0.5
	_eau.emitting = false
	_eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3(0.6, -1.0, 0.0)
	p.spread = 12.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.03
	_eau.process_material = p
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.006, 0.07)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	goutte.material = m
	_eau.draw_pass_1 = goutte
	var t := (POMMEAU.y - FOND) / 1.0
	_eau.visibility_aabb = AABB(Vector3(-0.3, -t - 0.2, -0.3), Vector3(0.9, t + 0.4, 0.6))
	add_child(_eau)
	_eau.global_position = global_transform * POMMEAU


## La vapeur : un volume de brouillard qui tient toute la pièce, plus dense
## en bas, autour de la baignoire.
func _preparer_vapeur() -> void:
	_vapeur = FogVolume.new()
	_vapeur.name = "Vapeur"
	_vapeur.size = Vector3(5.4, 2.6, 3.4)
	_brume = FogMaterial.new()
	_brume.density = 0.0
	_brume.albedo = Color(0.92, 0.93, 0.95)
	_brume.edge_fade = 0.4
	# Dans la pénombre, la vapeur prend le peu de lumière de la pièce : une
	# faible lueur grise la rend visible sans éclairer quoi que ce soit (un
	# brouillard n'éclaire pas le sol, le capteur ne le voit pas).
	_brume.emission = Color(0.22, 0.225, 0.235)
	_vapeur.material = _brume
	add_child(_vapeur)
	_vapeur.position = Vector3(2.6, 1.3, -1.6)
	# Le panache : la vapeur qui sort de la baignoire, devant le rideau.
	var panache := FogVolume.new()
	panache.name = "Panache"
	panache.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	panache.size = Vector3(2.4, 1.8, 1.3)
	_panache = FogMaterial.new()
	_panache.density = 0.0
	_panache.albedo = _brume.albedo
	_panache.emission = Color(0.22, 0.225, 0.235)
	_panache.height_falloff = 0.0
	panache.material = _panache
	add_child(panache)
	panache.position = Vector3(0.9, 1.6, -2.3)


func _couler(oui: bool) -> void:
	if _eau:
		_eau.emitting = oui
