"""Monte la bande-annonce à partir des morceaux filmés (docs/video/morceaux/*.ogv).

    python tools/video/bande_annonce.py docs/video/ma_bande_annonce.mp4

Les plans et les sons sont choisis dans montage_bande_annonce.py. Ici, on les
fabrique : extraits, dessins de l'ombre, cartons écrits avec la police du titre, mixage.
"""
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import imageio_ffmpeg
import numpy as np
import soundfile as sf
from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MORCEAUX = os.path.join(REPO, "docs", "video", "morceaux")
PRISES = os.path.join(REPO, "docs", "video", "prises")
SONS = os.path.join(REPO, "assets", "audio")
POLICE = os.path.join(REPO, "assets", "polices", "LoveYaLikeASister.ttf")
FF = imageio_ffmpeg.get_ffmpeg_exe()
L, H, IPS, SR = 1280, 720, 30, 48000
# Les bandes noires des cinématiques, sur tous les plans : elles cachent aussi
# les touches affichées en bas de l'écran pendant le jeu.
BANDE = 0.118
# Ce que l'ombre imagine (scripts/ombre/pensee_dessin.gd), tel que le jeu l'affiche :
# où est chaque feuille sur la capture, et les états de chaque dessin.
PLANCHE = os.path.join(REPO, "docs", "screens", "2026-12-24_pensees_douze_dessins.png")
COLONNES = [(19, 521), (558, 1063), (1099, 1601), (1637, 2143)]
RANGS = [(9, 325), (344, 661), (681, 997)]
DESSINS = {"bras": (0, (0, 1)), "seau": (0, (2, 3)), "miroir": (1, (0,)), "etirer": (1, (1,)),
           "pouf": (1, (2, 3)), "antenne": (2, (0, 1)), "porte": (2, (2, 3))}


def ff(*args):
    subprocess.run([FF, "-y", "-loglevel", "error", "-threads", "2", *map(str, args)], check=True)


def carton(texte, chemin, corps=74, sous="", noms="", logo="", pied=0.52):
    """Le texte dans une flaque de lumière, avec son ombre couchée devant lui.
    La fiche de fin a en plus les noms, un logo (sur fond transparent, passé dans
    la couleur du texte) et une ligne en petit."""
    y, x = np.mgrid[0:H, 0:L].astype(np.float32)
    lueur = np.exp(-(((x - L / 2) / (L * 0.36)) ** 2 + ((y - H * 0.5) / (H * 0.3)) ** 2))
    fond = np.stack([lueur * c + 4 for c in (74, 54, 34)], 2)
    img = Image.fromarray(np.clip(fond, 0, 255).astype(np.uint8))
    police = ImageFont.truetype(POLICE, corps)
    masque = Image.new("L", (L, H), 0)
    d = ImageDraw.Draw(masque)
    pied *= H
    d.text((L / 2, pied), texte, font=police, fill=255, anchor="ms")
    # L'ombre : le texte retourné sous sa base, étiré et penché vers nous.
    etire, penche = 1.25, 0.42
    ombre = masque.transform((L, H), Image.AFFINE,
                             (1, -penche, penche * pied, 0, -1 / etire, pied + pied / etire), Image.BICUBIC)
    ombre = ombre.filter(ImageFilter.GaussianBlur(3))
    force = np.clip(1.0 - (y - pied) / (H * 0.3), 0, 1) * 0.85 * (y > pied - 4)
    ombre = Image.fromarray((np.asarray(ombre) * force).astype(np.uint8))
    img.paste((2, 2, 5), (0, 0), ombre)
    img.paste((239, 230, 210), (0, 0), masque)
    d = ImageDraw.Draw(img)
    if noms:
        d.text((L / 2, H * 0.49), noms, font=ImageFont.truetype(POLICE, 38), fill=(239, 230, 210), anchor="ms")
    if logo:
        forme = Image.open(os.path.join(REPO, logo)).convert("RGBA").getchannel("A")
        forme = forme.resize((300, round(300 * forme.height / forme.width)), Image.LANCZOS)
        img.paste((239, 230, 210), ((L - forme.width) // 2, round(H * 0.6)), forme)
    if sous:
        d.text((L / 2, H * 0.9), sous, font=ImageFont.truetype(POLICE, 24), fill=(150, 140, 122), anchor="ms")
    img.save(chemin)


def feuilles(nom):
    """Les états d'un dessin de l'ombre, découpés dans la capture du jeu, sans le fond."""
    rang, cols = DESSINS[nom]
    planche = Image.open(PLANCHE).convert("RGB")
    y0, y1 = RANGS[rang]
    images = []
    for c in cols:
        x0, x1 = COLONNES[c]
        f = planche.crop((x0 - 8, max(0, y0 - 8), x1 + 8, y1 + 8))
        vide = f.copy()
        for coin in ((0, 0), (f.width - 1, 0), (0, f.height - 1), (f.width - 1, f.height - 1)):
            ImageDraw.floodfill(vide, coin, (255, 0, 255), thresh=70)
        dehors = (np.asarray(vide) == (255, 0, 255)).all(2)
        f = f.convert("RGBA")
        f.putalpha(Image.fromarray(np.where(dehors, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)))
        images.append(f.resize((820, round(820 * f.height / f.width)), Image.LANCZOS))
    return images


def dessin(nom, duree, fond, sortie, copies):
    """Un dessin de l'ombre, qui claque sur l'image floue de ce qui va suivre."""
    source, instant = fond
    ou = ["-i", os.path.join(PRISES, instant, "0000.jpg")] if source == "prise" else ["-ss", str(instant), "-i", copies[source]]
    brut = subprocess.run([FF, "-v", "error", *ou, "-frames:v", "1", "-vf", f"scale={L}:{H}",
                           "-pix_fmt", "rgb24", "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
    flou = Image.frombytes("RGB", (L, H), brut).filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.42))
    etats = feuilles(nom)
    n = round(duree * IPS)
    film = subprocess.Popen([FF, "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{L}x{H}", "-r", str(IPS), "-i", "-",
                             "-vf", filtre(duree, {}), "-c:v", "libx264", "-preset", "veryfast", "-crf", "17", sortie], stdin=subprocess.PIPE)
    for i in range(n):
        e = min(int(i / n * len(etats) * 1.12), len(etats) - 1) if len(etats) > 1 else 0
        debut = 0 if e == 0 else next(j for j in range(n) if min(int(j / n * len(etats) * 1.12), len(etats) - 1) == e)
        k = (i - debut) / 4.0       # elle arrive en quatre images, un peu trop grande, et se pose
        taille = (0.8 + 0.25 * k if k < 1 else 1.05 - 0.05 * min(1.0, k - 1)) if e == 0 else 1.05 - 0.05 * min(1.0, k)
        f = etats[e].rotate((-1.6, 1.2)[e % 2], Image.BICUBIC, expand=True)
        f = f.resize((round(f.width * taille), round(f.height * taille)), Image.BILINEAR)
        img = flou.copy()
        x, y = (L - f.width) // 2, (H - f.height) // 2
        ombre = f.getchannel("A").filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.7))
        img.paste((0, 0, 0), (x + 14, y + 18), ombre)
        img.paste(f, (x, y), f)
        film.stdin.write(img.tobytes())
    film.stdin.close()
    if film.wait():
        raise RuntimeError(f"dessin {nom}")


