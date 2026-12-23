"""Fabrique ce qu'on voit par la baie du salon : la nuit d'orage sur le
jardin. Des nuages bas, un peu plus clairs vers l'horizon (la ville au
loin), la cime des arbres couchée par le vent, la haie, la pelouse noire,
et la pluie en traits obliques.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/vue_baie.py

Écrit blender/textures/vue_baie_diff_1k.jpg ; dans salon.py, émissive sur
la vitre de la baie (elle n'éclaire rien : une émission n'est pas une
lumière dans Godot).
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 1024, 838          # proportions de la baie (2,2 × 1,8 m)
GRAINE = 11

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "vue_baie_diff_1k.jpg")
# Pour shaders/vue_fenetre.gdshader (scripts/pieces/salon.gd) : deux plans
# sans pluie (le shader la fait tomber) : le fond (ciel, arbres lointains
# dans la brume) et le plan proche (arbres, haie, pelouse) avec alpha.
FOND = os.path.join(REPO, "assets", "levels", "salon", "salon_vue_baie_fond_diff_1k.jpg")
PROCHE = os.path.join(REPO, "assets", "levels", "salon", "salon_vue_baie_proche_1k.png")


def bruit(rng, n, taille, flou):
    b = rng.normal(0, 1, (taille[1] // n, taille[0] // n))
    im = Image.fromarray(((b * 0.25 + 0.5).clip(0, 1) * 255).astype(np.uint8))
    im = im.resize(taille, Image.BICUBIC).filter(ImageFilter.GaussianBlur(flou))
    return np.array(im) / 255.0


def main():
    rng = np.random.default_rng(GRAINE)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    # Le ciel : nuages d'orage, plus clairs vers l'horizon (y = 0,62).
    nuages = 0.6 * bruit(rng, 64, (L, H), 18) + 0.4 * bruit(rng, 16, (L, H), 4)
    horizon = np.exp(-((y - 0.62) / 0.22) ** 2)
    ciel = np.array([0.03, 0.04, 0.06]) + np.array([0.05, 0.06, 0.08]) * horizon[..., None]
    ciel = ciel * (0.6 + 0.8 * nuages[..., None])
    img = ciel.copy()

    # Les arbres : des silhouettes couchées par le vent (vers la droite).
    masque = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(masque)
    for i in range(7):
        cx = rng.uniform(-0.05, 1.05) * L
        haut = rng.uniform(0.18, 0.4) * H
        base = 0.66 * H
        tronc = rng.uniform(5, 10)
        penche = rng.uniform(25, 60)
        d.polygon([(cx - tronc, base), (cx + tronc, base), (cx + penche + tronc * 0.4, haut + 40),
                   (cx + penche - tronc * 0.4, haut + 40)], fill=255)
        for k in range(40):
            a = rng.uniform(0, 2 * np.pi)
            r = rng.uniform(0.1, 1.0) ** 0.7
            px = cx + penche + np.cos(a) * r * 85 + r * 35
            py = haut + 55 + np.sin(a) * r * 60
            rr = rng.uniform(10, 32)
            d.ellipse([px - rr * 1.5, py - rr, px + rr * 1.5, py + rr], fill=255)
    # La haie et la pelouse.
    for k in range(90):
        px = k / 89 * L
        hy = 0.63 + 0.025 * np.sin(k * 0.7) + rng.uniform(-0.015, 0.015)
        d.ellipse([px - 28, hy * H, px + 28, 0.73 * H], fill=255)
    d.rectangle([0, 0.68 * H, L, H], fill=255)
    m = np.array(masque.filter(ImageFilter.GaussianBlur(1.5))) / 255.0
    sol = np.array([0.008, 0.012, 0.01]) + np.array([0.01, 0.014, 0.012]) * bruit(rng, 8, (L, H), 2)[..., None]
    img = img * (1 - m[..., None]) + sol * m[..., None]
    # Les flaques de la pelouse reflètent un peu le ciel.
    flaque = (bruit(rng, 24, (L, H), 6) > 0.7) & (y > 0.8)
    img[flaque] = img[flaque] * 0.4 + ciel[flaque] * 0.5

    # La pluie : des traits obliques, plus clairs sur le ciel.
    pluie = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(pluie)
    for k in range(1400):
        px, py = rng.uniform(0, L), rng.uniform(0, H)
        lg = rng.uniform(14, 34)
        d.line([(px, py), (px + lg * 0.35, py + lg)], fill=int(rng.uniform(60, 160)), width=1)
    p = np.array(pluie.filter(ImageFilter.GaussianBlur(0.6))) / 255.0
    img = img + np.array([0.06, 0.07, 0.09]) * p[..., None]

    Image.fromarray((np.clip(img * 2.2, 0, 1) ** (1 / 1.4) * 255).astype(np.uint8)).save(SORTIE, quality=90)
    print("écrit :", SORTIE)


def arbre(d, rng, cx, haut, base, echelle):
    """Une silhouette d'arbre couchée par le vent (vers la droite)."""
    tronc = rng.uniform(5, 10) * echelle
    penche = rng.uniform(25, 60) * echelle
    d.polygon([(cx - tronc, base), (cx + tronc, base), (cx + penche + tronc * 0.4, haut + 40 * echelle),
               (cx + penche - tronc * 0.4, haut + 40 * echelle)], fill=255)
    for k in range(40):
        a = rng.uniform(0, 2 * np.pi)
        r = rng.uniform(0.1, 1.0) ** 0.7
        px = cx + penche + (np.cos(a) * r * 85 + r * 35) * echelle
        py = haut + (55 + np.sin(a) * r * 60) * echelle
        rr = rng.uniform(10, 32) * echelle
        d.ellipse([px - rr * 1.5, py - rr, px + rr * 1.5, py + rr], fill=255)


