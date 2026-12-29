shader_type spatial;
stencil_mode write, compare_always, 1;   // « c'est elle » : voir silhouette_ombre.gdshader
// Le corps de l'ombre : une encre presque noire. Un liseré froid suit ses contours, plus
// fort du côté d'où vient la nuit (en haut à gauche de l'image) : on lit sa silhouette
// dans le noir sans la dessiner au trait. Une légère ondulation, l'encre est liquide.

#include "res://shaders/surface_encre.gdshaderinc"

uniform vec3 ink_color : source_color = vec3(0.006, 0.006, 0.012);
uniform vec3 rim_color : source_color = vec3(0.32, 0.38, 0.7);
uniform float rim_strength = 0.55;
uniform float rim_power = 3.0;
uniform float ripple = 0.003;
// Brillance (le prologue rend l'encre plus mate sous l'éclair).
uniform float rugosite = 0.4;
uniform float speculaire = 0.35;

varying float hors;       // hors de l'encre : 0 dessous, 1 dehors

void vertex() {
	float t = TIME * 2.0;
	VERTEX += NORMAL * ripple * sin(VERTEX.y * 18.0 + t) * sin(VERTEX.x * 11.0 - t * 0.7);
	hors = smoothstep(-0.01, 0.05, hauteur_encre(VERTEX));
	VERTEX = emerger(VERTEX, NORMAL, 0.04);
}

void fragment() {
	ALBEDO = ink_color;
	ROUGHNESS = rugosite;
	SPECULAR = speculaire * hors;
	float cote = clamp(dot(NORMAL, normalize(vec3(-0.55, 0.8, 0.25))) * 0.55 + 0.45, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color * rim_strength * hors * (rim * mix(0.12, 1.5, cote * cote) + 0.05 * cote * cote * cote);
}
