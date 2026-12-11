"""Construit « Le jardin » (pièce 4) dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide (outils et matériaux de
couloir.py), construit le jardin et enregistre Shadow_Jardin.blend.
Ensuite : export_piece.py (PIECE=jardin).

Repère propre au jardin : on sort par la porte de la cuisine (façade
arrière de la maison, x = 15,8), le jardin s'étend vers +x jusqu'à la clôture
de la lisière (x = 27,6) ; la forêt d'Émilie commence derrière. Sol à z = -2,6.
Dans la maison (maison.tscn), la pièce entière est tournée de +90° autour de
la verticale et décalée : x_maison = 10,3 - y, y_maison = x - 3,7 (Blender).
Le pignon est alors la façade arrière de l'aile (x_maison 2,07 à 7,75), avec
la porte de la cuisine et la grande fenêtre du hall.

Ce qu'on y joue (scripts/levels/jardin.gd) :
- on arrive sur la terrasse en glissant sous la porte de la cuisine
  (Entree_Cuisine) ; une traînée de poussière lumineuse (le corps emporté)
  file vers le portillon et montre le chemin (scripts/levels/jardin.gd) ;
- les éclairs viennent de l'est, de l'œil de la tempête au-dessus de la
  forêt (LUM_Eclair_Jardin, piloté par le script) : pendant l'éclat, toute la
  pelouse brûle ; on la traverse d'abri en abri, dans l'ombre que chaque
  chose projette vers la maison (sacs de terreau, cabane, composteur, banc,
  clôture) ;
- la vigne de la pergola abrite la terrasse ;
- au bout, on se glisse sous le portillon (ZONE_Sortie_Foret, flaque seulement).
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_JARDIN_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre, ellipsoide = _c["boite"], _c["cylindre"], _c["ellipsoide"]
orienter, mat, TUILES = _c["orienter"], _c["mat"], _c["TUILES"]
objet, cube, image_teintee, nouveau_fichier = _c["objet"], _c["cube"], _c["image_teintee"], _c["nouveau_fichier"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Jardin.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
SOL = -2.6
X_MAISON, X_PERGOLA, X_CLOTURE = 15.8, 18.0, 27.6
Y_AVANT, Y_FOND = 2.6, 6.6               # bord côté caméra, haie du fond
PORTE = (3.8, 4.6)                       # porte de la cuisine (y)
CHATIERE = (4.1, 4.3, 0.08, 0.3)
JOUR_PORTE = 0.03                        # jour sous la porte
E_PIGNON = 0.05                          # le pignon double le mur de la cuisine
PASSAGE_VIGNE = (5.5, 6.1)               # ouverture dans la vigne (y)
PORTILLON = (4.2, 5.0)
AILE = (2.55, 8.23)                      # largeur de l'aile de la maison (y)
FENETRE_HALL = (7.0, 7.88, 0.55, 3.5)    # grande fenêtre du hall (y, z depuis le sol)
FENETRE_BAIN = (4.2, 5.0, 3.3, 4.5)      # salle de bain, à l'étage
# Éclairs : depuis l'est, assez bas (35°), un peu du sud : l'ombre des
# choses s'allonge vers la maison (-x) et vers la haie (+y).
DIR_ECLAIR = V((-0.801, 0.170, -0.574))


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Enduit" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Enduit"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Enduit_diff", (1.0, 0.95, 0.85))
    M["enduit"] = bpy.data.materials["M_Enduit"]
    M["herbe"] = mat("M_Herbe", (0.07, 0.11, 0.05), 0.95)
    M["dalle"] = mat("M_Dalle", (0.3, 0.29, 0.27), 0.8)
    M["humus"] = mat("M_Humus", (0.06, 0.045, 0.03), 0.95)
    M["feuilles"] = mat("M_Feuillage", (0.05, 0.09, 0.04), 0.9)
    M["vigne"] = mat("M_Vigne", (0.07, 0.1, 0.045), 0.9)
    M["pierre"] = mat("M_Pierre", (0.33, 0.31, 0.28), 0.9)
    M["bois_gris"] = mat("M_Bois_Gris", (0.28, 0.25, 0.21), 0.85)
    M["ecorce"] = mat("M_Ecorce", (0.1, 0.075, 0.055), 0.95)
    M["rouge"] = mat("M_Plastique_Rouge", (0.45, 0.06, 0.04), 0.5)
    M["jaune"] = mat("M_Plastique_Jaune", (0.6, 0.45, 0.08), 0.5)
    M["metal"] = mat("M_Metal_Peint", (0.72, 0.72, 0.7), 0.35, 0.2)
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["vitre"] = M["M_Vitre_Nuit"]
    M["sac"] = mat("M_Sac_Terreau", (0.12, 0.2, 0.1), 0.6)
    TUILES.update({"M_Enduit": 2.0, "M_Herbe": 1.0, "M_Dalle": 0.5})
    return M


# --- Sol, maison, haie -------------------------------------------------------

def sols(M):
    cube("SET_Terrasse", X_MAISON, X_PERGOLA, Y_AVANT, Y_FOND, SOL - 0.1, SOL, M["dalle"])
    cube("SET_Pelouse", X_PERGOLA, X_CLOTURE, 0.0, Y_FOND + 1.5, SOL - 0.1, SOL, M["herbe"])
    cube("SET_Pelouse_Avant", X_MAISON, X_PERGOLA, 0.0, Y_AVANT, SOL - 0.1, SOL, M["herbe"])
    cube("SET_Pelouse_Fond", X_MAISON, X_PERGOLA, Y_FOND, Y_FOND + 1.5, SOL - 0.1, SOL, M["herbe"])
    cube("SET_Sol_Foret", X_CLOTURE, 40.0, -3.0, 14.0, SOL - 0.1, SOL, M["humus"])


def maison(M):
    """Pignon est de la maison (un parement devant le mur de la cuisine), la
    porte de la cuisine et sa chatière (celles de la cuisine, dans la maison)."""
    a, b = PORTE
    g0, g1 = AILE
    f0, f1, fz0, fz1 = FENETRE_HALL
    xm = (X_MAISON, X_MAISON + E_PIGNON)
    cube("SET_Pignon_A", *xm, g0, a, SOL - 0.1, SOL + 5.4, M["enduit"])
    cube("SET_Pignon_B", *xm, b, f0, SOL - 0.1, SOL + 5.4, M["enduit"])
    cube("SET_Pignon_Linteau", *xm, a, b, SOL + 2.05, SOL + 5.4, M["enduit"])
    cube("SET_Pignon_Hall_Bas", *xm, f0, f1, SOL - 0.1, SOL + fz0, M["enduit"])
    cube("SET_Pignon_Hall_Haut", *xm, f0, f1, SOL + fz1, SOL + 5.4, M["enduit"])
    cube("SET_Pignon_C", *xm, f1, g1, SOL - 0.1, SOL + 5.4, M["enduit"])
    sx = (X_MAISON + E_PIGNON, X_MAISON + E_PIGNON + 0.03)
    cube("SET_Soubassement_A", *sx, g0, a, SOL, SOL + 0.3, M["pierre"], sans_collision=1)
    cube("SET_Soubassement_B", *sx, b, f0, SOL, SOL + 0.3, M["pierre"], sans_collision=1)
    cube("SET_Soubassement_C", *sx, f1, g1, SOL, SOL + 0.3, M["pierre"], sans_collision=1)
    cy0, cy1, cz0, cz1 = CHATIERE
    x = X_MAISON - 0.03
    bm = bmesh.new()
    def panneau(ya, yb, za, zb):
        boite(bm, V((x, (ya + yb) / 2, SOL + (za + zb) / 2)), (0.04, yb - ya, zb - za))
    panneau(a, b, JOUR_PORTE, cz0)
    panneau(a, cy0, cz0, cz1)
    panneau(cy1, b, cz0, cz1)
    panneau(a, b, cz1, 1.0)
    panneau(a, 3.9, 1.0, 1.9)
    panneau(4.5, b, 1.0, 1.9)
    panneau(a, b, 1.9, 2.05)
    objet("SET_Porte_Cuisine", bm, [M["M_Porte"]], hors_maison=1)
    cube("SET_Porte_Cuisine_Vitre", x - 0.005, x + 0.005, 3.9, 4.5, SOL + 1.0, SOL + 1.9, M["vitre"],
         sans_ombre=1, non_adherent=1, hors_maison=1)
    cube("SET_Chatiere_Volet", X_MAISON - 0.012, X_MAISON, cy0 + 0.004, cy1 - 0.004, SOL + cz0 + 0.004,
         SOL + cz1 - 0.004, M["blanc"], hors_maison=1)
    # Fenêtre de la salle de bain, noire (tout le monde dort).
    y0, y1, z0, z1 = FENETRE_BAIN
    cube("SET_Fenetre_Bain", X_MAISON + E_PIGNON, X_MAISON + E_PIGNON + 0.02, y0, y1, SOL + z0, SOL + z1, M["vitre"],
         sans_collision=1, sans_ombre=1)
    # Appui de la grande fenêtre du hall.
    cube("SET_Appui_Hall", X_MAISON + E_PIGNON, X_MAISON + E_PIGNON + 0.08, f0 - 0.04, f1 + 0.04,
         SOL + fz0 - 0.04, SOL + fz0, M["pierre"], sans_collision=1)
    # Applique éteinte au-dessus de la porte.
    bm = bmesh.new()
    boite(bm, V((X_MAISON + E_PIGNON + 0.08, b + 0.25, SOL + 2.2)), (0.12, 0.12, 0.2))
    objet("SET_Applique", bm, [M["metal"]], sans_collision=1)


def haie(M):
    bm = bmesh.new()
    n = 14
    for i in range(n):
        x = X_PERGOLA + (X_CLOTURE - X_PERGOLA) * (i + 0.5) / n
        ellipsoide(bm, V((x, Y_FOND + 0.35, SOL + 0.8)), (0.55, 0.42, 0.85), seg=14, anneaux=8)
    objet("SET_Haie", bm, [M["feuilles"]], lisse=True, non_adherent=1)
    # Derrière la terrasse : un muret.
    cube("SET_Muret_Fond", X_MAISON, X_PERGOLA, Y_FOND, Y_FOND + 0.3, SOL, SOL + 0.6, M["pierre"])


# --- Terrasse et pergola ---------------------------------------------------

def pergola(M):
    bm = bmesh.new()
    for x in (16.0, X_PERGOLA - 0.05):
        for y in (Y_AVANT + 0.2, Y_FOND - 0.2):
            boite(bm, V((x, y, SOL + 1.15)), (0.1, 0.1, 2.3))
    for y in (Y_AVANT + 0.2, Y_FOND - 0.2):
        boite(bm, V(((16.0 + X_PERGOLA) / 2, y, SOL + 2.35)), (X_PERGOLA - 15.9, 0.08, 0.12))
    for i in range(6):
        x = 16.0 + (X_PERGOLA - 16.05) * i / 5
        boite(bm, V((x, (Y_AVANT + Y_FOND) / 2, SOL + 2.45)), (0.06, Y_FOND - Y_AVANT, 0.08))
    objet("SET_Pergola", bm, [M["bois_gris"]])
    # Côté est : muret et vigne dense, ouverts sur le passage vers la pelouse.
    p0, p1 = PASSAGE_VIGNE
    for (y0, y1, nom) in [(Y_AVANT + 0.2, p0, "A"), (p1, Y_FOND - 0.2, "B")]:
        cube(f"SET_Muret_Est_{nom}", X_PERGOLA - 0.12, X_PERGOLA, y0, y1, SOL, SOL + 0.6, M["pierre"])
        bm = bmesh.new()
        boite(bm, V((X_PERGOLA - 0.06, (y0 + y1) / 2, SOL + 1.45)), (0.1, y1 - y0, 1.7))
        k = int((y1 - y0) / 0.35)
        for j in range(k):
            yy = y0 + (y1 - y0) * (j + 0.5) / k
            ellipsoide(bm, V((X_PERGOLA - 0.1, yy, SOL + 0.9 + 1.3 * ((j * 37) % 10) / 10)), (0.12, 0.22, 0.25),
                       seg=10, anneaux=6)
        objet(f"SET_Vigne_Est_{nom}", bm, [M["vigne"]], lisse=True, non_adherent=1)
    # Vigne sur le toit (décor : elle laisse passer les éclairs).
    bm = bmesh.new()
    for i in range(18):
        x = 16.1 + 1.8 * ((i * 7) % 18) / 18
        y = Y_AVANT + 0.3 + (Y_FOND - Y_AVANT - 0.6) * ((i * 11) % 18) / 18
        ellipsoide(bm, V((x, y, SOL + 2.5)), (0.35, 0.3, 0.1), seg=10, anneaux=5)
    objet("SET_Vigne_Toit", bm, [M["vigne"]], lisse=True, sans_collision=1, sans_ombre=1)
    # Table et chaises de jardin, un pot.
    bm = bmesh.new()
    boite(bm, V((16.9, 3.45, SOL + 0.72)), (0.9, 0.7, 0.03))
    for dx in (-0.4, 0.4):
        for dy in (-0.3, 0.3):
            cylindre(bm, V((16.9 + dx, 3.45 + dy, SOL + 0.355)), 0.02, 0.02, 0.71, seg=8)
    for cx in (16.25, 17.55):
        boite(bm, V((cx, 3.45, SOL + 0.44)), (0.4, 0.4, 0.03))
        for dx in (-0.17, 0.17):
            for dy in (-0.17, 0.17):
                cylindre(bm, V((cx + dx, 3.45 + dy, SOL + 0.22)), 0.015, 0.015, 0.44, seg=6)
    objet("SET_Salon_Jardin", bm, [M["metal"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((16.2, 6.1, SOL + 0.25)), 0.22, 0.17, 0.5, seg=16)
    objet("SET_Pot", bm, [M["M_Jouet_Rouge"]], lisse=True)
    bm = bmesh.new()
    ellipsoide(bm, V((16.2, 6.1, SOL + 0.75)), (0.3, 0.3, 0.35), seg=12, anneaux=8)
    objet("SET_Pot_Plante", bm, [M["feuilles"]], lisse=True, sans_collision=1)


# --- Les abris de la pelouse -------------------------------------------------

def brouette(M):
    c = V((20.0, 4.9, SOL))
    bm = bmesh.new()
    rot = Matrix.Rotation(math.radians(-8), 4, "Y")
    boite(bm, c + V((0.05, 0, 0.45)), (0.75, 0.55, 0.28), rot=rot)
    for s in (-1, 1):
        a = c + V((-0.6, s * 0.25, 0.5))
        b = c + V((0.3, s * 0.2, 0.2))
        cylindre(bm, (a + b) / 2, 0.018, 0.018, (b - a).length, rot=orienter(b - a, V((0, 0, 1))), seg=8)
        boite(bm, c + V((-0.25, s * 0.2, 0.15)), (0.03, 0.03, 0.3))
    objet("SET_Brouette", bm, [M["metal"]])
    bm = bmesh.new()
    cylindre(bm, c + V((0.42, 0, 0.16)), 0.16, 0.16, 0.07, rot=orienter(V((0, 1, 0))), seg=16)
    objet("SET_Brouette_Roue", bm, [M["ecorce"]], lisse=True)
    # Sacs de terreau empilés à côté : un abri plein (sous la brouette, la
    # lumière passe).
    bm = bmesh.new()
    for (dx, dy, dz, r) in [(0.0, 0.0, 0.11, 4), (0.05, 0.38, 0.11, -6), (0.02, 0.18, 0.33, 3)]:
        boite(bm, c + V((0.75 + dx, -0.35 + dy, dz)), (0.42, 0.36, 0.22), rot=Matrix.Rotation(math.radians(r), 4, "Z"))
    objet("SET_Sacs_Terreau", bm, [M["sac"]])


def cabane(M):
    """Cabane d'enfant en plastique : murs, toit à deux pans, une fenêtre."""
    x0, x1, y0, y1, h = 23.4, 24.2, 3.6, 4.6, 1.05
    bm = bmesh.new()
    e = 0.04
    boite(bm, V(((x0 + x1) / 2, y0 + e / 2, SOL + h / 2)), (x1 - x0, e, h))
    boite(bm, V(((x0 + x1) / 2, y1 - e / 2, SOL + h / 2)), (x1 - x0, e, h))
    boite(bm, V((x1 - e / 2, (y0 + y1) / 2, SOL + h / 2)), (e, y1 - y0, h))
    # Façade ouest : une porte (côté maison).
    boite(bm, V((x0 + e / 2, y0 + 0.2, SOL + h / 2)), (e, 0.4, h))
    boite(bm, V((x0 + e / 2, y1 - 0.2, SOL + h / 2)), (e, 0.4, h))
    boite(bm, V((x0 + e / 2, (y0 + y1) / 2, SOL + h - 0.12)), (e, 0.2, 0.24))
    objet("SET_Cabane", bm, [M["jaune"]])
    bm = bmesh.new()
    for s in (-1, 1):
        r = Matrix.Rotation(math.radians(32 * s), 4, "X")
        boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2 + s * 0.27, SOL + h + 0.17)), (x1 - x0 + 0.12, 0.64, 0.04), rot=r)
    objet("SET_Cabane_Toit", bm, [M["rouge"]])


