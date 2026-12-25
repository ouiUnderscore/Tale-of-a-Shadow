"""Sons provisoires de la chambre, synthétisés (aucun échantillon externe).

    python tools/audio/generer_sons.py             # seulement ce qui manque
    python tools/audio/generer_sons.py --refaire   # réécrit aussi les .wav présents

Écrit des WAV mono 16 bits dans assets/audio/. Chaque son peut être remplacé
par un vrai enregistrement du même nom (.wav, .ogg ou .mp3) : le jeu prend
le fichier qu'il trouve, voir scripts/audio/son.gd.
"""
import glob
import os
import sys
import wave

import numpy as np
from scipy import signal

SR = 44100
RACINE = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(7)


def t_(duree):
    return np.arange(int(duree * SR)) / SR


def bruit(n):
    return rng.standard_normal(n)


def passe_bande(x, bas, haut, ordre=2):
    sos = signal.butter(ordre, [bas, haut], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def passe_bas(x, f, ordre=2):
    return signal.sosfilt(signal.butter(ordre, f, fs=SR, output="sos"), x)


def passe_haut(x, f, ordre=2):
    return signal.sosfilt(signal.butter(ordre, f, btype="high", fs=SR, output="sos"), x)


def mode(t, f, decroissance, amp=1.0, phase=0.0):
    """Résonance amortie (partiel d'un objet frappé)."""
    return amp * np.sin(2 * np.pi * f * t + phase) * np.exp(-t / decroissance)


def piece(x, n):
    y = np.zeros(n)
    y[: min(n, len(x))] = x[:n]
    return y


def ajouter(dst, src, debut):
    i = int(debut * SR)
    j = min(len(dst), i + len(src))
    dst[i:j] += src[: j - i]


def normaliser(x, crete=0.89):
    x = x - np.mean(x)
    m = np.max(np.abs(x))
    return x * (crete / m) if m > 0 else x


def fondu(x, entree=0.002, sortie=0.02):
    n_in, n_out = int(entree * SR), int(sortie * SR)
    x = x.copy()
    if n_in:
        x[:n_in] *= np.linspace(0, 1, n_in)
    if n_out:
        x[-n_out:] *= np.linspace(1, 0, n_out)
    return x


def ecrire(nom, x, crete=0.89):
    """N'écrase pas un vrai son. Un .wav présent peut avoir été choisi à l'écoute
    (sons_choisis.py) : il n'est réécrit qu'avec --refaire."""
    # Variantes : « pas_3 » est remplacé dès qu'il existe un pas.mp3 ou pas_*.mp3.
    base = nom.rsplit("_", 1)[0] if nom.rsplit("_", 1)[-1].isdigit() else nom
    for ext in (".mp3", ".ogg") if "--refaire" in sys.argv else (".mp3", ".ogg", ".wav"):
        if glob.glob(os.path.join(RACINE, base + ext)) or glob.glob(os.path.join(RACINE, base + "_*" + ext)):
            print(f"{nom} : déjà remplacé ({ext}), ignoré")
            return
    chemin = os.path.join(RACINE, nom + ".wav")
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    pcm = (np.clip(normaliser(x, crete), -1, 1) * 32767).astype("<i2")
    with wave.open(chemin, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{chemin}  {len(x) / SR:.2f} s")


# --- Effets -----------------------------------------------------------------

def choc_livre(graine):
    """Livre cartonné qui tombe à plat sur du bois : claque + corps sourd."""
    r = np.random.default_rng(graine)
    t = t_(0.45)
    n = len(t)
    claque = passe_bande(bruit(n), 1800, 6000) * np.exp(-t / 0.006)
    corps = passe_bande(bruit(n), 120, 900) * np.exp(-t / 0.035)
    f0 = r.uniform(150, 210)
    res = (mode(t, f0, 0.07, 1.0) + mode(t, f0 * r.uniform(2.2, 2.6), 0.04, 0.5)
           + mode(t, r.uniform(900, 1300), 0.02, 0.25))
    pages = passe_bande(bruit(n), 2500, 9000) * np.exp(-((t - 0.012) / 0.02) ** 2) * 0.25
    x = 0.55 * claque + 1.0 * corps + 0.5 * res + pages
    return fondu(x, 0.0005, 0.08)


def glissement_livres():
    """Les livres glissent les uns sur les autres et basculent : frottement de
    couvertures, petits à-coups."""
    t = t_(0.9)
    n = len(t)
    env = np.clip(t / 0.08, 0, 1) * np.exp(-np.clip(t - 0.25, 0, None) / 0.22)
    grains = np.zeros(n)
    for _ in range(26):
        debut = rng.uniform(0.0, 0.6)
        i = int(debut * SR)
        g = np.exp(-np.arange(int(0.03 * SR)) / (0.006 * SR)) * rng.uniform(0.3, 1.0)
        grains[i:i + len(g)] += g[: n - i]
    frot = passe_bande(bruit(n), 700, 5000) * (0.35 + grains)
    sourd = passe_bande(bruit(n), 80, 400) * grains * 0.6
    return fondu((frot + sourd) * env, 0.004, 0.1)


def elan():
    """Souffle de tissu quand l'esprit se jette sur la pile."""
    t = t_(0.5)
    n = len(t)
    env = np.sin(np.pi * np.clip(t / 0.42, 0, 1)) ** 2
    souffle = passe_bande(bruit(n), 250, 1800) * env
    # Le filtre monte avec le geste : on mélange une version plus aiguë en fin.
    aigu = passe_bande(bruit(n), 1200, 4000) * env * np.clip(t / 0.4, 0, 1)
    return fondu(souffle + 0.5 * aigu, 0.01, 0.05)


def choc_lampe():
    """Lampe de bureau en métal qui frappe le parquet : clang inharmonique,
    rebond, cliquetis de l'abat-jour et de l'ampoule."""
    t = t_(1.8)
    n = len(t)
    x = np.zeros(n)

    def clang(force, graine):
        r = np.random.default_rng(graine)
        y = passe_bande(bruit(n), 100, 700) * np.exp(-t / 0.03) * 1.2   # coup sur le bois
        y += passe_bande(bruit(n), 3000, 9000) * np.exp(-t / 0.004) * 0.6
        for f, d, a in [(412, 0.9, 1.0), (1063, 0.6, 0.7), (1877, 0.45, 0.55),
                        (2954, 0.3, 0.4), (4410, 0.18, 0.3), (6120, 0.1, 0.2)]:
            f *= r.uniform(0.97, 1.03)
            y += mode(t, f, d, a * 0.5, r.uniform(0, 6.28))
        return y * force

    ajouter(x, clang(1.0, 1), 0.0)
    ajouter(x, clang(0.45, 2), 0.14)                                 # rebond
    for _ in range(9):                                               # ampoule, vis
        d = rng.uniform(0.02, 0.5)
        ti = t_(0.12)
        ajouter(x, mode(ti, rng.uniform(4500, 9000), 0.02, rng.uniform(0.1, 0.3)), d)
    return fondu(x, 0.0005, 0.3)


def gresillement():
    """L'ampoule grésille au sol (quatre coupures, comme la lumière)."""
    t = t_(0.5)
    n = len(t)
    buzz = sum(np.sin(2 * np.pi * 100 * k * t) / k for k in range(1, 14))
    buzz = passe_bande(buzz, 150, 5000)
    porte = np.zeros(n)
    for k in range(4):
        i, j = int(k * 0.1 * SR), int((k * 0.1 + 0.04) * SR)
        porte[i:j] = 1.0
    porte = passe_bas(porte, 300)
    craque = np.zeros(n)
    for _ in range(40):
        i = int(rng.uniform(0, 0.42) * SR)
        craque[i] = rng.uniform(-1, 1)
    craque = passe_haut(craque, 2000) * 6
    return fondu((buzz * 0.4 + craque) * porte, 0.002, 0.04)


def cloche(t, f, d, amp=1.0):
    """Note de boîte à musique / célesta (partiels de lame métallique)."""
    return amp * (mode(t, f, d) + mode(t, f * 2.76, d * 0.35, 0.35) + mode(t, f * 5.4, d * 0.15, 0.12)
                  + mode(t, f * 1.003, d, 0.6))


def action_cle():
    """Ponctuation de l'action clé : souffle inversé qui monte, coup sourd au
    contact, puis quatre notes de boîte à musique qui montent, un peu fausses."""
    t = t_(3.2)
    n = len(t)
    x = np.zeros(n)
    montee = 0.42                                             # = contact_poussee
    tm = t_(montee)
    souffle = passe_bande(bruit(len(tm)), 300, 3000) * (tm / montee) ** 3
    ajouter(x, souffle * 0.5, 0.0)
    ti = t_(1.5)
    ajouter(x, np.sin(2 * np.pi * 48 * ti * (1 - 0.15 * ti)) * np.exp(-ti / 0.35) * 0.9, montee)
    ajouter(x, passe_bande(bruit(len(ti)), 60, 300) * np.exp(-ti / 0.08) * 0.6, montee)
    # ré, la, mi, fa (ré mineur, la neuvième frotte contre la tierce) ; un poil
    # désaccordé vers le bas, comme une vieille boîte à musique.
    for k, (note, amp) in enumerate([(587.3, 0.8), (880.0, 0.7), (1318.5, 0.6), (1396.9, 0.75)]):
        tn = t_(2.4)
        ajouter(x, cloche(tn, note * 0.994, 1.1, amp), montee + 0.09 + k * 0.11)
    # Réverbération de pièce, légère.
    ir_t = t_(1.2)
    ir = bruit(len(ir_t)) * np.exp(-ir_t / 0.35)
    ir[0] = 12.0
    x = signal.fftconvolve(x, ir)[:n] / 12.0
    return fondu(x, 0.01, 0.4)


# --- Ambiance (boucle) ------------------------------------------------------

def boucle(fonction, duree, recouvrement=2.0):
    """Génère duree + recouvrement et replie la fin sur le début (fondu à
    puissance constante) : la boucle n'a pas de couture."""
    x = fonction(duree + recouvrement)
    n, m = int(duree * SR), int(recouvrement * SR)
    a = np.linspace(0, np.pi / 2, m)
    tete = x[:m] * np.sin(a) + x[n:n + m] * np.cos(a)
    return np.concatenate([tete, x[m:n]])


def nuit(duree):
    t = t_(duree)
    n = len(t)
    # Ton de pièce : bruit brun très grave.
    brun = np.cumsum(bruit(n))
    brun = passe_haut(brun, 25)
    brun = passe_bas(brun, 180) / np.std(brun) * 0.5
    # Vent dehors, derrière la vitre : bande étroite, rafales lentes.
    rafales = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 11.0 + 1.0)) \
        * (0.5 + 0.5 * np.sin(2 * np.pi * t / 4.3))
    vent = passe_bande(bruit(n), 320, 900) * rafales * 0.25
    sifflement = passe_bande(bruit(n), 1400, 1700, 3) * rafales ** 3 * 0.12
    # Bourdon très bas, deux sons qui battent : le malaise de la pièce.
    bourdon = (np.sin(2 * np.pi * 55.0 * t) + 0.6 * np.sin(2 * np.pi * 82.6 * t)
               + 0.3 * np.sin(2 * np.pi * 110.4 * t)) * 0.05
    # Craquements de bois, rares.
    craques = np.zeros(n)
    for debut in (6.5, 17.0, 29.5):
        if debut < duree - 2:
            tc = t_(1.2)
            f = 180 + 60 * np.sin(2 * np.pi * 1.7 * tc)
            frott = np.sin(2 * np.pi * np.cumsum(f) / SR) * (np.sin(2 * np.pi * 37 * tc) > 0.3)
            frott = passe_bande(frott, 150, 2500) * np.sin(np.pi * tc / 1.2) ** 2 * 0.12
            ajouter(craques, frott, debut)
    return brun + vent + sifflement + bourdon + craques


