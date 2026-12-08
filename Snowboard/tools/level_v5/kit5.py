"""level-v5: расстановка (кикеры кит, гиганты, перила, DropIn, TrackNode, ёлки, камни, огни), проверки и экспорт в Luau."""
import os, json, base64
import numpy as np
from scipy.ndimage import distance_transform_edt, binary_dilation, gaussian_filter
from gen5 import KICK, VS, VREF, G, XMIN, YMIN, NC, NR, CELL, noise2, smoothstep

MAT = dict(Snow=1, Rock=2, Slate=3, Glacier=4, Ice=5, Ground=6)


def giants_check(V):
    out = []
    for g in V.giants:
        k = KICK['XL']
        zl = V.sample(g['x'], g['y'])[0]
        rr = [V.jump_sim(g['x'], g['y'], g['ux'], g['uy'], zl, k['h'], k['rho'], v, maxd=2600) for v in (150.0, 175.0, 200.0)]
        g.update(tt=rr[1]['t'], hh=rr[1]['hmax'], rel=rr[1]['rel'], rels=[r['rel'] for r in rr], ts=[r['t'] for r in rr], sim=rr[1])
        V.kickers.append(dict(id=g['id'], name=g['name'], size='XL', lx=g['x'], ly=g['y'], ux=g['ux'], uy=g['uy'], z=zl,
                              sl=rr[1]['sl'], rho=k['rho'], h=k['h'], w=k['w'], giant=True, t=rr[1]['t'], land=rr[1]['rel']))
        out.append(f"{g['id']} «{g['name']}»: полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с (150/175/200), "
                   f"дальность {rr[1]['land']:.0f} st, высота над землёй {rr[1]['hmax']:.0f}, посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°")
    return out


def place_kit(V, every=(4.0, 6.0), seed=5, lines=None, max_rel=28.0):
    rng = np.random.default_rng(seed)
    rep = []
    blocked = []
    for g in V.giants:
        blocked.append((g['x'], g['y'], 240))
        for q in np.linspace(0, 1, 14):
            ss = q * (g['ev']['yend'] - g['ev']['y'])
            blocked.append((g['x'] + g['ux'] * ss, g['y'] + g['uy'] * ss, 150))
    feat = binary_dilation(V.featmask | V.airmask, iterations=8)
    lipy = [ev['y'] for ev in V.events if ev['kind'] == 'step']
    gz = [(g['x'], g['ev']['y'] - 260, g['ev']['yend'] + 60, g['hw'] + 200) for g in V.giants]
    placed = [(k['lx'], k['ly']) for k in V.kickers]

    def bad(x, y):
        if any(np.hypot(x - bx, y - by) < br for bx, by, br in blocked):
            return True
        r = int((y - (YMIN + 2)) / 4); c = int((x - (XMIN + 2)) / 4)
        if r < 0 or r >= NR or c < 0 or c >= NC or feat[r, c]:
            return True
        yw = y + V.warp(x)
        if any(-140 < ly - yw < 60 or -60 < yw - ly < 260 for ly in lipy):
            return True
        if any(y0 < yw < y1 and abs(x - gx) < hw for gx, y0, y1, hw in gz):
            return True
        return False
    for L in (lines or V.lines):
        s, z = V.line_profile(L)
        nxt = 300.0
        cnt = 0
        while True:
            i = int(np.searchsorted(s, nxt))
            if i >= len(s) - 60:
                break
            x, y = L['x'][i], L['y'][i]
            if y < 150 or y > V.finish_y - 500 or bad(x, y) or any(np.hypot(x - px, y - py) < 200 for px, py in placed):
                nxt += 50; continue
            a, b = max(i - 8, 0), min(i + 8, len(s) - 1)
            dx, dy = L['x'][b] - L['x'][a], L['y'][b] - L['y'][a]
            n = np.hypot(dx, dy); ux, uy = dx / n, dy / n
            z0 = float(V.sample(x, y)[0])
            done = False
            for kind in ('L', 'M', 'S'):
                k = KICK[kind]
                rr = [V.jump_sim(x, y, ux, uy, z0, k['h'], k['rho'], v) for v in VS]
                okland = all(abs(q['rel']) <= max_rel for q in rr) and rr[1]['sl'] > 6 and rr[0]['t'] > 1.0
                if okland:
                    for q in rr:
                        lx, ly = x + ux * q['land'], y + uy * q['land']
                        if bad(lx, ly):
                            okland = False
                if okland:
                    V.kickers.append(dict(id=f"{kind}_{L['name'][:6]}_{int(y)}", size=kind, lx=x, ly=y, ux=ux, uy=uy, z=z0, sl=rr[1]['sl'],
                                          rho=k['rho'], h=k['h'], w=k['w'], giant=False, t=rr[1]['t'], land=rr[1]['rel']))
                    rep.append(f"  кикер {kind} {L['name']} y{int(y)}: склон {rr[1]['sl']:.0f}°, полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с, "
                               f"посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°")
                    placed.append((x, y)); done = True; cnt += 1
                    break
            nxt = s[i] + (float(rng.uniform(*every)) * VREF if done else 50)
        rep.append(f"{L['name']}: кикеров {cnt}")
    return rep


