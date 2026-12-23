"""La carte de la maison refaite (docs/refonte_maison.md) : calcule les
alignements lumière / ombre avec la formule du capteur du jeu
(scripts/player/light_sensor.gd), les affiche, et dessine docs/carte_maison.svg.

    python tools/plans/carte_maison.py

Repère de la maison, en mètres : celui du hall (tools/blender/hall.py). x vers
la droite, y vers la façade (la forêt), z en haut ; sol du rez-de-chaussée à 0.
"""
import math
import os
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FACADE = 6.0

# --- Le plan -----------------------------------------------------------------
SALON = (-7.0, 0.0, 1.0, FACADE)          # x0, x1, y0, y1
HALL = (0.0, 6.4, 0.0, FACADE)
CUISINE = (6.4, 11.0, 2.0, FACADE)
PORTE_SALON = (4.2, 5.0)                  # y (mur entre salon et hall)
PORTE_ENTREE = (3.6, 4.5)                 # x (façade)
ESCALIER = (5.4, 6.4, 1.0, 4.8)           # il monte vers la façade
CAGE_CAVE = (5.4, 6.4, 5.15, FACADE)      # palier de la cave, sous le palier du haut
PORTE_CAVE = (5.3, 5.9)                   # y, côté hall (x 5,4) et côté cuisine (x 6,4)
TELE = (-6.5, 2.3, 0.9)
BAIE = (-3.4, -0.5)                       # x (façade)
TERRASSE = (-1.0, 7.0, 2.0)               # applique de la terrasse, circuit de l'entrée
CANAPE = (-3.9, -2.95, 1.2, 3.0, 0.9)     # x0, x1, y0, y1, hauteur
POUF = (-0.55, 4.6, 0.25, 0.38)           # x, y, demi-côté, hauteur
MANTEAU = (2.2, 5.36, 0.22, 1.7)          # portemanteau : x, y, rayon, hauteur
FRIGO = (10.35, 11.0, 3.35, 4.05)
LAMPE_FRIGO = (10.5, 3.7, 0.34)           # sous le haut du tabouret : son ombre n'a pas de fin
ENERGIE_FRIGO = 16.0
CHARNIERE, BATTANT = (10.33, 4.05), 0.68  # porte du frigo
TABOURET = (9.0, 4.40, 0.17, 0.45)        # à sa place finale
TABOURET_DEPART = (9.0, 5.0)           # dans le noir du battant (prototype gris)
PLAN_TRAVAIL = (7.5, 11.0, 5.4, FACADE)
EVIER = (8.5, 9.2, 5.5, 5.85)

# --- La lumière (light_sensor.gd : portée, décroissance, incidence) ----------
# Toutes les chaînes brûlent sur le pouf (0,1 ou plus : on y retombe en flaque).
# Entre 0,02 et 0,1, on y resterait debout, et on sauterait le passage dans le noir.
ENERGIE = {"film": 9.0 * 0.51, "météo": 6.0 * 0.77, "dessin": 5.6 * 0.86, "neige": 18.0 * 0.95}
PORTEE_TELE = 16.0
BRULE, NOIR, REFERENCE = 0.1, 0.02, 1.5


def niveau(src, p, energie, portee, att):
    d = math.dist(src, p)
    if d >= portee:
        return 0.0
    f = max(1 - (d / portee) ** 4, 0) ** 2 * max(d, 0.1) ** -att
    return energie * f * max(src[2] - p[2], 0) / d


def coupe_segment(s, p, a, b):
    """Le rayon s → p coupe-t-il le mur a → b (vue de dessus) ?"""
    def c(o, u, v):
        return (u[0] - o[0]) * (v[1] - o[1]) - (u[1] - o[1]) * (v[0] - o[0])
    return c(s, p, a) * c(s, p, b) < 0 and c(a, b, s) * c(a, b, p) < 0


def cache_cylindre(s, p, x, y, r, h):
    dx, dy = p[0] - s[0], p[1] - s[1]
    t = ((x - s[0]) * dx + (y - s[1]) * dy) / (dx * dx + dy * dy)
    if not 0 < t < 1:
        return False
    z = s[2] + (p[2] - s[2]) * t
    return math.hypot(s[0] + dx * t - x, s[1] + dy * t - y) < r and z < h


def cache_boite(s, p, x0, x1, y0, y1, h):
    for i in range(1, 400):
        t = i / 400
        if x0 < s[0] + (p[0] - s[0]) * t < x1 and y0 < s[1] + (p[1] - s[1]) * t < y1 \
                and s[2] + (p[2] - s[2]) * t < h:
            return True
    return False


