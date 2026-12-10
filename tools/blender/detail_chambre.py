"""Détaille les objets du blockout « La chambre » (Shadow_Chambre.blend).

À lancer dans Blender, chambre ouverte (Scripting > Exécuter), puis
export_chambre.py. Remplace la géométrie des objets en gardant leurs noms,
collections, parents et encombrement (les collisions Godot sont générées
depuis les maillages, voir scripts/import/chambre_post_import.gd).

Direction : jouets et meubles d'enfant usés, un peu inquiétants (ours
affaissé à l'œil cousu, lapin aux oreilles tombantes, vieux livres), formes
douces, couleurs du blockout conservées.

Ce qui est fait :
- ours au sol, lapin du lit : modelés (volumes fondus) + coutures, bouton,
  pièce rapiécée ;
- livres (bibliothèque, pile, chaise, table de nuit) : plats, bloc de pages,
  dos arrondi à nervures ;
- jouets : cubes à panneaux, balle à quartiers, toupie, tambour cordé,
  réveil à cloches, corbeille tressée, cartable, pot à crayons, globe cerclé,
  étoiles et lune du mobile ;
- meubles : arêtes chanfreinées, panneaux de portes et de tiroirs, oreiller
  bombé ;
- UV « boîte » à l'échelle réelle des textures.
"""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

V = Vector
random.seed(3)

# Taille (m) d'un motif de texture par matériau, comme à la création des
# textures. Les autres matériaux (couleur unie + relief) : 0,6 m.
TUILES = {
    "M_Sol_Parquet": 1.7, "M_Mur_BleuGris": 2.0, "M_Bois_Meuble": 1.0, "M_Armoire": 1.0,
    "M_Chaise": 1.0, "M_Porte": 1.0, "M_Couverture": 0.4, "M_Rideau": 0.4,
    "M_Matelas": 0.4, "M_Peluche": 0.3, "M_Tapis": 0.5, "M_Tissu_Sol": 0.3,
}


# --------------------------------------------------------------------------
# Outils
# --------------------------------------------------------------------------

def mat(nom, couleur=None, rough=0.8, metal=0.0):
    m = bpy.data.materials.get(nom)
    if m:
        return m
    m = bpy.data.materials.new(nom)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*couleur, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def faces_de(verts):
    return list({f for v in verts for f in v.link_faces})


def matiere(geom, index):
    for f in faces_de(geom["verts"]):
        f.material_index = index
    return geom


def ellipsoide(bm, centre, r, rot=None, seg=24, anneaux=12, mi=0):
    m = Matrix.Translation(centre) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*r, 1))
    return matiere(bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anneaux, radius=1.0, matrix=m), mi)


def cylindre(bm, centre, r1, r2, h, rot=None, seg=24, mi=0, caps=True):
    m = Matrix.Translation(centre) @ (rot or Matrix.Identity(4))
    return matiere(bmesh.ops.create_cone(bm, cap_ends=caps, segments=seg, radius1=r1, radius2=r2,
                                         depth=h, matrix=m), mi)


def boite(bm, centre, taille, rot=None, mi=0):
    m = Matrix.Translation(centre) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*taille, 1))
    return matiere(bmesh.ops.create_cube(bm, size=1.0, matrix=m), mi)


def capsule(bm, a, b, ra, rb, n=7, mi=0, seg=16):
    for i in range(n + 1):
        t = i / n
        r = ra + (rb - ra) * t
        ellipsoide(bm, a.lerp(b, t), (r, r, r), seg=seg, anneaux=8, mi=mi)


def vers(normale):
    """Matrice qui envoie +Z sur la normale."""
    return V((0, 0, 1)).rotation_difference(normale.normalized()).to_matrix().to_4x4()


def orienter(axe_z, axe_y=V((0, 0, 1))):
    z = axe_z.normalized()
    x = axe_y.cross(z)
    if x.length < 1e-4:
        x = V((1, 0, 0))
    x.normalize()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed().to_4x4()


def figer(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
    obj.modifiers.clear()
    old = obj.data
    obj.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)


def fondre(bm, voxel, ratio, lisse=5):
    """Union des volumes d'un bmesh par remaillage voxel ; renvoie un bmesh."""
    me = bpy.data.meshes.new("TMP_Fondre")
    bm.to_mesh(me)
    o = bpy.data.objects.new("TMP_Fondre", me)
    bpy.context.scene.collection.objects.link(o)
    r = o.modifiers.new("R", "REMESH")
    r.mode = "VOXEL"
    r.voxel_size = voxel
    s = o.modifiers.new("S", "SMOOTH")
    s.factor = 0.6
    s.iterations = lisse
    d = o.modifiers.new("D", "DECIMATE")
    d.ratio = ratio
    figer(o)
    out = bmesh.new()
    out.from_mesh(o.data)
    m = o.data
    bpy.data.objects.remove(o)
    bpy.data.meshes.remove(m)
    return out


def remplacer(obj, bm, mats, lisse=True):
    """Remplace le maillage d'un objet (coordonnées locales de l'objet)."""
    me = bpy.data.meshes.new(obj.data.name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = lisse
    old = obj.data
    obj.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)
    uv_boite(obj)
    return obj


def nouvel_objet(nom, bm, mats, comme, monde=None, lisse=True):
    """Crée un objet dans les collections (et sous le parent) de `comme`.
    bm est en coordonnées monde si `monde` est None."""
    me = bpy.data.meshes.new(nom)
    o = bpy.data.objects.new(nom, me)
    for c in comme.users_collection:
        c.objects.link(o)
    o.parent = comme.parent
    o.matrix_world = monde or Matrix.Identity(4)
    bpy.context.view_layer.update()
    if monde is None and o.parent:
        # bm en monde -> local
        bm.transform(o.matrix_world.inverted())
    return remplacer(o, bm, mats, lisse)


def supprimer(noms):
    for n in noms:
        o = bpy.data.objects.get(n)
        if o:
            me = o.data if o.type == "MESH" else None
            bpy.data.objects.remove(o)
            if me and me.users == 0:
                bpy.data.meshes.remove(me)


def uv_boite(obj):
    """UV en mètres monde / taille de motif du matériau de chaque face."""
    me = obj.data
    if not me.polygons:
        return
    bm = bmesh.new()
    bm.from_mesh(me)
    uv = bm.loops.layers.uv.verify()
    mw = obj.matrix_world
    nm = mw.to_3x3().inverted().transposed()
    for f in bm.faces:
        m = me.materials[f.material_index] if f.material_index < len(me.materials) else None
        tuile = TUILES.get(m.name if m else "", 0.6)
        n = nm @ f.normal
        a = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            p = mw @ lp.vert.co
            u, v = (p.x, p.y) if a == 2 else (p.y, p.z) if a == 0 else (p.x, p.z)
            lp[uv].uv = (u / tuile, v / tuile)
    bm.to_mesh(me)
    bm.free()


