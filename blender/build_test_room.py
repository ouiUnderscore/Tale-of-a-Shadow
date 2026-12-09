"""Génère les salles de test et la flaque d'ombre (le personnage joueur).

Usage (depuis la racine du dépôt) :
    blender --background --factory-startup --python blender/build_test_room.py

Produit :
    blender/test_room.blend           source éditable
    assets/models/test_room.glb       décor importé par Godot
    assets/models/test_room_2.glb     pièce 2, avec la lampe
    assets/models/test_room_3.glb     pièce 3, interactions
    assets/models/prop_*.glb          projecteur, caisse, interrupteur
    assets/models/shadow_blob.glb     flaque d'encre du joueur
    assets/models/shadow_spirit.glb   forme humanoïde (esprit d'encre)

Conventions d'import Godot :
    suffixe "-col"     -> mesh + StaticBody3D avec collision générée
    suffixe "-colonly" -> collision seule, pas de rendu
Unités : 1 unité Blender = 1 mètre Godot. Blender est en Z-up,
l'exporteur glTF convertit en Y-up.
"""

import math
import os
import random

import bmesh
import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS_DIR = os.path.join(ROOT, "assets", "models")
os.makedirs(MODELS_DIR, exist_ok=True)

# Dimensions de la pièce (mètres). L'ombre fait ~1 m de diamètre :
# la pièce et les meubles sont volontairement démesurés (DA "échelle exagérée").
ROOM_W = 16.0   # axe X
ROOM_D = 10.0   # axe Y (profondeur)
ROOM_H = 7.0
WALL_T = 0.4

random.seed(7)


# --------------------------------------------------------------------------
# Utilitaires
# --------------------------------------------------------------------------

def reset_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.collections):
        for block in list(coll):
            coll.remove(block)


