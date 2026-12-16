"""Construit « Le jardin » (l'examen de la maison) dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (outils de couloir.py), construit le jardin et enregistre
Shadow_Jardin.blend. Ensuite : export_piece.py (PIECE=jardin).

Conception : docs/maison_tutoriel.md (« Jardin : l'examen »). Le jardin
avant, dans son propre repère : la façade de la maison à y = 0 (la
caméra, de côté, la voit au bord droit du plan), la porte d'entrée au milieu ; le
jardin s'étend vers +y jusqu'à la clôture et son portillon (Y_CLOTURE), la
forêt derrière. Sol à z = 0, x = 0 à LARGEUR.

    forêt (l'œil de la tempête), plus bas : le fossé
    ┄┄┄┄┄┄┄┄┄┄┄┄┄┄ bande d'herbe : la sortie ┄┄┄┄┄┄┄┄┄┄┄┄┄┄
    ┌───────┤portillon├──────── clôture ──────── haie ────┐  y = Y_CLOTURE
    │        niche                                         │
    │                                  nain                │
    │                                                      │
    │                     balançoire (portique en bois)    │
    │                         brouette                     │
    │                                             arbre    │
    │                 ░perron░ banc       (branche)        │
    └──────────────── PORTE ─── projecteur ────────────────┘  y = 0, façade
    caméra : de côté, à gauche (x < 0), en travelling le long de y

Le parcours (scripts/pieces/jardin.gd, tests/test_jardin.gd) : dans le
noir, de la porte à la brouette ; au projecteur, on s'étire de la brouette
le long du portique jusque devant la niche ; dans le noir, à la niche ; au
projecteur, on s'étire de la niche sous le portillon.

Les lumières (scripts/pieces/jardin.gd les pilote) :
- le projecteur à détecteur, sur la façade, en hauteur et en biais : solaire,
  il ne dépend d'aucun circuit ; une branche agitée par le vent le déclenche
  par rafales. Il étire les ombres vers le portillon ;
- les éclairs, depuis la forêt : pendant l'éclat, tout ce qui est à
  découvert brûle ;
- la lampe du perron est éteinte (fusible sur le salon) : un simple décor.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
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
mur_perce = _c["mur_perce"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Jardin.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
LARGEUR = 11.0
Y_CLOTURE = 12.0
EP = 0.25                                  # épaisseur de la façade
HAUTEUR_FACADE = 5.6
PORTE = (5.6, 6.5, 2.1)                    # x0, x1, hauteur : la porte d'entrée (celle du hall)
JOUR_PORTE = 0.062                         # sous la porte d'entrée (celle du hall)
JOUR_PORTILLON = 0.1                       # sous le portillon : la flaque, plus grande dehors (0,0675 à l'échelle 0,225), y passe
PERRON = (5.0, 8.1, 1.4)                   # x0, x1, profondeur
BANC = (6.7, 7.8, 0.14, 0.52, 0.45)        # x0, x1, y0, y1, hauteur de l'assise (à droite de la porte)
PORTILLON = (2.6, 3.4)                     # x0, x1 dans la clôture
HAUTEUR_CLOTURE = 1.1
# Le projecteur, sur la façade, à droite de la porte, en hauteur ; il vise
# la pelouse en biais, vers le portillon.
PROJECTEUR = V((8.4, 0.3, 4.2))
VISE_PROJECTEUR = V((4.2, 7.5, 0.0))
ENERGIE_PROJECTEUR = 40.0
# Ce qui fait de l'ombre, du perron au portillon.
BALANCOIRE = V((8.25, 4.45, 0.0))          # centre du portique (barre le long de x)
BROUETTE = V((7.2, 2.9, 0.0))              # le premier abri, à 2,5 m du banc ; un pied du portique dans son ombre
NAIN = V((8.8, 8.0, 0.0))
NICHE = V((3.67, 10.54, 0.0))              # la niche du chien, près du portillon : son ombre passe dessous ; ouverte vers la maison
HAIE = (7.6, 10.8, Y_CLOTURE - 0.9, Y_CLOTURE - 0.1, 1.3)  # x0, x1, y0, y1, hauteur : contre la clôture, à droite, loin du portillon (son ombre ne rejoint pas le passage)
ARBRE = V((10.6, 4.0, 0.0))                 # sa branche passe devant le détecteur
# Les éclairs : depuis la forêt, haut, un peu de la droite ; les choses
# jettent une ombre courte vers la maison.
DIR_ECLAIR = V((-0.25, -0.55, -0.8))


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Facade" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Facade"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Facade_diff", (1.0, 0.95, 0.85))
    M["facade"] = bpy.data.materials["M_Facade"]
    M["herbe"] = mat("M_Herbe", (0.07, 0.11, 0.05), 0.95)
    M["dalle"] = mat("M_Dalle", (0.3, 0.29, 0.27), 0.8)
    M["humus"] = mat("M_Humus", (0.06, 0.045, 0.03), 0.95)
    M["feuilles"] = mat("M_Feuillage", (0.05, 0.09, 0.04), 0.9)
    M["haie"] = mat("M_Haie", (0.04, 0.08, 0.035), 0.9)
    M["pierre"] = mat("M_Pierre", (0.33, 0.31, 0.28), 0.9)
    M["bois_gris"] = mat("M_Bois_Gris", (0.28, 0.25, 0.21), 0.85)
    M["ecorce"] = mat("M_Ecorce", (0.1, 0.075, 0.055), 0.95)
    M["rouge"] = mat("M_Plastique_Rouge", (0.45, 0.06, 0.04), 0.5)
    M["metal"] = mat("M_Metal_Peint", (0.55, 0.56, 0.55), 0.5, 0.3)
    M["metal_vert"] = mat("M_Metal_Vert", (0.12, 0.22, 0.14), 0.5, 0.3)
    M["tuile"] = mat("M_Tuile", (0.25, 0.1, 0.07), 0.8)
    M["plastique_noir"] = mat("M_Plastique_Noir", (0.03, 0.03, 0.035), 0.5)
    M["vitre"] = M["M_Vitre_Nuit"]
    TUILES.update({"M_Facade": 2.0, "M_Herbe": 1.0, "M_Dalle": 0.5})
    return M


def _lumiere(nom, genre, p, direction, couleur, taille, flou, **props):
    """Lumière du jeu (`lumiere` = 1 : groupe shadow_light) ; `props` :
    energie, portee, attenuation, brouillard (piece_post_import.gd)."""
    lum = bpy.data.lights.new(nom, genre)
    lum.color = couleur
    lum.energy = 20
    if genre == "SPOT":
        lum.spot_size = math.radians(taille)
        lum.spot_blend = flou
    o = bpy.data.objects.new(nom, lum)
    o.location = p
    if direction is not None:
        o.rotation_euler = V(direction).to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    for k, v in props.items():
        o[k] = v
    bpy.data.collections["LUM"].objects.link(o)
    return o


# --- Sol, façade, perron ------------------------------------------------------

def sols(M):
    L = LARGEUR
    cube("SET_Pelouse", -1.0, L + 1.0, 0.0, Y_CLOTURE + 0.9, -0.2, 0.0, M["herbe"])
    # Passé la clôture, une bande d'herbe puis le fossé (15 cm) au bord de la
    # forêt : « s'étirer » n'explore pas au-delà (plus bas qu'une marche),
    # sinon l'ombre des piquets, qui couvre toute la lisière, se calcule trop
    # longtemps.
    cube("SET_Sol_Foret", -6.0, L + 6.0, Y_CLOTURE + 0.9, Y_CLOTURE + 14.0, -0.3, -0.15, M["humus"])
    # L'allée : des pas japonais du perron au portillon (décor, à ras).
    a = V(((PERRON[0] + PERRON[1]) / 2 - 0.6, PERRON[2] + 0.4, 0.0))
    b = V(((PORTILLON[0] + PORTILLON[1]) / 2, Y_CLOTURE - 0.5, 0.0))
    bm = bmesh.new()
    n = 14
    for i in range(n + 1):
        p = a.lerp(b, i / n) + V((0.12 * math.sin(i * 1.7), 0.0, 0.006))
        cylindre(bm, p, 0.22, 0.22, 0.012, seg=10)
    objet("SET_Allee", bm, [M["dalle"]], sans_collision=1, sans_ombre=1)


def facade(M):
    """La façade (côté caméra : elle ne fait que de l'ombre), la porte
    d'entrée et son jour, le perron et sa lampe éteinte, le banc."""
    L, H = LARGEUR, HAUTEUR_FACADE
    x0, x1, h = PORTE
    # La façade, percée de la porte (la caméra, de côté, la voit), et
    # l'avancée du toit.
    mur_perce("SET_Facade", ("y", -EP, 0.0), -1.0, L + 1.0, -0.1, H, [(x0, x1, -0.1, h)], M["facade"])
    cube("SET_Toit", -1.0, L + 1.0, -3.0, 0.6, H, H + 0.2, M["tuile"])
    # La porte, vue du dehors (fermée, le jour dessous), et le sol du hall.
    cube("OBJ_Porte_Entree", x0, x1, -0.07, -0.03, JOUR_PORTE, h, M["M_Porte"], collection="OBJ")
    cube("SET_Hall_Sol", x0 - 0.1, x1 + 0.1, -1.0, -EP, -0.05, 0.0, M["M_Sol_Parquet"])
    bm = bmesh.new()
    for (xa, xb, za, zb) in [(x0 - 0.08, x0, 0.0, h + 0.08), (x1, x1 + 0.08, 0.0, h + 0.08),
                             (x0 - 0.08, x1 + 0.08, h, h + 0.08)]:
        boite(bm, V(((xa + xb) / 2, 0.02, (za + zb) / 2)), (xb - xa, 0.04, zb - za))
    objet("SET_Porte_Entree_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    # Le perron : une dalle à ras de la pelouse.
    px0, px1, pp = PERRON
    cube("SET_Perron", px0, px1, 0.0, pp, -0.05, 0.004, M["dalle"])
    # La lampe du perron, éteinte (fusible sur le salon).
    bm = bmesh.new()
    cylindre(bm, V(((x0 + x1) / 2, 0.16, h + 0.3)), 0.06, 0.05, 0.18, seg=16)
    boite(bm, V(((x0 + x1) / 2, 0.02, h + 0.3)), (0.12, 0.04, 0.2))
    objet("SET_Lampe_Perron", bm, [M["metal"]], sans_ombre=1, sans_collision=1)
    # Le banc, contre la façade, à gauche de la porte : dessous, le noir.
    bx0, bx1, by0, by1, bh = BANC
    bm = bmesh.new()
    boite(bm, V(((bx0 + bx1) / 2, (by0 + by1) / 2, bh - 0.025)), (bx1 - bx0, by1 - by0, 0.05))
    # Quatre pieds aux coins : la flaque passe entre eux.
    for x in (bx0 + 0.04, bx1 - 0.04):
        for y in (by0 + 0.04, by1 - 0.04):
            boite(bm, V((x, y, (bh - 0.05) / 2)), (0.05, 0.05, bh - 0.05))
    boite(bm, V(((bx0 + bx1) / 2, by0 + 0.03, bh + 0.3)), (bx1 - bx0, 0.04, 0.35))   # le dossier
    # La planche de devant (un banc-coffre) : un jour dessous, où la flaque se
    # glisse ; l'éclair, qui vient de la forêt en biais, n'y passe pas.
    boite(bm, V(((bx0 + bx1) / 2, by1 - 0.015, (0.14 + bh) / 2)), (bx1 - bx0, 0.03, bh - 0.14))
    objet("SET_Banc", bm, [M["bois_gris"]])


# --- Ce qui fait de l'ombre ---------------------------------------------------

def balancoire(M):
    """Le portique de la balançoire, en bois : deux A en poteaux épais (leur
    ombre est assez large pour s'y étirer), la poutre en haut, deux sièges.
    Le projecteur en tire une ombre très longue vers la clôture."""
    c = BALANCOIRE
    demi, h, ecart, e = 1.1, 2.1, 0.75, 0.14
    bm = bmesh.new()
    for sx in (-demi, demi):
        haut = c + V((sx, 0.0, h))
        for sy in (-ecart, ecart):
            pied = c + V((sx, sy, 0.0))
            boite(bm, (pied + haut) / 2, (e, e, (haut - pied).length), rot=orienter(haut - pied, V((1, 0, 0))))
    boite(bm, c + V((0.0, 0.0, h)), (2 * demi + 0.3, e, e))
    objet("SET_Balancoire_Portique", bm, [M["bois_gris"]])
    bm = bmesh.new()
    for sx in (-0.5, 0.5):
        for dx in (-0.2, 0.2):
            cylindre(bm, c + V((sx + dx, 0.0, (h + 0.45) / 2)), 0.008, 0.008, h - 0.45, seg=6)
        boite(bm, c + V((sx, 0.0, 0.43)), (0.46, 0.18, 0.03))
    objet("SET_Balancoire_Sieges", bm, [M["rouge"]])


def brouette(M):
    """La brouette, renversée sur ses brancards : dessous, le noir total."""
    c = BROUETTE
    bm = bmesh.new()
    # La caisse, retournée (ouverte vers le sol), posée sur le bord.
    boite(bm, c + V((0.0, 0.0, 0.58)), (0.62, 0.95, 0.04))
    for sx in (-0.31, 0.31):
        boite(bm, c + V((sx, 0.0, 0.38)), (0.03, 0.95, 0.4))
    for sy in (-0.47, 0.47):
        boite(bm, c + V((0.0, sy, 0.38)), (0.62, 0.03, 0.4))
    objet("OBJ_Brouette_Caisse", bm, [M["metal_vert"]], collection="OBJ")
    bm = bmesh.new()
    # La roue et les brancards côté maison : le bord côté balançoire reste net.
    cylindre(bm, c + V((0.0, -0.62, 0.2)), 0.2, 0.2, 0.08, rot=orienter(V((1, 0, 0))), seg=16)
    for sx in (-0.22, 0.22):
        a, b = c + V((sx, -0.55, 0.2)), c + V((sx * 1.3, -1.15, 0.75))
        cylindre(bm, (a + b) / 2, 0.022, 0.022, (b - a).length, rot=orienter(b - a), seg=8)
    objet("OBJ_Brouette_Roue", bm, [M["metal"]], collection="OBJ", lisse=True)


def nain(M):
    c = NAIN
    bm = bmesh.new()
    ellipsoide(bm, c + V((0.0, 0.0, 0.16)), (0.13, 0.12, 0.17), seg=14, anneaux=8)
    ellipsoide(bm, c + V((0.0, 0.0, 0.34)), (0.09, 0.09, 0.09), seg=12, anneaux=8)
    objet("SET_Nain", bm, [M["pierre"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, c + V((0.0, 0.0, 0.48)), 0.09, 0.0, 0.22, seg=12)
    objet("SET_Nain_Bonnet", bm, [M["rouge"]], lisse=True)


def niche(M):
    """La niche du chien, vide, sur ses pieds : ouverte vers la maison
    (l'éclair vient de la forêt), dedans le noir total ; la flaque passe
    sous les parois (sous le fond, l'ombre de la niche file au portillon)."""
    c = NICHE
    l, p, h, j = 0.7, 0.8, 0.6, 0.1          # j : la niche est sur des pieds, un jour sous les parois
    m = (h + j) / 2
    bm = bmesh.new()
    boite(bm, c + V((0.0, p / 2 - 0.02, m)), (l, 0.04, h - j))                 # le fond, côté forêt
    for sx in (-1, 1):
        boite(bm, c + V((sx * (l / 2 - 0.02), 0.0, m)), (0.04, p, h - j))     # les côtés
    for sx in (-1, 1):                                                         # la façade, autour de l'entrée
        boite(bm, c + V((sx * (l / 2 - 0.09), -p / 2 + 0.02, m)), (0.18, 0.04, h - j))
    boite(bm, c + V((0.0, -p / 2 + 0.02, h - 0.06)), (l, 0.04, 0.12))
    for sx in (-1, 1):                                                         # les pieds
        for sy in (-1, 1):
            boite(bm, c + V((sx * (l / 2 - 0.03), sy * (p / 2 - 0.03), j / 2)), (0.05, 0.05, j))
    objet("SET_Niche", bm, [M["bois_gris"]])
    bm = bmesh.new()
    for sx in (-1, 1):
        boite(bm, c + V((sx * 0.2, 0.0, h + 0.13)), (0.46, p + 0.12, 0.03),
              rot=Matrix.Rotation(sx * math.radians(-35), 4, "Y"))
    objet("SET_Niche_Toit", bm, [M["tuile"]])


def haie(M):
    x0, x1, y0, y1, h = HAIE
    bm = bmesh.new()
    n = 7
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        ellipsoide(bm, V((x, (y0 + y1) / 2, h / 2)), ((x1 - x0) / n * 0.75, (y1 - y0) / 2, h / 2), seg=12, anneaux=8)
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h * 0.45)), (x1 - x0 - 0.1, y1 - y0 - 0.1, h * 0.9))
    objet("SET_Haie", bm, [M["haie"]], lisse=True)


def cloture(M):
    """La clôture en piquets, et le portillon (un jour dessous : la flaque y
    passe). Deux piliers de part et d'autre."""
    L, y, h = LARGEUR, Y_CLOTURE, HAUTEUR_CLOTURE
    a, b = PORTILLON
    bm = bmesh.new()
    for (xa, xb) in [(-1.0, a - 0.08), (b + 0.08, L + 1.0)]:
        n = int((xb - xa) / 0.16)
        for i in range(n):
            x = xa + 0.08 + i * (xb - xa - 0.08) / n
            boite(bm, V((x, y, h / 2)), (0.08, 0.025, h))
        for z in (0.3, h - 0.2):
            boite(bm, V(((xa + xb) / 2, y - 0.03, z)), (xb - xa, 0.025, 0.07))
    objet("SET_Cloture", bm, [M["bois_gris"]])
    bm = bmesh.new()
    for x in (a - 0.05, b + 0.05):
        boite(bm, V((x, y, (h + 0.2) / 2)), (0.1, 0.1, h + 0.2))
    objet("SET_Piliers_Portillon", bm, [M["pierre"]])
    bm = bmesh.new()
    n = 5
    for i in range(n):
        x = a + 0.06 + i * (b - a - 0.12) / (n - 1)
        boite(bm, V((x, y, (h - 0.1 + JOUR_PORTILLON) / 2)), (0.07, 0.025, h - 0.1 - JOUR_PORTILLON))
    for z in (0.3, h - 0.3):
        boite(bm, V(((a + b) / 2, y - 0.03, z)), (b - a, 0.025, 0.07))
    objet("OBJ_Portillon", bm, [M["bois_gris"]], collection="OBJ")


def arbre(M):
    """L'arbre près de la façade : sa branche, que le vent agite, passe
    devant le détecteur du projecteur (jardin.gd la fait bouger)."""
    c = ARBRE
    bm = bmesh.new()
    cylindre(bm, c + V((0.0, 0.0, 1.9)), 0.16, 0.12, 3.8, seg=12)
    objet("SET_Arbre_Tronc", bm, [M["ecorce"]], lisse=True)
    bm = bmesh.new()
    ellipsoide(bm, c + V((0.3, 0.6, 4.4)), (1.2, 1.2, 1.0), seg=14, anneaux=8)
    objet("SET_Arbre_Houppier", bm, [M["feuilles"]], lisse=True, sans_collision=1)
    # La branche : de l'arbre vers le projecteur, avec ses feuilles. Son
    # origine est au tronc (jardin.gd la fait osciller autour).
    bm = bmesh.new()
    a, b = V((0, 0, 0)), PROJECTEUR + V((0.5, 0.25, 0.2)) - (c + V((0, 0, 3.4)))
    cylindre(bm, (a + b) / 2, 0.05, 0.025, (b - a).length, rot=orienter(b - a), seg=8)
    for t in (0.55, 0.8, 1.0):
        ellipsoide(bm, a.lerp(b, t) + V((0, 0, 0.08)), (0.3, 0.25, 0.18), seg=10, anneaux=6)
    o = objet("OBJ_Branche", bm, [M["feuilles"]], collection="OBJ", sans_collision=1, lisse=True)
    o.location = c + V((0, 0, 3.4))


def projecteur(M):
    """Le projecteur à détecteur, sur la façade : un boîtier, sa vitre, son
    petit panneau solaire au-dessus, le détecteur en dessous."""
    p = PROJECTEUR
    vise = (VISE_PROJECTEUR - p).normalized()
    rot = orienter(vise)
    bm = bmesh.new()
    boite(bm, V((p.x, 0.03, p.z)), (0.12, 0.06, 0.16))                  # la patte
    boite(bm, p, (0.26, 0.2, 0.1), rot=rot)
    ellipsoide(bm, V((p.x, 0.09, p.z - 0.15)), (0.05, 0.05, 0.05), seg=10, anneaux=6)   # le détecteur
    objet("OBJ_Projecteur", bm, [M["plastique_noir"]], collection="OBJ",
          sans_collision=1)
    bm = bmesh.new()
    boite(bm, p + vise * 0.051, (0.22, 0.16, 0.004), rot=rot)
    objet("OBJ_Verre_Projecteur", bm, [M["vitre"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    boite(bm, V((p.x, 0.25, p.z + 0.45)), (0.4, 0.3, 0.02), rot=Matrix.Rotation(math.radians(30), 4, "X"))
    objet("SET_Panneau_Solaire", bm, [M["vitre"]], sans_collision=1)


def foret(M):
    """Derrière la clôture, la lisière : troncs et houppiers (décor, sans
    ombre : seul le jardin joue)."""
    troncs, houppiers = bmesh.new(), bmesh.new()
    for i, (x, y, h) in enumerate([(-2.0, 14.5, 8), (1.2, 16.0, 9), (4.0, 14.2, 7.5), (6.8, 15.5, 9.5),
                                   (9.5, 14.0, 8), (12.5, 15.2, 9), (2.6, 19.0, 10), (8.0, 19.5, 10),
                                   (-4.0, 18.0, 9), (14.0, 19.0, 10)]):
        cylindre(troncs, V((x, y, h / 2)), 0.22, 0.16, h, seg=10)
        ellipsoide(houppiers, V((x, y, h * 0.78)), (1.8, 1.8, h * 0.3), seg=14, anneaux=8)
    objet("SET_Foret_Troncs", troncs, [M["ecorce"]], lisse=True, sans_collision=1, sans_ombre=1)
    objet("SET_Foret_Houppiers", houppiers, [M["feuilles"]], lisse=True, sans_collision=1, sans_ombre=1)


# --- Lumières et repères ------------------------------------------------------

def lumieres():
    # Le projecteur : en hauteur, en biais, vers le portillon. Fort : il doit
    # brûler la pelouse jusqu'à la clôture.
    p = PROJECTEUR
    vise = VISE_PROJECTEUR - p
    _lumiere("LUM_Projecteur", "SPOT", p + vise.normalized() * 0.12, tuple(vise),
             (1.0, 0.97, 0.9), 120, 0.2, energie=ENERGIE_PROJECTEUR, portee=18.0, attenuation=1.0, brouillard=0.3)
    # Les éclairs : un soleil, allumé par le script pendant l'éclat.
    lum = bpy.data.lights.new("LUM_Eclair", "SUN")
    lum.color = (0.78, 0.84, 1.0)
    o = bpy.data.objects.new("LUM_Eclair", lum)
    o.location = (LARGEUR / 2, Y_CLOTURE + 4.0, 8.0)
    o.rotation_euler = DIR_ECLAIR.to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 7.5
    o["brouillard"] = 0.0
    bpy.data.collections["LUM"].objects.link(o)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    x0, x1, _h = PORTE
    empty("Entree_Hall", ((x0 + x1) / 2, 0.3, 0.0))
    bx0, bx1, by0, by1, _bh = BANC
    empty("Sous_Banc", ((bx0 + bx1) / 2, (by0 + by1) / 2 + 0.04, 0.0))
    empty("Sous_Brouette", tuple(BROUETTE))
    empty("Niche", tuple(NICHE))
    empty("Portillon", ((PORTILLON[0] + PORTILLON[1]) / 2, Y_CLOTURE - 0.3, 0.0))
    empty("Oeil_Tempete", (LARGEUR * 0.7, Y_CLOTURE + 14.0, 9.0))
    a, b = PORTILLON
    bm = bmesh.new()
    # Toute la bande d'herbe entre la clôture et le fossé : passé le portillon
    # (à pied ou en s'étirant, parfois en biais), on est sorti.
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((LARGEUR / 2, Y_CLOTURE + 0.5, 0.0))
                          @ Matrix.Diagonal((LARGEUR + 2.0, 0.7, 1, 1)))
    objet("ZONE_Sortie_Foret", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/foret.tscn", entree="Entree_Jardin", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    sols(M)
    facade(M)
    balancoire(M)
    brouette(M)
    nain(M)
    niche(M)
    haie(M)
    cloture(M)
    arbre(M)
    projecteur(M)
    foret(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[jardin] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
