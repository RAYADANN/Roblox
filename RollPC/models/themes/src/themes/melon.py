# MELON — Corrupted components (rank 22, tier 3), Corrupted core (Fusion reactor around a striped melon ball)
# Read: WATERMELON — dark-green striped rind, pale rind band, red juicy flesh, black seeds, curly vines + leaves.
# Head = whole striped melon with a bite cut out (red flesh + seed face) and a stem/leaf; pads = half-melon domes cut
# open on top; legs = striped rind with slice shin guards + rind boots; forearms = rind gauntlets ending in a red
# flesh fist; back = big halved melon (flesh facing back) on vines; wings = fans of huge melon slices. Tier 3.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc
from w4ilib import cyl, ringc, ball, horn, _frame, rbox, sector, meridians, leafplate, curl

THEME = {
    'name': 'melon', 'core': 'reactor',
    'colors': {'Body': (0.20, 0.58, 0.20), 'Body2': (0.96, 0.24, 0.30), 'Body3': (0.86, 0.96, 0.62),
               'Body4': (0.07, 0.30, 0.10), 'Dark': (0.06, 0.07, 0.06), 'Ring1': (0.20, 0.58, 0.20), 'Ring2': (0.96, 0.24, 0.30)},
}
RIND, FLESH, PALE, STRIPE = 'Body', 'Body2', 'Body3', 'Body4'


def seed(g, c, s=0.06, rotz=0.0, d=(0, 0, 1)):
    g.ob(D, c, (s * 0.55, s, 0.025), rot=(0, 0, rotz)) if abs(d[2]) > 0.5 else g.ob(D, c, (s * 0.55, 0.025, s), rot=(0, rotz, 0))


def slice_(g, R, c, r, a0, a1, z, t=0.16, seeds=True, glow=False, n=6):
    """watermelon slice in the XY plane (apex at c, arc from a0..a1): flesh / pale / rind, seeds on both faces"""
    sector(g, FLESH, c, 0.0, r * 0.80, a0, a1, z - t / 2, z + t / 2, n=n)
    sector(g, PALE, c, r * 0.80, r * 0.88, a0, a1, z - t / 2 - 0.01, z + t / 2 + 0.01, n=n)
    sector(g, RIND, c, r * 0.88, r, a0, a1, z - t / 2 - 0.02, z + t / 2 + 0.02, n=n)
    for k in range(3):                                                               # rind stripes
        a = a0 + (a1 - a0) * (k + 0.5) / 3
        sector(g, STRIPE, c, r * 0.90, r * 1.01, a - 0.06, a + 0.06, z - t / 2 - 0.03, z + t / 2 + 0.03, n=1)
    if seeds:
        for (fr, fa) in ((0.45, 0.30), (0.62, 0.55), (0.45, 0.75), (0.66, 0.18), (0.66, 0.85), (0.30, 0.55)):
            a = a0 + (a1 - a0) * fa
            for sz in (1, -1):
                seed(g, (c[0] + r * fr * math.cos(a), c[1] + r * fr * math.sin(a), z + sz * (t / 2 + 0.01)), 0.07, a - math.pi / 2)
    if glow:
        sector(g, G, c, r * 0.20, r * 0.26, a0 + 0.1, a1 - 0.1, z - t / 2 - 0.02, z + t / 2 + 0.02, n=4)


def melonball(g, R, c, r, stripes=8, sq=1.0):
    ball(g, RIND, c, (r, r * sq, r), n=12)
    meridians(g, STRIPE, c, r * 1.01, n=stripes, w=r * 0.10, sq=sq)


