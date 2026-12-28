// Les deux yeux de l'ombre quand on ne la voit pas elle-même : à travers le
// meuble qui la cache (silhouette_ombre), sous le tissu du tapis (tapis_souple).
// p : où l'on est, x vers la droite de l'écran, y vers le haut ; tout est en
// parts de `demi`, la moitié de la largeur d'un œil. De 0 à 1.
float yeux_devines(vec2 p, float ecart, float demi, float temps) {
	// Elle cligne, à un rythme qui ne tombe pas juste.
	float c = fract(temps / 3.7 + 0.13 * sin(temps * 0.31));
	float ouvert = max(smoothstep(0.0, 0.022, abs(c - 0.5)), 0.08);
	vec2 q = vec2(abs(p.x) - ecart, p.y) / demi;
	q.y -= 0.18 * q.x;                       // le coin extérieur relevé, comme ses vrais yeux
	float haut = (q.y > 0.0 ? 0.72 : 0.42) * ouvert;
	float d = length(vec2(q.x, q.y / haut));
	float bord = max(fwidth(d), 0.02);
	return 1.0 - smoothstep(1.0 - bord, 1.0 + bord, d);
}
