"""Construit « la coque » de la maison : ce qui la tient ensemble vue du dehors.

À lancer dans Blender : repart d'un fichier vide (outils et matériaux de
couloir.py), construit la coque et enregistre Shadow_Coque.blend.
Ensuite : export_piece.py (PIECE=coque). Elle n'existe que dans la maison
(maison.tscn) : chaque pièce seule garde ses propres murs.

Repère de la maison (celui de la chambre, Blender : z en haut), maison en L :
- la chambre (x 0–5, y 0–4,13) à l'étage, le salon dessous ;
- l'aile arrière (x 2,12–7,7, y 4,13–12,1) : couloir et escalier à gauche,
  chambre des parents et salle de bain à l'étage, salle à manger et cuisine
  en bas ;
- la façade arrière de l'aile est le pignon du jardin (jardin.py, tourné) ;
- le jardin latéral (x < 2,12), sous la fenêtre de la chambre.

Ce qu'elle apporte :
- le dos et le flanc du bloc de la chambre (sa fenêtre traverse), son toit ;
- les parements extérieurs des deux longues façades (le côté escalier est
  coupé pour sa caméra : coupe 1, comme le mur du couloir) ;
- le toit à deux pans et ses pignons ;
- la salle à manger, où se tient la caméra de la cuisine (on la voit de dos) ;
- le mur du salon sous la fenêtre de la chambre et la pelouse latérale, avec
  une haie, un lilas et la clôture qui prolonge celle du fond.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_COQUE_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre, ellipsoide = _c["boite"], _c["cylindre"], _c["ellipsoide"]
mat, TUILES, objet, cube = _c["mat"], _c["TUILES"], _c["objet"], _c["cube"]
mur_perce, image_teintee, nouveau_fichier = _c["mur_perce"], _c["image_teintee"], _c["nouveau_fichier"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Coque.blend")

# --- Plan ---------------------------------------------------------------------
SOL = -2.6                               # rez-de-chaussée
X_EXT, X_DROITE = 2.12, 7.7              # faces extérieures de l'aile
Y_CHAMBRE, Y_FOND = 4.132, 12.15         # dos de la chambre, façade arrière (pignon)
E = 0.05                                 # épaisseur des parements
GOUTTIERE = 2.8                          # bas du toit (haut du pignon du jardin)
FAITAGE = 4.3
DEBORD = 0.25
Y_ESC = 7.0                              # début de la coupe de l'escalier
COUPE_ESCALIER = 1
FENETRE_CUISINE = (10.4, 11.5, 1.1, 2.0)  # y, z depuis SOL (cuisine.py)
FENETRE_CHAMBRE = (0.9, 2.2, 0.9, 2.1)    # x, z : dans le dos de la chambre
Y_CLOTURE = 23.9                          # clôture du fond (jardin.py, tourné)


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Enduit" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Enduit"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Enduit_diff", (1.0, 0.95, 0.85))
    M["enduit"] = bpy.data.materials["M_Enduit"]
    M["tuiles"] = mat("M_Tuiles", (0.2, 0.085, 0.06), 0.8)
    M["zinc"] = mat("M_Zinc", (0.32, 0.33, 0.34), 0.45, 0.6)
    M["pierre"] = mat("M_Pierre", (0.33, 0.31, 0.28), 0.9)
    M["herbe"] = mat("M_Herbe", (0.07, 0.11, 0.05), 0.95)
    M["feuilles"] = mat("M_Feuillage", (0.05, 0.09, 0.04), 0.9)
    M["lilas"] = mat("M_Lilas", (0.2, 0.13, 0.24), 0.85)
    M["ecorce"] = mat("M_Ecorce", (0.1, 0.075, 0.055), 0.95)
    M["bois_gris"] = mat("M_Bois_Gris", (0.28, 0.25, 0.21), 0.85)
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["nappe"] = mat("M_Nappe", (0.42, 0.36, 0.3), 0.8)
    M["mur_sam"] = M["M_Mur_BleuGris"]
    TUILES.update({"M_Enduit": 2.0, "M_Herbe": 1.0, "M_Tuiles": 0.6})
    return M


def prisme(bm, pts, y0, y1):
    """Prisme de section `pts` [(x, z)] (sens trigo vu depuis +y), entre y0 et y1."""
    av = [bm.verts.new((x, y0, z)) for (x, z) in pts]
    ar = [bm.verts.new((x, y1, z)) for (x, z) in pts]
    bm.faces.new(list(reversed(av)))
    bm.faces.new(ar)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((av[i], av[j], ar[j], ar[i]))


# --- Façades ------------------------------------------------------------------

def facades(M):
    # Côté jardin latéral : parement de l'aile, coupé pour la caméra de l'escalier.
    cube("SET_Facade_Gauche", X_EXT - E, X_EXT, Y_CHAMBRE, Y_ESC, SOL - 0.1, GOUTTIERE, M["enduit"],
         sans_collision=1)
    cube("SET_Facade_Gauche_Escalier", X_EXT - E, X_EXT, Y_ESC, Y_FOND, SOL - 0.1, GOUTTIERE, M["enduit"],
         sans_collision=1, coupe=COUPE_ESCALIER)
    cube("SET_Soubassement_Gauche", X_EXT - E - 0.03, X_EXT - E, Y_CHAMBRE, Y_ESC, SOL, SOL + 0.3, M["pierre"],
         sans_collision=1)
    # Côté rue : la fenêtre de la cuisine traverse ; les autres sont noires.
    y0, y1, z0, z1 = FENETRE_CUISINE
    mur_perce("SET_Facade_Droite", ("x", X_DROITE, X_DROITE + E), Y_CHAMBRE, Y_FOND, SOL - 0.1, GOUTTIERE,
              [(y0, y1, SOL + z0, SOL + z1)], M["enduit"], sans_collision=1)
    mur_perce("SET_Soubassement_Droit", ("x", X_DROITE + E, X_DROITE + E + 0.03), Y_CHAMBRE, Y_FOND, SOL,
              SOL + 0.3, [], M["pierre"], sans_collision=1)
    xv = X_DROITE + E
    for (nom, a, b, za, zb) in [("Salle_A_Manger", 5.0, 6.6, SOL + 0.9, SOL + 2.1),
                                ("Parents", 5.4, 6.6, 0.7, 1.9), ("Bain", 9.4, 10.2, 1.0, 1.9)]:
        cube(f"SET_Fenetre_{nom}", xv, xv + 0.015, a, b, za, zb, M["M_Vitre_Nuit"],
             sans_collision=1, sans_ombre=1)
        cube(f"SET_Appui_{nom}", xv, xv + 0.07, a - 0.04, b + 0.04, za - 0.04, za, M["pierre"],
             sans_collision=1)
    # Dos du bloc de la chambre (sa fenêtre traverse), salon dessous.
    f0, f1, fz0, fz1 = FENETRE_CHAMBRE
    mur_perce("SET_Facade_Chambre", ("y", Y_CHAMBRE, Y_CHAMBRE + E), -0.15, X_EXT - E, -0.02, GOUTTIERE,
              [(f0, X_EXT - E, fz0, fz1)], M["enduit"], sans_collision=1)
    # Chambre des parents (fermée) : le mur qu'elle partage avec la chambre,
    # qui borde la vue du couloir, et son plafond (il garde la lune dehors).
    cube("SET_Mur_Parents", 3.6, 5.15, Y_CHAMBRE, Y_CHAMBRE + E, -0.02, GOUTTIERE, M["enduit"],
         sans_collision=1)
    cube("SET_Plafond_Etage", 3.6, X_DROITE, Y_CHAMBRE, Y_FOND - E, 2.6, 2.7, M["enduit"], fantome=1,
         sans_collision=1)
    cube("SET_Facade_Salon", -0.15, X_EXT, Y_CHAMBRE, Y_CHAMBRE + E, SOL - 0.1, -0.02, M["enduit"])
    cube("SET_Facade_Flanc", -0.15, -0.1, -0.15, Y_CHAMBRE + E, SOL - 0.1, GOUTTIERE, M["enduit"],
         sans_collision=1)
    cube("SET_Fenetre_Salon", f0, f1 - 0.15, Y_CHAMBRE + E, Y_CHAMBRE + E + 0.015, SOL + 0.9, SOL + 2.1,
         M["M_Vitre_Nuit"], sans_collision=1, sans_ombre=1)
    cube("SET_Appui_Chambre", f0 - 0.04, X_EXT - E, Y_CHAMBRE, Y_CHAMBRE + 0.09, -0.06, -0.02, M["pierre"],
         sans_collision=1)
    # Descente d'eau à l'angle.
    bm = bmesh.new()
    cylindre(bm, V((X_EXT - E - 0.06, Y_CHAMBRE + 0.12, (SOL + GOUTTIERE) / 2)), 0.04, 0.04, GOUTTIERE - SOL, seg=10)
    objet("SET_Descente", bm, [M["zinc"]], lisse=True, sans_collision=1)


def toit(M):
    """Toit à deux pans le long de l'aile, faîtage en x milieu."""
    xm = (X_EXT - E + X_DROITE + E) / 2
    x0, x1 = X_EXT - E - DEBORD, X_DROITE + E + DEBORD
    pente = (FAITAGE - GOUTTIERE) / (xm - (X_EXT - E))
    z0 = GOUTTIERE - pente * DEBORD
    bm = bmesh.new()
    for (a, b) in [(x0, xm), (xm, x1)]:
        za = z0 if a == x0 else FAITAGE
        zb = FAITAGE if a == x0 else z0
        d = V((b - a, 0, zb - za))
        rot = Matrix.Rotation(-math.atan2(d.z, d.x), 4, "Y")
        c = V(((a + b) / 2, (Y_CHAMBRE - 0.1 + Y_FOND + DEBORD) / 2, (za + zb) / 2 + 0.04))
        boite(bm, c, (d.length + 0.02, Y_FOND + DEBORD - Y_CHAMBRE + 0.1, 0.08), rot=rot)
    # Le bloc de la chambre : faîtage le long de x, il croise celui de l'aile.
    ym = (Y_CHAMBRE - 0.15) / 2
    y0c, y1c = -0.15 - DEBORD, Y_CHAMBRE + DEBORD
    for (a, b) in [(y0c, ym), (ym, y1c)]:
        za = z0 if a == y0c else FAITAGE
        zb = FAITAGE if a == y0c else z0
        d = V((0, b - a, zb - za))
        rot = Matrix.Rotation(math.atan2(d.z, d.y), 4, "X")
        c = V(((-0.15 + 5.15) / 2, (a + b) / 2, (za + zb) / 2 + 0.04))
        boite(bm, c, (5.3 + 2 * DEBORD, d.length + 0.02, 0.08), rot=rot)
    objet("SET_Toit", bm, [M["tuiles"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    boite(bm, V((xm, (Y_CHAMBRE + Y_FOND + DEBORD) / 2, FAITAGE + 0.1)), (0.16, Y_FOND + DEBORD - Y_CHAMBRE + 0.1, 0.06))
    for x in (x0 + 0.05, x1 - 0.05):
        cylindre(bm, V((x, (Y_CHAMBRE + Y_FOND + DEBORD) / 2, z0 - 0.04)), 0.06, 0.06,
                 Y_FOND + DEBORD - Y_CHAMBRE, rot=Matrix.Rotation(math.pi / 2, 4, "X"), seg=10)
    objet("SET_Faitage_Gouttieres", bm, [M["zinc"]], lisse=True, sans_collision=1, sans_ombre=1)
    # Pignons (au-dessus du pignon du jardin et du dos de la chambre).
    bm = bmesh.new()
    tri = [(X_EXT - E, GOUTTIERE), (X_DROITE + E, GOUTTIERE), (xm, FAITAGE)]
    prisme(bm, tri, Y_FOND - E, Y_FOND)
    prisme(bm, tri, Y_CHAMBRE - 0.1, Y_CHAMBRE)
    objet("SET_Pignons", bm, [M["enduit"]], sans_collision=1, sans_ombre=1)
    # Un œil-de-bœuf noir dans le pignon arrière.
    bm = bmesh.new()
    cylindre(bm, V((xm, Y_FOND + 0.01, GOUTTIERE + 0.55)), 0.22, 0.22, 0.02,
             rot=Matrix.Rotation(math.pi / 2, 4, "X"), seg=20)
    objet("SET_Oeil_De_Boeuf", bm, [M["M_Vitre_Nuit"]], sans_collision=1, sans_ombre=1)


# --- Salle à manger (devant la caméra de la cuisine) --------------------------

def salle_a_manger(M):
    x0, x1, y0, y1 = 3.6, 7.6, Y_CHAMBRE, 7.3
    cube("SET_SAM_Sol", x0 - 0.1, x1, y0, y1, SOL - 0.05, SOL, M["M_Sol_Parquet"])
    cube("SET_SAM_Mur_Gauche", x0 - 0.1, x0, y0, y1, SOL - 0.05, -0.05, M["mur_sam"])
    cube("SET_SAM_Mur_Droit", x1, x1 + 0.1, y0, y1, SOL - 0.05, -0.05, M["mur_sam"])
    cube("SET_SAM_Mur_Avant", x0 - 0.1, x1 + 0.1, y0 - 0.1, y0, SOL - 0.05, -0.05, M["mur_sam"])
    cube("SET_SAM_Plafond", x0 - 0.1, x1 + 0.1, y0 - 0.1, y1, -0.05, 0.0, M["mur_sam"])
    # Le bord de la table, au premier plan (on dîne dos à la cuisine).
    bm = bmesh.new()
    boite(bm, V((4.4, 5.0, SOL + 0.74)), (1.0, 0.9, 0.04))
    for (dx, dy) in [(-0.45, -0.4), (0.45, -0.4), (-0.45, 0.4), (0.45, 0.4)]:
        boite(bm, V((4.4 + dx, 5.0 + dy, SOL + 0.36)), (0.05, 0.05, 0.72))
    objet("SET_SAM_Table", bm, [M["M_Bois_Meuble"]])
    bm = bmesh.new()
    boite(bm, V((4.4, 5.0, SOL + 0.765)), (1.06, 0.96, 0.01))
    objet("SET_SAM_Nappe", bm, [M["nappe"]], sans_collision=1)


# --- Jardin latéral -------------------------------------------------------------

def jardin_lateral(M):
    cube("SET_Pelouse_Laterale", -8.0, X_EXT - E, Y_CHAMBRE, Y_CLOTURE, SOL - 0.1, SOL, M["herbe"])
    cube("SET_Pelouse_Devant", -8.0, 0.0, -4.0, Y_CHAMBRE, SOL - 0.1, SOL, M["herbe"])
    # Haie au bout de la pelouse.
    bm = bmesh.new()
    n = 16
    for i in range(n):
        y = 0.0 + (Y_CLOTURE - 0.5) * (i + 0.5) / n
        ellipsoide(bm, V((-5.6, y, SOL + 0.9)), (0.6, 0.9, 1.0), seg=12, anneaux=7)
    objet("SET_Haie_Laterale", bm, [M["feuilles"]], lisse=True, sans_collision=1)
    # Un lilas devant la fenêtre de la chambre : ses branches dans la lune.
    bm = bmesh.new()
    cylindre(bm, V((-1.4, 6.2, SOL + 1.1)), 0.09, 0.05, 2.2, seg=8)
    for (a, b) in [((-1.4, 6.2, -0.6), (-0.6, 6.8, 0.6)), ((-1.4, 6.2, -0.9), (-2.1, 5.6, 0.3))]:
        a, b = V(a), V(b)
        cylindre(bm, (a + b) / 2, 0.04, 0.025, (b - a).length, rot=_c["orienter"](b - a, V((0, 0, 1))), seg=6)
    objet("SET_Lilas_Tronc", bm, [M["ecorce"]], lisse=True, sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for (x, y, z, r) in [(-1.4, 6.2, 0.2, 0.9), (-0.6, 6.8, 0.6, 0.6), (-2.1, 5.6, 0.3, 0.6), (-1.0, 5.7, 0.8, 0.5)]:
        ellipsoide(bm, V((x, y, z)), (r, r, r * 0.8), seg=12, anneaux=7)
    objet("SET_Lilas", bm, [M["lilas"]], lisse=True, sans_collision=1, sans_ombre=1)
    # La clôture du fond continue jusqu'à la haie.
    bm = bmesh.new()
    x0, x1 = -5.6, 3.0
    k = int((x1 - x0) / 0.12)
    for i in range(k):
        x = x0 + (x1 - x0) * (i + 0.5) / k
        boite(bm, V((x, Y_CLOTURE, SOL + 0.6)), ((x1 - x0) / k - 0.003, 0.03, 1.2))
    objet("SET_Cloture_Laterale", bm, [M["bois_gris"]], sans_collision=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    facades(M)
    toit(M)
    salle_a_manger(M)
    jardin_lateral(M)
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[coque] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
