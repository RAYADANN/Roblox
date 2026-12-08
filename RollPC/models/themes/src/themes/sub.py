# SUB — Bluescreen components (rank 20, tier 3), Bluescreen core (Gyro around a mini submarine; topper "periscope")
# Read: a YELLOW SUBMARINE — yellow riveted hull, navy steel bands, brass portholes with blue glass, a conning tower
# with a periscope, dive-plane fins, propellers in shrouds, torpedoes, hatch wheels, sonar pings and bubbles.
# Head = conning tower with a porthole visor, hatch wheel and a tall periscope; pads = twin torpedo launchers;
# legs = ballast-tank greaves + heavy boots with a heel propeller; forearms = pressure-hull bracers + ROV pincer
# claw; chest = hull with a porthole row and hatch wheel; back = shrouded propeller with rudder; wings = dive-plane
# fins with small props.  Tier 3: glowing portholes, sonar rings, bubbles.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring
from w5olib import cyl, ball, horn, bezier, ringc

THEME = {
    'name': 'sub', 'core': 'gyro',
    'colors': {'Body': (0.98, 0.78, 0.14), 'Body2': (0.16, 0.26, 0.42), 'Body3': (0.82, 0.60, 0.26),
               'Body4': (0.36, 0.80, 0.92), 'Dark': (0.10, 0.12, 0.16)},
}
HULL, NAVY, BRASS, GLASS = 'Body', 'Body2', 'Body3', 'Body4'


def porthole(g, c, r, axis='z', glow=False, t=0.08):
    ringc(g, BRASS, c, r * 0.72, r, t, axis=axis, n=8)
    cyl(g, G if glow else GLASS, c, r * 0.74, t * 0.6, axis=axis, n=8)
    d = {'z': (0, 0, 1), 'x': (1, 0, 0), 'y': (0, 1, 0), '-z': (0, 0, -1)}
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        if axis in ('z', '-z'):
            p = (c[0] + r * 0.86 * math.cos(a), c[1] + r * 0.86 * math.sin(a), c[2] + (t / 2 if axis == 'z' else -t / 2))
        else:
            p = (c[0] + (t / 2), c[1] + r * 0.86 * math.sin(a), c[2] + r * 0.86 * math.cos(a))
        ball(g, D, p, 0.03, n=4)


def wheel(g, c, r, axis='z'):
    """hatch hand-wheel: rim + 4 spokes + hub"""
    ringc(g, NAVY, c, r * 0.80, r, 0.06, axis=axis, n=8)
    for i in range(4):
        a = i * math.pi / 4
        if axis == 'z':
            g.st(NAVY, (c[0] - r * 0.85 * math.cos(a), c[1] - r * 0.85 * math.sin(a), c[2]), (c[0] + r * 0.85 * math.cos(a), c[1] + r * 0.85 * math.sin(a), c[2]), 0.05, 0.05)
        else:
            g.st(NAVY, (c[0], c[1] - r * 0.85 * math.sin(a), c[2] - r * 0.85 * math.cos(a)), (c[0], c[1] + r * 0.85 * math.sin(a), c[2] + r * 0.85 * math.cos(a)), 0.05, 0.05, up=(1, 0, 0))
    cyl(g, BRASS, c, r * 0.22, 0.10, axis=axis, n=6)


def prop(g, c, r, axis='z', blades=4, kind=BRASS, rot=0.3):
    """propeller: hub + twisted blades (normal = axis)"""
    cyl(g, D, c, r * 0.22, r * 0.40, axis=axis, n=8)
    for i in range(blades):
        a = rot + 2 * math.pi * i / blades
        if axis == 'z':
            tip = (c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2])
            g.taper(kind, c, tip, r * 0.42, 0.05, r * 0.30, 0.04, up=(0.3, 0, 1))
        else:
            tip = (c[0], c[1] + r * math.sin(a), c[2] + r * math.cos(a))
            g.taper(kind, c, tip, r * 0.42, 0.05, r * 0.30, 0.04, up=(1, 0, 0.3))


