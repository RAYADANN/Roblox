"""SKI level-v4: python3 run4.py — V4 «PEAK»: сборка, кит, проверки, полёты с рельефа, картинки → out/"""
import sys, os, time, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit, gen
from gen import G, VS, VREF
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
os.makedirs(OUT, exist_ok=True)


def resolve_woods(V):
    for (id_, name, x0, y0, y1) in getattr(V, 'wood_req', []):
        b = kit.wood_fit(V, x0, y0, y1)
        if b:
            V.wood(id_, b[1], b[2], 0.0, 1.0, name=name)


def line_airs(V, L, v, tmin=0.5):
    """полёты с рельефа при езде по линии со скоростью v (без кикеров): (s, t, посадка°)"""
    s, z = V.line_profile(L)
    m = L['y'] <= V.finish_y
    ss = np.arange(0, s[m][-1], 2.0); zz = np.interp(ss, s, z)
    out = []; i = 3; n = len(zz)
    while i < n - 2:
        a = np.arctan2(zz[i] - zz[i - 3], 6.0)
        vx, vz = v * np.cos(a), v * np.sin(a)
        dt = 2.0 / vx
        if zz[i + 1] < zz[i] + vz * dt - 0.5 * G * dt * dt - 0.2:
            j = i + 1
            while j < n:
                t = (j - i) * 2.0 / vx
                if zz[i] + vz * t - 0.5 * G * t * t <= zz[j]:
                    break
                j += 1
            t = (j - i) * 2.0 / vx
            gz = any(abs(L['x'][min(int(np.searchsorted(s, ss[i])), len(L['x']) - 1)] - g['x']) < g['hw'] + 140 and
                     -40 < L['y'][min(int(np.searchsorted(s, ss[i])), len(L['y']) - 1)] - g['y'] < g['ev']['yend'] - g['ev']['y'] for g in V.giants)
            if t >= tmin and j < n - 3 and not gz:
                va = np.degrees(np.arctan2(-(vz - G * t), vx)); ga = np.degrees(np.arctan2(zz[j - 3] - zz[j + 3], 12.0))
                out.append((ss[i], t, va - ga))
            i = max(j, i + 1)
        else:
            i += 1
    return out


