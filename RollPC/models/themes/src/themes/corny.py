# CORNY — Corrupted components (rank 22, tier 3), Corrupted core (Crystal pedestal, corn-cob heart, popcorn ring)
# Read: corn on the cob. Kernel-grid cob head wrapped in peeling green husks + silk tuft, kernel chest with husk
# lapels, popcorn buckets on the pads, twin corn-cob jetpack, huge layered husk-leaf wings, cob shins + forearms with
# husk blades. Tier 3: huge husk wings, layered leaves, neon veins.
import base
from base import D, A, G, LX
from tlib import *
from w2clib import cyl, ring, gear, grid, stripes, bands, path

THEME = {
    'name': 'corny', 'core': 'crystal',
    'colors': {'Body': (1.00, 0.78, 0.12), 'Body2': (0.34, 0.66, 0.18), 'Body3': (1.00, 0.92, 0.46),
               'Body4': (0.88, 0.14, 0.16), 'Dark': (0.10, 0.16, 0.06), 'Ring1': (1.00, 0.95, 0.70)},
}
CN, HK, KL, RED = 'Body', 'Body2', 'Body3', 'Body4'
KK = (CN, KL)


def kernels(g, face, pl, u0, u1, v0, v1, nu, nv, sym=False):
    grid(g, KK, face, pl, u0, u1, v0, v1, nu, nv, t=0.07, gap=0.025, stagger=True, sym=sym)


def leaf(g, a, b, w, kind=HK, t=0.08, vein=False, bend=None):
    """husk leaf: wide base tapering to a point (optional mid bend point)"""
    a = Vector(a); b = Vector(b)
    if bend is not None:
        m = Vector(bend)
        g.taper(kind, tuple(a), tuple(m), w, t, w * 0.70, t)
        g.taper(kind, tuple(m), tuple(b), w * 0.70, t, w * 0.08, t * 0.6)
        if vein:
            g.taper(G, tuple(a.lerp(m, 0.1)), tuple(m.lerp(b, 0.7)), 0.05, t + 0.03, 0.03, t + 0.03)
    else:
        g.taper(kind, tuple(a), tuple(b), w, t, w * 0.08, t * 0.6)
        if vein:
            g.taper(G, tuple(a.lerp(b, 0.1)), tuple(a.lerp(b, 0.75)), 0.05, t + 0.03, 0.03, t + 0.03)


def popcorn(g, x, y, z, s=0.14, kind=KL):
    g.b(kind, x - s, x + s, y - s * 0.8, y + s * 0.8, z - s, z + s)
    g.b(kind, x - s * 0.7, x + s * 0.7, y - s, y + s, z - s * 0.7, z + s * 0.7)


def husk_foot(g, R):
    g.b(HK, LX - 0.64, LX + 0.64, 0.20, 0.78, -0.86, 1.10)
    g.b(D, LX - 0.72, LX + 0.72, 0.0, 0.20, -1.00, 1.24)
    for k in (-1, 0, 1):                                                            # husk toe leaves
        x = LX + k * 0.40
        leaf(g, (x, 0.40, 0.90), (x + k * 0.10, 0.16, 1.70), 0.40, t=0.10)
    g.neon(True, 'S', LX + 0.66, -0.70, 1.00, 0.30, 0.36)


def legs(p, g, R):
    base.legs(g, R, shell=CN, plate=CN, foot=husk_foot, skip=('shinplate', 'kneecap'))
    # corn-cob shin: kernel grid on front + outer side
    kernels(g, 'F', 0.60, LX - 0.56, LX + 0.56, 1.12, 1.86, 4, 4)
    kernels(g, 'S', LX + 0.62, -0.56, 0.56, 1.12, 1.86, 4, 4)
    # husk leaves wrapping the knee and rising over the thigh sides
    leaf(g, (LX + 0.60, 1.70, 0.20), (LX + 0.80, 2.70, 0.40), 0.46, vein=True)
    leaf(g, (LX - 0.60, 1.70, 0.20), (LX - 0.74, 2.60, 0.44), 0.40)
    g.b(HK, LX - 0.50, LX + 0.50, 1.84, 2.20, 0.48, 0.80)
    leaf(g, (LX, 1.90, 0.80), (LX, 2.50, 1.04), 0.44, vein=True)
    kernels(g, 'F', 0.64, LX - 0.44, LX + 0.44, 2.22, 2.74, 3, 2)


