"""Le linge plié des trois tiroirs ouverts du bureau, dans la chambre.

    blender -b --python tools/blender/linge_tiroirs.py

Écrit assets/levels/chambre/linge_tiroirs.glb, aux coordonnées de la pièce : la chambre
(scripts/levels/chambre.gd, `_ouvrir_les_tiroirs`) le pose tel quel. Clair, pour que le
dessus de chaque tiroir se lise comme une marche vers le bureau.
Repère Blender : le devant des tiroirs est vers -Y ; Godot = (x, z, -y).
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Vector as V, noise

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(os.path.dirname(os.path.dirname(ICI)), "assets", "levels", "chambre", "linge_tiroirs.glb")
FOND = 3.40                    # le caisson commence là
X0, X1 = 4.552, 4.853          # entre les deux côtés
# Ouverture (m), fond du tiroir, dessus du linge. Les mêmes ouvertures que `TIROIRS_OUVERTS`.
TIROIRS = [(0.26, 0.048, 0.214), (0.17, 0.275, 0.444), (0.08, 0.505, 0.676)]
COULEURS = {
    "blanc": (0.80, 0.82, 0.86), "ciel": (0.46, 0.60, 0.78), "creme": (0.80, 0.72, 0.56),
    "rose": (0.74, 0.42, 0.40), "sauge": (0.48, 0.62, 0.52),
}


def matieres():
    r = {}
    for nom, c in COULEURS.items():
        m = bpy.data.materials.new("M_Linge_" + nom)
        m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        p.inputs["Base Color"].default_value = (*c, 1.0)
        p.inputs["Roughness"].default_value = 0.95
        r[nom] = m
    return r


def objet(nom, bm, mats):
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for f in me.polygons:
        f.use_smooth = True
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def pli(bm, a, b, graine, rayures=0):
    """Un vêtement plié : un coussin plat de `a` à `b`, le bord rond devant (la pliure)."""
    nx, ny, nz = 14, 10, 4
    c, d = (a + b) / 2, (b - a) / 2
    r = min(d.z, d.y * 0.6)
    pts = {}

    def point(i, j, k):
        if (i, j, k) not in pts:
            u = V((2 * i / nx - 1, 2 * j / ny - 1, 2 * k / nz - 1))
            p = V((u.x * d.x, u.y * d.y, u.z * d.z))
            # Bords arrondis, puis un peu de mou.
            q = V((max(min(p.x, d.x - r), r - d.x), max(min(p.y, d.y - r), r - d.y), 0.0))
            v = p - q
            if v.length > 1e-6 and max(abs(v.x), abs(v.y), abs(v.z)) > 0:
                v = v.normalized() * max(abs(v.x), abs(v.y), abs(v.z))
            p = c + q + v
            m = noise.noise_vector(p * 22.0 + V((graine, 0, 0)))
            p += V((m.x * 0.0025, m.y * 0.003, m.z * 0.0035 * (1.0 if u.z > 0 else 0.3)))
            pts[i, j, k] = bm.verts.new(p)
        return pts[i, j, k]

    for axe, (na, nb, nc) in enumerate(((nx, ny, nz), (ny, nz, nx), (nz, nx, ny))):
        for cote in (0, nc):
            for i in range(na):
                for j in range(nb):
                    def s(i, j):
                        t = [0, 0, 0]
                        t[axe], t[(axe + 1) % 3], t[(axe + 2) % 3] = i, j, cote
                        return point(*t)
                    q = [s(i, j), s(i + 1, j), s(i + 1, j + 1), s(i, j + 1)]
                    f = bm.faces.new(q if cote else q[::-1])
                    if rayures:
                        x = (f.calc_center_median().x - a.x) / (b.x - a.x)
                        f.material_index = int(x * rayures) % 2


def tas(nom, x0, x1, ouverture, bas, haut, etages, M, graine):
    """Quelques vêtements pliés l'un sur l'autre, le dernier à `haut`."""
    ep = (haut - bas) / len(etages)
    for k, (coul, bis) in enumerate(etages):
        rnd = random.Random(graine * 10 + k)
        bm = bmesh.new()
        jeu = 0.004
        a = V((x0 + rnd.uniform(0, jeu), FOND - ouverture + 0.024 + rnd.uniform(0, jeu * 2), bas + k * ep))
        b = V((x1 - rnd.uniform(0, jeu), FOND - 0.004, bas + (k + 1) * ep - 0.001))
        pli(bm, a, b, graine * 7.3 + k, 8 if bis else 0)
        objet(f"SET_Linge_{nom}_{k}", bm, [M[coul]] + ([M[bis]] if bis else []))


def chaussette(nom, chemin, rayon, M, coul, bis):
    """Un tube plat le long de `chemin`, rayé, qui pend par-dessus la façade."""
    bm = bmesh.new()
    n, seg = len(chemin), 10
    anneaux = []
    for i, p in enumerate(chemin):
        t = (chemin[min(i + 1, n - 1)] - chemin[max(i - 1, 0)]).normalized()
        large = V((1, 0, 0))
        fin = t.cross(large).normalized()
        k = math.sin(min(i + 0.6, n - 1 - i + 0.6, 2.2) / 2.2 * math.pi / 2)
        anneaux.append([bm.verts.new(p + large * math.cos(w) * rayon * k + fin * math.sin(w) * rayon * 0.32 * k)
                        for w in (2 * math.pi * j / seg for j in range(seg))])
    for i in range(n - 1):
        for j in range(seg):
            f = bm.faces.new((anneaux[i][j], anneaux[i][(j + 1) % seg], anneaux[i + 1][(j + 1) % seg], anneaux[i + 1][j]))
            f.material_index = (i // 2) % 2
    bm.faces.new(anneaux[0][::-1])
    bm.faces.new(anneaux[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    objet(nom, bm, [M[coul], M[bis]])


def courbe(points, n):
    """Une ligne souple qui passe par les points (Catmull-Rom)."""
    p = [points[0], *points, points[-1]]
    r = []
    for i in range(n):
        u = i / (n - 1) * (len(points) - 1)
        k = min(int(u), len(points) - 2)
        t = u - k
        a, b, c, d = p[k], p[k + 1], p[k + 2], p[k + 3]
        r.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return r


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M = matieres()
    m = (X0 + X1) / 2
    (o1, b1, h1), (o2, b2, h2), (o3, b3, h3) = TIROIRS
    tas("1G", X0, m - 0.002, o1, b1, h1, [("sauge", None), ("creme", None), ("blanc", "ciel")], M, 1)
    tas("1D", m + 0.002, X1, o1, b1, h1, [("ciel", None), ("blanc", None), ("creme", None)], M, 2)
    tas("2G", X0, m + 0.03, o2, b2, h2, [("creme", None), ("sauge", None), ("blanc", None)], M, 3)
    tas("2D", m + 0.034, X1, o2, b2, h2, [("blanc", None), ("ciel", None), ("rose", "blanc")], M, 4)
    tas("3", X0, X1, o3, b3, h3, [("ciel", None), ("blanc", None), ("creme", None), ("blanc", "ciel")], M, 5)
    # Une chaussette pend du tiroir du haut (façade : 2 cm, dessus à 0,68), une autre de celui du bas.
    for nom, x, ouv, haut, long, c in (("Haut", 4.60, o3, 0.68, 0.105, ("rose", "blanc")), ("Bas", 4.80, o1, 0.22, 0.085, ("blanc", "sauge"))):
        y = FOND - ouv
        pts = [V((x, y + 0.055, haut + 0.004)), V((x, y + 0.012, haut + 0.010)), V((x, y - 0.012, haut - 0.004)),
               V((x + 0.002, y - 0.014, haut - long * 0.6)), V((x + 0.004, y - 0.016, haut - long)), V((x + 0.028, y - 0.018, haut - long - 0.022))]
        chaussette("SET_Linge_Chaussette_" + nom, courbe(pts, 20), 0.021, M, *c)
    # Un seul objet : cinq matières, cinq dessins, pas dix-huit.
    tout = list(bpy.data.objects)
    for o in tout:
        o.select_set(True)
    bpy.context.view_layer.objects.active = tout[0]
    bpy.ops.object.join()
    bpy.context.object.name = "SET_Bureau_Linge"
    bpy.ops.export_scene.gltf(filepath=SORTIE, export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
    print("LINGE", len(bpy.data.objects), "objets,", sum(len(o.data.polygons) for o in bpy.data.objects), "faces,", os.path.getsize(SORTIE) // 1024, "Ko")


main()
