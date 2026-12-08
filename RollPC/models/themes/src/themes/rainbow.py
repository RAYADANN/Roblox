# RAINBOW — Fatal Error components (rank 16, tier 2), Exploit core (Gyro holding a rainbow on a cloud)
# Read: RAINBOW + CLOUDS — white puffy clouds, red / yellow / blue rainbow bands, a pot of gold.
# Head = cloud-puff helmet with a rainbow crest arching over the top; pads = rain clouds with blue raindrops;
# legs = striped rainbow socks + cloud boots; forearms = rainbow-ringed bracers with cloud cuffs; chest = rainbow
# over the core bay with clouds at its ends; back = big rainbow over a pot of gold; wings = quarter-arc rainbow
# ribbons ending in clouds. Tier 2.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc
from w4llib import cyl, ball, rbox, sector, arcband, cloud, star5

THEME = {
    'name': 'rainbow', 'core': 'gyro',
    'colors': {'Body': (0.97, 0.97, 1.00), 'Body2': (0.93, 0.22, 0.26), 'Body3': (1.00, 0.80, 0.18),
               'Body4': (0.22, 0.56, 0.96), 'Dark': (0.24, 0.22, 0.38), 'Ring1': (0.93, 0.22, 0.26), 'Ring2': (0.22, 0.56, 0.96)},
}
WH, RED, YEL, BLU = 'Body', 'Body2', 'Body3', 'Body4'
BANDS = (RED, YEL, BLU)
PI = math.pi


def stripes(g, cx, cz, r, y0, h, rz=None):
    """three stacked rainbow rings around a column"""
    for i, k in enumerate(BANDS):
        octcol(g, k, cx, cz, r, y0 + (2 - i) * h, y0 + (3 - i) * h, rz=rz)


