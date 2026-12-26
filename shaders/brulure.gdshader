shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// La lumière la brûle (prologue) : par-dessus son encre, une braise là où le rayon de la
// fenêtre la touche, et nulle part ailleurs. Chaque point est ramené, à rebours du rayon,
// dans l'ouverture de la fenêtre : s'il passe entre les rideaux, il est dans la lumière.

uniform float force = 0.0;                                       // l'éclat du rayon
uniform vec2 pente = vec2(0.0, -0.45);                           // du rayon : x et y par mètre de z
uniform float plan = -3.9;                                       // z de l'ouverture
uniform vec4 ouverture = vec4(1.27, 1.84, 0.93, 2.07);           // gauche, droite, bas, haut
uniform vec4 reste = vec4(0.0);                                  // sa main, sortie du rayon, rougeoie encore (où, combien)

varying vec3 monde;
varying vec3 normale;

float hasard(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float bruit(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hasard(i), hasard(i + vec3(1, 0, 0)), f.x), mix(hasard(i + vec3(0, 1, 0)), hasard(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hasard(i + vec3(0, 0, 1)), hasard(i + vec3(1, 0, 1)), f.x), mix(hasard(i + vec3(0, 1, 1)), hasard(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	VERTEX += NORMAL * 0.003;
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 a = monde.xy - pente * (monde.z - plan);
	float dedans = smoothstep(ouverture.x - 0.015, ouverture.x + 0.02, a.x) * (1.0 - smoothstep(ouverture.y - 0.02, ouverture.y + 0.015, a.x))
			* (1.0 - smoothstep(ouverture.w - 0.03, ouverture.w + 0.01, a.y));
	// Ce qui fait face à la lumière brûle le plus ; la braise court et monte.
	float face = clamp(dot(normalize(normale), normalize(vec3(-pente, -1.0))), 0.0, 1.0);
	float n = 0.62 * bruit(monde * 26.0 - vec3(0.0, TIME * 1.5, 0.0)) + 0.38 * bruit(monde * 63.0 - vec3(0.0, TIME * 2.4, 0.0));
	float chaud = dedans * smoothstep(0.12, 0.95, face * 0.95 + (n - 0.45) * 0.9);
	float encore = reste.w * (1.0 - smoothstep(0.04, 0.12, distance(monde, reste.xyz)));
	chaud = max(chaud, encore * smoothstep(0.2, 0.75, n + 0.25 * encore));
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * dedans * (0.25 + 0.75 * face);
	vec3 braise = mix(vec3(0.95, 0.14, 0.02), vec3(1.0, 0.72, 0.36), smoothstep(0.35, 0.95, chaud));
	ALBEDO = (braise * chaud * 1.1 + vec3(1.0, 0.62, 0.32) * bord * 0.5) * force;
}
