"""Construit « La cuisine » dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (comme couloir.py, dont on réutilise les outils),
construit la cuisine et enregistre Shadow_Cuisine.blend. Ensuite :
export_piece.py (PIECE=cuisine).

Conception : docs/maison_tutoriel.md (« Cuisine : le frigo et s'étirer »).
La cuisine est une pièce à part, dans son propre repère : x = 0 à LARGEUR
(mur gauche → mur droit), y = 0 (côté salon, mur coupé pour la caméra) à
PROFONDEUR (mur avant de la maison, la fenêtre), sol à z = 0.

    mur avant : fenêtre au-dessus de l'évier (éclairs, lueur du perron)
    ┌──────────────────────────────────────────────┐
    │ FRIGO │ plan ─ ÉVIER ─ placards ─ PLAQUE/HOTTE│
    │  ╲                                     BUFFET │
    │ CHAISE ╲    TABLE (suspension)   TABOURET     │
    │ ARCHE        ╲                    PORTE CAVE  │
    └──────────────────────────────────────────────┘
      mur côté salon (fantôme : ombres seulement)

Ce qu'on y joue (scripts/pieces/cuisine.gd) :
- on arrive des canalisations par le robinet de l'évier (un bras d'encre
  ouvre le mitigeur, l'eau chasse l'ombre), dans le bac, profond et noir ;
- sur le plan, la suspension projette les ombres des objets posés côté
  pièce (boîte à pain, bocaux, planche) vers la crédence : une suite
  d'ombres mène à l'interrupteur de la hotte, puis à la plaque, où la goutte
  brille sous la hotte, derrière le faitout (qui la cache de la suspension) ;
- le frigo entrouvert éclaire au ras du sol, en diagonale vers l'arrière
  droit : les ombres de la chaise, du tabouret et du buffet sont immenses et
  vont toutes vers la porte de la cave (« s'étirer »).

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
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
LARGEUR, PROFONDEUR, HAUTEUR = 4.6, 4.0, 2.5
EP = 0.1                                   # épaisseur des murs
FENETRE = (1.95, 2.95, 1.05, 2.0)          # x0, x1, z0, z1 (mur avant)
ARCHE = (0.35, 1.35, 2.15)                 # y0, y1, hauteur (mur gauche, vers le salon)
PORTE_CAVE = (0.25, 0.95)                  # y (mur droit)
FRIGO = (0.0, 0.66, 2.6, 3.3, 1.75)        # x0, x1 (façade), y0, y1, hauteur
OUVERTURE_FRIGO = 35.0                     # degrés, charnière côté mur avant
PLAN = (0.0, LARGEUR, 3.4, PROFONDEUR, 0.9)  # x0, x1, y façade, y fond, hauteur
EVIER = (2.1, 2.8, 3.5, 3.85, 0.2)         # x0, x1, y0, y1, profondeur du bac
PLAQUE = (3.75, 4.35)                      # x
PLACARDS = [(0.0, 1.9), (3.0, 3.7)]        # x des placards hauts
PLACARDS_Z = (1.45, 2.2)
PLACARDS_Y = 3.65                          # façade des placards hauts
INTERRUPTEUR = 3.25                        # x, sur la crédence
TABLE = (2.05, 3.15, 1.9, 2.7, 0.75)       # x0, x1, y0, y1, hauteur
CHAISE = V((1.55, 2.66, 0.0))
CHAISE_PLAN = V((3.3, 3.17, 0.0))          # repoussée contre le plan, tournée vers lui
TABOURET = V((3.5, 1.95, 0.0))
BUFFET = (3.85, LARGEUR, 1.05, 1.95, 0.95)  # x0, x1, y0, y1, hauteur
SUSPENSION = V((2.6, 2.3, 1.4))            # ampoule, basse : 65 cm au-dessus de la table


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Mur_Cuisine" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Mur_Cuisine"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Mur_Cuisine_diff", (0.98, 1.0, 0.86))
    M["mur"] = bpy.data.materials["M_Mur_Cuisine"]
    M["carrelage"] = _mat_texture("M_Carrelage", "carreaux_ciment")
    M["facade"] = _mat_texture("M_Facade_Cuisine", "white_planks_clean", (0.62, 0.74, 0.64))
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["inox"] = mat("M_Inox", (0.6, 0.6, 0.62), 0.3, 0.8)
    M["noir"] = mat("M_Verre_Noir", (0.02, 0.02, 0.025), 0.1)
    M["faience"] = _mat_texture("M_Faience", "long_white_tiles")
    M["osier"] = mat("M_Osier", (0.45, 0.3, 0.15), 0.85)
    M["coussin"] = mat("M_Coussin_Chat", (0.55, 0.2, 0.18), 0.9)
    M["torchon"] = mat("M_Torchon", (0.62, 0.16, 0.14), 0.9)
    M["abat_jour"] = mat("M_Abat_Jour_Cuisine", (0.75, 0.55, 0.3), 0.6)
    M["interieur"] = _emissif("M_Frigo_Interieur", (0.85, 0.92, 1.0), 2.0)
    M["horloge"] = _emissif("M_Horloge_Four", (0.2, 1.0, 0.45), 4.0)
    M["ampoule"] = _emissif("M_Ampoule_Hotte", (1.0, 0.85, 0.6), 3.0)
    M["ampoule_susp"] = _emissif("M_Ampoule_Suspension", (1.0, 0.8, 0.55), 6.0)
    M["vue_perron"] = _vitre_peinte("M_Vitre_Perron", "vue_perron", 0.3)
    TUILES.update({"M_Mur_Cuisine": 2.0, "M_Carrelage": 0.4, "M_Faience": 0.8,
                   "M_Facade_Cuisine": 1.2})
    return M


def _mat_texture(nom, base, teinte=None):
    """Matériau à textures de blender/textures/ (nomenclature Poly Haven :
    <base>_diff_1k.jpg, _nor_ (OpenGL), _rough_) ; `teinte` multiplie la
    couleur (copie dans textures/teintes/)."""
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

    diff = image("diff", False)
    if teinte:
        diff.image = image_teintee(diff.image, f"{nom}_diff", teinte)
    arbre.links.new(diff.outputs["Color"], b.inputs["Base Color"])
    arbre.links.new(image("rough", True).outputs["Color"], b.inputs["Roughness"])
    carte = arbre.nodes.new("ShaderNodeNormalMap")
    arbre.links.new(image("nor", True).outputs["Color"], carte.inputs["Color"])
    arbre.links.new(carte.outputs["Normal"], b.inputs["Normal"])
    return m


def _vitre_peinte(nom, base, force):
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
    # Le sol passe sous l'arche et sous la porte de la cave.
    cube("SET_Sol", -0.6, L + 0.1, -EP, P, -0.05, 0.0, M["carrelage"])
    # Mur avant (façade de la maison), percé de la fenêtre au-dessus de l'évier.
    x0, x1, z0, z1 = FENETRE
    mur_perce("SET_Mur_Avant", ("y", P, P + EP), -EP, L + EP, -0.05, H, [(x0, x1, z0, z1)], M["mur"])
    # Mur gauche, percé de l'arche vers le salon.
    a, b, h = ARCHE
    mur_perce("SET_Mur_Gauche", ("x", -EP, 0.0), -EP, P, -0.05, H, [(a, b, -0.05, h)], M["mur"])
    # Mur droit, percé de la porte de la cave.
    a, b = PORTE_CAVE
    mur_perce("SET_Mur_Droit", ("x", L, L + EP), -EP, P, -0.05, H, [(a, b, -0.05, 2.02)], M["mur"])
    # Côté salon (caméra) et plafond : ils ne font que de l'ombre.
    cube("SET_Mur_Salon_Fantome", -EP, L + EP, -EP, 0.0, -0.05, H, M["mur"], fantome=1)
    cube("SET_Plafond", -EP, L + EP, -EP, P + EP, H, H + 0.05, M["mur"], fantome=1)
    # Plinthes (décor).
    cube("SET_Plinthe_Gauche", 0.0, 0.015, 0.0, ARCHE[0], 0.0, 0.08, M["M_Plinthe"], sans_collision=1)
    cube("SET_Plinthe_Gauche_2", 0.0, 0.015, ARCHE[1], FRIGO[2], 0.0, 0.08, M["M_Plinthe"], sans_collision=1)
    cube("SET_Plinthe_Gauche_3", 0.0, 0.015, FRIGO[3], PLAN[2], 0.0, 0.08, M["M_Plinthe"], sans_collision=1)
    cube("SET_Plinthe_Droite", L - 0.015, L, 0.0, PORTE_CAVE[0], 0.0, 0.08, M["M_Plinthe"], sans_collision=1)
    cube("SET_Plinthe_Droite_2", L - 0.015, L, PORTE_CAVE[1], BUFFET[2], 0.0, 0.08, M["M_Plinthe"],
         sans_collision=1)


def arche(M):
    """L'arche vers le salon : un chambranle, et un peu du salon, dans le noir."""
    a, b, h = ARCHE
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.07, a, 0.0, h + 0.07), (b, b + 0.07, 0.0, h + 0.07), (a - 0.07, b + 0.07, h, h + 0.07)]:
        boite(bm, V((0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Arche_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    # Le salon derrière : un sol de parquet et un mur, pour que l'arche ne
    # donne pas sur le vide.
    cube("SET_Salon_Sol", -0.6, -EP, a - 0.3, b + 0.3, -0.05, 0.0, M["M_Sol_Parquet"])
    cube("SET_Salon_Mur", -0.7, -0.6, a - 0.3, b + 0.3, -0.05, HAUTEUR, M["mur"])
    for y in (a - 0.3, b + 0.3):
        cube(f"SET_Salon_Joue_{int(y * 100)}", -0.7, -EP, y - EP / 2, y + EP / 2, -0.05, HAUTEUR, M["mur"])


def porte_cave(M):
    """La porte de la cave, fermée : on glisse dessous, dans l'ombre du buffet."""
    a, b = PORTE_CAVE
    L = LARGEUR
    # Le battant, avec un jour dessous : la flaque s'y glisse vers la cave.
    cube("OBJ_Porte_Cave", L + 0.03, L + 0.07, a, b, 0.012, 2.02, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.06, a, 0, 2.08), (b, b + 0.06, 0, 2.08), (a - 0.06, b + 0.06, 2.02, 2.08)]:
        boite(bm, V((L - 0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Porte_Cave_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((L, b - 0.08, 1.0)), 0.018, 0.018, 0.08, rot=orienter(V((1, 0, 0))), seg=12)
    boite(bm, V((L - 0.04, b - 0.13, 1.0)), (0.02, 0.11, 0.02))
    objet("OBJ_Porte_Cave_Poignee", bm, [M["M_Laiton_Vieux"]], collection="OBJ", sans_collision=1)
    # La cave derrière : un palier sombre et la première marche.
    cube("SET_Cave_Palier", L + EP, L + 0.9, a - 0.1, b + 0.1, -0.05, 0.0, M["M_Plinthe"])
    cube("SET_Cave_Mur", L + 0.9, L + 1.0, a - 0.1, b + 0.1, -0.6, HAUTEUR, M["mur"])
    for y in (a - 0.1, b + 0.1):
        cube(f"SET_Cave_Joue_{int(y * 100)}", L + EP, L + 1.0, y - EP / 2, y + EP / 2, -0.6, HAUTEUR, M["mur"])


def fenetre(M):
    x0, x1, z0, z1 = FENETRE
    y = PROFONDEUR + EP / 2
    bm = bmesh.new()
    e = 0.05
    for (cx, cz, sx, sz) in [((x0 + x1) / 2, z0 + e / 2, x1 - x0, e), ((x0 + x1) / 2, z1 - e / 2, x1 - x0, e),
                             (x0 + e / 2, (z0 + z1) / 2, e, z1 - z0), (x1 - e / 2, (z0 + z1) / 2, e, z1 - z0),
                             ((x0 + x1) / 2, (z0 + z1) / 2, 0.03, z1 - z0)]:
        boite(bm, V((cx, y, cz)), (sx, 0.08, sz))
    objet("SET_Fenetre_Cadre", bm, [M["blanc"]], sans_collision=1)
    # La vitre montre la nuit, la pluie et la lueur du perron (image peinte,
    # tools/textures/vue_perron.py) : ses UV couvrent toute la fenêtre.
    vitre = cube("SET_Fenetre_Vitre", x0, x1, y - 0.005, y + 0.005, z0, z1, M["vue_perron"],
                 sans_ombre=1, sans_collision=1, non_adherent=1)
    couche = vitre.data.uv_layers.active.data
    for lp in vitre.data.loops:
        p = vitre.matrix_world @ vitre.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((p.x - x0) / (x1 - x0), (p.z - z0) / (z1 - z0))
    # Appui de fenêtre.
    cube("SET_Fenetre_Appui", x0 - 0.05, x1 + 0.05, PROFONDEUR - 0.06, PROFONDEUR, z0 - 0.03, z0, M["blanc"],
         sans_collision=1)


def frigo(M):
    """Le frigo, contre le mur gauche, à côté du bout du plan de travail,
    ouvert vers la pièce (+x). Sa porte entrouverte (charnière côté mur
    avant) laisse filer la lumière du bac à légumes, au ras du sol, en
    diagonale vers l'arrière droit."""
    x0, x1, y0, y1, h = FRIGO
    e = 0.04
    bm = bmesh.new()
    boite(bm, V((x0 + e / 2, (y0 + y1) / 2, h / 2)), (e, y1 - y0, h))                 # dos
    for ys in (y0 + e / 2, y1 - e / 2):                                               # flancs
        boite(bm, V(((x0 + x1) / 2, ys, h / 2)), (x1 - x0, e, h))
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h - e / 2)), (x1 - x0, y1 - y0, e))      # dessus
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, 0.05)), (x1 - x0, y1 - y0, 0.1))        # socle
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, 1.22)), (x1 - x0, y1 - y0, 0.03))       # congélateur
    objet("SET_Frigo_Caisse", bm, [M["blanc"]])
    # Colonne au-dessus, jusqu'au plafond.
    cube("SET_Frigo_Colonne", x0, x1 + 0.02, y0 - 0.02, y1 + 0.02, h, HAUTEUR, M["facade"])
    cube("SET_Frigo_Interieur", x0 + e, x0 + e + 0.01, y0 + e, y1 - e, 0.1, 1.2, M["interieur"],
         sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for z in (0.5, 0.85):
        boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, z)), (x1 - x0 - 0.06, y1 - y0 - 2 * e, 0.008))
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, 0.22)), (x1 - x0 - 0.08, y1 - y0 - 2 * e - 0.02, 0.2))  # bac
    cylindre(bm, V((x0 + 0.2, (y0 + y1) / 2 + 0.12, 0.97)), 0.04, 0.04, 0.24, seg=12)
    boite(bm, V((x0 + 0.25, (y0 + y1) / 2 - 0.1, 0.58)), (0.14, 0.14, 0.13))
    objet("SET_Frigo_Clayettes", bm, [M["blanc"]], sans_collision=1)
    # Porte entrouverte : charnière à l'avant (y1), ouverte vers +x.
    a = math.radians(OUVERTURE_FRIGO)
    rot = Matrix.Rotation(a, 4, "Z")
    charniere = V((x1, y1, 0.0))
    bm = bmesh.new()
    for (cz, hz) in [(0.02 + 1.18 / 2, 1.18), (1.24 + 0.5 / 2, 0.5)]:
        boite(bm, charniere + rot @ V((0.03, -(y1 - y0) / 2, cz)), (0.06, y1 - y0, hz), rot=rot)
    objet("OBJ_Frigo_Porte", bm, [M["blanc"]], collection="OBJ", non_adherent=1)
    bm = bmesh.new()
    for cz in (1.0, 1.4):
        boite(bm, charniere + rot @ V((0.075, -(y1 - y0) + 0.06, cz)), (0.03, 0.025, 0.3), rot=rot)
    objet("OBJ_Frigo_Poignee", bm, [M["inox"]], collection="OBJ", sans_collision=1)
    bm = bmesh.new()
    boite(bm, charniere + rot @ V((0.065, -0.3, 1.45)), (0.004, 0.2, 0.26), rot=rot)
    objet("OBJ_Frigo_Dessin", bm, [M["M_Papier"]], collection="OBJ", sans_collision=1)
    # La lumière du bac à légumes, au ras du sol.
    _lumiere("LUM_Frigo", "SPOT", (x1 + 0.03, (y0 + y1) / 2, 0.35), (1.0, -0.75, -0.06),
             (0.85, 0.93, 1.0), 110, 0.3, energie=12.0, portee=6.0, attenuation=0.3, brouillard=0.02)


