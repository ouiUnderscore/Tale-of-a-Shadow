"""Construit « Le salon » dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (outils de couloir.py), construit le salon et enregistre
Shadow_Salon.blend. Ensuite : export_piece.py (PIECE=salon).

Conception : docs/maison_tutoriel.md (« Salon : le ventilateur et la télé »).
Le salon est une pièce à part, dans son propre repère : x = 0 à LARGEUR (mur
gauche, la porte du hall → mur droit, l'arche de la cuisine), y = 0 (côté
caméra, mur fantôme) à PROFONDEUR (mur du fond, la baie sur le jardin), sol
à z = 0. Le plafond ne fait que de l'ombre : la caméra voit d'au-dessus.

    mur du fond :   bibliothèque        BAIE (la tempête dans les arbres)
    ┌──────────────────────────────────────────────────────────┐
    │▒▒▒ ▓▓▓▓▓▓▓▓▓▓                                             │
    │▒▒▒                                           FAUTEUIL  ARCHE
    │▒▒▒        ┌──┐                                         (cuisine)
    PORTE  VENTI│CA│                                MEUBLE    │
    HALL  +LUSTRE│NA│ tapis                          TÉLÉ      │
    │▒▒▒        │PÉ│                                 ◄──      │
    │▒▒▒        └──┘                                          │
    └──────────────────────────────────────────────────────────┘
      ▒ placards                côté caméra (mur fantôme)

Ce qu'on y joue (scripts/pieces/salon.gd) : on arrive par l'arche, depuis la
cuisine éteinte (le fusible est sur le salon). Le lustre est juste au-dessus
des pales du ventilateur : leurs ombres, une dizaine de fois plus grandes,
balaient la pièce, sauf autour du lustre (sous les pieds des pales), où le
sol est toujours éclairé : la porte du hall, au fond d'un renfoncement entre
deux placards, y est. La télé éclaire au ras du sol : l'ombre du canapé, dossier
vers la porte du hall, part vers elle. Sous le canapé, le noir total. Avec
la neige seulement, la télé domine le lustre sous le canapé, et « s'étirer »
suit cette ombre jusqu'au renfoncement.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_SALON_PY", "")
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
SORTIE = os.path.join(_c["BLEND"], "Shadow_Salon.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
LARGEUR, PROFONDEUR, HAUTEUR = 7.0, 5.0, 2.6
EP = 0.1                                   # épaisseur des murs
YC = 2.1                                   # axe télé — canapé — porte du hall
PORTE_HALL = (YC - 0.4, YC + 0.4, 2.05)    # y0, y1, hauteur (mur gauche)
ARCHE = (3.6, 4.6, 2.15)                   # y0, y1, hauteur (mur droit, vers la cuisine)
BAIE = (3.6, 5.8, 0.45, 2.25)              # x0, x1, z0, z1 (mur du fond)
# Le canapé : x0 (dos, côté porte), x1 (devant, côté télé), y0, y1.
CANAPE = (2.35, 3.3, YC - 1.05, YC + 1.05)
ASSISE, DOSSIER, ACCOUDOIR = 0.45, 0.9, 0.62
JOUR_CANAPE = 0.08                         # sous le canapé (la flaque s'y glisse)
MEUBLE_TV = (6.5, 6.98, YC - 0.85, YC + 0.85, 0.5)   # x0, x1, y0, y1, hauteur
ECRAN = (YC - 0.6, YC + 0.6, 0.58, 1.26)   # y0, y1, z0, z1 (face vers -x)
FAUTEUIL = (5.7, 6.4, 3.2, 3.85)           # x0, x1, y0, y1 (près de l'arche)
BIBLIO = (0.75, 2.95, PROFONDEUR - 0.38, 2.0)   # x0, x1, y0, hauteur
# Les placards encastrés du mur gauche, de part et d'autre de la porte du hall :
# la porte est au fond d'un renfoncement de leur profondeur.
PLACARD = 0.45
# Le ventilateur de plafond : son axe ; le lustre est entre le moteur et les
# pales, juste au-dessus d'elles (ombres ~11 fois plus grandes au sol).
VENTILO = V((1.25, YC, 0.0))
Z_MOTEUR = (HAUTEUR - 0.3, HAUTEUR - 0.14)
Z_LUSTRE = 2.2
Z_PALES = 2.0
PALES, PALE_R0, PALE_R1, PALE_LARGEUR = 5, 0.24, 0.72, 0.15


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Mur_Salon" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Mur_Salon"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Mur_Salon_diff", (1.02, 0.95, 0.8))
    M["mur"] = bpy.data.materials["M_Mur_Salon"]
    M["velours"] = mat_texture("M_Velours_Canape", "velour_velvet")
    tex = next(n for n in M["velours"].node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
    tex.image = image_teintee(tex.image, "M_Velours_Canape_diff", (0.62, 0.42, 0.4))
    M["plaid"] = mat_texture("M_Plaid", "wool_boucle")
    M["tapis"] = mat_image("M_Tapis_Salon", "tapis_salon", 0.95)
    M["vue_baie"] = vitre_peinte("M_Vue_Baie", "vue_baie", 0.6)
    M["rideau"] = mat("M_Rideau_Salon", (0.16, 0.2, 0.15), 0.95)
    M["tableau"] = mat_image("M_Tableau_Phare", "tableau_phare", 0.6)
    M["tissu_fauteuil"] = mat("M_Tissu_Fauteuil", (0.42, 0.36, 0.22), 0.9)
    M["noir"] = mat("M_Verre_Noir", (0.02, 0.02, 0.025), 0.1)
    M["plastique_noir"] = mat("M_Plastique_Noir", (0.03, 0.03, 0.035), 0.5)
    M["metal"] = mat("M_Metal_Peint", (0.55, 0.56, 0.55), 0.5, 0.3)
    M["laiton"] = M["M_Laiton_Vieux"]
    M["pales"] = mat("M_Pales_Ventilateur", (0.36, 0.24, 0.14), 0.6)
    M["globe"] = _emissif("M_Globe_Lustre", (1.0, 0.86, 0.62), 5.0)
    M["ecran"] = _emissif("M_Ecran_Tele", (0.35, 0.45, 0.85), 1.2)
    M["livres"] = [mat(f"M_Livres_{i}", c, 0.8) for i, c in
                   enumerate([(0.35, 0.12, 0.1), (0.12, 0.2, 0.32), (0.5, 0.42, 0.25), (0.15, 0.25, 0.15)])]
    TUILES.update({"M_Mur_Salon": 2.0, "M_Velours_Canape": 0.3, "M_Plaid": 0.35})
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


def coussin(bm, centre, taille, arrondi, rot=None):
    """Un pavé aux arêtes arrondies (coussin, plaid)."""
    m = Matrix.Translation(centre) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*taille, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    aretes = list({e for v in r["verts"] for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=aretes, offset=min(arrondi, min(taille) * 0.45), segments=3,
                    affect="EDGES", profile=0.5)


def autour(o, pivot):
    """Met l'origine de l'objet sur `pivot` (le ventilateur tourne autour)."""
    o.data.transform(Matrix.Translation(-pivot))
    o.location = pivot


# --- Gros œuvre ---------------------------------------------------------------

def gros_oeuvre(M):
    L, P, H = LARGEUR, PROFONDEUR, HAUTEUR
    # Le sol passe sous la porte du hall et sous l'arche.
    cube("SET_Sol", -EP, L + EP, -EP, P, -0.05, 0.0, M["M_Sol_Parquet"])
    a, b, h = PORTE_HALL
    mur_perce("SET_Mur_Gauche", ("x", -EP, 0.0), -EP, P + EP, -0.05, H, [(a, b, -0.05, h)], M["mur"])
    a, b, h = ARCHE
    mur_perce("SET_Mur_Droit", ("x", L, L + EP), -EP, P + EP, -0.05, H, [(a, b, -0.05, h)], M["mur"])
    x0, x1, z0, z1 = BAIE
    mur_perce("SET_Mur_Fond", ("y", P, P + EP), -EP, L + EP, -0.05, H, [(x0, x1, z0, z1)], M["mur"])
    # Côté caméra et plafond : ils ne font que de l'ombre.
    cube("SET_Mur_Camera_Fantome", -EP, L + EP, -EP, 0.0, -0.05, H, M["mur"], fantome=1)
    cube("SET_Plafond", -EP, L + EP, -EP, P + EP, H, H + 0.1, M["mur"], fantome=1)
    # Les plinthes (décor).
    bm = bmesh.new()
    for (xa, xb, ya, yb) in [(PLACARD, L, P - 0.015, P), (L - 0.015, L, 0.0, ARCHE[0]),
                             (L - 0.015, L, ARCHE[1], P)]:
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, 0.04)), (xb - xa, yb - ya, 0.08))
    objet("SET_Plinthes", bm, [M["M_Plinthe"]], sans_collision=1)


def porte_hall(M):
    """La porte du hall, dans le mur gauche, avec un jour dessous (la flaque
    s'y glisse) ; derrière, un peu du sol du hall, dans le noir."""
    a, b, h = PORTE_HALL
    cube("OBJ_Porte_Hall", -0.07, -0.03, a, b, 0.012, h, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.06, a, 0.0, h + 0.06), (b, b + 0.06, 0.0, h + 0.06),
                             (a - 0.06, b + 0.06, h, h + 0.06)]:
        boite(bm, V((0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Porte_Hall_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.0, b - 0.08, 1.0)), 0.018, 0.018, 0.08, rot=orienter(V((1, 0, 0))), seg=12)
    objet("OBJ_Porte_Hall_Poignee", bm, [M["laiton"]], collection="OBJ", sans_collision=1)
    cube("SET_Hall_Sol", -0.9, -EP, a - 0.1, b + 0.1, -0.05, 0.0, M["M_Plinthe"])


