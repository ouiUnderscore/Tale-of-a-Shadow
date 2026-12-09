"""Flaque d'ombre du joueur : modèle détaillé, yeux et animation d'attente.

Remplace la flaque simple de build_test_room.py (même empreinte : rayon 0,5 m,
à plat dans le plan du sol, avant du personnage vers +Y Blender = -Z Godot).

    blender --background --factory-startup --python blender/build_shadow_blob.py

Écrit :
    assets/models/shadow_blob.glb   flaque + yeux + animation « idle »
    blender/shadow_blob.blend       source

Hiérarchie (les noms sont utilisés par scripts/player/shadow_controller.gd) :
    ShadowBlob            maillage d'encre (clés de forme « Respire »)
      ShadowEyes          pivot piloté par le code (peur, saut)
        ShadowEye_L/R     animés : clignement, coup d'œil

L'animation « idle » (4 s, en boucle) : respiration de la flaque, coup d'œil
à gauche puis à droite, clignement. Le bord ondulant, la coulée, le saut et
l'écrasement restent faits par le shader ink_blob.gdshader.
"""
import math
import os
import random

import bmesh
import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_GLB = os.path.join(ROOT, "assets", "models", "shadow_blob.glb")
OUT_BLEND = os.path.join(ROOT, "blender", "shadow_blob.blend")

random.seed(7)

BASE_R = 0.5          # rayon moyen (BLOB_DIAMETER = 1 m côté Godot)
EPAISSEUR = 0.03      # bombé au centre
RINGS = 22
SEGMENTS = 96
FPS = 24
DUREE = 96            # 4 s


def reset():
    bpy.ops.wm.read_homefile(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = DUREE


def uv_plan(me, axes=(0, 1)):
    """UV planes (Godot en a besoin pour générer les tangentes à l'import)."""
    uv = me.uv_layers.new(name="UVMap")
    for loop in me.loops:
        co = me.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = (co[axes[0]] + 0.5, co[axes[1]] + 0.5)


def materiau_encre():
    m = bpy.data.materials.new("M_Shadow_Ink")
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0.004, 0.004, 0.007, 1)
    b.inputs["Roughness"].default_value = 0.08
    return m


def materiau_yeux():
    m = bpy.data.materials.new("M_Shadow_Eyes")
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0.78, 0.86, 1.0, 1)
    b.inputs["Emission Color"].default_value = (0.78, 0.86, 1.0, 1)
    b.inputs["Emission Strength"].default_value = 2.5
    b.inputs["Roughness"].default_value = 0.3
    return m


# --------------------------------------------------------------------------
# Flaque
# --------------------------------------------------------------------------

HARMONIQUES = [(3, 0.055, random.uniform(0, 6.28)),
               (5, 0.04, random.uniform(0, 6.28)),
               (8, 0.02, random.uniform(0, 6.28)),
               (13, 0.008, random.uniform(0, 6.28))]
# Coulures : quelques lobes étroits qui débordent du contour.
COULURES = [(random.uniform(0, 6.28), random.uniform(0.05, 0.09), random.uniform(0.18, 0.3))
            for _ in range(4)]


def rayon(a):
    r = BASE_R * (1 + sum(amp * math.sin(k * a + ph) for k, amp, ph in HARMONIQUES))
    for ac, amp, largeur in COULURES:
        d = math.atan2(math.sin(a - ac), math.cos(a - ac))
        r += amp * math.exp(-(d / largeur) ** 2 * 4)
    return r


def hauteur(x, y, t):
    """Profil : dôme bas avec ménisque arrondi au bord, bosse de « tête » à l'avant."""
    dome = EPAISSEUR * (1 - t * t) ** 0.55
    tete = 0.028 * math.exp(-((x / 0.17) ** 2 + ((y - 0.13) / 0.14) ** 2))
    return dome + tete * (1 - t) ** 0.5 + 0.002


def construire_flaque(m_ink):
    bm = bmesh.new()
    centre = bm.verts.new((0, 0, hauteur(0, 0, 0)))
    anneaux = []
    for i in range(1, RINGS + 1):
        t = i / RINGS
        t_geo = 1 - (1 - t) ** 1.6          # anneaux resserrés vers le bord (ménisque)
        anneau = []
        for j in range(SEGMENTS):
            a = 2 * math.pi * j / SEGMENTS
            r = rayon(a) * t_geo
            x, y = r * math.cos(a), r * math.sin(a)
            anneau.append(bm.verts.new((x, y, hauteur(x, y, t_geo))))
        anneaux.append(anneau)
    for j in range(SEGMENTS):
        bm.faces.new((centre, anneaux[0][j], anneaux[0][(j + 1) % SEGMENTS]))
    for i in range(RINGS - 1):
        a, b = anneaux[i], anneaux[i + 1]
        for j in range(SEGMENTS):
            k = (j + 1) % SEGMENTS
            bm.faces.new((a[j], b[j], b[k], a[k]))
    # Bord : on rabat le dernier anneau au ras du sol.
    for v in anneaux[-1]:
        v.co.z = 0.001

    # Gouttelettes satellites, dans le même maillage (le shader les déforme
    # avec la flaque).
    for _ in range(5):
        a = random.uniform(0, 2 * math.pi)
        d = rayon(a) + random.uniform(0.05, 0.14)
        s = random.uniform(0.025, 0.05)
        cx, cy = d * math.cos(a), d * math.sin(a)
        res = bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=8, radius=s)
        for v in res["verts"]:
            v.co.x += cx
            v.co.y += cy
            v.co.z = max(0.001, v.co.z * 0.35 + s * 0.12)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("ShadowBlob")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(m_ink)
    uv_plan(me)
    obj = bpy.data.objects.new("ShadowBlob", me)
    bpy.context.scene.collection.objects.link(obj)

    # Clé de forme « Respire » : le dôme se gonfle, le bord se rétracte un peu.
    obj.shape_key_add(name="Basis")
    respire = obj.shape_key_add(name="Respire")
    for i, v in enumerate(me.vertices):
        co = v.co
        r = math.hypot(co.x, co.y)
        t = min(1.0, r / BASE_R)
        k = respire.data[i]
        k.co.x = co.x * (1 - 0.025 * t)
        k.co.y = co.y * (1 - 0.025 * t)
        k.co.z = co.z * (1 + 0.45 * (1 - t))
    return obj


