"""Construit la salle de bain refaite (refonte du 23/12, docs/refonte_maison.md)
dans Shadow_Bain_Refonte.blend. Ensuite : export_piece.py.

    blender -b --factory-startup --python tools/blender/bain_refonte.py

On garde de l'ancienne (salle_de_bain.py) ce qui marche : la lune renvoyée par
le miroir en travers de l'alcôve, la baignoire noire derrière son rideau, les
marches jusqu'à la bonde. Ce qui change : elle est à sa vraie place, à l'étage,
derrière la porte du palier (qui est dans hall_refonte.py) ; la porte est donc
au fond à gauche, près de la façade, et la baignoire passe au milieu, son
rideau à moitié ouvert. Tout vient de la douche, qu'on voit en entrant : elle
goutte, elle fume, et la fuite qu'on a remontée depuis le hall sort de dessous.

Repère : celui de salle_de_bain.py. Dans la carte (tools/plans/carte_maison.py) :
x_carte = x + 6,53 ; y_carte = y + 2,8 ; z_carte = z + 2,8.

    façade
    ┌───────┬───robinet────────┬───────────┐
    PORTE   │  DOUCHE  ▓ noir ▓│   COLONNE │
    (palier)│          ▒rideau▒│           ├──────────┐
    │  ~~┐   marche  ~            ▓ reflet ▓  ALCÔVE  │ miroir
    │ serv.~~~~~~~~~~~            ▓        ▓          │ lavabo
    │                             ▓        ▓──────────┘
    │ linge                             WC │
    └──────────────────────────────────────┘
      côté caméra (mur fantôme)

La lune d'ici ne vient pas du même côté que celle du hall : le miroir ne peut
renvoyer que ce qui entre par le toit. On ne voit jamais les deux ensemble.

Ce qu'on y joue : scripts/prototypes/bain_refonte.gd.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def _repo():
    ici = globals().get("__file__") or ""
    return os.environ.get("SHADOW_REPO") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(ici))))


REPO = _repo()


def _lib(nom):
    d = {"__name__": "lib", "__file__": os.path.join(REPO, "tools", "blender", nom)}
    exec(open(d["__file__"], encoding="utf-8").read(), d)
    return d


B = _lib("salle_de_bain.py")
boite, cylindre, ellipsoide, tore, orienter = B["boite"], B["cylindre"], B["ellipsoide"], B["tore"], B["orienter"]
objet, cube, mur_perce, mat, _lumiere = B["objet"], B["cube"], B["mur_perce"], B["mat"], B["_lumiere"]
SORTIE = os.path.join(os.path.dirname(B["SORTIE"]), "Shadow_Bain_Refonte.blend")

L, P, H, EP = B["LARGEUR"], B["PROFONDEUR"], B["HAUTEUR"], B["EP"]
EPM = 0.03                                  # le parement, contre le mur du hall
PORTE = (2.25, 3.05)                        # y : hall.py, PORTE_BAIN
# La baignoire, décalée : le coin du fond à gauche est celui de la porte.
DX = 1.25
BX0, BX1, BY0 = DX, DX + B["BAIN_X1"], B["BAIN_Y0"]
RENVOI = V((1.4, 1.4, H - 0.2))         # il éclaire aussi le coin de la porte
RIDEAU_X = 2.02                             # il ne ferme que la moitié droite
PETIT = V((1.97, BY0 - 0.04, 0.8))          # le miroir de rasage, au-dessus du raccord
DOUCHE = V((1.62, P, 0.82))                 # le robinet, sur le mur du fond


def foncer(m, part):
    """La même texture, un ton plus bas (« baseColorFactor » du glTF)."""
    arbre = m.node_tree
    b = next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED")
    couleur = b.inputs["Base Color"].links[0].from_socket
    x = arbre.nodes.new("ShaderNodeMix")
    x.data_type, x.blend_type = "RGBA", "MULTIPLY"
    x.inputs["Factor"].default_value = 1.0
    arbre.links.new(couleur, x.inputs[6])
    x.inputs[7].default_value = (part, part, part * 1.03, 1.0)
    arbre.links.new(x.outputs[2], b.inputs["Base Color"])


def materiaux():
    M = B["materiaux"]()
    # Sous la lune, le carrelage et la faïence brûlaient l'image.
    foncer(M["sol"], 0.48)
    foncer(M["faience"], 0.68)
    M["eau"] = mat("M_Eau", (0.1, 0.13, 0.16), 0.08)
    M["rouge"] = mat("M_Email_Rouge", (0.62, 0.03, 0.02), 0.2)
    M["bleu"] = mat("M_Email_Bleu", (0.03, 0.12, 0.5), 0.2)
    M["linge"] = mat("M_Linge", (0.62, 0.6, 0.55), 0.95)
    M["cuivre"] = mat("M_Cuivre_Bain", (0.62, 0.32, 0.18), 0.42, 0.6)
    M["fonte"] = mat("M_Radiateur", (0.6, 0.6, 0.57), 0.45)
    return M


def gros_oeuvre(M):
    """Celui de l'ancienne pièce, sauf le mur de gauche : un parement percé de
    la porte, contre le mur du hall."""
    B["gros_oeuvre"](M)
    for nom in ("SET_Mur_Gauche", "SET_Sol", "SET_Mur_Fond", "SET_Plafond", "SET_Rampant", "SET_Mur_Camera_Fantome"):
        bpy.data.objects.remove(bpy.data.objects[nom])
    a, b = PORTE
    cube("SET_Sol", -EPM, L + EP, -EP, P, -0.05, 0.0, M["sol"])
    # Le seuil, dans l'épaisseur du mur du hall.
    cube("SET_Seuil", -EPM - 0.1, -EPM, a, b, -0.05, 0.0, M["M_Plinthe"])
    mur_perce("SET_Mur_Gauche", ("x", -EPM, 0.0), -EP, P, -0.05, H, [(a, b, -0.05, 2.02)], M["mur"])
    cube("SET_Mur_Fond", -EPM, L + EP, P, P + EP, -0.05, H, M["mur"])
    cube("SET_Plafond", -EPM, B["RAMPANT"], -EP, P + EP, H, H + 0.08, M["mur"])
    cube("SET_Mur_Camera_Fantome", -EPM, B["ALCOVE"][2] + EP, -EP, 0.0, -0.05, H, M["mur"], fantome=1)
    bm = bmesh.new()
    v0, v1, w0, w1 = B["VELUX"]
    a0, a1, xf = B["ALCOVE"]
    for (x0, x1, y0, y1) in [(B["RAMPANT"], v0, -EP, P + EP), (v0, L + EP, -EP, w0), (v0, L + EP, w1, P + EP),
                             (L + EP, v1, a0 - EP, w0), (L + EP, v1, w1, a1 + EP),
                             (v1, xf + EP, a0 - EP, a1 + EP)]:
        B["_plaque_toit"](bm, x0, x1, y0, y1)
    objet("SET_Rampant", bm, [M["mur"]])


def chambranle(M):
    """L'encadrement de la porte, de ce côté ; le battant est dans le mur du hall."""
    a, b = PORTE
    bm = bmesh.new()
    for (ya, yb, za, zb) in [(a - 0.06, a, 0.0, 2.08), (b, b + 0.06, 0.0, 2.08), (a, b, 2.02, 2.08)]:
        boite(bm, V((0.008, (ya + yb) / 2, (za + zb) / 2)), (0.03, yb - ya, zb - za))
    objet("SET_Chambranle_Bain", bm, [M["M_Plinthe"]], sans_collision=1)


