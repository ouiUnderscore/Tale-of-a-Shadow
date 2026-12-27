"""Prépare les sons choisis à l'écoute le 25/12/2026 et les range dans assets/audio.

    python tools/audio/sons_choisis.py [nom ...]

- Télécharge l'extrait HQ de chaque son (Freesound) s'il n'est pas déjà dans
  sons_a_ecouter/bruts/ (hors du dépôt). Clé : ~/.freesound.
- Garde le passage entendu sur la page d'écoute, le met au volume du jeu, et
  prépare les boucles (la fin fondue dans le début : on n'entend pas la couture).
- Affiche le volume obtenu et la ligne de CREDITS.md.
"""
import json, os, sys, urllib.request

import numpy as np
import soundfile as sf

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BRUTS = os.path.join(REPO, "sons_a_ecouter", "bruts")
COUP, BOUCLE, FOND, MUSIQUE, PAS = "coup", "boucle", "fond", "musique", "pas"
# Volume visé (dB, moyenne des passages forts) : celui des sons qu'ils remplacent.
CIBLE = {COUP: -16.0, PAS: -16.0, BOUCLE: -22.0, FOND: -24.0, MUSIQUE: -20.0}

# fichier : (identifiant Freesound, genre[, réglages])
#   silence : s de silence avant que la musique reprenne
#   duree   : on ne garde que le début (la porte du placard se refermait ensuite)
#   coupe   : s ôtées à la fin (un bruit de main sur le micro)
#   serre   : les silences au milieu sont ôtés (la boucle s'entend tant qu'on pousse)
#   debut   : où commence le passage entendu sur la page (sinon, retrouvé tout seul)
#   fondu   : s de fondu à la fin d'un coup
#   large   : gardé en stéréo et compressé (un son qui n'est pas placé dans la pièce)
SONS = {
    "effets/pas": (514146, PAS), "effets/atterrissage_humain": (422857, COUP),
    "effets/saut_flaque": (751342, COUP), "effets/atterrissage_flaque": (167075, COUP),
    "effets/transformation_monte": (750391, COUP), "effets/transformation_retombe": (319418, COUP),
    "effets/etirer": (631739, BOUCLE), "effets/accroche": (523687, COUP), "effets/refus": (885398, COUP),
    "effets/disparition": (541035, COUP), "effets/morceau": (848208, COUP),
    "ambiance/glouglou": (194454, FOND), "ambiance/maison_nuit": (346641, FOND, {"coupe": 1.6}), "ambiance/cave": (454170, FOND),
    "effets/fusible": (141581, COUP), "effets/verrou": (734641, COUP), "effets/porte_grince": (590947, COUP),
    "effets/meuble": (832998, BOUCLE), "effets/chute_metal": (213124, COUP),
    "effets/tele_zapping": (335205, COUP), "ambiance/tele_film": (741187, MUSIQUE, {"silence": 0.6}),
    "ambiance/tele_dessin": (650939, MUSIQUE, {"silence": 0.4}), "ambiance/tele_meteo": (659889, MUSIQUE, {"silence": 0.0}),
    "ambiance/tele_neige": (523542, FOND), "effets/frigo": (452636, COUP), "effets/placard": (509108, COUP, {"duree": 2.4}),
    "effets/seau": (565967, BOUCLE, {"serre": True}), "ambiance/fuite": (146346, FOND), "effets/roule": (389687, BOUCLE),
    "effets/projecteur": (338083, COUP), "effets/rafale": (146932, COUP), "effets/portillon": (683012, BOUCLE),
    "effets/balancoire": (60610, BOUCLE), "effets/menu_choix": (476840, COUP), "effets/menu_valide": (166322, COUP),
    "musique/maison": (369405, MUSIQUE, {"silence": 5.0}), "musique/cave": (753583, MUSIQUE, {"silence": 3.0}),
    "musique/jardin": (610534, MUSIQUE, {"silence": 1.0}), "musique/fin": (546087, MUSIQUE, {"silence": 2.0}),
    # Deuxième page : les derniers sons fabriqués, et l'eau du robinet.
    "effets/elan": (494791, COUP, {"debut": 0.14, "duree": 0.43}), "effets/saut_humain": (493424, COUP, {"debut": 0.27, "duree": 0.32}),
    "effets/action_cle": (560156, COUP, {"debut": 0.0, "duree": 3.95, "fondu": 1.2, "large": True}),
    "effets/tonnerre_loin": (581124, COUP, {"debut": 0.46, "duree": 6.86, "fondu": 2.5, "large": True}),
    "effets/separation": (877689, COUP, {"debut": 0.0, "duree": 2.05, "fondu": 0.8, "large": True}),
    "ambiance/robinet_coule": (771248, FOND, {"debut": 2.47, "duree": 16.5}),
    # Sans son début presque muet : il part au contact, au ralenti.
    "effets/livres_glissent": (683411, COUP, {"debut": 0.18}),
    # L'ouverture du jeu (27/12).
    "effets/ouverture_lampe": (557509, COUP, {"debut": 0.0, "duree": 0.3, "fondu": 0.08}), "effets/ouverture_crache": (88459, COUP, {"debut": 1.39, "duree": 0.46, "fondu": 0.12}),
    "effets/ouverture_rebond": (618961, COUP, {"debut": 0.0, "duree": 0.34, "fondu": 0.1}), "effets/ouverture_lettres": (245922, COUP, {"debut": 0.1, "duree": 0.91, "fondu": 0.3}),
    "effets/ouverture_chute": (805083, COUP, {"debut": 0.0, "duree": 1.03, "fondu": 0.35}),
    "effets/ouverture_hop": (882262, COUP, {"debut": 0.0, "duree": 0.12}), "effets/ouverture_mot": (810764, COUP, {"debut": 0.38, "duree": 0.17}),
    "musique/ouverture": (381531, MUSIQUE, {"silence": 2.0}),
}
H = 1024


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-9))


