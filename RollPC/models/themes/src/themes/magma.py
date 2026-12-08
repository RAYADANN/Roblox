# MAGMA — Root components (rank 10, tier 1), Root core (Power reactor with a molten lava-ball heart + flame crown)
# Read: lava golem — black basalt rock plates split by glowing-orange lava cracks, yellow-hot cores, ash-grey crust.
# Head = craggy rock skull with a molten mouth, lava eyes and a crown of jagged rock; pads = mini volcanoes with lava
# spilling down; legs = boulder shins with lava seams + rock-slab feet; forearms = massive rock gauntlets, boulder
# fists; back = cracked magma chamber with smoking vents; wings = lava eruption plumes with flying rocks. Tier 1.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ringc, ball, horn, bezier, rock, flame, shard

THEME = {
    'name': 'magma', 'core': 'reactor',
    'colors': {'Body': (0.30, 0.23, 0.21), 'Body2': (1.00, 0.40, 0.06), 'Body3': (1.00, 0.80, 0.18),
               'Body4': (0.45, 0.41, 0.39), 'Dark': (0.08, 0.06, 0.06), 'Ring1': (1.00, 0.40, 0.06), 'Ring2': (0.45, 0.41, 0.39)},
}
RK, LAVA, HOT, ASH = 'Body', 'Body2', 'Body3', 'Body4'


def crack(g, face, pl, pts, w=0.10, t=0.04, kind=LAVA):
    """zig-zag lava crack on an axis face: pts are (u, v) pairs"""
    from lib6 import fp
    for (a, b) in zip(pts[:-1], pts[1:]):
        g.st(kind, fp(face, pl, a[0], a[1], t * 0.5), fp(face, pl, b[0], b[1], t * 0.5), w, t,
             up={'F': (0, 0, 1), 'K': (0, 0, 1), 'S': (1, 0, 0), 'N': (1, 0, 0), 'T': (0, 1, 0)}[face])


