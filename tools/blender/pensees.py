"""Les fonds des pensées de l'ombre (scripts/ombre/pensee_dessin.gd) : la vraie
pièce, sa vraie lumière, en argile blanche. Deux passes par dessin : la lumière
(les ombres nettes) et les formes (pour les contours). tools/textures/pensees.py
en fait ensuite de l'encre sur du papier.

  blender -b --factory-startup --python tools/blender/pensees.py -- <dossier> [dessin…]

Écrit aussi reperes.json : où tombent, sur l'image, les points utiles (0 à 1).
Mètres, repère de la pièce dans Blender.
"""
import json
import math
import os
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Vector as V

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TAILLE = (1024, 640)


def ob(nom):
    return bpy.data.objects[nom]


def tourner(noms, degres):
    """Fait tourner des objets autour de leur gond (leur origine)."""
    for n in noms:
        ob(n).rotation_euler.z = math.radians(degres)


def frigo(degres):
    return lambda: tourner(("OBJ_Frigo_Porte", "OBJ_Frigo_Dessin", "OBJ_Frigo_Poignee"), -degres)


def centre(nom):
    """Le milieu d'un objet, une fois la scène prête."""
    def f():
        o = ob(nom)
        return o.matrix_world @ (sum((V(c) for c in o.bound_box), V()) / 8)
    return f


def seau_a(x, y):
    def f():
        frigo(110)()
        tourner(("OBJ_Placard_Porte",), 176)
        for n in ("SET_Seau", "SET_Serpilliere"):
            ob(n).location = (x - 1.3, y - 1.6, 0)
    return f


def fauteuil_a(d):
    def f():
        for n in ("SET_Fauteuil", "SET_Fauteuil_Coussin", "SET_Fauteuil_Pieds"):
            ob(n).location.y -= d
    return f


def porte_salon(degres):
    noms = ("OBJ_Porte_Salon", "OBJ_Porte_Salon_Moulures", "OBJ_Poignee_Salon", "OBJ_Echarpe")
    return lambda: tourner(noms, -degres)


def bain():
    # Le mur derrière le miroir laisse entrer le reflet (voir salle_de_bain.py).
    for n in ("SET_Alcove_Fond", "OBJ_Miroir", "SET_Faience_Credence", "SET_Cache_Reflet"):
        ob(n).visible_shadow = False
    for n in ("SET_Alcove_Joue_Avant", "SET_Alcove_Joue_Fond"):
        ob(n).location.x += 0.01            # collées au mur, elles y clignotent


CUISINE, SALON = "Shadow_Cuisine_Refonte.blend", "Shadow_Salon_Refonte.blend"
FRIGO, TELE, FEU = (4.1, 1.7, 0.34), (0.5, 1.3, 0.9), (0.5, 1.3, 0.62)
VIDE = ("OBJ_Banc", "SET_Bouteille", "SET_Cagette", "SET_Legumes")
SEAU, SEAU_BUT = V((2.0, 3.1)), V((2.0, 2.78))

