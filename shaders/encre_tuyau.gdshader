shader_type spatial;
// L'ombre dans un tuyau : un boudin d'encre qui en prend toute la section
// (scripts/player/mode_tuyau.gd). Une capsule d'axe Y : elle ondule le long
// de son axe, plus vite quand elle coule, et frémit dans la lumière.

uniform vec3 ink_color : source_color = vec3(0.004, 0.004, 0.007);
// Liseré froid sur les bords, pour la lire sur la fonte sombre.
uniform vec3 couleur_bord : source_color = vec3(0.35, 0.42, 0.7);
uniform float bord = 0.35;
uniform float coulee : hint_range(0.0, 1.0) = 0.0;
uniform float agitation : hint_range(0.0, 1.0) = 0.0;
// Demi-longueur de la capsule (m), pour l'onde le long de l'axe.
uniform float demi_longueur = 0.17;

void vertex() {
	float u = VERTEX.y / max(demi_longueur, 0.001);
	float onde = sin(TIME * (4.0 + coulee * 6.0) - u * 5.0);
	float amp = 0.035 + coulee * 0.04 + agitation * 0.08;
	VERTEX.xz *= 1.0 + onde * amp;
	// En coulant, l'avant (y > 0) se gonfle et l'arrière s'effile.
	VERTEX.xz *= 1.0 + coulee * 0.12 * clamp(u, -1.0, 1.0);
}

void fragment() {
	ALBEDO = ink_color;
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = couleur_bord * rim * bord;
}
