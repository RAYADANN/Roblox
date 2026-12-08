"""level-v5: расстановка (кикеры кит, гиганты, перила, DropIn, TrackNode, ёлки, камни, огни), проверки и экспорт в Luau."""
import os, json, base64
import numpy as np
from scipy.ndimage import distance_transform_edt, binary_dilation, gaussian_filter
from gen import smoothstep, KICK, POP, VS, VREF, G, XMIN, YMIN, NC, NR, CELL, noise2, smoothstep

MAT = dict(Snow=1, Rock=2, Slate=3, Glacier=4, Ice=5, Ground=6)


def giants_check(V):
    out = []
    for g in V.giants:
        k = KICK['XL']
        zl = V.sample(g['x'], g['y'])[0]
        rr = [V.jump_sim(g['x'], g['y'], g['ux'], g['uy'], zl, k['h'], k['rho'], v, maxd=2600, pop=POP['XL']) for v in (150.0, 175.0, 200.0)]
        g.update(tt=rr[1]['t'], hh=rr[1]['hmax'], rel=rr[1]['rel'], rels=[r['rel'] for r in rr], ts=[r['t'] for r in rr], sim=rr[1])
        V.kickers.append(dict(id=g['id'], name=g['name'], size='XL', lx=g['x'], ly=g['y'], ux=g['ux'], uy=g['uy'], z=zl,
                              sl=rr[1]['sl'], rho=k['rho'], h=k['h'], w=k['w'], giant=True, t=rr[1]['t'], land=rr[1]['rel']))
        out.append(f"{g['id']} «{g['name']}»: полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с (150/175/200), "
                   f"дальность {rr[1]['land']:.0f} st, высота над землёй {rr[1]['hmax']:.0f}, посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°")
    return out


def tables_check(V):
    """рельефные столы: полёт без pop, губа под абсолютным углом rho−sl; проверка в центре и на ±0.6 полуширины"""
    out = []
    for g in V.tables:
        ev = g['ev']; a = ev['rho'] - ev['sl']
        res = []
        for dx in (0.0, -0.6 * g['hw'], 0.6 * g['hw']):
            x = g['x'] + dx; y = ev['y'] - float(V.warp(np.array([x]))[0])
            zl = float(V.sample(x, y)[0])
            res.append([V.jump_sim(x, y, 0.0, 1.0, zl, 0.0, 0.0, v, maxd=2600, a_abs=a) for v in (150.0, 175.0, 200.0)])
        rr = res[0]
        g.update(tt=rr[1]['t'], hh=rr[1]['hmax'], rel=rr[1]['rel'], rels=[r['rel'] for r in rr], ts=[r['t'] for r in rr], sim=rr[1],
                 lands=[r['land'] for r in rr], side=[max(abs(q['rel']) for q in r3) for r3 in res[1:]])
        out.append(f"{g['id']} «{g['name']}» (стол): полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с (150/175/200), дальность "
                   f"{rr[0]['land']:.0f}/{rr[1]['land']:.0f}/{rr[2]['land']:.0f} st, высота над землёй {rr[1]['hmax']:.0f}, посадка "
                   f"{rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°, на краях стола макс {max(g['side']):.0f}°")
    return out


def wood_fit(V, x0, y0, y1, dxs=(-60, 0, 60), tmin=1.4):
    """подбор места деревянного дропа: перебор y0..y1 (шаг 10) и x0+dx, минимум худшей посадки на 150/175/200"""
    k = KICK['WOOD']; best = None
    for dx in dxs:
        for y in np.arange(y0, y1, 10.0):
            x = x0 + dx; zl = float(V.sample(x, y)[0])
            rr = [V.jump_sim(x, y, 0.0, 1.0, zl, k['h'], k['rho'], v, maxd=2000, pop=POP['WOOD']) for v in (150.0, 175.0, 200.0)]
            if min(r['t'] for r in rr) < tmin:
                continue
            sc = max(abs(r['rel']) for r in rr) - 0.5 * rr[1]['t']
            if best is None or sc < best[0]:
                best = (sc, x, y)
    return best


