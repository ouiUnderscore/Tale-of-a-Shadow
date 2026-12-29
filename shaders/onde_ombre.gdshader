shader_type spatial;
// Un rond dans l'ombre, comme dans l'eau : elle s'y fond (il se referme sur elle), elle en
// ressort (il s'élargit). Voir scripts/ombre/onde.gd.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 couleur : source_color = vec4(0.55, 0.62, 1.0, 1.0);
uniform float age : hint_range(0.0, 1.0) = 0.0;
// 1 : elle ressort ; 0 : elle se fond.
uniform float sort = 1.0;

float rond(float d, float a, float trait) {
	// Il ralentit en s'élargissant, comme une vraie onde.
	float r = 0.9 * (1.0 - pow(1.0 - clamp(a, 0.0, 1.0), 2.0));
	float x = (d - r) / trait;
	return exp(-x * x) * smoothstep(0.0, 0.15, a) * (1.0 - smoothstep(0.55, 1.0, a));
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = mix(1.0 - age, age, sort);
	float onde = rond(d, a, 0.07) + 0.55 * rond(d, a * 1.2 - 0.3, 0.05);
	ALBEDO = couleur.rgb * onde * 0.4 * smoothstep(1.0, 0.85, d);
}
