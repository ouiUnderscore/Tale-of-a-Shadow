// Silhouette de l'ombre vue à travers le décor : quand un meuble la cache à la
// caméra (sous la table...), un contour pâle montre où elle est.
// Disque posé au sol sous l'ombre, dessiné sans test de profondeur ; on le
// garde seulement là où le décor est nettement plus près de la caméra que lui.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 couleur : source_color = vec4(0.72, 0.8, 1.0, 1.0);
uniform float opacite = 0.55;
// Écart de profondeur (m) en dessous duquel ce qui est devant le disque est
// l'ombre elle-même et pas un meuble. Réglé par ShadowController selon la forme.
uniform float marge = 0.25;
// 0 = posé au sol (flaque), 1 = face à la caméra (goutte en plein saut).
uniform float face_camera : hint_range(0.0, 1.0) = 0.0;

#include "res://shaders/pli_marches.gdshaderinc"

void vertex() {
	plier(VERTEX, NORMAL, MODEL_MATRIX);
	if (face_camera > 0.001) {
		// Même bascule que le halo (halo_ombre.gdshader).
		mat3 vers_local = inverse(mat3(MODEL_MATRIX));
		vec3 droite = normalize(vers_local * INV_VIEW_MATRIX[0].xyz);
		vec3 haut = normalize(vers_local * INV_VIEW_MATRIX[1].xyz);
		VERTEX = mix(VERTEX, droite * VERTEX.x - haut * VERTEX.z, face_camera);
	}
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_dist = -view.z / view.w;
	float own_dist = -VERTEX.z;
	float cache = smoothstep(marge, marge * 1.5, own_dist - scene_dist);
	float d = length(UV - 0.5) * 2.0;
	float contour = smoothstep(1.0, 0.88, d) * smoothstep(0.62, 0.8, d);
	float fond = smoothstep(1.0, 0.4, d) * 0.3;
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0);
	ALBEDO = couleur.rgb;
	ALPHA = (contour + fond) * opacite * pulse * cache;
}
