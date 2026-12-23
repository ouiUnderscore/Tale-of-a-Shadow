"""Construit la cave refaite (refonte du 23/12, docs/refonte_maison.md) dans
Shadow_Cave_Refonte.blend. Ensuite : export_piece.py (nom déduit du fichier).

    blender -b --factory-startup --python tools/blender/cave_refonte.py

On garde de l'ancienne cave (cave.py) ce qui marche : la bande de lumière du
soupirail, l'ombre du ballon qui mène au tableau, le marchepied, la tirette de
l'ampoule. Ce qui change : elle est à sa vraie place, sous la cuisine, son
escalier sous celui du hall ; son palier a deux portes face à face (le hall et
la cuisine), qui sont dans hall_refonte.py ; la fuite d'eau du hall y finit.

Repère : celui de cave.py. Dans la carte (tools/plans/carte_maison.py) :
x_carte = x + 5,4 ; y_carte = y + 2 ; z_carte = z - 2,4.

    façade :        SOUPIRAIL (la lampe de l'allée, dehors)
    ┌──────────┬──────────────────────────────────────────┐
  hall  PALIER cuisine                          BALLON ▓ tableau
    ├──────────┤▒▒▒▒▒▒▒▒▒▒ la bande ▒▒▒▒▒▒▒▒▒▒ ombre ▒▒▒▒│
    │ESCALIER ↓│    ampoule                               │
    │  (eau)   │ caisses     grille       vélo    étagère │
    └──────────┴──────────────────────────────────────────┘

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


C = _lib("cave.py")
boite, cylindre, ellipsoide, orienter = C["boite"], C["cylindre"], C["ellipsoide"], C["orienter"]
objet, cube, mur_perce, mat, _lumiere = C["objet"], C["cube"], C["mur_perce"], C["mat"], C["_lumiere"]
SORTIE = os.path.join(os.path.dirname(C["SORTIE"]), "Shadow_Cave_Refonte.blend")

L, P, H, EP = C["LARGEUR"], C["PROFONDEUR"], C["HAUTEUR"], C["EP"]
EPF, PALIER, GIRON, CONTRE, MARCHES = C["EP_FONDATION"], C["PALIER"], C["GIRON"], C["CONTREMARCHE"], C["MARCHES"]
XM = 0.05                                   # le mur du hall (x carte 5,45)
C["CAGE"] = CAGE = 1.0                      # le mur de la cuisine (x carte 6,4)
# La porte du hall, ouverte, se range contre la façade : la tirette passe à côté.
C["TIRETTE"] = (0.85, 1.0, 0.36)
# La lampe de l'allée, dehors, sur le circuit de l'entrée comme le perron.
ALLEE = C["PERRON"]


def materiaux():
    M = C["materiaux"]()
    M["pictos"] = C["mat_image"]("M_Circuits_Pictos", "pictos_circuits", 0.75)
    M["eau"] = mat("M_Eau", (0.1, 0.13, 0.16), 0.08)
    return M


def gros_oeuvre(M):
    mur = M["mur"]
    cube("SET_Sol", -EP, L + EP, -EP, P, -0.05, 0.0, M["beton"])
    x0, x1, z0, z1 = C["SOUPIRAIL"]
    mur_perce("SET_Mur_Avant", ("y", P, P + EPF), -EP, L + EP, -0.05, H, [(x0, x1, C["APPUI"], z1)], mur)
    # Au-dessus de z = 2,35, ce sont le sol et les murs du hall.
    cube("SET_Mur_Gauche", -EP, XM, -EP, P, -0.05, H - 0.05, mur)
    cube("SET_Mur_Droit", L, L + EP, -EP, P, -0.05, H, mur)
    cube("SET_Mur_Camera_Fantome", -EP, L + EP, -EP, 0.0, -0.05, H - 0.05, mur, fantome=1)
    cube("SET_Plafond", CAGE, L + EP, -EP, P + EPF, H - 0.1, H, mur, fantome=1)
    # En attendant la cuisine, sa façade : elle arrête la lampe de l'allée.
    cube("SET_Facade_Cuisine_Fantome", CAGE + 0.05, L + EP + 0.6, P - 0.02, P + EPF + 0.02, H, H + 2.8, mur, fantome=1)
    # La haie de l'allée, derrière la lampe : la lune n'entre pas ici.
    cube("SET_Haie_Fantome", x0 - 2.5, x1 + 1.5, ALLEE.y + 0.6, ALLEE.y + 0.8, H, H + 2.2, mur, fantome=1)
    bm = bmesh.new()
    x = CAGE + 0.35
    while x < L:
        boite(bm, V((x, P / 2, H - 0.18)), (0.08, P, 0.16))
        x += 0.6
    objet("SET_Solives", bm, [M["bois_brut"]], fantome=1)


def escalier(M):
    C["escalier"](M)
    for nom in ("SET_Garde_Corps", "SET_Palier"):       # la cuisine est là
        bpy.data.objects.remove(bpy.data.objects[nom])
    cube("SET_Palier", XM, CAGE, PALIER, P, H - 0.2, H, M["bois_brut"])
    # Des contremarches, au ras des marches : la flaque ne glisse pas dessous et
    # ne se cogne pas au rebord en sautant.
    bm = bmesh.new()
    for k in range(1, MARCHES + 1):
        y, z = PALIER - GIRON * (k - 1), H - CONTRE * k
        boite(bm, V(((XM + CAGE) / 2, y - 0.0005, z + CONTRE / 2 - 0.01)), (CAGE - XM, 0.02, CONTRE - 0.02))
    objet("SET_Contremarches", bm, [M["bois_brut"]])


def tableau(M):
    """Trois circuits : l'entrée (tout ce qui éclaire dehors, et le frigo), le
    salon, la cave."""
    C["tableau"](M)
    bpy.data.objects["OBJ_Voyant_Cuisine"].name = "OBJ_Voyant_Entree"
    bpy.data.objects.remove(bpy.data.objects["SET_Cable_Perron"])
    # Le câble du perron, qu'on a vu passer sous la porte : il longe le palier,
    # traverse, suit le haut du mur et descend au tableau.
    x0, x1, _z0, z1 = C["TABLEAU"]
    xc, y, r = (x0 + x1) / 2 + 0.08, P - 0.012, 0.008
    pts = [V((XM - 0.03, C["PORTE"][1] - 0.06, H + 0.008)), V((XM + 0.03, y, H + 0.012)), V((CAGE - 0.02, y, H + 0.012)),
           V((CAGE - 0.02, y, H - 0.13)), V((xc, y, H - 0.13)), V((xc, y, z1))]
    bm = bmesh.new()
    for p, q in zip(pts, pts[1:]):
        cylindre(bm, (p + q) / 2, r, r, (q - p).length, rot=orienter(q - p), seg=8)
        ellipsoide(bm, q, (r, r, r), seg=8, anneaux=6)
    objet("SET_Cable_Perron", bm, [M["blanc"]], sans_collision=1, sans_ombre=1)


def lampe_allee(M):
    """Dehors, la lampe de l'allée : un poteau, un abat-jour vers le bas."""
    c = ALLEE
    bm = bmesh.new()
    y = c.y + 0.45
    cylindre(bm, V((c.x, y, (H + c.z + 0.2) / 2)), 0.03, 0.025, c.z + 0.2 - H, seg=10)
    cylindre(bm, V((c.x, (y + c.y) / 2, c.z + 0.19)), 0.015, 0.015, 0.47, rot=orienter(V((0, 1, 0))), seg=8)
    cylindre(bm, c + V((0, 0, 0.1)), 0.13, 0.04, 0.12, seg=20)
    objet("SET_Lampe_Allee", bm, [M["metal_sombre"]], sans_ombre=1, sans_collision=1)


