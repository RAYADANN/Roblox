"""SKI level-v1: картинки — вид сверху с цветом по уклону, 3D «золотой час», профиль главной линии с траекториями, статистика."""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import LightSource, to_rgb, ListedColormap, BoundaryNorm
from matplotlib.collections import PolyCollection
from matplotlib.lines import Line2D
import matplotlib.patheffects as pe
from gen import COL, VREF, CELL, KICK, POP, YMIN, XMIN

plt.rcParams['font.family'] = 'DejaVu Sans'
STROKE = [pe.withStroke(linewidth=3, foreground='white')]
SL_B = [0, 2, 10, 16, 22, 30, 46, 90]
SL_C = ['#c9ccd2', '#a8dcf0', '#7ccf7a', '#f2df5c', '#f5a142', '#e2533a', '#8d3fd1']
SL_L = ['<2° (стоп)', '2–10°', '10–16°', '16–22°', '22–30°', '30–46° (посадки)', '>46° стенки']
WALL_C = {'spine': '#7a3cff', 'bank': '#ff7a00', 'pipe': '#ff3d8b', 'pipe_': '#ff3d8b', 'bowl': '#ff7a00', 'moguls': '#00a0a0'}


def slope_of(Z, step):
    gy, gx = np.gradient(Z, CELL * step)
    return np.degrees(np.arctan(np.hypot(gx, gy)))


