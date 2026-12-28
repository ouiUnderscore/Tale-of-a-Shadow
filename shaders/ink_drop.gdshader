// Goutte d'encre en vol (saut ou chute).
// Le nœud oriente son axe +Y dans le sens de la vitesse ; le shader étire la
// sphère et effile l'arrière (-Y) selon `elongation` :
// - montée : vitesse vers le haut  -> goutte étirée, pointe en bas ;
// - sommet : vitesse presque nulle  -> goutte ronde qui tremble ;
// - descente : vitesse vers le bas  -> goutte étirée, pointe en haut.
shader_type spatial;

uniform vec3 ink_color : source_color = vec3(0.004, 0.004, 0.007);
uniform float elongation : hint_range(0.0, 1.0) = 0.0;
// 1 = éclairée : l'encre ne brille plus (comme ink_blob.gdshader).
uniform float agitation : hint_range(0.0, 1.0) = 0.0;
uniform float jiggle = 0.04;

void vertex() {
	float e = elongation;
	float y = VERTEX.y;
	// Arrière effilé (traîne aérodynamique), avant bien rond.
	float taper = 1.0 - e * 0.8 * smoothstep(0.35, -1.0, y);
	VERTEX.xz *= taper * (1.0 - e * 0.15);
	VERTEX.y *= 1.0 + e * 0.9;
	// Au sommet, la goutte ronde tremble un peu.
	float j = jiggle * (1.0 - e);
	VERTEX.y *= 1.0 + sin(TIME * 22.0) * j;
	VERTEX.xz *= 1.0 - sin(TIME * 22.0) * j * 0.5;
}

void fragment() {
	ALBEDO = ink_color;
	float mate = smoothstep(0.0, 0.35, agitation);
	ROUGHNESS = mix(0.06, 0.95, mate);
	SPECULAR = mix(0.7, 0.03, mate);
	RIM = 0.25 * (1.0 - mate);
	RIM_TINT = 0.2;
}
