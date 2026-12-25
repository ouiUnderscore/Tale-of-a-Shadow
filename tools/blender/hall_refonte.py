"""Construit le hall refait (refonte du 23/12, docs/refonte_maison.md) dans
Shadow_Hall_Refonte.blend. Ensuite : export_piece.py (nom déduit du fichier).

    blender -b --factory-startup --python tools/blender/hall_refonte.py

L'ancien hall (hall.py) reste en place tant que la maison n'est pas toute
refaite ; on en reprend l'escalier, le palier, la lune, les photos.

Repère : celui de la carte de la maison (tools/plans/carte_maison.py), sans
décalage. Le mur du salon (x = 0 à 0,1) et sa porte viennent du salon refait ;
le hall commence à x = 0,1.

    façade :   banc   PORTEMANTEAU   PORTE D'ENTRÉE   bottes
    ┌──────────────────────────────────────────────┬────────┐
    │ ░░░░░░░░░░░░ palier, à 2,8 m ░░░░░░░░░░░░░░░ PORTE    │ dessous :
    PORTE                                          │ (cave) │ la cave
    (salon)                                        ├────────┤
    │ console, miroir          tapis          eau ▒│ESCALIER│
    │ horloge                                     ▒│        │
    │                                             ▒▒ (bas)  │
    └───────────────────────────────────────────────────────┘

La télé du salon rase le sol : de tout le portemanteau, seuls les 20 premiers
centimètres font l'ombre qui va jusqu'à l'entrée. D'où son pied, un
porte-parapluies rond de 22 cm de rayon : ne pas l'affiner.

Ce qu'on y joue : scripts/prototypes/salon_refonte.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or ""
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()


def _lib(nom):
    d = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", nom)}
    exec(open(d["__file__"], encoding="utf-8").read(), d)
    return d


S = _lib("hall.py")
coussin = _lib("salon.py")["coussin"]
tore = _lib("cave.py")["tore"]
boite, cylindre, ellipsoide, orienter = S["boite"], S["cylindre"], S["ellipsoide"], S["orienter"]
objet, cube, mur_perce, mat = S["objet"], S["cube"], S["mur_perce"], S["mat"]
revolution, _lumiere = S["revolution"], S["_lumiere"]
SORTIE = os.path.join(os.path.dirname(S["SORTIE"]), "Shadow_Hall_Refonte.blend")

L, P, H, EP = S["LARGEUR"], S["PROFONDEUR"], S["HAUTEUR"], S["EP"]
Z_PALIER, Y_PALIER, Y_ESC = S["Z_PALIER"], S["Y_PALIER"], S["Y_ESC"]
MARCHES, MARCHE_H, MARCHE_L = S["MARCHES"], S["MARCHE_H"], S["MARCHE_L"]
X0 = 0.108                                  # le mur du salon, plus l'enduit du hall
XE = S["ESC_X"][0]                          # flanc de l'escalier
H_SALON = 2.6
PORTE_SALON = (4.2, 5.0, 2.05)
PORTE_CAVE = (5.3, 5.9, 1.95)
JOUR = 0.015                                # trop fin pour la flaque (6 cm)
Y_TREMIE = 2.0                              # l'escalier de la cave commence là
MANTEAU = (2.2, 5.36, 0.22, 0.3)            # x, y, rayon et hauteur du pied
PERRON = V((4.05, 6.95, 2.3))
H_LAMBRIS = 0.95
Z_VERROU = 0.88
S["PORTE_ENTREE"] = PORTE_ENTREE = (3.6, 4.5, 2.05)
S["JOUR_PORTE"] = JOUR
S["VITRE_ENTREE"] = (1.2, 1.9)
# Au-dessus de la porte d'entrée ; la lune descend plus haut dans l'escalier.
S["FENETRE_PALIER"] = (3.35, 4.75, 3.3, 5.0)


def materiaux():
    M = S["materiaux"]()
    M["lambris"] = mat("M_Lambris", (0.3, 0.36, 0.33), 0.6)
    M["bordure"] = mat("M_Bordure_Tapis", (0.5, 0.4, 0.22), 0.95)
    M["cuivre"] = mat("M_Cuivre_Hall", (0.62, 0.32, 0.18), 0.42, 0.6)
    M["rouge"] = mat("M_Vanne_Rouge", (0.62, 0.03, 0.02), 0.35)
    M["eau"] = mat("M_Eau", (0.1, 0.13, 0.16), 0.08)
    M["cadran"] = mat("M_Cadran", (0.75, 0.72, 0.62), 0.5)
    M["cartable"] = mat("M_Cartable", (0.42, 0.1, 0.07), 0.6)
    M["parapluie"] = mat("M_Parapluie", (0.3, 0.05, 0.07), 0.7)
    M["botte_enfant"] = mat("M_Botte_Enfant", (0.62, 0.45, 0.08), 0.45)
    # À la télé, l'ancien bleu marine virait au bleu ciel.
    M["manteau_marine"] = mat("M_Caban_Fonce", (0.022, 0.03, 0.055), 0.95)
    M["osier"] = mat("M_Porte_Parapluies", (0.07, 0.09, 0.12), 0.45, 0.2)
    return M


def decaler(debut, dx):
    """Pousse contre l'enduit du mur gauche les objets dont le nom commence ainsi."""
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name.startswith(debut):
            o.data.transform(Matrix.Translation((dx, 0, 0)))


