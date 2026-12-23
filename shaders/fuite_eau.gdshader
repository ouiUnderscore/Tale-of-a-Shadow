shader_type spatial;
render_mode blend_mix, depth_draw_never;
// La fuite de la maison refaite (tools/blender/fuite.py) : une nappe mince sur
// le carrelage et le parquet. Elle ne brille pas seule : elle fonce le sol
// qu'elle mouille et renvoie le peu de lumière de la pièce.
// UV.x : 0,5 + 10 x la distance au bord (m) ; 1 - UV.y : le chemin de l'eau (m).

uniform float front = 100.0;            // jusqu'où l'eau est arrivée (m)
uniform float vitesse = 0.16;
uniform vec3 mouille : source_color = vec3(0.05, 0.06, 0.075);
uniform vec3 reflet : source_color = vec3(0.8, 0.88, 1.0);
uniform float force_reflet = 1.0;
uniform float opacite = 0.5;            // de l'eau sans reflet

varying vec3 monde;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Des rides lâches, qui descendent le courant.
float rides(vec2 p, float chemin) {
	return bruit(p * 26.0 + vec2(0.0, TIME * 0.35)) * 0.6 + bruit(vec2((chemin - TIME * vitesse) * 24.0, p.x * 18.0 + p.y * 9.0)) * 0.4;
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float chemin = 1.0 - UV.y;
	// Le bord avance avec l'eau : elle s'étale en arrivant.
	float arrive = clamp((front - chemin) * 6.0, 0.0, 1.0);
	float s = (UV.x - 0.5) * 0.1 - (1.0 - arrive) * 0.03;
	float bord = max(fwidth(s), 0.0004);
	float corps = smoothstep(0.0, bord * 1.5, s) * step(0.001, arrive);
	vec2 p = monde.xz;
	float r = rides(p, chemin);
	// La pente, des pixels voisins : une seule lecture des rides au lieu de trois.
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	float det = px.x * py.y - px.y * py.x;
	det = abs(det) < 1e-10 ? 1e-10 : det;
	vec2 pente = vec2(dFdx(r) * py.y - dFdy(r) * px.y, dFdy(r) * px.x - dFdx(r) * py.x) / det;
	pente = clamp(pente, vec2(-40.0), vec2(40.0));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(-pente.x, 0.0, -pente.y) * 0.012);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Le moteur ne calcule pas de reflet ici : le liseré bombé du bord et les
	// rides, éclairés comme une surface pâle, en tiennent lieu.
	float lisere = smoothstep(0.0, 0.004, s) * (1.0 - smoothstep(0.004, 0.014, s));
	float ride = smoothstep(0.56, 0.72, r);
	float nappe = 0.16 + 0.3 * smoothstep(0.35, 0.75, bruit(p * 7.0 + vec2(0.0, TIME * 0.08)));
	float v = clamp(max(nappe + lisere * 0.18, ride * 0.7), 0.0, 1.0) * force_reflet;
	ALBEDO = mix(mouille, reflet, v);
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	ALPHA = corps * mix(opacite, 0.95, v);
}
