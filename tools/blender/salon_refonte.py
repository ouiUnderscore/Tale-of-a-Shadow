"""Construit le salon refait (refonte du 23/12, docs/refonte_maison.md) dans
Shadow_Salon_Refonte.blend. Ensuite : export_piece.py (nom déduit du fichier).

    blender -b --factory-startup --python tools/blender/salon_refonte.py

L'ancien salon (salon.py) reste en place tant que la maison n'est pas toute
refaite ; on reprend ses meubles. Le salon est retourné : la télé à gauche, la
porte du hall à droite, plus d'arche ni de ventilateur.

Repère : x = 0 à 7 (mur de la télé → mur du hall), y = 0 (côté caméra, mur
fantôme) à 5 (façade, la baie), sol à z = 0. Dans la carte de la maison
(tools/plans/carte_maison.py) : x_carte = x - 7, y_carte = y + 1.

    façade :   bibliothèque   plante   BAIE (la terrasse, sa lanterne)
    ┌──────────────────────────────────────────────────────────┐
    │ FAUTEUIL                                                  │
    │                                                    POUF  PORTE
    │                                                    ▒▒▒   (hall)
    │ TÉLÉ        ┌──┐                                          │
    │  ►   table  │CA│                                          │
    │             │NA│                                   BUFFET │
    │             └──┘ lampadaire                               │
    └──────────────────────────────────────────────────────────┘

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
S = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "salon.py")}
exec(open(S["__file__"], encoding="utf-8").read(), S)
boite, cylindre, ellipsoide, orienter = S["boite"], S["cylindre"], S["ellipsoide"], S["orienter"]
objet, cube, mur_perce, mat = S["objet"], S["cube"], S["mur_perce"], S["mat"]
coussin, _lumiere = S["coussin"], S["_lumiere"]
SORTIE = os.path.join(os.path.dirname(S["SORTIE"]), "Shadow_Salon_Refonte.blend")

L, P, H, EP = 7.0, 5.0, 2.6, 0.1
YTV = 1.3                                   # axe de la télé
PORTE = (3.2, 4.0, 2.05)                    # y0, y1 (charnière), hauteur
JOUR = 0.065                                # la flaque (6 cm) y passe juste
BAIE = (3.6, 6.5, 0.45, 2.25)
POUF = (6.45, 3.6, 0.25, 0.38)              # x, y, rayon, hauteur
FAUTEUIL = (0.55, 1.33, 2.95, 3.7)          # il roule vers la télé (salon_refonte.gd)
MALLE = (2.0, 2.35, 0.5, 0.36, 0.38)         # x, y, tailles
# Des livres tombés, l'étape entre la malle et le fauteuil, puis entre la malle et
# le canapé : (x, y), puis chaque livre (longueur, largeur, épaisseur, angle).
PILES = [((1.65, 2.85), [(0.34, 0.26, 0.055, 0.0), (0.32, 0.25, 0.045, 0.16), (0.33, 0.24, 0.05, -0.12), (0.29, 0.22, 0.04, 0.3), (0.26, 0.2, 0.035, 0.05)]),
         ((2.34, 2.02), [(0.25, 0.21, 0.06, 0.06), (0.25, 0.2, 0.05, -0.1), (0.23, 0.2, 0.06, 0.12), (0.22, 0.19, 0.05, -0.04)]),
         ((2.8, 1.99), [(0.25, 0.2, 0.06, -0.08), (0.24, 0.2, 0.055, 0.1), (0.24, 0.2, 0.06, -0.02), (0.23, 0.19, 0.045, 0.14)])]
ANTENNE = (1.2, 4.72, 2.0)                 # sur la bibliothèque, au bord
POIGNEE = (PORTE[0] + 0.08, 1.0)            # y, z
TELE = V((0.5, YTV, 0.9))
TERRASSE = V((6.0, 6.0, 2.0))

# Les cotes de l'ancien salon, en miroir (x → 7 - x) : ses fonctions
# construisent dans l'ancien sens, `miroir` retourne le tout.
S["YC"] = YTV
S["CANAPE"] = (2.95, 3.9, 0.2, 2.0)
S["MEUBLE_TV"] = (6.5, 6.98, YTV - 0.85, YTV + 0.85, 0.5)
S["ECRAN"] = (YTV - 0.6, YTV + 0.6, 0.58, 1.26)


def miroir():
    """Retourne tout ce qui est déjà construit : x → 7 - x."""
    m = Matrix.Translation((L, 0, 0)) @ Matrix.Diagonal((-1, 1, 1, 1))
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.transform(m)
            o.data.flip_normals()


def uv_image(nom, u, v):
    """Pose l'image entière sur l'objet : u et v, fonctions du point."""
    o = bpy.data.objects[nom]
    couche = o.data.uv_layers.active.data
    for lp in o.data.loops:
        q = o.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = (u(q), v(q))


def materiaux():
    M = S["materiaux"]()
    M["moutarde"] = S["mat_texture"]("M_Laine_Pouf", "wool_boucle")
    tex = next(n for n in M["moutarde"].node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
    tex.image = S["image_teintee"](tex.image, "M_Laine_Pouf_diff", (0.95, 0.62, 0.16))
    M["echarpe"] = S["mat_texture"]("M_Echarpe", "wool_boucle")
    tex = next(n for n in M["echarpe"].node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
    tex.image = S["image_teintee"](tex.image, "M_Echarpe_diff", (1.0, 0.24, 0.2))
    M["boiserie"] = mat("M_Boiserie_Claire", (0.604, 0.604, 0.523), 0.55)
    M["terre"] = mat("M_Terre_Cuite", (0.42, 0.2, 0.12), 0.85)
    M["feuille"] = mat("M_Feuille", (0.07, 0.16, 0.07), 0.6)
    M["abat_jour"] = mat("M_Abat_Jour", (0.55, 0.48, 0.36), 0.9)
    M["papier"] = mat("M_Papier", (0.62, 0.6, 0.54), 0.9)
    M["faience"] = mat("M_Faience_Tasse", (0.55, 0.62, 0.66), 0.25)
    S["TUILES"].update({"M_Laine_Pouf": 0.3, "M_Echarpe": 0.2})
    return M


def gros_oeuvre(M):
    cube("SET_Sol", -EP, L + EP, -EP, P, -0.05, 0.0, M["M_Sol_Parquet"])
    cube("SET_Mur_Tele", -EP, 0.0, -EP, P + EP, -0.05, H, M["mur"])
    a, b, h = PORTE
    mur_perce("SET_Mur_Hall", ("x", L, L + EP), -EP, P + EP, -0.05, H, [(a, b, -0.05, h)], M["mur"])
    x0, x1, z0, z1 = BAIE
    mur_perce("SET_Mur_Fond", ("y", P, P + EP), -EP, L + EP, -0.05, H, [(x0, x1, z0, z1)], M["mur"])
    cube("SET_Mur_Camera_Fantome", -EP, L + EP, -EP, 0.0, -0.05, H, M["mur"], fantome=1)
    cube("SET_Plafond", -EP, L + EP, -EP, P + EP, H, H + 0.1, M["mur"], fantome=1)
    bm = bmesh.new()
    for (xa, xb, ya, yb) in [(0, L, P - 0.015, P), (0, 0.015, 0, P), (L - 0.015, L, 0, a - 0.06),
                             (L - 0.015, L, b + 0.06, P)]:
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, 0.04)), (xb - xa, yb - ya, 0.08))
    objet("SET_Plinthes", bm, [M["M_Plinthe"]], sans_collision=1)


def porte(M):
    """La porte du hall : elle s'ouvre vers le salon, charnière côté façade.
    Trop haute pour l'ombre, la poignée ; on y a laissé une écharpe."""
    a, b, h = PORTE
    e = 0.04
    # L'origine sur la charnière : salon_refonte.gd la fait tourner.
    o = cube("OBJ_Porte_Salon", L, L + e, a + 0.004, b - 0.004, JOUR, h - 0.004, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (za, zb) in ((0.2, 0.86), (1.12, 1.9)):       # les panneaux, une moulure
        for (ya, yb, zc, zd) in [(a + .12, b - .12, za, za + .025), (a + .12, b - .12, zb - .025, zb),
                                 (a + .12, a + .145, za, zb), (b - .145, b - .12, za, zb)]:
            for x in (L - 0.004, L + e + 0.004):         # des deux côtés
                boite(bm, V((x, (ya + yb) / 2, (zc + zd) / 2)), (0.014, yb - ya, zd - zc))
    q = objet("OBJ_Porte_Salon_Moulures", bm, [M["M_Porte"]], collection="OBJ", sans_collision=1)
    y, z = POIGNEE
    bm = bmesh.new()
    cylindre(bm, V((L - 0.03, y, z)), 0.012, 0.012, 0.06, rot=orienter(V((1, 0, 0))), seg=12)
    boite(bm, V((L - 0.004, y, z - 0.03)), (0.008, 0.045, 0.2))
    boite(bm, V((L - 0.055, y + 0.055, z)), (0.018, 0.14, 0.02))
    cylindre(bm, V((L + e + 0.03, y, z)), 0.012, 0.012, 0.06, rot=orienter(V((1, 0, 0))), seg=12)
    boite(bm, V((L + e + 0.004, y, z - 0.03)), (0.008, 0.045, 0.2))
    boite(bm, V((L + e + 0.055, y + 0.055, z)), (0.018, 0.14, 0.02))
    r = objet("OBJ_Poignee_Salon", bm, [M["laiton"]], collection="OBJ", sans_collision=1)
    # L'écharpe : nouée à la poignée, deux pans qui pendent jusqu'à 62 cm.
    bm = bmesh.new()
    coussin(bm, V((L - 0.055, y + 0.07, z - 0.005)), (0.05, 0.075, 0.07), 0.02)
    for (dy, bas, dx, biais) in ((0.045, 0.62, -0.062, 0.01), (0.1, 0.7, -0.05, -0.012)):
        n, larg = 14, 0.075
        rangs = []
        for i in range(n + 1):
            t = i / n
            zz = z + (bas - z) * t
            c = L + dx - 0.008 * math.sin(t * 7)
            yy = y + dy + biais * math.sin(t * 5)
            rangs.append([bm.verts.new((c + 0.006 * math.sin(k * 2.1 + t * 4), yy + (k / 5 - 0.5) * larg * (0.75 + 0.35 * t), zz))
                          for k in range(6)])
        faces = [bm.faces.new([rangs[i][k], rangs[i][k + 1], rangs[i + 1][k + 1], rangs[i + 1][k]])
                 for i in range(n) for k in range(5)]
        bmesh.ops.solidify(bm, geom=faces, thickness=0.008)
        for k in range(8):                             # les franges
            boite(bm, V((L + dx - 0.004, y + dy + (k / 7 - 0.5) * larg, bas - 0.016)), (0.004, 0.004, 0.034))
    s = objet("OBJ_Echarpe", bm, [M["echarpe"]], collection="OBJ", lisse=True, sans_collision=1)
    for x in (o, q, r, s):
        S["autour"](x, V((L, b, 0.0)))
    for (nom, x) in (("Salon", L - 0.01), ("Hall", L + EP + 0.01)):
        bm = bmesh.new()
        for (ya, yb, za, zb) in [(a - 0.06, a, 0, h + 0.06), (b, b + 0.06, 0, h + 0.06), (a - 0.06, b + 0.06, h, h + 0.06)]:
            boite(bm, V((x, (ya + yb) / 2, (za + zb) / 2)), (0.03, yb - ya, zb - za))
        # Côté hall, la boiserie claire du hall (hall_refonte.py, repeindre).
        objet(f"SET_Chambranle_{nom}", bm, [M["M_Plinthe"] if nom == "Salon" else M["boiserie"]], sans_collision=1)


def pouf(M):
    """Le pouf, rond et plein, devant la porte. L'ombre debout saute 43 cm."""
    x, y, r, h = POUF
    bm = bmesh.new()
    prof = [(0.0, 0.0), (r - 0.02, 0.0), (r, 0.025), (r, h - 0.06), (r - 0.012, h - 0.025), (r - 0.05, h - 0.004), (0.0, h)]
    n = 40
    rangs = [[bm.verts.new((x + p * math.cos(2 * math.pi * k / n), y + p * math.sin(2 * math.pi * k / n), z))
              for k in range(n)] if p > 0 else [bm.verts.new((x, y, z))] for p, z in prof]
    for g, d in zip(rangs, rangs[1:]):
        for k in range(n):
            q = (k + 1) % n
            f = [g[0], d[q], d[k]] if len(g) == 1 else [g[k], g[q], d[0]] if len(d) == 1 else [g[k], g[q], d[q], d[k]]
            bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    o = objet("OBJ_Pouf", bm, [M["moutarde"]], collection="OBJ", lisse=True)
    bm = bmesh.new()                                    # passepoils et bouton
    for z in (0.03, h - 0.055):
        for k in range(48):
            t = 2 * math.pi * (k + 0.5) / 48
            boite(bm, V((x + (r + 0.002) * math.cos(t), y + (r + 0.002) * math.sin(t), z)), (0.01, 2 * math.pi * r / 47, 0.01),
                  rot=Matrix.Rotation(t, 4, "Z"))
    ellipsoide(bm, V((x, y, h - 0.002)), (0.02, 0.02, 0.006), seg=12, anneaux=6)
    d = objet("OBJ_Pouf_Passepoil", bm, [M["laiton"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    for q in (o, d):
        S["autour"](q, V((x, y, 0.0)))


def fauteuil(M):
    """Un fauteuil rembourré, dos à la bibliothèque, un coussin dessus."""
    x0, x1, y0, y1 = FAUTEUIL
    xm, ym = (x0 + x1) / 2, (y0 + y1) / 2
    bm = bmesh.new()
    coussin(bm, V((xm, ym, 0.2)), (x1 - x0 - 0.04, y1 - y0 - 0.02, 0.26), 0.03)
    coussin(bm, V((xm, y0 + 0.31, 0.37)), (x1 - x0 - 0.27, 0.58, 0.14), 0.05)
    coussin(bm, V((xm, y1 - 0.1, 0.52)), (x1 - x0 - 0.06, 0.2, 0.8), 0.08, rot=Matrix.Rotation(math.radians(-6), 4, "X"))
    for x in (x0 + 0.075, x1 - 0.075):
        coussin(bm, V((x, ym - 0.02, 0.34)), (0.15, y1 - y0 - 0.08, 0.5), 0.065)
    objet("SET_Fauteuil", bm, [M["tissu_fauteuil"]], lisse=True)
    bm = bmesh.new()
    for x in (x0 + 0.08, x1 - 0.08):
        for y in (y0 + 0.07, y1 - 0.07):
            cylindre(bm, V((x, y, 0.06)), 0.013, 0.013, 0.05, seg=10)
            cylindre(bm, V((x, y, 0.028)), 0.028, 0.028, 0.02, rot=orienter(V((1, 0, 0))), seg=18)
    objet("SET_Fauteuil_Pieds", bm, [M["laiton"]])
    bm = bmesh.new()
    coussin(bm, V((xm + 0.03, y1 - 0.27, 0.6)), (0.34, 0.12, 0.33), 0.055,
            rot=Matrix.Rotation(math.radians(-20), 4, "X") @ Matrix.Rotation(math.radians(9), 4, "Y"))
    objet("SET_Fauteuil_Coussin", bm, [M["echarpe"]], lisse=True, sans_collision=1)


def antenne(M):
    """L'antenne de la télé, en haut de la bibliothèque : un socle, deux brins
    en V. Son câble descend le long du meuble jusqu'à la télé."""
    x, y, z = ANTENNE
    bm = bmesh.new()
    coussin(bm, V((x, y, z + 0.035)), (0.2, 0.12, 0.07), 0.02)
    o = objet("OBJ_Antenne", bm, [M["faience"]], collection="OBJ", lisse=True, sans_collision=1)
    bm = bmesh.new()
    for s in (-1, 1):
        u = V((s * 0.55, 0.0, 1.0)).normalized()
        pied = V((x + s * 0.03, y, z + 0.07))
        cylindre(bm, pied + u * 0.14, 0.006, 0.006, 0.28, rot=orienter(u), seg=8)
        cylindre(bm, pied + u * 0.38, 0.0035, 0.0035, 0.22, rot=orienter(u), seg=8)
        ellipsoide(bm, pied + u * 0.5, (0.01, 0.01, 0.01), seg=10, anneaux=6)
    ellipsoide(bm, V((x, y - 0.062, z + 0.035)), (0.02, 0.008, 0.02), seg=14, anneaux=8)
    b = objet("OBJ_Antenne_Brins", bm, [M["laiton"]], collection="OBJ", lisse=True, sans_collision=1)
    for q in (o, b):
        S["autour"](q, V((x, y, z)))
    # Le câble : sur le meuble, le long de son flanc, puis au pied du mur.
    xb = S["BIBLIO"][0] - 0.012
    pts = [V(p) for p in ((x - 0.1, y + 0.03, z + 0.012), (x - 0.35, y + 0.08, z + 0.008), (xb, y + 0.05, z + 0.008), (xb, y + 0.05, 0.1),
                          (xb, P - 0.03, 0.1), (0.03, P - 0.03, 0.1), (0.03, 2.3, 0.1), (0.1, 2.0, 0.51), (0.18, 1.65, 0.515))]
    bm = bmesh.new()
    for a, b in zip(pts, pts[1:]):
        cylindre(bm, (a + b) / 2, 0.006, 0.006, (b - a).length + 0.008, rot=orienter((b - a).normalized()), seg=8)
    objet("SET_Cable_Antenne", bm, [M["plastique_noir"]], lisse=True, sans_collision=1, sans_ombre=1)


def buffet(M):
    """Un buffet bas contre le mur du hall, dans l'ombre du canapé."""
    x0, x1, y0, y1, h = L - 0.42, L - 0.02, 0.35, 1.95, 0.78
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, (0.1 + h) / 2)), (x1 - x0, y1 - y0, h - 0.1))
    boite(bm, V(((x0 + x1) / 2 - 0.01, (y0 + y1) / 2, h + 0.0125)), (x1 - x0 + 0.03, y1 - y0 + 0.04, 0.025))
    for x in (x0 + 0.04, x1 - 0.04):
        for y in (y0 + 0.05, y1 - 0.05):
            cylindre(bm, V((x, y, 0.05)), 0.02, 0.014, 0.1, seg=10)
    objet("SET_Buffet", bm, [M["M_Bois_Meuble"]])
    bm = bmesh.new()
    n = 3
    for k in range(n):
        ya, yb = y0 + (y1 - y0) * k / n + 0.02, y0 + (y1 - y0) * (k + 1) / n - 0.02
        boite(bm, V((x0 - 0.006, (ya + yb) / 2, 0.44)), (0.014, yb - ya, 0.62))
    objet("SET_Buffet_Portes", bm, [M["M_Bois_Meuble"]], sans_collision=1)
    bm = bmesh.new()
    for k in range(n):
        ellipsoide(bm, V((x0 - 0.022, y0 + (y1 - y0) * (k + 0.82) / n, 0.5)), (0.012, 0.014, 0.014), seg=10, anneaux=6)
    # Une radio et un cadre, dessus.
    objet("SET_Buffet_Boutons", bm, [M["laiton"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    coussin(bm, V((x0 + 0.2, y0 + 0.42, h + 0.12)), (0.14, 0.34, 0.19), 0.025)
    objet("SET_Radio", bm, [M["M_Bois_Meuble"]], lisse=True)
    bm = bmesh.new()
    boite(bm, V((x0 + 0.128, y0 + 0.36, h + 0.125)), (0.006, 0.17, 0.13))
    for dy in (0.51, 0.55):
        cylindre(bm, V((x0 + 0.125, y0 + dy, h + 0.09)), 0.014, 0.014, 0.02, rot=orienter(V((1, 0, 0))), seg=12)
    objet("SET_Radio_Facade", bm, [M["abat_jour"]], sans_collision=1)


def petits_meubles(M):
    # La table basse, entre la télé et le canapé : journal, tasse.
    x0, x1, y0, y1, h = 1.75, 2.3, 0.75, 1.75, 0.34
    bm = bmesh.new()
    coussin(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h - 0.0175)), (x1 - x0, y1 - y0, 0.035), 0.012)
    for x in (x0 + 0.06, x1 - 0.06):
        for y in (y0 + 0.08, y1 - 0.08):
            cylindre(bm, V((x, y, (h - 0.03) / 2)), 0.017, 0.012, h - 0.03, seg=10)
    objet("SET_Table_Basse", bm, [M["M_Bois_Meuble"]])
    bm = bmesh.new()
    for k, a in enumerate((8, -4, 17)):
        boite(bm, V((x0 + 0.25, y0 + 0.3, h + 0.004 + 0.007 * k)), (0.21, 0.29, 0.006), rot=Matrix.Rotation(math.radians(a), 4, "Z"))
    objet("SET_Journaux", bm, [M["papier"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((x0 + 0.33, y1 - 0.22, h + 0.045)), 0.036, 0.04, 0.09, seg=20)
    cylindre(bm, V((x0 + 0.33, y1 - 0.22, h + 0.004)), 0.065, 0.07, 0.008, seg=20)
    objet("SET_Tasse", bm, [M["faience"]], lisse=True, sans_collision=1)
    # Le lampadaire, éteint, au bout du canapé, côté caméra.
    x, y = 4.4, 0.32
    bm = bmesh.new()
    cylindre(bm, V((x, y, 0.012)), 0.14, 0.13, 0.024, seg=28)
    cylindre(bm, V((x, y, 0.7)), 0.011, 0.011, 1.38, seg=10)
    objet("SET_Lampadaire", bm, [M["laiton"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((x, y, 1.5)), 0.2, 0.12, 0.28, seg=28)
    objet("SET_Lampadaire_Abat_Jour", bm, [M["abat_jour"]], lisse=True)
    # Une plante, entre la bibliothèque et le rideau.
    x, y = 2.98, 4.55
    bm = bmesh.new()
    cylindre(bm, V((x, y, 0.14)), 0.11, 0.15, 0.28, seg=24)
    cylindre(bm, V((x, y, 0.27)), 0.16, 0.16, 0.035, seg=24)
    objet("SET_Pot", bm, [M["terre"]], lisse=True)
    bm = bmesh.new()
    for k in range(13):
        a, haut = k * 2.4, 0.55 + 0.4 * ((k * 7) % 5) / 5
        port, larg = 0.16 + 0.12 * ((k * 3) % 4) / 4, 0.045
        u, w = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        prec = None
        for i in range(8):
            t = i / 7
            c = V((x, y, 0.27)) + u * port * t ** 1.7 + V((0, 0, haut * (t - 0.18 * t ** 4)))
            l = larg * math.sin(math.pi * min(0.12 + t * 0.88, 1.0)) + 0.002
            r = (bm.verts.new(c - w * l), bm.verts.new(c + w * l))
            if prec:
                bm.faces.new([prec[0], prec[1], r[1], r[0]])
            prec = r
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.004)
    objet("SET_Plante", bm, [M["feuille"]], lisse=True)


def malle(M):
    """Une vieille malle, entre la table basse et le fauteuil : son ombre sert
    d'étape entre le canapé et lui."""
    x, y, lx, ly, h = MALLE
    bm = bmesh.new()
    boite(bm, V((x, y, 0.13)), (lx, ly, 0.24))
    n = 10                                              # le couvercle, bombé
    a = [[bm.verts.new((x + s * lx / 2, y - ly / 2 * math.cos(math.pi * k / n), 0.255 + (h - 0.255) * math.sin(math.pi * k / n) ** 0.7))
          for k in range(n + 1)] for s in (-1, 1)]
    for k in range(n):
        bm.faces.new([a[0][k], a[1][k], a[1][k + 1], a[0][k + 1]])
    bm.faces.new(a[0]); bm.faces.new(a[1])
    bm.faces.new([a[0][0], a[1][0], a[1][n], a[0][n]])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    objet("SET_Malle", bm, [M["M_Bois_Meuble"]])
    bm = bmesh.new()
    for s in (-0.32, 0.32):                             # les sangles et la serrure
        for k in range(n):
            t0, t1 = math.pi * k / n, math.pi * (k + 1) / n
            p, q = [V((x + s * lx, y - (ly / 2 + 0.003) * math.cos(t), 0.258 + (h - 0.255) * math.sin(t) ** 0.7)) for t in (t0, t1)]
            u = (q - p).normalized()
            boite(bm, (p + q) / 2, (0.035, 0.008, (q - p).length + 0.004), rot=orienter(u))
        for cy in (-1, 1):
            boite(bm, V((x + s * lx, y + cy * (ly / 2 + 0.003), 0.13)), (0.035, 0.008, 0.25))
    boite(bm, V((x, y - ly / 2 - 0.006, 0.245)), (0.06, 0.014, 0.07))
    objet("SET_Malle_Ferrures", bm, [M["laiton"]], sans_collision=1)


def piles(M):
    """De gros livres tombés de la bibliothèque, autour de la malle. Leurs ombres
    coupent les traversées : sans elles, sur le dessin animé, on fondait à
    mi-chemin du fauteuil, et sur la neige, en revenant au canapé."""
    couvertures = [bmesh.new() for _ in M["livres"]]
    pages = bmesh.new()
    i = 0
    for (x, y), livres in PILES:
        z = 0.0
        for lx, ly, h, a in livres:
            r = Matrix.Rotation(a, 4, "Z")
            bm = couvertures[i % len(couvertures)]
            for zz in (z + 0.003, z + h - 0.003):
                boite(bm, V((x, y, zz)), (lx, ly, 0.006), rot=r)
            boite(bm, V((x, y, z + h / 2)) + r @ V((0.0, -ly / 2 + 0.003, 0.0)), (lx, 0.006, h), rot=r)
            boite(pages, V((x, y, z + h / 2)) + r @ V((0.0, -0.002, 0.0)), (lx - 0.016, ly - 0.016, h - 0.01), rot=r)
            z += h
            i += 1
    for k, bm in enumerate(couvertures):
        objet("SET_Pile_Livres_%d" % (k + 1), bm, [M["livres"][k]])
    objet("SET_Pile_Pages", pages, [M["papier"]])


def tapis(M):
    x0, x1, y0, y1 = 0.75, 3.35, 0.15, 2.45
    bm = bmesh.new()
    bm.faces.new([bm.verts.new((x, y, 0.004)) for (x, y) in [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]])
    objet("SET_Tapis", bm, [M["tapis"]], sans_ombre=1, sans_collision=1)
    uv_image("SET_Tapis", lambda q: (q.x - x0) / (x1 - x0), lambda q: (q.y - y0) / (y1 - y0))


def reperes():
    for nom, p in (("Sous_Canape", (3.55, 1.1, 0)), ("Accoudoir", (3.4, 1.91, S["ACCOUDOIR"])),
                   ("Entree_Hall", (6.85, 3.6, 0)), ("Charniere", (L, PORTE[1], 0))):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)


def construire():
    S["nouveau_fichier"]()
    M = materiaux()
    for f in ("canape", "tele", "tableau"):
        S[f](M)
    miroir()
    a, b, z0, z1 = S["ECRAN"]
    uv_image("OBJ_Ecran_Tele", lambda q: (q.y - a) / (b - a), lambda q: (q.z - z0) / (z1 - z0))
    uv_image("SET_Tableau_Toile", lambda q: (q.y - YTV + 0.335) / 0.67, lambda q: (q.z - 1.545) / 0.47)
    S["BIBLIO"] = (0.55, 2.75, P - 0.38, 2.0)
    S["BAIE"] = BAIE
    S["bibliotheque"](M)
    # Une plinthe : la main étirée monte sur le meuble, elle ne glisse pas dessous.
    bx0, bx1, by0, _ = S["BIBLIO"]
    cube("SET_Bibliotheque_Plinthe", bx0, bx1, by0, by0 + 0.03, 0.0, 0.05, M["M_Bois_Meuble"])
    antenne(M)
    S["baie"](M)
    gros_oeuvre(M)
    porte(M)
    pouf(M)
    fauteuil(M)
    buffet(M)
    petits_meubles(M)
    malle(M)
    piles(M)
    tapis(M)
    # La télé (circuit du salon), devant l'écran ; la lanterne de la terrasse
    # (circuit de l'entrée), qu'on voit par la baie.
    _lumiere("LUM_Tele", "POINT", TELE, None, (0.4, 0.5, 1.0), 0, 0,
             energie=9.0, portee=16.0, attenuation=0.5, brouillard=0.05)
    _lumiere("LUM_Terrasse", "POINT", TERRASSE, None, (1.0, 0.8, 0.52), 0, 0,
             energie=2.2, portee=8.0, attenuation=1.0, brouillard=0.3)
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[salon_refonte] enregistré :", len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
