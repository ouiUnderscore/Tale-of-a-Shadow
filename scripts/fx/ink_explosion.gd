class_name InkExplosion
extends Node3D
## Explosion de l'ombre au game over : la tache éclate en plusieurs
## mini-ombres qui volent dans la pièce, retombent et se dissolvent,
## avec une gerbe de gouttes d'encre sphériques
## qui s'écrasent au sol et une éclaboussure au point d'impact.
## Le nœud se supprime quand la dernière mini-ombre a disparu.

@export var fragment_count: int = 14
@export var min_radius: float = 0.07
@export var max_radius: float = 0.18
## Vitesse horizontale des mini-ombres, en m/s.
@export var min_speed: float = 2.5
@export var max_speed: float = 6.0
## Vitesse verticale au départ, en m/s.
@export var min_lift: float = 3.0
@export var max_lift: float = 7.0

## Taille du personnage qui explose (ShadowController.echelle) : longueurs
## multipliées par `echelle`, vitesses par sa racine.
@export var echelle: float = 1.0

var fragments: Array[InkFragment] = []


func _ready() -> void:
	var e := echelle
	var v := sqrt(e)
	for p in [$Drops, $Splash]:
		var gp := p as GPUParticles3D
		if not is_equal_approx(e, 1.0):
			gp.position *= e
			gp.visibility_aabb = AABB(gp.visibility_aabb.position * e, gp.visibility_aabb.size * e)
			var pm := (gp.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
			pm.emission_sphere_radius *= e
			pm.emission_ring_radius *= e
			pm.emission_ring_inner_radius *= e
			pm.initial_velocity_min *= v
			pm.initial_velocity_max *= v
			gp.process_material = pm
			var mesh := (gp.draw_pass_1 as SphereMesh).duplicate() as SphereMesh
			mesh.radius *= e
			mesh.height *= e
			gp.draw_pass_1 = mesh
		gp.emitting = true
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/ink_blob.gdshader")
	ink.set_shader_parameter(&"agitation", 0.7)
	for i in fragment_count:
		var f := InkFragment.new()
		f.radius = randf_range(min_radius, max_radius) * e
		f.ink_material = ink
		var angle := TAU * (i + randf_range(-0.3, 0.3)) / fragment_count
		var speed := randf_range(min_speed, max_speed) * v
		f.linear_velocity = Vector3(cos(angle) * speed, randf_range(min_lift, max_lift) * v, sin(angle) * speed)
		f.position = (Vector3(cos(angle), 0, sin(angle)) * 0.15 + Vector3.UP * 0.25) * e
		add_child(f)
		fragments.append(f)
		f.tree_exited.connect(_on_fragment_gone.bind(f))


func _on_fragment_gone(f: InkFragment) -> void:
	fragments.erase(f)
	if fragments.is_empty() and is_inside_tree():
		# Laisser les dernières gouttes finir leur course.
		get_tree().create_timer(0.3).timeout.connect(queue_free)
