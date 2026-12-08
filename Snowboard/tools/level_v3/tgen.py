"""Snowboard Zone1 v3 — генератор карт высот вариантов раскладки (studs).
Ось y — вниз по склону (0 = край лобби), x — поперёк, z — высота.
Линия трассы = сплайн по точкам + профиль off(y) относительно склона E(y)+L(x).
Каждая линия «прописывает» себя в рельеф: дно = floor, стены вверх (carve), откос вниз (fill).
"""
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline

CELL = 8.0
AIR = {}   # имя линии -> [(y0, y1)] — заполняется вторым проходом (воздух под большими прыжками)
G_AIR = 60.0      # AirGravity контроллера (coder-ride v4)
V_REF = 175.0     # расчётная скорость, studs/s (terrain-c2: езда 150–200 → посадки считаем на 175)

COL = {'green': '#2fb35a', 'blue': '#2f7fe0', 'red': '#e2342b', 'black': '#151515'}


def profile_from_segments(y0, z0, segs, step=4.0):
    """segs: ('slope', len, deg) | ('cliff', drop) | ('land', len, deg0, deg1) | ('flat', len)"""
    ys, zs = [y0], [z0]
    y, z = y0, z0
    for s in segs:
        k = s[0]
        if k == 'cliff':
            y += 12; z -= s[1]; ys.append(y); zs.append(z); continue
        if k == 'flat':
            n = max(2, int(s[1] / step))
            for i in range(1, n + 1):
                ys.append(y + s[1] * i / n); zs.append(z)
            y += s[1]; continue
        L = s[1]
        a0 = s[2]; a1 = s[3] if k == 'land' else s[2]
        n = max(2, int(L / step))
        for i in range(1, n + 1):
            a = np.radians(a0 + (a1 - a0) * (i - 0.5) / n)
            z -= (L / n) * np.tan(a); y += L / n
            ys.append(y); zs.append(z)
    return np.array(ys), np.array(zs)


