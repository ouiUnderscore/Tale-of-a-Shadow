"""Construit « Le hall » (palier, escalier et hall) dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (outils de couloir.py), construit le hall et enregistre
Shadow_Hall.blend. Ensuite : export_piece.py (PIECE=hall).

Conception : docs/maison_tutoriel.md (« Palier, escalier et hall »). Une
seule pièce sur deux niveaux, dans son propre repère : x = 0 (mur gauche,
la porte du salon) à LARGEUR (mur droit, la cuisine derrière), y = 0 (côté
caméra, mur fantôme) à PROFONDEUR (mur du fond, la porte d'entrée, la forêt
derrière), sol à z = 0. Le palier est une mezzanine à Z_PALIER, le long du
mur du fond, au-dessus de la porte d'entrée. Le plafond ne fait que de
l'ombre : la caméra voit d'au-dessus.

    mur du fond : porte d'entrée (en bas), fenêtre du palier (en haut)
    ┌──────────────────────────────────────────────────┐
    │ ░░░░░░░░░ PALIER (mezzanine, z 2,8) ░░░░░░░░░░░░ │
    │ ░░ portemanteau  PORTE   bottes  lampe ░░░░░░░░ │
    │ ┄┄┄┄┄┄┄┄┄┄┄┄ balustrade ┄┄┄┄┄┄┄┄┄┄┄┄┐ haut     │
    │                                     │ ESCALIER │
    PORTE                                 │ placard  │  ← la cuisine
    SALON                                 │ dessous  │
    │                                     │ bas      │
    │                              pilier ┘  tuyau  │
    └──────────────────────────────────────────────────┘
      côté caméra (mur fantôme)

Les lumières (scripts/pieces/hall.gd les allume selon le fusible) :
- la lune, par la fenêtre du palier : les barreaux de la balustrade et de
  la rampe la découpent en bandes sur les marches ;
- le perron (circuit de la cuisine) : par la vitre de la porte d'entrée et
  sous la porte ;
- sous la porte du salon, la cuisine allumée derrière (circuit de la cuisine) ;
- la lampe de secours, au sol près de la porte, quand la cuisine n'a plus le
  courant : un faisceau rasant sur la porte d'entrée.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_HALL_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre, ellipsoide = _c["boite"], _c["cylindre"], _c["ellipsoide"]
orienter, mat, TUILES = _c["orienter"], _c["mat"], _c["TUILES"]
objet, cube, image_teintee, nouveau_fichier = _c["objet"], _c["cube"], _c["image_teintee"], _c["nouveau_fichier"]
mur_perce = _c["mur_perce"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
# Matériaux à textures (Poly Haven) et vitres peintes : outils de cave.py.
_k = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "cave.py")}
exec(open(_k["__file__"], encoding="utf-8").read(), _k)
mat_texture, mat_image, vitre_peinte = _k["mat_texture"], _k["mat_image"], _k["vitre_peinte"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Hall.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
LARGEUR, PROFONDEUR = 6.4, 6.0
Z_PALIER = 2.8                             # dessus du plancher du palier
EP_PALIER = 0.2
HAUTEUR = 5.3                              # plafond (au-dessus du palier)
EP = 0.1                                   # épaisseur des murs
Y_PALIER = 4.8                             # bord du palier (balustrade)
PORTE_SALON = (1.0, 1.8, 2.05)             # y0, y1, hauteur (mur gauche)
PORTE_ENTREE = (2.6, 3.5, 2.1)             # x0, x1, hauteur (mur du fond)
JOUR_PORTE = 0.062                         # sous la porte d'entrée : comme les autres portes (0,012 + 0,05), la flaque y passe
VITRE_ENTREE = (1.15, 1.85)                # z0, z1 de la vitre de la porte d'entrée
FENETRE_PALIER = (3.0, 4.4, 3.3, 5.0)      # x0, x1, z0, z1 (mur du fond, au palier)
# L'escalier, contre le mur droit : du bas (y = Y_ESC) au palier.
ESC_X = (5.4, LARGEUR)
Y_ESC = 1.0
MARCHES = 14
MARCHE_H = Z_PALIER / MARCHES              # 0,2 : un saut de flaque par marche
MARCHE_L = (Y_PALIER - Y_ESC) / MARCHES
Y_PLACARD = 2.6                            # sous l'escalier, au-delà : le placard
PORTE_PLACARD = (3.5, 4.15)                # y0, y1 de sa porte (entrouverte)
# Portes du palier : la chambre (mur gauche, on en arrive), les parents (mur
# du fond, fermée, décor), la salle de bain (mur droit, avec un jour dessous :
# la flaque y passe).
PORTE_CHAMBRE = (5.0, 5.8)
PORTE_PARENTS = (0.9, 1.7)
PORTE_BAIN = (5.05, 5.85)
LAMPE_SECOURS = V((4.55, 5.35, 0.0))       # la lampe, au sol, vers la porte d'entrée
ENERGIE_SECOURS = 60.0
VISE_SECOURS_X = 2.8                       # elle vise le bas de la porte, côté gauche : on ne la contourne pas
PRISE_PORTE = V((4.95, PROFONDEUR, 0.28))  # circuit de la cuisine
PRISE_ESCALIER = V((ESC_X[0], 2.2, 0.28))  # circuit de la cave (22/12 ; flanc de l'escalier, hors des bandes de lune)


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Mur_Hall" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Mur_Hall"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Mur_Hall_diff", (1.0, 0.97, 0.88))
    M["mur"] = bpy.data.materials["M_Mur_Hall"]
    M["bois_sombre"] = mat("M_Bois_Escalier_Hall", (0.22, 0.13, 0.07), 0.55)
    M["metal"] = mat("M_Metal_Peint", (0.55, 0.56, 0.55), 0.5, 0.3)
    M["cuivre"] = mat("M_Cuivre", (0.72, 0.4, 0.22), 0.35, 1.0)
    # L'évacuation en PVC gris clair : dans le noir du hall, le cuivre (métal)
    # restait noir et passait pour une rampe (22/12).
    M["pvc"] = mat("M_PVC", (0.72, 0.72, 0.68), 0.45)
    M["plastique"] = mat("M_Plastique_Blanc", (0.85, 0.85, 0.82), 0.4)
    M["plastique_noir"] = mat("M_Plastique_Noir", (0.03, 0.03, 0.035), 0.5)
    M["caoutchouc"] = mat("M_Caoutchouc_Bottes", (0.1, 0.16, 0.1), 0.6)
    # Un manteau à carreaux (la laine bouclée de Poly Haven), un caban uni.
    M["manteau"] = mat_texture("M_Manteau_Laine", "wool_boucle")
    tex = next(n for n in M["manteau"].node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
    tex.image = image_teintee(tex.image, "M_Manteau_Laine_diff", (0.55, 0.4, 0.3))
    M["manteau_marine"] = mat("M_Manteau_Marine", (0.07, 0.09, 0.15), 0.9)
    M["feutre"] = mat("M_Feutre_Chapeau", (0.12, 0.1, 0.09), 0.95)
    M["semelle"] = mat("M_Semelle", (0.04, 0.04, 0.04), 0.8)
    M["paillasson"] = mat_image("M_Paillasson", "paillasson", 0.95)
    M["vue_palier"] = vitre_peinte("M_Vue_Palier", "vue_palier", 0.5)
    M["photos"] = [mat_image(f"M_Photo_Hall_{n}", f"photo_hall_{n}", 0.4) for n in (1, 2, 3)]
    # Pas de reflet calculé : en métal, le miroir ne montrait que le noir de
    # l'environnement. Un verre gris brillant, qui accroche un peu la nuit.
    M["miroir"] = mat("M_Miroir_Sombre", (0.4, 0.43, 0.47), 0.08)
    M["ceramique"] = mat("M_Ceramique_Bleue", (0.15, 0.25, 0.4), 0.25)
    M["vitre_givree"] = mat("M_Vitre_Givree", (0.6, 0.62, 0.6), 0.3)
    M["laiton"] = M["M_Laiton_Vieux"]
    M["diode"] = _emissif("M_Diode_Verte", (0.2, 1.0, 0.3), 4.0)
    M["verre_secours"] = _emissif("M_Verre_Secours", (1.0, 0.95, 0.8), 3.0)
    TUILES.update({"M_Mur_Hall": 2.0, "M_Bois_Escalier_Hall": 1.0, "M_Manteau_Laine": 0.35})
    return M


def _emissif(nom, c, force):
    m = mat(nom, c, 0.5)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (*c, 1)
    b.inputs["Emission Strength"].default_value = force
    return m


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


# --- Gros œuvre ---------------------------------------------------------------

def gros_oeuvre(M):
    L, P, H = LARGEUR, PROFONDEUR, HAUTEUR
    # Le sol passe sous les portes du salon et d'entrée.
    cube("SET_Sol", -EP, L + EP, -EP, P + EP, -0.05, 0.0, M["M_Sol_Parquet"])
    a, b, h = PORTE_SALON
    mur_perce("SET_Mur_Gauche", ("x", -EP, 0.0), -EP, P + EP, -0.05, H, [(a, b, -0.05, h)], M["mur"])
    c0, c1 = PORTE_BAIN
    mur_perce("SET_Mur_Droit", ("x", L, L + EP), -EP, P + EP, -0.05, H,
              [(c0, c1, Z_PALIER - 0.05, Z_PALIER + 2.02)], M["mur"])
    x0, x1, h = PORTE_ENTREE
    fx0, fx1, fz0, fz1 = FENETRE_PALIER
    mur_perce("SET_Mur_Fond", ("y", P, P + EP), -EP, L + EP, -0.05, H,
              [(x0, x1, -0.05, h), (fx0, fx1, fz0, fz1)], M["mur"])
    # Côté caméra et plafond : ils ne font que de l'ombre.
    cube("SET_Mur_Camera_Fantome", -EP, L + EP, -EP, 0.0, -0.05, H, M["mur"], fantome=1)
    cube("SET_Plafond", -EP, L + EP, -EP, P + EP, H, H + 0.1, M["mur"], fantome=1)
    # Le palier : un plancher sur le mur du fond, de mur à mur.
    cube("SET_Palier", 0.0, L, Y_PALIER, P, Z_PALIER - EP_PALIER, Z_PALIER, M["M_Sol_Parquet"])
    cube("SET_Palier_Rive", 0.0, ESC_X[0], Y_PALIER - 0.02, Y_PALIER, Z_PALIER - EP_PALIER - 0.02, Z_PALIER,
         M["M_Plinthe"], sans_collision=1)
    # Les plinthes (décor), en bas et au palier.
    bm = bmesh.new()
    for (xa, xb, ya, yb, z) in [(0.0, x0, P - 0.015, P, 0.0), (x1, L, P - 0.015, P, 0.0),
                                (0.0, 0.015, 0.0, a, 0.0), (0.0, 0.015, b, P, 0.0),
                                (L - 0.015, L, 0.0, Y_ESC, 0.0),
                                (0.0, L, P - 0.015, P, Z_PALIER), (0.0, 0.015, Y_PALIER, P, Z_PALIER),
                                (L - 0.015, L, Y_PALIER, PORTE_BAIN[0], Z_PALIER),
                                (L - 0.015, L, PORTE_BAIN[1], P, Z_PALIER)]:
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, z + 0.05)), (xb - xa, yb - ya, 0.1))
    objet("SET_Plinthes", bm, [M["M_Plinthe"]], sans_collision=1)


def porte_salon(M):
    """La porte du salon, dans le mur gauche, avec un jour dessous (la flaque
    s'y glisse) ; derrière, un peu du sol du salon."""
    a, b, h = PORTE_SALON
    cube("OBJ_Porte_Salon", -0.07, -0.03, a, b, 0.012, h, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.06, a, 0.0, h + 0.06), (b, b + 0.06, 0.0, h + 0.06),
                             (a - 0.06, b + 0.06, h, h + 0.06)]:
        boite(bm, V((0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Porte_Salon_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.0, b - 0.08, 1.0)), 0.018, 0.018, 0.08, rot=orienter(V((1, 0, 0))), seg=12)
    objet("OBJ_Porte_Salon_Poignee", bm, [M["laiton"]], collection="OBJ", sans_collision=1)
    cube("SET_Salon_Sol", -0.9, -EP, a - 0.1, b + 0.1, -0.05, 0.0, M["M_Sol_Parquet"])


