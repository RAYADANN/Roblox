"""level-v4: экспорт C «Пик» + СГЛАЖИВАНИЕ (копия level_v3/export_c.py, правка Daniil 18:24 п.4).
terrain-c: экспорт варианта C «Пик» в данные Terrain для Studio.
Запуск: python export_c.py  → tools/terrain_data/C_hm_XX.luau (высоты/материалы/толщина, zstd+base64),
C_cave.luau (вычитание пещеры), C_layout.luau (линии, прыжки, кикеры, рейлы, DropIn, финиш, деревья, камни).
Мир: X = x, Z = Z0 - y, Y = z + YOFF. Колонка вокселей 4×4: центр X = 4i+2, Z = 4k+2.
"""
import sys, os, io, json, base64, contextlib
import numpy as np, zstandard
V4 = os.path.dirname(os.path.abspath(__file__)); HERE = os.path.join(V4, '..', 'level_v3'); sys.path.insert(0, HERE)
import tgen, varC
from tgen import find_lip, fit_landing
from scipy.ndimage import map_coordinates, gaussian_filter, minimum_filter, zoom
from scipy.spatial import cKDTree

OUT = os.path.join(V4, 'out_c')
Z0 = 12032
XMIN, XMAX = -2304, 2304
YMIN, YMAX = -1700, 13500
NC = (XMAX - XMIN) // 4
NR = (YMAX - YMIN) // 4
ROWS_PER_MOD = 256
MAT = dict(Snow=1, Rock=2, Slate=3, Glacier=4, Ice=5, Ground=6)
CAVE_HW, CAVE_H = 52.0, 58.0
rng = np.random.default_rng(2026)


def log(*a):
    print(*a, flush=True)


def build():
    for pas in (1, 2):
        with contextlib.redirect_stdout(io.StringIO()):
            V, main, J, parts, rl = varC.build()
        newair = {}
        for j in J:
            kw = j.get('kw', {})
            with contextlib.redirect_stdout(io.StringIO()):
                j['y'] = find_lip(V, j['L'], j['y'])
                f = fit_landing(V, j['L'], j['y'], j['lip'], j['T'], **kw)
            j['fit'] = f
            newair.setdefault(j['L']['name'], []).append(f['air'])
        if pas == 1:
            tgen.AIR.clear(); tgen.AIR.update(newair)
    # terrain-c2: главная (безопасная) линия прописывается ПОСЛЕДНЕЙ на участке лес→кулуары,
    # чтобы чужие посадочные горы/выкаты не ложились на неё ступенями.
    #   Точки вне участка и пещера остаются в дереве поиска (mode≠0 → клетки около них не трогаются), иначе свод пещеры срезается.
    sub = dict(main); sub['ice'] = []
    sub['mode'] = np.where((main['y'] >= 3400) & (main['y'] <= 10300), main['mode'], 9)
    V._apply(sub)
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
r = np.clip((-800 - Y) / 900, 0, 1); Z += 760 * r ** 1.5 + 40 * nz * r          # вершина за лобби
r = np.clip((Y - 12880) / 620, 0, 1); Z += 520 * r ** 1.6 + 30 * nz * r         # борт долины за финишем
Z = gaussian_filter(Z, 1.0)
# подход к кромкам прыжков: вырез воздуха (carve_only) задевает клетки у самой кромки — возвращаем пол линии
for j in J:
    L = j['L']; s_, zz_, _ = V.line_profile(L)
    cand = np.where((L['mode'] == 0) & (L['y'] <= j['y']))[0]
    i0 = int(cand[np.argmax(L['y'][cand])]); ia = max(i0 - 45, 0)
    ax, ay, az, aw = L['x'][ia:i0 + 1], L['y'][ia:i0 + 1], zz_[ia:i0 + 1], L['w'][ia:i0 + 1]
    tx_, ty_ = L['x'][i0] - L['x'][max(i0 - 3, 0)], L['y'][i0] - L['y'][max(i0 - 3, 0)]
    tn_ = np.hypot(tx_, ty_); tx_ /= tn_; ty_ /= tn_
    pad = aw.max() + 6
    rr_, cc_ = np.where((np.abs(X - L['x'][i0]) < 300) & (np.abs(Y - L['y'][i0]) < 300))
    d_, k_ = cKDTree(np.c_[ax, ay]).query(np.c_[X[rr_, cc_], Y[rr_, cc_]], distance_upper_bound=pad)
    f_ = np.isfinite(d_)
    rr_, cc_, d_, k_ = rr_[f_], cc_[f_], d_[f_], k_[f_]
    along = (X[rr_, cc_] - L['x'][i0]) * tx_ + (Y[rr_, cc_] - L['y'][i0]) * ty_
    m_ = (along <= 1.0) & (d_ <= aw[k_] + 2)
    Z[rr_[m_], cc_[m_]] = np.maximum(Z[rr_[m_], cc_[m_]], az[k_[m_]])
