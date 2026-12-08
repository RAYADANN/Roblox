# SPARKLE — Core Dump components (rank 24, tier 3), Core Dump core (Crystal pedestal holding a brilliant gem with a bow)
# Read: GLAM GLITTER / magical-girl jewel box — hot pink + pearl white, lilac brilliant-cut gems in gold settings,
# big ribbon bows (topper = noeud), four-point twinkles everywhere, gold bangles and tiara.
# Head = round pink head with star eyes, gold tiara with a big gem and a side ribbon bow; pads = giant brilliant gems
# in gold prong settings; forearms = stacked gold bangles + puff sleeves; legs = platform boots with ankle bows;
# chest = corset with lace trim and a collar bow; back = huge gift bow with tails; wings = crystal fairy wings.
# Tier 3: lots of glow twinkles.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring, octax
from w5nlib import cyl, ringc, ball, horn, bezier, rbox, brilliant, star, sparkle, leaf3, diamonds

THEME = {
    'name': 'sparkle', 'core': 'crystal',
    'colors': {'Body': (0.98, 0.40, 0.70), 'Body2': (0.99, 0.94, 0.98), 'Body3': (0.68, 0.52, 0.99),
               'Body4': (1.00, 0.82, 0.36), 'Dark': (0.24, 0.10, 0.28), 'Ring1': (1.00, 0.82, 0.36), 'Ring2': (0.98, 0.40, 0.70)},
}
PINK, PEARL, LIL, GOLD = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def bow(g, c, s=1.0, kind=PINK, edge=PEARL, knot=None, axis='z', tails=True, t=0.10):
    """ribbon bow facing +axis (z: in XY plane; x: in ZY plane)"""
    x0, y0, z0 = c
    def M(u, v, w=0.0):
        if axis == 'z': return (x0 + u * s, y0 + v * s, z0 + w)
        if axis == '-z': return (x0 - u * s, y0 + v * s, z0 - w)
        return (x0 + w, y0 + v * s, z0 + u * s)
    for sx in (-1, 1):
        loop = [(sx * 0.10, 0.10), (sx * 0.10, -0.10), (sx * 0.62, 0.40), (sx * 0.74, 0.20), (sx * 0.74, -0.20), (sx * 0.62, -0.34)]
        g.hull(kind, [M(u, v, w) for (u, v) in loop for w in (-t / 2, t / 2)])
        g.hull(edge, [M(u * 1.0, v * 1.0, w) for (u, v) in ((sx * 0.62, 0.40), (sx * 0.74, 0.20), (sx * 0.74, -0.20), (sx * 0.62, -0.34),
                                                           (sx * 0.66, 0.40), (sx * 0.78, 0.20), (sx * 0.78, -0.20), (sx * 0.66, -0.34))
                      for w in (-t / 2 - 0.01, t / 2 + 0.01)])
        g.hull(D, [M(u, v, w) for (u, v) in ((sx * 0.16, 0.08), (sx * 0.16, -0.06), (sx * 0.46, 0.16), (sx * 0.46, -0.12)) for w in (t / 2, t / 2 + 0.02)], flat=True)
        if tails:
            tl = [(sx * 0.06, -0.08), (sx * 0.20, -0.10), (sx * 0.46, -0.78), (sx * 0.30, -0.86), (sx * 0.24, -0.70)]
            g.hull(kind, [M(u, v, w - t * 0.6) for (u, v) in tl for w in (-t / 3, t / 3)])
    g.hull(knot or GOLD, [M(u, v, w) for u in (-0.14, 0.14) for v in (-0.14, 0.14) for w in (-t * 0.8, t * 0.8)])


def twinkle(g, c, r, axis='z', kind=G):
    sparkle(g, kind, c, r, t=0.04, axis=axis)


