import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import LightSource
from matplotlib.collections import PolyCollection, LineCollection
import matplotlib.patheffects as pe
from tgen import COL, CELL, V_REF

plt.rcParams['font.family'] = 'DejaVu Sans'
STROKE = [pe.withStroke(linewidth=3, foreground='white')]


def material_rgb(V):
    Z = V.Z
    gy, gx = np.gradient(Z, CELL)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    snow = np.array([0.93, 0.95, 0.99]); rock = np.array([0.42, 0.40, 0.42])
    ice = np.array([0.55, 0.85, 0.97]); forest = np.array([0.38, 0.55, 0.45])
    t = np.clip((slope - 40) / 14, 0, 1)[..., None]
    rgb = snow * (1 - t) + rock * t
    f = V.forest[..., None] & (slope < 38)[..., None]
    # лес «пятнами»
    rng = np.random.default_rng(3)
    dots = rng.random(Z.shape) < 0.35
    rgb = np.where(f & dots[..., None], forest, rgb)
    rgb = np.where(V.ice[..., None], ice, rgb)
    return rgb, slope


def shaded(V, vert=1.4, az=300, alt=38):
    rgb, slope = material_rgb(V)
    ls = LightSource(azdeg=az, altdeg=alt)
    hs = ls.hillshade(V.Z, vert_exag=vert, dx=CELL, dy=CELL)
    shade = np.array([0.55, 0.62, 0.80])
    k = hs[..., None]
    out = rgb * (0.30 + 0.80 * k) * (shade + (1 - shade) * k)
    return np.clip(out, 0, 1), slope


def draw_lines_2d(ax, V, lw=2.4):
    for L in V.lines:
        if L['hidden']:
            continue
        c = COL[L['diff']]
        x, y, m = L['x'], L['y'], L['mode']
        for mode, ls in ((0, '-'), (1, ':'), (2, '--')):
            seg = np.where(m == mode, 1.0, np.nan)
            ax.plot(x * seg, y * seg, ls, color=c, lw=lw if mode != 1 else lw * 0.9,
                    solid_capstyle='round', zorder=5)
        for (a, b) in L['rails']:
            mm = (y >= a) & (y <= b)
            ax.plot(x[mm], y[mm], color='k', lw=lw + 2.2, zorder=6)
            ax.plot(x[mm], y[mm], color='#ffd21f', lw=lw - 0.6, ls=(0, (2, 2)), zorder=7)
        for (a, b, r, al) in L['pipe']:
            mm = (y >= a) & (y <= b)
            ax.plot(x[mm], y[mm], color='#9b4dff', lw=lw + 5, alpha=0.45, zorder=4)


def top(V, path, jumps):
    img, slope = shaded(V)
    fig, ax = plt.subplots(figsize=(7.2, 16), dpi=110)
    ext = [V.xs[0], V.xs[-1], V.ys[-1], V.ys[0]]
    ax.imshow(img, extent=ext, origin='upper', interpolation='bilinear')
    lv = np.arange(0, 6000, 100)
    ax.contour(V.X, V.Y, V.Z, levels=lv, colors='k', linewidths=0.25, alpha=0.35)
    draw_lines_2d(ax, V)
    for z in V.zones:
        if z['text']:
            ax.text(z['x1'] + 20, (z['y0'] + z['y1']) / 2, z['text'], fontsize=7, color='#234',
                    rotation=90, va='center', path_effects=STROKE)
    for J in jumps:
        L = J['L']
        k = int(np.argmin(np.abs(L['y'] - J['y'])))
        ax.plot(L['x'][k], L['y'][k], marker='*', ms=17, color='#ff8a00', mec='k', mew=0.9, zorder=9)
        ax.text(L['x'][k] + 60, L['y'][k], f"{J['id']} {J['r']['t']:.1f} c", fontsize=8.5, weight='bold',
                color='#b33c00', zorder=10, path_effects=STROKE)
    for m in V.marks:
        if m['kind'] == 'dropin':
            ax.plot(m['x'], m['y'], marker='v', ms=10, color=COL[m['diff']], mec='k', zorder=9)
        elif m['kind'] == 'cave':
            ax.plot(m['x'], m['y'], marker='o', ms=9, color='#222', mec='w', zorder=9)
        elif m['kind'] == 'lobby':
            ax.add_patch(plt.Rectangle((m['x'] - 260, m['y'] - 330), 520, 300, fc='#ffcc44', ec='k', alpha=0.85, zorder=8))
        elif m['kind'] == 'finish':
            ax.plot([m['x'] - 220, m['x'] + 220], [m['y']] * 2, color='k', lw=5, zorder=8)
            ax.plot([m['x'] - 220, m['x'] + 220], [m['y']] * 2, color='w', lw=3, ls=(0, (3, 3)), zorder=9)
        if m['text']:
            ax.text(m['x'] + m.get('dx', 70), m['y'] + m.get('dy', 0), m['text'], fontsize=m.get('fs', 7.5),
                    color='#111', zorder=10, path_effects=STROKE, ha=m.get('ha', 'left'))
    # отметки времени на главной линии
    for L in V.lines:
        if not L['main']:
            continue
        s, t = V.times(L)
        for T in range(10, int(t[-1]) + 1, 10):
            k = int(np.searchsorted(t, T))
            if k < len(L['x']):
                ax.plot(L['x'][k], L['y'][k], 'o', ms=5, color='w', mec='k', zorder=9)
                ax.text(L['x'][k] - 70, L['y'][k], f'{T}с', fontsize=7, ha='right', va='center',
                        zorder=10, path_effects=STROKE)
    ax.set_xlim(V.xs[0], V.xs[-1]); ax.set_ylim(V.ys[-1], V.ys[0])
    ax.set_xlabel('x, studs'); ax.set_ylabel('y вниз по склону, studs')
    ax.set_title(f'{V.title}\nвид сверху (север = лобби)', fontsize=11, weight='bold')
    # легенда
    from matplotlib.lines import Line2D
    h = [Line2D([], [], color=COL['green'], lw=3, label='безопасная'),
         Line2D([], [], color=COL['blue'], lw=3, label='средняя'),
         Line2D([], [], color=COL['red'], lw=3, label='рискованная (выше)'),
         Line2D([], [], color='k', ls='--', lw=2, label='пещера / туннель'),
         Line2D([], [], color='k', ls=':', lw=2, label='полёт'),
         Line2D([], [], color='#ffd21f', lw=4, label='перила'),
         Line2D([], [], color='#9b4dff', lw=7, alpha=0.45, label='хафпайп-жёлоб'),
         Line2D([], [], marker='*', color='#ff8a00', ls='', ms=12, mec='k', label='гигантский прыжок'),
         Line2D([], [], marker='o', color='w', ls='', mec='k', label='каждые 10 с (150 st/s)')]
    ax.legend(handles=h, loc='lower left', fontsize=7, framealpha=0.85)
    fig.tight_layout(); fig.savefig(path); plt.close(fig)


