shader_type spatial;
// L'enfant (scripts/levels/enfant.gd) : ses couleurs sont dans les sommets. La tempête
// l'emporte (prologue) : il se défait en grains de lumière, un liseré au bord de ce qui
// disparaît, de ses pieds jusqu'à la main que son ombre tient (`garde`).

uniform float rugosite = 0.9;
// Le duvet du pyjama : la lumière accroche ses bords.
uniform float duvet = 0.0;
// 0 = intact, 1 = disparu.
uniform float progression = 0.0;
uniform vec3 couleur_bord : source_color = vec3(0.75, 0.62, 1.0);
// Ce qui disparaît en dernier (repère du modèle), et la distance où ça commence (m).
uniform vec3 garde = vec3(0.0, 0.5, 0.0);
uniform float portee = 1.1;

varying vec3 ici;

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
	ici = VERTEX;
}

void fragment() {
	float bord = 0.0;
	if (progression > 0.0) {
		float grain = bruit(ici * 105.0) * 0.55 + bruit(ici * 24.0) * 0.45;
		float pres = 1.0 - clamp(distance(ici, garde) / portee, 0.0, 1.0);
		float n = mix(grain, pres, 0.62);
		float seuil = progression * 1.2 - 0.1;
		if (n < seuil) {
			discard;
		}
		bord = 1.0 - smoothstep(0.0, 0.035, n - seuil);
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = rugosite;
	SPECULAR = 0.3;
	RIM = duvet;
	RIM_TINT = 0.7;
	EMISSION = couleur_bord * bord * 2.5;
}