def line_events(V, L):
    """события по линии (175 st/s): рампы (кикер/стол/гигант/дроп ≤70 st от линии) — заняты на время полёта; перила 1.5 с;
    стенки/спайны/горки ≤180 st — side-hit 1 с; полёты с рельефа — их время. Итог: событие каждые N с и макс. пауза «на земле»"""
    from scipy.ndimage import binary_dilation
    s, t = V.times(L)
    m = L['y'] <= V.finish_y
    xs, ys, t = L['x'][m], L['y'][m], t[m]
    busy = []; ramps = 0
    def near(x, y, r):
        d = np.hypot(xs - x, ys - y); i = int(np.argmin(d)); return i if d[i] < r else None
    seen = set()
    for k in V.kickers:
        i = near(k['lx'], k['ly'], 70)
        if i is not None:
            key = (k['giant'], k.get('name', ''), int(k['ly'] // 100)) if k['giant'] else id(k)
            if key in seen:
                continue
            seen.add(key); ramps += 1; busy.append((t[i], t[i] + k['t']))
    for g in V.tables + V.woods:
        i = near(g['x'], g['y'], max(70, g.get('hw', 0)))
        if i is not None:
            ramps += 1; busy.append((t[i], t[i] + g['tt']))
    for r in V.rails:
        i = near(r['x0'], r['y0'], 110)
        if i is not None:
            busy.append((t[i], t[i] + 1.5))
    for st in V.stamps:
        if st['kind'] in ('spine', 'bank', 'pipe'):
            for x, y in zip(st['x'][::12], st['y'][::12]):
                i = near(x, y, 180)
                if i is not None:
                    busy.append((t[i], t[i] + 1.0))
    mm = getattr(V, 'moundmask', None)
    if mm is not None:
        dm = binary_dilation(mm, iterations=30)
        r = ((ys - (gen.YMIN + 2)) / 4).astype(int).clip(0, gen.NR - 1); c = ((xs - (gen.XMIN + 2)) / 4).astype(int).clip(0, gen.NC - 1)
        for i in np.where(dm[r, c])[0][::40]:
            busy.append((t[i], t[i] + 1.0))
    s2 = V.line_profile(L)[0][m]
    for (sa, ta, rel) in line_airs(V, L, VREF):
        i = min(int(np.searchsorted(s2, sa)), len(t) - 1); busy.append((t[i], t[i] + ta))
    busy.sort()
    merged = []
    for a, b in busy:
        if merged and a - merged[-1][1] < 1.0:
            merged[-1][1] = max(merged[-1][1], b)
        else:
            merged.append([a, b])
    T = float(t[-1])
    idle = [merged[0][0] - 2.0] + [merged[j + 1][0] - merged[j][1] for j in range(len(merged) - 1)] + [T - 2.0 - merged[-1][1]]
    busy_t = sum(min(b, T) - a for a, b in merged)
    starts = sorted(a for a, b in busy)
    ev = []
    for a in starts:
        if not ev or a - ev[-1] > 1.5:
            ev.append(a)
    return dict(T=T, n=len(ev), every=T / max(len(ev), 1), maxgap=float(max(idle)), idle_mean=float(np.mean([g for g in idle if g > 0] or [0])),
                busy=float(busy_t / T * 100), ramps=ramps, ramp_every=T / max(ramps, 1))


def full(render=True):
    import importlib, render as R
    t0 = time.time()
    V, forest = importlib.import_module('var_v4').build()
    rep = [V.title, ''] + kit.enforce_downhill(V) + kit.enforce_downhill(V, min_deg=2.3)
    resolve_woods(V)
    rep += kit.tables_check(V) + kit.giants_check(V) + kit.woods_check(V)
    bad = [w['id'] for w in V.woods if not w['ok']]
    V.woods = [w for w in V.woods if w['ok']]
    if bad:
        rep.append('убраны деревянные дропы с плохой посадкой: ' + ', '.join(bad))
    for r in V.rail_specs:
        kit.rail(V, *r)
    rep += kit.place_kit(V, every=(2.6, 3.6), min_gap=150, shape=False)
    print('kitdbg', dict(V.kitdbg))
    rep.append(kit.decor(V, forest))
    rep += kit.checks(V)
    # полёты с рельефа на всех линиях × 3 скорости
    rep.append(''); rep.append('Полёты с рельефа (без кикеров), 150/175/200 st/s: число ≥0.5 с, худшая посадка')
    airs = {}
    for L in V.lines:
        rr = [line_airs(V, L, v) for v in (150.0, 175.0, 200.0)]
        airs[L['name']] = rr
        worst = max([abs(a[2]) for r in rr for a in r] or [0])
        rep.append(f"  {L['name']}: {len(rr[0])}/{len(rr[1])}/{len(rr[2])}, макс. {max([a[1] for a in rr[1]] or [0]):.1f} с, худшая посадка {worst:.0f}°"
                   + ('  ПЛОХО>28' if worst > 28 else ''))
        for v, r in zip((150, 175, 200), rr):
            for a in r:
                if abs(a[2]) > 28:
                    i = int(np.searchsorted(V.line_profile(L)[0], a[0])); yy = L['y'][min(i, len(L['y']) - 1)]
                    near = min(V.events, key=lambda e: abs(e['y'] - 40 - yy - float(V.warp(np.array([L['x'][min(i, len(L['y']) - 1)]]))[0])))
                    rep.append(f"     {v}: s {a[0]:.0f} y {yy:.0f} ({near['name']}) полёт {a[1]:.1f} с посадка {a[2]:+.0f}°")
    S = R.stats(V)
    LE = {L['name']: line_events(V, L) for L in V.lines}
    rep.append(''); rep.append('События по линиям (175 st/s): всё / рампы')
    for nm, e in LE.items():
        rep.append(f"  {nm}: {e['T']:.0f} с, событие каждые {e['every']:.1f} с, пауза на земле ср. {e['idle_mean']:.1f} / макс. {e['maxgap']:.1f} с, в действии {e['busy']:.0f}% времени, рампы {e['ramps']} — каждые {e['ramp_every']:.1f} с")
    S['finish_y'] = float(V.finish_y)
    S['lines_ev'] = LE
    S['airs175'] = {k: len(v[1]) for k, v in airs.items()}
    S['airs_worst'] = {k: float(max([abs(a[2]) for r in v for a in r] or [0])) for k, v in airs.items()}
    S['mount'] = V.mount
    zl = float(V.sample(0, -300)[0])
    S['lobby_z'] = zl
    S['xl_kickers'] = sum(1 for k in V.kickers if k['giant'])
    S['ramps_total'] = len(V.kickers) + len(V.tables) + len(V.woods)
    rep += [''] + V.statlines
    open(os.path.join(OUT, 'V4_report.txt'), 'w').write('\n'.join(rep) + '\n')
    json.dump(dict(S=S, concept=V.concept, title=V.title, ridex=1100, grid=dict(XMIN=gen.XMIN, YMIN=gen.YMIN, NC=gen.NC, NR=gen.NR)),
              open(os.path.join(OUT, 'V4_stats.json'), 'w'), ensure_ascii=False, indent=1, default=float)
    np.save(os.path.join(OUT, 'V4_Z.npy'), V.Z.astype(np.float32))
    print('\n'.join(l for l in rep if not l.startswith('  кикер')))
    print('build', round(time.time() - t0, 1))
    if render:
        R.top(V, os.path.join(OUT, 'V4_top.png')); print('top', round(time.time() - t0, 1))
        R.profile(V, os.path.join(OUT, 'V4_profile.png')); print('prof', round(time.time() - t0, 1))
        zl = float(V.sample(0, -500)[0])
        R.golden(V, os.path.join(OUT, 'V4_3d_a.png'), title='V4 «PEAK»: вид с лобби, золотой час', cam=(0, -650, zl + 420), head=(0, 1), pitch=-16, fov=66,
                 stride=4, W=1400, H=788, sun_az=245, sun_alt=12)
        print('3d a', round(time.time() - t0, 1))
        hx, hy, hd, nm = V.hero
        R.golden(V, os.path.join(OUT, 'V4_3d_b.png'), title=f'V4: {nm}', cam=(hx + 700, hy - 1300, None), head=(-0.45, 1), up=1000, pitch=-30, fov=64,
                 stride=3, W=1400, H=788, sun_az=245, sun_alt=12)
        print('3d b', round(time.time() - t0, 1))
    return V


if __name__ == '__main__':
    full(render='norender' not in sys.argv)