# ---------------------------------------------------------------- вид сверху
def top(V, path):
    st = 2
    Z = V.Z[::st, ::st]
    sl = slope_of(Z, st)
    cm = ListedColormap(SL_C); nm = BoundaryNorm(SL_B, cm.N)
    rgb = cm(nm(sl))[..., :3]
    hs = LightSource(azdeg=300, altdeg=40).hillshade(Z, vert_exag=1.5, dx=CELL * st, dy=CELL * st)
    img = np.clip(rgb * (0.45 + 0.65 * hs[..., None]), 0, 1)
    if hasattr(V, 'forest'):
        fm = V.forest[::st, ::st] & (np.random.default_rng(3).random(Z.shape) < 0.5)
        img[fm] = img[fm] * 0.35 + np.array([0.18, 0.32, 0.2]) * 0.65
    fig = plt.figure(figsize=(7.4, 21.0), dpi=110)
    ax = fig.add_axes([0.11, 0.155, 0.86, 0.80])
    ax.imshow(img, extent=[V.xs[0], V.xs[-1], V.ys[-1], V.ys[0]], origin='upper', interpolation='bilinear')
    ax.contour(V.xs[::st], V.ys[::st], Z, levels=np.arange(-2000, 9000, 100), colors='k', linewidths=0.2, alpha=0.3)
    for s in V.stamps:
        c = WALL_C.get(s['kind'], '#ff7a00')
        if s['kind'] == 'spine':
            ax.plot(s['x'], s['y'], color='#8b5a2b' if s.get('wood') else c, lw=3.2, alpha=0.9, zorder=4)
        elif s['kind'] == 'moguls':
            ax.plot(s['x'], s['y'], color=c, lw=9, alpha=0.45, zorder=4, solid_capstyle='butt')
        elif s['kind'] in ('bank', 'pipe', 'pipe_', 'bowl'):
            off = (s['inner'] + 14) * s['side']
            x, y = s['x'], s['y']
            tx, ty = np.gradient(x), np.gradient(y); n = np.hypot(tx, ty) + 1e-9
            ax.plot(x - ty / n * off, y + tx / n * off, color=c, lw=2.6, alpha=0.9, zorder=4)
    for L in V.lines:
        m = L['y'] <= V.finish_y + 5
        ax.plot(L['x'][m], L['y'][m], color=COL[L['diff']], lw=2.8 if L['main'] else 2.0, zorder=5,
                path_effects=[pe.withStroke(linewidth=4.5, foreground='k')] if L['main'] else None)
    for ev in V.events:
        xx = V.xs[np.abs(V.xs) < V.edge]; yy = ev['y'] - V.warp(xx)
        if ev['kind'] == 'step':
            ax.plot(xx, yy, color='#c0002a', lw=1.3, ls='--', zorder=4)
            ax.text(V.edge + 10, yy[-1], f"уступ {ev['D']:.0f}", fontsize=7.5, color='#a00020', path_effects=STROKE, va='center')
        elif ev['kind'] == 'giant':
            ax.plot(xx, yy, color='#c0002a', lw=1.3, ls='--', zorder=4)
            ax.text(V.edge + 10, yy[-1], f"обрыв {ev['D']:.0f}", fontsize=7.5, color='#a00020', path_effects=STROKE, va='center')
    for g in V.tables + V.giants:
        tab = g in V.tables
        hw = g['hw']
        ax.add_patch(plt.Rectangle((g['x'] - hw, g['y']), 2 * hw, g['ev']['s0'], fc='#ffffff', ec='#8a4b00', lw=1.2, alpha=0.55, zorder=6))
        ax.plot(g['x'], g['y'], marker='s' if tab else '*', ms=10 if tab else 17, color='#ff8a00', mec='k', mew=0.9, zorder=9)
        ax.plot([g['x'], g['x']], [g['y'], g['y'] + g['sim']['land']], color='#ff8a00', lw=2, ls=':', zorder=8)
        ax.text(g['x'] + hw + 20, g['y'] + 60, f"{g['id']} {g['tt']:.1f} с", fontsize=8.5, weight='bold', color='#b33c00', zorder=10, path_effects=STROKE)
    for w in V.woods:
        ax.plot(w['x'], w['y'], marker='D', ms=9, color='#8b5a2b', mec='k', zorder=9)
        ax.text(w['x'] + 40, w['y'] - 40, f"{w['id']} {w['tt']:.1f} с", fontsize=7.5, color='#5a3510', zorder=10, path_effects=STROKE)
    for k in V.kickers:
        if not k['giant']:
            ax.plot(k['lx'], k['ly'], marker='^', ms=5 if k['size'] == 'S' else 6.5, color='#00b7c7', mec='k', mew=0.5, zorder=7)
    for r in V.rails:
        ax.plot([r['x0'], r['x1']], [r['y0'], r['y1']], color='#ffd21f' if r['kind'] == 'Rail' else '#ff4fd8', lw=3.2, zorder=7,
                path_effects=[pe.withStroke(linewidth=5, foreground='k')])
    for m in V.marks:
        if m['kind'] == 'dropin':
            ax.plot(m['x'], m['y'], marker='v', ms=10, color=COL[m['diff']], mec='k', zorder=9)
        elif m['kind'] == 'finish':
            ax.plot([m['x'] - 450, m['x'] + 450], [m['y']] * 2, color='k', lw=5, zorder=8)
            ax.plot([m['x'] - 450, m['x'] + 450], [m['y']] * 2, color='w', lw=3, ls=(0, (3, 3)), zorder=9)
        elif m['kind'] == 'lobby':
            ax.add_patch(plt.Rectangle((m['x0'], m['y0']), m['x1'] - m['x0'], m['y1'] - m['y0'], fc='#d9b48a', ec='#5a3510', lw=1.5, alpha=0.75, zorder=6))
            ax.text((m['x0'] + m['x1']) / 2, (m['y0'] + m['y1']) / 2, 'ЛОББИ', ha='center', va='center', fontsize=11, weight='bold', color='#3a2410', zorder=7)
        elif m['kind'] == 'label':
            ax.text(m['x'], m['y'], m['text'], fontsize=m.get('fs', 7.5), color='#111', zorder=10, path_effects=STROKE, ha=m.get('ha', 'left'))
    L = [l for l in V.lines if l['main']][0]
    s, t = V.times(L)
    for T in range(10, int(t[-1]) + 1, 10):
        k = int(np.searchsorted(t, T))
        if k < len(L['x']) and L['y'][k] < V.finish_y:
            ax.plot(L['x'][k], L['y'][k], 'o', ms=5, color='w', mec='k', zorder=9)
            ax.text(L['x'][k] - 60, L['y'][k], f'{T}с', fontsize=7, ha='right', va='center', zorder=10, path_effects=STROKE)
    XL_ = V.edge + 420
    ax.set_xlim(XL_, -XL_); ax.set_ylim(min(V.ys[-1], V.finish_y + 900), -1000)
    ax.set_xlabel('x, studs (ось развёрнута: вид сверху как с неба, лево/право совпадают с 3D)'); ax.set_ylabel('y вниз по склону, studs')
    ax.set_title(f'{V.title}\nвид сверху, цвет = уклон (вверху лобби/старт)', fontsize=10.5, weight='bold')
    h = [Line2D([], [], color=c, lw=6, label=l) for c, l in zip(SL_C, SL_L)]
    h += [Line2D([], [], color=COL['green'], lw=3, label='главная линия'), Line2D([], [], color=COL['blue'], lw=3, label='средние'),
          Line2D([], [], color=COL['red'], lw=3, label='рискованные'), Line2D([], [], color=COL['black'], lw=3, label='край (эксперт)'), Line2D([], [], color='#7a3cff', lw=3, label='спайн'),
          Line2D([], [], color='#8b5a2b', lw=3, label='деревянный спайн'), Line2D([], [], color='#ff7a00', lw=3, label='квотерпайп/борт/чаша'),
          Line2D([], [], color='#ff3d8b', lw=3, label='хафпайп'), Line2D([], [], color='#00a0a0', lw=7, alpha=0.5, label='могулы'),
          Line2D([], [], marker='s', color='#ff8a00', ls='', ms=9, mec='k', label='стол (table-top)'),
          Line2D([], [], marker='*', color='#ff8a00', ls='', ms=12, mec='k', label='обрыв + кикер XL'),
          Line2D([], [], marker='D', color='#8b5a2b', ls='', ms=8, mec='k', label='деревянный дроп'),
          Line2D([], [], marker='^', color='#00b7c7', ls='', ms=7, mec='k', label='кикер S/M/L'),
          Line2D([], [], color='#ffd21f', lw=4, label='перила'), Line2D([], [], color='#ff4fd8', lw=4, label='бокс'),
          Line2D([], [], marker='o', color='w', ls='', mec='k', label=f'каждые 10 с ({VREF:.0f} st/s)')]
    fig.legend(handles=h, loc='lower center', fontsize=7.4, framealpha=0.95, ncol=3, bbox_to_anchor=(0.52, 0.003))
    fig.savefig(path); plt.close(fig)


