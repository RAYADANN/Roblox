# COGSWORTH — Overflow components (rank 9, tier 1), Encrypted core (Gyro with toothed gear rings + top hat)
# Read: brass + wood mantel-clock gentleman. Clock-face chest (core = clock centre), top-hat + moustache head,
# gears on pads/knees/forearms, big wind-up key on the back, gear-cluster wings.
import base
from base import D, A, G, LX
from tlib import *
from w2clib import cyl, ring, gear, grid, stripes, bands, path

THEME = {
    'name': 'cogsworth', 'core': 'gyro',
    'colors': {'Body': (0.88, 0.66, 0.22), 'Body2': (0.44, 0.23, 0.11), 'Body3': (0.97, 0.93, 0.80),
               'Body4': (0.80, 0.44, 0.22), 'Dark': (0.14, 0.10, 0.08), 'Ring1': (0.88, 0.66, 0.22), 'Ring2': (0.80, 0.44, 0.22)},
}
BR, WD, FACE, CU = 'Body', 'Body2', 'Body3', 'Body4'


def legs(p, g, R):
    base.legs(g, R, shell=WD, plate=BR, foot='block', skip=('kneecap',))
    # brass knee gear (outer side), copper steam pipe down the shin, scroll-foot trim
    gear(g, BR, (LX + 0.70, 2.00, 0.0), 0.40, 0.12, 'x', teeth=8, tl=0.12, hub=0.14, hubk=CU)
    g.b(BR, LX - 0.44, LX + 0.44, 1.80, 2.24, 0.48, 0.76)
    g.b(CU, LX - 0.18, LX + 0.18, 1.90, 2.14, 0.76, 0.84)
    cyl(g, CU, (LX + 0.10, 1.48, 0.76), 0.08, 0.74, 'y', n=6)
    g.b(BR, LX - 0.70, LX + 0.70, 0.70, 0.82, -0.90, 1.16)
    g.b(BR, LX - 0.66, LX + 0.66, 0.0, 0.10, -1.04, 1.28)
    # little pendulum on the thigh front
    g.b(BR, LX - 0.04, LX + 0.04, 2.30, 2.70, 0.66, 0.70)
    cyl(g, BR, (LX, 2.26, 0.70), 0.12, 0.06, 'z', n=8)


def torso(p, g, R):
    base.torso(g, R, shell=WD, chest=BR, belly=WD, skip=('pecs',))
    # clock face around the core bay: cream dial ring, 12 hour ticks, brass bezel, two hands
    ring(g, BR, (0.0, 4.64, 0.80), 1.10, 1.30, 0.20, 'z', n=12)
    ring(g, FACE, (0.0, 4.64, 0.74), 0.80, 1.12, 0.12, 'z', n=12)
    for k in range(12):
        a = k * math.pi / 6
        x, y = 0.96 * math.cos(a), 4.64 + 0.96 * math.sin(a)
        w = 0.05 if k % 3 else 0.08
        g.ob(D, (x, y, 0.82), (w, 0.10 if k % 3 else 0.13, 0.03), rot=(0, 0, a - math.pi / 2))
    g.taper(D, (0.0, 5.42, 0.86), (0.0, 5.80, 0.86), 0.12, 0.04, 0.04, 0.04)          # 12 o'clock arrow
    if R.at(1):
        g.neon(True, 'F', 0.86, -0.04, 0.04, 5.30, 5.40)
    # brass pec plates with gear studs, wood belly + brass buttons
    for sx in (-1, 1):
        gear(g, BR, (sx * 1.30, 5.46, 0.74), 0.26, 0.10, 'z', teeth=8, tl=0.08, hub=0.08, hubk=CU)
    g.b(BR, -0.86, 0.86, 3.30, 3.40, 0.40, 0.50)
    for y in (3.56, 3.80):
        cyl(g, BR, (0.0, y, 0.50), 0.08, 0.06, 'z', n=6)


