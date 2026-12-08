"""level-v5: картинки — 3D с вершины, вид сверху с линиями, профиль главной линии; лист вариантов."""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import LightSource, to_rgb
from matplotlib.collections import PolyCollection
from matplotlib.lines import Line2D
import matplotlib.patheffects as pe
from gen5 import COL, VREF, CELL

plt.rcParams['font.family'] = 'DejaVu Sans'
STROKE = [pe.withStroke(linewidth=3, foreground='white')]


def shaded(V, Z, step, vert=1.6, az=300, alt=36):
    gy, gx = np.gradient(Z, CELL * step)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    snow = np.array([0.94, 0.96, 0.995]); rock = np.array([0.45, 0.42, 0.45])
    t = np.clip((slope - 48) / 10, 0, 1)[..., None]
    rgb = snow * (1 - t) + rock * t
    fm = V.forest[::step, ::step] if hasattr(V, 'forest') else None
    if fm is not None:
        rng = np.random.default_rng(3)
        dots = rng.random(Z.shape) < 0.45
        rgb = np.where((fm & dots)[..., None], np.array([0.30, 0.47, 0.38]), rgb)
    ls = LightSource(azdeg=az, altdeg=alt)
    hs = ls.hillshade(Z, vert_exag=vert, dx=CELL * step, dy=CELL * step)
    shade = np.array([0.55, 0.62, 0.80]); k = hs[..., None]
    return np.clip(rgb * (0.30 + 0.80 * k) * (shade + (1 - shade) * k), 0, 1), slope