def gros_oeuvre(M):
    mur = M["mur"]
    # Le sol, ouvert au-dessus de l'escalier de la cave (cave_refonte.py).
    bm = bmesh.new()
    for xa, xb, ya, yb in ((EP, XE + 0.05, -EP, P + EP), (XE + 0.05, L, -EP, Y_TREMIE), (L, L + EP, -EP, P + EP)):
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, -0.025)), (xb - xa, yb - ya, 0.05))
    objet("SET_Sol", bm, [M["M_Sol_Parquet"]])
    # Le mur du salon s'arrête à 2,60 m et à y = 0,9 : on le complète.
    cube("SET_Mur_Gauche_Haut", 0.0, EP, -EP, P + EP, H_SALON, H, mur)
    cube("SET_Mur_Gauche_Bout", 0.0, EP, -EP, 0.9, -0.05, H_SALON, mur)
    a, b, h = PORTE_SALON
    mur_perce("SET_Mur_Gauche", ("x", EP, X0), -EP, P, -0.05, H, [(a, b, -0.05, h)], mur)
    c0, c1 = S["PORTE_BAIN"]
    zm = Z_PALIER - S["EP_PALIER"]
    a, b, h = PORTE_CAVE                                # en face : la cuisine
    mur_perce("SET_Mur_Droit_Bas", ("x", L, L + EP), -EP, P + EP, -0.05, zm, [(a, b, -0.05, h)], mur)
    mur_perce("SET_Mur_Droit", ("x", L, L + EP), -EP, P + EP, zm, H, [(c0, c1, Z_PALIER - 0.05, Z_PALIER + 2.02)], mur)
    x0, x1, he = PORTE_ENTREE
    mur_perce("SET_Mur_Fond", ("y", P, P + EP), 0.0, L + EP, -0.05, H,
              [(x0, x1, -0.05, he), S["FENETRE_PALIER"]], mur)
    # Le parement dehors : la lune perçait aux joints du mur, en points blancs.
    for nom, xa, xb in (("G", 0.0, x0 - 0.06), ("D", x1 + 0.06, L + EP)):
        cube(f"SET_Parement_{nom}", xa, xb, P + EP, P + EP + 0.06, -0.05, 2.6, mur)
    cube("SET_Mur_Camera_Fantome", 0.0, L + EP, -EP, 0.0, -0.05, H, mur, fantome=1)
    cube("SET_Plafond", 0.0, L + EP, -EP, P + EP, H, H + 0.1, mur, fantome=1)
    zb = Z_PALIER - S["EP_PALIER"]
    cube("SET_Palier", X0, L, Y_PALIER, P, zb, Z_PALIER, M["M_Sol_Parquet"])
    cube("SET_Palier_Rive", X0, XE, Y_PALIER - 0.02, Y_PALIER, zb - 0.02, Z_PALIER, M["M_Plinthe"], sans_collision=1)
    # La cage de la cave, sous le palier du haut et sous l'escalier.
    a, b, h = PORTE_CAVE
    mur_perce("SET_Mur_Cave", ("x", XE, XE + 0.05), Y_PALIER, P, -0.05, zb, [(a, b, -0.05, h)], mur)
    bm = bmesh.new()
    haut = lambda y: (y - Y_ESC) * MARCHE_H / MARCHE_L
    f = bm.faces.new([bm.verts.new((XE, y, z)) for y, z in
                      ((1.6, 0.0), (1.6, haut(1.6)), (Y_PALIER, haut(Y_PALIER)), (Y_PALIER, 0.0))])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(0.05, 0, 0))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    objet("SET_Cage_Flanc", bm, [mur])
    bm = bmesh.new()                                    # plinthes de l'étage
    for (xa, xb, ya, yb) in [(X0, L, P - 0.015, P), (X0, X0 + 0.015, Y_PALIER, P),
                             (L - 0.015, L, Y_PALIER, c0), (L - 0.015, L, c1, P)]:
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, Z_PALIER + 0.05)), (xb - xa, yb - ya, 0.1))
    objet("SET_Plinthes", bm, [M["M_Plinthe"]], sans_collision=1)


def lambris(M):
    """Un soubassement de bois peint sur les murs du bas : panneau, plinthe,
    cimaise, montants. Assez mince pour ne rien changer au jeu."""
    pan, rel = bmesh.new(), bmesh.new()

    def mur(axe, fixe, sens, a, b):
        def pose(bm, u0, u1, z0, z1, e):
            c, t = (u0 + u1) / 2, u1 - u0
            z, hz = (z0 + z1) / 2, z1 - z0
            if axe == "x":
                boite(bm, V((fixe + sens * e / 2, c, z)), (e, t, hz))
            else:
                boite(bm, V((c, fixe + sens * e / 2, z)), (t, e, hz))
        pose(pan, a, b, 0.0, H_LAMBRIS, 0.006)
        pose(rel, a, b, 0.0, 0.12, 0.016)
        pose(rel, a, b, H_LAMBRIS - 0.07, H_LAMBRIS, 0.014)
        pose(rel, a, b, H_LAMBRIS, H_LAMBRIS + 0.022, 0.026)
        n = max(1, round((b - a) / 0.5))
        for k in range(n + 1):
            u = a + 0.03 + (b - a - 0.06) * k / n
            pose(rel, u - 0.03, u + 0.03, 0.12, H_LAMBRIS - 0.07, 0.013)

    x0, x1, _h = PORTE_ENTREE
    mur("x", X0, 1, 0.0, PORTE_SALON[0] - 0.06)
    mur("x", X0, 1, PORTE_SALON[1] + 0.06, P)
    mur("y", P, -1, X0, x0 - 0.07)
    mur("y", P, -1, x1 + 0.07, XE)
    mur("x", XE, -1, Y_PALIER, PORTE_CAVE[0] - 0.05)
    objet("SET_Lambris", pan, [M["lambris"]], sans_collision=1, sans_ombre=1)
    objet("SET_Lambris_Relief", rel, [M["lambris"]], sans_collision=1, sans_ombre=1)


def moulures(bm, axe, plan, cadres, e=0.022, r=0.012):
    """Un filet autour de chaque panneau (u0, u1, z0, z1) d'une porte."""
    for (u0, u1, z0, z1) in cadres:
        for (ua, ub, za, zb) in [(u0, u1, z0, z0 + e), (u0, u1, z1 - e, z1), (u0, u0 + e, z0, z1), (u1 - e, u1, z0, z1)]:
            c, t = (ua + ub) / 2, ub - ua
            boite(bm, V((plan, c, (za + zb) / 2)) if axe == "x" else V((c, plan, (za + zb) / 2)),
                  (r, t, zb - za) if axe == "x" else (t, r, zb - za))


def battues(nom, axe, plan, a, b, h, M):
    """Derrière le battant, le tasseau où il bute : sans lui, la lumière passe
    tout autour de la porte. Rien en bas : c'est le jour."""
    bm = bmesh.new()
    for (ua, ub, za, zb) in [(a - 0.03, a + 0.035, 0, h + 0.03), (b - 0.035, b + 0.03, 0, h + 0.03), (a - 0.03, b + 0.03, h - 0.035, h + 0.03)]:
        c, t, z, hz = (ua + ub) / 2, ub - ua, (za + zb) / 2, zb - za
        boite(bm, V((plan, c, z)) if axe == "x" else V((c, plan, z)), (0.03, t, hz) if axe == "x" else (t, 0.03, hz))
    objet(f"SET_Battue_{nom}", bm, [M["M_Plinthe"]])


