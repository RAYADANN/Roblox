"""V3 «PLATEAUS & CLIFFS» — лестница плато: широкие полки 13–15° и между ними уступы-обрывы 35–60 на всю ширину
(посадочный склон 34–36°, объезд по пандусам), side-hits по краям полок, короткие спайны-гребни, 3 больших обрыва."""
import numpy as np
from gen5 import Map, smoothstep


def bump(x, c, r):
    return smoothstep(1 - np.abs(x - c) / r)


def zone(c, half=140, fall=170):
    return lambda x: smoothstep(1 - (np.abs(x - c) - half) / fall)


def build():
    V = Map('V3', 'V3 «PLATEAUS & CLIFFS» — плато, обрывы, side-hits', seed=59, bowl=0.00006, edge=960,
            meander=lambda y: 60 * np.sin(y / 2100 + 2.0),
            warp=lambda x: 80 * np.sin(x / 520 + 0.4) + 25 * np.sin(x / 170))
    V.profile([
        ('flat', 650), ('ease', 260, 3, 17),
        ('roll', 800, 17, 4, 240),
        ('step', 40, 70, 35, 200, 14, lambda x: 1 - bump(x, -720, 150) - bump(x, 700, 150), 'Обрыв 1'),
        ('slope', 750, 14),
        ('step', 55, 72, 36, 230, 14, lambda x: 1 - bump(x, 0, 130), 'Обрыв 2'),
        ('slope', 500, 15),
        ('giant', 110, 15, 320, zone(-380), 'J1'),
        ('slope', 600, 14),
        ('step', 35, 68, 34, 180, 14, lambda x: 1 - bump(x, -650, 140) - bump(x, 650, 140), 'Обрыв 3'),
        ('slope', 650, 15),
        ('giant', 150, 15, 320, zone(400), 'J2'),
        ('slope', 550, 14),
        ('step', 60, 72, 36, 240, 14, lambda x: 1 - bump(x, -350, 120) - bump(x, 760, 120), 'Обрыв 4'),
        ('slope', 450, 15),
        ('giant', 220, 13, 320, zone(0, 230), 'J3'),
        ('ease', 300, 13, 3), ('flat', 1600),
    ])
    E = {ev['name']: ev for ev in V.events}
    V.base()
    y1, y2, y3, y4 = (E[f'Обрыв {i}']['y'] for i in (1, 2, 3, 4))
    yJ1, eJ1 = E['J1']['y'], E['J1']['yend']
    yJ2, eJ2 = E['J2']['y'], E['J2']['yend']
    yJ3, eJ3 = E['J3']['y'], E['J3']['yend']
    V.finish_y = eJ3 + 420
    V.area(-420, 420, -820, -120, float(V.E(-200)), soft=200)
    # ---------- side-hits: борта на краях полос внутри плато (h 14–20), полка сверху — вылет вбок на соседнее плато-поле
    def sh(x, ya, yb, side, h=18):
        V.bank([(x, ya), (x + 15 * side, (ya + yb) / 2), (x, yb)], side=side, h=h, R=22, a=60, inner=0, deck=16, back=28, ramp=90, kind='bank')
    plates = [(300, y1 - 80), (y1 + 300, y2 - 80), (y2 + 300, yJ1 - 60), (eJ1 + 40, y3 - 80), (y3 + 260, yJ2 - 60), (eJ2 + 40, y4 - 80), (y4 + 300, yJ3 - 60)]
    for i, (ya, yb) in enumerate(plates):
        if yb - ya < 250:
            continue
        # side-hits у полос ±300 (с внешней стороны), чередуются
        if i % 2 == 0:
            sh(-300, ya + 40, yb - 40, +1, 16)
            sh(300, ya + 40, yb - 40, -1, 16)
        else:
            sh(-560, ya + 40, yb - 40, -1, 18)
            sh(560, ya + 40, yb - 40, +1, 18)
        # короткий гребень-спайн по центру полки (перелёт поперёк)
        if i in (1, 3, 5):
            V.spine([(-120, ya + 60), (120, yb - 60)], h=16, ramp=100)
    # ---------- борта по краям
    for (ya, yb, h) in ((300, yJ1 - 80, 18), (eJ1 + 40, yJ2 - 60, 20), (eJ2 + 40, yJ3 - 60, 20), (eJ3 - 600, V.finish_y - 100, 18)):
        V.bank([(-880, ya), (-905, (ya + yb) / 2), (-880, yb)], side=+1, h=h)
        V.bank([(880, ya), (905, (ya + yb) / 2), (880, yb)], side=-1, h=h)
    V.finalize()
    V.giant('J1', -380, 'J1', name='Обрыв-перелёт')
    V.giant('J2', 400, 'J2', name='Большой обрыв')
    V.giant('J3', 0, 'J3', name='ФИНАЛ', hw=230)
    V.line('Главная', 'green', [(0, 30), (0, y1 - 200), (40, y2 - 300), (-200, y2 + 300), (-380, yJ1), (-360, eJ1), (-100, y3 - 300), (100, y3 + 300),
                                (400, yJ2), (380, eJ2), (100, y4 - 200), (0, y4 + 250), (0, yJ3), (0, eJ3), (0, V.finish_y)], main=True)
    V.line('Левая', 'blue', [(-450, 30), (-430, y1), (-420, y2 - 200), (-600, y2 + 300), (-640, eJ1 - 200), (-600, y3), (-420, yJ2), (-500, y4),
                             (-420, eJ3), (-420, V.finish_y - 100)])
    V.line('Правая', 'blue', [(450, 30), (430, y1), (420, y2), (300, yJ1), (420, y3), (650, yJ2 + 200), (600, y4 + 300), (420, eJ3), (420, V.finish_y - 100)])
    V.line('Левый край', 'red', [(-790, 60), (-780, y1), (-800, y2), (-780, y3), (-790, y4), (-700, V.finish_y - 100)])
    V.line('Правый край', 'red', [(790, 60), (780, y1), (800, y2), (780, y3), (790, y4), (700, V.finish_y - 100)])
    for (x, d, ln) in ((-790, 'red', 'LeftEdge'), (-450, 'blue', 'Left'), (0, 'green', 'Center'), (450, 'blue', 'Right'), (790, 'red', 'RightEdge')):
        V.marks.append(dict(kind='dropin', x=x, y=30, diff=d, line=ln))
    V.marks.append(dict(kind='finish', x=0, y=V.finish_y))
    V.rail_specs = [(150, 600, 0, 100, 'Rail'), (-150, y2 + 420, 0, 90, 'Box'), (620, y3 + 360, 0, 100, 'Rail'), (-300, y4 + 330, 0, 90, 'Box')]
    forest = [(-1000, -650, y1 + 200, y2 - 100), (650, 1000, y2 + 200, y3 - 100), (-1000, -650, y3 + 200, y4 - 100), (-1100, -700, eJ3 - 600, V.finish_y + 200),
              (700, 1100, eJ3 - 600, V.finish_y + 200)]
    V.beacons = [(x, y) for y in range(500, int(V.finish_y) - 200, 300) for x in (-930, 930)]
    return V, forest
