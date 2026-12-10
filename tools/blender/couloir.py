"""Construit « Le couloir » (pièce 2) dans un nouveau fichier Blender.

À lancer dans Blender (Scripting > Ouvrir > Exécuter) : repart d'un fichier
vide, reprend les matériaux de Shadow_Chambre.blend, construit le couloir de
l'étage et l'escalier, puis enregistre Shadow_Couloir.blend à côté de la
chambre. Ensuite : export_piece.py (PIECE=couloir).

Repère de la maison (le même que la chambre) : le couloir longe le mur du
fond de la chambre (y = 4,15 à 5,35), la porte de la chambre est à x = 2,55.
La lune a la même direction que dans la chambre.

Ce qu'on y joue (scripts/levels/couloir.gd) :
- on sort sous la porte de la chambre (Entree_Chambre) ;
- une veilleuse posée au pied du mur retient le premier morceau de soi dans
  son halo ; on la coupe à la multiprise, plus loin, dans le noir ;
- en haut de l'escalier, une barrière de sécurité pour enfant : ses barreaux
  arrêtent la flaque, il faut passer par le mur (le pouvoir retrouvé) ;
- la lune, par la fenêtre de l'escalier, éclaire les marches : on descend en
  longeant le mur, dans l'ombre qu'il fait ;
- en bas, ZONE_Sortie_Cuisine mène à la cuisine.

Propriétés personnalisées lues par scripts/import/piece_post_import.gd :
  fantome        projette des ombres mais invisible à la caméra
  sans_ombre     ne projette pas d'ombre
  sans_collision aucune collision
  non_adherent   l'ombre ne peut pas s'y plaquer (vitre, barrière...)
  lumiere        lumière du jeu (groupe shadow_light) ; energie, portee,
                 attenuation, brouillard : ses réglages Godot
  scene_suivante, entree   (ZONE_Sortie_*) : où mène la sortie
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _dossiers():
    ici = globals().get("__file__") or os.environ.get("SHADOW_COULOIR_PY", "")
    repo = os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))
    return repo, os.path.join(os.path.dirname(repo), "blender")


REPO, BLEND = _dossiers()
LIB = os.path.join(REPO, "tools", "blender", "detail_chambre.py")
CHAMBRE = os.path.join(BLEND, "Shadow_Chambre.blend")
SORTIE = os.path.join(BLEND, "Shadow_Couloir.blend")

_g = {"__name__": "lib"}
exec(open(LIB, encoding="utf-8").read(), _g)
boite, cylindre, ellipsoide, tore = _g["boite"], _g["cylindre"], _g["ellipsoide"], _g["tore"]
orienter, uv_boite, mat, TUILES = _g["orienter"], _g["uv_boite"], _g["mat"], _g["TUILES"]

# --- Plan du couloir (mètres, Blender : Z en haut) ---------------------------
X_GAUCHE, X_HAUT_ESCALIER, X_BAS_ESCALIER, X_FIN = 1.0, 6.0, 9.0, 10.6
Y_AVANT, Y_FOND = 4.15, 5.35            # mur de la chambre (coupé), mur du fond
HAUT, BAS = 2.6, -2.6                    # plafond, rez-de-chaussée
MARCHE_H, MARCHE_L = 0.2, 0.25           # 12 marches + le palier du bas
FENETRE = (7.2, 8.4, -0.5, 1.2)          # x0, x1, z0, z1 (mur du fond)
PORTE_CHAMBRE_X = 2.55
VEILLEUSE = V((2.9, 5.24, 0.0))
MULTIPRISE = V((4.35, 5.27, 0.0))
BARRIERE_X = 6.03

MATERIAUX_CHAMBRE = [
    "M_Sol_Parquet", "M_Mur_BleuGris", "M_Plinthe", "M_Porte", "M_Bois_Meuble", "M_Vitre_Nuit",
    "M_Cadre", "M_Cable", "M_Lampe_Abatjour", "M_Ampoule", "M_Tapis", "M_Laiton_Vieux",
    "M_Papier", "M_Jouet_Sauge", "M_Jouet_Moutarde", "M_Jouet_Rouge", "M_Livre_Bleu",
]


# --- Fichier, collections, matériaux ---------------------------------------

def nouveau_fichier():
    bpy.ops.wm.read_homefile(use_empty=True)
    with bpy.data.libraries.load(CHAMBRE, link=False) as (src, dst):
        dst.materials = [m for m in src.materials if m in MATERIAUX_CHAMBRE]
    sc = bpy.context.scene
    for nom in ("SET", "OBJ", "ZONE", "LUM", "MARK"):
        sc.collection.children.link(bpy.data.collections.new(nom))


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    # Papier peint du couloir : le plâtre de la chambre, réchauffé (vieux
    # beige). La teinte est cuite dans une texture (le glTF ne garde pas un
    # nœud de mélange).
    if "M_Mur_Couloir" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Mur_Couloir"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Mur_Couloir_diff", (1.08, 0.88, 0.62))
    M["mur"] = bpy.data.materials["M_Mur_Couloir"]
    M["bois_sombre"] = mat("M_Bois_Escalier", (0.16, 0.09, 0.05), 0.55)
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["rouge_vif"] = mat("M_Voyant", (0.9, 0.05, 0.02), 0.4)
    M["metal"] = mat("M_Metal_Peint", (0.72, 0.72, 0.7), 0.35, 0.2)
    M["fente"] = mat("M_Fente_Chaude", (1.0, 0.62, 0.3), 0.5)
    b = next(n for n in M["fente"].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (1.0, 0.6, 0.28, 1)
    b.inputs["Emission Strength"].default_value = 3.0
    for i, c in enumerate([(0.18, 0.22, 0.2), (0.28, 0.18, 0.14), (0.16, 0.17, 0.26)]):
        M[f"toile{i}"] = mat(f"M_Toile_{i}", c, 0.85)
    TUILES.update({"M_Mur_Couloir": 2.0, "M_Bois_Escalier": 1.0, "M_Plastique_Blanc": 0.3})
    return M


def image_teintee(src, nom, teinte):
    """Copie teintée (multipliée) d'une texture, enregistrée en JPEG dans
    blender/textures/teintes/."""
    chemin = os.path.join(BLEND, "textures", "teintes", nom + ".jpg")
    if not os.path.exists(chemin):
        import numpy as np
        src.reload()
        w, h = src.size
        px = np.empty(w * h * 4, dtype=np.float32)
        src.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        px[:, :3] = np.minimum(px[:, :3] * np.array(teinte, dtype=np.float32), 1.0)
        img = bpy.data.images.new(nom, w, h)
        img.pixels.foreach_set(px.ravel())
        img.filepath_raw = chemin
        img.file_format = "JPEG"
        img.save()
        bpy.data.images.remove(img)
    return bpy.data.images.load(chemin, check_existing=True)


def objet(nom, bm, mats, collection="SET", lisse=False, **props):
    me = bpy.data.meshes.new(nom)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = lisse
    o = bpy.data.objects.new(nom, me)
    bpy.data.collections[collection].objects.link(o)
    for k, v in props.items():
        o[k] = v
    uv_boite(o)
    return o


def cube(nom, x0, x1, y0, y1, z0, z1, m, **props):
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)), (x1 - x0, y1 - y0, z1 - z0))
    return objet(nom, bm, [m], **props)


# --- Gros œuvre ---------------------------------------------------------------

def gros_oeuvre(M):
    cube("SET_Sol", X_GAUCHE, X_HAUT_ESCALIER, Y_AVANT, Y_FOND, -0.05, 0.0, M["M_Sol_Parquet"])
    cube("SET_Sol_Bas", X_BAS_ESCALIER, X_FIN, Y_AVANT, Y_FOND, BAS - 0.05, BAS, M["M_Sol_Parquet"])
    # Mur du fond, percé de la fenêtre de l'escalier.
    fx0, fx1, fz0, fz1 = FENETRE
    yf = (Y_FOND, Y_FOND + 0.1)
    cube("SET_Mur_Fond_A", X_GAUCHE - 0.1, fx0, *yf, BAS - 0.05, HAUT, M["mur"])
    cube("SET_Mur_Fond_B", fx1, X_FIN + 0.1, *yf, BAS - 0.05, HAUT, M["mur"])
    cube("SET_Mur_Fond_SousFenetre", fx0, fx1, *yf, BAS - 0.05, fz0, M["mur"])
    cube("SET_Mur_Fond_SurFenetre", fx0, fx1, *yf, fz1, HAUT, M["mur"])
    cube("SET_Mur_Gauche", X_GAUCHE - 0.1, X_GAUCHE, Y_AVANT, Y_FOND, -0.05, HAUT, M["mur"])
    cube("SET_Mur_Fin", X_FIN, X_FIN + 0.1, Y_AVANT, Y_FOND, BAS - 0.05, HAUT, M["mur"])
    # Côté caméra : le mur de la chambre et le plafond ne font que de l'ombre.
    cube("SET_Mur_Avant_Fantome", X_GAUCHE - 0.1, X_FIN + 0.1, Y_AVANT - 0.1, Y_AVANT, BAS - 0.05, HAUT,
         M["mur"], fantome=1)
    cube("SET_Plafond", X_GAUCHE - 0.1, X_FIN + 0.1, Y_AVANT - 0.1, Y_FOND + 0.1, HAUT, HAUT + 0.1,
         M["mur"], fantome=1)
    # Sous le palier de l'étage : plein (vu en coupe depuis l'escalier).
    cube("SET_Sous_Palier", X_GAUCHE - 0.1, X_HAUT_ESCALIER, Y_AVANT, Y_FOND, BAS - 0.05, -0.05, M["mur"])
    # Plinthes : décor seulement (l'ombre plaquée passe par-dessus).
    cube("SET_Plinthe_Fond", X_GAUCHE, X_HAUT_ESCALIER, Y_FOND - 0.015, Y_FOND, 0.0, 0.08, M["M_Plinthe"],
         sans_collision=1)
    cube("SET_Plinthe_Bas", X_BAS_ESCALIER, X_FIN, Y_FOND - 0.015, Y_FOND, BAS, BAS + 0.08, M["M_Plinthe"],
         sans_collision=1)


def escalier(M):
    bm = bmesh.new()
    for i in range(12):
        x0 = X_HAUT_ESCALIER + MARCHE_L * i
        haut = -MARCHE_H * (i + 1)
        # Marche pleine jusqu'au rez-de-chaussée, nez de marche débordant.
        boite(bm, V((x0 + MARCHE_L / 2, (Y_AVANT + Y_FOND) / 2, (haut + BAS - 0.05) / 2)),
              (MARCHE_L, Y_FOND - Y_AVANT, haut - BAS + 0.05))
        boite(bm, V((x0 - 0.012, (Y_AVANT + Y_FOND) / 2, haut - 0.012)), (0.025, Y_FOND - Y_AVANT, 0.024))
        # Tapis d'escalier, dans le même maillage : l'ombre marche dessus.
        boite(bm, V((x0 + MARCHE_L / 2, 4.75, haut + 0.004)), (MARCHE_L, 0.62, 0.008), mi=1)
    objet("SET_Escalier", bm, [M["bois_sombre"], M["M_Tapis"]])
    # Rampe côté caméra : barreaux, main courante, poteaux (décor).
    bm = bmesh.new()
    y = Y_AVANT + 0.06
    for i in range(12):
        for k in range(2):
            x = X_HAUT_ESCALIER + MARCHE_L * (i + 0.25 + 0.5 * k)
            haut = -MARCHE_H * (i + 1)
            cylindre(bm, V((x, y, haut + 0.45)), 0.012, 0.012, 0.9, seg=8)
    a = V((X_HAUT_ESCALIER, y, 0.9))
    b = V((X_BAS_ESCALIER, y, BAS + 0.9))
    cylindre(bm, (a + b) / 2, 0.028, 0.028, (b - a).length, rot=orienter(b - a, V((0, 1, 0))), seg=10)
    for p in (V((X_HAUT_ESCALIER, y, 0.0)), V((X_BAS_ESCALIER, y, BAS))):
        boite(bm, p + V((0, 0, 0.5)), (0.08, 0.08, 1.0))
        ellipsoide(bm, p + V((0, 0, 1.04)), (0.05, 0.05, 0.05), seg=12, anneaux=6)
    objet("SET_Rampe", bm, [M["bois_sombre"]], sans_collision=1, lisse=True)


def fenetre(M):
    fx0, fx1, fz0, fz1 = FENETRE
    y = Y_FOND + 0.05
    bm = bmesh.new()
    e = 0.06
    for (cx, cz, sx, sz) in [((fx0 + fx1) / 2, fz0 + e / 2, fx1 - fx0, e), ((fx0 + fx1) / 2, fz1 - e / 2, fx1 - fx0, e),
                             (fx0 + e / 2, (fz0 + fz1) / 2, e, fz1 - fz0), (fx1 - e / 2, (fz0 + fz1) / 2, e, fz1 - fz0),
                             ((fx0 + fx1) / 2, (fz0 + fz1) / 2, 0.035, fz1 - fz0),
                             ((fx0 + fx1) / 2, fz0 + (fz1 - fz0) * 0.62, fx1 - fx0, 0.035)]:
        boite(bm, V((cx, y, cz)), (sx, 0.08, sz))
    boite(bm, V(((fx0 + fx1) / 2, Y_FOND - 0.04, fz0 - 0.02)), (fx1 - fx0 + 0.12, 0.1, 0.04))  # appui
    objet("SET_Fenetre_Escalier_Cadre", bm, [M["M_Plinthe"]], non_adherent=1)
    bm = bmesh.new()
    boite(bm, V(((fx0 + fx1) / 2, y, (fz0 + fz1) / 2)), (fx1 - fx0, 0.01, fz1 - fz0))
    objet("SET_Fenetre_Escalier_Vitre", bm, [M["M_Vitre_Nuit"]], sans_ombre=1, sans_collision=1, non_adherent=1)


def barriere(M):
    """Barrière de sécurité pour enfant, en haut de l'escalier."""
    bm = bmesh.new()
    x = BARRIERE_X
    h = 0.76
    for z in (0.03, h - 0.03):
        boite(bm, V((x, (Y_AVANT + Y_FOND) / 2, z)), (0.035, Y_FOND - Y_AVANT - 0.02, 0.035))
    n = 18
    for i in range(n + 1):
        yy = Y_AVANT + 0.03 + (Y_FOND - Y_AVANT - 0.06) * i / n
        cylindre(bm, V((x, yy, h / 2)), 0.011, 0.011, h - 0.04, seg=8)
    for yy in (Y_AVANT + 0.02, Y_FOND - 0.02):
        boite(bm, V((x, yy, h / 2)), (0.05, 0.03, h))
    objet("SET_Barriere_Escalier", bm, [M["metal"]], non_adherent=1, lisse=True)