def top(V, path, rep):
    st = 2
    Z = V.Z[::st, ::st]
    img, slope = shaded(V, Z, st)
    fig, ax = plt.subplots(figsize=(7.6, 16), dpi=110)
    ext = [V.xs[0], V.xs[-1], V.ys[-1], V.ys[0]]
    ax.imshow(img, extent=ext, origin='upper', interpolation='bilinear')
    ax.contour(V.xs[::st], V.ys[::st], Z, levels=np.arange(0, 9000, 100), colors='k', linewidths=0.22, alpha=0.3)
    # штампы
    for s in V.stamps:
        if s['kind'] == 'spine':
            ax.plot(s['x'], s['y'], color='#7a3cff', lw=3.2, alpha=0.85, zorder=4)
        elif s['kind'] in ('bank', 'pipe', 'berm'):
            off = (s['inner'] + 14) * s['side']
            x, y = s['x'], s['y']
            tx, ty = np.gradient(x), np.gradient(y); n = np.hypot(tx, ty) + 1e-9
            # side>0 — слева по ходу: нормаль (ty, −tx)
            nx, ny = -ty / n, tx / n
            ax.plot(x + nx * off, y + ny * off, color='#ff7a00', lw=2.6, alpha=0.9, zorder=4)
    for L in V.lines:
        ax.plot(L['x'], L['y'], color=COL[L['diff']], lw=2.6 if L['main'] else 2.0, zorder=5,
                path_effects=[pe.withStroke(linewidth=4, foreground='k')] if L['main'] else None)
    for ev in V.events:
        if ev['kind'] in ('step', 'giant'):
            xx = V.xs
            yy = ev['y'] - V.warp(xx)
            ax.plot(xx[np.abs(xx) < 1000], yy[np.abs(xx) < 1000], color='#c0002a', lw=1.4, ls='--', zorder=4)
            ax.text(1010, ev['y'] - V.warp(1000), (f"дроп {ev['D']:.0f}" if ev['kind'] == 'step' else f"обрыв {ev['name']}"), fontsize=7.5, color='#a00020', path_effects=STROKE, va='center')
    for g in V.giants:
        ax.plot(g['x'], g['y'], marker='*', ms=18, color='#ff8a00', mec='k', mew=0.9, zorder=9)
        ax.plot([g['x'], g['x'] + g['ux'] * g['sim']['land']], [g['y'], g['y'] + g['uy'] * g['sim']['land']], color='#ff8a00', lw=2, ls=':', zorder=8)
        ax.text(g['x'] + 70, g['y'], f"{g['id']} {g['tt']:.1f} с", fontsize=9, weight='bold', color='#b33c00', zorder=10, path_effects=STROKE)
    for k in V.kickers:
        if not k['giant']:
            ax.plot(k['lx'], k['ly'], marker='^', ms=5 if k['size'] == 'S' else 6.5, color='#00b7c7', mec='k', mew=0.5, zorder=7)
    for r in V.rails:
        ax.plot([r['x0'], r['x1']], [r['y0'], r['y1']], color='#ffd21f', lw=3.5, zorder=7, path_effects=[pe.withStroke(linewidth=5, foreground='k')])
    for m in V.marks:
        if m['kind'] == 'dropin':
            ax.plot(m['x'], m['y'], marker='v', ms=10, color=COL[m['diff']], mec='k', zorder=9)
        elif m['kind'] == 'finish':
            ax.plot([m['x'] - 450, m['x'] + 450], [m['y']] * 2, color='k', lw=5, zorder=8)
            ax.plot([m['x'] - 450, m['x'] + 450], [m['y']] * 2, color='w', lw=3, ls=(0, (3, 3)), zorder=9)
        elif m['kind'] == 'label':
            ax.text(m['x'], m['y'], m['text'], fontsize=m.get('fs', 7.5), color='#111', zorder=10, path_effects=STROKE, ha=m.get('ha', 'left'))
    for L in V.lines:
        if not L['main']:
            continue
        s, t = V.times(L)
        for T in range(10, int(t[-1]) + 1, 10):
            k = int(np.searchsorted(t, T))
            if k < len(L['x']):
                ax.plot(L['x'][k], L['y'][k], 'o', ms=5, color='w', mec='k', zorder=9)
                ax.text(L['x'][k] - 60, L['y'][k], f'{T}с', fontsize=7, ha='right', va='center', zorder=10, path_effects=STROKE)
    ax.set_xlim(V.xs[0], V.xs[-1]); ax.set_ylim(V.ys[-1], V.ys[0])
    ax.set_xlabel('x, studs'); ax.set_ylabel('y вниз по склону, studs')
    ax.set_title(f'{V.title}\nвид сверху (вверху старт)', fontsize=11, weight='bold')
    h = [Line2D([], [], color=COL['green'], lw=3, label='главная (TrackNode)'),
         Line2D([], [], color=COL['blue'], lw=3, label='средние линии'),
         Line2D([], [], color=COL['red'], lw=3, label='рискованные'),
         Line2D([], [], color='#7a3cff', lw=3, label='спайн (h 16–26)'),
         Line2D([], [], color='#ff7a00', lw=3, label='борт / берма / пайп (h 14–24)'),
         Line2D([], [], color='#c0002a', lw=1.5, ls='--', label='кромка дропа'),
         Line2D([], [], marker='*', color='#ff8a00', ls='', ms=12, mec='k', label='большой прыжок'),
         Line2D([], [], marker='^', color='#00b7c7', ls='', ms=7, mec='k', label='кикер S/M/L'),
         Line2D([], [], color='#ffd21f', lw=4, label='перила / бокс'),
         Line2D([], [], marker='o', color='w', ls='', mec='k', label=f'каждые 10 с ({VREF:.0f} st/s)')]
    ax.legend(handles=h, loc='lower left', fontsize=6.8, framealpha=0.88)
    fig.tight_layout(); fig.savefig(path); plt.close(fig)