def fuite(M):
    """La suite de la fuite du hall : sous la porte, le palier, les marches,
    jusqu'à la grille au sol."""
    f = _lib("fuite.py")["Fuite"]("SET_Fuite_Cave", objet, 20.0)
    x = 0.2
    bord = PALIER - 0.008
    f.nappe((XM - 0.0, 0.5, bord, 3.7), H, [(XM, 3.44, 0.018), (x, 3.42, 0.014), (x, bord - 0.01, 0.013)],
            [(XM + 0.08, 3.44, 0.05), (x, bord + 0.05, 0.03)])
    f.goutte(x, bord - 0.004, H, CONTRE)
    for k in range(1, MARCHES):
        z, y1, av = H - CONTRE * k, PALIER - GIRON * (k - 1) - 0.016, PALIER - GIRON * k - 0.008
        a, b = x + 0.03 * math.sin(k * 2.1), x + 0.03 * math.sin((k + 1) * 2.1)
        f.nappe((XM + 0.02, 0.42, av, y1 + 0.004), z,
                [(a, y1, 0.014), (a, y1 - 0.09, 0.011), (b, av + 0.07, 0.01), (b, av - 0.01, 0.012)],
                [(a, y1 - 0.02, 0.036 + 0.01 * math.sin(k * 1.7)), (b, av + 0.03, 0.026)])
        f.goutte(b, av - 0.004, z, CONTRE)
    a, y = x + 0.03 * math.sin(MARCHES * 2.1), PALIER - GIRON * (MARCHES - 1) - 0.02
    g = V((C["AMPOULE"].x - 0.3, C["AMPOULE"].y - 0.1, 0))
    f.nappe((XM + 0.02, g.x + 0.12, 0.01, g.y + 0.12), 0.0,
            [(a, y, 0.02), (a + 0.04, 0.14, 0.02), (0.72, 0.13, 0.016), (1.2, 0.34, 0.016), (1.95, 0.98, 0.014), (g.x, g.y, 0.02)],
            [(a, y - 0.05, 0.08), (a + 0.12, 0.15, 0.06), (1.2, 0.35, 0.06), (1.62, 0.7, 0.045), (g.x - 0.05, g.y - 0.04, 0.07)])
    f.finir(M["eau"])


def lumieres():
    """Circuit de l'entrée : la lampe de l'allée, par le soupirail, son renvoi,
    et un fil du frigo sous la porte de la cuisine. Circuit de la cave :
    l'ampoule."""
    C["lumieres"]()
    allee = bpy.data.objects["LUM_Perron"]
    allee.name, allee["brouillard"] = "LUM_Allee", 0.03
    bpy.data.objects.remove(bpy.data.objects["LUM_Sous_Porte"])


def construire():
    C["nouveau_fichier"]()
    M = materiaux()
    gros_oeuvre(M)
    escalier(M)
    C["soupirail"](M)
    C["ballon"](M)
    tableau(M)
    C["marchepied"](M)
    C["ampoule"](M)
    C["tirette"](M)
    C["rangement"](M)
    C["details"](M)
    lampe_allee(M)
    fuite(M)
    lumieres()
    for nom, p in (("Pied_Escalier", (CAGE / 2, 0.2, 0.0)), ("Coin_Tableau", (4.8, 3.44, 0.0))):
        o = bpy.data.objects.new(nom, None)
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[cave_refonte] enregistré :", len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
