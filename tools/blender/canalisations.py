"""Construit « Les canalisations » dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (outils de couloir.py), construit les tuyaux et
enregistre Shadow_Canalisations.blend. Ensuite : export_piece.py
(PIECE=canalisations).

Conception : docs/maison_tutoriel.md (« Canalisations »). Les tuyaux qui
descendent de la bonde de la salle de bain à l'évier de la cuisine, vus en
coupe (la moitié avant des tuyaux est ôtée), dans le noir total. Repère :
x vers la droite, y en profondeur (la caméra regarde vers +y), z en haut ;
l'axe des tuyaux est dans le plan y = 0.

    z
    3,4 ┊ grille            bonde (arrivée)       ┊ grille (lune)
        ┊ (lune)               ║                  ┊
    2,4 ┊   ┊    ╔═════════════╩══════════════════╝   tuyau haut
        ┊   ┊    ║                                     (droite : cul-de-sac)
        ┊   ┊    ║ descente                         ║ évier (lumière chaude)
    1,0 ┊   ╚════╩═════════════════════════╗       ║
        ┊   tuyau bas (gauche : cul-de-sac) ╚═══════╝  montée, sortie
        -0,9     0,3                       3,2     4,1    x

- On tombe de la bonde dans le tuyau haut. À droite, un cul-de-sac : la lune
  tombe d'une grille (une descente pluviale, dehors) ; froide. À gauche, la
  descente, dans le noir.
- On tombe dans le tuyau bas. À gauche, un autre cul-de-sac sous la lune ; à
  droite, la montée vers l'évier : la lumière chaude de la cuisine tombe du
  siphon, avec le ronron du frigo.
- Les filets de lumière sont faibles (la pénombre) : pour la première fois,
  la lumière n'est pas un danger, on la suit. Ailleurs, le noir total.
- Les culs-de-sac sont à plat : on en revient sans rien perdre. Les tuyaux
  font 22 cm : la flaque y passe, mais on ne s'y redresse pas.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_CANAL_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre = _c["boite"], _c["cylindre"]
mat, TUILES = _c["mat"], _c["TUILES"]
objet, cube, nouveau_fichier = _c["objet"], _c["cube"], _c["nouveau_fichier"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
_k = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "cave.py")}
exec(open(_k["__file__"], encoding="utf-8").read(), _k)
mat_texture, _lumiere = _k["mat_texture"], _k["_lumiere"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Canalisations.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
R = 0.11                     # rayon intérieur des tuyaux
EP = 0.02                    # épaisseur de la paroi
# Le tuyau haut : sol à HAUT_Z, de HAUT_X0 à HAUT_X1 ; la bonde y tombe en
# ARRIVEE_X ; sa grille (cul-de-sac) est au bout droit.
HAUT_Z, HAUT_X0, HAUT_X1 = 2.4, 0.3, 3.3
ARRIVEE_X = 1.6
# La descente, au bout gauche du tuyau haut, jusqu'au tuyau bas.
DESCENTE_X = 0.41
# Le tuyau bas : sol à BAS_Z, de BAS_X0 (cul-de-sac, grille) à BAS_X1, où
# commence la montée.
BAS_Z, BAS_X0, BAS_X1 = 1.0, -0.9, 3.2
# La montée : de (BAS_X1, BAS_Z) à (MONTEE_X1, BAS_Z + MONTEE_H) ; au bout,
# le siphon de l'évier remonte (la sortie).
MONTEE_X1, MONTEE_H = 3.95, 0.32
EVIER_X = MONTEE_X1 + R
# Hauteur des grilles (dehors) et du haut de la pièce.
HAUT_PIECE = 3.4


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    M["fonte"] = mat("M_Fonte", (0.3, 0.27, 0.24), 0.6, 0.4)
    M["fonte_coupe"] = mat("M_Fonte_Coupe", (0.42, 0.4, 0.37), 0.35, 0.8)
    M["mur"] = mat("M_Maconnerie", (0.1, 0.09, 0.085), 0.95)
    M["grille"] = mat("M_Grille", (0.09, 0.09, 0.09), 0.5, 0.7)
    M["ciel"] = lueur("M_Ciel_Grille", (0.45, 0.55, 0.9), 1.5)
    M["cuisine"] = lueur("M_Cuisine_Siphon", (1.0, 0.68, 0.35), 2.0)
    return M


# --- Tuyaux en coupe ----------------------------------------------------------

def _demi_tube(bm, a, b, r, seg=12):
    """La moitié arrière (y >= 0) d'un tube d'axe a → b (dans le plan y = 0),
    paroi d'épaisseur EP, avec la tranche visible côté caméra."""
    d = (b - a).normalized()
    n = V((-d.z, 0.0, d.x))          # normale à l'axe, dans le plan xz
    y = V((0.0, 1.0, 0.0))
    anneaux = []
    for rr in (r, r + EP):
        pts_a, pts_b = [], []
        for i in range(seg + 1):
            t = math.pi * i / seg                 # de -n (bas) à +n (haut), par l'arrière
            off = -n * math.cos(t) * rr + y * math.sin(t) * rr
            pts_a.append(bm.verts.new(a + off))
            pts_b.append(bm.verts.new(b + off))
        anneaux.append((pts_a, pts_b))
    (ia, ib), (ea, eb) = anneaux
    for i in range(seg):
        bm.faces.new((ia[i], ib[i], ib[i + 1], ia[i + 1]))          # intérieur
        bm.faces.new((ea[i + 1], eb[i + 1], eb[i], ea[i]))          # extérieur
    # Tranches de la coupe (y = 0), en bas et en haut : le métal à vif,
    # plus clair (matériau 1).
    for k in (0, seg):
        f = bm.faces.new((ia[k], ea[k], eb[k], ib[k]) if k == 0 else (ib[k], eb[k], ea[k], ia[k]))
        f.material_index = 1


