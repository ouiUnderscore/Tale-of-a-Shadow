shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// L'aperçu de « s'étirer » : une traînée d'encre lumineuse au sol, le long de
// l'ombre portée où la flaque irait. Des pulsations courent vers le bout :
// elles disent le sens du glissement. UV.x : distance depuis la flaque (m),
// UV.y : de 0 à 1 en travers. Rendu seulement (une émission n'éclaire rien).

uniform vec3 couleur : source_color = vec3(0.45, 0.55, 1.0);
uniform float force = 0.8;
uniform float longueur = 1.0;
// Part du trajet déjà tracée (0..1) : la démonstration la fait avancer.
uniform float apparition = 1.0;

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float bord = smoothstep(0.0, 0.4, v) * smoothstep(1.0, 0.6, v);
	float bout = min(0.2, longueur * 0.2);
	float fin = smoothstep(0.0, bout, u) * smoothstep(longueur, longueur - bout, u);
	float onde = pow(0.5 + 0.5 * sin(u * 14.0 - TIME * 7.0), 3.0);
	float trace = step(u, apparition * longueur + 0.001);
	ALBEDO = couleur;
	ALPHA = force * bord * fin * (0.3 + 0.7 * onde) * trace;
}