# --- Ombre ------------------------------------------------------------------

def gouttes(n, nombre, debut, fin, graine, fmin=500, fmax=1400, amp=0.3):
    """Petites bulles / gouttes d'encre : sinus qui montent très vite."""
    r = np.random.default_rng(graine)
    x = np.zeros(n)
    for _ in range(nombre):
        tg = t_(r.uniform(0.02, 0.05))
        f = r.uniform(fmin, fmax) * (1 + 1.5 * tg / tg[-1])
        g = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tg / 0.012) * r.uniform(0.4, 1.0) * amp
        i = int(r.uniform(debut, fin) * SR)
        x[i:i + len(g)] += g[: max(0, n - i)]
    return x


def glisse(duree):
    """La flaque glisse sur le sol : frottement feutré, comme un pinceau sec
    ou de la soie tirée sur du bois. Rien de mouillé ni de gluant."""
    t = t_(duree)
    n = len(t)
    # Respiration lente du frottement (le mouvement n'est jamais tout à fait régulier).
    lent = passe_bas(bruit(n), 2.5)
    lent = 0.65 + 0.35 * lent / np.max(np.abs(lent))
    # Grain du bois sous l'encre : légère rugosité, un peu plus rapide.
    grain = passe_bas(np.abs(bruit(n)), 40)
    grain = 0.8 + 0.2 * grain / np.max(grain)
    soie = passe_bande(bruit(n), 900, 3500) * lent * grain * 0.45
    souffle = passe_bande(bruit(n), 250, 900) * lent * 0.25
    return soie + souffle


