"""Importe un son Freesound dans le jeu, sous le nom qu'il attend.

    python tools/audio/importer_freesound.py <id> <chemin dans assets/audio> [--debut s] [--fin s]
    ex. python tools/audio/importer_freesound.py 125119 ambiance/orage.ogg

- Clé : ~/.freesound (lignes « cle=… », « client_id=… », et « jeton=… »
  quand l'autorisation OAuth a été donnée). Jamais dans le dépôt.
- Avec un jeton OAuth, on prend le fichier d'origine ; sinon l'extrait HQ
  (mp3 128 kbit/s) : à refaire plus tard avec le jeton.
- Conversion par soundfile : .ogg (Vorbis) pour les ambiances et la musique,
  .wav pour les effets courts ; --debut/--fin découpent.
- Affiche la ligne à mettre dans CREDITS.md (auteur, lien, licence).
"""
import io, json, os, sys, urllib.parse, urllib.request

import numpy as np
import soundfile as sf

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
API = "https://freesound.org/apiv2/"
LICENCES = {"publicdomain/zero/1.0": "CC0", "licenses/by/4.0": "CC-BY 4.0", "licenses/by/3.0": "CC-BY 3.0",
            "licenses/by-nc/4.0": "CC-BY-NC 4.0", "licenses/by-nc/3.0": "CC-BY-NC 3.0"}


def cles():
    d = {}
    for ligne in open(os.path.expanduser("~/.freesound"), encoding="utf-8"):
        if "=" in ligne:
            k, v = ligne.strip().split("=", 1)
            d[k] = v
    return d


def lire(url, jeton=None):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    if jeton:
        req.add_header("Authorization", "Bearer " + jeton)
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def main():
    args = sys.argv[1:]
    debut = fin = None
    if "--debut" in args:
        i = args.index("--debut"); debut = float(args[i + 1]); del args[i:i + 2]
    if "--fin" in args:
        i = args.index("--fin"); fin = float(args[i + 1]); del args[i:i + 2]
    ident, cible = args
    k = cles()
    fiche = json.loads(lire(API + f"sounds/{ident}/?" + urllib.parse.urlencode(
        {"fields": "id,name,username,license,type,previews,url", "token": k["cle"]})))
    origine = "extrait HQ"
    if k.get("jeton"):
        try:
            brut = lire(API + f"sounds/{ident}/download/", k["jeton"])
            origine = "original (" + fiche["type"] + ")"
        except Exception as e:
            print("original refusé (jeton expiré ?) :", e)
            brut = lire(fiche["previews"]["preview-hq-mp3"])
    else:
        brut = lire(fiche["previews"]["preview-hq-mp3"])
    try:
        y, sr = sf.read(io.BytesIO(brut), always_2d=True)
    except Exception:
        import librosa
        tmp = os.path.join(os.path.dirname(os.path.abspath(__file__)), "_tmp_import")
        open(tmp, "wb").write(brut)
        y, sr = librosa.load(tmp, sr=None, mono=False)
        os.remove(tmp)
        y = np.atleast_2d(y).T
    if debut is not None or fin is not None:
        y = y[int((debut or 0) * sr): int(fin * sr) if fin else None]
    chemin = os.path.join(REPO, "assets", "audio", cible)
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    if cible.endswith(".ogg"):
        # Par morceaux : libsndfile plante (sans message) sur un gros bloc Vorbis.
        with sf.SoundFile(chemin, "w", sr, y.shape[1], format="OGG", subtype="VORBIS") as f:
            for i in range(0, len(y), sr):
                f.write(np.ascontiguousarray(y[i:i + sr], dtype=np.float32))
    else:
        sf.write(chemin, y, sr, subtype="PCM_16")
    lic = next((v for c, v in LICENCES.items() if c in fiche["license"]), fiche["license"])
    print(f"{cible} : {fiche['name']} par {fiche['username']}, {origine}, {len(y) / sr:.1f} s")
    print(f"| `assets/audio/{cible}` | {fiche['name']} | {fiche['username']} | {fiche['url']} | {lic} |")


if __name__ == "__main__":
    main()
