shader_type spatial;
render_mode cull_disabled;
// La vitre de la porte d'entrée : un verre martelé. On devine la lampe du perron
// (une tache chaude, en haut), jamais ce qu'il y a dehors. La pluie coule de
// l'autre côté. Une émission n'éclaire rien : la lumière du sol est LUM_Perron.

// 0 : perron éteint ; EssaiPorte la baisse quand la poussière passe devant.
uniform float lueur = 0.8;
// Coin bas gauche et taille de la vitre, dans le repère du maillage.
uniform vec2 coin = vec2(0.0);
uniform vec2 taille = vec2(0.66, 0.7);
uniform vec2 lampe = vec2(0.56, 0.86);
uniform vec3 chaud : source_color = vec3(1.0, 0.72, 0.4);
uniform vec3 nuit : source_color = vec3(0.16, 0.2, 0.32);

// L'enfant endormi que la tempête porte, derrière la vitre (EssaiPorte) : son image, combien
// on le voit, et ce que le vent en a déjà pris.
uniform sampler2D enfant : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform float corps = 0.0;
uniform float defait = 0.0;

varying vec2 m;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Hauteur du verre : des creux ronds, serrés, de 2 cm.
float marteau(vec2 p) {
	vec2 c = p / 0.02;
	vec2 id = floor(c);
	float d = 1.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 v = id + vec2(float(i), float(j));
			vec2 o = vec2(hash(v), hash(v + 17.3));
			d = min(d, length(c - v - o));
		}
	}
	return d;
}

// La lampe à travers le verre, floue.
float halo(vec2 p) {
	vec2 e = (p / taille - lampe) * vec2(1.0, 0.8);
	return 0.14 + 1.3 * exp(-dot(e, e) * 6.5);
}

// Lui, en un point de la vitre (m), adouci sur `flou` mètres.
vec4 lui(vec2 p, float flou) {
	vec4 c = vec4(0.0);
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 1.2566 + 0.4;
		vec2 q = (p + vec2(cos(a), sin(a)) * flou) / taille;
		vec4 t = texture(enfant, clamp(vec2(q.x, 1.0 - q.y), 0.0, 1.0));
		// Le fond vert s'en va ; lui n'a pas de vert.
		float vert = t.g - max(t.r, t.b);
		t.a = 1.0 - clamp(vert * 1.4, 0.0, 1.0);
		t.g = min(t.g, max(t.r, t.b));
		c += vec4(t.rgb * t.a, t.a);
	}
	return c / 5.0;
}

void vertex() {
	m = VERTEX.xy - coin;
}

void fragment() {
	float h = marteau(m);
	vec2 pente = vec2(marteau(m + vec2(0.0015, 0.0)) - h, marteau(m + vec2(0.0, 0.0015)) - h) / 0.0015 * 0.02;
	float g = halo(m + pente * 0.055);
	// Les filets de pluie, dehors : des colonnes de 5 cm, flous derrière le verre.
	float k = floor(m.x / 0.05);
	float hc = hash(vec2(k, 5.0));
	float eau = 0.0;
	if (hc < 0.6) {
		float x = (fract(m.x / 0.05) - 0.5 - (hash(vec2(k, 9.0)) - 0.5) * 0.4) * 0.05 + pente.x * 0.002;
		float tete = fract(-TIME * mix(0.05, 0.13, hash(vec2(k, 2.0))) + hc * 7.0) * (taille.y + 0.3) - 0.15;
		float dy = m.y - tete;
		eau = smoothstep(0.012, 0.004, length(vec2(x, dy * 0.6)));
		eau = max(eau, smoothstep(0.007, 0.002, abs(x)) * step(0.0, dy) * exp(-dy * 5.0) * 0.7);
	}
	g *= 1.0 - eau * 0.45;
	vec3 dehors = vec3(0.0);
	float cache = 0.0;
	if (corps > 0.001) {
		vec2 p = m + pente * 0.0045;
		vec4 c = lui(p, 0.003);
		cache = c.a * corps;
		// Il passe entre la lampe et nous ; la nuit violette de la tempête l'entoure.
		g *= mix(1.0, 0.16, corps) * (1.0 - cache);
		float brume = lui(p, 0.06).a * (1.0 - c.a) * corps;
		dehors = c.rgb * corps * 0.15 + (vec3(0.012, 0.011, 0.034) * corps + vec3(0.42, 0.32, 0.95) * brume * 0.03) * (1.0 - cache);
		// Le vent l'emporte : des grains de lumière filent vers la droite.
		float autour = lui(p - vec2(0.3, 0.07) * defait, 0.05).a * corps * (0.02 + 3.5 * defait * (1.0 - defait));
		vec2 grille = (p - vec2(0.15, 0.04) * TIME) / 0.013;
		vec2 id = floor(grille);
		float point = smoothstep(0.34, 0.08, length(fract(grille) - 0.3 - 0.4 * vec2(hash(id), hash(id + 7.0))));
		dehors += vec3(0.95, 0.85, 1.0) * point * step(0.6, hash(id + 3.0)) * autour * 1.4;
	}
	ALBEDO = vec3(0.1, 0.11, 0.13) * (1.0 - 0.9 * cache);
	ROUGHNESS = 0.4;
	EMISSION = chaud * g * lueur + nuit * (0.05 + 0.04 * pente.y + 0.1 * eau) * (1.0 - min(lueur, 1.0) * 0.7) * (1.0 - cache) + dehors;
}
