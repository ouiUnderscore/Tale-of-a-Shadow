shader_type spatial;
// Tapis souple : une bosse soulève le dessus du tapis là où l'ombre passe
// dessous (comme un chat sous une couverture). Piloté par TapisSouple.
// Les coordonnées sont celles du maillage (repère local du tapis).

uniform vec3 albedo : source_color = vec3(0.2, 0.17, 0.2);
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
// Texture du tissu (celle du matériau importé de Blender), plaquée en
// coordonnées locales : le disque généré par TapisSouple n'a pas d'UV utiles.
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
// Taille d'un motif de texture, en mètres (comme dans Blender : 0,5 m).
uniform float uv_tile = 0.5;

uniform vec2 bosse_centre = vec2(0.0);
// Direction de marche (unitaire) : la bosse s'allonge dans ce sens.
uniform vec2 bosse_dir = vec2(1.0, 0.0);
uniform float bosse_hauteur = 0.0;
uniform float bosse_rayon = 0.1;
uniform float bosse_etirement : hint_range(0.0, 1.0) = 0.0;
// Ombrage peint (crête claire, pli sombre à la base) : la bosse se lit comme
// un relief même à contre-jour. 0 = éclairage seul.
uniform float relief_peint : hint_range(0.0, 1.0) = 0.6;
// Hauteur de bosse à laquelle l'ombrage peint est complet.
uniform float hauteur_ref = 0.05;

// Tapis tressé : des cordons tressés enroulés en anneaux concentriques.
// Largeur d'un cordon et longueur d'un maillon de tresse, en mètres.
uniform float largeur_tresse = 0.034;
uniform float pas_tresse = 0.026;
// Relief de la tresse (bump calculé au pixel), en mètres.
uniform float relief_tresse = 0.003;
// Brins de couleurs (multiplient la couleur du tissu) : 0 = tissu uni.
uniform float melange_couleurs : hint_range(0.0, 1.0) = 0.8;
uniform vec3 teinte_a = vec3(1.0, 1.0, 1.0);
uniform vec3 teinte_b = vec3(0.8, 0.95, 0.84);
uniform vec3 teinte_c = vec3(1.15, 1.0, 0.7);
uniform vec3 teinte_d = vec3(0.75, 0.84, 1.1);
uniform vec3 teinte_e = vec3(1.25, 1.18, 1.1);
uniform vec3 teinte_f = vec3(0.72, 0.62, 0.7);

// Les couleurs du tapis (multiplient le tissu) : un champ vert, deux bandes claires près
// du bord. Sous la lampe, le tissu gris prenait la couleur du plancher : on ne voyait pas
// de tapis, donc pas qu'on passe dessous. Ni sombre (on le prendrait pour de l'ombre), ni
// rouge (sa brûlure).
uniform vec3 couleur_champ = vec3(0.42, 1.15, 0.85);
uniform vec3 couleur_bandes = vec3(2.6, 2.7, 2.3);
// Rayon du tapis, en mètres (donné par TapisSouple) ; les bandes se comptent depuis le bord.
uniform float rayon_tapis = 1.05;

// Elle est là-dessous : son noir traverse le tissu, ses deux yeux plissés de
// contentement luisent du côté de la caméra. Elle est à l'abri, et ça se voit ;
// deux yeux pâles sur un tapis clair se lisaient comme une ombre qui se dissout.
uniform float yeux : hint_range(0.0, 1.0) = 0.0;
uniform vec3 couleur_yeux : source_color = vec3(0.86, 0.9, 1.0);
// Ce que son noir laisse de la couleur du tissu.
uniform vec3 couleur_noir = vec3(0.035, 0.032, 0.06);

varying flat vec2 v_droite;
varying float v_crete;
varying float v_pli;
varying vec2 v_uv;
varying vec2 v_loc;