def placards(M):
    """Deux placards encastrés, du sol au plafond, contre le mur gauche, de part
    et d'autre de la porte du hall : la porte est au fond d'un renfoncement.
    Les portes des placards sont fermées (décor) ; leurs faces, plus hautes
    que le lustre, ne font pas d'ombre devant elles."""
    a, b, _h = PORTE_HALL
    P, H = PROFONDEUR, HAUTEUR
    cube("SET_Placards_Bas", 0.0, PLACARD, -EP, a - 0.06, -0.05, H, M["M_Bois_Meuble"])
    cube("SET_Placards_Haut", 0.0, PLACARD, b + 0.06, P, -0.05, H, M["M_Bois_Meuble"])
    # Les portes des placards : des rainures et des boutons, sur la face.
    bm = bmesh.new()
    for (ya, yb) in [(0.0, a - 0.06), (b + 0.06, P)]:
        n = max(1, round((yb - ya) / 0.6))
        for k in range(n + 1):
            y = ya + (yb - ya) * k / n
            boite(bm, V((PLACARD + 0.004, y, H / 2)), (0.01, 0.012, H - 0.1))
        for k in range(n):
            y = ya + (yb - ya) * (k + 0.5) / n
            boite(bm, V((PLACARD + 0.004, (ya + yb) / 2, 0.1)), (0.01, yb - ya, 0.012))
            boite(bm, V((PLACARD + 0.004, (ya + yb) / 2, H - 0.06)), (0.01, yb - ya, 0.012))
            cylindre(bm, V((PLACARD + 0.02, y + 0.2, 1.05)), 0.012, 0.012, 0.03,
                     rot=orienter(V((1, 0, 0))), seg=10)
    objet("SET_Placards_Portes", bm, [M["M_Plinthe"]], sans_collision=1)
    # Les plinthes des joues du renfoncement.
    bm = bmesh.new()
    boite(bm, V((PLACARD / 2, a - 0.06 + 0.0075, 0.04)), (PLACARD, 0.015, 0.08))
    boite(bm, V((PLACARD / 2, b + 0.06 - 0.0075, 0.04)), (PLACARD, 0.015, 0.08))
    objet("SET_Renfoncement_Plinthes", bm, [M["M_Plinthe"]], sans_collision=1)