YOFF = int(np.ceil(40 - Z.min()))
log('YOFF', YOFF)
log('Z range', Z.min(), Z.max())


def zs(x, y):
    sc = np.ndim(x) == 0 and np.ndim(y) == 0
    x = np.atleast_1d(np.asarray(x, float)); y = np.atleast_1d(np.asarray(y, float))
    r = map_coordinates(Z, [(y - (YMIN + 2)) / 4, (x - (XMIN + 2)) / 4], order=1, mode='nearest')
    return float(r[0]) if sc else r


# ---------- коридоры катаемых линий ----------
pts = np.c_[X.ravel(), Y.ravel()]
corr = np.zeros(Z.size, bool); lineice = np.zeros(Z.size, bool)
for L in V.lines:
    if L['hidden']:
        continue
    ok = L['mode'] != 1
    lx, ly, lw = L['x'][ok], L['y'][ok], L['w'][ok]
    pad = lw.max() + 10
    bb = (pts[:, 0] > lx.min() - pad) & (pts[:, 0] < lx.max() + pad) & (pts[:, 1] > ly.min() - pad) & (pts[:, 1] < ly.max() + pad)
    idx = np.where(bb)[0]
    d, ii = cKDTree(np.c_[lx, ly]).query(pts[idx], distance_upper_bound=pad)
    fin = np.isfinite(d)
    idx, d, ii = idx[fin], d[fin], ii[fin]
    m = d - lw[ii] <= 8
    corr[idx[m]] = True
    for (a, b) in L['ice']:
        mi = m & (ly[ii] >= a) & (ly[ii] <= b) & (d - lw[ii] <= 2)
        lineice[idx[mi]] = True
corr = corr.reshape(Z.shape); lineice = lineice.reshape(Z.shape)
# лобби и финиш — тоже «коридор» (снег)
corr |= (np.abs(X) < 320) & (Y > -770) & (Y < -20)
corr |= (np.abs(X) < 470) & (Y > 12030) & (Y < 12870)

# ---------- level-v4: сглаживание (Daniil 18:24: «неровная, камера трясётся») ----------
# Источник ряби: пол линии берётся из ближайшей точки сплайна (шаг 6 st) → лесенка 2–3 st, на сетке 8 st даёт биения λ≈24 st.
# Плюс мелкий шум 4·noise(48 st) на открытых склонах. Лечим: гаусс σ=12 st по коридорам, σ=8 st по пологому снегу,
# кроме кромок кикеров-гигантов (r 70), пещеры (±90 от оси) и крутых стен (вес → 0 к 46°).
Z_before = Z.copy()
gy0, gx0 = np.gradient(Z, 4.0)
sl0 = np.degrees(np.arctan(np.hypot(gx0, gy0)))
wslope = np.clip((46 - sl0) / 10, 0, 1)
protect = np.zeros(Z.shape, bool)
for j in J:
    L = j['L']
    cand = np.where((L['mode'] == 0) & (L['y'] <= j['y']))[0]
    i0 = int(cand[np.argmax(L['y'][cand])])
    protect |= np.hypot(X - L['x'][i0], Y - L['y'][i0]) < 70
_cv = main['mode'] == 2
if _cv.any():
    _d, _ = cKDTree(np.c_[main['x'][_cv], main['y'][_cv]]).query(np.c_[X.ravel(), Y.ravel()], distance_upper_bound=90)
    protect |= np.isfinite(_d).reshape(Z.shape)
    for _q in (np.where(_cv)[0][0], np.where(_cv)[0][-1]):
        protect |= np.hypot(X - main['x'][_q], Y - main['y'][_q]) < 170
