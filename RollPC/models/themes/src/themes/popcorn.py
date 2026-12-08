# POPCORN — Meltdown components (rank 23, tier 3), Meltdown core (Fusion reactor with a glowing kernel heart)
# Read: cinema popcorn — red/white striped buckets and boxes, fluffy cream kernels, golden butter drips.
# Head = striped bucket overflowing with popcorn (topper "popcorn"); pads = popcorn boxes bursting with kernels and a
# glowing POP star; legs = striped bucket boots; forearms = striped cups spilling kernels; back = popcorn machine
# (red roof, glass cabinet, kettle, kernel pile); wings = striped fan fins with flying kernels. Tier 3: big silhouette,
# lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ball, star, ringc
from w4klib import wedge_bucket, kernel

THEME = {
    'name': 'popcorn', 'core': 'reactor',
    'colors': {'Body': (0.90, 0.10, 0.13), 'Body2': (0.98, 0.97, 0.93), 'Body3': (1.00, 0.93, 0.66),
               'Body4': (1.00, 0.72, 0.14), 'Dark': (0.16, 0.08, 0.08), 'Ring1': (1.00, 0.72, 0.14)},
}
RED, WHT, POP, BUT = 'Body', 'Body2', 'Body3', 'Body4'


def drip(g, x, ytop, z, L, w=0.07, axis_n='z'):
    g.b(BUT, x - w, x + w, ytop - L, ytop, z, z + 0.06)
    g.b(BUT, x - w * 1.4, x + w * 1.4, ytop - L - 0.07, ytop - L + 0.05, z, z + 0.08)


def heap(g, cx, cy, cz, rx, rz, n, s=1.0, seed=0, glow_every=0):
    """dome heap of kernels over an ellipse"""
    import random
    rnd = random.Random(seed)
    for i in range(n):
        a = 2.399 * i; f = math.sqrt((i + 0.5) / n)
        x = cx + math.cos(a) * rx * f; z = cz + math.sin(a) * rz * f
        y = cy + (1 - f * f) * 0.46 * s + rnd.uniform(-0.03, 0.03)
        kernel(g, (x, y, z), s, seed=seed * 31 + i, glow=bool(glow_every) and i % glow_every == 0)


