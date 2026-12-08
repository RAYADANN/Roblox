# ZAPPER — Bluescreen components (rank 20, tier 3), Bluescreen core (Fusion Reactor with a mini Tesla coil; topper "bobine")
# Read: TESLA COIL / HIGH VOLTAGE — copper coil windings, white ceramic insulator stacks, chrome toroids and ball
# electrodes, yellow lightning bolts and hazard stripes, steel-blue frames, crackling arcs.
# Head = Tesla-coil head: copper-wound column with a big toroid crown and a spark ball; pads = ceramic insulator stacks
# topped by ball electrodes with a bolt; legs = transformer greaves (coil + insulator rings) on grounded boots with
# ground spikes; forearms = copper coil windings + two-prong taser fists; chest = coil bands + lightning bolt emblem;
# back = twin Tesla coils with toroids; wings = fans of zig-zag lightning bolts.  Tier 3: glowing arcs and bolts.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier
from w5olib import zigbolt, bolt

THEME = {
    'name': 'zapper', 'core': 'reactor',
    'colors': {'Body': (0.26, 0.34, 0.52), 'Body2': (0.86, 0.48, 0.22), 'Body3': (0.92, 0.93, 0.96),
               'Body4': (1.00, 0.86, 0.10), 'Dark': (0.08, 0.09, 0.12), 'Ring1': (1.00, 0.86, 0.10), 'Ring2': (0.86, 0.48, 0.22)},
}
STEEL, COP, CER, VOLT = 'Body', 'Body2', 'Body3', 'Body4'


def coil(g, cx, cz, r, y0, y1, turns=None, axis='y'):
    """copper coil: steel core + stacked copper windings (alternating radius = wire turns)"""
    n = turns or max(3, int((y1 - y0) / 0.10))
    h = (y1 - y0) / n
    if axis == 'y':
        cyl(g, D, (cx, (y0 + y1) / 2, cz), r * 0.82, y1 - y0, axis='y', n=8)
        for i in range(n):
            y = y0 + h * (i + 0.5)
            cyl(g, COP, (cx, y, cz), r if i % 2 == 0 else r * 0.94, h * 0.80, axis='y', n=8)


def toroid(g, c, R0, r, n=10, kind=CER):
    """donut lying flat (axis Y): n short octagonal segments"""
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        pts = []
        for a in (a0, a1):
            for k in range(6):
                b = 2 * math.pi * k / 6
                rr = R0 + r * math.cos(b)
                pts.append((c[0] + rr * math.cos(a), c[1] + r * math.sin(b), c[2] + rr * math.sin(a)))
        g.hull(kind, pts)


def insulator(g, c, r, n, step=0.16, kind=CER):
    """stack of ceramic insulator discs along +Y from c"""
    cyl(g, D, (c[0], c[1] + n * step / 2, c[2]), r * 0.45, n * step, axis='y', n=6)
    for i in range(n):
        y = c[1] + step * (i + 0.5)
        cyl(g, kind, (c[0], y, c[2]), r, step * 0.45, axis='y', n=8, r2=r * 0.70)


def hazard_bolt(g, c, h, axis='z', kind=VOLT, flip=1, t=0.06):
    bolt(g, kind, c, h, w=h * 0.6, t=t, axis=axis, flip=flip)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        g.b(STEEL, LX - 0.60, LX + 0.60, 2.16, 2.70, -0.54, 0.54)
        g.hazard('F', 0.54, LX - 0.50, LX + 0.50, 2.22, 2.40, 5, k1=VOLT, k2=D)
        hazard_bolt(g, (LX, 2.56, 0.56), 0.24)

    def shin(g, R):                                                               # transformer greave
        coil(g, LX, 0.0, 0.56, 1.14, 1.84, turns=7)
        for y in (1.12, 1.84):
            octcol(g, CER, LX, 0.0, 0.62, y - 0.05, y + 0.05)
        g.b(STEEL, LX - 0.14, LX + 0.14, 1.10, 1.88, 0.48, 0.66)                 # front spine plate
        hazard_bolt(g, (LX, 1.48, 0.66), 0.40)
        g.neon(R.at(2), 'S', LX + 0.60, -0.10, 0.10, 1.20, 1.78, t=0.03)

    def foot(g, R):                                                               # grounded boot + ground spikes
        g.b(STEEL, LX - 0.60, LX + 0.60, 0.16, 0.78, -0.70, 0.70)
        g.hull(STEEL, [(LX - 0.60, 0.16, 0.70), (LX + 0.60, 0.16, 0.70), (LX - 0.50, 0.56, 0.70), (LX + 0.50, 0.56, 0.70),
                       (LX - 0.52, 0.16, 1.12), (LX + 0.52, 0.16, 1.12), (LX - 0.40, 0.34, 1.10), (LX + 0.40, 0.34, 1.10)])
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.76, 1.16)
        for (dx, dz) in ((-0.40, -0.60), (0.40, -0.60)):                         # copper ground rods at the heel
            cyl(g, COP, (LX + dx, 0.30, dz - 0.10), 0.06, 0.60, axis='y', n=6)
            ball(g, CER, (LX + dx, 0.64, dz - 0.10), 0.09, n=6)
        g.b(COP, LX - 0.62, LX + 0.62, 0.56, 0.64, -0.72, 0.72)
        g.neon(R.at(1), 'S', LX + 0.60, -0.50, 0.50, 0.36, 0.39, t=0.03)
    leg(g, R, thigh=STEEL, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=STEEL, chest=STEEL, belly=STEEL, skip=('pecs',))
    for sx in (-1, 1):                                                            # copper-wound pec coils
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(STEEL, x0, x1, 4.64, 5.64, 0.70, 0.78)
        for k in range(6):
            y = 4.70 + k * 0.155
            g.b(COP, x0 + 0.04, x1 - 0.04, y, y + 0.11, 0.78, 0.84 if k % 2 == 0 else 0.82)
    # yellow lightning bolt emblem on the belly + hazard belt
    hazard_bolt(g, (0.0, 3.62, 0.46), 0.60, t=0.08, kind=G if R.at(3) else VOLT)
    g.hazard('F', 0.66, -1.00, 1.00, 3.12, 3.26, 10, k1=VOLT, k2=D)
    # insulator posts on the collar
    for sx in (-1, 1):
        insulator(g, (sx * 0.66, 5.76, 0.10), 0.16, 2, step=0.12)
        ball(g, CER, (sx * 0.66, 6.08, 0.10), 0.09, n=6)


