"""builder-V2 (13.11): экспорт V2 «Веер-коса» в данные Terrain для Studio.
Берёт схему tools/level_bike_v1/v2.py (геометрия линий и рельеф), поднимает до сетки 4 studs
и добавляет фичи рельефа: бермы на поворотах, низкие бортики-сайдхиты, рельефные дропы,
дёрт-джампы (Terrain), гигантские кикеры перед рекой, расщелина реки, ровный купол лобби.
Выход: tools/terrain_data/V2_hm_XX.luau (zstd+base64, формат как C_hm), V2_layout.luau (блокаут-точки).
Запуск: python v2_export.py <путь к tools/level_bike_v1> <папка вывода>  (нужны numpy, scipy, zstandard).
Мир: X = x, Z = y − 2900 (вниз по склону = +Z), Y = z + 300."""
import sys, os, base64, json
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter, gaussian_filter1d, maximum_filter
from scipy.spatial import cKDTree
import zstandard

SRC, OUT = sys.argv[1], sys.argv[2]
sys.path.insert(0, SRC)
import v2  # noqa
from common import smoothstep, noise  # noqa

ZOFF, YOFF = -2900.0, 300.0
M = v2.build()
CELL = 4.0
xs = np.arange(-2600, 2600, CELL) + 2.0           # центры колонок
ys = np.arange(-600, 6400, CELL) + 2.0
NC, NR = len(xs), len(ys)
X, Y = np.meshgrid(xs, ys)
Z = map_coordinates(M.Z, [(Y - M.ys[0]) / M.cell, (X - M.xs[0]) / M.cell], order=3, mode='nearest')
CAN = smoothstep((Y - 3150) / 300)
# рваная граница лес/каньон
CAN = np.clip(CAN + noise(CAN.shape, 30, 5, 0.18) * (CAN * (1 - CAN) * 4), 0, 1)
dz = np.zeros_like(Z)
trail = np.zeros_like(Z)        # 0..1 — полотно трассы
lipm = np.zeros_like(Z)         # бортики/бермы (для материала)
pts = np.c_[X.ravel(), Y.ravel()]

events = []   # для отчёта и layout


def line_geom(L):
    x, y = L['x'], L['y']
    s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
    tx, ty = np.gradient(x), np.gradient(y)
    n = np.hypot(tx, ty) + 1e-9
    tx, ty = tx / n, ty / n
    # кривизна (знак: + поворот влево)
    ddx, ddy = np.gradient(tx) / 5.0, np.gradient(ty) / 5.0
    k = gaussian_filter1d(tx * ddy - ty * ddx, 6)
    return s, tx, ty, k


def ev_kicker(u, h, ln):
    """рельефный кикер: вогнутая дуга до кромки u=0, за кромкой обрыв."""
    a = np.clip((u + ln) / ln, 0, 1)
    return np.where((u > -ln) & (u <= 0), h * a ** 2, 0.0)


def ev_drop(u, h, ln=110):
    """рельефный дроп: полка поднимается к кромке u=0, за кромкой — вниз на h."""
    return np.where((u > -ln) & (u <= 0), h * smoothstep((u + ln) / (ln * 0.55)), 0.0)


LINES = M.lines
HALF = {True: 30.0, False: 18.0}
# стороны соседей (для бортиков — не закрывать развилки)
all_tr = cKDTree(np.vstack([np.c_[L['x'], L['y']] for L in LINES]))
owner = np.concatenate([np.full(len(L['x']), i) for i, L in enumerate(LINES)])

