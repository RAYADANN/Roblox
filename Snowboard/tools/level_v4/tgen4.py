"""level-v4: надстройка над level_v3/tgen.py.
1) Пол линии — линейная интерполяция по проекции на отрезок сплайна (в v3 бралась ближайшая точка → лесенка 2–3 st, рябь λ≈24 st).
2) Сплайн линии с шагом 3 st (было 6).
3) Шум рельефа без мелкой ряби (убран 4·noise(48 st), средний 26 → 12).
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'level_v3'))
import numpy as np
import tgen
from tgen import *  # noqa
from tgen import Variant as _V, value_noise
from scipy.spatial import cKDTree


class Variant4(_V):
    def __init__(self, *a, **kw):
        super().__init__(*a, **kw)
        rng = np.random.default_rng(kw.get('seed', 1) + 100)
        sh = self.X.shape
        self.noise = 110 * value_noise(sh, 80, rng) + 12 * value_noise(sh, 25, rng)

    def line(self, *a, **kw):
        L = super().line(*a, apply=False, **{k: v for k, v in kw.items() if k != 'apply'})
        # пересэмплировать на 3 st
        x, y = L['x'], L['y']
        s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
        ss = np.arange(0, s[-1], 3.0)
        for k in ('x', 'y', 'z', 'w', 'R', 'A'):
            L[k] = np.interp(ss, s, L[k])
        L['mode'] = np.round(np.interp(ss, s, L['mode'])).astype(int)
        if kw.get('apply', True):
            self._apply(L)
        return L

    def _apply(self, L):
        lx, ly = L['x'], L['y']
        tree = cKDTree(np.c_[lx, ly])
        pts = np.c_[self.X.ravel(), self.Y.ravel()]
        maxw = L['w'].max() + 900
        dd, ii = tree.query(pts, distance_upper_bound=maxw)
        ok = np.isfinite(dd)
        idx = np.where(ok)[0]
        dd, ii = dd[ok], ii[ok]
        keep = L['mode'][ii] == 0
        idx, dd, ii = idx[keep], dd[keep], ii[keep]
        # проекция на соседний отрезок → непрерывный пол
        n = len(lx)
        P = pts[idx]
        i1 = np.clip(ii + 1, 0, n - 1); i0 = np.clip(ii - 1, 0, n - 1)
        fz = np.empty(len(ii))
        for (ja, jb) in ((ii, i1),):
            pass
        ax, ay = lx[ii], ly[ii]
        def proj(j):
            bx, by = lx[j] - ax, ly[j] - ay
            l2 = bx * bx + by * by + 1e-9
            return ((P[:, 0] - ax) * bx + (P[:, 1] - ay) * by) / l2
        tf, tb = proj(i1), proj(i0)
        zf = L['z'][ii] + np.clip(tf, 0, 1) * (L['z'][i1] - L['z'][ii])
        zb = L['z'][ii] + np.clip(tb, 0, 1) * (L['z'][i0] - L['z'][ii])
        fl = np.where(tf > 0, zf, zb)
        Z = self.Z.ravel()
        u = dd - L['w'][ii]
        R = L['R'][ii]; A = np.tan(np.radians(L['A'][ii]))
        uu = np.clip(u, 0, None)
        q = np.minimum(uu, R)
        wall = R - np.sqrt(np.clip(R * R - q * q, 0, None)) + np.clip(uu - R, 0, None) * A
        up = fl + wall
        dn = fl - uu * np.tan(np.radians(L['beta']))
        cur = Z[idx]
        new = np.where(u <= 0, fl, np.clip(cur, dn, up))
        if L.get('carve_only'):
            new = np.minimum(cur, np.where(u <= 0, fl, up))
        Z[idx] = new
        self.Z = Z.reshape(self.X.shape)
        for (a, b) in L['ice']:
            m = (L['y'][ii] >= a) & (L['y'][ii] <= b) & (u <= 4)
            self.ice.ravel()[idx[m]] = True