def rail(V, x, y, dirdeg, length, kind='Rail'):
    a = np.radians(dirdeg); ux, uy = np.sin(a), np.cos(a)
    x1, y1 = x + ux * length, y + uy * length
    V.rails.append(dict(kind=kind, x0=x, y0=y, x1=x1, y1=y1))


def checks(V):
    """лучи по линиям: дыры/ступени/кривизна (2-я разность на 8 st), подъёмы"""
    rep = []
    for L in V.lines:
        s, z = V.line_profile(L)
        ss = np.arange(0, s[-1], 2.0)
        zz = np.interp(ss, s, z)
        xx = np.interp(ss, s, L['x']); yy = np.interp(ss, s, L['y'])
        air = V.airmask[((yy - (YMIN + 2)) / 4).astype(int).clip(0, NR - 1), ((xx - (XMIN + 2)) / 4).astype(int).clip(0, NC - 1)]
        k = 4
        c2 = np.abs(zz[2 * k:] - 2 * zz[k:-k] + zz[:-2 * k])
        st = np.abs(np.diff(zz))
        # шаги «ступенькой»: изменение уклона > 30° на 2 st (кроме кромок дропов)
        sl = np.degrees(np.arctan(np.diff(zz) / 2.0))
        jump = np.abs(np.diff(sl)) > 30
        up = np.diff(zz) > 0.6
        ok = ~air[k:-k]
        lipz = np.zeros(len(ss), bool)
        for ev in V.events:
            yw = yy + V.warp(xx)
            lipz |= (yw > ev['y'] - 20) & (yw < ev['y'] + (ev['s0'] + 40 if ev['kind'] == 'giant' else ev['D'] / np.tan(np.radians(ev['face'])) + 40))
        ok2 = ok & ~lipz[k:-k]
        rep.append(f"{L['name']}: {len(ss)} точек, кривизна ср. {c2[ok2].mean():.2f} (p95 {np.percentile(c2[ok2], 95):.2f}), "
                   f"изломов >30° вне кромок {int((jump & ~lipz[1:-1]).sum())}, подъёмов {int(up.sum())} (макс {np.diff(zz).max():.1f} st/2st)")
    return rep


