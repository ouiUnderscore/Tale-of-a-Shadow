shader_type canvas_item;
// Derrière le menu du début : la chambre s'assombrit du côté des boutons, et une
// lueur de lune, sous le titre, laisse lire son ombre.

uniform vec3 nuit : source_color = vec3(0.01, 0.012, 0.03);
uniform float force = 0.8;
uniform vec3 lune : source_color = vec3(0.52, 0.6, 0.86);
uniform float lueur = 0.42;
uniform vec2 centre = vec2(0.42, 0.22);
uniform vec2 rayon = vec2(0.5, 0.2);

void fragment() {
	float ombre = force * smoothstep(0.62, 0.05, UV.x) * smoothstep(0.2, 0.55, UV.y);
	float clair = lueur * exp(-dot((UV - centre) / rayon, (UV - centre) / rayon) * 1.6);
	float a = 1.0 - (1.0 - ombre) * (1.0 - clair);
	COLOR = vec4(mix(nuit, lune, clair / max(ombre + clair, 0.001)), a * COLOR.a);
}
