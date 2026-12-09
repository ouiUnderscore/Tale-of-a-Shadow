"""Esprit d'encre (forme humanoïde de l'ombre) : une seule surface, squelette.

Remplace l'assemblage de pièces de build_test_room.py par un personnage
modelé et skinné. Direction : petite silhouette d'enfant voûtée, grosse
capuche dont la pointe retombe dans le dos, creux du visage d'où sortent deux
yeux en fente, bras trop longs aux doigts fins, cape courte effilochée qui
goutte. Avant du personnage : +Y Blender (-Z Godot). Hauteur ~1,15 m
(mis à l'échelle ×1,4 par spirit_animator.gd).

    blender --background --factory-startup --python blender/build_shadow_spirit.py

Écrit :
    assets/models/shadow_spirit.glb
    blender/shadow_spirit.blend

Os (utilisés par scripts/player/spirit_animator.gd) :
    Hips > Spine > Neck > Head > Hood_1 > Hood_2
    Spine > UpperArm_L/R > Forearm_L/R > Hand_L/R
    Hips > Thigh_L/R > Shin_L/R > Foot_L/R
Maillages : Spirit_Body (corps + capuche), Spirit_Cape, Spirit_Eye_L/R
(attachés à l'os Head).
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_GLB = os.path.join(ROOT, "assets", "models", "shadow_spirit.glb")
OUT_BLEND = os.path.join(ROOT, "blender", "shadow_spirit.blend")

random.seed(11)
V = Vector


# --------------------------------------------------------------------------
# Squelette de référence (pose de repos = pose modelée, voûtée, genoux pliés)
# --------------------------------------------------------------------------

def sym(p, s):
    return V((p[0] * s, p[1], p[2]))


P = {
    "hips": V((0, 0.0, 0.48)),
    "spine": V((0, 0.015, 0.62)),
    "chest": V((0, 0.065, 0.735)),
    "neck": V((0, 0.125, 0.815)),
    "head": V((0, 0.165, 0.925)),
    "head_top": V((0, 0.19, 1.06)),
    "hood_1": V((0, 0.03, 0.99)),
    "hood_2": V((0, -0.09, 0.95)),
    "hood_3": V((0, -0.18, 0.85)),
    "hood_tip": V((0, -0.21, 0.73)),
}
COTE = {
    "shoulder": V((0.115, 0.07, 0.77)),
    "elbow": V((0.175, 0.10, 0.56)),
    "wrist": V((0.205, 0.13, 0.37)),
    "hand": V((0.21, 0.145, 0.32)),
    "hip": V((0.07, 0.0, 0.47)),
    "knee": V((0.085, 0.085, 0.27)),
    "ankle": V((0.08, -0.005, 0.065)),
    "toe": V((0.08, 0.085, 0.018)),
}
for nom, p in COTE.items():
    P[nom + "_L"] = sym(p, -1)
    P[nom + "_R"] = sym(p, 1)

# (nom, tête, queue, parent)
OS = [
    ("Hips", "hips", "spine", None),
    ("Spine", "spine", "chest", "Hips"),
    ("Neck", "chest", "neck", "Spine"),
    ("Head", "neck", "head_top", "Neck"),
    ("Hood_1", "hood_1", "hood_2", "Head"),
    ("Hood_2", "hood_2", "hood_tip", "Hood_1"),
]
for c in ("L", "R"):
    OS += [
        (f"UpperArm_{c}", f"shoulder_{c}", f"elbow_{c}", "Spine"),
        (f"Forearm_{c}", f"elbow_{c}", f"wrist_{c}", f"UpperArm_{c}"),
        (f"Hand_{c}", f"wrist_{c}", f"hand_{c}", f"Forearm_{c}"),
        (f"Thigh_{c}", f"hip_{c}", f"knee_{c}", "Hips"),
        (f"Shin_{c}", f"knee_{c}", f"ankle_{c}", f"Thigh_{c}"),
        (f"Foot_{c}", f"ankle_{c}", f"toe_{c}", f"Shin_{c}"),
    ]


def reset():
    bpy.ops.wm.read_homefile(use_empty=True)


def materiau(nom, couleur, rough, emission=0.0):
    m = bpy.data.materials.new(nom)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*couleur, 1)
    b.inputs["Roughness"].default_value = rough
    if emission:
        b.inputs["Emission Color"].default_value = (*couleur, 1)
        b.inputs["Emission Strength"].default_value = emission
    return m


def lier(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def figer(obj, nom):
    """Applique la pile de modificateurs (sans opérateur) et remplace le maillage."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
    me.name = nom
    obj.modifiers.clear()
    old = obj.data
    obj.data = me
    bpy.data.meshes.remove(old)


