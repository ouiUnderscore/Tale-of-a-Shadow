shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// Le contour d'un objet que la main d'ombre peut saisir, ou qu'elle tient :
// la couleur du fil d'encre (fil_encre.gdshader). Posé par EtirementDirige en
// `material_overlay`. Rendu seulement : il n'éclaire rien.

uniform vec3 lisere : source_color = vec3(0.45, 0.55, 1.0);
uniform float force = 0.5;

void fragment() {
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = lisere * force * (0.12 + bord) * (0.75 + 0.25 * sin(TIME * 5.0));
}
