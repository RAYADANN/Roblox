# TURBO — Exploit components (rank 13, tier 2), Zero-Day core (Cube vault holding a golden racing trophy)
# Read: RACING CAR / TURBO ENGINE — racing red, white stripes, chrome, black tyres, checkered flag.
# Head = racing helmet with a dark visor, centre stripe, number roundel and a roof air-scoop;
# pads = turbocharger snail housings (spiral compressor + intake); legs = shins with racing stripes on wheel feet
# (tyre + chrome rim); forearms = chrome exhaust-pipe bracers; fists = racing gloves; back = V-engine block with
# chrome exhaust stacks and an intake; wings = F1 rear spoilers with endplates.  Tier 2: neon underglow, flame tips.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax, checker
from w5qlib import cyl, ringc, ball, horn, bezier, rbox

THEME = {
    'name': 'turbo', 'core': 'cube',
    'colors': {'Body': (0.88, 0.10, 0.10), 'Body2': (0.96, 0.96, 0.96), 'Body3': (0.76, 0.79, 0.84),
               'Body4': (0.98, 0.76, 0.12), 'Dark': (0.09, 0.09, 0.10), 'Ring1': (0.96, 0.96, 0.96), 'Ring2': (0.88, 0.10, 0.10)},
}
RED, WHITE, CHROME, GOLD = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def wheel(g, c, r, w, axis='x', spokes=5):
    cyl(g, D, c, r, w, axis=axis, n=14)                                           # tyre
    cyl(g, CHROME, c, r * 0.62, w + 0.04, axis=axis, n=10)                        # rim
    cyl(g, D, c, r * 0.20, w + 0.08, axis=axis, n=6)
    for k in range(spokes):
        a = 2 * PI * k / spokes
        def M(u, v, s):
            x, y, z = c
            if axis == 'x': return (x + s, y + v, z + u)
            return (x + u, y + v, z + s)
        g.st(WHITE, M(math.cos(a) * r * 0.18, math.sin(a) * r * 0.18, w / 2 + 0.03),
             M(math.cos(a) * r * 0.56, math.sin(a) * r * 0.56, w / 2 + 0.03), 0.07, 0.03, up=(1, 0, 0) if axis == 'x' else (0, 0, 1))