def woods_check(V, max_rel=28.0):
    """деревянные дропы (Ramp-часть WOOD: губа 10° к склону, высота 22, pop 14)"""
    out = []
    k = KICK['WOOD']
    for w in V.woods:
        zl = float(V.sample(w['x'], w['y'])[0])
        rr = [V.jump_sim(w['x'], w['y'], w['ux'], w['uy'], zl, k['h'], k['rho'], v, maxd=2000, pop=POP['WOOD']) for v in (150.0, 175.0, 200.0)]
        w.update(tt=rr[1]['t'], sim=rr[1], rels=[r['rel'] for r in rr], ts=[r['t'] for r in rr], hh=rr[1]['hmax'], land=rr[1]['land'], z=zl,
                 ok=all(abs(r['rel']) <= max_rel for r in rr))
        out.append(f"{w['id']} «{w['name']}» (дерево): полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с, дальность {rr[1]['land']:.0f}, "
                   f"высота {rr[1]['hmax']:.0f}, посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}° {'OK' if w['ok'] else 'ПЛОХО'}")
    return out


def place_kit(V, every=(4.0, 6.0), seed=5, lines=None, max_rel=28.0, min_gap=200, shape=False):
    rng = np.random.default_rng(seed)
    rep = []
    from collections import Counter
    V.kitdbg = Counter()
    blocked = []
    for g in V.giants:
        blocked.append((g['x'], g['y'], 240))
        for q in np.linspace(0, 1, 14):
            ss = q * (g['ev']['yend'] - g['ev']['y'])
            blocked.append((g['x'] + g['ux'] * ss, g['y'] + g['uy'] * ss, 150))
    feat = binary_dilation(V.featmask | V.airmask, iterations=8)
    lipy = [ev['y'] for ev in V.events if ev['kind'] == 'step']
    gz = [(g['x'], g['ev']['y'] - 260, g['ev']['yend'] + 60, g['hw'] + 200) for g in V.giants] + \
         [(g['x'], g['ev']['ykick'] - 260, g['ev']['yend'] + 60, g['hw'] + 120) for g in V.tables]
    for w in V.woods:
        blocked.append((w['x'], w['y'], 220))
        for q in np.linspace(0, 1, 10):
            blocked.append((w['x'] + w['ux'] * q * w.get('land', 500), w['y'] + w['uy'] * q * w.get('land', 500), 120))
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
            why = 'end' if (y < 150 or y > V.finish_y - 500) else 'bad' if bad(x, y) else 'near' if any(np.hypot(x - px, y - py) < min_gap for px, py in placed) else ''
            if why:
                V.kitdbg[why] += 1
                if L['main']:
                    V.kitdbg.setdefault('mainwhy', []).append((int(y), why))
                nxt += 50; continue
            a, b = max(i - 8, 0), min(i + 8, len(s) - 1)
            dx, dy = L['x'][b] - L['x'][a], L['y'][b] - L['y'][a]
            n = np.hypot(dx, dy); ux, uy = dx / n, dy / n
            z0 = float(V.sample(x, y)[0])
            done = False
            for kind in ('L', 'M', 'S'):
                k = KICK[kind]
                rr = [V.jump_sim(x, y, ux, uy, z0, k['h'], k['rho'], v, pop=POP[kind]) for v in VS]
                okland = all(abs(q['rel']) <= max_rel for q in rr) and rr[1]['sl'] > 6 and rr[0]['t'] > 1.0 and rr[1]['t'] < 3.2
                if not okland and kind == 'S' and L['main']:
                    V.kitdbg.setdefault('mainS', []).append((int(y), [round(q['rel']) for q in rr], [round(q['t'], 1) for q in rr], round(rr[1]['sl']), [int(q['land']) for q in rr]))
                if not okland:
                    V.kitdbg['land_' + kind + ('_rel' if not all(abs(q['rel']) <= max_rel for q in rr) else '_t')] += 1
                if okland:
                    for q in rr:
                        lx, ly = x + ux * q['land'], y + uy * q['land']
                        if bad(lx, ly):
                            okland = False; V.kitdbg['landbad'] += 1
                if okland:
                    V.kickers.append(dict(id=f"{kind}_{L['name'][:6]}_{int(y)}", size=kind, lx=x, ly=y, ux=ux, uy=uy, z=z0, sl=rr[1]['sl'],
                                          rho=k['rho'], h=k['h'], w=k['w'], giant=False, t=rr[1]['t'], land=rr[1]['rel'], dist=rr[1]['land']))
                    rep.append(f"  кикер {kind} {L['name']} y{int(y)}: склон {rr[1]['sl']:.0f}°, полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с, "
                               f"посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°")
                    placed.append((x, y)); done = True; cnt += 1
                    break
            if not done and shape:
                for kind in ('M', 'S'):
                    k = KICK[kind]
                    res = shape_landing(V, x, y, ux, uy, z0, kind)
                    if res is None:
                        V.kitdbg['shape_fail_' + kind] += 1; continue
                    rr, old, dmax = res
                    lands_ok = not any(bad(x + ux * q['land'], y + uy * q['land']) for q in rr)
                    if not lands_ok:
                        V.Z[old[0]:old[1], old[2]:old[3]] = old[4]; V.kitdbg['shape_landbad'] += 1; continue
                    V.kickers.append(dict(id=f"{kind}_{L['name'][:6]}_{int(y)}", size=kind, lx=x, ly=y, ux=ux, uy=uy, z=z0, sl=rr[1]['sl'],
                                          rho=k['rho'], h=k['h'], w=k['w'], giant=False, t=rr[1]['t'], land=rr[1]['rel'], dist=rr[1]['land'], shaped=dmax))
                    rep.append(f"  кикер {kind}+посадка {L['name']} y{int(y)}: склон {rr[1]['sl']:.0f}°, выемка {dmax:.0f} st, полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с, "
                               f"посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°")
                    placed.append((x, y)); done = True; cnt += 1; V.kitdbg['shaped'] += 1
                    break
            nxt = s[i] + (float(rng.uniform(*every)) * VREF if done else (120 if shape else 50))
        rep.append(f"{L['name']}: кикеров {cnt}")
    return rep


