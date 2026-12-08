"""V4 «PEAK» (SKI) — по принципу Snowboard PEAK (Terrain C), но своя гора: седловина-лобби между двумя пиками →
«Рёбра» (альпийская стена из гребней-спайнов h 55, карнизы) → G1 → «Подушки» (поле горок 40–110 st между линиями, как
холмы PEAK) → «Цирк» (чаша с 4 горами-островами h 90 посреди) → G2 → Уступ с деревянными дропами → «Зубцы» (стенки-
квотерпайпы вдоль каждой линии, поочерёдно слева/справа) → G3 «Край» → финиш у озера под стеной пиков.
7 линий, 5 гигантов (3 по главной, по одному на красных), у каждого гиганта 3 кикера XL рядом (весь провал перекрыт)."""
import numpy as np
from scipy.ndimage import distance_transform_edt
from gen import Map, noise2, smoothstep, XMIN, YMIN, NR, NC
from common import bump, Zone, path, rail_set

MEAN = lambda y: 140 * np.sin(np.asarray(y, float) / 2700 + 0.5) - 60
OFF = {'Центр': 0, 'Левое ребро': -330, 'Правое ребро': 330, 'Левый кулуар': -680, 'Правый кулуар': 680,
       'Левый край': -1010, 'Правый край': 1010}
DIFF = {'Центр': 'green', 'Левое ребро': 'blue', 'Правое ребро': 'blue', 'Левый кулуар': 'red', 'Правый кулуар': 'red',
        'Левый край': 'black', 'Правый край': 'black'}
GH = 90       # полуширина провала гиганта (3 кикера XL по 56 = ±84)
WAVE = lambda ph, lo=0.15: (lambda x: np.clip(0.6 + 0.55 * np.sin(np.asarray(x) / 270 + ph), lo, 1.0))
MOUNT = dict(side0=1300, side_w=1000, amin=450, amax=1700, front_gap=420, front_w=900, famin=3600, famax=6200, back=1500)


def mountains(V):
    """пики по краям (|x| > side0), стена пиков впереди за финишем и позади лобби — видимая граница и «вау» из лобби"""
    m = MOUNT
    X, Y = V.X, V.Y
    sh = V.Z.shape
    n1 = np.clip(noise2(sh, 140, 801) * 0.5 + 0.5, 0, 1)
    n2 = noise2(sh, 28, 802)
    ridge = np.abs(noise2(sh, 220, 803))                      # острые гребни между вершинами
    pk = smoothstep(n1) * (0.75 + 0.25 * (1 - np.clip(ridge, 0, 1)))
    side = smoothstep((np.abs(X) - m['side0']) / m['side_w']) ** 1.2
    hs = side * (m['amin'] + (m['amax'] - m['amin']) * pk) * (1 + 0.07 * n2)
    f = smoothstep((Y - (V.finish_y + m['front_gap'])) / m['front_w']) ** 1.4
    hf = f * (m['famin'] + (m['famax'] - m['famin']) * pk) * (1 + 0.06 * n2)
    b = smoothstep((-1000 - Y) / 500) * m['back'] * (0.6 + 0.4 * pk)
    V.Z = V.Z + np.maximum(np.maximum(hs, hf), b)
    return float(hs.max()), float(hf.max())


def mounds(V, lines, spans, zones, seed=77):
    """поле горок между линиями (как холмы PEAK): пики 40–110 st, λ≈360 st; у линий коридор 55 st + борт-подъём 110 st
    (side-hit с любой линии), вокруг гигантов/столов тихо"""
    m = np.zeros((NR, NC), bool)
    for L in lines:
        r = ((L['y'] - (YMIN + 2)) / 4).astype(int); c = ((L['x'] - (XMIN + 2)) / 4).astype(int)
        ok = (r >= 0) & (r < NR) & (c >= 0) & (c < NC); m[r[ok], c[ok]] = True
    d = distance_transform_edt(~m) * 4
    clear = smoothstep((d - 30) / 55)
    n = noise2(V.Z.shape, 90, seed)
    peaks = smoothstep((n + 0.45) / 1.5) ** 1.1
    yw = V.Y + V.warp(V.X)
    w = np.zeros(V.Z.shape)
    for (y0, y1, A) in spans:
        w = np.maximum(w, A * smoothstep((yw - y0) / 200) * smoothstep((y1 - yw) / 200))
    quiet = np.ones(V.Z.shape)
    for ev in V.events:
        if ev['kind'] in ('giant', 'table') and ev['name'] in zones:
            zc = zones[ev['name']]
            dy = np.maximum(ev['y'] - 380 - yw, yw - ev['yend'] - 120).clip(0)
            dx = (np.abs(V.X - zc.c) - zc.half - zc.fall - 60).clip(0)
            quiet *= 1 - smoothstep(1 - np.hypot(dx, dy) / 220)
    inside = smoothstep((V.edge - 40 - np.abs(V.X - MEAN(V.Y))) / 150)
    add = w * peaks * clear * quiet * inside
    V.Z = V.Z + add
    V.moundmask = add > 12
    return add


