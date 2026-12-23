shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Le fil d'encre de « s'étirer » (EtirementDirige) : noir, avec un liseré
// pâle pour se lire sur un sol sombre ; des pulsations y courent de l'ancre
// vers la tête. UV.x : distance depuis l'ancre (m), UV.y : de 0 à 1 en travers.
// `rond` : la même encre, en disque (l'ancre). Rendu seulement.

uniform vec3 lisere : source_color = vec3(0.45, 0.55, 1.0);
uniform float force = 0.8;
uniform float longueur = 1.0;
uniform bool rond = false;

void fragment() {
	float r;
	float onde = 0.5;
	if (rond) {
		r = length(UV - vec2(0.5)) * 2.0;
	} else {
		r = abs(UV.y - 0.5) * 2.0;
		onde = pow(0.5 + 0.5 * sin(UV.x * 16.0 - TIME * 8.0), 2.0);
	}
	float bord = smoothstep(0.55, 0.85, r) * smoothstep(1.0, 0.85, r);
	float encre = smoothstep(0.92, 0.75, r);
	ALBEDO = lisere * bord * force * (0.35 + 0.65 * onde);
	ALPHA = max(encre * 0.95, bord * force);
}