def shape_landing(V, x, y, ux, uy, z0, kind, al=13.0, dmax_lim=45.0, max_rel=26.0):
    """level-v4: посадочный склон под кикер (как у стола): выемка в рельефе под траектории 130–200 (только вниз, ≤45 st),
    дальше выкат с плавным возвратом к склону; поперёк — полка w/2+14 и откосы 50 st (бортики = side-hit)"""
    from gen import land_ground, traj
    k = KICK[kind]; pop = POP[kind]
    sl = float(np.degrees(np.arctan2(V.sample(x - ux * 40, y - uy * 40)[0] - z0, 40)))
    a = np.radians(k['rho'] - sl)
    qq = np.arange(2, 1400, 2.0)
    g = V.sample(x + ux * qq, y + uy * qq) - z0
    zt0 = traj(qq, VS[0], a, k['h'], pop)[0]
    hit = np.where(zt0 <= g)[0]
    if not len(hit):
        return None
    q0 = float(qq[hit[0]])
    S, Zs = land_ground(a, k['h'], pop, q0, float(traj(q0, VS[0], a, k['h'], pop)[0]), VS[0], VS[2] * 1.05, al)
    if len(S) < 5:
        return None
    # выкат: от угла конца посадки к (склон − 6°, ≥4°) за 160 st, до встречи со склоном
    ang0 = np.arctan2(-(Zs[-1] - Zs[-4]), S[-1] - S[-4])
    ang1 = np.radians(max(sl - 6.0, 4.0))
    q, z = S[-1], Zs[-1]; SS, ZZ = list(S), list(Zs)
    for j in range(1, 400):
        q += 2.0
        t = min(j * 2.0 / 160.0, 1.0)
        z -= 2.0 * np.tan(ang0 + (ang1 - ang0) * t * t * (3 - 2 * t))
        SS.append(q); ZZ.append(z)
        if z >= V.sample(x + ux * q, y + uy * q)[0] - z0:
            break
    else:
        return None
    SS, ZZ = np.array(SS), np.array(ZZ)
    gS = V.sample(x + ux * SS, y + uy * SS) - z0
    d = np.clip(gS - ZZ, 0, None)
    if d.max() > dmax_lim or d.max() < 0.5:
        return None
    # раскатать выемку на сетку
    from gen import XMIN, YMIN
    half, fall = k['w'] / 2 + 14, 50.0
    xs = x + ux * SS; ys = y + uy * SS
    r0 = int((min(ys.min(), y) - half - fall - (YMIN + 2)) / 4) - 2; r1 = int((max(ys.max(), y) + half + fall - (YMIN + 2)) / 4) + 2
    c0 = int((min(xs.min(), x) - half - fall - (XMIN + 2)) / 4) - 2; c1 = int((max(xs.max(), x) + half + fall - (XMIN + 2)) / 4) + 2
    r0, c0 = max(r0, 0), max(c0, 0)
    sub = V.Z[r0:r1, c0:c1].copy()
    old = (r0, r1, c0, c1, sub)
    X = V.X[r0:r1, c0:c1]; Y = V.Y[r0:r1, c0:c1]
    along = (X - x) * ux + (Y - y) * uy; lat = np.abs(-(X - x) * uy + (Y - y) * ux)
    dd = np.interp(along, SS, d, left=0, right=0)
    w = smoothstep(1 - (lat - half) / fall)
    V.Z[r0:r1, c0:c1] = sub - dd * w
    rr = [V.jump_sim(x, y, ux, uy, z0, k['h'], k['rho'], v, pop=pop) for v in VS]
    if not (all(abs(q['rel']) <= max_rel for q in rr) and rr[0]['t'] > 0.9 and rr[1]['t'] < 3.6):
        V.Z[r0:r1, c0:c1] = sub
        return None
    return rr, old, float(d.max())


