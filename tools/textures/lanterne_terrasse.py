"""Ajoute la lanterne de la terrasse à la vue de la baie du salon refait :
le plan proche, deux fois, lanterne allumée et éteinte. Elle
pend à une potence, dehors, sur le circuit de l'entrée (docs/refonte_maison.md).

Le jardin derrière elle : vues_fenetres.gd.

Création du jeu, sans source externe :
    python tools/textures/lanterne_terrasse.py
Écrit assets/levels/salon_refonte/vue_lanterne_{allumee,eteinte}_1k.png.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SORTIE = os.path.join(REPO, "assets", "levels", "salon_refonte", "vue_lanterne_{}_1k.png")
# Place dans l'image : la baie fait 2,9 × 1,8 m, l'image 1,3 fois plus
# (vue_fenetre.gdshader) ; la lanterne est à 0,95 m à droite du milieu de la
# baie, 0,6 m au-dessus (LUM_Terrasse, salon_refonte.py).
U, W = 0.5 + 0.95 / (2.9 * 1.3), 0.5 - 0.6 / (1.8 * 1.3)
CHAUD = np.array([1.0, 0.78, 0.48])


def main():
    base = Image.new("RGBA", (1024, 838), (0, 0, 0, 0))
    L, H = base.size
    x, y = U * L, W * H
    e = L / (2.9 * 1.3) / 100                      # pixels par cm, en largeur
    f = H / (1.8 * 1.3) / 100
    for etat in ("allumee", "eteinte"):
        a = np.asarray(base).astype(float) / 255
        if etat == "allumee":
            # La lueur : un halo dans la pluie.
            yy, xx = np.mgrid[0:H, 0:L]
            d = np.hypot((xx - x) / e, (yy - y) / f)
            a[..., :3] = CHAUD
            a[..., 3] = 0.6 * np.exp(-d / 13)
        im = Image.fromarray((a * 255).astype(np.uint8), "RGBA")
        g = 4
        calque = Image.new("RGBA", (L * g, H * g), (0, 0, 0, 0))
        t = ImageDraw.Draw(calque)

        def rect(x0, x1, y0, y1, c):
            t.rectangle([(x + x0 * e) * g, (y + y0 * f) * g, (x + x1 * e) * g, (y + y1 * f) * g], fill=c)

        fer = (16, 16, 20, 255)
        rect(9, 11.5, -26, 170, fer)               # le poteau
        rect(-1, 11, -26, -24, fer)                # la potence
        rect(-0.4, 0.4, -24, -13, fer)             # la chaîne
        t.polygon([((x + px * e) * g, (y + py * f) * g) for px, py in ((-8, -8), (8, -8), (2, -14), (-2, -14))], fill=fer)
        verre = (255, 226, 160, 255) if etat == "allumee" else (44, 48, 60, 255)
        rect(-6, 6, -8, 9, verre)
        for px in (-6, 0, 6):
            rect(px - 0.5, px + 0.5, -8, 9, fer)
        rect(-7, 7, 9, 11, fer)
        im.alpha_composite(calque.resize((L, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6)))
        im.save(SORTIE.format(etat), optimize=True)
        print(SORTIE.format(etat))


if __name__ == "__main__":
    main()
