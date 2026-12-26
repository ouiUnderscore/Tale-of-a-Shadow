"""L'ombre debout (26/12) : une petite créature encapuchonnée, une seule surface, squelette.

Remplace build_shadow_spirit.py. Direction choisie avec la planche
docs/screens/2026-12-26_ombre_creature_essai.jpg (A) : grosse tête, capuche à deux
pointes qui font des oreilles, petit corps, pattes de bête pliées en arrière, moufles,
et une écharpe roulée autour du cou (ses deux pans au vent sont faits dans le jeu,
scripts/ombre/echarpe_ombre.gd). Avant du personnage : +Y Blender (-Z Godot).

    blender --background --factory-startup --python blender/build_shadow_creature.py

Écrit : assets/models/shadow_creature.glb et blender/shadow_creature.blend

Le corps est décrit par des volumes (distances signées) fondus entre eux : la même
description donne la surface, ses normales et le poids de chaque os.

Os (scripts/player/spirit_animator.gd) :
    Hips > Spine > Neck > Head > Ear_1_L/R > Ear_2_L/R
    Spine > UpperArm_L/R > Forearm_L/R > Hand_L/R
    Hips > Thigh_L/R > Shin_L/R > Foot_L/R   (Foot : du jarret aux doigts)
Les bras gardent les directions de l'ancien corps : les poses déjà écrites tombent juste.
Maillages : Spirit_Body, Spirit_Face (le noir sous la capuche), Spirit_Scarf,
Spirit_Eye_L/R (attachés à Head).
"""
import math
import os

import bpy
import numpy as np
import openvdb
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_GLB = os.path.join(ROOT, "assets", "models", "shadow_creature.glb")
OUT_BLEND = os.path.join(ROOT, "blender", "shadow_creature.blend")
V = Vector

# --- Squelette (pose de repos) ----------------------------------------------------
P = {
    "hips": V((0, -0.005, 0.385)), "spine": V((0, 0.005, 0.47)), "chest": V((0, 0.012, 0.575)),
    "neck": V((0, 0.012, 0.655)), "head_top": V((0, 0.01, 0.96)),
}
COTE = {
    "shoulder": V((0.115, 0.005, 0.59)), "elbow": V((0.157, 0.026, 0.442)),
    "wrist": V((0.179, 0.048, 0.305)), "hand": V((0.183, 0.058, 0.245)),
    "hip": V((0.068, 0.0, 0.365)), "knee": V((0.085, 0.078, 0.245)),
    "ankle": V((0.082, -0.05, 0.135)), "toe": V((0.092, 0.035, 0.032)),
    "ear": V((0.1, -0.03, 0.915)), "ear_mid": V((0.148, -0.05, 1.045)), "ear_tip": V((0.168, -0.085, 1.155)),
}
for nom, p in COTE.items():
    P[nom + "_L"] = V((-p.x, p.y, p.z))
    P[nom + "_R"] = p.copy()
OS = [("Hips", "hips", "spine", None), ("Spine", "spine", "chest", "Hips"),
      ("Neck", "chest", "neck", "Spine"), ("Head", "neck", "head_top", "Neck")]
for c in ("L", "R"):
    OS += [(f"UpperArm_{c}", f"shoulder_{c}", f"elbow_{c}", "Spine"),
           (f"Forearm_{c}", f"elbow_{c}", f"wrist_{c}", f"UpperArm_{c}"),
           (f"Hand_{c}", f"wrist_{c}", f"hand_{c}", f"Forearm_{c}"),
           (f"Thigh_{c}", f"hip_{c}", f"knee_{c}", "Hips"),
           (f"Shin_{c}", f"knee_{c}", f"ankle_{c}", f"Thigh_{c}"),
           (f"Foot_{c}", f"ankle_{c}", f"toe_{c}", f"Shin_{c}"),
           (f"Ear_1_{c}", f"ear_{c}", f"ear_mid_{c}", "Head"),
           (f"Ear_2_{c}", f"ear_mid_{c}", f"ear_tip_{c}", f"Ear_1_{c}")]


# Le corps est modelé les bras écartés (sinon ils se soudent aux hanches), puis les bras
# sont rabattus dans la pose de repos.
ECARTE = math.radians(48)
BRAS = {}
for c, s in (("L", -1), ("R", 1)):
    o = P["shoulder_" + c]
    BRAS[c] = Matrix.Translation(o) @ Matrix.Rotation(-ECARTE * s, 4, "Y") @ Matrix.Translation(-o)