# --------------------------------------------------------------------------
# Corps : graphe de squelette + modificateur Skin, fondu par remaillage voxel
# --------------------------------------------------------------------------

def graphe_corps():
    pts, rayons, aretes = [], [], []

    def pt(p, r):
        pts.append(V(p))
        rayons.append(r)
        return len(pts) - 1

    def chaine(points, r0, r1, depuis=None, n=4):
        """Relie les points en interpolant n sous-points par segment."""
        prec = depuis
        total = (len(points) - 1) * n
        k = 0
        for a, b in zip(points, points[1:]):
            for i in range(n):
                t = k / total
                p = a.lerp(b, i / n)
                k += 1
                # Le premier point coïncide avec le sommet de départ : pas
                # d'arête de longueur nulle (le modificateur Skin casse).
                if prec is not None and (p - pts[prec]).length < 1e-6:
                    continue
                idx = pt(p, r0 + (r1 - r0) * t)
                if prec is not None:
                    aretes.append((prec, idx))
                prec = idx
        idx = pt(points[-1], r1)
        aretes.append((prec, idx))
        return idx

    # Tronc voûté, ventre creux, épaules étroites.
    bassin = pt(P["hips"], 0.075)
    torse = chaine([P["hips"], P["spine"], P["chest"]], 0.075, 0.08, bassin)
    # Le cou monte jusque dans la tête (la tête-capuche est un volume à part).
    chaine([P["chest"], P["neck"], P["head"]], 0.07, 0.05, torse, n=3)
    for c in ("L", "R"):
        s = -1 if c == "L" else 1
        epaule = chaine([P["chest"], P[f"shoulder_{c}"]], 0.06, 0.042, torse, n=2)
        poignet = chaine([P[f"shoulder_{c}"], P[f"elbow_{c}"], P[f"wrist_{c}"]],
                         0.038, 0.024, epaule, n=5)
        # Main : paume plate, quatre doigts longs et fins, légèrement crochus.
        paume = chaine([P[f"wrist_{c}"], P[f"hand_{c}"]], 0.026, 0.022, poignet, n=2)
        for i, ecart in enumerate((-0.028, -0.009, 0.01, 0.026)):
            longueur = (0.085, 0.1, 0.095, 0.07)[i]
            base = P[f"hand_{c}"] + V((ecart * s * 0.6, 0.012, -0.004))
            milieu = base + V((ecart * s * 0.5, 0.02, -longueur * 0.55))
            bout = base + V((ecart * s * 0.7, 0.04, -longueur))
            chaine([base, milieu, bout], 0.011, 0.007, paume, n=3)
        # Pouce, vers l'avant.
        base = P[f"hand_{c}"] + V((-0.018 * s, 0.02, 0.02))
        chaine([base, base + V((-0.01 * s, 0.045, -0.03))], 0.011, 0.007, paume, n=3)
        # Jambes maigres, genoux pliés, sur la pointe des pieds.
        hanche = chaine([P["hips"], P[f"hip_{c}"]], 0.07, 0.055, bassin, n=2)
        cheville = chaine([P[f"hip_{c}"], P[f"knee_{c}"], P[f"ankle_{c}"]],
                          0.052, 0.024, hanche, n=6)
        chaine([P[f"ankle_{c}"], P[f"toe_{c}"]], 0.026, 0.016, cheville, n=3)
    return pts, rayons, aretes


def objet_skin(nom, pts, rayons, aretes, niveaux=2):
    """Maillage figé d'un graphe (Skin + Subdivision)."""
    me = bpy.data.meshes.new(nom)
    me.from_pydata([tuple(p) for p in pts], aretes, [])
    obj = lier(bpy.data.objects.new(nom, me))
    obj.modifiers.new("Skin", "SKIN").use_smooth_shade = True
    for i, sv in enumerate(me.skin_vertices[0].data):
        sv.radius = (rayons[i], rayons[i])
    me.skin_vertices[0].data[0].use_root = True
    obj.modifiers.new("Sub", "SUBSURF").levels = niveaux
    figer(obj, nom)
    return obj


def graphe_capuche():
    """Pointe de la capuche : part du haut de la tête, retombe dans le dos."""
    pts = [P["head"] + V((0, -0.02, 0.05)), P["hood_1"], P["hood_2"], P["hood_3"], P["hood_tip"]]
    rs = [0.13, 0.115, 0.075, 0.042, 0.012]
    fins, rayons = [], []
    for (a, b), (ra, rb) in zip(zip(pts, pts[1:]), zip(rs, rs[1:])):
        for i in range(4):
            fins.append(a.lerp(b, i / 4))
            rayons.append(ra + (rb - ra) * i / 4)
    fins.append(pts[-1])
    rayons.append(rs[-1])
    return fins, rayons, [(i, i + 1) for i in range(len(fins) - 1)]


