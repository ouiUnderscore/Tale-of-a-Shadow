// L'ombre devinée à travers le décor : quand un meuble la cache à la caméra
// (sous la table...), ses deux yeux et un peu de son noir disent où elle est.
// Disque posé au sol sous l'ombre, dessiné sans test de profondeur ; on le
// garde seulement là où le décor est nettement plus près de la caméra que lui,
// et si c'est bien elle, son milieu, qui est cachée.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;
// Jamais par-dessus son corps, quand on le voit : il marque l'image (stencil).
stencil_mode read, compare_not_equal, 1;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 couleur : source_color = vec4(0.86, 0.9, 1.0, 1.0);
uniform vec4 couleur_encre : source_color = vec4(0.004, 0.004, 0.007, 1.0);
uniform float opacite = 0.95;
uniform float opacite_encre = 0.8;
// Écart de profondeur (m) en dessous duquel ce qui est devant le disque est
// l'ombre elle-même et pas un meuble. Réglé par ShadowController selon la forme.
uniform float marge = 0.25;
// 1 = un meuble la touche, entre elle et la caméra (ShadowController) : il est plus près
// que la marge, et l'on ne voyait plus rien d'elle debout contre le coffre à jouets.
uniform float colle : hint_range(0.0, 1.0) = 0.0;
// 1 = elle est sortie de l'image : on la montre au bord, sans demander si un meuble la cache.
uniform float hors_image : hint_range(0.0, 1.0) = 0.0;
// 0 = posé au sol (flaque), 1 = face à la caméra (goutte en plein saut, debout).
uniform float face_camera : hint_range(0.0, 1.0) = 0.0;
// Le disque fait 1,3 de large : tout est dans cette unité.
uniform float ecart_yeux = 0.19;
uniform float demi_oeil = 0.125;

#include "res://shaders/pli_marches.gdshaderinc"
#include "res://shaders/yeux_devines.gdshaderinc"

varying vec2 ecran;          // dans le disque, x vers la droite de l'écran, y vers le haut
varying flat vec3 milieu;    // le milieu du disque : où à l'écran, à quelle distance

void vertex() {
	mat3 vers_local = inverse(mat3(MODEL_MATRIX));
	vec3 droite = normalize(vers_local * INV_VIEW_MATRIX[0].xyz);
	vec3 haut = normalize(vers_local * INV_VIEW_MATRIX[1].xyz);
	// À plat, le disque est vu en biais : on redresse les yeux d'autant.
	vec2 d = normalize(droite.xz + vec2(1e-5, 0.0));
	float biais = clamp(abs(normalize(vers_local * INV_VIEW_MATRIX[2].xyz).y), 0.45, 1.0);
	vec2 a_plat = vec2(dot(VERTEX.xz, d), dot(VERTEX.xz, vec2(d.y, -d.x)) * biais);
	ecran = mix(a_plat, vec2(VERTEX.x, -VERTEX.z), face_camera);
	vec3 face = droite * VERTEX.x - haut * VERTEX.z;
	plier(VERTEX, NORMAL, MODEL_MATRIX);
	if (face_camera > 0.001) {
		// Même bascule que le halo (halo_ombre.gdshader).
		VERTEX = mix(VERTEX, face, face_camera);
	}
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec4 p = PROJECTION_MATRIX * c;
	milieu = vec3(p.xy / p.w * 0.5 + 0.5, -c.z);
}

// 1 si le décor passe devant ce point.
float devant(vec2 uv, float distance_a_moi, mat4 vers_vue) {
	vec4 vue = vers_vue * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	float m = mix(marge, 0.01, colle);
	return smoothstep(m, m * 1.5, distance_a_moi + vue.z / vue.w);
}

void fragment() {
	float cache = devant(SCREEN_UV, -VERTEX.z, INV_PROJECTION_MATRIX);
	// Son milieu et un peu autour : un pied de chaise devant elle ne la cache pas.
	vec2 pas = vec2(0.13 / max(fwidth(ecran.x), 1e-4)) / VIEWPORT_SIZE;
	float elle = devant(milieu.xy, milieu.z, INV_PROJECTION_MATRIX)
		+ devant(milieu.xy + vec2(pas.x, 0.0), milieu.z, INV_PROJECTION_MATRIX) + devant(milieu.xy - vec2(pas.x, 0.0), milieu.z, INV_PROJECTION_MATRIX)
		+ devant(milieu.xy + vec2(0.0, pas.y * 0.6), milieu.z, INV_PROJECTION_MATRIX) + devant(milieu.xy - vec2(0.0, pas.y * 0.6), milieu.z, INV_PROJECTION_MATRIX);
	cache = max(cache * smoothstep(0.45, 0.75, elle * 0.2), hors_image);
	float oeil = yeux_devines(ecran, ecart_yeux, demi_oeil, TIME);
	float encre = smoothstep(0.62, 0.38, length(ecran)) * opacite_encre;
	ALBEDO = mix(couleur_encre.rgb, couleur.rgb * 0.7, oeil);
	ALPHA = mix(encre, opacite, oeil) * cache;
}
