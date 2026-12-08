"""level-v4: шероховатость карты высот C вдоль линий (до/после сглаживания). python rough_c.py [Z4.npy]"""
import sys, re, json, numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter1d
H = '../level_v3/'
meta = json.load(open(H + 'C_meta.json'))
import os; Z = np.load(os.environ.get('ZF', H + 'C_Z4.npy'))
XMIN, YMIN, Z0, YOFF = meta['XMIN'], meta['YMIN'], meta['Z0'], meta['YOFF']
txt = open('../terrain_data/C_layout.luau').read()
nodes_s = txt[txt.index('nodes = {'):]
nodes_s = nodes_s[:nodes_s.index('\n}')]
nodes = np.array([[float(v) for v in m] for m in re.findall(r'\{([-\d.]+), ([-\d.]+), ([-\d.]+)\}', nodes_s)])
def samp(X, Zw):
    y = Z0 - Zw
    return map_coordinates(Z, [(y - (YMIN + 2)) / 4, (X - (XMIN + 2)) / 4], order=1, mode='nearest')
def rough(px, pz, step=2.0):
    d = np.hypot(np.diff(px), np.diff(pz)); s = np.r_[0, np.cumsum(d)]
    ss = np.arange(0, s[-1], step)
    x = np.interp(ss, s, px); z = np.interp(ss, s, pz)
    h = samp(x, z)
    base = gaussian_filter1d(h, 40 / step)      # тренд (> ~40 st)
    r = h - base
    # кривизна: вторая разность на 8 st (то, что трясёт камеру)
    k = 8 // int(step)
    c = h[2*k:] - 2*h[k:-k] + h[:-2*k]
    return r.std(), np.abs(r).max(), np.abs(c).mean(), np.percentile(np.abs(c), 99)
out = {}
for off in (-40, -20, 0, 20, 40):
    px, pz = nodes[:, 0].copy(), nodes[:, 2].copy()
    dx = np.gradient(px); dz = np.gradient(pz); n = np.hypot(dx, dz)
    out[off] = rough(px + (-dz / n) * off, pz + (dx / n) * off)
for k, v in out.items():
    print(f'off {k:+d}: std {v[0]:.2f}  max {v[1]:.1f}  curv8 mean {v[2]:.2f}  p99 {v[3]:.2f}')