def head(p, g, R):
    base.neck(g, R)
    # wooden mantel-clock head with brass trim + scroll top
    g.b(WD, -0.70, 0.70, 6.12, 7.10, -0.62, 0.60)
    g.b(BR, -0.76, 0.76, 6.10, 6.20, -0.68, 0.66)
    g.b(BR, -0.76, 0.76, 7.06, 7.16, -0.68, 0.66)
    for sx in (-1, 1):
        g.b(BR, sx * 0.70 - 0.06, sx * 0.70 + 0.06, 6.20, 7.06, 0.56, 0.68)
    # face plate: cream oval with glowing eyes + brass moustache
    g.b(FACE, -0.54, 0.54, 6.34, 6.98, 0.60, 0.66)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.14, sx * 0.42))
        g.b(D, x0 - 0.03, x1 + 0.03, 6.66, 6.90, 0.64, 0.70)
        g.b('Eyes', x0, x1, 6.70, 6.86, 0.66, 0.74)
        g.st(BR, (sx * 0.04, 6.50, 0.70), (sx * 0.46, 6.60, 0.70), 0.14, 0.08)       # moustache
        g.st(BR, (sx * 0.44, 6.60, 0.70), (sx * 0.56, 6.74, 0.70), 0.10, 0.08)
    g.b(D, -0.18, 0.18, 6.38, 6.44, 0.64, 0.70)
    # top hat
    g.b(D, -0.66, 0.66, 7.16, 7.24, -0.56, 0.52)
    g.b(D, -0.42, 0.42, 7.24, 7.90, -0.36, 0.32)
    g.b(CU, -0.44, 0.44, 7.30, 7.42, -0.38, 0.34)
    g.b(D, -0.46, 0.46, 7.86, 7.96, -0.40, 0.36)
    gear(g, BR, (0.30, 7.38, 0.36), 0.14, 0.06, 'z', teeth=6, tl=0.06)
    # side winding knobs
    for sx in (-1, 1):
        cyl(g, BR, (sx * 0.80, 6.62, 0.0), 0.18, 0.14, 'x', n=8)
        cyl(g, CU, (sx * 0.90, 6.62, 0.0), 0.08, 0.10, 'x', n=6)
    g.neon(R.at(1), 'F', 0.66, -0.40, 0.40, 6.28, 6.30)
    g.vent('K', -0.62, -0.40, 0.40, 6.40, 6.90, 3, back=G if R.at(1) else D)


def arms(p, g, R):
    base.arms(g, R, shell=WD, gaunt=BR, skip=('gauntside', 'gauntfront'))
    # forearm: wood bands + a big outer gear + copper piston pipe; brass knuckles
    g.b(WD, 1.42, 2.76, 3.60, 3.80, -0.64, 0.64)
    g.b(WD, 1.42, 2.76, 3.00, 3.20, -0.64, 0.64)
    gear(g, CU, (2.86, 3.40, 0.0), 0.44, 0.12, 'x', teeth=9, tl=0.12, hub=0.15, hubk=BR)
    gear(g, BR, (2.94, 3.84, -0.48), 0.20, 0.08, 'x', teeth=6, tl=0.08)
    cyl(g, CU, (2.10, 3.40, 0.68), 0.09, 1.00, 'y', n=6)
    g.f(FACE, 'F', 0.62, 1.60, 1.90, 3.24, 3.56, 0, 0.04)
    g.f(D, 'F', 0.66, 1.74, 1.76, 3.30, 3.50, 0, 0.02, flat=True)
    g.neon(R.at(1), 'F', 0.66, 2.30, 2.56, 3.38, 3.42)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WD, layers=2, skip=('side',))
    g.b(BR, 1.20, 2.86, 5.62, 5.72, -0.78, 0.78)
    g.b(BR, 1.34, 2.72, 6.36, 6.44, -0.64, 0.64)
    # big gear standing on the pad (facing out) + small meshing gear
    gear(g, BR, (2.04, 7.00, 0.10), 0.50, 0.16, 'z', teeth=10, tl=0.10, hub=0.16, hubk=CU, holes=4)
    gear(g, CU, (2.64, 6.98, -0.30), 0.26, 0.12, 'z', teeth=7, tl=0.09, hub=0.08, hubk=BR)
    gear(g, CU, (2.96, 6.02, 0.0), 0.32, 0.10, 'x', teeth=8, tl=0.10, hub=0.10, hubk=BR)


