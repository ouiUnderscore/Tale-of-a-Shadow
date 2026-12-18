"""Exporte le blockout « La chambre » de Blender vers le projet Godot.

À lancer dans Blender (onglet Scripting > Ouvrir > Exécuter), avec
Shadow_Chambre.blend ouvert. Le .glb est écrit dans
<repo>/assets/levels/chambre/chambre.glb.

Le repo est cherché dans cet ordre :
  1. la variable d'environnement SHADOW_REPO ;
  2. le dépôt qui contient le .blend (Tale-of-a-Shadow/blender/).

Ce qui est exporté : collections SET, OBJ, ZONE, CAM, plus le spot de la
lampe, la lune et la fente lumineuse sous la porte. Les lumières de zone
(appoint, contre-jours), le brouillard, la forme humaine en métaballes et
les halos sont refaits côté Godot : ils ne passent pas en glTF.
"""
import os
import bpy

COLLECTIONS = ("SET", "OBJ", "ZONE", "CAM")
EXTRA = ("LUM_Lampe", "LUM_Lune", "LUM_Fente_Couloir")
EXCLUDE_PREFIX = (
    "SET_Brouillard",
    "OBJ_Ombre_Humaine",   # métaballes, non exportables
    "OBJ_Ombre_Halo",      # shader procédural, non exportable
)
FRAME_ETAT_A = 1


def repo_dir():
    env = os.environ.get("SHADOW_REPO")
    if env:
        return env
    return os.path.dirname(os.path.dirname(bpy.data.filepath))


def objets_a_exporter():
    objs = set()
    for name in COLLECTIONS:
        col = bpy.data.collections.get(name)
        if col:
            objs.update(col.all_objects)
    objs.update(o for n in EXTRA if (o := bpy.data.objects.get(n)))
    return [o for o in objs if not o.name.startswith(EXCLUDE_PREFIX)]


def exporter():
    scene = bpy.context.scene
    scene.frame_set(FRAME_ETAT_A)
    out = os.path.join(repo_dir(), "assets", "levels", "chambre", "chambre.glb")
    os.makedirs(os.path.dirname(out), exist_ok=True)

    objs = objets_a_exporter()
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in objs:
        o.hide_set(False)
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
        # Textures Poly Haven (blender/textures) : JPEG, sinon le .glb
        # réencode tout en PNG (~20 Mo).
        export_image_format="JPEG",
        export_jpeg_quality=88,
    )
    print(f"[export_chambre] {len(objs)} objets -> {out}")
    return out


if __name__ == "__main__":
    exporter()
