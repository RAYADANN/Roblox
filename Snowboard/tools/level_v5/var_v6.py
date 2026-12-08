"""V6 «SUNSET PINES» (level-v5b, Daniil 10.11 23:26–23:28): стены-спайны МЕЖДУ линиями, как борта вдоль главной C.
Замер бортов C (83 разреза вдоль главной): кромка p25 55 / медиана 80 st, стенка 73°, переход ≈60 st до кромки.
Daniil: «не сильно высокие, как трамплины» → спайн h 54–66 по штампу (после сглаживания на местности 48–60, как нижняя четверть бортов C), R 26, грани 68°, гребень скруглён.
5 линий через 410 st (0, ±410, ±800), между соседними — спайн (x ±205, ±605) с разрывами-переездами ≈220 st,
разрывы соседних спайнов сдвинуты. По краям борта-квотерпайпы h 44. Профиль (волны, 2 дропа, 4 больших прыжка) — от V1.
Тема: закатный хвойный лес с домиками — густой лес по краям и рощи, тёплые огни (свет и домики — в Luau-шаге theme)."""
import numpy as np
from gen5 import Map, smoothstep


def bump(x, c, r):
    return smoothstep(1 - np.abs(x - c) / r)


def zone(c, half=140, fall=170):
    return lambda x: smoothstep(1 - (np.abs(x - c) - half) / fall)


SP_X = (-605, -205, 205, 605)
LN_X = (-800, -410, 0, 410, 800)


def build():
    V = Map('V6', 'V6 «SUNSET PINES» — спайны между линиями, закатный лес', seed=37, bowl=0.00006, edge=960,
            meander=lambda y: 0 * y, warp=lambda x: 30 * np.sin(x / 420 + 0.7) + 10 * np.sin(x / 170))
    V.profile([
        ('flat', 650), ('ease', 260, 3, 20),
        ('roll', 1100, 20, 5, 260),
        ('step', 28, 62, 33, 150, 18, lambda x: 1 - bump(x, -700, 140) - bump(x, 620, 140), 'Уступ 1'),
        ('slope', 900, 18),
        ('giant', 110, 19, 340, zone(0), 'J1'),
        ('roll', 900, 20, 5, 280),
        ('step', 45, 66, 34, 190, 17, lambda x: 1 - bump(x, -820, 150) - bump(x, 0, 120), 'Уступ 2'),
        ('slope', 800, 17),
        ('giant', 130, 19, 340, zone(-410), 'J2'),
        ('roll', 600, 20, 5, 240), ('slope', 300, 19),
        ('giant', 150, 18, 340, zone(410), 'J3'),
        ('slope', 500, 18),
        ('giant', 230, 14, 340, zone(0, 220), 'J4'),
        ('ease', 300, 14, 3), ('flat', 1600),
    ])
    E = {ev['name']: ev for ev in V.events}
    V.base(noise_amp=14.0)
    eJ4 = E['J4']['yend']
    V.finish_y = eJ4 + 420
    V.area(-420, 420, -820, -120, float(V.E(-200)), soft=200)
    # ---------- свободные участки для каждого спайна: дропы на всю ширину — всегда разрыв; большой прыжок — только если спайн в его окне по x
    GZ = {'J1': (0, 140 + 170), 'J2': (-410, 140 + 170), 'J3': (410, 140 + 170), 'J4': (0, 220 + 170)}
    def free_for(xs):
        busy = []
        for ev in V.events:
            if ev['kind'] == 'step':
                busy.append((ev['y'] - 170, ev['y'] + ev['D'] / np.tan(np.radians(ev['face'])) + 210))
            elif abs(xs - GZ[ev['name']][0]) < GZ[ev['name']][1] + 60:
                busy.append((ev['y'] - 260, ev['yend'] + 90))
        busy.append((V.finish_y - 520, 1e9))
        out, y = [], 380.0
        for (b0, b1) in sorted(busy):
            if b0 - y > 300:
                out.append((y, b0))
            y = max(y, b1)
        return out
    V.free = {xs: free_for(xs) for xs in SP_X + (-880, 880)}
    # ---------- спайны между линиями: сегменты 700–1300 st, разрывы-переезды ≈220 st, разрывы соседних сдвинуты
    rng = np.random.default_rng(7)
    V.spines = []
    for j, xs in enumerate(SP_X):
        for (y0, y1) in V.free[xs]:
            yy = y0 + (200 if j % 2 else 0)
            while yy < y1 - 300:
                L = float(rng.uniform(700, 1300))
                ye = min(yy + L, y1)
                if y1 - ye < 300:
                    ye = y1
                if ye - yy < 300:
                    break
                n = max(2, int((ye - yy) / 350) + 1)
                pts = [(xs + 22 * np.sin(q / 500 + j), q) for q in np.linspace(yy, ye, n)]
                h = float(rng.uniform(54, 66))
                V.spine(pts, h=h, R=26, a=68, ramp=130, name=f'Spine{j + 1}')
                V.spines.append((xs, yy, ye, h))
                yy = ye + 220
    # ---------- борта по краям (квотерпайпы лицом к центру, как у главной C, но ниже)
    for sd, x in ((+1, -880), (-1, 880)):
        for (y0, y1) in V.free[x]:
            V.bank([(x, y0), (x - 15 * sd, (y0 + y1) / 2), (x, y1)], side=sd, h=44, R=26, a=66, deck=26, ramp=150)
    V.finalize()
    # ---------- большие прыжки (кикер XL на кромке обрыва)
    V.giant('J1', 0, 'J1', name='Над лесом')
    V.giant('J2', -410, 'J2', name='Левый обрыв')
    V.giant('J3', 410, 'J3', name='Правый обрыв')
    V.giant('J4', 0, 'J4', name='ФИНАЛ', hw=220)
    # ---------- линии (прямые полосы между спайнами)
    yend = V.finish_y - 60
    V.line('Главная', 'green', [(0, 30), (0, 3000), (0, 6000), (0, 9000), (0, V.finish_y)], main=True)
    V.line('Левая', 'blue', [(-410, 30), (-410, 4000), (-410, 8000), (-380, yend)])
    V.line('Правая', 'blue', [(410, 30), (410, 4000), (410, 8000), (380, yend)])
    V.line('Левый борт', 'red', [(-800, 60), (-800, 4000), (-800, 8000), (-720, yend)])
    V.line('Правый борт', 'red', [(800, 60), (800, 4000), (800, 8000), (720, yend)])
    for (x, d, ln) in ((-800, 'red', 'LeftBank'), (-410, 'blue', 'Left'), (0, 'green', 'Center'), (410, 'blue', 'Right'), (800, 'red', 'RightBank')):
        V.marks.append(dict(kind='dropin', x=x, y=30, diff=d, line=ln))
    V.marks.append(dict(kind='finish', x=0, y=V.finish_y))
    V.rail_specs = [(-100, 800, 0, 90, 'Box'), (100, E['J1']['yend'] + 300, 0, 110, 'Rail'), (-510, E['J2']['yend'] + 400, 0, 100, 'Rail'),
                    (300, V.finish_y - 350, 0, 90, 'Box')]
    yJ1 = E['J1']['y']
    forest = [(-1300, -930, 0, V.finish_y + 300), (930, 1300, 0, V.finish_y + 300),
              (-1100, -700, eJ4 - 600, V.finish_y + 200), (700, 1100, eJ4 - 600, V.finish_y + 200),
              (-260, 260, yJ1 - 900, yJ1 - 420)]
    V.beacons = [(x, y) for y in range(500, int(V.finish_y) - 200, 300) for x in (-940, 940)]
    return V, forest
