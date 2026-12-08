# MOO — Fatal Error components (rank 16, tier 2), Exploit core (Gyro around a brass cowbell)
# Read: Holstein COW — white with black patches, pink snout, cream horns, brass cowbell, cloven hooves.
# Head = cow face (big pink muzzle with nostrils, curved horns, floppy ears, forelock tuft);
# pads = milk churns with brass rims; legs = spotted with tufted fetlocks + cloven hooves; fists = hooves;
# chest = brass cowbell on a strap; back = milk tank + swishing tail; wings = spotted "when cows fly" wings. Tier 2.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, disc, ring
from w4ilib import cyl, ringc, ball, horn, rbox, blob

THEME = {
    'name': 'moo', 'core': 'gyro',
    'colors': {'Body': (0.96, 0.95, 0.91), 'Body2': (0.09, 0.09, 0.10), 'Body3': (0.97, 0.62, 0.66),
               'Body4': (0.90, 0.66, 0.20), 'Dark': (0.20, 0.17, 0.16), 'Ring1': (0.96, 0.95, 0.91), 'Ring2': (0.90, 0.66, 0.20)},
}
WH, SPOT, PINK, BRASS = 'Body', 'Body2', 'Body3', 'Body4'


def spots(g, face, pl, u0, u1, v0, v1, n=2, seed=1, r=0.22, sym=False):
    import random
    rnd = random.Random(seed)
    for i in range(n):
        u = rnd.uniform(u0 + r * 0.6, u1 - r * 0.6); v = rnd.uniform(v0 + r * 0.6, v1 - r * 0.6)
        blob(g, SPOT, face, pl, u, v, r * rnd.uniform(0.8, 1.15), t=0.04, n=7, seed=seed * 10 + i, sym=sym)


def hoof(g, cx, y0, y1, cz, w, d, front_z):
    """cloven hoof block: two toes with a split"""
    for sx in (-1, 1):
        x0, x1 = sorted((cx + sx * 0.03, cx + sx * w))
        g.hull(SPOT, [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (cz - d, front_z - 0.10)]
               + [(x, y0, front_z) for x in (x0, x1)] + [(x, y1 - 0.10, front_z - 0.02) for x in (x0, x1)])


def bell(g, R, c, s=1.0, clap=True):
    x, y, z = c
    g.hull(BRASS, [(x + sx * 0.22 * s, y + 0.20 * s, z + sz * 0.16 * s) for sx in (-1, 1) for sz in (-1, 1)]
           + [(x + sx * 0.34 * s, y - 0.30 * s, z + sz * 0.26 * s) for sx in (-1, 1) for sz in (-1, 1)])
    g.b(D, x - 0.36 * s, x + 0.36 * s, y - 0.36 * s, y - 0.28 * s, z - 0.28 * s, z + 0.28 * s)
    g.b(BRASS, x - 0.10 * s, x + 0.10 * s, y + 0.20 * s, y + 0.30 * s, z - 0.06 * s, z + 0.06 * s)
    if clap:
        ball(g, G if R.at(2) else D, (x, y - 0.42 * s, z), 0.08 * s, n=6)
    g.b(D, x - 0.24 * s, x + 0.24 * s, y - 0.04 * s, y + 0.02 * s, z + 0.17 * s, z + 0.23 * s)


