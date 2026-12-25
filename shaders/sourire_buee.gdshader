shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// Le sourire dessiné du doigt dans la buée d'un miroir (bain_refonte.gd) : là où le
// doigt est passé, le verre redevient sombre. `avance` : 0 rien, 1 fini ; d'abord les
// deux yeux, puis la bouche. Le trajet du doigt est le même dans `_doigt` (script).

uniform float avance = 0.0;
uniform float voile = 1.0;
uniform vec3 verre : source_color = vec3(0.05, 0.07, 0.11);

float bruit(vec2 p) {
	return sin(p.x * 41.0 + 3.0 * sin(p.y * 23.0)) * sin(p.y * 37.0 + 2.0 * sin(p.x * 29.0));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	p += 0.012 * vec2(bruit(p), bruit(p.yx + 1.7));      // un doigt d'enfant, pas un compas
	float d = 9.0;
	if (avance > 0.02) d = min(d, length((p - vec2(-0.3, 0.3)) * vec2(1.0, 0.75)) - 0.055 * smoothstep(0.02, 0.12, avance));
	if (avance > 0.2) d = min(d, length((p - vec2(0.3, 0.3)) * vec2(1.0, 0.75)) - 0.055 * smoothstep(0.2, 0.3, avance));
	float a = (avance - 0.4) / 0.6;
	if (a > 0.0) {
		float fin = mix(3.5, 5.93, min(a, 1.0));
		float ici = atan(p.y - 0.12, p.x);
		if (ici < 0.0) ici += TAU;
		ici = clamp(ici, 3.5, fin);
		d = min(d, length(p - vec2(0.0, 0.12) - 0.58 * vec2(cos(ici), sin(ici))) - 0.06);
	}
	// La goutte qui coule au bout du trait.
	float coule = clamp((avance - 0.95) / 0.05, 0.0, 1.0);
	vec2 bout = vec2(0.0, 0.12) + 0.58 * vec2(cos(5.75), sin(5.75));
	if (coule > 0.0) d = min(d, length(p - vec2(bout.x, clamp(p.y, bout.y - 0.26 * coule, bout.y))) - 0.018);
	ALBEDO = verre;
	ALPHA = (1.0 - smoothstep(-0.018, 0.022, d)) * 0.88 * voile;
}
