"""Construit la cuisine refaite (refonte du 23/12, docs/refonte_maison.md) dans
Shadow_Cuisine_Refonte.blend. Ensuite : export_piece.py (nom déduit du fichier).

    blender -b --factory-startup --python tools/blender/cuisine_refonte.py

On garde de l'ancienne cuisine (cuisine.py) la fenêtre, l'évier, les meubles et
leurs matières. Ce qui change : une seule lumière, le frigo, au ras du sol ; et
rien au milieu de la pièce, pour que l'ombre du seau aille tout droit
jusqu'à la porte de la cave. Les cotes du jeu sont celles du prototype gris
(scripts/prototypes/cuisine_grise.gd) : ce qui fait une ombre utile n'en bouge
pas.

Repère : x_carte = x + 6,4 ; y_carte = y + 2 (tools/plans/carte_maison.py).

    façade :          fenêtre
    ┌────────┬───égouttoir─ÉVIER──────plaque──┐
  PORTE      │        plan de travail         │
  (cave)     └────────────────────────────────┤
    │ (seau dans le placard de gauche)        │
    │buffet  banc     balai     porte ╱ FRIGO │
    │(horloge)  seau   bouteille      ╱(lampe)│
    │        cagette                          │
    └────────────────────────── panier du chat┘
      côté caméra (mur fantôme)

Ce qu'on y joue : scripts/prototypes/cuisine_refonte.gd.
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
B = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "cuisine.py")}
exec(open(B["__file__"], encoding="utf-8").read(), B)
boite, cylindre, ellipsoide, tore, orienter = B["boite"], B["cylindre"], B["ellipsoide"], B["tore"], B["orienter"]
objet, cube, mur_perce, mat = B["objet"], B["cube"], B["mur_perce"], B["mat"]
SORTIE = os.path.join(os.path.dirname(B["SORTIE"]), "Shadow_Cuisine_Refonte.blend")

L, P, H, EP = B["LARGEUR"], B["PROFONDEUR"], B["HAUTEUR"], B["EP"]
# Le plan s'arrête avant la porte de la cave ; le bac se quitte d'un saut.
B["PLAN"] = PLAN = (1.1, L, 3.4, P, 0.9)
B["EVIER"] = (2.1, 2.8, 3.5, 3.85, 0.16)
B["PLACARDS"] = [(1.1, 1.85), (3.05, 3.7)]
PORTE_CAVE = (3.3, 3.9, 2.0)                # y0, y1, hauteur
FRIGO = (3.95, L, 1.35, 2.05, 1.6)          # façade, dos, y0, y1, hauteur
CHARNIERE = V((3.93, 2.05, 0.0))
BATTANT = 0.68
POIGNEE = 0.875             # le milieu de sa poignée (cuisine_grise.gd)
BUFFET = (0.0, 0.46, 0.55, 1.65, 0.8)      # on y saute depuis le banc
PLACARD = (1.1, 1.9, 0.65)                  # x0, x1, haut : le seau y attend
JOUR = 0.015


def materiaux():
    M = B["materiaux"]()
    # Le frigo est à 60 cm de sa lampe : blanc, il brûlerait l'image. Un vieil émail
    # vert pâle : il attire moins l'œil que ce qu'il éclaire.
    M["frigo"] = mat("M_Frigo", (0.19, 0.31, 0.23), 0.4)
    # Le dedans de sa porte, ouverte, prend la lampe de plein fouet : plus sombre encore.
    M["poignee"] = mat("M_Frigo_Poignee", (0.42, 0.29, 0.12), 0.45)      # se lit dans le noir
    M["contre_porte"] = mat("M_Frigo_Porte", (0.075, 0.135, 0.1), 0.6)
    M["balconnet"] = mat("M_Frigo_Balconnet", (0.15, 0.19, 0.17), 0.5)
    M["creme"] = mat("M_Gres", (0.55, 0.52, 0.45), 0.5)
    M["creme_froide"] = mat("M_Lait", (0.3, 0.31, 0.3), 0.4)
    M["confiture"] = mat("M_Confiture", (0.22, 0.04, 0.03), 0.25)
    M["interieur"] = B["_emissif"]("M_Frigo_Fond", (0.2, 0.21, 0.22), 0.6)
    M["bouteille"] = mat("M_Bouteille", (0.03, 0.12, 0.06), 0.12)
    M["zinc"] = mat("M_Zinc", (0.42, 0.45, 0.48), 0.45, 0.6)
    M["cagette"] = mat("M_Cagette", (0.55, 0.4, 0.22), 0.85)
    M["legume"] = mat("M_Potiron", (0.62, 0.25, 0.06), 0.6)
    M["vert"] = mat("M_Poireau", (0.16, 0.32, 0.1), 0.7)
    M["eteinte"] = mat("M_Ampoule_Eteinte", (0.35, 0.33, 0.3), 0.3)
    return M


def gros_oeuvre(M):
    mur = M["mur"]
    cube("SET_Sol", -1.2, L + EP, -EP, P + EP, -0.05, 0.0, M["carrelage"])
    x0, x1, z0, z1 = B["FENETRE"]
    mur_perce("SET_Mur_Fond", ("y", P, P + EP), -1.2, L + EP, -0.05, H, [(x0, x1, z0, z1)], mur)
    cube("SET_Mur_Droit", L, L + EP, -EP, P, -0.05, H, mur)
    a, b, h = PORTE_CAVE
    mur_perce("SET_Mur_Gauche", ("x", -EP, 0.0), -EP, P, -0.05, H, [(a, b, -0.05, h)], mur)
    cube("SET_Mur_Avant_Fantome", -EP, L + EP, -EP, 0.0, -0.05, H, mur, fantome=1)
    cube("SET_Plafond", -1.2, L + EP, -EP, P + EP, H, H + 0.05, mur, fantome=1)
    # Le palier de la cave, derrière la porte : le noir.
    cube("SET_Palier_Fond", -1.1, -1.0, 3.1, P, -0.05, H, mur)
    cube("SET_Palier_Cote", -1.1, -EP, 3.03, 3.13, -0.05, H, mur)
    bm = bmesh.new()
    for (xa, xb, ya, yb) in ((0, 0.015, 0, BUFFET[2]), (0, 0.015, BUFFET[3], a - 0.06), (L - 0.015, L, 0, FRIGO[2]),
                             (L - 0.015, L, FRIGO[3], PLAN[2])):
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, 0.04)), (xb - xa, yb - ya, 0.08))
    boite(bm, V((0.55, P - 0.0075, 0.04)), (1.1, 0.015, 0.08))
    objet("SET_Plinthes", bm, [M["M_Plinthe"]], sans_collision=1)


def porte_cave(M):
    """Fermée ; son jour est trop fin pour la flaque. On s'y étire."""
    a, b, h = PORTE_CAVE
    cube("OBJ_Porte_Cave", -0.05, 0.0, a, b, JOUR, h, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (za, zb) in ((0.16, 0.86), (1.02, 1.86)):                       # deux panneaux
        for (ya, yb, z0, z1) in ((a + 0.09, b - 0.09, za, za + 0.025), (a + 0.09, b - 0.09, zb - 0.025, zb),
                                 (a + 0.09, a + 0.115, za, zb), (b - 0.115, b - 0.09, za, zb)):
            boite(bm, V((0.005, (ya + yb) / 2, (z0 + z1) / 2)), (0.012, yb - ya, z1 - z0))
    objet("OBJ_Porte_Cave_Moulures", bm, [M["M_Porte"]], collection="OBJ", sans_collision=1)
    bm = bmesh.new()
    for (ya, yb, za, zb) in ((a - 0.06, a, 0, h + 0.06), (b, b + 0.06, 0, h + 0.06), (a - 0.06, b + 0.06, h, h + 0.06)):
        boite(bm, V((0.01, (ya + yb) / 2, (za + zb) / 2)), (0.035, yb - ya, zb - za))
    objet("SET_Porte_Cave_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.02, a + 0.07, 1.0)), 0.026, 0.026, 0.01, rot=orienter(V((1, 0, 0))), seg=18)
    cylindre(bm, V((0.035, a + 0.07, 1.0)), 0.01, 0.01, 0.05, rot=orienter(V((1, 0, 0))), seg=10)
    ellipsoide(bm, V((0.065, a + 0.07, 1.0)), (0.022, 0.028, 0.028), seg=16, anneaux=8)
    objet("OBJ_Porte_Cave_Poignee", bm, [M["M_Laiton_Vieux"]], collection="OBJ", sans_collision=1, lisse=True)


def plan_de_travail(M):
    """L'évier, la plaque et les placards de l'ancienne cuisine. La hotte
    n'éclaire plus."""
    B["plan_de_travail"](M)
    bpy.data.objects.remove(bpy.data.objects["LUM_Hotte"])
    bpy.data.objects["SET_Hotte_Ampoule"].data.materials[0] = M["eteinte"]
    bpy.data.objects.remove(bpy.data.objects["OBJ_Interrupteur_Hotte"])
    # Un socle d'aplomb : la flaque ne se cache pas sous les meubles.
    bpy.data.objects.remove(bpy.data.objects["SET_Meubles_Socle"])
    c0, c1, hc = PLACARD
    cube("SET_Meubles_Socle", c1, L, PLAN[2], P, 0.0, 0.1, M["noir"])
    # Un placard creux, à gauche de l'évier : le bas du meuble s'arrête à lui.
    zb = PLAN[4] - 0.04 - B["EVIER"][4]
    bpy.data.objects.remove(bpy.data.objects["SET_Meubles_Bas"])
    cube("SET_Meubles_Bas", c1, L, PLAN[2], P, 0.1, zb, M["facade"])
    cube("SET_Placard_Cote", c0, c0 + 0.02, PLAN[2], P, 0.0, zb, M["facade"])
    o = bpy.data.objects["SET_Meubles_Poignees"]
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x + o.location.x < c1 + 0.1], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    placard_porte(M)
    # Les portes des meubles bas : des cadres rapportés.
    bm = bmesh.new()
    n, p0, p1 = 6, *B["PLAQUE"]
    for i in range(n):
        xa, xb = PLAN[0] + (L - PLAN[0]) * i / n + 0.03, PLAN[0] + (L - PLAN[0]) * (i + 1) / n - 0.03
        if xb > p0 and xa < p1 or xb < c1:
            continue
        xa = max(xa, c1 + 0.03)
        for (u0, u1, z0, z1) in ((xa, xb, 0.14, 0.18), (xa, xb, 0.62, 0.66), (xa, xa + 0.04, 0.14, 0.66), (xb - 0.04, xb, 0.14, 0.66)):
            boite(bm, V(((u0 + u1) / 2, PLAN[2] - 0.003, (z0 + z1) / 2)), (u1 - u0, 0.01, z1 - z0))
    objet("SET_Meubles_Cadres", bm, [M["facade"]], sans_collision=1)
    # Sur le plan, contre la crédence : ce qui reste d'un repas.
    h = PLAN[4]
    bm = bmesh.new()
    cylindre(bm, V((4.02, 3.7, h + 0.1)), 0.13, 0.13, 0.19, seg=24)
    cylindre(bm, V((4.02, 3.7, h + 0.2)), 0.135, 0.135, 0.012, seg=24)
    ellipsoide(bm, V((4.02, 3.7, h + 0.215)), (0.02, 0.02, 0.018), seg=10, anneaux=6)
    objet("SET_Faitout", bm, [M["inox"]], lisse=True)
    cube("SET_Planche", 3.1, 3.36, 3.95, 3.97, h, h + 0.34, M["M_Bois_Meuble"])
    bm = bmesh.new()
    for x, hb in ((3.46, 0.18), (3.6, 0.14)):
        cylindre(bm, V((x, 3.88, h + hb / 2)), 0.05, 0.05, hb, seg=16)
        cylindre(bm, V((x, 3.88, h + hb + 0.01)), 0.052, 0.052, 0.02, seg=16, mi=1)
    objet("SET_Bocaux", bm, [M["creme"], M["M_Bois_Meuble"]], lisse=True)


def frigo(M):
    """La caisse, ouverte vers -x, et sa porte, à part : son origine est sur la
    charnière, fermée ; le jeu l'ouvre. La lampe est au ras du sol, dans le bac :
    les clayettes ne lui font pas d'ombre."""
    x0, x1, y0, y1, h = FRIGO
    e, ym = 0.04, (y0 + y1) / 2
    bm = bmesh.new()
    boite(bm, V((x1 - 0.02, ym, h / 2)), (0.04, y1 - y0, h))
    for y in (y0 + e / 2, y1 - e / 2):
        boite(bm, V(((x0 + x1) / 2, y, h / 2)), (x1 - x0, e, h))
    boite(bm, V(((x0 + x1) / 2, ym, h - e / 2)), (x1 - x0, y1 - y0, e))
    boite(bm, V(((x0 + x1) / 2, ym, 0.025)), (x1 - x0, y1 - y0, 0.05))
    objet("SET_Frigo_Caisse", bm, [M["frigo"]])
    cube("SET_Frigo_Interieur", x1 - 0.05, x1 - 0.04, y0 + e, y1 - e, 0.05, h - e, M["interieur"], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()                                    # les parois, côté lampe, du ton de la contre-porte
    for y in (y0 + e + 0.002, y1 - e - 0.002):
        boite(bm, V(((x0 + x1) / 2 - 0.018, y, h / 2)), (x1 - x0 - 0.04, 0.004, h - 2 * e))
    objet("SET_Frigo_Parois", bm, [M["contre_porte"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for z in (0.62, 0.92, 1.22):
        boite(bm, V(((x0 + x1) / 2 + 0.03, ym, z)), (x1 - x0 - 0.14, y1 - y0 - 2 * e, 0.008))
    objet("SET_Frigo_Clayettes", bm, [M["frigo"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    cylindre(bm, V((x0 + 0.2, y0 + 0.16, 0.75)), 0.045, 0.045, 0.24, seg=14)
    boite(bm, V((x0 + 0.22, y1 - 0.2, 0.69)), (0.14, 0.18, 0.12), mi=1)
    ellipsoide(bm, V((x0 + 0.2, y0 + 0.2, 0.97)), (0.09, 0.09, 0.05), seg=16, anneaux=8, mi=2)
    objet("SET_Frigo_Restes", bm, [M["creme"], M["M_Jouet_Moutarde"], M["torchon"]], sans_collision=1, sans_ombre=1, lisse=True)

    bm = bmesh.new()                                    # 4 cm, bombée côté pièce
    yb = 0.03 - BATTANT - 0.03
    boite(bm, V((0, (0.03 + yb) / 2 - 0.015, 0.805)), (0.04, 0.03 - yb, 1.59), mi=1)
    boite(bm, V((-0.022, (0.03 + yb) / 2 - 0.015, 0.805)), (0.01, 0.03 - yb - 0.05, 1.53))
    porte = objet("OBJ_Frigo_Porte", bm, [M["frigo"], M["contre_porte"]], collection="OBJ", sans_collision=1)
    # Côté froid : trois balconnets et ce qu'on y range. Ils ne font pas d'ombre.
    bm = bmesh.new()
    ym, lg = (0.03 + yb) / 2 - 0.015, 0.03 - yb - 0.12
    for z in (0.3, 0.72, 1.14):
        boite(bm, V((0.062, ym, z)), (0.084, lg, 0.012))
        boite(bm, V((0.1, ym, z + 0.045)), (0.008, lg, 0.05))
        for s in (-1, 1):
            boite(bm, V((0.062, ym + s * lg / 2, z + 0.035)), (0.084, 0.008, 0.07))
    for (y, z, r, h) in ((-0.17, 0.306, 0.032, 0.25), (-0.26, 0.306, 0.032, 0.25), (-0.5, 0.726, 0.03, 0.12), (-0.42, 0.726, 0.03, 0.12)):
        cylindre(bm, V((0.062, y, z + h / 2)), r, r * 0.75, h, seg=14, mi=1 if h > 0.2 else 2)
    for i in range(4):
        ellipsoide(bm, V((0.062, -0.15 - 0.055 * i, 1.175)), (0.021, 0.021, 0.028), seg=12, anneaux=8, mi=1)
    boite(bm, V((0.062, -0.46, 1.172)), (0.05, 0.11, 0.05), mi=3)
    balconnets = objet("OBJ_Frigo_Balconnets", bm, [M["balconnet"], M["creme_froide"], M["confiture"], M["M_Jouet_Moutarde"]],
                       collection="OBJ", sans_collision=1, sans_ombre=1)
    bm = bmesh.new()                                    # la poignée, au milieu de la porte : trois fois plus haut qu'elle
    y = -(BATTANT - 0.07)
    cylindre(bm, V((-0.058, y, POIGNEE)), 0.011, 0.011, 0.34, seg=12)
    for z in (POIGNEE - 0.14, POIGNEE + 0.14):
        cylindre(bm, V((-0.04, y, z)), 0.009, 0.009, 0.04, rot=orienter(V((1, 0, 0))), seg=10)
    poignee = objet("OBJ_Frigo_Poignee", bm, [M["poignee"]], collection="OBJ", sans_collision=1, lisse=True)
    bm = bmesh.new()                                    # le dessin et ses aimants
    boite(bm, V((-0.029, -0.3, 1.12)), (0.003, 0.2, 0.26))
    for (yy, z, mi) in ((-0.3, 1.25, 1), (-0.5, 1.3, 2), (-0.14, 0.95, 3), (-0.47, 0.98, 1)):
        boite(bm, V((-0.033, yy, z)), (0.008, 0.035, 0.035), mi=mi)
    dessin = objet("OBJ_Frigo_Dessin", bm, [M["M_Papier"], M["M_Jouet_Rouge"], M["M_Jouet_Moutarde"], M["M_Livre_Bleu"]],
                   collection="OBJ", sans_collision=1, sans_ombre=1)
    for o in (porte, balconnets, poignee, dessin):
        o.location = CHARNIERE


def placard_porte(M):
    """Sa porte, à part : l'origine sur la charnière, à droite. Le jour dessous
    est celui de la porte de la cave."""
    c0, c1, hc = PLACARD
    lg = c1 - c0 - 0.02
    bm = bmesh.new()
    boite(bm, V((-lg / 2 - 0.01, 0.01, (hc + JOUR) / 2)), (lg, 0.02, hc - JOUR))
    a, b_, z0, z1 = -lg + 0.02, -0.04, 0.06, hc - 0.04
    for (u0, u1, v0, v1) in ((a, b_, z0, z0 + 0.04), (a, b_, z1 - 0.04, z1), (a, a + 0.04, z0, z1), (b_ - 0.04, b_, z0, z1)):
        boite(bm, V(((u0 + u1) / 2, -0.003, (v0 + v1) / 2)), (u1 - u0, 0.01, v1 - v0))
    boite(bm, V((-lg + 0.09, -0.014, hc - 0.1)), (0.012, 0.012, 0.1), mi=1)
    o = objet("OBJ_Placard_Porte", bm, [M["facade"], M["inox"]], collection="OBJ", sans_collision=1)
    o.location = (c1, PLAN[2] - 0.025, 0.0)


def banc(M):
    """Un petit banc d'enfant : une marche. Ses pieds sont trop fins pour faire
    une ombre utile ; il n'en fait donc pas du tout."""
    bm = bmesh.new()
    boite(bm, V((0, 0, 0.385)), (0.3, 0.24, 0.03))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cylindre(bm, V((sx * 0.12, sy * 0.09, 0.185)), 0.012, 0.015, 0.37, seg=10)
        boite(bm, V((sx * 0.12, 0, 0.15)), (0.014, 0.17, 0.016))
    boite(bm, V((0, 0, 0.15)), (0.23, 0.014, 0.016))
    o = objet("OBJ_Banc", bm, [M["M_Bois_Meuble"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    o.location = (0.9, 2.3, 0.0)


def balai(M):
    """Un balai appuyé au plan de travail. La brosse, au sol, fait un petit
    abri ; le manche, tout fin, un trait d'ombre jusque sous la porte du
    placard : trop mince pour la flaque, juste assez pour elle étirée."""
    pied, appui = V((2.7, 2.45, 0.06)), V((2.15, 3.385, 0.9))
    axe = appui - pied
    travers = V((0.47, 0.88, 0.0)).normalized()     # la brosse, face à la lampe
    tour = Matrix.Rotation(math.atan2(travers.y, travers.x), 4, "Z")
    bm = bmesh.new()
    boite(bm, V((pied.x, pied.y, 0.055)), (0.32, 0.05, 0.03), rot=tour)
    cylindre(bm, pied + axe * 0.62, 0.012, 0.012, axe.length * 1.24, rot=orienter(axe), seg=12)
    objet("SET_Balai", bm, [M["M_Bois_Meuble"]])
    bm = bmesh.new()
    boite(bm, V((pied.x, pied.y, 0.02)), (0.31, 0.045, 0.04), rot=tour)
    objet("SET_Balai_Brosse", bm, [M["cagette"]])


def dans_le_faisceau(M):
    """Trois objets dont l'ombre s'allonge quand le frigo s'ouvre. Aucune ne va
    vers la porte de la cave : mêmes places, mêmes tailles qu'au prototype."""
    c = V((2.5, 1.35, 0))
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.1)), 0.045, 0.045, 0.2, seg=18)
    cylindre(bm, c + V((0, 0, 0.225)), 0.045, 0.016, 0.05, seg=18)
    cylindre(bm, c + V((0, 0, 0.28)), 0.016, 0.015, 0.08, seg=14)
    objet("SET_Bouteille", bm, [M["bouteille"]], lisse=True)
    # Une cagette de légumes.
    x0, x1, y0, y1 = 1.4, 1.65, 0.7, 0.95
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, 0.01)), (x1 - x0, y1 - y0, 0.02))
    for z in (0.05, 0.115, 0.18):
        for y in (y0 + 0.006, y1 - 0.006):
            boite(bm, V(((x0 + x1) / 2, y, z)), (x1 - x0, 0.012, 0.055))
        for x in (x0 + 0.006, x1 - 0.006):
            boite(bm, V((x, (y0 + y1) / 2, z)), (0.012, y1 - y0, 0.055))
    for x in (x0 + 0.02, x1 - 0.02):
        for y in (y0 + 0.02, y1 - 0.02):
            boite(bm, V((x, y, 0.105)), (0.02, 0.02, 0.21))
    objet("SET_Cagette", bm, [M["cagette"]])
    bm = bmesh.new()
    ellipsoide(bm, V((1.47, 0.78, 0.15)), (0.065, 0.065, 0.055), seg=18, anneaux=8)
    ellipsoide(bm, V((1.58, 0.86, 0.15)), (0.055, 0.055, 0.05), seg=18, anneaux=8)
    cylindre(bm, V((1.47, 0.88, 0.17)), 0.016, 0.012, 0.2, rot=orienter(V((0.9, -0.2, 0.35))), seg=10, mi=1)
    objet("SET_Legumes", bm, [M["legume"], M["vert"]], lisse=True)
    # Un seau de zinc : dessiné ici, le jeu le range dans le placard (_seau).
    c = V((1.3, 1.6, 0))
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.15)), 0.075, 0.09, 0.3, seg=26)
    for z in (0.09, 0.2):
        cylindre(bm, c + V((0, 0, z)), 0.075 + 0.05 * z + 0.004, 0.075 + 0.05 * z + 0.004, 0.008, seg=26)
    objet("SET_Seau", bm, [M["zinc"]], lisse=True)
    bm = bmesh.new()                                    # un chiffon, dedans
    for (dx, dy, rr) in ((0.0, 0.0, 0.06), (0.035, 0.02, 0.04), (-0.03, 0.025, 0.035)):
        ellipsoide(bm, c + V((dx, dy, 0.295)), (rr, rr * 0.8, 0.025), seg=16, anneaux=8)
    objet("SET_Serpilliere", bm, [M["M_Livre_Bleu"]], sans_collision=1, sans_ombre=1, lisse=True)


def buffet(M):
    x0, x1, y0, y1, h = BUFFET
    cube("SET_Buffet", x0, x1, y0, y1, 0.0, h - 0.03, M["facade"])
    cube("SET_Buffet_Plateau", x0, x1 + 0.02, y0 - 0.02, y1 + 0.02, h - 0.03, h, M["M_Bois_Meuble"])
    bm = bmesh.new()
    ym = (y0 + y1) / 2
    for (ya, yb) in ((y0 + 0.03, ym - 0.015), (ym + 0.015, y1 - 0.03)):
        for (za, zb) in ((0.08, 0.52), (0.57, h - 0.05)):
            for (u0, u1, v0, v1) in ((ya, yb, za, za + 0.04), (ya, yb, zb - 0.04, zb), (ya, ya + 0.04, za, zb), (yb - 0.04, yb, za, zb)):
                boite(bm, V((x1 + 0.004, (u0 + u1) / 2, (v0 + v1) / 2)), (0.012, u1 - u0, v1 - v0))
    objet("SET_Buffet_Cadres", bm, [M["facade"]], sans_collision=1)
    bm = bmesh.new()
    for (y, z) in ((ym - 0.06, 0.34), (ym + 0.06, 0.34), ((y0 + ym) / 2, 0.66), ((ym + y1) / 2, 0.66)):
        ellipsoide(bm, V((x1 + 0.018, y, z)), (0.014, 0.014, 0.014), seg=12, anneaux=6)
    objet("SET_Buffet_Boutons", bm, [M["M_Laiton_Vieux"]], sans_collision=1, lisse=True)
    # Dessus : des assiettes, une coupe de fruits.
    bm = bmesh.new()
    for k in range(5):
        cylindre(bm, V((0.22, 0.74, h + 0.008 + 0.014 * k)), 0.09, 0.12, 0.012, seg=28)
    objet("SET_Assiettes", bm, [M["blanc"]], lisse=True)
    c = V((0.24, 1.42, h))
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.035)), 0.07, 0.13, 0.07, seg=24)
    for (dx, dy, r, mi) in ((0, 0, 0.045, 1), (0.06, 0.03, 0.04, 2), (-0.05, 0.04, 0.042, 1), (0.02, -0.06, 0.038, 2)):
        ellipsoide(bm, c + V((dx, dy, 0.085)), (r, r, r * 0.95), seg=14, anneaux=8, mi=mi)
    objet("SET_Coupe", bm, [M["creme"], M["M_Jouet_Rouge"], M["M_Jouet_Moutarde"]], lisse=True)
    # L'horloge, au-dessus : dix heures dix.
    c = V((0.025, ym, 1.72))
    bm = bmesh.new()
    cylindre(bm, c, 0.17, 0.17, 0.05, rot=orienter(V((1, 0, 0))), seg=36)
    cylindre(bm, c + V((0.026, 0, 0)), 0.148, 0.148, 0.004, rot=orienter(V((1, 0, 0))), seg=36, mi=1)
    for a, lg in ((math.radians(-50), 0.08), (math.radians(60), 0.115)):
        d = V((0, math.sin(a), math.cos(a)))
        boite(bm, c + V((0.031, 0, 0)) + d * lg / 2, (0.004, 0.009, lg), rot=Matrix.Rotation(-a, 4, "X"), mi=2)
    for i in range(12):
        a = i * math.pi / 6
        boite(bm, c + V((0.03, math.sin(a) * 0.125, math.cos(a) * 0.125)), (0.003, 0.01, 0.01), mi=2)
    objet("SET_Horloge", bm, [M["M_Cadre"], M["M_Papier"], M["noir"]], sans_collision=1)


