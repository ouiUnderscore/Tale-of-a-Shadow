// Encre liquide de l'ombre.
// - surface noire très brillante (reflets « mouillés ») ;
// - bord qui ondule en permanence, plus fort quand l'ombre est éclairée ;
// - étirement en coulée dans le sens de la marche (le modèle regarde vers -Z) ;
// - saut : se résorbe dans la goutte de vol (ink_drop.gdshader), s'écrase à l'atterrissage.
shader_type spatial;
// fog_disabled : la poussière éclairée devant elle la délavait en brun sous une lampe.
render_mode cull_back, fog_disabled;

uniform vec3 ink_color : source_color = vec3(0.004, 0.004, 0.007);
// 0 = immobile, 1 = vitesse max : étire la tache vers l'avant et l'arrière.
uniform float stretch : hint_range(0.0, 1.0) = 0.0;
// 0 = dans le noir, 1 = éclairée : le bord « bout ».
uniform float agitation : hint_range(0.0, 1.0) = 0.0;
// Saut : 0 = flaque, 1 = flaque résorbée dans la goutte de vol (ink_drop).
uniform float gather : hint_range(0.0, 1.0) = 0.0;
// Atterrissage : 1 = écrasée au moment de l'impact, revient à 0.
uniform float splat : hint_range(0.0, 1.0) = 0.0;
uniform float wobble = 0.05;
uniform float blob_radius = 0.5;
// Les ronds qu'elle fait du doigt à sa surface (Manies) : où (x, z), âge de 0 à 1, force.
uniform vec4 ronds[4];
uniform float trait_rond = 0.015;
// Combien chaque côté se rétracte sous la lumière (BordBrule), de +X vers +Z dans le monde.
uniform float retrait[8];

#include "res://shaders/pli_marches.gdshaderinc"

varying vec2 surface;

float edge_noise(float a, float t) {
	return sin(a * 5.0 + t * 2.1) * 0.5
		+ sin(a * 9.0 - t * 3.3) * 0.3
		+ sin(a * 15.0 + t * 5.2) * 0.2;
}

// Le retrait du bord dans une direction du monde (angle a).
float retrait_en(float a) {
	float f = fract(a / TAU) * 8.0;
	int i = int(f) % 8;
	return mix(retrait[i], retrait[(i + 1) % 8], smoothstep(0.0, 1.0, fract(f)));
}

void vertex() {
	surface = VERTEX.xz;
	float r = length(VERTEX.xz);
	float a = atan(VERTEX.z, VERTEX.x);
	float t = TIME * (1.0 + agitation * 1.2);
	float edge = smoothstep(0.15, 1.0, r / blob_radius);

	// Bord vivant.
	float amp = wobble * (1.0 + agitation * 1.0 + stretch * 1.5);
	VERTEX.xz *= 1.0 + edge_noise(a, t) * amp * edge;

	// Le côté que la lumière touche se rétracte et tremble ; l'encre reflue de l'autre côté.
	vec3 dehors = mat3(MODEL_MATRIX) * vec3(VERTEX.x, 0.0, VERTEX.z);
	float am = atan(dehors.z, dehors.x);
	float touche = retrait_en(am);
	VERTEX.xz *= 1.0 + edge * (0.14 * retrait_en(am + PI) * (1.0 - touche)
			- touche * (0.46 + 0.05 * sin(am * 21.0 + TIME * 17.0)));

	// Coulée : allongée vers l'avant, l'arrière traîne davantage.
	float s = stretch * 0.45;
	VERTEX.z *= 1.0 + s;
	VERTEX.x /= 1.0 + s * 0.35;
	VERTEX.z += s * 0.35 * blob_radius * smoothstep(-0.2, 1.0, VERTEX.z / blob_radius);

	// Saut : la flaque se résorbe (la goutte de vol prend le relais), puis s'écrase à l'atterrissage.
	float rn = clamp(r / blob_radius, 0.0, 1.0);
	VERTEX.xz *= 1.0 - gather * 0.92;
	VERTEX.y += gather * blob_radius * 0.15 * (1.0 - rn * rn);
	VERTEX.xz *= 1.0 + splat * 0.4;
	VERTEX.y *= 1.0 - splat * 0.6;

	// Petites vagues à la surface.
	VERTEX.y += sin(TIME * 6.0 + r * 25.0) * 0.003 * (1.0 + agitation * 3.0) * edge;

	plier(VERTEX, NORMAL, MODEL_MATRIX);
}

void fragment() {
	ALBEDO = ink_color;
	// Dans la lumière, elle ne brille plus : aussi luisante, elle renverrait la lampe
	// comme un miroir, et l'ombre qui brûle deviendrait une tache claire.
	float mate = smoothstep(0.0, 0.35, agitation);
	ROUGHNESS = mix(0.06, 0.95, mate);
	METALLIC = 0.0;
	SPECULAR = mix(0.7, 0.03, mate);
	// Liseré plus clair en incidence rasante : on lit la tache comme un liquide.
	RIM = 0.25 * (1.0 - mate);
	RIM_TINT = 0.2;
	float onde = 0.0;
	for (int i = 0; i < 4; i++) {
		float d = length(surface - ronds[i].xy) - ronds[i].z * 0.42;
		onde += ronds[i].w * exp(-d * d / (trait_rond * trait_rond)) * (1.0 - ronds[i].z) * smoothstep(0.0, 0.12, ronds[i].z);
	}
	EMISSION = vec3(0.32, 0.38, 0.7) * min(onde, 1.0) * 0.9;
}