def rail(V, x, y, dirdeg, length, kind='Rail'):
    a = np.radians(dirdeg); ux, uy = np.sin(a), np.cos(a)
    x1, y1 = x + ux * length, y + uy * length
    V.rails.append(dict(kind=kind, x0=x, y0=y, x1=x1, y1=y1))


def lipzone(V, xx, yy):
    lipz = np.zeros(len(xx), bool)
    yw = yy + V.warp(xx)
    for ev in V.events:
        if ev['kind'] == 'giant':
            lipz |= (yw > ev['y'] - 20) & (yw < ev['y'] + ev['s0'] + 40)
        elif ev['kind'] == 'table':
            lipz |= (yw > ev['ykick'] - 20) & (yw < ev['y'] + ev['s0'] + 40)
        else:
            lipz |= (yw > ev['y'] - 20) & (yw < ev['y'] + ev['D'] / np.tan(np.radians(ev['face'])) + 40)
    return lipz


def cell(V, M, xx, yy):
    return M[((yy - (YMIN + 2)) / 4).astype(int).clip(0, NR - 1), ((xx - (XMIN + 2)) / 4).astype(int).clip(0, NC - 1)]


def enforce_downhill(V, min_deg=2.5, half=40, fall=50):
    """урок level: у каждой линии уклон вниз ≥2° — где профиль линии положе, подрезаем коридор линии (кромки/стенки/могулы не трогаем)"""
    from gen import poly
    feat = binary_dilation(V.featmask, iterations=3)
    tot = []
    for L in V.lines:
        s, z = V.line_profile(L)
        xx, yy = L['x'], L['y']
        ex = lipzone(V, xx, yy) | cell(V, V.airmask, xx, yy) | cell(V, V.mogul, xx, yy) | cell(V, feat, xx, yy) | (yy < 40) | (yy > V.finish_y)
        zr = z.copy()
        tn = np.tan(np.radians(min_deg))
        for i in range(1, len(z)):
            if not ex[i] and not ex[i - 1]:
                zr[i] = min(z[i], zr[i - 1] - tn * (s[i] - s[i - 1]))
        d = z - zr
        if d.max() < 0.05:
            continue
        idx, dist, ii, side, end = V._near(xx, yy, half + fall)
        w = np.where(dist < half, 1.0, smoothstep(1 - (dist - half) / fall))
        A = V.Z.ravel(); A[idx] -= d[ii] * w; V.Z = A.reshape(V.Z.shape)
        tot.append(f"{L['name']} −{d.max():.1f} st на {(d > 0.05).sum() * 3:.0f} st")
    return ['подрезка уклона ≥2.5°: ' + (', '.join(tot) if tot else 'не нужна')]