def tuyau(nom, M, a, b, sol=True, plafond=True, trous_sol=(), trous_plafond=()):
    """Un tuyau horizontal en coupe, de a à b (le point bas de sa section).
    Le visuel : la moitié arrière. La collision : un sol, un plafond, un fond
    et une façade invisible (la moitié avant ôtée ne retient pas la flaque
    sinon). `trous_*` : intervalles (x0, x1) où un autre tuyau s'y branche."""
    c = V((0, 0, R))
    bm = bmesh.new()
    _demi_tube(bm, a + c, b + c, R)
    objet(f"SET_{nom}", bm, [M["fonte"], M["fonte_coupe"]], sans_collision=1, lisse=True)
    x0, x1 = min(a.x, b.x), max(a.x, b.x)
    z = a.z

    def morceaux(trous):
        bords = [x0]
        for t0, t1 in sorted(trous):
            bords += [t0, t1]
        bords.append(x1)
        return [(bords[i], bords[i + 1]) for i in range(0, len(bords), 2) if bords[i + 1] > bords[i] + 1e-4]
    if sol:
        for i, (u0, u1) in enumerate(morceaux(trous_sol)):
            cube(f"COL_{nom}_Sol_{i}", u0, u1, -R - EP, R + EP, z - 0.06, z, M["fonte"], fantome=1)
    if plafond:
        for i, (u0, u1) in enumerate(morceaux(trous_plafond)):
            cube(f"COL_{nom}_Plafond_{i}", u0, u1, -R - EP, R + EP, z + 2 * R, z + 2 * R + 0.06, M["fonte"], fantome=1)
    cube(f"COL_{nom}_Fond", x0, x1, R, R + 0.06, z, z + 2 * R, M["fonte"], fantome=1)
    cube(f"COL_{nom}_Facade", x0, x1, -R - 0.06, -R, z, z + 2 * R, M["fonte"], fantome=1)