M = dict(P)
for nom in ("elbow", "wrist", "hand"):
    for c in ("L", "R"):
        M[f"{nom}_{c}"] = BRAS[c] @ P[f"{nom}_{c}"]


# --- Volumes ----------------------------------------------------------------------
def ell(c, r):
    c, r = np.array(c, "f4"), np.array(r, "f4")

    def f(p):
        q = p - c
        k0 = np.sqrt(((q / r) ** 2).sum(-1))
        k1 = np.sqrt(((q / r ** 2) ** 2).sum(-1)) + 1e-6
        return k0 * (k0 - 1) / k1
    return f


def cap(a, b, ra, rb):
    a, b = np.array(a, "f4"), np.array(b, "f4")
    d = b - a

    def f(p):
        t = np.clip(((p - a) @ d) / float(d @ d), 0, 1)
        return np.sqrt(((p - a - d * t[..., None]) ** 2).sum(-1)) - (ra + (rb - ra) * t)
    return f


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def moufle(c):
    """Paume ronde, trois doigts courts un peu pointus, un pouce."""
    p, u = M["wrist_" + c], (M["hand_" + c] - M["wrist_" + c]).normalized()
    s = -1 if c == "L" else 1
    w = BRAS[c].to_3x3() @ V((0.35 * s, 1, 0)).normalized()        # les doigts en éventail, vus de côté
    n = f"Hand_{c}"
    L = [(n, ell(p + u * 0.022, (0.042, 0.047, 0.047)), 0.02)]
    for e in (-0.026, 0.0, 0.026):
        L.append((n, cap(p + u * 0.032 + w * e, p + u * 0.09 + w * e * 1.5, 0.019, 0.0135), 0.018))
    L.append((n, cap(p + u * 0.012, p + u * 0.045 + BRAS[c].to_3x3() @ V((-0.03 * s, 0.035, 0)), 0.018, 0.013), 0.016))
    return L


def patte(c):
    p, n = P["toe_" + c], f"Foot_{c}"
    s = -1 if c == "L" else 1
    u = V((0.14 * s, 1, 0)).normalized()
    w = V((u.y, -u.x, 0))
    L = [(n, ell(p, (0.043, 0.05, 0.033)), 0.022)]
    for e in (-0.026, 0.0, 0.026):
        L.append((n, cap(p + u * 0.02 + w * e, p + u * 0.062 + w * e * 1.2 - V((0, 0, 0.006)), 0.0195, 0.0165), 0.014))
    return L


def pieces():
    """(os, volume, rondeur de la soudure) : dans l'ordre où on les fond."""
    L = [("Spine", ell((0, 0.01, 0.53), (0.112, 0.092, 0.11)), 0.01),
         ("Hips", ell((0, -0.012, 0.405), (0.118, 0.104, 0.098)), 0.07),
         ("Neck", cap((0, 0.01, 0.58), (0, 0.01, 0.68), 0.07, 0.07), 0.05)]
    for c in ("L", "R"):
        q = lambda n: M[f"{n}_{c}"]
        L += [(f"Thigh_{c}", cap(q("hip"), q("knee"), 0.07, 0.05), 0.045),
              (f"Shin_{c}", cap(q("knee"), q("ankle"), 0.05, 0.03), 0.02),
              (f"Foot_{c}", cap(q("ankle"), q("toe"), 0.03, 0.032), 0.02), *patte(c),
              (f"UpperArm_{c}", cap(q("shoulder"), q("elbow"), 0.042, 0.038), 0.035),
              (f"Forearm_{c}", cap(q("elbow"), q("wrist"), 0.038, 0.047), 0.02), *moufle(c)]
    # La capuche : ronde, le bord qui avance, deux pointes.
    L += [("Head", ell((0, 0, 0.8), (0.218, 0.205, 0.2)), 0.02),
          ("Head", ell((0, 0.09, 0.79), (0.188, 0.14, 0.163)), 0.06)]
    for c in ("L", "R"):
        q = lambda n: M[f"{n}_{c}"]
        L += [(f"Ear_1_{c}", cap(q("ear"), q("ear_mid"), 0.082, 0.05), 0.07),
              (f"Ear_2_{c}", cap(q("ear_mid"), q("ear_tip"), 0.05, 0.012), 0.03)]
    return L


