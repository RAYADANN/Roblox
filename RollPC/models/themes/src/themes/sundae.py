# SUNDAE — Kernel components (rank 12, tier 2), Root core (Cube vault holding a mini waffle cone; topper "cornet")
# Read: an ICE-CREAM SUNDAE — strawberry-pink and vanilla scoops, chocolate drizzle, whipped-cream swirls,
# a cherry on top, waffle cones/bowls with a grid pattern, rainbow sprinkles, wafer fans and rolled wafer sticks.
# Head = waffle bowl with a pink scoop, drizzle, whipped swirl and cherry; pads = big double scoops on wafer
# plates with sprinkles; legs = waffle-cone greaves + melting-scoop boots; forearms = waffle-cone gauntlets with
# a wafer-stick; chest = vanilla with chocolate drips; back = triple-scoop cone; wings = wafer fans + wafer rolls.
# Tier 2: glowing sprinkles and syrup lines.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5olib import cyl, ball, horn, bezier, leaf3

THEME = {
    'name': 'sundae', 'core': 'cube',
    'colors': {'Body': (0.97, 0.52, 0.66), 'Body2': (0.99, 0.95, 0.84), 'Body3': (0.40, 0.22, 0.13),
               'Body4': (0.90, 0.64, 0.32), 'Dark': (0.22, 0.13, 0.10)},
}
PINK, VAN, CHOC, WAF = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def wcone(g, cx, cz, r0, r1, y0, y1, n_rings=3, ribs=8):
    """waffle cone/frustum along Y with a chocolate-brown grid (r0 at y0, r1 at y1)"""
    octcone(g, WAF, cx, cz, r0, r1, y0, y1)
    for i in range(1, n_rings + 1):
        t = i / (n_rings + 1); y = y0 + (y1 - y0) * t; r = r0 + (r1 - r0) * t
        octcol(g, CHOC, cx, cz, r + 0.02, y - 0.025, y + 0.025)
    for k in range(ribs):
        a = 2 * PI * k / ribs + PI / ribs
        g.st(CHOC, (cx + (r0 + 0.01) * math.cos(a), y0 + 0.02, cz + (r0 + 0.01) * math.sin(a)),
             (cx + (r1 + 0.01) * math.cos(a), y1 - 0.02, cz + (r1 + 0.01) * math.sin(a)), 0.05, 0.05)


def scoop(g, c, r, kind=PINK, drips=5, drip_kind=None, seed=0):
    """ice-cream scoop: faceted ball + a frilly melting skirt"""
    x, y, z = c
    ball(g, kind, (x, y, z), (r, r * 0.86, r), n=8)
    octcol(g, kind, x, z, r * 1.04, y - r * 0.58, y - r * 0.38)
    for i in range(drips):
        a = 2 * PI * i / drips + seed
        L = r * (0.30 + 0.25 * ((i * 7 + seed * 3) % 3) / 2)
        g.b(drip_kind or kind, x + r * 0.98 * math.cos(a) - 0.06, x + r * 0.98 * math.cos(a) + 0.06, y - r * 0.58 - L, y - r * 0.40,
            z + r * 0.98 * math.sin(a) - 0.06, z + r * 0.98 * math.sin(a) + 0.06)


def drizzle(g, c, r, y, n=6, seed=0.0):
    """chocolate syrup ring + drips over a scoop"""
    x, z = c
    pts = [(x + r * math.cos(a), y + 0.05 * math.sin(3 * a + seed), z + r * math.sin(a)) for a in [k * 2 * PI / 10 for k in range(11)]]
    horn(g, CHOC, pts, 0.06, 0.06, n=5)
    for i in range(n):
        a = 2 * PI * i / n + seed
        g.b(CHOC, x + r * math.cos(a) - 0.05, x + r * math.cos(a) + 0.05, y - 0.16 - 0.08 * (i % 2), y, z + r * math.sin(a) - 0.05, z + r * math.sin(a) + 0.05)


