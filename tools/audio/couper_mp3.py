"""Coupe un MP3 sans le réencoder (aux limites de trames : aucune perte).

    python tools/audio/couper_mp3.py fichier.mp3 debut_s duree_s [sortie.mp3]

Sans sortie, remplace le fichier. MPEG-1/2/2.5 couche III ; les balises ID3
et l'en-tête Xing/Info (qui donnerait une mauvaise durée) sont retirés.
"""
import sys

DEBITS = {  # kbit/s, MPEG-1 puis MPEG-2/2.5, couche III
    1: [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320],
    2: [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160],
}
FREQS = {3: [44100, 48000, 32000], 2: [22050, 24000, 16000], 0: [11025, 12000, 8000]}


def trames(data):
    i = 0
    if data[:3] == b"ID3":
        taille = (data[6] << 21) | (data[7] << 14) | (data[8] << 7) | data[9]
        i = 10 + taille
    while i + 4 <= len(data):
        h = int.from_bytes(data[i:i + 4], "big")
        version = (h >> 19) & 3
        if (h >> 21) != 0x7FF or version == 1 or ((h >> 17) & 3) != 1:
            i += 1                                   # pas une trame : on resynchronise
            continue
        idx_debit, idx_freq = (h >> 12) & 15, (h >> 10) & 3
        if idx_debit in (0, 15) or idx_freq == 3:
            i += 1
            continue
        mpeg1 = version == 3
        debit = DEBITS[1 if mpeg1 else 2][idx_debit] * 1000
        freq = FREQS[version][idx_freq]
        echantillons = 1152 if mpeg1 else 576
        longueur = (144 if mpeg1 else 72) * debit // freq + ((h >> 9) & 1)
        yield i, longueur, echantillons / freq
        i += longueur


def couper(chemin, debut, duree, sortie=None):
    data = open(chemin, "rb").read()
    morceaux, t, n = [], 0.0, 0
    for i, longueur, d in trames(data):
        trame = data[i:i + longueur]
        if n == 0 and (b"Xing" in trame[:64] or b"Info" in trame[:64]):
            n += 1
            continue
        n += 1
        if debut <= t < debut + duree:
            morceaux.append(trame)
        t += d
    out = b"".join(morceaux)
    open(sortie or chemin, "wb").write(out)
    print(f"{chemin} : {t:.1f} s -> {duree:.1f} s ({len(data) // 1024} -> {len(out) // 1024} Ko)")


if __name__ == "__main__":
    a = sys.argv[1:]
    couper(a[0], float(a[1]), float(a[2]), a[3] if len(a) > 3 else None)
