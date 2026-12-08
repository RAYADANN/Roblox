"""V2 «BIG AIR CLIFFS» — выпуклое плечо горы-каскад: уступы-обрывы на всю ширину, на их кромках деревянные дропы,
3 обрыва с кикером XL и 2 гигантских рельефных стола. Перил мало (2). Полёты 3–5 с почти на каждой линии."""
import numpy as np
from gen import Map
from common import bump, Zone, path

MEAN = lambda y: 0 * np.asarray(y, float)
# level-V2-build (lead 15.11: «скучновато, мало гор, всё плоско»): высоты обрывов/уступов вынесены сюда для подбора
# по правилу посадки (≤28° на 150/175/200), горы вокруг — mountains() после раскладки (вне катаемой зоны).
GD = {'G1': 160, 'G2': 224, 'G3': 272}  # было 100/140/170 (×1.6; посадка ≤22° на 150/175/200)
SD = {'Уступ 1': 75, 'Уступ 2': 90}  # было 50/60 (×1.5; все 5 деревянных дропов проходят баллистику)
ROLL = 1000
TAIL = dict(t2g3=150, g3run=200, fin=150)  # было 300/340/300: трасса после T2 короче на 440 st — финиш и горы впереди влезают в сетку (YMAX 12100)
MOUNT = dict(side0=1000, side_w=420, amin=350, amax=750, front_gap=350, front_w=500, famin=600, famax=950)


def mountains(V):
    """горы по бокам (|x| > side0) и впереди (за финишем): пики, крутые внутренние грани → Rock/Slate (surf_mats)"""
    from gen import noise2, smoothstep
    m = MOUNT
    X, Y = np.meshgrid(V.xs, V.ys)
    sh = V.Z.shape
    n1 = np.clip(noise2(sh, 150, 701) * 0.5 + 0.5, 0, 1)        # крупные пики ~600 st
    n2 = noise2(sh, 30, 702)                                      # рваный гребень
    side = smoothstep((np.abs(X) - m['side0']) / m['side_w']) ** 1.4
    A = m['amin'] + (m['amax'] - m['amin']) * smoothstep(n1)
    hs = side * A * (1 + 0.08 * n2)
    f = smoothstep((Y - (V.finish_y + m['front_gap'])) / m['front_w']) ** 1.6
    hf = f * (m['famin'] + (m['famax'] - m['famin']) * smoothstep(n1)) * (1 + 0.08 * n2)
    V.Z = (V.Z + np.maximum(hs, hf)).astype(V.Z.dtype)
    return float(hs.max()), float(hf.max())


