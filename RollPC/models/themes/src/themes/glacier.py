# GLACIER — Overflow components (rank 9, tier 1), Overflow core (Cube vault = ice cube with a snowflake heart)
# Read: a walking glacier — pale ice-blue blocks with deep-blue crevasses, thick white snow caps on every top surface,
# icicles hanging off every edge. Head = snow-capped mountain peaks (jagged), pads = flat iceberg slabs with
# big snow piles + long icicles, back = frozen block with a snowflake, wings = jagged ice-floe sheets.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w3flib import icicle, rock

THEME = {
    'name': 'glacier', 'core': 'cube',
    'colors': {'Body': (0.42, 0.74, 0.95), 'Body2': (0.96, 0.98, 1.00), 'Body3': (0.16, 0.44, 0.78),
               'Body4': (0.70, 0.93, 1.00), 'Dark': (0.10, 0.16, 0.26), 'Ring1': (0.96, 0.98, 1.00), 'Ring2': (0.42, 0.74, 0.95)},
}
ICE, SNOW, DEEP, FROST = 'Body', 'Body2', 'Body3', 'Body4'


def snowcap(g, x0, x1, y, z0, z1, drips=(), h=0.14, lump=True):
    """thick snow slab on a top surface, lumpy, with little drips over the front edge"""
    g.b(SNOW, x0 - 0.04, x1 + 0.04, y, y + h, z0 - 0.04, z1 + 0.04)
    if lump:
        g.b(SNOW, x0 + (x1 - x0) * 0.15, x1 - (x1 - x0) * 0.25, y + h, y + h + 0.08, z0 + 0.08, z1 - 0.10)
    for (x, L) in drips:
        g.b(SNOW, x - 0.07, x + 0.07, y - L, y, z1, z1 + 0.06)


def icicles(g, x0, x1, y, z, n, L=0.34, w=0.11, seed=0):
    import random
    rnd = random.Random(seed)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        icicle(g, FROST if i % 2 else ICE, x, y, z, L * rnd.uniform(0.6, 1.15), w)


def snowflake(g, c, r, kind=SNOW, t=0.05, z=None):
    x, y, zz = c
    for k in range(3):
        a = k * math.pi / 3
        g.ob(kind, (x, y, zz), (r, 0.045, t), rot=(0, 0, a))
        for sgn in (-1, 1):
            for f in (0.55,):
                px, py = x + sgn * r * f * math.cos(a), y + sgn * r * f * math.sin(a)
                g.ob(kind, (px, py, zz), (r * 0.26, 0.035, t), rot=(0, 0, a + math.pi / 3))
                g.ob(kind, (px, py, zz), (r * 0.26, 0.035, t), rot=(0, 0, a - math.pi / 3))


