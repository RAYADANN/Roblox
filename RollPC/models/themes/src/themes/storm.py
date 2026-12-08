# STORM — Exploit components (rank 13, tier 2), Zero-Day core (Gyro around a tiny thundercloud; topper "nuage")
# Read: a THUNDERSTORM — dark slate storm clouds, white cloud puffs, yellow zig-zag lightning bolts, blue rain
# drops, wind swirls, a lightning rod.
# Head = puffy storm cloud around a dark visor face, a bolt crackling out the side, rain drops hanging below;
# pads = jagged lightning-bolt pauldrons rising out of small cloud tufts; legs = rain-cloud greaves with
# falling drops + bolt shin plates; forearms = wind-swirl bracers with a bolt fin; chest = big bolt emblem;
# back = storm cloud with a lightning rod and rain; wings = huge zig-zag bolts.  Tier 2: glowing bolt cores.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5olib import cyl, ball, horn, bezier, cloud, drop, zigzag, zigbolt, curl

THEME = {
    'name': 'storm', 'core': 'gyro',
    'colors': {'Body': (0.34, 0.38, 0.50), 'Body2': (0.86, 0.89, 0.94), 'Body3': (1.00, 0.84, 0.16),
               'Body4': (0.30, 0.62, 0.96), 'Dark': (0.12, 0.13, 0.18)},
}
SLATE, CLOUD, BOLT, RAIN = 'Body', 'Body2', 'Body3', 'Body4'


