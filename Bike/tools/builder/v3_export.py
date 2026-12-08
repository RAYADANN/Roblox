"""builder-V3 (13.11): экспорт V3 «Месы» в данные Terrain для Studio (способ один к одному как v2_export.py).
Берёт схему tools/level_bike_v1/v3.py (рельеф, плато-острова, гребни, линии), поднимает до сетки 4 studs
и добавляет фичи рельефа: бермы на поворотах главной, низкие бортики-сайдхиты (главная и «Лес → стенки»),
дёрт-джампы в лесу (Terrain), кикеры перед рекой на синих линиях, расщелина реки, ровная площадка лобби.
Выход: tools/terrain_data/V3_hm_XX.luau (zstd+base64, формат как V2_hm), V3_layout.luau (блокаут-точки).
Запуск: python v3_export.py <путь к tools/level_bike_v1> <папка вывода>  (нужны numpy, scipy, zstandard).
Мир: X = x + 10000 (V3 стоит справа от V2, X ∈ [7800, 12200]), Z = y − 2900 (вниз по склону = +Z), Y = z + 300."""
import sys, os, base64, json
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter, gaussian_filter1d, maximum_filter
from scipy.spatial import cKDTree
import zstandard

SRC, OUT = sys.argv[1], sys.argv[2]
sys.path.insert(0, SRC)
import v3  # noqa
from common import smoothstep, noise  # noqa

XOFF, ZOFF, YOFF = 10000.0, -2900.0, 300.0
M = v3.build()
CELL = 4.0
X0, X1, Y0, Y1 = -2200, 2200, -600, 6500
xs = np.arange(X0, X1, CELL) + 2.0
ys = np.arange(Y0, Y1, CELL) + 2.0
NC, NR = len(xs), len(ys)
X, Y = np.meshgrid(xs, ys)


def up(A, order=1):
    return map_coordinates(A, [(Y - M.ys[0]) / M.cell, (X - M.xs[0]) / M.cell], order=order, mode='nearest')


# order=1 + лёгкое сглаживание: стенки плато крутые, кубика даёт «звон» у кромок
Z = gaussian_filter(up(M.Z), 1.2)
CAN = up(M.canyon)
ROCKM = up(M.rock)
YR = 1250.0
dz = np.zeros_like(Z)
trail = np.zeros_like(Z)
lipm = np.zeros_like(Z)
pts = np.c_[X.ravel(), Y.ravel()]
events = []


def line_geom(L):
    x, y = L['x'], L['y']
    s = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
    tx, ty = np.gradient(x), np.gradient(y)
    n = np.hypot(tx, ty) + 1e-9
    tx, ty = tx / n, ty / n
    ddx, ddy = np.gradient(tx) / 5.0, np.gradient(ty) / 5.0
    k = gaussian_filter1d(tx * ddy - ty * ddx, 6)
    return s, tx, ty, k


def ev_kicker(u, h, ln):
    a = np.clip((u + ln) / ln, 0, 1)
    return np.where((u > -ln) & (u <= 0), h * a ** 2, 0.0)


redM, main, blueR, blueL = M.lines   # порядок в v3.py
LINES = M.lines
for L in LINES:
    s, tx, ty, k = line_geom(L)
    L['s'], L['tx'], L['ty'], L['k'] = s, tx, ty, k

all_tr = cKDTree(np.vstack([np.c_[L['x'], L['y']] for L in LINES]))
owner = np.concatenate([np.full(len(L['x']), i) for i, L in enumerate(LINES)])
RIVER_Y = 5900.0