def snail(g, c, r, axis='x'):
    """turbocharger compressor housing: spiral scroll + outlet + intake"""
    x, y, z = c
    cyl(g, CHROME, c, r, 0.46, axis=axis, n=12)
    for k in range(10):                                                           # growing spiral scroll
        a0 = 2 * PI * k / 10; a1 = 2 * PI * (k + 1) / 10
        rr0 = r * (0.95 + 0.25 * k / 10); rr1 = r * (0.95 + 0.25 * (k + 1) / 10)
        pts = []
        for a, rr in ((a0, rr0), (a1, rr1)):
            for rad in (r * 0.80, rr):
                for s in (-0.20, 0.20):
                    pts.append((x + s, y + rad * math.sin(a), z + rad * math.cos(a)))
        g.hull(CHROME, pts)
    g.taper(CHROME, (x, y + r * 1.0, z - r * 0.4), (x, y + r * 1.15, z - r * 1.30), 0.40, 0.40, 0.34, 0.34, up=(0, 1, 0))
    ringc(g, D, (x + 0.26, y, z), r * 0.40, r * 0.62, 0.12, axis='x', n=10)       # intake mouth
    cyl(g, D, (x + 0.24, y, z), r * 0.40, 0.04, axis='x', n=10)
    for k in range(6):                                                            # compressor blades
        a = 2 * PI * k / 6
        g.st(CHROME, (x + 0.27, y, z), (x + 0.27, y + r * 0.36 * math.sin(a), z + r * 0.36 * math.cos(a)), 0.06, 0.03, up=(1, 0, 0))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        g.b(WHITE, LX - 0.14, LX + 0.14, 2.14, 2.74, 0.52, 0.62)                  # racing stripe
        g.b(WHITE, LX + 0.58, LX + 0.64, 2.20, 2.68, -0.30, 0.30)
        g.b(D, LX + 0.60, LX + 0.66, 2.32, 2.56, -0.12, 0.12)                     # number roundel
        g.b(WHITE, LX + 0.64, LX + 0.68, 2.36, 2.52, -0.08, 0.08)

    def shin(g, R):
        rbox(g, RED, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.56, 0.62, c=0.10)
        g.b(WHITE, LX - 0.14, LX + 0.14, 1.10, 1.86, 0.58, 0.66)
        g.b(D, LX - 0.40, LX + 0.40, 1.20, 1.40, 0.62, 0.66)                      # air intake slot
        g.vent('F', 0.66, LX - 0.40, LX + 0.40, 1.20, 1.40, 2)
        g.neon(R.at(2), 'S', LX + 0.56, -0.40, 0.40, 1.16, 1.20, t=0.03)

    def foot(g, R):                                                               # wheel foot under a mudguard
        g.b(RED, LX - 0.50, LX + 0.50, 0.70, 0.84, -0.80, 0.90)                   # fender
        g.b(WHITE, LX - 0.12, LX + 0.12, 0.84, 0.86, -0.70, 0.84)
        rbox(g, D, LX - 0.40, LX + 0.40, 0.40, 0.78, -0.30, 0.30, c=0.06)         # axle housing
        wheel(g, (LX, 0.40, 0.50), 0.40, 0.70, axis='x')
        wheel(g, (LX, 0.40, -0.44), 0.40, 0.70, axis='x')
        g.neon(R.at(1), 'S', LX + 0.50, -0.70, 0.80, 0.74, 0.77, t=0.03)
        if R.at(2):                                                               # underglow
            g.b(G, LX - 0.30, LX + 0.30, 0.62, 0.66, -0.30, 0.30)
    leg(g, R, thigh=RED, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=D, skip=('pecs',))
    for sx in (-1, 1):                                                            # car-hood pecs with white stripe
        rbox(g, RED, sx * 0.70, sx * 1.44, 4.66, 5.66, 0.70, 0.90, c=0.08)
        g.b(WHITE, sx * 0.96, sx * 1.12, 4.66, 5.66, 0.90, 0.94)
        g.b(D, sx * 0.80, sx * 1.30, 4.74, 4.84, 0.90, 0.94)                      # grille slot
    checker(g, 'XY', -1.04, 1.04, 3.08, 3.26, 10, 2, 0.66, 0.04, k1=WHITE, k2=D)  # checkered belt
    g.b(GOLD, -0.20, 0.20, 5.42, 5.60, 0.70, 0.78)                                # sponsor badge
    g.neon(R.at(2), 'F', 0.94, -0.03, 0.03, 4.10, 4.60, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, RED, -0.66, 0.66, 6.12, 7.40, -0.66, 0.60, c=0.22)                    # helmet shell
    g.b(WHITE, -0.16, 0.16, 6.40, 7.42, -0.68, 0.40)                              # centre stripe
    g.b(WHITE, -0.16, 0.16, 7.20, 7.42, 0.40, 0.50)
    rbox(g, D, -0.56, 0.56, 6.52, 6.98, 0.44, 0.66, c=0.06)                       # visor
    g.b('Eyes', -0.46, 0.46, 6.68, 6.80, 0.64, 0.68, flat=True)
    g.b(CHROME, -0.60, 0.60, 6.98, 7.04, 0.48, 0.66)
    g.b(D, -0.48, 0.48, 6.18, 6.38, 0.52, 0.64)                                   # chin vent
    g.vent('F', 0.62, -0.40, 0.40, 6.20, 6.36, 2)
    for sx in (-1, 1):                                                            # number roundels
        cyl(g, WHITE, (sx * 0.66, 6.80, 0.0), 0.24, 0.06, axis='x', n=10)
        g.b(D, sx * 0.70 - 0.02, sx * 0.70 + 0.02, 6.68, 6.92, -0.04, 0.04)
    rbox(g, RED, -0.24, 0.24, 7.36, 7.66, -0.40, 0.20, c=0.06)                    # roof air scoop
    g.b(D, -0.18, 0.18, 7.42, 7.60, 0.20, 0.24)
    g.hull(RED, [(-0.50, 7.10, -0.66), (0.50, 7.10, -0.66), (-0.50, 7.30, -0.66), (0.50, 7.30, -0.66),
                 (-0.56, 7.30, -0.90), (0.56, 7.30, -0.90), (-0.56, 7.36, -0.90), (0.56, 7.36, -0.90)])   # helmet spoiler
    g.neon(R.at(1), 'F', 0.66, -0.50, 0.50, 6.50, 6.53, t=0.02)