def arche(M):
    """L'arche vers la cuisine : un chambranle, et un peu de la cuisine
    derrière (le carrelage, un mur), dans le noir."""
    a, b, h = ARCHE
    L = LARGEUR
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.05, a, 0.0, h + 0.05), (b, b + 0.05, 0.0, h + 0.05),
                             (a - 0.05, b + 0.05, h, h + 0.05)]:
        boite(bm, V((L - 0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Arche_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    cube("SET_Cuisine_Sol", L + EP, L + 1.4, a - 0.6, b + 0.6, -0.05, 0.0, M["M_Plinthe"])
    cube("SET_Cuisine_Mur", L + 1.4, L + 1.5, a - 0.6, b + 0.6, -0.05, HAUTEUR, M["mur"])
    for y in (a - 0.6, b + 0.6):
        cube(f"SET_Cuisine_Joue_{int(y * 100)}", L + EP, L + 1.5, y - EP / 2, y + EP / 2, -0.05, HAUTEUR, M["mur"])
    cube("SET_Cuisine_Plafond", L + EP, L + 1.5, a - 0.65, b + 0.65, HAUTEUR, HAUTEUR + 0.1, M["mur"], fantome=1)


def baie(M):
    """La baie du mur du fond, sur le jardin : des montants, et derrière la
    vitre la nuit d'orage, les arbres couchés par le vent
    (tools/textures/vue_baie.py ; une image qui brille n'éclaire rien). De
    chaque côté, un rideau tiré sur sa tringle."""
    x0, x1, z0, z1 = BAIE
    P = PROFONDEUR
    vitre = cube("SET_Baie_Vitre", x0, x1, P + 0.04, P + 0.05, z0, z1, M["vue_baie"],
                 sans_ombre=1, sans_collision=1, non_adherent=1)
    couche = vitre.data.uv_layers.active.data
    for lp in vitre.data.loops:
        q = vitre.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((q.x - x0) / (x1 - x0), (q.z - z0) / (z1 - z0))
    # Les rideaux : un voile plissé de chaque côté, du haut de la baie au sol.
    for (a, b) in [(x0 - 0.5, x0 + 0.06), (x1 - 0.06, x1 + 0.5)]:
        bm = bmesh.new()
        n, haut = 48, z1 + 0.15
        rangs = []
        for z in (0.03, haut):
            rangs.append([bm.verts.new((a + (b - a) * i / n, P - 0.09 + 0.03 * math.sin(i * math.pi / 6), z))
                          for i in range(n + 1)])
        for i in range(n):
            bm.faces.new([rangs[0][i], rangs[0][i + 1], rangs[1][i + 1], rangs[1][i]])
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.01)
        objet(f"SET_Rideau_{int(a * 100)}", bm, [M["rideau"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V(((x0 + x1) / 2, P - 0.09, z1 + 0.2)), 0.012, 0.012, x1 - x0 + 1.15,
             rot=orienter(V((1, 0, 0))), seg=10)
    for x in (x0 - 0.55, x1 + 0.55):
        ellipsoide(bm, V((x, P - 0.09, z1 + 0.2)), (0.025, 0.025, 0.025), seg=10, anneaux=6)
        boite(bm, V((x, P - 0.045, z1 + 0.2)), (0.02, 0.09, 0.02))
    objet("SET_Tringle", bm, [M["laiton"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    for x in (x0 + 0.03, (x0 + x1) / 2, x1 - 0.03):
        boite(bm, V((x, P + 0.05, (z0 + z1) / 2)), (0.06, 0.08, z1 - z0))
    for z in (z0 + 0.03, z1 - 0.03, z0 + (z1 - z0) * 0.72):
        boite(bm, V(((x0 + x1) / 2, P + 0.05, z)), (x1 - x0, 0.08, 0.06))
    objet("SET_Baie_Montants", bm, [M["M_Cadre"]], non_adherent=1)
    cube("SET_Baie_Appui", x0 - 0.05, x1 + 0.05, P - 0.06, P + 0.02, z0 - 0.04, z0, M["M_Plinthe"])


# --- Mobilier -----------------------------------------------------------------

def canape(M):
    """Le canapé, dos à la porte du hall, face à la télé. Dessous, un jour où
    la flaque se glisse, par l'arrière ou les côtés ; devant, une jupe de
    tissu jusqu'au sol : la lumière de la télé, rasante, n'y entre pas."""
    x0, x1, y0, y1 = CANAPE
    j = JOUR_CANAPE
    bm = bmesh.new()
    # Le socle de l'assise, au-dessus du jour.
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, (j + ASSISE - 0.1) / 2)), (x1 - x0, y1 - y0, ASSISE - 0.1 - j))
    # Le dossier et les accoudoirs.
    boite(bm, V((x0 + 0.11, (y0 + y1) / 2, (j + DOSSIER) / 2)), (0.22, y1 - y0, DOSSIER - j))
    for ya in (y0, y1 - 0.18):
        boite(bm, V(((x0 + x1) / 2, ya + 0.09, (j + ACCOUDOIR) / 2)), (x1 - x0, 0.18, ACCOUDOIR - j))
    objet("SET_Canape", bm, [M["velours"]])
    # Les coussins, arrondis : trois d'assise, trois de dossier, deux petits
    # dans les coins (au-dessus de l'assise : ils ne changent rien dessous).
    bm = bmesh.new()
    for k in range(3):
        ya = y0 + 0.18 + (y1 - y0 - 0.36) * k / 3
        yb = y0 + 0.18 + (y1 - y0 - 0.36) * (k + 1) / 3
        coussin(bm, V(((x0 + 0.22 + x1) / 2, (ya + yb) / 2, ASSISE - 0.05)), (x1 - x0 - 0.22, yb - ya - 0.004, 0.11), 0.035)
        coussin(bm, V((x0 + 0.3, (ya + yb) / 2, ASSISE + 0.2)), (0.16, yb - ya - 0.004, 0.42), 0.05,
                rot=Matrix.Rotation(math.radians(-12), 4, "Y"))
    for (y, a) in [(y0 + 0.32, 20), (y1 - 0.32, -20)]:
        coussin(bm, V((x0 + 0.45, y, ASSISE + 0.18)), (0.12, 0.38, 0.36), 0.06,
                rot=Matrix.Rotation(math.radians(a), 4, "X") @ Matrix.Rotation(math.radians(-18), 4, "Y"))
    objet("SET_Canape_Coussins", bm, [M["velours"]], lisse=True, sans_collision=1)
    # Un plaid jeté sur l'accoudoir côté couloir, qui retombe sur l'assise.
    bm = bmesh.new()
    coussin(bm, V(((x0 + x1) / 2 + 0.05, y0 + 0.09, ACCOUDOIR + 0.015)), (0.62, 0.22, 0.03), 0.012)
    coussin(bm, V(((x0 + x1) / 2 + 0.05, y0 + 0.26, ASSISE + 0.02)), (0.6, 0.2, 0.025), 0.01,
            rot=Matrix.Rotation(math.radians(-25), 4, "X"))
    objet("SET_Plaid", bm, [M["plaid"]], lisse=True, sans_collision=1)
    # La jupe, devant : du bas de l'assise jusqu'au sol.
    cube("SET_Canape_Jupe", x1 - 0.01, x1 + 0.005, y0 + 0.02, y1 - 0.02, 0.006, j + 0.02, M["velours"])
    # Les pieds (derrière et sur les côtés : la flaque passe entre eux).
    bm = bmesh.new()
    for x in (x0 + 0.05, x1 - 0.05):
        for y in (y0 + 0.05, y1 - 0.05):
            cylindre(bm, V((x, y, j / 2)), 0.02, 0.015, j, seg=10)
    objet("SET_Canape_Pieds", bm, [M["M_Bois_Meuble"]])
    # La télécommande, sur l'accoudoir côté arche.
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2 + 0.15, y1 - 0.09, ACCOUDOIR + 0.012)), (0.17, 0.05, 0.024))
    objet("OBJ_Telecommande", bm, [M["plastique_noir"]], collection="OBJ", sans_collision=1)


def tele(M):
    """Le meuble télé contre le mur droit, la télé posée dessus, l'écran vers
    le canapé. Sa lumière part presque du ras du sol."""
    x0, x1, y0, y1, h = MEUBLE_TV
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, (0.08 + h) / 2)), (x1 - x0, y1 - y0, h - 0.08))
    for x in (x0 + 0.04, x1 - 0.04):
        for y in (y0 + 0.04, y1 - 0.04):
            boite(bm, V((x, y, 0.04)), (0.04, 0.04, 0.08))
    objet("SET_Meuble_Tele", bm, [M["M_Bois_Meuble"]])
    a, b, z0, z1 = ECRAN
    xe = 6.72
    bm = bmesh.new()
    boite(bm, V((xe + 0.05, (a + b) / 2, (z0 + z1) / 2)), (0.1, b - a + 0.06, z1 - z0 + 0.06))
    boite(bm, V((xe + 0.05, (a + b) / 2, (h + z0) / 2)), (0.08, 0.3, z0 - h))
    boite(bm, V((xe + 0.05, (a + b) / 2, h + 0.01)), (0.22, 0.4, 0.02))
    objet("SET_Tele", bm, [M["plastique_noir"]])
    # L'écran : ses UV couvrent toute l'image de la chaîne, vue de face (de
    # la pièce, la droite de l'image est vers y = a). salon.gd y pose la chaîne.
    ecran = cube("OBJ_Ecran_Tele", xe - 0.006, xe, a, b, z0, z1, M["ecran"], collection="OBJ",
                 sans_ombre=1, sans_collision=1)
    couche = ecran.data.uv_layers.active.data
    for lp in ecran.data.loops:
        q = ecran.matrix_world @ ecran.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((b - q.y) / (b - a), (q.z - z0) / (z1 - z0))