def porte_entree(M):
    S["porte_entree"](M)
    x0, x1, h = PORTE_ENTREE
    y = P + 0.03
    bm = bmesh.new()
    xm = (x0 + x1) / 2
    moulures(bm, "y", y, [(x0 + 0.12, xm - 0.03, 0.16, 0.78), (xm + 0.03, x1 - 0.12, 0.16, 0.78)])
    # Les petits bois de la vitre : ils dessinent la lumière du perron au sol.
    z0, z1 = S["VITRE_ENTREE"]
    boite(bm, V((xm, P + 0.05, (z0 + z1) / 2)), (0.022, 0.035, z1 - z0))
    boite(bm, V((xm, P + 0.05, z0 + (z1 - z0) * 0.55)), (x1 - x0 - 0.24, 0.035, 0.022))
    objet("SET_Porte_Entree_Moulures", bm, [M["M_Porte"]], sans_collision=1)
    battues("Entree", "y", P + 0.085, x0, x1, h, M)
    bm = bmesh.new()                                    # la fente du courrier
    boite(bm, V((xm, y - 0.004, 0.98)), (0.26, 0.01, 0.06))
    boite(bm, V((xm, y - 0.011, 0.985)), (0.2, 0.006, 0.026))
    objet("SET_Boite_Lettres", bm, [M["laiton"]], sans_collision=1)
    # Dehors : l'allée, l'auvent (il arrête la lune, qui passerait par la
    # vitre), et la lanterne qui y pend. Sur la terrasse, un toit aussi : sans
    # lui la lune entrerait par la baie, et le salon ne serait jamais noir.
    cube("SET_Auvent", x0 - 0.9, x1 + 0.5, P + EP, P + 2.1, 2.66, 2.74, M["bois_sombre"])
    cube("SET_Toit_Terrasse", -7.6, -0.02, P + EP, P + 3.2, 2.66, 2.74, M["bois_sombre"], fantome=1)
    cube("SET_Allee", x0 - 0.8, x1 + 0.8, P + 1.3, P + 2.2, -0.05, 0.0, M["M_Plinthe"])
    bpy.data.objects.remove(bpy.data.objects["SET_Lampe_Perron"])
    c = PERRON
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.25)), 0.006, 0.006, 0.22, seg=6)
    cylindre(bm, c + V((0, 0, 0.13)), 0.1, 0.03, 0.06, seg=6)
    cylindre(bm, c - V((0, 0, 0.12)), 0.05, 0.07, 0.03, seg=6)
    for k in range(6):
        t = k * math.pi / 3
        cylindre(bm, c + V((0.075 * math.cos(t), 0.075 * math.sin(t), 0)), 0.005, 0.005, 0.22, seg=5)
    objet("SET_Lanterne_Perron", bm, [M["plastique_noir"]], sans_ombre=1, sans_collision=1)


def porte_cave(M):
    """Sous l'escalier, la porte de la cave. Elle s'ouvre vers la cave,
    charnière côté façade ; son verrou est de l'autre côté, trop haut pour
    l'ombre debout : la main y monte par l'ombre d'un poteau (cave_refonte.py)."""
    a, b, h = PORTE_CAVE
    x, e = XE + 0.01, 0.04
    pieces = [cube("OBJ_Porte_Cave", x, x + e, a + 0.003, b - 0.003, JOUR, h - 0.003, M["M_Porte"], collection="OBJ")]
    bm = bmesh.new()
    for plan in (x, x + e):
        moulures(bm, "x", plan, [(a + 0.09, b - 0.09, 0.5, 0.92), (a + 0.09, b - 0.09, 1.06, h - 0.12)])
    pieces.append(objet("OBJ_Porte_Cave_Moulures", bm, [M["M_Porte"]], collection="OBJ", sans_collision=1))
    bm = bmesh.new()
    for sens, plan in ((-1, x), (1, x + e)):
        cylindre(bm, V((plan + sens * 0.02, a + 0.07, 0.99)), 0.01, 0.01, 0.05, rot=orienter(V((1, 0, 0))), seg=10)
        ellipsoide(bm, V((plan + sens * 0.05, a + 0.07, 0.99)), (0.022, 0.026, 0.026), seg=14, anneaux=8)
        boite(bm, V((plan + sens * 0.003, a + 0.07, 0.96)), (0.006, 0.04, 0.16))
    pieces.append(objet("OBJ_Porte_Cave_Poignee", bm, [M["laiton"]], collection="OBJ", lisse=True, sans_collision=1))
    # Le verrou, côté cave : une targette de fer sur une plaque claire (on la voit dans le noir), sa gâche sur le chambranle.
    z, xv = Z_VERROU, x + e
    bm = bmesh.new()
    boite(bm, V((xv + 0.004, a + 0.12, z)), (0.008, 0.2, 0.07))
    for dy in (0.05, 0.12, 0.19):
        boite(bm, V((xv + 0.016, a + dy, z)), (0.024, 0.018, 0.045))
    pieces.append(objet("OBJ_Verrou_Platine", bm, [M["cadran"]], collection="OBJ", sans_collision=1))
    bm = bmesh.new()
    cylindre(bm, V((xv + 0.02, a + 0.09, z)), 0.011, 0.011, 0.24, rot=orienter(V((0, 1, 0))), seg=12)
    cylindre(bm, V((xv + 0.042, a + 0.155, z)), 0.008, 0.008, 0.045, rot=orienter(V((1, 0, 0))), seg=10)
    ellipsoide(bm, V((xv + 0.066, a + 0.155, z)), (0.014, 0.014, 0.014), seg=12, anneaux=8)
    pieces.append(objet("OBJ_Verrou", bm, [M["metal"]], collection="OBJ", lisse=True, sans_collision=1))
    for o in pieces:                                    # l'origine sur la charnière
        o.data.transform(Matrix.Translation((-(x + e), -b, 0)))
        o.location = (x + e, b, 0)
    # Le chambranle déborde de 2 cm sur l'ouverture : la porte bute dessus,
    # et la lumière ne passe pas autour.
    for nom, plan in (("Hall", XE - 0.004), ("Hall_Dedans", XE + 0.053)):
        d = 0.02 if nom == "Hall" else 0.0
        bm = bmesh.new()
        for ya, yb, za, zb in ((a - 0.05, a + d, 0, h + 0.05), (b - d, b + 0.05, 0, h + 0.05), (a - 0.05, b + 0.05, h - d, h + 0.05)):
            boite(bm, V((plan, (ya + yb) / 2, (za + zb) / 2)), (0.026 if d else 0.012, yb - ya, zb - za))
        objet("SET_Chambranle_Cave" if d else "SET_Chambranle_Cave_Dedans", bm, [M["M_Plinthe"]], **({} if d else {"sans_collision": 1}))
    bm = bmesh.new()
    boite(bm, V((XE + 0.066, a - 0.02, z)), (0.032, 0.035, 0.06))
    objet("SET_Gache", bm, [M["plastique_noir"]], sans_collision=1)


