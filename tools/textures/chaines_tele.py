"""Fabrique les images des quatre chaînes de la télé du salon, sans un mot :
- neige : des parasites blancs (le jeu les fait bouger en décalant l'image) ;
- film de nuit : une rue sous la lune, des fenêtres, une silhouette ;
- dessin animé : un ciel vif, des collines, un soleil, un petit personnage ;
- météo : une carte vue du ciel, la forêt, et la spirale de la tempête avec
  son œil, juste au-dessus (l'objectif de l'ombre).

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/chaines_tele.py

Écrit assets/levels/salon/salon_chaine_<nom>_diff.jpg (512 × 288, l'écran
est en 16/9) ; scripts/pieces/salon.gd les pose, émissives, sur l'écran.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 512, 288
ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
DOSSIER = os.path.join(REPO, "assets", "levels", "salon")


def sortie(nom):
    return os.path.join(DOSSIER, f"salon_chaine_{nom}_diff.jpg")


def neige():
    rng = np.random.default_rng(3)
    v = rng.random((H, L)) ** 1.5
    # Des lignes un peu plus claires ou plus sombres, comme un mauvais signal.
    v *= 0.75 + 0.25 * rng.random((H, 1))
    v = 0.15 + 0.85 * v
    img = np.stack([v, v, v * 1.03], axis=-1)
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))


def film_de_nuit():
    img = Image.new("RGB", (L, H), (6, 9, 22))
    d = ImageDraw.Draw(img)
    # Le ciel, un dégradé, et la lune.
    for y in range(H):
        t = y / H
        d.line([(0, y), (L, y)], fill=(int(8 + 14 * (1 - t)), int(12 + 20 * (1 - t)), int(30 + 40 * (1 - t))))
    d.ellipse([370, 30, 420, 80], fill=(200, 210, 235))
    # Les immeubles, quelques fenêtres allumées.
    rng = np.random.default_rng(5)
    x = 0
    while x < L:
        w = int(rng.integers(50, 95))
        h = int(rng.integers(110, 200))
        d.rectangle([x, H - h, x + w, H], fill=(10, 12, 24))
        for fy in range(H - h + 12, H - 20, 22):
            for fx in range(x + 8, x + w - 10, 16):
                if rng.random() < 0.18:
                    d.rectangle([fx, fy, fx + 7, fy + 10], fill=(150, 130, 80))
        x += w + int(rng.integers(0, 12))
    # La rue, un lampadaire, une silhouette.
    d.rectangle([0, H - 30, L, H], fill=(14, 16, 26))
    d.rectangle([140, H - 120, 144, H - 30], fill=(30, 32, 40))
    d.ellipse([132, H - 132, 152, H - 116], fill=(170, 180, 210))
    d.ellipse([255, H - 92, 271, H - 76], fill=(4, 5, 10))
    d.polygon([(250, H - 76), (276, H - 76), (282, H - 30), (244, H - 30)], fill=(4, 5, 10))
    return img.filter(ImageFilter.GaussianBlur(0.8))


def dessin_anime():
    img = Image.new("RGB", (L, H), (90, 190, 255))
    d = ImageDraw.Draw(img)
    d.ellipse([400, 22, 470, 92], fill=(255, 220, 40))
    for k in range(10):                                       # les rayons
        a = k * math.pi / 5
        d.line([(435 + 45 * math.cos(a), 57 + 45 * math.sin(a)),
                (435 + 62 * math.cos(a), 57 + 62 * math.sin(a))], fill=(255, 220, 40), width=5)
    d.ellipse([60, 40, 170, 80], fill=(255, 255, 255))
    d.ellipse([100, 25, 200, 75], fill=(255, 255, 255))
    d.ellipse([-120, 170, 300, 420], fill=(80, 200, 70))
    d.ellipse([180, 190, 650, 460], fill=(40, 170, 60))
    # Un petit personnage rond et rouge, qui saute.
    d.ellipse([230, 120, 300, 190], fill=(240, 60, 60), outline=(40, 20, 20), width=4)
    d.ellipse([248, 140, 262, 156], fill=(255, 255, 255))
    d.ellipse([270, 140, 284, 156], fill=(255, 255, 255))
    d.ellipse([253, 145, 260, 153], fill=(0, 0, 0))
    d.ellipse([275, 145, 282, 153], fill=(0, 0, 0))
    d.arc([252, 150, 280, 176], 20, 160, fill=(40, 20, 20), width=3)
    d.line([(245, 188), (238, 210)], fill=(40, 20, 20), width=4)
    d.line([(285, 188), (292, 210)], fill=(40, 20, 20), width=4)
    return img


def meteo():
    y, x = np.mgrid[0:H, 0:L].astype(float)
    # La carte : terre verte sombre, la forêt plus sombre au milieu.
    rng = np.random.default_rng(9)
    bruit = Image.fromarray((rng.random((H // 8, L // 8)) * 255).astype(np.uint8)).resize((L, H), Image.BICUBIC)
    b = np.asarray(bruit) / 255.0
    img = np.zeros((H, L, 3))
    img[...] = np.array([0.18, 0.32, 0.2]) + 0.06 * b[..., None]
    foret = np.hypot((x - 260) / 150, (y - 170) / 90) < 1.0 + 0.25 * (b - 0.5)
    img[foret] = np.array([0.06, 0.2, 0.09]) + 0.05 * b[foret][:, None]
    # La tempête : une spirale de nuages blancs, et l'œil, sombre, au centre.
    cx, cy = 262, 150
    r = np.hypot(x - cx, y - cy)
    a = np.arctan2(y - cy, x - cx)
    bras = 0.5 + 0.5 * np.cos(3 * a + r / 14.0)
    nuage = np.clip(bras * np.exp(-(r / 120) ** 2) * 1.6, 0, 1) * (r > 16)
    nuage = np.maximum(nuage, np.exp(-((r - 22) / 7) ** 2) * 0.9)       # le mur de l'œil
    img = img * (1 - nuage[..., None]) + np.array([0.92, 0.94, 0.98]) * nuage[..., None]
    oeil = r < 14
    img[oeil] = np.array([0.05, 0.08, 0.14])
    # Le cadre de la carte, bleu, comme un bulletin.
    img[:14] = img[-14:] = np.array([0.1, 0.25, 0.55])
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))


def main():
    os.makedirs(DOSSIER, exist_ok=True)
    for nom, f in (("neige", neige), ("film", film_de_nuit), ("dessin", dessin_anime), ("meteo", meteo)):
        f().save(sortie(nom), quality=90)
        print("écrit", sortie(nom))


if __name__ == "__main__":
    main()
