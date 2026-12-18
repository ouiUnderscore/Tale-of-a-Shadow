"""Outils communs des builders de la maison (boite, cylindre, objet, mat,
mur_perce, matériaux de la chambre...) : cuisine.py, cave.py, salon.py,
hall.py et jardin.py l'exécutent pour s'en servir. Le couloir lui-même est
supprimé du jeu (16/12) : ne plus lancer ce fichier seul.

Ancienne description : construit « Le couloir » (pièce 2) dans un nouveau fichier Blender.

À lancer dans Blender (Scripting > Ouvrir > Exécuter) : repart d'un fichier
vide, reprend les matériaux de Shadow_Chambre.blend, construit le couloir de
l'étage, l'escalier et le hall du bas, puis enregistre Shadow_Couloir.blend
à côté de la chambre. Ensuite : export_piece.py (PIECE=couloir).

Repère de la maison (le même que la chambre) : maison en L. La chambre
occupe x 0–5, y 0–4,13 ; sa fenêtre (x 0,9–2,2) donne sur le jardin, sa porte
(x 2,22–2,88) sur ce couloir, qui part tout droit dans l'aile arrière
(x 2,22–3,5). L'escalier le prolonge (y 7–10) et descend au hall du
rez-de-chaussée (y 10–12), d'où une porte mène à la cuisine (mur droit).
La lune a la même direction que dans la chambre (elle vient de +y).

Ce qu'on y joue (scripts/pieces/couloir.gd) :
- on sort sous la porte de la chambre (Entree_Chambre) ;
- une veilleuse posée au pied du mur gauche retient le premier morceau de
  soi dans son halo ; on la coupe à la multiprise, plus loin, dans le noir ;
- en haut de l'escalier, une barrière de sécurité pour enfant : ses barreaux
  arrêtent la flaque, il faut passer par le mur (le pouvoir retrouvé) ;
- la lune, par la fenêtre du hall, éclaire le bas de l'escalier en bandes ;
- en bas, la porte de la cuisine (ZONE_Sortie_Cuisine).

Propriétés personnalisées lues par scripts/import/piece_post_import.gd :
  fantome        projette des ombres mais invisible à la caméra
  coupe          numéro de coupe : invisible pour les caméras qui l'ont dans
                 leur liste (le mur extérieur, pour la caméra de l'escalier)
  sans_ombre     ne projette pas d'ombre
  sans_collision aucune collision
  non_adherent   l'ombre ne peut pas s'y plaquer (vitre, barrière...)
  hors_maison    doublon d'une pièce voisine (retiré dans la maison)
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
    return repo, os.path.join(repo, "blender")   # les .blend et leurs textures, dans le dépôt


REPO, BLEND = _dossiers()
LIB = os.path.join(REPO, "tools", "blender", "detail_chambre.py")
CHAMBRE = os.path.join(BLEND, "Shadow_Chambre.blend")
SORTIE = os.path.join(BLEND, "Shadow_Couloir.blend")

_g = {"__name__": "lib"}
exec(open(LIB, encoding="utf-8").read(), _g)
boite, cylindre, ellipsoide, tore = _g["boite"], _g["cylindre"], _g["ellipsoide"], _g["tore"]
orienter, uv_boite, mat, TUILES = _g["orienter"], _g["uv_boite"], _g["mat"], _g["TUILES"]

# --- Plan (mètres, Blender : Z en haut) ---------------------------------------
X_EXT = 2.12                             # mur extérieur gauche de l'aile (2,12–2,22)
X_G, X_D = 2.22, 3.5                     # intérieur du couloir et de la cage d'escalier
Y_SOUS_PORTE = 4.032                     # fin du sol de la chambre
Y_AVANT = 4.132                          # mur du fond de la chambre (face arrière)
Y_ESC, Y_HALL, Y_FOND = 7.0, 10.0, 12.0  # haut de l'escalier, pied, mur du fond
HAUT, BAS = 2.6, -2.6                    # plafond, rez-de-chaussée
MARCHE_H, MARCHE_L = 0.2, 0.25           # 12 marches + le hall
PORTE_CHAMBRE_X = 2.55
PORTE_PARENTS = (4.55, 5.35)             # y, dans le mur droit
PORTE_CUISINE = (10.3, 11.1)             # y, dans le mur droit, au rez-de-chaussée
FENETRE_HALL = (2.42, 3.3, -2.05, 0.9)   # x0, x1, z0, z1 (mur du fond)
VEILLEUSE = V((2.3, 5.75, 0.0))
MULTIPRISE = V((3.44, 6.55, 0.0))
BARRIERE_Y = 7.04
COUPE_ESCALIER = 1                       # coupe vue par la caméra de l'escalier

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

def mur_perce(nom, axe, a0, a1, b0, b1, trous, m, **props):
    """Mur plein entre a0–a1 (le long du mur) et z b0–b1, percé de `trous`
    [(a0, a1, z0, z1)] ; `axe` = ("x", x0, x1) ou ("y", y0, y1) : épaisseur."""
    sens, e0, e1 = axe
    morceaux = []
    coupes = sorted({a0, a1, *[t[0] for t in trous], *[t[1] for t in trous]})
    for ca, cb in zip(coupes, coupes[1:]):
        zs = [(b0, b1)]
        for (ta, tb, tz0, tz1) in trous:
            if ta <= ca and cb <= tb:
                nz = []
                for (za, zb) in zs:
                    if tz0 > za:
                        nz.append((za, min(zb, tz0)))
                    if tz1 < zb:
                        nz.append((max(za, tz1), zb))
                zs = nz
        for (za, zb) in zs:
            if zb - za > 1e-4:
                morceaux.append((ca, cb, za, zb))
    bm = bmesh.new()
    for (ca, cb, za, zb) in morceaux:
        if sens == "x":
            boite(bm, V(((e0 + e1) / 2, (ca + cb) / 2, (za + zb) / 2)), (e1 - e0, cb - ca, zb - za))
        else:
            boite(bm, V(((ca + cb) / 2, (e0 + e1) / 2, (za + zb) / 2)), (cb - ca, e1 - e0, zb - za))
    return objet(nom, bm, [m], **props)


def gros_oeuvre(M):
    # Sols : le couloir (il passe sous le mur de la chambre, sa porte laisse
    # un jour en bas), le hall au pied de l'escalier.
    cube("SET_Sol", X_G, X_D, Y_SOUS_PORTE, Y_ESC, -0.3, 0.0, M["M_Sol_Parquet"])
    cube("SET_Sol_Hall", X_G, X_D + 0.1, Y_HALL, Y_FOND, BAS - 0.05, BAS, M["M_Sol_Parquet"])
    # Sous le couloir, au rez-de-chaussée : plein (la salle à manger est à côté).
    cube("SET_Sous_Couloir", X_G, X_D, Y_AVANT, Y_ESC, BAS - 0.05, -0.3, M["mur"])
    # Mur extérieur gauche, sur les deux niveaux. Côté escalier, la caméra le
    # traverse (coupe) ; il garde son ombre.
    cube("SET_Mur_Gauche", X_EXT, X_G, Y_AVANT, Y_ESC, BAS - 0.05, HAUT, M["mur"])
    cube("SET_Mur_Gauche_Escalier", X_EXT, X_G, Y_ESC, Y_FOND + 0.1, BAS - 0.05, HAUT, M["mur"],
         coupe=COUPE_ESCALIER)
    # Mur droit : la porte des parents (étage), celle de la cuisine (en bas).
    a, b = PORTE_PARENTS
    mur_perce("SET_Mur_Droit", ("x", X_D, X_D + 0.1), Y_AVANT, Y_ESC, 0.0, HAUT, [(a, b, 0.0, 2.02)], M["mur"])
    a, b = PORTE_CUISINE
    mur_perce("SET_Mur_Droit_Escalier", ("x", X_D, X_D + 0.1), Y_ESC, Y_FOND, BAS - 0.05, HAUT,
              [(a, b, BAS - 0.05, BAS + 2.02)], M["mur"])
    # Mur du fond, percé de la fenêtre du hall.
    fx0, fx1, fz0, fz1 = FENETRE_HALL
    mur_perce("SET_Mur_Fond", ("y", Y_FOND, Y_FOND + 0.1), X_EXT, X_D + 0.1, BAS - 0.05, HAUT,
              [(fx0, fx1, fz0, fz1)], M["mur"])
    # Côté chambre : son mur (avec sa porte) ; seul, un mur fantôme le remplace.
    cube("SET_Mur_Avant_Fantome_Chambre", X_EXT, X_D + 0.1, Y_SOUS_PORTE, Y_AVANT, -0.05, HAUT,
         M["mur"], fantome=1, hors_maison=1)
    cube("SET_Plafond", X_EXT, X_D + 0.1, Y_AVANT, Y_FOND + 0.1, HAUT, HAUT + 0.1, M["mur"], fantome=1)
    # Plinthes : décor seulement (l'ombre plaquée passe par-dessus).
    for (nom, x0, x1) in [("Gauche", X_G, X_G + 0.015), ("Droite", X_D - 0.015, X_D)]:
        cube(f"SET_Plinthe_{nom}", x0, x1, Y_AVANT, Y_ESC, 0.0, 0.08, M["M_Plinthe"], sans_collision=1)
    cube("SET_Plinthe_Hall", X_G, X_D, Y_FOND - 0.015, Y_FOND, BAS, BAS + 0.08, M["M_Plinthe"], sans_collision=1)


def escalier(M):
    bm = bmesh.new()
    cx = (X_G + X_D) / 2
    for i in range(12):
        y0 = Y_ESC + MARCHE_L * i
        haut = -MARCHE_H * (i + 1)
        # Marche pleine jusqu'au rez-de-chaussée, nez de marche débordant.
        boite(bm, V((cx, y0 + MARCHE_L / 2, (haut + BAS - 0.05) / 2)), (X_D - X_G, MARCHE_L, haut - BAS + 0.05))
        boite(bm, V((cx, y0 - 0.012, haut - 0.012)), (X_D - X_G, 0.025, 0.024))
        # Tapis d'escalier, dans le même maillage : l'ombre marche dessus.
        boite(bm, V((cx + 0.1, y0 + MARCHE_L / 2, haut + 0.004)), (0.7, MARCHE_L, 0.008), mi=1)
    objet("SET_Escalier", bm, [M["bois_sombre"], M["M_Tapis"]])
    # Rampe côté droit : barreaux, main courante, poteaux (décor).
    bm = bmesh.new()
    x = X_D - 0.06
    for i in range(12):
        for k in range(2):
            y = Y_ESC + MARCHE_L * (i + 0.25 + 0.5 * k)
            haut = -MARCHE_H * (i + 1)
            cylindre(bm, V((x, y, haut + 0.45)), 0.012, 0.012, 0.9, seg=8)
    a = V((x, Y_ESC, 0.9))
    b = V((x, Y_HALL, BAS + 0.9))
    cylindre(bm, (a + b) / 2, 0.028, 0.028, (b - a).length, rot=orienter(b - a, V((1, 0, 0))), seg=10)
    for p in (V((x, Y_ESC, 0.0)), V((x, Y_HALL, BAS))):
        boite(bm, p + V((0, 0, 0.5)), (0.08, 0.08, 1.0))
        ellipsoide(bm, p + V((0, 0, 1.04)), (0.05, 0.05, 0.05), seg=12, anneaux=6)
    objet("SET_Rampe", bm, [M["bois_sombre"]], sans_collision=1, lisse=True)


def fenetre(M):
    """Fenêtre du hall (mur du fond) : la lune entre par là, en bandes."""
    fx0, fx1, fz0, fz1 = FENETRE_HALL
    y = Y_FOND + 0.05
    bm = bmesh.new()
    e = 0.06
    for (cx, cz, sx, sz) in [((fx0 + fx1) / 2, fz0 + e / 2, fx1 - fx0, e), ((fx0 + fx1) / 2, fz1 - e / 2, fx1 - fx0, e),
                             (fx0 + e / 2, (fz0 + fz1) / 2, e, fz1 - fz0), (fx1 - e / 2, (fz0 + fz1) / 2, e, fz1 - fz0),
                             ((fx0 + fx1) / 2, (fz0 + fz1) / 2, 0.035, fz1 - fz0)] + \
                            [((fx0 + fx1) / 2, fz0 + (fz1 - fz0) * k / 4, fx1 - fx0, 0.03) for k in (1, 2, 3)]:
        boite(bm, V((cx, y, cz)), (sx, 0.08, sz))
    boite(bm, V(((fx0 + fx1) / 2, Y_FOND - 0.04, fz0 - 0.02)), (fx1 - fx0 + 0.12, 0.1, 0.04))  # appui
    objet("SET_Fenetre_Hall_Cadre", bm, [M["M_Plinthe"]], non_adherent=1)
    cube("SET_Fenetre_Hall_Vitre", fx0, fx1, y - 0.005, y + 0.005, fz0, fz1, M["M_Vitre_Nuit"],
         sans_ombre=1, sans_collision=1, non_adherent=1)


def barriere(M):
    """Barrière de sécurité pour enfant, en haut de l'escalier."""
    bm = bmesh.new()
    y = BARRIERE_Y
    h = 0.76
    for z in (0.03, h - 0.03):
        boite(bm, V(((X_G + X_D) / 2, y, z)), (X_D - X_G - 0.02, 0.035, 0.035))
    n = 18
    for i in range(n + 1):
        xx = X_G + 0.03 + (X_D - X_G - 0.06) * i / n
        cylindre(bm, V((xx, y, h / 2)), 0.011, 0.011, h - 0.04, seg=8)
    for xx in (X_G + 0.02, X_D - 0.02):
        boite(bm, V((xx, y, h / 2)), (0.03, 0.05, h))
    objet("SET_Barriere_Escalier", bm, [M["metal"]], non_adherent=1, lisse=True)