def ellipsoide(nom, centre, rayons_xyz):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=1.0)
    for v in bm.verts:
        v.co = V((v.co.x * rayons_xyz[0], v.co.y * rayons_xyz[1], v.co.z * rayons_xyz[2])) + centre
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    return lier(bpy.data.objects.new(nom, me))


def fusionner(objs, nom):
    """Réunit plusieurs maillages en un seul objet (le remaillage voxel en
    fera l'union)."""
    bm = bmesh.new()
    for o in objs:
        bm.from_mesh(o.data)
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    for o in objs:
        bpy.data.objects.remove(o)
    return lier(bpy.data.objects.new(nom, me))


def construire_corps(m_ink):
    corps = objet_skin("TMP_Corps", *graphe_corps())
    capuche = objet_skin("TMP_Capuche", *graphe_capuche())
    # Tête-capuche : gros volume rond, un peu plus large que haut.
    tete = ellipsoide("TMP_Tete", P["head"] + V((0, 0.0, 0.01)), (0.155, 0.15, 0.14))
    # Bord de capuche qui avance au-dessus du visage.
    visiere = ellipsoide("TMP_Visiere", P["head"] + V((0, 0.06, 0.06)), (0.135, 0.11, 0.075))
    obj = fusionner([corps, capuche, tete, visiere], "Spirit_Body")

    rem = obj.modifiers.new("Fondre", "REMESH")
    rem.mode = "VOXEL"
    rem.voxel_size = 0.0045
    rem.use_smooth_shade = True
    # Creux du visage : une poche ovale sous le bord de la capuche.
    creux = ellipsoide("TMP_Creux", P["head"] + V((0, 0.15, -0.025)), (0.105, 0.08, 0.085))
    boo = obj.modifiers.new("Creux", "BOOLEAN")
    boo.operation = "DIFFERENCE"
    boo.object = creux
    boo.solver = "EXACT"
    lisse = obj.modifiers.new("Lisse", "SMOOTH")
    lisse.factor = 0.6
    lisse.iterations = 6
    dec = obj.modifiers.new("Alleger", "DECIMATE")
    dec.ratio = 0.15
    figer(obj, "Spirit_Body")
    bpy.data.objects.remove(creux)
    # Le booléen laisse un emplacement de matériau vide : un seul, l'encre.
    obj.data.materials.clear()
    obj.data.materials.append(m_ink)
    for p in obj.data.polygons:
        p.use_smooth = True
        p.material_index = 0
    return obj


# --------------------------------------------------------------------------
# Cape courte effilochée (épaules -> mi-cuisse), bas en coulures
# --------------------------------------------------------------------------