def make_material(name, color, roughness=0.8, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


def new_collection(name):
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    return coll


def box(name, size, location, mat, coll, rotation_z=0.0):
    """Pavé dont `location` est le centre de la face du bas."""
    sx, sy, sz = size
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(0, 0, sz / 2), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    obj.rotation_euler.z = rotation_z
    coll.objects.link(obj)
    return obj


def cylinder(name, radius, depth, location, mat, coll, segments=24):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments,
                          radius1=radius, radius2=radius, depth=depth)
    bmesh.ops.translate(bm, vec=(0, 0, depth / 2), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    coll.objects.link(obj)
    return obj


# --------------------------------------------------------------------------
# Salle
# --------------------------------------------------------------------------

_MATS = {}


def room_materials():
    """Matériaux partagés par toutes les pièces (créés une seule fois)."""
    if not _MATS:
        # Palette sourde et froide : les seules couleurs chaudes sont les lumières.
        _MATS["floor"] = make_material("M_Floor_Planks", (0.09, 0.08, 0.075), roughness=0.85)
        _MATS["wall"] = make_material("M_Wall_Plaster", (0.12, 0.12, 0.13), roughness=0.95)
        _MATS["wood"] = make_material("M_Furniture_Wood", (0.10, 0.07, 0.05), roughness=0.7)
        _MATS["cloth"] = make_material("M_Cloth", (0.07, 0.07, 0.09), roughness=1.0)
        _MATS["metal"] = make_material("M_Lamp_Metal", (0.08, 0.08, 0.08), roughness=0.4, metallic=1.0)
        _MATS["shade"] = make_material("M_Lamp_Shade", (0.35, 0.25, 0.15), roughness=0.9)
        bulb = make_material("M_Lamp_Bulb", (1.0, 0.8, 0.5), roughness=0.3)
        bsdf = bulb.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Emission Color"].default_value = (1.0, 0.75, 0.45, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 8.0
        _MATS["bulb"] = bulb
    return _MATS


def build_room():
    """Pièce 1 : entièrement dans le noir, mobilier démesuré."""
    coll = new_collection("TestRoom")
    m = room_materials()
    build_shell(coll, m)
    m_wood, m_cloth = m["wood"], m["cloth"]
    hw, hd = ROOM_W / 2, ROOM_D / 2

    # Fenêtre condamnée sur le mur du fond (future source de lumière du jour).
    box("Window_Boards", (2.6, 0.12, 2.2), (3.5, hd - 0.06, 2.6), m_wood, coll)
    _furnish_room_1(coll, m_wood, m_cloth, hw)
    return coll


def build_shell(coll, m, window=None):
    """Sol, murs et plafond communs à toutes les pièces de test.

    window : (centre_x, largeur, bas, hauteur) pour percer le mur du fond.
    """
    m_floor, m_wall = m["floor"], m["wall"]
    hw, hd = ROOM_W / 2, ROOM_D / 2

    # Sol (dessus à z = 0). Il déborde de 6 m côté caméra pour que le bas
    # du plan ne tombe pas dans le vide ; le mur avant invisible bloque l'ombre.
    apron = 6.0
    box("Floor-col", (ROOM_W + 2 * WALL_T, ROOM_D + 2 * WALL_T + apron, 0.3),
        (0, -apron / 2, -0.3), m_floor, coll)

    # Murs : fond, gauche, droite. Le mur avant (côté caméra) est une
    # collision invisible pour garder la vue de côté dégagée.
    if window is None:
        box("Wall_Back-col", (ROOM_W + 2 * WALL_T, WALL_T, ROOM_H),
            (0, hd + WALL_T / 2, 0), m_wall, coll)
    else:
        _back_wall_with_window(coll, m_wall, window)
    # Les murs latéraux se prolongent sous les caméras (même débord que le sol)
    # pour que les plans en biais ne voient pas le vide.
    box("Wall_Left-col", (WALL_T, ROOM_D + apron, ROOM_H),
        (-hw - WALL_T / 2, -apron / 2, 0), m_wall, coll)
    box("Wall_Right-col", (WALL_T, ROOM_D + apron, ROOM_H),
        (hw + WALL_T / 2, -apron / 2, 0), m_wall, coll)
    box("Wall_Front-colonly", (ROOM_W + 2 * WALL_T, WALL_T, ROOM_H),
        (0, -hd - WALL_T / 2, 0), m_wall, coll)

    # Plafond légèrement penché : pièce "qui ne tient pas debout".
    ceiling = box("Ceiling", (ROOM_W + 2 * WALL_T, ROOM_D + 2 * WALL_T, 0.3),
                  (0, 0, ROOM_H), m_wall, coll)
    ceiling.rotation_euler.x = math.radians(3)


def _furnish_room_1(coll, m_wood, m_cloth, hw):
    # Mobilier démesuré, obstacles et futurs projecteurs d'ombre.
    # Table géante : plateau + 4 pieds.
    tx, ty = -3.5, 1.5
    box("Table_Top-col", (5.0, 3.0, 0.35), (tx, ty, 3.2), m_wood, coll)
    for ix in (-1, 1):
        for iy in (-1, 1):
            box(f"Table_Leg_{'L' if ix < 0 else 'R'}{'B' if iy > 0 else 'F'}-col",
                (0.35, 0.35, 3.2), (tx + ix * 2.2, ty + iy * 1.2, 0), m_wood, coll)

    # Caisse renversée (poussable plus tard).
    box("Crate-col", (2.0, 2.0, 2.0), (4.5, -1.5, 0), m_wood, coll,
        rotation_z=math.radians(18))

    # Pile de livres géants.
    z = 0.0
    for i, (h, rot) in enumerate([(0.5, 4), (0.45, -9), (0.55, 14)]):
        box(f"Book_{i}-col", (2.4, 1.7, h), (6.0, 3.2, z), m_cloth, coll,
            rotation_z=math.radians(rot))
        z += h

    # Bougeoir éteint posé au sol (future bougie).
    cylinder("Candle_Holder-col", 0.45, 0.25, (-6.0, -2.5, 0), m_wood, coll)
    cylinder("Candle", 0.18, 1.1, (-6.0, -2.5, 0.25),
             make_material("M_Wax", (0.25, 0.24, 0.22), roughness=0.6), coll)

    # Marqueur de sortie (porte entrouverte dans le mur de droite).
    box("Door_Frame", (0.2, 2.2, 4.2), (hw - 0.1, -2.0, 0), m_wood, coll)



def build_room_2():
    """Pièce 2 : une lampe géante éclaire le centre de la pièce.

    Le joueur part dans le noir à gauche et doit rejoindre la porte à droite.
    La flaque de lumière barre toute la profondeur de la pièce. Deux abris :
    - l'armoire couchée devant la lampe projette une longue ombre jusqu'au
      mur avant : c'est le chemin pour traverser ;
    - sous le tabouret géant, une île d'ombre au milieu de la lumière.
    """
    coll = new_collection("TestRoom2")
    m = room_materials()
    build_shell(coll, m)

    # Lampe sur pied démesurée. Le pied s'arrête sous l'ampoule : la SpotLight3D
    # Godot est placée entre les deux (z = 5,0), sinon le pied et l'ampoule
    # projetteraient leur ombre sur toute la pièce. Le pied et le socle ont une collision,
    # pas l'abat-jour (les rayons du capteur de lumière doivent passer).
    lx, ly = 0.0, 0.5
    cylinder("Lamp_Base-col", 0.8, 0.2, (lx, ly, 0), m["metal"], coll)
    cylinder("Lamp_Pole-col", 0.1, 4.2, (lx, ly, 0.2), m["metal"], coll)
    shade_mesh = bpy.data.meshes.new("Lamp_Shade")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=32,
                          radius1=1.5, radius2=0.7, depth=1.3)
    bmesh.ops.translate(bm, vec=(0, 0, 0.65), verts=bm.verts)
    # Double face : l'intérieur de l'abat-jour est visible depuis le sol.
    geom = bmesh.ops.duplicate(bm, geom=bm.faces[:])["geom"]
    bmesh.ops.reverse_faces(bm, faces=[g for g in geom if isinstance(g, bmesh.types.BMFace)])
    bm.to_mesh(shade_mesh)
    bm.free()
    shade_mesh.materials.append(m["shade"])
    shade = bpy.data.objects.new("Lamp_Shade", shade_mesh)
    shade.location = (lx, ly, 4.6)
    coll.objects.link(shade)
    bulb = bpy.data.meshes.new("Lamp_Bulb")
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=8, radius=0.2)
    bm.to_mesh(bulb)
    bm.free()
    bulb.materials.append(m["bulb"])
    bulb_obj = bpy.data.objects.new("Lamp_Bulb", bulb)
    bulb_obj.location = (lx, ly, 5.4)
    coll.objects.link(bulb_obj)

    # Repose-pied géant dans la lumière : assise basse (1 m) pour que son
    # ombre tombe sous lui, en île d'ombre au milieu de la lumière.
    sx, sy = -2.5, 1.5
    box("Stool_Seat-col", (2.4, 2.4, 0.3), (sx, sy, 1.0), m["wood"], coll,
        rotation_z=math.radians(10))
    for ix in (-1, 1):
        for iy in (-1, 1):
            box(f"Stool_Leg_{'L' if ix < 0 else 'R'}{'B' if iy > 0 else 'F'}-col",
                (0.25, 0.25, 1.0), (sx + ix * 0.95, sy + iy * 0.95, 0), m["wood"], coll,
                rotation_z=math.radians(10))

    # Armoire couchée entre la lampe et l'avant de la pièce : assez haute
    # (2,6 m) pour que son ombre atteigne le mur avant.
    box("Wardrobe-col", (4.0, 0.8, 2.6), (0.0, -2.0, 0), m["wood"], coll)

    # Malle au fond à droite, hors de la lumière directe.
    box("Trunk-col", (2.2, 1.4, 1.6), (4.5, 3.2, 0), m["cloth"], coll,
        rotation_z=math.radians(-12))

    # Porte de sortie à droite.
    box("Door_Frame", (0.2, 2.2, 4.2), (ROOM_W / 2 - 0.1, -2.0, 0), m["wood"], coll)
    return coll