def setting(g, c, r, prongs=6, kind=GOLD):
    """gold cup + prongs holding a gem whose girdle is at c (table up)"""
    x, y, z = c
    cyl(g, kind, (x, y - r * 0.55, z), r * 0.55, r * 0.30, axis='y', n=8, r2=r * 0.80)
    for i in range(prongs):
        a = 2 * PI * i / prongs
        octax(g, kind, (x + r * 0.70 * math.cos(a), y - r * 0.50, z + r * 0.70 * math.sin(a)),
              (x + r * 1.02 * math.cos(a), y + r * 0.22, z + r * 1.02 * math.sin(a)), 0.045, 0.035)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # pearl boot shaft with pink lacing
        octcone(g, PEARL, LX, 0.0, 0.50, 0.60, 1.10, 1.86)
        octcol(g, PINK, LX, 0.0, 0.62, 1.76, 1.86)
        for k in range(4):
            y = 1.20 + k * 0.14
            g.ob(PINK, (LX, y, 0.60), (0.24, 0.025, 0.02), rot=(0, 0, 0.5 if k % 2 else -0.5))
        star(g, LIL, (LX + 0.60, 1.48, 0.0), 0.18, t=0.05, axis='x')
        g.neon(R.at(3), 'S', LX + 0.62, -0.30, 0.30, 1.80, 1.83, t=0.03)

    def foot(g, R):                                                               # platform boot + ankle bow
        g.b(LIL, LX - 0.58, LX + 0.58, 0.0, 0.30, -0.10, 1.06)                    # platform
        g.b(LIL, LX - 0.40, LX + 0.40, 0.0, 0.46, -0.84, -0.40)                   # heel block
        g.b(GOLD, LX - 0.60, LX + 0.60, 0.28, 0.34, -0.12, 1.08)
        rbox(g, PINK, LX - 0.52, LX + 0.52, 0.30, 0.80, -0.82, 0.60, c=0.14)
        rbox(g, PINK, LX - 0.46, LX + 0.46, 0.30, 0.62, 0.40, 1.04, c=0.16)
        bow(g, (LX, 0.70, 0.66), s=0.46, kind=PEARL, edge=PINK, axis='z', tails=False)
        if R.at(3):
            twinkle(g, (LX + 0.60, 0.16, 0.50), 0.14, axis='x')
        g.neon(R.at(1), 'S', LX + 0.58, -0.10, 1.00, 0.12, 0.16, t=0.03)

    def knee(g, R):
        brilliant(g, LIL, PEARL, (LX, 2.00, 0.50), 0.24, axis='z', h_c=0.30, h_p=0.5)
        ringc(g, GOLD, (LX, 2.00, 0.50), 0.22, 0.30, 0.06, axis='z', n=8)

    def thigh(g, R):
        diamonds(g, PEARL, G if R.at(3) else LIL, LX, 0.0, 0.60, 2.20, 2.66, rows=2, cols=8, t=0.04)
    leg(g, R, thigh=PINK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=PINK, chest=PEARL, belly=LIL, skip=('pecs',))
    for sx in (-1, 1):                                                            # sweetheart corset cups
        rbox(g, PINK, *sorted((sx * 0.72, sx * 1.44)), 4.66, 5.62, 0.60, 0.84, c=0.14)
        g.teeth(PEARL, 'F', 0.84, *sorted((sx * 0.74, sx * 1.42)), 4.70, 6, h=0.10, t=0.04, down=True)
        g.b(PEARL, *sorted((sx * 0.74, sx * 1.42)), 4.66, 4.72, 0.84, 0.88)
        for k in range(3):
            ball(g, GOLD, (sx * 0.98, 3.48 + k * 0.18, 0.52), (0.05, 0.05, 0.04), n=6)
    bow(g, (0.0, 5.62, 0.88), s=0.60, kind=PEARL, edge=PINK, knot=LIL, axis='z', tails=True)
    for (x, y, r) in ((-1.10, 5.30, 0.14), (1.16, 4.96, 0.12), (-1.24, 4.84, 0.10)):
        twinkle(g, (x, y, 0.86), r, kind=G if R.at(3) else GOLD)
    g.neon(R.at(1), 'F', 0.86, 0.80, 1.36, 5.56, 5.59, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, PINK, -0.62, 0.62, 6.10, 7.16, -0.62, 0.58, c=0.24)                  # round head
    g.b(PEARL, -0.46, 0.46, 6.30, 6.86, 0.52, 0.62)                              # face plate
    for sx in (-1, 1):                                                           # star eyes + blush
        star(g, 'Eyes', (sx * 0.22, 6.62, 0.64), 0.15, t=0.04)
        g.b(PINK, *sorted((sx * 0.28, sx * 0.42)), 6.36, 6.42, 0.62, 0.64)
    # tiara: gold band, points, central gem
    octcol(g, GOLD, 0.0, -0.02, 0.64, 7.00, 7.10, rz=0.62)
    for k in range(5):
        x = -0.48 + k * 0.24; h = 0.22 if k in (1, 3) else 0.14
        g.hull(GOLD, [(x - 0.08, 7.10, 0.56), (x + 0.08, 7.10, 0.56), (x - 0.08, 7.10, 0.62), (x + 0.08, 7.10, 0.62), (x, 7.10 + h, 0.58), (x, 7.10 + h, 0.60)])
    g.hull(GOLD, [(-0.14, 7.10, 0.54), (0.14, 7.10, 0.54), (-0.14, 7.10, 0.64), (0.14, 7.10, 0.64), (0, 7.62, 0.56), (0, 7.62, 0.62)])
    brilliant(g, LIL, PEARL, (0.0, 7.30, 0.66), 0.18, axis='z', h_c=0.30, h_p=0.5)
    # big side ribbon bow on top of the head
    bow(g, (0.30, 7.30, -0.20), s=0.62, kind=PINK, edge=PEARL, knot=GOLD, axis='z', tails=False, t=0.16)
    if R.at(3):
        twinkle(g, (-0.56, 7.60, 0.20), 0.16)
        twinkle(g, (0.80, 6.20, 0.40), 0.12)
    g.neon(R.at(1), 'F', 0.62, -0.40, 0.40, 6.22, 6.25, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                               # stacked gold bangles over a pearl glove
        octcol(g, PEARL, 2.09, 0.0, 0.56, 2.84, 3.96)
        for i, y in enumerate((2.90, 3.12, 3.34, 3.56)):
            octcol(g, GOLD if i % 2 == 0 else LIL, 2.09, 0.0, 0.66 - 0.02 * i, y, y + 0.14)
        brilliant(g, LIL, PEARL, (2.09, 3.20, 0.70), 0.18, axis='z', h_c=0.30, h_p=0.5)
        octcol(g, PINK, 2.09, 0.0, 0.66, 3.78, 3.96)
        if R.at(3):
            twinkle(g, (2.80, 3.70, 0.0), 0.16, axis='x')
            g.neon(True, 'F', 0.62, 1.70, 2.48, 3.74, 3.77, t=0.03)

    def upper(g, R):                                                              # puff sleeve
        ball(g, PINK, (2.00, 4.86, 0.0), (0.56, 0.36, 0.56), n=10)
        octcol(g, PEARL, 2.00, 0.0, 0.50, 4.46, 4.54)

    def fist(g, R):
        block_fist(g, R, shell=PINK, knuckle=GOLD, palm=PEARL)
    arm(g, R, upper=PINK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=PINK, layers=1, skip=('front', 'side', 'crest'))
    g.b(GOLD, 1.20, 2.86, 6.38, 6.46, -0.78, 0.78)
    # giant brilliant gem in a gold prong setting
    setting(g, (2.04, 7.06, 0.0), 0.74)
    brilliant(g, LIL, PEARL, (2.04, 7.06, 0.0), 0.74, axis='y', h_c=0.34, h_p=0.74, n=10)
    if R.at(3):
        cyl(g, G, (2.04, 7.32, 0.0), 0.22, 0.04, axis='y', n=10)
    for (c, r) in (((2.92, 6.10, 0.40), 0.16), ((1.30, 7.30, -0.40), 0.14), ((2.80, 7.36, -0.20), 0.12)):
        twinkle(g, c, r, kind=G if R.at(3) else GOLD)
    bow(g, (2.90, 6.04, 0.0), s=0.36, kind=PEARL, edge=LIL, axis='x', tails=False, t=0.08)
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.72, 5.76, t=0.03)
    if R.at(3):
        g.neon(True, 'F', 0.78, 1.40, 2.66, 6.20, 6.24, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=PINK)
    cz = -1.56
    bow(g, (0.0, 5.10, cz), s=1.40, kind=PINK, edge=PEARL, knot=LIL, axis='-z', tails=True, t=0.24)
    brilliant(g, LIL, PEARL, (0.0, 5.10, cz - 0.20), 0.20, axis='-z', h_c=0.30, h_p=0.4)
    if R.at(3):
        for (x, y, r) in ((-1.10, 5.90, 0.16), (1.00, 4.20, 0.14), (0.70, 6.10, 0.12)):
            twinkle(g, (x, y, cz - 0.16), r)
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.80, 3.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    # crystal fairy wings: big upper lobe + small lower lobe, pearl panes on lilac, glowing veins, twinkles
    leaf3(g, LIL, (1.06, 5.86, z), (3.00, 7.56, z), 0.68, t=0.06, pw=0.7)
    leaf3(g, PINK, (1.06, 5.40, z - 0.04), (2.64, 4.70, z - 0.04), 0.46, t=0.06, pw=0.7)
    for dz in (0.05, -0.05):
        leaf3(g, PEARL, (1.30, 6.04, z + dz), (2.78, 7.34, z + dz), 0.40, t=0.04, pw=0.7)
        leaf3(g, PEARL, (1.24, 5.32, z + dz - 0.02), (2.44, 4.82, z + dz - 0.02), 0.26, t=0.04, pw=0.7)
    for (a, b) in (((1.20, 5.96), (2.90, 7.46)), ((1.60, 6.30), (2.16, 7.30)), ((1.80, 6.40), (2.86, 6.66)), ((1.20, 5.36), (2.50, 4.78))):
        for dz in (0.10, -0.10):
            g.st(G if R.at(2) else GOLD, (a[0], a[1], z + dz), (b[0], b[1], z + dz), 0.04, 0.02)
    for (c, r) in (((3.02, 7.58, z - 0.10), 0.20), ((2.70, 4.66, z - 0.10), 0.16), ((2.30, 7.10, z - 0.12), 0.12), ((1.70, 6.90, z - 0.12), 0.10)):
        twinkle(g, c, r, kind=G if R.at(3) else GOLD)
    brilliant(g, LIL, PEARL, (1.10, 5.62, z + 0.14), 0.16, axis='z', h_c=0.3, h_p=0.4)


def core(p, g, R):
    import corebase
    def heart(g, R):
        brilliant(g, G, LIL, (0.0, -0.06, 0.0), 0.40, axis='y', h_c=0.34, h_p=0.80, n=10)
        bow(g, (0.0, 0.44, 0.22), s=0.44, kind=PINK, edge=PEARL, axis='z', tails=False, t=0.10)
    corebase.crystal(g, R, body=PINK, heart=heart, claws=True)
