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
	ALBEDO = vec3(0.1, 0.11, 0.13);
	ROUGHNESS = 0.4;
	EMISSION = chaud * g * lueur + nuit * (0.05 + 0.04 * pente.y + 0.1 * eau) * (1.0 - min(lueur, 1.0) * 0.7);
}