def _back_wall_with_window(coll, m_wall, window):
    """Mur du fond en quatre morceaux autour d'une ouverture."""
    cx, w, z0, h = window
    hd = ROOM_D / 2
    y = hd + WALL_T / 2
    full_w = ROOM_W + 2 * WALL_T
    left_w = (cx - w / 2) + full_w / 2
    right_w = full_w / 2 - (cx + w / 2)
    box("Wall_Back_L-col", (left_w, WALL_T, ROOM_H), (-full_w / 2 + left_w / 2, y, 0), m_wall, coll)
    box("Wall_Back_R-col", (right_w, WALL_T, ROOM_H), (full_w / 2 - right_w / 2, y, 0), m_wall, coll)
    if z0 > 0:
        box("Wall_Back_Low-col", (w, WALL_T, z0), (cx, y, 0), m_wall, coll)
    box("Wall_Back_High-col", (w, WALL_T, ROOM_H - z0 - h), (cx, y, z0 + h), m_wall, coll)


WINDOW_3 = (3.0, 2.8, 2.4, 2.4)   # centre x, largeur, bas, hauteur


def build_room_3():
    """Pièce 3 : interactions.

    - fenêtre au fond, fermée par un volet coulissant (Shutter) : ouvert, il
      laisse entrer un faisceau de lumière du jour ;
    - lampe suspendue au centre, commandée par un interrupteur (prop séparé) ;
    - projecteur et caisse mobiles (props séparés) qu'on saisit pour les
      déplacer et changer les ombres.
    """
    coll = new_collection("TestRoom3")
    m = room_materials()
    build_shell(coll, m, window=WINDOW_3)
    cx, w, z0, h = WINDOW_3
    hd = ROOM_D / 2

    # Encadrement de fenêtre et volet (le volet est animé dans Godot ;
    # sa collision bloque aussi les rayons du capteur de lumière).
    for side in (-1, 1):
        box(f"Window_Jamb_{'L' if side < 0 else 'R'}", (0.15, 0.25, h + 0.3),
            (cx + side * (w / 2 + 0.075), hd - 0.12, z0 - 0.15), m["wood"], coll)
    box("Window_Sill", (w + 0.6, 0.45, 0.15), (cx, hd - 0.2, z0 - 0.15), m["wood"], coll)
    box("Shutter-col", (w + 0.1, 0.12, h + 0.1), (cx, hd - 0.32, z0 - 0.05), m["wood"], coll)

    # Lampe suspendue : fil + abat-jour + ampoule.
    box("Hanging_Wire", (0.04, 0.04, 1.5), (0, 0, ROOM_H - 1.5), m["metal"], coll)
    shade_mesh = bpy.data.meshes.new("Hanging_Shade")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=24, radius1=0.9, radius2=0.25, depth=0.7)
    geom = bmesh.ops.duplicate(bm, geom=bm.faces[:])["geom"]
    bmesh.ops.reverse_faces(bm, faces=[g for g in geom if isinstance(g, bmesh.types.BMFace)])
    bm.to_mesh(shade_mesh)
    bm.free()
    shade_mesh.materials.append(m["shade"])
    shade = bpy.data.objects.new("Hanging_Shade", shade_mesh)
    shade.location = (0, 0, ROOM_H - 1.5)
    coll.objects.link(shade)

    # Quelques meubles fixes pour avoir des ombres à observer.
    box("Bench-col", (3.5, 1.0, 1.2), (-3.5, 2.8, 0), m["wood"], coll)
    box("Door_Frame", (0.2, 2.2, 4.2), (ROOM_W / 2 - 0.1, -2.0, 0), m["wood"], coll)
    return coll