def decor(V, forest_zones, seed=9):
    rng = np.random.default_rng(seed)
    X, Y, Z = V.X, V.Y, V.Z
    gy, gx = np.gradient(Z, 4.0)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    nz = noise2(Z.shape, 30, seed)
    fm = np.zeros(Z.shape, bool)
    for (x0, x1, y0, y1) in forest_zones:
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        e = ((X - cx) / ((x1 - x0) / 2)) ** 2 + ((Y - cy) / ((y1 - y0) / 2)) ** 2
        fm |= (e + 0.3 * nz) < 1
    edge = (np.abs(X) > V.edge - 60) & (np.abs(X) < V.edge + 420)
    fm |= edge & (nz > -0.6)
    V.forest = fm
    # запретные зоны: линии ±70, стенки, полёты, посадки гигантов, кикеры+траектории
    keep = np.zeros(Z.shape, bool)
    def mark_pts(px, py, r):
        rr = ((np.asarray(py) - (YMIN + 2)) / 4).astype(int); cc = ((np.asarray(px) - (XMIN + 2)) / 4).astype(int)
        ok = (rr >= 0) & (rr < NR) & (cc >= 0) & (cc < NC)
        keep[rr[ok], cc[ok]] = True
    for L in V.lines:
        mark_pts(L['x'], L['y'], 0)
    for k in V.kickers:
        ss = np.arange(-80, (k['t'] * VREF if not k['giant'] else 0) + 120, 6.0)
        mark_pts(k['lx'] + k['ux'] * ss, k['ly'] + k['uy'] * ss, 0)
    for g in V.giants:
        ss = np.arange(-120, g['ev']['yend'] - g['ev']['y'], 6.0)
        for off in np.arange(-90, 91, 12):
            mark_pts(g['x'] + g['ux'] * ss - g['uy'] * off, g['y'] + g['uy'] * ss + g['ux'] * off, 0)
    for r in V.rails:
        ss = np.linspace(0, 1, 30)
        mark_pts(r['x0'] + (r['x1'] - r['x0']) * ss, r['y0'] + (r['y1'] - r['y0']) * ss, 0)
    far = distance_transform_edt(~keep) * 4
    feat = distance_transform_edt(~(V.featmask | V.airmask)) * 4
    ok = (far > 70) & (feat > 30) & (slope < 34) & (Y > -820) & (Y < V.finish_y + 700) & (np.abs(X) < 1420)
    trees = []
    for r0 in range(0, NR, 8):
        for c0 in range(0, NC, 8):
            r = r0 + rng.integers(0, 8); c = c0 + rng.integers(0, 8)
            if r >= NR or c >= NC or not ok[r, c]:
                continue
            p = 0.62 if fm[r, c] else 0.012
            if rng.random() > p:
                continue
            trees.append((float(X[r, c]), float(Y[r, c]), float(Z[r, c]), float(rng.uniform(0.8, 1.45)), int(rng.integers(1, 4)), int(rng.random() < 0.55), float(rng.uniform(0, 6.28))))
    rk = (far > 90) & (feat > 40) & (slope > 22) & (slope < 46) & (np.abs(X) > V.edge - 20) & (np.abs(X) < 1420)
    rocks = []
    for r0 in range(0, NR, 12):
        for c0 in range(0, NC, 12):
            r = r0 + rng.integers(0, 12); c = c0 + rng.integers(0, 12)
            if r >= NR or c >= NC or not rk[r, c] or rng.random() > 0.2:
                continue
            rocks.append((float(X[r, c]), float(Y[r, c]), float(Z[r, c]), float(rng.uniform(0.9, 2.6)), int(rng.integers(0, 3)), float(rng.uniform(0, 6.28))))
    V.trees, V.rocks = trees, rocks
    return f"ёлки {len(trees)}, камни {len(rocks)}"


def surf_mats(V):
    Z = V.Z
    gy, gx = np.gradient(Z, 4.0)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    n1 = noise2(Z.shape, 12, 11); n2 = noise2(Z.shape, 40, 12)
    surf = np.full(Z.shape, MAT['Snow'], np.uint8)
    feat = binary_dilation(V.featmask, iterations=3)
    rock = ((slope - 52) / 8 + 0.35 * n1 > 0.5) & ~feat
    surf[rock] = np.where(n2[rock] > 0.1, MAT['Slate'], MAT['Rock'])
    # ледяные полосы на дне пайпов (визуально + быстрее)
    return surf


def lua(v):
    if isinstance(v, dict):
        return '{' + ', '.join(f'{k} = {lua(x)}' for k, x in v.items()) + '}'
    if isinstance(v, (list, tuple)):
        if v and isinstance(v[0], (dict, list, tuple)):
            return '{\n' + ',\n'.join('\t' + lua(x) for x in v) + '\n}'
        return '{' + ', '.join(lua(x) for x in v) + '}'
    if isinstance(v, (bool, np.bool_)):
        return 'true' if v else 'false'
    if isinstance(v, str):
        return '"' + v.replace('"', '\\"') + '"'
    if isinstance(v, (float, np.floating)):
        return repr(round(float(v), 3))
    return str(int(v))