for li, L in enumerate(LINES):
    s, tx, ty, kap = line_geom(L)
    half = HALF[L['main']]
    tree = cKDTree(np.c_[L['x'], L['y']])
    d, idx = tree.query(pts, distance_upper_bound=half + 70)
    ok = np.isfinite(d)
    ii = np.where(ok, idx, 0)
    vx = pts[:, 0] - L['x'][ii]; vy = pts[:, 1] - L['y'][ii]
    lat = vx * (-ty[ii]) + vy * tx[ii]           # + слева
    along = s[ii]
    kk = kap[ii]
    # близость другой линии (развилка) — гасит бортики
    dd2, j2 = all_tr.query(np.c_[L['x'], L['y']], k=40, distance_upper_bound=170)
    near = np.zeros(len(L['x']))
    for c in range(dd2.shape[1]):
        m = np.isfinite(dd2[:, c])
        jj = np.where(m, j2[:, c], 0)
        near = np.maximum(near, m & (owner[jj] != li))
    near = gaussian_filter1d(near.astype(float), 8)
    open_ = 1 - np.clip(near[ii] * 2, 0, 1)
    canl = map_coordinates(CAN, [(L['y'] - ys[0]) / CELL, (L['x'] - xs[0]) / CELL], order=1)
    inriver = (np.abs(L['y'] - 5850) < 140)
    # 1) бермы: внешний край поворота поднят
    bank = np.clip(np.abs(kk) * 2600, 0, 14) * (1 - inriver[ii])
    outer = -np.sign(kk) * lat
    bm = bank * smoothstep((outer - half * 0.25) / (half * 0.9)) * (1 - smoothstep((np.abs(lat) - half - 14) / 22))
    # 2) бортики-сайдхиты: 7 st по обе стороны полотна (любая стенка — трамплин)
    lip = 7.0 * np.exp(-((np.abs(lat) - (half + 7)) / 7.0) ** 2) * open_ * (1 - inriver[ii]) * (along > 150)
    w_tr = 1 - smoothstep((np.abs(lat) - half) / 6)
    # 3) события вдоль линии (на всю ширину полотна)
    ev = np.zeros(len(L['x']))
    L_len = s[-1]
    name = L['name']
    def add(kind, frac, **kw):
        k0 = int(np.clip(frac, 0, 1) * (len(s) - 1))
        events.append(dict(line=li, kind=kind, s=float(s[k0]), x=float(L['x'][k0]), y=float(L['y'][k0]),
                           tx=float(tx[k0]), ty=float(ty[k0]), **kw))
        return s[k0]
    prof = np.zeros(len(L['x']))
    def apply(fn, s0, *a):
        nonlocal_prof = fn(s - s0, *a)
        np.maximum(prof, nonlocal_prof, out=prof)
    if li == 3:      # синяя «Дёрт-джамп линия»: ряд рельефных дёрт-джампов (как в схеме)
        for fr in np.arange(0.08, 0.85, 0.045):
            apply(ev_kicker, add('dirtjump', fr, h=9), 9.0, 24.0)
    if li == 0:      # красная «Корни»: рок-гарден — дропы каждые ~5 с (схема + добавка в каньоне)
        for fr in list(np.arange(0.08, 0.9, 0.065)):
            apply(ev_drop, add('drop', fr, h=12), 12.0)
    if li == 1:      # синяя «North-shore»: дропы в конце настилов + каньон
        for fr in (0.22, 0.42, 0.6, 0.75, 0.82, 0.88):
            apply(ev_drop, add('drop', fr, h=10), 10.0)
    if li == 2:      # главная: рельефные дропы в каньоне (ступени песчаника)
        for fr in (0.62, 0.7, 0.84, 0.89):
            apply(ev_drop, add('drop', fr, h=9), 9.0)
    if li == 4:      # слоупстайл: дропы-ступени в каньоне между RampL
        for fr in (0.84, 0.9):
            apply(ev_drop, add('drop', fr, h=12), 12.0)
    # гигантские рельефные кикеры перед рекой (red_l, main, red_r)
    if li in (0, 2, 4):
        k_end = np.argmin(np.abs(L['y'] - 5745))
        s0 = s[k_end]
        apply(ev_kicker, s0, 32.0, 70.0)
        events.append(dict(line=li, kind='giant', s=float(s0), x=float(L['x'][k_end]), y=float(L['y'][k_end]),
                           tx=float(tx[k_end]), ty=float(ty[k_end]), h=32))
    pe_ = prof[ii] * w_tr
    add_dz = (bm + lip) * (1 - w_tr * 0.0) + pe_
    add_dz = np.where(ok, add_dz, 0)
    dz_flat = dz.ravel()
    dz_flat[:] = np.maximum(dz_flat, add_dz)       # без сложения слоёв двух линий
    tm = np.where(ok, w_tr, 0)
    trail.ravel()[:] = np.maximum(trail.ravel(), tm)
    lipm.ravel()[:] = np.maximum(lipm.ravel(), np.where(ok, (bm + lip) / 7.0, 0))
    L['s'] = s; L['tx'] = tx; L['ty'] = ty