def torso(p, g, R):
    base.torso(g, R, shell=CN, chest=CN, belly=CN, skip=('pecs', 'abs'))
    # kernel chest plates + belly, husk lapels crossing from the shoulders
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(CN, x0, x1, 4.40, 5.66, 0.62, 0.74)
        kernels(g, 'F', 0.74, x0, x1, 4.42, 5.64, 3, 5)
        leaf(g, (sx * 1.40, 5.80, 0.80), (sx * 0.50, 3.70, 0.96), 0.46, vein=True, bend=(sx * 0.90, 4.80, 0.98))
    g.b(CN, -0.80, 0.80, 3.30, 3.96, 0.40, 0.46)
    kernels(g, 'F', 0.46, -0.80, 0.80, 3.32, 3.94, 5, 3)
    # green husk belt with a popcorn buckle
    g.b(HK, -1.08, 1.08, 3.04, 3.28, -0.66, 0.70)
    g.b(RED, -0.24, 0.24, 2.98, 3.34, 0.70, 0.78)
    g.b(KL, -0.16, 0.16, 3.06, 3.26, 0.78, 0.82)
    g.neon(True, 'F', 0.98, -0.06, 0.06, 5.40, 5.80)


def head(p, g, R):
    base.neck(g, R)
    # tall cob: rounded yellow core with kernel rows on the front + sides, eyes in a kernel gap
    g.b(CN, -0.66, 0.66, 6.12, 7.70, -0.60, 0.60)
    g.b(CN, -0.52, 0.52, 7.70, 7.96, -0.46, 0.46)
    kernels(g, 'F', 0.60, -0.64, 0.64, 7.00, 7.92, 5, 4)
    kernels(g, 'F', 0.60, -0.64, 0.64, 6.14, 6.44, 5, 1)
    for sx in (-1, 1):
        kernels(g, 'S' if sx > 0 else 'N', sx * 0.66, -0.56, 0.56, 6.20, 7.80, 4, 6)
    g.b(D, -0.58, 0.58, 6.48, 6.96, 0.60, 0.64)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.10, sx * 0.46))
        g.b('Eyes', x0, x1, 6.58, 6.86, 0.62, 0.70)
    # silk tuft on top (pale threads + dark tips)
    for (x, z, dx) in ((-0.20, 0.0, -0.30), (0.0, -0.10, 0.06), (0.20, 0.06, 0.32), (0.06, 0.20, 0.16)):
        g.st(KL, (x, 7.94, z), (x + dx, 8.18, z), 0.07, 0.07)
    # husk leaves peeling down from the back/sides (tier 3: big flared collar)
    for (sx, z1, w) in ((1, -0.10, 0.60), (-1, -0.10, 0.60)):
        leaf(g, (sx * 0.60, 6.30, -0.50), (sx * 1.18, 7.70, -0.40), w, vein=True, bend=(sx * 1.00, 7.00, -0.40))
        leaf(g, (sx * 0.56, 6.24, 0.30), (sx * 0.98, 7.20, 0.70), 0.44, bend=(sx * 0.88, 6.70, 0.56))
    leaf(g, (0.0, 6.30, -0.62), (0.0, 7.90, -0.96), 0.72, vein=True, bend=(0.0, 7.10, -0.90))
    g.vent('K', -0.60, -0.30, 0.30, 6.30, 6.60, 2, back=G)


def arms(p, g, R):
    base.arms(g, R, shell=CN, gaunt=CN, skip=('gauntside', 'gauntfront', 'flare'))
    # forearm = corn cob: kernel grid front + outer side; a sharp husk blade sweeping off the outer edge
    kernels(g, 'F', 0.62, 1.48, 2.70, 2.88, 3.92, 4, 4)
    kernels(g, 'S', 2.74, -0.58, 0.58, 2.88, 3.92, 4, 4)
    leaf(g, (2.86, 3.90, -0.20), (3.30, 2.40, 0.20), 0.46, vein=True, bend=(3.10, 3.20, 0.10))
    leaf(g, (2.84, 3.94, 0.30), (3.12, 4.60, 0.60), 0.30)
    g.b(HK, 1.40, 2.78, 2.72, 2.86, -0.66, 0.66)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CN, layers=3, skip=('crest', 'front'))
    kernels(g, 'F', 0.76, 1.30, 2.76, 5.92, 6.36, 5, 2)
    # popcorn bucket: red/cream striped tub overflowing with popcorn
    tub = (2.04, 6.82, 0.0)
    g.b(RED, 1.56, 2.52, 6.82, 7.24, -0.46, 0.46)
    for k in range(4):
        x = 1.62 + k * 0.24
        g.b(KL, x, x + 0.10, 6.82, 7.24, 0.46, 0.50, flat=True)
        g.b(KL, x, x + 0.10, 6.82, 7.24, -0.50, -0.46, flat=True)
    g.b(RED, 1.50, 2.58, 7.20, 7.28, -0.52, 0.52)
    for (x, z, y) in ((1.72, 0.22, 7.40), (2.10, -0.22, 7.40), (2.38, 0.24, 7.38), (1.98, 0.16, 7.42), (2.30, -0.06, 7.40), (1.76, -0.22, 7.38), (2.06, 0.40, 7.36)):
        popcorn(g, x, y, z, s=0.17)
    leaf(g, (2.84, 6.20, -0.40), (3.30, 7.30, -0.70), 0.42, vein=True)