def torpedo(g, a, L, r):
    """torpedo pointing +Z from a"""
    x, y, z = a
    cyl(g, NAVY, (x, y, z + L * 0.45), r, L * 0.9, axis='z', n=8)
    g.hull(HULL, [(x + r * math.cos(t), y + r * math.sin(t), z + L * 0.9) for t in [k * math.pi / 4 for k in range(8)]] + [(x, y, z + L * 1.12)])
    octcol(g, HULL, x, z + 0.10, r * 1.02, y - 0.001, y + 0.001) if False else None
    for sg in (-1, 1):
        g.b(D, x - 0.02, x + 0.02, y - r * 1.8 * (sg < 0) - 0.0, y + r * 1.8 * (sg > 0), z - 0.02, z + 0.16)


def bubbles(g, c, n=3, s=0.06):
    for i in range(n):
        ball(g, G, (c[0] + 0.05 * math.sin(i * 2.1), c[1] + i * s * 3.0, c[2]), s * (1 - 0.2 * i), n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # ballast tank greave
        octcol(g, HULL, LX, 0.0, 0.58, 1.10, 1.86)
        for y in (1.20, 1.76):
            octcol(g, NAVY, LX, 0.0, 0.62, y - 0.05, y + 0.05)
        porthole(g, (LX, 1.48, 0.60), 0.20, glow=R.at(3))
        g.rivets(D, 'S', LX + 0.58, -0.40, 0.40, 1.48, 4, sz=0.06)

    def foot(g, R):                                                                  # heavy diving boot + heel propeller
        g.b(NAVY, LX - 0.64, LX + 0.64, 0.0, 0.22, -0.86, 1.10)
        g.b(HULL, LX - 0.58, LX + 0.58, 0.22, 0.76, -0.80, 0.50)
        g.hull(HULL, [(LX - 0.56, 0.22, 0.50), (LX + 0.56, 0.22, 0.50), (LX - 0.50, 0.66, 0.50), (LX + 0.50, 0.66, 0.50),
                      (LX - 0.46, 0.22, 1.08), (LX + 0.46, 0.22, 1.08), (LX - 0.36, 0.40, 1.06), (LX + 0.36, 0.40, 1.06)])
        g.b(BRASS, LX - 0.40, LX + 0.40, 0.22, 0.30, 0.90, 1.12)
        cyl(g, D, (LX, 0.46, -0.96), 0.10, 0.24, axis='z', n=6)
        prop(g, (LX, 0.46, -1.10), 0.34, axis='z', blades=3)
        g.neon(R.at(1), 'S', LX + 0.58, -0.60, 0.30, 0.46, 0.49, t=0.03)

    def knee(g, R):
        wheel(g, (LX, 2.00, 0.56), 0.22)

    def thigh(g, R):
        g.rivets(D, 'S', LX + 0.60, -0.40, 0.40, 2.30, 4, sz=0.06)
        g.b(NAVY, LX - 0.62, LX + 0.62, 2.56, 2.66, -0.56, 0.56)
    leg(g, R, thigh=HULL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=HULL, chest=HULL, belly=NAVY, skip=('pecs',))
    # porthole row across the chest, navy hull band, hatch wheel on the belly, rivet seams
    for sx in (-1, 1):
        porthole(g, (sx * 1.06, 5.20, 0.74), 0.26, glow=R.at(3))
        g.rivets(D, 'F', 0.70, *sorted((sx * 0.80, sx * 1.36)), 4.60, 3, sz=0.06)
    g.b(NAVY, -1.20, 1.20, 5.62, 5.76, -0.90, 0.74)
    wheel(g, (0.0, 3.60, 0.62), 0.26)
    if R.at(3):
        for sx in (-1, 1):
            bubbles(g, (sx * 1.30, 5.70, 0.80), n=3, s=0.05)


def head(p, g, R):
    base.neck(g, R)
    # conning tower: rounded-front sail, navy cap band, porthole visor, hatch, periscope
    g.b(HULL, -0.52, 0.52, 6.10, 7.30, -0.70, 0.30)
    cyl(g, HULL, (0.0, 6.70, 0.30), 0.52, 1.20, axis='y', n=8)
    octcol(g, NAVY, 0.0, -0.10, 0.60, 7.24, 7.36, rz=0.72)
    for sx in (-1, 1):                                                                # dive planes on the sail
        g.hull(NAVY, [(sx * 0.50, 6.96, 0.30), (sx * 0.50, 7.04, 0.30), (sx * 0.50, 6.96, -0.30), (sx * 0.50, 7.04, -0.30),
                      (sx * 1.00, 6.98, 0.10), (sx * 1.00, 7.02, 0.10), (sx * 1.00, 6.98, -0.24), (sx * 1.00, 7.02, -0.24)])
    porthole(g, (-0.24, 6.62, 0.80), 0.20)
    porthole(g, (0.24, 6.62, 0.80), 0.20)
    g.b('Eyes', -0.36, -0.12, 6.54, 6.70, 0.80, 0.86)
    g.b('Eyes', 0.12, 0.36, 6.54, 6.70, 0.80, 0.86)
    g.rivets(D, 'F', 0.80, -0.40, 0.40, 6.26, 5, sz=0.05)
    # periscope: tube up, elbow, viewing head facing forward
    octcol(g, NAVY, 0.20, -0.30, 0.09, 7.36, 8.00)
    g.b(NAVY, 0.08, 0.32, 7.90, 8.16, -0.42, 0.10)
    g.b(GLASS if not R.at(3) else G, 0.12, 0.28, 7.94, 8.12, 0.10, 0.14)
    wheel(g, (-0.20, 7.38, -0.30), 0.18, axis='y') if False else cyl(g, BRASS, (-0.24, 7.40, -0.34), 0.18, 0.06, axis='y', n=8)
    if R.at(3):
        bubbles(g, (-0.30, 7.50, 0.20), n=3, s=0.05)


def arms(p, g, R):
    def fore(g, R):                                                                  # pressure-hull bracer with portholes
        octcol(g, HULL, 2.09, 0.0, 0.64, 2.84, 3.96)
        for y in (2.92, 3.88):
            octcol(g, NAVY, 2.09, 0.0, 0.68, y - 0.06, y + 0.06)
        porthole(g, (2.09, 3.40, 0.64), 0.22, glow=R.at(3))
        porthole(g, (2.74, 3.40, 0.0), 0.20, axis='x', glow=R.at(3))
        torpedo(g, (2.09, 3.40, -0.70), 0.0, 0.0) if False else None
        g.neon(R.at(2), 'K', -0.64, 1.70, 2.48, 3.36, 3.40, t=0.03)

    def fist(g, R):                                                                  # ROV pincer claw
        g.b(D, 1.60, 2.58, 2.40, 2.72, -0.44, 0.44)
        cyl(g, NAVY, (2.09, 2.36, 0.0), 0.36, 0.20, axis='y', n=8)
        for sz in (-1, 1):
            pts = [(2.09, 2.30, sz * 0.20), (2.09, 2.00, sz * 0.50), (2.09, 1.70, sz * 0.36), (2.09, 1.58, sz * 0.10)]
            horn(g, HULL, pts, 0.20, 0.08, n=6)
            g.spike(BRASS, pts[-1], (2.09, 1.70, 0.0), 0.12, 0.12)
        cyl(g, BRASS, (2.09, 2.30, 0.0), 0.12, 0.70, axis='x', n=6)
    arm(g, R, upper=HULL, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=HULL, layers=2, skip=('front', 'side', 'crest', 'back'))
    # twin torpedo launcher: navy launcher box + two torpedo tubes pointing forward with tips showing
    g.b(NAVY, 1.40, 2.70, 6.60, 7.10, -0.70, 0.40)
    for x in (1.74, 2.36):
        cyl(g, D, (x, 6.86, 0.46), 0.28, 0.14, axis='z', n=8)
        cyl(g, NAVY, (x, 6.86, 0.10), 0.26, 0.90, axis='z', n=8)
        cyl(g, HULL, (x, 6.86, 0.66), 0.21, 0.30, axis='z', n=8)
        g.hull(HULL, [(x + 0.21 * math.cos(t), 6.86 + 0.21 * math.sin(t), 0.80) for t in [k * math.pi / 4 for k in range(8)]] + [(x, 6.86, 1.10)])
        octcol(g, NAVY, x, 0.74, 0.22, 6.85, 6.87) if False else None
        if R.at(3):
            ringc(g, G, (x, 6.86, 0.54), 0.26, 0.31, 0.05, axis='z', n=8)
    g.rivets(D, 'S', 2.70, -0.60, 0.30, 6.86, 4, sz=0.06)
    porthole(g, (2.90, 6.06, 0.0), 0.22, axis='x', glow=R.at(3))
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.66, 5.69, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=HULL)
    # stern: tapered hull cone, cruciform rudder fins, shrouded propeller facing back
    octcone(g, HULL, 0.0, 0.0, 0.0, 0.0, 0, 0) if False else None
    cyl(g, HULL, (0.0, 4.50, -1.56), 0.70, 0.40, axis='z', n=8, r2=0.70)
    cyl(g, HULL, (0.0, 4.50, -1.86), 0.40, 0.30, axis='z', n=8)
    for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        g.hull(NAVY, [(dx * 0.30, 4.50 + dy * 0.30, -1.40), (dx * 0.30, 4.50 + dy * 0.30, -1.90),
                      (dx * 1.00, 4.50 + dy * 1.00, -1.66), (dx * 1.00, 4.50 + dy * 1.00, -1.94)] +
               [(dx * 0.30 + dy * 0.03, 4.50 + dy * 0.30 + dx * 0.03, -1.60), (dx * 0.30 - dy * 0.03, 4.50 + dy * 0.30 - dx * 0.03, -1.60)])
    ringc(g, NAVY, (0.0, 4.50, -1.98), 0.70, 0.84, 0.18, axis='z', n=8)                  # prop shroud
    prop(g, (0.0, 4.50, -1.98), 0.66, axis='z', blades=4)
    if R.at(3):
        ringc(g, G, (0.0, 4.50, -2.06), 0.84, 0.88, 0.04, axis='z', n=8)
        bubbles(g, (0.60, 5.30, -1.98), n=3, s=0.06)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(HULL, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)
    # swept dive-plane fin, navy leading edge, a pod with a small propeller at the tip
    g.hull(HULL, [(1.20, 5.40, z - 0.08), (1.20, 6.40, z - 0.08), (3.10, 7.40, z - 0.05), (3.10, 6.80, z - 0.05),
                  (1.20, 5.40, z + 0.08), (1.20, 6.40, z + 0.08), (3.10, 7.40, z + 0.05), (3.10, 6.80, z + 0.05)])
    g.st(NAVY, (1.20, 6.42, z), (3.10, 7.42, z), 0.12, 0.18)
    g.hull(NAVY, [(1.40, 5.10, z - 0.06), (1.40, 5.50, z - 0.06), (2.70, 5.10, z - 0.04), (2.70, 4.80, z - 0.04),
                  (1.40, 5.10, z + 0.06), (1.40, 5.50, z + 0.06), (2.70, 5.10, z + 0.04), (2.70, 4.80, z + 0.04)])
    cyl(g, HULL, (3.00, 7.10, z), 0.22, 0.90, axis='z', n=8)
    g.hull(NAVY, [(3.00 + 0.18 * math.cos(t), 7.10 + 0.18 * math.sin(t), z + 0.45) for t in [k * math.pi / 4 for k in range(8)]] + [(3.00, 7.10, z + 0.70)])
    prop(g, (3.00, 7.10, z - 0.50), 0.30, axis='z', blades=3)
    for x in (1.60, 2.10, 2.60):
        porthole(g, (x, 5.90 + (x - 1.6) * 0.45, z + 0.10), 0.13, glow=R.at(3), t=0.05)
    if R.at(3):
        bubbles(g, (3.20, 6.30, z), n=3, s=0.06)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # mini yellow submarine
        cyl(g, HULL, (0.0, 0.0, 0.0), 0.24, 0.80, axis='x', n=8)
        for sx in (-1, 1):
            g.hull(HULL, [(sx * 0.40, 0.24 * math.sin(t), 0.24 * math.cos(t)) for t in [k * math.pi / 4 for k in range(8)]] + [(sx * 0.56, 0.0, 0.0)])
        g.b(HULL, -0.12, 0.14, 0.18, 0.40, -0.12, 0.12)
        octcol(g, NAVY, 0.06, 0.0, 0.03, 0.40, 0.56)
        g.b(NAVY, 0.02, 0.18, 0.52, 0.58, -0.03, 0.03)
        for x in (-0.22, 0.0, 0.22):
            cyl(g, 'Glow', (x, 0.02, 0.24), 0.06, 0.04, axis='z', n=6)
        prop(g, (-0.60, 0.0, 0.0), 0.16, axis='x', blades=3)
    corebase.gyro(g, R, body=HULL, heart=heart)
    corebase.gyro_rings(g, R)
