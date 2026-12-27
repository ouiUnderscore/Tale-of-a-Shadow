// Ce qui est posé à plat se plie sur les marches d'un escalier (SurMarches). La ligne va
// du bas vers le haut : (distance le long du profil, avancée, hauteur) depuis le centre.
uniform int n_plis = 0;
uniform vec3 plis[10];
// Le sens de la montée, à plat, dans le monde.
uniform vec2 plis_sens = vec2(0.0, 1.0);

void plier(inout vec3 sommet, inout vec3 normale, mat4 modele) {
	if (n_plis < 2) {
		return;
	}
	vec3 centre = modele[3].xyz;
	vec3 r = mat3(modele) * sommet;
	vec3 sens = vec3(plis_sens.x, 0.0, plis_sens.y);
	float u = dot(r, sens);
	int i = 0;
	while (i < n_plis - 2 && u > plis[i + 1].x) {
		i++;
	}
	vec3 a = plis[i];
	vec3 b = plis[i + 1];
	vec2 t = normalize(b.yz - a.yz + vec2(1e-6, 0.0));      // le long de la marche
	vec2 p = a.yz + t * (u - a.x);
	vec3 long = sens * t.x + vec3(0.0, t.y, 0.0);
	vec3 dehors = vec3(0.0, t.x, 0.0) - sens * t.y;
	vec3 monde = r - sens * u - vec3(0.0, r.y, 0.0) + sens * p.x + vec3(0.0, p.y, 0.0) + dehors * r.y;
	mat3 inverse_modele = inverse(mat3(modele));
	vec3 n = normalize(transpose(inverse_modele) * normale);
	float nu = dot(n, sens);
	n = n - sens * nu - vec3(0.0, n.y, 0.0) + long * nu + dehors * n.y;
	sommet = inverse_modele * monde;
	normale = normalize(transpose(mat3(modele)) * n);
}
