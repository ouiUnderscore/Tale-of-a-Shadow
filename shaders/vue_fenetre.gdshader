shader_type spatial;
render_mode unshaded, cull_disabled;
// Ce qu'on voit par une fenêtre du rez-de-chaussée, la nuit d'orage (la
// cuisine, scripts/pieces/cuisine.gd). Pour ne plus faire « image collée » :
// - le décor (une image peinte, sans pluie) est loin derrière la vitre : il
//   glisse quand la caméra bouge (parallaxe) ;
// - la pluie tombe dehors, en trois plans à des distances différentes, et
//   ne se voit que là où une lumière l'éclaire (la lueur du perron) ;
// - des gouttes posées sur la vitre, des filets qui coulent ;
// - l'éclair blanchit le dehors un instant.
// Les UV de la vitre couvrent toute la fenêtre (u vers la droite, v vers le
// bas, comme l'image).

uniform sampler2D fond : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D fond_eteint : source_color, filter_linear_mipmap, repeat_disable;
// 1 : perron allumé, 0 : éteint (le fusible n'est plus sur la cuisine).
uniform float perron = 1.0;
// Force de l'image (la pièce est exposée : le dehors reste sombre).
uniform float force = 0.3;
// Taille de la vitre (m), et ses axes dans le monde : droite, haut ; la
// normale va vers la pièce.
uniform vec2 taille = vec2(1.0, 0.95);
uniform vec3 axe_droite = vec3(1.0, 0.0, 0.0);
uniform vec3 axe_haut = vec3(0.0, 1.0, 0.0);
uniform vec3 normale = vec3(0.0, 0.0, 1.0);
// Le décor est à `profondeur` m derrière la vitre ; l'image y couvre
// `etendue` fois la fenêtre (de quoi glisser sans montrer ses bords).
uniform float profondeur = 1.5;
uniform float etendue = 1.3;
// Centre de la vitre (monde) : la parallaxe se mesure par rapport à la vue
// de son centre (le décor garde sa composition, il glisse avec la caméra).
uniform vec3 centre_monde = vec3(0.0);
// Pluie dehors et sur la vitre, de 0 à 1 ; inclinaison du vent.
uniform float pluie = 1.0;
uniform float vent = 0.18;
// Flash de l'éclair (0..1).
uniform float eclair = 0.0;
uniform vec3 couleur_eclair : source_color = vec3(0.75, 0.8, 1.0);
// Un plan proche, en option (image avec alpha : une haie, des arbres) : plus
// près de la vitre que le décor, il glisse moins vite et se balance au vent.
uniform sampler2D proche : source_color, filter_linear_mipmap, repeat_disable;
uniform bool a_proche = false;
uniform float profondeur_proche = 0.5;
// Amplitude du balancement (fraction de l'image), plus fort en haut.
uniform float balancement = 0.006;
// Hauteur du pied des arbres dans l'image (0 en haut, 1 en bas) : au-dessous,
// rien ne bouge.
uniform float pied_proche = 0.66;

// Un plan du milieu, en option (image avec alpha : le jardin), entre le décor
// et le plan proche ; `milieu_eteint` quand la lumière du dehors est éteinte.
uniform sampler2D milieu : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D milieu_eteint : source_color, filter_linear_mipmap, repeat_disable;
uniform bool a_milieu = false;
uniform float profondeur_milieu = 6.0;
uniform float etendue_milieu = 3.2;
// Étendue du plan proche (0 : celle du décor).
uniform float etendue_proche = 0.0;
// Éclat du plan proche (une lampe allumée brille plus que le décor).
uniform float eclat_proche = 1.0;

varying vec3 pos_monde;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 pente(vec3 v) {
	return vec2(dot(v, axe_droite), dot(v, axe_haut)) / max(dot(v, normale), 0.05);
}

// Point du plan à `d` m derrière la vitre, vu à travers le fragment, en
// mètres depuis le coin bas gauche de la fenêtre ; décalé pour que le
// centre de la vitre montre toujours le centre du décor.
vec2 derriere(vec2 m, vec3 vers_oeil, vec2 pc, float d) {
	return m - (pente(vers_oeil) - pc) * d;
}

// Place dans l'image d'un plan qui couvre `e` fois la vitre.
vec2 dans_image(vec2 m, float e) {
	vec2 uv = (m - taille * 0.5) / (taille * e) + 0.5;
	uv.y = 1.0 - uv.y;
	return uv;
}

vec3 decor(vec2 m) {
	vec2 uv = dans_image(m, etendue);
	uv = clamp(uv, vec2(0.001), vec2(0.999));
	return mix(texture(fond_eteint, uv).rgb, texture(fond, uv).rgb, perron);
}

// Un plan de pluie : des traits fins qui tombent, inclinés par le vent.
float rideau(vec2 m, float densite, float vitesse, float longueur, float graine) {
	vec2 p = m;
	p.x += p.y * vent;
	p.y += TIME * vitesse;
	vec2 c = vec2(p.x / 0.012 * densite, p.y / longueur);
	vec2 id = floor(c);
	float h = hash(id + graine);
	float present = step(0.82, h);
	float x = fract(c.x) - 0.5 - (hash(id + graine + 4.0) - 0.5) * 0.6;
	float y = fract(c.y + hash(id + graine + 9.0));
	float trait = smoothstep(0.22, 0.0, abs(x)) * smoothstep(0.0, 0.25, y) * smoothstep(1.0, 0.6, y);
	return trait * present;
}

