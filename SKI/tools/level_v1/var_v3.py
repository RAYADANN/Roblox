"""V3 «FREERIDE BOWLS» — извилистая лощина: цепочка чаш (квотерпайпы по кругу, глубина ≤ 24), хафпайп на главной,
могул-линия, натуральные side-hits. В конце один рельефный стол и обрыв-финал."""
import numpy as np
from gen import Map
from common import bump, Zone, path

MEAN = lambda y: 330 * np.sin(np.asarray(y, float) / 1500 - 0.4) * np.clip(np.asarray(y, float) / 1500, 0, 1)


def build():
    V = Map('V3', 'V3 «FREERIDE BOWLS» — чаши, пайп, могулы', seed=63, bowl=0.00009, edge=1000, meander=MEAN,
            warp=lambda x: 25 * np.sin(x / 400 + 0.5))
    Z = {'T1': Zone(0, 200, 170), 'G1': Zone(0, 240, 200)}
    V.profile([
        ('flat', 650), ('ease', 260, 3, 17),
        ('slope', 500, 17), ('ease', 200, 17, 9), ('slope', 420, 9), ('ease', 200, 9, 18),            # чаша 1
        ('roll', 600, 18, 6, 300),
        ('slope', 1500, 15),                                                                             # хафпайп
        ('ease', 200, 15, 9), ('slope', 460, 9), ('ease', 220, 9, 18),                                   # чаша 2
        ('step', 32, 64, 33, 170, 18, lambda x: 1 - bump(x, -700, 150) - bump(x, 600, 150), 'Уступ'),
        ('slope', 1300, 16),                                                                             # могулы + side-hits
        ('ease', 200, 16, 9), ('slope', 460, 9), ('ease', 220, 9, 18),                                   # чаша 3
        ('slope', 300, 18),
        ('table', 18, 28, 17, 260, Z['T1'], 'T1'),
        ('slope', 380, 18),
        ('giant', 160, 15, 320, Z['G1'], 'G1'),
        ('ease', 300, 15, 4), ('flat', 900),
    ])
    V.base()
    E = {ev['name']: ev for ev in V.events}
    Z['T1'].c = float(MEAN(E['T1']['y'])); Z['G1'].c = float(MEAN(E['G1']['y']))
    V.base()
    E = {ev['name']: ev for ev in V.events}
    y = lambda n: E[n]['y']
    V.finish_y = E['G1']['yend'] + 300
    V.area(-1000, 1000, -880, -170, float(V.E(-300)), soft=150)
    # profile y of bowls (по сегментам): центр плоского дна
    yb = []
    acc = -900 + 650 + 260 + 500 + 200
    yb.append(acc + 210); acc += 420 + 200 + 600 + 1500 + 200
    yb.append(acc + 230); acc += 460 + 220
    ys_ = y('Уступ') + 170 + 30 + 1300 + 200
    yb.append(ys_ + 230)
    V.bowls = []
    for j, cy in enumerate(yb):
        cx = float(MEAN(cy)); R = 300
        for side, sg in ((+1, -1), (-1, 1)):
            ph = np.radians(np.linspace(28, 160, 9))
            pts = [(cx + sg * R * np.sin(p), cy - R * np.cos(p)) for p in ph]
            V.bank(pts, side=side, h=22 if j != 1 else 24, R=26, a=64, ramp=120, kind='bowl')
        V.bowls.append((cx, cy, R))
    # хафпайп на главной (стенки 22, дно 80)
    yp0, yp1 = yb[0] + 900, yb[1] - 560
    V.pipe(path(MEAN, 0, np.linspace(yp0, yp1, 6)), h=22, R=26, a=72, flat=80)
    # могул-линия справа от главной, side-hits (короткие борта) слева
    ym0 = y('Уступ') + 380
    V.moguls(path(MEAN, 420, np.linspace(ym0, ym0 + 1150, 5)), width=130, A=5.0, lam=56, lamv=44)
    for k, yy in enumerate(np.arange(ym0, ym0 + 1100, 360)):
        sd = 1 if k % 2 == 0 else -1
        V.bank(path(MEAN, [-130 * sd - 60, -150 * sd - 60], [yy, yy + 200]), side=sd, h=18, ramp=60, kind='bank')
    # спайны-перевалы между пайпом и боковыми линиями, деревянный спайн у чаши 3
    for sd in (-1, 1):
        V.spine(path(MEAN, sd * 240, np.linspace(yp0 + 60, yp1 - 60, 4)), h=18)
        V.bank(path(MEAN, sd * 880, np.linspace(300, y('T1') - 100, 7)), side=1 if sd < 0 else -1, h=20)
    V.spine(path(MEAN, -520, [yb[2] - 420, yb[2] + 200]), h=20, ramp=100); V.stamps[-1]['wood'] = True
    V.finalize()
    V.table('T1', Z['T1'].c, 'T1', name='Стол', hw=200)
    V.giant('G1', Z['G1'].c, 'G1', name='ФИНАЛ-обрыв', hw=240)
    cut = lambda n: E[n].get('ykick', E[n]['y']) - 140
    V.line('Чаши и пайп', 'green', path(MEAN, 0, [30, 600, yb[0], yb[0] + 600, yp0 - 100, yp0 + 400, yp1 - 200, yb[1], y('Уступ') - 200,
                                                 y('Уступ') + 300, ym0 + 600, yb[2], cut('T1'), y('T1'), E['T1']['yend'], cut('G1'), y('G1'), E['G1']['yend'], V.finish_y]), main=True)
    V.line('Могулы', 'blue', path(MEAN, [450, 420, 420, 420, 420, 420, 300, 420, 450], [30, 1800, yp0, yp1, y('Уступ') + 200, ym0, ym0 + 1150, yb[2] + 500, V.finish_y - 100]))
    V.line('Side-hits', 'blue', path(MEAN, -420, [30, 1800, yp0, yp1, y('Уступ') + 200, ym0 + 600, yb[2] + 500, V.finish_y - 100]))
    V.line('Левый борт', 'red', path(MEAN, -780, [60, 2500, 5000, 7500, 9500, V.finish_y - 150]))
    V.line('Правый борт', 'red', path(MEAN, 780, [60, 2500, 5000, 7500, 9500, V.finish_y - 150]))
    for x in (-780, -420, -140, 140, 420, 780):
        V.marks.append(dict(kind='dropin', x=float(MEAN(30)) + x, y=30, diff='green' if abs(x) < 200 else 'blue' if abs(x) < 600 else 'red', line=''))
    V.marks.append(dict(kind='finish', x=float(MEAN(V.finish_y)), y=V.finish_y))
    V.marks.append(dict(kind='lobby', x0=-1000, x1=1000, y0=-860, y1=-170))
    V.rail_specs = [(float(MEAN(yb[1] + 420)) - 40, yb[1] + 420, 0, 120, 'Rail'), (float(MEAN(yb[2] - 380)) + 40, yb[2] - 380, 0, 100, 'Box')]
    V.wood_at('W1', 'деревянный дроп в чашу', float(MEAN(yb[2])) - 380, yb[2] - 650, yb[2] - 380)
    forest = [(-1150, -650, 800, 2600), (650, 1150, 3000, 5200), (-1150, -650, 6000, 8200), (650, 1150, 8600, V.finish_y + 200)]
    V.beacons = []
    V.hero = (float(MEAN(yb[1])), yb[1] - 300, -1, 'чаша 2 после хафпайпа')
    V.concept = ['Извилистая лощина (меандр ±330)', '3 чаши-квотерпайпа h 22–24 + хафпайп 1500 st',
                 'Могул-линия 1150 st + side-hits', 'В конце стол и обрыв-финал']
    return V, forest