# --- Décor -----------------------------------------------------------------------

def porte(M, nom, y0, y1, z0, lumiere_dessous=False):
    """Porte fermée dans le mur droit (x = X_D), avec chambranle et poignée."""
    cube(f"SET_Porte_{nom}", X_D - 0.03, X_D, y0, y1, z0 + 0.012, z0 + 2.02, M["M_Porte"])
    bm = bmesh.new()
    for (a, b, c, d) in [(y0 - 0.06, y0, 0, 2.08), (y1, y1 + 0.06, 0, 2.08), (y0 - 0.06, y1 + 0.06, 2.02, 2.08)]:
        boite(bm, V((X_D - 0.02, (a + b) / 2, z0 + (c + d) / 2)), (0.04, b - a, d - c))
    objet(f"SET_Porte_{nom}_Chambranle", bm, [M["M_Plinthe"]])
    bm = bmesh.new()
    cylindre(bm, V((X_D - 0.06, y0 + 0.08, z0 + 1.0)), 0.018, 0.018, 0.07, rot=orienter(V((1, 0, 0))), seg=12)
    boite(bm, V((X_D - 0.1, y0 + 0.13, z0 + 1.0)), (0.02, 0.11, 0.02))
    objet(f"SET_Porte_{nom}_Poignee", bm, [M["M_Laiton_Vieux"]], sans_collision=1)
    if lumiere_dessous:
        # Un fil chaud sous la porte : là-derrière, quelqu'un a laissé allumé.
        cube(f"SET_Fente_{nom}", X_D - 0.04, X_D - 0.02, y0 + 0.02, y1 - 0.02, z0, z0 + 0.012, M["fente"],
             sans_collision=1, sans_ombre=1)