def crevasse(g, face, pl, pts, w=0.06, t=0.03):
    for (u0, v0), (u1, v1) in zip(pts[:-1], pts[1:]):
        g.st(DEEP, fp(face, pl, u0, v0, t * 0.5), fp(face, pl, u1, v1, t * 0.5), w, t, up=fp(face, 0, 0, 0, 1))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.ob(ICE, (LX, 1.48, 0.0), (0.62, 0.38, 0.62), rot=(0.0, 0.12, 0.0))
        g.b(FROST, LX - 0.50, LX + 0.50, 1.20, 1.80, 0.60, 0.70)
        crevasse(g, 'F', 0.70, [(LX - 0.30, 1.78), (LX - 0.06, 1.52), (LX + 0.14, 1.60), (LX + 0.32, 1.24)])
        snowcap(g, LX - 0.62, LX + 0.62, 1.86, -0.62, 0.62, h=0.08, lump=False)
        g.neon(R.at(1), 'S', LX + 0.68, -0.30, 0.30, 1.40, 1.44, t=0.03)

    def foot(g, R):                                                                # snow-boot iceberg
        g.b(DEEP, LX - 0.70, LX + 0.70, 0.0, 0.16, -0.96, 1.18)
        g.b(ICE, LX - 0.64, LX + 0.64, 0.16, 0.62, -0.86, 1.08)
        g.b(FROST, LX - 0.50, LX + 0.50, 0.16, 0.44, 1.08, 1.22)
        snowcap(g, LX - 0.64, LX + 0.64, 0.62, -0.86, 1.08, drips=((LX - 0.30, 0.18), (LX + 0.24, 0.26)), h=0.16)
        g.ob(ICE, (LX + 0.40, 0.30, 1.10), (0.16, 0.14, 0.12), rot=(0.3, 0.4, 0.2))
        g.neon(R.at(1), 'S', LX + 0.64, -0.70, 0.80, 0.30, 0.34, t=0.03)

    def knee(g, R):
        g.b(ICE, LX - 0.40, LX + 0.40, 1.80, 2.22, 0.46, 0.74)
        snowcap(g, LX - 0.40, LX + 0.40, 2.22, 0.46, 0.74, h=0.08, lump=False)
        icicles(g, LX - 0.36, LX + 0.36, 1.80, 0.66, 3, L=0.30, seed=1)

    def thigh(g, R):
        snowcap(g, LX - 0.58, LX + 0.58, 2.74, -0.52, 0.60, h=0.06, lump=False)
        crevasse(g, 'S', LX + 0.58, [(-0.40, 2.70), (-0.10, 2.40), (0.20, 2.50), (0.42, 2.20)])
    leg(g, R, thigh=ICE, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=ICE, chest=FROST, belly=ICE)
    # snow drift over the collar / shoulders, dripping down the front
    snowcap(g, -1.48, 1.48, 5.76, -0.92, 0.74, drips=((-1.20, 0.30), (-0.86, 0.16), (0.96, 0.24), (1.30, 0.40)), h=0.12)
    icicles(g, -1.40, 1.40, 3.94, 0.62, 8, L=0.36, seed=4)                           # under the chest frame
    for sx in (-1, 1):
        crevasse(g, 'F', 0.98, [(sx * 0.86, 5.56), (sx * 1.04, 5.24), (sx * 0.94, 5.04), (sx * 1.20, 4.80)])
        g.ob(ICE, (sx * 1.40, 4.24, 0.36), (0.18, 0.22, 0.16), rot=(0.4, 0.3, 0.5))
    g.neon(R.at(1), 'F', 0.80, -0.20, 0.20, 2.90, 2.93, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # ice block skull with a deep-blue visor
    g.b(ICE, -0.72, 0.72, 6.12, 7.00, -0.62, 0.58)
    g.b(DEEP, -0.62, 0.62, 6.42, 6.80, 0.58, 0.64)
    for sx in (-1, 1):
        g.b('Eyes', sx * 0.32 - 0.16, sx * 0.32 + 0.16, 6.52, 6.66, 0.64, 0.68)
    g.b(FROST, -0.74, 0.74, 6.80, 6.88, -0.64, 0.66)                                 # brow ridge
    icicles(g, -0.62, 0.62, 6.42, 0.62, 5, L=0.20, w=0.08, seed=8)
    # mountain range crown: three jagged snow-capped peaks (THE silhouette of the head)
    for (x, h, w) in ((0.0, 1.14, 0.46), (-0.48, 0.80, 0.30), (0.50, 0.90, 0.32)):
        y0 = 7.00
        g.hull(ICE, [(x - w, y0, -0.50), (x + w, y0, -0.50), (x - w, y0, 0.46), (x + w, y0, 0.46),
                     (x, y0 + h, -0.04), (x + 0.04, y0 + h, 0.0)])
        g.hull(SNOW, [(x - w * 0.42, y0 + h * 0.58, -0.22), (x + w * 0.42, y0 + h * 0.58, -0.22),
                      (x - w * 0.42, y0 + h * 0.58, 0.24), (x + w * 0.42, y0 + h * 0.58, 0.24),
                      (x, y0 + h + 0.03, -0.02), (x + 0.04, y0 + h + 0.03, 0.02)])
    g.neon(R.at(1), 'F', 0.66, -0.50, 0.50, 6.36, 6.39, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        g.b(ICE, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        g.b(FROST, 1.54, 2.64, 2.94, 3.86, 0.62, 0.70)
        crevasse(g, 'F', 0.70, [(1.70, 3.80), (1.96, 3.50), (2.20, 3.56), (2.46, 3.04)])
        # frost spikes on the outer side
        for i, (y, L) in enumerate(((3.70, 0.46), (3.36, 0.62), (3.02, 0.42))):
            g.spike(FROST if i % 2 else ICE, (2.74, y, 0.0), (2.74 + L, y + 0.10, 0.06), 0.30, 0.26, up=(0, 1, 0))
        snowcap(g, 1.44, 2.74, 3.96, -0.62, 0.62, h=0.08, lump=False)
        g.neon(R.at(1), 'F', 0.70, 1.70, 2.48, 3.20, 3.23, t=0.03)

    def upper(g, R):
        snowcap(g, 1.60, 2.36, 5.86, -0.42, 0.42, h=0.08, lump=False)

    def fist(g, R):
        block_fist(g, R, shell=ICE, knuckle=SNOW, palm=DEEP)
    arm(g, R, upper=ICE, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ICE, layers=1, skip=('front', 'crest'))
    # flat iceberg slab, big snow pile on top, long icicle fringe
    g.ob(ICE, (2.06, 6.30, 0.0), (0.92, 0.22, 0.84), rot=(0.0, 0.0, -0.10))
    g.b(SNOW, 1.16, 2.96, 6.44, 6.62, -0.86, 0.86)
    rock(g, SNOW, (1.96, 6.74, 0.06), (0.80, 0.34, 0.74), seed=12, n=16, jit=0.10)
    rock(g, SNOW, (2.30, 7.02, -0.16), (0.40, 0.28, 0.38), seed=13)
    icicles(g, 1.20, 2.96, 6.10, 0.82, 6, L=0.48, seed=14)
    icicles(g, -0.70, 0.70, 6.10, 0.0, 0, L=0.4)
    for z in (-0.50, 0.0, 0.50):                                                    # side fringe
        icicle(g, FROST, 2.96, 6.10, z, 0.40, 0.11)
    g.vent('F', 0.86, 1.40, 2.66, 5.78, 6.06, 2, back=G if R.at(1) else D)


def reactor(p, g, R):
    base.reactor(g, R, shell=ICE)
    # frozen block with a big snowflake, snowy top, icicles under it
    g.b(ICE, -0.86, 0.86, 3.70, 5.60, -1.86, -1.36)
    g.b(FROST, -0.74, 0.74, 3.82, 5.48, -1.92, -1.86)
    snowflake(g, (0.0, 4.66, -1.95), 0.62, kind=G if R.at(1) else SNOW, t=0.03)
    snowcap(g, -0.90, 0.90, 5.60, -1.90, -0.98, h=0.16)
    rock(g, SNOW, (0.30, 5.86, -1.44), (0.42, 0.16, 0.30), seed=20)
    icicles(g, -0.80, 0.80, 3.70, -1.80, 5, L=0.40, seed=21)


def wings(p, g, R):
    base.wing_root(g, R)
    # two jagged ice-floe sheets (flat polygons, not crystals) + snow on the top edge
    def floe(poly, z, k=ICE, t=0.10):
        g.hull(k, [(u, v, z + s) for (u, v) in poly for s in (-t / 2, t / 2)])
    floe([(1.10, 5.30), (1.10, 6.30), (2.10, 7.40), (2.90, 7.50), (3.50, 6.80), (3.20, 6.10)], -1.72)
    floe([(1.10, 5.10), (2.70, 5.80), (3.40, 5.20), (2.80, 4.40), (1.80, 4.60)], -1.84, k=FROST)
    g.b(SNOW, 1.90, 2.90, 7.36, 7.56, -1.82, -1.62)
    g.b(SNOW, 2.90, 3.30, 7.00, 7.36, -1.82, -1.62)
    for (a, b_) in (((1.30, 5.50), (2.90, 7.10)), ((1.40, 5.10), (3.00, 5.10))):
        g.st(DEEP, (a[0], a[1], -1.66), (b_[0], b_[1], -1.66), 0.06, 0.02)
    for x, L in ((1.90, 0.30), (2.40, 0.46), (2.90, 0.34)):
        icicle(g, ICE, x, 4.60, -1.84, L, 0.10)
    if R.at(1):
        g.st(G, (1.30, 5.80, -1.66), (3.20, 6.40, -1.66), 0.05, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):
        snowflake(g, (0.0, 0.02, 0.0), 0.50, kind=G, t=0.08)
        g.b(FROST, -0.20, 0.20, -0.18, 0.22, -0.20, 0.20)
    corebase.cube(g, R, body=ICE, heart=heart, skip=('crown',))
    top = 0.94
    g.b(SNOW, -0.96, 0.96, top, top + 0.16, -0.96, 0.96)
    rock(g, SNOW, (0.10, top + 0.22, 0.0), (0.60, 0.16, 0.56), seed=30)
    icicles(g, -0.80, 0.80, -0.90, 0.96, 5, L=0.26, w=0.09, seed=31)
    g.ring('Ring1', 1.30, 0.07, 0.08, n=12)
    for k in range(6):
        a = k * math.pi / 3
        g.ob('Ring1', (1.30 * math.cos(a), 1.30 * math.sin(a), 0), (0.12, 0.04, 0.04), rot=(0, 0, a))
        g.ob('Ring1', (1.30 * math.cos(a), 1.30 * math.sin(a), 0), (0.04, 0.12, 0.04), rot=(0, 0, a))