def baignoire(M):
    """La baignoire de l'ancienne pièce, décalée ; un muret de plus la ferme à
    gauche. Son rideau n'est tiré qu'à droite, où il fait le noir total : de
    toute la pièce, on voit la douche et son robinet, sur le mur du fond."""
    avant = set(bpy.data.objects)
    B["baignoire"](M)
    for nom in ("OBJ_Rideau", "OBJ_Mitigeur", "OBJ_Douche"):
        bpy.data.objects.remove(bpy.data.objects[nom])
    for o in set(bpy.data.objects) - avant:
        o.location.x += DX
    cube("SET_Muret_Gauche", BX0 - 0.1, BX0, BY0 - 0.02, P, -0.05, 2.05, M["faience"])
    cube("SET_Muret_Tablette", BX0 - 0.115, BX0, BY0 - 0.035, P, 2.05, 2.07, M["bois"], sans_collision=1)
    cube("SET_Muret_Tablette_D", BX1, BX1 + 0.115, BY0 - 0.035, P, 2.05, 2.07, M["bois"], sans_collision=1)
    rideau(M)
    douche(M)
    tuyau_douche(M)
    petit_miroir(M)


def rideau(M):
    """Des plis serrés, du bord droit au milieu. Tissu : on le traverse."""
    yr, za, zb = BY0 + 0.03, B["REBORD"] + 0.07, 1.98
    n, x1 = 60, BX1 - 0.02
    bm = bmesh.new()
    rangs = []
    for i in range(n + 1):
        t = i / n
        x = RIDEAU_X + (x1 - RIDEAU_X) * t
        a = 0.03 * math.sin(i * math.pi / 2.5) * (1.25 - 0.5 * t)
        rangs.append([bm.verts.new((x + 0.012 * math.sin(i * 1.3) * (zb - z) / zb, yr + a * (1.15 if z == za else 0.8) + dy, z))
                      for dy in (0.0, 0.006) for z in (za, zb)])
    for r, s in zip(rangs, rangs[1:]):
        for q in ((r[0], s[0], s[1], r[1]), (r[3], s[3], s[2], r[2]), (r[1], s[1], s[3], r[3]), (r[2], s[2], s[0], r[0])):
            bm.faces.new(q)
    for r in (rangs[0], rangs[-1]):
        bm.faces.new((r[0], r[1], r[3], r[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    objet("OBJ_Rideau", bm, [M["rideau"]], collection="OBJ", traversable=1)
    bm = bmesh.new()                                    # les anneaux
    for i in range(9):
        tore(bm, V((RIDEAU_X + 0.03 + (x1 - RIDEAU_X - 0.06) * i / 8, yr, 1.995)), 0.02, 0.003, V((1, 0, 0)))
    objet("SET_Rideau_Anneaux", bm, [M["chrome"]], sans_collision=1)


def croisillon(bm, c, r):
    """Une poignée de robinet à l'ancienne : quatre branches et un bouton."""
    for a in range(4):
        d = V((math.cos(a * math.pi / 2 + 0.4), 0, math.sin(a * math.pi / 2 + 0.4)))
        cylindre(bm, c + d * r * 0.5, 0.008, 0.007, r, rot=orienter(d), seg=8)
        ellipsoide(bm, c + d * r, (0.013, 0.013, 0.013), seg=10, anneaux=6)
    ellipsoide(bm, c, (0.024, 0.018, 0.024), seg=14, anneaux=8)


def douche(M):
    """Le robinet : le rouge à gauche, à portée de l'ombre debout, le bleu à
    droite ; la colonne et la pomme, au-dessus."""
    c = DOUCHE
    bm = bmesh.new()
    x = V((1, 0, 0))
    cylindre(bm, c + V((0.09, -0.07, 0)), 0.018, 0.018, 0.24, rot=orienter(x), seg=14)
    for dx in (0.0, 0.18):
        cylindre(bm, c + V((dx, -0.05, 0)), 0.014, 0.014, 0.1, rot=orienter(V((0, 1, 0))), seg=12)
        cylindre(bm, c + V((dx, -0.01, 0)), 0.032, 0.03, 0.015, rot=orienter(V((0, 1, 0))), seg=18)
    cylindre(bm, c + V((0.09, -0.1, -0.03)), 0.013, 0.013, 0.08, rot=orienter(V((0, -0.6, -0.5))), seg=10)
    haut = 1.92
    cylindre(bm, V((c.x + 0.09, c.y - 0.07, (c.z + haut) / 2)), 0.01, 0.01, haut - c.z, seg=10)
    cylindre(bm, V((c.x + 0.09, c.y - 0.16, haut)), 0.01, 0.01, 0.18, rot=orienter(V((0, 1, 0))), seg=10)
    ellipsoide(bm, V((c.x + 0.09, c.y - 0.07, haut)), (0.012, 0.012, 0.012), seg=10, anneaux=6)
    cylindre(bm, V((c.x + 0.09, c.y - 0.25, haut - 0.03)), 0.075, 0.018, 0.06, seg=22)
    objet("OBJ_Douche", bm, [M["chrome"]], collection="OBJ", lisse=True, sans_collision=1)
    for nom, dx, m in (("OBJ_Mitigeur", 0.0, "rouge"), ("SET_Robinet_Froid", 0.18, "bleu")):
        bm = bmesh.new()
        croisillon(bm, V((0, 0, 0)), 0.055)
        o = objet(nom, bm, [M[m]], collection="OBJ" if m == "rouge" else "SET", lisse=True, sans_collision=1)
        o.location = c + V((dx, -0.115, 0))             # l'origine sur l'axe : il tourne


def tuyau_douche(M):
    """L'arrivée d'eau, au pied de la baignoire : elle sort du muret de droite et
    entre dans le tablier. Son raccord, au milieu, lâche au coup de tonnerre
    (bain_refonte.gd, RACCORD) : c'est de là que part la fuite."""
    y, z, xr = BY0 - 0.04, 0.09, 1.92
    x = orienter(V((1, 0, 0)))
    bm = bmesh.new()
    cylindre(bm, V(((xr + BX1 + 0.02) / 2, y, z)), 0.016, 0.016, BX1 + 0.02 - xr, rot=x, seg=14)
    cylindre(bm, V((xr - 0.06, y, z)), 0.016, 0.016, 0.12, rot=x, seg=14)
    ellipsoide(bm, V((xr - 0.12, y, z)), (0.019, 0.019, 0.019), seg=12, anneaux=8)
    cylindre(bm, V((xr - 0.12, y + 0.025, z)), 0.016, 0.016, 0.05, rot=orienter(V((0, 1, 0))), seg=14)
    for cx in (2.3, 2.75):                              # les colliers
        cylindre(bm, V((cx, y, z)), 0.021, 0.021, 0.018, rot=x, seg=14)
        cylindre(bm, V((cx, y + 0.02, z)), 0.007, 0.007, 0.04, rot=orienter(V((0, 1, 0))), seg=8)
    for dx in (-0.024, 0.024):                          # les deux écrous du raccord
        cylindre(bm, V((xr + dx, y, z)), 0.029, 0.029, 0.026, rot=x, seg=6)
    objet("SET_Tuyau_Douche", bm, [M["cuivre"]], sans_collision=1)


def petit_miroir(M):
    """Un miroir de rasage, sur son pied, au bord de la baignoire. Un œil-de-bœuf
    du plafond l'éclaire : il renvoie un rond de lune sur le sol. Le raccord fume
    juste dessous et le voile par moments (bain_refonte.gd) : ce que fera la
    douche au grand miroir, en petit. Son dos arrête la lune."""
    c, r, axe = PETIT, 0.13, V((0, 1, 0))
    o = orienter(axe)
    bm = bmesh.new()
    cylindre(bm, V((0, 0, 0)), r, r, 0.004, rot=o, seg=36)
    m = objet("OBJ_Petit_Miroir", bm, [M["miroir"]], collection="OBJ", sans_collision=1, sans_ombre=1)
    m.location = c
    bm = bmesh.new()
    cylindre(bm, c + axe * 0.014, r + 0.012, r + 0.012, 0.018, rot=o, seg=36)
    objet("SET_Petit_Miroir_Dos", bm, [M["chrome"]])
    bm = bmesh.new()
    tore(bm, c, r + 0.004, 0.009, axe)
    z = B["REBORD"]
    cylindre(bm, V((c.x, c.y + 0.03, (z + c.z - r) / 2)), 0.008, 0.008, c.z - r - z, seg=10)
    cylindre(bm, V((c.x, c.y + 0.045, z + 0.008)), 0.055, 0.05, 0.016, seg=24)
    objet("SET_Petit_Miroir_Pied", bm, [M["chrome"]], sans_collision=1, lisse=True)
    # L'œil-de-bœuf : la lune descend à 45 degrés, comme par la fenêtre de toit.
    ciel = V((c.x, c.y - (H - c.z), H))
    bm = bmesh.new()
    cylindre(bm, ciel - V((0, 0, 0.004)), 0.16, 0.16, 0.006, seg=36)
    objet("SET_Oeil_De_Boeuf", bm, [mat("M_Vitre_Lune", (0.72, 0.8, 1.0), 0.4)], sans_collision=1, sans_ombre=1)
    bm = bmesh.new()
    tore(bm, ciel - V((0, 0, 0.008)), 0.175, 0.02, V((0, 0, 1)))
    objet("SET_Oeil_De_Boeuf_Cadre", bm, [M["bois"]], sans_collision=1, sans_ombre=1)


def fuite(M):
    """Elle sort de dessous la baignoire et suit les joints du carrelage, tous
    les 10 cm, jusqu'à la porte. Au seuil, elle rejoint celle du hall."""
    f = _lib("fuite.py")["Fuite"]("SET_Fuite_Bain", objet)
    f.nappe((-0.1, 2.2, 1.6, BY0 + 0.002), 0.0,
            [(1.9, BY0, 0.03), (1.9, 1.9, 0.011), (1.2, 1.9, 0.01), (1.2, 1.8, 0.01), (0.8, 1.8, 0.01), (0.8, 2.0, 0.01), (0.6, 2.0, 0.01),
             (0.6, 2.4, 0.01), (0.3, 2.4, 0.01), (0.3, 2.5, 0.011), (-0.11, 2.5, 0.014)],
            [(1.92, BY0 - 0.03, 0.1), (1.84, BY0 - 0.1, 0.05), (1.86, 1.92, 0.05), (1.45, 1.9, 0.03), (1.0, 1.81, 0.05), (0.62, 2.03, 0.045),
             (0.58, 2.3, 0.03), (0.28, 2.46, 0.05), (0.02, 2.5, 0.045)])
    f.finir(M["eau"])


def faience_murs(M):
    """Comme dans l'ancienne pièce : une peau à mi-hauteur, une frise au bord."""
    a0, a1, _ = B["ALCOVE"]
    p0, p1 = PORTE
    h, f, e = B["FAIENCE_H"], 0.04, 0.012
    pans = [("Gauche", 0.0, e, 0.0, p0 - 0.06, "x"), ("Gauche_Bout", 0.0, e, p1 + 0.06, P, "x"),
            ("Fond_Porte", 0.0, BX0 - 0.1, P - e, P, "y"), ("Fond", BX1 + 0.1, L, P - e, P, "y"),
            ("Droit_Avant", L - e, L, 0.0, a0 - EP, "x"), ("Droit_Fond", L - e, L, a1 + EP, P, "x")]
    frise = bmesh.new()
    for nom, x0, x1, y0, y1, sens in pans:
        cube(f"SET_Faience_{nom}", x0, x1, y0, y1, 0.0, h, M["faience"], sans_collision=1)
        if sens == "x":
            xa, xb = (x1, x1 + 0.01) if x0 == 0.0 else (x0 - 0.01, x0)
            boite(frise, V(((xa + xb) / 2, (y0 + y1) / 2, h + f / 2)), (xb - xa, y1 - y0, f))
        else:
            boite(frise, V(((x0 + x1) / 2, y0 - 0.005, h + f / 2)), (x1 - x0, 0.01, f))
    objet("SET_Faience_Frise", frise, [M["frise"]], sans_collision=1)


def radiateur(M):
    """Un radiateur de fonte, sur le mur de gauche, sous la serviette."""
    bm = bmesh.new()
    y0, n, pas = 0.95, 8, 0.075
    for i in range(n):
        y = y0 + pas * i
        for x in (0.07, 0.13):
            cylindre(bm, V((x, y, 0.36)), 0.02, 0.02, 0.44, seg=10)
        for z in (0.14, 0.58):
            ellipsoide(bm, V((0.1, y, z)), (0.055, 0.034, 0.04), seg=12, anneaux=8)
    for y in (y0, y0 + pas * (n - 1)):
        cylindre(bm, V((0.1, y, 0.06)), 0.018, 0.022, 0.12, seg=10)
    cylindre(bm, V((0.1, y0 - 0.07, 0.14)), 0.012, 0.012, 0.12, rot=orienter(V((0, 1, 0))), seg=10)
    cylindre(bm, V((0.1, y0 - 0.12, 0.07)), 0.012, 0.012, 0.14, seg=10)
    objet("SET_Radiateur", bm, [M["fonte"]], lisse=True)


def panier_linge(M):
    """Le panier à linge, dans le coin de gauche côté caméra ; un drap dépasse."""
    c = V((0.25, 0.25, 0))
    bm = bmesh.new()
    n, haut = 22, 0.5
    for k in range(10):                                 # des tours d'osier
        z = haut * (k + 0.5) / 10
        r = 0.17 + 0.035 * z / haut + (0.006 if k % 2 else 0.0)
        cylindre(bm, c + V((0, 0, z)), r, r + 0.003, haut / 10, seg=n)
    objet("SET_Panier_Linge", bm, [M["osier"]], lisse=True)
    bm = bmesh.new()
    tore(bm, c + V((0, 0, haut)), 0.205, 0.014, V((0, 0, 1)))
    objet("SET_Panier_Linge_Bord", bm, [M["osier"]], lisse=True, sans_collision=1)
    bm = bmesh.new()
    for dx, dy, dz, rx, ry, rz in ((0.0, 0.0, 0.0, 0.17, 0.16, 0.08), (0.06, -0.05, 0.05, 0.1, 0.09, 0.06), (-0.07, 0.05, 0.03, 0.09, 0.1, 0.07)):
        ellipsoide(bm, c + V((dx, dy, haut + dz)), (rx, ry, rz), seg=18, anneaux=10)
    boite(bm, c + V((0.21, -0.03, haut - 0.1)), (0.012, 0.13, 0.26))
    objet("SET_Linge", bm, [M["linge"]], lisse=True, sans_collision=1)


def accessoires(M):
    B["accessoires"](M)
    bpy.data.objects["SET_Tapis_Bain"].location.x += DX - 0.05
    for nom in ("SET_Porte_Serviettes", "SET_Serviette_Pendue", "SET_Serviette_Rayures"):
        bpy.data.objects[nom].location.y -= 0.45        # au-dessus du radiateur
        bpy.data.objects[nom].location.z += 0.12
    radiateur(M)
    panier_linge(M)


def lumieres():
    """Celles de l'ancienne pièce ; le renvoi est déplacé, pour que le noir
    total ne soit que derrière le rideau."""
    B["lumieres"]()
    bpy.data.objects["LUM_Lune"].name = "LUM_Lune_Toit"
    bpy.data.objects["LUM_Renvoi_Piece"].location = RENVOI
    descend = V((0.0, 1.0, -1.0)).normalized()
    haut = PETIT - descend * ((H - PETIT.z - 0.05) / -descend.z)
    _lumiere("LUM_Lune_Oeil", "SPOT", haut, descend, (0.72, 0.8, 1.0), 6, 0.1,
             energie=30.0, portee=2.6, attenuation=0.5, brouillard=1.0)
    _lumiere("LUM_Reflet_Petit", "SPOT", PETIT - V((0.0, 0.02, 0.0)), V((0.0, -1.0, -1.0)), (0.72, 0.8, 1.0), 30, 0.1,
             energie=1.3, portee=3.0, attenuation=0.5, brouillard=1.0)


def reperes():
    x0, x1, y0, y1, fond = B["VASQUE"]
    for nom, p in (("Entree_Bain_Dedans", (0.45, sum(PORTE) / 2, 0.0)),
                   ("Dans_Baignoire", (BX1 - 0.3, (BY0 + P) / 2, B["FOND_BAIN"])),
                   ("Bonde", ((x0 + x1) / 2, (y0 + y1) / 2, fond))):
        o = bpy.data.objects.new(nom, None)
        o.location = p
        bpy.data.collections["MARK"].objects.link(o)


def construire():
    B["nouveau_fichier"]()
    M = materiaux()
    gros_oeuvre(M)
    B["fenetre_toit"](M)
    chambranle(M)
    baignoire(M)
    B["alcove"](M)
    faience_murs(M)
    B["toilettes"](M)
    B["colonne"](M)
    accessoires(M)
    fuite(M)
    lumieres()
    reperes()
    bpy.ops.wm.save_as_mainfile(filepath=SORTIE)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    print("[bain_refonte] enregistré :", len(bpy.data.objects), "objets")


if __name__ == "__main__":
    construire()
