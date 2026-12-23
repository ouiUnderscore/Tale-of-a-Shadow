"""Fabrique la texture du sol de la salle de bain : des octogones blancs et
leurs cabochons bleu pétrole, le carrelage des vieilles salles de bain.
Différent des carreaux de ciment de la cuisine (audit de la démo).

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/carrelage_bain.py

Écrit dans blender/textures/ (nomenclature Poly Haven) :
    carrelage_bain_diff_1k.jpg   couleur
    carrelage_bain_nor_1k.jpg    normales (OpenGL), joints en creux
    carrelage_bain_rough_1k.jpg  rugosité

L'image couvre 4 × 4 octogones de 10 cm (TUILES = 0,4 dans
salle_de_bain.py). Un cabochon carré, posé sur la pointe, occupe chaque
coin : quatre octogones voisins en forment un entier. Tons sourds, pour
que les ombres restent lisibles.
"""
import os

import numpy as np
from PIL import Image

TAILLE = 1024
SUR = 2
CARREAUX = 4            # octogones par côté de l'image
COIN = 0.21             # taille du cabochon (en fraction d'octogone)
JOINT = 0.014           # demi-largeur du joint
GRAINE = 11

BLANC = np.array([0.78, 0.77, 0.73])
CABOCHON = np.array([0.12, 0.27, 0.3])
JOINTS = np.array([0.46, 0.45, 0.42])

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(os.path.dirname(os.path.dirname(ICI)), "blender", "textures")


def bruit(n, echelle, rng):
    """Bruit doux et périodique (somme d'ondes), valeurs autour de 0."""
    y, x = np.mgrid[0:n, 0:n] / n
    b = np.zeros((n, n))
    for _ in range(12):
        fx, fy = rng.integers(1, echelle + 1, 2)
        ph = rng.uniform(0, 2 * np.pi)
        b += np.sin(2 * np.pi * (fx * x + fy * y) + ph) / max(fx, fy)
    return b / np.abs(b).max()


def main():
    rng = np.random.default_rng(GRAINE)
    n = TAILLE * SUR
    y, x = np.mgrid[0:n, 0:n] / n * CARREAUX
    iu, iv = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - iu, y - iv
    du, dv = np.minimum(u, 1 - u), np.minimum(v, 1 - v)
    diag = du + dv                         # distance « en losange » au coin
    cabochon = diag < COIN
    # Joints : le bord du cabochon (diagonale) et les côtés droits de l'octogone.
    joint = (np.abs(diag - COIN) < JOINT * 1.41) | ((np.minimum(du, dv) < JOINT) & ~cabochon)
    coul = np.where(cabochon[..., None], CABOCHON, BLANC)
    # Chaque carreau a sa nuance (cuisson), un léger bruit, un peu de patine.
    teinte = 1 + 0.035 * rng.standard_normal((CARREAUX, CARREAUX))
    coul = coul * np.where(cabochon, 1.0, teinte[iv % CARREAUX, iu % CARREAUX])[..., None]
    coul *= (1 + 0.05 * bruit(n, 6, rng))[..., None]
    coul *= (1 + 0.02 * rng.standard_normal((n, n)))[..., None]
    coul[joint] = JOINTS * (1 + 0.08 * bruit(n, 12, rng))[joint][..., None]
    coul = np.clip(coul, 0, 1)

    h = np.where(joint, 0.0, 1.0) + 0.02 * bruit(n, 10, rng)
    gy, gx = np.gradient(h)
    force = 6.0
    nrm = np.stack([-gx * force, gy * force, np.ones_like(h)], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    rough = np.where(joint, 0.9, np.where(cabochon, 0.3, 0.38) + 0.06 * bruit(n, 8, rng))

    def ecrire(nom, img):
        im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
        im = im.resize((TAILLE, TAILLE), Image.LANCZOS)
        chemin = os.path.join(SORTIE, f"carrelage_bain_{nom}_1k.jpg")
        im.save(chemin, quality=92)
        print("écrit :", chemin)

    ecrire("diff", coul)                    # teintes choisies à l'écran (sRGB)
    ecrire("nor", nrm * 0.5 + 0.5)
    ecrire("rough", rough)


if __name__ == "__main__":
    main()