def head(p, g, R):
    base.neck(g, R)
    # head: steel block with copper-wound sides and a visor
    g.b(STEEL, -0.54, 0.54, 6.12, 6.92, -0.52, 0.52)
    g.b(D, -0.44, 0.44, 6.40, 6.70, 0.52, 0.58)
    g.b('Eyes', -0.38, -0.08, 6.48, 6.62, 0.58, 0.61)
    g.b('Eyes', 0.08, 0.38, 6.48, 6.62, 0.58, 0.61)
    g.hazard('F', 0.52, -0.44, 0.44, 6.16, 6.30, 5, k1=VOLT, k2=D)
    for sx in (-1, 1):
        for k in range(4):
            y = 6.20 + k * 0.17
            g.b(COP, *sorted((sx * 0.54, sx * (0.62 if k % 2 == 0 else 0.60))), y, y + 0.12, -0.40, 0.40)
    # Tesla coil column + toroid crown + spark ball
    coil(g, 0.0, -0.04, 0.24, 6.92, 7.44, turns=5)
    toroid(g, (0.0, 7.58, -0.04), 0.52, 0.16, n=12, kind=CER)
    cyl(g, CER, (0.0, 7.58, -0.04), 0.40, 0.14, axis='y', n=10)
    ball(g, G if R.at(2) else VOLT, (0.0, 7.84, -0.04), 0.14, n=6)
    if R.at(3):                                                                   # crackling arcs off the toroid
        zigbolt(g, G, [(0.64, 7.58, -0.04), (0.78, 7.74, 0.04), (0.72, 7.86, 0.0), (0.90, 8.04, 0.02)], 0.08, 0.03, 0.03)
        zigbolt(g, G, [(-0.64, 7.58, -0.04), (-0.78, 7.72, -0.10), (-0.72, 7.84, -0.04), (-0.90, 8.00, -0.08)], 0.08, 0.03, 0.03)


