# GRIDLOCK — Hacked components (rank 7, tier 1), Cracked core (Gyro = tyre rings around a mini traffic light)
# Read: rush-hour traffic jam — asphalt-grey armour with yellow centre lines and white crosswalk stripes,
# TRAFFIC-LIGHT head (red/amber/green lamps under hoods), traffic-cone pads, yellow taxi-cab feet,
# red/white boom-barrier forearms, a pile-up of mini cars on the back, stop + warning road signs as wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc
from w2clib import cyl

THEME = {
    'name': 'gridlock', 'core': 'gyro',
    'colors': {'Body': (0.34, 0.36, 0.41), 'Body2': (1.00, 0.78, 0.08), 'Body3': (0.96, 0.96, 0.93),
               'Body4': (0.98, 0.30, 0.10), 'Dark': (0.08, 0.08, 0.10), 'Ring1': (0.13, 0.13, 0.15), 'Ring2': (1.00, 0.78, 0.08)},
}
ASP, TAXI, WH, RED = 'Body', 'Body2', 'Body3', 'Body4'
GREEN = A        # the 'go' lamp uses the rarity tint (Hacked cyan-green)


def crosswalk(g, face, pl, u0, u1, v0, v1, n, t=0.03, vertical=True):
    w = (u1 - u0) / (2 * n - 1)
    for i in range(n):
        a = u0 + 2 * i * w
        g.f(WH, face, pl, a, a + w, v0, v1, 0, t, flat=True)


def cone(g, x, y0, z, h, r):
    """traffic cone: square base + orange cone with two white reflective bands"""
    g.b(D, x - r * 1.25, x + r * 1.25, y0, y0 + 0.08, z - r * 1.25, z + r * 1.25)
    g.vcone(RED, (x, 0, z), r, r * 0.25, y0 + 0.08, y0 + h, n=6)
    for f in (0.35, 0.62):
        rr = r * (1 - 0.75 * f) + 0.03
        g.b(WH, x - rr, x + rr, y0 + 0.08 + h * f, y0 + 0.08 + h * f + 0.08, z - rr, z + rr)


def minicar(g, c, s=1.0, body=TAXI, rot=0.0):
    """chunky toy car, nose to +X (before rot about Y)"""
    def P(x, y, z):
        q = rotY((x * s, y * s, z * s), rot); return (c[0] + q[0], c[1] + q[1], c[2] + q[2])
    def box(k, x0, x1, y0, y1, z0, z1):
        g.hull(k, [P(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)])
    box(body, -0.50, 0.50, 0.08, 0.30, -0.26, 0.26)
    box(body, -0.28, 0.20, 0.30, 0.50, -0.22, 0.22)
    box(D, -0.24, 0.16, 0.32, 0.46, -0.23, 0.23)                      # windows
    box(WH, 0.50, 0.53, 0.16, 0.24, 0.12, 0.22); box(WH, 0.50, 0.53, 0.16, 0.24, -0.22, -0.12)
    box(RED, -0.53, -0.50, 0.16, 0.24, 0.12, 0.22); box(RED, -0.53, -0.50, 0.16, 0.24, -0.22, -0.12)
    for wx in (-0.30, 0.30):
        box(D, wx - 0.12, wx + 0.12, 0.0, 0.20, -0.30, 0.30)