# бортики/бермы/события — только на прорезанных линиях (главная, «Лес → стенки»);
# красная идёт по верху плато, синяя «Гребни» — по гребню (их рельеф уже в схеме)
for li, L in enumerate(LINES):
    if L is not main and L is not blueL:
        continue
    s, tx, ty, kap = L['s'], L['tx'], L['ty'], L['k']
    half = 24.0 if L is main else 18.0
    tree = cKDTree(np.c_[L['x'], L['y']])
    d, idx = tree.query(pts, distance_upper_bound=half + 70)
    ok = np.isfinite(d)
    ii = np.where(ok, idx, 0)
    vx = pts[:, 0] - L['x'][ii]; vy = pts[:, 1] - L['y'][ii]
    lat = vx * (-ty[ii]) + vy * tx[ii]
    along = s[ii]
    kk = kap[ii]
    dd2, j2 = all_tr.query(np.c_[L['x'], L['y']], k=40, distance_upper_bound=170)
    near = np.zeros(len(L['x']))
    for c in range(dd2.shape[1]):
        m = np.isfinite(dd2[:, c])
        jj = np.where(m, j2[:, c], 0)
        near = np.maximum(near, m & (owner[jj] != li))
    near = gaussian_filter1d(near.astype(float), 8)
    open_ = 1 - np.clip(near[ii] * 2, 0, 1)
    inriver = (np.abs(L['y'] - RIVER_Y) < 160)
    nearrim = (np.abs(L['y'] - YR) < 40)
    # бермы: внешний край поворота поднят (главная огибает плато S-змейкой)
    bank = np.clip(np.abs(kk) * 2600, 0, 14) * (1 - inriver[ii])
    outer = -np.sign(kk) * lat
    bm = bank * smoothstep((outer - half * 0.25) / (half * 0.9)) * (1 - smoothstep((np.abs(lat) - half - 14) / 22))
    # бортики-сайдхиты 7 st
    lip = 7.0 * np.exp(-((np.abs(lat) - (half + 7)) / 7.0) ** 2) * open_ * (1 - inriver[ii]) * (1 - nearrim[ii]) * (along > 150)
    w_tr = 1 - smoothstep((np.abs(lat) - half) / 6)
    prof = np.zeros(len(L['x']))

    def add(kind, frac, **kw):
        k0 = int(np.clip(frac, 0, 1) * (len(s) - 1))
        events.append(dict(line=li, kind=kind, s=float(s[k0]), x=float(L['x'][k0]), y=float(L['y'][k0]), **kw))
        return s[k0]

    def apply(fn, s0, *a):
        np.maximum(prof, fn(s - s0, *a), out=prof)
    if L is main:     # лес: линия дёрт-джампов сразу после старт-вышки (как в схеме, kick 0.04–0.16)
        for fr in np.arange(0.04, 0.16, 0.025):
            apply(ev_kicker, add('dirtjump', fr, h=9), 9.0, 24.0)
    # кикер перед рекой на синих линиях (главная идёт по деревянному мосту из схемы)
    if L is blueL:
        k_end = np.argmin(np.abs(L['y'] - (RIVER_Y - 95)))
        apply(ev_kicker, s[k_end], 22.0, 60.0)
        events.append(dict(line=li, kind='river_kicker', s=float(s[k_end]), x=float(L['x'][k_end]), y=float(L['y'][k_end]), h=22))
    pe_ = prof[ii] * w_tr
    add_dz = np.where(ok, bm + lip + pe_, 0)
    dz.ravel()[:] = np.maximum(dz.ravel(), add_dz)
    trail.ravel()[:] = np.maximum(trail.ravel(), np.where(ok, w_tr, 0))
    lipm.ravel()[:] = np.maximum(lipm.ravel(), np.where(ok, (bm + lip) / 7.0, 0))

# синяя «Гребни» у реки: гребень кончился, линия идёт по долине — тоже кикер перед рекой
s, tx, ty = blueR['s'], blueR['tx'], blueR['ty']
k_end = int(np.argmin(np.abs(blueR['y'] - (RIVER_Y - 95))))
tree = cKDTree(np.c_[blueR['x'], blueR['y']])
d, idx = tree.query(pts, distance_upper_bound=40)
ok = np.isfinite(d); ii = np.where(ok, idx, 0)
kk = ev_kicker(s[ii] - s[k_end], 22.0, 60.0) * (1 - smoothstep((np.where(ok, d, 99) - 18) / 6)) * ok
dz.ravel()[:] = np.maximum(dz.ravel(), kk)
trail.ravel()[:] = np.maximum(trail.ravel(), np.where(ok, 1 - smoothstep((d - 18) / 6), 0))
events.append(dict(line=2, kind='river_kicker', s=float(s[k_end]), x=float(blueR['x'][k_end]), y=float(blueR['y'][k_end]), h=22))

Z = Z + dz
# расщелина реки поверх всего (гэп обязателен, трассы не засыпают)
zv = float(np.median(Z[(np.abs(Y - (RIVER_Y - 120)) < 6) & (np.abs(X) < 900)]))
zd = float(np.median(Z[(np.abs(Y - (RIVER_Y + 70)) < 6) & (np.abs(X) < 900)]))   # нижний берег (ниже верхнего)
WATER_Z = min(zv, zd) - 22
bed = WATER_Z - 34
rv = smoothstep(1 - np.abs(Y - RIVER_Y) / 58)
Z = np.minimum(Z, Z * (1 - rv) + bed * rv)
# лобби: ровная эллиптическая площадка (только рельеф), центр (0, −300)
LOB = (0.0, -300.0)
el = np.hypot((X - LOB[0]) / 310, (Y - LOB[1]) / 200)
zl = float(map_coordinates(Z, [[(LOB[1] - ys[0]) / CELL], [(LOB[0] - xs[0]) / CELL]], order=1)[0])
zl = round(zl / 4) * 4
w = 1 - smoothstep((el - 1.0) / 0.35)
Z = np.where(el < 1.35, Z * (1 - w) + zl * w, Z)

