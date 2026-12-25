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
noir, de la porte à la brouette, qu'on tire jusqu'à ce que son ombre touche
le portique ; au projecteur, on s'étire le long du portique ; dans le noir, à
la niche ; au projecteur, la main roule le chariot dans l'alignement du
portillon, et l'on s'étire dans son ombre jusque dessous.

Les lumières (scripts/pieces/jardin.gd les pilote) :
- le projecteur à détecteur, sur la façade, en hauteur et en biais : solaire,
  il ne dépend d'aucun circuit ; une branche agitée par le vent le déclenche
  par rafales. Il étire les ombres vers le portillon ;
- les éclairs restent dans le ciel ;
- la lampe du perron est éteinte (fusible sur le salon) : un simple décor.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
"""
import math
import os
import random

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
# Matériaux à textures (Poly Haven) : outils de cave.py.
_k = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "cave.py")}
exec(open(_k["__file__"], encoding="utf-8").read(), _k)
mat_texture = _k["mat_texture"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Jardin.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
LARGEUR = 11.0
Y_CLOTURE = 12.0
EP = 0.25                                  # épaisseur de la façade
HAUTEUR_FACADE = 5.6
PORTE = (5.6, 6.5, 2.1)                    # x0, x1, hauteur : la porte d'entrée (celle du hall)
JOUR_PORTE = 0.062                         # sous la porte d'entrée (celle du hall)
JOUR_PORTILLON = 0.015                     # sous le portillon fermé : trop fin pour la flaque (7 cm), pas étirée (8 mm)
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
TUBE_PORTIQUE = 0.016                      # rayon des tubes : leur ombre doit rester plus fine que la flaque
BROUETTE = V((7.2, 2.59, 0.0))              # le premier abri ; tirée de 55 cm vers le portique, un de ses pieds est dans son ombre
NAIN = V((8.8, 8.0, 0.0))
NICHE = V((4.8, 8.11, 0.0))                # la niche du chien, dans l'axe du portillon : son ombre s'arrête 1,5 m avant ; ouverte vers la maison
CHARIOT = V((3.6, 9.6, 0.0))               # à côté de l'ombre de la niche ; roulé de 90 cm vers le portillon, il la prolonge
BAC_SABLE = V((1.75, 5.7, 0.0))            # à gauche de l'allée, loin des chemins d'ombre
ETENDOIR = V((10.1, 8.2, 0.0))             # à droite : son ombre part vers la palissade
HAIE = (7.6, 10.8, Y_CLOTURE - 0.9, Y_CLOTURE - 0.1, 1.3)  # x0, x1, y0, y1, hauteur : contre la clôture, à droite, loin du portillon (son ombre ne rejoint pas le passage)
# La forêt, puis les arbres du voisin : x, y, hauteur. Une trouée, au milieu,
# laisse voir l'œil de la tempête au-dessus du portillon.
SAPINS = [(-5.5, 16.5, 9), (-3.4, 14.6, 7.5), (-1.2, 16.8, 9.5), (1.1, 14.9, 7), (2.9, 17.8, 6.5), (2.5, 15.6, 6.5),
          (6.7, 17.0, 3.6), (9.6, 14.9, 7.2), (11.6, 16.2, 9), (13.8, 14.9, 8), (-4.4, 20.5, 11), (0.2, 21.0, 11.5),
          (4.4, 21.8, 6.0), (10.2, 20.6, 11.5), (13.4, 20.4, 11),
          (13.2, 11.4, 6.5), (15.0, 8.6, 8.5), (13.4, 6.4, 5.5), (15.6, 4.6, 7.5), (13.6, 1.6, 6.5), (16.6, 0.8, 9), (17.0, 11.6, 9.5)]
X_PALISSADE = 11.4                         # celle du voisin, à droite : elle ferme le jardin
ARBRE = V((10.9, 3.0, 0.0))                 # sa branche passe devant le détecteur ; contre la palissade, son ombre ne sert pas de relais vers le fond
# Les éclairs : depuis la forêt, haut, un peu de la droite ; les choses
# jettent une ombre courte vers la maison.
DIR_ECLAIR = V((-0.25, -0.55, -0.8))


def _texture_teintee(nom, base, teinte):
    """Matériau à textures dont la couleur est assombrie (copie teintée)."""
    neuf = nom not in bpy.data.materials
    m = mat_texture(nom, base)
    if neuf:
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, nom + "_diff", teinte)
    return m


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    if "M_Facade" not in bpy.data.materials:
        m = M["M_Mur_BleuGris"].copy()
        m.name = "M_Facade"
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.filepath)
        tex.image = image_teintee(tex.image, "M_Facade_Jardin_diff", (0.62, 0.6, 0.56))
    M["facade"] = bpy.data.materials["M_Facade"]
    M["herbe"] = _texture_teintee("M_Herbe", "leafy_grass", (0.55, 0.62, 0.5))
    M["dalle"] = _texture_teintee("M_Dalle", "rock_pitted_mossy", (0.42, 0.44, 0.44))
    M["humus"] = _texture_teintee("M_Humus", "forest_ground_04", (0.3, 0.3, 0.28))
    M["feuilles"] = mat("M_Feuillage", (0.06, 0.105, 0.045), 0.75)
    M["feuilles_sombres"] = mat("M_Feuillage_Sombre", (0.03, 0.058, 0.032), 0.85)
    M["coeur"] = mat("M_Feuillage_Coeur", (0.008, 0.016, 0.01), 1.0)
    M["sapin"] = mat("M_Sapin", (0.022, 0.045, 0.034), 0.9)
    M["brins"] = mat("M_Brins", (0.075, 0.11, 0.045), 0.8)
    M["brins_secs"] = mat("M_Brins_Secs", (0.15, 0.14, 0.07), 0.85)
    for n in ("brins", "brins_secs"):          # vus de dos, ils feraient des points noirs
        M[n].use_backface_culling = True
    M["feuilles_mortes"] = mat("M_Feuilles_Mortes", (0.2, 0.1, 0.035), 0.8)
    M["fleurs"] = mat("M_Fleurs", (0.42, 0.4, 0.5), 0.7)
    M["terre_cuite"] = mat("M_Terre_Cuite", (0.3, 0.12, 0.06), 0.8)
    M["caoutchouc"] = mat("M_Caoutchouc", (0.02, 0.02, 0.022), 0.85)
    M["pierre"] = _texture_teintee("M_Pierre", "rock_pitted_mossy", (0.8, 0.86, 0.92))
    M["bois_gris"] = _texture_teintee("M_Bois_Gris", "rough_wood", (0.75, 0.72, 0.68))
    M["cloture"] = _texture_teintee("M_Cloture", "white_planks_clean", (0.62, 0.62, 0.6))
    M["ecorce"] = mat_texture("M_Ecorce", "bark_brown_02")
    M["rouge"] = mat("M_Plastique_Rouge", (0.45, 0.06, 0.04), 0.5)
    M["metal"] = mat("M_Metal_Peint", (0.55, 0.56, 0.55), 0.5, 0.3)
    M["metal_vert"] = _texture_teintee("M_Metal_Rouille", "rusty_metal_02", (0.4, 0.42, 0.38))
    M["zinc"] = mat("M_Zinc", (0.32, 0.33, 0.34), 0.45, 0.8)
    M["tuile"] = mat_texture("M_Tuile", "roof_tiles_14")
    M["ardoise"] = _texture_teintee("M_Ardoise", "rough_wood", (0.3, 0.33, 0.4))
    M["plastique_noir"] = mat("M_Plastique_Noir", (0.03, 0.03, 0.035), 0.5)
    M["vitre"] = M["M_Vitre_Nuit"]
    M["verre_projecteur"] = mat("M_Verre_Projecteur", (0.6, 0.6, 0.55), 0.15)
    M["vitre_facade"] = mat("M_Vitre_Facade", (0.015, 0.018, 0.022), 0.12)
    M["volet"] = mat("M_Volet", (0.12, 0.17, 0.2), 0.7)
    M["sable"] = mat("M_Sable", (0.27, 0.215, 0.135), 0.95)
    M["ours"] = mat("M_Ours", (0.3, 0.17, 0.08), 0.95)
    M["ballon"] = mat("M_Ballon", (0.62, 0.42, 0.06), 0.45)
    M["linge"] = mat("M_Linge", (0.55, 0.56, 0.58), 0.9)
    M["nain_bleu"] = mat("M_Nain_Bleu", (0.06, 0.12, 0.3), 0.55)
    M["nain_barbe"] = mat("M_Nain_Barbe", (0.7, 0.7, 0.66), 0.8)
    M["nain_peau"] = mat("M_Nain_Peau", (0.6, 0.38, 0.28), 0.6)
    TUILES.update({"M_Facade": 2.0, "M_Herbe": 1.9, "M_Dalle": 0.45, "M_Humus": 2.0,
                   "M_Pierre": 0.5, "M_Bois_Gris": 0.8, "M_Cloture": 1.0, "M_Ecorce": 1.0,
                   "M_Metal_Rouille": 0.8, "M_Tuile": 1.5})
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


# --- Végétal, tiges, planches ---------------------------------------------------

def _normales(o, sens):
    """Normales choisies (et non celles des petites faces) : un feuillage
    s'éclaire comme une masse, une pelouse comme un sol."""
    me = o.data
    me.normals_split_custom_set([tuple(sens(me.vertices[l.vertex_index].co).normalized()) for l in me.loops])