def tele(p, chaine="neige", pouf=False, manteau=True):
    if p[0] > 0 and (coupe_segment(TELE, p, (0, -9), (0, PORTE_SALON[0]))
                     or coupe_segment(TELE, p, (0, PORTE_SALON[1]), (0, 19))):
        return 0.0
    if cache_boite(TELE, p, *CANAPE):
        return 0.0
    x, y, c, h = POUF
    if pouf and cache_boite(TELE, p, x - c, x + c, y - c, y + c, h):
        return 0.0
    if manteau and cache_cylindre(TELE, p, *MANTEAU):
        return 0.0
    return niveau(TELE, p, ENERGIE[chaine], PORTEE_TELE, 0.5)


def bout_battant(angle):
    a = math.radians(angle)
    return CHARNIERE[0] - BATTANT * math.sin(a), CHARNIERE[1] - BATTANT * math.cos(a)


def frigo(p, angle, tabouret=TABOURET[:2]):
    if coupe_segment(LAMPE_FRIGO, p, CHARNIERE, bout_battant(angle)) \
            or coupe_segment(LAMPE_FRIGO, p, CHARNIERE, (CHARNIERE[0], 9)) \
            or coupe_segment(LAMPE_FRIGO, p, (CHARNIERE[0], FRIGO[2]), (CHARNIERE[0], -9)):
        return 0.0
    if tabouret and cache_cylindre(LAMPE_FRIGO, p, *tabouret, *TABOURET[2:]):
        return 0.0
    return niveau(LAMPE_FRIGO, p, ENERGIE_FRIGO * 0.92, 9.0, 1.0)


def mesures():
    def pas(a, b, n=91):
        return [a + (b - a) * i / (n - 1) for i in range(n)]
    print("== Télé → porte du salon → portemanteau → porte d'entrée")
    seuil = [(x, FACADE - 0.05, 0.0) for x in pas(*PORTE_ENTREE)]
    sans = [tele(p, manteau=False) for p in seuil]
    avec = [tele(p) for p in seuil]
    ombre = [p[0] for p, v in zip(seuil, avec) if v == 0]
    print(f"  seuil sans portemanteau : éclairé sur {sum(v > 0 for v in sans)}/{len(sans)} points, "
          f"{min(sans):.3f} à {max(sans):.3f}")
    print(f"  ombre du portemanteau sur le seuil : {len(ombre) * 0.01:.2f} m, de x {min(ombre, default=0):.2f} "
          f"à {max(ombre, default=0):.2f}")
    print(f"  pouf laissé devant la porte : {sum(tele(p, pouf=True, manteau=False) > 0 for p in seuil)} "
          f"point(s) éclairé(s) sur le seuil")
    print("  chaînes, sur le seuil :", {c: round(tele(seuil[45], c, manteau=False), 3) for c in ENERGIE})
    print("  longueur de l'ombre, du portemanteau au seuil :",
          round(math.dist(MANTEAU[:2], (sum(PORTE_ENTREE) / 2, FACADE)), 2), "m")
    haut = (POUF[0], POUF[1], POUF[3])
    print("  sur le pouf (on retombe en flaque à 0,1) :", {c: round(tele(haut, c), 3) for c in ENERGIE})
    print("  au pied de la porte, derrière le pouf, neige :", tele((-0.2, 4.6, 0.0), pouf=True))
    print("== Terrasse → baie → pouf (circuit de l'entrée)")
    t = (haut[1] - FACADE) / (haut[1] - TERRASSE[1])
    xb = haut[0] + (TERRASSE[0] - haut[0]) * t
    zb = haut[2] + (TERRASSE[2] - haut[2]) * t
    print(f"  le rayon passe la façade en x {xb:.2f}, z {zb:.2f} (baie : {BAIE}, z 0,45 à 2,25)")
    f = niveau(TERRASSE, haut, 1.0, 8.0, 1.0)
    print(f"  0,1 sur le pouf (brûle) demande une énergie de {BRULE / f:.2f} ; la lanterne en a 1,8")
    print("== Frigo → tabouret → porte de la cave")
    cave = [(6.45, y, 0.0) for y in pas(*PORTE_CAVE, 61)]
    for angle in (35, 110):
        v = [frigo(p, angle, None) for p in cave]
        print(f"  porte du frigo à {angle}° : porte de la cave éclairée sur {sum(x > 0 for x in v)}/61, {min(v):.3f} à {max(v):.3f}")
    o = [p[1] for p in cave if frigo(p, 110) == 0]
    print(f"  ombre du tabouret sur la porte de la cave : {len(o) * 0.01:.2f} m "
          f"(y {min(o, default=0):.2f} à {max(o, default=0):.2f})")
    o = [p[1] for p in cave if frigo(p, 110, TABOURET_DEPART) == 0]
    print(f"  tabouret à sa place de départ : {len(o) * 0.01:.2f} m d'ombre sur la porte")
    print("  derrière le battant ouvert (9.95, 4.75) :", frigo((9.95, 4.75, 0), 110),
          "| entrouvert :", frigo((9.95, 4.75, 0), 35))
    print("  sol devant le tabouret, côté frigo :", round(frigo((9.4, 4.15, 0), 110), 3))


