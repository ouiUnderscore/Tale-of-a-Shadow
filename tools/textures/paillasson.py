"""Fabrique le paillasson du hall : des fibres de coco brunes, en touffes, un
cadre plus sombre et une bande usée au milieu, là où l'on s'essuie les pieds.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/paillasson.py

Écrit blender/textures/paillasson_diff_1k.jpg (proportions du paillasson,
1 × 0,55 m) ; dans hall.py, sur le plan du paillasson.
"""
import os

import numpy as np
from PIL import Image, ImageFilter

L, H = 1024, 564
GRAINE = 5

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "paillasson_diff_1k.jpg")


def main():
    rng = np.random.default_rng(GRAINE)
    # Les touffes : un bruit fin, étiré (les fibres sont debout, on les voit
    # de haut : des points serrés).
    fin = rng.normal(0, 1, (H, L))
    fin = np.array(Image.fromarray(((fin * 0.2 + 0.5).clip(0, 1) * 255).astype(np.uint8))
                   .filter(ImageFilter.GaussianBlur(0.8))) / 255.0
    gros = rng.normal(0, 1, (H // 16, L // 16))
    gros = np.array(Image.fromarray(((gros * 0.2 + 0.5).clip(0, 1) * 255).astype(np.uint8))
                    .resize((L, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(6))) / 255.0
    # Les touffes de fibres, en rangs serrés : un point clair par touffe, le
    # creux sombre entre elles, et des brins qui dépassent.
    y, x = np.mgrid[0:H, 0:L]
    pas = 9
    jx = rng.uniform(-1.5, 1.5, (H // pas + 2, L // pas + 2))
    jy = rng.uniform(-1.5, 1.5, (H // pas + 2, L // pas + 2))
    cx = (x // pas) * pas + pas / 2 + jx[y // pas, x // pas]
    cy = (y // pas) * pas + pas / 2 + jy[y // pas, x // pas]
    touffe = np.exp(-(((x - cx) ** 2 + (y - cy) ** 2) / (pas * 0.42) ** 2))
    brins = np.zeros((H, L))
    for _ in range(9000):
        bx, by = rng.integers(0, L - 12), rng.integers(0, H - 12)
        a = rng.uniform(0, np.pi)
        for t in range(10):
            brins[int(by + t * np.sin(a)), int(bx + t * np.cos(a))] = rng.uniform(0.5, 1.0)
    teinte = 0.45 + 0.55 * touffe + 0.35 * brins + 0.3 * (fin - 0.5) + 0.3 * (gros - 0.5)
    coco = np.array([0.42, 0.28, 0.15])
    img = coco * teinte[..., None]
    # Le cadre, plus sombre.
    marge = np.minimum(np.minimum(x, L - 1 - x), np.minimum(y, H - 1 - y))
    cadre = (marge < 34).astype(float)
    img = img * (1 - 0.45 * cadre[..., None])
    filet = ((marge > 48) & (marge < 58)).astype(float)
    img = img * (1 - 0.35 * filet[..., None])
    # L'usure au milieu : plus claire, un peu écrasée.
    use = np.exp(-(((x - L / 2) / (L * 0.28)) ** 2 + ((y - H / 2) / (H * 0.3)) ** 2))
    img = img * (1 + 0.18 * use[..., None]) + 0.03 * use[..., None]
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(SORTIE, quality=92)
    print("écrit", SORTIE)


if __name__ == "__main__":
    main()