# ---------------------------------------------------------------- 3D золотой час
def golden(V, path, cam=(0, -3000, None), pitch=-36, fov=56, up=3600, stride=3, W=1600, H=900, title='', sun_az=232, sun_alt=13, head=(0.0, 1.0)):
    st = stride
    Z = V.Z[::st, ::st]; X = V.X[::st, ::st]; Y = V.Y[::st, ::st]
    c = CELL * st
    hs = LightSource(azdeg=sun_az, altdeg=sun_alt + 10).hillshade(Z, vert_exag=1.4, dx=c, dy=c)
    # отбрасываемые тени (луч к солнцу по карте высот)
    az = np.radians(sun_az)
    dxs, dys = np.sin(az), -np.cos(az)        # направление к солнцу в осях (x вправо, строка вверх = −y)
    tl = np.tan(np.radians(sun_alt))
    sh = np.zeros(Z.shape, bool)
    for kk in range(1, 70):
        di = int(round(-dys * kk)); dj = int(round(dxs * kk))
        Zs = np.roll(np.roll(Z, di, 0), -dj, 1)
        sh |= Zs > Z + kk * c * tl + 2
    from scipy.ndimage import gaussian_filter
    shf = gaussian_filter(sh.astype(float), 1.2)
    lit = np.array([1.0, 0.84, 0.62]); shade = np.array([0.40, 0.38, 0.60])
    k = (hs * (1 - 0.75 * shf))[..., None]
    rgb = shade + (lit - shade) * np.clip(k * 1.15, 0, 1)
    sl = slope_of(Z, st)
    rock = np.clip((sl - 50) / 10, 0, 1)[..., None]
    rgb = rgb * (1 - rock) + np.array([0.42, 0.30, 0.26]) * (0.5 + 0.6 * k) * rock
    if hasattr(V, 'forest'):
        fm = V.forest[::st, ::st] & (np.random.default_rng(3).random(Z.shape) < 0.55)
        rgb[fm] = np.array([0.20, 0.24, 0.16]) * (0.6 + 0.6 * k[fm])
    tex = rgb.copy()
    for L in V.lines:
        cc = np.array(to_rgb(COL[L['diff']]))
        m = L['y'] <= V.finish_y
        ci = ((L['y'][m] - V.ys[0]) / c).astype(int); cj = ((L['x'][m] - V.xs[0]) / c).astype(int)
        a = np.clip(ci, 0, tex.shape[0] - 1); b = np.clip(cj, 0, tex.shape[1] - 1)
        tex[a, b] = tex[a, b] * 0.35 + cc * 0.65
    cx, cy, cz = cam
    if cz is None:
        cz = V.sample(cx, max(cy, -880))[0] + up
    p = np.radians(pitch)
    f = (W / 2) / np.tan(np.radians(fov / 2))

    hx, hy = np.array(head) / np.hypot(*head)

    def proj(x, y, z):
        dx0, dy0, dz = x - cx, y - cy, z - cz
        dx, dy = dx0 * hy - dy0 * hx, dx0 * hx + dy0 * hy
        fw = dy * np.cos(p) + dz * np.sin(p); uv = -dy * np.sin(p) + dz * np.cos(p)
        with np.errstate(divide='ignore', invalid='ignore'):
            return W / 2 + f * dx / fw, H / 2 - f * uv / fw, fw
    sx, sy, fwd = proj(X, Y, Z)

    def q(a):
        return np.stack([a[:-1, :-1], a[:-1, 1:], a[1:, 1:], a[1:, :-1]], -1)
    QX, QY, QF = q(sx), q(sy), q(fwd)
    depth = QF.mean(-1)
    col = tex[:-1, :-1]
    vis = QF.min(-1) > 20
    fog = np.clip((depth - 2500) / 12000, 0, 0.75)[..., None]
    col = col * (1 - fog) + np.array([1.0, 0.78, 0.55]) * fog
    vis &= (QX.max(-1) > -100) & (QX.min(-1) < W + 100) & (QY.max(-1) > -100) & (QY.min(-1) < H + 300)
    order = np.argsort(-depth[vis])
    fig = plt.figure(figsize=(W / 100, H / 100), dpi=100)
    ax = fig.add_axes([0, 0, 1, 1])
    gr = np.linspace(0, 1, 256)[:, None]
    sky = np.dstack([0.42 + 0.58 * gr ** 1.4, 0.50 + 0.30 * gr ** 1.4, 0.78 - 0.25 * gr]) * np.ones((1, 4, 1))
    ax.imshow(np.clip(sky, 0, 1), extent=[0, W, H, 0], aspect='auto')
    ax.add_collection(PolyCollection(np.stack([QX[vis], QY[vis]], -1)[order], facecolors=col[vis][order], edgecolors=col[vis][order],
                                     linewidths=0.35, antialiaseds=False))
    for g in V.tables + V.giants + V.woods:
        ss = g['sim']['s']
        u, v_, fw = proj(g['x'] + g['ux'] * ss, g['y'] + g['uy'] * ss, g['sim']['z'])
        ok = fw > 20
        ax.plot(u[ok], v_[ok], color='#ffffff', lw=1.6, ls='--', alpha=0.9)
    for r in V.rails:
        za, zb = V.sample(r['x0'], r['y0'])[0] + 4, V.sample(r['x1'], r['y1'])[0] + 4
        u, v_, fw = proj(np.array([r['x0'], r['x1']]), np.array([r['y0'], r['y1']]), np.array([za, zb]))
        if (fw > 20).all():
            ax.plot(u, v_, color='#2a1a10', lw=2.2)
    for m in V.marks:
        if m['kind'] == 'lobby':
            xs = np.array([m['x0'], m['x1'], m['x1'], m['x0'], m['x0']]); ys = np.array([m['y0'], m['y0'], m['y1'], m['y1'], m['y0']])
            u, v_, fw = proj(xs, ys, V.sample(xs, ys) + 2)
            if (fw > 20).all():
                ax.fill(u, v_, color='#7a4a24', alpha=0.55); ax.text(u.mean(), v_.mean(), 'ЛОББИ', color='w', ha='center', fontsize=12, weight='bold')
        elif m['kind'] == 'dropin':
            u, v_, fw = proj(np.array([m['x']]), np.array([m['y']]), V.sample(m['x'], m['y']) + 6)
            ax.plot(u, v_, marker='v', ms=9, color=COL[m['diff']], mec='k')
    ax.set_xlim(0, W); ax.set_ylim(H, 0); ax.axis('off')
    ax.text(18, 40, title, fontsize=17, weight='bold', color='white', path_effects=[pe.withStroke(linewidth=4, foreground='#3a1d0a')])
    fig.savefig(path); plt.close(fig)


