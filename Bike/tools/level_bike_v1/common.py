"""bike_v1 level layouts: общий генератор рельефа (схемы), рендер top / profile / 3d.
Схемы, не финальный рельеф. Единицы — studs. y — вниз по склону (сверху лобби)."""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patheffects as pe
from matplotlib.colors import LightSource
from matplotlib.lines import Line2D
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline

plt.rcParams['font.family'] = 'DejaVu Sans'
STROKE = [pe.withStroke(linewidth=3, foreground='white')]
G = 60.0          # гравитация в полёте (как Snowboard AirGravity)
VREF = 100.0      # расчётная скорость
COL = {'green': '#22b14c', 'blue': '#2f7de1', 'red': '#e03030'}


def smoothstep(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def densify(pts, step=5.0):
    p = np.asarray(pts, float)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    cs = CubicSpline(d, p, bc_type='natural')
    s = np.arange(0, d[-1], step)
    q = cs(s)
    return q[:, 0], q[:, 1]


def noise(shape, scale_px, seed, amp=1.0):
    r = np.random.default_rng(seed).standard_normal(shape)
    n = gaussian_filter(r, scale_px)
    return n / (n.std() + 1e-9) * amp


class Map:
    def __init__(self, name, title, x0, x1, y0, y1, cell=10.0):
        self.name, self.title, self.cell = name, title, cell
        self.xs = np.arange(x0, x1 + cell, cell)
        self.ys = np.arange(y0, y1 + cell, cell)
        self.X, self.Y = np.meshgrid(self.xs, self.ys)
        self.Z = np.zeros_like(self.X)
        self.canyon = np.zeros_like(self.X)     # 0 лес … 1 каньон
        self.water = np.zeros(self.X.shape, bool)
        self.lines, self.marks, self.wow = [], [], []
        self.lobby = None   # (x, y, w, h)
        self.dropin = []    # [(x0,y0,x1,y1)] кромка
        self.jumps = []     # для профиля: dict(line, s, kind, ang, label)

    # --- выборка ---
    def sample(self, x, y, Z=None):
        Z = self.Z if Z is None else Z
        i = (np.asarray(y) - self.ys[0]) / self.cell
        j = (np.asarray(x) - self.xs[0]) / self.cell
        return map_coordinates(Z, [np.atleast_1d(i), np.atleast_1d(j)], order=1, mode='nearest')

    # --- линии ---
    def line(self, name, diff, pts, main=False, step=5.0):
        x, y = densify(pts, step)
        L = dict(name=name, diff=diff, x=x, y=y, main=main)
        self.lines.append(L)
        return L

    def carve(self, L, half=20.0, blend=40.0, smooth_s=60.0, lip=0.0, lip_off=None, cut=None):
        """Полка трассы: поперечный профиль ровный, вдоль — сглаженный естественный уклон."""
        from scipy.ndimage import gaussian_filter1d
        x, y = L['x'], L['y']
        zt = gaussian_filter1d(self.sample(x, y), smooth_s / 5.0, mode='nearest')
        if cut is not None:
            zt = cut(zt)
        # монотонно вниз (без подъёмов на линии)
        zt = np.minimum.accumulate(zt)
        L['zt'] = zt
        tree = cKDTree(np.c_[x, y])
        pts = np.c_[self.X.ravel(), self.Y.ravel()]
        d, idx = tree.query(pts, distance_upper_bound=half + blend + 40)
        ok = np.isfinite(d)
        dd = np.full(pts.shape[0], 1e9); dd[ok] = d[ok]
        ii = np.zeros(pts.shape[0], int); ii[ok] = idx[ok]
        w = 1 - smoothstep((dd - half) / blend)
        w[~ok] = 0
        Zf = self.Z.ravel().copy()
        Zf = Zf * (1 - w) + zt[ii] * w
        if lip:
            # бортик-сайдхит с низовой стороны
            tx = np.gradient(x); ty = np.gradient(y); n = np.hypot(tx, ty) + 1e-9
            nx, ny = -ty / n, tx / n
            zl = self.sample(x + nx * 120, y + ny * 120); zr = self.sample(x - nx * 120, y - ny * 120)
            sgn = np.where(zl < zr, 1.0, -1.0)
            # знак стороны для каждой клетки
            vx = pts[:, 0] - x[ii]; vy = pts[:, 1] - y[ii]
            side = np.sign(vx * nx[ii] + vy * ny[ii])
            off = half + 10 if lip_off is None else lip_off
            bump = lip * np.exp(-((dd - off) / 14.0) ** 2) * (side == sgn[ii]) * ok
            Zf = Zf + bump
        self.Z = Zf.reshape(self.Z.shape)

    def mark(self, kind, x, y, label='', **kw):
        self.marks.append(dict(kind=kind, x=x, y=y, label=label, **kw))

    def wowp(self, n, x, y, text):
        self.wow.append((n, x, y, text))

    def at(self, L, frac):
        k = int(np.clip(frac, 0, 1) * (len(L['x']) - 1))
        return L['x'][k], L['y'][k]

    def s_of(self, L, x, y):
        k = int(np.argmin(np.hypot(L['x'] - x, L['y'] - y)))
        s = np.r_[0, np.cumsum(np.hypot(np.diff(L['x']), np.diff(L['y'])))]
        return s[k], k

    def length(self, L):
        return float(np.sum(np.hypot(np.diff(L['x']), np.diff(L['y']))))


# ---------------- рендер ----------------
FOREST = np.array([0.27, 0.42, 0.25]); FOREST_D = np.array([0.12, 0.24, 0.13])
DIRT = np.array([0.55, 0.40, 0.26]); SAND = np.array([0.86, 0.55, 0.33])
RED = np.array([0.72, 0.30, 0.17]); RED_D = np.array([0.50, 0.20, 0.12])
ROCK = np.array([0.45, 0.43, 0.42]); WATER = np.array([0.20, 0.50, 0.75])


def colors(M, Z, step):
    gy, gx = np.gradient(Z, M.cell * step)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    can = M.canyon[::step, ::step][..., None]
    # лес: трава/хвоя + деревья точками
    rng = np.random.default_rng(7)
    trees = gaussian_filter(rng.random(Z.shape), 1.2) > 0.505
    forest = np.where(trees[..., None], FOREST_D, FOREST)
    rockmix = smoothstep((slope - 34) / 14)[..., None]
    forest = forest * (1 - rockmix) + ROCK * rockmix
    # каньон: полосы песчаника по высоте
    band = (np.sin(Z / 9.0) * 0.5 + 0.5)[..., None]
    cliff = smoothstep((slope - 28) / 16)[..., None]
    canyon = SAND * (1 - cliff) + (RED * band + RED_D * (1 - band)) * cliff
    rgb = forest * (1 - can) + canyon * can
    if hasattr(M, 'rock'):
        rk = M.rock[::step, ::step][..., None]
        rgb = rgb * (1 - rk) + (RED * band + RED_D * (1 - band) * 0.6 + SAND * 0.4 * (1 - band)) * rk
    w = M.water[::step, ::step][..., None]
    rgb = rgb * (1 - w) + WATER * w
    ls = LightSource(azdeg=315, altdeg=38)
    hs = ls.hillshade(Z, vert_exag=1.4, dx=M.cell * step, dy=M.cell * step)[..., None]
    return np.clip(rgb * (0.35 + 0.85 * hs), 0, 1), trees


def trail_mask(M, step, width=26):
    m = np.zeros(M.Z[::step, ::step].shape)
    xs, ys = M.xs[::step], M.ys[::step]
    for L in M.lines:
        tree = cKDTree(np.c_[L['x'], L['y']])
        XX, YY = np.meshgrid(xs, ys)
        d, _ = tree.query(np.c_[XX.ravel(), YY.ravel()], distance_upper_bound=width * 2)
        d = np.where(np.isfinite(d), d, 1e9).reshape(XX.shape)
        m = np.maximum(m, 1 - smoothstep((d - width * 0.5) / width))
    return m


MK = {
    'kick':   dict(marker='^', c='#18c3d6', s=46, lab='кикер RampS/M (ряд = дёрт-джамп линия)'),
    'kickL':  dict(marker='^', c='#ff8a00', s=90, lab='RampL «кикер-стена» (слоупстайл)'),
    'giant':  dict(marker='*', c='#ff8a00', s=320, lab='гигантский прыжок / гэп'),
    'drop':   dict(marker='v', c='#c0002a', s=70, lab='дроп / уступ'),
    'quarter': dict(marker='D', c='#9b4dff', s=50, lab='Quarter / борт-квотерпайп'),
    'rail':   dict(marker='s', c='#ffd400', s=46, lab='Rail (перила/бревно)'),
    'step':   dict(marker='P', c='#ffffff', s=60, lab='Step-up / step-down'),
    'berm':   dict(marker='o', c='#ff6a00', s=60, lab='берма (разворот)'),
}


def top(M, path, legend_extra=None, figsize=(13, 13)):
    st = 2
    Z = M.Z[::st, ::st]
    rgb, _ = colors(M, Z, st)
    tm = trail_mask(M, st)[..., None]
    rgb = rgb * (1 - 0.55 * tm) + DIRT * 0.55 * tm * (1 - M.canyon[::st, ::st][..., None] * 0.4) + SAND * 0.22 * tm * M.canyon[::st, ::st][..., None]
    fig, ax = plt.subplots(figsize=figsize, dpi=110)
    ext = [M.xs[0], M.xs[-1], M.ys[-1], M.ys[0]]
    ax.imshow(np.clip(rgb, 0, 1), extent=ext, origin='upper', interpolation='bilinear')
    ax.contour(M.xs[::st], M.ys[::st], Z, levels=np.arange(-3000, 9000, 50), colors='k', linewidths=0.2, alpha=0.25)
    # граница лес/каньон
    ax.contour(M.xs[::st], M.ys[::st], M.canyon[::st, ::st], levels=[0.5], colors='#ffe0a0', linewidths=1.6, linestyles='-.')
    for L in M.lines:
        ax.plot(L['x'], L['y'], color=COL[L['diff']], lw=3.0 if L['main'] else 2.2, zorder=5,
                path_effects=[pe.withStroke(linewidth=5 if L['main'] else 3.6, foreground='k')])
        ax.annotate('', xy=(L['x'][-1], L['y'][-1]), xytext=(L['x'][-12], L['y'][-12]),
                    arrowprops=dict(arrowstyle='-|>', color=COL[L['diff']], lw=2), zorder=6)
    # north-shore
    for m in M.marks:
        if m['kind'] == 'shore':
            xx, yy = densify(m['pts'], 4)
            ax.plot(xx, yy, color='#8a5a2b', lw=6, zorder=6, solid_capstyle='butt')
            ax.plot(xx, yy, color='#e8c48a', lw=2.4, ls=(0, (1.2, 1.0)), zorder=6)
        if m['kind'] == 'gapline':
            (xa, ya), (xb, yb) = m['pts']
            ax.annotate('', xy=(xb, yb), xytext=(xa, ya), arrowprops=dict(arrowstyle='<->', color='#c0002a', lw=2.2, ls='--'), zorder=7)
        if m['kind'] == 'ledge':
            xx, yy = densify(m['pts'], 4)
            ax.plot(xx, yy, color='#c0002a', lw=1.6, ls='--', zorder=4)
    used = set()
    for m in M.marks:
        if m['kind'] in MK:
            k = MK[m['kind']]
            ax.scatter([m['x']], [m['y']], marker=k['marker'], c=k['c'], s=k['s'], edgecolors='k', linewidths=0.8, zorder=8)
            used.add(m['kind'])
            if m['label']:
                ax.text(m['x'] + 40, m['y'], m['label'], fontsize=7.5, color='#202020', path_effects=STROKE, va='center', zorder=9)
    # лобби / DropIn
    if M.lobby:
        x, y, w, h = M.lobby
        ax.add_patch(plt.Rectangle((x - w / 2, y - h / 2), w, h, fc='#f4f4f4', ec='k', lw=1.5, zorder=7, alpha=0.95))
        ax.text(x, y, 'ЛОББИ', ha='center', va='center', fontsize=9, weight='bold', zorder=8)
    for pl in M.dropin:
        xx, yy = densify(pl, 4)
        ax.plot(xx, yy, color='#ffffff', lw=5, zorder=7, path_effects=[pe.withStroke(linewidth=8, foreground='#ff00aa')])
    if M.dropin:
        pl = np.asarray(M.dropin[0])
        ax.text(pl[:, 0].mean(), pl[:, 1].max() + 80, 'DropIn', ha='center', fontsize=9, color='#ff00aa', weight='bold', path_effects=STROKE, zorder=9)
    # wow
    for n, x, y, t in M.wow:
        ax.scatter([x], [y], s=430, c='#ffd400', edgecolors='k', linewidths=1.5, zorder=10)
        ax.text(x, y, str(n), ha='center', va='center', fontsize=10, weight='bold', zorder=11)
    # метки времени на главной
    L = [l for l in M.lines if l['main']][0]
    s = np.r_[0, np.cumsum(np.hypot(np.diff(L['x']), np.diff(L['y'])))]
    for t in range(10, int(s[-1] / VREF) + 1, 10):
        k = int(np.searchsorted(s, t * VREF))
        if k < len(s):
            ax.scatter([L['x'][k]], [L['y'][k]], s=28, c='white', edgecolors='k', zorder=9)
            ax.text(L['x'][k] - 30, L['y'][k], f'{t}с', fontsize=7, ha='right', va='center', path_effects=STROKE, zorder=9)
    ax.set_xlim(M.xs[0], M.xs[-1]); ax.set_ylim(M.ys[-1], M.ys[0])
    ax.set_xlabel('x, studs'); ax.set_ylabel('y — вниз по склону, studs')
    ax.set_title(M.title + '\nвид сверху (вверху лобби)', fontsize=12, weight='bold')
    h = [Line2D([], [], color=COL['green'], lw=3, label='главная линия'),
         Line2D([], [], color=COL['blue'], lw=2.4, label='средние линии'),
         Line2D([], [], color=COL['red'], lw=2.4, label='рискованные (больше очков)'),
         Line2D([], [], color='#8a5a2b', lw=5, label='north-shore настил (дерево)'),
         Line2D([], [], color='#c0002a', lw=1.6, ls='--', label='кромка дропа / гэп'),
         Line2D([], [], color='#ffe0a0', lw=1.6, ls='-.', label='граница лес → каньон'),
         Line2D([], [], marker='o', ls='', mfc='#ffd400', mec='k', ms=11, label='«вау»-место (№)'),
         Line2D([], [], marker='o', ls='', mfc='white', mec='k', ms=5, label=f'каждые 10 с ({VREF:.0f} st/s)')]
    for k in ('kick', 'kickL', 'giant', 'drop', 'quarter', 'rail', 'step', 'berm'):
        if k in used:
            v = MK[k]
            h.append(Line2D([], [], marker=v['marker'], ls='', mfc=v['c'], mec='k', ms=8 if k != 'giant' else 13, label=v['lab']))
    ax.legend(handles=h, loc='upper left', bbox_to_anchor=(1.01, 1.0), fontsize=8, framealpha=0.95)
    fig.tight_layout(); fig.savefig(path); plt.close(fig)


def jump_arc(M, L, k, ang, v=VREF, lip=0.0):
    x, y = L['x'], L['y']
    s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
    z0 = M.sample(x[k], y[k])[0] + lip
    vx = v * np.cos(np.radians(ang)); vz = v * np.sin(np.radians(ang))
    t = np.arange(0.05, 8, 0.02)
    sp = s[k] + vx * t; zp = z0 + vz * t - 0.5 * G * t * t
    ok = sp < s[-1]
    sp, zp, t = sp[ok], zp[ok], t[ok]
    zg = np.interp(sp, s, L['zg'])
    hit = np.where(zp < zg)[0]
    n = hit[0] if len(hit) else len(t) - 1
    return sp[:n + 1], zp[:n + 1], t[n], float(np.max(zp[:n + 1] - zg[:n + 1]))


def profile(M, path, lines=None):
    lines = lines or [l for l in M.lines if l['main']] + [l for l in M.lines if l['diff'] == 'red' and any(j['line'] is l for j in M.jumps)][:1]
    fig, axes = plt.subplots(len(lines), 1, figsize=(16, 4.6 * len(lines)), dpi=100)
    axes = np.atleast_1d(axes)
    out = []
    for ax, L in zip(axes, lines):
        s = np.r_[0, np.cumsum(np.hypot(np.diff(L['x']), np.diff(L['y'])))]
        z = M.sample(L['x'], L['y']); L['zg'] = z
        ax.fill_between(s, z, z.min() - 150, color='#d8cbb8' if True else None, alpha=0.9)
        # подкраска каньона
        can = M.sample(L['x'], L['y'], M.canyon)
        ax.fill_between(s, z, z.min() - 150, where=can > 0.5, color='#e3a27a', alpha=0.9)
        ax.plot(s, z, color=COL[L['diff']], lw=2.4)
        notes = []
        for j in M.jumps:
            if j['line'] is not L:
                continue
            k = j['k']
            sp, zp, ta, hmax = jump_arc(M, L, k, j['ang'], lip=j.get('lip', 0))
            ax.plot(sp, zp, ls='--', color='#ff8a00', lw=1.8)
            ax.scatter([s[k]], [z[k]], marker='^', c='#ff8a00', edgecolors='k', zorder=5, s=60)
            ax.text(s[k], z[k] + 40, f"{j['label']}\n{ta:.1f} с", fontsize=8, color='#8a3a00', ha='center', path_effects=STROKE)
            notes.append(f"{j['label']}: {ta:.1f} с в воздухе, до {hmax:.0f} st над землёй")
        tt = s[-1] / VREF
        ax.set_title(f"{L['name']}: {s[-1]:.0f} st, перепад {z[0]-z[-1]:.0f} st, ≈{tt:.0f} с при {VREF:.0f} st/s "
                     f"(≈{s[-1]/120:.0f} с при 120, ≈{s[-1]/80:.0f} с при 80)  · бежевый = лес, оранжевый = каньон",
                     loc='left', fontsize=10, color=COL[L['diff']], weight='bold')
        sec = ax.secondary_xaxis('top', functions=(lambda a: a / VREF, lambda a: a * VREF))
        sec.set_xlabel('секунды при 100 st/s', fontsize=8)
        ax.set_ylabel('высота, st'); ax.grid(alpha=0.3)
        ax.set_xlim(0, s[-1]); ax.set_ylim(z.min() - 150, z.max() + 200)
        out.append((L['name'], s[-1], z[0] - z[-1], notes))
    axes[-1].set_xlabel('путь по линии, studs (масштаб по высоте ×1 не соблюдён — вытянуто)')
    fig.suptitle(M.title + ' — профиль спуска', fontsize=13, weight='bold')
    fig.tight_layout(); fig.savefig(path); plt.close(fig)
    return out


def view3d(M, path, elev=28, azim=-90, step=3, zex=1.4, zoom=1.35):
    from mpl_toolkits.mplot3d import Axes3D  # noqa
    Z = M.Z[::step, ::step]
    rgb, _ = colors(M, Z, step)
    tm = trail_mask(M, step, width=34)[..., None]
    rgb = rgb * (1 - 0.6 * tm) + DIRT * 0.6 * tm
    X, Y = M.X[::step, ::step], M.Y[::step, ::step]
    fig = plt.figure(figsize=(16, 9), dpi=100, facecolor="#cfe3f5")
    ax = fig.add_subplot(111, projection='3d', computed_zorder=False); ax.set_facecolor('#cfe3f5')
    ax.set_proj_type('persp', focal_length=0.6)
    ax.plot_surface(X, -Y, Z * zex, facecolors=np.clip(rgb, 0, 1), rstride=1, cstride=1, linewidth=0, antialiased=False, shade=False)
    for L in M.lines:
        z = M.sample(L['x'], L['y']) * zex + 6
        ax.plot(L['x'], -L['y'], z, color=COL[L['diff']], lw=2.6 if L['main'] else 1.8, zorder=10)
    for m in M.marks:
        if m['kind'] == 'shore':
            xx, yy = densify(m['pts'], 4)
            ax.plot(xx, -yy, M.sample(xx, yy) * zex + 14, color='#8a5a2b', lw=4, zorder=11)
        elif m['kind'] in MK:
            k = MK[m['kind']]
            ax.scatter([m['x']], [-m['y']], [M.sample(m['x'], m['y'])[0] * zex + 20], marker=k['marker'], c=k['c'], s=k['s'] * 0.7, edgecolors='k', zorder=12, depthshade=False)
    for n, x, y, t in M.wow:
        zz = M.sample(x, y)[0] * zex + 90
        ax.scatter([x], [-y], [zz], s=260, c='#ffd400', edgecolors='k', zorder=13, depthshade=False)
        ax.text(x, -y, zz, str(n), ha='center', va='center', fontsize=9, weight='bold', zorder=14)
    if M.lobby:
        x, y, w, h = M.lobby
        zz = M.sample(x, y)[0] * zex
        ax.bar3d(x - w / 2, -y - h / 2, zz, w, h, 40, color='#f0f0f0', shade=True, zorder=12)
    ax.set_box_aspect((np.ptp(M.xs), np.ptp(M.ys), np.ptp(M.Z) * zex), zoom=zoom)
    ax.view_init(elev=elev, azim=azim)
    ax.set_axis_off()
    ax.set_title(M.title + ' — 3D, вид от лобби вниз', fontsize=13, weight='bold')
    fig.subplots_adjust(0, 0, 1, 0.95)
    fig.savefig(path, facecolor=fig.get_facecolor()); plt.close(fig)