# материалы
gy, gx = np.gradient(Z, CELL)
slope = np.degrees(np.arctan(np.hypot(gx, gy)))
n1 = noise(Z.shape, 22, 31, 1.0); n2 = noise(Z.shape, 6, 32, 1.0)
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
surf[can & (ROCKM > 0.5)] = SANDST          # плато и гребни — слик-рок песчаник целиком
surf[can & (trail > 0.5)] = SAND
surf[can & (lipm > 0.5) & (trail <= 0.5)] = SANDST
river = rv > 0.05
surf[river & (Z < WATER_Z + 6)] = BED
side = np.where(forest, ROCK, SANDST).astype(np.uint8)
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
    with open(f'{OUT}/V3_hm_{k:02d}.luau', 'w') as f:
        f.write(f'-- builder-V3: карта высот V3 «Месы», ряды {r0}..{r1-1} (генератор tools/builder/v3_export.py, не править руками)\n')
        f.write(f'return {{ r0 = {r0}, nr = {r1-r0}, nc = {NC}, rawLen = {len(raw)}, d = "{b64}" }}\n')
    nmod += 1


# ---------- layout: блокаут-точки ----------
def zat(x, y):
    return float(map_coordinates(Z, [[(y - ys[0]) / CELL], [(x - xs[0]) / CELL]], order=1)[0]) + YOFF


def nearest(L, x, y):
    return int(np.argmin(np.hypot(L['x'] - x, L['y'] - y)))


blk = []


def put_xy(tag, size, x, y, dx, dy, line, label, **kw):
    n = np.hypot(dx, dy) + 1e-9
    blk.append(dict(tag=tag, size=size, x=round(float(x + XOFF), 1), z=round(float(y + ZOFF), 1), y=round(zat(x, y), 1),
                    dx=round(float(dx / n), 4), dz=round(float(dy / n), 4), line=line, label=label, **kw))


def put(tag, size, L, frac, label=''):
    k = int(np.clip(frac, 0, 1) * (len(L['x']) - 1))
    put_xy(tag, size, L['x'][k], L['y'][k], L['tx'][k], L['ty'][k], L['name'].split(' — ')[0].split(' (')[0], label)


def put_near(tag, size, L, x, y, label=''):
    k = nearest(L, x, y)
    put_xy(tag, size, x, y, L['tx'][k], L['ty'][k], L['name'].split(' — ')[0].split(' (')[0], label)


chain = M.mesas
# красная «Месы»: RampL на передней кромке каждого плато (гэп на следующее), Rampage-дроп с последнего
for k in range(len(chain) - 1):
    cx, cy, ang, a = chain[k][:4]
    th = np.radians(ang)
    x, y = cx + a * 0.93 * np.sin(th), cy + a * 0.93 * np.cos(th)
    put_xy('Ramp', 'L', x, y, np.sin(th), np.cos(th), 'Красная «Месы»', f'гэп плато {k+1}→{k+2}')
cx, cy, ang, a = chain[-1][:4]
th = np.radians(ang)
put_xy('Ramp', 'L', cx + a * 0.9 * np.sin(th), cy + a * 0.9 * np.cos(th), np.sin(th), np.cos(th), 'Красная «Месы»', 'Rampage-дроп через реку')
put_near('Ramp', 'M', redM, -190, 1245 - 12, 'гэп с кромки каньона на плато 1')
put('Rail', 'M', redM, 0.08, 'бревно/перила в лесу')
# пандусы на плато (step-up из долины): Step у подножия, смотрит на плато
for k, (cx, cy, ang, a, b, H, side) in enumerate(chain):
    th = np.radians(ang)
    x, y = cx + side * (b + 90) * np.cos(th), cy - side * (b + 90) * np.sin(th)
    put_xy('Step', 'M', x, y, cx - x, cy - y, 'Главная «Долина»', f'step-up: пандус на плато {k+1}')
# главная «Долина»: кикеры S/M попеременно, квотеры у подножия плато
for i, fr in enumerate(np.arange(0.24, 0.9, 0.05)):
    put('Ramp', 'M' if i % 2 else 'S', main, fr, 'кикер главной')
