"""Fabrique les trois photos encadrées le long de l'escalier du hall, des
souvenirs de famille sans personne dessus (aucun visage à inventer) : la mer
au phare, la maison sous la neige, la forêt en automne. Tirages anciens,
un peu passés, avec un vignettage.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/photos_hall.py

Écrit blender/textures/photo_hall_<n>_diff_1k.jpg (n = 1, 2, 3) ; dans
hall.py, sur la toile de chaque cadre.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 768, 1024           # portrait, 3 × 4
GRAINE = 31

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "photo_hall_{}_diff_1k.jpg")


def degrade(haut, bas):
    t = np.linspace(0, 1, H)[:, None, None]
    return np.broadcast_to(np.array(haut) * (1 - t) + np.array(bas) * t, (H, L, 3)).copy()


def silhouette(points, flou=1.5):
    m = Image.new("L", (L, H), 0)
    ImageDraw.Draw(m).polygon(points, fill=255)
    return np.array(m.filter(ImageFilter.GaussianBlur(flou)))[..., None] / 255.0


def poser(img, masque, couleur):
    return img * (1 - masque) + np.array(couleur) * masque


def mer(rng):
    img = degrade((0.62, 0.72, 0.8), (0.85, 0.82, 0.72))
    mer_ = silhouette([(0, H * 0.58), (L, H * 0.58), (L, H), (0, H)], 0.5)
    img = poser(img, mer_, (0.3, 0.42, 0.5))
    # Le cap et le phare, à droite.
    img = poser(img, silhouette([(L * 0.45, H * 0.6), (L * 0.62, H * 0.5), (L, H * 0.46), (L, H * 0.7),
                                 (L * 0.4, H * 0.66)]), (0.25, 0.24, 0.2))
    img = poser(img, silhouette([(L * 0.76, H * 0.48), (L * 0.84, H * 0.48), (L * 0.82, H * 0.24),
                                 (L * 0.78, H * 0.24)], 1), (0.9, 0.9, 0.86))
    img = poser(img, silhouette([(L * 0.765, H * 0.24), (L * 0.835, H * 0.24), (L * 0.8, H * 0.19)], 1),
                (0.6, 0.15, 0.12))
    # La plage.
    img = poser(img, silhouette([(0, H * 0.82), (L * 0.6, H * 0.76), (L, H * 0.85), (L, H), (0, H)], 3),
                (0.82, 0.74, 0.58))
    return img


def maison(rng):
    img = degrade((0.7, 0.74, 0.8), (0.92, 0.93, 0.95))
    # Le toit enneigé et la façade.
    img = poser(img, silhouette([(L * 0.18, H * 0.75), (L * 0.18, H * 0.48), (L * 0.82, H * 0.48),
                                 (L * 0.82, H * 0.75)], 1), (0.55, 0.42, 0.34))
    img = poser(img, silhouette([(L * 0.1, H * 0.5), (L * 0.5, H * 0.28), (L * 0.9, H * 0.5)], 1),
                (0.95, 0.95, 0.97))
    for (a, b) in [(0.26, 0.38), (0.62, 0.74)]:
        img = poser(img, silhouette([(L * a, H * 0.55), (L * b, H * 0.55), (L * b, H * 0.64),
                                     (L * a, H * 0.64)], 0.8), (0.95, 0.8, 0.45))
    img = poser(img, silhouette([(L * 0.45, H * 0.6), (L * 0.55, H * 0.6), (L * 0.55, H * 0.75),
                                 (L * 0.45, H * 0.75)], 0.8), (0.3, 0.2, 0.15))
    img = poser(img, silhouette([(0, H * 0.75), (L, H * 0.73), (L, H), (0, H)], 2), (0.94, 0.95, 0.97))
    # Des flocons.
    for _ in range(260):
        x, y = rng.integers(0, L), rng.integers(0, H)
        img[max(y - 2, 0):y + 2, max(x - 2, 0):x + 2] = 0.97
    return img


def foret(rng):
    img = degrade((0.85, 0.75, 0.55), (0.45, 0.3, 0.18))
    for i in range(14):
        x = rng.uniform(-0.05, 1.05) * L
        w = rng.uniform(10, 28)
        sombre = rng.uniform(0.15, 0.3)
        img = poser(img, silhouette([(x - w, H), (x - w * 0.6, 0), (x + w * 0.6, 0), (x + w, H)], 1),
                    (sombre, sombre * 0.8, sombre * 0.6))
    feuilles = np.array(Image.fromarray((rng.random((H // 8, L // 8)) * 255).astype(np.uint8))
                        .resize((L, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(4)))[..., None] / 255.0
    haut = (np.linspace(1, 0, H) ** 2)[:, None, None]
    img = img * (1 - 0.6 * feuilles * haut) + np.array([0.75, 0.35, 0.1]) * 0.6 * feuilles * haut
    img = poser(img, silhouette([(0, H * 0.88), (L, H * 0.84), (L, H), (0, H)], 4), (0.55, 0.3, 0.12))
    return img


def tirage(img, rng):
    """Un vieux tirage : couleurs passées, chaudes, grain, vignettage, marge blanche."""
    gris = img.mean(axis=2, keepdims=True)
    img = 0.55 * img + 0.45 * gris
    img = img * np.array([1.05, 0.98, 0.85]) + 0.04
    img += rng.normal(0, 0.025, img.shape)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    vignette = 1 - 0.45 * (((x - 0.5) * 1.6) ** 2 + ((y - 0.5) * 1.4) ** 2)
    img = img * vignette[..., None]
    marge = 34
    img[:marge], img[-marge:], img[:, :marge], img[:, -marge:] = 0.9, 0.9, 0.9, 0.9
    return np.clip(img, 0, 1)


def main():
    rng = np.random.default_rng(GRAINE)
    for n, f in enumerate([mer, maison, foret], start=1):
        sortie = SORTIE.format(n)
        Image.fromarray((tirage(f(rng), rng) * 255).astype(np.uint8)).save(sortie, quality=92)
        print("écrit", sortie)


if __name__ == "__main__":
    main()
