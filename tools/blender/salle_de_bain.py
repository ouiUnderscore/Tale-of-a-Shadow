"""Construit « La salle de bain » dans un nouveau fichier Blender.

À lancer dans Blender : repart d'un fichier vide, reprend les matériaux de
Shadow_Chambre.blend (outils de couloir.py), construit la salle de bain et
enregistre Shadow_Salle_De_Bain.blend. Ensuite : export_piece.py
(PIECE=salle_de_bain).

Conception : docs/maison_tutoriel.md (« Salle de bain : la buée »). Une pièce
à part, dans son propre repère : x = 0 (mur gauche, la porte du palier) à
LARGEUR (mur droit, percé de l'alcôve du lavabo), y = 0 (côté caméra, mur
fantôme) à PROFONDEUR (mur du fond), sol à z = 0. Le toit descend en rampant
au-dessus de l'alcôve : la fenêtre de toit y laisse entrer la lune.

    mur du fond
    ┌─────────────────────────────────┐
    │ BAIGNOIRE  ░│            COLONNE│
    │ (niche)    ░│                   ├──────────┐
    │▒rideau▒▒▒▒▒▒│        ▓▓▓▓▓▓▓▓▓▓▓│  ALCÔVE  │ miroir au fond
    │   marche    │        ▓ reflet  ▓│ marchepied, lavabo
    │PORTE        │        ▓▓▓▓▓▓▓▓▓▓▓│          │
    │(palier)                         ├──────────┘
    │                           WC    │
    └─────────────────────────────────┘
      côté caméra (mur fantôme)

La lumière : la lune passe par la fenêtre de toit, au-dessus de l'alcôve, et
frappe le grand miroir au fond ; le miroir la renvoie en un rectangle vif sur
le sol, en travers de l'entrée de l'alcôve. Pour que ce soit juste, le jeu
place le reflet comme une lumière « vue dans le miroir » : `LUM_Reflet_Miroir`
est le symétrique de `LUM_Lune` par rapport au plan du miroir, derrière le mur
du fond, et n'éclaire que par la partie du miroir que la lune touche (le mur
y est ouvert, le miroir ne fait pas d'ombre). Le meuble du lavabo coupe le
reflet : son pied reste dans l'ombre.

Ce qu'on y joue (scripts/pieces/salle_de_bain.gd) : on arrive sous la porte
du palier ; le noir total est dans la baignoire, derrière le rideau tiré ; on
y prend forme humaine et on ouvre l'eau chaude ; la vapeur embue le miroir et
le reflet pâlit jusqu'à la pénombre ; on traverse, on monte le marchepied et
le tiroir ouvert jusqu'au plan du lavabo, et on coule dans la bonde.

Propriétés personnalisées : voir couloir.py et piece_post_import.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or os.environ.get("SHADOW_BAIN_PY", "")
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()
_c = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "couloir.py")}
exec(open(_c["__file__"], encoding="utf-8").read(), _c)
boite, cylindre, ellipsoide, tore = _c["boite"], _c["cylindre"], _c["ellipsoide"], _c["tore"]
orienter, mat, TUILES = _c["orienter"], _c["mat"], _c["TUILES"]
objet, cube, nouveau_fichier = _c["objet"], _c["cube"], _c["nouveau_fichier"]
mur_perce = _c["mur_perce"]
MATERIAUX_CHAMBRE = _c["MATERIAUX_CHAMBRE"]
# Matériaux à textures (Poly Haven) et vitres peintes : outils de cave.py.
_k = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", "cave.py")}
exec(open(_k["__file__"], encoding="utf-8").read(), _k)
mat_texture, vitre_peinte, _lumiere = _k["mat_texture"], _k["vitre_peinte"], _k["_lumiere"]
SORTIE = os.path.join(_c["BLEND"], "Shadow_Salle_De_Bain.blend")

# --- Plan (mètres, Blender : Z en haut) --------------------------------------
LARGEUR, PROFONDEUR, HAUTEUR = 4.0, 3.2, 2.5
EP = 0.1
PORTE = (0.5, 1.3)                         # y de la porte du palier (mur gauche)
# Le toit : plafond plat jusqu'à RAMPANT, puis il descend vers la droite.
RAMPANT, PENTE = 3.6, 0.27                 # x du début du rampant, pente (m/m)
# L'alcôve du lavabo, dans le mur droit : y0, y1, x du fond (le miroir).
ALCOVE = (1.3, 2.4, 5.2)
# La fenêtre de toit, dans le rampant au-dessus de l'alcôve : x0, x1, y0, y1.
VELUX = (3.85, 4.85, 1.38, 2.32)
# Le miroir, au fond de l'alcôve : y0, y1, z0, z1 ; la lune n'en touche que
# le milieu (REFLET : y0, y1, z0, z1), le seul endroit qui renvoie.
MIROIR = (1.38, 2.32, 0.98, 1.88)
REFLET = (1.42, 2.28, 1.1, 1.8)
# Le meuble du lavabo, au fond de l'alcôve : x de la façade, hauteur du plan.
MEUBLE_X, PLAN = 4.75, 0.8
VASQUE = (4.83, 5.1, 1.6, 2.1, 0.68)       # x0, x1, y0, y1, fond
# Le marchepied (deux marches de 0,2) et le tiroir ouvert (0,6) : y0, y1.
MARCHEPIED_Y = (1.6, 2.1)
# La baignoire, en niche, au fond à gauche : x1, y0 (du devant), rebord, fond.
BAIN_X1, BAIN_Y0, REBORD, FOND_BAIN = 1.75, PROFONDEUR - 0.75, 0.55, 0.2
ROBINET = V((0.0, PROFONDEUR - 0.38, 0.85))
# La faïence des murs de la pièce monte jusqu'à 1,30 m (frise au-dessus).
FAIENCE_H = 1.3
# La lune, loin (presque parallèle), passe par la fenêtre de toit vers le
# miroir, pente 1 ; son symétrique par rapport au miroir fait le reflet.
DIR_LUNE = V((1.0, 0.0, -1.0)).normalized()
CENTRE_VELUX = V(((VELUX[0] + VELUX[1]) / 2, (VELUX[2] + VELUX[3]) / 2, 0.0))


def z_toit(x):
    """Dessous du toit à l'abscisse x."""
    return HAUTEUR if x <= RAMPANT else HAUTEUR - (x - RAMPANT) * PENTE