# Par dessin : la caméra, les points utiles, et des états (un fond chacun) :
# (préparation, lampe ou None pour le noir). `force` : assez pour que tout ce qui
# est éclairé le soit franchement.
DESSINS = {
    "etirer": {
        "blend": CUISINE, "etats": [(frigo(110), FRIGO)],
        "oeil": (2.75, 0.75, 1.75), "vise": (2.02, 2.78, 0.05), "champ": 50, "sans": VIDE + ("SET_Seau", "SET_Serpilliere"),
        "points": {"abri": (2.52, 2.54, 0.0), "deborde": (2.03, 2.87, 0.0), "trait": (1.71, 3.08, 0.0),
                   "porte": (1.44, 3.37, 0.0), "dedans": (1.38, 3.5, 0.0)},
    },
    "bras": {
        "blend": CUISINE, "etats": [(frigo(35), FRIGO), (frigo(75), FRIGO)],
        "oeil": (2.0, 0.35, 0.85), "vise": (3.55, 1.72, 0.33), "champ": 46, "sans": VIDE,
        "points": {"pied": (3.2, 1.62, 0.0), "tete": (3.2, 1.62, 0.34), "poignee": centre("OBJ_Frigo_Poignee")},
        "points_2": {"poignee_2": centre("OBJ_Frigo_Poignee")},
    },
    "seau": {
        "blend": CUISINE, "etats": [(seau_a(*SEAU.lerp(SEAU_BUT, k / 4)), FRIGO) for k in range(5)],
        "oeil": (2.1, 0.75, 1.9), "vise": (1.2, 3.0, 0.08), "champ": 56, "sans": VIDE,
        "points": {"abri": (2.52, 2.54, 0.0), "devant": (0.75, 3.35, 0.0), "main": (1.86, 3.12, 0.0), "main_2": (1.86, 2.84, 0.0),
                   "ombre": (1.0, 3.2, 0.0), "porte": (0.02, 3.55, 0.0), "dedans": (-0.1, 3.6, 0.0)},
    },
    "miroir": {
        "blend": "Shadow_Bain_Refonte.blend", "etats": [(bain, "LUM_Reflet_Miroir")], "force": 900,
        "oeil": (0.3, 1.25, 2.0), "vise": (3.8, 1.8, 0.5), "champ": 54, "sans": ("SET_Cache_Reflet", "SET_Faience_Droit_Avant", "SET_Faience_Droit_Fond", "SET_Faience_Frise", "SET_Faience_Credence"),
        "points": {"loin": (1.75, 1.25, 0.0), "bord": (2.6, 1.7, 0.0), "lavabo": (4.7, 1.85, 0.8), "miroir_a": (5.18, 1.45, 1.75),
                   "miroir_b": (5.18, 2.25, 1.75), "miroir_c": (5.18, 2.25, 1.1), "miroir_d": (5.18, 1.45, 1.1)},
    },
    "noir": {
        "blend": SALON, "etats": [(porte_salon(0), (6.0, 6.0, 2.0)), (porte_salon(0), TELE), (porte_salon(0), None)], "force": 300,
        "oeil": (4.75, 1.75, 1.0), "vise": (6.6, 3.55, 0.5), "champ": 46, "sans": ("SET_Lampadaire", "SET_Lampadaire_Abat_Jour"),
        "points": {"sol": (6.2, 3.1, 0.0), "tete_sol": (6.2, 3.1, 0.36), "pouf": (6.5, 3.55, 0.38), "tete_pouf": (6.5, 3.55, 0.74), "echarpe": centre("OBJ_Echarpe")},
    },
    "antenne": {
        "blend": SALON, "force": 200,
        "etats": [(fauteuil_a(1.2 * k / 4), FEU) for k in range(5)] + [(fauteuil_a(1.2), (0.5, 1.8, 0.62))],
        "oeil": (3.7, 0.25, 1.95), "vise": (1.25, 3.9, 1.05), "champ": 60,
        "sans": ("SET_Lampadaire", "SET_Lampadaire_Abat_Jour", "SET_Canape", "SET_Canape_Coussins", "SET_Plaid"),
        "points": {"nous": (1.2, 4.0, 0.0), "pied": (1.2, 4.6, 0.0), "bas": (1.2, 4.62, 0.95), "milieu": (1.2, 4.62, 1.4), "haut": (1.2, 4.62, 1.9),
                   "antenne": (1.2, 4.7, 2.1), "fauteuil": (0.94, 3.7, 0.3), "fauteuil_2": (0.94, 2.5, 0.3)},
    },
    "porte": {
        "blend": "Shadow_Hall_Refonte.blend", "etats": [(lambda: None, None), (lambda: None, (-6.5, 2.3, 0.9))], "force": 9000,
        "oeil": (2.6, 2.3, 1.75), "vise": (3.2, 5.4, 0.5), "champ": 58, "sans": (),
        "points": {"nous": (3.7, 4.9, 0.0), "seuil": (4.05, 5.9, 0.0), "dehors": (4.1, 6.08, 0.0), "manteau": (2.62, 5.45, 0.0), "trait": (3.4, 5.72, 0.0)},
    },
}


def matiere(nom, noeuds):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    noeuds(t, t.nodes.new("ShaderNodeOutputMaterial"))
    return m


def argile(t, sortie):
    n = t.nodes.new("ShaderNodeBsdfDiffuse")
    n.inputs["Color"].default_value = (0.9, 0.9, 0.9, 1)
    t.links.new(n.outputs[0], sortie.inputs["Surface"])