def murs_habites(M):
    """Le calendrier des postes et un tablier, entre le frigo et le plan ; une
    étagère près de la porte de la cave ; le panier du chat, vide."""
    x = L
    cube("SET_Calendrier", x - 0.006, x, 2.95, 3.23, 1.3, 1.7, M["M_Papier"], sans_collision=1, sans_ombre=1)
    cube("SET_Calendrier_Image", x - 0.008, x - 0.006, 2.98, 3.2, 1.5, 1.67, M["M_Jouet_Sauge"], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for i in range(3):
        cylindre(bm, V((x - 0.03, 2.28 + 0.18 * i, 1.55)), 0.009, 0.012, 0.06, rot=orienter(V((1, 0, 0))), seg=10)
    boite(bm, V((x - 0.008, 2.46, 1.55)), (0.016, 0.52, 0.07))
    objet("SET_Pateres", bm, [M["M_Bois_Meuble"]], sans_collision=1)
    bm = bmesh.new()                                    # le tablier pend en plis
    haut = [bm.verts.new((x - 0.035 - 0.012 * math.sin(i * 1.9), 2.46 + (i / 10 - 0.5) * 0.1, 1.53)) for i in range(11)]
    bas = [bm.verts.new((x - 0.04 - 0.02 * math.sin(i * 1.9), 2.46 + (i / 10 - 0.5) * 0.34, 0.86)) for i in range(11)]
    for i in range(10):
        bm.faces.new((haut[i], haut[i + 1], bas[i + 1], bas[i]))
    r = bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    objet("SET_Tablier", bm, [M["torchon"]], sans_collision=1, lisse=True)
    cube("SET_Etagere", 0.0, 0.16, 1.95, 2.95, 1.5, 1.525, M["M_Bois_Meuble"], sans_collision=1)
    bm = bmesh.new()
    for (y, rr, hh, mi) in ((2.05, 0.05, 0.16, 0), (2.18, 0.05, 0.13, 1), (2.31, 0.045, 0.11, 0), (2.62, 0.06, 0.2, 2), (2.8, 0.045, 0.12, 1)):
        cylindre(bm, V((0.08, y, 1.525 + hh / 2)), rr, rr, hh, seg=18, mi=mi)
    objet("SET_Etagere_Pots", bm, [M["creme"], M["M_Jouet_Moutarde"], M["zinc"]], sans_collision=1, lisse=True)
    p = V((4.2, 0.55, 0.0))
    bm = bmesh.new()
    tore(bm, p + V((0, 0, 0.05)), 0.2, 0.05, V((0, 0, 1)), seg=28, seg2=10)
    cylindre(bm, p + V((0, 0, 0.012)), 0.21, 0.21, 0.024, seg=28)
    ellipsoide(bm, p + V((0, 0, 0.035)), (0.17, 0.17, 0.025), seg=24, anneaux=8, mi=1)
    objet("SET_Panier_Chat", bm, [M["osier"], M["coussin"]], sans_collision=1, lisse=True)


def egouttoir(M):
    """À gauche de l'évier ; ce que l'ancienne fonction pose ailleurs s'en va."""
    B["vaisselle"](M)
    bpy.data.objects["SET_Egouttoir_Tasses"].data.materials[0] = M["creme"]
    for nom in ("SET_Coupe", "SET_Fruits", "SET_Gamelle", "SET_Corbeille"):
        bpy.data.objects.remove(bpy.data.objects[nom])


def reperes():
    """Le bout du bec : d'où sort l'ombre (scripts/prototypes/robinet.gd)."""
    x0, x1, y0, y1, _ = B["EVIER"]
    o = bpy.data.objects.new("Bec_Robinet", None)
    o.location = ((x0 + x1) / 2, (y0 + y1) / 2, PLAN[4] + 0.27)
    bpy.data.collections["MARK"].objects.link(o)


def construire():
    B["nouveau_fichier"]()
    M = materiaux()
    gros_oeuvre(M)
    porte_cave(M)
    B["fenetre"](M)
    plan_de_travail(M)
    egouttoir(M)
    frigo(M)
    banc(M)
    balai(M)
    dans_le_faisceau(M)
    buffet(M)
    murs_habites(M)
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[cuisine_refonte] enregistré :", len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