def materiaux():
    M = {n: bpy.data.materials[n] for n in MATERIAUX_CHAMBRE}
    # Faïence : Poly Haven, CC0 (CREDITS.md). Sol : octogones et cabochons
    # (tools/textures/carrelage_bain.py), un autre sol que la cuisine.
    M["faience"] = mat_texture("M_Faience_Bain", "long_white_tiles")
    M["sol"] = mat_texture("M_Sol_Bain", "carrelage_bain")
    M["rideau"] = mat_texture("M_Rideau_Douche", "fabric_pattern_05")
    M["mur"] = M["M_Mur_BleuGris"]
    M["email"] = mat("M_Email", (0.86, 0.86, 0.83), 0.12)
    M["miroir"] = mat("M_Miroir", (0.92, 0.93, 0.95), 0.03, 1.0)
    M["chrome"] = mat("M_Chrome", (0.8, 0.8, 0.82), 0.12, 1.0)
    M["noir"] = mat("M_Verre_Noir", (0.02, 0.02, 0.025), 0.1)
    M["bois"] = M["M_Bois_Meuble"]
    M["blanc"] = mat("M_Plastique_Blanc", (0.78, 0.76, 0.72), 0.45)
    M["serviette"] = mat("M_Serviette", (0.55, 0.68, 0.7), 0.95)
    M["osier"] = mat("M_Osier", (0.55, 0.42, 0.26), 0.85)
    M["papier"] = mat("M_Papier_Toilette", (0.85, 0.84, 0.8), 0.9)
    M["flacon"] = mat("M_Flacon", (0.35, 0.5, 0.6), 0.25)
    M["rayure"] = mat("M_Serviette_Rayure", (0.82, 0.8, 0.74), 0.95)
    M["tapis"] = mat("M_Tapis_Bain", (0.42, 0.55, 0.58), 0.95)
    M["frise"] = mat("M_Frise_Faience", (0.2, 0.42, 0.45), 0.15)
    M["vue_velux"] = vitre_peinte("M_Vue_Velux", "vue_palier", 0.5)
    TUILES.update({"M_Faience_Bain": 0.6, "M_Sol_Bain": 0.4, "M_Rideau_Douche": 0.5})
    return M


# --- Gros œuvre ---------------------------------------------------------------

def _plaque_toit(bm, x0, x1, y0, y1, ep=0.08):
    """Un morceau du rampant (sa face du dessous suit z_toit)."""
    vs = []
    for x in (x0, x1):
        for y in (y0, y1):
            z = z_toit(x)
            vs += [bm.verts.new((x, y, z)), bm.verts.new((x, y, z + ep))]
    bmesh.ops.convex_hull(bm, input=vs)