def tuyau_vertical(nom, M, x, z0, z1):
    """Un tuyau vertical d'axe (x, 0, z), de z0 à z1 : le visuel, ses deux
    flancs, son fond et sa façade."""
    bm = bmesh.new()
    _demi_tube(bm, V((x, 0, z0)), V((x, 0, z1)), R)
    objet(f"SET_{nom}", bm, [M["fonte"], M["fonte_coupe"]], sans_collision=1, lisse=True)
    cube(f"COL_{nom}_Gauche", x - R - 0.06, x - R, -R - EP, R + EP, z0, z1, M["fonte"], fantome=1)
    cube(f"COL_{nom}_Droite", x + R, x + R + 0.06, -R - EP, R + EP, z0, z1, M["fonte"], fantome=1)
    cube(f"COL_{nom}_Fond", x - R, x + R, R, R + 0.06, z0, z1, M["fonte"], fantome=1)
    cube(f"COL_{nom}_Facade", x - R, x + R, -R - 0.06, -R, z0, z1, M["fonte"], fantome=1)


def montee(M):
    """La montée vers l'évier : un tuyau en pente (environ 23°), sol en rampe."""
    a = V((BAS_X1, 0, BAS_Z))
    b = V((MONTEE_X1, 0, BAS_Z + MONTEE_H))
    c = V((0, 0, R))
    bm = bmesh.new()
    _demi_tube(bm, a + c, b + c, R)
    objet("SET_Montee", bm, [M["fonte"], M["fonte_coupe"]], sans_collision=1, lisse=True)
    d = b - a
    ang = math.atan2(d.z, d.x)
    long = d.length
    rot = Matrix.Rotation(-ang, 4, "Y")
    m = (a + b) / 2
    n = V((-math.sin(ang), 0, math.cos(ang)))
    for nom, off, taille in [("Sol", -0.03, (long, 2 * (R + EP), 0.06)),
                             ("Plafond", 2 * R + 0.03, (long, 2 * (R + EP), 0.06))]:
        bm = bmesh.new()
        boite(bm, m + n * off, taille, rot=rot)
        objet(f"COL_Montee_{nom}", bm, [M["fonte"]], fantome=1)
    for nom, y in (("Fond", R + 0.03), ("Facade", -R - 0.03)):
        bm = bmesh.new()
        boite(bm, m + n * R + V((0, y, 0)), (long, 0.06, 2 * R), rot=rot)
        objet(f"COL_Montee_{nom}", bm, [M["fonte"]], fantome=1)


def grille(nom, M, x, z):
    """Une grille d'évacuation au bout d'un tuyau qui monte vers le dehors :
    des barreaux en travers, qui découpent le filet de lune."""
    # Décor seulement, sans ombre ni collision : l'écran et le capteur de
    # lumière voient le même filet (la flaque ne monte pas jusque-là).
    bm = bmesh.new()
    for k in range(5):
        dx = -R + (k + 0.5) * 2 * R / 5
        boite(bm, V((x + dx, 0.0, z)), (0.012, 2 * R, 0.02))
    # Le cadre, autour (pas de plaque : la lune passe entre les barreaux).
    for (dx, dy, sx, sy) in ((0, -R - 0.01, 2 * R + 0.04, 0.02), (0, R + 0.01, 2 * R + 0.04, 0.02),
                             (-R - 0.01, 0, 0.02, 2 * R), (R + 0.01, 0, 0.02, 2 * R)):
        boite(bm, V((x + dx, dy, z)), (sx, sy, 0.025))
    objet(f"SET_{nom}", bm, [M["grille"]], sans_collision=1, sans_ombre=1)


def lueur(nom, couleur, force):
    """Matériau qui brille (le dehors vu par une ouverture) : une émission
    n'éclaire rien, la règle des lumières tient."""
    m = mat(nom, (0.0, 0.0, 0.0), 1.0)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (*couleur, 1)
    b.inputs["Emission Strength"].default_value = force
    return m