def bolt_poly(g, kind, c, h, w, t=0.08, axis='z', sx=1, glow=False):
    """chunky lightning bolt polygon in a plane (normal = axis), top at c+h/2"""
    from w5olib import _map
    q1 = [(-0.30, 0.50), (0.18, 0.50), (0.02, 0.10), (-0.42, 0.06)]
    q2 = [(-0.16, 0.14), (0.40, 0.10), (-0.06, -0.50), (0.04, 0.0)]
    for q in (q1, q2):
        g.hull(kind, [_map(axis, c, u * w * sx, v * h, s) for (u, v) in q for s in (-t / 2, t / 2)])
    if glow:
        g.hull(G, [_map(axis, c, u * w * sx * 0.5, v * h * 0.7, s) for (u, v) in q2 for s in (-t / 2 - 0.02, t / 2 + 0.02)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # rain-cloud greave
        octcol(g, SLATE, LX, 0.0, 0.56, 1.10, 1.86)
        bolt_poly(g, BOLT, (LX, 1.48, 0.62), 0.70, 0.42, t=0.06, glow=R.at(2))
        for (dx, dz, y) in ((-0.40, 0.40, 1.22), (0.44, 0.20, 1.30), (0.40, -0.40, 1.18)):
            drop(g, RAIN, (LX + dx, y, dz * 1.4), 0.07)

    def foot(g, R):                                                                  # cloud boot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.16, -0.86, 1.12)
        g.b(SLATE, LX - 0.56, LX + 0.56, 0.16, 0.70, -0.80, 0.40)
        for (dx, dz, r) in ((-0.30, 0.66, 0.34), (0.30, 0.70, 0.32), (0.0, 0.90, 0.30), (0.0, 0.30, 0.40)):
            ball(g, CLOUD, (LX + dx, 0.40, dz), (r, r * 0.80, r), n=8)
        g.neon(R.at(1), 'S', LX + 0.56, -0.60, 0.30, 0.40, 0.43, t=0.03)

    def knee(g, R):
        cloud(g, CLOUD, (LX, 1.98, 0.56), 0.36, seed=2, n=4)

    def thigh(g, R):
        bolt_poly(g, BOLT, (LX + 0.62, 2.44, 0.0), 0.56, 0.36, t=0.05, axis='x')
    leg(g, R, thigh=SLATE, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SLATE, chest=SLATE, belly=CLOUD, skip=('pecs',))
    # cloud collar puffs, a big lightning bolt striking diagonally across the chest
    for (x, r) in ((-1.10, 0.36), (-0.60, 0.30), (0.60, 0.30), (1.10, 0.36)):
        ball(g, CLOUD, (x, 5.78, 0.52), (r, r * 0.8, r * 0.9), n=8)
    for sx in (-1, 1):
        zigbolt(g, BOLT, [(sx * 1.24, 5.62, 0.76), (sx * 0.96, 5.06, 0.76), (sx * 1.26, 4.90, 0.76), (sx * 0.86, 4.10, 0.76)], 0.34, 0.12, 0.10)
    if R.at(2):
        zigzag(g, G, [(1.30, 5.56, 0.82), (0.92, 5.10, 0.82), (1.22, 4.86, 0.82), (0.84, 4.18, 0.82)], 0.07, 0.03)
        zigzag(g, G, [(-1.30, 5.56, 0.82), (-0.92, 5.10, 0.82), (-1.22, 4.86, 0.82), (-0.84, 4.18, 0.82)], 0.07, 0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(SLATE, -0.56, 0.56, 6.12, 7.04, -0.56, 0.50)                                   # core block
    # storm cloud wrapping the head: big dark puffs + white highlights
    for (x, y, z, r, k) in ((-0.62, 6.90, 0.0, 0.46, SLATE), (0.62, 6.92, 0.0, 0.46, SLATE), (0.0, 7.30, 0.0, 0.58, SLATE),
                            (-0.36, 7.42, -0.20, 0.40, SLATE), (0.40, 7.38, 0.14, 0.40, CLOUD), (-0.30, 7.62, 0.10, 0.34, CLOUD),
                            (0.10, 7.70, -0.24, 0.36, SLATE), (0.86, 6.62, 0.10, 0.30, CLOUD), (-0.86, 6.60, 0.10, 0.30, SLATE)):
        ball(g, k, (x, y, z), (r, r * 0.78, r * 0.90), n=8)
    # visor face
    g.b(D, -0.52, 0.52, 6.40, 6.84, 0.50, 0.62)
    for sx in (-1, 1):
        g.hull('Eyes', [(sx * 0.10, 6.52, 0.62), (sx * 0.42, 6.62, 0.62), (sx * 0.42, 6.74, 0.62), (sx * 0.10, 6.68, 0.62),
                        (sx * 0.10, 6.52, 0.66), (sx * 0.42, 6.62, 0.66), (sx * 0.42, 6.74, 0.66), (sx * 0.10, 6.68, 0.66)])
    # bolt crackling out of the cloud + rain drops under it
    zigbolt(g, BOLT, [(0.70, 7.40, 0.10), (1.06, 7.10, 0.10), (0.92, 6.98, 0.10), (1.30, 6.50, 0.10)], 0.24, 0.08, 0.08)
    for (x, z, y) in ((-0.80, 0.30, 6.30), (-0.96, -0.10, 6.40), (0.80, -0.30, 6.30)):
        drop(g, RAIN, (x, y, z), 0.07)
    if R.at(2):
        ball(g, G, (0.0, 7.30, 0.40), (0.18, 0.12, 0.12), n=6)


def arms(p, g, R):
    def fore(g, R):                                                                  # wind-swirl bracer + bolt fin
        octcol(g, SLATE, 2.09, 0.0, 0.62, 2.84, 3.96)
        for (y, ph) in ((3.10, 0.0), (3.60, 1.6)):
            pts = [(2.09 + (0.68 - 0.02 * k) * math.cos(a), y + 0.03 * k, (0.68 - 0.02 * k) * math.sin(a)) for k, a in enumerate([ph + j * math.pi / 4 for j in range(8)])]
            horn(g, CLOUD, pts, 0.06, 0.03, n=5)
        bolt_poly(g, BOLT, (2.92, 3.40, 0.0), 0.96, 0.50, t=0.08, axis='x', glow=R.at(2))
        curl(g, CLOUD, (2.09, 3.40, 0.70), 0.18, turns=1.2, axis='z', n=8, sz=0.04)

    def fist(g, R):
        block_fist(g, R, shell=SLATE, knuckle=BOLT, palm=D)
    arm(g, R, upper=SLATE, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SLATE, layers=1, skip=('front', 'side', 'crest', 'back'))
    # cloud tuft on the pad and two jagged bolts shooting up-and-out (pauldron fins)
    cloud(g, CLOUD, (2.04, 6.56, 0.0), 0.80, seed=4, n=5, flat=0.9)
    b1 = [(1.80, 6.70, 0.20), (2.40, 7.10, 0.20), (2.20, 7.20, 0.20), (3.10, 7.56, 0.20)]
    zigbolt(g, BOLT, b1, 0.40, 0.14, 0.10)
    zigbolt(g, BOLT, [(2.40, 6.50, -0.40), (2.90, 6.80, -0.40), (2.76, 6.90, -0.40), (3.40, 7.10, -0.40)], 0.30, 0.10, 0.08)
    for (x, z) in ((2.70, 0.50), (1.60, 0.56), (2.20, -0.60)):
        drop(g, RAIN, (x, 5.40, z), 0.07)
    if R.at(2):
        zigbolt(g, G, [(x, y, 0.27) for (x, y, _) in b1], 0.12, 0.04, 0.03)
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.66, 5.69, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=SLATE)
    # storm cloud backpack with a lightning rod and rain streaks
    cloud(g, SLATE, (0.0, 5.10, -1.50), 1.00, seed=7, n=6, flat=0.85)
    for (x, y, z, r) in ((-0.50, 5.40, -1.20, 0.30), (0.40, 5.56, -1.30, 0.34)):
        ball(g, CLOUD, (x, y, z), (r, r * 0.8, r * 0.8), n=8)
    octcol(g, D, 0.20, -1.50, 0.05, 5.50, 6.60)                                       # lightning rod
    octcone(g, BOLT, 0.20, -1.50, 0.08, 0.02, 6.60, 6.80)
    zigzag(g, BOLT, [(0.20, 6.62, -1.50), (-0.10, 6.30, -1.62), (0.10, 6.16, -1.62), (-0.24, 5.80, -1.70)], 0.10, 0.06)
    for i, x in enumerate((-0.70, -0.30, 0.10, 0.50, 0.80)):
        g.st(RAIN, (x, 4.40, -1.70 - 0.04 * (i % 2)), (x - 0.10, 3.80 - 0.10 * (i % 2), -1.70 - 0.04 * (i % 2)), 0.05, 0.05)
    if R.at(2):
        ball(g, G, (0.20, 6.80, -1.50), 0.08, n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # two huge lightning bolts fanning out of a small cloud at the root
    up = [(1.10, 5.80, z), (1.96, 6.70, z), (1.68, 6.80, z), (2.90, 7.70, z)]
    lo = [(1.10, 5.50, z - 0.06), (2.10, 5.86, z - 0.06), (2.00, 5.56, z - 0.06), (3.00, 5.16, z - 0.06)]
    zigbolt(g, BOLT, up, 0.62, 0.20, 0.12)
    zigbolt(g, BOLT, lo, 0.50, 0.16, 0.10)
    if R.at(2):
        zigbolt(g, G, [(x, y, z + 0.08) for (x, y, _) in up], 0.18, 0.06, 0.03)
        zigbolt(g, G, [(x, y, z + 0.02) for (x, y, _) in lo], 0.14, 0.05, 0.03)
    g.b(SLATE, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)
    cloud(g, CLOUD, (1.30, 5.70, z), 0.56, seed=9, n=4)
    for (x, y) in ((2.50, 4.90), (2.00, 5.00), (2.86, 4.74)):
        drop(g, RAIN, (x, y, z), 0.08)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # tiny thundercloud with a bolt
        cloud(g, SLATE, (0.0, 0.10, 0.0), 0.56, seed=1, n=5)
        bolt_poly(g, BOLT, (0.0, -0.36, 0.20), 0.56, 0.34, t=0.08, glow=True)
    corebase.gyro(g, R, body=SLATE, heart=heart)
    corebase.gyro_rings(g, R)
