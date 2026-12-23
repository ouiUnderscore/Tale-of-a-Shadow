"""La fuite d'eau de la maison refaite : des nappes minces posées sur les sols,
et des gouttes qui tombent d'une marche à l'autre. Sert à bain_refonte.py,
hall_refonte.py et cave_refonte.py.

Une nappe est un vrai maillage (pas une image) : son épaisseur vient d'un champ
de distance, donc ses bords sont ronds et irréguliers, et elle prend la lumière
comme de l'eau. Le jeu (shaders/fuite_eau.gdshader) y lit :
    UV.x : 0,5 + 10 x la distance au bord (m), positive dans l'eau ;
    UV.y : le chemin parcouru par l'eau depuis le début (m), pour la faire venir.
Les gouttes sont des repères « Goutte_<arrivée, cm>_<hauteur de chute, cm> ».
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector

PAS = 0.009
LARGE = 1.75                                # sinon, de loin, le filet se réduit à des points


def _bruit(x, y, graine):
    """Bruit de valeurs, lissé, entre -1 et 1."""
    i, j = np.floor(x), np.floor(y)
    f, g = x - i, y - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)

    def h(a, b):
        v = np.sin(a * 127.1 + b * 311.7 + graine * 74.7) * 43758.5453
        return (v - np.floor(v)) * 2 - 1
    return (h(i, j) * (1 - f) + h(i + 1, j) * f) * (1 - g) + (h(i, j + 1) * (1 - f) + h(i + 1, j + 1) * f) * g


class Fuite:
    def __init__(self, nom, objet, depart=0.0):
        self.nom, self.objet, self.long = nom, objet, depart
        self.points, self.faces, self.uv = [], [], []

    def nappe(self, rect, z, filet, flaques=()):
        """`rect` = (x0, x1, y0, y1), où l'eau peut aller ; `filet` = [(x, y, demi-largeur)]
        dans le sens du courant ; `flaques` = [(x, y, rayon)]."""
        x0, x1, y0, y1 = rect
        nx, ny = max(2, round((x1 - x0) / PAS) + 1), max(2, round((y1 - y0) / PAS) + 1)
        X, Y = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(y0, y1, ny))
        S, A = np.full(X.shape, -1.0), np.zeros(X.shape)
        proche = np.full(X.shape, 9.0)
        for (ax, ay, aw), (bx, by, bw) in zip(filet, filet[1:]):
            dx, dy = bx - ax, by - ay
            lg = math.hypot(dx, dy)
            t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (lg * lg), 0, 1)
            d = np.hypot(X - ax - t * dx, Y - ay - t * dy)
            S = np.maximum(S, LARGE * (aw + (bw - aw) * t) - d)
            A = np.where(d < proche, self.long + t * lg + d * 1.6, A)
            proche = np.minimum(proche, d)
            self.long += lg
        for (cx, cy, r) in flaques:
            # Ni rondes ni pareilles : étirées de travers, le bord déformé.
            g = cx * 7 + cy
            a, e = 2.4 * math.sin(g * 5.1), 1.35 + 0.3 * math.sin(g * 9.7)
            u = X - cx + 0.35 * r * _bruit(X * 11, Y * 11, g)
            v = Y - cy + 0.35 * r * _bruit(X * 11, Y * 11, g + 3)
            f = 1.15 * r - np.hypot((u * math.cos(a) + v * math.sin(a)) / e, (v * math.cos(a) - u * math.sin(a)) * e ** 0.5)
            k = 0.045                                    # elles se fondent dans le filet
            m = np.clip(0.5 + 0.5 * (f - S) / k, 0, 1)
            S = S * (1 - m) + f * m + k * m * (1 - m)
        S = S + 0.009 * _bruit(X * 15, Y * 15, 1) + 0.003 * _bruit(X * 60, Y * 60, 2)
        # Elle s'arrête net au bord d'une marche ou d'un mur, sans s'y relever.
        H = 0.0008 + 0.003 * np.sqrt(np.clip(S / 0.018, 0, 1))
        garde = S > -0.022
        idx = np.full(X.shape, -1, int)
        for j in range(ny - 1):
            for i in range(nx - 1):
                if garde[j, i] or garde[j, i + 1] or garde[j + 1, i] or garde[j + 1, i + 1]:
                    q = []
                    for (b, a) in ((j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)):
                        if idx[b, a] < 0:
                            idx[b, a] = len(self.points)
                            self.points.append((X[b, a], Y[b, a], z + H[b, a]))
                            self.uv.append((0.5 + 10 * float(np.clip(S[b, a], -0.05, 0.05)), float(A[b, a])))
                        q.append(int(idx[b, a]))
                    self.faces.append(q)

    def goutte(self, x, y, z, chute):
        """Une goutte tombe d'ici ; l'eau n'arrive en bas qu'ensuite."""
        o = bpy.data.objects.new(f"Goutte_{round(self.long * 100):04d}_{round(chute * 100):03d}", None)
        o.location = (x, y, z)
        bpy.data.collections["MARK"].objects.link(o)
        self.long += chute

    def finir(self, matiere):
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in self.points]
        for q in self.faces:
            bm.faces.new([vs[k] for k in q])
        bm.verts.index_update()
        o = self.objet(self.nom, bm, [matiere], lisse=True, sans_collision=1, sans_ombre=1)
        couche = o.data.uv_layers.active.data            # objet() pose des UV de caisse
        for lp in o.data.loops:
            couche[lp.index].uv = self.uv[lp.vertex_index]
        print(f"[fuite] {self.nom} : {len(self.faces)} mailles, jusqu'à {self.long:.2f} m")
        return self.long