def composteur(M):
    """Composteur en lattes, entre la cabane et la clôture."""
    x0, x1, y0, y1, h = 24.9, 25.5, 4.3, 4.9, 0.85
    bm = bmesh.new()
    for i in range(7):
        z = 0.06 + (h - 0.1) * i / 6
        boite(bm, V(((x0 + x1) / 2, y0 + 0.02, SOL + z)), (x1 - x0, 0.04, 0.1))
        boite(bm, V(((x0 + x1) / 2, y1 - 0.02, SOL + z)), (x1 - x0, 0.04, 0.1))
        boite(bm, V((x0 + 0.02, (y0 + y1) / 2, SOL + z)), (0.04, y1 - y0, 0.1))
        boite(bm, V((x1 - 0.02, (y0 + y1) / 2, SOL + z)), (0.04, y1 - y0, 0.1))
    objet("SET_Composteur", bm, [M["bois_gris"]])


def banc(M):
    x0, x1, y = 25.8, 26.9, 5.9
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, y, SOL + 0.44)), (x1 - x0, 0.4, 0.04))
    boite(bm, V(((x0 + x1) / 2, y + 0.18, SOL + 0.7)), (x1 - x0, 0.04, 0.4))
    for x in (x0 + 0.08, x1 - 0.08):
        boite(bm, V((x, y, SOL + 0.22)), (0.05, 0.38, 0.44))
    objet("SET_Banc", bm, [M["bois_gris"]])
    # Un ballon et un arrosoir oubliés (décor).
    bm = bmesh.new()
    ellipsoide(bm, V((21.6, 3.3, SOL + 0.11)), (0.11, 0.11, 0.11), seg=14, anneaux=8)
    objet("SET_Ballon", bm, [M["rouge"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((24.9, 5.4, SOL + 0.14)), 0.1, 0.09, 0.28, seg=14)
    objet("SET_Arrosoir", bm, [M["M_Jouet_Sauge"]], lisse=True, sans_collision=1)


def cloture(M):
    """Clôture en planches de la lisière ; le portillon laisse un jour en bas."""
    g0, g1 = PORTILLON
    bm = bmesh.new()
    def planches(y0, y1):
        n = max(1, int((y1 - y0) / 0.12))
        for i in range(n):
            yy = y0 + (y1 - y0) * (i + 0.5) / n
            boite(bm, V((X_CLOTURE, yy, SOL + 0.6)), (0.03, (y1 - y0) / n - 0.003, 1.2))
    planches(Y_AVANT - 0.4, g0)
    planches(g1, Y_FOND + 0.3)
    for z in (0.25, 0.95):
        boite(bm, V((X_CLOTURE + 0.03, (Y_AVANT + Y_FOND) / 2, SOL + z)), (0.03, Y_FOND - Y_AVANT + 0.7, 0.08))
    objet("SET_Cloture", bm, [M["bois_gris"]])
    bm = bmesh.new()
    n = 6
    for i in range(n):
        yy = g0 + (g1 - g0) * (i + 0.5) / n
        boite(bm, V((X_CLOTURE, yy, SOL + 0.11 + 0.5)), (0.03, (g1 - g0) / n - 0.003, 1.0))
    objet("OBJ_Portillon", bm, [M["bois_gris"]], collection="OBJ")


def foret():
    """Les premiers arbres de la forêt (décor : ils ne font pas d'ombre au jeu)."""
    M = {"ecorce": bpy.data.materials["M_Ecorce"], "feuilles": bpy.data.materials["M_Feuillage"]}
    troncs = bmesh.new()
    houppiers = bmesh.new()
    arbres = [(28.6, 3.2, 6.5), (29.4, 6.8, 7.5), (30.6, 4.6, 8.0), (31.8, 1.6, 7.0), (32.5, 8.4, 9.0),
              (33.8, 5.2, 8.5), (35.0, 2.6, 9.5), (36.2, 7.0, 9.0), (29.2, 9.8, 8.0), (34.2, 10.6, 9.0)]
    for (x, y, h) in arbres:
        cylindre(troncs, V((x, y, SOL + h / 2)), 0.22, 0.12, h, seg=10)
        ellipsoide(houppiers, V((x, y, SOL + h * 0.78)), (1.6, 1.6, h * 0.32), seg=14, anneaux=8)
    objet("SET_Foret_Troncs", troncs, [M["ecorce"]], lisse=True, sans_collision=1, sans_ombre=1)
    objet("SET_Foret_Houppiers", houppiers, [M["feuilles"]], lisse=True, sans_collision=1, sans_ombre=1)


def eclair():
    lum = bpy.data.lights.new("LUM_Eclair_Jardin", "SUN")
    lum.color = (0.78, 0.84, 1.0)
    lum.energy = 4.0
    o = bpy.data.objects.new("LUM_Eclair_Jardin", lum)
    o.location = (30.0, 2.0, 6.0)
    o.rotation_euler = DIR_ECLAIR.to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 7.5
    o["brouillard"] = 1.0
    bpy.data.collections["LUM"].objects.link(o)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    empty("Entree_Cuisine", (X_MAISON + 0.3, sum(CHATIERE[:2]) / 2, SOL))
    empty("Oeil_Tempete", (34.0, 14.0, SOL + 9.0))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((X_CLOTURE + 0.45, (Y_AVANT + Y_FOND) / 2, SOL))
                          @ Matrix.Diagonal((0.6, Y_FOND - Y_AVANT + 0.6, 1, 1)))
    objet("ZONE_Sortie_Foret", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/foret.tscn", entree="Entree_Jardin", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    sols(M)
    maison(M)
    haie(M)
    pergola(M)
    brouette(M)
    cabane(M)
    composteur(M)
    banc(M)
    cloture(M)
    foret()
    eclair()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[jardin] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