DOOR_4 = (5.0, 2.4, 0.0, 4.4)   # centre x, largeur, bas, hauteur (porte du fond)


def build_room_4():
    """Pièce 4 : possession.

    Un buffet géant (2,8 m) coupe la pièce en deux : ni la flaque ni l'esprit
    ne peuvent le franchir, seul le chat (qui saute très haut) y arrive. De
    l'autre côté, un gardien fait sa ronde ; il a la clé de la porte du fond,
    éclairée par une lampe. Derrière la porte : la sortie.
    """
    coll = new_collection("TestRoom4")
    m = room_materials()
    build_shell(coll, m, window=DOOR_4)
    hd = ROOM_D / 2

    # Buffet séparateur, d'un mur à l'autre.
    box("Buffet-col", (1.4, ROOM_D, 2.8), (0, 0, 0), m["wood"], coll)
    for i, y in enumerate((-3.2, -1.0, 1.2, 3.4)):
        for side in (-1, 1):
            box(f"Buffet_Drawer_{i}_{'L' if side < 0 else 'R'}", (0.04, 1.8, 0.9),
                (side * 0.72, y, 1.4), m["cloth"], coll)
    # Quelques objets posés dessus (bocaux, livre).
    cylinder("Buffet_Jar_0", 0.25, 0.6, (0, -2.2, 2.8), m["shade"], coll)
    cylinder("Buffet_Jar_1", 0.2, 0.45, (0.2, 2.6, 2.8), m["shade"], coll)

    # Côté gauche (départ) : coussin du chat (bas : l'ombre le gravit seule) et tabouret.
    cylinder("Cat_Cushion-col", 0.9, 0.15, (-4.0, -2.0, 0), m["cloth"], coll)
    box("Stool-col", (1.2, 1.2, 1.2), (-5.5, 3.0, 0), m["wood"], coll)

    # Côté droit : lampe sur pied près de la porte (la SpotLight est dans Godot).
    lamp_x, lamp_y = 6.6, 2.4
    cylinder("Lamp4_Base-col", 0.6, 0.2, (lamp_x, lamp_y, 0), m["metal"], coll)
    cylinder("Lamp4_Pole", 0.08, 4.2, (lamp_x, lamp_y, 0.2), m["metal"], coll)
    shade = bpy.data.meshes.new("Lamp4_Shade")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=24, radius1=1.0, radius2=0.35, depth=1.0)
    bm.to_mesh(shade)
    bm.free()
    shade.materials.append(m["shade"])
    s = bpy.data.objects.new("Lamp4_Shade", shade)
    s.location = (lamp_x, lamp_y, 4.9)
    coll.objects.link(s)

    # Sortie derrière la porte : petit palier fermé.
    cx, w = DOOR_4[0], 4.0
    y0 = hd + WALL_T
    box("Exit_Floor-col", (w, 3.0, 0.3), (cx, y0 + 1.5, -0.3), m["floor"], coll)
    box("Exit_Wall_Back-col", (w, WALL_T, ROOM_H), (cx, y0 + 3.0 + WALL_T / 2, 0), m["wall"], coll)
    for side in (-1, 1):
        box(f"Exit_Wall_{'L' if side < 0 else 'R'}-col", (WALL_T, 3.0, ROOM_H),
            (cx + side * (w / 2 + WALL_T / 2), y0 + 1.5, 0), m["wall"], coll)
    # Chambranle de la porte.
    for side in (-1, 1):
        box(f"Door4_Jamb_{'L' if side < 0 else 'R'}", (0.15, 0.5, DOOR_4[3]),
            (cx + side * (DOOR_4[1] / 2 + 0.07), hd, 0), m["wood"], coll)
    return coll