def checks(V):
    """лучи по линиям до финиша: кривизна (2-я разность на 8 st), изломы, подъёмы, участки с уклоном < 2° (окно 24 st)"""
    rep = []
    V.qc = {}
    feat = binary_dilation(V.featmask, iterations=3)
    for L in V.lines:
        s, z = V.line_profile(L)
        ss = np.arange(0, s[-1], 2.0)
        zz = np.interp(ss, s, z)
        xx = np.interp(ss, s, L['x']); yy = np.interp(ss, s, L['y'])
        m = yy <= V.finish_y
        ss, zz, xx, yy = ss[m], zz[m], xx[m], yy[m]
        air = cell(V, V.airmask, xx, yy); mog = cell(V, V.mogul, xx, yy); ft = cell(V, feat, xx, yy)
        lipz = lipzone(V, xx, yy)
        k = 4
        c2 = np.abs(zz[2 * k:] - 2 * zz[k:-k] + zz[:-2 * k])
        sl = np.degrees(np.arctan(np.diff(zz) / 2.0))
        jump = np.abs(np.diff(sl)) > 30
        up = np.diff(zz) > 0.6
        ex = air | lipz | mog | ft
        ok2 = ~ex[k:-k]
        w = 12
        d24 = (zz[:-w] - zz[w:]) / (2.0 * w)
        flat = (np.degrees(np.arctan(d24)) < 2.0) & ~ex[:-w] & ~ex[w:] & (yy[:-w] > 40)
        if flat.any():
            fi = np.where(flat)[0]
            print('  FLAT', L['name'], [(int(xx[i]), int(yy[i])) for i in fi[::max(1, len(fi) // 6)]])
        cm = c2[ok2].mean(); p95 = np.percentile(c2[ok2], 95)
        nj = int((jump & ~ex[1:-1]).sum()); nu = int((up & ~ex[1:]).sum())
        V.qc[L['name']] = dict(curv=cm, p95=p95, kinks=nj, ups=nu, flat=float(flat.sum() * 2.0))
        rep.append(f"{L['name']}: {len(ss)} точек, кривизна ср. {cm:.2f} (p95 {p95:.2f}), изломов >30° {nj}, подъёмов {nu}, "
                   f"уклон <2°: {flat.sum() * 2.0:.0f} st (вне кромок/стенок/могулов)" + (f", могулы {mog.sum() * 2:.0f} st (кривизна там {c2[mog[k:-k]].mean():.2f})" if mog.any() else ''))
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
    ok = (far > 70) & (feat > 30) & (slope < 34) & (Y > -820) & (Y < V.finish_y + 700) & (np.abs(X) < V.edge + 300)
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
    rk = (far > 90) & (feat > 40) & (slope > 22) & (slope < 46) & (np.abs(X) > V.edge - 20) & (np.abs(X) < V.edge + 300)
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
