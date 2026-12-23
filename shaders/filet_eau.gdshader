shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Un filet d'eau qui coule sur un sol (le hall refait) : il ne se voit
// que par ce qu'il renvoie, la nuit, la lune ou une lampe. Aucune lueur ajoutée. UV.x : la largeur ; UV.y : la longueur (m), dans le sens du courant.

uniform float vitesse = 0.22;
uniform float relief = 1.1;
// Bombé : la lune et la caméra sont du même côté, c'est le flanc du filet qui
// renvoie l'une vers l'autre (il faut une pente d'30 à 40 degrés).
uniform float bombe = 2.6;
uniform vec3 teinte : source_color = vec3(0.22, 0.27, 0.33);
uniform vec3 veine : source_color = vec3(0.92, 0.96, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float eau(vec2 uv) {
	float t = TIME * vitesse;
	return bruit(vec2(uv.x * 4.0, (uv.y - t) * 7.0)) * 0.6
		+ bruit(vec2(uv.x * 7.0 + 7.0, (uv.y - t * 1.7) * 17.0)) * 0.4;
}

void fragment() {
	// Un bord irrégulier, un ventre bombé.
	float bord = abs(UV.x - 0.5) * 2.0 + 0.25 * (bruit(vec2(3.0, UV.y * 40.0)) - 0.5);
	float corps = 1.0 - smoothstep(0.72, 0.95, bord);
	float dx = (eau(UV + vec2(0.06, 0.0)) - eau(UV - vec2(0.06, 0.0)));
	float dy = (eau(UV + vec2(0.0, 0.01)) - eau(UV - vec2(0.0, 0.01)));
	vec3 n = normalize(vec3((UV.x - 0.5) * bombe + dx * relief, dy * relief, 1.0));
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z);
	// Ce que l'eau renvoie de la nuit de la pièce (le moteur ne calcule pas de
	// reflet ici) : des veines pâles qui filent. Elles ne brillent pas seules.
	float v = smoothstep(0.42, 0.68, eau(UV)) * (1.0 - 0.6 * smoothstep(0.3, 0.8, bord));
	ALBEDO = mix(teinte, veine, v);
	ROUGHNESS = 0.3;
	SPECULAR = 1.0;
	ALPHA = corps * mix(0.55, 0.95, v);
}