def vine(g, pts, r=0.06):
    horn(g, STRIPE, pts, r, r * 0.6, n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, RIND, LX, 0.0, 0.60, 1.10, 1.86)
        for k in (-0.40, 0.0, 0.40):                                               # dark stripes wrapping the shin
            g.b(STRIPE, LX + k - 0.07, LX + k + 0.07, 1.10, 1.86, 0.56, 0.62)
            g.b(STRIPE, LX + 0.56, LX + 0.62, 1.10, 1.86, k - 0.07, k + 0.07)
        slice_(g, R, (LX, 1.10, 0.68), 0.86, math.radians(60), math.radians(120), 0.68, t=0.12)   # slice shin guard
        g.neon(R.at(2), 'S', LX + 0.62, -0.50, 0.50, 1.80, 1.83, t=0.03)

    def foot(g, R):                                                                 # half-melon rind boot
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.14, -0.90, 1.20)
        rbox(g, RIND, LX - 0.64, LX + 0.64, 0.14, 0.78, -0.86, 0.90, c=0.18)
        g.hull(RIND, [(LX + sx * 0.60, 0.14, z) for sx in (-1, 1) for z in (0.80, 1.20)] + [(LX + sx * 0.50, 0.56, 0.86) for sx in (-1, 1)]
               + [(LX + sx * 0.46, 0.30, 1.30) for sx in (-1, 1)])
        for k in (-0.36, 0.0, 0.36):
            g.hull(STRIPE, [(LX + k + s, 0.14, 1.26) for s in (-0.07, 0.07)] + [(LX + k + s, 0.62, 0.90) for s in (-0.07, 0.07)]
                   + [(LX + k + s, 0.14, 1.32) for s in (-0.07, 0.07)] + [(LX + k + s, 0.66, 0.94) for s in (-0.07, 0.07)])
        g.b(FLESH, LX - 0.54, LX + 0.54, 0.62, 0.80, -0.76, 0.80)                   # red flesh cuff
        g.neon(R.at(1), 'S', LX + 0.64, -0.70, 0.70, 0.40, 0.44, t=0.03)

    def knee(g, R):
        ball(g, RIND, (LX, 2.00, 0.50), 0.34, n=8)
        meridians(g, STRIPE, (LX, 2.00, 0.50), 0.345, n=6, w=0.04)
        g.spike(FLESH if not R.at(3) else G, (LX, 2.10, 0.78), (LX, 2.36, 1.02), 0.20, 0.14, up=(1, 0, 0))

    def thigh(g, R):
        for k in (-0.36, 0.0, 0.36):
            g.b(STRIPE, LX + k - 0.07, LX + k + 0.07, 2.16, 2.72, 0.58, 0.62)
    leg(g, R, thigh=RIND, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RIND, chest=RIND, belly=FLESH, skip=('pecs', 'abs'))
    for sx in (-1, 1):                                                               # cut-melon pecs: rind rim, red flesh, seeds
        g.b(RIND, *sorted((sx * 0.72, sx * 1.46)), 4.62, 5.70, 0.62, 0.76)
        g.b(PALE, *sorted((sx * 0.78, sx * 1.40)), 4.68, 5.64, 0.76, 0.80)
        g.b(FLESH, *sorted((sx * 0.84, sx * 1.34)), 4.74, 5.58, 0.80, 0.86)
        for (u, v) in ((0.98, 5.40), (1.20, 5.24), (0.96, 5.02), (1.20, 4.90), (1.06, 4.84)):
            seed(g, (sx * u, v, 0.87), 0.07, 0.3 * sx)
        g.neon(R.at(2), 'F', 0.80, *sorted((sx * 0.76, sx * 1.42)), 4.64, 4.67, t=0.03)
    # belly = cut-open melon: pale rim + red flesh with seeds
    g.b(PALE, -0.84, 0.84, 3.30, 3.96, 0.40, 0.50)
    g.b(FLESH, -0.76, 0.76, 3.36, 3.90, 0.50, 0.60)
    for (x, y) in ((-0.50, 3.70), (-0.20, 3.52), (0.10, 3.74), (0.40, 3.54), (0.60, 3.78), (-0.66, 3.46)):
        seed(g, (x, y, 0.61), 0.07)
    # vines climbing the chest frame
    vine(g, [(-1.40, 3.40, 0.70), (-1.30, 4.00, 0.80), (-1.46, 4.50, 0.80)], 0.06)
    curl(g, STRIPE, (-1.20, 3.30, 0.78), 0.20, turns=1.2, axis='z', n=10, sz=0.04)
    leafplate(g, RIND, (1.10, 3.30), (1.50, 3.70), 0.24, 0.72, t=0.05, veink=STRIPE)
    # top-tier: glowing seed core lines
    g.neon(R.at(3), 'F', 0.60, -0.70, 0.70, 3.62, 3.65, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    c = (0.0, 6.88, -0.04)
    melonball(g, R, c, 0.80, stripes=10, sq=0.94)
    # the "bite": a flat cut face on the front showing flesh + pale rind + seed face
    disc(g, PALE, (0.0, 6.88, 0.62), 0.62, 0.12, axis='z', n=12)
    disc(g, FLESH, (0.0, 6.88, 0.66), 0.54, 0.12, axis='z', n=12)
    for sx in (-1, 1):                                                              # seed eyes (glowing) + brows
        g.ob('Eyes', (sx * 0.22, 6.98, 0.74), (0.08, 0.13, 0.03), rot=(0, 0, sx * 0.35))
        g.ob(D, (sx * 0.22, 7.16, 0.74), (0.14, 0.03, 0.03), rot=(0, 0, -sx * 0.30))
    for k in range(5):                                                              # seed grin
        x = -0.28 + k * 0.14
        g.ob(D, (x, 6.66 - 0.05 * (1 - abs(k - 2) / 2), 0.735), (0.04, 0.06, 0.02), rot=(0, 0, 0.3 * (k - 2)))
    # stem + leaf + curly tendril on top
    horn(g, STRIPE, [(0.0, 7.60, -0.04), (0.06, 7.80, -0.08), (0.18, 7.92, -0.06)], 0.08, 0.05)
    leafplate(g, RIND, (0.10, 7.72), (0.66, 8.08), 0.22, -0.10, t=0.05, veink=STRIPE)
    curl(g, STRIPE, (-0.30, 7.86, -0.10), 0.16, turns=1.4, axis='z', n=10, sz=0.035)
    if R.at(3):
        g.neon(True, 'F', 0.72, -0.40, 0.40, 6.50, 6.53, t=0.02)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, RIND, 2.09, 0.0, 0.66, 2.84, 3.96)
        for k in (-0.40, 0.0, 0.40):
            g.b(STRIPE, 2.09 + k - 0.07, 2.09 + k + 0.07, 2.84, 3.96, 0.62, 0.68)
            g.b(STRIPE, 2.72, 2.78, 2.84, 3.96, k - 0.07, k + 0.07)
        # blade-slice on the outer forearm
        slice_(g, R, (2.80, 2.90, 0.0), 1.10, math.radians(55), math.radians(95), 0.0, t=0.12, glow=R.at(3)) if False else None
        g.hull(FLESH, [(2.78, y, z) for y in (2.94, 3.90) for z in (-0.50, 0.50)] + [(3.10, 3.42, z) for z in (-0.40, 0.40)])
        g.hull(PALE, [(3.10, 3.42, z) for z in (-0.42, 0.42)] + [(3.16, 3.42, z) for z in (-0.42, 0.42)] + [(2.80, 2.92, 0), (2.80, 3.92, 0)])
        for (y, z) in ((3.20, -0.20), (3.60, 0.18), (3.40, 0.0)):
            g.ob(D, (2.96, y, z), (0.025, 0.07, 0.04))
        g.neon(R.at(1), 'F', 0.68, 1.60, 2.58, 3.86, 3.89, t=0.03)

    def upper(g, R):
        for k in (-0.24, 0.24):
            g.b(STRIPE, 2.0 + k - 0.06, 2.0 + k + 0.06, 4.30, 5.08, 0.40, 0.45)

    def fist(g, R):                                                                  # red flesh fist with seed knuckles
        block_fist(g, R, shell=FLESH, knuckle=PALE, palm=RIND)
        for i in range(4):
            x0 = 1.43 + i * 0.33
            seed(g, (x0 + 0.15, 2.05, 0.63), 0.06)
    arm(g, R, upper=RIND, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RIND, layers=1, skip=('front', 'crest', 'side'))
    # half-melon dome, cut flat on top showing red flesh
    c = (2.04, 6.30, 0.0)
    for i, (r, y0, y1) in enumerate(((0.92, 5.70, 6.00), (0.86, 6.00, 6.30), (0.74, 6.30, 6.56))):
        octcol(g, RIND, c[0], c[2], r, y0, y1, cut=0.36)
    meridians(g, STRIPE, (c[0], 5.70, c[2]), 0.93, n=8, w=0.06, lat=0.0, k=1) if False else None
    for j in range(8):                                                               # vertical stripes on the dome
        a = 2 * math.pi * j / 8 + math.pi / 8
        g.hull(STRIPE, [(c[0] + 0.94 * math.cos(a) + dx, y, c[2] + 0.94 * math.sin(a) + dz) for y in (5.70, 6.0) for (dx, dz) in ((0.06 * math.sin(a), -0.06 * math.cos(a)), (-0.06 * math.sin(a), 0.06 * math.cos(a)))]
               + [(c[0] + 0.78 * math.cos(a), 6.54, c[2] + 0.78 * math.sin(a))])
    octcol(g, PALE, c[0], c[2], 0.72, 6.56, 6.62, cut=0.36)
    octcol(g, FLESH, c[0], c[2], 0.64, 6.56, 6.80, cut=0.36)                        # flesh top
    for k in range(7):
        a = 2 * math.pi * k / 7
        g.ob(D, (c[0] + 0.40 * math.cos(a), 6.81, c[2] + 0.40 * math.sin(a)), (0.05, 0.02, 0.08), rot=(0, -a, 0))
    # a slice stuck into the flesh like a crest
    slice_(g, R, (2.04, 6.70, 0.0), 0.86, math.radians(60), math.radians(120), 0.0, t=0.12, glow=R.at(3))
    g.neon(R.at(2), 'S', 2.96, -0.40, 0.40, 5.86, 5.89, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=RIND)
    # big halved melon on the back: flesh faces backwards
    cx, cy = 0.0, 5.10
    for i, (r, z0, z1) in enumerate(((0.92, -1.40, -1.52), (0.98, -1.52, -1.66))):
        g.hull(RIND, [(cx + r * math.cos(a), cy + r * math.sin(a) * 0.98, z) for a in [k * math.pi / 6 for k in range(12)] for z in (z0, z1)])
    for k in range(12):                                                              # rind stripes on the rim
        a = k * math.pi / 6
        if k % 2: g.ob(STRIPE, (cx + 1.00 * math.cos(a), cy + 1.00 * math.sin(a), -1.58), (0.06, 0.10, 0.10), rot=(0, 0, a))
    g.hull(PALE, [(cx + 0.92 * math.cos(a), cy + 0.92 * math.sin(a), z) for a in [k * math.pi / 6 for k in range(12)] for z in (-1.66, -1.70)])
    g.hull(FLESH, [(cx + 0.82 * math.cos(a), cy + 0.82 * math.sin(a), z) for a in [k * math.pi / 6 for k in range(12)] for z in (-1.70, -1.76)])
    for ring_r, n in ((0.36, 6), (0.62, 9)):
        for k in range(n):
            a = 2 * math.pi * k / n + ring_r
            g.ob(D, (cx + ring_r * math.cos(a), cy + ring_r * math.sin(a), -1.775), (0.045, 0.08, 0.02), rot=(0, 0, a))
    if R.at(2):
        ball(g, G, (cx, cy, -1.78), 0.16, n=8)
    # vines + leaves around it
    vine(g, [(-0.90, 3.60, -1.40), (-1.00, 4.20, -1.60), (-0.96, 4.60, -1.70)], 0.06)
    leafplate(g, RIND, (0.60, 3.70), (1.10, 3.40), 0.24, -1.62, t=0.05, veink=STRIPE)
    leafplate(g, RIND, (-0.50, 6.10), (-0.95, 6.60), 0.22, -1.66, t=0.05, veink=STRIPE)
    curl(g, STRIPE, (0.70, 6.30, -1.68), 0.20, turns=1.4, axis='z', n=10, sz=0.04)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(RIND, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    apex = (1.10, 5.60)
    fan = [(52, 86, 2.30), (18, 50, 2.42), (-16, 16, 2.30)]
    if R.at(3): fan.append((-48, -18, 1.90))
    for i, (a0, a1, r) in enumerate(fan):
        slice_(g, R, (apex[0], apex[1], 0), r, math.radians(a0), math.radians(a1), -1.70 - 0.04 * (i % 2), t=0.14, glow=R.at(2), n=4)
    curl(g, STRIPE, (1.30, 5.20, -1.86), 0.18, turns=1.3, axis='z', n=10, sz=0.04)


def core(p, g, R):
    import corebase
    def heart(g, R):
        melonball(g, R, (0.0, 0.0, 0.10), 0.52, stripes=8)
        g.hull(FLESH, [(x, y, 0.56) for x in (-0.30, 0.30) for y in (-0.30, 0.30)] + [(x, y, 0.64) for x in (-0.26, 0.26) for y in (-0.26, 0.26)])
        for (x, y) in ((-0.12, 0.10), (0.12, 0.10), (0.0, -0.12)):
            g.ob(G, (x, y, 0.65), (0.04, 0.07, 0.02))
    corebase.reactor(g, R, body=RIND, heart=heart)
    corebase.reactor_ring(g, R, 'Ring1', 1.00)
    for k in range(10):
        a = k * math.pi / 5
        g.ob('Ring2', (1.16 * math.cos(a), 1.16 * math.sin(a), 0.0), (0.05, 0.09, 0.05), rot=(0, 0, a))
