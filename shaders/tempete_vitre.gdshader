shader_type spatial;
render_mode unshaded, cull_disabled;
// Tempête pas naturelle vue par la fenêtre (prologue de la chambre) : des
// nuages qui tournent en spirale autour de la lune, une lueur violette au
// centre du tourbillon, des éclairs. Posé sur la vitre (1,24 × 1,14 m), en
// coordonnées locales du maillage, ou par ses UV (`par_uv`) pour une vitre
// du décor importé (la fenêtre de toit de la salle de bain). En option, la
// pluie sur la vitre (`pluie`) : des gouttes posées et des filets qui coulent.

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
// Lire la position sur la vitre par ses UV (0..1) plutôt que par le maillage.
uniform bool par_uv = false;
// Pluie sur la vitre, de 0 (sèche) à 1.
uniform float pluie = 0.0;
uniform vec3 couleur_nuit : source_color = vec3(0.035, 0.04, 0.09);
uniform vec3 couleur_lueur : source_color = vec3(0.6, 0.55, 0.86);
// Part de couleur gardée (1 = couleurs pleines, 0 = gris) : une tempête
// sombre et froide plutôt qu'un violet de dessin animé.
uniform float saturation = 0.7;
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
	vuv = par_uv ? vec2(UV.x, 1.0 - UV.y) : VERTEX.xy / taille + 0.5;
}

void fragment() {
	vec2 p = (vuv - oeil) * vec2(taille.x / taille.y, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float tempete = 1.0 - calme;
	// Le bord de l'œil n'est pas un cercle : le bruit le ronge.
	float rb = r * (0.85 + 0.3 * fbm(vec2(a * 1.6 + phase * 0.3, 4.0)));
	// Deux couches de nuages qui tournent à des vitesses différentes : la
	// proche, tordue et rapide ; la lointaine, large, lente et plus claire.
	float tw = a + phase + 2.6 * log(r + 0.06) * tempete;
	vec2 q = vec2(cos(tw), sin(tw)) * r;
	float n = fbm(q * 7.0 + vec2(phase * 0.15, 3.0));
	float bras = 0.5 + 0.5 * sin(4.0 * tw + n * 6.5);
	float nuage = smoothstep(0.38, 0.72, n * 0.75 + bras * 0.45) * smoothstep(0.05, 0.3, rb) * tempete;
	float tw2 = a + phase * 0.55 + 1.7 * log(r + 0.1) * tempete;
	vec2 q2 = vec2(cos(tw2), sin(tw2)) * r;
	float n2 = fbm(q2 * 3.2 + vec2(7.3, phase * 0.05));
	float voile = smoothstep(0.35, 0.8, n2) * smoothstep(0.1, 0.45, rb) * tempete;

	// La pièce est exposée ×3 : tout est très sombre ici, sauf la lune et le
	// cœur du tourbillon.
	float lune = smoothstep(0.08, 0.07, r);
	float coeur = exp(-rb * 10.0);
	float lointain = exp(-r * 3.5);
	vec3 col = couleur_nuit * 0.25 * (1.0 + 2.0 * calme);
	col += couleur_lueur * (coeur * 0.35 + lointain * 0.025) * intensite * tempete;
	col += couleur_lune * (exp(-r * 8.0) * 0.12 + 0.01) * calme;
	// Le voile lointain, gris bleu, éclairé par en dessous près de l'œil.
	vec3 c_voile = couleur_nuit * 0.5 + couleur_lueur * lointain * 0.05 * intensite;
	col = mix(col, c_voile, voile * 0.7);
	// Nuages proches : presque noirs, bordés de lueur du côté du tourbillon.
	float bord = clamp(nuage * (1.0 - nuage) * 4.0, 0.0, 1.0);
	vec3 c_nuage = couleur_nuit * 0.12 + couleur_lueur * bord * lointain * 0.09 * intensite;
	col = mix(col, c_nuage, nuage);
	// Éclairs internes : de temps en temps, un pan de nuage s'allume de
	// l'intérieur, un court instant, sans trait.
	float tranche = floor(TIME * 6.0);
	float tire = step(0.93, hash(vec2(tranche, 2.7)));
	vec2 lieu = vec2(hash(vec2(tranche, 5.1)), hash(vec2(tranche, 8.3))) - 0.5;
	float pres = exp(-length(p - lieu * 0.7) * 5.0);
	col += couleur_lueur * tire * pres * (nuage * 0.6 + voile * 0.3) * 0.25 * intensite * tempete;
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

	// Pluie sur la vitre : chaque goutte assombrit le ciel derrière elle (elle
	// le renverse) et prend un liseré clair du côté de la lueur.
	if (pluie > 0.0) {
		vec2 m = vuv * taille;                       // en mètres
		float eau = 0.0;
		float reflet = 0.0;
		// Gouttes posées : une par case de 5 cm, de taille et de place au hasard.
		vec2 c = m / 0.05;
		vec2 id = floor(c);
		vec2 f = fract(c) - 0.5;
		float h = hash(id);
		vec2 o = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6;
		// Jamais zéro : sans goutte, smoothstep diviserait par zéro, et certaines cartes
		// remplissent alors la case entière.
		float rg = max(0.0001, mix(0.12, 0.34, h * h) * step(1.0 - pluie * 0.75, hash(id + 1.3)));
		float d = length(f - o);
		float g = smoothstep(rg, rg * 0.6, d);
		eau = max(eau, g);
		reflet = max(reflet, g * smoothstep(rg * 0.9, rg * 0.2, length(f - o + vec2(rg * 0.4, -rg * 0.4))));
		// Filets : des colonnes de 6 cm, une goutte qui glisse vers le bas et
		// laisse une traînée.
		float col_id = floor(m.x / 0.06);
		float hc = hash(vec2(col_id, 5.0));
		if (hc < pluie * 0.55) {
			float x = (fract(m.x / 0.06) - 0.5 - (hash(vec2(col_id, 9.0)) - 0.5) * 0.5) * 0.06;
			x += sin(m.y * 21.0 + hc * 40.0) * 0.003;
			float vitesse = mix(0.05, 0.14, hash(vec2(col_id, 2.0)));
			float tete = fract(-TIME * vitesse + hc * 7.0) * (taille.y + 0.3) - 0.15;
			float dy = m.y - tete;
			float goutte = smoothstep(0.011, 0.006, length(vec2(x, dy * 0.7)));
			float trainee = smoothstep(0.0045, 0.002, abs(x)) * step(0.0, dy) * exp(-dy * 9.0);
			eau = max(eau, max(goutte, trainee * 0.6));
			reflet = max(reflet, goutte * 0.8);
		}
		vec3 derriere = couleur_nuit * 0.08 + couleur_lueur * 0.02 * intensite;
		col = mix(col, derriere, eau * 0.8);
		col += (couleur_lueur * 0.06 * intensite + vec3(0.5) * eclair) * reflet;
	}
	// Désaturation : on garde la teinte, sans le violet criard.
	float gris = dot(col, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(gris), col, saturation);
}
