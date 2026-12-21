"""Fabrique ce qu'on voit par la fenêtre de la cuisine : la nuit d'orage,
la lueur de la lampe du perron (hors champ, à droite), la pluie qu'elle
éclaire, des gouttes sur la vitre.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/vue_perron.py

Écrit blender/textures/vue_perron_diff_1k.jpg. Dans cuisine.py, l'image
est émissive sur la vitre (elle n'éclaire rien : une émission n'est pas
une lumière dans Godot) ; ses UV couvrent toute la fenêtre.

Écrit aussi la même nuit, perron éteint (le fusible n'est plus sur la
cuisine) : assets/levels/cuisine/cuisine_vue_nuit_diff_1k.jpg (même pluie,
mêmes gouttes).

Et le décor seul, sans pluie ni gouttes, perron allumé et éteint
(assets/levels/cuisine/cuisine_vue_fond*_diff_1k.jpg) : en jeu, le shader
shaders/vue_fenetre.gdshader le pose loin derrière la vitre (il bouge avec
la caméra) et y anime la pluie, les gouttes et les éclairs.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 1024, 976          # proportions de la fenêtre (1,00 × 0,95 m)
GRAINE = 11
LAMPE = (1.12, 0.30)      # centre de la lueur (hors champ à droite), en fractions
CHAUD = np.array([1.0, 0.68, 0.36])

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "vue_perron_diff_1k.jpg")
SORTIE_ETEINT = os.path.join(REPO, "assets", "levels", "cuisine", "cuisine_vue_nuit_diff_1k.jpg")
FOND = os.path.join(REPO, "assets", "levels", "cuisine", "cuisine_vue_fond_diff_1k.jpg")
FOND_ETEINT = os.path.join(REPO, "assets", "levels", "cuisine", "cuisine_vue_fond_nuit_diff_1k.jpg")


def main(allumee=True, sortie=SORTIE, pluie_peinte=True):
    rng = np.random.default_rng(GRAINE)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    # La nuit : ciel d'orage un peu moins noir en haut, jardin noir en bas.
    ciel = np.array([0.006, 0.008, 0.014]) * (1.3 - 0.8 * y[..., None])
    img = ciel.copy()
    # La lueur du perron, chaude, qui tombe vite.
    d = np.hypot((x - LAMPE[0]) * 1.1, y - LAMPE[1])
    lueur = np.exp(-(d / 0.36) ** 2) * (1.0 if allumee else 0.0)
    img += CHAUD * 0.55 * lueur[..., None]
    # L'auvent du perron : une ombre franche en haut à droite.
    auvent = (y < 0.02 + 0.45 * (x - 0.6)) & (x > 0.6)
    img[auvent] *= 0.25
    # Un poteau du perron, à contre-jour.
    poteau = (np.abs(x - 0.86) < 0.018) & (y > 0.2)
    img[poteau] *= 0.2

    if not pluie_peinte:
        img = np.clip(img, 0, 1) ** (1 / 2.2)
        Image.fromarray((img * 255).astype(np.uint8)).save(sortie, quality=92)
        print(sortie)
        return
    # La pluie : des traits fins, inclinés, éclairés près de la lampe.
    pluie = Image.new("L", (L, H), 0)
    dr = ImageDraw.Draw(pluie)
    for _ in range(900):
        px, py = rng.uniform(0, L), rng.uniform(-60, H)
        lg = rng.uniform(25, 70)
        dr.line([(px, py), (px - lg * 0.18, py + lg)], fill=int(rng.uniform(60, 160)), width=1)
    pluie = np.asarray(pluie.filter(ImageFilter.GaussianBlur(0.6)), dtype=np.float64) / 255
    img += (CHAUD * 0.7 + 0.15) * (pluie * (0.02 + 0.9 * lueur))[..., None]

    # Les gouttes sur la vitre : un reflet chaud côté lampe, un cœur sombre.
    gouttes = Image.new("L", (L, H), 0)
    coeurs = Image.new("L", (L, H), 0)
    dg, dc = ImageDraw.Draw(gouttes), ImageDraw.Draw(coeurs)
    for _ in range(260):
        gx, gy = rng.uniform(0, L), rng.uniform(0, H)
        r = rng.uniform(2, 7)
        dc.ellipse([gx - r, gy - r, gx + r, gy + r], fill=110)
        dg.ellipse([gx + r * 0.2, gy - r * 0.6, gx + r * 0.7, gy - r * 0.1], fill=255)
    for _ in range(14):        # quelques coulures
        gx, gy = rng.uniform(0, L), rng.uniform(0, H * 0.6)
        lg = rng.uniform(80, 300)
        dc.line([(gx, gy), (gx + rng.uniform(-6, 6), gy + lg)], fill=90, width=3)
    coeurs = np.asarray(coeurs.filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float64) / 255
    gouttes = np.asarray(gouttes.filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float64) / 255
    img *= (1 - 0.5 * coeurs)[..., None]
    img += CHAUD * (gouttes * (0.04 + 0.8 * lueur))[..., None]

    img = np.clip(img, 0, 1) ** (1 / 2.2)       # en sRGB
    Image.fromarray((img * 255).astype(np.uint8)).save(sortie, quality=92)
    print(sortie)


if __name__ == "__main__":
    main()
    main(allumee=False, sortie=SORTIE_ETEINT)
    main(sortie=FOND, pluie_peinte=False)
    main(allumee=False, sortie=FOND_ETEINT, pluie_peinte=False)