def plan_de_travail(M):
    """Meubles bas le long du mur avant, avec l'évier (un vrai bac, creux) et
    la plaque sous la hotte ; placards hauts au-dessus."""
    x0, x1, ya, yf, h = PLAN
    ex0, ex1, ey0, ey1, prof = EVIER
    # Meubles bas : façades d'aplomb avec le plan, sous l'évier aussi.
    cube("SET_Meubles_Bas", x0, x1, ya, yf, 0.1, h - 0.04 - prof, M["facade"])
    cube("SET_Meubles_Bas_Gauche", x0, ex0, ya, yf, h - 0.04 - prof, h - 0.04, M["facade"])
    cube("SET_Meubles_Bas_Droite", ex1, x1, ya, yf, h - 0.04 - prof, h - 0.04, M["facade"])
    cube("SET_Meubles_Bas_Facade_Evier", ex0, ex1, ya, ey0, h - 0.04 - prof, h - 0.04, M["facade"])
    cube("SET_Meubles_Bas_Fond_Evier", ex0, ex1, ey1, yf, h - 0.04 - prof, h - 0.04, M["facade"])
    cube("SET_Meubles_Socle", x0 + 0.06, x1, ya + 0.06, yf, 0.0, 0.1, M["noir"])
    # Le plan, percé du bac de l'évier.
    cube("SET_Plan_Gauche", x0, ex0, ya - 0.02, yf, h - 0.04, h, M["M_Bois_Meuble"])
    cube("SET_Plan_Droite", ex1, x1, ya - 0.02, yf, h - 0.04, h, M["M_Bois_Meuble"])
    cube("SET_Plan_Devant_Evier", ex0, ex1, ya - 0.02, ey0, h - 0.04, h, M["M_Bois_Meuble"])
    cube("SET_Plan_Derriere_Evier", ex0, ex1, ey1, yf, h - 0.04, h, M["M_Bois_Meuble"])
    # Le bac : un fond et quatre parois d'inox (creux : on y tient, à l'abri).
    bm = bmesh.new()
    e = 0.01
    zf = h - prof
    boite(bm, V(((ex0 + ex1) / 2, (ey0 + ey1) / 2, zf - e / 2)), (ex1 - ex0, ey1 - ey0, e))
    for xs in (ex0 + e / 2, ex1 - e / 2):
        boite(bm, V((xs, (ey0 + ey1) / 2, zf + prof / 2)), (e, ey1 - ey0, prof))
    for ys in (ey0 + e / 2, ey1 - e / 2):
        boite(bm, V(((ex0 + ex1) / 2, ys, zf + prof / 2)), (ex1 - ex0, e, prof))
    objet("SET_Evier_Bac", bm, [M["inox"]])
    bm = bmesh.new()
    cylindre(bm, V(((ex0 + ex1) / 2, (ey0 + ey1) / 2, zf + 0.002)), 0.035, 0.035, 0.004, seg=16)
    objet("SET_Evier_Bonde", bm, [M["noir"]], sans_collision=1)
    # Sa crépine d'inox : l'anneau et la croix.
    bm = bmesh.new()
    cb = V(((ex0 + ex1) / 2, (ey0 + ey1) / 2, zf + 0.004))
    for k in range(16):
        a = 2 * math.pi * k / 16
        boite(bm, cb + V((math.cos(a) * 0.04, math.sin(a) * 0.04, 0)), (0.018, 0.008, 0.004),
              rot=Matrix.Rotation(a + math.pi / 2, 4, "Z"))
    boite(bm, cb, (0.07, 0.006, 0.003))
    boite(bm, cb, (0.006, 0.07, 0.003))
    objet("SET_Evier_Crepine", bm, [M["inox"]], sans_collision=1, lisse=True)
    # Robinet col de cygne, derrière le bac.
    bm = bmesh.new()
    xr = (ex0 + ex1) / 2
    cylindre(bm, V((xr, yf - 0.08, h + 0.17)), 0.014, 0.014, 0.34, seg=10)
    # Le bec arrive au-dessus du milieu du bac.
    yb = (ey0 + ey1) / 2
    boite(bm, V((xr, (yf - 0.08 + yb) / 2, h + 0.33)), (0.025, yf - 0.08 - yb, 0.025))
    cylindre(bm, V((xr, yb, h + 0.3)), 0.012, 0.012, 0.06, seg=10)
    objet("SET_Robinet", bm, [M["inox"]], lisse=True)
    # La poignée du mitigeur, sur le côté droit du col : un objet à part,
    # son origine au pivot (scripts/pieces/cuisine.gd la tourne d'un quart de
    # tour, quand le bras d'ombre ouvre le robinet). Le levier pointe vers la
    # pièce, fermé.
    pivot = V((xr + 0.032, yf - 0.08, h + 0.07))
    bm = bmesh.new()
    cylindre(bm, V((0, 0, 0)), 0.017, 0.017, 0.03, seg=12)
    boite(bm, V((0, -0.045, 0.022)), (0.012, 0.075, 0.01), rot=Matrix.Rotation(math.radians(-18), 4, "X"))
    cylindre(bm, V((0, -0.08, 0.034)), 0.009, 0.009, 0.012, seg=10)
    poignee = objet("OBJ_Robinet_Poignee", bm, [M["inox"]], lisse=True, sans_collision=1)
    poignee.location = pivot
    # Crédence (faïence) entre le plan et les placards hauts.
    cube("SET_Credence", x0, x1, yf - 0.008, yf, h, PLACARDS_Z[0], M["faience"], sans_collision=1)
    # Plaque, four et son horloge.
    p0, p1 = PLAQUE
    cube("SET_Plaque", p0, p1, ya + 0.06, yf - 0.06, h, h + 0.006, M["noir"], sans_collision=1)
    cube("SET_Four", p0, p1, ya - 0.012, ya + 0.003, 0.14, 0.7, M["noir"], sans_collision=1)
    cube("OBJ_Four_Horloge", (p0 + p1) / 2 - 0.05, (p0 + p1) / 2 + 0.05, ya - 0.018, ya - 0.012, 0.76, 0.8,
         M["horloge"], collection="OBJ", sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    n = 7
    for i in range(n):
        xc = x0 + (x1 - x0) * (i + 0.5) / n
        if p0 - 0.05 < xc < p1 + 0.05:
            continue
        boite(bm, V((xc, ya - 0.006, 0.72 - prof * 0.0)), (0.12, 0.012, 0.012))
    objet("SET_Meubles_Poignees", bm, [M["inox"]], sans_collision=1)
    # Placards hauts : ils cachent de la suspension une bande du plan, le long
    # de la crédence (le chemin sur le plan).
    z0, z1 = PLACARDS_Z
    for i, (a, b) in enumerate(PLACARDS):
        cube(f"SET_Placard_Haut_{i}", a, b, PLACARDS_Y, PROFONDEUR, z0, z1, M["facade"])
    # Hotte au-dessus de la plaque, sa cheminée, son ampoule.
    cube("SET_Hotte", p0 - 0.05, p1 + 0.05, PLACARDS_Y - 0.1, PROFONDEUR, 1.55, 1.7, M["inox"])
    cube("SET_Hotte_Cheminee", p0 + 0.15, p1 - 0.15, PROFONDEUR - 0.25, PROFONDEUR, 1.7, HAUTEUR, M["inox"])
    xa = (p0 + p1) / 2
    cube("SET_Hotte_Ampoule", xa - 0.04, xa + 0.04, PLACARDS_Y + 0.05, PLACARDS_Y + 0.13, 1.545, 1.55,
         M["ampoule"], sans_collision=1, sans_ombre=1)
    _lumiere("LUM_Hotte", "SPOT", (xa, PLACARDS_Y + 0.09, 1.53), (0.0, 0.0, -1.0),
             (1.0, 0.82, 0.55), 75, 0.4, energie=2.0, portee=1.3, attenuation=1.0, brouillard=1.0)
    # Interrupteur de la hotte, sur la crédence, sous les placards.
    cube("OBJ_Interrupteur_Hotte", INTERRUPTEUR - 0.04, INTERRUPTEUR + 0.04, yf - 0.02, yf - 0.008,
         h + 0.12, h + 0.2, M["blanc"], collection="OBJ", sans_collision=1)
    # Sur le plan : une corbeille, une bouilloire (décor).
    bm = bmesh.new()
    ellipsoide(bm, V((0.6, 3.62, h + 0.05)), (0.12, 0.12, 0.05), seg=14, anneaux=6)
    objet("SET_Corbeille", bm, [M["osier"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((1.3, 3.85, h + 0.1)), 0.08, 0.07, 0.2, seg=14)
    objet("SET_Bouilloire", bm, [M["inox"]], lisse=True)


def table(M):
    x0, x1, y0, y1, h = TABLE
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h - 0.02)), (x1 - x0, y1 - y0, 0.04))
    for x in (x0 + 0.05, x1 - 0.05):
        for y in (y0 + 0.05, y1 - 0.05):
            boite(bm, V((x, y, (h - 0.04) / 2)), (0.05, 0.05, h - 0.04))
    objet("SET_Table", bm, [M["M_Bois_Meuble"]])
    # La chaise, entre le frigo et la table : ses pieds font les ombres
    # longues et fines qui vont sous la table.
    bm = bmesh.new()
    c = CHAISE
    boite(bm, c + V((0, 0, 0.44)), (0.4, 0.4, 0.04))
    for dx in (-0.17, 0.17):
        for dy in (-0.17, 0.17):
            boite(bm, c + V((dx, dy, 0.21)), (0.035, 0.035, 0.42))
    boite(bm, c + V((0, 0.18, 0.7)), (0.4, 0.035, 0.5))
    objet("SET_Chaise", bm, [M["M_Bois_Meuble"]])
    # La seconde chaise, repoussée contre le plan, tournée vers lui : son
    # dossier, côté pièce, cache l'assise de la suspension. C'est la descente
    # du plan : on se laisse tomber sur l'assise, puis dessous, à l'ombre,
    # par-dessus la bande que la suspension éclaire au pied des meubles.
    bm = bmesh.new()
    c = CHAISE_PLAN
    boite(bm, c + V((0, 0, 0.44)), (0.4, 0.4, 0.04))
    for dx in (-0.17, 0.17):
        for dy in (-0.17, 0.17):
            boite(bm, c + V((dx, dy, 0.21)), (0.035, 0.035, 0.42))
    boite(bm, c + V((0, -0.18, 0.7)), (0.4, 0.035, 0.5))
    objet("SET_Chaise_Plan", bm, [M["M_Bois_Meuble"]])
    # Sur la table : la tasse et le journal de la veille (décor).
    bm = bmesh.new()
    cylindre(bm, V((2.35, 2.4, h + 0.045)), 0.04, 0.035, 0.09, seg=14)
    objet("SET_Tasse", bm, [M["blanc"]], lisse=True)
    cube("SET_Journal", 2.65, 3.0, 2.05, 2.4, h, h + 0.01, M["M_Papier"], sans_collision=1)


