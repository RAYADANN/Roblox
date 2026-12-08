# SUNNY — Segfault components (rank 19, tier 3), Segfault core (Crystal pedestal holding a glowing sunflower)
# Read: sunflower — sunny yellow petals, seed-brown disc, leaf green stems, terracotta pots. Head = big sunflower
# with a smiling seed-disc face in a double ring of petals (topper "tournesol"); pads = layered big leaves with a
# sunflower bud; legs = green stems planted in terracotta flowerpot boots; forearms = leaf-wrapped stems with petal
# cuffs; chest = sun-ray plate; back = watering can; wings = fans of long petals. Tier 3: glowing petal tips,
# seed sparks, water drops.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5plib import cyl, ringc, ball, horn, bezier, leafplate

THEME = {
    'name': 'sunny', 'core': 'crystal',
    'colors': {'Body': (0.99, 0.78, 0.10), 'Body2': (0.32, 0.64, 0.20), 'Body3': (0.38, 0.22, 0.10),
               'Body4': (0.86, 0.42, 0.20), 'Dark': (0.12, 0.11, 0.08), 'Ring1': (0.99, 0.78, 0.10), 'Ring2': (0.32, 0.64, 0.20)},
}
YEL, LEAF, SEED, POT = 'Body', 'Body2', 'Body3', 'Body4'


def petal(g, kind, c, a, L, w, z, t=0.08, tip=None):
    """flat pointed petal in the XY plane from centre c along angle a"""
    x, y = c
    d = Vector((math.cos(a), math.sin(a))); n = Vector((-d.y, d.x))
    p0 = Vector((x, y)) + d * 0.0
    pts = [p0 + n * w * 0.25, p0 - n * w * 0.25, p0 + d * L * 0.45 + n * w / 2, p0 + d * L * 0.45 - n * w / 2, p0 + d * L]
    g.hull(kind, [(p.x, p.y, z + s) for p in pts for s in (-t / 2, t / 2)])
    if tip:
        q = p0 + d * L * 0.86
        g.hull(tip, [(q.x + n.x * w * 0.12, q.y + n.y * w * 0.12, z + t / 2), (q.x - n.x * w * 0.12, q.y - n.y * w * 0.12, z + t / 2),
                     ((p0 + d * L).x, (p0 + d * L).y, z + t / 2)] + [(q.x, q.y, z + t / 2 + 0.02)])


def seeds(g, c, r, z, n=3):
    """seed-dot rings on a disc facing +z"""
    for ring_i in range(1, n + 1):
        rr = r * ring_i / (n + 0.5); m = 5 + ring_i * 3
        for k in range(m):
            a = 2 * math.pi * k / m + ring_i * 0.4
            x, y = c[0] + rr * math.cos(a), c[1] + rr * math.sin(a)
            g.b(D, x - 0.035, x + 0.035, y - 0.035, y + 0.035, z, z + 0.02, flat=True)