def persp(V, path, cam=(0, -1900, None), pitch=-31, fov=64, stride=2, W=1600, H=900, title=''):
    rgb, slope = shaded(V, vert=2.0, az=235, alt=32)
    # линии на текстуре (окклюзия «бесплатно»)
    tex = rgb.copy()
    for L in V.lines:
        if L['hidden']:
            continue
        c = np.array(matplotlib.colors.to_rgb(COL[L['diff']]))
        m = L['mode'] == 0
        ci = ((L['y'][m] - V.ys[0]) / CELL).astype(int); cj = ((L['x'][m] - V.xs[0]) / CELL).astype(int)
        for di in range(-3, 4):
            for dj in range(-3, 4):
                a = np.clip(ci + di, 0, tex.shape[0] - 1); b = np.clip(cj + dj, 0, tex.shape[1] - 1)
                tex[a, b] = c
    Z = V.Z[::stride, ::stride]; X = V.X[::stride, ::stride]; Y = V.Y[::stride, ::stride]
    T = tex[::stride, ::stride]
    cx, cy, cz = cam
    if cz is None:
        cz = V.sample(np.array([0.0]), np.array([0.0]))[0] + 1900
    p = np.radians(pitch)
    # камера смотрит +y, наклон вниз
    dx, dy, dz = X - cx, Y - cy, Z - cz
    fwd = dy * np.cos(p) + dz * np.sin(p)
    upv = -dy * np.sin(p) + dz * np.cos(p)
    f = (W / 2) / np.tan(np.radians(fov / 2))
    with np.errstate(divide='ignore', invalid='ignore'):
        sx = W / 2 + f * dx / fwd
        sy = H / 2 - f * upv / fwd
    # квады
    def q(a):
        return np.stack([a[:-1, :-1], a[:-1, 1:], a[1:, 1:], a[1:, :-1]], -1)
    QX, QY, QF = q(sx), q(sy), q(fwd)
    depth = QF.mean(-1)
    col = T[:-1, :-1]
    vis = (QF.min(-1) > 30)
    # туман по дальности
    fog = np.clip((depth - 1500) / 15000, 0, 0.75)[..., None]
    sky = np.array([0.72, 0.82, 0.95])
    col = col * (1 - fog) + sky * fog
    vis &= (QX.max(-1) > -200) & (QX.min(-1) < W + 200) & (QY.max(-1) > -200) & (QY.min(-1) < H + 400)
    order = np.argsort(-depth[vis])
    polys = np.stack([QX[vis], QY[vis]], -1)[order]
    cols = col[vis][order]
    fig = plt.figure(figsize=(W / 100, H / 100), dpi=100)
    ax = fig.add_axes([0, 0, 1, 1])
    grad = np.linspace(0, 1, 256)[:, None]
    ax.imshow(np.dstack([0.35 + 0.37 * grad, 0.55 + 0.27 * grad, 0.85 + 0.10 * grad]) * np.ones((1, 4, 1)),
              extent=[0, W, H, 0], aspect='auto')
    pc = PolyCollection(polys, facecolors=cols, edgecolors=cols, linewidths=0.3, antialiaseds=False)
    ax.add_collection(pc)
    ax.set_xlim(0, W); ax.set_ylim(H, 0); ax.axis('off')
    ax.text(18, 34, title, fontsize=17, weight='bold', color='white',
            path_effects=[pe.withStroke(linewidth=4, foreground='#123')])
    fig.savefig(path); plt.close(fig)