def tabouret(M):
    """Le tabouret haut (de bar), à droite de la table : on le pousse (forme
    humaine). Son assise, haute, cache la suspension sur une tache qui tombe
    loin de lui ; ses pieds font au frigo des ombres longues et fines."""
    c = TABOURET
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.62)), 0.17, 0.17, 0.04, seg=20)
    for k in range(3):
        a = 2 * math.pi * k / 3
        cylindre(bm, c + V((0.12 * math.cos(a), 0.12 * math.sin(a), 0.3)), 0.016, 0.016, 0.6, seg=8)
    tore(bm, c + V((0, 0, 0.25)), 0.115, 0.008, V((0, 0, 1)), seg=18, seg2=5)
    objet("OBJ_Tabouret", bm, [M["M_Bois_Meuble"]], collection="OBJ")


def buffet(M):
    """Le buffet, contre le mur droit, juste avant la porte de la cave."""
    x0, x1, y0, y1, h = BUFFET
    # Posé sur un socle plein : la flaque ne passe pas dessous.
    cube("SET_Buffet", x0, x1, y0, y1, 0.08, h, M["M_Bois_Meuble"])
    cube("SET_Buffet_Socle", x0 + 0.03, x1, y0 + 0.03, y1 - 0.03, 0.0, 0.08, M["noir"])
    bm = bmesh.new()
    for y in ((y0 + y1) / 2 - 0.08, (y0 + y1) / 2 + 0.08):
        boite(bm, V((x0 - 0.01, y, h - 0.25)), (0.02, 0.02, 0.1))
    objet("SET_Buffet_Poignees", bm, [M["M_Laiton_Vieux"]], sans_collision=1)
    # Dessus : une pile d'assiettes et un pot (décor).
    bm = bmesh.new()
    cylindre(bm, V((x0 + 0.22, y0 + 0.3, h + 0.05)), 0.12, 0.12, 0.1, seg=18)
    objet("SET_Assiettes", bm, [M["blanc"]], lisse=True)