def pop_star(g, c, r, axis='z', glow=True):
    star(g, BUT, c, r * 0.45, r, 8, 0.05, axis=axis, jitter=(1.0, 0.7))
    off = {'z': (0, 0, 0.04), 'x': (0.04, 0, 0), 'y': (0, 0.04, 0)}[axis]
    star(g, G if glow else WHT, (c[0] + off[0], c[1] + off[1], c[2] + off[2]), r * 0.30, r * 0.62, 8, 0.04, axis=axis, jitter=(1.0, 0.7))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # striped bucket boot shaft
        wedge_bucket(g, RED, WHT, LX, 0.0, 0.58, 0.68, 1.10, 1.86, n=12)
        ringc(g, WHT, (LX, 1.86, 0.0), 0.62, 0.74, 0.08, axis='y', n=12)
        drip(g, LX + 0.18, 1.86, 0.64, 0.30)
        drip(g, LX - 0.26, 1.86, 0.62, 0.18)
        g.neon(R.at(2), 'S', LX + 0.70, -0.30, 0.30, 1.47, 1.50, t=0.03)

    def foot(g, R):                                                               # red boot, white toe cap, butter sole
        g.b(BUT, LX - 0.64, LX + 0.64, 0.0, 0.14, -0.84, 1.16)
        g.b(RED, LX - 0.58, LX + 0.58, 0.14, 0.78, -0.76, 0.50)
        g.hull(WHT, [(LX - 0.56, 0.14, 0.50), (LX + 0.56, 0.14, 0.50), (LX - 0.52, 0.62, 0.50), (LX + 0.52, 0.62, 0.50),
                     (LX - 0.46, 0.14, 1.12), (LX + 0.46, 0.14, 1.12), (LX - 0.36, 0.40, 1.08), (LX + 0.36, 0.40, 1.08)])
        for x in (-0.30, 0.0, 0.30):
            g.b(RED, LX + x - 0.07, LX + x + 0.07, 0.30, 0.66, 0.50, 0.56)
        kernel(g, (LX + 0.20, 0.52, 0.86), 0.9, seed=3)
        g.neon(R.at(1), 'S', LX + 0.58, -0.60, 0.40, 0.40, 0.44, t=0.03)

    def knee(g, R):                                                               # kernel cluster knee pad
        for i, (dx, dy) in enumerate(((-0.20, 0.0), (0.18, 0.04), (0.0, 0.16))):
            kernel(g, (LX + dx, 1.98 + dy, 0.58), 1.0, seed=10 + i, glow=R.at(3) and i == 2)

    def thigh(g, R):
        g.b(WHT, LX - 0.60, LX + 0.60, 2.30, 2.42, -0.54, 0.56)
    leg(g, R, thigh=RED, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=WHT, skip=('abs',))
    for sx in (-1, 1):                                                             # vertical stripes on the chest
        for x in (0.86, 1.18):
            g.b(WHT, *sorted((sx * x, sx * (x + 0.14))), 4.10, 5.66, 0.70, 0.78)
    for x in (-0.66, -0.22, 0.22, 0.66):                                           # red stripes on the white belly
        g.b(RED, x - 0.10, x + 0.10, 3.10, 3.96, 0.48, 0.54)
    pop_star(g, (0.0, 3.54, 0.56), 0.40, glow=R.at(3))
    for (x, i) in ((-0.78, 0), (-0.44, 1), (0.50, 2), (0.84, 3)):                   # kernels spilling at the collar
        kernel(g, (x, 5.86, 0.62), 1.0, seed=40 + i, glow=R.at(3) and i == 1)
    drip(g, -0.96, 5.70, 0.78, 0.34); drip(g, 1.02, 5.70, 0.78, 0.24)
    g.neon(R.at(3), 'F', 0.54, -0.80, 0.80, 3.98, 4.01, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # striped bucket head, white rim, eyes on a white label, heap of popcorn on top
    wedge_bucket(g, RED, WHT, 0.0, 0.0, 0.62, 0.80, 6.10, 7.24, n=12, rot=math.pi / 12)
    ringc(g, WHT, (0.0, 7.24, 0.0), 0.72, 0.86, 0.10, axis='y', n=12)
    g.b(WHT, -0.44, 0.44, 6.40, 6.94, 0.56, 0.72)
    g.b(D, -0.40, 0.40, 6.50, 6.84, 0.72, 0.74, flat=True)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.08, sx * 0.34)), 6.60, 6.76, 0.74, 0.77)
    heap(g, 0.0, 7.30, 0.0, 0.70, 0.66, 13, s=1.15, seed=1, glow_every=5 if R.at(3) else 0)
    drip(g, 0.50, 7.20, 0.74, 0.40); drip(g, -0.30, 7.20, 0.78, 0.26)