def leaf(g, a, b, w, z, kind=LEAF):
    leafplate(g, kind, a, b, w, z, t=0.07, veink=SEED)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # green stem thigh with a leaf
        octcol(g, LEAF, LX, 0.0, 0.58, 2.14, 2.72)
        for y in (2.30, 2.56):
            octcol(g, SEED, LX, 0.0, 0.60, y - 0.03, y + 0.03)
        g.taper(LEAF, (LX + 0.56, 2.44, 0.10), (LX + 1.00, 2.70, 0.44), 0.36, 0.06, 0.06, 0.04, up=(0, 1, 0))
        g.neon(R.at(3), 'F', 0.58, LX - 0.03, LX + 0.03, 2.20, 2.66, t=0.03)

    def shin(g, R):                                                               # stem with leaf node
        octcol(g, LEAF, LX, 0.0, 0.44, 1.10, 1.86)
        octcol(g, SEED, LX, 0.0, 0.48, 1.46, 1.54)
        g.taper(LEAF, (LX + 0.40, 1.52, 0.0), (LX + 0.90, 1.80, -0.20), 0.40, 0.06, 0.08, 0.04, up=(0, 1, 0))
        g.taper(LEAF, (LX - 0.10, 1.52, 0.42), (LX - 0.20, 1.80, 0.86), 0.36, 0.06, 0.08, 0.04, up=(0, 1, 0))
        g.neon(R.at(2), 'S', LX + 0.46, -0.20, 0.20, 1.24, 1.28, t=0.03)

    def foot(g, R):                                                               # terracotta flowerpot boot
        octcone(g, POT, LX, 0.10, 0.52, 0.66, 0.0, 0.62)
        octcol(g, POT, LX, 0.10, 0.72, 0.62, 0.84)
        octcol(g, SEED, LX, 0.10, 0.60, 0.84, 0.86)                                # soil
        g.b(D, LX - 0.58, LX + 0.58, 0.0, 0.06, -0.48, 0.68)
        disc(g, YEL, (LX, 0.32, 0.66), 0.16, 0.04, axis='z', n=8)
        for k in range(6):
            a = 2 * math.pi * k / 6
            g.b(YEL, LX + 0.26 * math.cos(a) - 0.04, LX + 0.26 * math.cos(a) + 0.04, 0.32 + 0.26 * math.sin(a) - 0.04,
                0.32 + 0.26 * math.sin(a) + 0.04, 0.62, 0.68)
        g.neon(R.at(1), 'S', LX + 0.72, -0.40, 0.40, 0.72, 0.75, t=0.03)
    leg(g, R, thigh=LEAF, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=YEL, chest=YEL, belly=SEED, skip=('abs', 'pecs'))
    # seed-pattern belly
    g.b(SEED, -0.78, 0.78, 3.30, 3.96, 0.42, 0.54)
    for i in range(6):
        for j in range(2):
            x = -0.62 + i * 0.25 + (0.12 if j else 0); y = 3.48 + j * 0.28
            g.hull(YEL if (i + j) % 3 == 0 else D, [(x - 0.06, y, 0.54), (x + 0.06, y, 0.54), (x, y + 0.10, 0.54), (x, y - 0.10, 0.54),
                                                     (x, y, 0.58)])
    # sun-ray plate radiating around the core bay
    cx, cy = 0.0, 4.70
    for k in range(12):
        a = 2 * math.pi * k / 12 + math.pi / 12
        x0, y0 = cx + 0.86 * math.cos(a), cy + 0.80 * math.sin(a)
        x1, y1 = cx + 1.44 * math.cos(a), cy + 1.06 * math.sin(a)
        g.taper(POT if k % 2 else SEED, (x0, y0, 0.72), (x1, y1, 0.74), 0.30, 0.10, 0.06, 0.08, up=(0, 0, 1))
    if R.at(3):
        for sx in (-1, 1):
            g.b(G, *sorted((sx * 1.10, sx * 1.30)), 5.50, 5.54, 0.74, 0.78)
    # leafy collar
    for sx in (-1, 1):
        g.taper(LEAF, (sx * 0.20, 5.80, 0.50), (sx * 1.10, 5.70, 0.80), 0.36, 0.06, 0.08, 0.04, up=(0, 1, 0))