def gros_oeuvre(M):
    L, P, H = LARGEUR, PROFONDEUR, HAUTEUR
    a0, a1, xf = ALCOVE
    cube("SET_Sol", -EP, L + EP, -EP, P, -0.05, 0.0, M["sol"])
    cube("SET_Sol_Alcove", L, xf, a0, a1, -0.05, 0.0, M["sol"])
    # Mur gauche, percé de la porte du palier.
    p0, p1 = PORTE
    mur_perce("SET_Mur_Gauche", ("x", -EP, 0.0), -EP, P + EP, -0.05, H,
              [(p0, p1, -0.05, 2.02)], M["mur"])
    cube("SET_Mur_Fond", -EP, L + EP, P, P + EP, -0.05, H, M["mur"])
    # Mur droit, ouvert sur l'alcôve, jusque sous le toit.
    mur_perce("SET_Mur_Droit", ("x", L, L + EP), -EP, P + EP, -0.05, H,
              [(a0, a1, -0.05, H)], M["mur"])
    # L'alcôve : deux joues et le fond, ouvert là où la lune touche le miroir
    # (le reflet en sort ; voir l'en-tête).
    cube("SET_Alcove_Joue_Avant", L, xf + EP, a0 - EP, a0, -0.05, H, M["faience"])
    cube("SET_Alcove_Joue_Fond", L, xf + EP, a1, a1 + EP, -0.05, H, M["faience"])
    r0, r1, rz0, rz1 = REFLET
    mur_perce("SET_Alcove_Fond", ("x", xf, xf + EP), a0 - EP, a1 + EP, -0.05, H,
              [(r0, r1, rz0, rz1)], M["faience"])
    # Le toit : plafond plat, puis le rampant, percé de la fenêtre de toit.
    # La caméra de l'alcôve, basse, voit les deux.
    cube("SET_Plafond", -EP, RAMPANT, -EP, P + EP, H, H + 0.08, M["mur"])
    bm = bmesh.new()
    v0, v1, w0, w1 = VELUX
    for (x0, x1, y0, y1) in [(RAMPANT, v0, -EP, P + EP), (v0, L + EP, -EP, w0), (v0, L + EP, w1, P + EP),
                             (L + EP, v1, a0 - EP, w0), (L + EP, v1, w1, a1 + EP),
                             (v1, xf + EP, a0 - EP, a1 + EP)]:
        _plaque_toit(bm, x0, x1, y0, y1)
    objet("SET_Rampant", bm, [M["mur"]])
    # Côté caméra : un mur fantôme.
    cube("SET_Mur_Camera_Fantome", -EP, xf + EP, -EP, 0.0, -0.05, H, M["mur"], fantome=1)
    # Derrière le fond de l'alcôve, le reflet (la lune vue dans le miroir)
    # n'a d'autre issue que le miroir : une boîte fantôme l'enferme (sinon il
    # entrerait aussi par la fenêtre de toit).
    bm = bmesh.new()
    x2, ya, yb, zh = xf + 3.6, a0 - 1.5, a1 + 1.5, 5.2
    for (c, t) in [(((xf + EP + x2) / 2, (ya + yb) / 2, zh), (x2 - xf - EP, yb - ya, 0.1)),
                   (((xf + EP + x2) / 2, (ya + yb) / 2, -0.1), (x2 - xf - EP, yb - ya, 0.1)),
                   ((x2, (ya + yb) / 2, zh / 2), (0.1, yb - ya, zh)),
                   (((xf + EP + x2) / 2, ya, zh / 2), (x2 - xf - EP, 0.1, zh)),
                   (((xf + EP + x2) / 2, yb, zh / 2), (x2 - xf - EP, 0.1, zh)),
                   ((xf + EP + 0.05, (ya + a0 - EP) / 2, zh / 2), (0.1, a0 - EP - ya, zh)),
                   ((xf + EP + 0.05, (yb + a1 + EP) / 2, zh / 2), (0.1, yb - a1 - EP, zh)),
                   ((xf + EP + 0.05, (ya + yb) / 2, (H + zh) / 2), (0.1, yb - ya, zh - H))]:
        boite(bm, V(c), t)
    objet("SET_Cache_Reflet", bm, [M["mur"]], fantome=1)


def fenetre_toit(M):
    """La fenêtre de toit : un cadre de bois, une vitre qui montre le ciel
    d'orage (image peinte ; une image qui brille n'éclaire rien)."""
    v0, v1, w0, w1 = VELUX
    bm = bmesh.new()
    e = 0.04
    for (x0, x1, y0, y1) in [(v0, v0 + e, w0, w1), (v1 - e, v1, w0, w1),
                             (v0, v1, w0, w0 + e), (v0, v1, w1 - e, w1)]:
        _plaque_toit(bm, x0, x1, y0, y1, ep=0.12)
    objet("SET_Velux_Cadre", bm, [M["bois"]], sans_collision=1)
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z_toit(x) + 0.06)) for (x, y) in
          [(v0, w0), (v1, w0), (v1, w1), (v0, w1)]]
    bm.faces.new(vs)
    bm.faces.new(list(reversed([bm.verts.new(v.co + V((0, 0, 0.002))) for v in vs])))
    vitre = objet("SET_Velux_Vitre", bm, [M["vue_velux"]], sans_ombre=1, sans_collision=1, non_adherent=1)
    couche = vitre.data.uv_layers.active.data
    for lp in vitre.data.loops:
        q = vitre.data.vertices[lp.vertex_index].co
        couche[lp.index].uv = ((q.x - v0) / (v1 - v0), (q.y - w0) / (w1 - w0))


def porte_palier(M):
    """La porte du palier, avec un jour dessous (la flaque s'y glisse) ;
    derrière, le plancher du palier, un peu."""
    a, b = PORTE
    cube("OBJ_Porte_Palier", -0.07, -0.03, a, b, 0.012, 2.02, M["M_Porte"], collection="OBJ")
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.06, a, 0.0, 2.08), (b, b + 0.06, 0.0, 2.08),
                             (a - 0.06, b + 0.06, 2.02, 2.08)]:
        boite(bm, V((0.01, (ya + yb) / 2, (za + zb) / 2)), (0.04, yb - ya, zb - za))
    objet("SET_Porte_Palier_Chambranle", bm, [M["M_Plinthe"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.0, b - 0.08, 1.0)), 0.018, 0.018, 0.08, rot=orienter(V((1, 0, 0))), seg=12)
    objet("OBJ_Porte_Palier_Poignee", bm, [M["M_Laiton_Vieux"]], collection="OBJ", sans_collision=1)
    cube("SET_Palier_Sol", -0.9, -EP, a - 0.1, b + 0.1, -0.05, 0.0, M["M_Sol_Parquet"])


