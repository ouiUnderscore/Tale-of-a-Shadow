shader_type spatial;
render_mode cull_disabled;
// L'intérieur du tuyau de la descente : de la fonte sombre et mouillée,
// des coulures de rouille dans le sens du tuyau, et au fond un filet d'eau
// qui coule et brille. UV.x : la longueur (m), UV.y : le tour (0,5 en bas).

uniform vec3 fonte : source_color = vec3(0.2, 0.19, 0.18);
uniform vec3 rouille : source_color = vec3(0.38, 0.2, 0.1);
uniform float sens_eau = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float tour = uv.y * 40.0;
	// Coulures de rouille : fines, étirées dans le sens du tour (elles
	// descendent les parois), plus rares au plafond.
	float coul = bruit(vec2(uv.x * 22.0, tour * 0.9)) * bruit(vec2(uv.x * 5.0, tour * 0.25));
	float paroi = smoothstep(0.08, 0.3, abs(uv.y - 0.5));
	vec3 col = mix(fonte, rouille, smoothstep(0.3, 0.55, coul) * paroi);
	col *= 0.85 + 0.3 * bruit(uv * vec2(80.0, 120.0));
	float rough = mix(0.18, 0.6, smoothstep(0.3, 0.55, coul));
	// Le filet d'eau, au fond : sombre, lisse, qui brille.
	float fond = smoothstep(0.12, 0.07, abs(uv.y - 0.5));
	float ride = bruit(vec2(uv.x * 25.0 - TIME * 2.5 * sens_eau, uv.y * 90.0));
	col = mix(col, vec3(0.015, 0.02, 0.022), fond);
	rough = mix(rough, 0.03, fond);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), vec3(0.5 + (ride - 0.5) * 0.25, 0.5, 1.0), fond);
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = mix(0.25, 0.0, fond);
	SPECULAR = mix(0.5, 0.9, fond);
}