def fiche(ident):
    """L'extrait HQ et sa fiche, gardés à côté."""
    os.makedirs(BRUTS, exist_ok=True)
    son, infos = (os.path.join(BRUTS, f"{ident}.{e}") for e in ("mp3", "json"))
    if not os.path.exists(infos) or not os.path.exists(son):
        cle = [l.split("=", 1)[1].strip() for l in open(os.path.expanduser("~/.freesound")) if l.startswith("cle=")][0]
        tete = {"User-Agent": "Mozilla/5.0", "Authorization": "Token " + cle}
        url = f"https://freesound.org/apiv2/sounds/{ident}/?fields=id,name,username,license,url,previews"
        f = json.load(urllib.request.urlopen(urllib.request.Request(url, headers=tete), timeout=40))
        if not os.path.exists(son):
            r = urllib.request.Request(f["previews"]["preview-hq-mp3"], headers={"User-Agent": "Mozilla/5.0"})
            open(son, "wb").write(urllib.request.urlopen(r, timeout=90).read())
        json.dump(f, open(infos, "w", encoding="utf8"), ensure_ascii=False)
    return son, json.load(open(infos, encoding="utf8"))


def enveloppe(m):
    n = max(1, len(m) // H)
    return db(np.array([np.sqrt(np.mean(m[i * H:(i + 1) * H] ** 2) + 1e-18) for i in range(n)]))


def niveau(z):
    e = enveloppe(z if z.ndim == 1 else z.mean(1))
    vif = e[e > e.max() - 20]
    return 10 * np.log10(np.mean(10 ** (vif / 10)))


def au_volume(z, cible):
    """Au volume `cible` ; les crêtes sont arrondies, de 6 dB au plus."""
    g = min(cible - niveau(z), 5 - db(np.abs(z).max()))
    z = z * 10 ** (g / 20)
    a = np.abs(z)
    fort = a > 0.6
    z[fort] = np.sign(z[fort]) * (0.6 + 0.3 * np.tanh((a[fort] - 0.6) / 0.3))
    return z


def passage(m, sr, genre):
    """Début et fin du passage gardé (le même que sur la page d'écoute)."""
    e = enveloppe(m)
    actif = np.where(e > e.max() - 38)[0]
    i0, i1 = max(0, actif[0] * H - int(0.03 * sr)), min(len(m), actif[-1] * H + int(0.25 * sr))
    if genre == COUP:
        return i0, min(i1, i0 + 5 * sr)
    long = 15 * sr
    if genre == BOUCLE and i1 - i0 > long:
        notes = []
        for s in range(i0, i1 - long, sr):
            w = e[s // H:(s + long) // H]
            notes.append((np.median(w) - 0.8 * np.std(w), s))
        i0 = max(notes)[1]
        i1 = i0 + long
    return i0, i1


def boucler(z, sr, fondu):
    """La fin se fond dans le début : z reprend sans couture."""
    n = min(int(fondu * sr), len(z) // 4)
    x = np.linspace(0, np.pi / 2, n)[:, None]
    tete = z[:n] * np.sin(x) + z[-n:] * np.cos(x)
    return np.concatenate([tete, z[n:-n]])


def sans_silences(z, sr):
    """Les passages où l'on entend quelque chose, mis bout à bout."""
    e = enveloppe(z.mean(1))
    vif = np.convolve(e > e.max() - 34, np.ones(9), "same") > 0
    n, sortie, i = int(0.05 * sr), None, 0
    while i < len(vif):
        if not vif[i]:
            i += 1
            continue
        j = i
        while j < len(vif) and vif[j]:
            j += 1
        bout = z[i * H:j * H]
        if len(bout) > 4 * n:
            if sortie is None:
                sortie = bout
            else:
                x = np.linspace(0, np.pi / 2, n)[:, None]
                sortie = np.concatenate([sortie[:-n], sortie[-n:] * np.cos(x) + bout[:n] * np.sin(x), bout[n:]])
        i = j
    return sortie


def bords(z, sr, monte, descend):
    a, b = min(int(monte * sr), len(z) // 3), min(int(descend * sr), len(z) // 3)
    z[:a] *= np.linspace(0, 1, a)[:, None]
    z[-b:] *= np.linspace(1, 0, b)[:, None]
    return z


def decouper_les_pas(y, sr, combien=6):
    """Un pas par morceau : les attaques les plus nettes, bien séparées."""
    m = y.mean(1)
    h = 256
    e = np.array([np.sqrt(np.mean(m[i:i + h] ** 2)) for i in range(0, len(m) - h, h)])
    pas = []
    for k in np.argsort(-e):
        if all(abs(k - q) * h > 0.28 * sr for q in pas):
            pas.append(int(k))
        if len(pas) == combien + 2:
            break
    gardes = sorted(pas, key=lambda k: abs(db(e[k]) - np.median(db(e[pas]))))[:combien]      # ni le plus fort ni le plus faible
    return [y[max(0, k * h - int(0.05 * sr)):k * h + int(0.24 * sr)].copy() for k in sorted(gardes)]


def ecrire(cible, z, sr):
    chemin = os.path.join(REPO, "assets", "audio", cible)
    if cible.endswith(".wav"):
        sf.write(chemin, z, sr, subtype="PCM_16")
        return
    # Par morceaux : libsndfile plante (sans message) sur un gros bloc Vorbis.
    with sf.SoundFile(chemin, "w", sr, z.shape[1], format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(z), 8192):
            f.write(np.ascontiguousarray(z[i:i + 8192], dtype=np.float32))


def main():
    choisis = sys.argv[1:]
    lignes = []
    for nom, (ident, genre, *reste) in SONS.items():
        if choisis and nom.split("/")[1] not in choisis:
            continue
        reglages = reste[0] if reste else {}
        son, f = fiche(ident)
        y, sr = sf.read(son, always_2d=True, dtype="float64")
        if genre in (COUP, BOUCLE, PAS) and not reglages.get("large"):
            y = y.mean(1, keepdims=True)        # placé dans la pièce : une seule voie
        if genre == PAS:
            for k, z in enumerate(decouper_les_pas(y, sr), 1):
                z = bords(au_volume(z, CIBLE[genre]), sr, 0.004, 0.08)
                ecrire(f"{nom}_{k}.wav", z, sr)
                print(f"{nom}_{k}.wav {len(z) / sr:.2f} s, {niveau(z):.0f} dB")
        else:
            i0, i1 = passage(y.mean(1), sr, genre)
            if "debut" in reglages:
                i0, i1 = int(reglages["debut"] * sr), len(y)
            i1 = min(i1 - int(reglages.get("coupe", 0.0) * sr), i0 + int(reglages.get("duree", 1e4) * sr))
            z = y[i0:i1].copy()
            if reglages.get("serre"):
                z = sans_silences(z, sr)
            z = au_volume(z, CIBLE[genre])
            if genre == COUP:
                z = bords(z, sr, 0.003, reglages.get("fondu", 0.06))
            elif genre == MUSIQUE:
                silence = reglages.get("silence", 0.0)
                z = bords(z, sr, 0.01, 1.5 if silence else 0.01)
                z = np.concatenate([z, np.zeros((int(silence * sr), z.shape[1]))])
            else:
                z = boucler(z, sr, 1.5 if genre == FOND else 0.25)
            cible = nom + (".wav" if genre == COUP and not reglages.get("large") else ".ogg")
            ecrire(cible, z, sr)
            parts = enveloppe(z.mean(1))
            s = [round(float(np.max(parts[int(k * sr / H):int((k + 1) * sr / H) + 1]))) for k in range(0, int(len(z) / sr), max(1, int(len(z) / sr / 16)))]
            print(f"{cible} {len(z) / sr:.1f} s, {niveau(z):.0f} dB", s if genre != MUSIQUE else "")
        lic = "CC0" if "zero" in f["license"] else "CC-BY " + ("4.0" if "4.0" in f["license"] else "3.0")
        ext = "_1.wav` à `_6.wav" if genre == PAS else (".wav" if genre == COUP and not reglages.get("large") else ".ogg")
        lignes.append(f"| `assets/audio/{nom}{ext}` | {f['name']} | {f['username']} | {f['url']} | {lic} |")
    print("\n".join(lignes))


if __name__ == "__main__":
    main()