def cadres(M):
    """Cadres sur le mur gauche (photos de famille)."""
    for i, (y, z, w, h) in enumerate([(4.9, 1.55, 0.42, 0.55), (5.45, 1.7, 0.3, 0.3), (6.3, 1.5, 0.5, 0.4)]):
        bm = bmesh.new()
        x = X_G + 0.015
        b = 0.035
        for (cy, cz, sy, sz) in [(y, z + h / 2 - b / 2, w, b), (y, z - h / 2 + b / 2, w, b),
                                 (y - w / 2 + b / 2, z, b, h), (y + w / 2 - b / 2, z, b, h)]:
            boite(bm, V((x, cy, cz)), (0.03, sy, sz))
        objet(f"SET_Cadre_{i + 1}", bm, [M["M_Cadre"]], sans_collision=1)
        cube(f"SET_Cadre_{i + 1}_Toile", X_G + 0.002, X_G + 0.008, y - w / 2 + b, y + w / 2 - b,
             z - h / 2 + b, z + h / 2 - b, M[f"toile{i}"], sans_collision=1)


def portemanteau(M):
    """Dans le hall : un portemanteau et des bottes (des abris bas)."""
    bm = bmesh.new()
    y = Y_FOND - 0.05
    boite(bm, V((2.6, y, BAS + 1.65)), (0.5, 0.04, 0.06))
    for k in range(3):
        cylindre(bm, V((2.42 + k * 0.18, y - 0.05, BAS + 1.62)), 0.012, 0.012, 0.1, rot=orienter(V((0, 1, 0))), seg=8)
    objet("SET_Portemanteau", bm, [M["M_Bois_Meuble"]], sans_collision=1)
    bm = bmesh.new()
    ellipsoide(bm, V((2.6, Y_FOND - 0.14, BAS + 1.2)), (0.2, 0.09, 0.42), seg=14, anneaux=8)
    objet("SET_Manteau", bm, [M["toile1"]], lisse=True, sans_collision=1)
    for k, x in enumerate((2.55, 2.75)):
        bm = bmesh.new()
        boite(bm, V((x, 11.55, BAS + 0.12)), (0.11, 0.26, 0.24))
        boite(bm, V((x, 11.42, BAS + 0.04)), (0.11, 0.12, 0.08))
        objet(f"SET_Botte_{k}", bm, [M["toile0"]])
    cube("SET_Paillasson", X_G + 0.05, X_D - 0.1, 10.2, 10.75, BAS, BAS + 0.008, M["M_Tapis"])