def boite_locale(obj):
    # Depuis les sommets : obj.bound_box n'est pas à jour juste après un
    # changement de maillage.
    pts = [v.co for v in obj.data.vertices]
    mn = V((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = V((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return (mn + mx) / 2, mx - mn


def poser(bvh, origine, direction):
    hit = bvh.ray_cast(origine, direction.normalized())
    return (hit[0], hit[1]) if hit[0] is not None else (None, None)


# --------------------------------------------------------------------------
# Matériaux de détail
# --------------------------------------------------------------------------

def materiaux():
    return {
        "peluche": bpy.data.materials["M_Peluche"],
        "feutre": bpy.data.materials["M_Tissu_Sol"],
        "piece": bpy.data.materials["M_Couverture"],
        "fil": mat("M_Couture", (0.05, 0.045, 0.04), 0.9),
        "bouton": mat("M_Bouton", (0.015, 0.012, 0.012), 0.25),
        "pages": mat("M_Pages", (0.42, 0.39, 0.31), 0.9),
        "laiton": mat("M_Laiton_Vieux", (0.30, 0.23, 0.12), 0.45, 0.85),
        "papier": bpy.data.materials["M_Papier"],
        "rouge": bpy.data.materials["M_Jouet_Rouge"],
        "sauge": bpy.data.materials["M_Jouet_Sauge"],
        "moutarde": bpy.data.materials["M_Jouet_Moutarde"],
        "bleu": bpy.data.materials["M_Livre_Bleu"],
        "bois": bpy.data.materials["M_Bois_Meuble"],
        "cadre": bpy.data.materials["M_Cadre"],
    }


# --------------------------------------------------------------------------
# Peluches
# --------------------------------------------------------------------------

def coutures(bm, bvh, a, b, n, normale_vers, longueur, mi):
    """Rang de petits points de couture posés sur la surface, de a à b."""
    for i in range(n):
        p = a.lerp(b, (i + 0.5) / n)
        loc, nor = poser(bvh, p + normale_vers * 0.2, -normale_vers)
        if loc is None:
            continue
        tangente = (b - a).normalized()
        perp = nor.cross(tangente).normalized()
        c = loc + nor * 0.002
        capsule(bm, c - perp * longueur / 2, c + perp * longueur / 2, 0.0025, 0.0025, n=3, mi=mi, seg=6)


def ours(M):
    """Ours en peluche assis, affaissé, tête penchée ; regarde vers -Y."""
    o0 = V((4.45, 1.27, 0.0))
    rot_tete = Matrix.Rotation(math.radians(17), 4, "Y") @ Matrix.Rotation(math.radians(-8), 4, "X")
    tete_c = o0 + V((-0.03, -0.04, 0.66))

    def t(p):  # point du repère de la tête
        return tete_c + (rot_tete @ V(p))

    bm = bmesh.new()
    # Corps en poire, ventre rond.
    ellipsoide(bm, o0 + V((0, 0.03, 0.27)), (0.22, 0.19, 0.26))
    ellipsoide(bm, o0 + V((0, -0.05, 0.19)), (0.19, 0.15, 0.17))
    # Tête, museau, oreilles.
    ellipsoide(bm, tete_c, (0.18, 0.165, 0.155), rot=rot_tete)
    ellipsoide(bm, t((0, -0.15, -0.04)), (0.085, 0.07, 0.062), rot=rot_tete)
    for s in (-1, 1):
        ellipsoide(bm, t((0.135 * s, 0.0, 0.125)), (0.068, 0.04, 0.062),
                   rot=rot_tete @ Matrix.Rotation(math.radians(-20 * s), 4, "Y"))
        # Bras qui tombent, pattes posées au sol (le droit plus bas, avachi).
        capsule(bm, o0 + V((0.18 * s, -0.01, 0.42)),
                o0 + V((0.25 * s, -0.13, 0.16 if s > 0 else 0.22)), 0.062, 0.072)
        # Jambes tendues vers l'avant, pieds relevés.
        capsule(bm, o0 + V((0.12 * s, -0.04, 0.10)), o0 + V((0.15 * s, -0.27, 0.085)), 0.085, 0.08)
        ellipsoide(bm, o0 + V((0.15 * s, -0.31, 0.095)), (0.078, 0.045, 0.088))
    bm = fondre(bm, 0.006, 0.12)
    bvh = BVHTree.FromBMesh(bm)
    # Détails (non fondus) : matériau 1 feutre, 2 fil, 3 bouton, 4 pièce.
    for s in (-1, 1):
        loc, nor = poser(bvh, o0 + V((0.15 * s, -0.6, 0.095)), V((0, 1, 0)))
        if loc:
            ellipsoide(bm, loc + nor * 0.002, (0.05, 0.06, 0.006), rot=vers(nor), mi=1)
        loc, nor = poser(bvh, t((0.135 * s, -0.3, 0.12)), rot_tete @ V((0, 1, 0)))
        if loc:
            ellipsoide(bm, loc + nor * 0.002, (0.038, 0.035, 0.006), rot=vers(nor), mi=1)
    # Truffe.
    loc, nor = poser(bvh, t((0, -0.5, -0.02)), rot_tete @ V((0, 1, 0)))
    if loc:
        ellipsoide(bm, loc, (0.028, 0.02, 0.016), rot=vers(nor), mi=3)
        coutures(bm, bvh, loc - V((0, 0, 0.012)), loc - V((0, 0, 0.06)), 4, rot_tete @ V((0, -1, 0)), 0.01, 2)
    # Œil gauche : bouton à quatre trous, tenu par un fil.
    loc, nor = poser(bvh, t((-0.065, -0.5, 0.045)), rot_tete @ V((0, 1, 0)))
    if loc:
        r = vers(nor)
        cylindre(bm, loc + nor * 0.004, 0.026, 0.026, 0.008, rot=r, seg=20, mi=3)
        for i in range(4):
            a = i * math.pi / 2 + math.pi / 4
            p = loc + nor * 0.0085 + (r @ V((math.cos(a) * 0.009, math.sin(a) * 0.009, 0)))
            cylindre(bm, p, 0.0035, 0.0035, 0.002, rot=r, seg=8, mi=2)
    # Œil droit : cousu en croix.
    loc, nor = poser(bvh, t((0.07, -0.5, 0.05)), rot_tete @ V((0, 1, 0)))
    if loc:
        r = vers(nor)
        for ang in (45, -45):
            d = r @ (Matrix.Rotation(math.radians(ang), 4, "Z") @ V((0.022, 0, 0)))
            c = loc + nor * 0.003
            capsule(bm, c - d, c + d, 0.004, 0.004, n=6, mi=2, seg=8)
    # Couture au cou (la tête a été recousue) et le long du ventre.
    coutures(bm, bvh, t((-0.16, -0.06, -0.12)), t((0.16, -0.06, -0.12)), 11, V((0, -1, 0.3)), 0.016, 2)
    coutures(bm, bvh, o0 + V((0, -0.2, 0.36)), o0 + V((0, -0.2, 0.08)), 8, V((0, -1, 0)), 0.014, 2)
    # Pièce rapiécée sur le ventre, côté gauche, points tout autour.
    loc, nor = poser(bvh, o0 + V((-0.09, -0.5, 0.22)), V((0, 1, 0)))
    if loc:
        r = vers(nor) @ Matrix.Rotation(math.radians(12), 4, "Z")
        boite(bm, loc + nor * 0.003, (0.09, 0.08, 0.006), rot=r, mi=4)
        for i in range(12):
            a = 2 * math.pi * i / 12
            p = loc + nor * 0.007 + (r @ V((math.cos(a) * 0.05, math.sin(a) * 0.045, 0)))
            capsule(bm, p - nor * 0.002, p + (r @ V((math.cos(a), math.sin(a), 0))) * 0.012, 0.002, 0.002,
                    n=3, mi=2, seg=6)
    ref = bpy.data.objects["SET_Jouet_Ours_Corps"]
    obj = nouvel_objet("SET_Jouet_Ours", bm, [M["peluche"], M["feutre"], M["fil"], M["bouton"], M["piece"]], ref)
    supprimer([n for n in [o.name for o in bpy.data.objects] if n.startswith("SET_Jouet_Ours_")])
    return obj


def loft(bm, spine, largeur, epaisseur, face_vers, seg=12, mi=0, decalage=0.0):
    """Volume plat le long d'une courbe (oreille, ruban) : section en ellipse
    largeur(t) x epaisseur(t), à plat face à `face_vers`. `decalage` pousse la
    section vers cette face (pour poser un intérieur d'oreille dessus).
    Bout fermé en dôme, base ouverte (enfouie dans la tête)."""
    n = len(spine)
    anneaux = []
    for k, c in enumerate(spine):
        t = k / (n - 1)
        tan = (spine[min(k + 1, n - 1)] - spine[max(k - 1, 0)]).normalized()
        nrm = (face_vers - tan * face_vers.dot(tan)).normalized()   # vers la face avant
        cote = tan.cross(nrm).normalized()
        w, e = largeur(t), epaisseur(t)
        centre = c + nrm * decalage
        anneaux.append([bm.verts.new(centre + cote * (math.cos(a) * w) + nrm * (math.sin(a) * e))
                        for a in (2 * math.pi * i / seg for i in range(seg))])
    for a, b in zip(anneaux, anneaux[1:]):
        for i in range(seg):
            f = bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
            f.material_index = mi
    bout = bm.verts.new(spine[-1] + (spine[-1] - spine[-2]).normalized() * epaisseur(1.0) * 0.6
                        + (face_vers - face_vers.dot((spine[-1] - spine[-2]).normalized())
                           * (spine[-1] - spine[-2]).normalized()).normalized() * decalage)
    for i in range(seg):
        f = bm.faces.new((anneaux[-1][i], anneaux[-1][(i + 1) % seg], bout))
        f.material_index = mi


def bezier(points, n):
    """Courbe lisse (Catmull-Rom) passant par `points`, n échantillons."""
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for k in range(n):
        u = k / (n - 1) * (len(points) - 1)
        i = min(int(u), len(points) - 2)
        f = u - i
        p0, p1, p2, p3 = pts[i], pts[i + 1], pts[i + 2], pts[i + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f
                          + (-p0 + 3 * p1 - 3 * p2 + p3) * f * f * f))
    return out


def lapin(M):
    """Lapin en tissu assis sur l'oreiller, un peu avachi, regarde vers -Y.
    Vieux doudou : une oreille tombe sur le côté, l'autre se plie en arrière,
    deux boutons dépareillés en guise d'yeux, nez brodé, couture au milieu de
    la tête, pièce sur le ventre, coussinets de feutre, ruban au cou."""
    ref = bpy.data.objects.get("SET_Lit_Peluche_Corps") or bpy.data.objects["SET_Lit_Peluche"]
    rose = mat("M_Peluche_Rose", (0.42, 0.29, 0.27), 0.95)
    fil_clair = mat("M_Fil_Clair", (0.46, 0.41, 0.33), 0.9)
    o0 = V((0.75, 2.85, 0.69))
    avant = V((0, -1, 0))
    rot = Matrix.Rotation(math.radians(-12), 4, "Y") @ Matrix.Rotation(math.radians(6), 4, "X")
    tete = o0 + V((0.004, -0.012, 0.255))

    def T(p):  # repère de la tête (penchée sur le côté, un peu vers l'avant)
        return tete + (rot @ V(p))

    bm = bmesh.new()
    # Corps en poire, ventre bas et rond, dos un peu voûté.
    ellipsoide(bm, o0 + V((0, 0.012, 0.085)), (0.084, 0.074, 0.085))
    ellipsoide(bm, o0 + V((0, -0.008, 0.06)), (0.075, 0.07, 0.06))
    ellipsoide(bm, o0 + V((0, 0.014, 0.16)), (0.06, 0.054, 0.06))
    # Tête : œuf plus large aux joues, museau qui avance, front bombé.
    ellipsoide(bm, tete, (0.07, 0.063, 0.062), rot=rot)
    for s in (-1, 1):
        ellipsoide(bm, T((0.032 * s, -0.03, -0.018)), (0.036, 0.032, 0.03), rot=rot)
    ellipsoide(bm, T((0, -0.052, -0.02)), (0.026, 0.02, 0.019), rot=rot)
    ellipsoide(bm, T((0, -0.012, 0.03)), (0.05, 0.045, 0.035), rot=rot)
    for s in (-1, 1):
        # Bras effilés qui tombent le long du corps, pattes rondes posées.
        epaule = o0 + V((0.06 * s, -0.014, 0.17))
        coude = o0 + V((0.09 * s, -0.056, 0.115))
        patte = o0 + V((0.084 * s, -0.092, 0.062 if s < 0 else 0.07))
        capsule(bm, epaule, coude, 0.019, 0.016, n=6)
        capsule(bm, coude, patte, 0.016, 0.019, n=6)
        ellipsoide(bm, patte + V((0, -0.006, -0.004)), (0.02, 0.023, 0.02))
        # Cuisses, jambes tendues, gros pieds qui se relèvent.
        hanche = o0 + V((0.045 * s, -0.03, 0.03))
        cheville = o0 + V((0.06 * s, -0.115, 0.024))
        capsule(bm, hanche, cheville, 0.034, 0.025, n=6)
        ellipsoide(bm, cheville + V((0.003 * s, -0.02, 0.012)), (0.026, 0.038, 0.03),
                   rot=Matrix.Rotation(math.radians(-25), 4, "X"))
    bm = fondre(bm, 0.0028, 0.2, lisse=4)
    bvh = BVHTree.FromBMesh(bm)
    # Matériaux : 0 peluche, 1 feutre, 2 fil, 3 bouton, 4 pièce, 5 intérieur rose,
    # 6 ruban, 7 fil clair.

    # Oreilles plates, larges au milieu, bout arrondi ; intérieur de feutre rose.
    def largeur(t):
        return 0.0125 + 0.0105 * math.sin(math.pi * min(t * 1.15, 1.0)) ** 0.7

    def epaisseur(t):
        return 0.0062 - 0.0018 * t

    oreilles = {
        # Gauche : se lève puis tombe sur le côté, le long de la joue.
        -1: [T((-0.024, 0.006, 0.05)), T((-0.032, 0.004, 0.086)), T((-0.06, -0.004, 0.097)),
             T((-0.086, -0.012, 0.062)), T((-0.094, -0.02, 0.004)), T((-0.088, -0.028, -0.04))],
        # Droite : plus haute, se plie en arrière et retombe derrière la tête.
        1: [T((0.024, 0.004, 0.05)), T((0.03, 0.01, 0.098)), T((0.042, 0.032, 0.122)),
            T((0.062, 0.06, 0.108)), T((0.076, 0.074, 0.07)), T((0.082, 0.078, 0.032))],
    }
    for s, pts in oreilles.items():
        courbe = bezier(pts, 22)
        face = rot @ V((0.25 * s, -1, 0.15))
        loft(bm, courbe, largeur, epaisseur, face, seg=14, mi=0)
        interieur = courbe[3:-1]
        loft(bm, interieur, lambda t: largeur(0.12 + 0.82 * t) * 0.62, lambda t: 0.0016, face,
             seg=10, mi=5, decalage=epaisseur(0.5) - 0.0006)

    def sur(p, direction, ecart=0.15):
        return poser(bvh, p - direction * ecart, direction)

    # Yeux : un gros bouton à quatre trous (fil en croix), un petit bouton
    # rond plus bas (remplacé un jour), légèrement de travers.
    loc, nor = sur(T((-0.027, -0.06, 0.008)), rot @ V((0.1, 1, 0)))
    if loc:
        r = vers(nor)
        cylindre(bm, loc + nor * 0.002, 0.0115, 0.0105, 0.004, rot=r, seg=20, mi=3)
        for ang in (45, -45):
            d = r @ (Matrix.Rotation(math.radians(ang), 4, "Z") @ V((0.0055, 0, 0)))
            c = loc + nor * 0.0045
            capsule(bm, c - d, c + d, 0.0012, 0.0012, n=4, mi=7, seg=6)
    loc, nor = sur(T((0.029, -0.06, 0.0)), rot @ V((-0.1, 1, 0)))
    if loc:
        ellipsoide(bm, loc + nor * 0.003, (0.0085, 0.0085, 0.0055), rot=vers(nor), seg=16, anneaux=8, mi=3)
        coutures(bm, bvh, loc + V((0.006, 0, 0.012)), loc + V((0.014, 0, 0.012)), 1, -avant, 0.006, 2)
    # Nez brodé : triangle de points serrés, puis la bouche en Y.
    loc, nor = sur(T((0, -0.08, -0.013)), rot @ V((0, 1, 0)))
    if loc:
        r = vers(nor)
        for k in range(6):
            y = 0.0045 - k * 0.0016
            demi = 0.0065 * (1 - k / 6)
            c = loc + nor * 0.0012 + r @ V((0, y, 0))
            capsule(bm, c - r @ V((demi, 0, 0)), c + r @ V((demi, 0, 0)), 0.0011, 0.0011, n=4, mi=6, seg=6)
        bas = loc + r @ V((0, -0.006, 0)) + nor * 0.001
        capsule(bm, loc + r @ V((0, -0.003, 0)) + nor * 0.001, bas, 0.0009, 0.0009, n=4, mi=2, seg=6)
        for s in (-1, 1):
            capsule(bm, bas, bas + r @ V((0.007 * s, -0.004, 0)), 0.0009, 0.0009, n=4, mi=2, seg=6)
    # Pièce de tissu sur le ventre, de travers, points tout autour.
    loc, nor = sur(o0 + V((0.028, -0.06, 0.1)), V((0, 1, 0.1)))
    if loc:
        r = vers(nor) @ Matrix.Rotation(math.radians(-14), 4, "Z")
        ellipsoide(bm, loc + nor * 0.001, (0.026, 0.022, 0.0025), rot=r, seg=14, anneaux=6, mi=4)
        for i in range(10):
            a = 2 * math.pi * i / 10
            p = loc + nor * 0.003 + (r @ V((math.cos(a) * 0.024, math.sin(a) * 0.02, 0)))
            capsule(bm, p - (r @ V((math.cos(a), math.sin(a), 0))) * 0.004,
                    p + (r @ V((math.cos(a), math.sin(a), 0))) * 0.004, 0.0009, 0.0009, n=3, mi=2, seg=6)
    # Coussinets de feutre sous les pieds, avec trois petits points.
    for s in (-1, 1):
        pied = o0 + V((0.063 * s, -0.135, 0.036))
        loc, nor = sur(pied, V((0, 1, 0.25)), 0.12)
        if loc:
            r = vers(nor)
            ellipsoide(bm, loc - nor * 0.0004, (0.013, 0.017, 0.0024), rot=r, seg=14, anneaux=6, mi=1)
    # Queue en pompon, toute ronde, dans le dos.
    loc, nor = sur(o0 + V((0, 0.08, 0.04)), V((0, -1, 0)))
    if loc:
        for k in range(7):
            a = 2 * math.pi * k / 7
            ellipsoide(bm, loc + nor * 0.012 + V((math.cos(a) * 0.009, 0, math.sin(a) * 0.009)),
                       (0.011, 0.011, 0.011), seg=10, anneaux=6)
        ellipsoide(bm, loc + nor * 0.014, (0.014, 0.014, 0.014), seg=12, anneaux=8)
    # Ruban noué au cou, un peu défraîchi : tour, nœud, deux pans.
    cou_c = o0 + V((0, 0.004, 0.196))
    tour_pts = []
    for k in range(25):
        a = 2 * math.pi * k / 24
        d = V((math.cos(a), math.sin(a), 0))
        loc, nor = poser(bvh, cou_c, d)            # de l'intérieur : la surface du cou
        tour_pts.append((loc if loc else cou_c + d * 0.05) + d * 0.0025)
    loft(bm, tour_pts, lambda t: 0.0095, lambda t: 0.0018, V((0, 0, 1)), seg=8, mi=6)
    noeud = min(tour_pts, key=lambda p: p.y) + V((0.016, -0.006, 0.0))
    for s in (-1, 1):
        boucle = bezier([noeud, noeud + V((0.012 * s, -0.004, 0.008)), noeud + V((0.022 * s, -0.002, 0.0)),
                         noeud + V((0.012 * s, -0.004, -0.007)), noeud], 12)
        loft(bm, boucle, lambda t: 0.0055, lambda t: 0.0016, V((0, -1, 0)), seg=8, mi=6)
        pan = bezier([noeud, noeud + V((0.006 * s, -0.008, -0.014)), noeud + V((0.012 * s, -0.012, -0.03))], 10)
        loft(bm, pan, lambda t: 0.005 + 0.002 * t, lambda t: 0.0015, V((0, -1, 0.3)), seg=8, mi=6)
    ellipsoide(bm, noeud + V((0, -0.002, 0)), (0.0055, 0.0045, 0.006), seg=12, anneaux=8, mi=6)

    # Le tour du ruban se referme sur son premier point : sommets en double.
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    mats = [M["peluche"], M["feutre"], M["fil"], M["bouton"], M["piece"], rose, M["sauge"], fil_clair]
    ancien = bpy.data.objects.get("SET_Lit_Peluche")
    obj = nouvel_objet("SET_Lit_Peluche_Neuf", bm, mats, ref)
    supprimer([n for n in [o.name for o in bpy.data.objects]
               if n.startswith("SET_Lit_Peluche") and n != "SET_Lit_Peluche_Neuf"])
    obj.name = "SET_Lit_Peluche"
    obj.data.name = "SET_Lit_Peluche"
    return obj


# --------------------------------------------------------------------------
# Livres
# --------------------------------------------------------------------------

def livre_bm(T, H, D, ax_t, ax_h, ax_d, cote_dos, rng):
    """Livre centré à l'origine. T épaisseur, H hauteur, D profondeur (dos ->
    tranche). ax_* : index d'axe local ; cote_dos : ±1 (côté du dos sur ax_d).
    Matériaux : 0 couverture, 1 pages."""
    bm = bmesh.new()

    def P(t, h, d):
        p = [0.0, 0.0, 0.0]
        p[ax_t], p[ax_h], p[ax_d] = t, h, d * cote_dos
        return V(p)

    def taille(t, h, d):
        s = [0.0, 0.0, 0.0]
        s[ax_t], s[ax_h], s[ax_d] = t, h, d
        return tuple(s)

    c = max(0.0018, min(0.0035, T * 0.09))     # épaisseur d'un plat
    dos = min(T * 0.5, 0.012)                  # rayon apparent du dos
    # Plats (un peu plus grands que les pages), du dos à la tranche.
    for s in (-1, 1):
        boite(bm, P(s * (T / 2 - c / 2), 0, dos * 0.5), taille(c, H, D - dos), mi=0)
    # Bloc de pages, en retrait de 2-3 mm sur la tranche, la tête et le pied.
    retrait = 0.0025 + rng.random() * 0.001
    boite(bm, P(0, 0, dos * 0.5 - retrait / 2), taille(T - 2 * c, H - 2 * retrait, D - dos - retrait), mi=1)
    # Dos arrondi : demi-cylindre aplati, le long de la hauteur.
    rot_h = {0: Matrix.Rotation(math.pi / 2, 4, "Y"), 1: Matrix.Rotation(math.pi / 2, 4, "X"),
             2: Matrix.Identity(4)}[ax_h]
    centre_dos = P(0, 0, -(D / 2) + dos)
    geom = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=1, radius2=1, depth=H,
                                 matrix=Matrix.Translation(centre_dos) @ rot_h)
    for v in geom["verts"]:
        rel = v.co - centre_dos
        r = [rel.x, rel.y, rel.z]
        r[ax_t] *= T / 2
        # Seulement la moitié côté dos dépasse (l'autre est dans les pages).
        r[ax_d] = (min(0.0, r[ax_d] * cote_dos) * dos) * cote_dos
        v.co = centre_dos + V(r)
    matiere(geom, 0)
    # Deux nervures sur le dos, près de la tête et du pied.
    for z in (H / 2 - H * 0.12, -H / 2 + H * 0.12):
        n = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=1, radius2=1, depth=0.004,
                                  matrix=Matrix.Translation(centre_dos + P(0, z, 0)) @ rot_h)
        for v in n["verts"]:
            rel = v.co - (centre_dos + P(0, z, 0))
            r = [rel.x, rel.y, rel.z]
            r[ax_t] *= T / 2 * 0.97   # dans l'épaisseur : les livres de la pile ne se chevauchent pas
            r[ax_d] = (min(0.0, r[ax_d] * cote_dos) * dos * 1.25) * cote_dos
            v.co = centre_dos + P(0, z, 0) + V(r)
        matiere(n, 0)
    return bm


def detailler_livre(obj, M, spine_monde=None, rng=random):
    """Remplace un livre-boîte par un vrai livre de même encombrement."""
    centre, dim = boite_locale(obj)
    ax_t = min(range(3), key=lambda i: dim[i])
    autres = [i for i in range(3) if i != ax_t]
    if spine_monde is not None:
        # Le dos fait face à cette direction (monde) : axe local le plus aligné.
        loc_dir = obj.matrix_world.to_3x3().inverted() @ spine_monde
        ax_d = max(autres, key=lambda i: abs(loc_dir[i]))
        cote = -1 if loc_dir[ax_d] > 0 else 1   # le dos est du côté « - cote_dos »
    else:
        ax_d = min(autres, key=lambda i: dim[i])
        cote = rng.choice((-1, 1))
    ax_h = [i for i in autres if i != ax_d][0]
    couv = obj.material_slots[0].material if obj.material_slots else M["bleu"]
    bm = livre_bm(dim[ax_t], dim[ax_h], dim[ax_d], ax_t, ax_h, ax_d, cote, rng)
    bm.transform(Matrix.Translation(centre))
    remplacer(obj, bm, [couv, M["pages"]], lisse=False)


def livres(M):
    rng = random.Random(5)
    n = 0
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            continue
        if o.name.startswith("SET_Biblio_Livre_"):
            detailler_livre(o, M, spine_monde=V((0, -1, 0)), rng=rng)   # dos vers la pièce
        elif o.name.startswith(("OBJ_PileLivres_", "SET_Chaise_Livre_")):
            detailler_livre(o, M, rng=rng)
        else:
            continue
        n += 1
    # Table de nuit : le bloc devient deux livres empilés, un peu décalés.
    o = bpy.data.objects["SET_TableNuit_Livres"]
    centre, dim = boite_locale(o)
    bm = bmesh.new()
    for i, (dx, ang, h) in enumerate(((0.0, 0.0, 0.016), (0.006, 0.18, 0.014))):
        b = livre_bm(h, dim[0] * 0.98, dim[1] * (0.95 - i * 0.1), 2, 0, 1, 1, rng)
        z = -dim[2] / 2 + (0.016 if i else 0) + h / 2
        b.transform(Matrix.Translation(centre + V((dx, 0, z))) @ Matrix.Rotation(ang, 4, "Z"))
        if i:
            for f in b.faces:
                f.material_index += 2
        me = bpy.data.meshes.new("tmp")
        b.to_mesh(me)
        b.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    remplacer(o, bm, [M["bleu"], M["pages"], M["rouge"], M["pages"]], lisse=False)
    return n + 1


# --------------------------------------------------------------------------
# Jouets et petits objets
# --------------------------------------------------------------------------

def cube_jouet(obj, M):
    """Cube en bois à panneaux en creux (lettres effacées par l'usure)."""
    centre, dim = boite_locale(obj)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(centre) @ Matrix.Diagonal((*dim, 1)))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(dim) * 0.08, segments=2, affect="EDGES",
                    profile=0.6)
    grandes = [f for f in bm.faces if f.calc_area() > min(dim) ** 2 * 0.5]
    res = bmesh.ops.inset_individual(bm, faces=grandes, thickness=min(dim) * 0.14,
                                     depth=-min(dim) * 0.035)
    for f in grandes:
        f.material_index = 1
    second = {"M_Jouet_Rouge": M["papier"], "M_Jouet_Sauge": M["moutarde"],
              "M_Jouet_Moutarde": M["rouge"]}
    m0 = obj.material_slots[0].material
    remplacer(obj, bm, [m0, second.get(m0.name, M["papier"])], lisse=False)