def swirl(g, c, r, h, kind=VAN):
    """whipped-cream soft-serve swirl: 3 stacked shrinking rings + tip"""
    x, y, z = c
    for i in range(3):
        rr = r * (1 - 0.28 * i)
        ball(g, kind, (x, y + h * 0.28 * i, z), (rr, h * 0.20, rr), n=8)
    g.spike(kind, (x, y + h * 0.70, z), (x + 0.04, y + h, z), r * 0.40, r * 0.40)


def cherry(g, c, r, stem=2.6):
    x, y, z = c
    ball(g, PINK, (x, y, z), r, n=8)
    g.b(VAN, x + r * 0.20, x + r * 0.50, y + r * 0.20, y + r * 0.50, z + r * 0.80, z + r * 0.98)   # highlight
    horn(g, CHOC, bezier((x, y + r * 0.8, z), (x + 0.04, y + r * stem * 0.75, z), (x + r * 0.9, y + r * stem, z - 0.04), n=3), 0.035, 0.025, n=5)


def sprinkles(g, c, r, y, n=7, glow=False, seed=0):
    x, z = c
    kinds = (PINK, VAN, CHOC, G if glow else WAF)
    for i in range(n):
        a = 2.4 * i + seed; rr = r * (0.35 + 0.55 * ((i * 37) % 10) / 10)
        p = (x + rr * math.cos(a), y, z + rr * math.sin(a))
        g.ob(kinds[i % 4], p, (0.08, 0.03, 0.03), rot=(0, a, 0.3))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # waffle-cone greave (wide on top)
        wcone(g, LX, 0.0, 0.42, 0.66, 1.10, 1.92, n_rings=2)
        g.neon(R.at(2), 'F', 0.60, LX - 0.24, LX + 0.24, 1.32, 1.36, t=0.04)

    def foot(g, R):                                                                  # melting-scoop boot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.14, -0.84, 1.10)
        ball(g, VAN, (LX, 0.44, 0.20), (0.64, 0.40, 0.92), n=8)
        for (dx, dz, L) in ((-0.50, 0.70, 0.30), (0.50, 0.50, 0.24), (0.0, 1.04, 0.22), (0.54, -0.40, 0.28), (-0.54, -0.30, 0.22)):
            g.b(VAN, LX + dx - 0.10, LX + dx + 0.10, 0.10, 0.10 + L + 0.12, dz - 0.10, dz + 0.10)
        drizzle(g, (LX, 0.20), 0.52, 0.70, n=4, seed=0.5)
        g.b(CHOC, LX - 0.40, LX + 0.40, 0.70, 0.80, -0.50, 0.40)

    def knee(g, R):
        cherry(g, (LX, 2.04, 0.62), 0.18)

    def thigh(g, R):                                                                 # pink scoop thigh with drizzle
        drizzle(g, (LX, 0.0), 0.62, 2.70, n=5, seed=0.2)
        if R.at(2):
            sprinkles(g, (LX, 0.0), 0.50, 2.80, n=5, glow=True)
    leg(g, R, thigh=PINK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=VAN, chest=PINK, belly=WAF, skip=('abs',))
    # chocolate syrup drips from the collar over the vanilla chest, waffle-grid belly, a wafer belt
    g.b(CHOC, -1.48, 1.48, 5.60, 5.78, -0.90, 0.74)
    for i, x in enumerate((-1.30, -1.00, 1.00, 1.30, -0.40, 0.40)):
        L = (0.40, 0.70, 0.55, 0.30, 0.20, 0.26)[i]
        z = 0.74 if abs(x) < 0.6 else 0.72
        g.b(CHOC, x - 0.08, x + 0.08, 5.60 - L, 5.62, z, z + 0.08)
        ball(g, CHOC, (x, 5.60 - L, z + 0.04), 0.09, n=6)
    for y in (3.40, 3.60, 3.80):
        g.b(CHOC, -0.80, 0.80, y - 0.02, y + 0.02, 0.45, 0.50)
    for x in (-0.50, 0.0, 0.50):
        g.b(CHOC, x - 0.02, x + 0.02, 3.32, 3.92, 0.45, 0.50)
    g.b(WAF, -1.06, 1.06, 3.30, 3.40, -0.66, 0.66)
    if R.at(2):
        for (x, y) in ((-1.20, 4.40), (1.10, 4.20), (-0.90, 4.80), (1.30, 4.90)):
            g.ob(G, (x, y, 0.66), (0.08, 0.03, 0.03), rot=(0, 0, x * 0.7))


