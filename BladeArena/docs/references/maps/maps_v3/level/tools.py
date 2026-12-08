import math, json
import numpy as np
from layouts import ALL

RUN = 26.0

def ramp_h(b, x, z):
    L = b['y1']
    d = b['wedge']
    if d == '+x': t = (x - b['x0']) / (b['x1'] - b['x0'])
    elif d == '-x': t = (b['x1'] - x) / (b['x1'] - b['x0'])
    elif d == '+z': t = (z - b['z0']) / (b['z1'] - b['z0'])
    else: t = (b['z1'] - z) / (b['z1'] - b['z0'])
    return b['y0'] + (L - b['y0']) * max(0, min(1, t))

class Grid:
    def __init__(self, m):
        self.m = m
        self.hx, self.hz = m['hx'], m['hz']
        self.W, self.H = 2 * self.hx, 2 * self.hz
        self.iv = [[[] for _ in range(self.W)] for _ in range(self.H)]
        for b in m['boxes']:
            if b['k'] == 'perim':
                continue
            xs = range(max(0, int(math.floor(b['x0'] + self.hx))), min(self.W, int(math.ceil(b['x1'] + self.hx))))
            zs = range(max(0, int(math.floor(b['z0'] + self.hz))), min(self.H, int(math.ceil(b['z1'] + self.hz))))
            for j in zs:
                for i in xs:
                    cx, cz = i - self.hx + 0.5, j - self.hz + 0.5
                    if b['wedge']:
                        self.iv[j][i].append((0.0, ramp_h(b, cx, cz), 'ramp'))
                    else:
                        self.iv[j][i].append((b['y0'], b['y1'], b['k']))

    def walk(self, L):
        a = np.zeros((self.H, self.W), bool)
        for j in range(self.H):
            for i in range(self.W):
                ivs = self.iv[j][i]
                top_ok = (L == 0) or any(abs(y1 - L) < 0.01 for y0, y1, k in ivs)
                clear = not any(y0 < L + 5 and y1 > L + 0.1 for y0, y1, k in ivs)
                a[j, i] = top_ok and clear
        return a

    def block(self, L):
        a = np.zeros((self.H, self.W), bool)
        for j in range(self.H):
            for i in range(self.W):
                a[j, i] = any(y0 < L + 4.5 and y1 > L + 4 for y0, y1, k in self.iv[j][i])
        return a

def analyze(m, levels, step=4, ndir=48):
    g = Grid(m)
    res = {}
    area = g.W * g.H
    for L in levels:
        wk = g.walk(L); bl = g.block(L)
        pts = [(i, j) for j in range(2, g.H, step) for i in range(2, g.W, step) if wk[j, i]]
        tot = n = far = longest = d100 = 0
        for (i, j) in pts:
            for k in range(ndir):
                a = 2 * math.pi * k / ndir; dx, dz = math.cos(a), math.sin(a)
                d = 0
                while True:
                    d += 1
                    qi, qj = int(i + 0.5 + dx * d), int(j + 0.5 + dz * d)
                    if qi < 0 or qj < 0 or qi >= g.W or qj >= g.H or bl[qj, qi]:
                        break
                tot += d; n += 1
                far += d > 64; d100 += d >= 100
                longest = max(longest, d)
        # cover distance: nearest blocking cell (or perimeter)
        bj, bi = np.nonzero(bl)
        ds = []
        for (i, j) in pts:
            dper = min(i, j, g.W - i, g.H - j)
            if len(bi):
                dd = np.sqrt(((bi - i) ** 2 + (bj - j) ** 2).min())
                dper = min(dper, dd)
            ds.append(dper)
        ds.sort()
        res[L] = dict(walk_pct=round(100 * wk.sum() / area, 1), block_pct=round(100 * bl.sum() / area, 1),
                      avg=round(tot / max(n, 1), 1), far64=round(100 * far / max(n, 1), 1),
                      ge100=round(100 * d100 / max(n, 1), 1), longest=longest,
                      cover_med=round(ds[len(ds) // 2], 1), cover_max=round(ds[-1], 1))
    diag = math.hypot(g.W, g.H)
    res['size'] = f"{g.W}x{g.H}"
    res['cross_s'] = round(g.W / RUN, 1)
    res['diag_s'] = round(diag / RUN, 1)
    cnt = {}
    for b in m['boxes']:
        cnt[b['k']] = cnt.get(b['k'], 0) + 1
    res['counts'] = cnt
    return res

if __name__ == '__main__':
    import sys
    lv = {'Rooftops': [8, 0], 'Lanes': [0, 8], 'Overpass': [0, 10]}
    out = {}
    for f in ALL:
        m = f()
        r = analyze(m, lv[m['id']])
        out[m['id']] = r
        print(m['id'], json.dumps(r, ensure_ascii=False))
    json.dump(out, open('metrics.json', 'w'), indent=1, ensure_ascii=False)