from scipy.ndimage import gaussian_filter as _gf
# нормированная свёртка только по пологим клеткам (<40°): стены не «подтягивают» пол вверх
_m = (sl0 < 40).astype(float)
Zs8 = _gf(Z * _m, 2.0, mode='nearest') / np.maximum(_gf(_m, 2.0, mode='nearest'), 1e-3)
Zs12 = _gf(Z * _m, 3.0, mode='nearest') / np.maximum(_gf(_m, 3.0, mode='nearest'), 1e-3)
_ok8 = _gf(_m, 2.0, mode='nearest') > 0.35; _ok12 = _gf(_m, 3.0, mode='nearest') > 0.35
wc = _gf(corr.astype(float), 2.0)              # мягкий край коридора
w8 = wslope * (~protect) * _ok8
w12 = np.clip(wc * 1.5, 0, 1) * np.clip((44 - sl0) / 8, 0, 1) * (~protect) * _ok12
w12 = _gf(w12, 1.5); w8 = _gf(w8.astype(float), 1.5)
# рябь ≤ 3 st — правку ограничиваем ±4 (крупные формы: щели, гребни, посадки — не трогаем)
Z = Z + np.clip(Zs8 - Z, -4, 4) * w8
Z = Z + np.clip(Zs12 - Z, -4, 4) * w12
log('smooth: max |dZ|', round(float(np.abs(Z - Z_before).max()), 2), 'mean |dZ| corr', round(float(np.abs(Z - Z_before)[corr].mean()), 3))
ice_zone = map_coordinates(V.ice.astype(float), [ci, cj], order=1, mode='nearest') > 0.5
forest = map_coordinates(V.forest.astype(float), [ci, cj], order=1, mode='nearest') > 0.5
gy, gx = np.gradient(Z, 4.0)
slope = np.degrees(np.arctan(np.hypot(gx, gy)))
n1 = noise(Z.shape, 12, 11); n2 = noise(Z.shape, 40, 12)

surf = np.full(Z.shape, MAT['Snow'], np.uint8)
t = (slope - 38) / 9 + 0.35 * n1
rock = t > 0.5
surf[rock] = np.where(n2[rock] > 0.2, MAT['Slate'], MAT['Rock'])
gl = ice_zone & ((slope > 16) | (n1 > 0.4))
surf[gl] = MAT['Glacier']
surf[corr] = MAT['Snow']
surf[lineice] = MAT['Ice']
side = np.where(ice_zone, MAT['Glacier'], MAT['Rock']).astype(np.uint8)

# ---------- пещера ----------
cave = main['mode'] == 2
cx, cy, cz = main['x'][cave], main['y'][cave], main['z'][cave]
tx = np.gradient(cx); ty = np.gradient(cy); tn = np.hypot(tx, ty); tx /= tn; ty /= tn
bb = (pts[:, 0] > cx.min() - 80) & (pts[:, 0] < cx.max() + 80) & (pts[:, 1] > cy.min() - 80) & (pts[:, 1] < cy.max() + 80)
idx = np.where(bb)[0]
d, ii = cKDTree(np.c_[cx, cy]).query(pts[idx], distance_upper_bound=CAVE_HW)
fin = np.isfinite(d); idx, d, ii = idx[fin], d[fin], ii[fin]
along = (pts[idx, 0] - cx[ii]) * tx[ii] + (pts[idx, 1] - cy[ii]) * ty[ii]
keep = ~(((ii == 0) & (along < 0)) | ((ii == len(cx) - 1) & (along > 0)))
idx, d, ii = idx[keep], d[keep], ii[keep]
u = d / CAVE_HW
# level-v4: пол пещеры — интерполяция по проекции на отрезок (ближайшая точка давала лесенку 1–1.5 st через 6 st)
_n = len(cx); _i1 = np.clip(ii + 1, 0, _n - 1); _i0 = np.clip(ii - 1, 0, _n - 1)
def _pr(j):
    bx, by = cx[j] - cx[ii], cy[j] - cy[ii]
    return ((pts[idx, 0] - cx[ii]) * bx + (pts[idx, 1] - cy[ii]) * by) / (bx * bx + by * by + 1e-9)
