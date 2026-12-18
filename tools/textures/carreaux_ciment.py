"""Fabrique la texture du sol de la cuisine : des carreaux de ciment.

Création du jeu, sans source externe. Lancer avec le Python du système
(numpy, Pillow) :   python tools/textures/carreaux_ciment.py

Écrit dans blender/textures/ (nomenclature Poly Haven) :
    carreaux_ciment_diff_1k.jpg   couleur
    carreaux_ciment_nor_1k.jpg    normales (OpenGL), joints en creux
    carreaux_ciment_rough_1k.jpg  rugosité

L'image couvre 2 × 2 carreaux de 20 cm (TUILES = 0,4 dans cuisine.py).
Chaque carreau porte un quart de rosace à chaque coin : quatre carreaux
voisins forment une rosace entière. Tons sourds, pour que les ombres
restent lisibles sur le sol même très éclairé.
"""
import os

import numpy as np
from PIL import Image

TAILLE = 1024           # pixels de l'image finale (2 × 2 carreaux)
SUR = 2                 # suréchantillonnage (bords lisses)
JOINT = 0.012           # demi-largeur du joint, en fraction de carreau
GRAINE = 7

FOND = np.array([0.80, 0.77, 0.70])     # blanc cassé
ARDOISE = np.array([0.33, 0.40, 0.45])  # bleu-gris
OCRE = np.array([0.66, 0.42, 0.30])     # rouge ocre passé
SABLE = np.array([0.72, 0.62, 0.45])
JOINTS = np.array([0.50, 0.47, 0.42])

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


def motif(u, v):
    """Couleur d'un carreau, u et v dans [0, 1]."""
    c = np.broadcast_to(FOND, u.shape + (3,)).copy()
    # Quarts de rosace aux quatre coins.
    du = np.minimum(u, 1 - u)
    dv = np.minimum(v, 1 - v)
    r = np.hypot(du, dv)
    c[r < 0.36] = SABLE
    c[r < 0.31] = ARDOISE
    pet = (r < 0.24) & (np.abs(du - dv) < 0.05 + 0.25 * (0.24 - r))
    c[pet] = OCRE
    c[r < 0.07] = OCRE
    # Au centre : un losange ocre bordé d'ardoise, et un point.
    l = np.abs(u - 0.5) + np.abs(v - 0.5)
    c[(l < 0.2) & (l > 0.16)] = ARDOISE
    c[l < 0.13] = OCRE
    c[np.hypot(u - 0.5, v - 0.5) < 0.04] = FOND
    # Filet le long des bords.
    bord = np.minimum(du, dv)
    c[(bord > 0.035) & (bord < 0.05) & (r > 0.36)] = ARDOISE
    return c


def main():
    rng = np.random.default_rng(GRAINE)
    n = TAILLE * SUR
    y, x = np.mgrid[0:n, 0:n] / n * 2      # 2 carreaux par côté
    iu, iv = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - iu, y - iv
    coul = motif(u, v)
    # Usure : chaque carreau un peu différent, taches douces, grain.
    teinte = 1 + 0.04 * rng.standard_normal((2, 2))
    coul *= teinte[iv, iu][..., None]
    coul *= (1 + 0.05 * bruit(n, 6, rng))[..., None]
    coul *= (1 + 0.025 * rng.standard_normal((n, n)))[..., None]
    joint = (np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) < JOINT)
    coul[joint] = JOINTS
    coul = np.clip(coul, 0, 1)

    # Relief : les joints en creux, une légère ondulation des carreaux.
    h = np.where(joint, 0.0, 1.0) + 0.02 * bruit(n, 10, rng)
    gy, gx = np.gradient(h)
    force = 6.0
    nrm = np.stack([-gx * force, gy * force, np.ones_like(h)], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    rough = np.where(joint, 0.9, 0.5 + 0.08 * bruit(n, 8, rng))

    def ecrire(nom, img):
        im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
        im = im.resize((TAILLE, TAILLE), Image.LANCZOS)
        chemin = os.path.join(SORTIE, f"carreaux_ciment_{nom}_1k.jpg")
        im.save(chemin, quality=92)
        print(chemin)

    ecrire("diff", coul)                    # teintes choisies à l'écran (sRGB)
    ecrire("nor", nrm * 0.5 + 0.5)
    ecrire("rough", rough)


if __name__ == "__main__":
    main()