def feuilles(bm, centre, rayons, n, taille, hasard, bas=-1.0):
    """`n` feuilles en losange plié, surtout vers le bord d'un ellipsoïde,
    tournées vers le dehors ; rien sous `bas` (part du rayon)."""
    c, r = V(centre), V(rayons)
    for _ in range(n):
        while True:
            d = V((hasard.gauss(0, 1), hasard.gauss(0, 1), hasard.gauss(0, 1))).normalized()
            if d.z > bas:
                break
        p = c + V((d.x * r.x, d.y * r.y, d.z * r.z)) * hasard.uniform(0.78, 1.08)
        dehors = (d + V((hasard.uniform(-0.6, 0.6), hasard.uniform(-0.6, 0.6), hasard.uniform(-0.3, 0.6)))).normalized()
        une_feuille(bm, p, dehors, taille * hasard.uniform(0.7, 1.3), hasard)


def une_feuille(bm, p, dehors, t, hasard):
    long = dehors.cross(V((hasard.uniform(-1, 1), hasard.uniform(-1, 1), hasard.uniform(-1, 1)))).normalized()
    large = dehors.cross(long)
    a, b = bm.verts.new(p - long * t * 0.5), bm.verts.new(p + long * t * 0.5 - dehors * t * 0.12)
    g, d = bm.verts.new(p - large * t * 0.27 + dehors * t * 0.08), bm.verts.new(p + large * t * 0.27 + dehors * t * 0.08)
    for f in ((a, b, d), (a, g, b)):
        bm.faces.new(f)


def masse(nom, M, boules, densite, taille, hasard, matiere="feuilles", bas=-0.6, **props):
    """Un feuillage : un cœur sombre par boule, et des feuilles tout autour."""
    coeur, bord = bmesh.new(), bmesh.new()
    centre = V((0, 0, 0))
    for (c, r) in boules:
        ellipsoide(coeur, V(c), tuple(x * 0.82 for x in r), seg=9, anneaux=6)
        feuilles(bord, c, r, int(densite * (r[0] * r[1] + r[1] * r[2] + r[0] * r[2])), taille, hasard, bas)
        centre += V(c) / len(boules)
    objet(nom + "_Coeur", coeur, [M["coeur"]], lisse=True, sans_collision=1, **props)
    o = objet(nom, bord, [M[matiere]], lisse=True, sans_collision=1, **props)

    def sens(p):
        proche = min(boules, key=lambda b: (V(b[0]) - p).length / max(b[1]))
        return (p - V(proche[0])).normalized() + V((0, 0, 0.35))
    _normales(o, sens)
    return o


def tige(bm, points, r0, r1, seg=8):
    """Un tube le long de `points`, de rayon r0 à r1 : tronc, branche, tuyau."""
    pts = [V(p) for p in points]
    ronds = []
    ref = V((0.31, 0.95, 0.07)).normalized()
    for i, p in enumerate(pts):
        axe = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if abs(axe.dot(ref)) > 0.95:
            ref = V((1, 0, 0))
        u = axe.cross(ref).normalized()
        v = axe.cross(u)
        r = r0 + (r1 - r0) * i / (len(pts) - 1)
        ronds.append([bm.verts.new(p + (u * math.cos(math.tau * k / seg) + v * math.sin(math.tau * k / seg)) * r) for k in range(seg)])
    for a, b in zip(ronds, ronds[1:]):
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    bm.faces.new(ronds[0][::-1])
    bm.faces.new(ronds[-1])


def tordue(a, b, n, ecart, hasard):
    """Des points de a à b, qui serpentent un peu."""
    a, b = V(a), V(b)
    return [a.lerp(b, i / n) + (V((0, 0, 0)) if i in (0, n) else
            V((hasard.uniform(-ecart, ecart), hasard.uniform(-ecart, ecart), hasard.uniform(-ecart, ecart) * 0.5)))
            for i in range(n + 1)]


def sapin(bois, vert, x, y, z, h, hasard):
    """Un sapin : des étages de branches tombantes, au bord déchiré."""
    tige(bois, [(x, y, z), (x, y, z + h * 0.95)], 0.02 * h, 0.01, 7)
    etages = int(h * 1.7)
    for e in range(etages):
        u = e / etages
        zb = z + h * (0.16 + 0.84 * u)
        r = h * 0.21 * (1.0 - u) ** 0.85 + 0.12
        n = 11 if u < 0.6 else 7
        tour = hasard.uniform(0, math.tau)
        for k in range(n):
            a = tour + math.tau * k / n + hasard.uniform(-0.2, 0.2)
            d, cote = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            rr = r * hasard.uniform(0.75, 1.15)
            o = V((x, y, zb))
            q = [o + V((0, 0, 0.1 * r)), o + d * rr * 0.55 + cote * rr * 0.3 - V((0, 0, rr * 0.22)),
                 o + d * rr * 0.62 - V((0, 0, rr * 0.12)), o + d * rr * 0.55 - cote * rr * 0.3 - V((0, 0, rr * 0.22)),
                 o + d * rr - V((0, 0, rr * 0.5))]
            vs = [vert.verts.new(p) for p in q]
            for f in ((0, 2, 1), (0, 3, 2), (1, 2, 4), (2, 3, 4)):
                vert.faces.new([vs[i] for i in f])


def brins(bm, x, y, n, h, etale, hasard):
    """Une touffe d'herbe ; chaque brin montre sa face à la caméra (de côté)."""
    for _ in range(n):
        a = hasard.uniform(0, math.tau)
        p = V((x + math.cos(a) * etale * hasard.random(), y + math.sin(a) * etale * hasard.random(), 0.0))
        l, hh = h * hasard.uniform(0.07, 0.12), h * hasard.uniform(0.6, 1.2)
        penche = V((hasard.uniform(-0.5, 0.5), hasard.uniform(-0.5, 0.5), 0)) * hh
        cote = V((hasard.uniform(-0.4, 0.4), -1, 0)).normalized() * l
        bm.faces.new([bm.verts.new(p + cote), bm.verts.new(p + penche + V((0, 0, hh))), bm.verts.new(p - cote)])


def pierre_plate(bm, x, y, r, h, hasard, n=8):
    """Une dalle irrégulière, aux bords adoucis."""
    tour = hasard.uniform(0, math.tau)
    bords = [(tour + math.tau * k / n + hasard.uniform(-0.15, 0.15), r * hasard.uniform(0.8, 1.15)) for k in range(n)]
    anneau = lambda f, z: [bm.verts.new((x + math.cos(a) * q * f, y + math.sin(a) * q * f, z)) for a, q in bords]
    bas, haut, plat = anneau(1.0, -0.01), anneau(0.98, h * 0.6), anneau(0.88, h)
    for u, w in ((bas, haut), (haut, plat)):
        for k in range(n):
            bm.faces.new((u[k], u[(k + 1) % n], w[(k + 1) % n], w[k]))
    bm.faces.new(plat)


# --- Sol, façade, perron ------------------------------------------------------

def sols(M):
    L = LARGEUR
    hasard = random.Random(11)
    cube("SET_Pelouse", -1.0, L + 1.0, 0.0, Y_CLOTURE + 0.9, -0.2, 0.0, M["herbe"])
    # Autour, au même niveau, ce que la caméra voit sans qu'on y aille.
    for i, (xa, xb) in enumerate([(-9.0, -1.0), (L + 1.0, L + 9.0)]):
        cube(f"SET_Abords_{i}", xa, xb, -1.0, Y_CLOTURE + 0.9, -0.2, 0.0, M["herbe"], sans_collision=1, sans_ombre=1)
    # Passé la clôture, une bande d'herbe puis le fossé (15 cm) au bord de la
    # forêt : « s'étirer » n'explore pas au-delà (plus bas qu'une marche),
    # sinon l'ombre des piquets, qui couvre toute la lisière, se calcule trop
    # longtemps.
    cube("SET_Sol_Foret", -9.0, L + 9.0, Y_CLOTURE + 0.9, Y_CLOTURE + 14.0, -0.3, -0.15, M["humus"])
    # L'allée : des pierres plates du perron au portillon (décor, à ras).
    a = V(((PERRON[0] + PERRON[1]) / 2 - 0.6, PERRON[2] + 0.4, 0.0))
    b = V(((PORTILLON[0] + PORTILLON[1]) / 2, Y_CLOTURE - 0.5, 0.0))
    bm = bmesh.new()
    n = 15
    pas = [a.lerp(b, i / n) + V((0.12 * math.sin(i * 1.7), 0.0, 0.0)) for i in range(n + 1)]
    for p in pas:
        pierre_plate(bm, p.x, p.y, hasard.uniform(0.2, 0.27), 0.014, hasard)
    objet("SET_Allee", bm, [M["dalle"]], sans_collision=1, sans_ombre=1)
    herbes(M, pas, hasard)