def reactor(p, g, R):
    base.reactor(g, R, shell=WD)
    # brass boiler + giant wind-up key sticking out of the back
    cyl(g, BR, (0.0, 4.52, -1.36), 0.62, 1.30, 'y', n=8)
    cyl(g, CU, (0.0, 4.52, -1.36), 0.66, 0.12, 'y', n=8)
    cyl(g, CU, (0.0, 5.10, -1.36), 0.66, 0.08, 'y', n=8)
    cyl(g, BR, (0.0, 5.80, -1.30), 0.10, 0.70, 'z', n=6)                              # key shaft (short, fits z >= -2)
    cyl(g, BR, (0.0, 5.80, -1.00), 0.20, 0.10, 'z', n=8)
    g.b(BR, -0.12, 0.12, 5.36, 5.80, -1.48, -1.12)                                    # shaft post
    # key bow: two loops (figure-8) in the XY plane at the back
    for sx in (-1, 1):
        ring(g, BR, (sx * 0.46, 6.16, -1.66), 0.20, 0.36, 0.16, 'z', n=8)
    g.b(BR, -0.16, 0.16, 5.90, 6.42, -1.74, -1.58)
    g.b(CU, -0.08, 0.08, 6.06, 6.26, -1.76, -1.56)
    if R.at(1):
        for sx in (-1, 1):
            cyl(g, G, (sx * 0.46, 6.16, -1.66), 0.18, 0.04, 'z', n=8)
    # pressure gauge
    cyl(g, FACE, (0.50, 4.10, -1.98), 0.20, 0.04, 'z', n=8)
    g.b(D, 0.49, 0.62, 4.08, 4.12, -2.0, -1.99)


def wings(p, g, R):
    base.wing_root(g, R)
    # gear cluster fanning out: big + medium + small meshing gears, copper pipe
    gear(g, BR, (1.90, 6.30, -1.70), 0.70, 0.16, 'z', teeth=12, tl=0.14, hub=0.20, hubk=CU, holes=5)
    gear(g, CU, (2.90, 5.50, -1.74), 0.44, 0.14, 'z', teeth=9, tl=0.12, hub=0.13, hubk=BR, rot=0.2)
    gear(g, BR, (1.70, 5.00, -1.78), 0.30, 0.12, 'z', teeth=7, tl=0.10, hub=0.09, hubk=CU)
    g.b(WD, 1.00, 1.90, 6.20, 6.40, -1.66, -1.56)
    if R.at(1):
        cyl(g, G, (1.90, 6.30, -1.80), 0.12, 0.04, 'z', n=8)
        cyl(g, G, (2.90, 5.50, -1.84), 0.08, 0.04, 'z', n=8)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # clock dial heart
        cyl(g, FACE, (0, 0, 0), 0.44, 0.50, 'z', n=12)
        for k in range(4):
            a = k * math.pi / 2
            g.ob(D, (0.34 * math.cos(a), 0.34 * math.sin(a), 0.27), (0.04, 0.07, 0.02), rot=(0, 0, a - math.pi / 2))
        g.b(D, -0.03, 0.03, 0.0, 0.30, 0.26, 0.30); g.b(D, 0.0, 0.22, -0.03, 0.03, 0.26, 0.30)
        g.b(G, -0.06, 0.06, -0.06, 0.06, 0.25, 0.31)
    corebase.gyro(g, R, body=BR, heart=heart, skip=('top',))
    # top hat topper
    g.b(D, -0.56, 0.56, 1.00, 1.08, -0.46, 0.46)
    g.b(D, -0.36, 0.36, 1.08, 1.62, -0.30, 0.30)
    g.b(CU, -0.38, 0.38, 1.12, 1.22, -0.32, 0.32)
    # toothed gear rings (spin)
    g.ring('Ring1', 0.90, 0.12, 0.14, n=12)
    for k in range(12):
        a = k * math.pi / 6
        g.ob('Ring1', (1.02 * math.cos(a), 1.02 * math.sin(a), 0.0), (0.08, 0.07, 0.07), rot=(0, 0, a))
    g.ring('Ring2', 0.64, 0.08, 0.10, n=8)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        g.ob('Ring2', (0.72 * math.cos(a), 0.72 * math.sin(a), 0.0), (0.06, 0.05, 0.05), rot=(0, 0, a))