def build():
    V = Map('V4', 'V4 «PEAK» — пик-седловина → рёбра → подушки → цирк с горами → зубцы → Край', seed=404, z0=6400.0,
            bowl=0.00004, edge=1150, meander=MEAN, warp=lambda x: 85 * np.sin(np.asarray(x) / 620 + 0.3) + 22 * np.sin(np.asarray(x) / 210))
    Z = {n: Zone(half=GH, fall=130) for n in ('G1', 'G2', 'G3', 'GL')}
    for n in ('T2', 'T3'):
        Z[n] = Zone(half=150, fall=150)
    ust = lambda x: 1 - 0.85 * bump(np.asarray(x), float(MEAN(0)), 160)   # центр уступа — пологий объезд (главная), края — дроп
    V.profile([
        ('flat', 650), ('ease', 260, 3, 23),
        ('slope', 400, 23),                                                # Рёбра
        ('step', 45, 60, 32, 150, 22, WAVE(0.0), 'Карниз 1'),
        ('slope', 360, 22),
        ('step', 55, 60, 37, 200, 22, WAVE(1.9), 'Карниз 2'),
        ('slope', 360, 22),
        ('giant', 170, 20, 280, Z['G1'], 'G1'),
        ('slope', 340, 20),                                                # Подушки
        ('step', 38, 58, 30, 120, 19, WAVE(0.6), 'Подушка'),
        ('slope', 340, 19),
        ('giant', 150, 19, 260, Z['GL'], 'GL'),
        ('slope', 340, 19),
        ('table', 18, 28, 17, 240, Z['T2'], 'T2'),
        ('slope', 250, 15), ('slope', 950, 13),                           # Цирк
        ('ease', 200, 13, 20),
        ('giant', 220, 18, 280, Z['G2'], 'G2'),
        ('slope', 340, 18),
        ('step', 55, 60, 36, 290, 18, ust, 'Уступ'),
        ('slope', 360, 18),
        ('table', 20, 30, 16, 260, Z['T3'], 'T3'),
        ('slope', 340, 17),                                                # Зубцы
        ('step', 50, 60, 37, 200, 17, WAVE(1.1), 'Зубец'),
        ('slope', 380, 16),
        ('giant', 300, 12, 260, Z['G3'], 'G3'),
        ('ease', 300, 12, 4), ('flat', 900),
    ])
    E = {ev['name']: ev for ev in V.events}
    y = lambda n: E[n]['y']
    for n in ('G1', 'G2', 'G3', 'T2', 'T3'):
        Z[n].c = float(MEAN(E[n]['y']))
    Z['GL'].c = float(MEAN(y('GL'))) + OFF['Левый кулуар']
    V.base(noise_amp=14.0)
    V.finish_y = E['G3']['yend'] + 280
    V.area(-1050, 1050, -880, -170, float(V.E(-300)), soft=150)
    # ---- линии (до штампов: от них считаются коридоры горок)
    ycut = lambda n: E[n].get('ykick', E[n]['y']) - 140
    main_ys = [30, 900, ycut('G1'), y('G1'), E['G1']['yend'], y('GL'), ycut('T2'), y('T2'), E['T2']['yend'],
               y('T2') + 1500, ycut('G2'), y('G2'), E['G2']['yend'], ycut('T3'), y('T3'), E['T3']['yend'], ycut('G3'), y('G3'), E['G3']['yend'], V.finish_y]
    ys_side = list(np.arange(30, V.finish_y - 150, 500)) + [V.finish_y - 120]
    pts = {}
    for nm, o in OFF.items():
        ys = main_ys if o == 0 else ys_side
        if nm == 'Левый кулуар':
            ys = sorted(set([q for q in ys_side if abs(q - y('GL')) > 500] + [ycut('GL'), y('GL'), E['GL']['yend']]))
        pts[nm] = path(MEAN, o, ys)
    from gen import poly
    tmp = [dict(x=poly(p, 3.0)[0], y=poly(p, 3.0)[1]) for p in pts.values()]
    # ---- горки между линиями (Рёбра слабее, Подушки и Зубцы сильнее)
    V.mound_add = mounds(V, tmp, [(150, y('G1') - 300, 150), (E['G1']['yend'], y('T2') - 200, 210), (E['T2']['yend'] + 150, y('G2') - 350, 120), (E['Уступ']['yend'], y('G3') - 250, 190)], Z)
    # ---- Рёбра: гребни-спайны h 55 между всеми линиями (альпийская стена), обе стороны — квотерпайпы
    for o in (-845, -505, -165, 165, 505, 845):
        V.spine(path(MEAN, o, [180, 900, 1600, y('Карниз 2') + 420]), h=55, R=26, a=55, ramp=220)
    # ---- Цирк: 4 горы-острова h 90 между линиями + борта-квотерпайпы у краёв
    c0, c1 = E['T2']['yend'] + 250, y('G2') - 420
    for o, h in ((-505, 95), (-165, 80), (165, 80), (505, 95)):
        V.spine(path(MEAN, o, [c0, (c0 + c1) / 2, c1]), h=h, R=30, a=52, ramp=300)
    ys = np.linspace(c0 - 300, c1 + 100, 5)
    V.bank(path(MEAN, -1120, ys), side=+1, h=34); V.bank(path(MEAN, 1120, ys), side=-1, h=34)
    # ---- Подушки и Зубцы: стенки-квотерпайпы вдоль каждой линии, по очереди слева/справа (side-hit каждые ~2.4 с)
    def busy_y(yy, o):
        for ev in V.events:
            if ev['kind'] == 'step' and ev['y'] - 300 < yy < ev['yend'] + 80:
                return True
            if ev['kind'] in ('giant', 'table'):
                zc = [z for n_, z in Z.items() if n_ == ev['name']]
                if zc and abs(o + float(MEAN(yy)) - zc[0].c) < 330 and ev.get('ykick', ev['y']) - 420 < yy < ev['yend'] + 80:
                    return True
        return False
    k = 0
    for nm, o in OFF.items():
        for (ya, yb) in ((E['G1']['yend'] + 150, y('T2') - 300), (E['Уступ']['yend'] + 100, y('G3') - 350)):
            for j, yy in enumerate(np.arange(ya + (k % 2) * 210, yb - 300, 420)):
                if busy_y(yy, o) or busy_y(yy + 300, o):
                    continue
                sd = 1 if (j + k) % 2 == 0 else -1
                V.bank(path(MEAN, o - sd * 62, [yy, yy + 150, yy + 300]), side=sd, h=24, R=26, a=60, ramp=110, deck=16, back=30)
        k += 1
    # Цирк: короткие стенки у линий (side-hit), там где нет островов
    for nm, o in OFF.items():
        if abs(o) < 400:
            continue
        sd = -1 if o > 0 else 1                                        # стенка снаружи линии
        for yy in np.arange(c0 + 100, c1 - 300, 520):
            V.bank(path(MEAN, o - sd * 62, [yy, yy + 150, yy + 300]), side=sd, h=24, R=26, a=60, ramp=110, deck=16, back=30)
    V.finalize()
    mh = mountains(V)
    for n, nm in (('G1', 'Обрыв «Карниз»'), ('G2', 'Ворота цирка'), ('G3', 'КРАЙ'), ('GL', 'Левый кулуар')):
        for dx in (-56, 0, 56):
            V.giant(n + ('' if dx == 0 else ('a' if dx < 0 else 'b')), Z[n].c + dx, n, name=nm, hw=GH)
    for n, nm in (('T2', 'Стол 1'), ('T3', 'Стол 2')):
        V.table(n, Z[n].c, n, name=nm, hw=150)
    for nm, p in pts.items():
        V.line(nm, DIFF[nm], p, main=(nm == 'Центр'))
    for nm, o in OFF.items():
        V.marks.append(dict(kind='dropin', x=float(MEAN(30)) + o, y=30, diff=DIFF[nm], line=nm))
    V.marks.append(dict(kind='finish', x=float(MEAN(V.finish_y)), y=V.finish_y))
    V.marks.append(dict(kind='lobby', x0=-1050, x1=1050, y0=-860, y1=-170))
    V.rail_specs = []
    rail_set(V, MEAN, E['T2']['yend'] + 120, [-90, 0, 90], [[(0, 120, 'Rail'), (280, 100, 'Box')], [(80, 150, 'Rail'), (380, 90, 'Rail')]])
    rail_set(V, MEAN, c0 + 500, [-330, 330], [[(0, 140, 'Rail'), (300, 110, 'Box'), (560, 120, 'Rail')]])
    rail_set(V, MEAN, E['Уступ']['yend'] + 60, [-60, 60], [[(0, 160, 'Rail'), (260, 100, 'Box')]])
    for i, o in enumerate((-680, -330, 330, 680)):
        x = float(MEAN(y('Уступ'))) + o
        yl = y('Уступ') - float(V.warp(np.array([x]))[0])
        V.wood_at(f'W{i + 1}', 'дроп с уступа', x, yl - 260, yl + 20)
    for i, o in enumerate((330, 680)):
        x = float(MEAN(y('Зубец'))) + o
        yl = y('Зубец') - float(V.warp(np.array([x]))[0])
        V.wood_at(f'W{i + 5}', 'дроп с зубца', x, yl - 260, yl + 20)
    forest = [(-1250, -900, 2600, 5200), (900, 1250, 3000, 6000), (-1250, -850, 9800, V.finish_y + 300), (850, 1250, 10500, V.finish_y + 300),
              (-450, 450, V.finish_y + 150, V.finish_y + 400)]
    V.beacons = []
    V.mount = mh
    V.hero = (float(MEAN(c0)), c0 + 200, 1, 'Цирк: горы-острова h 80–95 между линиями')
    V.concept = ['Седловина между пиками +1.9 тыс., стена пиков впереди до +6 тыс. над финишем', 'Рёбра: 6 гребней h 55 + 2 карниза',
                 'Подушки/Зубцы: горки до 110 st у каждой линии', 'Цирк: 4 горы-острова h 80–95', '5 гигантов × 3 кикера XL, 3 стола']
    return V, forest