def formes(t, sortie):
    """La normale en couleur, et un gris par objet : tout bord y saute aux yeux."""
    g = t.nodes.new("ShaderNodeNewGeometry")
    o = t.nodes.new("ShaderNodeObjectInfo")
    e = t.nodes.new("ShaderNodeEmission")
    a = t.nodes.new("ShaderNodeVectorMath")
    a.operation = "MULTIPLY_ADD"
    a.inputs[1].default_value = (0.3, 0.3, 0.3)
    a.inputs[2].default_value = (0.35, 0.35, 0.35)
    b = t.nodes.new("ShaderNodeVectorMath")
    b.operation = "ADD"
    c = t.nodes.new("ShaderNodeMath")
    c.operation = "MULTIPLY"
    c.inputs[1].default_value = 0.3
    t.links.new(g.outputs["Normal"], a.inputs[0])
    t.links.new(o.outputs["Random"], c.inputs[0])
    t.links.new(a.outputs[0], b.inputs[0])
    t.links.new(c.outputs[0], b.inputs[1])
    t.links.new(b.outputs[0], e.inputs["Color"])
    t.links.new(e.outputs[0], sortie.inputs["Surface"])


def lampe(sc, ou, force):
    """Une lampe ponctuelle, ou une lumière de la pièce, à la force du dessin."""
    if ou is None:
        return
    if isinstance(ou, str):
        o = ob(ou)
        o.hide_render = False
        o.data.energy = force
        o.data.color = (1, 1, 1)
        o.data.shadow_soft_size = 0.0
        return
    l = bpy.data.lights.new("Lampe", "POINT")
    l.shadow_soft_size = 0.0
    l.energy = force
    o = bpy.data.objects.new("Lampe", l)
    o.location = ou
    sc.collection.objects.link(o)


def dessiner(nom, d, dossier):
    r = {}
    for k, (prepare, ou) in enumerate(d["etats"]):
        bpy.ops.wm.open_mainfile(filepath=os.path.join(REPO, "blender", d["blend"]))
        sc = bpy.context.scene
        for o in bpy.data.objects:
            if o.type == "LIGHT" or o.get("fantome") or o.name in d["sans"]:
                o.hide_render = True
            elif o.type == "MESH" and o.get("sans_ombre"):
                o.visible_shadow = False
        prepare()
        lampe(sc, ou, d.get("force", 60))
        cam = bpy.data.objects.new("Oeil", bpy.data.cameras.new("Oeil"))
        cam.location = d["oeil"]
        cam.rotation_euler = (V(d["vise"]) - V(d["oeil"])).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle = math.radians(d["champ"])
        cam.data.clip_start = 0.02
        sc.collection.objects.link(cam)
        sc.camera = cam
        sc.world = bpy.data.worlds.new("Noir")
        sc.world.use_nodes = True
        sc.world.node_tree.nodes.clear()
        sc.render.resolution_x, sc.render.resolution_y = TAILLE
        sc.render.resolution_percentage = 100
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.use_denoising = False
        sc.cycles.max_bounces = 0
        sc.render.threads_mode, sc.render.threads = "FIXED", 4      # le PC reste utilisable
        sc.view_settings.view_transform = "Standard"
        sc.render.image_settings.file_format = "PNG"
        fichier = nom if k == 0 else f"{nom}_{k + 1}"
        for passe, noeuds, n in (("lumiere", argile, 16), ("formes", formes, 8)):
            bpy.context.view_layer.material_override = matiere(passe, noeuds)
            sc.cycles.samples = n
            sc.render.filepath = os.path.join(dossier, f"{fichier}_{passe}.png")
            bpy.ops.render.render(write_still=True)
        bpy.context.view_layer.update()
        for c, p in d.get("points" if k == 0 else f"points_{k + 1}", {}).items():
            q = world_to_camera_view(sc, cam, V(p() if callable(p) else p))
            r[c] = [round(q.x, 4), round(1 - q.y, 4)]
    return r


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    reperes = {n: dessiner(n, DESSINS[n], args[0]) for n in (args[1:] or DESSINS)}
    chemin = os.path.join(args[0], "reperes.json")
    if len(args) > 1 and os.path.exists(chemin):        # un dessin refait seul
        with open(chemin) as f:
            reperes = {**json.load(f), **reperes}
    with open(chemin, "w") as f:
        json.dump(reperes, f, indent=1)
    print("[pensees]", json.dumps(reperes))
