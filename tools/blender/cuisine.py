"""Construit « La cuisine » (pièce 3) dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (comme couloir.py, dont on réutilise les outils),
construit la cuisine et enregistre Shadow_Cuisine.blend. Ensuite :
export_piece.py (PIECE=cuisine).

Repère de la maison : rez-de-chaussée (sol à z = -2,6), juste après le bas
de l'escalier du couloir (x = 10,7 à 15,7, y = 3,15 à 5,35 ; caméra côté
y petit, comme dans le couloir).

Ce qu'on y joue (scripts/levels/cuisine.gd) :
- on arrive du bas de l'escalier (Entree_Couloir), à gauche ;
- le frigo entrouvert jette une nappe de lumière qui barre la pièce ; sa
  porte ouverte abrite le coin de gauche, où dort le chat (Panier_Chat) ;
- par le mur (flanc du frigo, dessus, puis le plan de travail), la flaque
  passe au-dessus de la lumière ; la hotte allumée y retient le deuxième
  morceau de soi (Morceau_Hotte), on l'éteint à l'interrupteur de la crédence ;
- la porte du jardin a une chatière trop lourde pour une flaque : il faut
  posséder le chat (dans un corps, la lumière ne brûle pas) et le mener à la
  chatière (ZONE_Sortie_Jardin, par_hote) ; les éclairs, par la vitre de la
  porte, balaient le sol devant elle (LUM_Eclair, piloté par le script).

Propriétés personnalisées : voir couloir.py ; en plus, par_hote (sortie
réservée à un hôte possédé).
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
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Cuisine.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
X0, X1 = 10.7, 15.7                     # mur de l'escalier, mur du jardin
Y_AVANT, Y_FOND = 3.15, 5.35            # côté caméra (coupé), mur du fond
SOL = -2.6
PLAF = SOL + 2.5
PORTE_COULOIR = (4.25, 5.05)            # y, dans le mur de gauche
PORTE_JARDIN = (3.8, 4.6)               # y, dans le mur de droite
CHATIERE = (4.1, 4.3, 0.05, 0.27)       # y0, y1, z0, z1 (au-dessus du sol)
VITRE = (3.9, 4.5, 1.0, 1.9)
FRIGO = (11.75, 12.45, 4.7, 5.33, 1.8)  # x0, x1, y avant, y fond, hauteur
OUVERTURE_FRIGO = 75.0                  # degrés, charnière à gauche
PLAN = (12.55, X1, 4.72, Y_FOND, 0.9)   # x0, x1, y avant, y fond, hauteur
HOTTE = (13.25, 13.95)
PANIER = V((11.0, 3.65, SOL))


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
    cube("SET_Sol", X0, X1, Y_AVANT, Y_FOND, SOL - 0.05, SOL, M["carrelage"])
    cube("SET_Mur_Fond", X0 - 0.1, X1 + 0.1, Y_FOND, Y_FOND + 0.1, SOL - 0.05, PLAF, M["mur"])
    # Mur de gauche, percé de la porte vers le bas de l'escalier.
    a, b = PORTE_COULOIR
    xg = (X0 - 0.1, X0)
    cube("SET_Mur_Gauche_A", *xg, Y_AVANT, a, SOL - 0.05, PLAF, M["mur"])
    cube("SET_Mur_Gauche_B", *xg, b, Y_FOND, SOL - 0.05, PLAF, M["mur"])
    cube("SET_Mur_Gauche_Linteau", *xg, a, b, SOL + 2.0, PLAF, M["mur"])
    # Mur de droite, percé de la porte du jardin.
    a, b = PORTE_JARDIN
    xd = (X1, X1 + 0.1)
    cube("SET_Mur_Droit_A", *xd, Y_AVANT, a, SOL - 0.05, PLAF, M["mur"])
    cube("SET_Mur_Droit_B", *xd, b, Y_FOND, SOL - 0.05, PLAF, M["mur"])
    cube("SET_Mur_Droit_Linteau", *xd, a, b, SOL + 2.05, PLAF, M["mur"])
    # Côté caméra : ombres seulement.
    cube("SET_Mur_Avant_Fantome", X0 - 0.1, X1 + 0.1, Y_AVANT - 0.1, Y_AVANT, SOL - 0.05, PLAF,
         M["mur"], fantome=1)
    cube("SET_Plafond", X0 - 0.1, X1 + 0.1, Y_AVANT - 0.1, Y_FOND + 0.1, PLAF, PLAF + 0.1, M["mur"], fantome=1)
    cube("SET_Plinthe_Fond", X0, FRIGO[0], Y_FOND - 0.015, Y_FOND, SOL, SOL + 0.08, M["M_Plinthe"],
         sans_collision=1)


def porte_jardin(M):
    """Porte vitrée du jardin, avec sa chatière (le volet bloque la flaque)."""
    y0, y1 = PORTE_JARDIN
    cy0, cy1, cz0, cz1 = CHATIERE
    vy0, vy1, vz0, vz1 = VITRE
    x = X1 + 0.04
    bm = bmesh.new()
    def panneau(ya, yb, za, zb):
        boite(bm, V((x, (ya + yb) / 2, SOL + (za + zb) / 2)), (0.04, yb - ya, zb - za))
    panneau(y0, y1, 0.0, cz0)
    panneau(y0, cy0, cz0, cz1)
    panneau(cy1, y1, cz0, cz1)
    panneau(y0, y1, cz1, vz0)
    panneau(y0, vy0, vz0, vz1)
    panneau(vy1, y1, vz0, vz1)
    panneau(y0, y1, vz1, 2.05)
    objet("SET_Porte_Jardin", bm, [M["M_Porte"]])
    cube("SET_Porte_Jardin_Vitre", x - 0.005, x + 0.005, vy0, vy1, SOL + vz0, SOL + vz1, M["M_Vitre_Nuit"],
         sans_ombre=1, non_adherent=1)
    bm = bmesh.new()
    cylindre(bm, V((X1 - 0.04, y1 - 0.08, SOL + 1.0)), 0.018, 0.018, 0.07, rot=orienter(V((1, 0, 0))), seg=12)
    boite(bm, V((X1 - 0.08, y1 - 0.13, SOL + 1.0)), (0.02, 0.11, 0.02))
    objet("SET_Porte_Jardin_Poignee", bm, [M["M_Laiton_Vieux"]], sans_collision=1)
    # Chatière : cadre (décor) et volet battant (le script le fait basculer).
    bm = bmesh.new()
    e = 0.02
    for (cy, cz, sy, sz) in [((cy0 + cy1) / 2, cz0 - e / 2, cy1 - cy0 + 2 * e, e),
                             ((cy0 + cy1) / 2, cz1 + e / 2, cy1 - cy0 + 2 * e, e),
                             (cy0 - e / 2, (cz0 + cz1) / 2, e, cz1 - cz0),
                             (cy1 + e / 2, (cz0 + cz1) / 2, e, cz1 - cz0)]:
        boite(bm, V((X1 - 0.005, cy, SOL + cz)), (0.03, sy, sz))
    objet("OBJ_Chatiere_Cadre", bm, [M["blanc"]], collection="OBJ", sans_collision=1)
    cube("OBJ_Chatiere_Volet", x - 0.006, x + 0.006, cy0 + 0.004, cy1 - 0.004, SOL + cz0 + 0.004, SOL + cz1 - 0.004,
         M["blanc"], collection="OBJ")


def frigo(M):
    x0, x1, ya, yf, h = FRIGO
    e = 0.04
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, yf - e / 2, SOL + h / 2)), (x1 - x0, e, h))           # dos
    for xs in (x0 + e / 2, x1 - e / 2):                                                  # flancs
        boite(bm, V((xs, (ya + yf) / 2, SOL + h / 2)), (e, yf - ya, h))
    boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + h - e / 2)), (x1 - x0, yf - ya, e))  # dessus
    boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + 0.05)), (x1 - x0, yf - ya, 0.1))  # socle
    boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + 1.22)), (x1 - x0, yf - ya, 0.03))  # séparation congélateur
    objet("SET_Frigo_Caisse", bm, [M["blanc"]])
    # Intérieur lumineux et clayettes (décor).
    cube("SET_Frigo_Interieur", x0 + e, x1 - e, yf - e - 0.01, yf - e, SOL + 0.1, SOL + 1.2, M["interieur"],
         sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for z in (0.45, 0.8):
        boite(bm, V(((x0 + x1) / 2, (ya + yf) / 2, SOL + z)), (x1 - x0 - 2 * e, yf - ya - 0.06, 0.008))
    boite(bm, V(((x0 + x1) / 2 - 0.12, (ya + yf) / 2, SOL + 0.52)), (0.14, 0.14, 0.13))   # une boîte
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
    objet("OBJ_Frigo_Porte", bm, [M["blanc"]], collection="OBJ")
    bm = bmesh.new()
    for cz in (1.0, 1.4):
        boite(bm, charniere + rot @ V(((x1 - x0) - 0.06, -0.075, cz)), (0.025, 0.03, 0.3), rot=rot)
    objet("OBJ_Frigo_Poignee", bm, [M["inox"]], collection="OBJ", sans_collision=1)
    lum = bpy.data.lights.new("LUM_Frigo", "SPOT")
    lum.color = (0.85, 0.93, 1.0)
    lum.energy = 30
    lum.spot_size = math.radians(84)
    lum.spot_blend = 0.15
    o = bpy.data.objects.new("LUM_Frigo", lum)
    o.location = ((x0 + x1) / 2, ya + 0.08, SOL + 0.95)
    # Assez plongeante pour éclairer le pied du frigo, assez large pour le
    # bout de la porte : la nappe barre toute la profondeur de la pièce.
    d = V((0.0, -1.0, -0.95))
    o.rotation_euler = d.to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 6.0
    o["portee"] = 3.2
    o["attenuation"] = 0.6
    o["brouillard"] = 1.5
    bpy.data.collections["LUM"].objects.link(o)


def plan_de_travail(M):
    x0, x1, ya, yf, h = PLAN
    cube("SET_Meubles_Bas", x0, x1, ya + 0.05, yf, SOL + 0.1, SOL + h - 0.04, M["facade"])
    cube("SET_Meubles_Socle", x0, x1, ya + 0.1, yf, SOL, SOL + 0.1, M["noir"])
    cube("SET_Plan_Travail", x0, x1, ya, yf, SOL + h - 0.04, SOL + h, M["M_Bois_Meuble"])
    # Portes et poignées des meubles (décor).
    bm = bmesh.new()
    n = 5
    for i in range(n):
        xa = x0 + (x1 - x0) * i / n
        if HOTTE[0] - 0.05 < xa + (x1 - x0) / n / 2 < HOTTE[1] + 0.05:
            continue
        boite(bm, V((xa + (x1 - x0) / n / 2, ya + 0.045, SOL + 0.72)), (0.12, 0.012, 0.012))
    objet("SET_Meubles_Poignees", bm, [M["inox"]], sans_collision=1)
    # Four sous la plaque, avec son horloge verte.
    hx0, hx1 = HOTTE
    cube("SET_Four", hx0 + 0.02, hx1 - 0.02, ya + 0.035, ya + 0.05, SOL + 0.14, SOL + 0.7, M["noir"],
         sans_collision=1)
    cube("OBJ_Four_Horloge", (hx0 + hx1) / 2 - 0.05, (hx0 + hx1) / 2 + 0.05, ya + 0.03, ya + 0.036,
         SOL + 0.76, SOL + 0.8, M["horloge"], collection="OBJ", sans_collision=1, sans_ombre=1)
    cube("SET_Plaque", hx0 + 0.03, hx1 - 0.03, ya + 0.05, yf - 0.05, SOL + h, SOL + h + 0.006, M["noir"],
         sans_collision=1)
    # Crédence en faïence (décor : l'ombre passe dessus au mur).
    cube("SET_Credence", x0, x1, yf - 0.008, yf, SOL + h, SOL + h + 0.6, M["faience"], sans_collision=1)
    # Hotte, sa cheminée, son ampoule.
    cube("SET_Hotte", hx0, hx1, 4.85, yf, SOL + 1.55, SOL + 1.72, M["inox"])
    cube("SET_Hotte_Cheminee", hx0 + 0.2, hx1 - 0.2, 5.1, yf, SOL + 1.72, PLAF, M["inox"])
    cube("SET_Hotte_Ampoule", (hx0 + hx1) / 2 - 0.04, (hx0 + hx1) / 2 + 0.04, 5.06, 5.14, SOL + 1.545, SOL + 1.55,
         M["ampoule"], sans_collision=1, sans_ombre=1)
    lum = bpy.data.lights.new("LUM_Hotte", "SPOT")
    lum.color = (1.0, 0.82, 0.55)
    lum.energy = 20
    lum.spot_size = math.radians(70)
    lum.spot_blend = 0.4
    o = bpy.data.objects.new("LUM_Hotte", lum)
    o.location = ((hx0 + hx1) / 2, 5.1, SOL + 1.53)
    o["lumiere"] = 1
    o["energie"] = 2.0
    o["portee"] = 1.2
    o["attenuation"] = 1.0
    o["brouillard"] = 1.0
    bpy.data.collections["LUM"].objects.link(o)
    # Interrupteur de la hotte, sur la crédence à gauche.
    cube("OBJ_Interrupteur_Hotte", 12.82, 12.9, yf - 0.02, yf - 0.008, SOL + h + 0.12, SOL + h + 0.2, M["blanc"],
         collection="OBJ", sans_collision=1)


def coin_du_chat(M):
    bm = bmesh.new()
    tore(bm, PANIER + V((0, 0, 0.05)), 0.2, 0.05, V((0, 0, 1)), seg=24, seg2=8)
    cylindre(bm, PANIER + V((0, 0, 0.012)), 0.21, 0.21, 0.024, seg=24)
    objet("SET_Panier_Chat", bm, [M["osier"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    ellipsoide(bm, PANIER + V((0, 0, 0.035)), (0.17, 0.17, 0.025), seg=20, anneaux=8)
    objet("SET_Panier_Coussin", bm, [M["coussin"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    cylindre(bm, PANIER + V((0.05, 0.75, 0.025)), 0.07, 0.09, 0.05, seg=16)
    objet("SET_Gamelle", bm, [M["inox"]], sans_collision=1, lisse=True)


def table(M):
    x0, x1, y0, y1, h = 13.7, 14.7, 3.4, 4.15, 0.75
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, SOL + h - 0.02)), (x1 - x0, y1 - y0, 0.04))
    for x in (x0 + 0.05, x1 - 0.05):
        for y in (y0 + 0.05, y1 - 0.05):
            boite(bm, V((x, y, SOL + (h - 0.04) / 2)), (0.05, 0.05, h - 0.04))
    objet("SET_Table", bm, [M["M_Bois_Meuble"]])
    bm = bmesh.new()
    cx, cy = x1 + 0.3, (y0 + y1) / 2
    boite(bm, V((cx, cy, SOL + 0.44)), (0.4, 0.4, 0.04))
    for dx in (-0.17, 0.17):
        for dy in (-0.17, 0.17):
            boite(bm, V((cx + dx, cy + dy, SOL + 0.21)), (0.035, 0.035, 0.42))
    boite(bm, V((cx + 0.18, cy, SOL + 0.7)), (0.035, 0.4, 0.5))
    objet("SET_Chaise", bm, [M["M_Bois_Meuble"]])


def eclair():
    lum = bpy.data.lights.new("LUM_Eclair", "SPOT")
    lum.color = (0.75, 0.82, 1.0)
    lum.energy = 80
    lum.spot_size = math.radians(80)
    lum.spot_blend = 0.5
    o = bpy.data.objects.new("LUM_Eclair", lum)
    o.location = (X1 - 0.08, sum(VITRE[:2]) / 2, SOL + 1.6)
    o.rotation_euler = V((-1.0, 0.0, -0.85)).to_track_quat("-Z", "Z").to_euler()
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
    empty("Morceau_Hotte", (sum(HOTTE) / 2, 5.05, SOL + PLAN[4]))
    cy0, cy1 = CHATIERE[:2]
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((X1 - 0.25, (cy0 + cy1) / 2, SOL)) @ Matrix.Diagonal((0.5, 0.7, 1, 1)))
    objet("ZONE_Sortie_Jardin", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/jardin.tscn", entree="Entree_Cuisine", par_hote=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    porte_jardin(M)
    frigo(M)
    plan_de_travail(M)
    coin_du_chat(M)
    table(M)
    eclair()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    print("[cuisine] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
