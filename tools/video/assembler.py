"""Joint les morceaux filmés (docs/video/morceaux/*.ogv) en une seule vidéo .mp4.

    python tools/video/assembler.py docs/video/ma_video.mp4
"""
import os
import re
import subprocess
import sys

import imageio_ffmpeg

MORCEAUX = ["chambre", "etage", "cuisine", "cave", "jardin"]
DOSSIER = os.path.join("docs", "video", "morceaux")


def fin_du_jardin():
    """Après le noir de la fin, le jeu repart de la chambre : on coupe juste avant (s)."""
    with open(os.path.join(DOSSIER, "jardin.log"), encoding="utf-8", errors="replace") as f:
        m = re.search(r"\[\s*([\d.]+)\] arrivée : chambre#", f.read())
    if not m:
        sys.exit("jardin.log : le pilote n'est pas allé jusqu'à la fin")
    return float(m.group(1)) - 0.3


entrees = []
for m in MORCEAUX:
    f = os.path.join(DOSSIER, m + ".ogv")
    if not os.path.exists(f):
        sys.exit("il manque " + f)
    entrees += (["-t", "%.1f" % fin_du_jardin()] if m == "jardin" else []) + ["-i", f]
n = len(MORCEAUX)
filtre = "".join("[%d:v:0]fps=30,setsar=1[v%d];[%d:a:0]aresample=48000[a%d];" % (i, i, i, i) for i in range(n))
filtre += "".join("[v%d][a%d]" % (i, i) for i in range(n)) + "concat=n=%d:v=1:a=1[v][a]" % n
subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-threads", "2", *entrees,
                "-filter_complex", filtre, "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-preset", "veryfast",
                "-crf", "24", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", sys.argv[1]], check=True)
print(sys.argv[1], round(os.path.getsize(sys.argv[1]) / 1e6), "Mo")