def baignoire(M):
    """La baignoire, en niche au fond à gauche : un muret carrelé la ferme à
    droite, le rideau de douche tiré la ferme devant. Dedans, le noir total.
    Une marche de bois (0,2 puis 0,4) pour monter sur le rebord (0,55) ; le
    fond est à 0,2 : une fois humain, on ressort d'un saut."""
    P = PROFONDEUR
    x1, y0, h, fond = BAIN_X1, BAIN_Y0, REBORD, FOND_BAIN
    ep = 0.07
    bm = bmesh.new()
    boite(bm, V((x1 / 2, (y0 + P) / 2, fond / 2)), (x1, P - y0, fond))
    for (xa, xb, ya, yb) in [(0.0, x1, y0, y0 + ep), (0.0, x1, P - ep, P),
                             (0.0, ep, y0, P), (x1 - ep, x1, y0, P)]:
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, (fond + h) / 2)), (xb - xa, yb - ya, h - fond))
    objet("SET_Baignoire", bm, [M["email"]])
    # Le muret de la niche, carrelé, jusqu'à la tringle.
    cube("SET_Muret_Niche", x1, x1 + 0.1, y0 - 0.02, P, -0.05, 2.05, M["faience"])
    # La faïence autour de la baignoire, sur les murs de la niche.
    cube("SET_Faience_Niche_Fond", 0.0, x1, P - 0.01, P, h, 2.05, M["faience"], sans_collision=1)
    cube("SET_Faience_Niche_Gauche", 0.0, 0.01, y0, P, h, 2.05, M["faience"], sans_collision=1)
    # La tringle et le rideau, tiré, en plis ; il descend dans la baignoire
    # (sous le rebord, la flaque passe dessous) ; tissu : on le traverse, mais
    # il fait de l'ombre, aussi pour le capteur (`traversable`).
    yr = y0 + 0.03
    bm = bmesh.new()
    cylindre(bm, V((x1 / 2, yr, 2.0)), 0.012, 0.012, x1, rot=orienter(V((1, 0, 0))), seg=10)
    objet("SET_Tringle", bm, [M["chrome"]], sans_collision=1)
    bm = bmesh.new()
    n, amp, ep_r = 48, 0.025, 0.006
    za, zb = h + 0.07, 1.98
    rangs = []
    for i in range(n + 1):
        x = 0.02 + (x1 - 0.04) * i / n
        y = yr + amp * math.sin(i * math.pi / 2)
        rangs.append([bm.verts.new((x, y + dy, z)) for dy in (0.0, ep_r) for z in (za, zb)])
    for r, s in zip(rangs, rangs[1:]):
        bm.faces.new((r[0], s[0], s[1], r[1]))           # devant
        bm.faces.new((r[3], s[3], s[2], r[2]))           # derrière
        bm.faces.new((r[1], s[1], s[3], r[3]))           # haut
        bm.faces.new((r[2], s[2], s[0], r[0]))           # bas
    for r in (rangs[0], rangs[-1]):
        bm.faces.new((r[0], r[1], r[3], r[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    objet("OBJ_Rideau", bm, [M["rideau"]], collection="OBJ", traversable=1)
    # La marche, devant la baignoire.
    bm = bmesh.new()
    xm0, xm1 = 0.02, 0.42                                  # contre le mur gauche
    boite(bm, V(((xm0 + xm1) / 2, y0 - 0.27, 0.1)), (xm1 - xm0, 0.18, 0.2))
    boite(bm, V(((xm0 + xm1) / 2, y0 - 0.09, 0.2)), (xm1 - xm0, 0.18, 0.4))
    objet("SET_Marche_Bain", bm, [M["bois"]])
    # Le mitigeur et la douche, sur le mur gauche, au-dessus de la baignoire.
    c = ROBINET
    bm = bmesh.new()
    cylindre(bm, c + V((0.03, 0, 0)), 0.03, 0.03, 0.06, rot=orienter(V((1, 0, 0))), seg=14)
    boite(bm, c + V((0.07, 0, 0.03)), (0.08, 0.018, 0.018))
    objet("OBJ_Mitigeur", bm, [M["chrome"]], collection="OBJ", sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((0.02, c.y, (c.z + 1.9) / 2)), 0.01, 0.01, 1.9 - c.z, seg=8)
    cylindre(bm, V((0.08, c.y, 1.9)), 0.012, 0.012, 0.12, rot=orienter(V((1, 0, 0))), seg=8)
    cylindre(bm, V((0.15, c.y, 1.88)), 0.06, 0.05, 0.03, seg=18)
    objet("OBJ_Douche", bm, [M["chrome"]], collection="OBJ", sans_collision=1)


def alcove(M):
    """Au fond de l'alcôve : le meuble du lavabo, sa vasque et la bonde, le
    grand miroir ; devant, le marchepied (0,2, 0,4) et le tiroir du bas
    ouvert, plein de serviettes (0,6), d'où l'on saute sur le plan (0,8)."""
    a0, a1, xf = ALCOVE
    xm = MEUBLE_X
    x0, x1, y0, y1, fond = VASQUE
    cube("SET_Meuble_Lavabo", xm, xf, a0 + 0.02, a1 - 0.02, 0.0, fond, M["bois"])
    # Le plan, autour de la vasque.
    bm = bmesh.new()
    for (xa, xb, ya, yb) in [(xm, x0, a0 + 0.02, a1 - 0.02), (x1, xf, a0 + 0.02, a1 - 0.02),
                             (x0, x1, a0 + 0.02, y0), (x0, x1, y1, a1 - 0.02)]:
        boite(bm, V(((xa + xb) / 2, (ya + yb) / 2, (fond + PLAN) / 2)), (xb - xa, yb - ya, PLAN - fond))
    objet("SET_Plan_Lavabo", bm, [M["email"]])
    # La vasque : son fond (le dessus du meuble, émaillé) et la bonde.
    cube("SET_Vasque_Fond", x0, x1, y0, y1, fond - 0.005, fond + 0.002, M["email"], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V(((x0 + x1) / 2, (y0 + y1) / 2, fond + 0.004)), 0.025, 0.025, 0.004, seg=16)
    objet("OBJ_Bonde", bm, [M["noir"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    # Le robinet du lavabo, côté mur.
    bm = bmesh.new()
    cylindre(bm, V((xf - 0.06, (y0 + y1) / 2, PLAN + 0.09)), 0.015, 0.015, 0.18, seg=12)
    cylindre(bm, V((xf - 0.11, (y0 + y1) / 2, PLAN + 0.17)), 0.012, 0.012, 0.1,
             rot=orienter(V((1, 0, 0))), seg=10)
    objet("SET_Robinet_Lavabo", bm, [M["chrome"]], sans_collision=1)
    # Le miroir, au fond, dans son cadre ; il ne fait pas d'ombre (le reflet
    # sort par là, voir l'en-tête).
    m0, m1, mz0, mz1 = MIROIR
    cube("OBJ_Miroir", xf - 0.012, xf - 0.004, m0, m1, mz0, mz1, M["miroir"],
         collection="OBJ", sans_ombre=1, sans_collision=1)
    bm = bmesh.new()
    e = 0.035
    for (ya, yb, za, zb) in [(m0 - e, m0, mz0 - e, mz1 + e), (m1, m1 + e, mz0 - e, mz1 + e),
                             (m0, m1, mz0 - e, mz0), (m0, m1, mz1, mz1 + e)]:
        boite(bm, V((xf - 0.01, (ya + yb) / 2, (za + zb) / 2)), (0.02, yb - ya, zb - za))
    objet("SET_Miroir_Cadre", bm, [M["bois"]], sans_collision=1)
    # La faïence entre le plan et le miroir.
    cube("SET_Faience_Credence", xf - 0.004, xf, a0, a1, PLAN, mz0 - e, M["faience"], sans_collision=1)
    # Le tiroir du bas, ouvert de 10 cm, plein de serviettes : une marche.
    my0, my1 = MARCHEPIED_Y
    cube("SET_Tiroir_Ouvert", xm - 0.1, xm, my0 - 0.05, my1 + 0.05, 0.42, 0.6, M["bois"])
    bm = bmesh.new()
    boite(bm, V((xm - 0.05, (my0 + my1) / 2, 0.61)), (0.09, my1 - my0 + 0.05, 0.02))
    objet("SET_Serviettes_Tiroir", bm, [M["serviette"]], sans_collision=1)
    # Le marchepied d'enfant, contre le tiroir : deux marches de 0,2.
    bm = bmesh.new()
    xa = xm - 0.1
    boite(bm, V((xa - 0.375, (my0 + my1) / 2, 0.1)), (0.25, my1 - my0, 0.2))
    boite(bm, V((xa - 0.125, (my0 + my1) / 2, 0.2)), (0.25, my1 - my0, 0.4))
    objet("SET_Marchepied", bm, [M["blanc"]])


def _oeuf(bm, cx, cy, z, av, ar, ry, n=28, k=2.4):
    """Un anneau en forme d'œuf, à plat à la hauteur z : `av` vers l'avant
    (-x), `ar` vers l'arrière (+x), `ry` de chaque côté. `k` > 2 arrondit
    en carré (superellipse) : une cuvette plutôt qu'une ellipse."""
    vs = []
    for i in range(n):
        a = 2 * math.pi * i / n
        c, s = math.cos(a), math.sin(a)
        cc = math.copysign(abs(c) ** (2 / k), c)
        ss = math.copysign(abs(s) ** (2 / k), s)
        vs.append(bm.verts.new((cx - cc * (av if c > 0 else ar), cy + ss * ry, z)))
    return vs


def _lofter(bm, anneaux, bas=True, haut=True, boucle=False):
    """Relie des anneaux de même taille ; ferme le bas et le haut (ou relie
    le dernier au premier : un anneau épais, la lunette)."""
    paires = list(zip(anneaux, anneaux[1:]))
    if boucle:
        paires.append((anneaux[-1], anneaux[0]))
    for a, b in paires:
        n = len(a)
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    if bas and not boucle:
        bm.faces.new(list(reversed(anneaux[0])))
    if haut and not boucle:
        bm.faces.new(anneaux[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def _arrondir(bm, rayon, segments=3):
    """Arrondit toutes les arêtes de ce qu'il y a dans `bm`."""
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=rayon,
                    segments=segments, affect="EDGES", profile=0.5)


def toilettes(M):
    """Les toilettes, devant à droite, le réservoir contre le mur : une
    cuvette à pied (plus large devant), l'abattant fermé sur sa lunette, le
    réservoir aux arêtes arrondies et son bouton, l'arrivée d'eau ; à côté,
    le porte-rouleau et la balayette. L'abattant fermé : pas de trou dans
    la collision."""
    L = LARGEUR
    cx, cy = L - 0.38, 0.45
    # La cuvette : le pied, le ventre, le bord ; dedans, elle descend.
    bm = bmesh.new()
    profil = [(0.0, 0.14, 0.11, 0.12), (0.03, 0.13, 0.1, 0.11), (0.16, 0.12, 0.1, 0.1),
              (0.26, 0.16, 0.12, 0.14), (0.34, 0.21, 0.14, 0.17), (0.39, 0.235, 0.15, 0.185),
              (0.40, 0.23, 0.145, 0.18), (0.40, 0.19, 0.11, 0.14), (0.33, 0.15, 0.08, 0.11),
              (0.26, 0.07, 0.04, 0.06)]
    _lofter(bm, [_oeuf(bm, cx, cy, z, av, ar, ry) for (z, av, ar, ry) in profil])
    # L'arrière de la cuvette rejoint le réservoir.
    boite(bm, V((L - 0.17, cy, 0.3)), (0.1, 0.2, 0.2))
    objet("SET_Toilettes", bm, [M["email"]], lisse=True)
    # La lunette (un anneau épais) et l'abattant fermé, légèrement bombé.
    bm = bmesh.new()
    _lofter(bm, [_oeuf(bm, cx, cy, 0.402, 0.245, 0.15, 0.19), _oeuf(bm, cx, cy, 0.425, 0.24, 0.145, 0.185),
                 _oeuf(bm, cx, cy, 0.425, 0.18, 0.09, 0.125), _oeuf(bm, cx, cy, 0.402, 0.185, 0.095, 0.13)],
            boucle=True)
    _lofter(bm, [_oeuf(bm, cx, cy, 0.428, 0.25, 0.15, 0.192), _oeuf(bm, cx, cy, 0.448, 0.245, 0.145, 0.187),
                 _oeuf(bm, cx, cy, 0.456, 0.2, 0.11, 0.15)])
    objet("SET_Toilettes_Abattant", bm, [M["email"]], lisse=True)
    bm = bmesh.new()
    for dy in (-0.08, 0.08):
        cylindre(bm, V((cx + 0.17, cy + dy, 0.43)), 0.012, 0.012, 0.04, rot=orienter(V((0, 1, 0))), seg=10)
    objet("SET_Toilettes_Charnieres", bm, [M["chrome"]], sans_collision=1)
    # Le réservoir et son couvercle, arêtes arrondies ; le bouton chromé.
    bm = bmesh.new()
    boite(bm, V((L - 0.11, cy, 0.6)), (0.18, 0.42, 0.38))
    _arrondir(bm, 0.03)
    objet("SET_Toilettes_Reservoir", bm, [M["email"]], lisse=True)
    bm = bmesh.new()
    boite(bm, V((L - 0.115, cy, 0.8)), (0.2, 0.44, 0.03))
    _arrondir(bm, 0.01, 2)
    objet("SET_Toilettes_Couvercle", bm, [M["email"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((L - 0.11, cy, 0.818)), 0.032, 0.032, 0.008, seg=20)
    objet("SET_Toilettes_Bouton", bm, [M["chrome"]], sans_collision=1)
    # L'arrivée d'eau : du mur, sous le réservoir, avec son robinet d'arrêt.
    bm = bmesh.new()
    ya = cy + 0.15
    cylindre(bm, V((L - 0.035, ya, 0.15)), 0.008, 0.008, 0.07, rot=orienter(V((1, 0, 0))), seg=8)
    cylindre(bm, V((L - 0.07, ya, 0.28)), 0.008, 0.008, 0.26, seg=8)
    cylindre(bm, V((L - 0.035, ya, 0.15)), 0.016, 0.016, 0.03, rot=orienter(V((1, 0, 0))), seg=12)
    objet("SET_Toilettes_Arrivee", bm, [M["chrome"]], sans_collision=1)
    # Le porte-rouleau, sur le mur derrière, et la balayette, au sol.
    bm = bmesh.new()
    yr = cy + 0.42
    cylindre(bm, V((L - 0.03, yr, 0.68)), 0.006, 0.006, 0.06, rot=orienter(V((1, 0, 0))), seg=8)
    cylindre(bm, V((L - 0.06, yr, 0.68)), 0.005, 0.005, 0.14, rot=orienter(V((0, 1, 0))), seg=8)
    objet("SET_Porte_Rouleau", bm, [M["chrome"]], sans_collision=1)
    bm = bmesh.new()
    cylindre(bm, V((L - 0.06, yr, 0.68)), 0.055, 0.055, 0.1, rot=orienter(V((0, 1, 0))), seg=20)
    objet("SET_Rouleau", bm, [M["papier"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((L - 0.1, cy + 0.36, 0.09)), 0.05, 0.055, 0.18, seg=18)
    objet("SET_Balayette_Pot", bm, [M["email"]], lisse=True)
    bm = bmesh.new()
    cylindre(bm, V((L - 0.1, cy + 0.36, 0.28)), 0.007, 0.007, 0.22, seg=8)
    objet("SET_Balayette_Manche", bm, [M["chrome"]], sans_collision=1)


def colonne(M):
    """La colonne de rangement, au fond à droite, en bois : étroite, une
    plinthe pleine en retrait (pas de vide dessous : pas de poche de noir),
    une porte basse et une porte haute à cadre et panneau, petits boutons ;
    au milieu, une niche ouverte avec des serviettes roulées. Dessus, un
    panier et deux flacons."""
    L, P = LARGEUR, PROFONDEUR
    x0, y0, y1, h = L - 0.34, P - 0.52, P - 0.06, 1.75
    ym = (y0 + y1) / 2
    zn0, zn1 = 0.72, 1.06                  # la niche ouverte
    # Le caisson : deux côtés, le fond, les tablettes, le dessus, la plinthe.
    bm = bmesh.new()
    e = 0.018
    for (ya, yb) in [(y0, y0 + e), (y1 - e, y1)]:
        boite(bm, V(((x0 + L) / 2, (ya + yb) / 2, (0.06 + h) / 2)), (L - x0, yb - ya, h - 0.06))
    boite(bm, V((L - 0.01, ym, (0.06 + h) / 2)), (0.02, y1 - y0, h - 0.06))
    for (za, zb) in [(0.06, 0.08), (zn0 - 0.02, zn0), (zn1, zn1 + 0.02), (h - 0.025, h)]:
        boite(bm, V(((x0 + L) / 2, ym, (za + zb) / 2)), (L - x0, y1 - y0, zb - za))
    objet("SET_Colonne", bm, [M["bois"]])
    cube("SET_Colonne_Plinthe", x0 + 0.04, L, y0 + 0.02, y1 - 0.02, 0.0, 0.06, M["bois"])
    # Les deux portes : un cadre et un panneau en retrait.
    bm = bmesh.new()
    for (za, zb) in [(0.085, zn0 - 0.025), (zn1 + 0.025, h - 0.03)]:
        cz = (za + zb) / 2
        hz, ly, c = zb - za, y1 - y0 - 0.01, 0.045
        for dy in (-(ly - c) / 2, (ly - c) / 2):            # montants
            boite(bm, V((x0 + 0.01, ym + dy, cz)), (0.02, c, hz))
        for dz in (-(hz - c) / 2, (hz - c) / 2):            # traverses
            boite(bm, V((x0 + 0.01, ym, cz + dz)), (0.02, ly - 2 * c, c))
        boite(bm, V((x0 + 0.016, ym, cz)), (0.008, ly - 2 * c, hz - 2 * c))   # panneau
    objet("SET_Colonne_Portes", bm, [M["bois"]], sans_collision=1)
    bm = bmesh.new()
    for zc in (zn0 - 0.1, zn1 + 0.1):
        ellipsoide(bm, V((x0 - 0.012, y0 + 0.05, zc)), (0.012, 0.012, 0.012), seg=10, anneaux=6)
    objet("SET_Colonne_Boutons", bm, [M["chrome"]], sans_collision=1, lisse=True)
    # Dans la niche : trois serviettes roulées.
    bm = bmesh.new()
    for k in range(3):
        cylindre(bm, V((L - 0.17, y0 + 0.07 + k * 0.105, zn0 + 0.05)), 0.048, 0.048, 0.28,
                 rot=orienter(V((1, 0, 0))), seg=14)
    objet("SET_Serviettes_Colonne", bm, [M["serviette"]], sans_collision=1, lisse=True)
    bm = bmesh.new()
    boite(bm, V((L - 0.17, y1 - 0.13, h + 0.06)), (0.24, 0.22, 0.12))
    _arrondir(bm, 0.01, 2)
    objet("SET_Panier", bm, [M["osier"]], sans_collision=1)
    # Dessus, à côté du panier : deux flacons.
    bm = bmesh.new()
    cylindre(bm, V((L - 0.17, y0 + 0.12, h + 0.09)), 0.035, 0.035, 0.18, seg=16)
    cylindre(bm, V((L - 0.17, y0 + 0.12, h + 0.2)), 0.012, 0.012, 0.04, seg=10)
    cylindre(bm, V((L - 0.1, y0 + 0.2, h + 0.06)), 0.03, 0.03, 0.12, seg=16)
    objet("SET_Flacons", bm, [M["flacon"]], lisse=True)


def accessoires(M):
    """Un porte-serviettes et sa serviette, sur le mur gauche entre la porte
    et la baignoire ; le tapis de bain, devant la baignoire."""
    bm = bmesh.new()
    y0, y1, z = 1.42, 1.9, 1.15
    cylindre(bm, V((0.05, (y0 + y1) / 2, z)), 0.009, 0.009, y1 - y0 + 0.04, rot=orienter(V((0, 1, 0))), seg=10)
    for y in (y0 - 0.02, y1 + 0.02):
        cylindre(bm, V((0.025, y, z)), 0.007, 0.007, 0.05, rot=orienter(V((1, 0, 0))), seg=8)
    objet("SET_Porte_Serviettes", bm, [M["chrome"]], sans_collision=1)
    # La serviette pendue : deux pans de part et d'autre de la barre.
    bm = bmesh.new()
    pans = [(0.035, 0.62), (0.065, 0.72)]
    for (xa, za) in pans:
        boite(bm, V((xa, (y0 + y1) / 2, (za + z) / 2)), (0.014, y1 - y0 - 0.06, z - za))
    _arrondir(bm, 0.005, 2)
    objet("SET_Serviette_Pendue", bm, [M["serviette"]], lisse=True)
    # Deux rayures tissées, en bas de chaque pan (côté pièce).
    bm = bmesh.new()
    for (xa, za) in pans:
        for dz in (0.06, 0.1):
            boite(bm, V((xa + 0.0075, (y0 + y1) / 2, za + dz)), (0.002, y1 - y0 - 0.062, 0.018))
    objet("SET_Serviette_Rayures", bm, [M["rayure"]], sans_collision=1)
    # Le tapis de bain, à plat (pas de collision : pas de marche).
    cube("SET_Tapis_Bain", 0.55, 1.45, BAIN_Y0 - 0.6, BAIN_Y0 - 0.1, 0.0, 0.006, M["tapis"], sans_collision=1)


def faience_murs(M):
    """La faïence à mi-hauteur sur les murs de la pièce, la peinture au-dessus,
    et une frise émaillée au bord. Une simple peau, sans collision : le jeu ne
    change pas. Elle s'arrête au chambranle de la porte ; la niche et l'alcôve
    sont déjà carrelées."""
    L, P = LARGEUR, PROFONDEUR
    a0, a1, _ = ALCOVE
    p0, p1 = PORTE
    h, f, e = FAIENCE_H, 0.04, 0.012          # hauteur, frise, épaisseur
    # (nom, x0, x1, y0, y1, sens de la frise)
    pans = [
        ("Gauche_Avant", 0.0, e, 0.0, p0 - 0.06, "x"),
        ("Gauche_Fond", 0.0, e, p1 + 0.06, BAIN_Y0, "x"),
        ("Fond", BAIN_X1 + 0.1, L, P - e, P, "y"),
        ("Droit_Avant", L - e, L, 0.0, a0 - EP, "x"),
        ("Droit_Fond", L - e, L, a1 + EP, P, "x"),
    ]
    frise = bmesh.new()
    for nom, x0, x1, y0, y1, sens in pans:
        cube(f"SET_Faience_{nom}", x0, x1, y0, y1, 0.0, h, M["faience"], sans_collision=1)
        # La frise dépasse d'1 cm de la faïence, côté pièce.
        if sens == "x":
            xa, xb = (x1, x1 + 0.01) if x0 == 0.0 else (x0 - 0.01, x0)
            boite(frise, V(((xa + xb) / 2, (y0 + y1) / 2, h + f / 2)), (xb - xa, y1 - y0, f))
        else:
            boite(frise, V(((x0 + x1) / 2, y0 - 0.005, h + f / 2)), (x1 - x0, 0.01, f))
    objet("SET_Faience_Frise", frise, [M["frise"]], sans_collision=1)


def mobilier(M):
    faience_murs(M)
    toilettes(M)
    colonne(M)
    accessoires(M)


def lumieres():
    """La lune, presque parallèle, passe par la fenêtre de toit et touche le
    milieu du miroir ; le reflet en est le symétrique par rapport au plan du
    miroir. Un faible renvoi (le sol éclairé, par les murs) fait la pénombre
    ailleurs ; le rideau le coupe : le noir total reste dans la baignoire."""
    xf = ALCOVE[2]
    cible = V((xf, (REFLET[0] + REFLET[1]) / 2, (REFLET[2] + REFLET[3]) / 2))
    source = cible - DIR_LUNE * 3.6
    _lumiere("LUM_Lune", "SPOT", source, DIR_LUNE, (0.72, 0.8, 1.0), 34, 0.1,
             energie=40.0, portee=6.0, attenuation=0.5, brouillard=1.0)
    miroir = V((2 * xf - source.x, source.y, source.z))
    sortie = V((-DIR_LUNE.x, DIR_LUNE.y, DIR_LUNE.z))
    _lumiere("LUM_Reflet_Miroir", "SPOT", miroir, sortie, (0.72, 0.8, 1.0), 60, 0.05,
             energie=40.0, portee=9.0, attenuation=0.5, brouillard=1.0)
    _lumiere("LUM_Renvoi_Piece", "POINT", V((3.0, 1.85, HAUTEUR - 0.2)), None,
             (0.72, 0.8, 1.0), 0, 0, energie=0.12, portee=6.0, attenuation=0.3, brouillard=0.0)


def reperes():
    def empty(nom, p):
        o = bpy.data.objects.new(nom, None)
        o.empty_display_type = "ARROWS"
        o.empty_display_size = 0.2
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)
    a, b = PORTE
    zone = mat("M_Zone_Sortie", (0.2, 0.9, 0.3))
    # Un pas après la porte du palier.
    empty("Entree_Palier", (0.45, (a + b) / 2, 0.0))
    # Dans la baignoire, derrière le rideau : le noir total.
    empty("Dans_Baignoire", (0.9, (BAIN_Y0 + PROFONDEUR) / 2, FOND_BAIN))
    empty("Pied_Marchepied", (MEUBLE_X - 0.65, sum(MARCHEPIED_Y) / 2, 0.0))
    x0, x1, y0, y1, fond = VASQUE
    empty("Bonde", ((x0 + x1) / 2, (y0 + y1) / 2, fond))
    # La bonde : vers les canalisations, qui descendent à l'évier de la cuisine.
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, fond))
                          @ Matrix.Diagonal(((x1 - x0) * 0.8, (y1 - y0) * 0.8, 1, 1)))
    objet("ZONE_Sortie_Bonde", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/descente.tscn", entree="Entree_Bonde", flaque_seulement=1)
    # Sous la porte du palier : retour au palier (flaque seulement).
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5,
                          matrix=Matrix.Translation((-0.3, (a + b) / 2, 0.0))
                          @ Matrix.Diagonal((0.4, (b - a) * 0.9, 1, 1)))
    objet("ZONE_Sortie_Palier", bm, [zone], collection="ZONE",
          scene_suivante="res://scenes/levels/hall.tscn", entree="Entree_Bain", flaque_seulement=1)


def construire():
    nouveau_fichier()
    M = materiaux()
    gros_oeuvre(M)
    fenetre_toit(M)
    porte_palier(M)
    baignoire(M)
    alcove(M)
    mobilier(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[salle_de_bain] enregistré :", SORTIE, len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
