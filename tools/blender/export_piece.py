"""Exporte une pièce de la maison (couloir, cuisine...) vers le projet Godot.

À lancer dans Blender, le .blend de la pièce ouvert (Shadow_Couloir.blend...).
La pièce est donnée par la variable d'environnement PIECE, sinon déduite du
nom du fichier (Shadow_Couloir.blend -> couloir). Le .glb est écrit dans
<repo>/assets/levels/<piece>/<piece>.glb (repo : SHADOW_REPO, sinon le
dossier Tale-of-a-Shadow à côté du dossier blender/).

Exporté : collections SET, OBJ, ZONE, LUM, MARK (repères : entrées, places
des morceaux de soi), CAM. Les propriétés personnalisées des objets passent
dans les « extras » glTF ; scripts/import/piece_post_import.gd les applique
(fantôme, sans ombre, sans collision, non adhérent, réglages des lumières,
sorties vers la pièce suivante).

La chambre garde son propre export (export_chambre.py) et son post-import.
"""
import os

import bpy

COLLECTIONS = ("SET", "OBJ", "ZONE", "LUM", "MARK", "CAM")


def nom_piece():
    env = os.environ.get("PIECE")
    if env:
        return env
    base = os.path.splitext(os.path.basename(bpy.data.filepath))[0]
    return base.replace("Shadow_", "").lower()


def repo_dir():
    env = os.environ.get("SHADOW_REPO")
    if env:
        return env
    return os.path.join(os.path.dirname(os.path.dirname(bpy.data.filepath)), "Tale-of-a-Shadow")


def exporter():
    piece = nom_piece()
    out = os.path.join(repo_dir(), "assets", "levels", piece, piece + ".glb")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    objs = set()
    for name in COLLECTIONS:
        col = bpy.data.collections.get(name)
        if col:
            objs.update(col.all_objects)
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in objs:
        o.hide_set(False)
        o.hide_render = False
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=out,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_cameras=True,
        export_lights=True,
        export_animations=False,
        export_extras=True,
        export_image_format="JPEG",
        export_jpeg_quality=88,
    )
    print(f"[export_piece] {piece} : {len(objs)} objets -> {out}")
    return out


if __name__ == "__main__":
    exporter()