def arms(p, g, R):
    def upper(g, R):
        g.b(WHITE, 2.34, 2.40, 4.36, 5.02, -0.12, 0.12)

    def fore(g, R):                                                               # exhaust-pipe bracer
        rbox(g, RED, 1.50, 2.68, 2.86, 3.94, -0.60, 0.60, c=0.10)
        g.b(WHITE, 1.96, 2.22, 2.86, 3.94, 0.58, 0.64)
        for k, z in enumerate((-0.30, 0.0, 0.30)):                                # 3 chrome exhaust pipes on the outer side
            cyl(g, CHROME, (2.80, 3.40, z), 0.12, 1.06, axis='y', n=8)
            ringc(g, D, (2.80, 3.92, z), 0.06, 0.12, 0.06, axis='y', n=8)
            if R.at(2):                                                           # flame tips
                g.spike(G, (2.80, 3.98, z), (2.80, 4.20, z - 0.04), 0.10, 0.10, up=(0, 0, 1))
        g.neon(R.at(1), 'F', 0.64, 1.60, 1.90, 3.70, 3.73, t=0.02)

    def fist(g, R):                                                               # racing glove
        rbox(g, D, 1.50, 2.68, 2.24, 2.72, -0.56, 0.56, c=0.06)
        for i in range(4):
            x0 = 1.52 + i * 0.29
            rbox(g, D, x0, x0 + 0.26, 1.86, 2.36, -0.04, 0.60, c=0.04)
            g.b(RED, x0 + 0.02, x0 + 0.24, 2.12, 2.30, 0.60, 0.64)
        g.b(WHITE, 1.50, 2.68, 2.50, 2.58, -0.58, 0.58)
        g.b(RED, 1.38, 1.52, 2.02, 2.46, 0.0, 0.42)
    arm(g, R, upper=RED, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=1, skip=('front', 'side', 'crest'))
    rbox(g, RED, 1.24, 2.82, 6.36, 6.62, -0.74, 0.74, c=0.06)
    g.b(WHITE, 1.92, 2.14, 6.62, 6.64, -0.74, 0.74)
    snail(g, (2.36, 6.96, 0.0), 0.36, axis='x')
    g.b(GOLD, 1.40, 1.70, 6.30, 6.50, 0.76, 0.80)                                 # sponsor decal
    g.neon(R.at(1), 'F', 0.76, 1.80, 2.70, 6.42, 6.45, t=0.02)
    if R.at(2):
        ball(g, G, (2.64, 6.96, 0.0), 0.08, n=6)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    z = -1.64
    for sx in (-1, 1):                                                            # V-engine banks
        g.ob(CHROME, (sx * 0.36, 4.60, z), (0.26, 0.86, 0.24), rot=(0, 0, sx * 0.14))
        g.ob(RED, (sx * 0.38, 4.60, z - 0.26), (0.22, 0.80, 0.04), rot=(0, 0, sx * 0.14))
        for k in range(4):
            y = 4.00 + k * 0.38
            g.ob(D, (sx * (0.38 + (y - 4.6) * 0.14), y, z - 0.30), (0.24, 0.05, 0.03), rot=(0, 0, sx * 0.14))
        for k, y in enumerate((4.10, 4.60, 5.10)):                                # chrome exhaust stacks
            cyl(g, CHROME, (sx * 0.84, y + 0.20, z - 0.10), 0.09, 0.40, axis='y', n=8, rot=0)
            g.st(CHROME, (sx * 0.84, y, z - 0.10), (sx * 0.62, y, z - 0.10), 0.12, 0.12)
    cyl(g, D, (0.0, 5.66, z), 0.22, 0.30, axis='y', n=10)                         # intake + air scoop
    cyl(g, CHROME, (0.0, 5.86, z), 0.30, 0.12, axis='y', n=10)
    g.b(RED, -0.20, 0.20, 3.70, 4.00, z - 0.30, z + 0.20)
    g.neon(R.at(1), 'K', z - 0.24, -0.06, 0.06, 4.00, 5.20, t=0.03)
    if R.at(2):
        for sx in (-1, 1):
            g.spike(G, (sx * 0.84, 5.32, z - 0.10), (sx * 0.84, 5.62, z - 0.10), 0.10, up=(0, 0, 1))


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # struts out + up to an F1 rear-wing element with endplate
    octax(g, RED, (1.10, 5.70, z), (2.30, 6.90, z), 0.16, 0.12)
    octax(g, D, (1.10, 5.40, z), (2.60, 6.80, z), 0.08, 0.06)
    for k, (y, d) in enumerate(((7.08, 0.70), (7.40, 0.50))):                     # 2-element airfoil (main + flap)
        x0, x1 = 1.20, 3.10
        g.hull(RED if k == 0 else WHITE, [(x0, y, z + d / 2), (x1, y, z + d / 2), (x0, y + 0.08, z - d / 2), (x1, y + 0.08, z - d / 2),
                                          (x0, y + 0.14, z + d / 2 - 0.10), (x1, y + 0.14, z + d / 2 - 0.10),
                                          (x0, y + 0.18, z - d / 2 + 0.06), (x1, y + 0.18, z - d / 2 + 0.06)])
    g.b(D, 3.10, 3.22, 6.70, 7.70, z - 0.44, z + 0.44)                             # endplate
    g.b(WHITE, 3.22, 3.24, 6.86, 7.50, z - 0.30, z + 0.30)
    checker(g, 'ZY', z - 0.24, z + 0.24, 6.86, 7.06, 4, 2, 3.24, 0.03, k1=WHITE, k2=D)
    g.neon(R.at(1), 'F', z + 0.36, 1.40, 3.02, 7.06, 7.09, t=0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # golden racing trophy
        cyl(g, D, (0.0, -0.56, 0.0), 0.30, 0.16, axis='y', n=8)
        cyl(g, GOLD, (0.0, -0.34, 0.0), 0.06, 0.30, axis='y', n=6)
        cyl(g, GOLD, (0.0, 0.06, 0.0), 0.30, 0.50, axis='y', n=10, r2=0.40)
        for sx in (-1, 1):
            ringc(g, GOLD, (sx * 0.40, 0.08, 0.0), 0.10, 0.16, 0.05, axis='z', n=8)
        g.b('Glow', -0.10, 0.10, 0.0, 0.14, 0.28, 0.34)
    corebase.cube(g, R, body=RED, heart=heart)