def reactor(p, g, R):
    base.reactor(g, R, shell=HK)
    # twin corn-cob jetpack wrapped in husks, glowing exhausts
    for sx in (-1, 1):
        x = sx * 0.56
        cyl(g, CN, (x, 4.70, -1.42), 0.38, 2.00, 'y', n=8)
        kernels(g, 'K', -1.80, x - 0.30, x + 0.30, 3.90, 5.60, 3, 7)
        cyl(g, CN, (x, 5.78, -1.42), 0.26, 0.20, 'y', n=8)
        leaf(g, (x + sx * 0.30, 3.90, -1.30), (x + sx * 0.56, 5.60, -1.40), 0.40, vein=True)
        leaf(g, (x, 3.80, -1.10), (x, 5.20, -1.00), 0.40)
        cyl(g, D, (x, 3.66, -1.42), 0.26, 0.20, 'y', n=8)
        cyl(g, G, (x, 3.54, -1.42), 0.18, 0.06, 'y', n=8)
    for (x, dx) in ((-0.56, -0.2), (0.56, 0.2), (0.0, 0.0)):
        g.st(KL, (x, 5.86, -1.42), (x + dx, 6.30, -1.42), 0.06, 0.06)


def wings(p, g, R):
    base.wing_root(g, R)
    # huge layered husk leaves fanning out (tier 3), lit veins, a hanging corn cob
    leaf(g, (1.10, 5.80, -1.60), (2.60, 7.85, -1.66), 0.90, t=0.12, vein=True, bend=(1.90, 7.00, -1.64))
    leaf(g, (1.10, 5.50, -1.78), (3.50, 6.90, -1.84), 0.84, t=0.12, vein=True, bend=(2.40, 6.40, -1.82))
    leaf(g, (1.10, 5.20, -1.92), (3.40, 4.80, -1.96), 0.70, t=0.08, kind=HK, vein=True, bend=(2.30, 5.10, -1.94))
    g.b(CN, 1.00, 1.40, 5.20, 6.10, -1.80, -1.56)
    kernels(g, 'K', -1.80, 1.00, 1.40, 5.24, 6.06, 2, 4)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                # mini corn cob standing up
        g.b(CN, -0.28, 0.28, -0.70, 0.70, -0.28, 0.28)
        g.b(CN, -0.20, 0.20, 0.70, 0.86, -0.20, 0.20)
        kernels(g, 'F', 0.28, -0.26, 0.26, -0.64, 0.80, 2, 6)
        kernels(g, 'S', 0.28, -0.26, 0.26, -0.64, 0.80, 2, 6, sym=True)
        leaf(g, (0.24, -0.66, 0.0), (0.56, 0.60, 0.10), 0.30, vein=True)
        leaf(g, (-0.24, -0.66, 0.0), (-0.56, 0.60, 0.10), 0.30, vein=True)
        leaf(g, (0.0, -0.66, -0.24), (0.0, 0.50, -0.56), 0.30)
    corebase.crystal(g, R, body=HK, heart=heart, claws=True)
    # popcorn orbit (spins)
    g.ring('Ring1', 1.20, 0.06, 0.06, n=12)
    for k in range(8):
        a = k * math.pi / 4
        x, y = 1.20 * math.cos(a), 1.20 * math.sin(a)
        g.b('Ring1', x - 0.13, x + 0.13, y - 0.10, y + 0.10, -0.12, 0.12)
        g.b('Ring1', x - 0.09, x + 0.09, y - 0.14, y + 0.14, -0.09, 0.09)
