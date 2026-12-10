shader_type spatial;
// Corps de l'esprit d'encre : noir brillant, avec un liseré froid sur les
// contours (fresnel) pour que la silhouette se lise dans le noir, et une
// légère ondulation comme de l'encre encore liquide.

uniform vec3 ink_color : source_color = vec3(0.006, 0.006, 0.012);
uniform vec3 rim_color : source_color = vec3(0.32, 0.38, 0.7);
uniform float rim_strength = 0.55;
uniform float rim_power = 3.0;
uniform float ripple = 0.006;
// Brillance (le prologue rend l'encre plus mate sous l'éclair).
uniform float rugosite = 0.15;
uniform float speculaire = 0.6;

void vertex() {
	float t = TIME * 2.0;
	VERTEX += NORMAL * ripple * sin(VERTEX.y * 18.0 + t) * sin(VERTEX.x * 11.0 - t * 0.7);
}

void fragment() {
	ALBEDO = ink_color;
	ROUGHNESS = rugosite;
	SPECULAR = speculaire;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color * rim * rim_strength;
}
