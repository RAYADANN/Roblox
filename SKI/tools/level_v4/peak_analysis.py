"""SKI level-v4: что делало PEAK (Snowboard Terrain C) интересной — числа по картам высот (PEAK, SKI V1/V2/V3, позже V4).
python3 peak_analysis.py [V4] → out/peak_metrics.json"""
import json, os, sys
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter
from scipy.signal import find_peaks
H = os.path.dirname(os.path.abspath(__file__))
SB = os.path.join(H, '..', '..', '..', 'Snowboard', 'tools')
G, V = 60.0, 175.0


def load(name):
    if name == 'PEAK':
        m = json.load(open(os.path.join(SB, 'level_v4', 'C_meta_v4.json')))
        Z = np.load(os.path.join(SB, 'level_v4', 'C_Z4_v4.npy')).astype(float)
        return Z, m['XMIN'] + 2, m['YMIN'] + 2, dict(x=900, y0=300, y1=11900, lobby=(0, -300), finish=12050)
    if name == 'V4':
        Z = np.load(os.path.join(H, 'out', 'V4_Z.npy')).astype(float)
        st = json.load(open(os.path.join(H, 'out', 'V4_stats.json')))
        return Z, st['grid']['XMIN'] + 2, st['grid']['YMIN'] + 2, dict(x=st['ridex'], y0=300, y1=st['S']['finish_y'] - 150, lobby=(0, -300), finish=st['S']['finish_y'])
    Z = np.load(os.path.join(H, '..', 'level_v1', 'out', f'{name}_Z.npy')).astype(float)
    st = json.load(open(os.path.join(H, '..', 'level_v1', 'out', f'{name}_stats.json')))
    fy = st['S'].get('finish_y') or (st['S']['length'] * 0.98)
    return Z, -1536 + 2, -900 + 2, dict(x=900, y0=300, y1=fy - 150, lobby=(0, -300), finish=fy)


def fall_airs(z, ds=4.0, v=V, tmin=0.5):
    """точка-масса со скоростью v вдоль профиля по линии падения: отрыв, где земля уходит ниже баллистики"""
    n = len(z); i = 1; airs = []
    while i < n - 2:
        a = np.arctan2(z[i] - z[i - 1], ds)
        vx, vz = v * np.cos(a), v * np.sin(a)
        if z[i + 1] < z[i] + vz * ds / vx - 0.5 * G * (ds / vx) ** 2 - 0.3:
            j = i + 1
            while j < n:
                t = (j - i) * ds / vx
                if z[i] + vz * t - 0.5 * G * t * t <= z[j]:
                    break
                j += 1
            t = (j - i) * ds / vx
            if t >= tmin:
                airs.append((i * ds, t))
            i = max(j, i + 1)
        else:
            i += 1
    return airs


def metrics(name):
    Z, x0, y0, R = load(name)
    nr, nc = Z.shape
    xs = x0 + 4 * np.arange(nc); ys = y0 + 4 * np.arange(nr)
    cm = np.abs(xs) <= R['x']; rm = (ys >= R['y0']) & (ys <= R['y1'])
    sub = Z[np.ix_(rm, cm)]
    hp = sub - gaussian_filter(Z, 62)[np.ix_(rm, cm)]          # рельеф мельче 250 st («горки» в катаемой зоне)
    gy, gx = np.gradient(sub, 4.0)
    sl = np.degrees(np.arctan(np.hypot(gx, gy)))
    # гребни поперёк склона: максимумы поперечного сечения с превышением ≥15 st (ряды через 100 st)
    ridges = []
    for r in range(0, sub.shape[0], 25):
        p, pr = find_peaks(hp[r], prominence=15)
        ridges.append(len(p))
    # полёты с рельефа по 15 прямым линиям падения
    cols = np.where(cm)[0][::max(1, cm.sum() // 15)]
    A = []; tot = 0.0
    for c in cols:
        z = Z[rm, c]
        a = fall_airs(z)
        A += [t for _, t in a]
        tot += len(z) * 4.0
    A = np.array(A) if A else np.zeros(0)
    t_line = (R['y1'] - R['y0']) / V
    lob = Z[int((R['lobby'][1] - y0) / 4), int((R['lobby'][0] - x0) / 4)]
    fin = Z[int((R['finish'] - y0) / 4), int((0 - x0) / 4)]
    edge = Z[:, np.abs(xs) > R['x'] + 300]
    front = Z[ys > R['finish'] + 300]
    return dict(name=name, relief_std=float(hp.std()), relief_p95=float(np.percentile(np.abs(hp), 95)),
                walls_pct=float(((sl > 30) & (sl < 70)).mean() * 100), ridges_per_row=float(np.mean(ridges)),
                airs_per_km=float(len(A) / tot * 1000), airs_big_per_km=float((A >= 1.5).sum() / tot * 1000),
                air_every_s=float(t_line / max(len(A) / len(cols), 0.1)), air_mean_t=float(A.mean()) if len(A) else 0,
                vert=float(lob - fin), peaks_side=float(edge.max() - lob) if edge.size else 0, peaks_front=float(front.max() - lob) if front.size else 0)


if __name__ == '__main__':
    names = sys.argv[1:] or ['PEAK', 'V1', 'V2', 'V3']
    out = {n: metrics(n) for n in names}
    for n, m in out.items():
        print(n, {k: (round(v, 2) if isinstance(v, float) else v) for k, v in m.items()})
    os.makedirs(os.path.join(H, 'out'), exist_ok=True)
    p = os.path.join(H, 'out', 'peak_metrics.json')
    old = json.load(open(p)) if os.path.exists(p) else {}
    old.update(out); json.dump(old, open(p, 'w'), ensure_ascii=False, indent=1)