def tlamps(g, x, y0, z, r=0.16, gap=0.40, hood=True, glow=False):
    """vertical traffic light lamps on a +Z face: red top, amber middle, green bottom"""
    for i, k in enumerate((RED, TAXI, GREEN)):
        y = y0 + (2 - i) * gap
        g.b(D, x - r - 0.04, x + r + 0.04, y - r - 0.04, y + r + 0.04, z, z + 0.04)
        g.b(k, x - r, x + r, y - r, y + r, z + 0.04, z + 0.09)
        if glow and i == 0:
            g.b(G, x - r * 0.4, x + r * 0.4, y - r * 0.4, y + r * 0.4, z + 0.09, z + 0.11)
        if hood:
            g.b(D, x - r - 0.06, x + r + 0.06, y + r, y + r + 0.05, z + 0.04, z + 0.28)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(ASP, LX - 0.62, LX + 0.62, 1.10, 1.86, -0.60, 0.60)
        crosswalk(g, 'F', 0.60, LX - 0.50, LX + 0.50, 1.18, 1.78, 4)
        g.b(TAXI, LX + 0.62, LX + 0.66, 1.16, 1.80, -0.06, 0.06)                     # centre line on the side
        g.neon(R.at(1), 'S', LX + 0.66, 0.30, 0.50, 1.40, 1.70, t=0.03)

    def foot(g, R):                                                                # yellow taxi-cab boot
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.14, -0.96, 1.20)
        g.b(TAXI, LX - 0.62, LX + 0.62, 0.14, 0.50, -0.90, 1.22)
        g.b(TAXI, LX - 0.52, LX + 0.52, 0.50, 0.78, -0.80, 0.50)
        g.b(D, LX - 0.54, LX + 0.54, 0.54, 0.72, 0.20, 0.52)                         # windscreen
        g.b(D, LX - 0.64, LX + 0.64, 0.54, 0.70, -0.70, 0.30)                        # side windows
        g.b(WH, LX - 0.18, LX + 0.18, 0.78, 0.88, -0.30, 0.0)                        # TAXI roof sign
        for sx in (-1, 1):
            g.b(WH, LX + sx * 0.40 - 0.12, LX + sx * 0.40 + 0.12, 0.28, 0.40, 1.22, 1.26)  # headlights
        g.b(D, LX - 0.30, LX + 0.30, 0.20, 0.30, 1.22, 1.25)                         # grille
        for z in (-0.56, 0.82):                                                      # wheels on the outer side
            disc(g, D, (LX + 0.64, 0.20, z), 0.22, 0.12, axis='x')
            disc(g, WH, (LX + 0.71, 0.20, z), 0.09, 0.03, axis='x')
        g.neon(R.at(1), 'S', LX + 0.62, -0.30, 0.50, 0.42, 0.45, t=0.03)

    def knee(g, R):
        g.b(TAXI, LX - 0.40, LX + 0.40, 1.80, 2.22, 0.46, 0.70)
        for i in range(3):                                                           # hazard chevrons
            g.b(D, LX - 0.36 + i * 0.26, LX - 0.24 + i * 0.26, 1.84, 2.18, 0.70, 0.74)

    def thigh(g, R):
        g.b(TAXI, LX - 0.05, LX + 0.05, 2.18, 2.70, 0.52, 0.62)
        g.b(TAXI, LX - 0.19, LX - 0.11, 2.18, 2.70, 0.52, 0.62)
    leg(g, R, thigh=ASP, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=ASP, chest=ASP, belly=ASP, skip=('abs',))
    crosswalk(g, 'F', 0.45, -0.80, 0.80, 3.34, 3.92, 5)                               # zebra crossing belly
    for x in (-0.06, 0.06):                                                          # double yellow centre line
        g.b(TAXI, x - 0.03, x + 0.03, 5.30, 5.76, 0.70, 0.74)
    for sx in (-1, 1):                                                               # dashed lane lines
        for y in (4.70, 5.10, 5.50):
            g.b(WH, sx * 1.30 - 0.04, sx * 1.30 + 0.04, y, y + 0.22, 0.70, 0.74)
    # little traffic light on the left pec + road sign on the right
    g.b(TAXI, 0.76, 1.12, 4.70, 5.66, 0.70, 0.86)
    tlamps(g, 0.94, 4.86, 0.86, r=0.11, gap=0.28, hood=False)
    g.ring_xy(RED, -0.98, 5.20, 0.0, 0.30, 0.70, 0.80, n=8)
    g.ring_xy(WH, -0.98, 5.20, 0.22, 0.30, 0.80, 0.83, n=8)
    g.b(WH, -1.14, -0.82, 5.16, 5.24, 0.80, 0.84)
    g.neon(R.at(1), 'F', 0.70, -0.40, 0.40, 3.20, 3.23, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # the head IS a traffic light: tall yellow housing, three hooded lamps = face
    g.b(TAXI, -0.56, 0.56, 6.10, 8.00, -0.50, 0.50)
    g.b(D, -0.60, 0.60, 6.06, 6.16, -0.54, 0.54)
    g.b(D, -0.60, 0.60, 7.96, 8.06, -0.54, 0.54)
    g.b(D, -0.10, 0.10, 8.06, 8.18, -0.10, 0.10)
    g.b(D, -0.44, 0.44, 6.20, 7.92, 0.50, 0.53)                                    # dark lamp board
    tlamps(g, 0.0, 6.50, 0.53, r=0.24, gap=0.56, glow=R.at(1))
    for sx in (-1, 1):                                                               # backplate wings (louvres)
        x0, x1 = sorted((sx * 0.56, sx * 0.80))
        g.b(D, x0, x1, 6.24, 7.90, -0.30, 0.20)
        for y in (6.50, 7.06, 7.62):
            g.b(TAXI, x0 - 0.02, x1 + 0.02, y - 0.04, y + 0.04, -0.32, 0.22)
    g.b(ASP, -0.40, 0.40, 6.24, 7.80, -0.60, -0.50)                                 # asphalt backplate


def arms(p, g, R):
    def fore(g, R):
        g.b(ASP, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        # boom barrier: red/white striped bar on the outer side, sticking forward
        for i in range(4):
            k = RED if i % 2 == 0 else WH
            z0 = -0.50 + i * 0.34
            g.b(k, 2.74, 3.02, 3.26, 3.56, z0, z0 + 0.34)
        g.b(D, 2.70, 3.00, 3.18, 3.64, -0.62, -0.40)
        crosswalk(g, 'F', 0.62, 1.56, 2.62, 3.00, 3.80, 3)
        g.neon(R.at(1), 'S', 2.96, -0.30, 0.30, 3.25, 3.28, t=0.03)

    def upper(g, R):
        g.b(TAXI, 1.58, 2.38, 4.84, 4.92, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=TAXI, knuckle=D, palm=D)
    arm(g, R, upper=ASP, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ASP, layers=1, skip=('front', 'crest'))
    g.b(TAXI, 1.22, 2.84, 6.40, 6.48, -0.76, 0.76)
    # orange traffic cones on top (head is a light — pads are cones)
    cone(g, 2.02, 6.48, 0.0, 1.06, 0.40)
    if R.at(1):
        cone(g, 1.56, 6.48, -0.48, 0.56, 0.20)
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=G if R.at(2) else D)


def reactor(p, g, R):
    base.reactor(g, R, shell=ASP)
    # a pile-up of toy cars on the back
    minicar(g, (0.0, 3.56, -1.42), s=1.55, body=TAXI)
    minicar(g, (0.06, 4.34, -1.42), s=1.40, body=RED, rot=0.25)
    minicar(g, (-0.10, 5.06, -1.42), s=1.25, body=WH, rot=-0.20)
    g.b(G if R.at(1) else RED, -0.24, 0.24, 5.70, 5.84, -1.52, -1.32)                  # flashing beacon on top


def wings(p, g, R):
    base.wing_root(g, R)
    # sign post with a STOP octagon and a yellow diamond warning sign
    g.b(ASP, 0.96, 1.30, 5.20, 6.10, -1.80, -1.56)
    g.st(WH, (1.20, 5.60, -1.70), (2.60, 6.60, -1.70), 0.10, 0.10)
    g.ring_xy(RED, 2.70, 6.86, 0.0, 0.74, -1.80, -1.70, n=8)
    g.ring_xy(WH, 2.70, 6.86, 0.60, 0.70, -1.84, -1.80, n=8)
    g.b(WH, 2.30, 3.10, 6.80, 6.92, -1.84, -1.80)                                       # 'STOP' bar
    g.st(WH, (1.20, 5.40, -1.80), (2.70, 4.80, -1.80), 0.10, 0.10)
    g.hull(TAXI, [(2.70 + u, 4.80 + v, -1.86 + t) for (u, v) in ((0.62, 0), (0, 0.62), (-0.62, 0), (0, -0.62)) for t in (0, 0.08)])
    g.hull(D, [(2.70 + u, 4.80 + v, -1.90 + t) for (u, v) in ((0.12, 0), (0, 0.36), (-0.12, 0)) for t in (0, 0.04)])
    g.b(D, 2.64, 2.76, 4.48, 4.58, -1.90, -1.86)
    if R.at(1):
        g.ring_xy(G, 2.70, 6.86, 0.74, 0.78, -1.78, -1.72, n=8)


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.b(TAXI, -0.24, 0.24, -0.66, 0.66, -0.22, 0.22)
        tlamps(g, 0.0, -0.42, 0.22, r=0.13, gap=0.42, hood=False)
    corebase.gyro(g, R, body=ASP, heart=heart)
    # tyre rings (spin)
    g.ring('Ring1', 0.92, 0.16, 0.20, n=12)
    for k in range(12):
        a = k * math.pi / 6
        g.ob('Ring1', (1.02 * math.cos(a), 1.02 * math.sin(a), 0.0), (0.05, 0.06, 0.12), rot=(0, 0, a))
    g.ring('Ring2', 0.70, 0.05, 0.06, n=12)
