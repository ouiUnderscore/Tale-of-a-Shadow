shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
stencil_mode write, compare_always, 1;   // « c'est elle » : voir silhouette_ombre.gdshader
// Un œil de l'ombre (Humeur) : la grille du maillage prend la forme de l'œil, qui
// change avec ce qu'elle ressent. Un vrai contour, sans pixels en escalier.

#include "res://shaders/surface_encre.gdshaderinc"

uniform float demi = 0.05;     // la moitié de sa largeur (m, avant l'échelle)
uniform float avance = 0.0;    // devant la peau, vers -Z
uniform float cote = 1.0;      // -1 à gauche, 1 à droite : vers l'extérieur
uniform float large = 1.0;
uniform float haut = 0.38;     // la paupière du haut, celle du bas
uniform float bas = 0.2;
uniform float courbe = 0.0;    // > 0 : l'œil rit
uniform float pente = 0.15;    // > 0 : coin extérieur relevé ; < 0 : triste
uniform float rond = 0.75;     // 0,5 : ellipse ; 0,75 : amande
uniform float eclat = 1.8;

varying float hauteur;

void vertex() {
	float u = sin((UV.x - 0.5) * PI);      // plus de points vers les coins
	float d = max(1.0 - u * u, 0.0);
	float milieu = courbe * d + pente * u * cote;
	float epais = pow(d, rond);
	VERTEX = vec3(u * large, milieu + mix(haut, -bas, UV.y) * epais, 0.0) * demi;
	VERTEX.z = -avance;
	hauteur = hauteur_encre(VERTEX);
}

void fragment() {
	if (hauteur < 0.0) {
		discard;       // encore sous l'encre
	}
	ALBEDO = vec3(0.86, 0.9, 1.0) * eclat;
}
