shader_type spatial;
// Halo pâle autour de la goutte d'encre, pour qu'on la lise sur un sol sombre.
// « danger » (0..1) = exposition à la lumière : le halo vire au chaud et grésille.
// fog_disabled : sinon le brouillard volumétrique est ajouté sur tout le quad
// et on voit un rectangle suivre l'ombre.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 couleur : source_color = vec4(0.55, 0.66, 1.0, 1.0);
uniform vec4 couleur_danger : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float intensite = 0.28;
uniform float danger : hint_range(0.0, 1.0) = 0.0;
// Dans une zone d'ombre totale (transformation possible) : souffle lent et
// teinte un peu plus froide.
uniform vec4 couleur_zone : source_color = vec4(0.6, 0.62, 1.0, 1.0);
uniform float zone : hint_range(0.0, 1.0) = 0.0;
// 0 = posé au sol (flaque), 1 = face à la caméra (goutte en plein saut).
uniform float face_camera : hint_range(0.0, 1.0) = 0.0;

#include "res://shaders/pli_marches.gdshaderinc"

void vertex() {
	plier(VERTEX, NORMAL, MODEL_MATRIX);
	if (face_camera > 0.001) {
		// Axes de la caméra ramenés dans le repère du halo. Normalisés, ils
		// gardent l'échelle du nœud (uniforme en l'air) : le quad face caméra
		// a la même taille que le disque à plat.
		mat3 vers_local = inverse(mat3(MODEL_MATRIX));
		vec3 droite = normalize(vers_local * INV_VIEW_MATRIX[0].xyz);
		vec3 haut = normalize(vers_local * INV_VIEW_MATRIX[1].xyz);
		vec3 face = droite * VERTEX.x - haut * VERTEX.z;
		VERTEX = mix(VERTEX, face, face_camera);
	}
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	// Dans la lumière, il reste autour d'elle : sur elle, il éclaircirait son noir.
	float anneau = smoothstep(1.0, 0.45, d) * smoothstep(mix(0.18, 0.4, danger), mix(0.5, 0.52, danger), d);
	float respiration = 0.85 + 0.15 * sin(TIME * 2.2);
	// Grésille dans la lumière (scintillement, sans anneaux qui gêneraient le mirage).
	float gresil = 1.0 + danger * 0.35 * sin(TIME * 23.0) * sin(TIME * 7.0);
	respiration = mix(respiration, 0.75 + 0.35 * sin(TIME * 1.3), zone);
	vec3 c = mix(mix(couleur.rgb, couleur_zone.rgb, zone), couleur_danger.rgb, danger);
	ALBEDO = c * anneau * intensite * respiration * gresil;
}