_tf, _tb = _pr(_i1), _pr(_i0)
czi = np.where(_tf > 0, cz[ii] + np.clip(_tf, 0, 1) * (cz[_i1] - cz[ii]), cz[ii] + np.clip(_tb, 0, 1) * (cz[_i0] - cz[ii]))
floor = czi + 7 * u ** 4
ceil = czi + CAVE_H * np.sqrt(np.clip(1 - u ** 2, 0, 1)) ** 0.8
Zf = Z.ravel()
holes = []
opened = 0
for k, ix in enumerate(idx):
    if ceil[k] < floor[k] + 3:
        continue
    if Zf[ix] <= ceil[k] + 16:   # тонкий свод у портала — открываем в траншею
        if Zf[ix] > floor[k]:
            Zf[ix] = floor[k]; opened += 1
        continue
    holes.append((ix // NC, ix % NC, floor[k], ceil[k], 1 if u[k] < 0.75 else 0, ii[k]))
Z = Zf.reshape(Z.shape)
HOLEFLOOR = {(h[0], h[1]): float(h[2]) for h in holes}   # terrain-c2
nS = len(cx)
roof = np.array([Zf[h[0] * NC + h[1]] - h[3] for h in holes]); hi = np.array([h[5] for h in holes])
body = (hi > 14) & (hi < nS - 15)
log('cave holes', len(holes), 'opened', opened, 'roof min body', round(roof[body].min()), 'roof min portal', round(roof.min()))
for q in range(0, nS, 10):
    mm = hi == q
    if mm.any(): log('  roof @y', int(cy[q]), int(roof[mm].min()))

# ---------- толщина корки ----------
mn = minimum_filter(Z, size=5, mode='nearest')
bottom = np.minimum(Z, mn) - 40
for (rr, cc, fl, ce, _, _) in holes:
    bottom[rr, cc] = min(bottom[rr, cc], fl - 24)
depth = np.clip(np.ceil((Z - bottom) / 4), 10, 255).astype(np.uint8)
top = np.clip(np.round((Z + YOFF) * 8), 0, 65535).astype(np.uint16)
log('world Y range', (Z + YOFF).min(), (Z + YOFF).max(), 'depth max', depth.max())
assert (Z + YOFF).max() * 8 < 65535 and (Z + YOFF).min() > 0

os.makedirs(OUT, exist_ok=True)
cctx = zstandard.ZstdCompressor(level=19)
mods = []
for m0 in range(0, NR, ROWS_PER_MOD):
    m1 = min(NR, m0 + ROWS_PER_MOD)
    raw = top[m0:m1].astype('<u2').tobytes() + (surf[m0:m1] | (side[m0:m1] << 4)).tobytes() + depth[m0:m1].tobytes()
    b64 = base64.b64encode(cctx.compress(raw)).decode()
    name = f'C_hm_{m0 // ROWS_PER_MOD:02d}'
    with open(os.path.join(OUT, name + '.luau'), 'w') as f:
        f.write(f'-- terrain-c: карта высот C «Пик», ряды {m0}..{m1 - 1} (генератор tools/level_v3/export_c.py, не править руками)\n')
        f.write(f'return {{ r0 = {m0}, nr = {m1 - m0}, nc = {NC}, rawLen = {len(raw)}, d = "{b64}" }}\n')
    mods.append((name, len(b64)))
log('modules', len(mods), 'max b64', max(m[1] for m in mods))
hb = bytearray()
for (rr, cc, fl, ce, ic, _) in holes:
    hb += np.array([rr, cc, round((fl + YOFF) * 8), round((ce + YOFF) * 8), ic], '<u2').tobytes()
with open(os.path.join(OUT, 'C_cave.luau'), 'w') as f:
    f.write('-- terrain-c: вычитание ледяной пещеры (r, c, низ*8, верх*8, лёд) u16 ×5, zstd+base64\n')
    f.write(f'return {{ n = {len(holes)}, rawLen = {len(hb)}, d = "{base64.b64encode(cctx.compress(bytes(hb))).decode()}" }}\n')
np.save(os.path.join(V4, 'C_Z4_v4.npy'), Z.astype(np.float32))
json.dump(dict(YOFF=YOFF, Z0=Z0, XMIN=XMIN, YMIN=YMIN, NC=NC, NR=NR), open(os.path.join(V4, 'C_meta_v4.json'), 'w'))

# =================== LAYOUT (Parts поверх Terrain) ===================
from scipy.ndimage import distance_transform_edt
LN = {L['name']: L for L in V.lines}
G = tgen.G_AIR


def W(x, y, z):
    return [round(float(x), 2), round(float(z) + YOFF, 2), round(float(Z0 - y), 2)]


def D(dx, dy):
    n = np.hypot(dx, dy) + 1e-9
    return [round(float(dx / n), 4), round(float(-dy / n), 4)]   # мировой (X, Z)


def at(L, y):
    i = int(np.argmin(np.abs(L['y'] - y) + 1e6 * (L['mode'] == 1)))
    a, b = max(i - 3, 0), min(i + 3, len(L['x']) - 1)
    return i, L['x'][i], L['y'][i], L['x'][b] - L['x'][a], L['y'][b] - L['y'][a]


def ground_profile(x, y, dx, dy, dist=900, step=2.0):
    n = np.hypot(dx, dy); dx, dy = dx / n, dy / n
    ss = np.arange(0, dist, step)
    return ss, zs(x + dx * ss, y + dy * ss)


def approach_slope(x, y, dx, dy):
    n = np.hypot(dx, dy); dx, dy = dx / n, dy / n
    a = zs(x - dx * 40, y - dy * 40); b = zs(x, y)
    return float(np.degrees(np.arctan2(a - b, 40)))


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
    k = hit[0]
    j = np.searchsorted(ss, sa[k])
    gs = np.degrees(np.arctan2(gz[max(j - 5, 0)] - gz[min(j + 5, len(gz) - 1)], 20))
    va = np.degrees(np.arctan2(-(vz - G * t[k]), vx))
    return dict(t=float(t[k]), rel=float(va - gs), sl=sl, land=float(sa[k]), hmax=float((za[:k] - g[:k]).max()))


KICK = dict(S=dict(rho=18, h=4, w=24), M=dict(rho=24, h=8, w=32), L=dict(rho=26, h=10, w=40), XL=dict(rho=26, h=12, w=56))   # terrain-c2: выше по отзыву Daniil
lay = dict(meta=dict(YOFF=YOFF, Z0=Z0, G_AIR=G), kickers=[], rails=[], dropins=[], nodes=[], trees=[], rocks=[], lights=[], fences=[], pickups=[], signs=[])
report = []

# ---- гигантские прыжки
for j in J:
    L = j['L']; kw = j.get('kw', {}); h = kw.get('lip_h', 1.5)
    s, zz, zt = V.line_profile(L)
    cand = np.where((L['mode'] == 0) & (L['y'] <= j['y']))[0]
    i0 = int(cand[np.argmax(L['y'][cand])]); ia = max(i0 - 12, 0)
    sl = float(np.degrees(np.arctan2(zz[ia] - zz[i0], s[i0] - s[ia] + 1e-6)))
    dx, dy = L['x'][min(i0 + 2, len(s) - 1)] - L['x'][max(i0 - 2, 0)], L['y'][min(i0 + 2, len(s) - 1)] - L['y'][max(i0 - 2, 0)]
    r = V.jump(L, j['y'], j['lip'], lip_h=h)
    size = 'XL' if j['id'].startswith('J') else 'L'
    w = 56 if size == 'XL' else 40
    w = min(w, float(L['w'][i0]) * 2 - 4)
    # траектория в мир: s → (x,y) по линии
    tr = []
    for q in np.linspace(0.12, 0.88, 8):
        k = int(q * (len(r['s']) - 1))
        sx = np.interp(r['s'][k], s, L['x']); sy = np.interp(r['s'][k], s, L['y'])
        tr.append(W(sx, sy, r['z'][k] + 4))
    lay['kickers'].append(dict(id=j['id'], name=j['name'], size=size, pos=W(L['x'][i0], L['y'][i0], zz[i0]), dir=D(dx, dy),
                               sl=round(sl, 2), rho=j['lip'], h=h, w=round(w, 1), giant=True, t=round(float(r['t']), 2),
                               land=round(float(r['rel']), 1), terr=round(float(zs(L['x'][i0 - 2], L['y'][i0 - 2]) - zz[i0 - 2]), 1)))
    lay['pickups'] += tr
    report.append(f"{j['id']} {j['name']}: {size} h{h} lip{j['lip']}° склон {sl:.0f}° → полёт {r['t']:.2f} с, {r['dist']:.0f} st, h {r['hmax']:.0f}, посадка {r['rel']:+.0f}° (terrain−line за 12 st до кромки {float(zs(L['x'][i0 - 2], L['y'][i0 - 2]) - zz[i0 - 2]):+.1f})")

# ---- кит: (линия, y, вид, размер/длина, смещение поперёк)
KIT = [('Главная', 470, 'S', None, -50), ('Главная', 470, 'S', None, 0), ('Главная', 470, 'S', None, 50),
       ('Главная', 820, 'M', None, 0), ('Главная', 1080, 'Box', 60, -40), ('Главная', 1080, 'Rail', 70, 40),
       ('Главная', 1330, 'M', None, 30),
       ('Левый склон + лесная тропа', 650, 'S', None, 0), ('Левый склон + лесная тропа', 1150, 'M', None, 0),
       ('Правый склон', 650, 'S', None, 0), ('Правый склон', 1150, 'Rail', 70, 0),
       ('Главная', 2300, 'S', None, -25), ('Главная', 2500, 'S', None, 25), ('Главная', 2800, 'Rail', 90, 0), ('Главная', 3150, 'M', None, 0),
       ('Левый склон + лесная тропа', 4100, 'Box', 60, 0), ('Левый склон + лесная тропа', 4500, 'Rail', 80, 0),
       ('Главная', 5620, 'S', None, -45), ('Главная', 5620, 'S', None, 0), ('Главная', 5620, 'S', None, 45),
       ('Морена', 6500, 'S', None, 0), ('Морена', 7000, 'Box', 60, 0),
       ('Подушки → кромка → ледник', 6610, 'M', None, 0),
       ('Главная', 8800, 'S', None, 0), ('Главная', 9650, 'S', None, 0), ('Левый кулуар', 9000, 'Rail', 90, 0),
       ('Главная', 10480, 'Box', 60, -70), ('Главная', 10470, 'Rail', 80, 0), ('Главная', 10480, 'Box', 60, 70)]
for (ln, y, kind, ln2, off) in KIT:
    L = LN[ln]
    i, x, yy, dx, dy = at(L, y)
    n = np.hypot(dx, dy); nx, ny = -dy / n, dx / n
    x2, y2 = x + nx * off, yy + ny * off
    z0 = float(zs(x2, y2))
    if kind in KICK:
        k = KICK[kind]
        rr = [sim(x2, y2, dx, dy, z0, k['h'], k['rho'], v) for v in (130.0, 175.0, 200.0)]   # terrain-c2: езда 150–200
        ok = all(abs(q['rel']) <= 30 for q in rr)   # CLEAN ≤ 30°
        if not ok and kind == 'M':   # terrain-c2: не влезает M — ставим S
            kind = 'S'; k = KICK[kind]
            rr = [sim(x2, y2, dx, dy, z0, k['h'], k['rho'], v) for v in (130.0, 175.0, 200.0)]
            ok = all(abs(q['rel']) <= 30 for q in rr)
        report.append(f"kit {kind} {ln[:14]} y{y} off{off}: склон {rr[1]['sl']:.0f}°, полёт {rr[0]['t']:.1f}/{rr[1]['t']:.1f}/{rr[2]['t']:.1f} с, посадка {rr[0]['rel']:+.0f}/{rr[1]['rel']:+.0f}/{rr[2]['rel']:+.0f}° {'OK' if ok else 'ПЛОХО'}")
        if not ok:
            continue
        lay['kickers'].append(dict(id=f'{kind}_{ln[:6]}_{y}', size=kind, pos=W(x2, y2, z0), dir=D(dx, dy), sl=round(rr[1]['sl'], 2),
                                   rho=k['rho'], h=k['h'], w=k['w'], giant=False, t=round(rr[1]['t'], 2), land=round(rr[1]['rel'], 1)))
    else:
        m = np.hypot(dx, dy); ux, uy = dx / m, dy / m
        xb, yb = x2 + ux * ln2, y2 + uy * ln2
        za, zb = float(zs(x2, y2)), float(zs(xb, yb))
        ss = np.linspace(0, 1, 30)
        gmid = zs(x2 + (xb - x2) * ss, y2 + (yb - y2) * ss) - (za + (zb - za) * ss)
        hg = 3.0 if kind == 'Rail' else 2.0
        hg = max(hg, float(gmid.max()) + 2.0)
        lay['rails'].append(dict(kind=kind, a=W(x2, y2, za + hg), b=W(xb, yb, zb + hg), ga=W(x2, y2, za), gb=W(xb, yb, zb), h=round(hg, 1), entry=True))
        report.append(f"kit {kind} {ln[:14]} y{y}: длина {ln2}, высота {hg:.1f}")
# перила над трещиной 2 (рискованная линия)
L = LN['Подушки → кромка → ледник']
ia_, xa_, ya_, _, _ = at(L, 7090); ib_, xb_, yb_, _, _ = at(L, 7215)
za, zb = float(zs(xa_, ya_)), float(zs(xb_, yb_))
top_ = max(za, zb + 6) + 3
lay['rails'].append(dict(kind='Rail', a=W(xa_, ya_, top_), b=W(xb_, yb_, top_ - 5), ga=W(xa_, ya_, za), gb=W(xb_, yb_, zb), h=3, entry=True, gap=True))
report.append(f"перила над трещиной: {np.hypot(xb_ - xa_, yb_ - ya_):.0f} st, перепад краёв {za - zb:+.0f}")

# ---- DropIn веером
for ln, tag, d in (('Карниз', 'Cornice', 'red'), ('Левый склон + лесная тропа', 'Left', 'blue'), ('Главная', 'Center', 'green'),
                   ('Правый склон', 'Right', 'blue'), ('Подушки → кромка → ледник', 'Pillows', 'red')):
    L = LN[ln]; i, x, yy, dx, dy = at(L, 14)
    lay['dropins'].append(dict(line=tag, diff=d, pos=W(x, yy, zs(x, yy)), dir=D(dx, dy)))

# ---- TrackNode по главной (шаг 50)
s, zz, zt = V.line_profile(main)
for q in np.arange(0, s[-1], 50.0):
    i = int(np.searchsorted(s, q)); i = min(i, len(s) - 1)
    if main['y'][i] > 12100: break
    zf = float(main['z'][i]) if main['mode'][i] == 2 else float(zs(main['x'][i], main['y'][i]))   # terrain-c2: в пещере — пол, а не свод
    hk = (int((main['y'][i] - YMIN) // 4), int((main['x'][i] - XMIN) // 4))
    if hk in HOLEFLOOR:   # портал пещеры: колонка с полостью — тоже пол
        zf = HOLEFLOOR[hk]
    elif (main['mode'][max(i - 12, 0):i + 13] == 2).any():   # у портала: не выше пола линии
        zf = min(zf, float(main['z'][i]))
    lay['nodes'].append(W(main['x'][i], main['y'][i], zf + 3))
i, x, yy, dx, dy = at(main, 12060)
lay['finish'] = dict(pos=W(x, yy, zs(x, yy)), dir=D(dx, dy), width=900)
lay['lobby'] = dict(pos=W(0, -160, zs(0, -160)), edgeZ=Z0 - 0)
# ---- свет пещеры
cs_ = np.cumsum(np.r_[0, np.hypot(np.diff(cx), np.diff(cy))])
for q in np.arange(20, cs_[-1] - 10, 55.0):
    i = int(np.searchsorted(cs_, q))
    lay['lights'].append(W(cx[i], cy[i], cz[i] + CAVE_H * 0.62))
lay['cave'] = dict(a=W(cx[0], cy[0], cz[0]), b=W(cx[-1], cy[-1], cz[-1]))
# ---- забор серпантина (внешняя сторона)
for q in np.arange(11150, 11460, 14.0):
    i, x, yy, dx, dy = at(main, q)
    n = np.hypot(dx, dy); nx, ny = -dy / n, dx / n
    wv = float(main['w'][i]) + 4
    zl, zr = float(zs(x + nx * (wv + 20), yy + ny * (wv + 20))), float(zs(x - nx * (wv + 20), yy - ny * (wv + 20)))
    sgn = 1 if zl < zr else -1
    lay['fences'].append(dict(pos=W(x + sgn * nx * wv, yy + sgn * ny * wv, zs(x + sgn * nx * wv, yy + sgn * ny * wv)), dir=D(dx, dy)))
# ---- ёлки и камни
far = distance_transform_edt(~corr) * 4
airm = np.zeros(Z.shape, bool)
for L in V.lines:
    m = L['mode'] == 1
    if m.any():
        rr_ = ((L['y'][m] - (YMIN + 2)) / 4).astype(int); cc_ = ((L['x'][m] - (XMIN + 2)) / 4).astype(int)
        ok = (rr_ >= 0) & (rr_ < NR) & (cc_ >= 0) & (cc_ < NC)
        airm[rr_[ok], cc_[ok]] = True
airfar = distance_transform_edt(~airm) * 4
mi = main
pipe_m = np.zeros(Z.shape, bool)
pm = (mi['y'] > 3550) & (mi['y'] < 5350)
d_, _ = cKDTree(np.c_[mi['x'][pm], mi['y'][pm]]).query(np.c_[X.ravel(), Y.ravel()], distance_upper_bound=200)
pipe_m = (np.isfinite(d_) & (d_ < 175)).reshape(Z.shape)
cl = noise(Z.shape, 30, 21)
cand = np.zeros(Z.shape)
cand[forest] = 0.55 + 0.25 * cl[forest]
band = lambda y0, y1, xa, xb, p: ((Y > y0) & (Y < y1) & (np.abs(X) > xa) & (np.abs(X) < xb)) * p
cand = np.maximum(cand, band(2700, 3400, 250, 1400, 0.25) + 0 * cl)
cand = np.maximum(cand, band(8500, 10300, 150, 1200, 0.07))
cand = np.maximum(cand, band(10400, 11000, 350, 1300, 0.12))
cand = np.maximum(cand, band(12100, 12900, 380, 1100, 0.18))
cand = np.maximum(cand, band(-770, -60, 340, 800, 0.15))
cand = np.maximum(cand, band(5900, 8300, 700, 1300, 0.05))
ok = (far > 18) & (airfar > 40) & (slope < 36) & ~pipe_m & ~ice_zone & (np.abs(X) < 1700)
step = 9   # 36 studs
for r0 in range(0, NR, step):
    for c0 in range(0, NC, step):
        rr_ = r0 + rng.integers(0, step); cc_ = c0 + rng.integers(0, step)
        if rr_ >= NR or cc_ >= NC or not ok[rr_, cc_]: continue
        if rng.random() > cand[rr_, cc_] * (0.6 + 0.4 * (cl[rr_, cc_] > 0)): continue
        y_ = ys[rr_]
        var = int(rng.integers(1, 4))
        snowy = (y_ < 3500) or (y_ > 5900 and y_ < 10400) or rng.random() < 0.3
        lay['trees'].append([*W(xs[cc_], y_, Z[rr_, cc_]), round(float(rng.uniform(0.8, 1.35)), 2), var, 1 if snowy else 0, round(float(rng.uniform(0, 6.28)), 2)])
rk = (far > 24) & (airfar > 40) & (slope > 26) & (slope < 46) & (np.abs(X) < 1600) & ~pipe_m
for r0 in range(0, NR, 12):
    for c0 in range(0, NC, 12):
        rr_ = r0 + rng.integers(0, 12); cc_ = c0 + rng.integers(0, 12)
        if rr_ >= NR or cc_ >= NC or not rk[rr_, cc_]: continue
        if rng.random() > 0.10: continue
        lay['rocks'].append([*W(xs[cc_], ys[rr_], Z[rr_, cc_]), round(float(rng.uniform(0.8, 2.2)), 2), int(rng.integers(0, 3)), round(float(rng.uniform(0, 6.28)), 2)])
report.append(f"ёлки {len(lay['trees'])}, камни {len(lay['rocks'])}, TrackNode {len(lay['nodes'])}, кикеров {len(lay['kickers'])}, рейлов/боксов {len(lay['rails'])}")


def lua(v, ind=''):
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


with open(os.path.join(OUT, 'C_layout.luau'), 'w', encoding='utf-8') as f:
    f.write('-- terrain-c: раскладка Parts поверх Terrain (генератор tools/level_v3/export_c.py, не править руками)\n')
    f.write('return ' + lua(lay) + '\n')
open(os.path.join(V4, 'C_report_v4.txt'), 'w', encoding='utf-8').write('\n'.join(report) + '\n')
log('\n'.join(report))
log('ok')