def profile(V, path, panels):
    fig, axs = plt.subplots(2, 1, figsize=(16, 12), dpi=100, sharex=False)
    for ax, (L, jumps) in zip(axs, panels):
        s, z, zt = V.line_profile(L)
        _, t = V.times(L)
        ax.fill_between(s, zt, z.min() - 2000, color='#c9ccd3', zorder=1)
        c = COL[L['diff']]
        m = L['mode']
        ax.plot(s, np.where(m == 0, z, np.nan), color=c, lw=2.4, zorder=3, label='поверхность линии')
        tz = np.where(m == 2, L['z'], np.nan)
        ax.plot(s, tz, color='k', lw=2.4, ls='--', zorder=3, label='пол пещеры')
        if np.isfinite(tz).any():
            ax.fill_between(s, tz, tz + 70, where=m == 2, color='#5ac8f0', alpha=0.5, zorder=2, label='пещера (свод ≥70)')
        for (a, b, r, al) in L['pipe']:
            mm = (L['y'] >= a) & (L['y'] <= b)
            ax.axvspan(s[mm][0], s[mm][-1], color='#9b4dff', alpha=0.12, zorder=0)
            ax.text((s[mm][0] + s[mm][-1]) / 2, z[mm].max() + 60, 'хафпайп', ha='center', fontsize=8, color='#62c')
        for (a, b) in L['rails']:
            mm = (L['y'] >= a) & (L['y'] <= b)
            ia, ib = np.where(mm)[0][[0, -1]]
            za, zb = L['z'][max(ia - 1, 0)], L['z'][min(ib + 1, len(z) - 1)]
            ax.plot([s[ia], s[ib]], [za + 8, zb + 8], color='#d4a300', lw=4, zorder=4)
            ax.text(s[mm].mean(), max(za, zb) + 60, 'перила', fontsize=8, ha='center', color='#8a6a00')
        for J in jumps:
            r = J['r']
            ax.plot(r['s'], r['z'], color='#ff8a00', lw=2, ls='--', zorder=5)
            ax.plot(r['s0'], r['z'][0], marker='^', color='#ff8a00', mec='k', ms=9, zorder=6)
            ax.text(r['s0'], r['z'].max() + 70,
                    f"{J['id']}: {r['t']:.1f} c, {r['dist']:.0f} st, h {r['hmax']:.0f}, посадка {r['rel']:+.0f}°",
                    fontsize=8, ha='left', color='#a33a00', weight='bold')
        ax2 = ax.twiny()
        ax2.set_xlim(s[0], s[-1])
        ticks = [int(np.searchsorted(t, T)) for T in range(0, int(t[-1]) + 1, 10)]
        ticks = [k for k in ticks if k < len(s)]
        ax2.set_xticks(s[ticks]); ax2.set_xticklabels([f'{t[k]:.0f}с' for k in ticks], fontsize=8)
        ax.set_xlim(s[0], s[-1])
        ax.set_ylabel('высота, studs')
        ax.set_title(f"{L['label'] or L['name']} — длина {s[-1]:.0f} st (гориз.), перепад {z[0]-z[-1]:.0f} st, ≈{t[-1]:.0f} с при {V_REF:.0f} st/s",
                     fontsize=10, loc='left', color=c, weight='bold', pad=22)
        ax.grid(alpha=0.3)
        lo = min(z.min(), zt.min()) - 150
        hi = max(z.max(), zt[:5].max()) + 350
        span = max((s[-1] - s[0]) * 4.3 / 14.6, hi - lo)
        ax.set_ylim(lo, lo + span)
        ex = span / ((s[-1] - s[0]) * 4.3 / 14.6)
        ax.text(0.995, 0.97, f'вертикаль ×{ex:.1f}', transform=ax.transAxes, ha='right', va='top', fontsize=8, color='#555')
    axs[-1].set_xlabel('расстояние вдоль линии (горизонтальное), studs')
    fig.suptitle(f'{V.title} — профили (вертикаль почти без растяжения), серое — рельеф под линией, пунктир — полёт при AirGravity 60, 150 st/s', fontsize=12, weight='bold')
    fig.tight_layout(); fig.savefig(path); plt.close(fig)
