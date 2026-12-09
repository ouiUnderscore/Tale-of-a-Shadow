// Évaporation : l'air chaud tremble au-dessus de l'ombre quand elle est
// éclairée (mirage de désert), pour montrer qu'elle se dissout.
// Lit l'image déjà rendue et la décale. Les ondes et le décalage sont réglés
// en pixels à l'écran : l'effet reste lisible quelle que soit la taille de
// l'ombre (tache de 20 cm dans la chambre comme ombre humaine des salles de test).
shader_type spatial;
// fog_disabled : l'image lue contient déjà le brouillard ; sans ça, il serait
// ajouté une deuxième fois sur le quad (rectangle visible).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// Décalage max, en part de la largeur du quad à l'écran...
uniform float amount = 0.05;
// ... mais jamais moins que ce nombre de pixels (petite ombre lointaine).
uniform float min_pixels = 3.0;
// Longueur d'onde des volutes, en part de la hauteur du quad, au minimum en pixels.
uniform float wavelength = 0.12;
uniform float min_wavelength_pixels = 7.0;
// Miroitement : sur un sol uni il n'y a rien à déformer, l'air chaud se voit
// alors à ses reflets clairs qui ondulent.
uniform float shimmer = 0.3;
// Vitesse de montée de l'air chaud, en hauteurs de quad par seconde.
uniform float rise_speed = 0.55;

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
	// Taille du quad à l'écran, en pixels.
	vec2 quad_px = 1.0 / max(fwidth(uv), vec2(1e-5));
	// Colonne qui part du sol (bas du quad) et s'efface en montant et sur les côtés.
	float side = smoothstep(0.0, 0.3, uv.x) * smoothstep(1.0, 0.7, uv.x);
	float height = 1.0 - uv.y;            // 0 = sol, 1 = haut du quad
	float mask = side * smoothstep(0.0, 0.12, height) * (1.0 - smoothstep(0.45, 1.0, height));
	// Ondes qui montent, plus serrées près du sol (comme l'air chaud).
	float lambda = max(wavelength, min_wavelength_pixels / quad_px.y);
	float y = height / lambda - TIME * rise_speed / lambda;
	float x = uv.x * quad_px.x / max(quad_px.y, 1.0) / lambda;
	vec2 w = vec2(
		sin(y * 6.283 + sin(x * 2.1 + TIME * 1.3) * 1.5),
		cos(y * 4.6 + x * 1.7) * 0.5);
	// Décalage converti en coordonnées écran.
	float px = max(amount * quad_px.x, min_pixels);
	vec2 off = w * px / VIEWPORT_SIZE * strength * mask;
	vec3 c = textureLod(screen_tex, SCREEN_UV + off, 0.0).rgb;
	float glint = (0.5 + 0.5 * w.x) * (0.5 + 0.5 * sin(y * 3.1 - x * 2.3));
	ALBEDO = c * (1.0 + shimmer * strength * mask * (glint - 0.3));
	ALPHA = smoothstep(0.0, 0.15, mask) * step(0.001, strength);
}