def porte_entree(M):
    """La porte d'entrée, au fond, sous le palier : une vitre givrée en haut
    (le perron allumé y passe), un jour dessous. Derrière, le perron."""
    x0, x1, h = PORTE_ENTREE
    P = PROFONDEUR
    z0, z1 = VITRE_ENTREE
    m = 0.12
    # Le battant, percé de sa vitre, au-dessus du jour où la flaque passe
    # (posé ici, et non par hall.gd : sa collision garde le trou de la vitre,
    # par où le perron éclaire le hall).
    mur_perce("OBJ_Porte_Entree", ("y", P + 0.03, P + 0.07), x0, x1, JOUR_PORTE, h,
              [(x0 + m, x1 - m, z0, z1)], M["M_Porte"], collection="OBJ")
    cube("SET_Porte_Entree_Vitre", x0 + m, x1 - m, P + 0.045, P + 0.055, z0, z1, M["vitre_givree"],
         sans_ombre=1, sans_collision=1, non_adherent=1)
    bm = bmesh.new()
    for (xa, xb, za, zb) in [(x0 - 0.07, x0, 0.0, h + 0.07), (x1, x1 + 0.07, 0.0, h + 0.07),
                             (x0 - 0.07, x1 + 0.07, h, h + 0.07)]:
        boite(bm, V(((xa + xb) / 2, P - 0.01, (za + zb) / 2)), (xb - xa, 0.04, zb - za))
    objet("SET_Porte_Entree_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((x1 - 0.1, P, 1.0)), 0.02, 0.02, 0.1, rot=orienter(V((0, 1, 0))), seg=12)
    boite(bm, V((x1 - 0.16, P - 0.05, 1.0)), (0.13, 0.02, 0.022))
    objet("OBJ_Porte_Entree_Poignee", bm, [M["laiton"]], collection="OBJ", sans_collision=1)
    # Le perron : une dalle, et le mur de la façade autour de la lampe.
    cube("SET_Perron", x0 - 0.8, x1 + 0.8, P + EP, P + 1.3, -0.05, 0.0, M["M_Plinthe"])
    bm = bmesh.new()
    cylindre(bm, V(((x0 + x1) / 2, P + 0.16, h + 0.3)), 0.06, 0.05, 0.18, seg=16)
    boite(bm, V(((x0 + x1) / 2, P + EP + 0.02, h + 0.3)), (0.12, 0.04, 0.2))
    objet("SET_Lampe_Perron", bm, [M["metal"]], sans_ombre=1, sans_collision=1)


def escalier(M):
    """L'escalier contre le mur droit, du hall au palier : quatorze marches
    de 0,2 m (un saut de flaque chacune). Dessous, au-delà de Y_PLACARD, le
    placard, sa porte entrouverte : le noir total."""
    x0, x1 = ESC_X
    bm = bmesh.new()
    nez = bmesh.new()
    tapis = bmesh.new()
    for i in range(MARCHES):
        y0 = Y_ESC + MARCHE_L * i
        haut = MARCHE_H * (i + 1)
        bas = 0.0 if y0 < Y_PLACARD else max(0.0, haut - 0.45)
        boite(bm, V(((x0 + x1) / 2, y0 + MARCHE_L / 2, (haut + bas) / 2)), (x1 - x0, MARCHE_L, haut - bas))
        boite(nez, V(((x0 + x1) / 2, y0 - 0.012, haut - 0.012)), (x1 - x0, 0.025, 0.024))
        boite(tapis, V(((x0 + x1) / 2 + 0.06, y0 + MARCHE_L / 2, haut + 0.004)), (0.72, MARCHE_L, 0.008))
    objet("SET_Escalier", bm, [M["bois_sombre"]])
    # Les nez de marche, sans collision : ils dépassent de 1,2 cm et, collée
    # à la contremarche, la flaque s'y cognait comme à un plafond en sautant.
    objet("SET_Escalier_Nez", nez, [M["bois_sombre"]], sans_collision=1)
    # Le tapis, sans collision : avec ses 8 mm, une marche passait à 0,208 m,
    # plus haut que le saut de la flaque (0,204), et le haut de l'escalier
    # faisait un rebord qui l'arrêtait.
    objet("SET_Escalier_Tapis", tapis, [M["M_Tapis"]], sans_collision=1)
    # La cloison du placard, sous les marches : du sol au dessous des marches.
    a, b = PORTE_PLACARD
    bm = bmesh.new()

    def dessous(y):
        return MARCHE_H * ((y - Y_ESC) / MARCHE_L + 1) - 0.45

    morceaux = [(Y_PLACARD, a, 0.0), (b, Y_PALIER, 0.0), (a, b, 1.25)]
    for (ya, yb, z0) in morceaux:
        v = [bm.verts.new((x0, ya, z0)), bm.verts.new((x0, yb, z0)),
             bm.verts.new((x0, yb, dessous(yb))), bm.verts.new((x0, ya, dessous(ya)))]
        bm.faces.new(v)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.04)
    objet("SET_Cloison_Placard", bm, [M["M_Plinthe"]])
    # La porte du placard, entrouverte (pivot côté a).
    porte = cube("OBJ_Porte_Placard", -0.02, 0.0, 0.0, b - a - 0.02, 0.012, 1.22, M["M_Porte"], collection="OBJ")
    porte.location = (x0 - 0.02, a + 0.01, 0.0)
    porte.rotation_euler = (0.0, 0.0, math.radians(-35))
    # Rampe côté hall : barreaux, main courante, pilier en bas, poteau en haut.
    bm = bmesh.new()
    x = x0 + 0.05
    for i in range(MARCHES):
        haut = MARCHE_H * (i + 1)
        for k in range(2):
            y = Y_ESC + MARCHE_L * (i + 0.25 + 0.5 * k)
            cylindre(bm, V((x, y, haut + 0.45)), 0.013, 0.013, 0.9, seg=8)
    p0, p1 = V((x, Y_ESC, MARCHE_H + 0.92)), V((x, Y_PALIER, Z_PALIER + 0.92))
    cylindre(bm, (p0 + p1) / 2, 0.03, 0.03, (p1 - p0).length, rot=orienter(p1 - p0, V((1, 0, 0))), seg=10)
    objet("SET_Rampe", bm, [M["bois_sombre"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    boite(bm, V((x, Y_ESC - 0.02, 0.55)), (0.11, 0.11, 1.1))
    ellipsoide(bm, V((x, Y_ESC - 0.02, 1.15)), (0.065, 0.065, 0.065), seg=14, anneaux=8)
    boite(bm, V((x, Y_PALIER, Z_PALIER + 0.5)), (0.09, 0.09, 1.0))
    objet("SET_Pilier_Escalier", bm, [M["bois_sombre"]], lisse=False)


def balustrade(M):
    """La balustrade du palier, à balustres plats (des planches chantournées
    de 7 cm, autant de vide entre elles) : la lune y passe en bandes, et
    l'ombre d'un balustre est plus large que la flaque."""
    bm = bmesh.new()
    y = Y_PALIER - 0.04
    x1 = ESC_X[0]
    n = int(x1 / 0.14)
    for i in range(n + 1):
        xb = 0.06 + (x1 - 0.12) * i / n
        boite(bm, V((xb, y, Z_PALIER + 0.48)), (0.07, 0.022, 0.86))
        boite(bm, V((xb, y, Z_PALIER + 0.48)), (0.045, 0.026, 0.3))
    boite(bm, V((x1 / 2, y, Z_PALIER + 0.93)), (x1, 0.07, 0.05))
    boite(bm, V((x1 / 2, y, Z_PALIER + 0.04)), (x1, 0.05, 0.05))
    objet("SET_Balustrade", bm, [M["bois_sombre"]], lisse=True)


def fenetre_palier(M):
    """La fenêtre du palier, sur la forêt : la lune entre par là."""
    fx0, fx1, fz0, fz1 = FENETRE_PALIER
    P = PROFONDEUR
    y = P + 0.05
    bm = bmesh.new()
    e = 0.06
    for (cx, cz, sx, sz) in [((fx0 + fx1) / 2, fz0 + e / 2, fx1 - fx0, e), ((fx0 + fx1) / 2, fz1 - e / 2, fx1 - fx0, e),
                             (fx0 + e / 2, (fz0 + fz1) / 2, e, fz1 - fz0), (fx1 - e / 2, (fz0 + fz1) / 2, e, fz1 - fz0),
                             ((fx0 + fx1) / 2, (fz0 + fz1) / 2, 0.04, fz1 - fz0),
                             ((fx0 + fx1) / 2, fz0 + (fz1 - fz0) * 0.66, fx1 - fx0, 0.035)]:
        boite(bm, V((cx, y, cz)), (sx, 0.08, sz))
    boite(bm, V(((fx0 + fx1) / 2, P - 0.04, fz0 - 0.02)), (fx1 - fx0 + 0.12, 0.1, 0.04))
    objet("SET_Fenetre_Palier_Cadre", bm, [M["M_Plinthe"]], non_adherent=1)
    # Derrière la vitre, la nuit sur la forêt, la lune au-dessus du cadre
    # (tools/textures/vue_palier.py ; une image qui brille n'éclaire rien).
    vitre = cube("SET_Fenetre_Palier_Vitre", fx0, fx1, y - 0.005, y + 0.005, fz0, fz1, M["vue_palier"],
                 sans_ombre=1, sans_collision=1, non_adherent=1)
    couche = vitre.data.uv_layers.active.data
    for lp in vitre.data.loops:
        q = vitre.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((q.x - fx0) / (fx1 - fx0), (q.z - fz0) / (fz1 - fz0))


def portes_palier(M):
    """Les portes du palier : la chambre de l'enfant (mur gauche, on en
    arrive), les parents (mur du fond, fermée, décor), la salle de bain (mur
    droit) : elle est dans l'épaisseur du mur percé, avec un jour dessous, et
    derrière, un peu du sol de la salle de bain."""
    z = Z_PALIER
    P, L = PROFONDEUR, LARGEUR
    for (nom, axe, a, b) in [("Chambre", "x0", *PORTE_CHAMBRE), ("Parents", "y", *PORTE_PARENTS),
                             ("Bain", "x1", *PORTE_BAIN)]:
        if axe == "y":
            cube(f"SET_Porte_{nom}", a, b, P - 0.03, P, z + 0.012, z + 2.02, M["M_Porte"])
            chambranle = [((a + b) / 2 + d, P - 0.02, z + c, sx, 0.04, sz) for (d, c, sx, sz) in
                          [(-(b - a) / 2 - 0.03, 1.04, 0.06, 2.08), ((b - a) / 2 + 0.03, 1.04, 0.06, 2.08),
                           (0.0, 2.05, b - a + 0.12, 0.06)]]
            poignee = V((b - 0.08, P - 0.05, z + 1.0))
        else:
            if nom == "Bain":
                # Dans l'épaisseur du mur, comme la porte du salon : la flaque
                # passe dessous (jour réglé dans hall.gd).
                cube("OBJ_Porte_Bain", L + 0.03, L + 0.07, a, b, z + 0.012, z + 2.02, M["M_Porte"], collection="OBJ")
                cube("SET_Bain_Sol", L + EP, L + 0.9, a - 0.1, b + 0.1, z - 0.05, z, M["M_Sol_Parquet"])
            else:
                x = 0.0 if axe == "x0" else L - 0.03
                cube(f"SET_Porte_{nom}", x, x + 0.03, a, b, z + 0.012, z + 2.02, M["M_Porte"])
            xc = 0.02 if axe == "x0" else L - 0.02
            chambranle = [(xc, (a + b) / 2 + d, z + c, 0.04, sy, sz) for (d, c, sy, sz) in
                          [(-(b - a) / 2 - 0.03, 1.04, 0.06, 2.08), ((b - a) / 2 + 0.03, 1.04, 0.06, 2.08),
                           (0.0, 2.05, b - a + 0.12, 0.06)]]
            poignee = V((0.05 if axe == "x0" else (L + 0.01 if nom == "Bain" else L - 0.05), b - 0.08, z + 1.0))
        bm = bmesh.new()
        for (cx, cy, cz, sx, sy, sz) in chambranle:
            boite(bm, V((cx, cy, cz)), (sx, sy, sz))
        objet(f"SET_Porte_{nom}_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
        bm = bmesh.new()
        ellipsoide(bm, poignee, (0.025, 0.025, 0.025), seg=10, anneaux=6)
        objet(f"SET_Porte_{nom}_Poignee", bm, [M["laiton"]], sans_collision=1)


# --- Ce qu'on découvre au premier passage --------------------------------------

def entree(M):
    """Autour de la porte d'entrée : l'interrupteur (qui ne sert à rien), son
    câble le long de la plinthe vers la cuisine, les deux prises, la lampe de
    secours sur son socle, les bottes, le portemanteau, le paillasson."""
    P, L = PROFONDEUR, LARGEUR
    x0, x1, _h = PORTE_ENTREE
    # L'interrupteur, à droite de la porte.
    bm = bmesh.new()
    boite(bm, V((x1 + 0.25, P - 0.01, 1.05)), (0.08, 0.02, 0.08))
    objet("OBJ_Interrupteur_Perron", bm, [M["plastique"]], collection="OBJ", sans_collision=1)
    # Son câble : il descend, puis longe la plinthe jusqu'au mur de la cuisine.
    bm = bmesh.new()
    xi = x1 + 0.25
    cylindre(bm, V((xi, P - 0.012, 0.6)), 0.006, 0.006, 0.9, seg=6)
    a, b = V((xi, P - 0.012, 0.13)), V((L, P - 0.012, 0.13))
    cylindre(bm, (a + b) / 2, 0.006, 0.006, (b - a).length, rot=orienter(b - a), seg=6)
    objet("SET_Cable_Perron", bm, [M["plastique"]], sans_collision=1, sans_ombre=1)
    # Les prises : près de la porte (circuit de la cuisine), au pied de
    # l'escalier (circuit de la cave, 22/12).
    for nom, p, n in [("Porte", PRISE_PORTE, V((0, -1, 0))), ("Escalier", PRISE_ESCALIER, V((-1, 0, 0)))]:
        bm = bmesh.new()
        boite(bm, p + n * 0.008, (0.08 if n.y else 0.016, 0.016 if n.y else 0.08, 0.08))
        objet(f"OBJ_Prise_{nom}", bm, [M["plastique"]], collection="OBJ", sans_collision=1)
    # Au-dessus de la prise de l'escalier, la même étiquette qu'au tableau de
    # la cave, en petit : l'ampoule, le pictogramme de la cave (22/12). Le
    # tiers droit de l'image (tools/textures/pictos_tableau.py).
    bm = bmesh.new()
    q = PRISE_ESCALIER
    xe, demi, z0, z1 = q.x - 0.003, 0.065, q.z + 0.07, q.z + 0.17
    vs = [bm.verts.new(V((xe, q.y + dy, z))) for dy, z in ((demi, z0), (-demi, z0), (-demi, z1), (demi, z1))]
    f = bm.faces.new(vs)
    f.normal_update()
    if f.normal.x > 0:
        f.normal_flip()
    uv = bm.loops.layers.uv.new("UVMap")
    coins = {vs[0]: (2 / 3, 0.0), vs[1]: (1.0, 0.0), vs[2]: (1.0, 1.0), vs[3]: (2 / 3, 1.0)}
    for boucle in f.loops:
        boucle[uv].uv = coins[boucle.vert]
    objet("SET_Etiquette_Prise_Cave", bm, [mat_image("M_Tableau_Pictos", "pictos_tableau", 0.75)],
          sans_collision=1, sans_ombre=1)
    # La lampe de secours : un boîtier sur son socle de recharge, le verre
    # tourné vers la porte d'entrée ; une diode verte (elle charge).
    c = LAMPE_SECOURS
    vise = V((VISE_SECOURS_X, P - 0.1, 0.0)) - c
    ang = math.atan2(vise.y, vise.x)
    rot = Matrix.Rotation(ang, 4, "Z")
    bm = bmesh.new()
    boite(bm, c + V((0, 0, 0.015)), (0.2, 0.14, 0.03))
    objet("OBJ_Socle_Secours", bm, [M["plastique_noir"]], collection="OBJ")
    bm = bmesh.new()
    boite(bm, c + V((0, 0, 0.09)), (0.18, 0.11, 0.12), rot=rot)
    boite(bm, c + V((0, 0, 0.165)), (0.05, 0.03, 0.03), rot=rot)
    objet("OBJ_Lampe_Secours", bm, [M["plastique"]], collection="OBJ")
    u = V((math.cos(ang), math.sin(ang), 0.0))
    bm = bmesh.new()
    boite(bm, c + u * 0.092 + V((0, 0, 0.09)), (0.006, 0.09, 0.08), rot=rot)
    objet("OBJ_Verre_Secours", bm, [M["verre_secours"]], collection="OBJ", sans_ombre=1, sans_collision=1)
    bm = bmesh.new()
    ellipsoide(bm, c - u * 0.06 + V((0, 0, 0.032)), (0.008, 0.008, 0.005), seg=8, anneaux=4)
    objet("OBJ_Diode_Secours", bm, [M["diode"]], collection="OBJ", sans_ombre=1, sans_collision=1)
    # Le fil du socle à la prise près de la porte.
    bm = bmesh.new()
    a = c + V((0.08, 0.03, 0.01))
    b = V((PRISE_PORTE.x, P - 0.03, 0.01))
    cylindre(bm, (a + b) / 2, 0.005, 0.005, (b - a).length, rot=orienter(b - a), seg=6)
    cylindre(bm, V((b.x, P - 0.02, 0.14)), 0.005, 0.005, 0.28, seg=6)
    objet("OBJ_Fil_Secours", bm, [M["plastique_noir"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    # Débranché : le fil en boucle au pied du socle, la fiche au bout
    # (hall.gd l'affiche à la place du fil branché).
    bm = bmesh.new()
    n = 10
    for k in range(n):
        t0, t1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        a = c + V((0.26 + 0.12 * math.cos(t0), -0.05 + 0.09 * math.sin(t0), 0.006))
        b = c + V((0.26 + 0.12 * math.cos(t1), -0.05 + 0.09 * math.sin(t1), 0.006))
        cylindre(bm, (a + b) / 2, 0.005, 0.005, (b - a).length, rot=orienter(b - a), seg=6)
    a, b = c + V((0.08, 0.03, 0.006)), c + V((0.16, -0.02, 0.006))
    cylindre(bm, (a + b) / 2, 0.005, 0.005, (b - a).length, rot=orienter(b - a), seg=6)
    boite(bm, c + V((0.4, -0.05, 0.012)), (0.04, 0.03, 0.024))
    objet("OBJ_Fil_Secours_Libre", bm, [M["plastique_noir"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    # Rebranché au pied de l'escalier (circuit du salon) : le fil longe le
    # sol jusqu'à la prise, sur le côté de l'escalier.
    bm = bmesh.new()
    q = PRISE_ESCALIER
    pts = [c + V((0.08, 0.03, 0.006)), V((c.x + 0.4, c.y - 0.4, 0.006)), V((q.x - 0.03, q.y + 0.3, 0.006)),
           V((q.x - 0.03, q.y, 0.006))]
    for a, b in zip(pts, pts[1:]):
        cylindre(bm, (a + b) / 2, 0.005, 0.005, (b - a).length, rot=orienter(b - a), seg=6)
    cylindre(bm, V((q.x - 0.03, q.y, 0.14)), 0.005, 0.005, 0.28, seg=6)
    objet("OBJ_Fil_Secours_Escalier", bm, [M["plastique_noir"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    # Les bottes, près de la porte, hors du faisceau de la lampe de secours.
    # Des bottes de pluie : la tige, évasée en haut, sur un pied arrondi et
    # sa semelle (même encombrement que le jeu a réglé : 0,2 × 0,11 × 0,34).
    for i, (bx, by) in enumerate([(3.62, 4.75), (3.9, 4.8)]):   # écartées : on en tire une seule
        bm = bmesh.new()
        tige = [(0.07, 0.054, 0.058), (0.2, 0.052, 0.056), (0.31, 0.056, 0.062), (0.34, 0.058, 0.064)]
        revolution(bm, [(V((bx, by, z)), rx, ry) for (z, rx, ry) in tige], seg=16, fond=False)
        ellipsoide(bm, V((bx - 0.075, by, 0.05)), (0.085, 0.05, 0.045), seg=16, anneaux=8)
        # Le cou-de-pied : plein jusqu'aux bords (son ombre protège celui
        # qui tire la botte dans le faisceau).
        boite(bm, V((bx - 0.045, by, 0.045)), (0.19, 0.1, 0.07))
        # La semelle, dans le même objet (elle suit la botte qu'on tire).
        boite(bm, V((bx - 0.055, by, 0.006)), (0.2, 0.095, 0.012), mi=1)
        objet(f"OBJ_Botte_{i + 1}", bm, [M["caoutchouc"], M["semelle"]], collection="OBJ", lisse=True)
    # Le portemanteau, à gauche de la porte, et ses manteaux.
    bm = bmesh.new()
    px, py = 1.6, P - 0.25
    cylindre(bm, V((px, py, 0.9)), 0.025, 0.025, 1.8, seg=10)
    for k in range(4):
        a = k * math.pi / 2
        cylindre(bm, V((px + 0.18 * math.cos(a), py + 0.18 * math.sin(a), 0.03)), 0.02, 0.02, 0.4,
                 rot=orienter(V((math.cos(a), math.sin(a), 0.15))), seg=8)
    ellipsoide(bm, V((px, py, 1.82)), (0.04, 0.04, 0.04), seg=10, anneaux=6)
    objet("SET_Portemanteau", bm, [M["bois_sombre"]], lisse=True)
    # Les patères, en haut, et deux manteaux qui y pendent : épaules
    # tombantes, plus larges vers le bas ; un chapeau sur la boule.
    bm = bmesh.new()
    for a in (0.0, math.pi * 0.66, math.pi * 1.33):
        d = V((math.cos(a), math.sin(a), 0.0))
        cylindre(bm, V((px, py, 1.7)) + d * 0.07, 0.01, 0.01, 0.16, rot=orienter(d + V((0, 0, 0.6))), seg=8)
    objet("SET_Pateres", bm, [M["bois_sombre"]], lisse=True, sans_collision=1)
    for nom, (cx, cy), m, long in [("Laine", (px - 0.14, py + 0.02), M["manteau"], 0.95),
                                   ("Marine", (px + 0.13, py - 0.03), M["manteau_marine"], 0.8)]:
        haut = 1.68
        # Il tombe droit, à peine plus large aux hanches.
        rangs = [(haut, 0.03, 0.03), (haut - 0.04, 0.1, 0.06), (haut - 0.1, 0.165, 0.08),
                 (haut - 0.25, 0.175, 0.09), (haut - 0.5, 0.165, 0.088), (haut - long + 0.04, 0.175, 0.092),
                 (haut - long, 0.16, 0.085)]
        bm = bmesh.new()
        revolution(bm, [(V((cx, cy, z)), rx, ry) for (z, rx, ry) in rangs], seg=20, fond=True)
        # Les manches, le long du corps.
        for sx in (-1, 1):
            a, b = V((cx + sx * 0.17, cy, haut - 0.14)), V((cx + sx * 0.2, cy + 0.02, haut - 0.65))
            cylindre(bm, (a + b) / 2, 0.045, 0.05, (b - a).length, rot=orienter(b - a), seg=12)
        objet(f"SET_Manteau_{nom}", bm, [m], lisse=True, sans_collision=1)
    bm = bmesh.new()
    ellipsoide(bm, V((px, py, 1.86)), (0.1, 0.1, 0.012), seg=20, anneaux=4)
    revolution(bm, [(V((px, py, z)), r, r) for (z, r) in [(1.86, 0.065), (1.93, 0.06), (1.95, 0.045)]], seg=20,
               fond=True)
    objet("SET_Chapeau", bm, [M["feutre"]], lisse=True, sans_collision=1)
    # Le paillasson, devant la porte (plat : on marche dessus). Il s'arrête
    # avant le battant : sur ses 6 mm, la flaque ne passerait plus dessous.
    # Un simple plan (pas de tranche qui scintille), sans collision.
    a0, a1, b0, b1 = x0 - 0.05, x1 + 0.05, P - 0.75, P - 0.2
    bm = bmesh.new()
    bm.faces.new([bm.verts.new((x, y, 0.004)) for (x, y) in [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]])
    o = objet("SET_Paillasson", bm, [M["paillasson"]], sans_ombre=1, sans_collision=1)
    couche = o.data.uv_layers.active.data
    for lp in o.data.loops:
        q = o.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((q.x - a0) / (a1 - a0), (q.y - b0) / (b1 - b0))


def tuyau(M):
    """Retiré le 23/12 (pas crédible dans une maison : le joueur doit vouloir
    la cuisine, ne pas pouvoir y entrer, et penser aux tuyaux lui-même).
    Gardé pour mémoire, plus appelé.

    Le tuyau apparent, l'évacuation de la salle de bain : il sort du mur
    de la cuisine, près du sol, côté caméra, puis suit la montée de
    l'escalier contre le mur droit, sous les photos, et rentre dans le mur à
    côté de la porte de la salle de bain. Une ligne qui mène l'œil du bas du
    hall jusqu'à l'étage ; le glouglou y est posé (hall.gd). Sans collision
    ni ombre : il ne change rien au jeu."""
    L = LARGEUR
    r = 0.05
    x = L - 0.08
    au_dessus = 0.6                            # au-dessus du nez des marches
    y0 = 0.45
    z_bas = 0.35
    z_esc = lambda y: (y - Y_ESC) / MARCHE_L * MARCHE_H + au_dessus
    pts = [V((x, y0, z_bas)), V((x, y0, z_esc(Y_ESC))), V((x, Y_ESC, z_esc(Y_ESC))),
           V((x, Y_PALIER, z_esc(Y_PALIER))), V((x, PORTE_BAIN[0] - 0.12, z_esc(Y_PALIER)))]
    bm = bmesh.new()
    # Sortie du mur de la cuisine, et rentrée à côté de la salle de bain.
    for p in (pts[0], pts[-1]):
        a, b = V((L, p.y, p.z)), p
        cylindre(bm, (a + b) / 2, r, r, (a - b).length, rot=orienter(b - a), seg=14)
    for a, b in zip(pts, pts[1:]):
        cylindre(bm, (a + b) / 2, r, r, (b - a).length, rot=orienter(b - a), seg=14)
    for p in pts:
        ellipsoide(bm, p, (r * 1.15, r * 1.15, r * 1.15), seg=14, anneaux=7)
    # Colliers boulonnés au mur, environ tous les 90 cm.
    for a, b in zip(pts, pts[1:]):
        n = int((b - a).length / 0.9)
        for k in range(1, n + 1):
            q = a.lerp(b, k / (n + 1))
            boite(bm, V(((x + L) / 2, q.y, q.z)), (L - x, 0.05, 0.03))
    objet("SET_Tuyau", bm, [M["pvc"]], lisse=True, sans_collision=1, sans_ombre=1)


# --- Lumières et repères --------------------------------------------------------

def lumieres():
    """La lune (toujours) ; le perron et la cuisine sous la porte du salon
    (circuit de la cuisine) ; la lampe de secours (cuisine sans courant).
    hall.gd les allume selon le fusible."""
    P = PROFONDEUR
    # La lune entre par la fenêtre du palier, passe la balustrade, qui la
    # découpe en bandes, et tombe sur le bas de l'escalier et le sol devant.
    lum = bpy.data.lights.new("LUM_Lune", "SUN")
    lum.color = (0.55, 0.66, 1.0)
    o = bpy.data.objects.new("LUM_Lune", lum)
    o.location = (3.7, P + 1.0, 5.0)
    o.rotation_euler = V((0.3, -0.75, -0.62)).to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 0.5
    # Pas de brouillard : la caméra est dehors, derrière le mur fantôme, et
    # la lune y éclairerait le brouillard entre elle et la pièce.
    o["brouillard"] = 0.0
    bpy.data.collections["LUM"].objects.link(o)
    # Le perron : la même lampe que par le soupirail de la cave.
    x0, x1, h = PORTE_ENTREE
    _lumiere("LUM_Perron", "SPOT", V(((x0 + x1) / 2, P + 0.3, h + 0.25)), (0.0, -0.55, -1.0),
             (1.0, 0.72, 0.42), 110, 0.15, energie=32.0, portee=9.0, attenuation=0.6, brouillard=0.1)
    # Sous la porte d'entrée et sous celle du salon : un fil de lumière (comme
    # sous la porte de la cuisine, vue de la cave).
    _lumiere("LUM_Sous_Porte_Entree", "SPOT", V(((x0 + x1) / 2, P + 0.25, 0.03)), (0.0, -1.0, -0.12),
             (1.0, 0.75, 0.48), 80, 0.3, energie=1.5, portee=0.9, attenuation=1.5, brouillard=0.0)
    # Sous la porte du salon, le fil est faible (la cuisine éclaire l'arche,
    # à 7 m de cette porte) : on le voit, mais il ne brûle pas ; au premier
    # passage, le salon est une fausse piste où l'on peut entrer (17/12).
    a, b, _h = PORTE_SALON
    _lumiere("LUM_Sous_Porte_Salon", "SPOT", V((-0.25, (a + b) / 2, 0.03)), (1.0, 0.0, -0.12),
             (1.0, 0.8, 0.55), 80, 0.3, energie=0.15, portee=0.9, attenuation=1.5, brouillard=0.0)
    # La lampe de secours : au ras du sol, vers le bas de la porte d'entrée.
    # Rasante, elle éclaire peu le sol par mètre carré : elle est forte (une
    # lampe de secours à LED, faite pour éclairer une pièce entière).
    c = LAMPE_SECOURS
    vise = V((VISE_SECOURS_X, P - 0.1, 0.1))
    p = c + V((0, 0, 0.09))
    u = (vise - p).normalized()
    _lumiere("LUM_Secours", "SPOT", p + V((u.x, u.y, 0)).normalized() * 0.1, tuple(vise - p),
             (1.0, 0.96, 0.85), 70, 0.3, energie=ENERGIE_SECOURS, portee=6.0, attenuation=1.0, brouillard=0.15)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    a, b, _h = PORTE_SALON
    empty("Entree_Salon", (0.25, (a + b) / 2, 0.0))
    empty("Pied_Escalier", (4.9, 1.2, 0.0))
    empty("Placard", (5.9, 3.8, 0.0))
    empty("Palier", (3.0, 5.4, Z_PALIER))
    # On arrive de la chambre, sous sa porte, sur le palier.
    c0, c1 = PORTE_CHAMBRE
    empty("Entree_Chambre", (0.25, (c0 + c1) / 2, Z_PALIER))
    empty("Lampe_Secours", tuple(LAMPE_SECOURS))     # l'axe autour duquel on la tourne
    x0, x1, _h = PORTE_ENTREE
    empty("Porte_Entree", ((x0 + x1) / 2, PROFONDEUR - 0.3, 0.0))
    zone = mat("M_Zone_Sortie", (0.2, 0.9, 0.3))
    # Sous la porte du salon (flaque seulement).
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((-0.3, (a + b) / 2, 0.0))
                          @ Matrix.Diagonal((0.4, (b - a) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Salon", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/salon.tscn", entree="Entree_Hall", flaque_seulement=1)
    # Passé sous la porte d'entrée : toute la dalle du perron (en s'étirant,
    # la flaque file parfois en biais), puis le jardin.
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation(((x0 + x1) / 2, PROFONDEUR + 0.7, 0.0))
                          @ Matrix.Diagonal(((x1 - x0) + 1.6, 1.1, 1, 1)))
    objet("ZONE_Sortie_Jardin", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/jardin.tscn", entree="Entree_Hall", flaque_seulement=1)
    # Sous la porte de la salle de bain (flaque seulement) ; on en revient
    # un pas devant elle, sur le palier.
    c0, c1 = PORTE_BAIN
    empty("Entree_Bain", (LARGEUR - 0.3, (c0 + c1) / 2, Z_PALIER))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((LARGEUR + 0.45, (c0 + c1) / 2, Z_PALIER))
                          @ Matrix.Diagonal((0.4, (c1 - c0) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Bain", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/salle_de_bain.tscn", entree="Entree_Palier", flaque_seulement=1)


def revolution(bm, rangs, seg=16, fond=True):
    """Une forme en anneaux elliptiques [(centre, rx, ry)] de bas en haut ou de
    haut en bas ; `fond` ferme les deux bouts."""
    anneaux = []
    for (c, rx, ry) in rangs:
        anneaux.append([bm.verts.new(c + V((rx * math.cos(2 * math.pi * k / seg),
                                             ry * math.sin(2 * math.pi * k / seg), 0.0))) for k in range(seg)])
    for a, b in zip(anneaux, anneaux[1:]):
        for k in range(seg):
            bm.faces.new([a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]])
    if fond:
        for bout in (anneaux[0], anneaux[-1]):
            bm.faces.new(bout)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))


def photos(M):
    """Trois photos de famille le long de l'escalier, sur le mur droit, à
    hauteur d'yeux au-dessus des marches (tools/textures/photos_hall.py)."""
    L = LARGEUR
    for n, y in enumerate((2.2, 3.1, 4.0)):
        h = (y - Y_ESC) / MARCHE_L * MARCHE_H
        a, b, z0 = y - 0.17, y + 0.17, h + 1.05
        z1 = z0 + 0.44
        e = 0.03
        bm = bmesh.new()
        for (cy, cz, sy, sz) in [((a + b) / 2, z1 - e / 2, b - a, e), ((a + b) / 2, z0 + e / 2, b - a, e),
                                 (a + e / 2, (z0 + z1) / 2, e, z1 - z0), (b - e / 2, (z0 + z1) / 2, e, z1 - z0)]:
            boite(bm, V((L - 0.015, cy, cz)), (0.025, sy, sz))
        objet(f"SET_Photo_Cadre_{n + 1}", bm, [M["M_Cadre"]], sans_collision=1, sans_ombre=1)
        toile = cube(f"SET_Photo_{n + 1}", L - 0.008, L - 0.004, a + e, b - e, z0 + e, z1 - e, M["photos"][n],
                     sans_collision=1, sans_ombre=1)
        couche = toile.data.uv_layers.active.data
        for lp in toile.data.loops:
            q = toile.data.vertices[lp.vertex_index].co
            couche[lp.index].uv = ((b - e - q.y) / (b - a - 2 * e), (q.z - z0 - e) / (z1 - z0 - 2 * e))


def console(M):
    """Une console contre le mur gauche, entre la porte du salon et le
    portemanteau : un vide-poche avec des clés, un miroir au-dessus. Loin
    du faisceau de la lampe et de la lune."""
    y0, y1, h = 2.7, 3.7, 0.8
    bm = bmesh.new()
    boite(bm, V((0.17, (y0 + y1) / 2, h - 0.02)), (0.32, y1 - y0, 0.04))
    boite(bm, V((0.17, (y0 + y1) / 2, h - 0.1)), (0.28, y1 - y0 - 0.08, 0.12))
    for (x, y) in [(0.04, y0 + 0.04), (0.3, y0 + 0.04), (0.04, y1 - 0.04), (0.3, y1 - 0.04)]:
        boite(bm, V((x, y, (h - 0.04) / 2)), (0.035, 0.035, h - 0.04))
    objet("SET_Console", bm, [M["bois_sombre"]])
    bm = bmesh.new()
    revolution(bm, [(V((0.17, 3.35, z)), r, r) for (z, r) in [(h, 0.05), (h + 0.02, 0.09), (h + 0.05, 0.11)]],
               seg=24, fond=False)
    objet("SET_Vide_Poche", bm, [M["ceramique"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.18, 3.33, h + 0.025)), 0.012, 0.012, 0.004, seg=12)
    boite(bm, V((0.2, 3.37, h + 0.026)), (0.05, 0.012, 0.003))
    boite(bm, V((0.16, 3.31, h + 0.026)), (0.012, 0.045, 0.003))
    objet("SET_Cles", bm, [M["laiton"]], sans_collision=1, sans_ombre=1)
    # Le miroir : un cadre, un verre sombre (aucun reflet calculé).
    a, b, z0, z1 = 2.85, 3.55, 1.15, 1.85
    bm = bmesh.new()
    e = 0.05
    for (cy, cz, sy, sz) in [((a + b) / 2, z1 - e / 2, b - a, e), ((a + b) / 2, z0 + e / 2, b - a, e),
                             (a + e / 2, (z0 + z1) / 2, e, z1 - z0), (b - e / 2, (z0 + z1) / 2, e, z1 - z0)]:
        boite(bm, V((0.02, cy, cz)), (0.03, sy, sz))
    objet("SET_Miroir_Cadre", bm, [M["M_Cadre"]], sans_collision=1, sans_ombre=1)
    cube("SET_Miroir", 0.006, 0.012, a + e, b - e, z0 + e, z1 - e, M["miroir"], sans_collision=1, sans_ombre=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    porte_salon(M)
    porte_entree(M)
    escalier(M)
    balustrade(M)
    fenetre_palier(M)
    portes_palier(M)
    entree(M)
    photos(M)
    console(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[hall] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
