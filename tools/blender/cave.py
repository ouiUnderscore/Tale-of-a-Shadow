"""Construit « La cave » dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (outils de couloir.py), construit la cave et enregistre
Shadow_Cave.blend. Ensuite : export_piece.py (PIECE=cave).

Conception : docs/maison_tutoriel.md (« Cave : le disjoncteur »). La cave
est une pièce à part, dans son propre repère : x = 0 à LARGEUR (mur gauche,
cage d'escalier → mur droit), y = 0 (côté caméra, mur fantôme) à PROFONDEUR
(mur avant de la maison, le soupirail sur le perron), sol à z = 0. Le
plafond (le plancher de la cuisine) est à HAUTEUR : il ne fait que de
l'ombre, la caméra voit d'au-dessus.

    mur avant : le long SOUPIRAIL en haut (le perron dehors)   tableau
    ┌──────────────────────────────────────────────────────┐   ▼
    │PALIER│                                         ┌─┐ ▓ │
    │porte │                                    BALLON└─┘   │
    │cuis. │▒▒▒▒▒▒▒▒▒ faisceau du perron ▒▒▒▒▒▒▒▒▒│ombre│▒▒│
    │ESCA- │                ampoule        du ballon        │
    │LIER ↓│   caisses                 vélo         étagère │
    │      │        casier à bouteilles                     │
    └──────────────────────────────────────────────────────┘
      côté caméra (mur fantôme)

Ce qu'on y joue (scripts/pieces/cave.gd) : on arrive sous la porte de la
cuisine, sur le palier ; on descend (la rampe à barreaux serrés et la
cloison sous l'escalier empêchent de sauter derrière le faisceau) ; le
faisceau du perron, par le soupirail, fait une bande qui brûle en travers de
la cave ; le ballon d'eau chaude y découpe son ombre, qui mène au coin du
tableau, derrière lui : le seul noir total. On y prend forme humaine et on
déplace le fusible du tableau.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_CAVE_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre, ellipsoide, tore = _c["boite"], _c["cylindre"], _c["ellipsoide"], _c["tore"]
orienter, mat, TUILES = _c["orienter"], _c["mat"], _c["TUILES"]
objet, cube, image_teintee, nouveau_fichier = _c["objet"], _c["cube"], _c["image_teintee"], _c["nouveau_fichier"]
mur_perce = _c["mur_perce"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Cave.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
LARGEUR, PROFONDEUR, HAUTEUR = 5.0, 4.0, 2.4
EP = 0.1                                   # épaisseur des murs
CAGE = 0.95                                # largeur de la cage d'escalier (x 0 → CAGE)
HAUT_CAGE = 4.5                            # haut de la cage (au-dessus du palier)
PALIER = 3.15                              # y du bord du palier (jusqu'au mur avant)
PORTE = (3.3, 3.9)                         # y de la porte de la cuisine (mur gauche, sur le palier)
MARCHES, CONTREMARCHE, GIRON = 12, 0.2, 0.26
SOUPIRAIL = (1.7, 4.4, 1.6, 2.3)           # x0, x1, z0, z1 (mur avant, côté dehors)
APPUI = 1.3                                # bas de l'embrasure côté cave (appui en pente)
EP_FONDATION = 0.35                        # le mur avant est un mur de fondation
BALLON = V((4.3, 3.35, 0.0))               # centre au sol
RAYON_BALLON = 0.3
TABLEAU = (4.62, 4.97, 1.15, 1.55)         # x0, x1, z0, z1 (mur avant, dans le coin)
# Le marchepied sous le tableau : x0, x1, y du devant, hauteur d'une marche,
# profondeur d'une marche ; trois marches, collé au mur avant. Tout tient
# dans le noir du coin (y > 3,5 : caché du soupirail et du renvoi).
MARCHEPIED = (4.64, 4.96, 3.52, 0.27, 0.12)
AMPOULE = V((2.9, 2.0, 2.25))
# La tirette de l'ampoule, en haut de l'escalier, sur le mur avant de la cage
# (22/12) : un boîtier de porcelaine, une cordelette, une poignée à portée de
# l'ombre debout sur le palier (32 cm). x, haut du boîtier, bas de la poignée
# (au-dessus du palier).
TIRETTE = (0.55, 1.0, 0.36)
# La lampe du perron, dehors, en hauteur, face au soupirail : son faisceau
# tombe en bande en travers de la cave (y ≈ 2,5 → 3,4) ; le ballon, dedans,
# y découpe une ombre qui mène au tableau.
PERRON = V((3.15, 4.0 + 0.35 + 1.4, 4.0))
VISEE_PERRON = V((3.15, 2.9, 0.0))         # où tombe le milieu du faisceau
CASIER = (3.0, 3.8, 0.0, 0.3, 1.2)          # x0, x1, y0, y1, hauteur (côté caméra)
ETAGERE = (4.7, LARGEUR, 0.25, 1.55)       # x0, x1, y0, y1 (contre le mur droit)


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    # Murs : un enduit écaillé sur briques (damaged_plaster) ; sol : un béton
    # taché (concrete_floor_02). Poly Haven, CC0 (CREDITS.md).
    M["mur"] = mat_texture("M_Mur_Cave_Enduit", "damaged_plaster")
    M["beton"] = mat_texture("M_Sol_Cave_Beton", "concrete_floor_02")
    M["vue_soupirail"] = vitre_peinte("M_Vitre_Soupirail", "vue_soupirail", 0.3)
    M["cuir"] = mat("M_Cuir_Valise", (0.22, 0.11, 0.06), 0.6)
    M["zinc"] = mat("M_Zinc", (0.5, 0.52, 0.53), 0.45, 0.6)
    M["peinture"] = [mat(f"M_Pot_Peinture_{i}", c, 0.5) for i, c in
                     enumerate([(0.55, 0.12, 0.08), (0.12, 0.3, 0.5), (0.75, 0.7, 0.62)])]
    M["bois_brut"] = mat_texture("M_Bois_Brut", "rough_wood")
    M["metal"] = mat("M_Metal_Peint", (0.55, 0.56, 0.55), 0.5, 0.3)
    M["cadre_velo"] = mat("M_Velo_Cadre", (0.26, 0.06, 0.05), 0.55, 0.3)
    M["pneu"] = mat("M_Velo_Pneu", (0.018, 0.018, 0.02), 0.85)
    M["metal_sombre"] = mat("M_Metal_Sombre", (0.2, 0.2, 0.21), 0.4, 0.75)
    M["cuir_noir"] = mat("M_Velo_Selle", (0.09, 0.05, 0.03), 0.55)
    M["chrome_terni"] = mat("M_Chrome_Terni", (0.45, 0.45, 0.46), 0.3, 1.0)
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["noir"] = mat("M_Verre_Noir", (0.02, 0.02, 0.025), 0.1)
    M["verre_vert"] = mat("M_Verre_Bouteille", (0.05, 0.12, 0.06), 0.15)
    M["cuivre"] = mat("M_Cuivre", (0.6, 0.35, 0.2), 0.35, 0.9)
    M["carton"] = mat("M_Carton", (0.42, 0.32, 0.2), 0.95)
    M["voyant"] = mat("M_Voyant_Tableau", (0.08, 0.1, 0.08), 0.3)
    M["pictos"] = mat_image("M_Tableau_Pictos", "pictos_tableau", 0.75)
    TUILES.update({"M_Mur_Cave_Enduit": 2.0, "M_Sol_Cave_Beton": 2.0, "M_Bois_Brut": 0.8})
    return M


def mat_texture(nom, base):
    """Matériau à textures de blender/textures/ (nomenclature Poly Haven :
    <base>_diff_1k.jpg, _nor_ (OpenGL), _rough_)."""
    m = bpy.data.materials.get(nom)
    if m:
        return m
    m = bpy.data.materials.new(nom)
    arbre = m.node_tree
    b = next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED")
    dossier = os.path.join(REPO, "blender", "textures")

    def image(suffixe, donnees):
        img = bpy.data.images.load(os.path.join(dossier, f"{base}_{suffixe}_1k.jpg"), check_existing=True)
        if donnees:
            img.colorspace_settings.name = "Non-Color"
        t = arbre.nodes.new("ShaderNodeTexImage")
        t.image = img
        return t

    arbre.links.new(image("diff", False).outputs["Color"], b.inputs["Base Color"])
    arbre.links.new(image("rough", True).outputs["Color"], b.inputs["Roughness"])
    carte = arbre.nodes.new("ShaderNodeNormalMap")
    arbre.links.new(image("nor", True).outputs["Color"], carte.inputs["Color"])
    arbre.links.new(carte.outputs["Normal"], b.inputs["Normal"])
    return m


def vitre_peinte(nom, base, force):
    """Une vitre qui montre le dehors : l'image (tools/textures/) est émissive,
    sur fond noir. Elle n'éclaire rien (pas une lumière du jeu)."""
    m = bpy.data.materials.get(nom)
    if m:
        return m
    m = mat(nom, (0.0, 0.0, 0.0), 0.08)
    arbre = m.node_tree
    b = next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED")
    t = arbre.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(REPO, "blender", "textures", f"{base}_diff_1k.jpg"),
                                   check_existing=True)
    arbre.links.new(t.outputs["Color"], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = force
    return m


def mat_image(nom, base, rugosite):
    """Matériau dont la couleur est une image de blender/textures/ (<base>_diff_1k.jpg)."""
    m = bpy.data.materials.get(nom)
    if m:
        return m
    m = mat(nom, (1.0, 1.0, 1.0), rugosite)
    arbre = m.node_tree
    b = next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED")
    t = arbre.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(REPO, "blender", "textures", f"{base}_diff_1k.jpg"),
                                   check_existing=True)
    arbre.links.new(t.outputs["Color"], b.inputs["Base Color"])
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
    cube("SET_Sol", -EP, L + EP, -EP, P, -0.05, 0.0, M["beton"])
    # Mur avant : un mur de fondation épais, percé du soupirail.
    x0, x1, z0, z1 = SOUPIRAIL
    mur_perce("SET_Mur_Avant", ("y", P, P + EP_FONDATION), -EP, L + EP, -0.05, H,
              [(x0, x1, APPUI, z1)], M["mur"])
    cube("SET_Mur_Avant_Cage", -EP, CAGE, P, P + EP_FONDATION, H, HAUT_CAGE, M["mur"])
    # Mur gauche (la cage d'escalier), percé de la porte de la cuisine, au palier.
    a, b = PORTE
    mur_perce("SET_Mur_Gauche", ("x", -EP, 0.0), -EP, P, -0.05, HAUT_CAGE,
              [(a, b, H, H + 2.02)], M["mur"])
    cube("SET_Mur_Droit", L, L + EP, -EP, P, -0.05, H, M["mur"])
    # Côté caméra, plafonds : ils ne font que de l'ombre.
    cube("SET_Mur_Camera_Fantome", -EP, L + EP, -EP, 0.0, -0.05, HAUT_CAGE, M["mur"], fantome=1)
    cube("SET_Plafond", CAGE, L + EP, -EP, P, H, H + 0.25, M["mur"], fantome=1)
    cube("SET_Plafond_Cage", -EP, CAGE, -EP, P, HAUT_CAGE, HAUT_CAGE + 0.05, M["mur"], fantome=1)
    # Au-dessus du plafond, la cage est fermée côté pièce (fantôme aussi).
    cube("SET_Cage_Cloison_Fantome", CAGE, CAGE + EP, -EP, P, H + 0.25, HAUT_CAGE, M["mur"], fantome=1)
    # Les solives, sous le plancher de la cuisine (décor : elles font de l'ombre).
    bm = bmesh.new()
    x = CAGE + 0.35
    while x < L:
        boite(bm, V((x, P / 2, H - 0.09)), (0.08, P, 0.18))
        x += 0.6
    objet("SET_Solives", bm, [M["bois_brut"]], fantome=1)