def pas(graine):
    """Pied nu d'encre : petit coup étouffé et un léger bruit mouillé."""
    r = np.random.default_rng(graine)
    t = t_(0.18)
    n = len(t)
    x = passe_bande(bruit(n), 80, 500) * np.exp(-t / 0.018)
    x += mode(t, r.uniform(110, 150), 0.03, 0.6)
    x += passe_bande(bruit(n), 1200, 3500) * np.exp(-((t - 0.01) / 0.01) ** 2) * 0.15
    return fondu(x, 0.001, 0.04)


def saut_flaque():
    """« Bloup » : la goutte se détache du sol."""
    t = t_(0.3)
    n = len(t)
    f = 220 + 520 * (t / 0.3) ** 0.6
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.07) * 0.8
    x += passe_bande(bruit(n), 400, 2500) * np.exp(-t / 0.02) * 0.3
    return fondu(x, 0.002, 0.05)


def saut_humain():
    t = t_(0.3)
    n = len(t)
    env = np.sin(np.pi * t / 0.3) ** 2
    return fondu(passe_bande(bruit(n), 300, 2200) * env, 0.005, 0.03)


def atterrissage_flaque(graine):
    """Splat doux : l'encre s'écrase et quelques gouttes retombent."""
    t = t_(0.4)
    n = len(t)
    x = passe_bande(bruit(n), 200, 2000) * np.exp(-t / 0.035)
    x += mode(t, 90, 0.05, 0.6)
    x += gouttes(n, 5, 0.03, 0.25, graine, 700, 1600, 0.2)
    return fondu(x, 0.001, 0.08)