# --------------------------------------------------------------------------
# Yeux
# --------------------------------------------------------------------------

OEIL_L = 0.046      # demi-largeur
OEIL_H = 0.026      # hauteur de la paupière haute
OEIL_BOMBE = 0.010  # relief vers l'avant


def contour_oeil(u, cote):
    """Amande : paupière haute ronde, bas plus plat, coins pointus,
    coin extérieur relevé. u dans [-1, 1] ; renvoie (haut, bas)."""
    base = 1 - u * u
    haut = OEIL_H * base ** 0.75
    bas = -OEIL_H * 0.45 * base ** 1.1
    releve = 0.010 * u * cote
    return haut + releve, bas + releve


def construire_oeil(nom, m_eye, parent, cote):
    bm = bmesh.new()
    nu, nv = 24, 8
    grille = []
    for i in range(nu + 1):
        u = -1 + 2 * i / nu
        haut, bas = contour_oeil(u, cote)
        col = []
        for j in range(nv + 1):
            t = j / nv
            z = bas + (haut - bas) * t
            # Bombé : maximal au centre de l'amande.
            w = math.sin(math.pi * t) * (1 - u * u) ** 0.5
            col.append(bm.verts.new((u * OEIL_L, OEIL_BOMBE * w, z)))
        grille.append(col)
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((grille[i][j], grille[i + 1][j], grille[i + 1][j + 1], grille[i][j + 1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    # Ordre x puis z : normale vers -Y ; on la retourne vers l'avant (+Y).
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(m_eye)
    uv_plan(me, axes=(0, 2))
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    o.parent = parent
    o.location = (0.068 * cote, 0.0, 0.0)
    # Légèrement tournés vers l'extérieur, pour suivre la courbe de la tête.
    o.rotation_euler = (0.0, 0.0, math.radians(-14 * cote))
    return o


def construire_yeux(blob, m_eye):
    pivot = bpy.data.objects.new("ShadowEyes", None)
    bpy.context.scene.collection.objects.link(pivot)
    pivot.parent = blob
    # Sur la bosse de tête, inclinés vers l'avant et le haut (vers la caméra).
    pivot.location = (0.0, 0.15, hauteur(0, 0.15, 0.3) + 0.012)
    pivot.rotation_euler = (math.radians(55), 0.0, 0.0)
    g = construire_oeil("ShadowEye_L", m_eye, pivot, -1)
    d = construire_oeil("ShadowEye_R", m_eye, pivot, 1)
    return pivot, g, d


# --------------------------------------------------------------------------
# Animation « idle »
# --------------------------------------------------------------------------

def cle(cible, chemin, frame, valeur, index=-1):
    if index >= 0:
        getattr(cible, chemin)[index] = valeur
        cible.keyframe_insert(chemin, index=index, frame=frame)
    else:
        setattr(cible, chemin, valeur)
        cible.keyframe_insert(chemin, frame=frame)


def vers_nla(id_data, nom="idle"):
    ad = id_data.animation_data
    action = ad.action
    for fc in action.fcurves if hasattr(action, "fcurves") else []:
        for kp in fc.keyframe_points:
            kp.interpolation = "BEZIER"
    piste = ad.nla_tracks.new()
    piste.name = nom
    piste.strips.new(nom, int(action.frame_range[0]), action)
    ad.action = None


def animer(blob, yeux):
    # Respiration : 0 -> 1 -> 0 sur 4 s.
    k = blob.data.shape_keys.key_blocks["Respire"]
    for f, v in ((1, 0.0), (48, 1.0), (DUREE, 0.0)):
        cle(k, "value", f, v)
    vers_nla(blob.data.shape_keys)

    for oeil in yeux:
        base_x = oeil.location.x
        # Coup d'œil à gauche puis à droite.
        for f, dx in ((1, 0), (14, 0), (20, -0.014), (32, -0.014), (38, 0.012),
                      (50, 0.012), (56, 0), (DUREE, 0)):
            cle(oeil, "location", f, base_x + dx, index=0)
        # Clignement (frames 70-76), et un petit second à 80-84.
        for f, s in ((1, 1), (69, 1), (72, 0.08), (76, 1), (80, 1), (82, 0.15),
                     (84, 1), (DUREE, 1)):
            cle(oeil, "scale", f, s, index=2)
        vers_nla(oeil)


# --------------------------------------------------------------------------

def exporter(objets):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets:
        o.select_set(True)
    os.makedirs(os.path.dirname(OUT_GLB), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        use_selection=True,
        export_apply=False,          # garder les clés de forme
        export_morph=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_lights=False,
        export_cameras=False,
    )


def main():
    reset()
    blob = construire_flaque(materiau_encre())
    pivot, g, d = construire_yeux(blob, materiau_yeux())
    animer(blob, (g, d))
    bpy.context.scene.frame_set(1)
    exporter([blob, pivot, g, d])
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    print(f"OK: {OUT_GLB}")


if __name__ == "__main__":
    main()