CREUX = ell((0, 0.235, 0.775), (0.166, 0.13, 0.134))
VISAGE = ell((0, 0.045, 0.785), (0.185, 0.15, 0.165))


def corps(p):
    d = None
    for _, f, k in PIECES:
        e = f(p)
        d = e if d is None else smin(d, e, k)
    return -smin(-d, CREUX(p), 0.03)


def tours_echarpe():
    """L'écharpe, roulée deux fois autour du cou, un peu de travers."""
    L = []
    for k, (z, ep, r) in enumerate(((0.632, 0.041, 0.118), (0.674, 0.035, 0.106))):
        pts = [V((math.cos(a) * r, math.sin(a) * r * 0.95 + 0.008,
                  z + 0.012 * math.sin(a * 2 + k * 2) - 0.018 * math.sin(a)))
               for a in (i * math.tau / 16 for i in range(17))]
        L += [cap(a, b, ep * (1 + 0.13 * math.sin(i * 2.1 + k)), ep * (1 + 0.13 * math.sin((i + 1) * 2.1 + k)))
              for i, (a, b) in enumerate(zip(pts, pts[1:]))]
    return L


def echarpe(p):
    d = None
    for i, f in enumerate(TOURS):
        e = f(p)
        d = e if d is None else smin(d, e, 0.01)
    return d


PIECES = pieces()
TOURS = tours_echarpe()


# --- Maillages --------------------------------------------------------------------
def surface(nom, f, bas, haut, pas, garde, mat):
    """La surface d'un volume : allégée, avec les vraies normales du volume."""
    n = [int((h - b) / pas) + 1 for b, h in zip(bas, haut)]
    ax = [b + pas * np.arange(k) for b, k in zip(bas, n)]
    grille = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype("f4")
    g = openvdb.FloatGrid()
    g.copyFromArray(np.stack([f(t) for t in grille]).astype("f4"))
    pts, tri, quad = g.convertToPolygons(0.0, 0.0)
    me = bpy.data.meshes.new(nom)
    me.from_pydata((np.array(pts) * pas + np.array(bas)).tolist(), [],
                   [list(map(int, q)) for q in quad] + [list(map(int, q)) for q in tri])
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("Alleger", "DECIMATE")
    m.ratio = garde
    neuf = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o.modifiers.clear()
    o.data = neuf
    neuf.name = nom
    neuf.materials.append(mat)
    neuf.polygons.foreach_set("use_smooth", [True] * len(neuf.polygons))
    co = sommets(neuf)
    e = 0.004
    no = np.stack([f(co + d) - f(co - d) for d in np.eye(3, dtype="f4") * e], -1)
    no /= np.maximum(np.linalg.norm(no, axis=1, keepdims=True), 1e-9)
    neuf.normals_split_custom_set_from_vertices(no.tolist())
    neuf.update()
    return o, no


def sommets(me):
    co = np.empty(len(me.vertices) * 3, "f4")
    me.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def peser(o, arm, poids):
    """`poids` : {os: tableau par sommet}. Quatre os au plus, somme 1."""
    noms = list(poids)
    W = np.stack([poids[n] for n in noms], 1)
    seuil = np.sort(W, 1)[:, -min(4, W.shape[1])][:, None]
    W = np.where((W >= seuil) & (W > 0.02), W, 0)
    W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    for i, n in enumerate(noms):
        g = o.vertex_groups.new(name=n)
        for v in np.nonzero(W[:, i])[0]:
            g.add([int(v)], float(W[v, i]), "REPLACE")
    o.modifiers.new("Rig", "ARMATURE").object = arm
    o.parent = arm


def rabattre(o, no, poids):
    """Les bras écartés du modelage reviennent le long du corps."""
    co = sommets(o.data)
    W = sum(poids.values())
    neuf, n2 = co.copy(), no.copy()
    for c in ("L", "R"):
        w = sum(poids[f"{n}_{c}"] for n in ("UpperArm", "Forearm", "Hand")) / W
        R = np.array(BRAS[c].inverted(), "f4")
        neuf += w[:, None] * (co @ R[:3, :3].T + R[:3, 3] - co)
        n2 += w[:, None] * (no @ R[:3, :3].T - no)
    o.data.vertices.foreach_set("co", neuf.ravel())
    n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
    o.data.normals_split_custom_set_from_vertices(n2.tolist())
    o.data.update()