def churn(g, R, cx, cz, y0, h, r):
    octcol(g, WH, cx, cz, r, y0, y0 + h * 0.66)
    octcol(g, WH, cx, cz, r * 0.62, y0 + h * 0.66 + 0.12, y0 + h * 0.86)
    g.hull(WH, [(cx + r * a, y0 + h * 0.66, cz + r * b) for a, b in ((1, .3), (.3, 1), (-.3, 1), (-1, .3), (-1, -.3), (-.3, -1), (.3, -1), (1, -.3))]
           + [(cx + r * 0.62 * a, y0 + h * 0.66 + 0.12, cz + r * 0.62 * b) for a, b in ((1, .3), (.3, 1), (-.3, 1), (-1, .3), (-1, -.3), (-.3, -1), (.3, -1), (1, -.3))])
    for yy in (y0 + 0.06, y0 + h * 0.60):
        octcol(g, BRASS, cx, cz, r + 0.03, yy, yy + 0.08)
    octcol(g, BRASS, cx, cz, r * 0.70, y0 + h * 0.86, y0 + h * 0.94)
    octcol(g, BRASS, cx, cz, r * 0.30, y0 + h * 0.94, y0 + h)
    for sx in (-1, 1):                                                               # handles
        g.b(BRASS, cx - 0.05, cx + 0.05, y0 + h * 0.62, y0 + h * 0.74, cz + sx * r, cz + sx * (r + 0.12))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, WH, LX, 0.0, 0.60, 1.10, 1.86)
        blob(g, SPOT, 'F', 0.60, LX - 0.14, 1.56, 0.26, seed=3)
        blob(g, SPOT, 'S', LX + 0.60, -0.20, 1.40, 0.28, seed=4)
        g.neon(R.at(2), 'S', LX + 0.62, 0.30, 0.34, 1.16, 1.80, t=0.03)
        g.b(SPOT, LX + 0.10, LX + 0.30, 1.10, 1.86, -0.62, -0.56) if False else None

    def foot(g, R):                                                                  # tufted fetlock + cloven hoof
        for k in range(6):
            a = k * math.pi / 3
            ball(g, WH, (LX + 0.50 * math.cos(a), 0.86, 0.50 * math.sin(a)), 0.18, n=6)
        g.b(D, LX - 0.64, LX + 0.64, 0.0, 0.10, -0.80, 1.10)
        hoof(g, LX, 0.10, 0.80, -0.20, 0.62, 0.60, 1.10)
        g.b(PINK, LX - 0.06, LX + 0.06, 0.14, 0.70, 1.00, 1.08) if False else None
        g.neon(R.at(1), 'S', LX + 0.62, -0.60, 0.80, 0.30, 0.34, t=0.03)

    def knee(g, R):
        rbox(g, SPOT, LX - 0.40, LX + 0.40, 1.82, 2.20, 0.40, 0.66, c=0.08)
        g.spike(WH, (LX, 2.10, 0.62), (LX, 2.40, 0.96), 0.22, 0.16, up=(1, 0, 0)) if R.at(2) else None

    def thigh(g, R):
        blob(g, SPOT, 'F', 0.60, LX + 0.18, 2.48, 0.24, seed=7)
        blob(g, SPOT, 'S', LX + 0.58, 0.20, 2.44, 0.22, seed=8)
    leg(g, R, thigh=WH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=PINK, skip=('pecs',))
    for sx in (-1, 1):
        g.b(WH, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.66, 0.62, 0.74)
    blob(g, SPOT, 'F', 0.74, 1.10, 5.30, 0.30, seed=21)
    blob(g, SPOT, 'F', 0.74, -1.14, 4.90, 0.26, seed=22)
    blob(g, SPOT, 'S', 1.48, -0.30, 5.20, 0.28, seed=23)
    blob(g, SPOT, 'N', -1.48, 0.0, 4.80, 0.30, seed=24)
    blob(g, SPOT, 'K', -1.00, 0.40, 4.70, 0.34, seed=25)
    # leather collar strap with a big brass cowbell under the chin
    g.b(D, -0.96, 0.96, 5.60, 5.78, -0.66, 0.80)
    g.b(BRASS, -0.12, 0.12, 5.58, 5.80, 0.80, 0.86)
    bell(g, R, (0.0, 5.42, 0.96), s=0.62)
    # pink belly patch
    g.b(PINK, -0.60, 0.60, 3.40, 3.86, 0.50, 0.56)
    g.neon(R.at(2), 'F', 0.74, 0.80, 1.40, 4.70, 4.73, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, WH, -0.72, 0.72, 6.28, 7.34, -0.64, 0.42, c=0.14)                      # skull
    blob(g, SPOT, 'F', 0.42, -0.34, 7.00, 0.28, seed=31)
    blob(g, SPOT, 'S', 0.66, -0.20, 6.90, 0.26, seed=32)
    rbox(g, PINK, -0.62, 0.62, 6.10, 6.70, 0.10, 0.92, c=0.16)                     # big pink muzzle
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.20, sx * 0.40)), 6.36, 6.52, 0.88, 0.94)             # nostrils
        g.b('Eyes', *sorted((sx * 0.22, sx * 0.44)), 6.86, 7.04, 0.40, 0.46)        # eyes
        g.b(D, *sorted((sx * 0.18, sx * 0.48)), 7.06, 7.12, 0.40, 0.46)
        # floppy ears
        g.hull(WH, [(sx * 0.66, 6.86, -0.10), (sx * 0.66, 7.10, -0.10), (sx * 0.66, 6.86, -0.30), (sx * 0.66, 7.10, -0.30),
                    (sx * 1.16, 6.80, -0.16), (sx * 1.16, 6.92, -0.16), (sx * 1.16, 6.80, -0.26)])
        g.hull(PINK, [(sx * 0.70, 6.90, -0.08), (sx * 0.70, 7.06, -0.08), (sx * 1.10, 6.84, -0.10), (sx * 1.10, 6.90, -0.10),
                      (sx * 0.70, 6.90, -0.12), (sx * 1.10, 6.84, -0.13)])
        # curved cream horns
        horn(g, 'Body', [(sx * 0.50, 7.24, -0.20), (sx * 0.84, 7.44, -0.22), (sx * 1.00, 7.74, -0.16), (sx * 0.92, 7.98, -0.10)],
             0.14, 0.04, n=6, kinds=('Body', 'Body', D))
    for k in (-1, 0, 1):                                                            # forelock tuft
        g.taper(SPOT, (k * 0.16, 7.24, 0.20), (k * 0.20, 7.50, 0.30), 0.18, 0.14, 0.06, 0.06)
    if R.at(2):
        g.b(G, -0.04, 0.04, 6.20, 6.60, 0.92, 0.94)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, WH, 2.09, 0.0, 0.64, 2.84, 3.96)
        blob(g, SPOT, 'F', 0.64, 2.20, 3.50, 0.26, seed=41)
        blob(g, SPOT, 'S', 2.73, 0.10, 3.30, 0.30, seed=42)
        g.neon(R.at(1), 'F', 0.64, 1.60, 2.58, 3.86, 3.89, t=0.03)

    def upper(g, R):
        blob(g, SPOT, 'S', 2.36, 0.0, 4.70, 0.24, seed=43)

    def fist(g, R):                                                                  # big cloven hoof fist
        for k in range(6):
            a = k * math.pi / 3
            ball(g, WH, (2.09 + 0.56 * math.cos(a), 2.70, 0.56 * math.sin(a)), 0.16, n=6)
        g.b(D, 1.50, 2.68, 2.50, 2.72, -0.58, 0.58)
        for sx in (-1, 1):
            x0, x1 = sorted((2.09 + sx * 0.03, 2.09 + sx * 0.62))
            g.hull(SPOT, [(x, y, z) for x in (x0, x1) for y in (1.86, 2.50) for z in (-0.56, 0.40)] + [(x, 1.86, 0.64) for x in (x0, x1)]
                   + [(x, 2.40, 0.56) for x in (x0, x1)])
        g.neon(R.at(2), 'F', 0.60, 1.60, 2.58, 2.10, 2.13, t=0.03)
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=1, skip=('front', 'crest', 'side'))
    blob(g, SPOT, 'F', 0.76, 2.30, 6.04, 0.26, seed=51)
    blob(g, SPOT, 'S', 2.84, -0.30, 5.96, 0.26, seed=52)
    g.f(BRASS, 'S', 2.84, 0.26, 0.56, 5.80, 6.30, 0, 0.04)
    # milk churn standing on the pad
    churn(g, R, 2.04, -0.10, 6.40, 0.92, 0.44)
    blob(g, SPOT, 'F', 0.34, 2.10, 6.66, 0.14, seed=53)
    if R.at(2):
        g.b(G, 1.76, 2.32, 6.86, 6.90, 0.32, 0.36)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.66, 5.68, 5.72, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    # horizontal milk tank on the back
    cyl(g, WH, (0.0, 5.30, -1.48), 0.50, 1.70, axis='x', n=10)
    for x in (-0.70, 0.0, 0.70):
        ringc(g, BRASS, (x, 5.30, -1.48), 0.48, 0.55, 0.10, axis='x', n=10)
    blob(g, SPOT, 'K', -1.98, 0.36, 5.36, 0.18, seed=61) if False else None
    cyl(g, BRASS, (0.0, 5.86, -1.48), 0.12, 0.16, axis='y', n=6)
    g.b(D, -0.04, 0.04, 5.94, 6.30, -1.52, -1.44)
    disc(g, BRASS, (0.0, 6.30, -1.48), 0.14, 0.06, axis='y', n=6)
    g.b(PINK, -0.50, 0.50, 4.70, 4.84, -1.60, -1.20)
    for i in range(4):                                                              # pink teat-valves under the tank
        x = -0.42 + i * 0.28
        cyl(g, PINK, (x, 4.62, -1.48), 0.07, 0.20, axis='y', n=6)
    # swishing tail with a black tuft
    horn(g, WH, [(0.0, 4.30, -1.42), (0.30, 4.10, -1.72), (0.40, 3.86, -1.84), (0.32, 3.70, -1.86)], 0.08, 0.05)
    ball(g, SPOT, (0.30, 3.64, -1.86), (0.14, 0.20, 0.08), n=6)
    if R.at(2):
        g.neon(True, 'K', -1.98, -0.60, 0.60, 5.28, 5.32, t=0.03) if False else None
        g.b(G, -0.86, 0.86, 5.28, 5.32, -2.00, -1.96)