def build_hosts():
    """Êtres vivants possédables (pièce 4). Regardent vers +Y (= -Z Godot)."""
    hosts = {}

    def ell(c, name, radii, loc, mat, rot_x=0.0):
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=1.0)
        bmesh.ops.scale(bm, vec=radii, verts=bm.verts)
        bm.to_mesh(mesh)
        bm.free()
        for p in mesh.polygons:
            p.use_smooth = True
        mesh.materials.append(mat)
        o = bpy.data.objects.new(name, mesh)
        o.location = loc
        o.rotation_euler.x = math.radians(rot_x)
        c.objects.link(o)
        return o

    # Chat : plus grand que la flaque (1,5 m de long), pelage gris sourd.
    c = new_collection("Host_Cat")
    fur = make_material("M_Cat_Fur", (0.16, 0.15, 0.14), roughness=0.95)
    eye = make_material("M_Cat_Eye", (0.55, 0.6, 0.25), roughness=0.3)
    eb = eye.node_tree.nodes.get("Principled BSDF")
    eb.inputs["Emission Color"].default_value = (0.5, 0.6, 0.2, 1.0)
    eb.inputs["Emission Strength"].default_value = 0.8
    ell(c, "Cat_Body", (0.32, 0.68, 0.33), (0, 0, 0.72), fur)
    head = ell(c, "Cat_Head", (0.3, 0.27, 0.27), (0, 0.72, 1.02), fur)
    for side in (-1, 1):
        ear = bpy.data.meshes.new(f"Cat_Ear_{side}")
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.11, radius2=0.0, depth=0.24)
        bm.to_mesh(ear)
        bm.free()
        ear.materials.append(fur)
        e = bpy.data.objects.new(f"Cat_Ear_{'L' if side < 0 else 'R'}", ear)
        e.location = (side * 0.16, 0.7, 1.32)
        e.rotation_euler.y = math.radians(side * 12)
        c.objects.link(e)
        ell(c, f"Cat_Eye_{'L' if side < 0 else 'R'}", (0.06, 0.02, 0.045), (side * 0.12, 0.97, 1.07), eye)
    for ix in (-1, 1):
        for iy in (-1, 1):
            cylinder(f"Cat_Leg_{'L' if ix < 0 else 'R'}{'F' if iy > 0 else 'B'}", 0.08, 0.6,
                     (ix * 0.18, iy * 0.42, 0), fur, c, segments=10)
    tail = cylinder("Cat_Tail", 0.06, 0.9, (0, 0, 0), fur, c, segments=10)
    tail.location = (0, -0.62, 0.8)
    tail.rotation_euler.x = math.radians(-35)
    hosts["cat"] = c

    # Gardien : grand (3 m, monde démesuré), uniforme sombre, casquette.
    c = new_collection("Host_Guard")
    cloth = make_material("M_Guard_Uniform", (0.07, 0.08, 0.13), roughness=0.9)
    skin = make_material("M_Guard_Skin", (0.33, 0.26, 0.22), roughness=0.8)
    belt = make_material("M_Guard_Belt", (0.04, 0.03, 0.03), roughness=0.6)
    brass = make_material("M_Guard_Key", (0.6, 0.45, 0.15), roughness=0.3, metallic=1.0)
    for side in (-1, 1):
        box(f"Guard_Leg_{'L' if side < 0 else 'R'}", (0.32, 0.36, 1.35), (side * 0.22, 0, 0), cloth, c)
        box(f"Guard_Shoe_{'L' if side < 0 else 'R'}", (0.34, 0.55, 0.16), (side * 0.22, 0.08, 0), belt, c)
        box(f"Guard_Arm_{'L' if side < 0 else 'R'}", (0.22, 0.26, 1.05), (side * 0.6, 0, 1.2), cloth, c)
        ell(c, f"Guard_Hand_{'L' if side < 0 else 'R'}", (0.12, 0.12, 0.13), (side * 0.6, 0, 1.15), skin)
    box("Guard_Torso", (0.95, 0.5, 1.0), (0, 0, 1.35), cloth, c)
    box("Guard_Belt", (0.98, 0.53, 0.12), (0, 0, 1.35), belt, c)
    box("Guard_Keyring", (0.12, 0.05, 0.18), (0.38, 0.28, 1.2), brass, c)
    ell(c, "Guard_Head", (0.27, 0.27, 0.3), (0, 0.02, 2.62), skin)
    cylinder("Guard_Cap", 0.3, 0.16, (0, 0, 2.82), cloth, c)
    box("Guard_Cap_Visor", (0.45, 0.3, 0.04), (0, 0.3, 2.84), belt, c)
    hosts["guard"] = c

    # Porte du fond (panneau animé dans Godot, charnière à gauche = origine).
    c = new_collection("Prop_Door")
    m = room_materials()
    box("Door_Panel", (DOOR_4[1] - 0.1, 0.18, DOOR_4[3] - 0.05), (DOOR_4[1] / 2 - 0.05, 0, 0), m["wood"], c)
    cylinder("Door_Knob", 0.08, 0.12, (DOOR_4[1] - 0.35, 0.1, 2.0), brass, c, segments=10).rotation_euler.x = math.radians(90)
    box("Door_Lock", (0.14, 0.05, 0.2), (DOOR_4[1] - 0.35, -0.11, 1.75), brass, c)
    hosts["door"] = c
    return hosts


