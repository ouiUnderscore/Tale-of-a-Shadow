shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Gouttes de condensation sur un verre embué (le miroir de la salle de bain) :
// des perles posées et des gouttes qui glissent en laissant une traînée. Là
// où l'eau a coulé, la buée est essuyée : le verre y paraît plus sombre. Posé
// sur un QuadMesh juste devant le verre ; `force` suit la buée (0 : rien).

uniform float force = 0.0;
// Taille du verre, en mètres (celle du QuadMesh).
uniform vec2 taille = vec2(0.94, 0.9);
// Couleur du verre essuyé (la pièce sombre qu'il renvoie) et des reflets.
uniform vec3 couleur_eau : source_color = vec3(0.06, 0.065, 0.075);
uniform vec3 couleur_reflet : source_color = vec3(0.5, 0.52, 0.56);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 m = vec2(UV.x, 1.0 - UV.y) * taille;   // en mètres, y vers le haut
	float eau = 0.0;
	float reflet = 0.0;

	// Perles : une par case de 2,5 cm, seulement une partie des cases.
	vec2 c = m / 0.025;
	vec2 id = floor(c);
	vec2 f = fract(c) - 0.5;
	vec2 o = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.5;
	// Jamais zéro : sans goutte, smoothstep diviserait par zéro (voir tempete_vitre).
	float rg = max(0.0001, mix(0.1, 0.3, hash(id)) * step(0.72, hash(id + 1.3)));
	float d = length((f - o) * vec2(1.0, 0.85));
	float perle = smoothstep(rg, rg * 0.55, d);
	eau = max(eau, perle * 0.7);
	reflet = max(reflet, perle * smoothstep(rg * 0.7, 0.0, length(f - o + vec2(rg * 0.35, -rg * 0.35))));

	// Gouttes qui glissent : une colonne de 4 cm sur trois porte une goutte,
	// qui descend par à-coups et laisse une traînée qui s'efface lentement.
	float col_id = floor(m.x / 0.04);
	float hc = hash(vec2(col_id, 5.0));
	if (hc < 0.4) {
		float x = (fract(m.x / 0.04) - 0.5 - (hash(vec2(col_id, 9.0)) - 0.5) * 0.4) * 0.04;
		x += sin(m.y * 30.0 + hc * 50.0) * 0.002;
		float cycle = mix(6.0, 11.0, hash(vec2(col_id, 2.0)));
		float t = fract(TIME / cycle + hc * 7.0);
		// À-coups : la goutte s'arrête, repart.
		float avance = t + 0.04 * sin(t * 40.0);
		float tete = (1.0 - avance) * (taille.y + 0.2) - 0.05;
		float dy = m.y - tete;
		float goutte = smoothstep(0.007, 0.004, length(vec2(x, dy * 0.75)));
		float trainee = smoothstep(0.004, 0.0015, abs(x)) * step(0.0, dy) * exp(-dy * 2.5);
		eau = max(eau, max(goutte, trainee * 0.85));
		reflet = max(reflet, goutte * smoothstep(0.004, 0.0, length(vec2(x + 0.002, dy - 0.002))));
	}

	ALBEDO = mix(couleur_eau, couleur_reflet, reflet);
	ALPHA = clamp(max(eau, reflet), 0.0, 1.0) * force;
}