def construire_cape(m_ink):
    bm = bmesh.new()
    segs, rangs = 48, 14
    haut_z, bas_z = 0.80, 0.40
    coulures = [(random.uniform(0, 2 * math.pi), random.uniform(0.04, 0.15),
                 random.uniform(0.08, 0.2)) for _ in range(14)]

    def longueur(a):
        extra = 0.0
        for ac, amp, w in coulures:
            d = math.atan2(math.sin(a - ac), math.cos(a - ac))
            extra += amp * math.exp(-(d / w) ** 2 * 3)
        return extra + 0.015 * math.sin(a * 7)

    grille = []
    for i in range(rangs + 1):
        t = i / rangs
        rang = []
        for j in range(segs):
            a = 2 * math.pi * j / segs
            z = haut_z + (bas_z - longueur(a) - haut_z) * t
            # Rayon : serré au cou, s'évase sur les épaules puis tombe.
            r = 0.07 + 0.075 * math.sin(min(1.0, t * 2.2) * math.pi / 2) + 0.03 * t
            rx = r * (1.25 - 0.15 * t)      # plus large que profond
            ry = r * 0.95
            # Ouverte devant, sous le menton : on décale l'avant vers le haut.
            avant = max(0.0, math.sin(a))
            z += 0.10 * avant ** 6 * t
            y = math.sin(a) * ry + 0.065 - 0.03 * t   # suit le dos voûté
            rang.append(bm.verts.new((math.cos(a) * rx, y, z)))
        grille.append(rang)
    for i in range(rangs):
        for j in range(segs):
            k = (j + 1) % segs
            bm.faces.new((grille[i][j], grille[i][k], grille[i + 1][k], grille[i + 1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("Spirit_Cape")
    bm.to_mesh(me)
    bm.free()
    obj = lier(bpy.data.objects.new("Spirit_Cape", me))
    sol = obj.modifiers.new("Epaisseur", "SOLIDIFY")
    sol.thickness = 0.008
    sub = obj.modifiers.new("Sub", "SUBSURF")
    sub.levels = 1
    figer(obj, "Spirit_Cape")
    obj.data.materials.append(m_ink)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


# --------------------------------------------------------------------------
# Yeux en fente, inclinés (regard inquiet)
# --------------------------------------------------------------------------

def construire_oeil(nom, m_eye, cote):
    bm = bmesh.new()
    nu, nv = 20, 6
    grille = []
    for i in range(nu + 1):
        u = -1 + 2 * i / nu
        base = 1 - u * u
        haut = 0.011 * base ** 0.7 + 0.006 * u * cote
        bas = -0.006 * base ** 1.2 + 0.006 * u * cote
        col = []
        for j in range(nv + 1):
            t = j / nv
            z = bas + (haut - bas) * t
            w = math.sin(math.pi * t) * base ** 0.5
            col.append(bm.verts.new((u * 0.036, 0.006 * w, z)))
        grille.append(col)
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((grille[i][j], grille[i][j + 1], grille[i + 1][j + 1], grille[i + 1][j]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(m_eye)
    return lier(bpy.data.objects.new(nom, me))


# --------------------------------------------------------------------------
# Armature et poids
# --------------------------------------------------------------------------

def construire_armature():
    arm_data = bpy.data.armatures.new("SpiritRig")
    arm = lier(bpy.data.objects.new("SpiritRig", arm_data))
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for nom, t, q, parent in OS:
        b = arm_data.edit_bones.new(nom)
        b.head = P[t]
        b.tail = P[q]
        b.roll = 0.0
        if parent:
            b.parent = arm_data.edit_bones[parent]
            b.use_connect = (arm_data.edit_bones[parent].tail - b.head).length < 1e-4
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def dist_segment(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def pondérer(obj, arm, exclus=()):
    """Poids par distance aux os (inverse puissance 6, 3 os au plus).
    Les os trop loin du plus proche sont écartés : la main qui pend près du
    genou ne prend rien à la cuisse."""
    os_ = [(n, P[t], P[q]) for n, t, q, _ in OS if n not in exclus]
    groupes = {n: obj.vertex_groups.new(name=n) for n, _, _ in os_}
    for v in obj.data.vertices:
        d = sorted(((dist_segment(v.co, a, b), n) for n, a, b in os_))
        dmin = d[0][0]
        cand = [(dd, n) for dd, n in d[:3] if dd <= dmin * 1.5 + 0.012]
        ws = [(1.0 / (dd + 0.004) ** 6, n) for dd, n in cand]
        tot = sum(w for w, _ in ws)
        for w, n in ws:
            groupes[n].add([v.index], w / tot, "REPLACE")
    mod = obj.modifiers.new("Rig", "ARMATURE")
    mod.object = arm
    obj.parent = arm


def attacher_os(obj, arm, os_nom, monde):
    obj.parent = arm
    obj.parent_type = "BONE"
    obj.parent_bone = os_nom
    bpy.context.view_layer.update()
    obj.matrix_world = monde


# --------------------------------------------------------------------------

def exporter(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_skins=True,
        export_animations=False,
        export_lights=False,
        export_cameras=False,
    )


def main():
    reset()
    m_ink = materiau("M_Spirit_Ink", (0.006, 0.006, 0.012), 0.15)
    m_eye = materiau("M_Spirit_Eyes", (0.8, 0.88, 1.0), 0.3, emission=3.0)
    corps = construire_corps(m_ink)
    cape = construire_cape(m_ink)
    arm = construire_armature()
    pondérer(corps, arm)
    # La cape suit le tronc et les cuisses, pas les bras ni la capuche.
    pondérer(cape, arm, exclus=[n for n, *_ in OS
                               if n.startswith(("UpperArm", "Forearm", "Hand", "Hood", "Head",
                                                "Shin", "Foot"))])
    yeux = []
    for c, s in (("L", -1), ("R", 1)):
        oeil = construire_oeil(f"Spirit_Eye_{c}", m_eye, s)
        pos = P["head"] + V((0.042 * s, 0.087, -0.012))
        rot = Matrix.Rotation(math.radians(14 * s), 4, "Z") @ Matrix.Rotation(math.radians(-8), 4, "X")
        attacher_os(oeil, arm, "Head", Matrix.Translation(pos) @ rot)
        yeux.append(oeil)
    exporter([arm, corps, cape, *yeux])
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    print(f"OK: {OUT_GLB} ({len(corps.data.polygons)} faces corps, "
          f"{len(cape.data.polygons)} faces cape)")


if __name__ == "__main__":
    main()