def head(p, g, R):
    base.neck(g, R)
    wcone(g, 0.0, 0.0, 0.52, 0.86, 6.10, 6.92, n_rings=2, ribs=10)                    # waffle bowl
    octcol(g, WAF, 0.0, 0.0, 0.92, 6.84, 6.98)                                          # bowl rim
    scoop(g, (0.0, 7.26, 0.0), 0.64, PINK, drips=6)
    drizzle(g, (0.0, 0.0), 0.50, 7.50, n=6)
    for a in range(6):                                                                  # whipped-cream ring
        an = a * PI / 3 + 0.3
        ball(g, VAN, (0.42 * math.cos(an), 7.70, 0.42 * math.sin(an)), (0.17, 0.14, 0.17), n=6)
    cherry(g, (0.0, 7.88, 0.04), 0.20, stem=1.4)
    sprinkles(g, (0.0, 0.10), 0.54, 7.62, n=8, glow=R.at(2), seed=1)
    # face on the bowl
    g.b(CHOC, -0.50, 0.50, 6.40, 6.74, 0.72, 0.80)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.10, sx * 0.40)), 6.48, 6.66, 0.78, 0.84)
        ball(g, PINK, (sx * 0.62, 6.34, 0.68), (0.10, 0.06, 0.04), n=6)                 # blush


