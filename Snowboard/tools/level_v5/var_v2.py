"""V2 «BERMS & PIPES» — поток: две змейки берм (h 16–20) переплетаются и пересекаются, 2 мини-пайпа (стенки 20, низкие —
из них вылетаешь на открытый склон), квотерпайп-борт вдоль линии, ступени-дропы, 3 больших обрыва."""
import numpy as np
from gen5 import Map, smoothstep


def bump(x, c, r):
    return smoothstep(1 - np.abs(x - c) / r)


def zone(c, half=140, fall=170):
    return lambda x: smoothstep(1 - (np.abs(x - c) - half) / fall)


def snake(xc, amp, lam, y0, y1, ph=0.0, step=40.0):
    ys = np.arange(y0, y1 + 1, step)
    return [(xc + amp * np.sin(2 * np.pi * (y - y0) / lam + ph), y) for y in ys]


def berms(V, xc, amp, lam, y0, y1, ph=0.0, h=18, inner=26):
    """бермы на внешней стороне каждого поворота змейки"""
    # пики синуса: фаза = π/2 + kπ
    k0 = int(np.floor(((0 - ph) / np.pi) - 1))
    for k in range(k0, k0 + 200):
        phase = np.pi / 2 + k * np.pi
        yc = y0 + (phase - ph) * lam / (2 * np.pi)
        if yc < y0 + lam * 0.15:
            continue
        if yc > y1 - lam * 0.15:
            break
        ys = np.linspace(yc - lam * 0.2, yc + lam * 0.2, 9)
        pts = [(xc + amp * np.sin(2 * np.pi * (y - y0) / lam + ph), y) for y in ys]
        top = np.sin(phase) > 0      # пик x+ → наружу x+ → side −1
        V.bank(pts, side=-1 if top else +1, h=h, R=24, a=56, inner=inner, deck=18, back=26, ramp=70, kind='berm')