def poids_corps(co):
    d = {}
    for n, f, _ in PIECES:
        e = f(co)
        d[n] = np.minimum(d[n], e) if n in d else e
    # Le creux du visage appartient à la tête : ses bords sont loin de tout volume.
    d["Head"] = np.minimum(d["Head"], np.abs(CREUX(co)))
    m = np.minimum.reduce(list(d.values()))
    W = {n: np.exp(-(e - m) / 0.012) for n, e in d.items()}
    # Une patte ne tire pas sur l'autre, ni un bras sur la hanche.
    for n in W:
        if n.endswith("_L"):
            W[n] = np.where(co[:, 0] < 0, W[n], 0)
        elif n.endswith("_R"):
            W[n] = np.where(co[:, 0] > 0, W[n], 0)
    return W


def materiau(nom, couleur, rough, emission=0.0):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*couleur, 1)
    b.inputs["Roughness"].default_value = rough
    if emission:
        b.inputs["Emission Color"].default_value = (*couleur, 1)
        b.inputs["Emission Strength"].default_value = emission
    return m


def armature():
    d = bpy.data.armatures.new("SpiritRig")
    arm = bpy.data.objects.new("SpiritRig", d)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for nom, t, q, parent in OS:
        b = d.edit_bones.new(nom)
        b.head, b.tail, b.roll = P[t], P[q], 0.0
        if parent:
            b.parent = d.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def oeil(nom, s, mat, arm):
    """Une place pour l'œil : sa forme vient du jeu (shaders/oeil.gdshader)."""
    me = bpy.data.meshes.new(nom)
    n = 20
    me.from_pydata([(math.cos(i * math.tau / n) * 0.034, 0, math.sin(i * math.tau / n) * 0.05) for i in range(n)],
                   [], [list(range(n))])
    me.materials.append(mat)
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    o.parent, o.parent_type, o.parent_bone = arm, "BONE", "Head"
    bpy.context.view_layer.update()
    o.matrix_world = Matrix.Translation((0.068 * s, 0.194, 0.785)) @ Matrix.Rotation(math.radians(-16 * s), 4, "Z")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    encre = materiau("M_Spirit_Ink", (0.006, 0.006, 0.012), 0.35)
    noir = materiau("M_Spirit_Face", (0.0, 0.0, 0.0), 1.0)
    tissu = materiau("M_Spirit_Scarf", (0.02, 0.02, 0.035), 0.9)
    yeux = materiau("M_Spirit_Eyes", (0.8, 0.88, 1.0), 0.3, 3.0)
    arm = armature()
    c, no = surface("Spirit_Body", corps, (-0.45, -0.24, -0.02), (0.45, 0.26, 1.19), 0.0075, 0.17, encre)
    poids = poids_corps(sommets(c.data))
    rabattre(c, no, poids)
    peser(c, arm, poids)
    f, _ = surface("Spirit_Face", VISAGE, (-0.2, -0.12, 0.6), (0.2, 0.21, 0.96), 0.014, 0.35, noir)
    peser(f, arm, {"Head": np.ones(len(f.data.vertices))})
    e, _ = surface("Spirit_Scarf", echarpe, (-0.2, -0.18, 0.56), (0.2, 0.19, 0.75), 0.0075, 0.2, tissu)
    z = np.clip((sommets(e.data)[:, 2] - 0.63) / 0.09, 0, 1)
    peser(e, arm, {"Neck": 1 - 0.45 * z, "Head": 0.45 * z})
    for nom, s in (("L", -1), ("R", 1)):
        oeil(f"Spirit_Eye_{nom}", s, yeux, arm)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_format="GLB", use_selection=True, export_apply=False,
                              export_skins=True, export_animations=False)
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    for o in (c, f, e):
        o.data.calc_loop_triangles()
        # Un volume positif : la surface est bien tournée vers dehors.
        vol = sum(V(o.data.vertices[t.vertices[0]].co).dot(V(o.data.vertices[t.vertices[1]].co).cross(
            o.data.vertices[t.vertices[2]].co)) for t in o.data.loop_triangles) / 6
        print("OK", o.name, len(o.data.loop_triangles), "triangles, volume", round(vol, 4))


if __name__ == "__main__":
    main()