def escalier(M):
    """Le palier devant la porte de la cuisine, puis 12 marches ajourées qui
    descendent vers la caméra, le long du mur gauche. Côté pièce, une rampe
    à barreaux serrés (la flaque n'y passe pas, ne s'y plaque pas) et, sous
    l'escalier, une cloison de planches : on ne saute pas derrière le
    faisceau du perron, on descend jusqu'en bas."""
    H, P = HAUTEUR, PROFONDEUR
    cube("SET_Palier", 0.0, CAGE, PALIER, P, H - 0.2, H, M["bois_brut"])
    bm = bmesh.new()
    limons = bmesh.new()
    for k in range(1, MARCHES):
        z = H - CONTREMARCHE * k
        y0, y1 = PALIER - GIRON * k, PALIER - GIRON * (k - 1)
        boite(bm, V((CAGE / 2, (y0 + y1) / 2, z - 0.02)), (CAGE - 0.1, y1 - y0 + 0.02, 0.04))
        for xl in (0.025, CAGE - 0.025):
            boite(limons, V((xl, (y0 + y1) / 2, z - 0.1)), (0.05, y1 - y0, 0.2))
    objet("SET_Marches", bm, [M["bois_brut"]])
    objet("SET_Limons", limons, [M["bois_brut"]])
    # La rampe : une main courante en pente, un barreau par marche.
    xr = CAGE - 0.02
    bas = V((xr, PALIER - GIRON * (MARCHES - 1), CONTREMARCHE + 0.85))
    haut = V((xr, PALIER, H + 0.85))
    bm = bmesh.new()
    d = haut - bas
    cylindre(bm, (bas + haut) / 2, 0.025, 0.025, d.length, rot=orienter(d), seg=10)
    for k in range(1, MARCHES):
        z = H - CONTREMARCHE * k
        for j in range(3):                                         # trois par marche
            y = PALIER - GIRON * (k - 1) - GIRON * (j + 0.5) / 3
            hb = 0.85 + (y - (PALIER - GIRON * k)) * CONTREMARCHE / GIRON
            cylindre(bm, V((xr, y, z + hb / 2)), 0.012, 0.012, hb, seg=8)
    for (y, z) in ((PALIER, H), (bas.y, CONTREMARCHE)):          # les poteaux
        boite(bm, V((xr, y, z + 0.47)), (0.06, 0.06, 0.94))
    objet("SET_Rampe", bm, [M["bois_brut"]], non_adherent=1)
    # Le garde-corps du palier, côté pièce.
    bm = bmesh.new()
    boite(bm, V((xr, (PALIER + P) / 2, H + 0.9)), (0.05, P - PALIER, 0.05))
    y = PALIER + 0.09
    while y < P - 0.04:
        cylindre(bm, V((xr, y, H + 0.45)), 0.012, 0.012, 0.9, seg=8)
        y += 0.09
    objet("SET_Garde_Corps", bm, [M["bois_brut"]], non_adherent=1)
    # La cloison sous l'escalier et sous le palier, côté pièce.
    bm = bmesh.new()
    for k in range(1, MARCHES - 1):
        z = H - CONTREMARCHE * k - 0.2
        y0, y1 = PALIER - GIRON * k, PALIER - GIRON * (k - 1)
        boite(bm, V((CAGE - 0.03, (y0 + y1) / 2, z / 2)), (0.025, y1 - y0, z))
    boite(bm, V((CAGE - 0.03, (PALIER + P) / 2, (H - 0.2) / 2)), (0.025, P - PALIER, H - 0.2))
    objet("SET_Cloison_Escalier", bm, [M["bois_brut"]])