def fauteuil(M):
    """Un fauteuil près de l'arche, tourné vers la télé."""
    x0, x1, y0, y1 = FAUTEUIL
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, 0.06 + 0.17)), (x1 - x0, y1 - y0, 0.34))
    boite(bm, V(((x0 + x1) / 2, y1 - 0.08, 0.06 + 0.42)), (x1 - x0, 0.16, 0.84))
    for x in (x0 + 0.06, x1 - 0.06):
        boite(bm, V((x, (y0 + y1) / 2, 0.06 + 0.29)), (0.12, y1 - y0, 0.58))
    objet("SET_Fauteuil", bm, [M["tissu_fauteuil"]])
    bm = bmesh.new()
    for x in (x0 + 0.05, x1 - 0.05):
        for y in (y0 + 0.05, y1 - 0.05):
            cylindre(bm, V((x, y, 0.03)), 0.02, 0.015, 0.06, seg=8)
    objet("SET_Fauteuil_Pieds", bm, [M["M_Bois_Meuble"]])


def tableau(M):
    """Un tableau au-dessus de la télé : un phare sous l'orage
    (tools/textures/tableau_phare.py)."""
    a, b, z0, z1 = YC - 0.38, YC + 0.38, 1.5, 2.06
    L = LARGEUR
    bm = bmesh.new()
    e = 0.045
    for (cy, cz, sy, sz) in [((a + b) / 2, z1 - e / 2, b - a, e), ((a + b) / 2, z0 + e / 2, b - a, e),
                             (a + e / 2, (z0 + z1) / 2, e, z1 - z0), (b - e / 2, (z0 + z1) / 2, e, z1 - z0)]:
        boite(bm, V((L - 0.02, cy, cz)), (0.035, sy, sz))
    objet("SET_Tableau_Cadre", bm, [M["M_Cadre"]], sans_collision=1)
    toile = cube("SET_Tableau_Toile", L - 0.012, L - 0.006, a + e, b - e, z0 + e, z1 - e, M["tableau"],
                 sans_collision=1)
    couche = toile.data.uv_layers.active.data
    for lp in toile.data.loops:
        q = toile.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((b - e - q.y) / (b - a - 2 * e), (q.z - z0 - e) / (z1 - z0 - 2 * e))