# ---------------------------------------------------------------- профиль
def main_jumps(V, L, rad=70):
    """прыжки на главной линии: (индекс точки на линии, объект, тип)"""
    out = []
    for g in V.tables + V.giants + V.woods:
        d = np.hypot(L['x'] - g['x'], L['y'] - g['y']); i = int(np.argmin(d))
        if d[i] < max(rad, g.get('hw', 0) * 0.8):
            out.append((i, g, 'table' if g in V.tables else 'giant' if g in V.giants else 'wood'))
    for k in V.kickers:
        if k['giant']:
            continue
        d = np.hypot(L['x'] - k['lx'], L['y'] - k['ly']); i = int(np.argmin(d))
        if d[i] < rad:
            out.append((i, k, 'kick'))
    return sorted(out, key=lambda q: q[0])


def profile(V, path):
    L = [l for l in V.lines if l['main']][0]
    s, z = V.line_profile(L)
    _, t = V.times(L)
    m = L['y'] <= V.finish_y
    s, z, t = s[m], z[m], t[m]
    fig = plt.figure(figsize=(16, 10.5), dpi=100)
    ax = fig.add_axes([0.05, 0.56, 0.93, 0.37])
    ax.fill_between(s, z, z.min() - 300, color='#ead9c4')
    ax.plot(s, z, color=COL['green'], lw=2.2)
    J = main_jumps(V, L)
    for i, g, kind in J:
        if i >= len(s):
            continue
        if kind == 'kick':
            ax.plot(s[i], z[i] + 4, marker='^', color='#00b7c7', mec='k', ms=7, zorder=5)
            continue
        ax.plot(s[i] + g['sim']['s'], g['sim']['z'], color='#ff8a00' if kind != 'wood' else '#8b5a2b', ls='--', lw=1.8)
        ax.plot(s[i], z[i], marker={'table': 's', 'giant': '*', 'wood': 'D'}[kind], color='#ff8a00', mec='k', ms=10, zorder=6)
        ax.text(s[i], z[i] + 160, f"{g['id']} {g['tt']:.1f} с", fontsize=8.5, color='#a33a00', weight='bold')
    for r in V.rails:
        d = np.hypot(L['x'] - r['x0'], L['y'] - r['y0']); i = int(np.argmin(d))
        if d[i] < 130 and i < len(s):
            ax.plot([s[i], s[i] + np.hypot(r['x1'] - r['x0'], r['y1'] - r['y0'])], [z[i] + 6] * 2, color='#d4a800', lw=4)
    for ev in V.events:
        if ev['kind'] == 'step':
            i = int(np.argmin(np.abs(L['y'][m] + V.warp(L['x'][m]) - ev['y'])))
            ax.annotate(f"уступ {ev['D']:.0f}", (s[i], z[i]), xytext=(s[i] + 60, z[i] + 300), fontsize=8, color='#a00020',
                        arrowprops=dict(arrowstyle='-', color='#a00020', lw=0.8))
    ax2 = ax.twiny(); ax2.set_xlim(s[0], s[-1])
    ticks = [k for k in (int(np.searchsorted(t, T)) for T in range(0, int(t[-1]) + 1, 10)) if k < len(s)]
    ax2.set_xticks(s[ticks]); ax2.set_xticklabels([f'{t[k]:.0f}с' for k in ticks], fontsize=8)
    ax.set_xlim(s[0], s[-1]); ax.grid(alpha=0.3); ax.set_ylabel('высота, studs')
    ax.set_title(f"Главная «{L['name']}» — {s[-1]:.0f} st, перепад {z[0] - z[-1]:.0f} st, ≈{t[-1]:.0f} с при {VREF:.0f} st/s; пунктир — полёт на 175",
                 loc='left', color='#1d6b3a', weight='bold', fontsize=10, pad=22)
    big = [q for q in J if q[2] != 'kick']
    if big:
        i, g, kind = max(big, key=lambda q: q[1]['tt'])
        bx = fig.add_axes([0.05, 0.05, 0.6, 0.43])
        a0, a1 = s[i] - 500, s[i] + 1500
        mm = (s > a0) & (s < a1)
        bx.fill_between(s[mm], z[mm], z[mm].min() - 200, color='#ead9c4'); bx.plot(s[mm], z[mm], color=COL['green'], lw=2.4)
        for vv, cc in ((150.0, '#ffc27a'), (175.0, '#ff8a00'), (200.0, '#b34700')):
            if kind == 'table':
                r = V.jump_sim(g['x'], g['y'], 0.0, 1.0, V.sample(g['x'], g['y'])[0], 0.0, 0.0, vv, maxd=2600, a_abs=g['ev']['rho'] - g['ev']['sl'])
            else:
                kk = KICK['XL' if kind == 'giant' else 'WOOD']
                r = V.jump_sim(g['x'], g['y'], g['ux'], g['uy'], V.sample(g['x'], g['y'])[0], kk['h'], kk['rho'], vv, maxd=2600,
                               pop=POP['XL' if kind == 'giant' else 'WOOD'])
            bx.plot(s[i] + r['s'], r['z'], color=cc, ls='--', lw=1.8, label=f"{vv:.0f} st/s: {r['t']:.1f} с, {r['land']:.0f} st, посадка {r['rel']:+.0f}°")
        bx.set_aspect('equal'); bx.set_xlim(a0, a1); bx.grid(alpha=0.3); bx.legend(loc='upper right', fontsize=8)
        bx.set_title(f"{g['id']} «{g['name']}» крупно 1:1 — посадочный склон подогнан под траектории 150–200", loc='left', fontsize=10, weight='bold', color='#a33a00')
    cx = fig.add_axes([0.69, 0.05, 0.29, 0.43]); cx.axis('off')
    cx.text(0, 1, '\n'.join(V.statlines), va='top', fontsize=9.3, family='DejaVu Sans')
    fig.savefig(path); plt.close(fig)