void fragment() {
	vec2 vuv = vec2(UV.x, 1.0 - UV.y);
	vec2 m = vuv * taille;
	vec3 vers_oeil = normalize(CAMERA_POSITION_WORLD - pos_monde);
	vec2 pc = pente(normalize(CAMERA_POSITION_WORLD - centre_monde));

	vec3 col = decor(derriere(m, vers_oeil, pc, profondeur));
	vec4 mi = vec4(0.0);
	if (a_milieu) {
		vec2 uvm = clamp(dans_image(derriere(m, vers_oeil, pc, profondeur_milieu), etendue_milieu), vec2(0.001), vec2(0.999));
		mi = mix(texture(milieu_eteint, uvm), texture(milieu, uvm), perron);
		col = mix(col, mi.rgb, mi.a);
	}
	if (a_proche) {
		vec2 mp = derriere(m, vers_oeil, pc, profondeur_proche);
		vec2 uvp = dans_image(mp, etendue_proche > 0.0 ? etendue_proche : etendue);
		// Les cimes bougent, le pied reste : le vent pousse vers la droite.
		uvp.x -= (sin(TIME * 1.3 + uvp.x * 5.0) * 0.6 + sin(TIME * 2.9 + uvp.x * 11.0) * 0.4)
				* balancement * clamp((pied_proche - uvp.y) * 2.0, 0.0, 1.0);
		vec4 pr = texture(proche, clamp(uvp, vec2(0.001), vec2(0.999)));
		col = mix(col, pr.rgb * eclat_proche, pr.a);
	}
	// Ce qui éclaire la pluie : la lueur du décor (chaude près du perron).
	vec3 lumiere_loin = decor(derriere(m, vers_oeil, pc, profondeur * 0.5));
	lumiere_loin = mix(lumiere_loin, mi.rgb, mi.a);
	float lum = dot(lumiere_loin, vec3(0.3, 0.5, 0.2));

	// La pluie dehors : trois plans, du plus proche au plus loin.
	if (pluie > 0.0) {
		float r = 0.0;
		r += rideau(derriere(m, vers_oeil, pc, 0.6), 1.0, 2.6, 0.11, 1.0) * 0.9;
		r += rideau(derriere(m, vers_oeil, pc, 1.6), 1.6, 2.0, 0.08, 7.0) * 0.6;
		r += rideau(derriere(m, vers_oeil, pc, 3.0), 2.4, 1.5, 0.06, 13.0) * 0.4;
		vec3 c_pluie = lumiere_loin * 2.5 + vec3(0.02, 0.025, 0.035);
		col += c_pluie * r * pluie * (0.15 + 4.0 * lum) + couleur_eclair * r * eclair * 0.3;
	}
	col += couleur_eclair * eclair * 0.35;

	// Sur la vitre : des gouttes posées (une par case de 4 cm) et des filets.
	if (pluie > 0.0) {
		float eau = 0.0;
		float reflet = 0.0;
		vec2 c = m / 0.04;
		vec2 id = floor(c);
		vec2 f = fract(c) - 0.5;
		vec2 o = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6;
		float h = hash(id);
		// Jamais zéro : sans goutte, smoothstep diviserait par zéro (voir tempete_vitre).
		float rg = max(0.0001, mix(0.1, 0.3, h * h) * step(1.0 - pluie * 0.6, hash(id + 1.3)));
		float d = length(f - o);
		float g = smoothstep(rg, rg * 0.55, d);
		eau = max(eau, g);
		reflet = max(reflet, g * smoothstep(rg * 0.8, rg * 0.1, length(f - o + vec2(-rg * 0.35, -rg * 0.35))));
		float col_id = floor(m.x / 0.05);
		float hc = hash(vec2(col_id, 5.0));
		if (hc < pluie * 0.5) {
			float x = (fract(m.x / 0.05) - 0.5 - (hash(vec2(col_id, 9.0)) - 0.5) * 0.5) * 0.05;
			x += sin(m.y * 23.0 + hc * 40.0) * 0.003;
			float vitesse = mix(0.04, 0.12, hash(vec2(col_id, 2.0)));
			float tete = fract(-TIME * vitesse + hc * 7.0) * (taille.y + 0.3) - 0.15;
			float dy = m.y - tete;
			float goutte = smoothstep(0.009, 0.005, length(vec2(x, dy * 0.7)));
			float trainee = smoothstep(0.004, 0.0015, abs(x)) * step(0.0, dy) * exp(-dy * 8.0);
			eau = max(eau, max(goutte, trainee * 0.6));
			reflet = max(reflet, goutte * 0.8);
		}
		// Une goutte renverse ce qu'il y a derrière : plus sombre, avec un
		// liseré de la lumière d'en face.
		vec3 renverse = decor(vec2(m.x, taille.y - m.y) * 0.9 + taille * 0.05) * 0.5;
		col = mix(col, renverse, eau * 0.7);
		col += (lumiere_loin * 1.5 + couleur_eclair * eclair * 0.5) * reflet;
	}
	ALBEDO = col * force;
}