def bibliotheque(M):
    """La bibliothèque, contre le mur du fond, à gauche."""
    x0, x1, y0, h = BIBLIO
    P = PROFONDEUR
    bm = bmesh.new()
    for x in (x0 + 0.015, x1 - 0.015):
        boite(bm, V((x, (y0 + P) / 2, h / 2)), (0.03, P - y0, h))
    boite(bm, V(((x0 + x1) / 2, P - 0.01, h / 2)), (x1 - x0, 0.02, h))
    etageres = [0.05, 0.45, 0.85, 1.25, 1.65, h - 0.015]
    for z in etageres:
        boite(bm, V(((x0 + x1) / 2, (y0 + P) / 2, z)), (x1 - x0, P - y0, 0.03))
    objet("SET_Bibliotheque", bm, [M["M_Bois_Meuble"]])
    # Des rangées de livres, de hauteurs variées.
    groupes = [bmesh.new() for _ in M["livres"]]
    graine = 7
    for i, z in enumerate(etageres[:-1]):
        x = x0 + 0.05
        while x < x1 - 0.08:
            graine = (graine * 1103515245 + 12345) % 2 ** 31
            ep = 0.025 + (graine % 30) / 1000
            haut = 0.22 + (graine % 13) / 100
            if graine % 11 == 0:                     # un trou dans la rangée
                x += 0.12
                continue
            boite(groupes[graine % len(groupes)], V((x + ep / 2, (y0 + P) / 2 + 0.02, z + 0.015 + haut / 2)),
                  (ep - 0.002, P - y0 - 0.1, haut))
            x += ep
    for k, bm in enumerate(groupes):
        objet(f"SET_Livres_{k}", bm, [M["livres"][k]])