# ---------------------------------------------------------------- статистика
def stats(V):
    L = [l for l in V.lines if l['main']][0]
    s, z = V.line_profile(L)
    _, t = V.times(L)
    m = L['y'] <= V.finish_y
    s, z, t = s[m], z[m], t[m]
    ev_t = []
    for i, g, kind in main_jumps(V, L):
        if i < len(t):
            ev_t.append(t[i])
    for r in V.rails:
        d = np.hypot(L['x'][m] - r['x0'], L['y'][m] - r['y0']); i = int(np.argmin(d))
        if d[i] < 150:
            ev_t.append(t[i])
    for e in V.events:
        if e['kind'] == 'step':
            i = int(np.argmin(np.abs(L['y'][m] + V.warp(L['x'][m]) - e['y']))); ev_t.append(t[i])
    for st_ in V.stamps:
        if st_['kind'] in ('spine', 'bank', 'pipe', 'bowl', 'moguls'):
            for xx, yy in zip(st_['x'][::10], st_['y'][::10]):
                d = np.hypot(L['x'][m] - xx, L['y'][m] - yy); i = int(np.argmin(d))
                if d[i] < 160:
                    ev_t.append(t[i])
    ev_t = np.sort(np.array(ev_t))
    merged = []
    for e in ev_t:
        if not merged or e - merged[-1] > 2.0:
            merged.append(e)
    gaps = np.diff(np.r_[2.0, merged, t[-1] - 3.0]) if merged else np.array([t[-1]])
    jumps = V.tables + V.giants + V.woods
    allj = [(g['tt'], g['sim']['land'], g['id']) for g in jumps] + [(k['t'], k.get('dist', 0), k['id']) for k in V.kickers if not k['giant']]
    best = max(allj) if allj else (0, 0, '-')
    nwalls = sum(1 for q in V.stamps if q['kind'] in ('spine', 'bank', 'pipe', 'bowl'))
    nk = sum(1 for k in V.kickers if not k['giant'])
    ln = sum(np.hypot(np.diff(q['x']), np.diff(q['y'])).sum() for q in V.stamps if q['kind'] in ('spine', 'bank', 'pipe', 'bowl'))
    S = dict(name=V.name, length=float(s[-1]), length3=float(t[-1] * VREF), drop=float(z[0] - z[-1]), time175=float(t[-1]), time150=float(t[-1] * VREF / 150),
             tables=len(V.tables), giants=len(V.giants), woods=len(V.woods), kickers=nk, rails=len(V.rails), walls=nwalls, wall_len=float(ln),
             moguls=float(sum(np.hypot(np.diff(q['x']), np.diff(q['y'])).sum() for q in V.stamps if q['kind'] == 'moguls')),
             steps=sum(1 for e in V.events if e['kind'] == 'step'), maxflight=float(best[0]), maxflight_id=best[2], maxdist=float(best[1]),
             events=len(merged), every=float(t[-1] / max(len(merged), 1)), maxgap=float(gaps.max()), lines=len(V.lines),
             curv=max(q['curv'] for q in V.qc.values()), kinks=sum(q['kinks'] for q in V.qc.values()), ups=sum(q['ups'] for q in V.qc.values()),
             flat=sum(q['flat'] for q in V.qc.values()))
    V.S = S
    V.statlines = [f"Главная: {S['length']:.0f} st по горизонтали ({S['length3']:.0f} по склону), перепад {S['drop']:.0f}",
                   f"Время: {S['time175']:.0f} с при 175 st/s, {S['time150']:.0f} с при 150",
                   f"Линий: {S['lines']}; столов {S['tables']}, обрывов XL {S['giants']}, дерев. дропов {S['woods']}",
                   f"Кикеров S/M/L: {S['kickers']}, перил/боксов: {S['rails']}",
                   f"Стенок (спайн/борт/пайп/чаша): {S['walls']}, длина {S['wall_len']:.0f} st" + (f", могулы {S['moguls']:.0f} st" if S['moguls'] else ''),
                   f"Уступов на всю ширину: {S['steps']}",
                   f"Макс. полёт: {S['maxflight']:.1f} с / {S['maxdist']:.0f} st ({S['maxflight_id']}, 175)",
                   f"Главная: событие каждые {S['every']:.1f} с (макс. пауза {S['maxgap']:.1f} с)",
                   f"Гладкость: кривизна ≤ {S['curv']:.2f} st, изломов {S['kinks']}, подъёмов {S['ups']}",
                   f"Уклон <2° на линиях: {S['flat']:.0f} st", '', 'Прыжки (150/175/200 st/s):']
    for g in jumps:
        V.statlines.append(f"{g['id']} {g['name']}: {g['ts'][0]:.1f}/{g['ts'][1]:.1f}/{g['ts'][2]:.1f} с, посадка {g['rels'][1]:+.0f}°")
    return S