def porte_cuisine(M):
    """En face, la porte de la cuisine, vue de la cave : le même jour trop
    fin. On arrive par là, étiré ; on ne l'ouvre pas."""
    a, b, h = PORTE_CAVE
    x, e = L + 0.03, 0.04
    cube("OBJ_Porte_Cuisine", x, x + e, a, b, JOUR, h, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    moulures(bm, "x", x, [(a + 0.09, b - 0.09, 0.16, 0.86), (a + 0.09, b - 0.09, 1.06, h - 0.12)])
    objet("SET_Porte_Cuisine_Moulures", bm, [M["M_Porte"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((x - 0.02, a + 0.07, 0.99)), 0.01, 0.01, 0.05, rot=orienter(V((1, 0, 0))), seg=10)
    ellipsoide(bm, V((x - 0.05, a + 0.07, 0.99)), (0.022, 0.026, 0.026), seg=14, anneaux=8)
    objet("SET_Porte_Cuisine_Poignee", bm, [M["laiton"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    for ya, yb, za, zb in ((a - 0.05, a, 0, h + 0.05), (b, b + 0.05, 0, h + 0.05), (a - 0.05, b + 0.05, h, h + 0.05)):
        boite(bm, V((L - 0.008, (ya + yb) / 2, (za + zb) / 2)), (0.03, yb - ya, zb - za))
    objet("SET_Porte_Cuisine_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    battues("Cuisine", "x", L + 0.085, a, b, h, M)


def escalier(M):
    """Quatorze marches, creuses dessous (l'escalier de la cave), leur tapis, la rampe,
    et le flanc habillé du même bois peint que les murs."""
    x0, x1 = S["ESC_X"]
    xm = (x0 + x1) / 2
    bm, nez, tapis = bmesh.new(), bmesh.new(), bmesh.new()
    for i in range(MARCHES):
        y0, haut = Y_ESC + MARCHE_L * i, MARCHE_H * (i + 1)
        bas = haut - 0.26 if y0 > Y_TREMIE - 0.3 else 0.0
        boite(bm, V((xm, y0 + MARCHE_L / 2, (haut + bas) / 2)), (x1 - x0, MARCHE_L, haut - bas))
        # Sans collision, nez et tapis : une marche passerait à plus de 20,4 cm,
        # le saut de la flaque.
        boite(nez, V((xm, y0 - 0.012, haut - 0.012)), (x1 - x0, 0.025, 0.024))
        boite(tapis, V((xm - 0.06, y0 + MARCHE_L / 2, haut + 0.004)), (0.62, MARCHE_L, 0.008))
        boite(tapis, V((xm - 0.06, y0 - 0.003, haut - MARCHE_H / 2)), (0.62, 0.006, MARCHE_H - 0.03))
    objet("SET_Escalier", bm, [M["bois_sombre"]])
    objet("SET_Escalier_Nez", nez, [M["bois_sombre"]], sans_collision=1)
    objet("SET_Escalier_Tapis", tapis, [M["M_Tapis"]], sans_collision=1)
    # Le flanc.
    pente = MARCHE_H / MARCHE_L

    def ligne(y):
        return (y - Y_ESC) * pente

    bm = bmesh.new()
    ya = Y_ESC + 0.03
    f = bm.faces.new([bm.verts.new((x0 - 0.008, y, z)) for y, z in
                      ((ya, 0.0), (Y_PALIER, 0.0), (Y_PALIER, ligne(Y_PALIER) - 0.02), (ya, ligne(ya)))])
    bmesh.ops.solidify(bm, geom=[f], thickness=-0.007)
    d = V((0, Y_PALIER - ya, ligne(Y_PALIER) - ligne(ya)))
    m = V((x0 - 0.012, (ya + Y_PALIER) / 2, (ligne(ya) + ligne(Y_PALIER)) / 2 - 0.05))
    boite(bm, m, (0.018, 0.09, d.length), rot=orienter(d, V((1, 0, 0))))
    boite(bm, V((x0 - 0.012, (ya + 0.2 + Y_PALIER) / 2, 0.06)), (0.018, Y_PALIER - ya - 0.2, 0.12))
    for k in range(1, 8):
        y = Y_ESC + 0.5 * k + 0.02
        if y < Y_PALIER - 0.05:
            boite(bm, V((x0 - 0.011, y, (ligne(y) - 0.05) / 2)), (0.015, 0.06, ligne(y) - 0.05))
    objet("SET_Escalier_Flanc", bm, [M["lambris"]], sans_collision=1, sans_ombre=1)
    # La rampe.
    x = x0 + 0.05
    bm = bmesh.new()
    for i in range(MARCHES):
        for k in range(2):
            y, z = Y_ESC + MARCHE_L * (i + 0.25 + 0.5 * k), MARCHE_H * (i + 1)
            cylindre(bm, V((x, y, z + 0.45)), 0.013, 0.013, 0.9, seg=8)
            ellipsoide(bm, V((x, y, z + 0.5)), (0.02, 0.02, 0.05), seg=8, anneaux=6)
    p0, p1 = V((x, Y_ESC, MARCHE_H + 0.92)), V((x, Y_PALIER, Z_PALIER + 0.92))
    cylindre(bm, (p0 + p1) / 2, 0.03, 0.03, (p1 - p0).length, rot=orienter(p1 - p0, V((1, 0, 0))), seg=10)
    objet("SET_Rampe", bm, [M["bois_sombre"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    boite(bm, V((x, Y_ESC - 0.02, 0.55)), (0.11, 0.11, 1.1))
    boite(bm, V((x, Y_ESC - 0.02, 0.08)), (0.17, 0.17, 0.16))
    boite(bm, V((x, Y_ESC - 0.02, 1.09)), (0.135, 0.135, 0.03))
    ellipsoide(bm, V((x, Y_ESC - 0.02, 1.16)), (0.065, 0.065, 0.065), seg=20, anneaux=12)
    boite(bm, V((x, Y_PALIER, Z_PALIER + 0.5)), (0.09, 0.09, 1.0))
    objet("SET_Pilier_Escalier", bm, [M["bois_sombre"]])


def portemanteau(M):
    x, y, r, h = MANTEAU
    bm = bmesh.new()                                    # le pied, plein pour la lumière
    revolution(bm, [(V((x, y, z)), q, q) for z, q in
                    ((0.0, r - 0.012), (0.012, r), (h - 0.02, r), (h, r - 0.006), (h, r - 0.025), (h - 0.05, r - 0.03))], seg=36)
    objet("OBJ_Portemanteau_Pied", bm, [M["osier"]], collection="OBJ", lisse=True)
    bm = bmesh.new()
    for z in (0.045, h - 0.045):
        for k in range(40):
            t = 2 * math.pi * (k + 0.5) / 40
            boite(bm, V((x + (r + 0.001) * math.cos(t), y + (r + 0.001) * math.sin(t), z)),
                  (0.007, 2 * math.pi * r / 39, 0.014), rot=Matrix.Rotation(t, 4, "Z"))
    objet("SET_Portemanteau_Cercles", bm, [M["laiton"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    cylindre(bm, V((x, y, 1.02)), 0.026, 0.022, 1.6, seg=14)
    for z in (0.42, 1.2, 1.62):
        ellipsoide(bm, V((x, y, z)), (0.036, 0.036, 0.024), seg=14, anneaux=8)
    ellipsoide(bm, V((x, y, 1.84)), (0.038, 0.038, 0.038), seg=14, anneaux=8)
    for k in range(6):
        t = k * math.pi / 3 + 0.2
        d = V((math.cos(t), math.sin(t), 0.0))
        cylindre(bm, V((x, y, 1.7)) + d * 0.08, 0.009, 0.009, 0.17, rot=orienter(d + V((0, 0, 0.6))), seg=8)
        ellipsoide(bm, V((x, y, 1.75)) + d * 0.155, (0.015, 0.015, 0.015), seg=8, anneaux=6)
    objet("SET_Portemanteau", bm, [M["bois_sombre"]], lisse=True)
    for nom, (cx, cy), m, long, larg in [("Laine", (x - 0.13, y + 0.03), M["manteau"], 0.98, 1.0),
                                         ("Marine", (x + 0.13, y - 0.04), M["manteau_marine"], 0.8, 0.95)]:
        haut = 1.68
        rangs = [(haut, 0.03, 0.03), (haut - 0.03, 0.085, 0.055), (haut - 0.09, 0.155, 0.075), (haut - 0.25, 0.165, 0.085),
                 (haut - 0.45, 0.15, 0.08), (haut - long * 0.7, 0.165, 0.09), (haut - long + 0.03, 0.185, 0.1),
                 (haut - long, 0.175, 0.092)]
        bm = bmesh.new()
        n = 40
        an = []
        for j, (z, rx, ry) in enumerate(rangs):         # des plis, plus creux vers le bas
            pli = 0.09 * max(0, j - 2) / 5
            an.append([bm.verts.new((cx + rx * larg * math.cos(2 * math.pi * k / n) * (1 + pli * math.sin(k * 2 * math.pi / n * 8)),
                                     cy + ry * math.sin(2 * math.pi * k / n) * (1 + pli * math.sin(k * 2 * math.pi / n * 8)), z))
                       for k in range(n)])
        for p, q in zip(an, an[1:]):
            for k in range(n):
                bm.faces.new([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]])
        bm.faces.new(an[0])
        bm.faces.new(an[-1])
        for sx in (-1, 1):                              # les manches, le col
            manche = [(0.1, 0.06, 0.05, 0.05), (0.125, 0.09, 0.056, 0.06), (0.15, 0.16, 0.052, 0.058), (0.165, 0.35, 0.047, 0.052),
                      (0.17, 0.5, 0.046, 0.05), (0.172, 0.63, 0.05, 0.053), (0.172, 0.645, 0.044, 0.047)]
            revolution(bm, [(V((cx + sx * dx * larg, cy - 0.03 * dz, haut - dz)), rx, ry) for dx, dz, rx, ry in manche], seg=18)
        ellipsoide(bm, V((cx, cy - 0.01, haut - 0.015)), (0.07, 0.055, 0.035), seg=16, anneaux=8)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        objet(f"SET_Manteau_{nom}", bm, [m], lisse=True)
        bm = bmesh.new()                                # la boutonnière et les boutons
        boite(bm, V((cx + 0.02, cy - 0.088, haut - 0.4)), (0.006, 0.02, 0.5))
        for k in range(4):
            cylindre(bm, V((cx - 0.012, cy - 0.094, haut - 0.22 - 0.12 * k)), 0.011, 0.011, 0.01, rot=orienter(V((0, 1, 0))), seg=12)
        objet(f"SET_Manteau_{nom}_Boutons", bm, [M["plastique_noir"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    ellipsoide(bm, V((x, y, 1.87)), (0.15, 0.14, 0.012), seg=28, anneaux=6)
    revolution(bm, [(V((x, y, z)), q, q) for z, q in ((1.87, 0.088), (1.95, 0.082), (1.985, 0.06), (1.99, 0.02))], seg=28)
    objet("SET_Chapeau", bm, [M["feutre"]], lisse=True, sans_collision=1)
    # Deux parapluies dans le pied.
    for nom, dx, dy, pen, m, lg in (("1", 0.12, -0.1, (0.1, -0.12), "parapluie", 0.62), ("2", -0.11, -0.12, (-0.12, -0.08), "manteau_marine", 0.55)):
        bas, u = V((x + dx * 0.6, y + dy * 0.6, 0.1)), V((pen[0], pen[1], 1.0)).normalized()
        rot = orienter(u)
        bm = bmesh.new()
        cylindre(bm, bas + u * lg * 0.55, 0.018, 0.034, lg * 0.8, rot=rot, seg=10)
        cylindre(bm, bas + u * lg * 1.0, 0.034, 0.012, lg * 0.12, rot=rot, seg=10)
        objet(f"SET_Parapluie_{nom}", bm, [M[m]], sans_collision=1, lisse=True)
        bm = bmesh.new()
        cylindre(bm, bas + u * lg * 1.12, 0.009, 0.009, lg * 0.2, rot=rot, seg=8)
        c = bas + u * lg * 1.22 + V((0.035, 0, 0))
        for k in range(8):
            t0, t1 = math.pi * (1 - k / 7), math.pi * (1 - (k + 1) / 7)
            p, q = c + V((0.035 * math.cos(t0), 0, 0.035 * math.sin(t0))), c + V((0.035 * math.cos(t1), 0, 0.035 * math.sin(t1)))
            cylindre(bm, (p + q) / 2, 0.01, 0.01, (q - p).length * 1.15, rot=orienter(q - p), seg=8)
        objet(f"SET_Parapluie_{nom}_Poignee", bm, [M["bois_sombre"]], sans_collision=1, lisse=True)


def bottes(M):
    """Contre la façade, à droite de la porte : celles d'un parent et celles
    de l'enfant. Hors du chemin de l'ombre."""
    def botte(nom, bx, by, e, m, tourne):
        bm = bmesh.new()
        tige = [(0.07, 0.054, 0.058), (0.2, 0.052, 0.056), (0.31, 0.056, 0.062), (0.34, 0.058, 0.064)]
        revolution(bm, [(V((0, 0, z)), rx, ry) for z, rx, ry in tige], seg=20, fond=False)
        ellipsoide(bm, V((-0.075, 0, 0.05)), (0.085, 0.05, 0.045), seg=20, anneaux=10)
        ellipsoide(bm, V((-0.02, 0, 0.055)), (0.075, 0.053, 0.05), seg=20, anneaux=10)
        boite(bm, V((-0.055, 0, 0.007)), (0.2, 0.095, 0.014), mi=1)
        m4 = Matrix.Translation((bx, by, 0)) @ Matrix.Rotation(math.pi / 2 + tourne, 4, "Z") @ Matrix.Scale(e, 4)
        bmesh.ops.transform(bm, matrix=m4, verts=list(bm.verts))
        objet(nom, bm, [M[m], M["semelle"]], collection="OBJ", lisse=True)
    botte("OBJ_Botte_1", 4.68, 5.88, 1.0, "caoutchouc", 0.06)
    botte("OBJ_Botte_2", 4.83, 5.87, 1.0, "caoutchouc", -0.12)
    botte("OBJ_Botte_Enfant_1", 5.02, 5.9, 0.62, "botte_enfant", 0.2)
    botte("OBJ_Botte_Enfant_2", 5.13, 5.89, 0.62, "botte_enfant", -0.05)


def cable(M):
    """L'interrupteur du perron et son câble : le long de la plinthe, jusque
    sous la porte de la cave. Il dit d'où vient le courant."""
    x = PORTE_ENTREE[1] + 0.2
    bm = bmesh.new()
    boite(bm, V((x, P - 0.012, 1.1)), (0.08, 0.024, 0.08))
    boite(bm, V((x, P - 0.027, 1.105)), (0.03, 0.012, 0.045))
    objet("OBJ_Interrupteur_Perron", bm, [M["plastique"]], collection="OBJ", sans_collision=1)
    r, y, xc = 0.008, P - 0.026, XE - 0.024
    pts = [V((x, y, 1.06)), V((x, y, 0.02)), V((xc, y, 0.02)), V((xc, PORTE_CAVE[1] - 0.04, 0.012)),
           V((XE + 0.08, PORTE_CAVE[1] - 0.06, 0.008))]
    bm = bmesh.new()
    for p, q in zip(pts, pts[1:]):
        cylindre(bm, (p + q) / 2, r, r, (q - p).length, rot=orienter(q - p), seg=8)
        ellipsoide(bm, q, (r, r, r), seg=8, anneaux=6)
    for z in (0.35, 0.7, 1.0):
        boite(bm, V((x, y, z)), (0.026, 0.014, 0.01))
    objet("SET_Cable_Perron", bm, [M["plastique"]], sans_collision=1, sans_ombre=1)


def vanne(M):
    """L'arrivée d'eau de la maison, fermée : un volant rouge entre la porte
    d'entrée et celle de la cave. Son tuyau monte vers l'étage, du côté de la
    salle de bain (essai_porte.gd)."""
    x, y, z, r = 4.95, P - 0.05, 0.62, 0.014
    bm = bmesh.new()
    pts = [V((x, y, 0.0)), V((x, y, 2.5)), V((XE + 0.02, y, 2.5))]
    for p, q in zip(pts, pts[1:]):
        cylindre(bm, (p + q) / 2, r, r, (q - p).length, rot=orienter(q - p), seg=12)
    ellipsoide(bm, pts[1], (0.017, 0.017, 0.017), seg=12, anneaux=8)
    cylindre(bm, V((x, y, z)), 0.026, 0.026, 0.09, seg=14)                      # le corps
    cylindre(bm, V((x, y - 0.03, z)), 0.012, 0.012, 0.07, rot=orienter(V((0, 1, 0))), seg=10)
    for zc in (0.3, 1.2, 1.9):
        cylindre(bm, V((x, y, zc)), 0.019, 0.019, 0.018, seg=12)
        cylindre(bm, V((x, y + 0.025, zc)), 0.006, 0.006, 0.05, rot=orienter(V((0, 1, 0))), seg=8)
    objet("SET_Tuyau_Vanne", bm, [M["cuivre"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    axe = V((0, 1, 0))
    tore(bm, V((0, 0, 0)), 0.07, 0.01, axe)
    for k in range(5):
        a = k * math.tau / 5
        d = V((math.cos(a), 0, math.sin(a)))
        cylindre(bm, d * 0.035, 0.006, 0.006, 0.07, rot=orienter(d), seg=8)
    ellipsoide(bm, V((0, 0, 0)), (0.017, 0.014, 0.017), seg=12, anneaux=8)
    o = objet("OBJ_Vanne", bm, [M["rouge"]], collection="OBJ", lisse=True, sans_collision=1, sans_ombre=1)
    o.location = V((x, y - 0.07, z))                    # l'origine sur l'axe : il tourne


def horloge(M):
    """Une horloge comtoise contre le mur du salon, arrêtée à trois heures."""
    y, w = 1.6, X0
    bm = bmesh.new()

    def b(x1, larg, z0, z1):
        boite(bm, V((w + x1 / 2, y, (z0 + z1) / 2)), (x1, larg, z1 - z0))
    b(0.28, 0.5, 0.0, 0.1), b(0.26, 0.46, 0.1, 0.42), b(0.28, 0.48, 0.42, 0.45)
    b(0.2, 0.05, 0.45, 1.42)
    for s in (-1, 1):
        boite(bm, V((w + 0.1, y + s * 0.145, 0.935)), (0.2, 0.05, 0.97))
    boite(bm, V((w + 0.02, y, 0.935)), (0.04, 0.3, 0.97))
    b(0.2, 0.3, 0.45, 0.55), b(0.2, 0.3, 1.32, 1.42)
    b(0.28, 0.46, 1.42, 1.46), b(0.25, 0.42, 1.46, 1.9), b(0.29, 0.48, 1.9, 1.94)
    n = 14                                              # le fronton, en arc
    arc = [(y - 0.22 + 0.44 * k / n, 1.94 + 0.1 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    f = bm.faces.new([bm.verts.new((w + 0.27, py, pz)) for py, pz in arc])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(-0.05, 0, 0))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    objet("SET_Horloge", bm, [M["bois_sombre"]])
    bm = bmesh.new()
    cylindre(bm, V((w + 0.255, y, 1.68)), 0.165, 0.165, 0.012, rot=orienter(V((1, 0, 0))), seg=40)
    objet("SET_Horloge_Cadran", bm, [M["cadran"]], sans_collision=1)
    bm = bmesh.new()
    for k in range(40):
        t = 2 * math.pi * k / 40
        boite(bm, V((w + 0.262, y + 0.17 * math.cos(t), 1.68 + 0.17 * math.sin(t))), (0.014, 0.012, 0.028), rot=Matrix.Rotation(t, 4, "X"))
    cylindre(bm, V((w + 0.1, y, 1.0)), 0.006, 0.006, 0.64, seg=6)
    cylindre(bm, V((w + 0.11, y, 0.7)), 0.06, 0.06, 0.012, rot=orienter(V((1, 0, 0))), seg=24)
    objet("SET_Horloge_Laiton", bm, [M["laiton"]], sans_collision=1)
    bm = bmesh.new()
    for k in range(12):
        t = math.pi * k / 6
        boite(bm, V((w + 0.262, y + 0.135 * math.sin(t), 1.68 + 0.135 * math.cos(t))), (0.003, 0.008, 0.026), rot=Matrix.Rotation(-t, 4, "X"))
    # Trois heures : vu de face, la petite aiguille à droite (vers y).
    boite(bm, V((w + 0.265, y, 1.735)), (0.004, 0.008, 0.12))
    boite(bm, V((w + 0.268, y + 0.035, 1.68)), (0.004, 0.08, 0.012))
    objet("SET_Horloge_Aiguilles", bm, [M["plastique_noir"]], sans_collision=1, sans_ombre=1)


def banc(M):
    """Sous le palier, un banc à chaussures : le cartable, une paire de
    pantoufles dessous."""
    x0, x1, y0, y1, h = 0.4, 1.35, P - 0.36, P - 0.04, 0.42
    bm = bmesh.new()
    coussin(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h - 0.018)), (x1 - x0, y1 - y0, 0.036), 0.01)
    for x in (x0 + 0.05, x1 - 0.05):
        for y in (y0 + 0.04, y1 - 0.04):
            boite(bm, V((x, y, (h - 0.03) / 2)), (0.04, 0.04, h - 0.03))
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, 0.14)), (x1 - x0 - 0.06, y1 - y0 - 0.06, 0.02))
    objet("SET_Banc", bm, [M["bois_sombre"]])
    rot = Matrix.Rotation(math.radians(-12), 4, "X") @ Matrix.Rotation(math.radians(5), 4, "Z")
    c = V((0.72, y1 - 0.13, h + 0.16))
    bm = bmesh.new()
    coussin(bm, c, (0.36, 0.12, 0.3), 0.03, rot=rot)
    coussin(bm, c + V((0, -0.058, 0.05)), (0.365, 0.03, 0.19), 0.012, rot=rot)
    objet("SET_Cartable", bm, [M["cartable"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    for dx in (-0.1, 0.1):
        boite(bm, c + V((dx, -0.07, -0.04)), (0.03, 0.012, 0.045), rot=rot)
    objet("SET_Cartable_Boucles", bm, [M["laiton"]], sans_collision=1)
    bm = bmesh.new()
    for k, a in ((0, 0.1), (1, -0.15)):
        p = V((1.02 + 0.12 * k, (y0 + y1) / 2 - 0.02, 0.175))
        ellipsoide(bm, p, (0.045, 0.11, 0.022), rot=Matrix.Rotation(a, 4, "Z"), seg=16, anneaux=8)
        ellipsoide(bm, p + V((0, -0.045, 0.02)), (0.046, 0.06, 0.032), rot=Matrix.Rotation(a, 4, "Z"), seg=16, anneaux=8)
    objet("SET_Pantoufles", bm, [M["manteau"]], lisse=True, sans_collision=1)


def tapis(M):
    """Le chemin de l'entrée au pied de l'escalier, dans le tapis des marches."""
    def plan(nom, x0, x1, y0, y1, z, m):
        bm = bmesh.new()
        bm.faces.new([bm.verts.new((x, y, z)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))])
        objet(nom, bm, [m], sans_ombre=1, sans_collision=1)
    x0, x1, y0, y1 = 3.5, 4.6, 1.3, 4.9
    plan("SET_Tapis_Entree", x0, x1, y0, y1, 0.003, M["M_Tapis"])
    bm = bmesh.new()
    for m, e in ((0.05, 0.035), (0.11, 0.012)):
        for (xa, xb, ya, yb) in [(x0 + m, x1 - m, y0 + m, y0 + m + e), (x0 + m, x1 - m, y1 - m - e, y1 - m),
                                 (x0 + m, x0 + m + e, y0 + m, y1 - m), (x1 - m - e, x1 - m, y0 + m, y1 - m)]:
            bm.faces.new([bm.verts.new((x, y, 0.005)) for x, y in ((xa, ya), (xb, ya), (xb, yb), (xa, yb))])
    objet("SET_Tapis_Entree_Bordure", bm, [M["bordure"]], sans_ombre=1, sans_collision=1)
    a0, a1, b0, b1 = PORTE_ENTREE[0] + 0.02, PORTE_ENTREE[1] - 0.02, P - 0.75, P - 0.2
    plan("SET_Paillasson", a0, a1, b0, b1, 0.004, M["paillasson"])
    o = bpy.data.objects["SET_Paillasson"]
    for lp in o.data.loops:
        q = o.data.vertices[lp.vertex_index].co
        o.data.uv_layers.active.data[lp.index].uv = ((q.x - a0) / (a1 - a0), (q.y - b0) / (b1 - b0))


def fuite(M):
    """L'eau de la salle de bain : elle passe sous sa porte, tombe de marche en
    marche entre le tapis et le mur, suit une lame du parquet le long du flanc de
    l'escalier et se glisse sous la porte de la cave. Le jeu la fait venir."""
    f = _lib("fuite.py")["Fuite"]("SET_Fuite", objet)
    xs, c0 = L - 0.13, S["PORTE_BAIN"][0]
    bord = Y_ESC + MARCHE_L * (MARCHES - 1) - 0.024
    f.nappe((L - 0.42, L + 0.03, bord, c0 + 0.6), Z_PALIER,
            [(L + 0.04, c0 + 0.25, 0.014), (L - 0.06, c0 + 0.25, 0.018), (xs, c0 + 0.17, 0.014), (xs, bord - 0.01, 0.013)],
            [(L - 0.05, c0 + 0.24, 0.05), (xs + 0.01, bord + 0.05, 0.035)])
    f.goutte(xs, bord - 0.004, Z_PALIER, MARCHE_H)
    for i in range(MARCHES - 2, -1, -1):
        y0, z = Y_ESC + MARCHE_L * i, MARCHE_H * (i + 1)
        y1, av = y0 + MARCHE_L - 0.028, y0 - 0.024
        x = xs + 0.03 * math.sin(i * 2.3)               # la goutte ne retombe pas au même endroit
        n = xs + 0.03 * math.sin((i - 1) * 2.3)
        f.nappe((L - 0.24, L - 0.005, av, y0 + MARCHE_L), z,
                [(x, y1, 0.014), (x, y1 - 0.09, 0.011), (n, av + 0.07, 0.01), (n, av - 0.01, 0.012)],
                [(x, y1 - 0.02, 0.034 + 0.012 * math.sin(i * 1.7)), (n, av + 0.03, 0.026)])
        f.goutte(n, av - 0.004, z, MARCHE_H)
    xb, y, xl = xs + 0.03 * math.sin(-2.3), Y_ESC - 0.03, XE - 0.13
    f.nappe((xl - 0.2, L - 0.005, Y_ESC - 0.45, PORTE_CAVE[1]), 0.0,
            [(xb, y, 0.02), (xb, y - 0.12, 0.02), (XE + 0.3, y - 0.15, 0.014), (xl, y - 0.15, 0.016), (xl, 2.2, 0.011),
             (xl + 0.03, 2.26, 0.012), (xl + 0.03, 3.7, 0.012), (xl, 3.76, 0.012), (xl, PORTE_CAVE[0] + 0.02, 0.013),
             (XE - 0.02, PORTE_CAVE[0] + 0.12, 0.018), (XE + 0.06, PORTE_CAVE[0] + 0.14, 0.018)],
            [(xb, y - 0.05, 0.09), (xb - 0.12, y - 0.13, 0.06), (xl + 0.02, y - 0.13, 0.06), (xl, 1.75, 0.035), (xl + 0.03, 3.0, 0.045),
             (xl + 0.01, 4.45, 0.04), (xl + 0.05, PORTE_CAVE[0] + 0.05, 0.075)])
    f.finir(M["eau"])


def lumieres():
    """La lune (toujours) ; la lanterne du perron (circuit de l'entrée). Celles
    de la cave sont dans cave_refonte.py."""
    lum = bpy.data.lights.new("LUM_Lune", "SUN")
    lum.color = (0.55, 0.66, 1.0)
    o = bpy.data.objects.new("LUM_Lune", lum)
    o.location = (3.7, P + 1.0, 5.0)
    o.rotation_euler = V((0.3, -0.75, -0.62)).to_track_quat("-Z", "Z").to_euler()
    o["lumiere"], o["energie"], o["brouillard"] = 1, 0.5, 0.0
    bpy.data.collections["LUM"].objects.link(o)
    _lumiere("LUM_Perron", "POINT", PERRON, None, (1.0, 0.82, 0.55), 0, 0,
             energie=5.0, portee=7.0, attenuation=1.0, brouillard=0.6)


def repeindre():
    """Les encadrements, les plinthes, la rive du palier et le bord des marches en clair :
    dans le noir, ce sont eux qui dessinent les portes et l'escalier."""
    clair = mat("M_Boiserie_Claire", (0.604, 0.604, 0.523), 0.55)
    for o in bpy.data.objects:
        if "Chambranle" in o.name or o.name in ("SET_Plinthes", "SET_Palier_Rive", "SET_Escalier_Nez"):
            o.data.materials[0] = clair


def construire():
    S["nouveau_fichier"]()
    M = materiaux()
    gros_oeuvre(M)
    lambris(M)
    porte_entree(M)
    porte_cave(M)
    porte_cuisine(M)
    escalier(M)
    S["balustrade"](M)
    S["fenetre_palier"](M)
    S["portes_palier"](M)
    bpy.data.objects.remove(bpy.data.objects["SET_Bain_Sol"])       # bain_refonte.py est là
    S["photos"](M)
    S["console"](M)
    for debut in ("SET_Porte_Chambre", "SET_Console", "SET_Vide_Poche", "SET_Cles", "SET_Miroir"):
        decaler(debut, X0)
    portemanteau(M)
    bottes(M)
    cable(M)
    vanne(M)
    horloge(M)
    banc(M)
    tapis(M)
    fuite(M)
    repeindre()
    lumieres()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[hall_refonte] enregistré :", len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