def ouverture(nom, m, x, z0, z1):
    """Au fond d'un tuyau vertical, au-dessus d'une grille ou du siphon : le
    dehors aperçu (une plaque qui brille, contre la paroi arrière)."""
    bm = bmesh.new()
    boite(bm, V((x, R - 0.004, (z0 + z1) / 2)), (2 * R - 0.01, 0.004, z1 - z0))
    objet(f"SET_{nom}", bm, [m], sans_collision=1, sans_ombre=1)


def reseau(M):
    H = HAUT_Z
    # L'arrivée : la bonde de la salle de bain tombe dans le tuyau haut.
    tuyau_vertical("Arrivee", M, ARRIVEE_X, H + 2 * R, HAUT_PIECE)
    # Le tuyau haut : sol percé de la descente (bout gauche), plafond percé de
    # l'arrivée et, au bout droit, du tuyau qui monte à la grille.
    tuyau("Tuyau_Haut", M, V((HAUT_X0 - R, 0, H)), V((HAUT_X1 + R, 0, H)),
          trous_sol=[(DESCENTE_X - R, DESCENTE_X + R)],
          trous_plafond=[(ARRIVEE_X - R, ARRIVEE_X + R), (HAUT_X1 - R, HAUT_X1 + R)])
    cube("COL_Tuyau_Haut_Bout_Gauche", HAUT_X0 - R - 0.06, HAUT_X0 - R, -R, R, H, H + 2 * R, M["fonte"], fantome=1)
    cube("COL_Tuyau_Haut_Bout_Droit", HAUT_X1 + R, HAUT_X1 + R + 0.06, -R, R, H, H + 2 * R, M["fonte"], fantome=1)
    tuyau_vertical("Grille_Haute_Tuyau", M, HAUT_X1, H + 2 * R, HAUT_PIECE - 0.1)
    grille("Grille_Haute", M, HAUT_X1, HAUT_PIECE - 0.1)
    ouverture("Ciel_Grille_Haute", M["ciel"], HAUT_X1, HAUT_PIECE - 0.09, HAUT_PIECE)
    # La descente, du tuyau haut au tuyau bas.
    tuyau_vertical("Descente", M, DESCENTE_X, BAS_Z + 2 * R, H)
    # Le tuyau bas : plafond percé de la descente et de la grille (bout gauche).
    B = BAS_Z
    tuyau("Tuyau_Bas", M, V((BAS_X0 - R, 0, B)), V((BAS_X1, 0, B)),
          trous_plafond=[(DESCENTE_X - R, DESCENTE_X + R), (BAS_X0 - R, BAS_X0 + R)])
    cube("COL_Tuyau_Bas_Bout_Gauche", BAS_X0 - R - 0.06, BAS_X0 - R, -R, R, B, B + 2 * R, M["fonte"], fantome=1)
    tuyau_vertical("Grille_Basse_Tuyau", M, BAS_X0, B + 2 * R, HAUT_PIECE - 0.1)
    grille("Grille_Basse", M, BAS_X0, HAUT_PIECE - 0.1)
    ouverture("Ciel_Grille_Basse", M["ciel"], BAS_X0, HAUT_PIECE - 0.09, HAUT_PIECE)
    # La montée, puis le siphon de l'évier, qui remonte vers la cuisine.
    montee(M)
    zs = BAS_Z + MONTEE_H
    cube("COL_Montee_Bout", MONTEE_X1 + 2 * R, MONTEE_X1 + 2 * R + 0.06, -R, R, zs - 0.1, zs + 2 * R + 0.1,
         M["fonte"], fantome=1)
    cube("COL_Montee_Seuil", MONTEE_X1, MONTEE_X1 + 2 * R, -R - EP, R + EP, zs - 0.06, zs, M["fonte"], fantome=1)
    cube("COL_Montee_Palier_Fond", MONTEE_X1, MONTEE_X1 + 2 * R, R, R + 0.06, zs, zs + 2 * R, M["fonte"], fantome=1)
    cube("COL_Montee_Palier_Facade", MONTEE_X1, MONTEE_X1 + 2 * R, -R - 0.06, -R, zs, zs + 2 * R, M["fonte"], fantome=1)
    tuyau_vertical("Siphon_Evier", M, EVIER_X, zs + 2 * R, HAUT_PIECE - 0.6)
    ouverture("Cuisine_Siphon", M["cuisine"], EVIER_X, HAUT_PIECE - 0.75, HAUT_PIECE - 0.6)


