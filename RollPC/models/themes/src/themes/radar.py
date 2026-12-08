# RADAR — Hacked components (rank 7, tier 1), Supercharged core (Gyro with a tiny dish heart)
# Read: radar station — white dishes and radomes, teal military steel, orange safety marks, green PPI scope screens.
# Head = big parabolic dish on a yoke over a visor box (topper "parabole"); pads = golf-ball radomes with an orange
# beacon; legs = lattice-tower shins on outrigger stabiliser feet; forearms = round PPI scope with a sweep line;
# back = rotating ATC bar antenna on a mast; wings = tilted phased-array panels.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring
from w4hlib import cyl, ball, ringc
from w4klib import dish, feed

THEME = {
    'name': 'radar', 'core': 'gyro',
    'colors': {'Body': (0.90, 0.92, 0.95), 'Body2': (0.20, 0.42, 0.38), 'Body3': (1.00, 0.50, 0.10),
               'Body4': (0.28, 0.90, 0.46), 'Dark': (0.10, 0.13, 0.14), 'Ring1': (0.90, 0.92, 0.95), 'Ring2': (1.00, 0.50, 0.10)},
}
WHT, TEAL, ORG, SCR = 'Body', 'Body2', 'Body3', 'Body4'


def scope(g, c, r, axis, sweep=True, glow=False):
    """round PPI radar screen facing along +axis ('x' or 'z') at centre c"""
    x, y, z = c
    t = 0.05
    if axis == 'x':
        disc(g, D, (x, y, z), r + 0.08, 0.10, axis='x', n=10)
        disc(g, SCR, (x + 0.06, y, z), r, 0.04, axis='x', n=10)
        ring(g, D, (x + 0.09, y, z), r * 0.52, r * 0.60, 0.02, axis='x', n=10)
        g.b(D, x + 0.08, x + 0.10, y - r, y + r, z - 0.015, z + 0.015, flat=True)
        g.b(D, x + 0.08, x + 0.10, y - 0.015, y + 0.015, z - r, z + r, flat=True)
        if sweep:
            g.hull(G if glow else D, [(x + 0.08 + s, y, z) for s in (0, 0.03)] + [(x + 0.08 + s, y + r * 0.9, z + r * 0.30) for s in (0, 0.03)]
                   + [(x + 0.08 + s, y + r * 0.62, z + r * 0.66) for s in (0, 0.03)])
        g.b(ORG, x + 0.08, x + 0.11, y - r * 0.40, y - r * 0.30, z - r * 0.40, z - r * 0.30, flat=True)
    else:
        disc(g, D, (x, y, z), r + 0.08, 0.10, axis='z', n=10)
        disc(g, SCR, (x, y, z + 0.06), r, 0.04, axis='z', n=10)
        ring(g, D, (x, y, z + 0.09), r * 0.52, r * 0.60, 0.02, axis='z', n=10)
        g.b(D, x - r, x + r, y - 0.015, y + 0.015, z + 0.08, z + 0.10, flat=True)
        g.b(D, x - 0.015, x + 0.015, y - r, y + r, z + 0.08, z + 0.10, flat=True)
        if sweep:
            g.hull(G if glow else D, [(x, y, z + 0.08 + s) for s in (0, 0.03)] + [(x + r * 0.30, y + r * 0.9, z + 0.08 + s) for s in (0, 0.03)]
                   + [(x + r * 0.66, y + r * 0.62, z + 0.08 + s) for s in (0, 0.03)])
        g.b(ORG, x - r * 0.40, x - r * 0.30, y - r * 0.40, y - r * 0.30, z + 0.08, z + 0.11, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # lattice tower: 4 posts + X braces
        g.b(D, LX - 0.40, LX + 0.40, 1.10, 1.86, -0.38, 0.38)
        for sx in (-1, 1):
            for sz in (-1, 1):
                g.b(TEAL, LX + sx * 0.56 - 0.08, LX + sx * 0.56 + 0.08, 1.10, 1.86, sz * 0.50 - 0.08, sz * 0.50 + 0.08)
        for (y0, y1) in ((1.12, 1.48), (1.48, 1.84)):
            g.st(WHT, (LX - 0.50, y0, 0.56), (LX + 0.50, y1, 0.56), 0.07, 0.05)
            g.st(WHT, (LX + 0.50, y0, 0.56), (LX - 0.50, y1, 0.56), 0.07, 0.05)
            g.st(WHT, (LX + 0.58, y0, -0.46), (LX + 0.58, y1, 0.46), 0.07, 0.05, up=(1, 0, 0))
            g.st(WHT, (LX + 0.58, y0, 0.46), (LX + 0.58, y1, -0.46), 0.07, 0.05, up=(1, 0, 0))
        g.b(ORG, LX - 0.62, LX + 0.62, 1.44, 1.52, -0.56, 0.62)
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                               # stabiliser base + 4 outrigger pads
        g.b(TEAL, LX - 0.58, LX + 0.58, 0.18, 0.78, -0.70, 0.84)
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.20, -0.76, 0.90)
        g.b(WHT, LX - 0.50, LX + 0.50, 0.40, 0.72, 0.84, 0.94)
        g.hazard('F', 0.94, LX - 0.46, LX + 0.46, 0.44, 0.56, 4, k1=ORG)
        for (dx, dz) in ((0.52, 0.80), (-0.52, 0.80), (0.52, -0.66), (-0.52, -0.66)):
            g.st(D, (LX + dx * 0.6, 0.40, dz * 0.7), (LX + dx * 1.3, 0.14, dz * 1.32), 0.12, 0.12)
            g.b(ORG, LX + dx * 1.3 - 0.14, LX + dx * 1.3 + 0.14, 0.0, 0.08, dz * 1.32 - 0.14, dz * 1.32 + 0.14)
        g.neon(R.at(1), 'S', LX + 0.58, -0.50, 0.60, 0.50, 0.54, t=0.03)

    def knee(g, R):                                                               # small dish on the knee
        dish(g, WHT, (LX, 2.00, 0.52), (0, 0.25, 1), 0.30, 0.10, n=8, rings=2, t=0.05)
        g.b(ORG if not R.at(1) else G, LX - 0.04, LX + 0.04, 1.96, 2.08, 0.70, 0.76)

    def thigh(g, R):
        g.b(TEAL, LX - 0.60, LX + 0.60, 2.36, 2.50, -0.54, 0.62)
    leg(g, R, thigh=WHT, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WHT, chest=WHT, belly=TEAL, skip=('abs',))
    scope(g, (0.0, 3.56, 0.50), 0.36, 'z', glow=R.at(1))                             # belly PPI screen
    for sx in (-1, 1):                                                             # teal chest plates with orange marks
        x0, x1 = sorted((sx * 0.76, sx * 1.46))
        g.b(TEAL, x0, x1, 4.70, 5.60, 0.70, 0.80)
        g.b(ORG, x0 + 0.08, x1 - 0.08, 5.44, 5.52, 0.80, 0.83, flat=True)
        g.vent('F', 0.80, x0 + 0.12, x1 - 0.12, 4.80, 5.30, 3)
    g.neon(R.at(1), 'F', 0.83, -0.50, 0.50, 5.80, 5.83, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    g.b(TEAL, -0.56, 0.56, 6.10, 6.78, -0.50, 0.42)                                # pedestal box with visor
    g.b(D, -0.50, 0.50, 6.30, 6.52, 0.42, 0.48)
    g.b('Eyes', -0.40, -0.08, 6.36, 6.46, 0.48, 0.51); g.b('Eyes', 0.08, 0.40, 6.36, 6.46, 0.48, 0.51)
    g.b(ORG, -0.58, 0.58, 6.70, 6.78, -0.52, 0.44)
    for sx in (-1, 1):                                                             # yoke arms
        g.b(D, *sorted((sx * 0.56, sx * 0.68)), 6.40, 7.30, -0.20, 0.10)
        disc(g, WHT, (sx * 0.66, 7.18, -0.05), 0.14, 0.10, axis='x', n=8)
    # big dish, tilted up ~25 deg, with feed horn (cyclops eye)
    d = (0, 0.42, 1)
    dish(g, WHT, (0.0, 7.14, -0.08), d, 0.86, 0.30, n=12, rings=3, t=0.07)
    feed(g, (0.0, 7.14, -0.08), d, 0.86, 0.82, tip='Eyes')
    g.b(ORG, -0.06, 0.06, 7.94, 8.06, -0.30, -0.18)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, TEAL, 2.09, 0.0, 0.62, 2.84, 3.96)
        g.b(WHT, 1.46, 2.72, 3.84, 3.96, -0.64, 0.64)
        scope(g, (2.72, 3.40, 0.0), 0.48, 'x', glow=R.at(1))
        g.neon(R.at(1), 'F', 0.64, 1.70, 2.48, 3.30, 3.33, t=0.03)
        g.b(ORG, 1.70, 2.48, 2.92, 3.00, 0.60, 0.66)

    def upper(g, R):
        g.b(TEAL, 1.58, 2.38, 4.40, 4.56, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=WHT, knuckle=ORG, palm=D)
    arm(g, R, upper=WHT, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=TEAL, layers=1, skip=('front', 'crest'))
    # golf-ball radome on a ring base + orange beacon
    octcol(g, D, 2.06, 0.0, 0.62, 6.52, 6.66)
    ball(g, WHT, (2.06, 6.98, 0.0), (0.62, 0.52, 0.62), n=10)
    for (y, rr) in ((6.86, 0.63), (7.14, 0.58)):
        ringc(g, TEAL, (2.06, y, 0.0), rr - 0.02, rr + 0.02, 0.03, axis='y', n=10)
    octcol(g, D, 2.06, 0.0, 0.10, 7.46, 7.52)
    cyl(g, ORG if not R.at(1) else G, (2.06, 7.56, 0.0), 0.08, 0.10, axis='y', n=6)
    g.b(ORG, 1.24, 2.88, 6.44, 6.52, 0.76, 0.80, flat=True)


