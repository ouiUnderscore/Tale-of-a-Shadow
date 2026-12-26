shader_type spatial;
render_mode cull_disabled;
// Un rideau de la chambre pris dans la tempête (prologue) : pendu à sa tringle, il se
// gonfle vers la pièce et claque. Ses images sont celles de sa matière d'origine.

uniform sampler2D couleur : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 teinte : source_color = vec4(1.0);
uniform vec3 echelle_uv = vec3(1.0);
uniform float rugosite = 1.0;
uniform float vent = 0.0;
uniform float temps = 0.0;
uniform float tringle = 2.45;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bas = clamp((tringle - p.y) / tringle, 0.0, 1.0);
	float gonfle = bas * bas * (0.62 + 0.2 * sin(temps * 4.1 + p.x * 3.0));
	float claque = bas * (0.1 * sin(temps * 13.0 - p.y * 5.0 + p.x * 7.0) + 0.05 * sin(temps * 21.0 - p.y * 11.0));
	p.z += max(vent * (gonfle + claque), 0.0);
	p.y += vent * bas * bas * (0.34 + 0.1 * sin(temps * 5.3 + p.x * 2.0));
	p.x += vent * bas * 0.09 * sin(temps * 3.1 + p.y * 2.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	UV = UV * echelle_uv.xy;
}

void fragment() {
	ALBEDO = texture(couleur, UV).rgb * teinte.rgb;
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = rugosite * texture(grain, UV).g;
}
