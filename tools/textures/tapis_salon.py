"""Fabrique le tapis du salon : un tapis de laine à l'ancienne, un champ
rouille semé de petits motifs, un médaillon au milieu, une bordure à
plusieurs filets, la laine un peu usée au milieu (là où l'on marche).

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/tapis_salon.py

Écrit blender/textures/tapis_salon_diff_1k.jpg (le tapis entier, posé une
seule fois sur le tapis par salon.py).
"""
import os

import numpy as np
from PIL import Image, ImageFilter

L, H = 1024, 1024
GRAINE = 5

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "tapis_salon_diff_1k.jpg")

ROUILLE = np.array([0.42, 0.14, 0.08])
BLEU = np.array([0.08, 0.12, 0.22])
CREME = np.array([0.72, 0.62, 0.45])
OCRE = np.array([0.62, 0.42, 0.16])


def main():
    rng = np.random.default_rng(GRAINE)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    u, v = x - 0.5, y - 0.5
    # Distance au bord (0 au bord, 0,5 au centre), pour les filets.
    bord = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    img = np.zeros((H, L, 3)) + ROUILLE

    # Le champ : un semis de petits losanges crème et bleus.
    pas = 1 / 14
    cu = (np.mod(u + pas / 2, pas) - pas / 2) / pas
    cv = (np.mod(v + pas / 2, pas) - pas / 2) / pas
    losange = np.abs(cu) + np.abs(cv)
    alterne = (np.floor((u + pas / 2) / pas) + np.floor((v + pas / 2) / pas)) % 2
    motif = losange < 0.22
    img[motif & (alterne == 0)] = CREME * 0.85
    img[motif & (alterne == 1)] = BLEU * 1.4
    img[(losange > 0.42) & (losange < 0.47)] = ROUILLE * 0.7

    # Le médaillon : un grand losange bleu, un cœur ocre, des filets crème.
    m = np.abs(u) / 0.3 + np.abs(v) / 0.22
    img[m < 1.0] = BLEU
    img[(m > 0.93) & (m < 1.0)] = CREME * 0.9
    img[m < 0.55] = ROUILLE * 1.1
    img[(m > 0.5) & (m < 0.55)] = OCRE
    img[m < 0.2] = OCRE * 0.9
    fleur = (np.abs(np.sin(np.arctan2(v, u) * 4)) * 0.12 + 0.1) > np.hypot(u, v * 1.3)
    img[fleur & (m < 0.5)] = CREME * 0.8

    # La bordure : bande bleue à frise, entre des filets crème et ocre.
    bande = (bord > 0.035) & (bord < 0.11)
    img[bande] = BLEU
    frise = np.where(np.minimum(x, 1 - x) < np.minimum(y, 1 - y), y, x)
    vague = np.abs(np.mod(frise * 30, 1) - 0.5) * 2
    fond_frise = np.abs((bord - 0.0725) / 0.03) < vague * 0.9
    img[bande & fond_frise] = OCRE * 0.85
    for (a, b, c) in [(0.03, 0.035, CREME), (0.11, 0.117, CREME), (0.125, 0.13, OCRE)]:
        img[(bord >= a) & (bord < b)] = c
    img[bord < 0.03] = ROUILLE * 0.6

    # La laine : fibres, petites irrégularités, usure au milieu.
    fibres = rng.normal(0, 1, (H, L))
    fibres = np.array(Image.fromarray(((fibres * 0.5 + 0.5).clip(0, 1) * 255).astype(np.uint8))
                      .filter(ImageFilter.GaussianBlur(0.8))) / 255.0
    img *= (0.8 + 0.4 * fibres)[..., None]
    nuage = rng.normal(0, 1, (H // 32, L // 32))
    nuage = np.array(Image.fromarray(((nuage * 0.25 + 0.5).clip(0, 1) * 255).astype(np.uint8))
                     .resize((L, H), Image.BICUBIC)) / 255.0
    img *= (0.88 + 0.24 * nuage)[..., None]
    usure = np.exp(-(u ** 2 / 0.08 + v ** 2 / 0.05))
    img = img * (1 - 0.18 * usure[..., None]) + 0.18 * usure[..., None] * CREME * 0.5

    Image.fromarray((np.clip(img, 0, 1) ** (1 / 1.1) * 255).astype(np.uint8)).save(SORTIE, quality=90)
    print("écrit :", SORTIE)


if __name__ == "__main__":
    main()
