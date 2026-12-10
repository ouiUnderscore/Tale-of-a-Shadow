shader_type spatial;
// L'enfant emporté par la tempête (prologue) : il se défait en grains de
// lumière, d'abord par petites taches, avec un liseré lumineux au bord de ce
// qui disparaît. Remplace ses matériaux pendant le prologue.

uniform vec3 couleur : source_color = vec3(0.6, 0.5, 0.45);
uniform float rugosite = 0.7;
// 0 = intact, 1 = disparu.
uniform float progression = 0.0;
uniform vec3 couleur_bord : source_color = vec3(0.75, 0.62, 1.0);
// Peau : les joues roses sont dans les couleurs de sommet.
uniform bool couleurs_sommet = false;

varying vec3 monde;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float bruit(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = bruit(monde * 60.0) * 0.55 + bruit(monde * 16.0) * 0.45;
	float seuil = progression * 1.2 - 0.1;
	if (n < seuil) {
		discard;
	}
	float bord = (1.0 - smoothstep(0.0, 0.07, n - seuil)) * step(0.001, progression);
	vec3 c = couleur;
	if (couleurs_sommet) {
		c *= COLOR.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = rugosite;
	EMISSION = couleur_bord * bord * 2.5;
}
