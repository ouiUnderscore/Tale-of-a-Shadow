"""Fabrique ce qu'on voit par le soupirail de la cave : au ras du sol, le
dallage mouillé du perron, la pluie, et en haut la lueur de la lampe du
perron (juste au-dessus du soupirail) qui fait briller les flaques.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/vue_soupirail.py

Écrit deux images, même pluie, mêmes gouttes :
- blender/textures/vue_soupirail_diff_1k.jpg : perron allumé (le fusible est
  sur la cuisine) ; dans cave.py, émissive sur la vitre du soupirail (elle
  n'éclaire rien : une émission n'est pas une lumière dans Godot) ;
- assets/levels/cave/cave_vue_soupirail_nuit_diff_1k.jpg : perron éteint,
  que scripts/pieces/cave.gd pose sur la vitre quand la cuisine n'a plus le
  courant.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H = 1024, 266          # proportions du soupirail (2,7 × 0,7 m)
GRAINE = 23
CHAUD = np.array([1.0, 0.68, 0.36])

ICI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(ICI))
SORTIE = os.path.join(REPO, "blender", "textures", "vue_soupirail_diff_1k.jpg")
SORTIE_ETEINT = os.path.join(REPO, "assets", "levels", "cave", "cave_vue_soupirail_nuit_diff_1k.jpg")
# Le dallage seul, sans pluie (shaders/vue_fenetre.gdshader la fait tomber).
FOND = os.path.join(REPO, "assets", "levels", "cave", "cave_vue_soupirail_fond_diff_1k.jpg")
FOND_ETEINT = os.path.join(REPO, "assets", "levels", "cave", "cave_vue_soupirail_fond_nuit_diff_1k.jpg")


def main(allumee=True, sortie=SORTIE, pluie_peinte=True):
    rng = np.random.default_rng(GRAINE)
    y, x = np.mgrid[0:H, 0:L] / np.array([H, L])[:, None, None]
    # La nuit, bleu très sombre ; le sol du perron occupe le bas de la vue.
    img = np.array([0.006, 0.008, 0.013]) * (1.0 + 0.3 * y[..., None])
    sol = y > 0.55
    # La lueur : la lampe est au-dessus, au milieu, hors champ.
    d = np.hypot((x - 0.5) * 0.9, (y + 0.35) * 1.6)
    lueur = np.exp(-(d / 0.75) ** 2) * (1.0 if allumee else 0.0)
    img += CHAUD * 0.35 * lueur[..., None]
    # Le dallage : des joints, des flaques qui renvoient la lueur.
    dalles = Image.new("L", (L, H), 0)
    dd = ImageDraw.Draw(dalles)
    for i in range(-6, 14):
        xa = L * (0.5 + (i - 4) * 0.11)
        dd.line([(L * 0.5 + (xa - L * 0.5) * 0.35, H * 0.55), (xa, H)], fill=150, width=2)
    for yy in (0.62, 0.72, 0.86):
        dd.line([(0, H * yy), (L, H * yy)], fill=150, width=2)
    dalles = np.asarray(dalles.filter(ImageFilter.GaussianBlur(1.0)), dtype=np.float64) / 255
    # La lampe éclaire le dallage juste devant le soupirail (le bas de la vue).
    sol_eclaire = np.exp(-((x - 0.5) / 0.45) ** 2) * np.clip(0.3 + 0.7 * (y - 0.55) / 0.45, 0, 1) \
        * (1.0 if allumee else 0.0)
    base_sol = np.array([0.006, 0.006, 0.008]) + CHAUD * 0.1 * sol_eclaire[..., None]
    img = np.where(sol[..., None], base_sol * (1.0 - 0.5 * dalles[..., None]), img)
    flaques = Image.new("L", (L, H), 0)
    df = ImageDraw.Draw(flaques)
    for _ in range(9):
        fx, fy = rng.uniform(0.05, 0.95) * L, rng.uniform(0.66, 0.95) * H
        rx, ry = rng.uniform(40, 120), rng.uniform(5, 14)
        df.ellipse([fx - rx, fy - ry, fx + rx, fy + ry], fill=255)
    flaques = np.asarray(flaques.filter(ImageFilter.GaussianBlur(4)), dtype=np.float64) / 255
    img += (CHAUD * 0.5 + 0.05) * (flaques * (0.006 + 0.3 * sol_eclaire))[..., None] * sol[..., None]
    # La pluie, et ses éclaboussures au sol.
    if not pluie_peinte:
        img = np.clip(img, 0, 1) ** (1 / 2.2)
        Image.fromarray((img * 255).astype(np.uint8)).save(sortie, quality=92)
        print(sortie)
        return
    pluie = Image.new("L", (L, H), 0)
    dr = ImageDraw.Draw(pluie)
    for _ in range(500):
        px, py = rng.uniform(0, L), rng.uniform(-40, H * 0.9)
        lg = rng.uniform(15, 40)
        dr.line([(px, py), (px - lg * 0.15, py + lg)], fill=int(rng.uniform(60, 150)), width=1)
    for _ in range(160):
        px, py = rng.uniform(0, L), rng.uniform(0.6, 1.0) * H
        dr.ellipse([px - 2, py - 1, px + 2, py + 1], fill=120)
    pluie = np.asarray(pluie.filter(ImageFilter.GaussianBlur(0.5)), dtype=np.float64) / 255
    img += (CHAUD * 0.7 + 0.15) * (pluie * (0.02 + 0.8 * lueur))[..., None]
    # La vitre sale : un voile de poussière en bas, quelques coulures.
    sale = np.clip((y - 0.7) * 1.5, 0, 1) * 0.35
    img = img * (1 - sale[..., None]) + np.array([0.02, 0.018, 0.015]) * sale[..., None]
    img = np.clip(img, 0, 1) ** (1 / 2.2)       # en sRGB
    os.makedirs(os.path.dirname(sortie), exist_ok=True)
    Image.fromarray((img * 255).astype(np.uint8)).save(sortie, quality=92)
    print(sortie)


if __name__ == "__main__":
    main()
    main(allumee=False, sortie=SORTIE_ETEINT)
    main(sortie=FOND, pluie_peinte=False)
    main(allumee=False, sortie=FOND_ETEINT, pluie_peinte=False)