def build():
    V = Map('V2', 'V2 «BERMS & PIPES» — бермы, мини-пайпы, ступени', seed=47, bowl=0.00008, edge=960,
            meander=lambda y: 90 * np.sin(y / 1500 + 1.3))
    V.profile([
        ('flat', 650), ('ease', 260, 3, 19),
        ('slope', 500, 19),
        ('slope', 1250, 17),                                                    # пайп A
        ('step', 30, 64, 33, 150, 18, lambda x: 1 - bump(x, -650, 150) - bump(x, 650, 150), 'Уступ 1'),
        ('slope', 450, 18),
        ('giant', 110, 19, 340, zone(-450), 'J1'),
        ('slope', 1500, 19),                                                    # поле берм
        ('step', 38, 66, 34, 170, 18, lambda x: 1 - bump(x, 0, 130), 'Уступ 2'),
        ('slope', 400, 18),
        ('giant', 140, 19, 340, zone(450), 'J2'),
        ('slope', 1150, 18),                                                    # пайп B + борт
        ('step', 26, 62, 33, 140, 18, lambda x: 1 - bump(x, -300, 140) - bump(x, 500, 140), 'Уступ 3'),
        ('slope', 380, 18),
        ('giant', 220, 14, 340, zone(0, 220), 'J3'),
        ('ease', 300, 14, 3), ('flat', 1600),
    ])
    E = {ev['name']: ev for ev in V.events}
    V.base()
    yS1, yS2, yS3 = E['Уступ 1']['y'], E['Уступ 2']['y'], E['Уступ 3']['y']
    yJ1, eJ1 = E['J1']['y'], E['J1']['yend']
    yJ2, eJ2 = E['J2']['y'], E['J2']['yend']
    yJ3, eJ3 = E['J3']['y'], E['J3']['yend']
    V.finish_y = eJ3 + 420
    V.area(-420, 420, -820, -120, float(V.E(-200)), soft=200)
    # ---------- пайп A: мини-пайп по центру (стенки 20, дно 70), над стенками — полки, наружу откос-«хип»
    pA = [(0, 520), (-60, 900), (40, 1300), (-20, 1700), (10, yS1 - 120)]
    V.pipe(pA, h=20, R=26, a=72, flat=70, deck=20, name='Мини-пайп A')
    # параллельные спайны слева/справа — перелёт из пайпа на соседние линии
    V.spine([(-420, 700), (-400, 1200), (-440, yS1 - 140)], h=18)
    V.spine([(420, 650), (440, 1150), (400, yS1 - 160)], h=18)
    # ---------- поле берм: две змейки (левая и правая), пересекаются в центре каждые ~1.6 полуволны
    yb0, yb1 = eJ1 + 40, yS2 - 120
    lam = 900.0
    berms(V, -340, 220, lam, yb0, yb1, ph=0.0, h=18)
    berms(V, 340, 220, lam, yb0, yb1, ph=np.pi, h=18)
    # ---------- пайп B (левее) + квотерпайп-борт вдоль правой линии
    pB = [(-300, eJ2 + 60), (-260, eJ2 + 450), (-330, eJ2 + 850), (-280, yS3 - 120)]
    V.pipe(pB, h=22, R=26, a=72, flat=80, deck=20, name='Мини-пайп B')
    V.bank([(560, eJ2 + 80), (600, (eJ2 + yS3) / 2), (560, yS3 - 100)], side=-1, h=22, R=26, a=64, inner=40)
    V.spine([(150, eJ2 + 150), (180, yS3 - 140)], h=16)
    # перед J3 — короткие хипы
    V.spine([(-520, yS3 + 180), (-300, yJ3 - 60)], h=16, ramp=100)
    V.spine([(560, yS3 + 160), (360, yJ3 - 60)], h=16, ramp=100)
    # ---------- борта по краям
    for (y0, y1, h) in ((300, yJ1 - 80, 18), (eJ1 + 40, yJ2 - 60, 20), (eJ2 + 40, yJ3 - 60, 20), (eJ3 - 600, V.finish_y - 100, 18)):
        V.bank([(-880, y0), (-905, (y0 + y1) / 2), (-880, y1)], side=+1, h=h)
        V.bank([(880, y0), (905, (y0 + y1) / 2), (880, y1)], side=-1, h=h)
    V.finalize()
    V.giant('J1', -450, 'J1', name='Обрыв над змейкой')
    V.giant('J2', 450, 'J2', name='Правый обрыв')
    V.giant('J3', 0, 'J3', name='ФИНАЛ', hw=220)
    # ---------- линии
    snL = snake(-340, 220, lam, yb0, yb1, 0.0, 30)
    snR = snake(340, 220, lam, yb0, yb1, np.pi, 30)
    V.line('Главная (пайпы)', 'green', [(0, 30), (0, 520)] + pA[1:] + [(-80, yS1 + 200), (-300, yJ1 - 200), (-450, yJ1), (-420, eJ1)]
           + snL[::4] + [(-150, yS2 + 200), (300, yJ2 - 150), (450, yJ2), (300, eJ2)] + [(-280, eJ2 + 450), (-330, eJ2 + 850), (-280, yS3 - 120)]
           + [(-120, yS3 + 300), (0, yJ3), (0, eJ3), (0, V.finish_y)], main=True)
    V.line('Змейка R', 'blue', [(450, 30), (430, 1200), (450, yS1), (300, yJ1 + 200), (260, eJ1)] + snR[::4] + [(380, yS2 + 200), (560, eJ2 + 300),
           (600, yS3), (420, eJ3 - 200), (380, V.finish_y - 100)])
    V.line('Левый край', 'red', [(-780, 60), (-780, 1500), (-700, yS1), (-650, eJ1 + 200), (-760, yS2), (-760, eJ2 + 500), (-640, yJ3),
                                 (-700, V.finish_y - 100)])
    V.line('Правый край', 'red', [(780, 60), (760, 1500), (720, yS1), (760, yJ2 - 400), (800, eJ2 + 400), (760, yS3), (700, V.finish_y - 100)])
    for (x, d, ln) in ((-780, 'red', 'LeftEdge'), (0, 'green', 'Pipe'), (450, 'blue', 'Snake'), (780, 'red', 'RightEdge')):
        V.marks.append(dict(kind='dropin', x=x, y=30, diff=d, line=ln))
    V.marks.append(dict(kind='finish', x=0, y=V.finish_y))
    V.rail_specs = [(-620, 900, 0, 100, 'Rail'), (650, yS1 + 300, 0, 90, 'Box'), (0, yS2 + 260, 0, 110, 'Rail'), (-560, V.finish_y - 400, 0, 90, 'Box')]
    forest = [(-1000, -650, yJ1 - 300, yS2 - 200), (600, 1000, yS1 + 100, yJ2), (-120, 160, yS2 + 400, yJ2 - 150), (-1100, -700, eJ3 - 600, V.finish_y + 200),
              (700, 1100, eJ3 - 600, V.finish_y + 200)]
    V.beacons = [(x, y) for y in range(500, int(V.finish_y) - 200, 300) for x in (-930, 930)]
    return V, forest
