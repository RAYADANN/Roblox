# BUZZ — Segfault components (rank 19, tier 3), Segfault core (Fusion reactor with a honeycomb heart, orbiting bees)
# Read: bumble bee — yellow/black stripes everywhere, huge compound eyes + curly antennae, fuzzy wax collars,
# stinger blades on the forearms, honeycomb shoulder clusters dripping honey, beehive (skep) backpack,
# big translucent-blue veined bee wings. Tier 3: big wing silhouette, layered, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc

THEME = {
    'name': 'buzz', 'core': 'reactor',
    'colors': {'Body': (1.00, 0.80, 0.12), 'Body2': (0.98, 0.55, 0.06), 'Body3': (0.76, 0.92, 1.00),
               'Body4': (0.97, 0.86, 0.58), 'Dark': (0.07, 0.06, 0.05), 'Ring1': (1.00, 0.80, 0.12)},
}
Y, HON, WNG, WAX = 'Body', 'Body2', 'Body3', 'Body4'


def hexcell(g, x, y0, y1, z, r, kind=HON, rim=WAX, glow=False):
    """honeycomb cell standing on y0 (hex prism, axis Y) with a wax rim and a honey/glow cap"""
    pts = [(x + r * math.cos(a), yy, z + r * math.sin(a)) for a in [k * math.pi / 3 for k in range(6)] for yy in (y0, y1)]
    g.hull(rim, pts)
    rr = r * 0.74
    pts = [(x + rr * math.cos(a), yy, z + rr * math.sin(a)) for a in [k * math.pi / 3 for k in range(6)] for yy in (y1, y1 + 0.04)]
    g.hull(G if glow else kind, pts)


def drip(g, x, ytop, zf, L, w=0.08, kind=HON):
    g.b(kind, x - w, x + w, ytop - L, ytop, zf, zf + 0.06)
    g.b(kind, x - w * 1.4, x + w * 1.4, ytop - L - 0.08, ytop - L + 0.06, zf, zf + 0.09)


def fuzz(g, x0, x1, y, z0, z1, n=6, s=0.09):
    """row of fluffy wax tufts around a rectangle at height y"""
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n; dy = 0.04 if i % 2 else 0.0
        g.b(WAX, x - s, x + s, y - s + dy, y + s + dy, z1 - s * 0.6, z1 + s)
        g.b(WAX, x - s, x + s, y - s - dy, y + s - dy, z0 - s, z0 + s * 0.6)


def bee(g, c, s=1.0):
    x, y, z = c
    g.b(Y, x - 0.12 * s, x + 0.12 * s, y - 0.09 * s, y + 0.09 * s, z - 0.09 * s, z + 0.09 * s)
    g.b(D, x - 0.03 * s, x + 0.03 * s, y - 0.10 * s, y + 0.10 * s, z - 0.10 * s, z + 0.10 * s)
    g.b(D, x + 0.10 * s, x + 0.17 * s, y - 0.06 * s, y + 0.06 * s, z - 0.06 * s, z + 0.06 * s)
    g.b(WNG, x - 0.08 * s, x + 0.04 * s, y + 0.09 * s, y + 0.12 * s, z - 0.20 * s, z + 0.20 * s, flat=True)


def wingplate(g, a, b, w, z, t=0.06, kind=WNG, veins=True, glow=False):
    """elongated ellipse wing in the XY plane (thin along Z) from root a to tip b"""
    a, b = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = b - a; L = d.length; d.normalize(); n = Vector((-d.y, d.x, 0))
    poly = []
    for k in range(12):
        th = 2 * math.pi * k / 12
        u = (1 + math.cos(th)) / 2 * L; v = math.sin(th) * w * (0.6 + 0.4 * (u / L))
        poly.append(a + d * u + n * v)
    g.hull(kind, [(p.x, p.y, z + s) for p in poly for s in (-t / 2, t / 2)])
    if veins:
        vk = G if glow else D
        g.st(vk, tuple(a + Vector((0, 0, t / 2 + 0.005))), tuple(a + d * L * 0.92 + Vector((0, 0, t / 2 + 0.005))), 0.05, 0.02)
        for f, sgn in ((0.35, 1), (0.55, -1), (0.72, 1)):
            p0 = a + d * L * f; p1 = p0 + d * L * 0.18 + n * w * 0.75 * sgn
            g.st(vk, (p0.x, p0.y, z + t / 2 + 0.005), (p1.x, p1.y, z + t / 2 + 0.005), 0.04, 0.02)
        g.hull(D, [(p.x, p.y, z + s) for p in poly[5:8] for s in (-t / 2 - 0.01, t / 2 + 0.01)])   # dark tip edge