for fr in (0.27, 0.47, 0.69):
    put('Quarter', 'M', main, fr, 'квотер у подножия плато')
# синяя «Лес → стенки»: квотеры-борта и кикеры
for fr in np.arange(0.2, 0.9, 0.09):
    if int(fr * 100) % 2:
        put('Quarter', 'M', blueL, fr, 'борт-квотерпайп у края долины')
    else:
        put('Ramp', 'M', blueL, fr, 'кикер')

# north-shore: лесной настил (−500,400)→(−860,1050) + дроп; мост главной через реку
from common import densify  # noqa


def shore_line(p, step=40.0, bridge=False):
    xx, yy = densify(p, 4)
    s = np.r_[0, np.cumsum(np.hypot(np.diff(xx), np.diff(yy)))]
    ks = sorted(set([int(np.argmin(np.abs(s - t))) for t in np.arange(0, s[-1] - step * 0.5, step)] + [len(xx) - 1]))   # без нулевых сегментов
    z0, z1 = zat(xx[0], yy[0]), zat(xx[-1], yy[-1])
    seg = []
    for a_, b_ in zip(ks[:-1], ks[1:]):
        x0, y0, x1, y1 = xx[a_], yy[a_], xx[b_], yy[b_]
        if bridge:   # мост: высота по прямой между берегами, не по дну реки
            za = z0 + (z1 - z0) * s[a_] / s[-1]; zb = z0 + (z1 - z0) * s[b_] / s[-1]
        else:
            za, zb = zat(x0, y0), zat(x1, y1)
        seg.append([round(float(x0 + XOFF), 1), round(za, 1), round(float(y0 + ZOFF), 1),
                    round(float(x1 + XOFF), 1), round(zb, 1), round(float(y1 + ZOFF), 1)])
    return seg


shore = [shore_line([(-500, 400), (-700, 700), (-860, 1050), (-880, 1105)])]
bridge = shore_line([(-470, 5780), (-450, 5900), (-430, 6020)], 30.0, bridge=True)
# старт-вышка (дерево, блокаут): у кромки DropIn, по центру
tower = dict(x=0 + XOFF, z=-60 + ZOFF, y=round(zat(0, -60), 1), lobby_y=zl + YOFF, dir=[0.0, 1.0])
lay = dict(nc=NC, nr=NR, xmin=X0 + XOFF, zmin=Y0 + ZOFF, xoff=XOFF, zoff=ZOFF, yoff=YOFF, water=WATER_Z + YOFF,
           river_z=RIVER_Y + ZOFF, river_half=58, lobby=[LOB[0] + XOFF, zl + YOFF, LOB[1] + ZOFF], blockout=blk,
           shore=shore, bridge=bridge, tower=tower,
           mesas=[dict(x=c[0] + XOFF, z=c[1] + ZOFF, ang=round(c[2], 2), a=c[3], b=c[4], H=c[5]) for c in chain],
           lines=[dict(name=L['name'], pts=[[round(float(L['x'][k] + XOFF), 1), round(zat(L['x'][k], L['y'][k]), 1), round(float(L['y'][k] + ZOFF), 1)] for k in range(0, len(L['x']), 10)]) for L in LINES])
js = json.dumps(lay, ensure_ascii=False)
with open(f'{OUT}/V3_layout.luau', 'w') as f:
    f.write('-- builder-V3: точки блокаута/линий V3 (генератор tools/builder/v3_export.py)\n')
    f.write('return game:GetService("HttpService"):JSONDecode([==[' + js + ']==])\n')
print('modules', nmod, 'NC', NC, 'NR', NR, 'Yrange', round(Z.min() + YOFF), round(Z.max() + YOFF), 'lobby', zl + YOFF, 'water', round(WATER_Z + YOFF, 1), 'valley@river', round(zv + YOFF), 'low bank', round(zd + YOFF))
print('blockout', {t: sum(1 for b in blk if b['tag'] == t) for t in ('Ramp', 'Quarter', 'Rail', 'Step')}, 'shore segs', len(shore[0]), 'bridge segs', len(bridge))
print('events', {k: sum(1 for e in events if e['kind'] == k) for k in set(e['kind'] for e in events)})
for c in chain:
    print('mesa', c[0], c[1], 'H', c[5], 'top@center', round(zat(c[0], c[1])), 'valley@side', round(zat(c[0] + 300, c[1])))
np.save(f'{OUT}/../v3_Z.npy', Z)