def build_props():
    """Objets mobiles ou animés, exportés à part pour être des scènes Godot."""
    m = room_materials()
    props = {}

    # Projecteur sur roulettes : la tête regarde vers +Y Blender (-Z Godot).
    c = new_collection("Prop_Projector")
    box("Projector_Base", (1.1, 1.1, 0.25), (0, 0, 0.15), m["metal"], c)
    for ix in (-1, 1):
        for iy in (-1, 1):
            cylinder(f"Projector_Wheel_{ix}{iy}", 0.15, 0.15, (ix * 0.42, iy * 0.42, 0), m["metal"], c, segments=12)
    cylinder("Projector_Pole", 0.08, 1.6, (0, 0, 0.4), m["metal"], c)
    head = cylinder("Projector_Head", 0.45, 0.9, (0, 0, 0), m["metal"], c)
    head.rotation_euler.x = math.radians(-90)
    head.location = (0, -0.45, 2.3)
    lens = cylinder("Projector_Lens", 0.38, 0.03, (0, 0, 0), m["bulb"], c)
    lens.rotation_euler.x = math.radians(-90)
    lens.location = (0, 0.46, 2.3)
    props["projector"] = c

    # Caisse à pousser.
    c = new_collection("Prop_Crate")
    box("Crate", (1.8, 1.8, 1.8), (0, 0, 0), m["wood"], c)
    for i, z in enumerate((0.3, 1.5)):
        box(f"Crate_Band_{i}", (1.84, 1.84, 0.12), (0, 0, z), m["metal"], c)
    props["crate"] = c

    # Interrupteur mural : plaque + levier (le levier pivote dans Godot).
    c = new_collection("Prop_Switch")
    box("Switch_Plate", (0.6, 0.12, 0.9), (0, 0, -0.45), m["metal"], c)
    lever = box("Switch_Lever", (0.12, 0.35, 0.12), (0, -0.2, -0.06), m["shade"], c)
    props["switch"] = c
    return props



