shader_type spatial;
// Tapis souple : une bosse soulève le dessus du tapis là où l'ombre passe
// dessous (comme un chat sous une couverture). Piloté par TapisSouple.
// Les coordonnées sont celles du maillage (repère local du tapis).

uniform vec3 albedo : source_color = vec3(0.2, 0.17, 0.2);
uniform float roughness : hint_range(0.0, 1.0) = 0.8;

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

varying float v_crete;
varying float v_pli;

void vertex() {
	v_crete = 0.0;
	v_pli = 0.0;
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

void fragment() {
	float teinte = (1.0 + 1.0 * relief_peint * v_crete) * (1.0 - 1.1 * relief_peint * v_pli);
	ALBEDO = albedo * teinte;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
}
