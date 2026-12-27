shader_type canvas_item;
render_mode unshaded;
// L'ombre dessinée (Ouverture) : tout ce que son groupe contient se fond en une seule tache
// d'encre, cernée d'un trait pâle, comme la petite flaque du menu.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 trait : source_color = vec4(0.86, 0.88, 1.0, 1.0);
// En pixels de l'écran.
uniform float epais = 3.0;

float encre(vec2 uv) {
	return textureLod(ecran, uv, 0.0).a;
}

void fragment() {
	vec4 c = textureLod(ecran, SCREEN_UV, 0.0);
	float dedans = c.a;
	float autour = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = 6.28318 * float(i) / 12.0;
		vec2 d = vec2(cos(a), sin(a)) * SCREEN_PIXEL_SIZE;
		dedans += encre(SCREEN_UV + d * 0.7);
		autour += smoothstep(0.0, 1.0, encre(SCREEN_UV + d * epais)) + encre(SCREEN_UV + d * (epais - 0.9));
	}
	dedans /= 13.0;
	autour = clamp(autour * 0.4, 0.0, 1.0);
	vec3 noir = c.a > 0.001 ? c.rgb / c.a : vec3(0.02, 0.02, 0.05);
	COLOR = vec4(mix(trait.rgb, noir, dedans), max(dedans, autour * trait.a)) * COLOR;
}