def arms(p, g, R):
    def fore(g, R):                                                               # copper coil bracer between ceramic rings
        coil(g, 2.09, 0.0, 0.58, 2.92, 3.86, turns=8)
        for y in (2.90, 3.90):
            octcol(g, CER, 2.09, 0.0, 0.64, y - 0.06, y + 0.06)
        g.b(STEEL, 2.60, 2.76, 2.96, 3.84, -0.20, 0.20)                           # outer spine
        hazard_bolt(g, (2.76, 3.40, 0.0), 0.44, axis='x')
        g.neon(R.at(2), 'F', 0.62, 1.96, 2.22, 2.98, 3.82, t=0.03)

    def fist(g, R):                                                               # two-prong taser fist
        g.b(STEEL, 1.52, 2.66, 2.30, 2.72, -0.52, 0.52)
        g.b(D, 1.60, 2.58, 2.10, 2.32, -0.40, 0.40)
        g.hazard('F', 0.52, 1.56, 2.62, 2.40, 2.62, 5, k1=VOLT, k2=D)
        for dx in (-0.26, 0.26):                                                  # prongs point forward
            cyl(g, CER, (2.09 + dx, 2.20, 0.62), 0.12, 0.16, axis='z', n=8)
            cyl(g, CER, (2.09 + dx, 2.20, 0.76), 0.09, 0.10, axis='z', n=8)
            g.spike(CER, (2.09 + dx, 2.20, 0.80), (2.09 + dx, 2.20, 1.20), 0.10, 0.10, up=(0, 1, 0))
        if R.at(3):
            zigbolt(g, G, [(1.83, 2.20, 1.10), (1.99, 2.30, 1.14), (2.17, 2.12, 1.10), (2.35, 2.22, 1.12)], 0.06, 0.04, 0.03)
    arm(g, R, upper=STEEL, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=STEEL, layers=1, skip=('front', 'side', 'crest', 'back'))
    g.hazard('F', 0.76, 1.30, 2.76, 5.92, 6.24, 8, k1=VOLT, k2=D)
    # ceramic insulator stack topped by a big ball electrode + a lightning bolt between ball and pad edge
    g.b(D, 1.70, 2.40, 6.40, 6.50, -0.36, 0.36)
    insulator(g, (2.04, 6.50, 0.0), 0.34, 4, step=0.15)
    cyl(g, COP, (2.04, 7.14, 0.0), 0.12, 0.10, axis='y', n=8)
    ball(g, CER, (2.04, 7.34, 0.0), 0.24, n=8)
    zigbolt(g, G if R.at(3) else VOLT, [(2.26, 7.30, 0.0), (2.62, 7.06, 0.04), (2.52, 6.86, 0.0), (2.86, 6.52, 0.02)], 0.16, 0.06, 0.05)
    g.rivets(COP, 'S', 2.84, -0.60, 0.60, 6.20, 5, sz=0.08)
    g.neon(R.at(1), 'S', 2.88, -0.50, 0.50, 5.80, 5.84, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=STEEL)
    # twin Tesla coils on the back, each topped by a toroid; capacitor bank between
    g.b(STEEL, -0.92, 0.92, 3.64, 3.84, -1.80, -1.36)
    for sx in (-1, 1):
        x = sx * 0.50
        coil(g, x, -1.66, 0.22, 3.84, 5.14, turns=10)
        toroid(g, (x, 5.26, -1.66), 0.28, 0.10, n=8, kind=CER)
        ball(g, VOLT if not R.at(3) else G, (x, 5.40, -1.66), 0.08, n=6)
    for y in (4.10, 4.50):                                                        # capacitor cans
        cyl(g, CER, (0.0, y, -1.72), 0.14, 0.30, axis='y', n=8)
        cyl(g, D, (0.0, y + 0.16, -1.72), 0.10, 0.04, axis='y', n=8)
    if R.at(3):
        zigbolt(g, G, [(-0.30, 5.26, -1.66), (-0.10, 5.36, -1.60), (0.06, 5.20, -1.66), (0.30, 5.28, -1.66)], 0.08, 0.04, 0.03)
    g.neon(R.at(2), 'K', -1.46, -0.70, 0.70, 3.70, 3.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(STEEL, 0.86, 1.26, 5.30, 6.20, -1.86, -1.56)
    ball(g, CER, (1.30, 5.76, z), 0.24, n=8)
    # fan of zig-zag lightning bolts (yellow, glowing at tier 3) with copper rods behind
    K = G if R.at(3) else VOLT
    zigbolt(g, K, [(1.40, 6.00, z), (2.00, 7.00, z), (1.90, 7.10, z), (2.60, 7.80, z)], 0.30, 0.10, 0.10)
    zigbolt(g, VOLT, [(1.50, 5.86, z), (2.50, 6.60, z), (2.40, 6.76, z), (3.40, 7.20, z)], 0.30, 0.10, 0.10)
    zigbolt(g, K, [(1.54, 5.70, z), (2.60, 5.80, z), (2.56, 6.00, z), (3.50, 5.94, z)], 0.30, 0.10, 0.10)
    zigbolt(g, VOLT, [(1.50, 5.50, z), (2.40, 5.00, z), (2.44, 5.20, z), (3.30, 4.60, z)], 0.28, 0.10, 0.10)
    for (a, b) in (((1.30, 5.90, z - 0.12), (2.40, 7.40, z - 0.12)), ((1.30, 5.60, z - 0.12), (3.00, 4.86, z - 0.12))):
        g.st(COP, a, b, 0.08, 0.08)
    squeeze_x(p, 1.2, 3.30)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # mini Tesla coil inside the reactor
        cyl(g, D, (0.0, -0.66, 0.0), 0.30, 0.20, axis='y', n=8)
        for i in range(7):
            y = -0.52 + i * 0.12
            cyl(g, COP, (0.0, y, 0.0), 0.20 if i % 2 == 0 else 0.18, 0.09, axis='y', n=8)
        toroid(g, (0.0, 0.40, 0.0), 0.30, 0.10, n=8, kind=CER)
        ball(g, 'Glow', (0.0, 0.52, 0.0), 0.12, n=6)
        zigbolt(g, 'Glow', [(0.36, 0.42, 0.0), (0.50, 0.30, 0.06), (0.46, 0.16, 0.0), (0.62, 0.02, 0.04)], 0.08, 0.03, 0.03)
        zigbolt(g, 'Glow', [(-0.36, 0.42, 0.0), (-0.50, 0.28, -0.06), (-0.44, 0.14, 0.0), (-0.62, 0.0, -0.04)], 0.08, 0.03, 0.03)
    corebase.reactor(g, R, body=STEEL, heart=heart)
    corebase.reactor_ring(g, R, 'Ring1')
