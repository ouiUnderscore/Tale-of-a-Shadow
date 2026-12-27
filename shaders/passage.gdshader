shader_type canvas_item;
// L'écran de chargement (scripts/ui/passage.gd) : l'ombre, toute en encre molle, saute
// sur place dans le noir ; ses gouttes rampent jusqu'à elle. Puis l'encre s'ouvre sur
// la pièce, depuis sa flaque.

uniform float aspect = 1.778;
uniform float temps = 0.0;
// Son corps : taille (part de la hauteur de l'écran), hauteur du saut, étirement
// vertical (1 au repos), à plat (0 debout, 1 flaque), oreilles couchées.
uniform float taille = 0.15;
uniform float haut = 0.0;
uniform float etire = 1.0;
uniform float plat = 1.0;
uniform float oreilles = 0.0;
// Ses yeux : ouverts (0 à 1), et où elle regarde.
uniform float yeux = 1.0;
uniform vec2 regard = vec2(0.0);
// On la voit (0 : tout est noir), et l'encre s'ouvre (0 à 1).
uniform float vue = 0.0;
uniform float ouvre = 0.0;

const float SOL = -0.12;
const vec3 NUIT = vec3(0.012, 0.012, 0.022);

float fondre(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float ovale(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float pointe(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	float h = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
	return length(p - a - (b - a) * h) - mix(ra, rb, h);
}

void fragment() {
	// Au centre de l'écran, y vers le haut, 1 = la hauteur de l'image.
	vec2 p = vec2((UV.x - 0.5) * aspect, 0.5 - UV.y);
	vec2 q = (p - vec2(0.0, SOL)) / taille;
	vec3 c = NUIT;

	// Le même rond de lumière pâle que dans le jeu, sous elle.
	float rond = length(q * vec2(0.42, 1.5));
	c += vec3(0.2, 0.2, 0.42) * 0.34 * smoothstep(1.0, 0.1, rond) * (1.0 - 0.35 * min(haut, 1.0));

	// Le corps, qui garde son volume : plus haut, donc plus étroit.
	float sy = etire * mix(1.0, 0.06, plat);
	float sx = mix(1.0 / sqrt(etire), 1.25, plat);
	vec2 b = (q - vec2(0.0, haut)) / vec2(sx, sy);
	float corps = fondre(length(b - vec2(0.0, 0.72)) - 0.6, ovale(b - vec2(0.0, 0.26), vec2(0.72, 0.3)), 0.35);
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? -1.0 : 1.0;
		vec2 bout = vec2(s * (0.5 + 0.22 * oreilles), 1.62 - 0.3 * oreilles);
		corps = fondre(corps, pointe(b, vec2(s * 0.33, 1.08), bout, 0.17, 0.015), 0.12);
	}
	corps *= min(sx, sy);
	// Sa flaque, et le fil d'encre qui l'y retient quand elle saute.
	float flaque = ovale(q, vec2(mix(0.95, 1.5, plat) + 0.12 * (1.0 - etire), 0.13));
	float d = fondre(corps, flaque, 0.3);
	// Des gouttes d'elle, au ras du sol, qui la rejoignent.
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float a = fract(temps * 0.23 + n * 0.25);
		float s = mod(n, 2.0) < 0.5 ? -1.0 : 1.0;
		float pas = a + 0.03 * sin(a * 40.0);
		float gros = 0.13 * smoothstep(0.0, 0.2, a);
		vec2 g = q - vec2(s * mix(4.2, 0.5, pas), 0.02);
		float molle = 1.0 + 0.3 * sin(a * 40.0);
		d = fondre(d, ovale(g, vec2(gros * 1.5 * molle, gros * 0.75 / molle) + 0.001), 0.22);
	}

	// L'encre : sombre au cœur, un liseré bleu au bord, plus vif en haut à gauche.
	float px = 1.5 / 720.0 / taille;
	float dedans = smoothstep(px, -px, d);
	float bord = exp(min(d, 0.0) * 9.0);
	float cote = clamp(0.55 + 0.35 * dot(normalize(b - vec2(0.0, 0.55) + 1e-4), normalize(vec2(-0.5, 0.8))), 0.0, 1.0);
	vec3 encre = mix(vec3(0.045, 0.055, 0.15), vec3(0.3, 0.38, 0.92), bord * cote);
	encre += vec3(0.05, 0.065, 0.19) * smoothstep(-0.1, 1.5, b.y);
	// Le reflet mouillé.
	encre += vec3(0.65, 0.75, 1.0) * 0.55 * smoothstep(1.0, 0.55, length((b - vec2(-0.3, 1.02)) / vec2(0.13, 0.07))) * (1.0 - plat);

	// Le visage, dans l'ombre de la capuche, et ses yeux.
	vec2 v = b - vec2(0.0, 0.66) - regard * vec2(0.2, 0.1);
	float debout = 1.0 - smoothstep(0.35, 0.8, plat);
	encre = mix(encre, vec3(0.018, 0.02, 0.05), 0.85 * debout * smoothstep(1.06, 0.94, length(v / vec2(0.44, 0.36))));
	float lueur = 0.0;
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? -1.0 : 1.0;
		vec2 o = v - vec2(s * 0.17, 0.0) - regard * vec2(0.08, 0.05);
		float oeil = length(o / vec2(0.1, 0.15 * max(yeux, 0.06)));
		encre = mix(encre, vec3(1.0), debout * smoothstep(1.08, 0.92, oeil));
		lueur += exp(-max(oeil - 1.0, 0.0) * 1.7) * yeux;
	}
	c = mix(c, encre, dedans);
	c += vec3(0.5, 0.58, 1.0) * lueur * 0.16 * debout;
	c = mix(vec3(0.0), c, vue);

	// L'encre s'ouvre depuis la flaque : un trou au bord mou, qui coule un peu.
	float alpha = 1.0;
	if (ouvre > 0.0) {
		vec2 e = p - vec2(0.0, SOL);
		float a = atan(e.y, e.x);
		float vague = 0.5 * sin(a * 3.0 + 1.0) + 0.35 * sin(a * 7.0 - temps * 2.0) + 0.25 * sin(a * 12.0 + temps * 3.0);
		float r = ouvre * ouvre * (1.35 * length(vec2(aspect * 0.5, 0.62))) * (1.0 + 0.13 * vague);
		float t = length(e) - r;
		alpha = smoothstep(-0.004, 0.004, t);
		c = mix(vec3(0.0), c, clamp(1.0 - ouvre * 4.0, 0.0, 1.0));
		c += vec3(0.24, 0.3, 0.8) * exp(-max(t, 0.0) * 38.0) * vue;
	}
	COLOR = vec4(c, alpha);
}