def filtre(duree, o):
    f = []
    if o.get("zoom"):
        x, y, k = o["zoom"]
        n = max(1, int(duree * IPS) - 1)
        z = f"(1+{k - 1:.4f}*on/{n})"
        f.append(f"scale={2 * L}:{2 * H}:flags=lanczos,zoompan=z='{z}':x='(iw-iw/zoom)*{x}':y='(ih-ih/zoom)*{y}':d=1:s={L}x{H}:fps={IPS}")
    else:
        f.append(f"scale={L}:{H}:flags=lanczos")
    if o.get("lumiere"):
        f.append(f"eq=gamma={o['lumiere']}")
    b = int(H * BANDE)
    if o.get("bandes", True):
        f.append(f"drawbox=0:0:{L}:{b}:black:fill,drawbox=0:{H - b}:{L}:{b}:black:fill")
    if o.get("entre"):
        f.append(f"fade=in:st=0:d={o['entre']}")
    if o.get("blanc"):
        f.append(f"fade=in:st=0:d={o['blanc']}:color=white")
    if o.get("sort"):
        f.append(f"fade=out:st={duree - o['sort']:.3f}:d={o['sort']}")
    return ",".join(f) + ",format=yuv420p,setsar=1"


def fabriquer(k, plan, dossier, copies):
    """Le plan k, en .mp4 muet ; rend le chemin de son son capté, ou None."""
    source, debut, duree, o = plan
    sortie = os.path.join(dossier, f"{k:03d}.mp4")
    code = ["-an", "-r", IPS, "-frames:v", round(duree * IPS), "-c:v", "libx264", "-preset", "veryfast", "-crf", "17", sortie]
    if source == "":
        image = os.path.join(dossier, f"{k:03d}.png")
        if o.get("eteint"):
            Image.new("RGB", (L, H)).save(image)
        else:
            carton(debut, image, **{c: o[c] for c in ("corps", "sous", "noms", "logo", "pied") if c in o})
        o = {"entre": 0.35, "sort": 0.35, **o}
        o["zoom"] = (0.5, 0.45, 1.05)
        ff("-loop", 1, "-framerate", IPS, "-t", duree + 0.2, "-i", image, "-vf", filtre(duree, o), *code)
        return None
    if source == "dessin":
        dessin(debut, duree, o["fond"], sortie, copies)
        return None
    v = o.get("vite", 1.0)
    jpg = "scale=in_range=full:out_range=limited,format=yuv420p,tpad=stop_mode=clone:stop=30,"
    if source in FILMS:
        ff("-framerate", IPS, "-start_number", round((debut - FILMS[source]) * IPS), "-t", duree * v + 0.2, "-i", os.path.join(PRISES, source, "%04d.jpg"),
           "-vf", f"{jpg}setpts=(PTS-STARTPTS)/{v},fps={IPS}," + filtre(duree, o), *code)
    elif o.get("prise"):        # les JPG ont une autre échelle de noirs ; si le plan est plus long, la dernière image tient
        ff("-framerate", IPS, "-i", os.path.join(PRISES, o["prise"], "%04d.jpg"), "-vf", jpg + filtre(duree, o), *code)
    else:
        ff("-ss", debut, "-t", duree * v + 0.2, "-i", copies[source], "-vf", f"setpts=(PTS-STARTPTS)/{v},fps={IPS}," + filtre(duree, o), *code)
    if o.get("son"):
        son = os.path.join(dossier, f"{k:03d}.wav")
        de, depuis = o.get("son_de", (source, debut))
        ff("-ss", depuis, "-t", duree, "-i", copies[de], "-vn", "-ac", 2, "-ar", SR, son)
        return son
    return None