# --- Décor -----------------------------------------------------------------------

def porte_parents(M):
    x0, x1 = 1.25, 1.95
    cube("SET_Porte_Parents", x0, x1, Y_FOND - 0.03, Y_FOND, 0.012, 2.02, M["M_Porte"])
    bm = bmesh.new()
    for (a, b, c, d) in [(x0 - 0.06, x0, 0, 2.08), (x1, x1 + 0.06, 0, 2.08), (x0 - 0.06, x1 + 0.06, 2.02, 2.08)]:
        boite(bm, V(((a + b) / 2, Y_FOND - 0.02, (c + d) / 2)), (b - a, 0.04, d - c))
    objet("SET_Porte_Parents_Chambranle", bm, [M["M_Plinthe"]])
    bm = bmesh.new()
    cylindre(bm, V((x1 - 0.08, Y_FOND - 0.06, 1.0)), 0.018, 0.018, 0.07, rot=orienter(V((0, 1, 0))), seg=12)
    boite(bm, V((x1 - 0.08, Y_FOND - 0.1, 1.0)), (0.11, 0.02, 0.02))
    objet("SET_Porte_Parents_Poignee", bm, [M["M_Laiton_Vieux"]], sans_collision=1)
    # Les parents dorment lumière allumée : un fil chaud sous leur porte.
    cube("SET_Fente_Parents", x0 + 0.02, x1 - 0.02, Y_FOND - 0.04, Y_FOND - 0.02, 0.0, 0.012, M["fente"],
         sans_collision=1, sans_ombre=1)


