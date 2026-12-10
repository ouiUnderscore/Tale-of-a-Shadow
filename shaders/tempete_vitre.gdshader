shader_type spatial;
render_mode unshaded, cull_disabled;
// Tempête pas naturelle vue par la fenêtre (prologue de la chambre) : des
// nuages qui tournent en spirale autour de la lune, une lueur violette au
// centre du tourbillon, des éclairs. Posé sur la vitre (1,24 × 1,14 m), en
// coordonnées locales du maillage.

// Rotation du tourbillon (radians), avancée par le script : la vitesse
// peut changer sans à-coup.
uniform float phase = 0.0;
// Force de la lueur au cœur du tourbillon.
uniform float intensite = 1.0;
// Flash blanc de l'éclair (0..1).
uniform float eclair = 0.0;
// Trait de foudre visible (0..1) et sa forme (graine).
uniform float trait = 0.0;
uniform float graine = 1.0;
// 0 = tempête, 1 = nuit calme (la lune seule).
uniform float calme = 0.0;
uniform vec2 oeil = vec2(0.68, 0.64);
uniform vec2 taille = vec2(1.24, 1.14);
uniform vec3 couleur_nuit : source_color = vec3(0.035, 0.04, 0.09);
uniform vec3 couleur_lueur : source_color = vec3(0.55, 0.42, 1.0);
uniform vec3 couleur_lune : source_color = vec3(0.86, 0.9, 1.0);

varying vec2 vuv;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * bruit(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	vuv = VERTEX.xy / taille + 0.5;
}

void fragment() {
	vec2 p = (vuv - oeil) * vec2(taille.x / taille.y, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float tempete = 1.0 - calme;
	// Spirale : l'angle se tord avec le rayon, le tout tourne avec `phase`.
	float tw = a + phase + 2.6 * log(r + 0.06) * tempete;
	vec2 q = vec2(cos(tw), sin(tw)) * r;
	float n = fbm(q * 7.0 + vec2(phase * 0.15, 3.0));
	float bras = 0.5 + 0.5 * sin(4.0 * tw + n * 6.5);
	float nuage = smoothstep(0.38, 0.72, n * 0.75 + bras * 0.45) * smoothstep(0.06, 0.2, r) * tempete;

	// La pièce est exposée ×3 : tout est très sombre ici, sauf la lune et le
	// cœur du tourbillon.
	float lune = smoothstep(0.08, 0.07, r);
	float coeur = exp(-r * 10.0);
	float lointain = exp(-r * 3.5);
	vec3 col = couleur_nuit * 0.25 * (1.0 + 2.0 * calme);
	col += couleur_lueur * (coeur * 0.35 + lointain * 0.025) * intensite * tempete;
	col += couleur_lune * (exp(-r * 8.0) * 0.12 + 0.01) * calme;
	// Nuages : presque noirs, bordés de violet du côté du tourbillon.
	float bord = clamp(nuage * (1.0 - nuage) * 4.0, 0.0, 1.0);
	vec3 c_nuage = couleur_nuit * 0.12 + couleur_lueur * bord * lointain * 0.09 * intensite;
	col = mix(col, c_nuage, nuage);
	col += couleur_lune * lune * (1.0 - nuage * 0.9) * 0.45;

	// Trait de foudre : du haut de la vitre vers l'œil, en zigzag.
	if (trait > 0.0) {
		float y = vuv.y;
		float x0 = mix(0.22 + 0.2 * hash(vec2(graine, 1.0)), oeil.x, clamp((1.0 - y) / (1.0 - oeil.y), 0.0, 1.0));
		float x = x0 + (fbm(vec2(y * 9.0, graine * 3.1)) - 0.5) * 0.22;
		float d = abs(vuv.x - x);
		float haut = step(oeil.y, y);
		float coeur_trait = smoothstep(0.012, 0.0, d) * haut;
		float aura = exp(-d * 40.0) * haut;
		col += vec3(0.95, 0.9, 1.0) * (coeur_trait * 1.5 + aura * 0.25) * trait;
	}
	col += vec3(0.92, 0.9, 1.0) * eclair * (0.25 + 0.3 * (1.0 - nuage));
	ALBEDO = col;
}