def ton(img):
    return np.clip(img * 2.2, 0, 1) ** (1 / 1.4)


def couches():
    rng = np.random.default_rng(GRAINE + 1)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    nuages = 0.6 * bruit(rng, 64, (L, H), 18) + 0.4 * bruit(rng, 16, (L, H), 4)
    horizon = np.exp(-((y - 0.62) / 0.22) ** 2)
    ciel = np.array([0.03, 0.04, 0.06]) + np.array([0.05, 0.06, 0.08]) * horizon[..., None]
    ciel = ciel * (0.6 + 0.8 * nuages[..., None])
    # Le fond : des arbres lointains, petits, noyés dans la brume (à peine
    # plus sombres que le ciel), puis la lisière.
    loin = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(loin)
    for i in range(9):
        arbre(d, rng, rng.uniform(-0.05, 1.05) * L, rng.uniform(0.4, 0.52) * H, 0.66 * H, 0.45)
    d.rectangle([0, 0.64 * H, L, H], fill=255)
    m = np.array(loin.filter(ImageFilter.GaussianBlur(2.5))) / 255.0
    brume = ciel * 0.55 + np.array([0.01, 0.012, 0.016])
    fond = ciel * (1 - m[..., None]) + brume * m[..., None]
    Image.fromarray((ton(fond) * 255).astype(np.uint8)).save(FOND, quality=92)
    print("écrit :", FOND)
    # Le plan proche : trois grands arbres, la haie, la pelouse et ses flaques.
    pres = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(pres)
    for cx in (0.08, 0.55, 0.92):
        arbre(d, rng, (cx + rng.uniform(-0.05, 0.05)) * L, rng.uniform(0.12, 0.25) * H, 0.66 * H, 1.15)
    for k in range(90):
        px = k / 89 * L
        hy = 0.63 + 0.025 * np.sin(k * 0.7) + rng.uniform(-0.015, 0.015)
        d.ellipse([px - 28, hy * H, px + 28, 0.73 * H], fill=255)
    d.rectangle([0, 0.68 * H, L, H], fill=255)
    a = np.array(pres.filter(ImageFilter.GaussianBlur(1.2))) / 255.0
    sol = np.array([0.008, 0.012, 0.01]) + np.array([0.01, 0.014, 0.012]) * bruit(rng, 8, (L, H), 2)[..., None]
    # Un liseré du ciel sur le bord des feuillages (le contre-jour).
    bord = np.clip(a * (1 - a) * 4, 0, 1) * (y < 0.66)
    sol = sol + ciel * 0.6 * bord[..., None]
    flaque = (bruit(rng, 24, (L, H), 6) > 0.7) & (y > 0.8)
    sol[flaque] = sol[flaque] * 0.4 + ciel[flaque] * 0.5
    rgba = np.dstack([ton(sol), a])
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(PROCHE)
    print("écrit :", PROCHE)


if __name__ == "__main__":
    main()
    couches()
