shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Ombre d'un hôte au sol. Pendant l'entrée en possession, l'encre de l'ombre
// se répand dans cette ombre depuis le point de contact (`origin`) et la
// noircit ; une fois l'hôte possédé, son ombre reste plus noire.

uniform float base_alpha = 0.45;
uniform float dark_alpha = 0.97;
// 0 = ombre normale, 1 = entièrement noircie.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Point de départ du noircissement, en UV (0..1).
uniform vec2 origin = vec2(0.5);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float edge = clamp((1.0 - d) * 2.5, 0.0, 1.0);
	// Front d'encre ondulé qui avance depuis le point de contact.
	float wobble = sin(atan(UV.y - origin.y, UV.x - origin.x) * 7.0 + TIME * 6.0) * 0.03;
	float reach = progress * 1.6;
	float dark = progress >= 0.999 ? 1.0 : smoothstep(reach + 0.06, reach - 0.06, length(UV - origin) + wobble);
	dark *= step(0.001, progress);
	ALBEDO = vec3(0.0, 0.0, 0.01);
	ALPHA = edge * mix(base_alpha, dark_alpha, dark);
}
