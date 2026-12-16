"""Fabrique ce qu'on voit par la fenêtre du palier du hall : la nuit au-dessus
de la porte d'entrée. La lune, cachée au-dessus du cadre à gauche (c'est
d'elle que vient la lumière qui passe la balustrade), éclaire par en dessous
le bord des nuages ; en bas, la cime noire des arbres de la forêt.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/vue_palier.py

Écrit blender/textures/vue_palier_diff_1k.jpg ; dans hall.py, émissive sur
la vitre du palier (elle n'éclaire rien : une émission n'est pas une
lumière dans Godot).
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 840, 1024          # proportions de la fenêtre (1,4 × 1,7 m)
GRAINE = 23

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "vue_palier_diff_1k.jpg")


def bruit(rng, n, taille, flou):
    b = rng.normal(0, 1, (taille[1] // n, taille[0] // n))
    im = Image.fromarray(((b * 0.25 + 0.5).clip(0, 1) * 255).astype(np.uint8))
    im = im.resize(taille, Image.BICUBIC).filter(ImageFilter.GaussianBlur(flou))
    return np.array(im) / 255.0


def main():
    rng = np.random.default_rng(GRAINE)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    # Le halo de la lune, au-dessus du cadre, en haut à gauche.
    d = np.sqrt((x - 0.18) ** 2 + ((y + 0.12) * 1.1) ** 2)
    halo = np.exp(-(d / 0.42) ** 2)
    ciel = np.array([0.02, 0.03, 0.06]) + np.array([0.16, 0.2, 0.3]) * halo[..., None]
    # Les nuages : des bancs étirés, éclairés par le bas côté lune.
    # (bruit doux, étiré en largeur : des bancs, pas des pavés)
    nuages = 0.7 * bruit(rng, 24, (L, H), 22) + 0.3 * bruit(rng, 8, (L, H), 6)
    nuages = np.array(Image.fromarray((nuages * 255).astype(np.uint8)).resize((L // 3, H))
                      .resize((L, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(4))) / 255.0
    nuages = np.clip((nuages - 0.47) * 2.2, 0, 1)
    bord = np.clip(nuages - np.roll(nuages, 10, axis=0), 0, 1)       # le dessous des nuages
    couleur_nuage = np.array([0.05, 0.06, 0.09]) + np.array([0.35, 0.42, 0.55]) * (halo * 1.4)[..., None]
    img = ciel * (1 - 0.8 * nuages[..., None]) + couleur_nuage * nuages[..., None] * 0.6
    img += np.array([0.5, 0.58, 0.75]) * (bord * halo * 2.0)[..., None]
    # Quelques étoiles dans les trouées, loin de la lune.
    for _ in range(70):
        sx, sy = rng.integers(0, L), rng.integers(0, int(H * 0.7))
        if nuages[sy, sx] < 0.1 and halo[sy, sx] < 0.3:
            img[sy, sx] += rng.uniform(0.25, 0.6)
    # La cime des arbres, noire, qui ondule en bas.
    masque = Image.new("L", (L, H), 0)
    dessin = ImageDraw.Draw(masque)
    base = H * 0.8
    points = [(0, H)]
    for i in range(0, L + 12, 12):
        haut = base - 40 * np.sin(i / 70.0) - rng.uniform(0, 60) - 90 * np.exp(-((i - L * 0.7) / 120) ** 2)
        points.append((i, haut))
    points.append((L, H))
    dessin.polygon(points, fill=255)
    m = np.array(masque.filter(ImageFilter.GaussianBlur(2))) / 255.0
    img = img * (1 - m[..., None]) + np.array([0.008, 0.01, 0.012]) * m[..., None]
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(SORTIE, quality=92)
    print("écrit", SORTIE)


if __name__ == "__main__":
    main()
