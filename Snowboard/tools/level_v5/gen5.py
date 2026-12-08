"""level-v5: генератор открытых карт-фристайл (Daniil 10.11 19:42: «стены невысокие, резкие спады, летать по всей карте»).
Сетка сразу 4 st (как Terrain), локальные оси: x поперёк (−1536..1536), y вниз по склону (0 = край старта), z вверх.
Рельеф = профиль E(y') (y' = y + warp(x)) + чаша к линии падения + шум + штампы (спайны, борта-квотерпайпы,
мини-пайпы, бермы) + гиганты (кикер XL + провал + посадочная гора, подогнанная под траекторию).
Правила чисел — docs/level/v5/rules.md.
"""
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates, zoom
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline

CELL = 4.0
XMIN, XMAX, YMIN, YMAX = -1536, 1536, -900, 12100
NC, NR = (XMAX - XMIN) // 4, (YMAX - YMIN) // 4
G = 60.0          # RideConfig.AirGravity
VREF = 175.0      # расчётная скорость (езда 146–185)
VS = (130.0, 175.0, 200.0)
KICK = dict(S=dict(rho=18, h=4, w=24), M=dict(rho=24, h=8, w=32), L=dict(rho=26, h=10, w=40), XL=dict(rho=26, h=12, w=56))
COL = {'green': '#2fb35a', 'blue': '#2f7fe0', 'red': '#e2342b', 'black': '#151515', 'purple': '#9b4dff'}


