shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Ce qui reste de l'enfant quand il passe la fenêtre (prologue) : un grain de lumière par
// point de son corps. Chaque grain est un carré face à la caméra : VERTEX donne sa place
// sur le corps, UV son coin, COLOR trois hasards.

// 0 : on reconnaît sa silhouette ; 1 : les grains sont épars.
uniform float defait = 0.0;
// D'où il vient (monde, en mètres) : les grains en retard restent de ce côté.
uniform vec3 traine = vec3(0.0);
uniform float eclat = 1.0;
uniform float temps = 0.0;
uniform vec3 couleur : source_color = vec3(0.93, 0.87, 1.0);

varying vec2 coin;
varying float force;

void vertex() {
	vec3 h = COLOR.rgb;
	float echelle = length(MODEL_MATRIX[0].xyz);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float retard = pow(h.r, 16.0);
	p += traine * retard * (0.6 + 0.8 * h.b);
	vec3 remous = vec3(sin(temps * 3.1 + h.r * 40.0), sin(temps * 2.7 + h.g * 40.0), sin(temps * 3.7 + h.b * 40.0));
	p += remous * echelle * (0.006 + 0.09 * retard + 0.3 * defait * h.g);
	vec4 vue = VIEW_MATRIX * vec4(p, 1.0);
	vue.xy += UV * mix(0.003, 0.0085, h.g * h.g) * max(echelle, 0.3);
	POSITION = PROJECTION_MATRIX * vue;
	coin = UV;
	force = mix(0.45, 1.0, h.b) * (1.0 - 0.5 * retard);
}

void fragment() {
	float d = length(coin);
	ALBEDO = couleur * 1.5;
	ALPHA = clamp(smoothstep(1.0, 0.25, d) * force * eclat, 0.0, 1.0);
}