def arms(p, g, R):
    def fore(g, R):                                                                  # waffle-cone gauntlet + wafer stick
        wcone(g, 2.09, 0.0, 0.70, 0.58, 2.84, 3.90, n_rings=2)
        octcol(g, VAN, 2.09, 0.0, 0.66, 3.82, 3.98)
        for a in (0.4, 1.6, 2.8, 4.0, 5.2):
            g.b(VAN, 2.09 + 0.64 * math.cos(a) - 0.07, 2.09 + 0.64 * math.cos(a) + 0.07, 3.60, 3.84,
                0.64 * math.sin(a) - 0.07, 0.64 * math.sin(a) + 0.07)
        cyl(g, WAF, (2.80, 3.40, -0.10), 0.10, 1.40, axis='y', n=8)                     # rolled wafer stick
        for y in (2.90, 3.20, 3.50, 3.80):
            octcol(g, CHOC, 2.80, -0.10, 0.11, y - 0.02, y + 0.02)
        g.neon(R.at(2), 'F', 0.66, 1.70, 2.48, 3.14, 3.18, t=0.03)

    def upper(g, R):
        drizzle(g, (1.98, 0.0), 0.44, 5.00, n=4, seed=1.0)

    def fist(g, R):
        block_fist(g, R, shell=VAN, knuckle=PINK, palm=CHOC)
    arm(g, R, upper=PINK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WAF, layers=1, skip=('front', 'side', 'crest', 'back'))
    # wafer plate + big double scoop (chocolate under strawberry) with drizzle and sprinkles
    for i in range(4):                                                                # wafer layers on the pad sides
        g.b(VAN if i % 2 else WAF, 1.20, 2.88, 5.66 + i * 0.18, 5.80 + i * 0.18, 0.76, 0.80)
    scoop(g, (2.04, 6.70, 0.0), 0.84, CHOC, drips=6, seed=0.3)
    scoop(g, (2.10, 7.16, 0.04), 0.52, VAN, drips=5, seed=1.1)
    drizzle(g, (2.10, 0.04), 0.42, 7.30, n=5, seed=0.7)
    sprinkles(g, (2.10, 0.04), 0.40, 7.50, n=6, glow=R.at(2), seed=2)
    g.neon(R.at(1), 'F', 0.80, 1.40, 2.66, 5.66, 5.69, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=PINK)
    # big waffle cone on the back, tip down, with three scoops and a wafer
    wcone(g, 0.0, -1.56, 0.12, 0.62, 3.50, 5.10, n_rings=3, ribs=8)
    octcol(g, WAF, 0.0, -1.56, 0.66, 5.04, 5.18)
    scoop(g, (-0.34, 5.40, -1.56), 0.36, VAN, drips=4)
    scoop(g, (0.34, 5.40, -1.56), 0.36, PINK, drips=4, seed=0.6)
    scoop(g, (0.0, 5.80, -1.56), 0.38, CHOC, drips=4, seed=1.2)
    cherry(g, (0.0, 6.18, -1.56), 0.13)
    g.ob(WAF, (0.40, 6.00, -1.50), (0.06, 0.30, 0.18), rot=(0, 0, -0.5))
    if R.at(2):
        sprinkles(g, (0.0, -1.56), 0.40, 6.02, n=6, glow=True, seed=3)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # wafer fan (fan-shaped wafer cookie) with grid ribs + two rolled wafer sticks + a pink scoop at the hinge
    hub = (1.30, 5.60, z)
    n = 6
    for i in range(n):
        a0 = math.radians(-10 + 80 * i / n); a1 = math.radians(-10 + 80 * (i + 1) / n)
        Rr = 1.95
        pts = [(hub[0], hub[1], z + s) for s in (-0.06, 0.06)]
        for a in (a0, a1):
            pts += [(hub[0] + Rr * math.cos(a), hub[1] + Rr * math.sin(a), z + s) for s in (-0.06, 0.06)]
        g.hull(WAF if i % 2 == 0 else VAN, pts)
        g.st(CHOC, (hub[0], hub[1], z + 0.07), (hub[0] + Rr * math.cos(a1), hub[1] + Rr * math.sin(a1), z + 0.07), 0.05, 0.03)
    for rr in (1.20, 1.70):
        pts = [(hub[0] + rr * math.cos(math.radians(a)), hub[1] + rr * math.sin(math.radians(a)), z + 0.07) for a in range(-10, 75, 14)]
        horn(g, CHOC, pts, 0.03, 0.03, n=4)
    for (a, L) in ((math.radians(-24), 1.80), (math.radians(78), 1.70)):
        e = (hub[0] + L * math.cos(a), hub[1] + L * math.sin(a), z - 0.12)
        g.taper(WAF, (hub[0], hub[1], z - 0.12), e, 0.18, 0.18, 0.18, 0.18)
        for k in range(1, 4):
            q = (hub[0] + L * k / 4 * math.cos(a), hub[1] + L * k / 4 * math.sin(a), z - 0.12)
            g.taper(CHOC, (q[0] - 0.03 * math.cos(a), q[1] - 0.03 * math.sin(a), q[2]), (q[0] + 0.03 * math.cos(a), q[1] + 0.03 * math.sin(a), q[2]), 0.20, 0.20, 0.20, 0.20)
    ball(g, PINK, (hub[0], hub[1], z), 0.30, n=8)
    if R.at(2):
        for a in (10, 40, 64):
            ball(g, G, (hub[0] + 1.86 * math.cos(math.radians(a)), hub[1] + 1.86 * math.sin(math.radians(a)), z + 0.08), 0.07, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # mini cone with a scoop + cherry
        wcone(g, 0.0, 0.0, 0.06, 0.28, -0.60, 0.08, n_rings=2, ribs=6)
        scoop(g, (0.0, 0.26, 0.0), 0.30, PINK, drips=4)
        cherry(g, (0.0, 0.56, 0.0), 0.09)
    corebase.cube(g, R, body=VAN, heart=heart)
