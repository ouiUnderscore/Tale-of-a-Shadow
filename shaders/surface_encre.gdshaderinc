// Elle sort de sa flaque, ou y rentre (Plongee) : ce qui est encore sous la surface s'y
// couche, et l'encre monte un peu le long d'elle. Au repos, ces valeurs ne changent rien.

uniform vec4 plan_sol = vec4(0.0, 0.0, 0.0, 1.0);   // d'un point du maillage à sa hauteur au-dessus de l'encre
uniform vec3 haut_sol = vec3(0.0);                  // un mètre plus haut, dans le repère du maillage
uniform vec3 centre_sol = vec3(0.0);                // le milieu de la flaque

float hauteur_encre(vec3 p) {
	return dot(plan_sol.xyz, p) + plan_sol.w;
}

vec3 emerger(vec3 p, vec3 n, float menisque) {
	p += n * menisque * exp(-20.0 * max(hauteur_encre(p), 0.0));
	float h = hauteur_encre(p);
	p += haut_sol * max(-h, 0.0);
	return mix(p, centre_sol, 0.85 * smoothstep(0.0, 0.5, -h));
}