def smoothstep(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    m = np.minimum(a, b)
    return m - k * np.log1p(np.exp(-np.abs(a - b) / k))


def qp(u, h, R, a_deg, top=3.0):
    """квотерпайп от «носка» (u = гориз. расстояние в стену): дуга радиуса R до угла a, дальше прямая a, мягкая шапка h"""
    a = np.radians(a_deg)
    us, zs = R * np.sin(a), R * (1 - np.cos(a))
    uu = np.clip(u, 0, None)
    z = np.where(uu < us, R - np.sqrt(np.clip(R * R - uu * uu, 0, None)), zs + (uu - us) * np.tan(a))
    z = smin(z, h, top) + top * np.log1p(np.exp(-h / top))
    return np.where(u <= 0, 0.0, np.clip(z, 0, None))


def qp_top(h, R, a_deg):
    a = np.radians(a_deg)
    us, zs = R * np.sin(a), R * (1 - np.cos(a))
    if h <= zs:
        return float(np.sqrt(max(R * R - (R - h) ** 2, 0)))
    return float(us + (h - zs) / np.tan(a))


def noise2(shape, scale_px, seed):
    r = np.random.default_rng(seed)
    small = r.standard_normal((shape[0] // scale_px + 3, shape[1] // scale_px + 3))
    big = zoom(small, scale_px, order=3)[:shape[0], :shape[1]]
    return big / (big.std() + 1e-9)


def giant_ground(sl, D0, al=15.0, vmin=140.0, vmax=200.0, h=12.0, rho=26.0):
    """посадочный склон для кикера XL на склоне sl°: касается траектории каждой скорости с запасом угла al
    (посадка всегда «+al°» — чисто). Возвращает s, z (от кромки) и s0 — начало посадки (траектория vmin на D0 ниже кромки)."""
    th = np.radians(rho - sl); c2 = np.cos(th) ** 2; tn = np.tan(th)
    trajv = lambda q, v: h + q * tn - 0.5 * G * q * q / (v * v * c2)
    qq = np.arange(1, 4000, 1.0)
    s0 = float(qq[np.argmax(trajv(qq, vmin) < -D0)])
    q, zg = s0, float(trajv(s0, vmin))
    S, Zs = [q], [zg]
    while q < 4000:
        den = h + q * tn - zg
        v = np.sqrt(G * q * q / (2 * c2 * max(den, 1e-6)))
        if v >= vmax:
            break
        ang = np.arctan(tn - G * q / (v * v * c2)) + np.radians(al)
        q += 2.0; zg += np.tan(ang) * 2.0
        S.append(q); Zs.append(zg)
    return np.array(S), np.array(Zs), s0


def poly(pts, step=3.0):
    pts = np.array(pts, float)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
    if len(pts) > 2:
        cs = CubicSpline(d, pts, bc_type='natural')
        ss = np.arange(0, d[-1] + 1e-6, step)
        P = cs(ss)
    else:
        ss = np.arange(0, d[-1] + 1e-6, step)
        P = pts[0] + (pts[1] - pts[0]) * (ss / d[-1])[:, None]
    return P[:, 0], P[:, 1], ss


class Map:
    def __init__(self, name, title, seed=1, z0=4420.0, bowl=0.00008, edge=950, meander=None, warp=None):  # noqa
        self.name, self.title = name, title
        self.xs = np.arange(XMIN + 2, XMAX, CELL)
        self.ys = np.arange(YMIN + 2, YMAX, CELL)
        self.X, self.Y = np.meshgrid(self.xs, self.ys)
        self.seed, self.z0, self.bowl, self.edge = seed, z0, bowl, edge
        self.meander = meander or (lambda y: 0 * y)
        self.warp = warp or (lambda x: 45 * np.sin(x / 380 + 0.7) + 20 * np.sin(x / 150))
        self.events = []      # ступени профиля: dict(kind, y, D, ...)
        self.stamps = []      # описания штампов (для картинок/отчёта)
        self.lines = []       # линии: dict(name, diff, x, y, main)
        self.giants = []
        self.kickers = []
        self.rails = []
        self.marks = []
        self.airmask = np.zeros(self.X.shape, bool)
        self.featmask = np.zeros(self.X.shape, bool)   # стенки/спайны (там не ставим кит и ёлки)
        self.add = np.zeros(self.X.shape)

    # ---------------- профиль ----------------
    def profile(self, segs, sigma=110.0):
        ds = 2.0
        y, z = -900.0, self.z0
        ys, zs = [y], [z]
        winid = [-1]
        self.windows = []    # (y0, y1, wfun) — окна ступеней с весом по x
        for sg in segs:
            k = sg[0]
            if k == 'flat':
                n = int(sg[1] / ds)
                for _ in range(n):
                    y += ds; ys.append(y); zs.append(z); winid.append(-1)
            elif k in ('slope', 'ease', 'roll'):
                L = sg[1]; a0 = sg[2]; a1 = sg[3] if k == 'ease' else sg[2]
                A, lam = (sg[3], sg[4]) if k == 'roll' else (0, 1)
                n = int(L / ds); base = z
                for i in range(1, n + 1):
                    u = i / n
                    a = np.radians(a0 + (a1 - a0) * smoothstep(u))
                    base -= ds * np.tan(a)
                    r = A * np.sin(2 * np.pi * (i * ds) / lam) * np.sin(np.pi * u) ** 0.5 if A else 0
                    y += ds; ys.append(y); zs.append(base + r); winid.append(-1)
                z = base
            elif k == 'step':
                # ('step', D, face_deg, land_deg, land_len, out_deg, wfun, name): уступ-дроп на всю ширину (с объездом по wfun)
                D, face, la, ll, out = sg[1], sg[2], sg[3], sg[4], sg[5]
                wf = sg[6] if len(sg) > 6 else None
                nm = sg[7] if len(sg) > 7 else ''
                y_lip = y
                run = D / np.tan(np.radians(face))
                n = max(2, int(run / ds))
                wi = len(self.windows)
                for i in range(1, n + 1):
                    y += run / n; ys.append(y); zs.append(z - D * smoothstep(i / n) ** 0.9); winid.append(wi)
                z -= D
                n = int(ll / ds)
                for i in range(1, n + 1):
                    u = i / n
                    a = np.radians(la + (out - la) * smoothstep(u))
                    z -= ds * np.tan(a); y += ds; ys.append(y); zs.append(z); winid.append(wi)
                self.windows.append((y_lip - 260, y + 60, wf))
                self.events.append(dict(kind='step', y=y_lip, D=D, face=face, land=la, name=nm))
            elif k == 'giant':
                # ('giant', D0, out_deg, run, wfun, name, al): кромка → провал → посадочный склон под ВСЕ скорости 140–210 → выкат
                D0, out, run = sg[1], sg[2], sg[3]
                wf = sg[4] if len(sg) > 4 else None
                nm = sg[5] if len(sg) > 5 else ''
                al = sg[6] if len(sg) > 6 else 15.0
                yy_, zz_ = np.array(ys), np.array(zs)
                j220 = int(np.searchsorted(yy_, y - 220))
                sl = float(np.degrees(np.arctan2(zz_[j220] - z, y - yy_[j220])))
                Sg, Zg, s0 = giant_ground(sl, D0, al)
                y_lip, zl = y, z
                wi = len(self.windows)
                # провал: Эрмит от кромки (−2.5) к началу посадки (наклон посадки)
                g0 = (Zg[1] - Zg[0]) / (Sg[1] - Sg[0])
                n = int(s0 / ds)
                for i in range(1, n + 1):
                    u = i / n
                    h00, h10, h01, h11 = 2*u**3 - 3*u**2 + 1, u**3 - 2*u**2 + u, -2*u**3 + 3*u**2, u**3 - u**2
                    zz = zl * h00 + (-2.5 * s0) * h10 + (zl + Zg[0]) * h01 + (g0 * s0) * h11
                    y += ds; ys.append(y); zs.append(zz); winid.append(wi)
                for q, zq in zip(Sg[1:], Zg[1:]):
                    ys.append(y_lip + q); zs.append(zl + zq); winid.append(wi)
                y = y_lip + Sg[-1]; z = zl + Zg[-1]
                a0 = float(np.degrees(np.arctan(-(Zg[-1] - Zg[-6]) / (Sg[-1] - Sg[-6]))))
                n = int(run / ds)
                for i in range(1, n + 1):
                    a = np.radians(a0 + (out - a0) * smoothstep(i / n))
                    z -= ds * np.tan(a); y += ds; ys.append(y); zs.append(z); winid.append(wi)
                self.windows.append((y_lip - 260, y + 60, wf))
                self.events.append(dict(kind='giant', y=y_lip, D=float(zl - (zl + Zg[-1])), face=70, land=a0, name=nm, s0=s0, sl=sl,
                                        drop=float(zl - z), yend=y))
            else:
                raise ValueError(k)
        self.Ey, self.Ez = np.array(ys), np.array(zs)
        self.Es = gaussian_filter1d(self.Ez, sigma / ds, mode='nearest')
        self.winid = np.array(winid)

    def E(self, yy):
        return np.interp(yy, self.Ey, self.Ez)

    # ---------------- база ----------------
    def base(self, noise_amp=18.0):
        X, Y = self.X, self.Y
        yw = Y + self.warp(X)
        Ez = np.interp(yw, self.Ey, self.Ez)
        Es = np.interp(yw, self.Ey, self.Es)
        W = np.ones(X.shape)
        for (y0, y1, wf) in self.windows:
            if wf is None:
                continue
            m = (yw >= y0) & (yw <= y1)
            # плавный край окна (по y) — чтобы вес не рвал поверхность
            t = np.minimum(yw[m] - y0, y1 - yw[m]) / 80.0
            W[m] = 1 + (wf(X[m]) - 1) * smoothstep(t)
        z = Es + W * (Ez - Es)
        dx = X - self.meander(Y)
        z += self.bowl * dx ** 2
        e = np.clip((np.abs(X) - self.edge) / 520, 0, None)
        z += 520 * e ** 1.7 + 40 * smoothstep((np.abs(X) - self.edge + 40) / 60)   # бортовые горы — видимая причина границы
        n1 = noise2(X.shape, 110, self.seed)
        n2 = noise2(X.shape, 45, self.seed + 1)
        quiet = np.ones(X.shape)
        for ev in self.events:
            if ev['kind'] == 'giant':
                quiet -= 0.85 * smoothstep(1 - np.maximum(ev['y'] - 300 - yw, yw - ev['yend']).clip(0) / 200)
        quiet = np.clip(quiet, 0.15, 1)
        z += (noise_amp * n1 + 4 * n2) * quiet + 120 * np.clip(e, 0, 1) * n2
        # стартовая полка и финишная чаша
        self.Z = z
        self.Zbase = z.copy()

    def area(self, x0, x1, y0, y1, zt, soft=160):
        X, Y = self.X, self.Y
        dx = np.clip(np.maximum(x0 - X, X - x1), 0, None)
        dy = np.clip(np.maximum(y0 - Y, Y - y1), 0, None)
        wgt = smoothstep(1 - np.hypot(dx, dy) / soft)
        self.Z = self.Z * (1 - wgt) + zt * wgt

    # ---------------- штампы ----------------
    def _near(self, x, y, pad):
        tree = cKDTree(np.c_[x, y])
        bb = (self.X > x.min() - pad) & (self.X < x.max() + pad) & (self.Y > y.min() - pad) & (self.Y < y.max() + pad)
        idx = np.where(bb.ravel())[0]
        P = np.c_[self.X.ravel()[idx], self.Y.ravel()[idx]]
        d, ii = tree.query(P, distance_upper_bound=pad)
        ok = np.isfinite(d)
        idx, d, ii, P = idx[ok], d[ok], ii[ok], P[ok]
        n = len(x)
        tx = x[np.clip(ii + 1, 0, n - 1)] - x[np.clip(ii - 1, 0, n - 1)]
        ty = y[np.clip(ii + 1, 0, n - 1)] - y[np.clip(ii - 1, 0, n - 1)]
        side = np.sign(tx * (P[:, 1] - y[ii]) - ty * (P[:, 0] - x[ii]))   # >0 — слева по ходу (x−), если идём вниз (+y)
        # проекция за концы → «за концом», режем
        end = (ii == 0) | (ii == n - 1)
        return idx, d, ii, side, end

    def _put(self, idx, val, feat=None):
        A = self.add.ravel()
        A[idx] = np.maximum(A[idx], val)
        self.add = A.reshape(self.X.shape)
        if feat is not None:
            F = self.featmask.ravel(); F[idx[feat]] = True; self.featmask = F.reshape(self.X.shape)

    def taper(self, ss, L, ramp=160):
        return smoothstep(ss / ramp) * smoothstep((L - ss) / ramp)

    def spine(self, pts, h=22, R=24, a=58, name='', ramp=180):
        """спайн: два квотерпайпа спиной к спине, острый (скруглённый) гребень — перелёт на соседнюю линию"""
        x, y, ss = poly(pts)
        ut = qp_top(h, R, a)
        W = ut + 3
        idx, d, ii, side, end = self._near(x, y, W + 2)
        hh = h * self.taper(ss[ii], ss[-1], ramp)
        u = W - d
        val = np.where(end, 0, qp(u, hh, R, a))
        self._put(idx, val, feat=val > 2)
        self.stamps.append(dict(kind='spine', x=x, y=y, h=h, W=W, name=name))
        return dict(x=x, y=y)

    def bank(self, pts, side, h=20, R=26, a=62, inner=0, deck=24, back=24, name='', ramp=160, kind='bank'):
        """борт-квотерпайп с одной стороны линии (side=+1 слева/−1 справа по ходу), за кромкой полка и откос назад"""
        x, y, ss = poly(pts)
        ut = qp_top(h, R, a)
        pad = inner + ut + deck + h / np.tan(np.radians(back)) + 4
        idx, d, ii, sd, end = self._near(x, y, pad)
        tp = self.taper(ss[ii], ss[-1], ramp)
        hh = h * tp
        u = np.where(sd == side, d - inner, -1)
        wall = qp(u, hh, R, a)
        outer = np.clip(hh - np.clip(u - ut - deck, 0, None) * np.tan(np.radians(back)), 0, None)
        val = np.where(u <= ut, wall, outer)
        val = np.where(end | (u < 0), 0, val)
        self._put(idx, val, feat=(u > 0) & (u < ut + deck + 6) & (val > 2))
        self.stamps.append(dict(kind=kind, x=x, y=y, h=h, side=side, inner=inner, name=name))
        return dict(x=x, y=y)

    def pipe(self, pts, h=20, R=26, a=72, flat=70, deck=22, name=''):
        self.bank(pts, +1, h, R, a, inner=flat / 2, deck=deck, name=name, kind='pipe')
        self.bank(pts, -1, h, R, a, inner=flat / 2, deck=deck, name='', kind='pipe_')

    # ---------------- линии ----------------
    def line(self, name, diff, pts, main=False):
        x, y, ss = poly(pts, 3.0)
        L = dict(name=name, diff=diff, x=x, y=y, main=main)
        self.lines.append(L)
        return L

    def finalize(self, sigma_cells=1.0):
        self.Z = gaussian_filter(self.Z + self.add, sigma_cells)

    # ---------------- гиганты ----------------
    def sample(self, x, y, Z=None):
        Z = self.Z if Z is None else Z
        x = np.atleast_1d(np.asarray(x, float)); y = np.atleast_1d(np.asarray(y, float))
        return map_coordinates(Z, [(y - (YMIN + 2)) / 4, (x - (XMIN + 2)) / 4], order=1, mode='nearest')

    def giant(self, id_, x0, ev_name, name='', hw=150):
        """кикер XL гиганта на кромке профиля-ступени ev_name (по x0); полёт — по +y"""
        ev = [e for e in self.events if e['kind'] == 'giant' and e['name'] == ev_name][0]
        y0 = ev['y'] - float(self.warp(np.array([x0]))[0])
        self.giants.append(dict(id=id_, x=x0, y=y0, ux=0.0, uy=1.0, name=name, ev=ev, hw=hw))
        yw = self.Y + self.warp(self.X)
        self.airmask |= (yw > ev['y'] + 8) & (yw < ev['y'] + ev['s0']) & (np.abs(self.X - x0) < hw)

    # ---------------- анализ ----------------
    def jump_sim(self, x, y, ux, uy, zlip, h, rho, v, maxd=1600):
        sl = float(np.degrees(np.arctan2(self.sample(x - ux * 40, y - uy * 40)[0] - self.sample(x, y)[0], 40)))
        th = np.radians(rho - sl)
        vx, vz = v * np.cos(th), v * np.sin(th)
        ss = np.arange(0, maxd, 2.0)
        gz = self.sample(x + ux * ss, y + uy * ss)
        t = np.arange(0.05, 10, 0.02)
        sa = vx * t; za = zlip + h + vz * t - 0.5 * G * t * t
        gg = np.interp(sa, ss, gz)
        hit = np.where(za < gg)[0]
        if not len(hit):
            return dict(t=10, rel=99, sl=sl, land=maxd, hmax=0, s=sa, z=za)
        k = hit[0]; j = int(np.searchsorted(ss, sa[k]))
        gs = np.degrees(np.arctan2(gz[max(j - 5, 0)] - gz[min(j + 5, len(gz) - 1)], 20))
        va = np.degrees(np.arctan2(-(vz - G * t[k]), vx))
        hmax = float((za[:k + 1] - gg[:k + 1]).max())
        return dict(t=float(t[k]), rel=float(va - gs), sl=sl, land=float(sa[k]), hmax=hmax, s=sa[:k + 1], z=za[:k + 1])

    def line_profile(self, L):
        z = self.sample(L['x'], L['y'])
        s = np.r_[0, np.cumsum(np.hypot(np.diff(L['x']), np.diff(L['y'])))]
        return s, z

    def times(self, L, v=VREF):
        s, z = self.line_profile(L)
        seg = np.hypot(np.diff(s), np.diff(z))
        return s, np.r_[0, np.cumsum(seg)] / v