def balle(obj, M):
    centre, dim = boite_locale(obj)
    r = dim.x / 2
    bm = bmesh.new()
    g = bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=r,
                                  matrix=Matrix.Translation(centre))
    for f in bm.faces:
        c = f.calc_center_median() - centre
        a = math.atan2(c.y, c.x)
        f.material_index = int(((a + math.pi) / (2 * math.pi)) * 6) % 2
    # Rainures entre les quartiers.
    for v in g["verts"]:
        c = v.co - centre
        a = math.atan2(c.y, c.x) * 3 / math.pi
        d = abs(a - round(a))
        if d < 0.06:
            v.co = centre + c * (1 - 0.025 * (1 - d / 0.06))
    remplacer(obj, bm, [obj.material_slots[0].material, M["papier"]])


def toupie(obj, M):
    centre, dim = boite_locale(obj)
    r = dim.x / 2
    h = dim.z
    bas = centre.z - h / 2
    profil = [(0.0, 0.0), (0.12, 0.05), (0.55, 0.32), (1.0, 0.5), (0.98, 0.58), (0.6, 0.68),
              (0.22, 0.74), (0.14, 0.78), (0.14, 1.0), (0.0, 1.0)]
    bm = bmesh.new()
    seg = 32
    anneaux = []
    for (pr, pz) in profil:
        anneaux.append([bm.verts.new((centre.x + math.cos(2 * math.pi * j / seg) * pr * r,
                                      centre.y + math.sin(2 * math.pi * j / seg) * pr * r,
                                      bas + pz * h)) for j in range(seg)])
    for i in range(len(anneaux) - 1):
        for j in range(seg):
            k = (j + 1) % seg
            f = bm.faces.new((anneaux[i][j], anneaux[i][k], anneaux[i + 1][k], anneaux[i + 1][j]))
            f.material_index = 1 if i in (2, 5) else 0
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    remplacer(obj, bm, [obj.material_slots[0].material, M["rouge"]])


def tambour(obj, M):
    centre, dim = boite_locale(obj)
    r = dim.x / 2
    h = dim.z
    bm = bmesh.new()
    cylindre(bm, centre, r * 0.94, r * 0.94, h * 0.86, seg=40, mi=0)
    for s in (-1, 1):
        # Cercles de bois et peau tendue.
        bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=r, radius2=r, depth=h * 0.08,
                              matrix=Matrix.Translation(centre + V((0, 0, s * (h / 2 - h * 0.04)))))
    for f in list(bm.faces):
        if f.material_index == 0 and abs(f.calc_center_median().z - centre.z) > h * 0.42:
            f.material_index = 1
    cylindre(bm, centre + V((0, 0, h / 2 - 0.002)), r * 0.93, r * 0.93, 0.004, seg=40, mi=2)
    # Cordage en zigzag.
    n = 10
    for i in range(n):
        a0 = 2 * math.pi * i / n
        a1 = 2 * math.pi * (i + 0.5) / n
        p0 = centre + V((math.cos(a0) * r * 0.955, math.sin(a0) * r * 0.955, h / 2 - h * 0.1))
        p1 = centre + V((math.cos(a1) * r * 0.955, math.sin(a1) * r * 0.955, -h / 2 + h * 0.1))
        p2 = centre + V((math.cos(a0 + 2 * math.pi / n) * r * 0.955,
                         math.sin(a0 + 2 * math.pi / n) * r * 0.955, h / 2 - h * 0.1))
        capsule(bm, p0, p1, 0.004, 0.004, n=10, mi=3, seg=6)
        capsule(bm, p1, p2, 0.004, 0.004, n=10, mi=3, seg=6)
    remplacer(obj, bm, [obj.material_slots[0].material, M["bois"], M["papier"], M["fil"]])


def reveil(obj, M):
    """Réveil à deux cloches. Repère local : +Z = cadran, +Y = haut."""
    centre, dim = boite_locale(obj)
    r = min(dim.x, dim.y) * 0.36
    prof = dim.z * 0.55
    bm = bmesh.new()
    rz = Matrix.Identity(4)
    c = centre + V((0, -dim.y * 0.06, 0))
    cylindre(bm, c, r, r, prof, rot=rz, seg=32, mi=0)
    # Lunette en laiton, cadran, index et aiguilles.
    bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=r * 1.06, radius2=r * 1.06,
                          depth=prof * 0.18, matrix=Matrix.Translation(c + V((0, 0, prof / 2))))
    for f in list(bm.faces):
        if f.material_index == 0 and f.calc_center_median().z > c.z + prof * 0.4:
            f.material_index = 2
    cylindre(bm, c + V((0, 0, prof / 2 + prof * 0.095)), r * 0.9, r * 0.9, 0.002, seg=32, mi=1)
    for i in range(12):
        a = 2 * math.pi * i / 12
        boite(bm, c + V((math.cos(a) * r * 0.75, math.sin(a) * r * 0.75, prof / 2 + prof * 0.1)),
              (0.003, 0.003, 0.002), mi=3)
    for ang, long in ((math.radians(60), 0.55), (math.radians(-35), 0.75)):
        d = V((math.cos(ang), math.sin(ang), 0))
        boite(bm, c + d * r * long * 0.45 + V((0, 0, prof / 2 + prof * 0.11)), (r * long, 0.003, 0.002),
              rot=Matrix.Rotation(ang, 4, "Z"), mi=3)
    # Cloches, marteau, pieds.
    for s in (-1, 1):
        b = c + V((s * r * 0.62, r * 0.95, 0))
        g = bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=8, radius=r * 0.42,
                                      matrix=Matrix.Translation(b) @ Matrix.Rotation(-s * 0.5, 4, "Z"))
        for v in g["verts"]:
            if (Matrix.Rotation(s * 0.5, 4, "Z") @ (v.co - b)).y < 0:
                v.co = b + (v.co - b) * 0.3
        matiere(g, 2)
        capsule(bm, c + V((s * r * 0.55, -r * 0.8, 0)), c + V((s * r * 0.8, -r * 1.25, 0)), 0.004, 0.006,
                n=4, mi=2, seg=8)
    capsule(bm, c + V((0, r, 0)), c + V((0, r * 1.25, 0)), 0.003, 0.003, n=3, mi=2, seg=8)
    capsule(bm, c + V((-r * 0.3, r * 1.25, 0)), c + V((r * 0.3, r * 1.25, 0)), 0.004, 0.004, n=4, mi=2, seg=8)
    remplacer(obj, bm, [obj.material_slots[0].material, M["papier"], M["laiton"], M["bouton"]])


