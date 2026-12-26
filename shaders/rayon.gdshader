shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Le rayon de la fenêtre dans l'air (prologue) : on voit d'où vient la lumière, et où elle
// s'arrête, même quand le brouillard est coupé dans les réglages. UV.x : de la fenêtre au sol.

uniform vec3 couleur : source_color = vec3(0.78, 0.74, 1.0);
uniform float force = 0.0;

void fragment() {
	float grain = 0.86 + 0.14 * sin(UV.y * 34.0 + TIME * 0.7) * sin(UV.y * 13.0 - TIME * 0.4);
	ALBEDO = couleur * force * grain * smoothstep(0.0, 0.04, UV.x) * mix(1.0, 0.45, UV.x);
}