def porte_cuisine(M):
    """La porte de la cuisine, en haut, avec un jour dessous (la flaque s'y
    glisse) ; derrière, le sol de la cuisine, un peu."""
    a, b = PORTE
    H = HAUTEUR
    cube("OBJ_Porte_Cuisine", -0.07, -0.03, a, b, H + 0.012, H + 2.02, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.06, a, H, H + 2.08), (b, b + 0.06, H, H + 2.08),
                             (a - 0.06, b + 0.06, H + 2.02, H + 2.08)]:
        boite(bm, V((0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Porte_Cuisine_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.0, a + 0.08, H + 1.0)), 0.018, 0.018, 0.08, rot=orienter(V((1, 0, 0))), seg=12)
    objet("OBJ_Porte_Cuisine_Poignee", bm, [M["M_Laiton_Vieux"]], collection="OBJ", sans_collision=1)
    cube("SET_Cuisine_Sol", -0.9, -EP, a - 0.1, b + 0.1, H - 0.05, H, M["M_Plinthe"])


def soupirail(M):
    """Le soupirail, en haut du mur avant : une embrasure en pente, des
    barreaux ; dehors, la lampe du perron l'éclaire de biais."""
    x0, x1, z0, z1 = SOUPIRAIL
    P = PROFONDEUR
    # L'appui, en pente vers la cave : la lumière descend dessus.
    bm = bmesh.new()
    prof = [(P, APPUI), (P + EP_FONDATION, z0), (P + EP_FONDATION, APPUI)]
    vs = [bm.verts.new((x, y, z)) for x in (x0, x1) for (y, z) in prof]
    bm.faces.new((vs[0], vs[1], vs[2]))
    bm.faces.new((vs[5], vs[4], vs[3]))
    for i, j in ((0, 1), (1, 2), (2, 0)):
        bm.faces.new((vs[i], vs[i + 3], vs[j + 3], vs[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    objet("SET_Soupirail_Appui", bm, [M["beton"]])
    # Les barreaux, côté dehors : fins, leurs ombres sont des traits.
    bm = bmesh.new()
    n = 10
    for i in range(1, n):
        x = x0 + (x1 - x0) * i / n
        cylindre(bm, V((x, P + EP_FONDATION - 0.1, (z0 + z1) / 2)), 0.006, 0.006, z1 - z0, seg=8)
    objet("SET_Soupirail_Barreaux", bm, [M["metal"]])
    # La vitre montre le dallage mouillé du perron, la pluie et la lueur de la
    # lampe (image peinte, tools/textures/vue_soupirail.py) ; ses UV couvrent
    # tout le soupirail. Le jeu l'éteint avec le perron (cave.gd).
    vitre = cube("SET_Soupirail_Vitre", x0, x1, P + EP_FONDATION - 0.05, P + EP_FONDATION - 0.04, z0, z1,
                 M["vue_soupirail"], sans_ombre=1, sans_collision=1, non_adherent=1)
    couche = vitre.data.uv_layers.active.data
    for lp in vitre.data.loops:
        q = vitre.matrix_world @ vitre.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((q.x - x0) / (x1 - x0), (q.z - z0) / (z1 - z0))


def ballon(M):
    """Le ballon d'eau chaude, sur son trépied, ses tuyaux de cuivre jusqu'au
    plafond. Derrière lui, dans l'angle, le tableau électrique."""
    c = BALLON
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 1.05)), RAYON_BALLON, RAYON_BALLON, 1.4, seg=28)
    ellipsoide(bm, c + V((0, 0, 1.75)), (RAYON_BALLON, RAYON_BALLON, 0.1), seg=28, anneaux=6)
    ellipsoide(bm, c + V((0, 0, 0.35)), (RAYON_BALLON, RAYON_BALLON, 0.08), seg=28, anneaux=6)
    objet("SET_Ballon", bm, [M["blanc"]], lisse=True)
    bm = bmesh.new()
    for i in range(3):
        a = i * 2 * math.pi / 3 + 0.4
        cylindre(bm, c + V((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.17)), 0.015, 0.015, 0.34, seg=8)
    for dx in (-0.08, 0.08):
        cylindre(bm, c + V((dx, 0.12, (1.85 + HAUTEUR) / 2)), 0.014, 0.014, HAUTEUR - 1.85, seg=8)
    objet("SET_Ballon_Pieds_Tuyaux", bm, [M["cuivre"]])


