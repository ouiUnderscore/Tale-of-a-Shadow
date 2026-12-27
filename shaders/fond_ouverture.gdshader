shader_type canvas_item;
render_mode unshaded;
// Le décor de l'ouverture : la nuit, et le rond de lumière d'une lampe sur le sol.
uniform float lampe = 0.0;
uniform float balance = 0.0;
uniform float large = 1.0;
uniform vec2 taille = vec2(1152.0, 648.0);
// Où commence le sol, en hauteurs d'écran depuis le centre.
uniform float sol = 0.12;

float bruit(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float k = min(taille.y, taille.x / 1.6);
	vec2 p = (UV - 0.5) * taille / k;
	vec3 nuit = vec3(0.012, 0.014, 0.032);
	vec2 rond = vec2((p.x - balance * 0.35) / (0.98 * large), (p.y - sol - 0.1) / 0.33);
	float eclat = 1.0 - smoothstep(0.1, 1.15, length(rond));
	// Le mur, derrière : le cône de la lampe, très doux.
	float bas = clamp((p.y + 0.42) / (sol + 0.5), 0.0, 1.0);
	float cone = 1.0 - smoothstep(0.25, 1.0, abs(p.x - balance * 0.35 * bas) / mix(0.06, 0.95 * large, bas));
	// Le plancher de la chambre, à grands traits : les lames filent vers le fond.
	float fond = p.y - sol + 0.62;
	float lame = p.x / fond * 7.0;
	float joint = 1.0 - smoothstep(0.0, 0.045, abs(fract(lame) - 0.5) - 0.0) ;
	float bout = 1.0 - smoothstep(0.0, 0.03, abs(fract(1.7 / fond + bruit(vec2(floor(lame + 0.5) * 3.0, 7.0))) - 0.5));
	float teinte = 0.92 + 0.16 * bruit(vec2(floor(lame + 0.5) * 5.0, 3.0));
	float plancher = smoothstep(sol - 0.24, sol - 0.1, p.y);
	vec3 chaud = mix(vec3(0.16, 0.10, 0.17), vec3(0.74, 0.50, 0.27), pow(eclat, 1.4));
	chaud *= mix(1.0, teinte * (1.0 - 0.3 * max(joint, bout * 0.7)), plancher);
	cone *= smoothstep(-0.375, -0.355, p.y);
	vec3 c = nuit + lampe * (cone * vec3(0.075, 0.055, 0.06) + eclat * chaud);
	// Le grain du papier.
	c *= 0.96 + 0.08 * bruit(FRAGCOORD.xy * 0.5);
	COLOR = vec4(c, 1.0);
}
