shader_type canvas_item;
// Le prologue, quand l'éclair tranche le lien entre l'enfant et son ombre : l'image
// passe en noir et blanc, d'abord en négatif, et un trait de foudre la barre.

uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear;
// 0 : l'image telle quelle ; 1 : en noir et blanc.
uniform float force = 0.0;
uniform float negatif = 0.0;
// Le trait : 0 rien, 1 d'un bord à l'autre ; son épaisseur (part de la hauteur).
uniform float lame = 0.0;
uniform float epais = 0.0;
// Par où il passe (écran, 0 à 1) et dans quel sens.
uniform vec2 milieu = vec2(0.5);
uniform vec2 sens = vec2(0.0, 1.0);
uniform float rapport = 1.7778;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Une ligne brisée : la foudre ne va jamais droit.
float brisee(float x) {
	float i = floor(x);
	return mix(hash(i), hash(i + 1.0), fract(x)) - 0.5;
}

void fragment() {
	vec3 c = textureLod(ecran, SCREEN_UV, 0.0).rgb;
	float gris = smoothstep(0.08, 0.8, dot(c, vec3(0.3, 0.59, 0.11)));
	gris = mix(gris, 1.0 - gris, negatif);
	c = mix(c, vec3(gris), force);
	vec2 p = (SCREEN_UV - milieu) * vec2(rapport, 1.0);
	float loin = dot(p, sens);
	float cote = dot(p, vec2(-sens.y, sens.x)) + brisee(loin * 7.0 + 3.0) * 0.07 * smoothstep(0.0, 0.12, abs(loin)) + brisee(loin * 23.0) * 0.018;
	float passe = step(loin, -1.3 + 2.6 * lame) * step(0.001, epais);
	float large = epais * (1.0 - 0.75 * smoothstep(0.0, 1.0, abs(loin)));
	float trait = (1.0 - smoothstep(large * 0.6, large, abs(cote))) * passe;
	float halo = exp(-abs(cote) / max(large * 2.5, 0.0001)) * passe * 0.55;
	COLOR = vec4(mix(c, vec3(1.0 - negatif), clamp(trait + halo, 0.0, 1.0)), 1.0);
}
