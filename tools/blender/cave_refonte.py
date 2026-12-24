"""Construit la cave refaite (refonte du 23/12, docs/refonte_maison.md) dans
Shadow_Cave_Refonte.blend. Ensuite : export_piece.py (nom déduit du fichier).

    blender -b --factory-startup --python tools/blender/cave_refonte.py

On garde de l'ancienne cave (cave.py) ce qui marche : la bande de lumière du
soupirail, l'ombre du ballon qui mène au tableau, le marchepied. L'ampoule est
devenue une lampe de chantier, au sol : elle éclaire la porte du hall par en
dessous, et l'ombre d'un poteau de la rampe monte jusqu'au verrou. Ce qui
change aussi : la cave est à sa vraie place, sous la cuisine, son escalier sous
celui du hall ; son palier a deux portes face à face (le hall et la cuisine),
qui sont dans hall_refonte.py ; la fuite d'eau du hall y finit.

Repère : celui de cave.py. Dans la carte (tools/plans/carte_maison.py) :
x_carte = x + 5,4 ; y_carte = y + 2 ; z_carte = z - 2,4.

    façade :        SOUPIRAIL (la lampe de l'allée, dehors)
    ┌──────────┬──────────────────────────────────────────┐
  hall  PALIER cuisine                          BALLON ▓ tableau
    ├──────────┤▒▒▒▒▒▒▒▒▒▒ la bande ▒▒▒▒▒▒▒▒▒▒ ombre ▒▒▒▒│
    │ESCALIER ↓│     lampe                                │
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
# La lampe de chantier, sur le circuit de la cave ; le verrou de la porte du hall
# (hall_refonte.py) ; et le poteau, sur la ligne qui va de l'une à l'autre.
LAMPE = V((2.4, 1.0, 0.35))
VERROU = V((0.10, 3.42, H + 0.88))
XR = CAGE - 0.02
POTEAU = LAMPE.lerp(VERROU, (LAMPE.x - XR) / (LAMPE.x - VERROU.x))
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
    """Trois circuits : l'entrée (tout ce qui éclaire dehors, et le frigo), la
    cave, le salon."""
    C["tableau"](M)
    bpy.data.objects["OBJ_Voyant_Cuisine"].name = "OBJ_Voyant_Entree"
    bpy.data.objects["OBJ_Voyant_Salon"].name = "Milieu"
    bpy.data.objects["OBJ_Voyant_Cave"].name = "OBJ_Voyant_Salon"
    bpy.data.objects["Milieu"].name = "OBJ_Voyant_Cave"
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


def poteau(M):
    """Un poteau de plus à la rampe : son ombre, sur la porte, mène au verrou.
    Les barreaux voisins s'écartent, pour qu'elle se lise seule."""
    o = bpy.data.objects["SET_Rampe"]
    bm = bmesh.new()
    bm.from_mesh(o.data)
    trop = [v for v in bm.verts if 0.02 < abs(v.co.y + o.location.y - POTEAU.y) < 0.24 and abs(v.co.x + o.location.x - XR) < 0.0135]
    pris = set(trop)
    # Des barreaux entiers seulement : pas la main courante, qui passe au-dessus.
    bmesh.ops.delete(bm, geom=[v for v in trop if all(e.other_vert(v) in pris for e in v.link_edges)], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    k = int((PALIER - POTEAU.y) / GIRON) + 1
    bas = H - CONTRE * k
    bm = bmesh.new()
    boite(bm, V((XR, POTEAU.y, bas + 0.47)), (0.07, 0.07, 0.94))
    objet("SET_Rampe_Poteau", bm, [M["bois_brut"]], non_adherent=1)


def lampe_chantier(M):
    """La baladeuse : un trépied court, un projecteur grillagé tourné vers
    l'escalier, son fil branché à la vieille douille du plafond."""
    C["ampoule"](M)
    bpy.data.objects.remove(bpy.data.objects["OBJ_Ampoule_Cave"])
    c = LAMPE
    jaune = mat("M_Lampe_Chantier", (0.85, 0.55, 0.08), 0.45)
    bm = bmesh.new()
    for i in range(3):
        a = i * 2 * math.pi / 3 + 0.5
        pied = V((c.x + 0.13 * math.cos(a), c.y + 0.13 * math.sin(a), 0.0))
        haut = V((c.x, c.y, 0.24))
        cylindre(bm, (pied + haut) / 2, 0.009, 0.009, (haut - pied).length, rot=orienter(haut - pied), seg=8)
    cylindre(bm, V((c.x, c.y, 0.26)), 0.035, 0.045, 0.05, seg=16)
    for i in range(8):                                  # la grille, autour de l'ampoule
        a = i * math.pi / 4
        p, q = V((c.x + 0.06 * math.cos(a), c.y + 0.06 * math.sin(a), 0.28)), V((c.x + 0.05 * math.cos(a), c.y + 0.05 * math.sin(a), 0.43))
        cylindre(bm, (p + q) / 2, 0.003, 0.003, (q - p).length, rot=orienter(q - p), seg=6)
    cylindre(bm, V((c.x, c.y, 0.435)), 0.055, 0.03, 0.02, seg=16)
    objet("SET_Lampe_Chantier", bm, [jaune], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    ellipsoide(bm, c, (0.036, 0.036, 0.055), seg=14, anneaux=8)
    objet("OBJ_Ampoule_Cave", bm, [M["M_Ampoule"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    d = C["AMPOULE"]
    pts = [V((d.x, d.y, d.z + 0.05)), V((d.x + 0.01, d.y - 0.02, 1.1)), V((d.x - 0.02, d.y - 0.05, 0.01)), V((2.78, 1.62, 0.008)),
           V((2.52, 1.42, 0.008)), V((2.45, 1.15, 0.008)), V((c.x, c.y, 0.24))]
    bm = bmesh.new()
    for p, q in zip(pts, pts[1:]):
        cylindre(bm, (p + q) / 2, 0.005, 0.005, (q - p).length, rot=orienter(q - p), seg=6)
        ellipsoide(bm, q, (0.005, 0.005, 0.005), seg=6, anneaux=4)
    objet("SET_Fil_Lampe", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)


def abris(M):
    """Le retour du tableau, lampe allumée. Le ballon a un socle plein : son
    ombre couvre le coin. Une grande caisse, derrière la lampe, en jette une en
    éventail jusqu'à la façade ; une autre prolonge celle de la pile jusqu'au pied
    de l'escalier."""
    c = C["BALLON"]
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.15)), C["RAYON_BALLON"] + 0.05, C["RAYON_BALLON"] + 0.05, 0.3, seg=28)
    objet("SET_Ballon_Socle", bm, [M["beton"]], lisse=True)
    for k, (x0, x1, y0, y1, h) in enumerate(((1.6, 2.0, 0.68, 1.14, 0.42), (2.18, 2.76, 1.45, 1.8, 0.46))):
        bm = bmesh.new()
        boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h / 2)), (x1 - x0 - 0.02, y1 - y0 - 0.02, h - 0.01))
        for z in (0.05, h / 2, h - 0.05):               # les planches, clouées aux coins
            for y in (y0, y1):
                boite(bm, V(((x0 + x1) / 2, y, z)), (x1 - x0, 0.018, 0.085))
            for x in (x0, x1):
                boite(bm, V((x, (y0 + y1) / 2, z)), (0.018, y1 - y0, 0.085))
        objet("SET_Caisse_%d" % (4 + k), bm, [M["bois_brut"]])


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
    bpy.data.objects["LUM_Ampoule_Cave"].location = LAMPE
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
    poteau(M)
    lampe_chantier(M)
    abris(M)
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
