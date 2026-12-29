shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 1;   // « c'est elle » : voir silhouette_ombre.gdshader
// L'écharpe de l'ombre (EcharpeOmbre) : la même encre qu'elle, plus mate, un peu plus claire
// pour qu'on la suive des yeux. Le tour de cou est un maillage ordinaire ; un pan est
// une grille posée le long des points calculés par le script ; une petite image, faite
// une fois pour toutes, en mange les bords : lambeaux, trous, bouts effilochés.

#include "res://shaders/surface_encre.gdshaderinc"

const int N = 9;
uniform bool pan = false;
uniform vec3 points[N];
uniform vec3 travers[N];        // vers où va la largeur, en chaque point
uniform float largeur = 0.1;
uniform sampler2D lambeaux : filter_linear, repeat_disable;   // ce qui reste du tissu
uniform vec3 rim_color : source_color = vec3(0.34, 0.39, 0.72);   // le même nom que l'encre du corps : elles rougeoient ensemble
uniform float clarte = 0.105;

varying float hors;

vec3 courbe(vec3 a, vec3 b, vec3 c, vec3 d, float t) {
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}

void vertex() {
	if (pan) {
		float u = UV.x * float(N - 1);
		int i = min(int(u), N - 2);
		float t = u - float(i);
		vec3 a = points[max(i - 1, 0)], b = points[i], c = points[i + 1], d = points[min(i + 2, N - 1)];
		vec3 w = normalize(mix(travers[i], travers[i + 1], t) + vec3(0.0, 1e-4, 0.0));
		vec3 p = courbe(a, b, c, d, t);
		vec3 t_ = normalize(courbe(a, b, c, d, t + 0.05) - courbe(a, b, c, d, t - 0.05) + vec3(1e-5));
		VERTEX = p + w * (UV.y * 2.0 - 1.0) * largeur * mix(0.55, 1.0, smoothstep(0.0, 0.3, UV.x)) * (1.0 + 0.12 * UV.x);
		NORMAL = normalize(cross(t_, w) + vec3(1e-5));
	}
	hors = smoothstep(-0.01, 0.02, hauteur_encre(VERTEX));
	VERTEX = emerger(VERTEX, NORMAL, 0.0);
}

void fragment() {
	if (pan) {
		if (texture(lambeaux, UV).r < 0.5) {
			discard;
		}
	}
	// Aucune lampe ne l'éclaire, et la nuit qu'elle avale à ses pieds ne l'éteint pas.
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float face = abs(dot(NORMAL, normalize(vec3(-0.45, 0.8, 0.3))));
	float bordure = 1.0 - abs(dot(NORMAL, VIEW));
	EMISSION = rim_color * clarte * hors * (0.35 + 0.8 * face + 0.7 * bordure * bordure);
}
