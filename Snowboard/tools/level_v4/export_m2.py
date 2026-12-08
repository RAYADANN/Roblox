"""level-v4: экспорт КАРТЫ 2 «CANYONS» (varM2) в данные Terrain для Studio.
Запуск: python export_m2.py → out_m2/M2_hm_XX.luau, M2_layout.luau (+ копия в tools/terrain_data вручную/скриптом).
Мир: X = x + XOFF, Z = Z0 − y, Y = z + YOFF. Колонка 4×4: центр X = XMIN_W + 4c + 2.
Сглаживание сразу (как export_c_v4): нормированный гаусс по пологим клеткам, правка ≤ ±4 st, кромки кикеров не трогаем.
"""
import sys, os, io, json, base64, contextlib
import numpy as np, zstandard
V4 = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, V4)
import tgen4, tgen, varM2
from tgen import find_lip, fit_landing
from scipy.ndimage import map_coordinates, gaussian_filter, minimum_filter, zoom, distance_transform_edt
from scipy.spatial import cKDTree

OUT = os.path.join(V4, 'out_m2')
XOFF, Z0 = 8000, 12032
XMIN, XMAX = -1536, 1536
YMIN, YMAX = -900, 12100
NC = (XMAX - XMIN) // 4
NR = (YMAX - YMIN) // 4
ROWS_PER_MOD = 256
MAT = dict(Snow=1, Rock=2, Slate=3, Glacier=4, Ice=5, Ground=6)
rng = np.random.default_rng(2027)
log = lambda *a: print(*a, flush=True)


def build():
    for pas in (1, 2):
        with contextlib.redirect_stdout(io.StringIO()):
            V, main, J, parts, rl = varM2.build()
        newair = {}
        for j in J:
            with contextlib.redirect_stdout(io.StringIO()):
                j['y'] = find_lip(V, j['L'], j['y'])
                f = fit_landing(V, j['L'], j['y'], j['lip'], j['T'], **j.get('kw', {}))
            j['fit'] = f
            newair.setdefault(j['L']['name'], []).append(f['air'])
        if pas == 1:
            tgen.AIR.clear(); tgen.AIR.update(newair)
    sub = dict(main); sub['ice'] = []
    V._apply(sub)   # главная последней
    return V, main, J, parts, rl


