shader_type canvas_item;
// L'écran de chargement (scripts/ui/passages/encre_molle.gd) : de l'encre en gelée, faite
// de ronds et de pointes qui se fondent, éclairée comme un volume. Coordonnées : le centre
// de l'écran en (0, 0), y vers le haut, 1 = la hauteur de l'image.

const int RONDS = 26;
const int POINTES = 16;
const int VISAGES = 7;
const int YEUX = 14;
const int CORPS = 7;

uniform float aspect = 1.778;
uniform float temps = 0.0;
uniform float vue = 1.0;
// Le corps : ronds (centre, rayons), pointes (de, à) et leurs rayons.
uniform vec4 ronds[RONDS];
uniform vec4 pointes[POINTES];
uniform vec2 gros[POINTES];
uniform float fondu = 0.05;
// Les corps (une seule elle, ou six petites) : le rectangle de chacun, marge comprise, et ses
// morceaux (premier rond, premier rond du suivant, pareil pour les pointes ; puis visages, yeux).
// Un point de l'image ne calcule que le corps où il se trouve.
uniform int n_corps = 0;
uniform float marge = 0.2;
uniform vec4 cadres[CORPS];
uniform vec4 bouts[CORPS];
uniform vec4 traits[CORPS];
// Les visages (centre, rayons) ; les yeux (centre, rayons), et leur sourire (0 à 1).
uniform vec4 visages[VISAGES];
uniform vec4 yeux[YEUX];
uniform float joie[YEUX];
// Le décor : le sol, son reflet, les couleurs, le projecteur (x, largeur).
uniform float sol = -0.27;
uniform float reflet = 1.0;
// Elle est contre l'écran, devant le sol : ni reflet ni pied.
uniform bool devant = false;
uniform vec3 nuit : source_color = vec3(0.125, 0.115, 0.27);
uniform vec3 lueur : source_color = vec3(0.3, 0.34, 0.78);
uniform vec2 projecteur = vec2(0.0, 0.42);
// Le verre et sa paille : (x, bas, demi-largeur, hauteur), niveau ; la paille (de, à).
uniform vec4 verre = vec4(0.0);
uniform float niveau = 1.0;
uniform vec4 paille = vec4(0.0);
uniform float gorgee = -1.0;
// Collée à la vitre : la trace qu'elle laisse (x, haut, bas, demi-largeur).
uniform vec4 trace = vec4(0.0);
// La jauge du chargement, en bas : (x, y, demi-largeur, demi-hauteur) et ce qui est chargé.
uniform vec4 jauge = vec4(0.0, -0.415, 0.3, 0.0165);
uniform float charge = 0.0;
// L'encre remplit l'écran (0 à 1), puis s'ouvre (0 à 1).
uniform float plein = 0.0;
uniform float ouvre = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float fondre(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float pointe(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	return length(p - a - ab * h) - mix(ra, rb, h);
}

// Un morceau d'encre : (distance au bord, pente du bombé : 0 au milieu, 1 au bord). Les deux
// se calculent ensemble, en une seule passe sur les morceaux.
vec3 joindre(vec3 a, vec3 b, float k) {
	return vec3(fondre(a.x, b.x, k), mix(b.yz, a.yz, clamp(0.5 + 0.25 * (b.x - a.x) / k, 0.0, 1.0)));
}

bool chez(vec2 p, vec4 cadre) {
	return p.x > cadre.x && p.y > cadre.y && p.x < cadre.z && p.y < cadre.w;
}

vec3 corps(vec2 p) {
	vec3 d = vec3(10.0, 0.0, 0.0);
	for (int c = 0; c < n_corps; c++) {
		if (!chez(p, cadres[c])) {
			continue;
		}
		for (int i = int(bouts[c].x); i < int(bouts[c].y); i++) {
			vec2 r = ronds[i].zw;
			vec2 q = (p - ronds[i].xy) / r;
			vec2 g = q / r;
			float a = length(q);
			float b = max(length(g), 1e-4);
			// La formule se croit trop près d'un rond très plat : jamais moins que son rectangle.
			float bord = a < 1e-3 ? -min(r.x, r.y) : a * (a - 1.0) / b;
			if (a > 1.0) {
				bord = max(bord, length(max(abs(p - ronds[i].xy) - r, 0.0)));
			}
			d = joindre(d, vec3(bord, g / b * a), fondu);
		}
		for (int i = int(bouts[c].z); i < int(bouts[c].w); i++) {
			vec2 ab = pointes[i].zw - pointes[i].xy;
			vec2 v = p - pointes[i].xy;
			float h = clamp(dot(v, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
			v -= ab * h;
			float r = mix(gros[i].x, gros[i].y, h);
			d = joindre(d, vec3(length(v) - r, v / max(r, 1e-3)), fondu * 0.6);
		}
	}
	return d;
}

// La gelée, éclairée comme une boule d'après sa pente.
vec3 gelee(vec2 pente, float d) {
	float l2 = min(dot(pente, pente), 0.98);
	vec3 n = normalize(vec3(pente, sqrt(1.0 - l2) + 0.05));
	vec3 l = normalize(vec3(-0.45, 0.75, 0.6));
	float jour = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0);
	float bord = pow(1.0 - n.z, 1.7);
	vec3 c = mix(vec3(0.035, 0.04, 0.13), vec3(0.17, 0.215, 0.6), jour * jour);
	// La lumière qui la traverse ressort de l'autre côté, violette.
	c += vec3(0.26, 0.13, 0.52) * pow(clamp(dot(n, normalize(vec3(0.35, -0.9, 0.15))), 0.0, 1.0), 2.0) * 0.75;
	c += vec3(0.42, 0.54, 1.0) * bord * (0.35 + 0.95 * clamp(n.y * 0.7 + 0.45, 0.0, 1.0));
	float brille = pow(clamp(dot(n, normalize(vec3(-0.42, 0.66, 0.85))), 0.0, 1.0), 90.0);
	c += vec3(0.85, 0.92, 1.0) * smoothstep(0.35, 0.8, brille) * 0.85 * smoothstep(0.006, 0.02, -d);
	return c;
}

vec3 decor(vec2 p) {
	vec3 c = nuit * (1.15 - 0.75 * length(p * vec2(0.62, 1.0)));
	// Un projecteur mou, d'en haut.
	float cone = abs(p.x - projecteur.x * (1.0 - (p.y - sol))) / mix(projecteur.y, 0.1, clamp((p.y - sol) * 1.1, 0.0, 1.0));
	c += lueur * 0.16 * smoothstep(1.15, 0.1, cone) * smoothstep(sol - 0.02, sol + 0.02, p.y) * (0.35 + 0.65 * smoothstep(sol, 0.6, p.y));
	// Des grains flottent dedans.
	vec2 g = p * 9.0 + vec2(sin(temps * 0.3) * 0.4, -temps * 0.22);
	vec2 id = floor(g);
	float r = hash(id);
	float grain = smoothstep(0.09 + 0.05 * r, 0.0, length(fract(g) - 0.25 - 0.5 * vec2(hash(id + 3.1), hash(id + 7.7))));
	c += lueur * grain * step(0.72, r) * (0.25 + 0.5 * smoothstep(1.3, 0.2, cone)) * (0.6 + 0.4 * sin(temps * 1.5 + r * 40.0));
	return max(c, vec3(0.0));
}

float boite(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Un tube de verre qui se remplit d'encre claire ; une tête de l'ombre avance au bout.
vec3 tube(vec3 c, vec2 p, float px) {
	vec2 q = p - jauge.xy;
	if (abs(q.x) > jauge.z + 0.07 || abs(q.y) > 0.09) {
		return c;
	}
	float d = boite(q, jauge.zw, jauge.w);
	c = mix(c, vec3(0.02, 0.022, 0.065), smoothstep(px, -px, d) * 0.85);
	vec2 b = jauge.zw - 0.0045;
	float bout = mix(-b.x + b.y, b.x - b.y, charge);
	float l = pointe(q, vec2(-b.x + b.y, 0.0), vec2(bout, 0.0), b.y, b.y);
	float h = clamp(q.y / b.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 encre = mix(vec3(0.2, 0.18, 0.62), vec3(0.5, 0.62, 1.0), h * h);
	encre += vec3(0.5, 0.55, 0.6) * smoothstep(0.0025, 0.0, abs(q.y - b.y * 0.45));
	encre += vec3(0.25, 0.3, 0.5) * pow(max(sin((q.x - temps * 0.22) * 16.0), 0.0), 12.0);
	c = mix(c, encre, smoothstep(px, -px, l));
	c += vec3(0.3, 0.38, 0.9) * exp(-max(l, 0.0) * 60.0) * 0.28;
	c += vec3(0.55, 0.62, 0.95) * smoothstep(0.0028, 0.0008, abs(d)) * 0.75;
	// Elle sautille en avançant.
	vec2 t = q - vec2(bout, 0.006 + 0.006 * abs(sin(temps * 6.5)));
	float e = length(t / vec2(1.08, 1.0)) - 0.03;
	e = fondre(e, pointe(t, vec2(-0.017, 0.02), vec2(-0.024, 0.043), 0.0095, 0.002), 0.01);
	e = fondre(e, pointe(t, vec2(0.017, 0.02), vec2(0.025, 0.041), 0.0095, 0.002), 0.01);
	c = mix(c, gelee(t / 0.032, e), smoothstep(px, -px, e));
	c = mix(c, vec3(0.012, 0.013, 0.04), smoothstep(1.06, 0.94, length((t - vec2(0.002, -0.001)) / vec2(0.0225, 0.019))));
	float oeil = min(length((t - vec2(-0.0065, 0.0)) / vec2(0.0055, 0.0082)), length((t - vec2(0.0115, 0.0)) / vec2(0.0055, 0.0082)));
	return mix(c, vec3(1.0), smoothstep(1.15, 0.85, oeil));
}

vec3 scene(vec2 p, float px) {
	vec3 c = decor(p);
	bool dessous = reflet > 0.0 && p.y < sol;
	vec2 m = dessous ? vec2(p.x, 2.0 * sol - p.y) : p;      // le sol mouillé la reflète
	float ici = 1.0;
	if (reflet > 0.0) {
		vec2 s = (p - vec2(projecteur.x, sol - 0.035)) / vec2(projecteur.y * 1.05, 0.085);
		c += lueur * 0.32 * smoothstep(1.0, 0.0, length(s));
		if (dessous) {
			ici = 0.34 * exp(-(sol - p.y) * 9.0);
			m.x += sin(p.y * 90.0 + temps * 1.5) * 0.0025;
		}
	}

	// La trace sur la vitre.
	if (trace.w > 0.001) {
		float x = (p.x - trace.x) / trace.w;
		// Des coulures : chacune commence à sa hauteur et s'amincit.
		float brin = 0.5 + 0.28 * sin(p.x * 31.0) + 0.22 * sin(p.x * 67.0 + 2.0);
		float haut = trace.y - 0.1 * x * x - 0.07 * brin;
		float bave = smoothstep(1.0, 0.7, abs(x)) * smoothstep(haut + 0.012, haut - 0.09, p.y) * step(trace.z, p.y);
		c = mix(c, vec3(0.055, 0.065, 0.22), bave * (0.4 + 0.3 * brin));
		c += vec3(0.3, 0.38, 0.9) * bave * smoothstep(0.75, 1.0, brin) * 0.1;
	}

	// Le verre d'encre, derrière la paille.
	if (verre.z > 0.001) {
		vec2 v = m - vec2(verre.x, verre.y + verre.w * 0.5);
		float evase = 1.0 + 0.22 * v.y / verre.w;
		vec2 w = vec2(v.x / evase, v.y);
		float dv = boite(w, vec2(verre.z, verre.w * 0.5), 0.025);
		float haut = -verre.w * 0.5 + 0.015 + (verre.w - 0.05) * niveau;
		float vague = 0.004 * sin(p.x * 60.0 + temps * 9.0) * step(0.0, gorgee);
		float encre = smoothstep(px, -px, boite(w - vec2(0.0, (haut - verre.w * 0.5) * 0.5 + 0.004), vec2(verre.z - 0.012, max((haut + verre.w * 0.5) * 0.5 - 0.006, 0.001)), 0.018) + vague);
		vec3 e = mix(vec3(0.05, 0.06, 0.2), vec3(0.17, 0.2, 0.56), smoothstep(-verre.z, verre.z, -v.x));
		e += vec3(0.4, 0.5, 1.0) * smoothstep(0.012, 0.0, abs(v.y - haut + 0.006)) * 0.6;
		c = mix(c, c + vec3(0.05, 0.06, 0.1), smoothstep(px, -px, dv) * ici);
		c = mix(c, e, encre * ici);
		float trait = smoothstep(0.005, 0.0015, abs(dv)) * 0.55 + smoothstep(0.008, 0.0, abs(w.x + verre.z * 0.68)) * smoothstep(verre.w * 0.4, verre.w * 0.25, abs(v.y)) * 0.4;
		c += vec3(0.62, 0.7, 0.95) * trait * ici;
	}
	// Elle.
	if (devant) {
		m = p;
		dessous = false;
		ici = 1.0;
	}
	vec3 encre = corps(m);
	float d = encre.x;
	if (dessous) {
		// Une ombre douce la pose sur le sol.
		c *= 1.0 - 0.55 * exp(-(sol - p.y) * 26.0) * smoothstep(0.06, -0.04, d);
	} else {
		c += lueur * 0.11 * max(exp(-max(d, 0.0) * 14.0) - exp(-marge * 14.0), 0.0);
	}
	if (d < marge) {
		float dedans = smoothstep(px, -px, d) * ici;
		vec3 e = gelee(encre.yz, d);
		float halo = 0.0;
		for (int k = 0; k < n_corps; k++) {
			if (!chez(m, cadres[k])) {
				continue;
			}
			for (int i = int(traits[k].x); i < int(traits[k].y); i++) {
				vec2 q = (m - visages[i].xy) / visages[i].zw;
				float r = length(q);
				e = mix(e, vec3(0.012, 0.013, 0.04) + vec3(0.03, 0.035, 0.1) * smoothstep(0.4, 1.0, r), smoothstep(1.03, 0.97, r));
				e += vec3(0.3, 0.38, 0.85) * smoothstep(0.1, 0.0, abs(r - 1.0)) * (0.35 - 0.35 * q.y) * 0.7;
			}
			for (int i = int(traits[k].z); i < int(traits[k].w); i++) {
				vec2 q = (m - yeux[i].xy) / yeux[i].zw;
				float bas = length((m - yeux[i].xy + vec2(0.0, yeux[i].w * mix(1.6, 0.42, joie[i]))) / (yeux[i].zw * mix(vec2(1.0), vec2(1.02, 0.9), joie[i])));
				float bord = px / yeux[i].z;
				float o = smoothstep(1.0 + bord, 1.0 - bord, length(q)) * mix(1.0, smoothstep(1.0 - bord, 1.0 + bord, bas), smoothstep(0.02, 0.2, joie[i]));
				e = mix(e, vec3(1.0), o);
				halo += exp(-max(length(q) - 1.0, 0.0) * 1.9) * mix(1.0, 0.45, joie[i]);
			}
		}
		c = mix(c, e, dedans);
		c += vec3(0.5, 0.58, 1.0) * min(halo, 1.2) * 0.17 * ici * smoothstep(marge, 0.0, d);
	}
	if (verre.z > 0.001) {
		// La paille, rayée ; une gorgée monte dedans.
		vec2 coude = vec2(paille.x + (paille.z - paille.x) * 0.3, paille.w + 0.055);
		float d1 = pointe(m, paille.xy, coude, 0.0075, 0.0075);
		float d2 = pointe(m, coude, paille.zw, 0.0075, 0.0075);
		float dp = min(d1, d2);
		if (gorgee >= 0.0 && gorgee <= 1.0) {
			float l1 = length(coude - paille.xy);
			float l = gorgee * (l1 + length(paille.zw - coude));
			vec2 bosse = l < l1 ? mix(paille.xy, coude, l / l1) : mix(coude, paille.zw, (l - l1) / max(length(paille.zw - coude), 1e-4));
			dp = fondre(dp, length(m - bosse) - 0.014, 0.02);
		}
		float raye = step(0.5, fract((m.x * 0.6 + m.y) * 32.0));
		vec3 cp = mix(vec3(0.8, 0.82, 0.9), vec3(0.85, 0.24, 0.32), raye) * (0.6 + 0.4 * smoothstep(0.008, -0.004, m.x - coude.x));
		c = mix(c, cp, smoothstep(px, -px, dp) * ici);
	}

	if (plein < 0.5) {
		c = mix(c, tube(c, p, px), 1.0 - smoothstep(0.0, 0.45, plein));
	}
	return c * vue;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, 0.5 - UV.y);
	float px = 1.0 / 700.0;
	vec3 c = plein < 1.0 ? scene(p, px) : vec3(0.0);

	// L'encre a tout rempli : il ne reste que ses yeux, contents, dans le noir.
	if (plein > 0.0) {
		vec3 fond = mix(vec3(0.02, 0.022, 0.07), vec3(0.006, 0.007, 0.022), smoothstep(0.0, 0.9, length(p)));
		float o = 0.0;
		for (int i = 0; i < 2; i++) {
			vec2 q = (p - vec2(i == 0 ? -0.095 : 0.095, 0.02)) / vec2(0.052, 0.06);
			float bord = 0.02;
			o += smoothstep(1.0 + bord, 1.0 - bord, length(q)) * smoothstep(1.0 - bord, 1.0 + bord, length((q + vec2(0.0, 0.42)) / vec2(1.02, 0.9)));
			fond += vec3(0.3, 0.35, 0.7) * exp(-max(length(q) - 1.0, 0.0) * 1.4) * 0.12;
		}
		o *= smoothstep(0.7, 0.85, plein) * smoothstep(0.05, 0.0, ouvre);
		c = mix(c, mix(fond, vec3(1.0), o), smoothstep(0.7, 1.0, plein));
	}

	float alpha = 1.0;
	if (ouvre > 0.0) {
		float a = atan(p.y, p.x);
		float mou = 0.5 * sin(a * 3.0 + 1.0 + temps * 0.8) + 0.32 * sin(a * 5.0 - temps * 1.4) + 0.2 * sin(a * 9.0 + temps * 2.0);
		float r = ouvre * 1.5 * length(vec2(aspect * 0.5, 0.5)) * (1.0 + 0.12 * mou);
		float t = r - length(p);         // négatif : dans l'encre
		alpha = smoothstep(0.002, -0.002, t);
		vec2 vers = normalize(vec2(dFdx(t), -dFdy(t)) + 1e-6);
		c = mix(gelee(vers * (1.0 - clamp(t * -13.0, 0.0, 1.0)), t), c, smoothstep(-0.03, -0.16, t));
	}
	COLOR = vec4(c, alpha);
}