def arms(p, g, R):
    def fore(g, R):                                                               # striped cup spilling kernels
        wedge_bucket(g, RED, WHT, 2.09, 0.0, 0.58, 0.68, 2.84, 3.96, n=12)
        ringc(g, WHT, (2.09, 3.96, 0.0), 0.62, 0.74, 0.08, axis='y', n=12)
        for i, (x, y, z) in enumerate(((2.86, 3.70, 0.20), (2.94, 3.40, -0.18), (2.80, 3.10, 0.44))):
            kernel(g, (x, y, z), 1.0, seed=60 + i, glow=R.at(3) and i == 0)
        pop_star(g, (2.09, 3.40, 0.70), 0.30, glow=R.at(3))
        drip(g, 1.86, 3.96, 0.66, 0.36)

    def upper(g, R):
        g.b(WHT, 1.58, 2.38, 4.60, 4.74, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=WHT, knuckle=RED, palm=D)
    arm(g, R, upper=RED, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=2, skip=('front', 'crest'))
    # popcorn box (striped, flaps open) bursting with kernels + glowing POP star behind
    g.b(RED, 1.50, 2.62, 6.70, 7.10, -0.46, 0.46)
    for x in (1.66, 1.98, 2.30):
        g.b(WHT, x, x + 0.16, 6.70, 7.10, -0.48, 0.48)
    for sz in (-1, 1):                                                             # flaps
        g.hull(RED, [(1.50, 7.10, sz * 0.46), (2.62, 7.10, sz * 0.46), (1.50, 7.30, sz * 0.66), (2.62, 7.30, sz * 0.66),
                     (1.50, 7.12, sz * 0.48), (2.62, 7.12, sz * 0.48)])
    pop_star(g, (2.06, 7.10, -0.50), 0.44, glow=R.at(3))
    for i, (x, y, z) in enumerate(((1.70, 7.18, 0.10), (2.06, 7.22, -0.14), (2.40, 7.18, 0.12), (1.88, 7.26, 0.30), (2.26, 7.28, -0.30),
                                    (2.80, 7.00, 0.40))):
        kernel(g, (x, y, z), 1.1, seed=80 + i, glow=R.at(3) and i == 1)
    drip(g, 1.70, 6.70, 0.46, 0.30); drip(g, 2.40, 6.70, 0.46, 0.44)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # popcorn machine: red peaked roof, dark frame, white base panel, kettle, kernel pile, glow heat lamp
    cz = -1.56
    g.b(RED, -0.86, 0.86, 3.58, 4.20, cz - 0.36, cz + 0.20)                           # base cabinet
    for x in (-0.60, -0.20, 0.20, 0.60):
        g.b(WHT, x - 0.10, x + 0.10, 3.62, 4.16, cz - 0.38, cz - 0.36)
    for sx in (-1, 1):                                                             # frame posts
        for sz in (-1, 1):
            g.b(D, sx * 0.80 - 0.06, sx * 0.80 + 0.06, 4.20, 5.90, cz + sz * 0.30 - 0.06, cz + sz * 0.30 + 0.06)
    g.b(D, -0.86, 0.86, 4.20, 4.28, cz - 0.36, cz + 0.36)
    heap(g, 0.0, 4.26, cz, 0.62, 0.22, 9, s=1.0, seed=7, glow_every=4 if R.at(3) else 0)
    octcone(g, D, 0.20, cz, 0.24, 0.32, 5.10, 5.40)                                   # kettle
    g.st(D, (0.20, 5.40, cz), (0.20, 5.90, cz), 0.06, 0.06)
    kernel(g, (0.48, 5.34, cz - 0.10), 0.9, seed=99)
    g.hull(RED, [(-0.96, 5.90, cz - 0.42), (0.96, 5.90, cz - 0.42), (-0.96, 5.90, cz + 0.36), (0.96, 5.90, cz + 0.36),
                 (-0.30, 6.60, cz - 0.10), (0.30, 6.60, cz - 0.10), (-0.30, 6.60, cz + 0.06), (0.30, 6.60, cz + 0.06)])
    for x in (-0.60, 0.0, 0.60):
        g.b(WHT, x - 0.10, x + 0.10, 5.92, 6.10, cz - 0.46, cz - 0.40)
    g.b(BUT, -0.28, 0.28, 6.60, 6.72, cz - 0.08, cz + 0.04)
    if R.at(3):
        g.b(G, -0.70, 0.70, 5.80, 5.86, cz - 0.30, cz - 0.24)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(RED, 0.90, 1.34, 5.20, 6.30, -1.86, -1.56)
    z = -1.68
    # fan of 3 striped fins with kernels flying off the tips + glowing pop bursts
    for j, (a, b, w) in enumerate((((1.20, 6.10), (2.95, 7.42), 1.00), ((1.20, 5.70), (3.08, 5.90), 0.90), ((1.20, 5.30), (2.80, 4.30), 0.80))):
        a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = b3 - a3; L = d.length; d.normalize()
        n = 5
        for i in range(n):
            p0 = a3 + d * L * i / n; p1 = a3 + d * L * (i + 1) / n
            w0 = w * (0.55 + 0.45 * math.sin(math.pi * (0.25 + 0.75 * i / n))); w1 = w * (0.55 + 0.45 * math.sin(math.pi * (0.25 + 0.75 * (i + 1) / n)))
            g.taper(RED if i % 2 == 0 else WHT, tuple(p0), tuple(p1), w0, 0.12, w1, 0.12)
        g.taper(BUT, tuple(a3 + d * L * 0.1 + Vector((0, 0, 0.07))), tuple(b3 - d * 0.30 + Vector((0, 0, 0.07))), 0.06, 0.03, 0.04, 0.03)
        kernel(g, tuple(b3 + d * 0.10), 1.0, seed=120 + j, glow=R.at(3) and j == 1)
        kernel(g, tuple(a3 + d * L * 0.6 + Vector((-d.y, d.x, 0)) * 0.42), 0.9, seed=130 + j)
    if R.at(3):
        pop_star(g, (2.30, 6.80, z - 0.10), 0.40, glow=True)
        pop_star(g, (2.50, 4.90, z - 0.10), 0.30, glow=True)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # glowing popcorn cluster
        ball(g, 'Glow', (0.0, -0.08, 0.0), 0.26, n=8)
        for i, (x, y, z) in enumerate(((-0.24, 0.10, 0.12), (0.24, 0.08, 0.10), (0.0, 0.30, 0.0), (-0.16, -0.24, 0.20), (0.20, -0.22, 0.18))):
            kernel(g, (x, y, z), 1.25, seed=150 + i)
    corebase.reactor(g, R, body=RED, heart=heart)
    corebase.reactor_ring(g, R, kind='Ring1', R0=1.00)
