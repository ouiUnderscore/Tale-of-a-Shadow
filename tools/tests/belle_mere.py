"""Compare les photos du jour aux références : python belle_mere.py <neuves> <références> <pièce>
Sans référence, la photo du jour le devient. Pour accepter un changement voulu :
supprimer la référence et relancer."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

SEUIL = 14.0      # écart moyen d'un carré de 16 pixels (sur 255), après un léger flou ; la flaque qui ondule fait jusqu'à 11

neuves, refs, piece = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
refs.mkdir(parents=True, exist_ok=True)
(refs / ".gdignore").touch()


def lire(p):
    im = Image.open(p).convert("RGB")
    return im, np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)), float)


changees = 0
for p in sorted(neuves.glob(f"{piece}_*.png")):
    ref = refs / (p.stem + ".jpg")
    im, a = lire(p)
    if not ref.exists():
        im.save(ref, quality=92)
        print(f"NOUVELLE  {p.stem} : gardée comme référence")
        continue
    vieille, b = lire(ref)
    if a.shape != b.shape:
        print(f"CHANGÉ    {p.stem} : la taille n'est plus la même")
        changees += 1
        continue
    d = np.abs(a - b).mean(2)
    h, l = d.shape[0] // 16 * 16, d.shape[1] // 16 * 16
    carres = d[:h, :l].reshape(h // 16, 16, l // 16, 16).mean((1, 3))
    part = (carres > SEUIL).mean() * 100
    if part == 0:
        print(f"PAREIL    {p.stem} (écart au pire {carres.max():.1f})")
        continue
    changees += 1
    ecart = Image.fromarray(np.clip(d * 5, 0, 255).astype("uint8")).convert("RGB")
    planche = Image.new("RGB", (im.width * 3, im.height))
    for k, x in enumerate([vieille, im, ecart]):
        planche.paste(x, (im.width * k, 0))
    sortie = neuves / f"ecart_{p.stem}.jpg"
    planche.save(sortie, quality=88)
    print(f"CHANGÉ    {p.stem} : {part:.1f} % de l'image (avant, après, écart : {sortie})")
print(f"BELLE-MÈRE : {changees} vue(s) changée(s)")
