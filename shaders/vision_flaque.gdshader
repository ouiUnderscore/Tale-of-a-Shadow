shader_type canvas_item;
// La vue de la flaque qui rampe dans le tuyau (scripts/levels/descente.gd) :
// l'image se courbe (œil collé au tuyau), ondule comme vue à travers de
// l'encre, se teinte d'un bleu froid ; les bords sont rongés par une encre
// noire qui respire à chaque poussée et coule du haut de l'écran.

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
// 0..1 : la poussée en cours (le corps se tend, la vue se resserre).
uniform float poussee = 0.0;
// 0..1 : fondu vers la lumière de la sortie.
uniform float sortie = 0.0;

float hash(float x) { return fract(sin(x * 91.7) * 437.585); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r = length(c * vec2(1.6, 1.0));
	float a = atan(c.y, c.x);
	// Ondulation visqueuse, plus forte sur les bords et pendant la poussée.
	vec2 w = vec2(sin(uv.y * 17.0 + TIME * 2.1), cos(uv.x * 13.0 + TIME * 1.6))
			* 0.005 * (0.3 + r) * (1.0 + 1.5 * poussee);
	// L'œil au ras de la paroi : un léger fish-eye.
	vec2 f = c * (1.0 + 0.22 * r * r - 0.05 * poussee);
	vec2 s = 0.5 + f + w;
	vec3 col;
	col.r = texture(ecran, s + c * 0.006).r;
	col.g = texture(ecran, s).g;
	col.b = texture(ecran, s - c * 0.006).b;
	// L'encre : froide, un peu passée.
	float gris = dot(col, vec3(0.3, 0.5, 0.2));
	col = mix(col, vec3(gris) * vec3(0.8, 0.92, 1.1), 0.2);
	// Les bords rongés d'encre, qui respirent.
	float n = sin(a * 7.0 + TIME * 0.8) * 0.035 + sin(a * 13.0 - TIME * 1.3) * 0.02;
	float bord = smoothstep(0.5 - 0.06 * poussee + n, 0.78 + n, r);
	// Des coulures du haut de l'écran (uv.y petit = haut) : des gouttes
	// d'encre arrondies qui s'allongent et se rétractent.
	float col_id = floor(uv.x * 22.0);
	float h = hash(col_id);
	float x = (fract(uv.x * 22.0) - 0.5) / (0.25 + 0.2 * h);
	float longueur = (0.025 + 0.1 * h) * (0.6 + 0.4 * sin(TIME * (0.4 + h) + h * 6.0));
	float largeur = sqrt(max(1.0 - x * x, 0.0));
	float coulure = smoothstep(longueur * largeur + 0.006, longueur * largeur - 0.006, uv.y);
	bord = max(bord, coulure * step(0.5, h));
	col = mix(col, vec3(0.0, 0.0, 0.012), bord);
	col = mix(col, vec3(1.0, 0.93, 0.8), sortie);
	COLOR = vec4(col, 1.0);
}
