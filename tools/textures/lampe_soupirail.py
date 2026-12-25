"""La lampe du perron vue par le soupirail de la cave : ce qui explique la
lumière qui entre. Un plan proche (alpha) pour shaders/vue_fenetre.gdshader,
allumée et éteinte : la lanterne pend au-dessus des marches, son reflet
s'étire sur le dallage mouillé.

Création du jeu, sans source externe :
    python tools/textures/lampe_soupirail.py
Écrit assets/levels/cave_refonte/vue_lampe_soupirail_{allumee,eteinte}_1k.png.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SORTIE = os.path.join(REPO, "assets", "levels", "cave_refonte", "vue_lampe_soupirail_{}_1k.png")
ETENDUE = 1.6                                      # `etendue_proche` (salon_refonte.gd)
LARGE, HAUT = 2.7 * ETENDUE, 0.7 * ETENDUE         # mètres
L = 1280
E = L / LARGE                                      # pixels par mètre
H = round(HAUT * E)
X, Y = 0.0, 0.1                                   # la flamme, depuis le milieu de la vitre (m)
TAILLE = 2.1                                       # elle est près de la vitre
SOL = -0.12                                        # où commence le dallage dans la vue
CHAUD = np.array([1.0, 0.76, 0.44])


def main():
    yy, xx = np.mgrid[0:H, 0:L]
    mx, my = (xx - L / 2) / E, (H / 2 - yy) / E
    for etat in ("allumee", "eteinte"):
        a = np.zeros((H, L, 4))
        a[..., :3] = CHAUD
        if etat == "allumee":
            d = np.hypot(mx - X, my - Y)
            halo = 0.8 * np.exp(-d / 0.2) + 0.15 * np.exp(-d / 0.6)
            # Le reflet : une traînée brisée par les gouttes sur le dallage.
            bas = np.clip((SOL - my) / 0.05, 0, 1)
            vague = 0.88 + 0.12 * np.sin(my * 70 + 2 * np.sin(mx * 9))
            reflet = bas * np.exp(-np.abs(mx - X) / (0.09 + 0.35 * np.clip(SOL - my, 0, 1))) * vague * 0.6
            a[..., 3] = np.clip(np.maximum(halo, reflet), 0, 0.92)
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGBA")
        g = 4
        calque = Image.new("RGBA", (L * g, H * g), (0, 0, 0, 0))
        t = ImageDraw.Draw(calque)

        def p(x, y):
            return ((L / 2 + (X + x * TAILLE) * E) * g, (H / 2 - (Y + y * TAILLE) * E) * g)

        def rect(x0, x1, y0, y1, c):
            t.rectangle([p(x0, y1), p(x1, y0)], fill=c)

        fer = (14, 14, 18, 255)
        rect(-0.004, 0.004, 0.08, 0.6, fer)        # la chaîne
        t.polygon([p(-0.075, 0.055), p(0.075, 0.055), p(0.02, 0.095), p(-0.02, 0.095)], fill=fer)
        rect(-0.055, 0.055, -0.07, 0.055, (255, 222, 150, 255) if etat == "allumee" else (40, 44, 56, 255))
        for x in (-0.055, 0.0, 0.055):
            rect(x - 0.004, x + 0.004, -0.07, 0.055, fer)
        rect(-0.065, 0.065, -0.085, -0.07, fer)
        im.alpha_composite(calque.resize((L, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.7)))
        im.save(SORTIE.format(etat), optimize=True)
        print(SORTIE.format(etat), im.size)


if __name__ == "__main__":
    main()