def emplacement(i):
    """Centre (x, z) de l'emplacement n° i du tableau (0 cuisine, 1 salon, 2 cave)."""
    x0, x1, z0, z1 = TABLEAU
    return x0 + (x1 - x0) * (i + 0.5) / 3, (z0 + z1) / 2 - 0.03


def tableau(M):
    """Le tableau électrique : un coffret, trois emplacements (cuisine, salon,
    cave), l'étiquette dessinée à la main au-dessus (tools/textures/
    pictos_tableau.py), un voyant sous chacun et un seul fusible, posé sur la
    cuisine au départ. Le jeu déplace le fusible et allume les voyants
    (scripts/pieces/cave.gd)."""
    x0, x1, z0, z1 = TABLEAU
    P = PROFONDEUR
    face = P - 0.09
    cube("OBJ_Tableau", x0, x1, face, P, z0, z1, M["metal"], collection="OBJ")
    bm = bmesh.new()
    for i in range(3):
        x, z = emplacement(i)
        boite(bm, V((x, face - 0.005, z)), (0.06, 0.01, 0.14))
    objet("SET_Tableau_Emplacements", bm, [M["noir"]], sans_collision=1, sans_ombre=1)
    # L'étiquette : ses UV couvrent toute l'image, un tiers par emplacement.
    e0, e1, h0, h1 = x0 + 0.015, x1 - 0.015, z1 - 0.12, z1 - 0.04
    etiquette = cube("SET_Tableau_Etiquette", e0, e1, face - 0.004, face - 0.001, h0, h1,
                     M["pictos"], sans_collision=1, sans_ombre=1)
    couche = etiquette.data.uv_layers.active.data
    for lp in etiquette.data.loops:
        p = etiquette.matrix_world @ etiquette.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((p.x - e0) / (e1 - e0), (p.z - h0) / (h1 - h0))
    # Les voyants, sous les emplacements (allumés ou non par le jeu).
    for i, nom in enumerate(("Cuisine", "Salon", "Cave")):
        x, _z = emplacement(i)
        bm = bmesh.new()
        ellipsoide(bm, V((x, face - 0.004, z0 + 0.05)), (0.009, 0.006, 0.009), seg=10, anneaux=5)
        objet(f"OBJ_Voyant_{nom}", bm, [M["voyant"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    # Le fusible : un bouchon de porcelaine, sur la cuisine au départ.
    x, z = emplacement(0)
    bm = bmesh.new()
    boite(bm, V((x, face - 0.028, z)), (0.046, 0.036, 0.11))
    objet("OBJ_Fusible", bm, [M["blanc"]], collection="OBJ", sans_collision=1)
    bm = bmesh.new()
    boite(bm, V((x, face - 0.05, z)), (0.016, 0.012, 0.07))
    objet("OBJ_Fusible_Prise", bm, [M["noir"]], collection="OBJ", sans_collision=1)
    # Le câble du perron arrive d'en haut (celui qu'on voit dans la cuisine).
    bm = bmesh.new()
    xc = (x0 + x1) / 2 + 0.08
    cylindre(bm, V((xc, P - 0.02, (z1 + HAUTEUR) / 2)), 0.006, 0.006, HAUTEUR - z1, seg=6)
    objet("SET_Cable_Perron", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)



def velo(M):
    """Un vieux vélo de ville, penché sur sa béquille contre rien : un vrai
    cadre en losange (tubes de 2 à 2,8 cm, bases et haubans doublés de part
    et d'autre de la roue), fourche cintrée, roues à 32 rayons croisés,
    pneus noirs, garde-boue, porte-bagages, pédalier et chaîne côté caméra,
    selle en cuir, cintre relevé. Construit droit dans le plan y = yv, puis
    incliné de 7° vers le mur (côté béquille). Matériaux : 0 cadre peint,
    1 caoutchouc, 2 métal sombre, 3 cuir, 4 chrome terni."""
    bm = bmesh.new()
    yv = 1.1
    AR, AV = V((3.3, yv, 0.33)), V((4.27, yv, 0.33))    # axes des roues
    RAYON = 0.33

    def p(x, z, dy=0.0):
        return V((x, yv + dy, z))

    def barre(a, b, r, mi, seg=10):
        d = b - a
        cylindre(bm, (a + b) / 2, r, r, d.length, rot=orienter(d), seg=seg, mi=mi)

    def noeud(c, r, mi):
        ellipsoide(bm, c, (r, r, r), seg=10, anneaux=6, mi=mi)

    def arc(centre, R, r, a0, a1, mi, dy=0.0, n=14):
        """Un arc dans le plan de la roue (angles en degrés, 0 = vers l'avant)."""
        pts = [centre + V((math.cos(math.radians(a)) * R, dy, math.sin(math.radians(a)) * R))
               for a in [a0 + (a1 - a0) * k / n for k in range(n + 1)]]
        for a, b in zip(pts, pts[1:]):
            barre(a, b, r, mi, seg=8)
        return pts

    # --- Les roues ---
    for c in (AR, AV):
        tore(bm, c, RAYON - 0.025, 0.025, V((0, 1, 0)), seg=40, seg2=10, mi=1)       # pneu
        tore(bm, c, RAYON - 0.055, 0.011, V((0, 1, 0)), seg=40, seg2=6, mi=4)        # jante
        cylindre(bm, c, 0.022, 0.022, 0.11, rot=orienter(V((0, 1, 0))), seg=12, mi=2)   # moyeu
        for k in range(32):                     # rayons croisés, deux nappes
            cote = 0.03 if k % 2 else -0.03
            a_moyeu = k * math.pi / 16
            a_jante = a_moyeu + (0.45 if (k // 2) % 2 else -0.45)
            h = c + V((math.cos(a_moyeu) * 0.025, cote, math.sin(a_moyeu) * 0.025))
            j = c + V((math.cos(a_jante) * (RAYON - 0.06), 0.0, math.sin(a_jante) * (RAYON - 0.06)))
            barre(h, j, 0.0018, 4, seg=4)
        # Le garde-boue : un arc au-dessus de la roue, ses deux tringles.
        if c is AR:
            pts = arc(c, RAYON + 0.025, 0.013, 25, 170, 2)
        else:
            pts = arc(c, RAYON + 0.025, 0.013, 0, 145, 2)
        for q in (pts[0], pts[-1]):
            barre(q + V((0, 0.03, 0)), c + V((0, 0.05, 0)), 0.003, 4, seg=4)
            barre(q + V((0, -0.03, 0)), c + V((0, -0.05, 0)), 0.003, 4, seg=4)

    # --- Le cadre ---
    BOITIER = p(3.69, 0.27)
    HAUT_SELLE = p(3.57, 0.80)
    TETE_HAUT, TETE_BAS = p(4.07, 0.80), p(4.12, 0.64)
    for a, b, r in [(BOITIER, HAUT_SELLE, 0.016), (HAUT_SELLE, TETE_HAUT, 0.015),
                    (BOITIER, TETE_BAS, 0.019), (TETE_BAS, TETE_HAUT, 0.02)]:
        barre(a, b, r, 0)
    for n in (BOITIER, HAUT_SELLE, TETE_HAUT, TETE_BAS):
        noeud(n, 0.021, 0)
    cylindre(bm, BOITIER, 0.024, 0.024, 0.08, rot=orienter(V((0, 1, 0))), seg=12, mi=0)
    for dy in (-0.055, 0.055):
        patte = AR + V((0, dy, 0))
        barre(BOITIER + V((0, dy * 0.5, 0)), patte, 0.009, 0)                  # bases
        barre(HAUT_SELLE + V((0, dy * 0.3, -0.03)), patte, 0.008, 0)           # haubans
    # La fourche : deux fourreaux cintrés vers l'avant, la tête de fourche.
    for dy in (-0.05, 0.05):
        a, m, b = TETE_BAS + V((0, dy * 0.5, -0.02)), p(4.22, 0.46, dy), AV + V((0, dy, 0))
        barre(a, m, 0.011, 0)
        barre(m, b, 0.009, 0)
        noeud(m, 0.011, 0)
    boite(bm, TETE_BAS + V((0, 0, -0.02)), (0.04, 0.11, 0.03), mi=0)
    # Potence, cintre relevé vers l'arrière, poignées, sonnette.
    potence = p(4.05, 0.93)
    barre(TETE_HAUT, potence, 0.011, 4)
    barre(potence, p(4.11, 0.95), 0.01, 4)
    cintre = [p(4.11, 0.95, 0.0), p(4.1, 0.96, -0.1), p(4.03, 0.98, -0.18), p(3.98, 0.98, -0.2)]
    for sens in (1, -1):
        pts = [V((q.x, yv + (q.y - yv) * sens, q.z)) for q in cintre]
        for a, b in zip(pts, pts[1:]):
            barre(a, b, 0.011, 4)
        barre(pts[-1], pts[-1] + V((-0.09, 0, 0)), 0.015, 1)                    # poignée
    cylindre(bm, p(4.1, 0.985, 0.08), 0.02, 0.022, 0.02, seg=12, mi=4)          # sonnette

    # --- Selle et tige ---
    tige = p(3.55, 0.9)
    barre(HAUT_SELLE, tige, 0.012, 4)
    ellipsoide(bm, p(3.51, 0.925), (0.07, 0.075, 0.022), seg=16, anneaux=8, mi=3)  # l'arrière, large
    ellipsoide(bm, p(3.58, 0.927), (0.09, 0.032, 0.018), seg=14, anneaux=7, mi=3)  # le bec
    for dy in (-0.035, 0.035):                                                   # ressorts
        cylindre(bm, p(3.47, 0.9, dy), 0.012, 0.012, 0.04, seg=8, mi=4)

    # --- Porte-bagages sur la roue arrière ---
    for dy in (-0.07, 0.07):
        barre(p(3.12, 0.66, dy), p(3.5, 0.66, dy), 0.006, 2)
        barre(p(3.14, 0.66, dy), AR + V((0, dy, 0)), 0.005, 2)
        barre(p(3.5, 0.66, dy), HAUT_SELLE + V((0, dy * 0.4, -0.04)), 0.005, 2)
    for x in (3.14, 3.27, 3.4):
        barre(p(x, 0.66, -0.07), p(x, 0.66, 0.07), 0.005, 2)

    # --- Pédalier et chaîne, côté caméra (y −) ---
    cote = -0.06
    cylindre(bm, BOITIER + V((0, cote, 0)), 0.095, 0.095, 0.006, rot=orienter(V((0, 1, 0))), seg=28, mi=2)
    cylindre(bm, BOITIER + V((0, cote - 0.004, 0)), 0.035, 0.035, 0.006, rot=orienter(V((0, 1, 0))), seg=16, mi=4)
    cylindre(bm, AR + V((0, cote, 0)), 0.04, 0.04, 0.006, rot=orienter(V((0, 1, 0))), seg=16, mi=4)
    for t in (1, -1):        # brins haut et bas de la chaîne
        barre(BOITIER + V((0, cote - 0.005, 0.095 * t)), AR + V((0, cote - 0.005, 0.04 * t)), 0.0045, 2, seg=5)
    a_manivelle = math.radians(-60)
    for dy, sens in ((cote - 0.015, 1), (-cote + 0.015, -1)):
        bout = BOITIER + V((math.cos(a_manivelle) * 0.16 * sens, dy, math.sin(a_manivelle) * 0.16 * sens))
        barre(BOITIER + V((0, dy, 0)), bout, 0.009, 4)
        boite(bm, bout + V((0, 0.05 * (1 if dy > 0 else -1), 0)), (0.09, 0.08, 0.02), mi=1)

    # --- Incliné sur sa béquille, vers le mur (+y) ---
    incl = math.radians(-7)
    pivot = V((0.0, yv, 0.0))
    bmesh.ops.rotate(bm, verts=bm.verts, cent=pivot, matrix=Matrix.Rotation(incl, 3, "X"))
    rot = Matrix.Rotation(incl, 3, "X")
    attache = pivot + rot @ (BOITIER + V((-0.06, 0.04, 0.0)) - pivot)
    barre(attache, V((attache.x - 0.08, yv + 0.2, 0.01)), 0.008, 2)
    objet("SET_Velo", bm, [M["cadre_velo"], M["pneu"], M["metal_sombre"], M["cuir_noir"], M["chrome_terni"]])

def marchepied(M):
    """Le marchepied en bois, sous le tableau, collé au mur avant : trois
    marches pleines (contremarches fermées) qu'on gravit en forme humaine,
    d'un saut par marche ; de la dernière, on atteint le fusible. Il tient
    tout entier dans le noir du coin."""
    x0, x1, y0, h, prof = MARCHEPIED
    P = PROFONDEUR
    ep_cote, ep_marche, ep_contre = 0.02, 0.025, 0.015
    bm = bmesh.new()
    for k in range(1, 4):
        ya = y0 + prof * (k - 1)
        yb = y0 + prof * k if k < 3 else P - 0.005
        haut = h * k
        # Les deux côtés, découpés en escalier (des blocs qui ne se chevauchent pas).
        for xa in (x0, x1 - ep_cote):
            boite(bm, V((xa + ep_cote / 2, (ya + yb) / 2, (haut - ep_marche) / 2)),
                  (ep_cote, yb - ya, haut - ep_marche))
        # La contremarche, puis la marche, qui déborde un peu devant.
        boite(bm, V(((x0 + x1) / 2, ya + ep_contre / 2, (h * (k - 1) + haut - ep_marche) / 2)),
              (x1 - x0 - 2 * ep_cote, ep_contre, h - ep_marche))
        boite(bm, V(((x0 + x1) / 2, (ya - 0.012 + yb) / 2, haut - ep_marche / 2)),
              (x1 - x0, yb - ya + 0.012, ep_marche))
    objet("SET_Marchepied", bm, [M["bois_brut"]])


def ampoule(M):
    """L'ampoule de la cave, nue, au plafond : sur le circuit de la cave,
    éteinte au départ (scripts/pieces/cave.gd)."""
    c = AMPOULE
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.1)), 0.03, 0.03, 0.08, seg=12)
    objet("SET_Douille", bm, [M["noir"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    ellipsoide(bm, c, (0.04, 0.04, 0.055), seg=12, anneaux=6)
    objet("OBJ_Ampoule_Cave", bm, [M["M_Ampoule"]], collection="OBJ", sans_collision=1, sans_ombre=1)


def tirette(M):
    """La tirette de l'ampoule, en haut de l'escalier : tirée, l'ampoule reste
    éteinte même quand le fusible est sur la cave (scripts/pieces/cave.gd).
    Son câble rejoint celui de l'ampoule sous le plafond."""
    P, H = PROFONDEUR, HAUTEUR
    x, z_boite, z_bas = TIRETTE
    y = P - 0.03
    porcelaine = mat("M_Porcelaine", (0.86, 0.84, 0.78), 0.3)
    bm = bmesh.new()
    cylindre(bm, V((x, y, H + z_boite - 0.04)), 0.04, 0.04, 0.05, rot=orienter(V((0, 1, 0))), seg=16)
    objet("SET_Tirette_Boitier", bm, [porcelaine], sans_collision=1, sans_ombre=1)
    # La cordelette et sa poignée : un objet, qu'on anime en tirant.
    bm = bmesh.new()
    haut, bas = H + z_boite - 0.08, H + z_bas + 0.05
    cylindre(bm, V((x, y - 0.01, (haut + bas) / 2)), 0.003, 0.003, haut - bas, seg=6)
    ellipsoide(bm, V((x, y - 0.01, H + z_bas)), (0.025, 0.025, 0.055), seg=10, anneaux=6)
    objet("OBJ_Tirette", bm, [porcelaine], collection="OBJ", sans_collision=1, sans_ombre=1)
    # Le câble : du boîtier dans le mur de la cage, puis, côté cave, sous le
    # plafond jusqu'à l'ampoule.
    bm = bmesh.new()
    cylindre(bm, V(((x + CAGE) / 2, P - 0.02, H + z_boite - 0.02)), 0.005, 0.005, CAGE - x,
             rot=orienter(V((1, 0, 0))), seg=6)
    xa = CAGE + EP
    cylindre(bm, V(((xa + AMPOULE.x) / 2, P - 0.02, H - 0.01)), 0.005, 0.005, AMPOULE.x - xa,
             rot=orienter(V((1, 0, 0))), seg=6)
    objet("SET_Cable_Tirette", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)


def rangement(M):
    """Ce qui encombre la cave : le casier à bouteilles, des caisses, un vélo,
    une étagère de bocaux. Tout est côté caméra, hors du faisceau : seule
    l'ombre du ballon le traverse."""
    x0, x1, y0, y1, h = CASIER
    bm = bmesh.new()
    for x in (x0, x1):
        for y in (y0, y1 - 0.02):
            boite(bm, V((x, y, h / 2)), (0.03, 0.03, h))
    for z in (0.02, 0.3, 0.6, 0.9, h):
        boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, z)), (x1 - x0, y1 - y0, 0.02))
    objet("SET_Casier", bm, [M["bois_brut"]])
    bm = bmesh.new()
    for z in (0.12, 0.42, 0.72, 1.02):
        x = x0 + 0.08
        while x < x1 - 0.05:
            cylindre(bm, V((x, (y0 + y1) / 2, z)), 0.035, 0.035, y1 - y0 - 0.02,
                     rot=orienter(V((0, 1, 0))), seg=10)
            x += 0.1
    objet("SET_Bouteilles", bm, [M["verre_vert"]], lisse=True)
    # Les caisses, empilées.
    cube("SET_Caisse_1", 1.5, 2.0, 1.2, 1.6, 0.0, 0.32, M["bois_brut"])
    cube("SET_Caisse_2", 1.55, 1.95, 1.25, 1.55, 0.32, 0.6, M["carton"])
    cube("SET_Caisse_3", 2.25, 2.65, 0.35, 0.7, 0.0, 0.3, M["carton"])
    velo(M)
    # L'étagère de bocaux, contre le mur droit.
    x0, x1, y0, y1 = ETAGERE
    bm = bmesh.new()
    for y in (y0, y1):
        for x in (x0 + 0.02, x1 - 0.02):
            boite(bm, V((x, y, 0.8)), (0.03, 0.03, 1.6))
    for z in (0.35, 0.85, 1.35):
        boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, z)), (x1 - x0, y1 - y0, 0.025))
    objet("SET_Etagere", bm, [M["bois_brut"]])
    bm = bmesh.new()
    for z in (0.35, 0.85, 1.35):
        y = y0 + 0.12
        while y < y1 - 0.08:
            cylindre(bm, V(((x0 + x1) / 2, y, z + 0.08)), 0.05, 0.05, 0.14, seg=12)
            y += 0.18
    objet("SET_Bocaux", bm, [M["M_Vitre_Nuit"]], lisse=True)