def tapis(M):
    """Le tapis, entre le canapé et la télé (plat : on marche dessus)."""
    # Un simple plan, sans tranche : la tranche de 8 mm d'un pavé scintillait
    # en pointillés au bord des ombres du lustre.
    x0, x1, y0, y1 = 3.5, 6.2, YC - 1.3, YC + 1.3
    bm = bmesh.new()
    sommets = [bm.verts.new((x, y, 0.004)) for (x, y) in [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]]
    bm.faces.new(sommets)
    o = objet("SET_Tapis", bm, [M["tapis"]], sans_ombre=1, sans_collision=1)
    couche = o.data.uv_layers.active.data
    for lp in o.data.loops:
        q = o.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((q.x - x0) / (x1 - x0), (q.y - y0) / (y1 - y0))


def ventilateur(M):
    """Le ventilateur de plafond : un moteur au bout d'une tige, cinq pales.
    Le lustre (une ampoule dans un globe) pend sous le moteur, juste
    au-dessus des pales : leurs ombres, une dizaine de fois plus grandes,
    balaient toute la pièce. Les pales et leurs bras tournent (salon.gd),
    autour de l'axe (origine de OBJ_Ventilateur)."""
    c = VENTILO
    H = HAUTEUR
    za, zb = Z_MOTEUR
    bm = bmesh.new()
    cylindre(bm, V((c.x, c.y, (zb + H) / 2)), 0.016, 0.016, H - zb, seg=10)        # la tige
    cylindre(bm, V((c.x, c.y, H - 0.02)), 0.07, 0.07, 0.04, seg=20)                # le cache
    cylindre(bm, V((c.x, c.y, (za + zb) / 2)), 0.12, 0.11, zb - za, seg=24)        # le moteur
    cylindre(bm, V((c.x, c.y, (Z_LUSTRE + 0.06 + za) / 2)), 0.008, 0.008, za - Z_LUSTRE - 0.06, seg=8)
    objet("SET_Ventilateur_Moteur", bm, [M["laiton"]], lisse=True)
    # Le globe du lustre : il ne fait pas d'ombre (la lumière est dedans).
    bm = bmesh.new()
    ellipsoide(bm, V((c.x, c.y, Z_LUSTRE)), (0.065, 0.065, 0.06), seg=16, anneaux=8)
    objet("OBJ_Globe_Lustre", bm, [M["globe"]], collection="OBJ", sans_ombre=1, sans_collision=1)
    # Les pales et leurs bras.
    bm = bmesh.new()
    for i in range(PALES):
        a = 2 * math.pi * i / PALES
        u, w = V((math.cos(a), math.sin(a), 0.0)), V((-math.sin(a), math.cos(a), 0.0))
        r = (PALE_R0 + PALE_R1) / 2
        rot = Matrix((u, w, V((0, 0, 1)))).transposed().to_4x4()
        boite(bm, V((c.x, c.y, Z_PALES)) + u * r, (PALE_R1 - PALE_R0, PALE_LARGEUR, 0.012), rot=rot)
        # Le bras : du dessous du moteur au pied de la pale.
        p, q = V((c.x, c.y, za)) + u * 0.08, V((c.x, c.y, Z_PALES + 0.01)) + u * (PALE_R0 + 0.06)
        d = q - p
        boite(bm, (p + q) / 2, (0.022, 0.012, d.length), rot=orienter(d, w))
    o = objet("OBJ_Ventilateur", bm, [M["pales"]], collection="OBJ")
    autour(o, V((c.x, c.y, Z_PALES)))