Z = Z + dz
# расщелина реки поверх всего (трассы её не засыпают): гэп обязателен
ARENA = 2200 - (6050 + 300 - 260) * np.tan(np.radians(21)) - 40
bed = ARENA - 70
rv = smoothstep(1 - np.abs(Y - 5852) / 62)
Z = np.minimum(Z, Z * (1 - rv) + bed * rv) if True else Z
WATER_Z = ARENA - 34
# арена-финиш: ровная чаша, трассы её не прорезают
wA = smoothstep((Y - 5918) / 26)
Z = Z * (1 - wA) + (ARENA + 0.00006 * X ** 2) * wA
trail = trail * (1 - wA)
# купол лобби: ровная эллиптическая площадка (только рельеф)
LOB = (0.0, -330.0)
el = np.hypot((X - LOB[0]) / 330, (Y - LOB[1]) / 210)
zl = float(map_coordinates(Z, [[(LOB[1] - ys[0]) / CELL], [(LOB[0] - xs[0]) / CELL]], order=1)[0])
zl = round(zl / 4) * 4
w = 1 - smoothstep((el - 1.0) / 0.35)
Z = np.where(el < 1.35, Z * (1 - w) + zl * w, Z)
# DropIn: дуга 180° — кромка купола (передний край, y > LOB.y)
# материалы
gy, gx = np.gradient(Z, CELL)
slope = np.degrees(np.arctan(np.hypot(gx, gy)))
n1 = noise(Z.shape, 22, 21, 1.0); n2 = noise(Z.shape, 6, 22, 1.0)
GRASS, GROUND, MUD, ROCK, SLATE, SAND, SANDST, BED = 1, 2, 3, 4, 5, 6, 7, 8
forest = CAN < 0.5
surf = np.full(Z.shape, GRASS, np.uint8)
surf[forest & (n1 > 0.9)] = GROUND
surf[forest & (n1 > 0.6) & (n1 <= 0.9) & (n2 < 0)] = MUD
surf[forest & (slope > 40) & (n2 > 0.3)] = GROUND
surf[forest & (slope > 46) & (n2 > -0.4)] = ROCK
surf[forest & (slope > 55)] = ROCK
surf[forest & (n1 < -1.6) & (slope > 20)] = SLATE
surf[forest & (trail > 0.55)] = GROUND
surf[forest & (trail > 0.25) & (trail <= 0.55)] = MUD
surf[forest & (lipm > 0.8) & (trail > 0.02) & (trail <= 0.25)] = MUD
can = ~forest
surf[can] = SAND
surf[can & (slope > 24)] = SANDST
surf[can & (slope > 18) & (n2 > 0.6)] = SANDST
surf[can & (n1 > 1.2) & (slope > 12)] = SANDST
surf[can & (trail > 0.5)] = SAND
surf[can & (lipm > 0.5) & (trail <= 0.5)] = SANDST
# край веера — хребты: серый камень в лесу, песчаник в каньоне (уже по уклону)
river = rv > 0.05
surf[river & (Z < WATER_Z + 6)] = BED
side = np.where(forest, ROCK, SANDST).astype(np.uint8)
# толщина корки: перекрыть перепад до соседей
lo = -maximum_filter(-Z, size=3)
depth = np.clip(np.ceil((Z - lo + 16) / 4), 4, 255).astype(np.uint8)
top = np.clip(np.round((Z + YOFF) * 8), 0, 65535).astype(np.uint16)
mat = (surf | (side << 4)).astype(np.uint8)
os.makedirs(OUT, exist_ok=True)
RPM = 128
cctx = zstandard.ZstdCompressor(level=19)
nmod = 0
for k, r0 in enumerate(range(0, NR, RPM)):
    r1 = min(NR, r0 + RPM)
    raw = top[r0:r1].tobytes() + mat[r0:r1].tobytes() + depth[r0:r1].tobytes()
    b64 = base64.b64encode(cctx.compress(raw)).decode()
    with open(f'{OUT}/V2_hm_{k:02d}.luau', 'w') as f:
        f.write(f'-- builder-V2: карта высот V2 «Веер-коса», ряды {r0}..{r1-1} (генератор tools/builder/v2_export.py, не править руками)\n')
        f.write(f'return {{ r0 = {r0}, nr = {r1-r0}, nc = {NC}, rawLen = {len(raw)}, d = "{b64}" }}\n')
    nmod += 1