def details(M):
    """Ce qui fait une cave habitée, hors des chemins : les tuyaux de cuivre du
    ballon le long du plafond, le câble de l'ampoule depuis le tableau, une
    grille d'évacuation, un seau et un balai contre le casier, des pots de
    peinture sous l'étagère, une vieille valise sur les caisses. Ce qui fait
    une ombre garde sa collision (le capteur la voit comme l'écran)."""
    P, H = PROFONDEUR, HAUTEUR
    # Les tuyaux du ballon partent vers la cuisine, sous le plafond, le long
    # du mur avant, au-dessus du soupirail (hors du faisceau).
    bm = bmesh.new()
    yt = BALLON.y + 0.12
    for dx in (-0.08, 0.08):
        xa, xb = CAGE + 0.05, BALLON.x + dx
        cylindre(bm, V(((xa + xb) / 2, yt + dx * 0.4, H - 0.09)), 0.014, 0.014, xb - xa,
                 rot=orienter(V((1, 0, 0))), seg=8)
    for x in (1.4, 2.2, 3.0, 3.8):                         # les colliers
        boite(bm, V((x, yt, H - 0.045)), (0.02, 0.1, 0.09))
    objet("SET_Tuyaux_Plafond", bm, [M["cuivre"]])
    # Le câble de l'ampoule : du tableau, en haut du mur avant, puis vers elle.
    bm = bmesh.new()
    x0, x1, _z0, z1 = TABLEAU
    xc = (x0 + x1) / 2 - 0.08
    cylindre(bm, V((xc, P - 0.02, (z1 + H) / 2)), 0.005, 0.005, H - z1, seg=6)
    ya = P - 0.02
    cylindre(bm, V(((AMPOULE.x + xc) / 2, ya, H - 0.01)), 0.005, 0.005, xc - AMPOULE.x,
             rot=orienter(V((1, 0, 0))), seg=6)
    cylindre(bm, V((AMPOULE.x, (AMPOULE.y + ya) / 2, H - 0.01)), 0.005, 0.005, ya - AMPOULE.y,
             rot=orienter(V((0, 1, 0))), seg=6)
    objet("SET_Cable_Ampoule", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)
    # La grille d'évacuation, au ras du sol, sous l'ampoule.
    bm = bmesh.new()
    cylindre(bm, V((AMPOULE.x - 0.3, AMPOULE.y - 0.1, 0.002)), 0.09, 0.09, 0.004, seg=20)
    objet("SET_Grille_Sol", bm, [M["noir"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for i in range(-3, 4):
        boite(bm, V((AMPOULE.x - 0.3 + i * 0.022, AMPOULE.y - 0.1, 0.005)), (0.008, 0.15, 0.003))
    objet("SET_Grille_Barreaux", bm, [M["metal"]], sans_collision=1, sans_ombre=1)
    # Un seau de zinc et un balai, contre le casier à bouteilles.
    cx0 = CASIER[0]
    bm = bmesh.new()
    cylindre(bm, V((cx0 - 0.16, 0.22, 0.13)), 0.12, 0.1, 0.26, seg=20)
    tore(bm, V((cx0 - 0.16, 0.22, 0.27)), 0.115, 0.006, V((0, 0, 1)), seg=20, seg2=4)
    objet("SET_Seau", bm, [M["zinc"]], lisse=True)
    bm = bmesh.new()
    pied, haut = V((cx0 - 0.05, 0.42, 0.0)), V((cx0 - 0.01, 0.2, 1.15))
    d = haut - pied
    cylindre(bm, (pied + haut) / 2 + d.normalized() * 0.06, 0.012, 0.012, d.length - 0.12,
             rot=orienter(d), seg=8)
    boite(bm, pied + V((0, 0, 0.05)), (0.08, 0.26, 0.1))
    objet("SET_Balai", bm, [M["bois_brut"]])
    # Des pots de peinture sous l'étagère, au sol.
    ex0, ex1, ey0, ey1 = ETAGERE
    for i, y in enumerate((ey0 + 0.25, ey0 + 0.55, ey0 + 0.9)):
        bm = bmesh.new()
        cylindre(bm, V(((ex0 + ex1) / 2, y, 0.1)), 0.085, 0.085, 0.2, seg=18)
        objet(f"SET_Pot_Peinture_{i}", bm, [M["peinture"][i]], lisse=True)
    # Une vieille valise sur les caisses empilées.
    bm = bmesh.new()
    boite(bm, V((1.75, 1.4, 0.68)), (0.46, 0.27, 0.16))
    boite(bm, V((1.75, 1.4, 0.775)), (0.12, 0.03, 0.03))
    objet("SET_Valise", bm, [M["cuir"]])


def lumieres():
    """La lampe du perron, dehors, éclaire par le soupirail : une bande qui
    brûle, en travers de la cave, du bas de l'escalier au mur droit ; le
    ballon y découpe son ombre. Un peu de la cuisine passe sous la porte ;
    l'ampoule de la cave est éteinte au départ (le fusible est sur la
    cuisine) ; un renvoi faible, du faisceau sur le sol."""
    d = (VISEE_PERRON - PERRON).normalized()
    _lumiere("LUM_Perron", "SPOT", PERRON, d,
             (1.0, 0.72, 0.42), 110, 0.15, energie=32.0, portee=9.0, attenuation=0.6, brouillard=0.1)
    a, b = PORTE
    _lumiere("LUM_Sous_Porte", "SPOT", (-0.25, (a + b) / 2, HAUTEUR + 0.03), (1.0, 0.0, -0.12),
             (1.0, 0.8, 0.55), 80, 0.3, energie=1.5, portee=0.9, attenuation=1.5, brouillard=0.0)
    _lumiere("LUM_Ampoule_Cave", "POINT", AMPOULE, None, (1.0, 0.85, 0.6), 0, 0,
             energie=6.0, portee=6.0, attenuation=1.0, brouillard=0.3)
    # Le renvoi : le sol éclairé par la bande renvoie au plafond, qui renvoie
    # partout, faiblement (la pénombre). Il part d'au-dessus de la bande : le
    # ballon cache le coin du tableau (le noir total), comme de l'ampoule.
    _lumiere("LUM_Renvoi_Piece", "POINT", V((VISEE_PERRON.x, VISEE_PERRON.y, HAUTEUR - 0.25)), None,
             (1.0, 0.8, 0.6), 0, 0, energie=0.13, portee=7.0, attenuation=0.3, brouillard=0.0)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    a, b = PORTE
    # Sur le palier, un pas après la porte (hors de la lumière qui passe dessous).
    empty("Entree_Cuisine", (0.55, (a + b) / 2, HAUTEUR))
    empty("Pied_Escalier", (CAGE / 2, 0.2, 0.0))
    # Le noir total, au pied du marchepied : on y prend forme humaine.
    empty("Coin_Tableau", (4.8, 3.44, 0.0))
    # Sous la porte de la cuisine : vers la cuisine (flaque seulement).
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((-0.3, (a + b) / 2, HAUTEUR))
                          @ Matrix.Diagonal((0.4, (b - a) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Cuisine", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/cuisine.tscn", entree="Entree_Cave", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    escalier(M)
    porte_cuisine(M)
    soupirail(M)
    ballon(M)
    tableau(M)
    marchepied(M)
    ampoule(M)
    tirette(M)
    rangement(M)
    details(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[cave] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