def tapis(M):
    cube("SET_Tapis_Couloir", 2.5, 3.22, 4.35, 6.85, 0.0, 0.01, M["M_Tapis"])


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
    # Câble le long de la plinthe, puis en travers, jusqu'à la multiprise.
    bm = bmesh.new()
    m = MULTIPRISE
    pts = [c + V((0.0, 0.04, 0.006)), V((X_G + 0.02, 6.2, 0.006)), V((m.x - 0.05, 6.3, 0.006)),
           V((m.x - 0.03, m.y - 0.13, 0.006))]
    for a, b in zip(pts, pts[1:]):
        cylindre(bm, (a + b) / 2, 0.005, 0.005, (b - a).length, rot=orienter(b - a, V((0, 0, 1))), seg=6)
    objet("SET_Cable_Veilleuse", bm, [M["M_Cable"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    boite(bm, m + V((0, 0, 0.022)), (0.065, 0.26, 0.044))
    for k in range(3):
        cylindre(bm, m + V((0, -0.07 + k * 0.06, 0.046)), 0.016, 0.016, 0.006, seg=12)
    objet("OBJ_Multiprise", bm, [M["blanc"]], collection="OBJ")
    bm = bmesh.new()
    boite(bm, m + V((0, 0.105, 0.05)), (0.03, 0.035, 0.014))
    objet("OBJ_Multiprise_Interrupteur", bm, [M["rouge_vif"]], collection="OBJ", sans_collision=1)
    lum = bpy.data.lights.new("LUM_Veilleuse", "POINT")
    lum.color = (1.0, 0.72, 0.42)
    lum.energy = 1.0
    lum.shadow_soft_size = 0.03
    o = bpy.data.objects.new("LUM_Veilleuse", lum)
    o.location = c + V((0.03, 0, 0.1))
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
    o.location = (2.9, 14.0, 4.0)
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
    empty("Entree_Chambre", (PORTE_CHAMBRE_X, Y_AVANT + 0.25, 0.0))
    empty("Morceau_Veilleuse", VEILLEUSE + V((0.15, -0.25, 0.0)))
    # Sortie : plan au sol dans la porte de la cuisine.
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((X_D + 0.08, sum(PORTE_CUISINE) / 2, BAS))
                          @ Matrix.Diagonal((0.3, 0.8, 1, 1)))
    objet("ZONE_Sortie_Cuisine", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/cuisine.tscn", entree="Entree_Couloir")


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    escalier(M)
    fenetre(M)
    barriere(M)
    porte(M, "Parents", *PORTE_PARENTS, 0.0, lumiere_dessous=True)
    cadres(M)
    portemanteau(M)
    tapis(M)
    veilleuse(M)
    lune()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[couloir] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