def suspension(M):
    """La suspension au-dessus de la table : un abat-jour évasé, au bout de
    son fil. Elle éclaire le centre, les bords restent en pénombre."""
    s = SUSPENSION
    bm = bmesh.new()
    cylindre(bm, V((s.x, s.y, (s.z + 0.12 + HAUTEUR) / 2)), 0.006, 0.006, HAUTEUR - s.z - 0.12, seg=6)
    objet("SET_Suspension_Fil", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    cylindre(bm, s + V((0, 0, 0.04)), 0.24, 0.06, 0.16, seg=28, caps=False)
    objet("SET_Suspension_Abat_Jour", bm, [M["abat_jour"]], sans_collision=1)
    bm = bmesh.new()
    ellipsoide(bm, s, (0.045, 0.045, 0.05), seg=12, anneaux=6)
    objet("SET_Suspension_Ampoule", bm, [M["ampoule_susp"]], sans_collision=1, sans_ombre=1)
    # Une ampoule nue sous l'abat-jour : tout ce qui est plus bas que le bord
    # de l'abat-jour la voit (le sol, le plan de travail).
    _lumiere("LUM_Suspension", "POINT", s, None, (1.0, 0.78, 0.5), 0, 0,
             energie=14.0, portee=3.0, attenuation=1.0, brouillard=0.02)


def renvoi():
    """La lumière que la pièce se renvoie (comme dans la chambre) : la
    suspension éclaire le sol et les murs, qui renvoient vers le plafond, qui
    renvoie vers le bas. Faible, d'en haut, sans source nette : la pénombre
    partout à découvert, le noir total seulement sous les meubles."""
    lum = bpy.data.lights.new("LUM_Renvoi_Piece", "SUN")
    lum.color = (1.0, 0.85, 0.65)
    lum.energy = 0.05
    o = bpy.data.objects.new("LUM_Renvoi_Piece", lum)
    o.rotation_euler = V((0.05, -0.08, -1.0)).to_track_quat("-Z", "Z").to_euler()
    o["lumiere"] = 1
    o["energie"] = 0.05
    o["brouillard"] = 0.0
    bpy.data.collections["LUM"].objects.link(o)


def objets_du_plan(M):
    """Ce qui est posé sur le plan, entre l'évier et la plaque, côté pièce :
    la suspension projette leurs ombres vers la crédence, une suite d'abris
    séparés de petits passages éclairés. Sur la plaque, le faitout cache le
    feu arrière de la suspension (la goutte y attend, sous la hotte)."""
    h = PLAN[4]
    cube("SET_Boite_Pain", 2.85, 3.13, 3.44, 3.68, h, h + 0.2, M["M_Bois_Meuble"])
    bm = bmesh.new()
    for x, hb in ((3.36, 0.18), (3.5, 0.14)):
        cylindre(bm, V((x, 3.5, h + hb / 2)), 0.05, 0.05, hb, seg=14)
    objet("SET_Bocaux", bm, [M["M_Vitre_Nuit"]], lisse=True)
    bm = bmesh.new()
    for x in (3.36, 3.5):
        cylindre(bm, V((x, 3.5, h + (0.18 if x < 3.4 else 0.14) + 0.01)), 0.052, 0.052, 0.02, seg=14)
    objet("SET_Bocaux_Couvercles", bm, [M["M_Bois_Meuble"]], lisse=True, sans_collision=1)
    # Planche à découper debout, appuyée sur un support.
    cube("SET_Planche", 3.58, 3.74, 3.44, 3.46, h, h + 0.3, M["M_Bois_Meuble"])
    # Le faitout, sur le feu avant ; la goutte attend sur le feu arrière.
    bm = bmesh.new()
    cylindre(bm, V((4.02, 3.55, h + 0.11)), 0.13, 0.13, 0.2, seg=20)
    objet("SET_Faitout", bm, [M["inox"]], lisse=True)


def coin_du_chat(M):
    """Le panier du chat, vide, près de l'arche : il dort ailleurs cette nuit."""
    p = V((0.35, 2.2, 0.0))
    bm = bmesh.new()
    tore(bm, p + V((0, 0, 0.05)), 0.2, 0.05, V((0, 0, 1)), seg=24, seg2=8)
    cylindre(bm, p + V((0, 0, 0.012)), 0.21, 0.21, 0.024, seg=24)
    objet("SET_Panier_Chat", bm, [M["osier"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    ellipsoide(bm, p + V((0, 0, 0.035)), (0.17, 0.17, 0.025), seg=20, anneaux=8)
    objet("SET_Panier_Coussin", bm, [M["coussin"]], sans_collision=1, lisse=True)


def vaisselle(M):
    """La vaisselle et les petits objets, hors des chemins : l'égouttoir à
    gauche de l'évier (le chemin du plan part à droite), une coupe de fruits
    sur la table, la gamelle du chat contre le mur gauche, hors du cône du
    frigo. Tous ont leur collision : leurs ombres comptent."""
    h = PLAN[4]
    # L'égouttoir : un plateau, des tiges, deux assiettes debout, deux tasses.
    x0, x1, y0, y1 = 1.5, 2.0, 3.5, 3.82
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h + 0.01)), (x1 - x0, y1 - y0, 0.02))
    for x in (x0 + 0.03, x1 - 0.03):
        for y in (y0 + 0.03, y1 - 0.03):
            boite(bm, V((x, y, h + 0.09)), (0.008, 0.008, 0.16))
    boite(bm, V(((x0 + x1) / 2, y0 + 0.03, h + 0.17)), (x1 - x0, 0.008, 0.008))
    boite(bm, V(((x0 + x1) / 2, y1 - 0.03, h + 0.17)), (x1 - x0, 0.008, 0.008))
    objet("SET_Egouttoir", bm, [M["inox"]])
    bm = bmesh.new()
    for x in (x0 + 0.12, x0 + 0.2):
        cylindre(bm, V((x, (y0 + y1) / 2, h + 0.13)), 0.11, 0.11, 0.012, rot=orienter(V((1, 0, 0))), seg=24)
    objet("SET_Egouttoir_Assiettes", bm, [M["blanc"]], lisse=True)
    bm = bmesh.new()
    for (x, y) in ((x1 - 0.12, y0 + 0.1), (x1 - 0.1, y1 - 0.1)):
        cylindre(bm, V((x, y, h + 0.07)), 0.04, 0.035, 0.09, seg=14)
    objet("SET_Egouttoir_Tasses", bm, [M["faience"]], lisse=True)
    # Une coupe de fruits sur la table, côté chaise.
    t = TABLE
    c = V((t[0] + 0.3, (t[2] + t[3]) / 2 + 0.1, t[4]))
    bm = bmesh.new()
    cylindre(bm, c + V((0, 0, 0.035)), 0.13, 0.07, 0.07, seg=20, caps=False)
    objet("SET_Coupe", bm, [M["faience"]], lisse=True)
    bm = bmesh.new()
    for (dx, dy, r, mi) in ((0.0, 0.0, 0.045, 0), (0.06, 0.03, 0.04, 1), (-0.05, 0.04, 0.042, 0),
                            (0.02, -0.06, 0.038, 1)):
        ellipsoide(bm, c + V((dx, dy, 0.07)), (r, r, r * 0.95), seg=12, anneaux=6, mi=mi)
    objet("SET_Fruits", bm, [M["M_Jouet_Rouge"], M["M_Jouet_Moutarde"]], lisse=True)
    # La gamelle du chat, près de son panier.
    bm = bmesh.new()
    cylindre(bm, V((0.25, 1.65, 0.025)), 0.08, 0.06, 0.05, seg=18)
    objet("SET_Gamelle", bm, [M["M_Livre_Bleu"]], lisse=True)


def decor_mural(M):
    """Ce qui habille les murs et le haut des meubles, loin des chemins
    d'ombre. Ce qui fait une ombre garde sa collision (le capteur voit les
    mêmes ombres que l'écran) ; ce qui est plaqué ou très fin n'en a pas."""
    L, P = LARGEUR, PROFONDEUR
    x_mur = V((1, 0, 0))
    # L'horloge, au-dessus du buffet.
    c = V((L - 0.025, (BUFFET[2] + BUFFET[3]) / 2, 1.78))
    bm = bmesh.new()
    cylindre(bm, c, 0.16, 0.16, 0.05, rot=orienter(x_mur), seg=32)
    objet("SET_Horloge_Cadre", bm, [M["M_Cadre"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, c - V((0.026, 0, 0)), 0.14, 0.14, 0.004, rot=orienter(x_mur), seg=32)
    objet("SET_Horloge_Cadran", bm, [M["M_Papier"]], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for angle, longueur in ((math.radians(-40), 0.08), (math.radians(65), 0.11)):   # 10 h 10, ou presque
        d = V((0, math.sin(angle), math.cos(angle)))
        boite(bm, c - V((0.03, 0, 0)) + d * longueur / 2, (0.004, 0.008, longueur),
              rot=Matrix.Rotation(-angle, 4, "X"))
    for i in range(12):                                                            # les repères des heures
        a = i * math.pi / 6
        boite(bm, c - V((0.029, 0, 0)) + V((0, math.sin(a), math.cos(a))) * 0.12, (0.003, 0.01, 0.01))
    objet("SET_Horloge_Aiguilles", bm, [M["noir"]], sans_collision=1, sans_ombre=1)
    # Le calendrier des postes, entre le buffet et le plan : une image, une grille.
    y0, y1, z0, z1 = 2.3, 2.62, 1.05, 1.5
    cube("SET_Calendrier", L - 0.006, L, y0, y1, z0, z1, M["M_Papier"], sans_collision=1, sans_ombre=1)
    cube("SET_Calendrier_Image", L - 0.008, L - 0.006, y0 + 0.03, y1 - 0.03, z1 - 0.2, z1 - 0.03,
         M["M_Jouet_Sauge"], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    for i in range(1, 7):
        boite(bm, V((L - 0.008, y0 + 0.03 + i * (y1 - y0 - 0.06) / 7, z0 + 0.12)), (0.002, 0.003, 0.17))
    for j in range(6):
        boite(bm, V((L - 0.008, (y0 + y1) / 2, z0 + 0.035 + j * 0.034)), (0.002, y1 - y0 - 0.06, 0.003))
    objet("SET_Calendrier_Grille", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)
    # Un torchon sur la barre du four : il pend devant la façade.
    p0, p1 = PLAQUE
    cube("SET_Torchon", p0 + 0.12, p1 - 0.2, PLAN[2] - 0.035, PLAN[2] - 0.02, 0.38, 0.74, M["torchon"])
    cube("SET_Four_Barre", p0 + 0.04, p1 - 0.04, PLAN[2] - 0.04, PLAN[2] - 0.025, 0.735, 0.755, M["inox"],
         sans_collision=1)
    # Des magnets sur la porte du frigo, autour du dessin.
    x0, x1, fy0, fy1, _ = FRIGO
    rot = Matrix.Rotation(math.radians(OUVERTURE_FRIGO), 4, "Z")
    charniere = V((x1, fy1, 0.0))
    bm = bmesh.new()
    for (dy, z, mi) in ((-0.18, 1.6, 0), (-0.42, 1.62, 1), (-0.25, 1.05, 2), (-0.5, 0.9, 0)):
        boite(bm, charniere + rot @ V((0.068, dy, z)), (0.01, 0.035, 0.035), rot=rot, mi=mi)
    objet("OBJ_Frigo_Magnets", bm, [M["M_Jouet_Rouge"], M["M_Jouet_Moutarde"], M["M_Livre_Bleu"]],
          collection="OBJ", sans_collision=1, sans_ombre=1)
    # Sur les placards hauts : des bocaux, une boîte, un panier.
    haut = PLACARDS_Z[1]
    bm = bmesh.new()
    for (x, r, h) in ((0.35, 0.07, 0.24), (0.55, 0.06, 0.18), (1.25, 0.08, 0.2)):
        cylindre(bm, V((x, 3.85, haut + h / 2)), r, r, h, seg=16)
    objet("SET_Placards_Bocaux", bm, [M["faience"]], lisse=True)
    cube("SET_Placards_Boite", 0.8, 1.05, 3.72, 3.95, haut, haut + 0.16, M["M_Jouet_Moutarde"])
    bm = bmesh.new()
    ellipsoide(bm, V((3.35, 3.83, haut + 0.07)), (0.16, 0.12, 0.08), seg=14, anneaux=6)
    objet("SET_Placards_Panier", bm, [M["osier"]], lisse=True)
    # Le câble du perron : de la fenêtre, le long du haut des murs, jusqu'à la
    # porte de la cave (le tableau électrique est en bas).
    r, zc = 0.006, HAUTEUR - 0.04
    yc = (PORTE_CAVE[0] + PORTE_CAVE[1]) / 2
    trajet = [V((FENETRE[1] + 0.12, P - 0.015, FENETRE[3] + 0.05)), V((FENETRE[1] + 0.12, P - 0.015, zc)),
              V((L - 0.015, P - 0.015, zc)), V((L - 0.015, yc, zc)), V((L - 0.015, yc, 2.12))]
    bm = bmesh.new()
    for a, b in zip(trajet, trajet[1:]):
        d = b - a
        cylindre(bm, (a + b) / 2, r, r, d.length, rot=orienter(d), seg=6)
        n = int(d.length / 0.35)
        for k in range(1, n + 1):                                   # les cavaliers
            boite(bm, a + d * (k / (n + 1)), (0.016, 0.016, 0.016))
    boite(bm, trajet[0] + V((0, -0.01, -0.03)), (0.06, 0.03, 0.06))   # la boîte de dérivation
    objet("SET_Cable_Perron", bm, [M["M_Cable"]], sans_collision=1, sans_ombre=1)


def eclair():
    """Les éclairs, par la fenêtre (pilotés par le script)."""
    x0, x1, z0, z1 = FENETRE
    _lumiere("LUM_Eclair", "SPOT", ((x0 + x1) / 2, PROFONDEUR + 0.3, 2.2), (0.0, -1.0, -0.55),
             (0.75, 0.82, 1.0), 95, 0.5, energie=14.0, portee=7.0, attenuation=0.5, brouillard=0.6)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    # Sur la bonde, au fond du bac, sous le bec : l'ombre arrive par le
    # robinet et tombe là (scripts/pieces/cuisine.gd).
    empty("Entree_Evier", ((EVIER[0] + EVIER[1]) / 2, (EVIER[2] + EVIER[3]) / 2, PLAN[4] - EVIER[4] + 0.01))
    empty("Entree_Arche", (0.25, sum(ARCHE[:2]) / 2, 0.0))
    # Le bout du bec du robinet : d'où coule l'eau (cuisine.gd).
    empty("Bec_Robinet", ((EVIER[0] + EVIER[1]) / 2, (EVIER[2] + EVIER[3]) / 2, PLAN[4] + 0.27))
    # Par l'arche : vers le salon.
    a, b, _h = ARCHE
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((-0.4, (a + b) / 2, 0.0))
                          @ Matrix.Diagonal((0.3, (b - a) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Salon", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/salon.tscn", entree="Entree_Cuisine")
    empty("Charniere_Frigo", (FRIGO[1], FRIGO[3], 0.0))
    empty("Morceau_Hotte", (4.12, 3.86, PLAN[4]))
    empty("Tabouret", TABOURET)
    # Sous la porte de la cave : vers la cave (flaque seulement) ; au retour de
    # la cave, on arrive juste devant la porte, à l'ombre du buffet.
    a, b = PORTE_CAVE
    empty("Entree_Cave", (LARGEUR - 0.2, (a + b) / 2, 0.0))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((LARGEUR + 0.3, (a + b) / 2, 0.0))
                          @ Matrix.Diagonal((0.4, (b - a) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Cave", bm, [mat("M_Zone_Sortie", (0.2, 0.9, 0.3))], collection="ZONE",
          scene_suivante="res://scenes/levels/cave.tscn", entree="Entree_Cuisine", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    arche(M)
    porte_cave(M)
    fenetre(M)
    frigo(M)
    plan_de_travail(M)
    table(M)
    tabouret(M)
    buffet(M)
    suspension(M)
    renvoi()
    objets_du_plan(M)
    coin_du_chat(M)
    vaisselle(M)
    decor_mural(M)
    eclair()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[cuisine] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