def build_spirit():
    """Forme humanoïde de l'ombre : un petit esprit d'encre agile (design propre).

    Archétype générique du petit esprit agile : posture accroupie, prête à
    bondir ; grosse tête sur un corps menu ; bras longs et fins dont
    l'avant-bras s'élargit vers une main en moufle ; jambes fléchies sur la
    pointe des pieds (digitigrades). Traits propres à notre ombre : pas
    d'oreilles ni de queue, une capuche d'encre qui coule vers l'arrière en
    trois gouttes, deux fentes d'yeux pâles, des doigts en gouttes.
    Hauteur ~1,08 m (≈1,5 m une fois mis à l'échelle dans Godot).
    Regarde vers +Y Blender (= -Z Godot). Chaque membre a son origine à
    l'articulation (épaule, hanche) pour être animé dans Godot.
    """
    from mathutils import Vector, Matrix

    c = new_collection("Spirit")
    ink = make_material("M_Spirit_Ink", (0.006, 0.006, 0.01), roughness=0.08)
    eye = make_material("M_Spirit_Eye", (0.75, 0.78, 0.9), roughness=0.4)
    bsdf = eye.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Emission Color"].default_value = (0.65, 0.7, 0.95, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 1.5

    def finish(name, bm, mat, location, voxel=0.009):
        """Crée l'objet ; `voxel` fond les pièces en une surface d'encre lisse
        (modificateur Remesh, appliqué à l'export)."""
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        for p in mesh.polygons:
            p.use_smooth = True
        mesh.materials.append(mat)
        obj = bpy.data.objects.new(name, mesh)
        obj.location = location
        c.objects.link(obj)
        if voxel:
            rm = obj.modifiers.new("Fondu", "REMESH")
            rm.mode = "VOXEL"
            rm.voxel_size = voxel
            rm.use_smooth_shade = True
            sm = obj.modifiers.new("Lissage", "SMOOTH")
            sm.factor = 0.5
            sm.iterations = 3
        return obj

    def add_ellipsoid(bm, center, radii, segs=16, rings=10, rot=None):
        geom = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
        verts = geom["verts"]
        bmesh.ops.scale(bm, vec=radii, verts=verts)
        if rot is not None:
            bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=rot, verts=verts)
        bmesh.ops.translate(bm, vec=center, verts=verts)

    def add_segment(bm, p0, p1, r0, r1, segs=12):
        """Tronc de cône effilé de p0 (rayon r0) à p1 (rayon r1), joint arrondi."""
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        geom = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs,
                                     radius1=r0, radius2=r1, depth=d.length)
        verts = geom["verts"]
        # Cône créé le long de +Z, centré : base (r0) en bas.
        rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=rot, verts=verts)
        bmesh.ops.translate(bm, vec=(p0 + p1) / 2, verts=verts)
        add_ellipsoid(bm, p0, (r0 * 1.12,) * 3, segs=10, rings=6)
        add_ellipsoid(bm, p1, (r1,) * 3, segs=10, rings=6)

    def ellipsoid_obj(name, center, radii, mat, segs=20, rings=12, rot=None):
        bm = bmesh.new()
        add_ellipsoid(bm, (0, 0, 0), radii, segs, rings, rot)
        return finish(name, bm, mat, center, voxel=None)

    # Corps menu en goutte, penché en avant (prêt à bondir).
    lean = Matrix.Rotation(math.radians(-18), 3, "X")
    bm = bmesh.new()
    add_ellipsoid(bm, (0, 0, 0), (0.085, 0.07, 0.15), 20, 12, lean)
    # Cou court qui porte la tête en avant, épaules arrondies.
    add_segment(bm, (0, 0.02, 0.1), (0, 0.06, 0.22), 0.05, 0.045)
    for s in (-1, 1):
        add_ellipsoid(bm, (s * 0.075, 0.03, 0.1), (0.04, 0.038, 0.038), 12, 8)
    finish("Spirit_Torso", bm, ink, (0, 0.02, 0.6))
    # Grosse tête ronde, plus large que le corps, portée en avant.
    head = ellipsoid_obj("Spirit_Head", (0, 0.07, 0.91), (0.165, 0.155, 0.15), ink)
    # Capuche d'encre qui coule vers l'arrière : trois gouttes décroissantes.
    for i, (y, z, r) in enumerate([(-0.11, 0.96, 0.095), (-0.22, 0.9, 0.065), (-0.3, 0.82, 0.04)]):
        d = ellipsoid_obj(f"Spirit_Hood_{i}", (0, 0, 0), (r, r * 1.35, r), ink, segs=12, rings=8)
        d.parent = head
        d.location = (0, y - 0.07, z - 0.92)
    # Yeux : deux fentes pâles en amande, inclinées.
    for side in (-1, 1):
        e = ellipsoid_obj(f"Spirit_Eye_{'L' if side < 0 else 'R'}", (0, 0, 0),
                          (0.042, 0.012, 0.015), eye, segs=10, rings=6)
        e.rotation_euler.y = math.radians(-14 * side)
        e.parent = head
        e.location = (side * 0.065, 0.142, 0.0)

    # Bras longs (mains à hauteur des genoux), coude fléchi ; l'avant-bras
    # s'élargit vers une main en moufle terminée par trois doigts-gouttes.
    for side, tag in ((-1, "L"), (1, "R")):
        bm = bmesh.new()
        elbow = (side * 0.04, 0.02, -0.19)
        wrist = (side * 0.06, 0.1, -0.34)
        add_segment(bm, (0, 0, 0), elbow, 0.036, 0.026)
        add_segment(bm, elbow, wrist, 0.026, 0.046)
        hand = Vector(wrist) + Vector((side * 0.005, 0.03, -0.05))
        add_ellipsoid(bm, hand, (0.058, 0.046, 0.068), segs=12, rings=8)
        for k in (-1, 0, 1):
            base = hand + Vector((k * 0.026, 0.02, -0.04))
            tip = base + Vector((k * 0.01, 0.015, -0.035 + abs(k) * 0.008))
            add_segment(bm, base, tip, 0.022, 0.013, segs=8)
        finish(f"Spirit_Arm{tag}", bm, ink, (side * 0.11, 0.03, 0.7))

    # Jambes fléchies, sur la pointe des pieds : cuisse vers l'avant, tibia
    # vers l'arrière, long pied jusqu'à l'orteil effilé.
    for side, tag in ((-1, "L"), (1, "R")):
        bm = bmesh.new()
        knee = (side * 0.02, 0.11, -0.19)
        ankle = (side * 0.03, -0.05, -0.35)
        toe = (side * 0.04, 0.07, -0.455)
        add_segment(bm, (0, 0, 0), knee, 0.072, 0.045)
        add_segment(bm, knee, ankle, 0.042, 0.027)
        add_segment(bm, ankle, toe, 0.028, 0.017)
        add_ellipsoid(bm, Vector(toe) + Vector((0, 0.01, 0.005)), (0.016, 0.03, 0.012), segs=8, rings=6)
        finish(f"Spirit_Leg{tag}", bm, ink, (side * 0.075, 0.0, 0.46))
    return c