def atterrissage_humain():
    t = t_(0.3)
    n = len(t)
    x = passe_bande(bruit(n), 60, 400) * np.exp(-t / 0.03) + mode(t, 95, 0.05, 0.7)
    x += passe_bande(bruit(n), 500, 2500) * np.exp(-t / 0.06) * 0.2       # tissu
    return fondu(x, 0.001, 0.05)


def transformation_monte():
    """L'encre se redresse : glouglou qui monte, puis un petit scintillement
    (merveilleux plutôt qu'inquiétant)."""
    t = t_(0.9)
    n = len(t)
    montee = np.clip(t / 0.45, 0, 1)
    x = np.zeros(n)
    for k in range(3):
        bande = passe_bande(bruit(n), 200 + 300 * k, 900 + 800 * k)
        x += bande * np.exp(-((t - 0.15 * (k + 1)) / 0.12) ** 2) * 0.35
    x += gouttes(n, 10, 0.0, 0.42, 5, 300, 900, 0.35)
    x *= montee ** 0.5
    for k, note in enumerate([784.0, 1174.7, 1568.0]):               # sol, ré, sol
        tn = t_(0.6)
        ajouter(x, cloche(tn, note, 0.25, 0.18), 0.36 + k * 0.05)
    return fondu(x, 0.005, 0.15)