def herbes(M, pas, hasard):
    """Des brins courts sur la pelouse (la flaque doit s'y voir), hauts là où
    la tondeuse ne passe pas : le long des murs, de la clôture, des pieds."""
    L = LARGEUR
    vert, sec = bmesh.new(), bmesh.new()

    def libre(x, y, marge):
        if PERRON[0] - marge < x < PERRON[1] + marge and y < PERRON[2] + marge:
            return False
        if abs(x - BAC_SABLE.x) < 0.85 + marge and abs(y - BAC_SABLE.y) < 0.85 + marge:
            return False
        return all(math.hypot(x - p.x, y - p.y) > 0.24 + marge for p in pas)
    for _ in range(4200):
        x, y = hasard.uniform(-2.5, L + 0.3), hasard.uniform(0.1, Y_CLOTURE + 0.8)
        if libre(x, y, 0.0):
            brins(sec if hasard.random() < 0.16 else vert, x, y, 5, hasard.uniform(0.03, 0.055), 0.07, hasard)
    # Autour des pierres.
    for p in pas:
        for _ in range(7):
            a = hasard.uniform(0, math.tau)
            brins(vert, p.x + math.cos(a) * 0.27, p.y + math.sin(a) * 0.27, 6, 0.06, 0.05, hasard)

    def haute(x, y, h):
        if libre(x, y, 0.02) and not PORTILLON[0] - 0.05 < x < PORTILLON[1] + 0.05:
            brins(sec if hasard.random() < 0.3 else vert, x, y, 7, h, 0.07, hasard)
    for _ in range(420):                                                     # la clôture
        haute(hasard.uniform(-1.0, L + 0.3), Y_CLOTURE + hasard.uniform(-0.16, 0.2), hasard.uniform(0.12, 0.3))
    for _ in range(260):                                                     # la façade
        haute(hasard.uniform(-3.0, L + 0.3), hasard.uniform(0.03, 0.2), hasard.uniform(0.08, 0.22))
    for _ in range(260):                                                     # la palissade
        haute(X_PALISSADE - hasard.uniform(0.03, 0.25), hasard.uniform(0.0, Y_CLOTURE), hasard.uniform(0.12, 0.32))
    for (c, r) in ((ARBRE, 0.32), (NAIN, 0.2)):
        for _ in range(26):
            a = hasard.uniform(0, math.tau)
            haute(c.x + math.cos(a) * r, c.y + math.sin(a) * r, 0.14)
    for nom, bm, m in (("SET_Herbe_Brins", vert, "brins"), ("SET_Herbe_Seche", sec, "brins_secs")):
        _normales(objet(nom, bm, [M[m]], sans_collision=1, sans_ombre=1), lambda p: V((-0.25, 0, 1)))
    # Les feuilles arrachées par le vent, sous l'arbre et contre la clôture.
    bm = bmesh.new()
    for k in range(260):
        if k % 2:
            x, y = ARBRE.x + hasard.gauss(-0.9, 0.9), ARBRE.y + hasard.gauss(0.6, 1.3)
        else:
            x, y = hasard.uniform(-0.8, L), Y_CLOTURE - abs(hasard.gauss(0.1, 0.5))
        if x < X_PALISSADE - 0.05 and y > 0.1:
            une_feuille(bm, V((x, y, 0.02)), V((hasard.uniform(-0.3, 0.3), hasard.uniform(-0.3, 0.3), 1)).normalized(), 0.055, hasard)
    _normales(objet("SET_Feuilles_Mortes", bm, [M["feuilles_mortes"]], sans_collision=1, sans_ombre=1), lambda p: V((0, 0, 1)))