def head(p, g, R):
    base.neck(g, R)
    g.b(LEAF, -0.30, 0.30, 6.10, 6.40, -0.30, 0.20)                               # stem neck
    cy = 7.02
    # double ring of petals
    for k in range(12):
        a = 2 * math.pi * k / 12
        petal(g, POT, (0.0, cy), a + math.pi / 12, 1.16, 0.44, 0.04, t=0.06)
        petal(g, YEL, (0.0, cy), a, 1.12, 0.50, 0.12, t=0.08, tip=G if R.at(3) else None)
    # seed disc (face)
    cyl(g, SEED, (0.0, cy, 0.12), 0.74, 0.40, axis='z', n=12)
    cyl(g, SEED, (0.0, cy, 0.36), 0.62, 0.12, axis='z', n=12)
    seeds(g, (0.0, cy), 0.66, 0.32, n=2)
    # happy face: arched eyes + smile + rosy cheeks
    for sx in (-1, 1):
        g.hull('Eyes', [(sx * 0.32 - 0.12, cy + 0.10, 0.42), (sx * 0.32 + 0.12, cy + 0.10, 0.42), (sx * 0.32, cy + 0.24, 0.42),
                        (sx * 0.32 - 0.12, cy + 0.10, 0.45), (sx * 0.32 + 0.12, cy + 0.10, 0.45), (sx * 0.32, cy + 0.24, 0.45)])
        ball(g, POT, (sx * 0.42, cy - 0.12, 0.42), (0.08, 0.06, 0.03), n=6)
    for k in range(5):
        a = math.pi + math.pi * (k + 0.5) / 5
        x, y = 0.22 * math.cos(a), cy - 0.08 + 0.18 * math.sin(a)
        g.b('Eyes', x - 0.05, x + 0.05, y - 0.04, y + 0.04, 0.42, 0.45)
    # green sepal back
    cyl(g, LEAF, (0.0, cy, -0.20), 0.60, 0.30, axis='z', n=10)
    for k in range(8):
        a = 2 * math.pi * k / 8
        g.taper(LEAF, (0.40 * math.cos(a), cy + 0.40 * math.sin(a), -0.10), (0.86 * math.cos(a), cy + 0.86 * math.sin(a), 0.00),
                0.24, 0.06, 0.04, 0.04, up=(0, 0, 1))