def wings(p, g, R):
    base.wing_root(g, R)
    root = Vector((1.10, 5.80))
    z = -1.74
    feathers = [(1.90, 7.80, 0.40), (2.60, 7.60, 0.42), (3.20, 7.10, 0.40), (3.55, 6.40, 0.38), (3.40, 5.60, 0.34)]
    if R.at(2): feathers.append((2.90, 4.90, 0.30))
    for i, (tx, ty, w) in enumerate(feathers):
        tip = Vector((tx, ty)); d = (tip - root); L = d.length; d.normalize(); nn = Vector((-d.y, d.x))
        poly = [root + nn * w * 0.3, root - nn * w * 0.3, root + d * L * 0.6 + nn * w * 0.5, root + d * L * 0.6 - nn * w * 0.5,
                tip + nn * w * 0.2, tip - nn * w * 0.2]
        zz = z - 0.03 * (i % 2)
        g.hull(WH, [(p.x, p.y, zz + s) for p in poly for s in (-0.03, 0.03)])
        if i % 2 == 0:
            c = root + d * L * 0.62
            g.hull(SPOT, [(c.x + nn.x * w * 0.3 * a + d.x * 0.22 * b, c.y + nn.y * w * 0.3 * a + d.y * 0.22 * b, zz - 0.05 + s)
                          for a, b in ((1, 1), (-1, 1), (1, -1), (-1, -1), (0, 1.4)) for s in (0, 0.02)])
    rbox(g, WH, 0.92, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)
    blob(g, SPOT, 'K', -1.86, 1.16, 5.90, 0.16, seed=71)
    if R.at(2):
        for (tx, ty, w) in feathers[::2]:
            ball(g, G, (tx, ty, z - 0.05), 0.05, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):
        bell(g, R, (0.0, 0.04, 0.10), s=1.0)
        g.b(D, -0.40, 0.40, 0.30, 0.38, -0.08, 0.08)
    corebase.gyro(g, R, body=WH, heart=heart)
    corebase.gyro_rings(g, R)
    for k in range(8):
        a = k * math.pi / 4 + 0.2
        if k % 2: g.ob('Ring2', (0.90 * math.cos(a), 0.90 * math.sin(a), 0.0), (0.08, 0.06, 0.09), rot=(0, 0, a))