# ---------- layout: блокаут-точки (рампы — модели Blender ещё не утверждены) ----------
def zat(x, y):
    return float(map_coordinates(Z, [[(y - ys[0]) / CELL], [(x - xs[0]) / CELL]], order=1)[0]) + YOFF


def at(L, frac):
    k = int(np.clip(frac, 0, 1) * (len(L['x']) - 1))
    return k


blk = []
def put(tag, size, L, frac, label='', off=0.0):
    k = at(L, frac)
    x, y = L['x'][k] + off * (-L['ty'][k]), L['y'][k] + off * L['tx'][k]
    blk.append(dict(tag=tag, size=size, x=round(float(x), 1), z=round(float(y + ZOFF), 1), y=round(zat(x, y), 1),
                    dx=round(float(L['tx'][k]), 4), dz=round(float(L['ty'][k]), 4), line=L['name'].split(' — ')[0], label=label))


red_l, bl, main, br, red_r = LINES
for fr in np.arange(0.06, 0.9, 0.075):
    if fr < 0.88:
        put('Ramp', 'M' if int(fr / 0.075) % 2 else 'S', main, fr, 'кикер главной')
for fr in np.arange(0.1, 0.8, 0.12):
    put('Ramp', 'L', red_r, fr, 'RampL слоупстайл')
put('Rail', 'M', red_l, 0.25, 'бревно/перила'); put('Rail', 'M', main, 0.58, 'перила'); put('Rail', 'M', br, 0.62, 'перила')
put('Step', 'M', main, 0.78, 'step-up'); put('Step', 'M', bl, 0.75, 'step-down')
# развилки → Quarter (хип между соседними линиями)
for m in M.marks:
    if m['kind'] == 'quarter':
        x, y = m['x'], m['y']
        blk.append(dict(tag='Quarter', size='M', x=round(x, 1), z=round(y + ZOFF, 1), y=round(zat(x, y), 1), dx=0.0, dz=1.0, line='развилка', label='хип-квотер на развилке'))
# north-shore настилы (дерево) — блокаут Step c Kind=NorthShore
shore = []
for a, b in ((0.1, 0.22), (0.3, 0.42), (0.5, 0.6)):
    ka, kb = at(bl, a), at(bl, b)
    seg = []
    for k in range(ka, kb, 8):
        k2 = min(k + 8, kb)
        x0, y0, x1, y1 = bl['x'][k], bl['y'][k], bl['x'][k2], bl['y'][k2]
        seg.append([round(float(x0), 1), round(zat(x0, y0), 1), round(float(y0 + ZOFF), 1),
                    round(float(x1), 1), round(zat(x1, y1), 1), round(float(y1 + ZOFF), 1)])
    shore.append(seg)
lay = dict(nc=NC, nr=NR, xmin=-2600, ymin=-600, zoff=ZOFF, yoff=YOFF, water=WATER_Z + YOFF, river_z=5852 + ZOFF,
           river_half=62, lobby=[LOB[0], zl + YOFF, LOB[1] + ZOFF], blockout=blk, shore=shore,
           lines=[dict(name=L['name'], pts=[[round(float(L['x'][k]), 1), round(float(Z[min(NR-1, int((L['y'][k]-ys[0])//CELL)), min(NC-1, int((L['x'][k]-xs[0])//CELL))] + YOFF), 1), round(float(L['y'][k] + ZOFF), 1)] for k in range(0, len(L['x']), 10)]) for L in LINES])
js = json.dumps(lay, ensure_ascii=False)
with open(f'{OUT}/V2_layout.luau', 'w') as f:
    f.write('-- builder-V2: точки блокаута/линий V2 (генератор tools/builder/v2_export.py)\n')
    f.write('return game:GetService("HttpService"):JSONDecode([==[' + js + ']==])\n')
print('modules', nmod, 'NC', NC, 'NR', NR, 'Zrange', Z.min() + YOFF, Z.max() + YOFF, 'lobby', zl + YOFF, 'water', WATER_Z + YOFF)
print('blockout', {t: sum(1 for b in blk if b['tag'] == t) for t in ('Ramp', 'Quarter', 'Rail', 'Step')}, 'shore segs', sum(len(s) for s in shore))
print('events', {k: sum(1 for e in events if e['kind'] == k) for k in set(e['kind'] for e in events)})
np.save(f'{OUT}/../v2_Z.npy', Z)
