"""V1 «SLOPESTYLE VALLEY» — широкая S-образная долина. По дну — слоупстайл-линия X Games (рельсовый сад → 3 стола → рельсы → финальный
стол). Борта долины — фрирайд-поля со спайнами и квотерпайпами, с них перелетаешь в парк и обратно."""
import numpy as np
from gen import Map
from common import bump, Zone, path, rail_set

MEAN = lambda y: 230 * np.sin(np.asarray(y, float) / 2300 + 0.3) - 70


def build():
    V = Map('V1', 'V1 «SLOPESTYLE VALLEY» — долина, слоупстайл по дну', seed=41, bowl=0.00011, edge=980, meander=MEAN,
            warp=lambda x: 30 * np.sin(x / 420 + 0.2) + 12 * np.sin(x / 160))
    Z = {n: Zone(half=h, fall=f) for n, h, f in (('T1', 160, 170), ('T2', 170, 170), ('T3', 180, 170), ('T4', 230, 190))}
    V.profile([
        ('flat', 650), ('ease', 260, 3, 16),
        ('slope', 780, 12),                                   # рельсовый сад 1
        ('roll', 700, 17, 5, 260),
        ('table', 14, 26, 17, 240, Z['T1'], 'T1'),
        ('slope', 520, 17),
        ('table', 16, 28, 17, 260, Z['T2'], 'T2'),
        ('slope', 380, 15), ('slope', 760, 11),               # рельсовый сад 2 (длинные перила, wallride)
        ('ease', 200, 11, 18),
        ('step', 34, 64, 34, 170, 18, lambda x: 1 - bump(x, -760, 150) - bump(x, 620, 150), 'Уступ'),
        ('slope', 650, 18),
        ('table', 18, 28, 17, 260, Z['T3'], 'T3'),
        ('roll', 700, 18, 5, 240),
        ('slope', 420, 13),                                   # короткая рельсовая «джиб»-полка
        ('ease', 160, 13, 18),
        ('table', 20, 30, 15, 300, Z['T4'], 'T4'),
        ('ease', 400, 15, 4), ('flat', 900),
    ])
    E = {ev['name']: ev for ev in V.events}
    for n in ('T1', 'T2', 'T3', 'T4'):
        Z[n].c = float(MEAN(E[n]['y']))
    V.base()
    eT4 = E['T4']['yend']
    V.finish_y = eT4 + 300
    V.area(-1000, 1000, -880, -170, float(V.E(-300)), soft=150)           # лобби-плато наверху
    # фрирайд-поля на бортах: спайны между парком и боковыми линиями (перелёт в парк и обратно), короткие хипы
    y = lambda n: E[n]['y']
    for side in (-1, 1):
        V.spine(path(MEAN, side * 260, [250, 700, 1150]), h=18, name='')
        V.spine(path(MEAN, side * 640, [1500, 1900, y('T1') - 160]), h=22)
        V.spine(path(MEAN, side * 250, [E['T2']['yend'] + 60, E['T2']['yend'] + 500, y('Уступ') - 150]), h=20)
        V.spine(path(MEAN, side * 620, [y('Уступ') + 300, y('Уступ') + 700, y('T3') - 150]), h=22)
        V.spine([(float(MEAN(E['T3']['yend'])) + side * 200, E['T3']['yend'] + 80), (float(MEAN(E['T3']['yend'])) + side * 520, E['T3']['yend'] + 520)], h=17, ramp=110)
    # борта долины — квотерпайпы лицом к центру (side-hits вдоль всей долины)
    for (y0, y1, h) in ((300, y('T1') - 80, 20), (E['T1']['yend'] + 40, y('Уступ') - 80, 22), (E['Уступ']['y'] + 260, y('T4') - 80, 24)):
        ys = np.linspace(y0, y1, 5)
        V.bank(path(MEAN, -880, ys), side=+1, h=h)
        V.bank(path(MEAN, 880, ys), side=-1, h=h)
    V.finalize()
    for n, nm in (('T1', 'Стол 1'), ('T2', 'Стол 2'), ('T3', 'Стол 3'), ('T4', 'ФИНАЛ-стол')):
        V.table(n, Z[n].c, n, name=nm, hw=Z[n].half)
    ycut = lambda n: E[n]['ykick'] - 120
    V.line('Слоупстайл', 'green', path(MEAN, 0, [30, 1100, ycut('T1'), y('T1'), E['T1']['yend'], ycut('T2'), y('T2'), E['T2']['yend'],
                                                y('Уступ') - 300, y('Уступ') + 300, ycut('T3'), y('T3'), E['T3']['yend'], ycut('T4'), y('T4'), eT4, V.finish_y]), main=True)
    for side, nm in ((-1, 'Левое поле'), (1, 'Правое поле')):
        V.line(nm, 'blue', path(MEAN, side * 450, [30, 1600, 3200, 4800, 6400, 8000, 9600, V.finish_y - 100]))
    for side, nm in ((-1, 'Левый борт'), (1, 'Правый борт')):
        V.line(nm, 'red', path(MEAN, side * 790, [60, 2000, 4000, 6000, 8000, 9700, V.finish_y - 150]))
    for x in (-790, -450, -150, 150, 450, 790):
        V.marks.append(dict(kind='dropin', x=float(MEAN(30)) + x, y=30, diff='green' if abs(x) < 200 else 'blue' if abs(x) < 600 else 'red', line=''))
    V.marks.append(dict(kind='finish', x=float(MEAN(V.finish_y)), y=V.finish_y))
    V.marks.append(dict(kind='lobby', x0=-1000, x1=1000, y0=-860, y1=-170))
    # рельсы: сад 1 (3 дорожки X Games), сад 2 (длинные перила + бокс), джиб-полка
    V.rail_specs = []
    y1 = 120
    rail_set(V, MEAN, y1, [-90, 0, 90], [[(0, 110, 'Box'), (300, 90, 'Rail'), (560, 120, 'Rail')],
                                          [(60, 130, 'Rail'), (360, 100, 'Box'), (620, 90, 'Rail')]])
    y2 = E['T2']['yend'] + 420
    rail_set(V, MEAN, y2, [-100, 0, 100], [[(0, 160, 'Rail'), (380, 120, 'Box')], [(80, 200, 'Rail'), (460, 110, 'Rail')]])
    y3 = E['T3']['yend'] + 760
    rail_set(V, MEAN, y3, [-70, 70], [[(0, 120, 'Box'), (220, 100, 'Rail')]])
    V.wood_at('W1', 'Деревянный дроп', float(MEAN(y('Уступ'))) + 450, y('Уступ') - 300, y('Уступ') + 20)
    V.parkspan = [(y1 - 20, y1 + 760), (y2 - 20, y2 + 700), (y3 - 20, y3 + 360)]
    forest = [(-1100, -650, 2400, 4200), (600, 1100, 5200, 7400), (-1150, -700, 8200, V.finish_y + 200), (650, 1150, 9500, V.finish_y + 200)]
    V.beacons = []
    V.hero = (Z['T2'].c, y('T2'), 1, 'крупно «Стол 2» → рельсовый сад 2')
    V.concept = ['S-долина, чаша к дну (+106 st к краю)', 'Парк по дну: 2 рельсовых сада + джиб-полка (13 перил/боксов)',
                 '4 рельефных стола 2.6–3.9 с + уступ 34', 'Борта: спайны h 17–22 и квотерпайпы h 20–24']
    return V, forest
