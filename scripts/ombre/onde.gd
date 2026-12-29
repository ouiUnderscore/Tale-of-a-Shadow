class_name Onde
extends MeshInstance3D
## L'ombre où elle se fond est comme de l'eau : un rond s'y referme quand elle entre
## (« s'étirer »), un autre s'élargit là où elle ressort. On voit où ça commence, et où
## ça finit. Une image, rien de plus : elle n'éclaire pas.

const SHADER := preload("res://shaders/onde_ombre.gdshader")
const DUREE := 0.6
## Son plus grand rond, en rayons de flaque.
const LARGE := 3.2


static func faire(ombre: ShadowController, sort: bool) -> Onde:
	var o := Onde.new()
	o.name = "Onde"
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * 2.0 * LARGE * ombre.rayon_au_sol()
	o.mesh = plan
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"sort", 1.0 if sort else 0.0)
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.top_level = true
	ombre.add_child(o)
	o.global_position = (ombre.get_node("LightSensor") as LightSensor).get_ground_point() + Vector3.UP * 0.006
	var t := o.create_tween()
	t.tween_method(func(x: float) -> void: mat.set_shader_parameter(&"age", x), 0.0, 1.0, DUREE)
	t.tween_callback(o.queue_free)
	return o