def facade(M):
    """La façade (côté caméra : elle ne fait que de l'ombre), la porte
    d'entrée et son jour, le perron et sa lampe éteinte, le banc."""
    L, H = LARGEUR, HAUTEUR_FACADE
    x0, x1, h = PORTE
    # La façade, percée de la porte (la caméra, de côté, la voit), et
    # l'avancée du toit.
    mur_perce("SET_Facade", ("y", -EP, 0.0), -7.0, L + 1.0, -0.1, H, [(x0, x1, -0.1, h)], M["facade"])
    cube("SET_Toit", -7.0, L + 1.0, -3.0, 0.6, H, H + 0.2, M["tuile"])
    # La porte, vue du dehors (fermée, le jour dessous), et le sol du hall.
    cube("OBJ_Porte_Entree", x0, x1, -0.07, -0.03, JOUR_PORTE, h, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()                                                         # ses panneaux, sa poignée, sa boîte aux lettres
    for (xa, xb, za, zb) in [(x0 + 0.12, x0 + 0.41, 0.2, 0.85), (x1 - 0.41, x1 - 0.12, 0.2, 0.85),
                             (x0 + 0.12, x0 + 0.41, 1.12, 1.95), (x1 - 0.41, x1 - 0.12, 1.12, 1.95)]:
        boite(bm, V(((xa + xb) / 2, -0.024, (za + zb) / 2)), (xb - xa, 0.012, zb - za))
    objet("OBJ_Porte_Entree_Panneaux", bm, [M["M_Porte"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, -0.024, 0.98)), (0.26, 0.012, 0.07))
    ellipsoide(bm, V((x1 - 0.07, 0.01, 1.0)), (0.028, 0.028, 0.028), seg=10, anneaux=6)
    objet("OBJ_Porte_Entree_Ferrures", bm, [M["zinc"]], collection="OBJ", lisse=True, sans_collision=1, sans_ombre=1)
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
    boite(bm, V(((bx0 + bx1) / 2, (by0 + by1) / 2, bh - 0.035)), (bx1 - bx0, by1 - by0, 0.03))
    for k in range(4):                                                       # les lattes de l'assise
        boite(bm, V(((bx0 + bx1) / 2, by0 + 0.05 + 0.093 * k, bh - 0.008)), (bx1 - bx0 + 0.04, 0.082, 0.024))
    # Quatre pieds aux coins : la flaque passe entre eux.
    for x in (bx0 + 0.04, bx1 - 0.04):
        for y in (by0 + 0.04, by1 - 0.04):
            boite(bm, V((x, y, (bh - 0.05) / 2)), (0.05, 0.05, bh - 0.05))
    for z in (bh + 0.16, bh + 0.28, bh + 0.4):                               # le dossier, trois lattes
        boite(bm, V(((bx0 + bx1) / 2, by0 + 0.03, z)), (bx1 - bx0, 0.03, 0.1))
    for x in (bx0 + 0.06, bx1 - 0.06):                                       # montants et accoudoirs
        boite(bm, V((x, by0 + 0.01, bh + 0.22)), (0.05, 0.03, 0.48))
        boite(bm, V((x, (by0 + by1) / 2, bh + 0.2)), (0.06, by1 - by0, 0.03))
        boite(bm, V((x, by1 - 0.03, bh + 0.1)), (0.04, 0.04, 0.2))
    # La planche de devant (un banc-coffre) : un jour dessous, où la flaque se
    # glisse ; l'éclair, qui vient de la forêt en biais, n'y passe pas.
    boite(bm, V(((bx0 + bx1) / 2, by1 - 0.015, (0.14 + bh) / 2)), (bx1 - bx0, 0.03, bh - 0.14))
    objet("SET_Banc", bm, [M["bois_gris"]])


# --- Ce qui fait de l'ombre ---------------------------------------------------

def balancoire(M):
    """Le portique de la balançoire : deux A en tubes d'acier, une poutre de bois.
    Au projecteur, l'ombre d'un tube est plus étroite que la flaque : il faut
    s'étirer pour la suivre. Celle de la poutre est assez large pour s'y poser.
    En haut, les tubes prennent la poutre de part et d'autre : réunis, ils
    faisaient un relais au milieu de la pelouse (la gruge y passait)."""
    c = BALANCOIRE
    demi, h, ecart, e, r = 1.1, 2.1, 0.75, 0.14, TUBE_PORTIQUE
    bm = bmesh.new()
    for sx in (-demi, demi):
        haut = c + V((sx, 0.0, h))
        for sy in (-ecart, ecart):
            cote = haut + V((0.0, math.copysign(e / 2 + r, sy), 0.0))
            tige(bm, [c + V((sx, sy, 0.0)) + (c + V((sx, sy, 0.0)) - cote) * 0.04, cote], r, r, 10)   # planté dans le sol
        cylindre(bm, haut, 0.012, 0.012, e + 4 * r, rot=orienter(V((0, 1, 0))), seg=8)                # le boulon
    objet("SET_Balancoire_Pieds", bm, [M["metal_vert"]], lisse=True)
    bm = bmesh.new()
    boite(bm, c + V((0.0, 0.0, h)), (2 * demi + 0.3, e, e))
    objet("SET_Balancoire_Portique", bm, [M["bois_gris"]])
    cordes, planches = bmesh.new(), bmesh.new()
    # La tempête a rompu une corde à chaque siège : la planche pend à l'autre, de
    # chant vers le projecteur. À plat, son ombre abritait la flaque.
    for (sx, tenue, bas, reste, penche) in ((-0.5, -0.2, 0.36, 0.55, 3.0), (0.5, 0.2, 0.44, 0.3, -4.0)):
        noeud = c + V((sx + tenue, 0.0, bas + 0.46))
        tige(cordes, [c + V((sx + tenue, 0.0, h - 0.06)), noeud], 0.008, 0.008, 6)
        ellipsoide(cordes, noeud, (0.018, 0.018, 0.018), seg=8, anneaux=5)
        tige(cordes, [c + V((sx - tenue, 0.0, h - 0.06)), c + V((sx - tenue + 0.03, 0.02, h - 0.06 - reste))], 0.008, 0.005, 6)
        rot = Matrix.Rotation(math.radians(penche), 4, "Y")
        boite(planches, noeud + rot @ V((0.0, 0.0, -0.22)), (0.026, 0.18, 0.48), rot=rot)
    objet("SET_Balancoire_Cordes", cordes, [M["M_Plinthe"]], lisse=True)
    objet("SET_Balancoire_Sieges", planches, [M["rouge"]])


def brouette(M):
    """La brouette, sur sa roue et ses pieds, pleine de terre : dessous, le noir
    total. Les brancards vers la maison : le bord côté balançoire reste net.
    Tout est OBJ, sans collision : jardin.gd la pose sur un corps qui roule."""
    c = BROUETTE
    haut, bas = 0.56, 0.22
    muet = dict(collection="OBJ", traversable=1)      # arrête la lumière, pas les corps
    bm = bmesh.new()
    for (dedans, sens) in ((0.0, 1), (0.015, -1)):                            # la caisse, évasée vers le haut
        rond = lambda x, y, z: [bm.verts.new(c + V((sx * (x - dedans), sy * (y - dedans), z))) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        b, a = rond(0.23, 0.34, bas + dedans), rond(0.33, 0.48, haut)
        for f in [b[::-1]] + [(b[k], b[(k + 1) % 4], a[(k + 1) % 4], a[k]) for k in range(4)]:
            bm.faces.new(f if sens > 0 else tuple(f)[::-1])
    for (x, y, lx, ly) in ((0, 0.48, 0.69, 0.03), (0, -0.48, 0.69, 0.03), (0.33, 0, 0.03, 0.98), (-0.33, 0, 0.03, 0.98)):
        boite(bm, c + V((x, y, haut)), (lx, ly, 0.026))                       # le bord roulé
    objet("OBJ_Brouette_Caisse", bm, [M["metal_vert"]], **muet)
    # La terre et les feuilles qu'on y a oubliées : le dessus est plein.
    hasard = random.Random(17)
    bm = bmesh.new()
    ellipsoide(bm, c + V((0, 0, haut - 0.07)), (0.31, 0.45, 0.11), seg=18, anneaux=8)
    objet("OBJ_Brouette_Terre", bm, [M["humus"]], lisse=True, **muet)
    bm = bmesh.new()
    for _ in range(46):
        x, y = hasard.uniform(-0.24, 0.24), hasard.uniform(-0.36, 0.36)
        une_feuille(bm, c + V((x, y, haut - 0.07 + 0.115 * math.sqrt(max(0.0, 1 - (x / 0.31) ** 2 - (y / 0.45) ** 2)))),
                    V((hasard.uniform(-0.4, 0.4), hasard.uniform(-0.4, 0.4), 1)).normalized(), 0.07, hasard)
    objet("OBJ_Brouette_Feuilles", bm, [M["feuilles_mortes"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    roue, fer, bois = bmesh.new(), bmesh.new(), bmesh.new()
    axe = c + V((0.0, 0.33, 0.15))
    tour = [axe + V((0, math.cos(math.tau * k / 20), math.sin(math.tau * k / 20))) * 0.12 for k in range(21)]
    tige(roue, tour, 0.03, 0.03, 8)
    for k in range(6):
        a = math.tau * k / 6
        tige(fer, [axe, axe + V((0, math.cos(a), math.sin(a))) * 0.11], 0.007, 0.007, 5)
    cylindre(fer, axe, 0.02, 0.02, 0.2, rot=orienter(V((1, 0, 0))), seg=8)
    for sx in (-1, 1):
        tige(fer, [c + V((sx * 0.2, -0.16, bas)), c + V((sx * 0.22, -0.24, 0.0)), c + V((sx * 0.22, -0.34, 0.0)), c + V((sx * 0.2, -0.4, bas + 0.06))], 0.013, 0.013, 7)
        tige(bois, [axe + V((sx * 0.09, 0, 0)), c + V((sx * 0.21, -0.3, bas - 0.01)), c + V((sx * 0.29, -0.62, 0.4)), c + V((sx * 0.3, -1.05, 0.5))], 0.02, 0.018, 8)
    objet("OBJ_Brouette_Pneu", roue, [M["caoutchouc"]], lisse=True, **muet)
    objet("OBJ_Brouette_Roue", fer, [M["metal"]], lisse=True, **muet)
    objet("OBJ_Brouette_Brancards", bois, [M["bois_gris"]], lisse=True, **muet)


def chariot(M):
    """Le chariot d'un enfant : un plateau rouge, des ridelles pleines, son timon
    et des jouets dedans. Haut de 50 cm : au projecteur, son ombre fait 1,4 m."""
    c = CHARIOT
    muet = dict(collection="OBJ", traversable=1)      # arrête la lumière, pas les corps
    bm = bmesh.new()
    boite(bm, c + V((0, 0, 0.15)), (0.4, 0.44, 0.06))
    boite(bm, c + V((0, 0, 0.185)), (0.42, 0.46, 0.015))
    objet("OBJ_Chariot_Plateau", bm, [M["rouge"]], **muet)
    bm = bmesh.new()
    for k in range(3):                                                         # trois planches par côté
        z = 0.235 + 0.082 * k
        for s in (-1, 1):
            boite(bm, c + V((s * 0.19, 0, z)), (0.02, 0.42, 0.08))
            boite(bm, c + V((0, s * 0.21, z)), (0.38, 0.02, 0.08))
    for sx in (-1, 1):
        for sy in (-1, 1):
            boite(bm, c + V((sx * 0.175, sy * 0.195, 0.31)), (0.03, 0.03, 0.25))
    objet("OBJ_Chariot_Ridelles", bm, [M["cloture"]], **muet)
    pneus, fer = bmesh.new(), bmesh.new()
    for sx in (-1, 1):
        for sy in (-0.15, 0.15):
            q = c + V((sx * 0.215, sy, 0.075))
            cylindre(pneus, q, 0.075, 0.075, 0.035, rot=orienter(V((1, 0, 0))), seg=18)
            cylindre(fer, q, 0.035, 0.035, 0.045, rot=orienter(V((1, 0, 0))), seg=12)
    # Le timon, retombé dans l'herbe côté maison.
    tige(fer, [c + V((0, -0.2, 0.13)), c + V((0.03, -0.34, 0.1)), c + V((0.08, -0.66, 0.02))], 0.01, 0.01, 7)
    tige(fer, [c + V((0.01, -0.68, 0.02)), c + V((0.15, -0.64, 0.02))], 0.013, 0.013, 7)
    objet("OBJ_Chariot_Roues", pneus, [M["caoutchouc"]], lisse=True, **muet)
    objet("OBJ_Chariot_Fer", fer, [M["metal"]], collection="OBJ", lisse=True, sans_ombre=1, sans_collision=1)
    # Dedans : un ours, un ballon, des cubes, qui dépassent.
    ours, ballon, cubes = bmesh.new(), bmesh.new(), bmesh.new()
    o = c + V((-0.07, 0.02, 0.4))
    ellipsoide(ours, o, (0.09, 0.08, 0.1), seg=14, anneaux=9)
    ellipsoide(ours, o + V((0, -0.01, 0.13)), (0.07, 0.065, 0.065), seg=14, anneaux=9)
    for sx in (-1, 1):
        ellipsoide(ours, o + V((sx * 0.055, 0, 0.185)), (0.026, 0.016, 0.026), seg=9, anneaux=6)
        ellipsoide(ours, o + V((sx * 0.095, -0.03, 0.03)), (0.03, 0.035, 0.065), seg=9, anneaux=6)
    ellipsoide(ours, o + V((0, -0.065, 0.115)), (0.03, 0.025, 0.024), seg=9, anneaux=6)
    ellipsoide(ballon, c + V((0.09, 0.09, 0.42)), (0.085, 0.085, 0.085), seg=18, anneaux=12)
    for (x, y, z, a) in ((0.09, -0.1, 0.42, 0.4), (0.03, -0.14, 0.4, 1.1), (0.12, -0.03, 0.4, 0.9)):
        boite(cubes, c + V((x, y, z)), (0.07, 0.07, 0.07), rot=Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(0.3, 4, "X"))
    boite(cubes, c + V((0, 0, 0.3)), (0.35, 0.39, 0.12))                       # le fond du tas : rien ne passe au travers
    objet("OBJ_Chariot_Ours", ours, [M["ours"]], lisse=True, **muet)
    objet("OBJ_Chariot_Ballon", ballon, [M["ballon"]], lisse=True, **muet)
    objet("OBJ_Chariot_Cubes", cubes, [M["nain_bleu"]], **muet)


def jeux(M):
    """Ce que l'enfant a laissé dehors : un bac à sable et ses jouets. À gauche de
    l'allée, au premier plan ; bas : leurs ombres restent loin du chemin."""
    c, d = BAC_SABLE, 0.75
    hasard = random.Random(41)
    bm = bmesh.new()
    for s in (-1, 1):
        for z in (0.045, 0.125):
            tige(bm, [c + V((-d - 0.09, s * d, z)), c + V((d + 0.09, s * d, z))], 0.045, 0.045, 9)
            tige(bm, [c + V((s * d, -d - 0.09, z + 0.004)), c + V((s * d, d + 0.09, z + 0.004))], 0.045, 0.045, 9)
    objet("SET_Bac_Rondins", bm, [M["bois_gris"]], lisse=True)
    bm = bmesh.new()
    n = 22
    vs = [[bm.verts.new(c + V((d * (2 * i / n - 1), d * (2 * j / n - 1),
                              0.075 + 0.018 * math.sin(i * 0.9 + 0.4 * j) * math.cos(j * 0.7) + hasard.uniform(-0.004, 0.004))))
           for j in range(n + 1)] for i in range(n + 1)]
    for i in range(n):
        for j in range(n):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    objet("SET_Bac_Sable", bm, [M["sable"]], lisse=True, sans_ombre=1)
    # Un château que la pluie a fondu, un seau, une pelle, un moule.
    bm = bmesh.new()
    for (x, y, l, h) in ((-0.25, 0.2, 0.16, 0.19), (0.03, 0.3, 0.12, 0.13), (-0.02, 0.05, 0.12, 0.12), (-0.33, -0.06, 0.1, 0.09)):
        # Une tour ronde, tombée en tas autour de son pied.
        profil = ((1.9, 0.0), (1.45, 0.022), (1.05, 0.06), (0.86, 0.62), (0.8, 0.94), (0.62, 1.0))
        ronds = [[bm.verts.new(c + V((x + math.cos(math.tau * k / 16) * l * u * hasard.uniform(0.95, 1.05),
                                      y + math.sin(math.tau * k / 16) * l * u * hasard.uniform(0.95, 1.05), 0.07 + h * w))) for k in range(16)] for u, w in profil]
        for p, q in zip(ronds, ronds[1:]):
            for k in range(16):
                bm.faces.new((p[k], p[(k + 1) % 16], q[(k + 1) % 16], q[k]))
        bm.faces.new(ronds[-1])
    objet("SET_Bac_Chateau", bm, [M["sable"]], sans_collision=1)
    rouge, bleu = bmesh.new(), bmesh.new()
    cylindre(rouge, c + V((0.38, -0.2, 0.155)), 0.075, 0.1, 0.16, rot=Matrix.Rotation(1.25, 4, "X"), seg=16)
    tige(bleu, [c + V((0.3, 0.32, 0.09)), c + V((0.42, 0.1, 0.33))], 0.012, 0.012, 7)
    boite(bleu, c + V((0.275, 0.37, 0.085)), (0.09, 0.13, 0.014), rot=Matrix.Rotation(0.4, 4, "Z"))
    objet("SET_Bac_Seau", rouge, [M["rouge"]], lisse=True, sans_collision=1)
    objet("SET_Bac_Pelle", bleu, [M["nain_bleu"]], lisse=True, sans_collision=1)
    bm = bmesh.new()                                                            # un ballon perdu dans l'herbe, trop loin de la brouette pour servir de relais
    ellipsoide(bm, V((1.0, 3.5, 0.115)), (0.115, 0.115, 0.115), seg=20, anneaux=14)
    objet("SET_Ballon", bm, [M["ballon"]], lisse=True)


def etendoir(M):
    """À droite, un étendoir et son linge oublié sous l'orage."""
    c = ETENDOIR
    hasard = random.Random(43)
    bm = bmesh.new()
    for s in (-1, 1):
        q = c + V((0, s * 1.35, 0))
        tige(bm, [q + V((0, 0, -0.05)), q + V((0, 0, 1.75))], 0.03, 0.028, 9)
        tige(bm, [q + V((-0.32, 0, 1.7)), q + V((0.32, 0, 1.7))], 0.02, 0.02, 7)
    fils = bmesh.new()
    creux = lambda u: 1.7 - 0.07 * (1 - u * u)
    for x in (-0.28, 0.28):
        tige(fils, [c + V((x, 1.35 * u, creux(u))) for u in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 0.005, 0.005, 5)
    objet("SET_Etendoir", bm, [M["metal_vert"]], lisse=True)
    objet("SET_Etendoir_Fils", fils, [M["M_Plinthe"]], sans_collision=1, sans_ombre=1)
    # Un drap et deux serviettes, gonflés par le vent.
    for nom, x, y0, y1, h, m in (("Drap", -0.28, -0.95, 0.35, 1.05, "linge"), ("Serviette", -0.28, 0.5, 1.0, 0.6, "volet"), ("Torchon", 0.28, -0.6, -0.15, 0.5, "rouge")):
        bm = bmesh.new()
        n, k = 14, 10
        vs = [[bm.verts.new(c + V((x + 0.09 * math.sin(2.4 * j / k) * (0.6 + 0.4 * math.sin(i * 0.8 + 1)) + 0.012 * math.sin(i * 1.1) * j / k,
                                  y0 + (y1 - y0) * i / n, creux((y0 + (y1 - y0) * i / n) / 1.35) - h * j / k))) for j in range(k + 1)] for i in range(n + 1)]
        for i in range(n):
            for j in range(k):
                f = (vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1])
                bm.faces.new(f)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        objet("SET_Linge_" + nom, bm, [M[m]], lisse=True, traversable=1)


def parterres(M):
    """Des fleurs couchées par la pluie, au pied de la façade et de la clôture.
    Sans ombre, comme l'herbe."""
    hasard = random.Random(47)
    muet = dict(sans_collision=1, sans_ombre=1)
    terre, vert, fleurs, pierres = (bmesh.new() for _ in range(4))
    for (x0, x1, y0, y1) in ((0.2, 4.1, 0.12, 0.62), (-0.4, 2.2, Y_CLOTURE - 0.62, Y_CLOTURE - 0.12)):
        boite(terre, V(((x0 + x1) / 2, (y0 + y1) / 2, 0.008)), (x1 - x0, y1 - y0, 0.024))
        bord = y1 + 0.05 if y0 < 1 else y0 - 0.05
        x = x0
        while x < x1:                                                          # la bordure de cailloux
            q = hasard.uniform(0.045, 0.075)
            ellipsoide(pierres, V((x, bord + hasard.uniform(-0.015, 0.015), 0.015)), (q, q * 0.8, q * 0.6), seg=8, anneaux=5)
            x += q * 1.9
        for _ in range(int((x1 - x0) * 11)):
            p = V((hasard.uniform(x0 + 0.08, x1 - 0.08), hasard.uniform(y0 + 0.08, y1 - 0.08), 0.0))
            h = hasard.uniform(0.16, 0.38)
            tete = p + V((-0.35 * h, hasard.uniform(-0.2, 0.2) * h, h))
            tige(vert, [p, p.lerp(tete, 0.55) + V((0.03, 0, 0.03)), tete], 0.006, 0.004, 5)
            for _k in range(6):
                une_feuille(vert, p.lerp(tete, hasard.uniform(0.05, 0.6)), V((hasard.uniform(-1, 1), hasard.uniform(-1, 1), 0.8)).normalized(), 0.085, hasard)
            for k in range(6):
                a = math.tau * k / 6
                une_feuille(fleurs, tete + V((math.cos(a), math.sin(a), 0)) * 0.026, V((math.cos(a) * 0.5 - 0.4, math.sin(a) * 0.5, 1)).normalized(), 0.05, hasard)
    objet("SET_Parterre_Terre", terre, [M["humus"]], **muet)
    objet("SET_Parterre_Pierres", pierres, [M["pierre"]], lisse=True, **muet)
    _normales(objet("SET_Parterre_Tiges", vert, [M["feuilles"]], **muet), lambda p: V((-0.3, 0, 1)))
    _normales(objet("SET_Parterre_Fleurs", fleurs, [M["fleurs"]], **muet), lambda p: V((-0.3, 0, 1)))


def nain(M):
    """Le nain de jardin, près de la haie : bottes, manteau, barbe, bonnet."""
    c = NAIN
    corps, peau, barbe, bonnet, bottes = (bmesh.new() for _ in range(5))
    cylindre(corps, c + V((0, 0, 0.17)), 0.125, 0.085, 0.24, seg=16)
    ellipsoide(corps, c + V((0, 0, 0.29)), (0.09, 0.08, 0.05), seg=14, anneaux=7)
    for sx in (-1, 1):
        tige(corps, [c + V((sx * 0.08, 0, 0.29)), c + V((sx * 0.135, -0.03, 0.22)), c + V((sx * 0.09, -0.1, 0.17))], 0.034, 0.03, 9)
        ellipsoide(peau, c + V((sx * 0.08, -0.11, 0.165)), (0.026, 0.026, 0.026), seg=9, anneaux=6)
        ellipsoide(bottes, c + V((sx * 0.055, -0.04, 0.03)), (0.045, 0.075, 0.035), seg=10, anneaux=6)
    cylindre(bottes, c + V((0, 0, 0.18)), 0.116, 0.112, 0.022, seg=16)           # la ceinture
    ellipsoide(peau, c + V((0, 0, 0.365)), (0.072, 0.07, 0.07), seg=14, anneaux=8)
    ellipsoide(peau, c + V((0, -0.077, 0.36)), (0.022, 0.024, 0.02), seg=9, anneaux=6)
    for (x, z, rr) in ((0, 0.28, 0.06), (-0.035, 0.31, 0.042), (0.035, 0.31, 0.042), (0, 0.22, 0.036)):
        ellipsoide(barbe, c + V((x, -0.06, z)), (rr, rr * 0.7, rr * 1.15), seg=10, anneaux=7)
    tige(bonnet, [c + V((0, 0, 0.395)), c + V((0, 0.005, 0.47)), c + V((0.012, 0.03, 0.55)), c + V((0.03, 0.075, 0.6))], 0.085, 0.012, 14)
    for nom, bm, m in (("SET_Nain", corps, "nain_bleu"), ("SET_Nain_Visage", peau, "nain_peau"), ("SET_Nain_Bonnet", bonnet, "rouge"),
                       ("SET_Nain_Bottes", bottes, "caoutchouc")):
        objet(nom, bm, [M[m]], lisse=True)
    objet("SET_Nain_Barbe", barbe, [M["nain_barbe"]], lisse=True, sans_collision=1)


def niche(M):
    """La niche du chien, vide, sur ses pieds : ouverte vers la maison, dedans le
    noir total ; la flaque passe sous les parois (sous le fond, l'ombre de la
    niche file au portillon)."""
    c = NICHE
    l, p, h, j = 0.7, 0.8, 0.6, 0.1          # j : la niche est sur des pieds, un jour sous les parois
    m = (h + j) / 2
    faite = h + 0.25
    bm = bmesh.new()
    boite(bm, c + V((0.0, p / 2 - 0.02, m)), (l, 0.04, h - j))                 # le fond, côté forêt
    for sx in (-1, 1):
        boite(bm, c + V((sx * (l / 2 - 0.02), 0.0, m)), (0.04, p, h - j))     # les côtés
    for sx in (-1, 1):                                                         # la façade, autour de l'entrée
        boite(bm, c + V((sx * (l / 2 - 0.09), -p / 2 + 0.02, m)), (0.18, 0.04, h - j))
    boite(bm, c + V((0.0, -p / 2 + 0.02, h - 0.03)), (l, 0.04, 0.06))
    for sx in (-1, 1):                                                         # l'entrée finit en arc
        boite(bm, c + V((sx * 0.13, -p / 2 + 0.02, h - 0.08)), (0.11, 0.04, 0.1), rot=Matrix.Rotation(sx * math.radians(38), 4, "Y"))
    for sx in (-1, 1):                                                         # les pieds
        for sy in (-1, 1):
            boite(bm, c + V((sx * (l / 2 - 0.03), sy * (p / 2 - 0.03), j / 2)), (0.05, 0.05, j))
    objet("SET_Niche", bm, [M["bois_gris"]])
    # Les planches, clouées à clin sur les côtés et le fond.
    bm = bmesh.new()
    for k in range(5):
        z = j + 0.05 + 0.1 * k
        for sx in (-1, 1):
            boite(bm, c + V((sx * (l / 2 + 0.006), 0.0, z)), (0.014, p + 0.02, 0.092), rot=Matrix.Rotation(sx * 0.09, 4, "Y"))
        boite(bm, c + V((0.0, p / 2 + 0.006, z)), (l, 0.014, 0.092), rot=Matrix.Rotation(-0.09, 4, "X"))
    objet("SET_Niche_Planches", bm, [M["cloture"]], sans_collision=1)
    # Le toit : deux pans qui descendent du faîte, et quatre rangs de bardeaux.
    pans, bardeaux = bmesh.new(), bmesh.new()
    hasard = random.Random(3)
    for sx in (-1, 1):
        pente = Matrix.Rotation(sx * math.radians(35), 4, "Y")
        boite(pans, c + V((sx * 0.2, 0.0, h + 0.13)), (0.48, p + 0.12, 0.025), rot=pente)
        for rang in range(4):
            u = 0.05 + 0.115 * rang                                          # depuis le faîte, le long du pan
            for k in range(7):
                y = -p / 2 - 0.05 + (p + 0.1) * (k + (0.5 if rang % 2 else 0.25)) / 7.0
                pos = V((sx * (u * math.cos(math.radians(35)) + 0.02), min(y, p / 2 + 0.01), faite + 0.032 - u * math.sin(math.radians(35))))
                boite(bardeaux, c + pos, (0.135, (p + 0.1) / 7 - 0.008, 0.012),
                      rot=Matrix.Rotation(sx * math.radians(31 + hasard.uniform(-2, 2)), 4, "Y"))
    boite(bardeaux, c + V((0, 0, faite + 0.045)), (0.07, p + 0.14, 0.022))      # le faîtage
    objet("SET_Niche_Toit", pans, [M["bois_gris"]])
    objet("SET_Niche_Bardeaux", bardeaux, [M["ardoise"]], sans_collision=1)
    # Les pignons, devant et derrière : le toit repose sur la niche.
    bm = bmesh.new()
    for sy in (-1, 1):
        y = c.y + sy * (p / 2 - 0.02)
        for e in (-0.02, 0.02):                       # deux faces, une de chaque côté
            vs = [bm.verts.new((c.x + dx, y + e, c.z + z)) for dx, z in ((-l / 2, h), (l / 2, h), (0.0, h + 0.24))]
            bm.faces.new(vs if e > 0 else vs[::-1])
    objet("SET_Niche_Pignons", bm, [M["cloture"]], sans_collision=1)
    # La gamelle, et la chaîne qui ne retient plus personne.
    bm = bmesh.new()
    g = c + V((-0.62, -0.42, 0.0))
    cylindre(bm, g + V((0, 0, 0.025)), 0.1, 0.075, 0.05, seg=16)
    pts = [c + V((-0.3, -0.42, 0.012)) + V((-0.1 * k, -0.1 * math.sin(k * 0.9) - 0.05 * k, 0)) for k in range(9)]
    for a, b in zip(pts, pts[1:]):
        for k in range(3):
            q = a.lerp(b, k / 3)
            boite(bm, q, (0.032, 0.012 if k % 2 else 0.022, 0.012), rot=orienter(b - a, V((0, 0, 1))) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    objet("SET_Niche_Gamelle", bm, [M["zinc"]], sans_collision=1, sans_ombre=1)


def haie(M):
    """La haie : un volume plein, qui fait l'ombre, et des feuilles qui l'habillent."""
    x0, x1, y0, y1, h = HAIE
    hasard = random.Random(21)
    bm = bmesh.new()
    boite(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, h * 0.47)), (x1 - x0 - 0.1, y1 - y0 - 0.1, h * 0.94))
    objet("SET_Haie", bm, [M["coeur"]])
    # Des feuilles sur toutes ses faces, en bosses, plus un liseré de pousses en haut.
    bm = bmesh.new()
    bosse = lambda a, z: 0.08 + 0.05 * math.sin(a * 5.3) + 0.04 * math.sin(z * 7.0 + a * 2.0)
    for _ in range(5200):
        q = hasard.random()
        x, y, z = hasard.uniform(x0, x1), hasard.uniform(y0, y1), h * hasard.uniform(0.02, 1.0)
        if q < 0.45:
            p, d = V((x, y0 - bosse(x, z), z)), V((0, -1, 0.25))              # vers la maison
        elif q < 0.65:
            p, d = V((x0 - bosse(y, z), y, z)), V((-1, 0, 0.25))              # vers la caméra
        elif q < 0.7:
            p, d = V((x1 + bosse(y, z), y, z)), V((1, 0, 0.25))
        else:
            p, d = V((x, y, h + bosse(x, y) + abs(hasard.gauss(0, 0.05)))), V((-0.2, -0.2, 1))
        d = d + V((hasard.uniform(-0.5, 0.5), hasard.uniform(-0.5, 0.5), hasard.uniform(-0.3, 0.5)))
        une_feuille(bm, p, d.normalized(), 0.085 * hasard.uniform(0.7, 1.3), hasard)
    o = objet("SET_Haie_Feuilles", bm, [M["feuilles"]], sans_collision=1, sans_ombre=1)
    milieu = V(((x0 + x1) / 2, (y0 + y1) / 2, h * 0.4))
    _normales(o, lambda p: V(((p.x - milieu.x) * 0.3, p.y - milieu.y, p.z - milieu.z)))


def cloture(M):
    """La clôture en piquets, et le portillon (un jour dessous : la flaque y
    passe). Deux piliers de part et d'autre."""
    L, y, h = LARGEUR, Y_CLOTURE, HAUTEUR_CLOTURE
    a, b = PORTILLON
    hasard = random.Random(5)

    def piquet(bm, x, z0, z1, penche=0.0):
        """Une planche au bout pointu."""
        d = 0.04
        pts = [(-d, z0), (d, z0), (d, z1 - 0.05), (0, z1), (-d, z1 - 0.05)]
        tour = Matrix.Rotation(penche, 4, "Y")
        faces = [[bm.verts.new(V((x, y, z0)) + tour @ V((px, e, pz - z0))) for px, pz in pts] for e in (-0.0125, 0.0125)]
        bm.faces.new(faces[0])
        bm.faces.new(faces[1][::-1])
        for k in range(5):
            bm.faces.new((faces[0][(k + 1) % 5], faces[0][k], faces[1][k], faces[1][(k + 1) % 5]))
    bm = bmesh.new()
    for (xa, xb) in [(-3.0, a - 0.08), (b + 0.08, L + 1.0)]:
        n = int((xb - xa) / 0.16)
        for i in range(n):
            x = xa + 0.08 + i * (xb - xa - 0.08) / n
            piquet(bm, x, 0.0, h + hasard.uniform(-0.03, 0.03), hasard.gauss(0, 0.02))
        for z in (0.3, h - 0.25):
            boite(bm, V(((xa + xb) / 2, y - 0.03, z)), (xb - xa, 0.025, 0.07))
        # Au pied, une planche pleine : la main étirée passait entre les piquets.
        boite(bm, V(((xa + xb) / 2, y - 0.03, 0.05)), (xb - xa, 0.025, 0.2))
    objet("SET_Cloture", bm, [M["cloture"]])
    piliers, chapeaux = bmesh.new(), bmesh.new()
    for x in (a - 0.05, b + 0.05):
        boite(piliers, V((x, y, (h + 0.2) / 2)), (0.1, 0.1, h + 0.2))
        boite(chapeaux, V((x, y, h + 0.215)), (0.17, 0.17, 0.035))
        ellipsoide(chapeaux, V((x, y, h + 0.29)), (0.06, 0.06, 0.06), seg=12, anneaux=8)
    objet("SET_Piliers_Portillon", piliers, [M["pierre"]])
    objet("SET_Piliers_Chapeaux", chapeaux, [M["pierre"]], lisse=False)
    bm = bmesh.new()
    n = 6
    for i in range(n):
        u = i / (n - 1)
        piquet(bm, a + 0.06 + u * (b - a - 0.12), JOUR_PORTILLON, h - 0.1 + 0.16 * math.sin(math.pi * u))       # le haut en arche
    for z in (0.3, h - 0.3):
        boite(bm, V(((a + b) / 2, y - 0.03, z)), (b - a, 0.025, 0.07))
    p, q = V((a + 0.05, y - 0.045, 0.32)), V((b - 0.05, y - 0.045, h - 0.32))
    boite(bm, (p + q) / 2, (0.05, 0.015, (q - p).length), rot=orienter(q - p, V((0, 1, 0))) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    objet("OBJ_Portillon", bm, [M["cloture"]], collection="OBJ")


def palissade(M):
    """Chez le voisin, à droite : de hautes planches, du lierre, ses arbres. Loin
    des chemins d'ombre ; elle ferme le jardin, qui flottait dans le noir."""
    x, h = X_PALISSADE, 1.75
    hasard = random.Random(9)
    bm = bmesh.new()
    y = -0.02
    while y < Y_CLOTURE:
        l = hasard.uniform(0.13, 0.17)
        boite(bm, V((x + 0.05, y + l / 2, (h + hasard.uniform(-0.05, 0.05)) / 2)), (0.022, l - 0.008, h), rot=Matrix.Rotation(hasard.gauss(0, 0.006), 4, "X"))
        y += l
    for z in (0.35, 1.4):
        boite(bm, V((x + 0.085, Y_CLOTURE / 2, z)), (0.05, Y_CLOTURE, 0.09))
    objet("SET_Palissade", bm, [M["bois_gris"]])
    bm = bmesh.new()
    for k in range(7):
        y0 = hasard.uniform(5.0, 11.8)
        for _ in range(110):
            z = hasard.random() ** 0.8 * (h + 0.1)
            une_feuille(bm, V((x + 0.02, y0 + hasard.gauss(0, 0.16 + 0.22 * z), z)),
                        V((-1, hasard.uniform(-0.5, 0.5), hasard.uniform(-0.2, 0.7))).normalized(), 0.085, hasard)
    _normales(objet("SET_Lierre_Palissade", bm, [M["feuilles_sombres"]], sans_collision=1, sans_ombre=1), lambda p: V((-1, 0, 0.5)))


def arbre(M):
    """L'arbre près de la façade : sa branche, que le vent agite, passe
    devant le détecteur du projecteur (jardin.gd la fait bouger)."""
    c = ARBRE
    hasard = random.Random(31)
    bm = bmesh.new()
    tige(bm, [c, c + V((0.02, 0.02, 0.35)), c + V((-0.05, 0.03, 1.4)), c + V((0.03, 0.05, 2.5)), c + V((0.0, 0.1, 3.7))], 0.17, 0.11, 12)
    for k in range(5):                                                       # les racines
        a = math.tau * k / 5 + 0.4
        d = V((math.cos(a), math.sin(a), 0))
        tige(bm, [c + d * 0.08 + V((0, 0, 0.34)), c + d * 0.2 + V((0, 0, 0.1)), c + d * 0.42 + V((0, 0, -0.03))], 0.075, 0.03, 7)
    objet("SET_Arbre_Tronc", bm, [M["ecorce"]], lisse=True)
    bm = bmesh.new()
    boules = []
    for (dx, dy, dz, r) in [(0.3, 0.6, 4.4, 0.95), (-0.55, 0.3, 4.15, 0.7), (0.75, 1.2, 4.7, 0.75), (0.0, 1.3, 5.0, 0.7),
                            (0.6, -0.1, 4.9, 0.65), (-0.35, 1.5, 4.35, 0.6)]:
        cible = c + V((dx, dy, dz))
        boules.append((tuple(cible), (r, r, r * 0.78)))
        tige(bm, tordue(c + V((0, 0.08, 3.0 + 0.1 * hasard.random())), cible, 5, 0.07, hasard), 0.06, 0.018, 7)
    objet("SET_Arbre_Branches", bm, [M["ecorce"]], lisse=True, sans_collision=1)
    masse("SET_Arbre_Houppier", M, boules, 330, 0.14, hasard)
    # La branche : de l'arbre vers le projecteur, avec ses feuilles. Son
    # origine est au tronc (jardin.gd la fait osciller autour).
    a, b = V((0, 0, 0)), PROJECTEUR + V((0.5, 0.25, 0.2)) - (c + V((0, 0, 3.4)))
    axe = tordue(a, b, 6, 0.06, hasard)
    bm = bmesh.new()
    tige(bm, axe, 0.05, 0.012, 8)
    for i in (2, 3, 4, 5):
        for s in (-1, 1):
            d = V((hasard.uniform(-0.2, 0.2), s * hasard.uniform(0.2, 0.35), hasard.uniform(0.02, 0.2)))
            tige(bm, [axe[i], axe[i] + d], 0.014, 0.005, 5)
    for i in range(330):
        u = hasard.uniform(0.3, 1.04)
        k = min(int(u * 6), 5)
        p = axe[k].lerp(axe[k + 1], min(u * 6 - k, 1.0)) + V((hasard.gauss(0, 0.07), hasard.gauss(0, 0.15), hasard.gauss(0.03, 0.09)))
        une_feuille(bm, p, V((hasard.uniform(-0.6, 0.6), hasard.uniform(-0.6, 0.6), 1)).normalized(), 0.11, hasard)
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
    objet("OBJ_Verre_Projecteur", bm, [M["verre_projecteur"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    boite(bm, V((p.x, 0.25, p.z + 0.45)), (0.4, 0.3, 0.02), rot=Matrix.Rotation(math.radians(30), 4, "X"))
    objet("SET_Panneau_Solaire", bm, [M["vitre"]], sans_collision=1)


def foret(M):
    """Derrière la clôture, la forêt : des sapins serrés, quelques arbres nus et
    tordus, des buissons ; et les arbres du voisin, à droite. Décor, sans ombre :
    seul le jardin joue."""
    hasard = random.Random(7)
    troncs, verts = bmesh.new(), bmesh.new()
    for (x, y, h) in SAPINS[:15]:
        sapin(troncs, verts, x, y, -0.15, h, hasard)
    for (x, y, h) in SAPINS[15:]:                                             # chez le voisin
        sapin(troncs, verts, x, y, 0.0, h, hasard)
    # Trois arbres morts, à la lisière.
    for (x, y, h) in [(-0.4, 13.9, 4.6), (2.2, 13.9, 5.4), (8.3, 13.7, 4.2)]:
        tronc = tordue((x, y, -0.2), (x + hasard.uniform(-0.6, 0.6), y + 0.3, h), 7, 0.16, hasard)
        tige(troncs, tronc, 0.14, 0.02, 9)
        for i in range(2, 7):
            for _ in range(2):
                a = hasard.uniform(0, math.tau)
                l = (8 - i) * 0.24
                bout = tronc[i] + V((math.cos(a) * l, math.sin(a) * l * 0.6, l * hasard.uniform(0.2, 0.8)))
                branche = tordue(tronc[i], bout, 4, 0.08, hasard)
                tige(troncs, branche, 0.045, 0.008, 6)
                tige(troncs, [branche[2], branche[2] + V((hasard.uniform(-0.4, 0.4), 0.1, hasard.uniform(0.15, 0.5)))], 0.016, 0.004, 5)
    objet("SET_Foret_Troncs", troncs, [M["ecorce"]], lisse=True, sans_collision=1, sans_ombre=1)
    o = objet("SET_Foret_Sapins", verts, [M["sapin"]], sans_collision=1, sans_ombre=1)
    pieds = [V((x, y, 0)) for x, y, _h in SAPINS]
    _normales(o, lambda p: (lambda d: V((d.x, d.y, 0.7)))(min((V((p.x, p.y, 0)) - q for q in pieds), key=lambda d: d.length).normalized()))
    boules = []
    for i in range(17):
        x = -4.0 + i * 1.0 + hasard.uniform(-0.3, 0.3)
        r = hasard.uniform(0.4, 0.72)
        recul = hasard.uniform(0, 0.6)
        # Face au portillon, une percée : à la fin, on y voit le corps, puis l'œil.
        if not 2.6 < x < 5.2:
            boules.append(((x, Y_CLOTURE + 1.55 + recul, r * 0.55 - 0.15), (r, 0.42, r * 0.85)))
    masse("SET_Foret_Sous_Bois", M, boules, 230, 0.15, hasard, "feuilles_sombres", -0.3, sans_ombre=1)


def details(M):
    """Ce qui habille sans jouer (sans ombre, sans collision) : soubassement,
    fenêtres à petits carreaux, volets à lattes, gouttière, plante grimpante,
    pots. Pas de flaques sur la pelouse : des taches sombres sur le sol se
    liraient comme des ombres."""
    L, H = LARGEUR, HAUTEUR_FACADE
    hasard = random.Random(17)
    muet = {"sans_collision": 1, "sans_ombre": 1}
    vitres, cadres, volets, pierres = (bmesh.new() for _ in range(4))
    fenetres = [(-2.6, -1.4, 0.9, 2.2), (1.4, 2.6, 0.9, 2.2), (9.3, 10.3, 0.9, 2.2),
                (-2.6, -1.4, 3.3, 4.6), (1.4, 2.6, 3.3, 4.6), (5.4, 6.7, 3.3, 4.6), (9.3, 10.3, 3.3, 4.6)]
    for (xa, xb, za, zb) in fenetres:
        xm, zm, l, h = (xa + xb) / 2, (za + zb) / 2, xb - xa, zb - za
        boite(vitres, V((xm, 0.01, zm)), (l, 0.02, h))
        for (ca, cb, da, db) in [(xa - 0.06, xa, za, zb), (xb, xb + 0.06, za, zb), (xa - 0.06, xb + 0.06, zb, zb + 0.06), (xa, xb, za - 0.03, za + 0.03)]:
            boite(cadres, V(((ca + cb) / 2, 0.035, (da + db) / 2)), (cb - ca, 0.07, db - da))
        boite(cadres, V((xm, 0.034, zm)), (0.055, 0.066, h))                                # le montant
        for k in (1, 2):                                                                    # les petits bois
            boite(cadres, V((xm, 0.027, za + h * k / 3)), (l, 0.05, 0.022))
        for sx in (-1, 1):
            boite(cadres, V((xm + sx * l / 4, 0.026, zm)), (0.02, 0.048, h))
        boite(pierres, V((xm, 0.08, za - 0.08)), (l + 0.3, 0.16, 0.08))                      # l'appui
        boite(pierres, V((xm, 0.022, zb + 0.15)), (l + 0.34, 0.044, 0.18))                   # le linteau
        for sx in (-1, 1):                                                                   # les volets, ouverts
            x = xm + sx * (l / 2 + 0.08 + l / 4)
            for dx in (-1, 1):
                boite(volets, V((x + dx * (l / 4 - 0.03), 0.035, zm)), (0.055, 0.035, h))
            for z in (za + 0.035, zm, zb - 0.035):
                boite(volets, V((x, 0.035, z)), (l / 2 - 0.02, 0.035, 0.07))
            n = 20
            for k in range(n):
                z = za + 0.08 + (h - 0.16) * (k + 0.5) / n
                if abs(z - zm) > 0.05:
                    boite(volets, V((x, 0.034, z)), (l / 2 - 0.1, 0.01, 0.05), rot=Matrix.Rotation(math.radians(35), 4, "X"))
    # Le soubassement, en pierres inégales, coupé à la porte ; les chaînes d'angle.
    x0, x1, _h = PORTE
    for (xa, xb) in ((-6.9, x0 - 0.1), (x1 + 0.1, L + 0.9)):
        for rang, (za, zb) in enumerate(((0.0, 0.2), (0.2, 0.42))):
            x = xa - 0.2 * rang
            while x < xb:
                l = hasard.uniform(0.28, 0.55)
                a, b = max(x, xa), min(x + l, xb)
                if b - a > 0.05:
                    e = hasard.uniform(0.018, 0.035)
                    boite(pierres, V(((a + b) / 2, e / 2, (za + zb) / 2)), (b - a - 0.014, e, zb - za - 0.014))
                x += l
    for k in range(int(2.2 / 0.24)):                                                       # autour de la porte
        for (x, s) in ((x0 - 0.08, -1), (x1 + 0.08, 1)):
            l = 0.26 if k % 2 else 0.17
            boite(pierres, V((x + s * l / 2, 0.018, 0.12 + 0.24 * k)), (l, 0.036, 0.226))
    boite(pierres, V(((x0 + x1) / 2, 0.022, 2.3)), (1.5, 0.044, 0.2))
    objet("SET_Fenetres", vitres, [M["vitre_facade"]], **muet)
    objet("SET_Fenetres_Cadres", cadres, [M["M_Plinthe"]], **muet)
    objet("SET_Volets", volets, [M["volet"]], **muet)
    objet("SET_Facade_Pierres", pierres, [M["pierre"]], **muet)
    # La gouttière, au bord du toit, et la descente, à gauche.
    bm = bmesh.new()
    cylindre(bm, V((L / 2 - 3.0, 0.62, H - 0.02)), 0.07, 0.07, L + 8.0, rot=orienter(V((1, 0, 0))), seg=10)
    tige(bm, [(-0.35, 0.6, H - 0.02), (-0.35, 0.3, H - 0.2), (-0.35, 0.09, H - 0.45), (-0.35, 0.09, 0.2), (-0.35, 0.2, 0.08)], 0.045, 0.045, 10)
    for z in (0.8, 2.4, 4.0):
        cylindre(bm, V((-0.35, 0.09, z)), 0.056, 0.056, 0.04, seg=10)
    objet("SET_Gouttiere", bm, [M["zinc"]], lisse=True, **muet)
    # Une plante grimpante, du pied du mur jusque sous les fenêtres de l'étage.
    tiges, feuil, fleurs = bmesh.new(), bmesh.new(), bmesh.new()
    for k in range(9):
        p = V((3.55 + hasard.uniform(-0.1, 0.1), 0.035, 0.0))
        cap = hasard.uniform(-0.5, 0.75)
        pts = [p.copy()]
        for i in range(hasard.randint(13, 20)):
            p = p + V((0.2 * math.sin(cap), 0.0, 0.2 * math.cos(cap)))
            cap = cap * 0.86 + hasard.uniform(-0.34, 0.38)
            if p.x < 2.95 or p.x > 5.3 or p.z > 4.9:
                break
            pts.append(p.copy())
            for _ in range(7 + i // 2):
                une_feuille(feuil, p + V((hasard.gauss(0, 0.13), hasard.uniform(0.0, 0.07), hasard.gauss(0, 0.13))),
                            V((hasard.uniform(-0.7, 0.3), 1, hasard.uniform(-0.2, 0.7))).normalized(), 0.105, hasard)
            if i > 5 and hasard.random() < 0.3:                                              # des grappes pâles
                for j in range(9):
                    ellipsoide(fleurs, p + V((hasard.gauss(0, 0.02), 0.08, -0.03 * j)), (0.024 * (1 - j / 12),) * 3, seg=5, anneaux=3)
        if len(pts) > 2:
            tige(tiges, pts, 0.026, 0.006, 6)
    objet("SET_Glycine_Tiges", tiges, [M["ecorce"]], lisse=True, **muet)
    _normales(objet("SET_Glycine_Feuilles", feuil, [M["feuilles"]], **muet), lambda p: V((-0.3, 1, 0.5)))
    objet("SET_Glycine_Fleurs", fleurs, [M["fleurs"]], lisse=True, **muet)
    # Deux pots, à gauche du perron, leurs plantes couchées par le vent.
    pots, plante = bmesh.new(), bmesh.new()
    for (x, y, r, h) in ((4.72, 0.24, 0.12, 0.22), (4.42, 0.2, 0.09, 0.16)):
        cylindre(pots, V((x, y, h / 2)), r * 0.72, r, h, seg=16)
        cylindre(pots, V((x, y, h - 0.02)), r * 1.12, r * 1.12, 0.04, seg=16)
        for k in range(70):
            a, u = hasard.uniform(0, math.tau), hasard.random()
            p = V((x + math.cos(a) * r * u * 1.3 - 0.1 * u, y + math.sin(a) * r * u * 1.3, h + hasard.uniform(0.0, 0.2) * (1.2 - u * 0.6)))
            une_feuille(plante, p, V((math.cos(a), math.sin(a), 0.8)).normalized(), 0.075, hasard)
    objet("SET_Pots", pots, [M["terre_cuite"]], lisse=True)
    _normales(objet("SET_Pots_Plantes", plante, [M["feuilles"]], **muet), lambda p: V((-0.2, 0.3, 1)))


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
    chariot(M)
    jeux(M)
    etendoir(M)
    parterres(M)
    nain(M)
    niche(M)
    haie(M)
    cloture(M)
    palissade(M)
    arbre(M)
    projecteur(M)
    foret(M)
    details(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[jardin] enregistré :", SORTIE, len(bpy.data.objects), "objets,",
          sum(len(o.data.loop_triangles) or sum(len(f.vertices) - 2 for f in o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), "triangles")


if __name__ == "__main__":
    construire()