def persp(V, path, cam=(0, -1300, None), pitch=-30, fov=66, stride=3, W=1600, H=900, title='', yaw=0.0):
    Zf = V.Z
    st = stride
    Z = Zf[::st, ::st]; X = V.X[::st, ::st]; Y = V.Y[::st, ::st]
    rgb, slope = shaded(V, Z, st, vert=1.9, az=235, alt=30)
    tex = rgb.copy()
    for L in V.lines:
        c = np.array(to_rgb(COL[L['diff']]))
        ci = ((L['y'] - V.ys[0]) / (CELL * st)).astype(int); cj = ((L['x'] - V.xs[0]) / (CELL * st)).astype(int)
        for di in range(-1, 2):
            for dj in range(-1, 2):
                a = np.clip(ci + di, 0, tex.shape[0] - 1); b = np.clip(cj + dj, 0, tex.shape[1] - 1)
                tex[a, b] = tex[a, b] * 0.25 + c * 0.75
    cx, cy, cz = cam
    if cz is None:
        cz = V.sample(cx, max(cy, -880))[0] + 1300
    yw = np.radians(yaw)
    dx0, dy0 = X - cx, Y - cy
    dx = dx0 * np.cos(yw) - dy0 * np.sin(yw); dy = dx0 * np.sin(yw) + dy0 * np.cos(yw)
    dz = Z - cz
    p = np.radians(pitch)
    fwd = dy * np.cos(p) + dz * np.sin(p)
    upv = -dy * np.sin(p) + dz * np.cos(p)
    f = (W / 2) / np.tan(np.radians(fov / 2))
    with np.errstate(divide='ignore', invalid='ignore'):
        sx = W / 2 + f * dx / fwd
        sy = H / 2 - f * upv / fwd

    def q(a):
        return np.stack([a[:-1, :-1], a[:-1, 1:], a[1:, 1:], a[1:, :-1]], -1)
    QX, QY, QF = q(sx), q(sy), q(fwd)
    depth = QF.mean(-1)
    col = tex[:-1, :-1]
    vis = QF.min(-1) > 20
    fog = np.clip((depth - 1200) / 14000, 0, 0.7)[..., None]
    sky = np.array([0.74, 0.83, 0.95])
    col = col * (1 - fog) + sky * fog
    vis &= (QX.max(-1) > -100) & (QX.min(-1) < W + 100) & (QY.max(-1) > -100) & (QY.min(-1) < H + 300)
    order = np.argsort(-depth[vis])
    polys = np.stack([QX[vis], QY[vis]], -1)[order]
    cols = col[vis][order]
    fig = plt.figure(figsize=(W / 100, H / 100), dpi=100)
    ax = fig.add_axes([0, 0, 1, 1])
    grad = np.linspace(0, 1, 256)[:, None]
    ax.imshow(np.dstack([0.35 + 0.39 * grad, 0.55 + 0.28 * grad, 0.85 + 0.10 * grad]) * np.ones((1, 4, 1)), extent=[0, W, H, 0], aspect='auto')
    ax.add_collection(PolyCollection(polys, facecolors=cols, edgecolors=cols, linewidths=0.35, antialiaseds=False))
    # гиганты — оранжевые траектории
    for g in V.giants:
        ss = g['sim']['s']
        gx = g['x'] + g['ux'] * ss; gy = g['y'] + g['uy'] * ss
        gz = g['sim']['z']
        ddx0, ddy0 = gx - cx, gy - cy
        ddx = ddx0 * np.cos(yw) - ddy0 * np.sin(yw); ddy = ddx0 * np.sin(yw) + ddy0 * np.cos(yw)
        ddz = gz - cz
        fw = ddy * np.cos(p) + ddz * np.sin(p); uv = -ddy * np.sin(p) + ddz * np.cos(p)
        ok = fw > 20
        ax.plot((W / 2 + f * ddx / fw)[ok], (H / 2 - f * uv / fw)[ok], color='#ff8a00', lw=2, ls='--')
    ax.set_xlim(0, W); ax.set_ylim(H, 0); ax.axis('off')
    ax.text(18, 36, title, fontsize=17, weight='bold', color='white', path_effects=[pe.withStroke(linewidth=4, foreground='#123')])
    fig.savefig(path); plt.close(fig)


