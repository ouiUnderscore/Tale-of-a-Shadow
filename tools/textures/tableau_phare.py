"""Fabrique le tableau du salon : un phare sur son rocher, la nuit, sous
l'orage ; son faisceau balaie la mer (un clin d'œil au lustre et à ses
pales, « un phare à l'envers »). Peint à grosses touches.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/tableau_phare.py

Écrit blender/textures/tableau_phare_diff_1k.jpg (posé une fois sur la
toile par salon.py).
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 1024, 790          # proportions de la toile (0,67 × 0,47 m)
GRAINE = 3

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "tableau_phare_diff_1k.jpg")


def main():
    rng = np.random.default_rng(GRAINE)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    # Le ciel, bleu-gris d'orage, et la mer, plus sombre, sous l'horizon.
    horizon = 0.58
    ciel = np.array([0.16, 0.2, 0.28]) + np.array([0.12, 0.12, 0.1]) * (y / horizon)[..., None]
    mer = np.array([0.05, 0.09, 0.12]) + np.array([0.04, 0.06, 0.06]) * ((y - horizon) / (1 - horizon))[..., None]
    img = np.where((y < horizon)[..., None], ciel, mer)

    # Le faisceau : un cône jaune pâle qui part de la lanterne vers la gauche.
    lx, ly = 0.72, 0.3
    ang = np.arctan2(y - ly, lx - x)
    cone = np.exp(-((ang - 0.08) / 0.09) ** 2) * (x < lx)
    img += np.array([0.5, 0.45, 0.28]) * (cone * np.clip((lx - x) * 1.6, 0, 1))[..., None]
    # Son reflet sur la mer.
    reflet = np.exp(-((x - 0.45) / 0.18) ** 2) * (y > horizon) * np.exp(-(y - horizon) * 4)
    img += np.array([0.3, 0.28, 0.18]) * reflet[..., None]

    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    # Les vagues : des touches claires sur la mer.
    for k in range(260):
        px, py = rng.uniform(0, L), rng.uniform(horizon * H + 5, H)
        lg = rng.uniform(10, 40) * (py / H)
        c = int(rng.uniform(70, 150))
        d.line([(px, py), (px + lg, py - lg * 0.15)], fill=(c, c + 10, c + 15), width=2)
    # Le rocher et le phare (tour blanche à bande rouge, lanterne allumée).
    d.polygon([(0.55 * L, H), (0.6 * L, 0.62 * H), (0.7 * L, 0.55 * H), (0.83 * L, 0.6 * H),
               (0.95 * L, 0.7 * H), (1.0 * L, H)], fill=(30, 28, 30))
    d.polygon([(0.69 * L, 0.58 * H), (0.75 * L, 0.58 * H), (0.738 * L, 0.33 * H), (0.702 * L, 0.33 * H)],
              fill=(205, 200, 185))
    d.polygon([(0.696 * L, 0.48 * H), (0.744 * L, 0.48 * H), (0.741 * L, 0.42 * H), (0.699 * L, 0.42 * H)],
              fill=(150, 40, 35))
    d.rectangle([0.703 * L, 0.27 * H, 0.737 * L, 0.33 * H], fill=(255, 235, 160))
    d.polygon([(0.698 * L, 0.27 * H), (0.742 * L, 0.27 * H), (0.72 * L, 0.22 * H)], fill=(40, 35, 35))
    im = im.filter(ImageFilter.GaussianBlur(1.2))
    # Les touches de peinture : un grain grossier.
    a = np.array(im) / 255.0
    touches = rng.normal(0, 1, (H // 6, L // 6))
    touches = np.array(Image.fromarray(((touches * 0.25 + 0.5).clip(0, 1) * 255).astype(np.uint8))
                       .resize((L, H), Image.NEAREST).filter(ImageFilter.GaussianBlur(2))) / 255.0
    a *= (0.85 + 0.3 * touches)[..., None]
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(SORTIE, quality=90)
    print("écrit :", SORTIE)


if __name__ == "__main__":
    main()