def noise(shape, scale_px, seed):
    r = np.random.default_rng(seed)
    small = r.standard_normal((shape[0] // scale_px + 3, shape[1] // scale_px + 3))
    big = zoom(small, scale_px, order=3)[:shape[0], :shape[1]]
    return big / (big.std() + 1e-9)


V, main, J, parts, rl = build()
xs = np.arange(XMIN + 2, XMAX, 4.0)
ys = np.arange(YMIN + 2, YMAX, 4.0)
X, Y = np.meshgrid(xs, ys)
ci = (Y - V.ys[0]) / tgen.CELL; cj = (X - V.xs[0]) / tgen.CELL
Z = map_coordinates(V.Z, [ci, cj], order=3, mode='nearest')
nz = noise(Z.shape, 60, 5)
r = np.clip((-500 - Y) / 400, 0, 1); Z += 700 * r ** 1.5 + 40 * nz * r          # гора за стартом
r = np.clip((Y - 11750) / 350, 0, 1); Z += 480 * r ** 1.6 + 30 * nz * r         # борт за финишем
Z = gaussian_filter(Z, 1.0)
# подход к кромкам гигантов — вернуть пол линии (carve воздуха задевает кромку)
LIPS = []
for j in J:
    L = j['L']; s_, zz_, _ = V.line_profile(L)
    cand = np.where((L['mode'] == 0) & (L['y'] <= j['y']))[0]
    i0 = int(cand[np.argmax(L['y'][cand])]); ia = max(i0 - 90, 0)
    LIPS.append((L['x'][i0], L['y'][i0]))
    ax, ay, az, aw = L['x'][ia:i0 + 1], L['y'][ia:i0 + 1], zz_[ia:i0 + 1], L['w'][ia:i0 + 1]
    tx_, ty_ = L['x'][i0] - L['x'][max(i0 - 6, 0)], L['y'][i0] - L['y'][max(i0 - 6, 0)]
    tn_ = np.hypot(tx_, ty_); tx_ /= tn_; ty_ /= tn_
    pad = aw.max() + 6
    rr_, cc_ = np.where((np.abs(X - L['x'][i0]) < 300) & (np.abs(Y - L['y'][i0]) < 300))
    d_, k_ = cKDTree(np.c_[ax, ay]).query(np.c_[X[rr_, cc_], Y[rr_, cc_]], distance_upper_bound=pad)
    f_ = np.isfinite(d_)
    rr_, cc_, d_, k_ = rr_[f_], cc_[f_], d_[f_], k_[f_]
    along = (X[rr_, cc_] - L['x'][i0]) * tx_ + (Y[rr_, cc_] - L['y'][i0]) * ty_
    m_ = (along <= 1.0) & (d_ <= aw[k_] + 2)
    Z[rr_[m_], cc_[m_]] = np.maximum(Z[rr_[m_], cc_[m_]], az[k_[m_]])

# ---------- коридоры ----------
pts = np.c_[X.ravel(), Y.ravel()]
corr = np.zeros(Z.size, bool); snowwall = np.zeros(Z.size, bool)
for L in V.lines:
    if L['hidden']:
        continue
    ok = L['mode'] != 1
    lx, ly, lw, lR = L['x'][ok], L['y'][ok], L['w'][ok], L['R'][ok]
    pad = lw.max() + lR.max() + 30
    bb = (pts[:, 0] > lx.min() - pad) & (pts[:, 0] < lx.max() + pad) & (pts[:, 1] > ly.min() - pad) & (pts[:, 1] < ly.max() + pad)
    idx = np.where(bb)[0]
    d, ii = cKDTree(np.c_[lx, ly]).query(pts[idx], distance_upper_bound=pad)
    fin = np.isfinite(d); idx, d, ii = idx[fin], d[fin], ii[fin]
    corr[idx[d - lw[ii] <= 8]] = True
    snowwall[idx[d - lw[ii] <= lR[ii] + 22]] = True     # переход-квотерпайп и низ стены — снег
corr = corr.reshape(Z.shape); snowwall = snowwall.reshape(Z.shape)
corr |= (np.abs(X) < 340) & (Y > -820) & (Y < -40)
corr |= (np.abs(X) < 500) & (Y > 10700) & (Y < 11700)

# ---------- сглаживание (level-v4) ----------
Z_before = Z.copy()
gy0, gx0 = np.gradient(Z, 4.0)
sl0 = np.degrees(np.arctan(np.hypot(gx0, gy0)))
protect = np.zeros(Z.shape, bool)
for (lx_, ly_) in LIPS:
    protect |= np.hypot(X - lx_, Y - ly_) < 70
_m = (sl0 < 40).astype(float)
g8 = gaussian_filter(_m, 2.0, mode='nearest'); g12 = gaussian_filter(_m, 3.0, mode='nearest')
Zs8 = gaussian_filter(Z * _m, 2.0, mode='nearest') / np.maximum(g8, 1e-3)
Zs12 = gaussian_filter(Z * _m, 3.0, mode='nearest') / np.maximum(g12, 1e-3)
w8 = gaussian_filter((np.clip((46 - sl0) / 10, 0, 1) * (~protect) * (g8 > 0.35)).astype(float), 1.5)
wc = gaussian_filter(corr.astype(float), 2.0)
w12 = gaussian_filter((np.clip(wc * 1.5, 0, 1) * np.clip((44 - sl0) / 8, 0, 1) * (~protect) * (g12 > 0.35)).astype(float), 1.5)
Z = Z + np.clip(Zs8 - Z, -4, 4) * w8
Z = Z + np.clip(Zs12 - Z, -4, 4) * w12
log('smooth: max |dZ|', round(float(np.abs(Z - Z_before).max()), 2), 'mean corr', round(float(np.abs(Z - Z_before)[corr].mean()), 3))
YOFF = int(np.ceil(40 - Z.min()))
log('YOFF', YOFF, 'Z range', Z.min(), Z.max())


def zs(x, y):
    sc = np.ndim(x) == 0 and np.ndim(y) == 0
    x = np.atleast_1d(np.asarray(x, float)); y = np.atleast_1d(np.asarray(y, float))
    r = map_coordinates(Z, [(y - (YMIN + 2)) / 4, (x - (XMIN + 2)) / 4], order=1, mode='nearest')
    return float(r[0]) if sc else r


forest = map_coordinates(V.forest.astype(float), [ci, cj], order=1, mode='nearest') > 0.5
gy, gx = np.gradient(Z, 4.0)
slope = np.degrees(np.arctan(np.hypot(gx, gy)))
n1 = noise(Z.shape, 12, 11); n2 = noise(Z.shape, 40, 12)
surf = np.full(Z.shape, MAT['Snow'], np.uint8)
t = (slope - 40) / 9 + 0.35 * n1
rock = (t > 0.5) & ~snowwall
surf[rock] = np.where(n2[rock] > 0.1, MAT['Slate'], MAT['Rock'])
# полосы песчаника на верхних стенах каньонов (Sandstone нет в палитре → Ground тёплый)
band = rock & (np.sin(Z / 9.0 + 0.6 * n2) > 0.55)
surf[band] = MAT['Ground']
surf[corr] = MAT['Snow']
side = np.full(Z.shape, MAT['Rock'], np.uint8)

mn = minimum_filter(Z, size=5, mode='nearest')
bottom = np.minimum(Z, mn) - 40
depth = np.clip(np.ceil((Z - bottom) / 4), 10, 255).astype(np.uint8)
top = np.clip(np.round((Z + YOFF) * 8), 0, 65535).astype(np.uint16)
assert (Z + YOFF).max() * 8 < 65535 and (Z + YOFF).min() > 0
os.makedirs(OUT, exist_ok=True)
cctx = zstandard.ZstdCompressor(level=19)
for m0 in range(0, NR, ROWS_PER_MOD):
    m1 = min(NR, m0 + ROWS_PER_MOD)
    raw = top[m0:m1].astype('<u2').tobytes() + (surf[m0:m1] | (side[m0:m1] << 4)).tobytes() + depth[m0:m1].tobytes()
    b64 = base64.b64encode(cctx.compress(raw)).decode()
    name = f'M2_hm_{m0 // ROWS_PER_MOD:02d}'
    with open(os.path.join(OUT, name + '.luau'), 'w') as f:
        f.write(f'-- level-v4: карта высот КАРТЫ 2 «CANYONS», ряды {m0}..{m1 - 1} (tools/level_v4/export_m2.py, не править руками)\n')
        f.write(f'return {{ r0 = {m0}, nr = {m1 - m0}, nc = {NC}, rawLen = {len(raw)}, d = "{b64}" }}\n')
np.save(os.path.join(V4, 'M2_Z4.npy'), Z.astype(np.float32))
META = dict(YOFF=YOFF, Z0=Z0, XOFF=XOFF, XMIN=XMIN, YMIN=YMIN, NC=NC, NR=NR, XMIN_W=XMIN + XOFF)
json.dump(META, open(os.path.join(V4, 'M2_meta.json'), 'w'))
log('hm modules', (NR + ROWS_PER_MOD - 1) // ROWS_PER_MOD, META)

# =================== LAYOUT ===================
LN = {L['name']: L for L in V.lines}
G = tgen.G_AIR
W = lambda x, y, z: [round(float(x) + XOFF, 2), round(float(z) + YOFF, 2), round(float(Z0 - y), 2)]


def D(dx, dy):
    n = np.hypot(dx, dy) + 1e-9
    return [round(float(dx / n), 4), round(float(-dy / n), 4)]


def at(L, y):
    i = int(np.argmin(np.abs(L['y'] - y) + 1e6 * (L['mode'] == 1)))
    a, b = max(i - 6, 0), min(i + 6, len(L['x']) - 1)
    return i, L['x'][i], L['y'][i], L['x'][b] - L['x'][a], L['y'][b] - L['y'][a]


def ground_profile(x, y, dx, dy, dist=900, step=2.0):
    n = np.hypot(dx, dy); dx, dy = dx / n, dy / n
    ss = np.arange(0, dist, step)
    return ss, zs(x + dx * ss, y + dy * ss)


def approach_slope(x, y, dx, dy):
    n = np.hypot(dx, dy); dx, dy = dx / n, dy / n
    return float(np.degrees(np.arctan2(zs(x - dx * 40, y - dy * 40) - zs(x, y), 40)))


def sim(x, y, dx, dy, zlip, h, rho, v=150.0):
    sl = approach_slope(x, y, dx, dy)
    th = np.radians(rho - sl)
    vx, vz = v * np.cos(th), v * np.sin(th)
    ss, gz = ground_profile(x, y, dx, dy)
    t = np.arange(0.05, 9, 0.02)
    sa = vx * t; za = zlip + h + vz * t - 0.5 * G * t * t
    g = np.interp(sa, ss, gz)
    hit = np.where(za < g)[0]
    if not len(hit):
        return dict(t=9, rel=99, sl=sl)
    k = hit[0]; j = np.searchsorted(ss, sa[k])
    gs = np.degrees(np.arctan2(gz[max(j - 5, 0)] - gz[min(j + 5, len(gz) - 1)], 20))
    va = np.degrees(np.arctan2(-(vz - G * t[k]), vx))
    return dict(t=float(t[k]), rel=float(va - gs), sl=sl, land=float(sa[k]))


KICK = dict(S=dict(rho=18, h=4, w=24), M=dict(rho=24, h=8, w=32), L=dict(rho=26, h=10, w=40), XL=dict(rho=26, h=12, w=56))
lay = dict(meta=dict(YOFF=YOFF, Z0=Z0, XOFF=XOFF, G_AIR=G), kickers=[], rails=[], dropins=[], nodes=[], trees=[], rocks=[],
           pickups=[], lights=[])
report = []
blocked = []   # (x, y, r) — зоны, где кит не ставим (кромки, посадки, полёт)
for j in J:
    L = j['L']; kw = j.get('kw', {}); h = kw.get('lip_h', 1.5)
    s, zz, zt = V.line_profile(L)
    cand = np.where((L['mode'] == 0) & (L['y'] <= j['y']))[0]
    i0 = int(cand[np.argmax(L['y'][cand])]); ia = max(i0 - 24, 0)
    sl = float(np.degrees(np.arctan2(zz[ia] - zz[i0], s[i0] - s[ia] + 1e-6)))
    dx, dy = L['x'][min(i0 + 4, len(s) - 1)] - L['x'][max(i0 - 4, 0)], L['y'][min(i0 + 4, len(s) - 1)] - L['y'][max(i0 - 4, 0)]
    r = V.jump(L, j['y'], j['lip'], lip_h=h)
    w = min(56, float(L['w'][i0]) * 2 - 4)
    tr = []
    for q in np.linspace(0.12, 0.88, 8):
        k = int(q * (len(r['s']) - 1))
        tr.append(W(np.interp(r['s'][k], s, L['x']), np.interp(r['s'][k], s, L['y']), r['z'][k] + 4))
    lay['kickers'].append(dict(id=j['id'], name=j['name'], size='XL', pos=W(L['x'][i0], L['y'][i0], zz[i0]), dir=D(dx, dy),
                               sl=round(sl, 2), rho=j['lip'], h=h, w=round(w, 1), giant=True, t=round(float(r['t']), 2), land=round(float(r['rel']), 1)))
    lay['pickups'] += tr
    blocked.append((L['x'][i0], L['y'][i0], 260))
    for q in np.linspace(0, 1, 12):
        sq = s[i0] + q * (r['land'] - s[i0] + 450)
        blocked.append((np.interp(sq, s, L['x']), np.interp(sq, s, L['y']), 140))
    report.append(f"{j['id']} {j['name']}: XL h{h} lip{j['lip']}° склон {sl:.0f}° → полёт {r['t']:.2f} с, {r['dist']:.0f} st, h {r['hmax']:.0f}, посадка {r['rel']:+.0f}°")


def is_blocked(x, y, extra=0):
    return any(np.hypot(x - bx, y - by) < br + extra for (bx, by, br) in blocked)


# ---- кит: кикеры каждые ~4–6.5 с (при 175 st/s) по каждой катаемой линии
KIT_LINES = ['Главная', 'W-каньон', 'E-каньон', 'Гребень', 'Зигзаг', 'Гребень перил', 'Спайн-каньон', 'Лесная полка', 'Левый край', 'Край каньона']
placed = []
for ln in KIT_LINES:
    L = LN[ln]
    s, zz, zt = V.line_profile(L)
    nxt = s[0] + 260
    i = 0
    while True:
        i = int(np.searchsorted(s, nxt))
        if i >= len(s) - 40:
            break
        x, y = L['x'][i], L['y'][i]
        ok_pos = (L['mode'][max(i - 20, 0):i + 40] == 0).all() and not is_blocked(x, y) and abs(zs(x, y) - zz[i]) < 3 \
            and y > 60 and y < 10650 and all(np.hypot(x - px, y - py) > 160 for px, py in placed)
        if not ok_pos:
            nxt += 60; continue
        a, b = max(i - 8, 0), min(i + 8, len(s) - 1)
        dx, dy = L['x'][b] - L['x'][a], L['y'][b] - L['y'][a]
        z0 = float(zs(x, y))
        maxw = float(L['w'][i]) * 2 - 6
        done = False
        for kind in ('L', 'M', 'S'):
            k = KICK[kind]
            if k['w'] > maxw:
                continue
            rr = [sim(x, y, dx, dy, z0, k['h'], k['rho'], v) for v in (130.0, 175.0, 200.0)]
            if all(abs(q['rel']) <= 28 for q in rr) and rr[1]['sl'] > 5:
                lay['kickers'].append(dict(id=f'{kind}_{ln[:6]}_{int(y)}', size=kind, pos=W(x, y, z0), dir=D(dx, dy), sl=round(rr[1]['sl'], 2),
                                           rho=k['rho'], h=k['h'], w=k['w'], giant=False, t=round(rr[1]['t'], 2), land=round(rr[1]['rel'], 1)))
                report.append(f"kit {kind} {ln[:12]} y{int(y)}: склон {rr[1]['sl']:.0f}°, полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с, посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}°")
                placed.append((x, y)); done = True
                # пикапы над траекторией
                break
        if done:
            nxt = s[i] + float(rng.uniform(4.0, 6.0)) * 175
        else:
            nxt += 60
# Арена: 3 кикера веером + бокс в центре
for off in (-120, 0, 120):
    i, x, y, dx, dy = at(main, 3900)
    n = np.hypot(dx, dy); nx, ny = -dy / n, dx / n
    x2, y2 = x + nx * off, y + ny * off
    z0 = float(zs(x2, y2)); k = KICK['M']
    rr = [sim(x2, y2, dx, dy, z0, k['h'], k['rho'], v) for v in (130.0, 175.0, 200.0)]
    report.append(f"arena M off{off}: склон {rr[1]['sl']:.0f}°, полёт {rr[1]['t']:.1f} с, посадка {rr[1]['rel']:+.0f}°")
    if all(abs(q['rel']) <= 28 for q in rr):
        lay['kickers'].append(dict(id=f'M_arena_{off}', size='M', pos=W(x2, y2, z0), dir=D(dx, dy), sl=round(rr[1]['sl'], 2), rho=k['rho'], h=k['h'], w=k['w'], giant=False, t=round(rr[1]['t'], 2), land=round(rr[1]['rel'], 1)))


def rail(ln, y, kind, length, off=0, gap=False, h=None):
    L = LN[ln]; i, x, yy, dx, dy = at(L, y)
    n = np.hypot(dx, dy); ux, uy = dx / n, dy / n; nx, ny = -uy, ux
    x2, y2 = x + nx * off, yy + ny * off
    xb, yb = x2 + ux * length, y2 + uy * length
    za, zb = float(zs(x2, y2)), float(zs(xb, yb))
    ss = np.linspace(0, 1, 30)
    gmid = zs(x2 + (xb - x2) * ss, y2 + (yb - y2) * ss) - (za + (zb - za) * ss)
    hg = h or max(3.0 if kind == 'Rail' else 2.0, float(gmid.max()) + 2.0)
    if gap:
        top_ = max(za, zb + 6) + 3
        lay['rails'].append(dict(kind=kind, a=W(x2, y2, top_), b=W(xb, yb, top_ - 5), ga=W(x2, y2, za), gb=W(xb, yb, zb), h=3, entry=True, gap=True))
    else:
        lay['rails'].append(dict(kind=kind, a=W(x2, y2, za + hg), b=W(xb, yb, zb + hg), ga=W(x2, y2, za), gb=W(xb, yb, zb), h=round(hg, 1), entry=True))
    report.append(f"{kind} {ln[:12]} y{y}: {length} st{' над пропастью' if gap else ''}")


rail('E-каньон', 1500, 'Rail', 120)
rail('Гребень перил', 5705, 'Rail', 150, gap=True)
rail('Главная', 4150, 'Box', 70, off=-60)
rail('Главная', 4150, 'Rail', 80, off=60)
rail('Лесная полка', 7300, 'Box', 60)
rail('Главная', 10750, 'Rail', 90, off=-90)
# ---- DropIn
for ln, tag, d in (('W-каньон', 'WestCanyon', 'blue'), ('Гребень', 'Ridge', 'red'), ('Главная', 'Center', 'green'), ('E-каньон', 'EastCanyon', 'blue')):
    L = LN[ln]; i, x, yy, dx, dy = at(L, 16)
    lay['dropins'].append(dict(line=tag, diff=d, pos=W(x, yy, zs(x, yy)), dir=D(dx, dy)))
# ---- TrackNode по главной (шаг 50)
s, zz, zt = V.line_profile(main)
for q in np.arange(0, s[-1], 50.0):
    i = min(int(np.searchsorted(s, q)), len(s) - 1)
    if main['y'][i] > 10860:
        break
    lay['nodes'].append(W(main['x'][i], main['y'][i], zs(main['x'][i], main['y'][i]) + 3))
i, x, yy, dx, dy = at(main, 10820)
lay['finish'] = dict(pos=W(x, yy, zs(x, yy)), dir=D(dx, dy), width=960)
lay['start'] = dict(pos=W(0, -260, zs(0, -260)), dir=D(0, 1))
# ---- свет: неон-маяки на кромках Арены и большого хафпайпа (вечерний акцент)
for y_ in np.arange(4560, 5880, 120.0):
    i, x, yy, dx, dy = at(main, y_)
    n = np.hypot(dx, dy); nx, ny = -dy / n, dx / n
    for sgn in (-1, 1):
        for dd_ in np.arange(60, 260, 6.0):
            xx, yv = x + sgn * nx * dd_, yy + sgn * ny * dd_
            if zs(xx, yv) - zs(x, yy) > 90:
                lay['lights'].append(W(xx, yv, zs(xx, yv)))
                break
# ---- ёлки, камни
far = distance_transform_edt(~corr) * 4
airm = np.zeros(Z.shape, bool)
for L in V.lines:
    m = L['mode'] == 1
    if m.any():
        rr_ = ((L['y'][m] - (YMIN + 2)) / 4).astype(int); cc_ = ((L['x'][m] - (XMIN + 2)) / 4).astype(int)
        ok = (rr_ >= 0) & (rr_ < NR) & (cc_ >= 0) & (cc_ < NC)
        airm[rr_[ok], cc_[ok]] = True
airfar = distance_transform_edt(~airm) * 4
cl = noise(Z.shape, 30, 21)
cand = np.zeros(Z.shape)
cand[forest] = 0.6 + 0.25 * cl[forest]
bandf = lambda y0, y1, xa, xb, p: ((Y > y0) & (Y < y1) & (np.abs(X) > xa) & (np.abs(X) < xb)) * p
for args in ((-800, -80, 360, 900, 0.18), (100, 2300, 900, 1350, 0.10), (2700, 3500, 700, 1300, 0.10), (9000, 10500, 650, 1300, 0.10),
             (10800, 11800, 520, 1100, 0.2), (3600, 6000, 750, 1350, 0.05)):
    cand = np.maximum(cand, bandf(*args))
ok = (far > 22) & (airfar > 40) & (slope < 34) & ~snowwall & (np.abs(X) < 1400)
for r0 in range(0, NR, 9):
    for c0 in range(0, NC, 9):
        rr_ = r0 + rng.integers(0, 9); cc_ = c0 + rng.integers(0, 9)
        if rr_ >= NR or cc_ >= NC or not ok[rr_, cc_]:
            continue
        if rng.random() > cand[rr_, cc_] * (0.6 + 0.4 * (cl[rr_, cc_] > 0)):
            continue
        lay['trees'].append([*W(xs[cc_], ys[rr_], Z[rr_, cc_]), round(float(rng.uniform(0.8, 1.4)), 2), int(rng.integers(1, 4)),
                             1 if rng.random() < 0.55 else 0, round(float(rng.uniform(0, 6.28)), 2)])
rk = (far > 26) & (airfar > 40) & (slope > 24) & (slope < 46) & ~snowwall & (np.abs(X) < 1400)
for r0 in range(0, NR, 11):
    for c0 in range(0, NC, 11):
        rr_ = r0 + rng.integers(0, 11); cc_ = c0 + rng.integers(0, 11)
        if rr_ >= NR or cc_ >= NC or not rk[rr_, cc_] or rng.random() > 0.12:
            continue
        lay['rocks'].append([*W(xs[cc_], ys[rr_], Z[rr_, cc_]), round(float(rng.uniform(0.9, 2.6)), 2), int(rng.integers(0, 3)), round(float(rng.uniform(0, 6.28)), 2)])
nk = sum(1 for k in lay['kickers'] if not k['giant'])
report.append(f"ёлки {len(lay['trees'])}, камни {len(lay['rocks'])}, TrackNode {len(lay['nodes'])}, кикеров кит {nk} + гигантов {len(J)}, рейлов/боксов {len(lay['rails'])}, огней {len(lay['lights'])}")
# частота кикеров по линиям (с при 175)
for ln in KIT_LINES:
    ks = [k for k in lay['kickers'] if not k['giant'] and k['id'].split('_')[1] == ln[:6]]
    report.append(f"  {ln}: {len(ks)} кикеров")


def lua(v):
    if isinstance(v, dict):
        return '{' + ', '.join(f'{k} = {lua(x)}' for k, x in v.items()) + '}'
    if isinstance(v, (list, tuple)):
        if v and isinstance(v[0], (dict, list)):
            return '{\n' + ',\n'.join('\t' + lua(x) for x in v) + '\n}'
        return '{' + ', '.join(lua(x) for x in v) + '}'
    if isinstance(v, (bool, np.bool_)): return 'true' if v else 'false'
    if isinstance(v, str): return '"' + v.replace('"', '\\"') + '"'
    if isinstance(v, (float, np.floating)): return repr(round(float(v), 3))
    return str(int(v))


with open(os.path.join(OUT, 'M2_layout.luau'), 'w', encoding='utf-8') as f:
    f.write('-- level-v4: раскладка Parts КАРТЫ 2 (tools/level_v4/export_m2.py, не править руками)\n')
    f.write('return ' + lua(lay) + '\n')
open(os.path.join(V4, 'M2_report.txt'), 'w', encoding='utf-8').write('\n'.join(report) + '\n')
log('\n'.join(report))
log('ok')