def stripes_col(g, cx, cz, r, y0, y1, n, first=Y):
    h = (y1 - y0) / n
    for i in range(n):
        k = first if i % 2 == 0 else D
        octcol(g, k, cx, cz, r + (0.0 if k == first else 0.02), y0 + i * h, y0 + (i + 1) * h)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        stripes_col(g, LX, 0.0, 0.62, 1.10, 1.86, 4)
        g.neon(R.at(1), 'F', 0.64, LX - 0.30, LX + 0.30, 1.47, 1.50, t=0.03)
        g.neon(R.at(2), 'S', LX + 0.64, -0.30, 0.30, 1.47, 1.50, t=0.03)
        drip(g, LX + 0.30, 1.86, 0.60, 0.30)

    def foot(g, R):                                                                # black pointy bee boot
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.92, 1.10)
        g.b(D, LX - 0.58, LX + 0.58, 0.16, 0.74, -0.84, 0.96)
        g.b(Y, LX - 0.60, LX + 0.60, 0.40, 0.52, -0.86, 0.98)
        g.spike(D, (LX, 0.30, 0.96), (LX, 0.56, 1.72), 0.62, 0.40, up=(1, 0, 0))    # curled toe
        g.b(A, LX - 0.10, LX + 0.10, 0.52, 0.66, 1.56, 1.76)
        g.b(HON, LX - 0.70, LX + 0.70, 0.0, 0.05, -1.00, 1.20, flat=True)
        g.neon(R.at(1), 'S', LX + 0.60, -0.70, 0.80, 0.44, 0.48, t=0.03)

    def thigh(g, R):
        for y in (2.28, 2.52):
            g.b(D, LX - 0.62, LX + 0.62, y, y + 0.12, -0.56, 0.62)

    def knee(g, R):
        for (dx, dy) in ((-0.24, 0.0), (0.0, 0.08), (0.24, 0.0)):
            g.b(WAX, LX + dx - 0.16, LX + dx + 0.16, 1.86 + dy, 2.16 + dy, 0.40, 0.66)
        g.b(G if R.at(2) else A, LX - 0.10, LX + 0.10, 1.96, 2.10, 0.66, 0.70)
    leg(g, R, thigh=Y, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=Y, chest=Y, belly=Y, skip=('abs',))
    for (y0, y1) in ((3.40, 3.56), (3.74, 3.90)):                                   # belly stripes
        g.b(D, -0.84, 0.84, y0, y1, -0.57, 0.47)
    for y in (4.30, 4.94):                                                         # chest stripes (around the core bay)
        g.b(D, 0.72, 1.50, y, y + 0.18, -0.90, 0.72, sym=True)
    g.b(D, -1.14, 1.14, 5.40, 5.56, -1.02, 0.30)
    fuzz(g, -0.96, 0.96, 5.98, -0.62, 0.40, n=7, s=0.10)                           # fluffy wax collar
    for (x, L) in ((0.84, 0.36), (1.20, 0.22), (-1.00, 0.30)):                     # honey dripping off the pecs
        drip(g, x, 5.64, 0.98, L)
    g.b(HON, 0.70, 1.42, 5.58, 5.66, 0.70, 1.00, sym=True)
    g.neon(R.at(3), 'F', 0.47, -0.70, 0.70, 3.64, 3.67, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(Y, -0.74, 0.74, 6.14, 7.24, -0.62, 0.56)
    g.b(Y, -0.60, 0.60, 7.24, 7.40, -0.50, 0.44)
    g.b(Y, -0.62, 0.62, 6.06, 6.14, -0.50, 0.46)
    g.b(D, -0.78, 0.78, 6.96, 7.12, -0.66, 0.10)                                  # stripe over the crown
    for sx in (-1, 1):                                                             # huge compound eyes
        x0, x1 = sorted((sx * 0.12, sx * 0.80))
        g.b(D, x0, x1, 6.44, 7.16, 0.20, 0.70)
        for (u, v) in ((0.30, 6.66), (0.50, 6.66), (0.40, 6.84), (0.60, 6.84), (0.30, 6.98), (0.50, 6.98)):
            if R.at(1) or (u, v) == (0.40, 6.84):
                g.b('Eyes', sx * u - 0.06, sx * u + 0.06, v - 0.05, v + 0.05, 0.70, 0.74, flat=True)
    g.b(D, -0.16, 0.16, 6.26, 6.32, 0.56, 0.60)                                   # smile
    g.b(D, -0.22, -0.16, 6.32, 6.38, 0.56, 0.60); g.b(D, 0.16, 0.22, 6.32, 6.38, 0.56, 0.60)
    for sx in (-1, 1):                                                             # curly antennae
        x = sx * 0.30
        g.chain(D, [(x, 7.38, 0.10), (x + sx * 0.10, 7.70, 0.24), (x + sx * 0.28, 7.92, 0.30)], 0.05, 0.045)
        g.vsphere(G if R.at(2) else D, (x + sx * 0.34, 8.02, 0.30), (0.12, 0.12, 0.12), n=2)
    fuzz(g, -0.62, 0.62, 6.16, -0.56, 0.50, n=5, s=0.08)


def arms(p, g, R):
    def fore(g, R):
        stripes_col(g, 2.09, 0.0, 0.64, 2.84, 3.96, 5)
        # stinger blade on the outer side, pointing forward
        g.b(D, 2.70, 2.96, 3.20, 3.70, -0.40, 0.10)
        g.b(A, 2.76, 3.00, 3.26, 3.64, 0.10, 0.20)
        g.spike(D, (2.88, 3.45, 0.18), (2.88, 3.20, 1.70), 0.36, 0.22, up=(1, 0, 0))
        if R.at(2):
            g.st(G, (2.99, 3.45, 0.24), (2.99, 3.26, 1.40), 0.05, 0.02)
        g.neon(R.at(1), 'F', 0.66, 1.70, 2.48, 3.39, 3.42, t=0.03)

    def upper(g, R):
        g.b(D, 1.58, 2.38, 4.80, 4.94, -0.44, 0.44)
        fuzz(g, 1.62, 2.34, 5.08, -0.44, 0.42, n=4, s=0.08)

    def fist(g, R):
        block_fist(g, R, shell=D, knuckle=Y, palm=D)
    arm(g, R, upper=Y, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=Y, layers=2, skip=('front', 'crest'))
    g.b(D, 1.20, 2.86, 6.06, 6.22, -0.78, 0.78)
    # honeycomb cluster on top of the pad
    for (x, z, h, r, gl) in ((2.04, 0.0, 0.52, 0.30, True), (1.60, 0.34, 0.36, 0.24, False), (2.48, 0.32, 0.30, 0.24, False),
                             (1.62, -0.36, 0.28, 0.24, False), (2.46, -0.34, 0.42, 0.24, True)):
        hexcell(g, x, 6.82, 6.82 + h, z, r, glow=gl and R.at(2))
    for (x, L) in ((1.52, 0.40), (1.90, 0.24), (2.40, 0.50)):
        drip(g, x, 6.70, 0.62, L)
    g.vent('F', 0.62, 1.50, 2.60, 6.42, 6.66, 2, back=G)


def reactor(p, g, R):
    base.reactor(g, R, shell=Y)
    # beehive skep: stacked shrinking wax rings with dark grooves
    cz = -1.38
    for i, (r, y0) in enumerate(((0.78, 3.66), (0.84, 4.06), (0.80, 4.46), (0.70, 4.86), (0.56, 5.26), (0.38, 5.62))):
        octcol(g, WAX, 0.0, cz, r, y0, y0 + 0.38, rz=r * 0.62)
        octcol(g, D, 0.0, cz, r - 0.03, y0 + 0.36, y0 + 0.40, rz=r * 0.62 - 0.03)
    octcol(g, WAX, 0.0, cz, 0.18, 6.00, 6.16, rz=0.14)
    g.b(D, -0.22, 0.22, 3.90, 4.22, cz - 0.56, cz - 0.40)                           # entrance
    g.b(G if R.at(1) else HON, -0.14, 0.14, 3.94, 4.16, cz - 0.58, cz - 0.54)
    for (x, y, z, s) in ((0.70, 5.60, -1.80, 1.3), (-0.84, 4.90, -1.86, 1.1), (0.96, 4.20, -1.70, 1.0)):
        bee(g, (x, y, z), s)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(Y, 0.90, 1.30, 5.30, 6.30, -1.80, -1.56)
    g.b(D, 0.88, 1.32, 5.70, 5.86, -1.82, -1.54)
    wingplate(g, (1.10, 6.10), (3.35, 7.70), 0.74, -1.76, glow=R.at(3))           # fore wing
    wingplate(g, (1.10, 5.50), (3.10, 4.60), 0.50, -1.86, glow=R.at(3))           # hind wing
    if R.at(3):
        wingplate(g, (1.10, 5.90), (2.10, 7.80), 0.30, -1.96, kind=WAX, veins=False)


def core(p, g, R):
    import corebase
    def heart(g, R):
        for (x, z, h) in ((0.0, 0.0, 0.80), (0.36, 0.20, 0.60), (-0.36, 0.20, 0.66), (0.0, -0.40, 0.56)):
            hexcell(g, x, -0.60, -0.60 + h + 0.30, z, 0.22, glow=True)
        g.vsphere(HON, (0.0, -0.66, 0.0), (0.44, 0.16, 0.44), n=2)
    corebase.reactor(g, R, body=Y, heart=heart)
    g.ring('Ring1', 1.10, 0.06, 0.06, n=12)
    for k in range(3):
        a = k * 2 * math.pi / 3
        x, yy = 1.10 * math.cos(a), 1.10 * math.sin(a)
        g.ob('Ring1', (x, yy, 0.0), (0.14, 0.10, 0.10), rot=(0, 0, a))
