shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// La lumière du perron dans l'air du hall (EssaiPorte) : elle passe par la vitre, son
// croisillon la coupe en quatre, et elle tombe sur le tapis. Une seule boîte : on suit le
// regard là où il traverse le rayon, jusqu'au premier objet. N'éclaire rien.

uniform sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
// Dans le monde : la lampe, la vitre (gauche, bas, droite, haut) et son plan (z).
uniform vec3 lampe = vec3(0.0);
uniform vec4 vitre = vec4(0.0, 0.0, 1.0, 1.0);
uniform float plan = 0.0;
uniform float force = 0.0;
uniform vec3 couleur : source_color = vec3(1.0, 0.74, 0.44);

varying vec3 monde;

// Des volutes lentes, à peine.
float volutes(vec3 p) {
	p += 0.35 * sin(p.yzx * 2.3 + TIME * 0.11);
	return 0.5 + 0.5 * sin(p.x * 3.1 + TIME * 0.13) * sin(p.y * 3.7 - TIME * 0.09) * sin(p.z * 2.6 + 1.0);
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 d = normalize(monde - o);
	vec4 vu = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profondeur, SCREEN_UV).r, 1.0);
	float t0 = 0.0;
	float t1 = min(length(vu.xyz / vu.w), 12.0);
	// Les quatre côtés du rayon, puis le plan de la vitre : f(p) >= 0 dedans.
	float s = 1.0 / (plan - lampe.z);
	vec4 bords = (vitre - lampe.xyxy) * s;
	vec3 e = o - lampe;
	vec2 cotes[5];
	cotes[0] = vec2(e.x - bords.x * e.z, d.x - bords.x * d.z);
	cotes[1] = vec2(bords.z * e.z - e.x, bords.z * d.z - d.x);
	cotes[2] = vec2(e.y - bords.y * e.z, d.y - bords.y * d.z);
	cotes[3] = vec2(bords.w * e.z - e.y, bords.w * d.z - d.y);
	cotes[4] = vec2(o.z - plan, d.z);
	for (int i = 0; i < 5; i++) {
		float t = -cotes[i].x / (abs(cotes[i].y) < 1e-5 ? 1e-5 : cotes[i].y);
		if (cotes[i].y > 0.0) {
			t0 = max(t0, t);
		} else {
			t1 = min(t1, t);
		}
	}
	float somme = 0.0;
	if (t1 > t0 && force > 0.0) {
		const int PAS = 18;
		float pas = (t1 - t0) / float(PAS);
		// Un départ décalé d'un point à l'autre cache les marches ; à peine, sinon on voit sa trame.
		float grain = 0.36 + 0.28 * fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))));
		for (int i = 0; i < PAS; i++) {
			vec3 p = o + d * (t0 + (float(i) + grain) * pas);
			// Par où ce point de lumière est passé dans la vitre (0 à 1).
			float loin = (p.z - lampe.z) * s;
			vec2 q = (lampe.xy + (p.xy - lampe.xy) / loin - vitre.xy) / (vitre.zw - vitre.xy);
			vec2 net = smoothstep(vec2(0.0), vec2(0.07), q) * smoothstep(vec2(0.0), vec2(0.07), 1.0 - q);
			vec2 croix = 1.0 - 0.85 * exp(-pow((q - 0.5) / 0.035, vec2(2.0)));
			float air = 0.5 + 1.0 * volutes(p);
			somme += net.x * net.y * croix.x * croix.y * air / (loin * loin);
		}
		somme *= pas;
	}
	// Face à la lampe, l'air luit davantage.
	float face = max(dot(d, normalize(lampe - monde)), 0.0);
	ALBEDO = couleur * (1.0 - exp(-somme * force * (0.7 + 1.1 * face * face * face)));
}