def drop(g, c, s=1.0, kind=BLU):
    x, y, z = c
    g.hull(kind, [(x, y + 0.20 * s, z)] + [(x + 0.09 * s * math.cos(a), y - 0.02 * s, z + 0.09 * s * math.sin(a)) for a in [i * PI / 3 for i in range(6)]])
    ball(g, kind, (x, y - 0.06 * s, z), 0.09 * s, n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # rainbow sock
        octcol(g, WH, LX, 0.0, 0.56, 1.10, 1.86)
        stripes(g, LX, 0.0, 0.60, 1.18, 0.20)
        g.neon(R.at(2), 'S', LX + 0.62, -0.06, 0.06, 1.20, 1.76, t=0.03)

    def foot(g, R):                                                                  # cloud boot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.14, -0.80, 1.10)
        rbox(g, WH, LX - 0.58, LX + 0.58, 0.14, 0.70, -0.74, 0.96, c=0.16)
        for (x, y, z, r) in ((LX + 0.40, 0.56, 0.62, 0.30), (LX - 0.40, 0.56, 0.62, 0.30), (LX, 0.62, 0.86, 0.32),
                             (LX + 0.52, 0.66, -0.20, 0.30), (LX - 0.10, 0.82, 0.30, 0.30), (LX, 0.60, -0.62, 0.28)):
            ball(g, WH, (x, y, z), r, n=8)
        g.neon(R.at(1), 'S', LX + 0.60, -0.50, 0.50, 0.24, 0.28, t=0.03)

    def knee(g, R):                                                                  # small rainbow on the knee
        arcband(g, BANDS, (LX, 1.92, 0.0), 0.12, 0.40, 0.0, PI, 0.46, 0.58, n=6)
        ball(g, WH, (LX - 0.34, 1.94, 0.56), 0.13, n=6)
        ball(g, WH, (LX + 0.34, 1.94, 0.56), 0.13, n=6)

    def thigh(g, R):
        for i, k in enumerate(BANDS):
            g.f(k, 'S', LX + 0.58, -0.46, 0.46, 2.26 + i * 0.13, 2.36 + i * 0.13, 0, 0.05)
    leg(g, R, thigh=WH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=BLU, skip=('pecs',))
    for sx in (-1, 1):
        g.b(WH, *sorted((sx * 0.72, sx * 1.44)), 4.66, 5.62, 0.62, 0.72)
    arcband(g, BANDS, (0.0, 4.26, 0.0), 0.80, 1.38, 0.0, PI, 0.72, 0.86, n=10)        # rainbow over the core bay
    for sx in (-1, 1):
        cloud(g, WH, (sx * 1.10, 4.20, 0.86), 0.24, seed=3 + sx, n=3)
    if R.at(2):
        for sx in (-1, 1):
            star5(g, G, (sx * 0.30, 5.56, 0.74), 0.12, 0.03)
    g.neon(R.at(1), 'F', 0.86, -0.04, 0.04, 5.66, 5.70, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, WH, -0.70, 0.70, 6.12, 7.24, -0.62, 0.60, c=0.20)                         # cloud helmet
    for (x, y, z, r) in ((-0.48, 7.18, 0.20, 0.32), (0.48, 7.18, 0.20, 0.32), (0.0, 7.30, 0.26, 0.36), (-0.52, 7.10, -0.36, 0.30),
                         (0.52, 7.10, -0.36, 0.30), (0.0, 7.26, -0.30, 0.34), (-0.74, 6.72, 0.0, 0.26), (0.74, 6.72, 0.0, 0.26)):
        ball(g, WH, (x, y, z), r, n=8)
    g.b(D, -0.56, 0.56, 6.48, 6.88, 0.58, 0.66)                                       # visor
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.14, sx * 0.46)), 6.56, 6.80, 0.64, 0.70)
    g.b(BLU, -0.34, 0.34, 6.26, 6.32, 0.58, 0.64)                                     # smile
    for sx in (-1, 1):
        g.b(BLU, *sorted((sx * 0.34, sx * 0.44)), 6.30, 6.38, 0.58, 0.64)
    # rainbow crest arching ear to ear over the top
    arcband(g, BANDS, (0.0, 6.92, -0.02), 0.86, 1.24, 0.0, PI, -0.12, 0.10, n=12)
    for sx in (-1, 1):
        cloud(g, WH, (sx * 1.06, 6.92, -0.01), 0.20, plane='zy', seed=5 + sx, n=3)
    if R.at(2):
        star5(g, G, (0.0, 8.06, -0.01), 0.10, 0.04)
    g.neon(R.at(1), 'F', 0.66, -0.50, 0.50, 6.44, 6.47, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                                  # rainbow-ringed bracer
        octcol(g, WH, 2.09, 0.0, 0.58, 2.84, 3.96)
        stripes(g, 2.09, 0.0, 0.64, 3.06, 0.22)
        g.neon(R.at(2), 'S', 2.74, -0.06, 0.06, 3.06, 3.70, t=0.03)

    def upper(g, R):
        cloud(g, WH, (2.0, 4.74, 0.0), 0.30, plane='zy', seed=11, n=3)

    def fist(g, R):
        for (z, r) in ((-0.40, 0.24), (0.0, 0.28), (0.40, 0.24)):                       # cloud cuff
            ball(g, WH, (2.09 + 0.50, 2.80, z), r, n=6)
            ball(g, WH, (2.09 - 0.50, 2.80, z), r, n=6)
        block_fist(g, R, shell=WH, knuckle=YEL, palm=D)
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=1, skip=('front', 'side', 'crest', 'back'))
    # big rain cloud sitting on the pad + raindrops falling off the outer edge
    for (x, y, z, r) in ((1.70, 6.62, 0.30, 0.46), (2.30, 6.66, -0.20, 0.50), (1.70, 6.56, -0.42, 0.40), (2.46, 6.54, 0.42, 0.40),
                         (2.04, 6.96, 0.0, 0.50), (2.80, 6.30, 0.0, 0.36)):
        ball(g, WH, (x, y, z), r, n=8)
    g.b(D, 1.30, 2.86, 6.10, 6.30, -0.70, 0.70)
    for i, (z, y) in enumerate(((-0.40, 5.70), (0.10, 5.50), (0.50, 5.78))):
        drop(g, (3.10, y, z), s=1.2 if i == 1 else 1.0)
    if R.at(2):
        for z in (-0.30, 0.30):
            g.b(G, 3.02, 3.05, 5.90, 6.20, z - 0.03, z + 0.03)
        star5(g, G, (2.04, 7.50, 0.0), 0.11, 0.04)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.66, 5.68, 5.72, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    # big rainbow on the back, clouds at both feet, pot of gold underneath
    arcband(g, BANDS, (0.0, 4.10, 0.0), 0.92, 1.62, 0.0, PI, -1.58, -1.42, n=12)
    for sx in (-1, 1):
        cloud(g, WH, (sx * 1.28, 4.08, -1.50), 0.30, seed=21 + sx, n=3)
    octcol(g, D, 0.0, -1.62, 0.44, 3.56, 4.08, rz=0.30)                                # pot
    octcol(g, D, 0.0, -1.62, 0.50, 4.04, 4.14, rz=0.34)
    for (x, y, r) in ((-0.22, 4.18, 0.16), (0.0, 4.24, 0.18), (0.22, 4.18, 0.16), (-0.10, 4.32, 0.12), (0.12, 4.32, 0.12)):
        ball(g, YEL, (x, y, -1.62), (r, r * 0.6, r), n=6)
    if R.at(2):
        for (x, y) in ((-0.36, 4.62), (0.40, 4.74), (0.0, 4.98)):
            star5(g, G, (x, y, -1.64), 0.10, 0.03)
    g.neon(R.at(1), 'K', -1.42, -0.80, 0.80, 3.70, 3.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.74
    # quarter-arc rainbow ribbon sweeping up and out from the root
    arcband(g, BANDS, (1.00, 4.70, 0.0), 1.14, 2.16, 0.17, 1.66, z - 0.06, z + 0.06, n=10)
    rbox(g, WH, 0.90, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)
    cloud(g, WH, (2.80, 4.98, z), 0.26, seed=31, n=4)                                   # cloud at the tip
    cloud(g, WH, (1.00, 7.00, z), 0.22, seed=32, n=3)
    if R.at(2):
        for (x, y) in ((2.30, 6.50), (2.90, 5.80), (1.70, 7.20)):
            star5(g, G, (x, y, z - 0.08), 0.10, 0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                   # rainbow on a cloud
        arcband(g, BANDS, (0.0, -0.18, 0.08), 0.26, 0.62, 0.0, PI, -0.10, 0.10, n=8)
        cloud(g, WH, (-0.48, -0.22, 0.10), 0.16, seed=41, n=3)
        cloud(g, WH, (0.48, -0.22, 0.10), 0.16, seed=42, n=3)
        star5(g, 'Glow', (0.0, 0.0, 0.14), 0.14, 0.05)
    corebase.gyro(g, R, body=WH, heart=heart)
    corebase.gyro_rings(g, R)