def cadres(M):
    for i, (x, z, w, h) in enumerate([(3.4, 1.55, 0.42, 0.55), (3.95, 1.7, 0.3, 0.3), (5.3, 1.5, 0.5, 0.4)]):
        bm = bmesh.new()
        y = Y_FOND - 0.015
        b = 0.035
        for (cx, cz, sx, sz) in [(x, z + h / 2 - b / 2, w, b), (x, z - h / 2 + b / 2, w, b),
                                 (x - w / 2 + b / 2, z, b, h), (x + w / 2 - b / 2, z, b, h)]:
            boite(bm, V((cx, y, cz)), (sx, 0.03, sz))
        objet(f"SET_Cadre_{i + 1}", bm, [M["M_Cadre"]], sans_collision=1)
        cube(f"SET_Cadre_{i + 1}_Toile", x - w / 2 + b, x + w / 2 - b, Y_FOND - 0.008, Y_FOND - 0.002,
             z - h / 2 + b, z + h / 2 - b, M[f"toile{i}"], sans_collision=1)


def console(M):
    """Console contre le mur du fond, près de l'escalier (on passe dessous)."""
    x, l, p, h = 5.0, 0.8, 0.32, 0.78
    y = Y_FOND - p / 2 - 0.01
    bm = bmesh.new()
    boite(bm, V((x, y, h - 0.015)), (l, p, 0.03))
    boite(bm, V((x, y, h - 0.09)), (l - 0.06, p - 0.04, 0.1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cylindre(bm, V((x + sx * (l / 2 - 0.04), y + sy * (p / 2 - 0.04), (h - 0.03) / 2)), 0.018, 0.013,
                     h - 0.03, seg=10)
    objet("SET_Console", bm, [M["M_Bois_Meuble"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((x - 0.22, y, h + 0.1)), 0.05, 0.03, 0.2, seg=16)
    objet("SET_Console_Vase", bm, [M["M_Jouet_Sauge"]], lisse=True)
    cube("SET_Console_Livre", x + 0.12, x + 0.32, y - 0.08, y + 0.06, h, h + 0.04, M["M_Livre_Bleu"])


def tapis(M):
    cube("SET_Tapis_Couloir", 1.6, 5.6, 4.48, 5.02, 0.0, 0.01, M["M_Tapis"])


def veilleuse(M):
    """Veilleuse champignon posée au sol, branchée sur une multiprise."""
    c = VEILLEUSE
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.012)), 0.045, 0.05, 0.024, seg=20)
    cylindre(bm, c + V((0, 0, 0.05)), 0.014, 0.018, 0.06, seg=12)
    objet("OBJ_Veilleuse", bm, [M["blanc"]], collection="OBJ", lisse=True)
    bm = bmesh.new()
    ellipsoide(bm, c + V((0, 0, 0.09)), (0.055, 0.055, 0.04), seg=20, anneaux=10)
    objet("OBJ_Veilleuse_Chapeau", bm, [M["M_Lampe_Abatjour"]], collection="OBJ", lisse=True, sans_ombre=1)
    # Câble le long de la plinthe jusqu'à la multiprise.
    bm = bmesh.new()
    pts = [c + V((0.04, 0.0, 0.006)), V((c.x + 0.12, Y_FOND - 0.02, 0.006)), V((MULTIPRISE.x - 0.13, Y_FOND - 0.02, 0.006))]
    for a, b in zip(pts, pts[1:]):
        cylindre(bm, (a + b) / 2, 0.005, 0.005, (b - a).length, rot=orienter(b - a, V((0, 0, 1))), seg=6)
    objet("SET_Cable_Veilleuse", bm, [M["M_Cable"]], sans_collision=1, lisse=True)
    m = MULTIPRISE
    bm = bmesh.new()
    boite(bm, m + V((0, 0, 0.022)), (0.26, 0.065, 0.044))
    for k in range(3):
        cylindre(bm, m + V((-0.07 + k * 0.06, 0, 0.046)), 0.016, 0.016, 0.006, seg=12)
    objet("OBJ_Multiprise", bm, [M["blanc"]], collection="OBJ")
    bm = bmesh.new()
    boite(bm, m + V((0.105, 0, 0.05)), (0.035, 0.03, 0.014))
    objet("OBJ_Multiprise_Interrupteur", bm, [M["rouge_vif"]], collection="OBJ", sans_collision=1)
    # La lumière de la veilleuse (réglages Godot dans les propriétés).
    lum = bpy.data.lights.new("LUM_Veilleuse", "POINT")
    lum.color = (1.0, 0.72, 0.42)
    lum.energy = 1.0
    lum.shadow_soft_size = 0.03
    o = bpy.data.objects.new("LUM_Veilleuse", lum)
    o.location = c + V((0, -0.02, 0.1))
    o["lumiere"] = 1
    o["energie"] = 1.6
    o["portee"] = 1.3
    o["attenuation"] = 1.4
    o["brouillard"] = 2.0
    bpy.data.collections["LUM"].objects.link(o)


def lune():
    lum = bpy.data.lights.new("LUM_Lune", "SUN")
    lum.color = (0.55, 0.66, 1.0)
    lum.energy = 0.9
    o = bpy.data.objects.new("LUM_Lune", lum)
    o.location = (7.8, 7.0, 4.0)
    o.rotation_euler = (math.radians(25.4), 0.0, math.radians(-161.6))   # même lune que la chambre
    o["lumiere"] = 1
    o["energie"] = 0.5
    o["brouillard"] = 1.0
    bpy.data.collections["LUM"].objects.link(o)


def reperes():
    def empty(nom, p, col="MARK", **props):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        for k, v in props.items():
            o[k] = v
        bpy.data.collections[col].objects.link(o)
        return o
    empty("Entree_Chambre", (PORTE_CHAMBRE_X, Y_AVANT + 0.2, 0.0))
    empty("Morceau_Veilleuse", VEILLEUSE + V((-0.22, -0.16, 0.0)))
    # Sortie : plan au sol en bas de l'escalier.
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation(((X_BAS_ESCALIER + X_FIN) / 2 + 0.4, (Y_AVANT + Y_FOND) / 2, BAS))
                          @ Matrix.Diagonal((0.9, 1.1, 1, 1)))
    objet("ZONE_Sortie_Cuisine", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/cuisine.tscn", entree="Entree_Couloir")


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    escalier(M)
    fenetre(M)
    barriere(M)
    porte_parents(M)
    cadres(M)
    console(M)
    tapis(M)
    veilleuse(M)
    lune()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    print("[couloir] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
