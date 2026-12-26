shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// La lumière de la pièce d'à côté, sous une porte : un trait, et son reflet sur le
// parquet. Un objet lumineux, pas une lumière : il n'éclaire rien (comme
// LUM_Fente_Couloir dans la chambre). Quand elle se glisse dessous, elle le coupe.

uniform vec3 couleur : source_color = vec3(1.0, 0.86, 0.66);
uniform float force = 1.0;
// Demi-largeur de la porte (m), et longueur du reflet ; 0 : c'est le trait.
uniform float demi = 0.29;
uniform float reflet = 0.0;
// Où elle est le long du trait (m), sa demi-largeur, et combien elle le bouche.
uniform float elle = 0.0;
uniform float rayon = 0.05;
uniform float bouche = 0.0;

varying vec3 v;

void vertex() {
	v = VERTEX;
}

void fragment() {
	float loin = reflet > 0.0 ? UV.y : 0.0;      // 0 au pied de la porte, 1 au bout
	float doux = 0.012 + 0.06 * loin;
	float large = smoothstep(demi + 0.01 + 0.05 * loin, demi - doux, abs(v.x));
	float libre = 1.0 - bouche * smoothstep(rayon + doux, rayon - 0.01, abs(v.x - elle)) * (1.0 - 0.6 * loin);
	float f = reflet > 0.0 ? exp(-loin * 4.5) * (1.0 - loin) : 1.0;
	ALBEDO = couleur * force * large * libre * f;
}
