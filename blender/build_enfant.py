"""L'enfant (26/12) : il dort dans un pyjama de renard, et c'est la forme de l'ombre.

Le corps est celui de build_shadow_creature.py, au même squelette et à la même taille :
la capuche à deux pointes, l'écharpe. Vus en noir, l'un est l'ombre de l'autre. Ici
s'ajoutent un visage endormi sous la capuche, une frange, deux mains nues, des jambes
d'enfant (elle a des pattes de bête) et les couleurs du pyjama. Pas de cou à voir : l'écharpe et la capuche le cachent.

    blender --background --factory-startup --python blender/build_enfant.py

Écrit : assets/models/enfant.glb et blender/enfant.blend
Les couleurs sont dans les sommets (attribut « Teinte ») : une seule matière par maillage.
Maillages : Enfant_Corps, Enfant_Visage, Enfant_Traits (yeux clos, bouche),
Enfant_Cheveux, Enfant_Echarpe. Posé et emporté par scripts/levels/enfant.gd.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_shadow_creature as creature
from build_shadow_creature import cap, ell, smin

OUT_GLB = os.path.join(creature.ROOT, "assets", "models", "enfant.glb")
OUT_BLEND = os.path.join(creature.ROOT, "blender", "enfant.blend")

ROUX = (0.50, 0.185, 0.062)
CREME = (0.74, 0.62, 0.47)
BRUN = (0.075, 0.034, 0.022)
PEAU = (0.74, 0.47, 0.35)
ROSE = (0.72, 0.27, 0.22)
CHEVEUX = (0.085, 0.040, 0.022)
LAINE = (0.30, 0.055, 0.050)

# --- Ce qui change du corps de l'ombre : les jambes et les mains -------------------
for c, s in (("L", -1), ("R", 1)):
    for nom, p in (("knee", (0.080, 0.026, 0.225)), ("ankle", (0.082, -0.008, 0.088)), ("toe", (0.090, 0.050, 0.036))):
        creature.P[f"{nom}_{c}"] = creature.M[f"{nom}_{c}"] = V((p[0] * s, p[1], p[2]))


def main_ronde(c):
    """Une petite main potelée : la paume, trois doigts ronds, le pouce."""
    s = -1 if c == "L" else 1
    p, u = creature.M["wrist_" + c], (creature.M["hand_" + c] - creature.M["wrist_" + c]).normalized()
    R = creature.BRAS[c].to_3x3()
    w = R @ V((0.35 * s, 1, 0)).normalized()
    n = f"Hand_{c}"
    L = [(n, ell(p + u * 0.024, (0.036, 0.040, 0.040)), 0.012)]
    for e, l in ((-0.023, 0.068), (0.0, 0.077), (0.023, 0.070)):
        L.append((n, cap(p + u * 0.034 + w * e, p + u * l + w * e * 1.2, 0.0155, 0.0145), 0.012))
    L.append((n, cap(p + u * 0.016, p + u * 0.040 + R @ V((-0.026 * s, 0.034, 0)), 0.0155, 0.0135), 0.012))
    return L


def pieces():
    L = [q for q in creature.pieces() if not q[0].startswith(("Hand", "Shin", "Foot"))]
    for c in ("L", "R"):
        q = lambda n: creature.M[f"{n}_{c}"]
        # La jambe du pyjama : large, froncée au-dessus du chausson.
        L += [(f"Shin_{c}", cap(q("knee"), q("ankle") + V((0, 0, 0.02)), 0.056, 0.054), 0.03),
              (f"Foot_{c}", ell(q("toe") - V((0, 0.012, 0.002)), (0.050, 0.074, 0.036)), 0.014), *main_ronde(c)]
    return L


creature.PIECES = pieces()

# --- Le visage : une boule pleine, les joues, un petit nez, le menton -------------
TETE = [(ell((0, 0.066, 0.782), (0.172, 0.146, 0.150)), 0.01),
        (ell((-0.082, 0.128, 0.735), (0.064, 0.062, 0.056)), 0.07),
        (ell((0.082, 0.128, 0.735), (0.064, 0.062, 0.056)), 0.07),
        (ell((0, 0.150, 0.690), (0.046, 0.040, 0.032)), 0.05),
        (ell((0, 0.214, 0.757), (0.017, 0.015, 0.0135)), 0.016)]


def visage(p):
    d = None
    for f, k in TETE:
        e = f(p)
        d = e if d is None else smin(d, e, k)
    return d


def meches():
    """La frange qui dépasse de la capuche : des mèches couchées sur le front."""
    L = []
    for x0, z0, x1, z1, gros in ((-0.105, 0.900, -0.128, 0.822, 0.024), (-0.055, 0.918, -0.088, 0.838, 0.029),
                                 (-0.005, 0.924, -0.036, 0.832, 0.031), (0.048, 0.920, 0.020, 0.846, 0.029),
                                 (0.092, 0.905, 0.078, 0.838, 0.026), (0.125, 0.880, 0.126, 0.815, 0.021)):
        pts = []
        for k in range(6):
            u = k / 5
            x, z = x0 + (x1 - x0) * u + 0.010 * math.sin(u * 3.0), z0 + (z1 - z0) * u
            # Posée sur le front : la profondeur vient du visage.
            y = 0.066 + 0.146 * math.sqrt(max(0.05, 1 - (x / 0.172) ** 2 - ((z - 0.782) / 0.150) ** 2))
            pts.append((V((x, y - 0.002, z)), gros * (1 - u) ** 0.8 + 0.004))
        L += [cap(a, b, ra, rb) for (a, ra), (b, rb) in zip(pts, pts[1:])]
    return L


MECHES = meches()


def cheveux(p):
    d = None
    for f in MECHES:
        e = f(p)
        d = e if d is None else smin(d, e, 0.008)
    return d


def poignets(p):
    """Le bord des manches, un bourrelet au poignet."""
    d = None
    for c in ("L", "R"):
        a = creature.M["wrist_" + c]
        u = (creature.M["hand_" + c] - a).normalized()
        e = cap(a - u * 0.012, a + u * 0.004, 0.0525, 0.0525)(p)
        d = e if d is None else np.minimum(d, e)
    return d


def corps(p):
    return smin(creature.corps(p), poignets(p), 0.012)


# --- Couleurs ---------------------------------------------------------------------
def teinter(o, c):
    """Couleurs par sommet (linéaires), portées par le glTF."""
    a = o.data.color_attributes.new("Teinte", "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", np.concatenate([c, np.ones((len(c), 1))], 1).astype("f4").ravel())
    o.data.color_attributes.active_color = a


def pas(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mele(c, autre, k):
    return c + (np.array(autre) - c) * k[:, None]


def couleurs_corps(co):
    """`co` : les sommets dans le modelage, bras écartés."""
    x, y, z = co.T
    c = np.tile(np.array(ROUX), (len(co), 1))
    # Le ventre, le tour du visage et l'intérieur des oreilles sont crème.
    ventre = ell((0, 0.10, 0.475), (0.085, 0.075, 0.115))(co)
    c = mele(c, CREME, 1 - pas(ventre, -0.006, 0.009))
    bord = np.abs(creature.CREUX(co))
    c = mele(c, CREME, (1 - pas(bord, 0.020, 0.033)) * (y > 0.08))
    for s in (-1, 1):
        dedans = cap(V((0.104 * s, 0.030, 0.945)), V((0.156 * s, -0.018, 1.085)), 0.036, 0.012)(co)
        c = mele(c, CREME, 1 - pas(dedans, -0.003, 0.009))
    # Le bout des oreilles et des pattes est brun.
    c = mele(c, BRUN, pas(z, 1.062, 1.082))
    c = mele(c, BRUN, 1 - pas(z, 0.066, 0.078))
    # Les mains nues.
    for m in ("L", "R"):
        a = creature.M["wrist_" + m]
        u = np.array((creature.M["hand_" + m] - a).normalized())
        le_long = (co - np.array(a)) @ u
        pres = np.linalg.norm(co - np.array(a) - le_long[:, None] * u, axis=1) < 0.1
        c = mele(c, PEAU, pas(le_long, 0.018, 0.023) * pres * (z > 0.3))
    return c


def couleurs_visage(co):
    c = np.tile(np.array(PEAU), (len(co), 1))
    for s in (-1, 1):
        d = np.linalg.norm(co - np.array((0.100 * s, 0.172, 0.732)), axis=1)
        c = mele(c, ROSE, 0.62 * np.exp(-(d / 0.034) ** 2))
    d = np.linalg.norm(co - np.array((0, 0.228, 0.757)), axis=1)
    return mele(c, ROSE, 0.35 * np.exp(-(d / 0.016) ** 2))


# --- Les traits, posés sur la peau --------------------------------------------------
def trait(points, r, bouts=0.35, cotes=8):
    """Un tube le long de `points`, effilé aux bouts : (sommets, faces)."""
    S, F = [], []
    n = len(points)
    for i, p in enumerate(points):
        t = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
        u = t.cross(V((0, 1, 0))).normalized()
        w = t.cross(u)
        k = r * (bouts + (1 - bouts) * math.sin(math.pi * i / (n - 1)) ** 0.5)
        S += [tuple(p + (u * math.cos(a) + w * math.sin(a)) * k) for a in (math.tau * c / cotes for c in range(cotes))]
    for i in range(n - 1):
        for c in range(cotes):
            a, b = i * cotes + c, i * cotes + (c + 1) % cotes
            F.append((a, b, b + cotes, a + cotes))
    F += [tuple(reversed(range(cotes))), tuple(range((n - 1) * cotes, n * cotes))]
    return S, F


def traits(tete, mat):
    me = tete.data
    arbre = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])

    def sur(x, z, leve=0.0012):
        loc, no, _, _ = arbre.ray_cast(V((x, 0.6, z)), V((0, -1, 0)))
        return loc + no * leve

    S, F = [], []

    def ajouter(points, r, bouts=0.35):
        s, f = trait(points, r, bouts)
        n = len(S)
        S.extend(s)
        F.extend(tuple(i + n for i in q) for q in f)

    for s in (-1, 1):
        # La paupière close, un arc qui pend ; trois cils côté tempe.
        arc = lambda u: (s * (0.074 + 0.034 * u), 0.777 - 0.0145 * (1 - u * u) + 0.004 * u)
        ajouter([sur(*arc(k / 7 - 1)) for k in range(15)], 0.0036)
        for u in (0.35, 0.68, 0.98):
            x, z = arc(u)
            ajouter([sur(x + s * 0.010 * q, z - 0.0135 * q) for q in (0, 0.5, 1)], 0.0022, 0.2)
        # Le sourcil, haut et léger.
        ajouter([sur(s * (0.072 + 0.022 * (k / 4 - 1)), 0.826 + 0.005 * (1 - (k / 4 - 1) ** 2)) for k in range(9)], 0.0022)
    # La bouche entrouverte.
    ajouter([sur(0.0135 * (k / 5 - 1), 0.7205 - 0.0045 * (1 - (k / 5 - 1) ** 2)) for k in range(11)], 0.0029)
    me = bpy.data.meshes.new("Enfant_Traits")
    me.from_pydata(S, [], F)
    me.polygons.foreach_set("use_smooth", [True] * len(F))
    me.materials.append(mat)
    o = bpy.data.objects.new("Enfant_Traits", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {n: creature.materiau(n, (1, 1, 1), r) for n, r in (
        ("M_Pyjama", 0.95), ("M_Peau", 0.6), ("M_Traits", 0.7), ("M_Cheveux", 0.6), ("M_Laine", 0.95))}
    arm = creature.armature()
    arm.name = "EnfantRig"

    c, no = creature.surface("Enfant_Corps", corps, (-0.45, -0.24, -0.02), (0.45, 0.26, 1.19), 0.006, 0.42, mats["M_Pyjama"])
    co = creature.sommets(c.data)
    teinter(c, couleurs_corps(co))
    poids = creature.poids_corps(co)
    creature.rabattre(c, no, poids)
    creature.peser(c, arm, poids)

    v, _ = creature.surface("Enfant_Visage", visage, (-0.2, -0.12, 0.6), (0.2, 0.26, 0.96), 0.006, 0.3, mats["M_Peau"])
    teinter(v, couleurs_visage(creature.sommets(v.data)))
    t = traits(v, mats["M_Traits"])
    teinter(t, np.tile(np.array((0.10, 0.035, 0.028)), (len(t.data.vertices), 1)))
    h, _ = creature.surface("Enfant_Cheveux", cheveux, (-0.2, 0.0, 0.76), (0.2, 0.28, 0.99), 0.005, 0.3, mats["M_Cheveux"])
    teinter(h, np.tile(np.array(CHEVEUX), (len(h.data.vertices), 1)))
    e, _ = creature.surface("Enfant_Echarpe", creature.echarpe, (-0.2, -0.18, 0.56), (0.2, 0.19, 0.75), 0.0075, 0.25, mats["M_Laine"])
    teinter(e, np.tile(np.array(LAINE), (len(e.data.vertices), 1)))
    for o in (v, t, h):
        creature.peser(o, arm, {"Head": np.ones(len(o.data.vertices))})
    z = np.clip((creature.sommets(e.data)[:, 2] - 0.63) / 0.09, 0, 1)
    creature.peser(e, arm, {"Neck": 1 - 0.45 * z, "Head": 0.45 * z})

    # La couleur des sommets passe par la matière, sinon le glTF ne la garde pas.
    for m in mats.values():
        nt = m.node_tree
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Teinte"
        nt.links.new(vc.outputs["Color"], next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_format="GLB", use_selection=True, export_apply=False,
                              export_skins=True, export_animations=False)
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    for o in (c, v, t, h, e):
        o.data.calc_loop_triangles()
        print("OK", o.name, len(o.data.loop_triangles), "triangles")


if __name__ == "__main__":
    main()