def transformation_retombe():
    t = t_(0.5)
    n = len(t)
    x = passe_bande(bruit(n), 150, 1500) * np.exp(-((t - 0.12) / 0.1) ** 2) * 0.6
    f = 600 - 400 * np.clip(t / 0.25, 0, 1)
    x += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.1) * 0.25
    x += gouttes(n, 6, 0.18, 0.4, 6, 500, 1200, 0.2)
    return fondu(x, 0.003, 0.08)


def refus():
    """Transformation impossible : deux petites notes sourdes qui descendent."""
    t = t_(0.5)
    x = np.zeros(len(t))
    for k, f in enumerate([330.0, 247.0]):
        tn = t_(0.3)
        y = mode(tn, f, 0.08) + mode(tn, f * 2, 0.04, 0.3)
        ajouter(x, passe_bas(y, 1500), k * 0.12)
    return fondu(x, 0.002, 0.05)


def brulure(duree):
    """Dans la lumière : grésillement d'encre qui s'évapore, souffle chaud."""
    t = t_(duree)
    n = len(t)
    souffle = passe_haut(bruit(n), 3000) * 0.18
    craque = np.zeros(n)
    for _ in range(int(duree * 70)):
        i = int(rng.uniform(0, duree) * SR)
        craque[i] = rng.uniform(-1, 1) * rng.uniform(0.3, 1.0)
    craque = passe_bande(craque, 2000, 9000) * 5
    vibre = 0.7 + 0.3 * np.sin(2 * np.pi * 7.0 * t)
    return (souffle + craque) * vibre


def disparition():
    """L'ombre se dissout : grésillement qui enfle, souffle qui monte puis
    s'éteint, quelques notes qui s'éparpillent."""
    t = t_(1.6)
    n = len(t)
    env = np.clip(t / 0.4, 0, 1) * np.exp(-np.clip(t - 0.4, 0, None) / 0.3)
    x = brulure(1.6) * env
    x += passe_bande(bruit(n), 800, 3000) * env * 0.4
    for k, note in enumerate([1568.0, 1318.5, 1046.5, 784.0]):
        ajouter(x, cloche(t_(0.9), note, 0.35, 0.15), 0.45 + k * 0.12)
    return fondu(x, 0.01, 0.3)


# --- Prologue : l'orage -------------------------------------------------------

def grondement(duree, graine, grave=60, aigu=400):
    """Roulement de tonnerre : bruit grave modulé par des vagues lentes."""
    r = np.random.default_rng(graine)
    t = t_(duree)
    n = len(t)
    vagues = passe_bas(r.standard_normal(n), 2.5)
    vagues = np.clip(0.5 + vagues / np.max(np.abs(vagues)), 0.05, None)
    return passe_bande(r.standard_normal(n), grave, aigu) * vagues


def tonnerre_loin():
    """Orage au loin, derrière la vitre : grave, étouffé, qui roule."""
    t = t_(4.0)
    env = np.clip(t / 0.5, 0, 1) * np.exp(-np.clip(t - 0.6, 0, None) / 1.1)
    x = grondement(4.0, 41, 35, 220) * env
    return fondu(passe_bas(x, 300), 0.05, 0.6)


def tonnerre():
    """Coup de tonnerre tout proche : craquement sec, puis le roulement."""
    t = t_(5.0)
    n = len(t)
    craque = np.zeros(n)
    for k in range(6):                                   # l'arc qui claque en plusieurs fois
        d = 0.004 + k * rng.uniform(0.01, 0.03)
        ti = t_(0.25)
        ajouter(craque, passe_haut(bruit(len(ti)), 1200) * np.exp(-ti / 0.03) * rng.uniform(0.5, 1.0), d)
    coup = passe_bande(bruit(n), 40, 900) * np.exp(-t / 0.25)
    env = np.clip(t / 0.15, 0, 1) * np.exp(-np.clip(t - 0.4, 0, None) / 1.4)
    roule = grondement(5.0, 43, 30, 500) * env
    return fondu(craque * 0.7 + coup * 1.2 + roule * 0.9, 0.001, 0.8)