def corbeille(obj, M):
    """Corbeille tressée évasée, remplie de papiers froissés."""
    centre, dim = boite_locale(obj)
    r_haut = dim.x / 2
    r_bas = r_haut * 0.78
    h = dim.z
    bas = centre.z - h / 2
    bm = bmesh.new()
    seg, rangs = 48, 12
    ext, inte = [], []
    for i in range(rangs + 1):
        t = i / rangs
        rr = r_bas + (r_haut - r_bas) * t
        e_, i_ = [], []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            # Tressage : côtes verticales et rangs décalés.
            tresse = 0.006 * math.cos(a * 24 + (math.pi if i % 2 else 0)) + 0.003
            e_.append(bm.verts.new((centre.x + math.cos(a) * (rr + tresse), centre.y + math.sin(a) * (rr + tresse),
                                    bas + t * h)))
            i_.append(bm.verts.new((centre.x + math.cos(a) * (rr - 0.008), centre.y + math.sin(a) * (rr - 0.008),
                                    bas + max(t * h, 0.01))))
        ext.append(e_)
        inte.append(i_)
    for i in range(rangs):
        for j in range(seg):
            k = (j + 1) % seg
            bm.faces.new((ext[i][j], ext[i][k], ext[i + 1][k], ext[i + 1][j]))
            bm.faces.new((inte[i][j], inte[i + 1][j], inte[i + 1][k], inte[i][k]))
    for j in range(seg):
        k = (j + 1) % seg
        bm.faces.new((ext[-1][j], ext[-1][k], inte[-1][k], inte[-1][j]))
    bm.faces.new(list(reversed(ext[0])))
    bm.faces.new(inte[0])
    # Bord roulé (sous la hauteur d'origine : l'îlot garde sa hauteur).
    for j in range(seg):
        a = 2 * math.pi * j / seg
        ellipsoide(bm, centre + V((math.cos(a) * r_haut, math.sin(a) * r_haut, h / 2 - 0.012)),
                   (0.014, 0.014, 0.012), seg=8, anneaux=6, mi=0)
    # Fond de papiers tassés juste sous le bord : la corbeille reste une
    # marche (vers les tiroirs du bureau), l'ombre ne tombe pas dedans.
    haut_papiers = h / 2 - 0.016
    cylindre(bm, centre + V((0, 0, haut_papiers - 0.006)), r_haut - 0.006, r_haut - 0.006, 0.012,
             seg=seg, mi=1)
    # Papiers froissés, à moitié enfoncés (bosses de 3 cm au plus).
    rng = random.Random(9)
    for _ in range(8):
        a = rng.uniform(0, 2 * math.pi)
        d = rng.uniform(0, r_haut * 0.6)
        rr = rng.uniform(0.025, 0.04)
        g = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=rr,
                                       matrix=Matrix.Translation(centre + V((math.cos(a) * d, math.sin(a) * d,
                                                                             haut_papiers - rr * 0.3))))
        for v in g["verts"]:
            v.co += V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * rr * 0.25
        matiere(g, 1)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    remplacer(obj, bm, [obj.material_slots[0].material, M["papier"]], lisse=False)


def cartable(obj, M):
    """Cartable en cuir : corps arrondi, rabat, deux sangles à boucle, poignée.
    Face avant : -Y local."""
    centre, dim = boite_locale(obj)
    bm = bmesh.new()
    corps = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(centre + V((0, dim.y * 0.05, -dim.z * 0.04)))
                                  @ Matrix.Diagonal((dim.x * 0.96, dim.y * 0.86, dim.z * 0.9, 1)))
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges], offset=min(dim) * 0.18, segments=3, affect="EDGES")
    # Rabat : plaque courbe sur le haut et les 2/3 de l'avant.
    rx, ry, rz = dim.x * 0.98, dim.y, dim.z
    av = centre.y - ry / 2
    rabat = []
    pts_haut = [V((centre.x + x, av + 0.004 + (ry * 0.9) * (1 - math.cos(min(1, t) * math.pi / 2)), 0))
                for x in (-rx / 2, rx / 2) for t in ()]
    n = 10
    for i in range(n + 1):
        t = i / n
        if t < 0.35:   # dessus, de l'arrière vers l'avant
            y = centre.y + ry * 0.4 - (t / 0.35) * ry * 0.85
            z = centre.z + rz * 0.43 + 0.006
        else:          # descend devant
            y = av - 0.006
            z = centre.z + rz * 0.43 - ((t - 0.35) / 0.65) * rz * 0.62
        rabat.append((y, z))
    rangee = []
    for (y, z) in rabat:
        rangee.append([bm.verts.new((centre.x + x * rx / 2 * (1 - 0.0 * 0), y, z)) for x in (-1, -0.5, 0, 0.5, 1)])
    for i in range(len(rangee) - 1):
        for j in range(4):
            f = bm.faces.new((rangee[i][j], rangee[i][j + 1], rangee[i + 1][j + 1], rangee[i + 1][j]))
            f.material_index = 1
    # Coins arrondis du rabat : on rentre les deux derniers sommets latéraux.
    for v in (rangee[-1][0], rangee[-1][4]):
        v.co.x = centre.x + (v.co.x - centre.x) * 0.8
        v.co.z += rz * 0.04
    solid = bmesh.ops.solidify(bm, geom=[f for f in bm.faces if f.material_index == 1], thickness=0.004)
    for s in (-1, 1):
        x = centre.x + s * rx * 0.25
        boite(bm, V((x, av - 0.012, centre.z - rz * 0.05)), (0.022, 0.004, rz * 0.4), mi=1)
        boite(bm, V((x, av - 0.015, centre.z - rz * 0.18)), (0.03, 0.004, 0.028), mi=2)
        boite(bm, V((x, av - 0.017, centre.z - rz * 0.18)), (0.018, 0.003, 0.016), mi=3)
    # Poignée.
    for i in range(9):
        a = math.pi * i / 8
        p = centre + V((math.cos(a) * dim.x * 0.16, ry * 0.05, rz * 0.45 + math.sin(a) * rz * 0.12))
        ellipsoide(bm, p, (0.012, 0.012, 0.012), seg=8, anneaux=6, mi=1)
    m0 = obj.material_slots[0].material
    remplacer(obj, bm, [m0, m0, M["laiton"], M["bouton"]])


def pot_crayons(obj, M):
    centre, dim = boite_locale(obj)
    r = dim.x / 2
    h = dim.z
    bm = bmesh.new()
    bas = centre.z - h / 2
    # Pot creux.
    g = bmesh.ops.create_cone(bm, cap_ends=False, segments=24, radius1=r, radius2=r * 1.04, depth=h,
                              matrix=Matrix.Translation(centre))
    bmesh.ops.solidify(bm, geom=faces_de(g["verts"]), thickness=0.004)
    cylindre(bm, centre + V((0, 0, -h / 2 + 0.003)), r, r, 0.006, seg=24, mi=0)
    couleurs = [1, 2, 3, 1]
    rng = random.Random(4)
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.4
        base = centre + V((math.cos(a) * r * 0.45, math.sin(a) * r * 0.45, -h / 2 + 0.008))
        axe = V((math.cos(a) * 0.25, math.sin(a) * 0.25, 1)).normalized()
        L = h * rng.uniform(1.3, 1.8)
        rot = orienter(axe)
        cylindre(bm, base + axe * L / 2, 0.0045, 0.0045, L, rot=rot, seg=6, mi=couleurs[i])
        cylindre(bm, base + axe * (L + 0.008), 0.0045, 0.0007, 0.016, rot=rot, seg=6, mi=4)
    remplacer(obj, bm, [obj.material_slots[0].material, M["rouge"], M["sauge"], M["bleu"], M["papier"]])


def globe(M):
    """Cercle méridien en laiton et axe autour du globe existant."""
    g = bpy.data.objects["SET_Bureau_Globe"]
    c = g.matrix_world.translation
    r = g.dimensions.x / 2
    bm = bmesh.new()
    inc = Matrix.Rotation(math.radians(23), 4, "Y")
    for i in range(33):
        a = math.pi * 1.15 * i / 32 - math.pi * 0.575
        p = c + inc @ V((math.sin(a) * r * 1.1, 0, math.cos(a) * r * 1.1))
        ellipsoide(bm, p, (0.0045, 0.0045, 0.0045), seg=8, anneaux=6)
    capsule(bm, c + inc @ V((0, 0, -r * 1.12)), c + inc @ V((0, 0, r * 1.12)), 0.003, 0.003, n=12, seg=8)
    if not bpy.data.objects.get("SET_Bureau_Globe_Meridien"):
        nouvel_objet("SET_Bureau_Globe_Meridien", bm, [M["laiton"]], g)
    # Continents : quelques bosses à peine marquées sur le globe.
    gbm = bmesh.new()
    gbm.from_mesh(g.data)
    if len(gbm.verts) < 400:
        gc, _ = boite_locale(g)
        bmesh.ops.subdivide_edges(gbm, edges=list(gbm.edges), cuts=1, use_grid_fill=True)
        rr = sum(((v.co - gc).length for v in gbm.verts)) / len(gbm.verts)
        for v in gbm.verts:
            n = (v.co - gc).normalized()
            bruit = math.sin(n.x * 7 + 1) * math.sin(n.y * 5 + 2) * math.cos(n.z * 6)
            v.co = gc + n * rr * (1 + 0.012 * max(0.0, bruit))
    remplacer(g, gbm, [m for m in g.data.materials])