def build():
    V = Map('V2', 'V2 «BIG AIR CLIFFS» — каскад обрывов и гигантских столов', seed=52, bowl=-0.00004, edge=960,
            meander=MEAN, warp=lambda x: 70 * np.sin(x / 520 + 1.1) + 18 * np.sin(x / 170))
    Z = {'G1': Zone(0, 170, 170), 'T1': Zone(0, 260, 200), 'G2': Zone(440, 150, 170), 'T2': Zone(-60, 300, 200), 'G3': Zone(0, 240, 200)}
    ramps = lambda a, b: (lambda x: 1 - bump(x, a, 140) - bump(x, b, 140))
    V.profile([
        ('flat', 650), ('ease', 260, 3, 20),
        ('roll', ROLL, 20, 5, 300), ('slope', 300, 19),
        ('giant', GD['G1'], 19, 320, Z['G1'], 'G1'),
        ('slope', 300, 19),
        ('step', SD['Уступ 1'], 68, 35, 200, 18, ramps(-820, 820), 'Уступ 1'),
        ('slope', 380, 18),
        ('table', 18, 30, 17, 280, Z['T1'], 'T1'),
        ('slope', 300, 18),
        ('giant', GD['G2'], 18, 320, Z['G2'], 'G2'),
        ('slope', 300, 18),
        ('step', SD['Уступ 2'], 70, 35, 220, 17, ramps(-700, 160), 'Уступ 2'),
        ('slope', 340, 18),
        ('table', 20, 32, 16, 300, Z['T2'], 'T2'),
        ('slope', TAIL['t2g3'], 18),
        ('giant', GD['G3'], 14, TAIL['g3run'], Z['G3'], 'G3'),
        ('ease', 300, 14, 4), ('flat', 900),
    ])
    E = {ev['name']: ev for ev in V.events}
    y = lambda n: E[n]['y']
    V.base()
    V.finish_y = E['G3']['yend'] + TAIL['fin']
    V.area(-1000, 1000, -880, -170, float(V.E(-300)), soft=150)
    # деревянные спайны-«гребни» (C_09) между линиями на полках и короткие хипы — пересадка на соседнюю линию перед обрывом
    V.spine([(-230, 400), (-200, 800), (-240, 1150)], h=20); V.stamps[-1]['wood'] = True
    V.spine([(230, 450), (260, 850), (220, 1200)], h=20); V.stamps[-1]['wood'] = True
    V.spine([(-620, E['Уступ 1']['yend'] + 120), (-640, y('T1') - 160)], h=18, ramp=120)
    V.spine([(620, E['T1']['yend'] + 80), (650, y('G2') - 160)], h=18, ramp=120)
    V.spine([(220, E['Уступ 2']['yend'] + 100), (260, y('T2') - 200)], h=20, ramp=120); V.stamps[-1]['wood'] = True
    # борта по краям — квотерпайпы (низкие, h 18–22)
    for (y0, y1, h) in ((300, y('G1') - 80, 20), (E['Уступ 1']['yend'] + 40, y('Уступ 2') - 80, 22), (E['Уступ 2']['yend'] + 40, y('G3') - 80, 22)):
        V.bank([(-880, y0), (-900, (y0 + y1) / 2), (-880, y1)], side=+1, h=h)
        V.bank([(880, y0), (900, (y0 + y1) / 2), (880, y1)], side=-1, h=h)
    V.finalize()
    V.giant('G1', 0, 'G1', name='Первый обрыв')
    V.table('T1', 0, 'T1', name='Гигант-стол', hw=260)
    V.giant('G2', 440, 'G2', name='Правый обрыв')
    V.table('T2', -60, 'T2', name='Гигант-стол 2', hw=300)
    V.giant('G3', 0, 'G3', name='ФИНАЛ-обрыв', hw=240)
    # деревянные дропы на кромках уступов (RR Ultra Natural): по 2–3 на уступ, место подбирается баллистикой
    for n, xs in (('Уступ 1', (-430, 0, 430)), ('Уступ 2', (-430, 420))):
        for i, x in enumerate(xs):
            yl = y(n) - float(V.warp(np.array([x]))[0])
            V.wood_at(f"W{n[-1]}{i + 1}", f'дроп с {n.lower()}а', x, yl - 260, yl + 20)
    cut = lambda n: E[n].get('ykick', E[n]['y']) - 140
    V.line('Каскад', 'green', [(0, 30), (0, 700), (0, cut('G1')), (0, y('G1')), (0, E['G1']['yend']),
                               (-150, y('Уступ 1') - 150), (0, y('Уступ 1') + 300), (0, cut('T1')), (0, y('T1')), (0, E['T1']['yend']),
                               (300, cut('G2')), (440, y('G2')), (440, E['G2']['yend']), (200, y('Уступ 2') + 300), (-60, cut('T2')), (-60, y('T2')),
                               (-60, E['T2']['yend']), (0, cut('G3')), (0, y('G3')), (0, E['G3']['yend']), (0, V.finish_y)], main=True)
    V.line('Левая', 'blue', [(-450, 30), (-450, 1000), (-460, y('G1')), (-450, E['G1']['yend'] + 300), (-430, y('Уступ 2')),
                             (-430, E['T2']['yend']), (-450, V.finish_y - 100)])
    V.line('Правая', 'blue', [(430, 30), (440, 1500), (430, y('Уступ 1')), (430, y('G2') - 500), (680, y('G2')), (430, E['G2']['yend'] + 300),
                              (420, y('Уступ 2')), (430, E['T2']['yend']), (450, V.finish_y - 100)])
    V.line('Левый борт', 'red', [(-800, 60), (-800, 3000), (-800, 6000), (-790, 9000), (-700, V.finish_y - 150)])
    V.line('Правый борт', 'red', [(800, 60), (800, 3000), (800, 6000), (790, 9000), (700, V.finish_y - 150)])
    for x in (-800, -430, -140, 140, 430, 800):
        V.marks.append(dict(kind='dropin', x=x, y=30, diff='green' if abs(x) < 200 else 'blue' if abs(x) < 600 else 'red', line=''))
    V.marks.append(dict(kind='finish', x=0, y=V.finish_y))
    V.marks.append(dict(kind='lobby', x0=-1000, x1=1000, y0=-860, y1=-170))
    V.rail_specs = [(-60, E['Уступ 2']['yend'] + 140, 0, 160, 'Rail'), (60, E['Уступ 2']['yend'] + 180, 0, 120, 'Box')]
    forest = [(-1100, -650, 1500, 3400), (650, 1100, 4200, 6000), (-1150, -700, 7600, V.finish_y + 200), (650, 1150, 8800, V.finish_y + 200)]
    V.beacons = []
    V.mount = mountains(V)
    V.hero = (0, y('Уступ 1'), 1, 'уступ с деревянными дропами → гигант-стол')
    V.concept = ['Выпуклое плечо горы, каскад из 7 перепадов', '3 обрыва + кикер XL, 2 гигант-стола',
                 'Деревянные дропы на кромках уступов, деревянные спайны', 'Перил мало (2) — упор на полёт']
    return V, forest