void vertex() {
	v_uv = VERTEX.xz / uv_tile;
	v_loc = VERTEX.xz;
	v_crete = 0.0;
	v_pli = 0.0;
	v_droite = normalize((inverse(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[0].xyz).xz + vec2(1e-5, 0.0));
	// Seuls le dessus et le haut du bord se soulèvent ; le dessous reste au sol.
	if (VERTEX.y > 0.0 && bosse_hauteur > 0.0001) {
		vec2 d = VERTEX.xz - bosse_centre;
		vec2 cote = vec2(-bosse_dir.y, bosse_dir.x);
		float a = dot(d, bosse_dir);
		float b = dot(d, cote);
		float ra = bosse_rayon * (1.0 + 0.6 * bosse_etirement);
		float rb = bosse_rayon * (1.0 - 0.2 * bosse_etirement);
		float q = a * a / (ra * ra) + b * b / (rb * rb);
		// Un cœur bombé + un pli large et bas : le tissu tire autour de la bosse.
		float coeur = 0.75 * exp(-2.0 * q);
		float pli = 0.25 * exp(-0.5 * q);
		VERTEX.y += bosse_hauteur * (coeur + pli);
		float force = clamp(bosse_hauteur / hauteur_ref, 0.0, 1.0);
		v_crete = force * exp(-2.0 * q);
		v_pli = force * max(exp(-0.4 * q) - exp(-1.6 * q), 0.0);
		if (NORMAL.y > 0.5) {
			vec2 dq = 2.0 * (a / (ra * ra)) * bosse_dir + 2.0 * (b / (rb * rb)) * cote;
			vec2 grad = -bosse_hauteur * (2.0 * coeur + 0.5 * pli) * dq;
			NORMAL = normalize(vec3(-grad.x, 1.0, -grad.y));
		}
	}
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec3 teinte(float n) {
	float i = floor(hash(n) * 6.0);
	return i < 1.0 ? teinte_a : i < 2.0 ? teinte_b : i < 3.0 ? teinte_c
		: i < 4.0 ? teinte_d : i < 5.0 ? teinte_e : teinte_f;
}

void fragment() {
	// Tresse : anneau (bande), position dans la largeur du cordon (u) et le
	// long du cordon (s, en maillons ; entier par tour, donc sans couture).
	float r = length(v_loc);
	float bande = floor(r / largeur_tresse);
	float u = fract(r / largeur_tresse);
	float rc = (bande + 0.5) * largeur_tresse;
	float maillons = max(round(TAU * rc / pas_tresse), 3.0);
	float s = (atan(v_loc.y, v_loc.x) / TAU + 0.5) * maillons;
	float sens = mod(bande, 2.0) < 1.0 ? 1.0 : -1.0;
	float chevron = s + sens * abs(u - 0.5) * 1.4;
	float g = fract(chevron);
	float cordon = sqrt(max(1.0 - pow(2.0 * u - 1.0, 2.0), 0.0));
	float h = cordon * (0.4 + 0.6 * sin(PI * g));
	// Loin, la tresse devient plus fine que le pixel : on l'efface.
	float net = clamp(1.5 - fwidth(chevron) * 3.0, 0.0, 1.0);
	h = mix(0.7, h, net);

	float brin = mod(floor(chevron), 3.0);
	vec3 c = brin < 1.0 ? teinte(bande) : brin < 2.0 ? teinte(bande + 17.0) : teinte(bande + 41.0);
	c = mix(vec3(1.0), c, melange_couleurs * mix(0.5, 1.0, net));

	// Bump d'après les dérivées écran (pas de tangentes sur le disque généré).
	vec3 n = normalize(NORMAL);
	vec3 dpdx = dFdxFine(VERTEX);
	vec3 dpdy = dFdyFine(VERTEX);
	float hh = h * relief_tresse * net;
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdxFine(hh) * r1 + dFdyFine(hh) * r2);
	NORMAL = normalize(abs(det) * n - grad);

	// La crête claire s'efface quand elle est dessous : elle annulait son noir.
	float teinte_relief = (1.0 + relief_peint * v_crete * (1.0 - yeux)) * (1.0 - 1.1 * relief_peint * v_pli);
	float creux = mix(0.6, 1.0, h);
	ALBEDO = albedo * texture(albedo_tex, v_uv).rgb * c * creux * teinte_relief;
	float du_bord = rayon_tapis - r;
	float bande_claire = max(step(0.037, du_bord) * step(du_bord, 0.105), step(0.206, du_bord) * step(du_bord, 0.24));
	ALBEDO *= mix(couleur_champ, couleur_bandes, bande_claire);
	// Rugosité glTF : canal vert.
	ROUGHNESS = roughness * texture(roughness_tex, v_uv).g;
	METALLIC = 0.0;

	if (yeux > 0.001) {
		vec2 q = v_loc - bosse_centre;
		vec2 p = vec2(dot(q, v_droite), dot(q, vec2(v_droite.y, -v_droite.x)));
		p.y += bosse_rayon * 0.12;
		// Deux arcs, comme des yeux qui sourient.
		vec2 z = vec2(abs(p.x) - bosse_rayon * 0.32, p.y) / (bosse_rayon * 0.22);
		float arc = abs(z.y + 0.3 - 0.75 * (1.0 - z.x * z.x));
		float oeil = (1.0 - smoothstep(0.2, 0.34, arc)) * (1.0 - smoothstep(0.85, 1.0, abs(z.x)));
		// Son noir, au bord qui ondule un peu, comme celui de la flaque.
		float tour = atan(q.y, q.x);
		float contour = 0.98 + 0.05 * sin(tour * 3.0 + TIME * 1.3) + 0.04 * sin(tour * 5.0 - TIME * 0.9);
		float noir = 1.0 - smoothstep(contour - 0.28, contour + 0.1, length(q) / bosse_rayon);
		ALBEDO *= mix(vec3(1.0), couleur_noir, 0.97 * noir * yeux);
		// La lueur filtre entre les brins, et déborde un peu autour.
		p.x = abs(p.x) - bosse_rayon * 0.3;
		float lueur = exp(-dot(p, p) / (bosse_rayon * bosse_rayon * 0.05)) * 0.03;
		EMISSION = couleur_yeux * (oeil * mix(0.8, 1.0, h) + lueur) * yeux * 0.6;
	}
}
