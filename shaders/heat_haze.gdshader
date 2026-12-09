// Évaporation : léger tremblement de l'air au-dessus de l'ombre quand elle
// est éclairée, pour montrer qu'elle se dissout. Volontairement subtil
// (amount ~ 0,0025) ; lit l'image déjà rendue et la décale à peine.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float amount = 0.0025;
uniform float speed = 1.2;

void vertex() {
	// Toujours face à la caméra, en gardant l'échelle du nœud.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV;
	// Plus fort près du sol, s'efface vers le haut et sur les côtés.
	float mask = smoothstep(0.0, 0.3, uv.x) * smoothstep(1.0, 0.7, uv.x)
		* smoothstep(0.0, 0.45, uv.y) * smoothstep(1.0, 0.85, uv.y);
	float t = TIME * speed;
	// Ondes qui montent (uv.y décroît vers le haut).
	vec2 off = vec2(
		sin(uv.y * 38.0 + t * 3.1 + sin(uv.x * 11.0 + t)) ,
		cos(uv.y * 27.0 + t * 2.4 + uv.x * 7.0) * 0.6);
	off *= amount * strength * mask;
	ALBEDO = textureLod(screen_tex, SCREEN_UV + off, 0.0).rgb;
	ALPHA = mask * step(0.001, strength);
}