def drip(g, x, y, z, L, w=0.09):
    g.b(LAVA, x - w, x + w, y - L, y, z, z + 0.08)
    g.b(HOT, x - w * 0.5, x + w * 0.5, y - L * 0.8, y - 0.02, z + 0.08, z + 0.10, flat=True)
    g.b(LAVA, x - w * 1.3, x + w * 1.3, y - L - 0.08, y - L + 0.04, z - 0.01, z + 0.10)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        rock(g, RK, (LX, 1.48, 0.0), (0.66, 0.44, 0.64), seed=3, n=16, jit=0.12)
        crack(g, 'F', 0.58, [(LX - 0.30, 1.80), (LX - 0.10, 1.56), (LX + 0.12, 1.62), (LX + 0.26, 1.24)])
        crack(g, 'S', LX + 0.60, [(-0.30, 1.76), (0.0, 1.50), (0.30, 1.30)])
        g.neon(R.at(1), 'F', 0.60, LX - 0.06, LX + 0.06, 1.30, 1.40, t=0.03)

    def foot(g, R):                                                                # basalt slab with lava toes
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.14, -0.86, 1.00)
        rock(g, RK, (LX, 0.44, 0.06), (0.70, 0.36, 0.92), seed=7, n=18, jit=0.10)
        for k in (-1, 0, 1):
            rock(g, ASH, (LX + k * 0.38, 0.22, 0.98), (0.18, 0.16, 0.20), seed=11 + k, n=10)
            g.b(LAVA, LX + k * 0.38 - 0.06, LX + k * 0.38 + 0.06, 0.14, 0.40, 0.78, 0.86)
        crack(g, 'S', LX + 0.66, [(-0.60, 0.30), (-0.10, 0.56), (0.40, 0.36)])

    def knee(g, R):
        rock(g, ASH, (LX, 2.02, 0.50), (0.36, 0.24, 0.22), seed=5, n=12)
        g.b(LAVA, LX - 0.06, LX + 0.06, 1.88, 2.16, 0.66, 0.72)

    def thigh(g, R):
        crack(g, 'F', 0.60, [(LX - 0.40, 2.70), (LX - 0.10, 2.44), (LX + 0.20, 2.50), (LX + 0.42, 2.20)])
    leg(g, R, thigh=RK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RK, chest=RK, belly=RK, skip=('abs', 'pecs'))
    # molten belly (hot core seen through cracked plates)
    g.b(LAVA, -0.80, 0.80, 3.30, 3.94, 0.36, 0.48)
    g.b(HOT, -0.40, 0.40, 3.46, 3.80, 0.48, 0.50)
    for (x, y, s) in ((-0.56, 3.62, 1), (0.10, 3.40, 2), (0.56, 3.72, 3), (-0.16, 3.84, 4)):
        rock(g, RK, (x, y, 0.50), (0.26, 0.14, 0.10), seed=s, n=10)
    # rock pec slabs with lava seams
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        rock(g, RK, ((x0 + x1) / 2, 5.16, 0.78), (0.38, 0.50, 0.14), seed=20 + sx, n=14, jit=0.10)
        crack(g, 'F', 0.88, [(x0 + 0.10, 5.50), ((x0 + x1) / 2, 5.20), (x1 - 0.12, 5.30), (x1 - 0.20, 4.80)])
    for (x, L) in ((-1.10, 0.30), (0.90, 0.40)):
        drip(g, x, 4.66, 0.80, L)
    rock(g, ASH, (-1.30, 5.80, -0.10), (0.30, 0.22, 0.40), seed=31, n=12)
    rock(g, ASH, (1.24, 5.84, 0.10), (0.26, 0.20, 0.36), seed=32, n=12)
    g.neon(R.at(1), 'F', 0.50, -0.30, 0.30, 3.88, 3.91, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    rock(g, RK, (0.0, 6.76, -0.02), (0.74, 0.68, 0.66), seed=41, n=22, jit=0.10)
    # heavy brow ridge + lava eyes
    g.b(D, -0.62, 0.62, 6.90, 7.08, 0.46, 0.64)
    for sx in (-1, 1):
        g.hull('Eyes', [(sx * 0.14, 6.80, 0.60), (sx * 0.46, 6.84, 0.56), (sx * 0.14, 6.92, 0.62), (sx * 0.44, 6.92, 0.58),
                        (sx * 0.14, 6.80, 0.66), (sx * 0.46, 6.84, 0.62), (sx * 0.14, 6.92, 0.68), (sx * 0.44, 6.92, 0.64)])
    # molten jagged mouth
    g.b(LAVA, -0.46, 0.46, 6.26, 6.56, 0.50, 0.64)
    g.b(HOT, -0.28, 0.28, 6.36, 6.46, 0.60, 0.66)
    g.teeth(RK, 'F', 0.64, -0.40, 0.40, 6.52, 4, h=0.10, t=0.05)
    g.teeth(RK, 'F', 0.64, -0.40, 0.40, 6.30, 4, h=0.08, t=0.05, down=False)
    drip(g, 0.24, 6.32, 0.58, 0.18, w=0.06)
    # crown of jagged basalt spikes with a lava crack
    for (x, z, h, tilt) in ((-0.44, 0.0, 0.62, -0.25), (0.0, -0.10, 0.84, 0.0), (0.44, 0.0, 0.66, 0.25), (-0.20, -0.36, 0.50, -0.1), (0.24, -0.38, 0.52, 0.1)):
        shard(g, RK, (x, 7.24, z), (tilt, 1.0, -0.1), h, 0.18, tip=0.5, n=5, rot=0.3)
    g.st(LAVA, (0.0, 7.30, 0.04), (0.0, 7.80, -0.06), 0.06, 0.03)
    crack(g, 'S', 0.72, [(-0.40, 7.10), (-0.10, 6.80), (0.20, 6.90), (0.40, 6.50)])
    g.neon(R.at(1), 'F', 0.36, -0.30, 0.30, 6.12, 6.15, t=0.03)


def arms(p, g, R):
    def fore(g, R):                                                               # massive rock gauntlet
        rock(g, RK, (2.09, 3.40, 0.0), (0.74, 0.62, 0.70), seed=51, n=18, jit=0.10)
        crack(g, 'F', 0.66, [(1.70, 3.86), (1.96, 3.50), (2.20, 3.56), (2.46, 3.00)])
        crack(g, 'S', 2.80, [(-0.40, 3.80), (0.0, 3.40), (0.40, 3.10)])
        rock(g, ASH, (2.70, 3.70, -0.30), (0.20, 0.24, 0.24), seed=52, n=10)
        g.neon(R.at(1), 'F', 0.68, 1.80, 2.40, 3.20, 3.23, t=0.03)

    def upper(g, R):
        rock(g, ASH, (2.30, 4.74, 0.10), (0.20, 0.30, 0.30), seed=53, n=10)

    def fist(g, R):                                                               # boulder fist with lava knuckles
        rock(g, RK, (2.08, 2.30, 0.06), (0.72, 0.48, 0.66), seed=54, n=18, jit=0.08)
        for i in range(4):
            x = 1.62 + i * 0.31
            g.b(LAVA, x - 0.10, x + 0.10, 2.16, 2.40, 0.62, 0.68)
    arm(g, R, upper=RK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RK, layers=1, skip=('front', 'crest'))
    # mini volcano: rocky cone, lava crater, lava spilling down the side
    octcone(g, RK, 2.04, 0.0, 0.78, 0.46, 6.40, 6.92)
    octcone(g, RK, 2.04, 0.0, 0.46, 0.32, 6.92, 7.20)
    octcol(g, LAVA, 2.04, 0.0, 0.36, 7.10, 7.26)
    octcol(g, HOT, 2.04, 0.0, 0.20, 7.22, 7.30)
    for a in (0.5, 1.6, 2.6, 3.7, 4.8):
        ball(g, LAVA, (2.04 + 0.30 * math.cos(a), 7.36, 0.30 * math.sin(a)), 0.09, n=6)
    for (x, z) in ((1.40, 0.40), (2.66, -0.30), (2.40, 0.50)):
        rock(g, ASH, (x, 6.50, z), 0.16, seed=int(x * 10), n=10)
    for (dx, dz, w) in ((0.10, 0.30, 0.26), (-0.30, 0.20, 0.18), (0.40, -0.10, 0.18)):
        g.taper(LAVA, (2.04 + dx * 0.5, 7.20, dz * 0.8), (2.04 + dx * 1.6, 6.48, dz * 2.4), w, 0.08, w * 1.3, 0.08, up=(0, 1, 0))
    drip(g, 2.22, 6.50, 0.74, 0.36)
    drip(g, 1.60, 6.50, 0.62, 0.24)
    if R.at(1):
        ball(g, G, (2.04, 7.40, 0.0), 0.08, n=6)
    crack(g, 'S', 2.84, [(-0.50, 6.30), (0.0, 5.90), (0.40, 6.10)])


def reactor(p, g, R):
    base.reactor(g, R, shell=RK)
    # cracked magma chamber: rock shell with a glowing molten window + 2 smoking vent pipes
    rock(g, RK, (0.0, 4.60, -1.42), (0.92, 0.98, 0.42), seed=61, n=20, jit=0.08)
    g.b(LAVA, -0.62, 0.62, 3.96, 5.26, -1.86, -1.70)
    g.b(HOT, -0.34, 0.34, 4.20, 5.00, -1.88, -1.84)
    for (x0, y0, x1, y1) in ((-0.62, 5.20, -0.86, 5.50), (0.62, 4.10, 0.88, 3.80), (0.40, 5.24, 0.70, 5.56)):
        g.st(LAVA, (x0, y0, -1.80), (x1, y1, -1.80), 0.10, 0.06)
    for (x, y, s) in ((-0.30, 4.30, 1), (0.28, 4.86, 2), (0.10, 4.18, 3)):
        rock(g, RK, (x, y, -1.88), (0.18, 0.12, 0.06), seed=70 + s, n=8)
    for sx in (-1, 1):
        cyl(g, ASH, (sx * 0.60, 5.70, -1.40), 0.14, 0.70, axis='y', n=6)
        cyl(g, D, (sx * 0.60, 6.06, -1.40), 0.17, 0.06, axis='y', n=6)
        ball(g, ASH, (sx * 0.62, 6.34, -1.42), 0.18, n=6)
        ball(g, ASH, (sx * 0.52, 6.58, -1.46), 0.12, n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(RK, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    # lava eruption plumes (outer orange, inner yellow) + flying rocks
    for (bx, by, h, w, lx) in ((1.20, 5.60, 2.20, 0.46, 0.55), (1.30, 5.30, 1.70, 0.36, 0.95)):
        a = Vector((bx, by, -1.76)); n = 4; prev = prevh = None
        for i in range(n + 1):
            f = i / n
            c = a + Vector((lx * h * f * (0.6 + 0.4 * f) * 1.1 + h * 0.05 * f, h * f * 0.95, 0))
            ww = w * (1 - f) ** 0.7 * (1 + 0.3 * math.sin(math.pi * f))
            def sec(wv, z0, z1):
                return [(c.x - wv * 0.6, c.y + wv * 0.4, z0), (c.x + wv * 0.6, c.y - wv * 0.4, z0),
                        (c.x - wv * 0.6, c.y + wv * 0.4, z1), (c.x + wv * 0.6, c.y - wv * 0.4, z1)] if wv > 0.02 else [tuple(c)]
            cur = sec(ww, -1.80, -1.70); curh = sec(ww * 0.45, -1.84, -1.66)
            if prev:
                g.hull(LAVA, prev + cur)
                if i < n: g.hull(HOT, prevh + curh)
            prev, prevh = cur, curh
    for (x, y, r, s) in ((3.20, 7.40, 0.20, 1), (2.90, 6.50, 0.16, 2), (3.40, 6.00, 0.14, 3), (2.60, 7.70, 0.12, 4)):
        rock(g, RK, (x, y, -1.76), r, seed=80 + s, n=10)
        g.b(LAVA, x - r * 0.4, x + r * 0.4, y - r * 1.4, y - r * 0.8, -1.78, -1.74)


def core(p, g, R):
    import corebase
    def heart(g, R):
        rock(g, RK, (0.0, 0.0, 0.0), 0.50, seed=91, n=16, jit=0.10)
        for (a, b) in (((-0.30, 0.30), (0.10, 0.0)), ((0.10, 0.0), (0.20, -0.36)), ((0.10, 0.0), (0.40, 0.20))):
            g.st('Glow', (a[0], a[1], 0.48), (b[0], b[1], 0.48), 0.07, 0.04)
    corebase.reactor(g, R, body=RK, heart=heart, skip=('top',))
    # flame crown (flammes)
    for (x, h, w) in ((-0.36, 0.40, 0.14), (0.0, 0.62, 0.20), (0.36, 0.44, 0.14)):
        flame(g, LAVA, (x, 1.10, 0.0), h, w, lean=(0.0, 0, 0), t=0.10)
        flame(g, HOT, (x, 1.10, 0.06), h * 0.6, w * 0.6, t=0.06)