def reactor(p, g, R):
    base.reactor(g, R, shell=WHT)
    g.b(TEAL, -0.60, 0.60, 3.80, 5.20, -1.50, -1.40)
    g.vent('K', -1.50, -0.44, 0.44, 3.96, 5.04, 5)
    # mast + rotating bar antenna (ATC style)
    octcol(g, D, 0.0, -1.20, 0.16, 5.40, 6.20)
    disc(g, ORG, (0.0, 6.20, -1.20), 0.26, 0.10, axis='y', n=8)
    g.b(WHT, -1.30, 1.30, 6.30, 6.64, -1.36, -1.10)                                 # slotted array bar
    g.b(D, -1.24, 1.24, 6.38, 6.56, -1.10, -1.06)
    for i in range(9):
        x = -1.08 + i * 0.27
        g.b(G if R.at(1) and i % 2 == 0 else TEAL, x - 0.05, x + 0.05, 6.40, 6.54, -1.06, -1.04, flat=True)
    for sx in (-1, 1):
        g.b(ORG, *sorted((sx * 1.30, sx * 1.40)), 6.28, 6.66, -1.38, -1.08)
    g.b(D, -0.10, 0.10, 6.20, 6.30, -1.30, -1.10)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(TEAL, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)
    z = -1.74
    for (c, w, h, a) in (((2.34, 6.66), 1.44, 1.04, 0.42), ((2.44, 4.98), 1.24, 0.82, -0.30)):
        cx, cy = c
        g.st(D, (1.20, 5.70, z), (cx - 0.10, cy, z), 0.14, 0.14)                       # strut
        g.ob(D, (cx, cy, z), (w / 2 + 0.06, h / 2 + 0.06, 0.06), rot=(0, 0, a))          # frame
        g.ob(TEAL, (cx, cy, z + 0.04), (w / 2, h / 2, 0.05), rot=(0, 0, a))
        ca, sa = math.cos(a), math.sin(a)
        nu, nv = 5, 4 if h > 0.8 else 3
        for i in range(nu):
            for j in range(nv):
                u = -w / 2 + w * (i + 0.5) / nu; v = -h / 2 + h * (j + 0.5) / nv
                px, py = cx + u * ca - v * sa, cy + u * sa + v * ca
                k = G if (R.at(1) and (i + j) % 3 == 0) else WHT
                g.ob(k, (px, py, z + 0.10), (w / nu * 0.36, h / nv * 0.36, 0.02), rot=(0, 0, a), flat=True)
                g.ob(k, (px, py, z - 0.10), (w / nu * 0.36, h / nv * 0.36, 0.02), rot=(0, 0, a), flat=True)
        ex, ey = cx + (w / 2) * ca, cy + (w / 2) * sa
        g.ob(ORG, (ex, ey, z), (0.06, h / 2 + 0.06, 0.08), rot=(0, 0, a))


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny dish with a glowing feed
        dish(g, WHT, (0.0, -0.10, -0.10), (0, 0.2, 1), 0.52, 0.18, n=10, rings=2, t=0.06)
        feed(g, (0.0, -0.10, -0.10), (0, 0.2, 1), 0.52, 0.50, tip='Glow')
    corebase.gyro(g, R, body=TEAL, heart=heart)
    corebase.gyro_rings(g, R)
