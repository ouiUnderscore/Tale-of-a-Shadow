"""Construit « La cuisine » (pièce 3) dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (comme couloir.py, dont on réutilise les outils),
construit la cuisine et enregistre Shadow_Cuisine.blend. Ensuite :
export_piece.py (PIECE=cuisine).

Repère de la maison (maison en L) : la cuisine est au rez-de-chaussée de
l'aile arrière (sol à z = -2,6), x = 3,6 à 7,6, y = 7,4 à 12. On y entre par
la porte du hall, au pied de l'escalier (mur gauche, x = 3,5–3,6). La porte
du jardin est dans le mur du fond (y = 12). La caméra est côté salle à
manger (y petit) : le mur avant est coupé pour elle.

Ce qu'on y joue (scripts/pieces/cuisine.gd) :
- le frigo entrouvert, sur le mur du fond, jette une nappe de lumière qui
  barre la cuisine ; il est pris dans une colonne qui monte au plafond (on ne
  passe pas par-dessus) ; sa porte ouverte abrite le coin de l'entrée ;
- en forme humaine, à l'abri de la porte, on la pousse (déplacer, touche A) :
  elle se referme (charnière : Charniere_Frigo) et la lumière s'éteint ;
- par le mur (façade des meubles, mur droit), la flaque monte sur le plan de
  travail ; la hotte allumée y retient le deuxième morceau de soi
  (Morceau_Hotte), on l'éteint à l'interrupteur de la crédence ;
- la porte du jardin laisse un jour en bas : la flaque glisse dessous
  (ZONE_Sortie_Jardin) ; les éclairs, par sa vitre, balaient le sol devant
  elle (LUM_Eclair, piloté par le script).

Propriétés personnalisées : voir couloir.py.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_CUISINE_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre, ellipsoide, tore = _c["boite"], _c["cylindre"], _c["ellipsoide"], _c["tore"]
orienter, mat, TUILES = _c["orienter"], _c["mat"], _c["TUILES"]
objet, cube, image_teintee, nouveau_fichier = _c["objet"], _c["cube"], _c["image_teintee"], _c["nouveau_fichier"]
mur_perce = _c["mur_perce"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Cuisine.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
X0, X1 = 3.6, 7.6                       # mur du hall (couloir.py), mur extérieur droit
Y_AVANT, Y_FOND = 7.4, 12.0             # côté caméra (coupé), mur du fond (jardin)
SOL = -2.6
PLAF = -0.05                            # dessous du plancher de l'étage
PORTE_COULOIR = _c["PORTE_CUISINE"]     # y, dans le mur gauche (celui du hall)
PORTE_JARDIN = (5.7, 6.5)               # x, dans le mur du fond
CHATIERE = (6.0, 6.2, 0.08, 0.3)        # x0, x1, z0, z1 (au-dessus du sol)
JOUR_PORTE = 0.03                       # jour sous la porte du jardin
VITRE = (5.8, 6.4, 1.0, 1.9)            # x0, x1, z0, z1
FENETRE = (10.4, 11.5, 1.1, 2.0)        # y0, y1, z0, z1 (mur droit, au-dessus de l'évier)
FRIGO = (4.15, 4.85, 11.37, 11.97, 1.8)  # x0, x1, y avant, y fond, hauteur
OUVERTURE_FRIGO = 75.0                  # degrés, charnière à gauche
PLAN = (7.0, X1, 7.9, Y_FOND, 0.9)      # x avant, x fond, y0, y1, hauteur (le long du mur droit)
HOTTE = (8.55, 9.25)                    # y
PANIER = V((3.98, 8.3, SOL))
COUPE_CUISINE = 2                       # coupe vue par la caméra de la cuisine




def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Mur_Cuisine" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Mur_Cuisine"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Mur_Cuisine_diff", (0.98, 1.0, 0.86))
    M["mur"] = bpy.data.materials["M_Mur_Cuisine"]
    M["carrelage"] = mat("M_Carrelage", (0.36, 0.34, 0.31), 0.35)
    M["facade"] = mat("M_Facade_Cuisine", (0.25, 0.32, 0.28), 0.5)
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["metal"] = mat("M_Metal_Peint", (0.72, 0.72, 0.7), 0.35, 0.2)
    M["inox"] = mat("M_Inox", (0.6, 0.6, 0.62), 0.3, 0.8)
    M["noir"] = mat("M_Verre_Noir", (0.02, 0.02, 0.025), 0.1)
    M["faience"] = mat("M_Faience", (0.7, 0.72, 0.68), 0.2)
    M["osier"] = mat("M_Osier", (0.45, 0.3, 0.15), 0.85)
    M["coussin"] = mat("M_Coussin_Chat", (0.55, 0.2, 0.18), 0.9)
    M["interieur"] = _emissif("M_Frigo_Interieur", (0.85, 0.92, 1.0), 2.0)
    M["horloge"] = _emissif("M_Horloge_Four", (0.2, 1.0, 0.45), 4.0)
    M["ampoule"] = _emissif("M_Ampoule_Hotte", (1.0, 0.85, 0.6), 3.0)
    TUILES.update({"M_Mur_Cuisine": 2.0, "M_Carrelage": 0.3, "M_Faience": 0.15})
    return M


def _emissif(nom, c, force):
    m = mat(nom, c, 0.5)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (*c, 1)
    b.inputs["Emission Strength"].default_value = force
    return m


# --- Gros œuvre ---------------------------------------------------------------

def gros_oeuvre(M):
    # Le sol passe sous les portes (hall, jardin).
    cube("SET_Sol", X0 - 0.1, X1, Y_AVANT, Y_FOND + 0.1, SOL - 0.05, SOL, M["carrelage"])
    # Mur gauche : celui du hall (couloir.py) dans la maison.
    a, b = PORTE_COULOIR
    mur_perce("SET_Mur_Gauche", ("x", X0 - 0.1, X0), Y_AVANT, Y_FOND, SOL - 0.05, PLAF,
              [(a, b, SOL - 0.05, SOL + 2.02)], M["mur"], hors_maison=1)
    # Mur droit (extérieur), percé de la fenêtre au-dessus du plan de travail.
    y0, y1, z0, z1 = FENETRE
    mur_perce("SET_Mur_Droit", ("x", X1, X1 + 0.1), Y_AVANT, Y_FOND + 0.1, SOL - 0.05, PLAF,
              [(y0, y1, SOL + z0, SOL + z1)], M["mur"])
    # Mur du fond (extérieur), percé de la porte du jardin.
    a, b = PORTE_JARDIN
    mur_perce("SET_Mur_Fond", ("y", Y_FOND, Y_FOND + 0.1), X0 - 0.1, X1, SOL - 0.05, PLAF,
              [(a, b, SOL - 0.05, SOL + 2.05)], M["mur"])
    # Côté caméra : le mur de la salle à manger, coupé pour la caméra.
    cube("SET_Mur_Avant", X0 - 0.1, X1 + 0.1, Y_AVANT - 0.1, Y_AVANT, SOL - 0.05, PLAF, M["mur"],
         coupe=COUPE_CUISINE)
    cube("SET_Plafond", X0 - 0.1, X1 + 0.1, Y_AVANT - 0.1, Y_FOND + 0.1, PLAF, PLAF + 0.05, M["mur"], fantome=1)
    cube("SET_Plinthe_Fond", X0, FRIGO[0], Y_FOND - 0.015, Y_FOND, SOL, SOL + 0.08, M["M_Plinthe"],
         sans_collision=1)


def fenetre(M):
    y0, y1, z0, z1 = FENETRE
    x = X1 + 0.05
    bm = bmesh.new()
    e = 0.05
    for (cy, cz, sy, sz) in [((y0 + y1) / 2, z0 + e / 2, y1 - y0, e), ((y0 + y1) / 2, z1 - e / 2, y1 - y0, e),
                             (y0 + e / 2, (z0 + z1) / 2, e, z1 - z0), (y1 - e / 2, (z0 + z1) / 2, e, z1 - z0),
                             ((y0 + y1) / 2, (z0 + z1) / 2, 0.03, z1 - z0)]:
        boite(bm, V((x, cy, SOL + cz)), (0.08, sy, sz))
    objet("SET_Fenetre_Cuisine_Cadre", bm, [M["blanc"]], sans_collision=1)
    cube("SET_Fenetre_Cuisine_Vitre", x - 0.005, x + 0.005, y0, y1, SOL + z0, SOL + z1, M["M_Vitre_Nuit"],
         sans_ombre=1, sans_collision=1, non_adherent=1)


def porte_jardin(M):
    """Porte vitrée du jardin, dans le mur du fond, avec sa chatière et un
    jour en bas (la flaque glisse dessous)."""
    x0, x1 = PORTE_JARDIN
    cx0, cx1, cz0, cz1 = CHATIERE
    vx0, vx1, vz0, vz1 = VITRE
    y = Y_FOND + 0.04
    bm = bmesh.new()
    def panneau(xa, xb, za, zb):
        boite(bm, V(((xa + xb) / 2, y, SOL + (za + zb) / 2)), (xb - xa, 0.04, zb - za))
    panneau(x0, x1, JOUR_PORTE, cz0)
    panneau(x0, cx0, cz0, cz1)
    panneau(cx1, x1, cz0, cz1)
    panneau(x0, x1, cz1, vz0)
    panneau(x0, vx0, vz0, vz1)
    panneau(vx1, x1, vz0, vz1)
    panneau(x0, x1, vz1, 2.05)
    objet("SET_Porte_Jardin", bm, [M["M_Porte"]])
    cube("SET_Porte_Jardin_Vitre", vx0, vx1, y - 0.005, y + 0.005, SOL + vz0, SOL + vz1, M["M_Vitre_Nuit"],
         sans_ombre=1, non_adherent=1)
    bm = bmesh.new()
    cylindre(bm, V((x1 - 0.08, Y_FOND - 0.04, SOL + 1.0)), 0.018, 0.018, 0.07, rot=orienter(V((0, 1, 0))), seg=12)
    boite(bm, V((x1 - 0.13, Y_FOND - 0.08, SOL + 1.0)), (0.11, 0.02, 0.02))
    objet("SET_Porte_Jardin_Poignee", bm, [M["M_Laiton_Vieux"]], sans_collision=1)
    # Chatière : cadre et volet (décor).
    bm = bmesh.new()
    e = 0.02
    for (cx, cz, sx, sz) in [((cx0 + cx1) / 2, cz0 - e / 2, cx1 - cx0 + 2 * e, e),
                             ((cx0 + cx1) / 2, cz1 + e / 2, cx1 - cx0 + 2 * e, e),
                             (cx0 - e / 2, (cz0 + cz1) / 2, e, cz1 - cz0),
                             (cx1 + e / 2, (cz0 + cz1) / 2, e, cz1 - cz0)]:
        boite(bm, V((cx, Y_FOND - 0.005, SOL + cz)), (sx, 0.03, sz))
    objet("SET_Chatiere_Cadre", bm, [M["blanc"]], sans_collision=1)
    cube("SET_Chatiere_Volet", cx0 + 0.004, cx1 - 0.004, y - 0.006, y + 0.006, SOL + cz0 + 0.004, SOL + cz1 - 0.004,
         M["blanc"], sans_collision=1)


def frigo(M):
    x0, x1, ya, yf, h = FRIGO
    e = 0.04
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, yf - e / 2, SOL + h / 2)), (x1 - x0, e, h))           # dos
    for xs in (x0 + e / 2, x1 - e / 2):                                                  # flancs
        boite(bm, V((xs, (ya + yf) / 2, SOL + h / 2)), (e, yf - ya, h))
    boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + h - e / 2)), (x1 - x0, yf - ya, e))  # dessus
    boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + 0.05)), (x1 - x0, yf - ya, 0.1))  # socle
    boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + 1.22)), (x1 - x0, yf - ya, 0.03))  # congélateur
    objet("SET_Frigo_Caisse", bm, [M["blanc"]])
    # Colonne de rangement au-dessus, jusqu'au plafond : pas de passage.
    cube("SET_Frigo_Colonne", x0 - 0.03, x1 + 0.03, ya - 0.03, Y_FOND, SOL + h, PLAF, M["facade"])
    cube("SET_Frigo_Interieur", x0 + e, x1 - e, yf - e - 0.01, yf - e, SOL + 0.1, SOL + 1.2, M["interieur"],
         sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for z in (0.45, 0.8):
        boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + z)), (x1 - x0 - 2 * e, yf - ya - 0.06, 0.008))
    boite(bm, V(((x0 + x1) / 2 - 0.12, (ya + yf) / 2, SOL + 0.52)), (0.14, 0.14, 0.13))
    cylindre(bm, V(((x0 + x1) / 2 + 0.15, (ya + yf) / 2 + 0.05, SOL + 0.94)), 0.04, 0.04, 0.24, seg=12)
    objet("SET_Frigo_Clayettes", bm, [M["blanc"]], sans_collision=1)
    # Porte entrouverte : charnière à gauche, ouverte vers la pièce.
    a = math.radians(-OUVERTURE_FRIGO)
    rot = Matrix.Rotation(a, 4, "Z")
    charniere = V((x0, ya, SOL))
    bm = bmesh.new()
    for (cz, hz) in [(0.02 + 1.18 / 2, 1.18), (1.24 + 0.55 / 2, 0.55)]:
        loc = V(((x1 - x0) / 2, -0.03, cz))
        boite(bm, charniere + rot @ loc, (x1 - x0, 0.06, hz), rot=rot)
    # Émail lisse : l'ombre n'y tient pas (pas de raccourci par la porte).
    objet("OBJ_Frigo_Porte", bm, [M["blanc"]], collection="OBJ", non_adherent=1)
    bm = bmesh.new()
    for cz in (1.0, 1.4):
        boite(bm, charniere + rot @ V(((x1 - x0) - 0.06, -0.075, cz)), (0.025, 0.03, 0.3), rot=rot)
    objet("OBJ_Frigo_Poignee", bm, [M["inox"]], collection="OBJ", sans_collision=1)
    # Magnets et dessin d'enfant sur la porte (décor).
    bm = bmesh.new()
    boite(bm, charniere + rot @ V((0.35, -0.065, 1.45)), (0.2, 0.004, 0.26), rot=rot)
    objet("OBJ_Frigo_Dessin", bm, [M["M_Papier"]], collection="OBJ", sans_collision=1)
    lum = bpy.data.lights.new("LUM_Frigo", "SPOT")
    lum.color = (0.85, 0.93, 1.0)
    lum.energy = 30
    lum.spot_size = math.radians(84)
    lum.spot_blend = 0.15
    o = bpy.data.objects.new("LUM_Frigo", lum)
    o.location = ((x0 + x1) / 2, ya + 0.08, SOL + 0.95)
    # Assez plongeante pour éclairer le pied du frigo, assez large et longue
    # pour barrer toute la cuisine jusqu'au mur avant.
    d = V((0.0, -1.0, -0.95))
    o.rotation_euler = d.to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 6.0
    o["portee"] = 4.6
    o["attenuation"] = 0.6
    o["brouillard"] = 1.5
    bpy.data.collections["LUM"].objects.link(o)


def plan_de_travail(M):
    """Meubles bas et plan de travail le long du mur droit (façade vers -x)."""
    xa, xf, y0, y1, h = PLAN
    # Façades d'aplomb avec le plan : l'ombre y monte d'un trait jusqu'au dessus.
    cube("SET_Meubles_Bas", xa, xf, y0, y1, SOL + 0.1, SOL + h - 0.04, M["facade"])
    cube("SET_Meubles_Socle", xa, xf, y0, y1, SOL, SOL + 0.1, M["noir"])
    cube("SET_Plan_Travail", xa, xf, y0, y1, SOL + h - 0.04, SOL + h, M["M_Bois_Meuble"])
    bm = bmesh.new()
    n = 6
    for i in range(n):
        ya = y0 + (y1 - y0) * i / n
        yc = ya + (y1 - y0) / n / 2
        if HOTTE[0] - 0.05 < yc < HOTTE[1] + 0.05:
            continue
        boite(bm, V((xa - 0.006, yc, SOL + 0.72)), (0.012, 0.12, 0.012))
    objet("SET_Meubles_Poignees", bm, [M["inox"]], sans_collision=1)
    # Four sous la plaque, avec son horloge verte.
    h0, h1 = HOTTE
    cube("SET_Four", xa - 0.012, xa + 0.003, h0 + 0.02, h1 - 0.02, SOL + 0.14, SOL + 0.7, M["noir"],
         sans_collision=1)
    cube("OBJ_Four_Horloge", xa - 0.018, xa - 0.012, (h0 + h1) / 2 - 0.05, (h0 + h1) / 2 + 0.05,
         SOL + 0.76, SOL + 0.8, M["horloge"], collection="OBJ", sans_collision=1, sans_ombre=1)
    cube("SET_Plaque", xa + 0.05, xf - 0.05, h0 + 0.03, h1 - 0.03, SOL + h, SOL + h + 0.006, M["noir"],
         sans_collision=1)
    # Évier sous la fenêtre.
    fy0, fy1 = FENETRE[:2]
    cube("SET_Evier", xa + 0.08, xf - 0.08, fy0 + 0.15, fy1 - 0.15, SOL + h - 0.002, SOL + h + 0.004, M["inox"],
         sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((xf - 0.08, (fy0 + fy1) / 2, SOL + h + 0.15)), 0.012, 0.012, 0.3, seg=8)
    boite(bm, V((xf - 0.15, (fy0 + fy1) / 2, SOL + h + 0.29)), (0.16, 0.02, 0.02))
    objet("SET_Robinet", bm, [M["inox"]], sans_collision=1, lisse=True)
    # Crédence (décor : l'ombre passe dessus au mur).
    cube("SET_Credence", xf - 0.008, xf, y0, y1, SOL + h, SOL + h + 0.6, M["faience"], sans_collision=1)
    # Hotte, sa cheminée, son ampoule.
    cube("SET_Hotte", 7.1, xf, h0, h1, SOL + 1.55, SOL + 1.72, M["inox"])
    cube("SET_Hotte_Cheminee", 7.35, xf, h0 + 0.2, h1 - 0.2, SOL + 1.72, PLAF, M["inox"])
    cube("SET_Hotte_Ampoule", 7.31, 7.39, (h0 + h1) / 2 - 0.04, (h0 + h1) / 2 + 0.04, SOL + 1.545, SOL + 1.55,
         M["ampoule"], sans_collision=1, sans_ombre=1)
    lum = bpy.data.lights.new("LUM_Hotte", "SPOT")
    lum.color = (1.0, 0.82, 0.55)
    lum.energy = 20
    lum.spot_size = math.radians(70)
    lum.spot_blend = 0.4
    o = bpy.data.objects.new("LUM_Hotte", lum)
    o.location = (7.35, (h0 + h1) / 2, SOL + 1.53)
    o["lumiere"] = 1
    o["energie"] = 2.0
    o["portee"] = 1.2
    o["attenuation"] = 1.0
    o["brouillard"] = 1.0
    bpy.data.collections["LUM"].objects.link(o)
    # Interrupteur de la hotte, sur la crédence, plus près de l'entrée.
    cube("OBJ_Interrupteur_Hotte", xf - 0.02, xf - 0.008, 8.15, 8.23, SOL + h + 0.12, SOL + h + 0.2, M["blanc"],
         collection="OBJ", sans_collision=1)
    # Sur le plan : une corbeille de fruits, une bouilloire (décor).
    bm = bmesh.new()
    ellipsoide(bm, V((7.35, 10.0, SOL + h + 0.05)), (0.12, 0.12, 0.05), seg=14, anneaux=6)
    objet("SET_Corbeille", bm, [M["osier"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((7.3, 11.7, SOL + h + 0.1)), 0.08, 0.07, 0.2, seg=14)
    objet("SET_Bouilloire", bm, [M["inox"]], lisse=True, sans_collision=1)


def coin_du_chat(M):
    """Le panier du chat, vide : il dort ailleurs cette nuit."""
    bm = bmesh.new()
    tore(bm, PANIER + V((0, 0, 0.05)), 0.2, 0.05, V((0, 0, 1)), seg=24, seg2=8)
    cylindre(bm, PANIER + V((0, 0, 0.012)), 0.21, 0.21, 0.024, seg=24)
    objet("SET_Panier_Chat", bm, [M["osier"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    ellipsoide(bm, PANIER + V((0, 0, 0.035)), (0.17, 0.17, 0.025), seg=20, anneaux=8)
    objet("SET_Panier_Coussin", bm, [M["coussin"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    cylindre(bm, PANIER + V((0.05, 0.7, 0.025)), 0.07, 0.09, 0.05, seg=16)
    objet("SET_Gamelle", bm, [M["inox"]], sans_collision=1, lisse=True)


def table(M):
    x0, x1, y0, y1, h = 4.7, 5.75, 8.25, 9.0, 0.75
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, SOL + h - 0.02)), (x1 - x0, y1 - y0, 0.04))
    for x in (x0 + 0.05, x1 - 0.05):
        for y in (y0 + 0.05, y1 - 0.05):
            boite(bm, V((x, y, SOL + (h - 0.04) / 2)), (0.05, 0.05, h - 0.04))
    objet("SET_Table", bm, [M["M_Bois_Meuble"]])
    for k, (cx, cy, rot) in enumerate([((x0 + x1) / 2, y1 + 0.3, 0), ((x0 + x1) / 2 - 0.3, y0 - 0.3, 180)]):
        bm = bmesh.new()
        boite(bm, V((cx, cy, SOL + 0.44)), (0.4, 0.4, 0.04))
        for dx in (-0.17, 0.17):
            for dy in (-0.17, 0.17):
                boite(bm, V((cx + dx, cy + dy, SOL + 0.21)), (0.035, 0.035, 0.42))
        dy = 0.18 if rot == 0 else -0.18
        boite(bm, V((cx, cy + dy, SOL + 0.7)), (0.4, 0.035, 0.5))
        objet(f"SET_Chaise_{k}", bm, [M["M_Bois_Meuble"]])
    # Sur la table : la tasse et le journal de la veille (décor).
    bm = bmesh.new()
    cylindre(bm, V((5.0, 8.55, SOL + h + 0.045)), 0.04, 0.035, 0.09, seg=14)
    objet("SET_Tasse", bm, [M["blanc"]], lisse=True, sans_collision=1)
    cube("SET_Journal", 5.2, 5.55, 8.4, 8.75, SOL + h, SOL + h + 0.01, M["M_Papier"], sans_collision=1)


def eclair():
    lum = bpy.data.lights.new("LUM_Eclair", "SPOT")
    lum.color = (0.75, 0.82, 1.0)
    lum.energy = 80
    lum.spot_size = math.radians(80)
    lum.spot_blend = 0.5
    o = bpy.data.objects.new("LUM_Eclair", lum)
    o.location = (sum(VITRE[:2]) / 2, Y_FOND + 0.08, SOL + 1.6)
    o.rotation_euler = V((0.0, -1.0, -0.85)).to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 4.0
    o["portee"] = 3.2
    o["attenuation"] = 1.0
    o["brouillard"] = 2.0
    bpy.data.collections["LUM"].objects.link(o)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    empty("Entree_Couloir", (X0 + 0.25, sum(PORTE_COULOIR) / 2, SOL))
    empty("Panier_Chat", PANIER)
    empty("Charniere_Frigo", (FRIGO[0], FRIGO[2], SOL))
    empty("Morceau_Hotte", (7.3, sum(HOTTE) / 2, SOL + PLAN[4]))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((sum(PORTE_JARDIN) / 2, Y_FOND + 0.02, SOL))
                          @ Matrix.Diagonal((0.8, 0.2, 1, 1)))
    objet("ZONE_Sortie_Jardin", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/jardin.tscn", entree="Entree_Cuisine", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    fenetre(M)
    porte_jardin(M)
    frigo(M)
    plan_de_travail(M)
    coin_du_chat(M)
    table(M)
    eclair()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[cuisine] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