def mur(M):
    """Derrière les tuyaux, la maçonnerie (décor pour l'instant)."""
    cube("SET_Maconnerie", BAS_X0 - 0.5, MONTEE_X1 + 0.7, R + EP + 0.01, R + 0.3,
         BAS_Z - 0.4, HAUT_PIECE + 0.2, M["mur"], sans_collision=1)


def lumieres():
    """Les filets de lumière : la lune par les deux grilles (froide), la
    cuisine par le siphon de l'évier (chaude). Faibles : la pénombre au pied
    de chaque ouverture, le noir total ailleurs."""
    lune = (0.62, 0.72, 1.0)
    for nom, x, z_sol, e in (("LUM_Lune_Grille_Haute", HAUT_X1, HAUT_Z, ENERGIE_LUNE_HAUTE),
                             ("LUM_Lune_Grille_Basse", BAS_X0, BAS_Z, ENERGIE_LUNE_BASSE)):
        # Juste sous la grille : la lumière entre par l'ouverture, et le tuyau
        # garde le faisceau (pas de halo autour).
        z = HAUT_PIECE - 0.12
        _lumiere(nom, "SPOT", V((x, 0.0, z)), V((0, 0, -1)), lune, 24, 0.3,
                 energie=e, portee=z - z_sol + 1.0, attenuation=0.5, brouillard=BROUILLARD)
    z = HAUT_PIECE - 0.62
    _lumiere("LUM_Cuisine_Evier", "SPOT", V((EVIER_X, 0.0, z)), V((0, 0, -1)), (1.0, 0.72, 0.42), 24, 0.3,
             energie=ENERGIE_CUISINE, portee=z - (BAS_Z + MONTEE_H) + 1.0, attenuation=0.5, brouillard=BROUILLARD)


# Énergies des filets : environ 0,05 au pied de chaque ouverture (pénombre ;
# brûlure au-delà de 0,1). La grille basse est deux fois plus loin du sol.
ENERGIE_LUNE_HAUTE = 0.087
ENERGIE_LUNE_BASSE = 0.22
ENERGIE_CUISINE = 0.115
# Les filets se voient dans le brouillard (le capteur l'ignore : la pénombre
# mesurée ne change pas) ; le cône remplit le tuyau et en éclaire la paroi.
BROUILLARD = 60.0


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    zone = mat("M_Zone_Sortie", (0.2, 0.9, 0.3))
    # On arrive en haut de l'arrivée : la flaque tombe dans le tuyau haut.
    empty("Entree_Bonde", (ARRIVEE_X, 0.0, HAUT_Z + 0.6))
    empty("Tuyau_Haut_Grille", (HAUT_X1, 0.0, HAUT_Z))
    empty("Pied_Descente", (DESCENTE_X + 0.25, 0.0, BAS_Z))
    empty("Tuyau_Bas_Grille", (BAS_X0, 0.0, BAS_Z))
    empty("Pied_Montee", (BAS_X1 - 0.2, 0.0, BAS_Z))
    # Le siphon de l'évier : la sortie vers la cuisine (flaque seulement).
    zs = BAS_Z + MONTEE_H
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((EVIER_X, 0.0, zs + 0.01)) @ Matrix.Diagonal((2 * R, 2 * R, 1, 1)))
    objet("ZONE_Sortie_Evier", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/cuisine.tscn", entree="Entree_Evier", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    reseau(M)
    mur(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[canalisations] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