def etoile_bm(centre, r, ep, rot):
    bm = bmesh.new()
    haut, bas = [], []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        p = V((math.cos(a) * rr, 0, math.sin(a) * rr))
        haut.append(bm.verts.new(centre + rot @ (p + V((0, ep / 2, 0)))))
        bas.append(bm.verts.new(centre + rot @ (p - V((0, ep / 2, 0)))))
    bm.faces.new(haut)
    bm.faces.new(list(reversed(bas)))
    for i in range(10):
        k = (i + 1) % 10
        bm.faces.new((haut[i], bas[i], bas[k], haut[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def mobile(M):
    for n in ("SET_Mobile_Etoile_2", "SET_Mobile_Etoile_3"):
        o = bpy.data.objects[n]
        centre, dim = boite_locale(o)
        remplacer(o, etoile_bm(centre, dim.x / 2, dim.y, Matrix.Identity(4)),
                  [o.material_slots[0].material], lisse=False)
    o = bpy.data.objects["SET_Mobile_Lune"]
    centre, dim = boite_locale(o)
    bm = bmesh.new()
    r = dim.z / 2
    # Croissant : un disque dont on creuse un second disque décalé.
    n = 24
    pts = []
    for i in range(n + 1):
        a = -math.pi * 0.8 + 1.6 * math.pi * i / n
        pts.append(V((0, math.cos(a) * r, math.sin(a) * r)))
    for i in range(n, -1, -1):
        a = -math.pi * 0.8 + 1.6 * math.pi * i / n
        pts.append(V((0, math.cos(a) * r * 0.78 + r * 0.32, math.sin(a) * r * 0.78)))
    ep = dim.x
    h = [bm.verts.new(centre + p + V((ep / 2, 0, 0))) for p in pts]
    b = [bm.verts.new(centre + p - V((ep / 2, 0, 0))) for p in pts]
    bm.faces.new(h)
    bm.faces.new(list(reversed(b)))
    for i in range(len(pts)):
        k = (i + 1) % len(pts)
        bm.faces.new((h[i], b[i], b[k], h[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    remplacer(o, bm, [o.material_slots[0].material], lisse=False)


# --------------------------------------------------------------------------
# Meubles
# --------------------------------------------------------------------------

SANS_CHANFREIN = ("SET_Sol", "SET_Plafond", "SET_Mur", "SET_Brouillard", "SET_Tapis", "SET_Fenetre_Vitre",
                  "SET_Bureau_Feuille", "SET_Bureau_Dessin", "SET_Cadre_", "ZONE_", "LUM_")


def chanfreiner(M):
    n = 0
    for o in bpy.data.objects:
        if o.type != "MESH" or not o.name.startswith(("SET_", "OBJ_")) or o.name.startswith(SANS_CHANFREIN):
            continue
        if len(o.data.vertices) != 8 or o.name.startswith(("SET_Biblio_Livre", "OBJ_PileLivres")):
            continue
        dim = boite_locale(o)[1]
        mini = min(dim)
        if mini < 0.004:
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        doux = o.name.startswith(("SET_Lit_Matelas", "SET_Coffre"))
        larg = min(mini * (0.3 if doux else 0.18), 0.03 if doux else 0.008)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=larg, segments=3 if doux else 2,
                        affect="EDGES", profile=0.5, clamp_overlap=True)
        mats = [s.material for s in o.material_slots]
        # Panneaux moulurés : portes d'armoire, façades de tiroirs, porte.
        if o.name.startswith(("SET_Armoire_Porte_", "SET_Bureau_Tiroir_", "SET_Porte")) and o.name.endswith(
                ("Porte_D", "Porte_G", "Facade", "Porte")):
            grandes = sorted(bm.faces, key=lambda f: f.calc_area(), reverse=True)[:2]
            bmesh.ops.inset_individual(bm, faces=grandes, thickness=mini * 0.0 + min(
                sorted(dim)[1] * 0.12, 0.05), depth=-0.004)
        remplacer(o, bm, mats, lisse=False)
        n += 1
    return n


def boutons_tiroirs(M):
    for i in (1, 2, 3):
        f = bpy.data.objects.get(f"SET_Bureau_Tiroir_{i}_Facade")
        if not f or bpy.data.objects.get(f"SET_Bureau_Bouton_Tiroir_{i}"):
            continue
        centre, dim = boite_locale(f)
        ax = min(range(3), key=lambda k: dim[k])
        # Le bouton sort côté pièce (face la plus proche du centre de la chambre).
        mw = f.matrix_world
        dirs = []
        for s in (-1, 1):
            p = centre.copy()
            p[ax] += s * dim[ax] / 2
            dirs.append(((mw @ p - V((2.5, 2.0, 0.5))).length, s, p))
        _, s, p = min(dirs)
        n = V((0, 0, 0))
        n[ax] = s
        bm = bmesh.new()
        ellipsoide(bm, p + n * 0.012, (0.014, 0.014, 0.014), seg=12, anneaux=8)
        cylindre(bm, p + n * 0.005, 0.005, 0.005, 0.01, rot=vers(n), seg=8)
        o = bpy.data.objects.new(f"SET_Bureau_Bouton_Tiroir_{i}", bpy.data.meshes.new("b"))
        for c in f.users_collection:
            c.objects.link(o)
        o.parent = f
        o.matrix_parent_inverse = Matrix.Identity(4)
        o.matrix_basis = Matrix.Identity(4)
        bpy.context.view_layer.update()
        remplacer(o, bm, [M["laiton"]])


def oreiller(M):
    o = bpy.data.objects["SET_Lit_Oreiller"]
    centre, dim = boite_locale(o)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=6, use_grid_fill=True)
    for v in bm.verts:
        x, y, z = v.co
        bord = max(abs(x), abs(y)) ** 3
        v.co = V((x * dim.x / 2 * (1 - 0.04 * abs(z)), y * dim.y / 2 * (1 - 0.06 * abs(z)),
                  z * dim.z / 2 * (1 - 0.85 * bord))) + centre
    sub = bpy.data.meshes.new("tmp")
    bm.to_mesh(sub)
    bm.free()
    tmp = bpy.data.objects.new("TMP_Oreiller", sub)
    bpy.context.scene.collection.objects.link(tmp)
    tmp.modifiers.new("S", "SUBSURF").levels = 1
    figer(tmp)
    bm = bmesh.new()
    bm.from_mesh(tmp.data)
    me = tmp.data
    bpy.data.objects.remove(tmp)
    bpy.data.meshes.remove(me)
    remplacer(o, bm, [s.material for s in o.material_slots])


# --------------------------------------------------------------------------

def remplacer_monde(obj, bm, mats, lisse=True):
    """Comme remplacer(), bm étant en coordonnées monde."""
    bm.transform(obj.matrix_world.inverted())
    return remplacer(obj, bm, mats, lisse)


def boite_monde(obj):
    ws = [obj.matrix_world @ v.co for v in obj.data.vertices]
    mn = V((min(p.x for p in ws), min(p.y for p in ws), min(p.z for p in ws)))
    mx = V((max(p.x for p in ws), max(p.y for p in ws), max(p.z for p in ws)))
    return mn, mx


def tour(bm, base, profil, seg=16, mi=0):
    """Pièce tournée : profil [(rayon, z)] de bas en haut, fermée."""
    anneaux = []
    for r, z in profil:
        if r < 1e-5:
            anneaux.append([bm.verts.new(base + V((0, 0, z)))])
        else:
            anneaux.append([bm.verts.new(base + V((math.cos(2 * math.pi * j / seg) * r,
                                                   math.sin(2 * math.pi * j / seg) * r, z)))
                            for j in range(seg)])
    for a, b in zip(anneaux, anneaux[1:]):
        for j in range(seg):
            k = (j + 1) % seg
            if len(a) == 1:
                f = bm.faces.new((a[0], b[k], b[j]))
            elif len(b) == 1:
                f = bm.faces.new((a[j], a[k], b[0]))
            else:
                f = bm.faces.new((a[j], a[k], b[k], b[j]))
            f.material_index = mi
    return anneaux


def planche(bm, centre, taille, rot=None, mi=0, chanfrein=0.004):
    avant = set(bm.faces)
    g = bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(centre) @ (rot or Matrix.Identity(4))
                              @ Matrix.Diagonal((*taille, 1)))
    aretes = list({e for v in g["verts"] for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=aretes, offset=min(chanfrein, min(taille) * 0.3), segments=1, affect="EDGES",
                    clamp_overlap=True)
    for f in set(bm.faces) - avant:
        f.material_index = mi


# --------------------------------------------------------------------------
# Coffre à jouets
# --------------------------------------------------------------------------

def coffre(M):
    """Coffre en planches peint, cerclé de laiton, ouvert, plein de jouets ;
    un bras de poupée pend par-dessus le bord. Repère local de la caisse :
    -Y = face avant (vers la pièce)."""
    caisse = bpy.data.objects["SET_Coffre_Caisse"]
    c, d = boite_locale(caisse)
    bas, haut = c.z - d.z / 2, c.z + d.z / 2
    pied = 0.035
    ep = 0.026
    bm = bmesh.new()
    # 0 bois peint, 1 laiton, 2 noir, 3 rouge, 4 moutarde, 5 porcelaine, 6 tissu
    z0 = bas + pied
    hauteur = haut - z0
    n_pl = 3
    gap = 0.004
    hp = (hauteur - gap * (n_pl - 1)) / n_pl
    for i in range(n_pl):
        zc = z0 + hp / 2 + i * (hp + gap)
        for s in (-1, 1):
            planche(bm, V((c.x, c.y + s * (d.y / 2 - ep / 2), zc)), (d.x, ep, hp))
            planche(bm, V((c.x + s * (d.x / 2 - ep / 2), c.y, zc)), (ep, d.y - 2 * ep, hp))
    planche(bm, V((c.x, c.y, z0 + 0.012)), (d.x - 2 * ep, d.y - 2 * ep, 0.024))
    # Montants d'angle (renforts verticaux), feuillards de laiton, rivets.
    for sx in (-1, 1):
        for sy in (-1, 1):
            coin = V((c.x + sx * d.x / 2, c.y + sy * d.y / 2, 0))
            planche(bm, coin + V((-sx * 0.022, -sy * 0.022, z0 + hauteur / 2)), (0.05, 0.05, hauteur + 0.004))
            for zz in (z0 + 0.05, haut - 0.05):
                for ax in ((1, 0), (0, 1)):
                    taille = (0.004, 0.09, 0.06) if ax[0] else (0.09, 0.004, 0.06)
                    off = V((sx * 0.003, -sy * 0.043, 0)) if ax[0] else V((-sx * 0.043, sy * 0.003, 0))
                    boite(bm, coin + off + V((0, 0, zz)), taille, mi=1)
                    for k in (-1, 1):
                        p = coin + off + V((0, 0, zz)) + (V((0, k * 0.025, 0)) if ax[0] else V((k * 0.025, 0, 0)))
                        ellipsoide(bm, p + (V((sx * 0.003, 0, 0)) if ax[0] else V((0, sy * 0.003, 0))),
                                   (0.005, 0.005, 0.005), seg=8, anneaux=4, mi=1)
            # Pied boule.
            ellipsoide(bm, coin + V((-sx * 0.04, -sy * 0.04, bas + pied / 2)), (0.03, 0.03, pied / 2 + 0.002),
                       seg=12, anneaux=6, mi=0)
    # Serrure : platine, entrée de clé.
    av = c.y - d.y / 2
    boite(bm, V((c.x, av - 0.003, haut - 0.06)), (0.075, 0.004, 0.09), mi=1)
    cylindre(bm, V((c.x, av - 0.006, haut - 0.05)), 0.008, 0.008, 0.003,
             rot=Matrix.Rotation(math.pi / 2, 4, "X"), seg=10, mi=2)
    boite(bm, V((c.x, av - 0.006, haut - 0.068)), (0.006, 0.003, 0.016), mi=2)
    # Poignées latérales en laiton.
    for s in (-1, 1):
        x = c.x + s * (d.x / 2 + 0.004)
        for i in range(11):
            a = math.pi * i / 10
            ellipsoide(bm, V((x + s * math.sin(a) * 0.025, c.y + math.cos(a) * 0.06, haut - 0.12 - math.sin(a) * 0.02)),
                       (0.007, 0.007, 0.007), seg=8, anneaux=4, mi=1)
        boite(bm, V((x, c.y, haut - 0.11)), (0.004, 0.15, 0.03), mi=1)
    # Intérieur : un lit de jouets juste sous le bord (le dessus reste
    # praticable), un cube, une balle, un bras de poupée qui pend dehors.
    fond = haut - 0.07
    boite(bm, V((c.x, c.y, fond - 0.005)), (d.x - 2 * ep - 0.004, d.y - 2 * ep - 0.004, 0.01), mi=6)
    rng = random.Random(21)
    # Cubes en vrac, de tailles variées, à moitié enfouis les uns dans les autres.
    places = [(-0.27, 0.12), (-0.18, -0.1), (-0.05, 0.13), (0.02, -0.02), (0.1, 0.12), (0.27, -0.12),
              (-0.28, -0.05), (0.13, -0.11), (-0.1, 0.02)]
    for i, (px, py) in enumerate(places):
        t = rng.uniform(0.055, 0.085)
        p = V((c.x + px + rng.uniform(-0.02, 0.02), c.y + py + rng.uniform(-0.02, 0.02), fond + t * 0.35))
        planche(bm, p, (t, t, t), rot=Matrix.Rotation(rng.uniform(0, 1.5), 4, "Z")
                @ Matrix.Rotation(rng.uniform(-0.5, 0.5), 4, "X"), mi=(3, 4, 0)[i % 3], chanfrein=0.007)
    # Balle à quartiers et petite balle.
    for (px, py, r) in ((0.21, 0.06, 0.075), (-0.2, 0.04, 0.045)):
        e = ellipsoide(bm, V((c.x + px, c.y + py, fond + r * 0.45)), (r, r, r), seg=16, anneaux=10, mi=3)
        for f in faces_de(e["verts"]):
            if int((math.atan2(f.calc_center_median().y - c.y - py, f.calc_center_median().x - c.x - px)
                    + math.pi) / (math.pi / 3)) % 2:
                f.material_index = 4
    # Chiffon qui dépasse du bord (écharpe rouge).
    for i in range(10):
        t = i / 9
        ellipsoide(bm, V((c.x + 0.3 - t * 0.04, c.y + d.y / 2 - ep - 0.02 - t * 0.005, fond + 0.02 + t * 0.05)),
                   (0.035, 0.014, 0.03), seg=10, anneaux=6, mi=3)
    # Bras de poupée en porcelaine (fondu d'un seul tenant) : épaule dans le
    # coffre, avant-bras par-dessus le rebord avant, main qui pend.
    epaule = V((c.x - 0.1, c.y - 0.06, fond + 0.035))
    coude = V((c.x - 0.14, av + 0.012, haut + 0.028))
    poignet = V((c.x - 0.15, av - 0.035, haut - 0.09))
    bras = bmesh.new()
    capsule(bras, epaule, coude, 0.024, 0.02, n=14, seg=12)
    capsule(bras, coude, poignet, 0.02, 0.015, n=14, seg=12)
    ellipsoide(bras, poignet + V((0, -0.004, -0.032)), (0.022, 0.012, 0.034), seg=12, anneaux=8)
    for k in range(4):
        base = poignet + V((-0.012 + k * 0.008, -0.004, -0.06))
        capsule(bras, base, base + V((0, -0.006, -0.028 + abs(k - 1.5) * 0.005)), 0.005, 0.0042, n=6, seg=8)
    capsule(bras, poignet + V((0.016, -0.002, -0.03)), poignet + V((0.024, -0.012, -0.055)), 0.006, 0.005, n=5, seg=8)
    bras = fondre(bras, 0.003, 0.4, lisse=4)
    for f in bras.faces:
        f.material_index = 5
    me = bpy.data.meshes.new("TMP_Bras")
    bras.to_mesh(me)
    bras.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    m_sauge = caisse.material_slots[0].material
    remplacer(caisse, bm, [m_sauge, M["laiton"], M["bouton"], M["rouge"], M["moutarde"], M["papier"],
                           M["feutre"]], lisse=False)

    # Couvercle : trois planches, cerclage, moraillon côté opposé à la charnière.
    lid = bpy.data.objects["SET_Coffre_Couvercle"]
    lc, ld = boite_locale(lid)
    ax_t = min(range(3), key=lambda i: ld[i])
    autres = [i for i in range(3) if i != ax_t]
    ax_l = max(autres, key=lambda i: ld[i])     # longueur
    ax_w = min(autres, key=lambda i: ld[i])     # largeur (charnière -> avant)
    piv = bpy.data.objects["SET_Coffre_Couvercle_Pivot"].matrix_world.translation
    piv_l = lid.matrix_world.inverted() @ piv
    sens_avant = -1 if piv_l[ax_w] > lc[ax_w] else 1

    def Q(t, l, w):
        p = [0.0, 0.0, 0.0]
        p[ax_t], p[ax_l], p[ax_w] = t, l, w
        return lc + V(p)

    def S(t, l, w):
        s = [0.0, 0.0, 0.0]
        s[ax_t], s[ax_l], s[ax_w] = t, l, w
        return tuple(s)

    bm = bmesh.new()
    wp = (ld[ax_w] - 2 * 0.004) / 3
    for i in range(3):
        planche(bm, Q(0, 0, -ld[ax_w] / 2 + wp / 2 + i * (wp + 0.004)), S(ld[ax_t], ld[ax_l], wp))
    for s in (-1, 1):
        # Feuillards de laiton en travers, près des bouts.
        boite(bm, Q(0, s * (ld[ax_l] / 2 - 0.07), 0), S(ld[ax_t] + 0.006, 0.035, ld[ax_w] + 0.004), mi=1)
    # Moraillon : patte qui descend de l'avant du couvercle.
    boite(bm, Q(0, 0, sens_avant * (ld[ax_w] / 2 + 0.03)), S(0.006, 0.05, 0.07), mi=1)
    remplacer(lid, bm, [lid.material_slots[0].material, M["laiton"]], lisse=False)


# --------------------------------------------------------------------------
# Lit
# --------------------------------------------------------------------------

def lit(M):
    """Lit d'enfant : couverture molletonnée qui tombe sur le côté, drap
    rabattu, volant plissé, pieds tournés, montants à pommeau, panneaux
    moulurés, lune et étoiles sur l'arche, passepoil du matelas."""
    O = bpy.data.objects
    m_couv = bpy.data.materials["M_Couverture"]
    m_drap = bpy.data.materials["M_Matelas"]
    m_bois = bpy.data.materials["M_Bois_Meuble"]

    # --- Couverture (dessus + retombée côté pièce, d'un seul tenant).
    couv = O["SET_Lit_Couverture"]
    mn, mx = boite_monde(couv)
    ret = O.get("SET_Lit_Couverture_Retombee")
    bas_ret = boite_monde(ret)[0].z if ret else mn.z - 0.2
    x0, x1 = mn.x, mx.x - 0.01
    y0, y1 = mn.y + 0.03, mx.y
    z_top = mx.z - 0.01
    # Section transversale (x, z) : bordée contre le mur, dessus plat, bord
    # arrondi, puis tombe le long du lit.
    section = [(x0, z_top - 0.05), (x0 + 0.03, z_top - 0.005)]
    nx = 30
    for i in range(nx + 1):
        section.append((x0 + 0.06 + (x1 - 0.05 - x0 - 0.06) * i / nx, z_top))
    for i in range(1, 7):
        a = (math.pi / 2) * i / 6
        section.append((x1 - 0.05 + math.sin(a) * 0.05, z_top - 0.05 + math.cos(a) * 0.05))
    nz = 10
    for i in range(1, nz + 1):
        section.append((x1 + 0.002, z_top - 0.05 - (z_top - 0.05 - bas_ret) * i / nz))
    ny = 56
    bm = bmesh.new()
    grille = []
    for j in range(ny + 1):
        y = y0 + (y1 - y0) * j / ny
        rang = []
        for k, (x, z) in enumerate(section):
            chute = max(0.0, (z_top - 0.05 - z) / max(z_top - 0.05 - bas_ret, 1e-3))
            dz = 0.0
            dx = 0.0
            if chute == 0.0 and k > 1:
                # Molleton : losanges piqués + quelques plis lâches.
                u, v = (x + y) / 0.2, (x - y) / 0.2
                pique = math.exp(-((u - round(u)) * 6) ** 2) + math.exp(-((v - round(v)) * 6) ** 2)
                dz = -0.006 * min(pique, 1.0) + 0.008 * math.sin(y * 9 + x * 3) * math.sin(x * 5)
            else:
                # Plis verticaux de la retombée, plus profonds vers l'ourlet.
                dx = (0.006 + 0.014 * chute) * math.sin(y * 31 + math.sin(y * 7) * 2)
                dz = chute * 0.025 * math.sin(y * 13 + 1.3)
            # Pied du lit : le tissu s'arrondit vers le bas.
            fin = max(0.0, 1 - (y - y0) / 0.06)
            dz -= 0.04 * fin * fin
            rang.append(bm.verts.new((x + dx, y, z + dz)))
        grille.append(rang)
    for j in range(ny):
        for k in range(len(section) - 1):
            bm.faces.new((grille[j][k], grille[j][k + 1], grille[j + 1][k + 1], grille[j + 1][k]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.022)
    # Drap rabattu sur la couverture, côté oreiller.
    rabat = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.022, radius2=0.022,
                                  depth=x1 - x0 - 0.02,
                                  matrix=Matrix.Translation(V(((x0 + x1) / 2, y1 - 0.02, z_top + 0.012)))
                                  @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Diagonal((0.6, 1, 1, 1)))
    matiere(rabat, 1)
    boite(bm, V(((x0 + x1) / 2, y1 - 0.08, z_top + 0.004)), (x1 - x0 - 0.04, 0.12, 0.006), mi=1)
    remplacer_monde(couv, bm, [m_couv, m_drap])
    if ret:
        supprimer([ret.name])

    # --- Volant plissé (sous la retombée).
    vol = O["SET_Lit_Volant"]
    mn, mx = boite_monde(vol)
    xm = (mn.x + mx.x) / 2
    bm = bmesh.new()
    ny, nzv = 120, 6
    g2 = []
    for j in range(ny + 1):
        y = mn.y + (mx.y - mn.y) * j / ny
        pli = math.sin(y * 2 * math.pi / 0.07)
        pli = math.copysign(abs(pli) ** 0.5, pli)       # plis creux, bien marqués
        rang = []
        for i in range(nzv + 1):
            z = mn.z + (mx.z - mn.z) * i / nzv
            ouvert = 1.0 - i / nzv * 0.6                 # plus évasé vers le bas
            rang.append(bm.verts.new((xm + 0.008 * pli * ouvert, y, z + (0.004 * math.sin(y * 11) if i == 0 else 0))))
        g2.append(rang)
    for j in range(ny):
        for i in range(nzv):
            bm.faces.new((g2[j][i], g2[j + 1][i], g2[j + 1][i + 1], g2[j][i + 1]))
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.004)
    remplacer_monde(vol, bm, [vol.material_slots[0].material])

    # --- Pieds tournés, devenant montants à pommeau (hauts à la tête).
    tete_y = boite_monde(O["SET_Lit_TeteDeLit"])[0].y
    for i in (1, 2, 3, 4):
        p = O[f"SET_Lit_Pied_{i}"]
        mn, mx = boite_monde(p)
        base = V(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
        r = (mx.x - mn.x) / 2
        cote_tete = abs(base.y - tete_y) < 0.1
        h = 1.28 if cote_tete else 0.82
        prof = [(0, 0), (r * 0.7, 0), (r * 0.8, 0.03), (r * 0.6, 0.08), (r * 0.75, 0.16), (r, 0.2), (r, h - 0.1),
                (r * 1.1, h - 0.08), (r * 0.6, h - 0.06), (r * 0.55, h - 0.045)]
        bm = bmesh.new()
        tour(bm, base, prof + [(0, h - 0.045)], seg=16)
        ellipsoide(bm, base + V((0, 0, h)), (r * 1.15, r * 1.15, r * 1.15), seg=16, anneaux=10)
        remplacer_monde(p, bm, [m_bois])

    # --- Pied de lit : panneau mouluré, barreaux en relief, main courante.
    pdl = O["SET_Lit_PiedDeLit"]
    mn, mx = boite_monde(pdl)
    cx, cy = (mn.x + mx.x) / 2, (mn.y + mx.y) / 2
    epy = mx.y - mn.y
    bm = bmesh.new()
    planche(bm, V((cx, cy, (mn.z + mx.z) / 2 + 0.02)), (mx.x - mn.x - 0.1, epy * 0.6, mx.z - mn.z - 0.08), chanfrein=0.006)
    for zz, hh in ((mx.z - 0.03, 0.06), (mn.z + 0.31, 0.05)):
        planche(bm, V((cx, cy, zz)), (mx.x - mn.x - 0.08, epy, hh), chanfrein=0.012)
    for k in range(5):
        x = mn.x + 0.17 + k * (mx.x - mn.x - 0.34) / 4
        for s in (-1, 1):
            cylindre(bm, V((x, cy + s * epy * 0.32, (mn.z + 0.34 + mx.z - 0.06) / 2)), 0.012, 0.012,
                     mx.z - mn.z - 0.42, seg=10)
    remplacer_monde(pdl, bm, [m_bois], lisse=False)

    # --- Tête de lit : panneaux en creux ; arche avec bordure, lune et étoiles.
    tdl = O["SET_Lit_TeteDeLit"]
    bm = bmesh.new()
    bm.from_mesh(tdl.data)
    grandes = sorted(bm.faces, key=lambda f: f.calc_area(), reverse=True)[:2]
    bmesh.ops.inset_individual(bm, faces=grandes, thickness=0.06, depth=-0.008)
    remplacer(tdl, bm, [m_bois], lisse=False)
    arche = O["SET_Lit_TeteDeLit_Arche"]
    bm = bmesh.new()
    bm.from_mesh(arche.data)
    grandes = sorted(bm.faces, key=lambda f: f.calc_area(), reverse=True)[:2]
    bmesh.ops.inset_individual(bm, faces=grandes, thickness=0.05, depth=-0.008)
    remplacer(arche, bm, [m_bois], lisse=False)
    amn, amx = boite_monde(arche)
    face_y = amn.y - 0.002            # côté pièce
    rel = bmesh.new()
    cxa = (amn.x + amx.x) / 2
    # Croissant de lune.
    rl = 0.13
    cen = V((cxa - 0.12, face_y, amn.z + 0.62))
    # Croissant = disque R moins disque R1 décalé de dd vers +x.
    R1, dd = rl * 0.85, rl * 0.4
    xi = (rl * rl - R1 * R1 + dd * dd) / (2 * dd)
    zi = math.sqrt(rl * rl - xi * xi)
    t0 = math.atan2(zi, xi)
    t1 = math.atan2(zi, xi - dd)
    pts = []
    n = 24
    for i in range(n + 1):
        a = t0 + (2 * math.pi - 2 * t0) * i / n
        pts.append(V((math.cos(a) * rl, 0, math.sin(a) * rl)))
    for i in range(n - 1, 0, -1):
        a = t1 + (2 * math.pi - 2 * t1) * i / n
        pts.append(V((dd + math.cos(a) * R1, 0, math.sin(a) * R1)))
    av_ = [rel.verts.new(cen + p + V((0, -0.006, 0))) for p in pts]
    ar_ = [rel.verts.new(cen + p) for p in pts]
    rel.faces.new(av_)
    rel.faces.new(list(reversed(ar_)))
    for i in range(len(pts)):
        k = (i + 1) % len(pts)
        rel.faces.new((av_[i], ar_[i], ar_[k], av_[k]))
    for (dx, dz, r) in ((0.16, 0.75, 0.045), (0.25, 0.55, 0.03), (0.05, 0.86, 0.025), (-0.3, 0.5, 0.028)):
        e = etoile_bm(V((cxa + dx, face_y - 0.003, amn.z + dz)), r, 0.006, Matrix.Identity(4))
        me = bpy.data.meshes.new("tmp")
        e.to_mesh(me)
        e.free()
        rel.from_mesh(me)
        bpy.data.meshes.remove(me)
    bmesh.ops.recalc_face_normals(rel, faces=rel.faces)
    if not O.get("SET_Lit_TeteDeLit_Relief"):
        nouvel_objet("SET_Lit_TeteDeLit_Relief", rel, [M["moutarde"]], arche, lisse=False)

    # --- Matelas : passepoil sur le pourtour du dessus.
    mat_o = O["SET_Lit_Matelas"]
    mn, mx = boite_monde(mat_o)
    bm = bmesh.new()
    bm.from_mesh(mat_o.data)
    bm.transform(mat_o.matrix_world)
    z = mx.z - 0.012
    coins = [V((mn.x + 0.01, mn.y + 0.01, z)), V((mx.x - 0.01, mn.y + 0.01, z)),
             V((mx.x - 0.01, mx.y - 0.01, z)), V((mn.x + 0.01, mx.y - 0.01, z))]
    for a, b in zip(coins, coins[1:] + coins[:1]):
        d = b - a
        cylindre(bm, (a + b) / 2, 0.007, 0.007, d.length, rot=orienter(d), seg=8, mi=0)
    remplacer_monde(mat_o, bm, [m_drap])


# --------------------------------------------------------------------------
# Rideaux
# --------------------------------------------------------------------------

def nappe(bm, f, nu, nv, mi=0):
    """Surface (u, v) -> point, grille nu x nv ; renvoie les faces."""
    g = [[bm.verts.new(f(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    faces = []
    for i in range(nu):
        for j in range(nv):
            fa = bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
            fa.material_index = mi
            faces.append(fa)
    return faces


def tore(bm, centre, R, r, axe, seg=16, seg2=6, mi=0):
    rot = vers(axe)
    vs = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        anneau = []
        for k in range(seg2):
            b = 2 * math.pi * k / seg2
            p = V((math.cos(a) * (R + r * math.cos(b)), math.sin(a) * (R + r * math.cos(b)), r * math.sin(b)))
            anneau.append(bm.verts.new(centre + rot @ p))
        vs.append(anneau)
    for i in range(seg):
        for k in range(seg2):
            a, b = vs[i], vs[(i + 1) % seg]
            bm.faces.new((a[k], b[k], b[(k + 1) % seg2], a[(k + 1) % seg2])).material_index = mi


def rideaux(M):
    """Lourds rideaux plissés : têtes froncées sur anneaux, plis qui s'ouvrent
    vers le bas, ourlet irrégulier, tissu qui s'affaisse et flaque au sol.
    Garde l'emprise d'origine (occultation de la fenêtre, traîne franchissable
    : moins de 3 cm d'épaisseur)."""
    O = bpy.data.objects
    m_rid = bpy.data.materials["M_Rideau"]
    m_cadre = bpy.data.materials["M_Cadre"]
    tringle = O["SET_Rideau_Tringle"]
    tmn, tmx = boite_monde(tringle)
    ty, tz = (tmn.y + tmx.y) / 2, (tmn.z + tmx.z) / 2
    rng = random.Random(7)
    for cote, seed in (("G", 1.3), ("D", 4.1)):
        rid = O[f"SET_Rideau_{cote}"]
        mn, mx = boite_monde(rid)
        x0, x1 = mn.x + 0.005, mx.x - 0.005
        yc = (mn.y + mx.y) / 2
        haut = tz - 0.03
        n_plis = 6
        # Le pan s'évase vers le mur côté extérieur (le tissu s'affaisse).
        cote_mur = -1 if cote == "G" else 1

        def surf(u, v, x0=x0, x1=x1, yc=yc, haut=haut, seed=seed, cote_mur=cote_mur):
            z = v * haut
            t = 1 - v                                     # 0 en haut, 1 en bas
            amp = 0.012 + 0.03 * t ** 0.7
            phase = 2 * math.pi * n_plis * u + seed + 0.6 * math.sin(z * 2.3 + seed) * t
            pli = math.sin(phase)
            pli = math.copysign(abs(pli) ** 0.7, pli)
            x = x0 + (x1 - x0) * u
            x += cote_mur * 0.015 * t * t * (u if cote_mur > 0 else 1 - u)
            x += 0.004 * math.sin(phase) * t
            y = yc + amp * pli
            # Tête froncée : petits plis serrés entre les anneaux.
            if v > 0.96:
                y = yc + 0.012 * math.sin(2 * math.pi * n_plis * 2 * u + seed)
            # Le bas casse au sol et part vers la pièce.
            if z < 0.06:
                k = (0.06 - z) / 0.06
                y -= 0.05 * k * k
                z = max(z, 0.004)
            return V((x, y, z))

        bm = bmesh.new()
        nappe(bm, surf, 72, 60)
        # Ourlet irrégulier, plus lourd : un bourrelet le long du bas.
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.008)
        for i in range(n_plis * 2 + 1):
            x = x0 + (x1 - x0) * i / (n_plis * 2)
            tore(bm, V((x, ty, tz)), 0.019, 0.0035, V((1, 0, 0)), seg=14, seg2=6, mi=1)
            # Crochet entre l'anneau et la tête du rideau.
            boite(bm, V((x, yc, haut + 0.006)), (0.006, 0.004, 0.016), mi=1)
        remplacer_monde(rid, bm, [m_rid, M["laiton"]])

        # Traîne : le tissu qui flaque au sol, plis qui continuent ceux du pan.
        tr = O[f"SET_Rideau_{cote}_Traine"]
        tmn2, tmx2 = boite_monde(tr)
        prof = (yc - 0.05) - tmn2.y

        def flaque(u, v, tmn2=tmn2, tmx2=tmx2, prof=prof, seed=seed, yc=yc):
            x = tmn2.x + 0.01 + (tmx2.x - tmn2.x - 0.02) * u
            # Bord avant arrondi et irrégulier.
            bord = 1.0 - 0.35 * (2 * u - 1) ** 2 + 0.08 * math.sin(u * 17 + seed)
            y = (yc - 0.05) - prof * v * bord
            phase = 2 * math.pi * 6 * u + seed
            h = 0.022 * (1 - v) ** 0.6 * (0.55 + 0.45 * math.sin(phase + v * 2))
            z = 0.003 + h * (1 - v * v * 0.6)
            return V((x, y, min(z, 0.026)))

        bm = bmesh.new()
        nappe(bm, flaque, 60, 10)
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.003)
        remplacer_monde(tr, bm, [m_rid])

    # Tringle : barre, embouts tournés, supports au mur.
    bm = bmesh.new()
    xa, xb = tmn.x - 0.06, tmx.x + 0.06
    cylindre(bm, V(((xa + xb) / 2, ty, tz)), 0.012, 0.012, xb - xa, rot=Matrix.Rotation(math.pi / 2, 4, "Y"), seg=14)
    for s, xe in ((-1, xa), (1, xb)):
        tour(bm, V((0, 0, 0)), [(0, 0), (0.016, 0.0), (0.02, 0.012), (0.012, 0.025), (0.022, 0.045),
                                (0.014, 0.065), (0, 0.07)], seg=14)
        # (tour() construit le long de +Z à l'origine : on le couche ensuite.)
        nouv = [v for v in bm.verts if v.co.length < 0.08 and abs(v.co.x) < 0.03 and abs(v.co.y) < 0.03]
        bmesh.ops.transform(bm, verts=nouv, matrix=Matrix.Translation(V((xe, ty, tz)))
                            @ Matrix.Rotation(s * math.pi / 2, 4, "Y"))
        for xs in (xe - s * 0.08,):
            boite(bm, V((xs, (ty + 3.99) / 2, tz)), (0.012, 3.99 - ty, 0.012))
            cylindre(bm, V((xs, 3.986, tz)), 0.022, 0.022, 0.008, rot=Matrix.Rotation(math.pi / 2, 4, "X"),
                     seg=14)
    remplacer_monde(tringle, bm, [m_cadre])


# --------------------------------------------------------------------------
# L'enfant endormi (prologue : son ombre se détache de lui)
# --------------------------------------------------------------------------

# Squelette du corps sous la couverture, couché sur le flanc droit, tourné vers
# la pièce (+X), genoux ramenés : (point en plan x, y), hauteur de la bosse au
# point, rayon de la bosse.
CORPS_ENFANT = [
    ((0.60, 2.60), 0.17, 0.11),   # épaule
    ((0.56, 2.38), 0.22, 0.13),   # buste
    ((0.52, 2.14), 0.18, 0.12),   # taille
    ((0.53, 1.99), 0.21, 0.13),   # hanche
    ((0.74, 1.83), 0.13, 0.09),   # genou
    ((0.67, 1.60), 0.095, 0.075), # tibia
    ((0.60, 1.47), 0.085, 0.07),  # pied
]


def _bosse_corps(x, y):
    """Hauteur de la couverture soulevée par le corps en (x, y) : union douce
    des segments du squelette, bords arrondis."""
    meilleur = 0.0
    for (a, ha, ra), (b, hb, rb) in zip(CORPS_ENFANT, CORPS_ENFANT[1:]):
        ax, ay = a
        bx, by = b
        dx, dy = bx - ax, by - ay
        t = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        d = math.hypot(x - (ax + dx * t), y - (ay + dy * t))
        h, r = ha + (hb - ha) * t, ra + (rb - ra) * t
        if d < r * 1.8:
            u = d / (r * 1.8)
            meilleur = max(meilleur, h * (1 - u * u) ** 2.2)
    return meilleur


def tube(bm, a, b, ra, rb, mi=0, seg=14):
    """Capsule lisse : des sphères assez serrées pour ne pas faire de perles."""
    n = max(3, int((b - a).length / (min(ra, rb) * 0.35)))
    capsule(bm, a, b, ra, rb, n=n, mi=mi, seg=seg)


def metaboules(elements, resolution=0.0022):
    """Volumes fondus d'un seul tenant (métaballes) : les formes se mêlent en
    douceur, sans pli à la jonction. `elements` : (centre, demi-axes, rotation
    (Matrix 3x3 ou None), raideur). Une boule seule donne une surface à
    0,575 × son rayon d'influence. Renvoie un bmesh (coordonnées monde)."""
    mb = bpy.data.metaballs.new("TMP_Meta")
    mb.resolution = resolution
    mb.render_resolution = resolution
    mb.threshold = 0.6
    o = bpy.data.objects.new("TMP_Meta", mb)
    bpy.context.scene.collection.objects.link(o)
    for centre, axes, rot, raideur in elements:
        e = mb.elements.new()
        e.type = "ELLIPSOID"
        r = max(axes)
        e.radius = r / 0.575
        e.size_x, e.size_y, e.size_z = (a / r for a in axes)
        e.co = centre
        e.stiffness = raideur
        if rot is not None:
            e.rotation = rot.to_3x3().to_quaternion()
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    out = bmesh.new()
    out.from_mesh(me)
    bpy.data.meshes.remove(me)
    bpy.data.objects.remove(o)
    bpy.data.metaballs.remove(mb)
    bmesh.ops.remove_doubles(out, verts=out.verts, dist=1e-5)
    return out


def trait(bm, pts, r, mi=0, cotes=8, bouts=0.35):
    """Trait lisse (tube) le long d'une suite de points, effilé aux bouts."""
    n = len(pts)
    if n < 2:
        return
    anneaux = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        u = t.cross(V((0, 0, 1)))
        if u.length < 1e-3:
            u = t.cross(V((1, 0, 0)))
        u.normalize()
        v = t.cross(u)
        s_ = i / (n - 1)
        k = bouts + (1 - bouts) * math.sin(math.pi * s_) ** 0.5
        anneaux.append([bm.verts.new(p + (u * math.cos(a) + v * math.sin(a)) * r * k)
                        for a in (math.tau * c / cotes for c in range(cotes))])
    for a_, b_ in zip(anneaux, anneaux[1:]):
        for c in range(cotes):
            f = bm.faces.new((a_[c], a_[(c + 1) % cotes], b_[(c + 1) % cotes], b_[c]))
            f.material_index = mi
            f.smooth = True
    for anneau, sens in ((anneaux[0], -1), (anneaux[-1], 1)):
        f = bm.faces.new(anneau if sens > 0 else list(reversed(anneau)))
        f.material_index = mi


def enfant(M):
    """L'enfant qui dort, couché sur le côté, tourné vers la pièce : la tête
    sur l'oreiller, le corps qui soulève la couverture, un bras de pyjama posé
    dessus. Le lapin glisse dans le coin de l'oreiller, contre le mur."""
    peau = mat("M_Peau", (0.58, 0.47, 0.42), 0.7)
    cheveux = mat("M_Cheveux", (0.13, 0.075, 0.045), 0.6)
    pyjama = mat("M_Pyjama", (0.27, 0.30, 0.38), 0.85)
    couv = bpy.data.objects["SET_Lit_Couverture"]
    oreiller = bpy.data.objects["SET_Lit_Oreiller"]

    supprimer(["SET_Lit_Enfant"])
    # 1. La couverture se soulève sur le corps : clé de forme « Corps ». La
    # forme de base reste plate (le lit vide du jeu, et ses collisions) ; le
    # prologue dégonfle la clé quand la tempête emporte l'enfant.
    me = couv.data
    if me.shape_keys:
        couv.shape_key_clear()
    origine = bpy.data.meshes.get("SET_Lit_Couverture_SansCorps")
    if origine is None:
        origine = me.copy()
        origine.name = "SET_Lit_Couverture_SansCorps"
        origine.use_fake_user = True
    else:
        for v, o in zip(me.vertices, origine.vertices):
            v.co = o.co
    me.update()
    couv.shape_key_add(name="Basis", from_mix=False)
    cle = couv.shape_key_add(name="Corps", from_mix=False)
    mw = couv.matrix_world
    inv = mw.inverted()
    for i, v in enumerate(me.vertices):
        p = mw @ v.co
        if p.z > 0.5 and p.x < 1.06:
            h = _bosse_corps(p.x, p.y)
            if h > 0:
                cle.data[i].co = inv @ (p + V((0, 0, h)))
    cle.value = 1.0
    me.update()
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()

    def dessus(x, y):
        """Hauteur de la couverture (ou de l'oreiller) en (x, y)."""
        hit = bpy.context.scene.ray_cast(dg, V((x, y, 2.0)), V((0, 0, -1)))
        return hit[1].z if hit[0] else 0.62

    # Le lapin glisse dans le coin de l'oreiller, côté mur, tourné vers l'enfant.
    lap = bpy.data.objects.get("SET_Lit_Peluche")
    if lap and lap.get("deplace") is None:
        cible = V((0.31, 2.86, 0.0))
        cible.z = dessus(cible.x, cible.y) - 0.006
        pts = [lap.matrix_world @ v.co for v in lap.data.vertices]
        bas = min(p.z for p in pts)
        cx = sum(p.x for p in pts) / len(pts)
        cy = sum(p.y for p in pts) / len(pts)
        pivot = V((cx, cy, bas))
        tour = Matrix.Translation(cible) @ Matrix.Rotation(math.radians(28), 4, "Z") \
            @ Matrix.Translation(-pivot)
        lap.matrix_world = tour @ lap.matrix_world
        lap["deplace"] = True
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()

    # 2. Tête : couchée sur la joue droite, le haut du crâne vers la tête de
    # lit, le visage vers la pièce. Proportions d'enfant : grand crâne, visage
    # petit et bas, joues pleines, nez à peine marqué.
    rot = Matrix.Rotation(math.radians(-10), 4, "Y") @ Matrix.Rotation(math.radians(8), 4, "Z")
    H = V((0.6, 2.715, 0.0))
    H.z = dessus(0.6, 2.72) + 0.075

    def T(p):   # repère de la tête : x visage, y sommet du crâne, z oreille du dessus
        return H + rot @ V(p)

    CRANE_C = V((-0.012, 0.016, 0.0))
    CRANE_R = (0.088, 0.094, 0.082)
    # Une seule surface (métaballes) : crâne, joues, menton, nez, oreille et
    # cou se fondent sans couture.
    R3 = rot.to_3x3()
    elems = [
        (T(CRANE_C), CRANE_R, R3, 2.0),
        (T((0.032, -0.03, 0.0)), (0.05, 0.046, 0.054), R3, 1.8),            # joues
        (T((0.05, -0.058, 0.0)), (0.022, 0.016, 0.022), R3, 1.4),           # menton
        (T((0.08, -0.021, 0.0)), (0.0098, 0.009, 0.0105), R3, 2.6),         # nez
        (T((0.056, -0.002, 0.03)), (0.012, 0.008, 0.013), R3, 1.2),         # paupières
        (T((0.056, -0.002, -0.03)), (0.012, 0.008, 0.013), R3, 1.2),
        (T((-0.01, -0.012, 0.077)), (0.016, 0.022, 0.008), R3, 2.0),         # oreille
    ]
    cou_a = T((-0.018, -0.06, 0.0))
    cou_b = V((0.585, 2.61, H.z - 0.035))
    n_cou = 8
    for k in range(n_cou + 1):
        u = k / n_cou
        r_ = 0.024 + 0.01 * u
        elems.append((cou_a.lerp(cou_b, u), (r_, r_, r_), None, 1.1))
    tete = metaboules(elems)
    for f in tete.faces:
        f.smooth = True
    bvh = BVHTree.FromBMesh(tete)

    # Main qui tient le bord du drap sous le menton, manche qui sort du drap.
    bord = V((0.7, 2.63, 0.0)); bord.z = dessus(*bord.xy)
    epaule = bmesh.new()
    ellipsoide(epaule, V((0.585, 2.595, H.z - 0.075)), (0.06, 0.035, 0.05), mi=1)   # sous le drap
    ellipsoide(epaule, bord + V((-0.012, -0.03, -0.004)), (0.024, 0.026, 0.02), mi=1)        # poignet de manche
    epaule = fondre(epaule, 0.0028, 0.25, lisse=4)
    for f in epaule.faces:
        f.material_index = 1
    main = bmesh.new()
    poing = bord + V((0.002, 0.0, 0.012))
    ellipsoide(main, poing, (0.022, 0.024, 0.017))
    for k in range(4):                       # doigts repliés par-dessus le drap
        y = -0.014 + 0.0095 * k
        tube(main, poing + V((0.012, y, 0.008)), poing + V((0.024, y + 0.001, -0.006)), 0.0065, 0.006, seg=10)
    tube(main, poing + V((0.0, 0.018, 0.012)), poing + V((0.014, 0.026, 0.014)), 0.0072, 0.0062, seg=10)  # pouce
    main = fondre(main, 0.0015, 0.35, lisse=3)

    # 3. Détails du visage (sur la peau, non fondus) : yeux fermés, bouche.
    def sur(p, d):
        hit = bvh.ray_cast(p - d * 0.1, d)
        return (hit[0], hit[1]) if hit[0] is not None else (None, None)

    face = rot @ V((-1, 0, 0))               # direction qui entre dans le visage
    details = bmesh.new()

    def courbe(f, n):
        pts = []
        for k in range(n):
            loc, nor = sur(T(f(k / (n - 1) * 2 - 1)), face)
            if loc:
                pts.append(loc + nor * 0.0007)
        return pts

    for s_ in (-1, 1):
        # Paupière close : un arc doux (sourire endormi), plus fin aux bouts.
        oeil = courbe(lambda u: (0.09, -0.008 - 0.0045 * (1 - u * u), 0.03 * s_ + 0.0125 * u), 15)
        trait(details, oeil, 0.0011, mi=3)
        # Trois cils fins côté tempe, qui tombent.
        for k, c in enumerate((0.55, 0.75, 0.95)):
            u = c * s_
            base, nor = sur(T((0.09, -0.008 - 0.0045 * (1 - u * u), 0.03 * s_ + 0.0125 * u)), face)
            if base:
                bout = base + rot @ V((0.0025, -0.0045, 0.0025 * s_)) + nor * 0.001
                trait(details, [base + nor * 0.0007, base.lerp(bout, 0.5) + nor * 0.0012, bout], 0.0007,
                      mi=3, bouts=0.15, cotes=5)
    bouche = courbe(lambda u: (0.09, -0.051 + 0.0018 * (1 - u * u), 0.0065 * u), 9)
    trait(details, bouche, 0.0009, mi=4)

    # 4. Cheveux : une coupe d'un seul tenant, coque posée sur le crâne, creusée
    # de mèches qui rayonnent depuis l'épi du sommet ; le bord (frange, tempes,
    # nuque) est découpé en pointes de mèches.
    epi = V((-0.45, 0.85, 0.25)).normalized()
    ax1 = epi.cross(V((0, 0, 1))).normalized()
    ax2 = epi.cross(ax1)
    NB = 13

    def angle(d):
        q = d - epi * d.dot(epi)
        return math.atan2(q.dot(ax2), q.dot(ax1))

    visage_dir = V((0.8, -0.6, 0.0)).normalized()

    TW = 0.9                                  # les mèches tournent autour de l'épi
    alea = random.Random(5)
    longueur = [alea.uniform(0.6, 1.3) for _ in range(NB)]
    relief = [alea.uniform(0.6, 1.2) for _ in range(NB)]

    def meche(ph):
        return int(math.floor(NB * ph / math.tau + 0.5)) % NB

    def pointe_de(ph):
        """1 au bout d'une mèche, 0 entre deux (dents en triangle arrondi) ;
        chaque mèche a sa longueur."""
        f = (NB * ph / math.tau) % 1.0
        return (1.0 - abs(f * 2.0 - 1.0)) ** 1.6 * longueur[meche(ph)]

    def marge(d, ph):
        """> 0 sous les cheveux : distance (en direction) au bord de la coupe."""
        p = pointe_de(ph)
        m_visage = (0.72 - 0.12 * p) - d.dot(visage_dir)                  # frange
        m_oreille = max(0.8 - abs(d.z), d.y + 0.16 + 0.06 * p, -0.35 - d.x)  # oreilles dégagées
        m_joue = max(d.y + 0.28 + 0.1 * p, -0.2 - d.x)                   # joues, mâchoire
        m_nuque = d.y + 0.62 + 0.12 * p
        return min(m_visage, m_oreille, m_joue, m_nuque)

    def direction(ph, th):
        return (epi * math.cos(th) + (ax1 * math.cos(ph) + ax2 * math.sin(ph)) * math.sin(th)).normalized()

    c_crane = T(CRANE_C)

    def sur_crane(d, e):
        """Point de la surface de la tête dans la direction d (repère tête),
        décollé de e : la coupe épouse la tête telle qu'elle est."""
        dw = (R3 @ d).normalized()
        hit = bvh.ray_cast(c_crane, dw)
        if hit[0] is None:
            return c_crane + dw * 0.09
        return hit[0] + hit[1] * e

    # Rayons depuis l'épi : la coupe s'arrête exactement au bord.
    NU, NV = NB * 18, 36
    R0 = V(CRANE_R)
    cap = bmesh.new()
    ep = cap.verts.layers.float.new("ep")
    centre = cap.verts.new(sur_crane(epi, 0.007))
    centre[ep] = 1.0
    grille = []
    for i in range(NU):
        ph = math.tau * i / NU
        lo, hi = 0.0, math.pi
        th = 0.05
        while th < math.pi and marge(direction(ph, th), ph + TW * th) > 0:
            th += 0.03
        lo, hi = th - 0.03, th
        for _ in range(12):
            mi_ = (lo + hi) * 0.5
            if marge(direction(ph, mi_), ph + TW * mi_) > 0:
                lo = mi_
            else:
                hi = mi_
        th_max = lo
        rang = []
        for j in range(1, NV + 1):
            th = th_max * (j / NV) ** 0.9
            d = direction(ph, th)
            w = min(1.0, (th_max - th) / 0.3)           # 0 au bord : pointe fine
            haut = max(0.0, d.dot(epi))
            phs = ph + TW * th
            sillon = (0.5 + 0.5 * math.cos(NB * phs)) ** 0.8 * relief[meche(phs)]
            e = (0.004 + 0.006 * sillon * (1 - haut ** 4)) * (0.25 + 0.75 * w)
            v = cap.verts.new(sur_crane(d, e))
            v[ep] = w
            rang.append(v)
        grille.append(rang)
    for i in range(NU):
        a_, b_ = grille[i], grille[(i + 1) % NU]
        cap.faces.new((centre, b_[0], a_[0]))
        for j in range(NV - 1):
            cap.faces.new((a_[j], b_[j], b_[j + 1], a_[j + 1]))
    bmesh.ops.recalc_face_normals(cap, faces=cap.faces)
    me_cap = bpy.data.meshes.new("TMP_Cap")
    cap.to_mesh(me_cap)
    cap.free()
    o = bpy.data.objects.new("TMP_Cap", me_cap)
    bpy.context.scene.collection.objects.link(o)
    groupe = o.vertex_groups.new(name="ep")
    poids = me_cap.attributes["ep"].data
    for i in range(len(me_cap.vertices)):
        groupe.add([i], poids[i].value, "REPLACE")
    # Les normales doivent sortir du crâne (épaisseur vers l'intérieur).
    c_monde = T(CRANE_C)
    dehors = sum((pl.normal.dot(pl.center - c_monde) for pl in me_cap.polygons))
    if dehors < 0:
        for pl in me_cap.polygons:
            pl.flip()
    so = o.modifiers.new("E", "SOLIDIFY")
    so.thickness = 0.016
    so.offset = -1.0
    so.use_even_offset = True
    so.vertex_group = "ep"
    so.thickness_vertex_group = 0.12
    su = o.modifiers.new("S", "SUBSURF"); su.levels = 1
    figer(o)
    meches = bmesh.new()
    meches.from_mesh(o.data)
    me_cap = o.data
    bpy.data.objects.remove(o)
    bpy.data.meshes.remove(me_cap)

    # 5. Assemblage : 0 peau, 1 pyjama, 2 cheveux, 3 cils, 4 bouche.
    final = bmesh.new()
    for src, mi in ((tete, 0), (epaule, 1), (main, 0), (meches, 2), (details, None)):
        me_tmp = bpy.data.meshes.new("TMP")
        src.to_mesh(me_tmp)
        if mi is not None:
            for poly in me_tmp.polygons:
                poly.material_index = mi
        final.from_mesh(me_tmp)
        bpy.data.meshes.remove(me_tmp)
        src.free()
    obj = nouvel_objet("SET_Lit_Enfant", final,
                       [peau, pyjama, cheveux, M["fil"], mat("M_Levres", (0.36, 0.2, 0.19), 0.8)], oreiller)
    # Joues roses : couleur par sommet (blanc = couleur du matériau), lue par
    # le matériau de peau et exportée avec le glTF.
    joues = [T((0.072, -0.03, 0.045 * s_)) for s_ in (-1, 1)]
    me_e = obj.data
    attr = me_e.color_attributes.new("Joues", "FLOAT_COLOR", "POINT")
    peau_v = set()
    for pl in me_e.polygons:
        if pl.material_index == 0:
            peau_v.update(pl.vertices)
    mwe = obj.matrix_world
    rose = V((1.0, 0.66, 0.66))
    for i, v in enumerate(me_e.vertices):
        k = 0.0
        if i in peau_v:
            p = mwe @ v.co
            k = max(math.exp(-((p - j).length / 0.017) ** 2) for j in joues)
        c = V((1, 1, 1)).lerp(rose, k * 0.75)
        attr.data[i].color = (c.x, c.y, c.z, 1.0)
    me_e.color_attributes.active_color = attr
    nt = peau.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if not any(n.type == "VERTEX_COLOR" for n in nt.nodes):
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Joues"
        mul = nt.nodes.new("ShaderNodeMix")
        mul.data_type = "RGBA"
        mul.blend_type = "MULTIPLY"
        mul.inputs[0].default_value = 1.0
        mul.inputs[6].default_value = bsdf.inputs["Base Color"].default_value
        nt.links.new(vc.outputs["Color"], mul.inputs[7])
        nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
    cle.value = 0.0

    return obj


def detailler():
    M = materiaux()
    if bpy.data.objects.get("SET_Jouet_Ours_Corps"):
        ours(M)
    if bpy.data.objects.get("SET_Lit_Peluche_Corps"):
        lapin(M)
    print("livres:", livres(M))
    for o in list(bpy.data.objects):
        if o.name.startswith("SET_Jouet_Cube") or o.name == "SET_Ilot_CubeGeant":
            cube_jouet(o, M)
    balle(bpy.data.objects["SET_Jouet_Balle"], M)
    toupie(bpy.data.objects["SET_Jouet_Toupie"], M)
    tambour(bpy.data.objects["SET_Ilot_Tambour"], M)
    reveil(bpy.data.objects["SET_TableNuit_Reveil"], M)
    corbeille(bpy.data.objects["SET_Ilot_Corbeille"], M)
    cartable(bpy.data.objects["SET_Ilot_Cartable"], M)
    pot_crayons(bpy.data.objects["SET_Bureau_Pot"], M)
    globe(M)
    mobile(M)
    oreiller(M)
    print("chanfreins:", chanfreiner(M))
    boutons_tiroirs(M)
    coffre(M)
    lit(M)
    rideaux(M)
    if not bpy.data.objects.get("SET_Lit_Enfant"):
        enfant(M)
    print("detail_chambre: OK")


if __name__ == "__main__":
    detailler()