def lumieres():
    """Le lustre, juste au-dessus des pales (circuit du salon) ; la télé, au
    ras du sol (circuit du salon) ; la cuisine, par l'arche, quand elle a le
    courant. Le jeu les allume selon le fusible (salon.gd)."""
    _lumiere("LUM_Lustre", "POINT", V((VENTILO.x, VENTILO.y, Z_LUSTRE)), None, (1.0, 0.85, 0.62), 0, 0,
             energie=1.5, portee=9.0, attenuation=0.6, brouillard=0.2)
    a, b, _z0, _z1 = ECRAN
    _lumiere("LUM_Tele", "SPOT", V((6.62, (a + b) / 2, 0.9)), (-1.0, 0.0, -0.12), (0.5, 0.6, 1.0),
             140, 0.4, energie=0.6, portee=9.0, attenuation=0.5, brouillard=0.1)
    a, b, _h = ARCHE
    _lumiere("LUM_Cuisine_Arche", "SPOT", V((LARGEUR + 1.2, (a + b) / 2, 2.3)), (-1.0, -0.15, -0.6),
             (1.0, 0.85, 0.65), 80, 0.4, energie=10.0, portee=7.0, attenuation=1.0, brouillard=0.1)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    a, b, _h = ARCHE
    # Dans l'arche, à l'ombre du fauteuil.
    empty("Entree_Cuisine", (LARGEUR - 0.2, 4.0, 0.0))
    x0, x1, y0, y1 = CANAPE
    empty("Sous_Canape", ((x0 + x1) / 2, YC, 0.0))
    empty("Accoudoir", ((x0 + x1) / 2 + 0.15, y1 - 0.09, ACCOUDOIR))
    a, b, _h = PORTE_HALL
    empty("Entree_Hall", (0.2, YC, 0.0))
    zone = mat("M_Zone_Sortie", (0.2, 0.9, 0.3))
    # Sous la porte du hall (flaque seulement).
    bm = bmesh.new()
    # Elle déborde un peu dans le renfoncement : la flaque qui y arrive en
    # s'étirant (avec la neige) passe sous la porte d'elle-même.
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((-0.2, YC, 0.0)) @ Matrix.Diagonal((0.6, b - a + 0.1, 1, 1)))
    objet("ZONE_Sortie_Hall", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/hall.tscn", entree="Entree_Salon", flaque_seulement=1)
    # Par l'arche, vers la cuisine.
    a, b, _h = ARCHE
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((LARGEUR + 0.5, (a + b) / 2, 0.0))
                          @ Matrix.Diagonal((0.6, (b - a) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Cuisine", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/cuisine.tscn", entree="Entree_Arche")


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    porte_hall(M)
    placards(M)
    arche(M)
    baie(M)
    canape(M)
    tele(M)
    fauteuil(M)
    bibliotheque(M)
    tableau(M)
    tapis(M)
    ventilateur(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()   # textures dans le dépôt, chemins relatifs
    bpy.ops.wm.save_mainfile()
    print("[salon] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