def export(V, prefix, outdir, XOFF, Z0=12032, zone=2, label=''):
    import zstandard  # noqa
    os.makedirs(outdir, exist_ok=True)
    Z = V.Z
    YOFF = int(np.ceil(40 - Z.min()))
    surf = surf_mats(V)
    side = np.full(Z.shape, MAT['Rock'], np.uint8)
    from scipy.ndimage import minimum_filter
    mn = minimum_filter(Z, size=5, mode='nearest')
    depth = np.clip(np.ceil((Z - (np.minimum(Z, mn) - 40)) / 4), 10, 255).astype(np.uint8)
    top = np.clip(np.round((Z + YOFF) * 8), 0, 65535).astype(np.uint16)
    assert (Z + YOFF).max() * 8 < 65535
    cctx = zstandard.ZstdCompressor(level=19)
    RPM = 256
    for m0 in range(0, NR, RPM):
        m1 = min(NR, m0 + RPM)
        raw = top[m0:m1].astype('<u2').tobytes() + (surf[m0:m1] | (side[m0:m1] << 4)).tobytes() + depth[m0:m1].tobytes()
        b64 = base64.b64encode(cctx.compress(raw)).decode()
        with open(os.path.join(outdir, f'{prefix}_hm_{m0 // RPM:02d}.luau'), 'w') as f:
            f.write(f'-- level-v5: карта высот {label}, ряды {m0}..{m1 - 1} (tools/level_v5/export5.py, не править руками)\n')
            f.write(f'return {{ r0 = {m0}, nr = {m1 - m0}, nc = {NC}, rawLen = {len(raw)}, d = "{b64}" }}\n')
    W = lambda x, y, z: [round(float(x) + XOFF, 2), round(float(z) + YOFF, 2), round(float(Z0 - y), 2)]
    D = lambda ux, uy: [round(float(ux), 4), round(float(-uy), 4)]
    lay = dict(meta=dict(YOFF=YOFF, Z0=Z0, XOFF=XOFF, ZONE=zone, XMIN_W=XMIN + XOFF, YMIN=YMIN, NC=NC, NR=NR, PREFIX=prefix, TITLE=label),
               kickers=[], rails=[], dropins=[], nodes=[], trees=[], rocks=[], pickups=[], lights=[])
    for k in V.kickers:
        lay['kickers'].append(dict(id=k['id'], name=k.get('name', ''), size=k['size'], pos=W(k['lx'], k['ly'], k['z']), dir=D(k['ux'], k['uy']),
                                   sl=round(float(k['sl']), 2), rho=k['rho'], h=k['h'], w=k['w'], giant=k['giant'], t=round(float(k['t']), 2), land=round(float(k['land']), 1)))
    for g in V.giants:
        sm = g['sim']
        for q in np.linspace(0.12, 0.88, 8):
            i = int(q * (len(sm['s']) - 1))
            ss = sm['s'][i]
            lay['pickups'].append(W(g['x'] + g['ux'] * ss, g['y'] + g['uy'] * ss, sm['z'][i] + 4))
    for r in V.rails:
        za, zb = V.sample(r['x0'], r['y0'])[0], V.sample(r['x1'], r['y1'])[0]
        ss = np.linspace(0, 1, 30)
        gm = V.sample(r['x0'] + (r['x1'] - r['x0']) * ss, r['y0'] + (r['y1'] - r['y0']) * ss) - (za + (zb - za) * ss)
        hg = max(3.0 if r['kind'] == 'Rail' else 2.0, float(gm.max()) + 2.0)
        lay['rails'].append(dict(kind=r['kind'], a=W(r['x0'], r['y0'], za + hg), b=W(r['x1'], r['y1'], zb + hg), ga=W(r['x0'], r['y0'], za),
                                 gb=W(r['x1'], r['y1'], zb), h=round(hg, 1), entry=True))
    for m in V.marks:
        if m['kind'] == 'dropin':
            lay['dropins'].append(dict(line=m['line'], diff=m['diff'], pos=W(m['x'], m['y'], V.sample(m['x'], m['y'])[0]), dir=D(0, 1)))
    L = [l for l in V.lines if l['main']][0]
    s, z = V.line_profile(L)
    for q in np.arange(0, s[-1], 50.0):
        i = min(int(np.searchsorted(s, q)), len(s) - 1)
        if L['y'][i] > V.finish_y + 40:
            break
        lay['nodes'].append(W(L['x'][i], L['y'][i], z[i] + 3))
    lay['finish'] = dict(pos=W(0, V.finish_y, V.sample(0, V.finish_y)[0]), dir=D(0, 1), width=1100)
    lay['start'] = dict(pos=W(0, -300, V.sample(0, -300)[0]), dir=D(0, 1))
    for t in V.trees:
        lay['trees'].append([*W(t[0], t[1], t[2]), round(t[3], 2), t[4], t[5], round(t[6], 2)])
    for r in V.rocks:
        lay['rocks'].append([*W(r[0], r[1], r[2]), round(r[3], 2), r[4], round(r[5], 2)])
    for (x, y) in getattr(V, 'beacons', []):
        lay['lights'].append(W(x, y, V.sample(x, y)[0]))
    with open(os.path.join(outdir, f'{prefix}_layout.luau'), 'w', encoding='utf-8') as f:
        f.write(f'-- level-v5: раскладка Parts {label} (tools/level_v5/export5.py, не править руками)\n')
        f.write('return ' + lua(lay) + '\n')
    return YOFF, lay