def profile(V, path, extra=None):
    L = [l for l in V.lines if l['main']][0]
    s, z = V.line_profile(L)
    _, t = V.times(L)
    fig = plt.figure(figsize=(16, 11), dpi=100)
    ax = fig.add_axes([0.05, 0.56, 0.93, 0.38])
    ax.fill_between(s, z, z.min() - 400, color='#d4d8df')
    ax.plot(s, z, color=COL[L['diff']], lw=2.2)
    gi = []
    for k in V.kickers:
        d = np.hypot(L['x'] - k['lx'], L['y'] - k['ly'])
        i = int(np.argmin(d))
        if d[i] < 60:
            ax.plot(s[i], z[i] + 4, marker='^', color='#ff8a00' if k['giant'] else '#00b7c7', mec='k', ms=12 if k['giant'] else 7, zorder=5)
            if k['giant']:
                g = [g for g in V.giants if g['id'] == k['id']][0]
                ax.plot(s[i] + g['sim']['s'], g['sim']['z'], color='#ff8a00', ls='--', lw=1.8)
                ax.text(s[i], z[i] + 230, f"{g['id']}: {g['tt']:.1f} с", fontsize=9, color='#a33a00', weight='bold')
                gi.append((g, i))
    for ev in V.events:
        i = int(np.argmin(np.abs(L['y'] + V.warp(L['x']) - ev['y'])))
        if ev['kind'] == 'step':
            ax.annotate(f"дроп {ev['D']:.0f}", (s[i], z[i]), xytext=(s[i] + 60, z[i] + 330), fontsize=8, color='#a00020',
                        arrowprops=dict(arrowstyle='-', color='#a00020', lw=0.8))
    ax2 = ax.twiny(); ax2.set_xlim(s[0], s[-1])
    ticks = [int(np.searchsorted(t, T)) for T in range(0, int(t[-1]) + 1, 10)]
    ticks = [k for k in ticks if k < len(s)]
    ax2.set_xticks(s[ticks]); ax2.set_xticklabels([f'{t[k]:.0f}с' for k in ticks], fontsize=8)
    ax.set_xlim(s[0], s[-1]); ax.grid(alpha=0.3); ax.set_ylabel('высота, studs')
    ax.set_title(f"{L['name']} — {s[-1]:.0f} st, перепад {z[0] - z[-1]:.0f} st, ≈{t[-1]:.0f} с при {VREF:.0f} st/s (масштаб по высоте ×1, весь спуск)",
                 loc='left', color=COL[L['diff']], weight='bold', fontsize=10, pad=20)
    # крупно: самый большой прыжок, 1:1
    if gi:
        g, i = max(gi, key=lambda q: q[0]['tt'])
        bx = fig.add_axes([0.05, 0.05, 0.6, 0.42])
        a0, a1 = s[i] - 500, s[i] + 1500
        m = (s > a0) & (s < a1)
        bx.fill_between(s[m], z[m], z[m].min() - 200, color='#d4d8df')
        bx.plot(s[m], z[m], color=COL['green'], lw=2.4)
        for v, c in ((0, '#ffb35c'), (1, '#ff8a00'), (2, '#c45500')):
            pass
        for vv, cc in ((150.0, '#ffc27a'), (175.0, '#ff8a00'), (200.0, '#b34700')):
            r = V.jump_sim(g['x'], g['y'], g['ux'], g['uy'], V.sample(g['x'], g['y'])[0], 12, 26, vv, maxd=2600)
            bx.plot(s[i] + r['s'], r['z'], color=cc, ls='--', lw=1.8, label=f"{vv:.0f} st/s: {r['t']:.1f} с, посадка {r['rel']:+.0f}°")
        bx.set_aspect('equal'); bx.set_xlim(a0, a1); bx.grid(alpha=0.3)
        bx.legend(loc='upper right', fontsize=8)
        bx.set_title(f"{g['id']} «{g['name']}» крупно (1:1): кикер XL → провал → посадочный склон под все скорости 140–200", loc='left', fontsize=10, weight='bold', color='#a33a00')
        cx = fig.add_axes([0.69, 0.05, 0.29, 0.42]); cx.axis('off')
        lines = [f"{gg['id']} {gg['name']}: {gg['ts'][0]:.1f}/{gg['ts'][1]:.1f}/{gg['ts'][2]:.1f} с, h {gg['hh']:.0f}, посадка {gg['rels'][1]:+.0f}°" for gg in V.giants]
        nk = sum(1 for k in V.kickers if not k['giant'])
        lines += ['', f"кикеров S/M/L: {nk}, перил/боксов: {len(V.rails)}", f"спайнов: {sum(1 for q in V.stamps if q['kind'] == 'spine')}, "
                  f"бортов/берм/пайпов: {sum(1 for q in V.stamps if q['kind'] in ('bank', 'berm', 'pipe'))}",
                  f"дропов-уступов: {sum(1 for e in V.events if e['kind'] == 'step')}"]
        cx.text(0, 1, 'Большие прыжки (150/175/200 st/s):\n' + '\n'.join(lines), va='top', fontsize=9.5, family='DejaVu Sans')
    fig.savefig(path); plt.close(fig)
