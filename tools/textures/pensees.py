"""De l'encre sur du papier : les fonds des pensées de l'ombre, à partir des
rendus de tools/blender/pensees.py. La lumière est un lavis chaud, l'ombre un
lavis d'encre bleue, les objets un trait de plume ; le bord de la feuille se
perd dans le papier. Création du jeu, sans source externe.

  python tools/textures/pensees.py <dossier des rendus>

Écrit assets/pensees/<dessin>_1k.png.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PAPIER = np.array([0.945, 0.905, 0.81])
LUMIERE = np.array([0.985, 0.80, 0.42])
OMBRE = np.array([0.27, 0.28, 0.45])
ENCRE = np.array([0.09, 0.08, 0.16])


def flou(a, r):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im).astype(float) / 255


def bruit(h, l, maille, graine):
    """Un bruit doux, de 0 à 1, dont les taches font `maille` pixels."""
    r = np.random.default_rng(graine).random((h // maille + 3, l // maille + 3))
    im = Image.fromarray((r * 255).astype(np.uint8)).resize((l + maille, h + maille), Image.BICUBIC)
    return np.asarray(im)[:h, :l].astype(float) / 255


def trembler(a, force, graine):
    """Déplace un peu chaque point : une main, pas une règle."""
    h, l = a.shape[:2]
    y, x = np.mgrid[0:h, 0:l]
    dx = (bruit(h, l, 46, graine) - 0.5) * force * 2
    dy = (bruit(h, l, 46, graine + 1) - 0.5) * force * 2
    return a[np.clip(y + dy, 0, h - 1).astype(int), np.clip(x + dx, 0, l - 1).astype(int)]


def melange(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def encrer(dossier, nom):
    lum = np.asarray(Image.open(os.path.join(dossier, f"{nom}_lumiere.png")).convert("L")).astype(float) / 255
    formes = np.asarray(Image.open(os.path.join(dossier, f"{nom}_formes.png")).convert("RGB")).astype(float) / 255
    h, l = lum.shape
    lum = trembler(flou(lum, 1.2), 2.5, 1)
    formes = trembler(formes, 2.5, 1)
    eclaire = flou(np.clip((lum - 0.03) / 0.03, 0, 1), 1.3)
    grain, taches = bruit(h, l, 3, 3), bruit(h, l, 90, 5) * 0.6 + bruit(h, l, 30, 6) * 0.4
    # Le lavis de lumière, plus chaud près de la lampe.
    image = melange(np.broadcast_to(PAPIER, (h, l, 3)), LUMIERE, eclaire * np.clip(0.28 + 0.75 * lum + 0.2 * (taches - 0.5), 0, 0.85))
    # Le lavis d'ombre : il fait des taches, et fonce au bord, comme une eau qui sèche.
    bord = np.clip(flou(eclaire, 7) * (1 - eclaire) * 2.2, 0, 1)
    image = melange(image, OMBRE, (1 - eclaire) * np.clip(0.66 + 0.4 * (taches - 0.5) + 0.2 * bord + 0.1 * (grain - 0.5), 0, 0.95))
    # Ce que la coupe a tranché : un lavis clair, moins que le papier du tuyau dessiné par-dessus.
    chemin = os.path.join(dossier, f"{nom}_tranche.png")
    if os.path.exists(chemin):
        t = trembler(np.asarray(Image.open(chemin).convert("L")).astype(float) / 255, 2.5, 1)
        image = melange(image, PAPIER * 0.62 + OMBRE * 0.32, flou(t, 1.0) * 0.9)
    # La plume : un trait là où la forme change, plus ou moins appuyé.
    gx = np.abs(np.roll(formes, -1, 1) - np.roll(formes, 1, 1)).sum(-1)
    gy = np.abs(np.roll(formes, -1, 0) - np.roll(formes, 1, 0)).sum(-1)
    trait = np.clip((gx + gy - 0.05) / 0.12, 0, 1)
    trait = np.clip(flou(trait, 1.0) * 1.7, 0, 1) * np.clip(0.55 + 0.9 * bruit(h, l, 60, 8), 0, 1)
    image = melange(image, ENCRE, trait * 0.92)
    # La feuille : le dessin s'arrête en vagues, le papier en bords déchirés.
    y, x = np.mgrid[0:h, 0:l]
    marge = np.minimum(np.minimum(x, l - 1 - x), np.minimum(y, h - 1 - y)).astype(float)
    vague = 26 * bruit(h, l, 70, 11) + 9 * bruit(h, l, 17, 12)
    dessin = np.clip((marge - 34 - vague) / 7, 0, 1)
    papier = PAPIER * (0.97 + 0.05 * grain[..., None])
    image = melange(papier, image * (0.97 + 0.05 * grain[..., None]), flou(dessin, 1.5))
    dechire = np.clip((marge - 3 - 9 * bruit(h, l, 24, 14) - 3 * bruit(h, l, 5, 15)) / 1.5, 0, 1)
    image *= (1 - 0.16 * np.exp(-np.maximum(marge - 8, 0) / 7))[..., None]
    rgba = np.dstack([np.clip(image, 0, 1), dechire])
    sortie = os.path.join(REPO, "assets", "pensees", f"{nom}_1k.png")
    os.makedirs(os.path.dirname(sortie), exist_ok=True)
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").quantize(256, method=Image.Quantize.FASTOCTREE).save(sortie, optimize=True)
    print("ecrit", os.path.relpath(sortie, REPO))


if __name__ == "__main__":
    for f in sorted(glob.glob(os.path.join(sys.argv[1], "*_lumiere.png"))):
        encrer(sys.argv[1], os.path.basename(f)[:-len("_lumiere.png")])