# --- Le dessin ---------------------------------------------------------------
E = 62                                    # pixels par mètre
C = {"fond": "#101318", "mur": "#c9d1de", "sol": "#191e26", "meuble": "#39424f", "texte": "#e6e8ec",
     "doux": "#9aa3b2", "chaud": "#f2b45a", "tele": "#a9c4ff", "eau": "#5fb0e6", "ombre": "#05060a", "ok": "#7fd1a0"}


def dessiner(chemin):
    ox, oy = 7.0 * E + 40, FACADE * E + 150
    X = lambda x: ox + x * E
    Y = lambda y: oy - y * E
    o = []

    def poly(pts, fond, op=1.0, extra=""):
        o.append(f'<polygon points="{" ".join(f"{X(a):.1f},{Y(b):.1f}" for a, b in pts)}" fill="{fond}" '
                 f'fill-opacity="{op}" {extra}/>')

    def rect(x0, x1, y0, y1, fond=C["meuble"], extra=""):
        o.append(f'<rect x="{X(x0):.1f}" y="{Y(y1):.1f}" width="{(x1 - x0) * E:.1f}" height="{(y1 - y0) * E:.1f}" '
                 f'fill="{fond}" {extra}/>')

    def trait(pts, coul, ep=2.0, extra=""):
        o.append(f'<polyline points="{" ".join(f"{X(a):.1f},{Y(b):.1f}" for a, b in pts)}" fill="none" '
                 f'stroke="{coul}" stroke-width="{ep}" {extra}/>')

    def mot(x, y, t, taille=13, coul=C["texte"], ancre="middle", gras=False):
        o.append(f'<text x="{X(x):.1f}" y="{Y(y):.1f}" fill="{coul}" font-size="{taille}" text-anchor="{ancre}"'
                 f'{" font-weight=\"700\"" if gras else ""}>{t}</text>')

    def secteur(source, a, b, loin):
        """Du point source, le secteur qui passe entre a et b, jusqu'à `loin` m."""
        pts = []
        for q in (a, b):
            d = math.hypot(q[0] - source[0], q[1] - source[1])
            pts.append((source[0] + (q[0] - source[0]) * loin / d, source[1] + (q[1] - source[1]) * loin / d))
        return [a, pts[0], pts[1], b]

    for nom, zone in (("s", SALON), ("h", HALL), ("c", CUISINE)):
        x0, x1, y0, y1 = zone
        o.append(f'<clipPath id="{nom}"><rect x="{X(x0):.1f}" y="{Y(y1):.1f}" width="{(x1 - x0) * E:.1f}" '
                 f'height="{(y1 - y0) * E:.1f}"/></clipPath>')
        rect(x0, x1, y0, y1, C["sol"])
    # La télé : dans le salon, puis par la porte ouverte ; l'ombre du portemanteau.
    s = TELE[:2]
    o.append('<g clip-path="url(#s)">')
    poly([s, (0, PORTE_SALON[0]), (0, PORTE_SALON[1])], C["tele"], 0.30)
    o.append('</g><g clip-path="url(#h)">')
    poly(secteur(s, (0, PORTE_SALON[0]), (0, PORTE_SALON[1]), 14), C["tele"], 0.30)
    x, y, r, _h = MANTEAU
    n = math.hypot(x - s[0], y - s[1])
    px, py = -(y - s[1]) / n * r, (x - s[0]) / n * r
    poly(secteur(s, (x + px, y + py), (x - px, y - py), 14), C["ombre"], 0.85)
    o.append("</g>")
    # Le frigo ouvert ; l'ombre du tabouret.
    f = LAMPE_FRIGO[:2]
    o.append('<g clip-path="url(#c)">')
    poly(secteur(f, bout_battant(110), (CHARNIERE[0], FRIGO[2]), 12) + [f], C["chaud"], 0.28)
    x, y, r, _h = TABOURET
    n = math.hypot(x - f[0], y - f[1])
    px, py = -(y - f[1]) / n * r, (x - f[0]) / n * r
    poly(secteur(f, (x + px, y + py), (x - px, y - py), 12), C["ombre"], 0.85)
    o.append("</g>")
    # Meubles.
    rect(*CANAPE[:4]); mot(-3.42, 2.05, "canapé", 12)
    rect(-6.98, -6.5, 1.5, 3.1); mot(-6.74, 1.2, "télé", 12, C["tele"])
    rect(POUF[0] - .25, POUF[0] + .25, 3.45, 3.95); mot(-0.62, 3.2, "pouf (poussé)", 12)
    x0, x1, y0, y1 = ESCALIER
    rect(x0, x1, y0, y1, "#242b36")
    for k in range(15):
        yy = y0 + (y1 - y0) * k / 14
        trait([(x0, yy), (x1, yy)], "#4a5566", 1)
    mot(6.6, 1.35, "escalier, monte ↑", 12, ancre="start")
    rect(*CAGE_CAVE, "#2c2418"); mot(5.9, 5.52, "palier", 11); mot(5.9, 5.3, "de la cave", 11)
    o.append(f'<circle cx="{X(MANTEAU[0])}" cy="{Y(MANTEAU[1])}" r="{MANTEAU[2] * E}" fill="{C["meuble"]}" stroke="{C["texte"]}"/>')
    mot(1.85, 4.62, "portemanteau", 12)
    rect(*PLAN_TRAVAIL); rect(*EVIER, "#1a2836", f'stroke="{C["eau"]}"'); mot(8.85, 5.6, "évier", 11, C["eau"])
    rect(*FRIGO, "#cfd8e3"); mot(10.68, 3.65, "frigo", 11, "#101318")
    trait([CHARNIERE, bout_battant(110)], "#cfd8e3", 5)
    o.append(f'<circle cx="{X(TABOURET[0])}" cy="{Y(TABOURET[1])}" r="{TABOURET[2] * E}" fill="{C["meuble"]}" stroke="{C["texte"]}"/>')
    o.append(f'<circle cx="{X(TABOURET_DEPART[0])}" cy="{Y(TABOURET_DEPART[1])}" r="{TABOURET[2] * E}" fill="none" stroke="{C["texte"]}" stroke-dasharray="3 3"/>')
    trait([(TABOURET_DEPART[0], 5.0), (TABOURET[0], 4.62)], C["texte"], 1.5, 'marker-end="url(#fl)"')
    mot(9.0, 4.0, "tabouret", 12)
    rect(9.55, 10.2, 4.35, 5.2, C["ombre"], f'rx="8" fill-opacity="0.9" stroke="{C["doux"]}" stroke-dasharray="3 3"')
    mot(9.87, 4.78, "noir", 11, C["doux"]); mot(9.87, 4.57, "total", 11, C["doux"])
    # Murs, puis ouvertures.
    for x0, x1, y0, y1 in (SALON, HALL, CUISINE):
        rect(x0, x1, y0, y1, "none", f'stroke="{C["mur"]}" stroke-width="5"')
    trait([(5.4, 5.15), (5.4, 6)], C["mur"], 4); trait([(5.4, 5.15), (6.4, 5.15)], C["mur"], 4)
    trait([(BAIE[0], FACADE), (BAIE[1], FACADE)], C["tele"], 5)
    trait([(0, PORTE_SALON[0]), (0, PORTE_SALON[1])], C["sol"], 7)
    trait([(0, PORTE_SALON[1]), (0.12, 5.78)], C["ok"], 5)
    trait([(PORTE_ENTREE[0], FACADE), (PORTE_ENTREE[1], FACADE)], C["chaud"], 9)
    for x in (5.4, 6.4):
        trait([(x, PORTE_CAVE[0]), (x, PORTE_CAVE[1])], C["ok"], 7)
    # Le câble et l'eau.
    trait([(4.85, 5.88), (5.32, 5.88), (5.5, 5.8)], C["chaud"], 2.5, 'stroke-dasharray="2 4"')
    trait([(6.2, 4.95), (6.2, 0.75), (5.2, 0.75), (5.14, 5.45), (5.55, 5.5)], C["eau"], 3)
    # Lampes du dehors.
    for (x, y), t, a, dx in (((4.05, 7.1), "lampe du perron", "start", 0.22), (TERRASSE[:2], "lampe de la terrasse", "start", 0.22)):
        o.append(f'<circle cx="{X(x)}" cy="{Y(y)}" r="8" fill="{C["chaud"]}"/>')
        mot(x + dx, y - 0.07, t, 12, C["chaud"], a)
    # Noms.
    mot(-5.2, 5.4, "SALON", 18, gras=True); mot(1.6, 1.0, "HALL", 18, gras=True); mot(8.7, 2.35, "CUISINE", 18, gras=True)
    mot(4.05, 6.22, "porte d'entrée", 13, C["chaud"], gras=True)
    mot(-1.95, 6.2, "baie", 12, C["tele"]); mot(3.5, 7.75, "↑ jardin, forêt", 13, C["doux"])
    mot(4.95, 4.95, "porte de la cave", 12, C["ok"], "end")
    mot(5.05, 1.75, "filet d'eau", 12, C["eau"], "end")
    mot(4.55, 5.5, "câble", 11, C["chaud"], "end")

    # L'étage et la cave, en petit, à la même échelle réduite.
    def vignette(gx, titre, pieces, sous):
        e2, gy = 30, oy + 60
        o.append(f'<text x="{gx}" y="{gy}" fill="{C["texte"]}" font-size="16" font-weight="700">{titre}</text>')
        for x0, x1, y0, y1, nom, coul in pieces:
            o.append(f'<rect x="{gx + x0 * e2:.0f}" y="{gy + 18 + (6 - y1) * e2:.0f}" width="{(x1 - x0) * e2:.0f}" '
                     f'height="{(y1 - y0) * e2:.0f}" fill="{coul}" stroke="{C["mur"]}" stroke-width="2"/>')
            for i, l in enumerate(nom.split("|")):
                o.append(f'<text x="{gx + (x0 + x1) / 2 * e2:.0f}" y="{gy + 23 + (6 - (y0 + y1) / 2) * e2 + i * 14 - 7 * nom.count("|"):.0f}" '
                         f'fill="{C["texte"]}" font-size="12" text-anchor="middle">{l}</text>')
        for i, l in enumerate(sous):
            o.append(f'<text x="{gx}" y="{gy + 222 + i * 17}" fill="{C["doux"]}" font-size="12">{l}</text>')
    vignette(40, "Étage", [(0, 6.4, 4.8, 6, "palier, en balcon sur le hall", C["sol"]), (5.4, 6.4, 1, 4.8, "esc.", "#242b36"),
                           (6.4, 10.5, 2.8, 6, "salle de bain|(sur la cuisine)", "#16283a"), (10.5, 11.7, 4.1, 5.2, "lav.", "#16283a"),
                           (0, 5.4, 0.9, 4.8, "vide du hall", C["fond"])],
             ["La fuite part du siphon du lavabo, sort sous la porte", "de la salle de bain et descend l'escalier.", "La chambre donne sur le palier."])
    vignette(480, "Cave", [(0, 1, 2, 5.15, "esc.", "#242b36"), (0, 1, 5.15, 6, "palier", "#2c2418"),
                           (1, 5, 2, 6, "cave|(sous la cuisine)", C["sol"]), (4.2, 5, 5.2, 6, "tabl.", "#4a3a1a")],
             ["Son palier a deux portes : à gauche le hall (verrou),", "à droite la cuisine (jour trop fin).", "La tirette de l'ampoule reste en haut de l'escalier."])
    gx, gy = 800, oy + 60
    o.append(f'<text x="{gx}" y="{gy}" fill="{C["texte"]}" font-size="16" font-weight="700">Légende</text>')
    for i, (coul, t) in enumerate(((C["tele"], "lumière de la télé, porte du salon ouverte"), (C["chaud"], "lumière du frigo ouvert, lampes, câble"),
                                   (C["ombre"], "ombre où l'on s'étire"), (C["eau"], "filet d'eau"), (C["ok"], "portes qu'on ouvre ou qu'on franchit"))):
        o.append(f'<rect x="{gx}" y="{gy + 18 + i * 28}" width="22" height="16" fill="{coul}" stroke="{C["doux"]}"/>'
                 f'<text x="{gx + 32}" y="{gy + 31 + i * 28}" fill="{C["texte"]}" font-size="13">{t}</text>')
    w, h = int(18 * E + 80), int(oy + 60 + 285)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" font-family="Segoe UI, system-ui, sans-serif">'
           f'<defs><marker id="fl" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto">'
           f'<path d="M0,0 L10,5 L0,10 z" fill="{C["texte"]}"/></marker></defs>'
           f'<rect width="{w}" height="{h}" fill="{C["fond"]}"/>'
           f'<text x="40" y="38" fill="{C["texte"]}" font-size="20" font-weight="700">Rez-de-chaussée</text>' + "\n".join(o) + "</svg>")
    with open(chemin, "w", encoding="utf-8") as fic:
        fic.write(svg)
    print("dessin :", chemin, w, h)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    mesures()
    dessiner(os.path.join(RACINE, "docs", "carte_maison.svg"))