def separation():
    """L'ombre s'arrache du corps : souffle aspiré qui monte, déchirure douce,
    puis une note de boîte à musique suspendue (merveilleux, pas horreur)."""
    t = t_(3.5)
    n = len(t)
    monte = np.clip(t / 1.4, 0, 1)
    souffle = passe_bande(bruit(n), 300, 2500) * monte ** 2 * np.exp(-np.clip(t - 1.4, 0, None) / 0.25)
    f = 120 + 500 * monte ** 2
    aspire = np.sin(2 * np.pi * np.cumsum(f) / SR) * monte ** 2 * np.exp(-np.clip(t - 1.4, 0, None) / 0.2) * 0.3
    x = souffle * 0.6 + aspire
    for k, note in enumerate([587.3, 880.0, 1174.7]):            # ré, la, ré
        ajouter(x, cloche(t_(2.0), note, 0.9, 0.25), 1.35 + k * 0.09)
    ir_t = t_(1.5)
    ir = bruit(len(ir_t)) * np.exp(-ir_t / 0.5)
    ir[0] = 10.0
    x = signal.fftconvolve(x, ir)[:n] / 10.0
    return fondu(x, 0.02, 0.5)


def orage(duree):
    """Pluie sur la vitre et le toit, gouttes, vent : la nuit d'orage."""
    t = t_(duree)
    n = len(t)
    pluie = passe_bande(bruit(n), 800, 7000) * 0.25
    pluie += passe_bande(bruit(n), 200, 800) * 0.12
    gouttes_ = np.zeros(n)
    for _ in range(int(duree * 40)):
        i = int(rng.uniform(0, duree - 0.05) * SR)
        g = t_(0.012)
        gouttes_[i:i + len(g)] += np.sin(2 * np.pi * rng.uniform(2500, 6000) * g) * np.exp(-g / 0.002) \
            * rng.uniform(0.1, 0.5)
    rafales = 0.6 + 0.4 * np.sin(2 * np.pi * t / 9.0) * np.sin(2 * np.pi * t / 3.7)
    vent = passe_bande(bruit(n), 250, 700) * rafales * 0.15
    return (pluie + gouttes_) * (0.85 + 0.15 * rafales) + vent


if __name__ == "__main__":
    for i in range(1, 5):
        ecrire(f"effets/livre_choc_{i}", choc_livre(10 + i))
    ecrire("effets/livres_glissent", glissement_livres())
    ecrire("effets/elan", elan())
    ecrire("effets/lampe_choc", choc_lampe())
    ecrire("effets/lampe_gresille", gresillement())
    ecrire("effets/action_cle", action_cle())
    ecrire("ambiance/chambre_nuit", boucle(nuit, 40.0), crete=0.5)
    ecrire("effets/glisse_flaque", boucle(glisse, 6.0, 1.0))
    for i in range(1, 5):
        ecrire(f"effets/pas_{i}", pas(20 + i))
    ecrire("effets/saut_flaque", saut_flaque())
    ecrire("effets/saut_humain", saut_humain())
    for i in range(1, 4):
        ecrire(f"effets/atterrissage_flaque_{i}", atterrissage_flaque(30 + i))
    ecrire("effets/atterrissage_humain", atterrissage_humain())
    ecrire("effets/transformation_monte", transformation_monte())
    ecrire("effets/transformation_retombe", transformation_retombe())
    ecrire("effets/refus", refus())
    ecrire("effets/brulure", boucle(brulure, 4.0, 0.5))
    ecrire("effets/disparition", disparition())
    ecrire("effets/tonnerre_loin", tonnerre_loin())
    ecrire("effets/tonnerre", tonnerre())
    ecrire("effets/separation", separation())
    ecrire("ambiance/orage", boucle(orage, 20.0, 1.5), crete=0.5)
