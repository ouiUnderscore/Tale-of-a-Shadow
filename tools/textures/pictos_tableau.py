"""Fabrique l'étiquette du tableau électrique de la cave : trois pictogrammes
dessinés à la main, au feutre, sur une bande de papier jaunie.

  cuisine : une casserole et une petite lampe
  salon   : un canapé
  cave    : un escalier

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/pictos_tableau.py

Avec l'option --circuits : l'étiquette de la maison refaite (refonte du 23/12),
pictos_circuits_diff_1k.jpg : la porte d'entrée et sa lanterne,
l'ampoule de la cave, la télé.

Écrit blender/textures/pictos_tableau_diff_1k.jpg (1024 × 256). Dans cave.py,
l'étiquette est collée au-dessus des trois emplacements ; ses UV couvrent
toute l'image (un tiers par emplacement).
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 1024, 256
GRAINE = 7
ENCRE = (28, 26, 30)

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(os.path.dirname(os.path.dirname(ICI)), "blender", "textures",
                      "pictos_tableau_diff_1k.jpg")

rng = np.random.default_rng(GRAINE)


def tremble(points, pas=6.0, force=1.6):
    """Redécoupe un tracé en petits pas et le fait trembler (main levée)."""
    sortie = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / pas))
        for i in range(n):
            t = i / n
            sortie.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
    sortie.append(points[-1])
    bruit = np.cumsum(rng.normal(0.0, force * 0.35, (len(sortie), 2)), axis=0)
    bruit -= np.linspace(bruit[0], bruit[-1], len(sortie))   # les bouts restent en place
    return [(x + bx, y + by) for (x, y), (bx, by) in zip(sortie, bruit)]


def trait(d, points, epaisseur=7):
    d.line(tremble(points), fill=ENCRE, width=epaisseur, joint="curve")


def arc(cx, cy, rx, ry, a0, a1, n=24):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def papier():
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    fond = np.array([0.86, 0.81, 0.68]) * (1.0 - 0.10 * (y[..., None] - 0.5) ** 2)
    fond = fond + rng.normal(0.0, 0.018, (H, L, 1))
    # Jauni sur les bords, une tache de doigt.
    bord = np.minimum(np.minimum(x, 1 - x) * 4, np.minimum(y, 1 - y) * 2)
    fond *= (0.86 + 0.14 * np.clip(bord, 0, 1))[..., None]
    tache = np.exp(-(((x - 0.71) / 0.05) ** 2 + ((y - 0.75) / 0.18) ** 2))
    fond *= (1.0 - 0.12 * tache)[..., None]
    return Image.fromarray((np.clip(fond, 0, 1) * 255).astype(np.uint8))


def casserole_lampe(d, ox):
    # La casserole : la cuve, le bord, le long manche.
    trait(d, [(ox + 70, 120), (ox + 78, 196), (ox + 178, 196), (ox + 186, 120)])
    trait(d, [(ox + 62, 120), (ox + 194, 120)])
    trait(d, [(ox + 194, 132), (ox + 290, 112)])
    # La petite lampe, au-dessus : l'ampoule, le culot, trois rayons.
    d.line(tremble(arc(ox + 250, 52, 22, 22, 140, 400)), fill=ENCRE, width=6, joint="curve")
    trait(d, [(ox + 240, 74), (ox + 240, 88), (ox + 260, 88), (ox + 260, 74)], 6)
    for a in (200, 270, 340):
        r0, r1 = 32, 46
        trait(d, [(ox + 250 + r0 * math.cos(math.radians(a)), 52 + r0 * math.sin(math.radians(a))),
                  (ox + 250 + r1 * math.cos(math.radians(a)), 52 + r1 * math.sin(math.radians(a)))], 5)


def canape(d, ox):
    trait(d, [(ox + 70, 200), (ox + 70, 120), (ox + 100, 110), (ox + 100, 160)])      # accoudoir gauche
    trait(d, [(ox + 270, 200), (ox + 270, 120), (ox + 240, 110), (ox + 240, 160)])    # accoudoir droit
    trait(d, [(ox + 100, 112), (ox + 112, 70), (ox + 228, 70), (ox + 240, 112)])      # dossier
    trait(d, [(ox + 100, 160), (ox + 240, 160)])                                       # assise
    trait(d, [(ox + 170, 160), (ox + 170, 128)], 5)                                    # deux coussins
    trait(d, [(ox + 70, 200), (ox + 270, 200)])
    trait(d, [(ox + 84, 200), (ox + 84, 216)], 6)
    trait(d, [(ox + 256, 200), (ox + 256, 216)], 6)


def escalier(d, ox):
    pts = [(ox + 60, 70)]
    x, y = ox + 60, 70
    for _ in range(4):
        x += 50
        pts.append((x, y))
        y += 34
        pts.append((x, y))
    pts.append((ox + 290, y))
    trait(d, pts)
    # Une flèche qui descend.
    trait(d, [(ox + 90, 140), (ox + 150, 200)], 6)
    trait(d, [(ox + 122, 202), (ox + 152, 202), (ox + 152, 172)], 6)


def entree(d, ox):
    # La porte, sa vitre à petits bois, et dehors la lanterne qui brille.
    trait(d, [(ox + 70, 214), (ox + 70, 50), (ox + 160, 50), (ox + 160, 214)])
    trait(d, [(ox + 50, 214), (ox + 290, 214)])
    trait(d, [(ox + 88, 70), (ox + 142, 70), (ox + 142, 122), (ox + 88, 122), (ox + 88, 70)], 5)
    trait(d, [(ox + 115, 70), (ox + 115, 122)], 4)
    trait(d, [(ox + 88, 96), (ox + 142, 96)], 4)
    trait(d, [(ox + 143, 150), (ox + 147, 154)], 8)
    trait(d, [(ox + 160, 62), (ox + 236, 62), (ox + 236, 84)], 5)
    trait(d, [(ox + 216, 98), (ox + 236, 84), (ox + 256, 98)], 6)
    trait(d, [(ox + 218, 98), (ox + 224, 138), (ox + 248, 138), (ox + 254, 98)], 6)
    for a in (35, 90, 145):
        c, t = math.cos(math.radians(a)), math.sin(math.radians(a))
        trait(d, [(ox + 236 + 30 * c, 132 + 24 * t), (ox + 236 + 54 * c, 132 + 48 * t)], 5)


def tele(d, ox):
    trait(d, [(ox + 66, 84), (ox + 274, 84), (ox + 274, 196), (ox + 66, 196), (ox + 66, 84)])
    trait(d, [(ox + 84, 100), (ox + 220, 100), (ox + 220, 180), (ox + 84, 180), (ox + 84, 100)], 5)
    trait(d, [(ox + 122, 40), (ox + 166, 84), (ox + 214, 36)], 6)
    for y in (116, 140):
        d.line(tremble(arc(ox + 247, y, 8, 8, 0, 370)), fill=ENCRE, width=5, joint="curve")
    trait(d, [(ox + 92, 196), (ox + 86, 216)], 6)
    trait(d, [(ox + 248, 196), (ox + 254, 216)], 6)
    for y in (122, 142, 162):                               # la neige
        trait(d, [(ox + 98 + (y % 3) * 6, y), (ox + 200 - (y % 5) * 7, y)], 3)


def ampoule_cave(d, ox):
    # L'ampoule nue au bout de son fil, au-dessus des marches.
    trait(d, [(ox + 196, 18), (ox + 196, 50)], 5)
    trait(d, [(ox + 186, 50), (ox + 206, 50), (ox + 206, 66), (ox + 186, 66), (ox + 186, 50)], 5)
    d.line(tremble(arc(ox + 196, 92, 27, 27, -70, 250)), fill=ENCRE, width=6, joint="curve")
    for a in (0, 45, 90, 135, 180):
        c, t = math.cos(math.radians(a)), math.sin(math.radians(a))
        trait(d, [(ox + 196 + 38 * c, 92 + 38 * t), (ox + 196 + 54 * c, 92 + 54 * t)], 5)
    x, y, pts = ox + 56, 112, [(ox + 30, 112)]
    for _ in range(3):
        pts += [(x, y), (x, y + 34)]
        x, y = x + 44, y + 34
    trait(d, pts + [(ox + 296, y)])


def main():
    refonte = "--circuits" in sys.argv
    dessins = (entree, ampoule_cave, tele) if refonte else (casserole_lampe, canape, escalier)
    sortie = SORTIE.replace("pictos_tableau", "pictos_circuits") if refonte else SORTIE
    img = papier()
    d = ImageDraw.Draw(img)
    tiers = L / 3
    for i, dessin in enumerate(dessins):
        dessin(d, i * tiers - 2)
        if i:
            # Un trait de séparation, à la règle, un peu de travers.
            x = i * tiers + rng.normal(0, 2)
            d.line([(x, 18), (x + 3, H - 18)], fill=(70, 64, 58), width=3)
    img = img.filter(ImageFilter.GaussianBlur(0.7))
    os.makedirs(os.path.dirname(sortie), exist_ok=True)
    img.save(sortie, quality=92)
    print("écrit", sortie)


if __name__ == "__main__":
    main()