def arms(p, g, R):
    def upper(g, R):
        octcol(g, LEAF, 1.98, 0.0, 0.44, 4.30, 5.08)
        octcol(g, SEED, 1.98, 0.0, 0.46, 4.66, 4.72)

    def fore(g, R):                                                               # stem forearm wrapped in leaves
        octcol(g, LEAF, 2.09, 0.0, 0.48, 2.86, 3.96)
        leaf(g, (2.40, 2.96), (2.96, 3.90), 0.34, 0.50)
        leaf(g, (1.80, 3.00), (1.30, 3.90), 0.30, 0.50)
        g.taper(LEAF, (2.50, 3.50, 0.0), (3.02, 3.70, -0.10), 0.42, 0.06, 0.06, 0.04, up=(0, 1, 0))
        for k in range(8):                                                        # petal cuff at the wrist
            a = 2 * math.pi * k / 8
            g.taper(YEL if k % 2 else POT, (2.09 + 0.40 * math.cos(a), 2.92, 0.40 * math.sin(a)),
                    (2.09 + 0.78 * math.cos(a), 3.16, 0.78 * math.sin(a)), 0.30, 0.06, 0.06, 0.04, up=(0, 1, 0))
        g.neon(R.at(2), 'F', 0.50, 2.04, 2.14, 3.10, 3.86, t=0.03)
        if R.at(3):
            for k in range(0, 8, 2):
                a = 2 * math.pi * k / 8
                ball(g, G, (2.09 + 0.80 * math.cos(a), 3.18, 0.80 * math.sin(a)), 0.05, n=6)

    def fist(g, R):
        block_fist(g, R, shell=LEAF, knuckle=YEL)
    arm(g, R, upper=LEAF, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=YEL, layers=1, skip=('front', 'side', 'crest'))
    g.b(SEED, 1.24, 2.84, 6.40, 6.50, -0.70, 0.70)                                # soil top
    # three big layered leaves fanning outwards/up
    for (a, L, w, kind) in ((0.42, 1.50, 0.62, LEAF), (0.95, 1.16, 0.54, LEAF), (0.05, 1.30, 0.50, LEAF)):
        x0, y0 = 1.62, 6.50
        x1, y1 = x0 + L * math.cos(a), y0 + L * math.sin(a)
        g.hull(kind, [(x0, y0, -0.06), (x0, y0, 0.06)] + [(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + 0.04, s * w * math.sin(math.pi * u) ** 0.8)
                                                        for u in (0.3, 0.55, 0.8) for s in (-1, 1)] + [(x1, y1, 0.0)])
        g.st(SEED, (x0, y0 + 0.05, 0.0), (x1, y1 + 0.03, 0.0), 0.04, 0.03)
    # sunflower bud on a short stem
    octcol(g, LEAF, 1.90, -0.10, 0.08, 6.50, 6.90)
    ball(g, LEAF, (1.90, 7.02, -0.10), (0.24, 0.20, 0.24), n=8)
    for k in range(6):
        a = 2 * math.pi * k / 6
        g.spike(YEL, (1.90 + 0.14 * math.cos(a), 7.12, -0.10 + 0.14 * math.sin(a)),
                (1.90 + 0.26 * math.cos(a), 7.40, -0.10 + 0.26 * math.sin(a)), 0.16, 0.06, up=(0, 1, 0))
    if R.at(3):
        ball(g, G, (1.90, 7.30, -0.10), 0.08, n=6)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.70, 5.90, 5.94, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=LEAF)
    # green watering can: body, handle loop, long spout with rose head, painted sunflower
    cyl(g, YEL, (0.0, 4.40, -1.76), 0.70, 0.66, axis='y', n=10)
    cyl(g, D, (0.0, 4.75, -1.76), 0.72, 0.06, axis='y', n=10)
    horn(g, D, [(0.0, 4.76, -1.30), (0.0, 5.40, -1.40), (0.0, 5.50, -1.90), (0.0, 4.80, -2.20)], 0.06, 0.06, n=6)
    horn(g, YEL, [(-0.50, 4.20, -1.76), (-0.90, 4.80, -1.80), (-1.20, 5.50, -1.84)], 0.12, 0.08, n=6)
    cyl(g, POT, (-1.22, 5.56, -1.84), 0.10, 0.18, axis='y', n=8, r2=0.18)
    disc(g, LEAF, (0.0, 4.36, -2.46), 0.24, 0.04, axis='z', n=10)
    disc(g, SEED, (0.0, 4.36, -2.49), 0.11, 0.04, axis='z', n=8)
    if R.at(3):                                                                   # glowing water drops
        for (x, y) in ((-1.30, 5.36), (-1.40, 5.12), (-1.20, 5.00)):
            ball(g, G, (x, y, -1.84), 0.05, n=6)
    g.neon(R.at(2), 'K', -2.46, -0.40, 0.40, 4.70, 4.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(LEAF, 0.86, 1.24, 5.30, 6.20, -1.86, -1.56)
    disc(g, SEED, (1.10, 5.80, z - 0.10), 0.30, 0.10, axis='z', n=10)
    # fan of long petals
    for k, (a, L) in enumerate(((1.25, 1.90), (0.85, 2.30), (0.45, 2.40), (0.05, 2.20), (-0.35, 1.70))):
        petal(g, YEL if k % 2 == 0 else POT, (1.10, 5.80), a, L, 0.56, z - 0.03 * (k % 2), t=0.08, tip=G if R.at(3) else None)
    g.taper(LEAF, (1.10, 5.60, z + 0.04), (2.00, 4.70, z + 0.04), 0.40, 0.06, 0.06, 0.04, up=(0, 0, 1))
    if R.at(2):
        g.st(G, (1.30, 5.90, z + 0.06), (3.10, 6.80, z + 0.06), 0.03, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # sunflower blossom with glowing disc
        octcol(g, LEAF, 0.0, 0.0, 0.08, -0.76, -0.10)
        cy = 0.20
        for k in range(10):
            a = 2 * math.pi * k / 10
            petal(g, YEL, (0.0, cy), a, 0.54, 0.24, 0.0, t=0.06)
        cyl(g, SEED, (0.0, cy, 0.04), 0.24, 0.12, axis='z', n=10)
        disc(g, 'Glow', (0.0, cy, 0.11), 0.17, 0.03, axis='z', n=10)
        g.taper(LEAF, (0.0, -0.50, 0.0), (0.36, -0.30, 0.10), 0.20, 0.04, 0.04, 0.03, up=(0, 1, 0))
    corebase.crystal(g, R, body=LEAF, heart=heart)