# --------------------------------------------------------------------------
# Flaque d'ombre (le joueur)
# --------------------------------------------------------------------------

def build_shadow_blob():
    coll = new_collection("ShadowBlob")

    # Encre : noir quasi absolu mais très lisse, pour accrocher le moindre reflet.
    m_ink = make_material("M_Shadow_Ink", (0.004, 0.004, 0.006), roughness=0.12)

    # Contour irrégulier façon tache d'encre : rayon bruité par quelques
    # harmoniques, plus des "gouttes" satellites.
    segments = 64
    base_r = 0.5
    harmonics = [(3, 0.06, random.uniform(0, 6.28)),
                 (5, 0.05, random.uniform(0, 6.28)),
                 (9, 0.025, random.uniform(0, 6.28))]

    def radius(a):
        return base_r * (1 + sum(amp * math.sin(k * a + ph) for k, amp, ph in harmonics))

    mesh = bpy.data.meshes.new("ShadowBlob")
    bm = bmesh.new()
    thickness = 0.02
    center = bm.verts.new((0, 0, thickness))
    rim = []
    for i in range(segments):
        a = 2 * math.pi * i / segments
        r = radius(a)
        rim.append(bm.verts.new((r * math.cos(a), r * math.sin(a), thickness * 0.3)))
    for i in range(segments):
        bm.faces.new((center, rim[i], rim[(i + 1) % segments]))
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if center in e.verts],
                              cuts=2, use_grid_fill=False)
    # Bombé léger vers le centre.
    for v in bm.verts:
        d = math.hypot(v.co.x, v.co.y) / base_r
        v.co.z = thickness * max(0.0, 1 - d * d) + 0.002
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.materials.append(m_ink)
    blob = bpy.data.objects.new("ShadowBlob", mesh)
    coll.objects.link(blob)

    # Gouttes satellites, enfants de la flaque.
    for i in range(4):
        a = random.uniform(0, 2 * math.pi)
        r = radius(a) + random.uniform(0.06, 0.16)
        s = random.uniform(0.04, 0.08)
        drop = cylinder(f"ShadowDrop_{i}", s, 0.012,
                        (r * math.cos(a), r * math.sin(a), 0), m_ink, coll, segments=12)
        drop.parent = blob

    return coll


# --------------------------------------------------------------------------
# Export
# --------------------------------------------------------------------------

def export_collection(coll, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in coll.all_objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(MODELS_DIR, filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_lights=False,
        export_cameras=False,
    )


def main():
    reset_scene()
    room = build_room()
    room2 = build_room_2()
    room3 = build_room_3()
    room4 = build_room_4()
    hosts = build_hosts()
    props = build_props()
    blob = build_shadow_blob()
    spirit = build_spirit()
    export_collection(room, "test_room.glb")
    export_collection(room2, "test_room_2.glb")
    export_collection(room3, "test_room_3.glb")
    export_collection(room4, "test_room_4.glb")
    export_collection(hosts["cat"], "host_cat.glb")
    export_collection(hosts["guard"], "host_guard.glb")
    export_collection(hosts["door"], "prop_door.glb")
    for name, coll in props.items():
        export_collection(coll, f"prop_{name}.glb")
    export_collection(blob, "shadow_blob.glb")
    export_collection(spirit, "shadow_spirit.glb")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "test_room.blend"))
    print("OK: test_room 1-4, hosts, door, props, shadow_blob, shadow_spirit, test_room.blend")


main()