def value_noise(shape, scale_cells, rng):
    small = rng.standard_normal((shape[0] // scale_cells + 3, shape[1] // scale_cells + 3))
    from scipy.ndimage import zoom
    big = zoom(small, scale_cells, order=3)[:shape[0], :shape[1]]
    return big / (big.std() + 1e-9)


def kn(knots, y):
    k = np.array(knots, float)
    return np.interp(y, k[:, 0], k[:, 1])


class Variant:
    def __init__(self, name, title, E_segs, xr=(-2300, 2300), yr=(-900, 12900), seed=1,
                 lateral=None, peaks=None):
        self.name, self.title = name, title
        self.xs = np.arange(xr[0], xr[1] + 1e-6, CELL)
        self.ys = np.arange(yr[0], yr[1] + 1e-6, CELL)
        self.X, self.Y = np.meshgrid(self.xs, self.ys)
        py, pz = profile_from_segments(-900, 4420, E_segs)
        pz = gaussian_filter1d(pz, 2)
        self.Ey, self.Ez = py, pz
        self.lateral = lateral or (lambda x, y: 0.00006 * x ** 2)
        rng = np.random.default_rng(seed)
        sh = self.X.shape
        self.noise = (110 * value_noise(sh, 80, rng) + 26 * value_noise(sh, 25, rng)
                      + 4 * value_noise(sh, 6, rng))
        self.lines, self.marks, self.zones = [], [], []
        self.ice = np.zeros(sh, bool)
        self.forest = np.zeros(sh, bool)
        self.peaks = peaks or []

    def warp(self, x):
        return 70 * np.sin(x / 310 + 1.0) + 35 * np.sin(x / 120 + 0.3)

    def E(self, y):
        return np.interp(y, self.Ey, self.Ez)

    def base(self):
        X, Y = self.X, self.Y
        z = self.E(Y + self.warp(X)) + self.lateral(X, Y)
        # фон: бортовые гребни на |x|>1500 — видимая причина границы
        edge = np.clip((np.abs(X) - 1450) / 650, 0, None)
        z += 420 * edge ** 1.6
        z += self.noise * (0.55 + 0.9 * np.clip(edge, 0, 1))
        z += self.peaks_at(X, Y)
        self.Z = z

    def peaks_at(self, x, y):
        z = 0.0
        for (px, py, h, r) in self.peaks:
            z = z + h * np.exp(-(((x - px) ** 2 + (y - py) ** 2) / (2 * r * r)))
        return z

    # ---------- линии ----------
    def line(self, name, diff, pts, off, w=60, smooth=0, R=30, alpha=62, beta=42,
             pipe=None, air=None, tunnel=None, ice=None, rails=None, main=False, risky=False,
             label=None, apply=True, hidden=False, use_peaks=True):
        pts = np.array(pts, float)
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
        cs = CubicSpline(d, pts, bc_type='natural')
        ss = np.arange(0, d[-1], 6.0)
        P = cs(ss)
        x, y = P[:, 0], P[:, 1]
        offv = kn(off, y) if isinstance(off, list) else np.full_like(y, off)
        wv = kn(w, y) if isinstance(w, list) else np.full_like(y, w)
        zr = self.E(y + self.warp(x)) + self.lateral(x, y) + (self.peaks_at(x, y) if use_peaks else 0) + offv
        if smooth:
            zr = gaussian_filter1d(zr, smooth / 6.0, mode='nearest')
        if not hidden:   # линия всегда идёт вниз: минимум 2° уклона
            ds = np.r_[0, np.hypot(np.diff(x), np.diff(y))]
            for i in range(1, len(zr)):
                zr[i] = min(zr[i], zr[i - 1] - ds[i] * 0.035)
        Rv = np.full_like(y, R, dtype=float); Av = np.full_like(y, alpha, dtype=float)
        for (a, b, r, al) in (pipe or []):
            m = (y >= a) & (y <= b); Rv[m] = r; Av[m] = al
        mode = np.zeros_like(y, int)  # 0 force, 1 air, 2 tunnel
        for (a, b) in (air or []) + AIR.get(name, []):
            mode[(y >= a) & (y <= b)] = 1
        for (a, b) in (tunnel or []):
            mode[(y >= a) & (y <= b)] = 2
        L = dict(name=name, diff=diff, x=x, y=y, z=zr, w=wv, R=Rv, A=Av, beta=beta, mode=mode,
                 air=air or [], tunnel=tunnel or [], pipe=pipe or [], ice=ice or [], rails=rails or [],
                 main=main, risky=risky, label=label, hidden=hidden)
        self.lines.append(L)
        if apply:
            self._apply(L)
        return L

    def _apply(self, L):
        tree = cKDTree(np.c_[L['x'], L['y']])
        pts = np.c_[self.X.ravel(), self.Y.ravel()]
        maxw = L['w'].max() + 900
        dd, ii = tree.query(pts, distance_upper_bound=maxw)
        ok = np.isfinite(dd)
        idx = np.where(ok)[0]
        dd, ii = dd[ok], ii[ok]
        keep = L['mode'][ii] == 0
        idx, dd, ii = idx[keep], dd[keep], ii[keep]
        Z = self.Z.ravel()
        fl = L['z'][ii]; u = dd - L['w'][ii]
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

    def area(self, x0, x1, y0, y1, z, soft=120):
        """плоская площадка (лобби/финиш) с откосами"""
        X, Y = self.X, self.Y
        dx = np.clip(np.maximum(x0 - X, X - x1), 0, None)
        dy = np.clip(np.maximum(y0 - Y, Y - y1), 0, None)
        dist = np.hypot(dx, dy)
        wgt = np.clip(1 - dist / soft, 0, 1) ** 2
        self.Z = self.Z * (1 - wgt) + z * wgt

    def mark(self, kind, x, y, text='', **kw):
        self.marks.append(dict(kind=kind, x=x, y=y, text=text, **kw))

    def zone(self, kind, x0, x1, y0, y1, text=''):
        self.zones.append(dict(kind=kind, x0=x0, x1=x1, y0=y0, y1=y1, text=text))
        m = (self.X >= x0) & (self.X <= x1) & (self.Y >= y0) & (self.Y <= y1)
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        e = ((self.X - cx) / ((x1 - x0) / 2)) ** 2 + ((self.Y - cy) / ((y1 - y0) / 2)) ** 2
        org = (e + 0.25 * self.noise / 110) < 1
        if kind == 'forest':
            self.forest |= org
        if kind == 'ice':
            self.ice |= org

    # ---------- анализ ----------
    def sample(self, x, y):
        from scipy.ndimage import map_coordinates
        ci = (y - self.ys[0]) / CELL; cj = (x - self.xs[0]) / CELL
        return map_coordinates(self.Z, [ci, cj], order=1, mode='nearest')

    def line_profile(self, L):
        zt = self.sample(L['x'], L['y'])
        z = np.where(L['mode'] == 0, L['z'], zt)
        ds = np.hypot(np.diff(L['x']), np.diff(L['y']))
        s = np.r_[0, np.cumsum(ds)]
        return s, z, zt

    def jump(self, L, y_lip, lip_deg=28, v=V_REF, lip_h=1.5):
        """траектория с кромки: lip_deg — угол губы к склону; возвращает (t, s_arc, z_arc, s_land)"""
        s, z, zt = self.line_profile(L)
        cand = np.where((L['mode'] == 0) & (L['y'] <= y_lip))[0]
        i0 = int(cand[np.argmax(L['y'][cand])])
        ia = max(i0 - 12, 0)
        sl = np.degrees(np.arctan2(z[ia] - z[i0], s[i0] - s[ia] + 1e-6))
        th = np.radians(lip_deg - sl)
        vx, vz = v * np.cos(th), v * np.sin(th)
        t = np.arange(0, 12, 0.02)
        sa = s[i0] + vx * t; za = z[i0] + lip_h + vz * t - 0.5 * G_AIR * t * t
        gz = np.interp(sa, s, z)
        hit = np.where((za < gz) & (t > 0.3))[0]
        k = hit[0] if len(hit) else len(t) - 1
        # угол посадки к склону
        j = np.searchsorted(s, sa[k])
        gs = np.degrees(np.arctan2(z[max(j - 6, 0)] - z[min(j + 6, len(z) - 1)], s[min(j + 6, len(s) - 1)] - s[max(j - 6, 0)] + 1e-6))
        va = np.degrees(np.arctan2(-(vz - G_AIR * t[k]), vx))
        hmax = (za[:k + 1] - np.interp(sa[:k + 1], s, z)).max()
        return dict(t=t[k], s=sa[:k + 1], z=za[:k + 1], s0=s[i0], land=sa[k], rel=va - gs,
                    hmax=hmax, dist=sa[k] - s[i0], slope_lip=sl)

    def times(self, L, v=V_REF):
        s, z, zt = self.line_profile(L)
        seg = np.sqrt(np.diff(s) ** 2 + np.diff(z) ** 2)
        air = (L['mode'][1:] == 1)
        seg = np.where(air, np.diff(s) * 1.05, seg)
        d3 = np.r_[0, np.cumsum(seg)]
        return s, d3 / v


def route(parts, label, diff='red'):
    """сшивка маршрута из кусков линий: [(L, y0, y1), ...]"""
    keys = ['x', 'y', 'z', 'w', 'mode']
    out = {k: [] for k in keys}
    pipe, rails, air, tun = [], [], [], []
    for (L, a, b) in parts:
        m = (L['y'] >= a) & (L['y'] < b)
        for k in keys:
            out[k].append(L[k][m])
        pipe += [p for p in L['pipe'] if p[1] > a and p[0] < b]
        rails += [p for p in L['rails'] if p[1] > a and p[0] < b]
    R = {k: np.concatenate(v) for k, v in out.items()}
    R.update(name=label, label=label, diff=diff, pipe=pipe, rails=rails, ice=[], air=air, tunnel=tun,
             main=False, risky=True, hidden=False)
    return R


def find_lip(V, L, y, span=260):
    s, z, zt = V.line_profile(L)
    idx = np.where((L['mode'] == 0) & (np.abs(L['y'] - y) <= span))[0]
    for i in idx:
        j = min(i + 4, len(s) - 1)
        if j > i and (z[i] - z[j]) / (s[j] - s[i] + 1e-6) > np.tan(np.radians(38)):
            return float(L['y'][max(i - 3, 0)])
    return y


def fit_landing(V, L, y_lip, lip_deg, T, back=160, run=450, margin=26, v=V_REF, maxrun=None, lip_h=1.5):
    """Посадочная гора под заданное время полёта T: склон касается траектории (≈9° мягче),
    дальше плавно (Эрмит) выходит на исходный профиль. Всё, что между губой и горой, — воздух."""
    s, z, zt = V.line_profile(L)
    cand = np.where((L['mode'] == 0) & (L['y'] <= y_lip))[0]
    i0 = int(cand[np.argmax(L['y'][cand])])
    ia = max(i0 - 12, 0)
    sl = np.degrees(np.arctan2(z[ia] - z[i0], s[i0] - s[ia] + 1e-6))
    th = np.radians(lip_deg - sl)
    vx, vz = v * np.cos(th), v * np.sin(th)
    z0 = z[i0] + lip_h   # terrain-c: высота кромки Parts-кикера
    traj = lambda ss: z0 + vz * (ss - s[i0]) / vx - 0.5 * G_AIR * ((ss - s[i0]) / vx) ** 2
    dtraj = lambda ss: vz / vx - G_AIR * (ss - s[i0]) / vx ** 2
    sL = s[i0] + vx * T
    zL = traj(sL); gL = dtraj(sL) + margin / back
    zorig = L['z']
    jE0 = None
    gE = gL * 0.3
    print(f'  fit {L["name"]}: lip s={s[i0]:.0f} sL={sL:.0f} line_end={s[-1]:.0f}')
    s_end = s[-1] - 10 if maxrun is None else min(s[-1] - 10, sL + run + maxrun)   # terrain-c: ограничение выката (J2 резал ледник)
    for sE in np.arange(sL + run, s_end, 30.0):
        jE = np.searchsorted(s, sE)
        gE = (zorig[min(jE + 5, len(s) - 1)] - zorig[max(jE - 5, 0)]) / (s[min(jE + 5, len(s) - 1)] - s[max(jE - 5, 0)] + 1e-6)
        ss = np.linspace(sL, sE, 200); u = (ss - sL) / (sE - sL)
        g = gL + (gE - gL) * u
        za = zL + np.r_[0, np.cumsum((g[1:] + g[:-1]) / 2 * np.diff(ss))]
        if np.interp(sE, s, zorig) <= za[-1]:
            jE0 = sE; break
    if jE0 is None:
        sE = s_end
    zE = np.interp(sE, s, zorig)
    newz = zorig.copy()
    mb = (s >= sL - back) & (s < sL)
    newz[mb] = traj(s[mb]) - margin * (sL - s[mb]) / back
    ma = (s >= sL) & (s <= sE)
    u = (s[ma] - sL) / (sE - sL)
    g = gL + (gE - gL) * u
    za = zL + np.r_[0, np.cumsum((g[1:] + g[:-1]) / 2 * np.diff(s[ma]))] if ma.sum() > 1 else np.full(ma.sum(), zL)
    sm = u * u * (3 - 2 * u)
    newz[ma] = za + (zE - za[-1]) * sm if ma.sum() else za
    j0 = np.where(mb | ma)[0]
    for i in j0[1:]:
        newz[i] = min(newz[i], newz[i - 1] - (s[i] - s[i - 1]) * 0.035)
    L['z'] = newz
    mode = L['mode'].copy()
    mair = (s > s[i0]) & (s < sL - back)
    mode[mair] = 1
    mode[mb | ma] = 0
    L['mode'] = mode
    # переприменить только участок горы
    if mair.sum() > 2:
        sub = {k: (L[k][mair] if isinstance(L[k], np.ndarray) else L[k]) for k in L}
        sub['z'] = traj(s[mair]) - 45; sub['mode'] = np.zeros(mair.sum(), int); sub['carve_only'] = True
        sub['ice'] = []
        V._apply(sub)
    print(f'    zL={zL:.0f} zorig@sL={np.interp(sL, s, zorig):.0f} zorig@sL+400={np.interp(sL+400, s, zorig):.0f} land_slope={np.degrees(np.arctan(-gL)):.0f}')
    if (mb | ma).sum() > 2:
        sub = {k: (L[k][mb | ma] if isinstance(L[k], np.ndarray) else L[k]) for k in L}
        V._apply(sub)
    up = np.diff(newz[ma]).max() if ma.sum() > 1 else 0
    ya = float(np.interp(s[i0] + 3, s, L['y'])); yb = float(np.interp(sL - back, s, L['y']))
    return dict(sL=sL, zL=zL, sE=sE, uphill=float(up), air=(ya, yb))