def lire(chemin, debut=0.0, duree=None):
    y, sr = sf.read(chemin, always_2d=True, dtype="float32")
    y = y[int(debut * sr):None if duree is None else int((debut + duree) * sr)]
    y = np.repeat(y, 2, 1) if y.shape[1] == 1 else y[:, :2]
    if sr != SR:
        n = int(len(y) * SR / sr)
        x = np.linspace(0, len(y) - 1, n)
        y = np.stack([np.interp(x, np.arange(len(y)), y[:, c]) for c in (0, 1)], 1).astype(np.float32)
    return y


def poser(mix, y, instant, db, entre=0.01, sort=0.05, monte=0.0):
    """`monte` : de combien de dB le son grandit, du début à la fin."""
    y = y * 10 ** ((db + monte * np.linspace(0, 1, len(y), dtype=np.float32)[:, None]) / 20)
    a, b = min(int(entre * SR), len(y) // 2), min(int(sort * SR), len(y) // 2)
    y[:a] *= np.linspace(0, 1, a)[:, None]
    y[len(y) - b:] *= np.linspace(1, 0, b)[:, None]
    i = int(instant * SR)
    n = min(len(y), len(mix) - i)
    if n > 0:
        mix[i:i + n] += y[:n]


def main():
    global FILMS
    from montage_bande_annonce import FILMS, MONTAGE, pistes     # le montage, à côté
    sortie = sys.argv[1]
    copies = {m: os.path.join(MORCEAUX, m + ".mp4") for m in ({p[0] for p in MONTAGE} | {p[3]["son_de"][0] for p in MONTAGE if "son_de" in p[3]}) - {"", "dessin"} - set(FILMS)}
    for m, c in copies.items():
        ogv = os.path.join(MORCEAUX, m + ".ogv")
        if not os.path.exists(c) or os.path.getmtime(c) < os.path.getmtime(ogv):
            ff("-i", ogv, "-c:v", "libx264", "-preset", "veryfast", "-crf", "15", "-g", "15", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", c)
    with tempfile.TemporaryDirectory() as dossier:
        with ThreadPoolExecutor(2) as ex:
            captes = list(ex.map(lambda a: fabriquer(a[0], a[1], dossier, copies), enumerate(MONTAGE)))
        debuts = np.cumsum([0.0] + [round(p[2] * IPS) / IPS for p in MONTAGE])
        mix = np.zeros((int(debuts[-1] * SR), 2), np.float32)
        for k, son in enumerate(captes):
            if son:
                poser(mix, lire(son), debuts[k], 20 * np.log10(MONTAGE[k][3]["son"]), 0.04, 0.12)
        reperes = {p[3]["nom"]: debuts[k] for k, p in enumerate(MONTAGE) if "nom" in p[3]}
        for fichier, instant, db, r in pistes(reperes, debuts[-1]):
            y = lire(os.path.join(SONS, fichier), r.get("debut", 0.0), r.get("duree"))
            poser(mix, y, instant, db, r.get("entre", 0.01), r.get("sort", 0.05), r.get("monte", 0.0))
        son = os.path.join(dossier, "mix.wav")
        sf.write(son, mix, SR, subtype="FLOAT")
        liste = os.path.join(dossier, "liste.txt")
        with open(liste, "w") as f:
            f.writelines(f"file '{k:03d}.mp4'\n" for k in range(len(MONTAGE)))
        ff("-f", "concat", "-safe", 0, "-i", liste, "-i", son, "-map", "0:v", "-map", "1:a",
           "-af", "loudnorm=I=-16:TP=-2:LRA=14,aresample=48000,alimiter=limit=0.79:level=disabled", "-c:v", "libx264", "-preset", "medium", "-crf", "19",
           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", sortie)
    print(sortie, f"{debuts[-1]:.1f} s,", round(os.path.getsize(sortie) / 1e6, 1), "Mo")
    for nom, t in reperes.items():
        print(f"  {t:5.1f} s  {nom}")


if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    main()
