# CACTUS — Fatal Error components (rank 16, tier 2), Exploit core (Crystal = terracotta pot holding a saguaro heart)
# Read: ribbed green saguaro body with cream spines and pink blossoms, terracotta flower-pot boots / pauldrons /
# belt with a cream zig-zag desert pattern, saguaro arms rising off the shoulders, prickly-pear pad wings,
# potted cactus garden backpack. Tier 2: layered armour, strong saguaro silhouette, more neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, octax

THEME = {
    'name': 'cactus', 'core': 'crystal',
    'colors': {'Body': (0.33, 0.66, 0.28), 'Body2': (0.84, 0.43, 0.22), 'Body3': (1.00, 0.42, 0.68),
               'Body4': (0.98, 0.95, 0.78), 'Dark': (0.10, 0.19, 0.11), 'Ring1': (1.00, 0.42, 0.68)},
}
GR, POT, PK, SPN = 'Body', 'Body2', 'Body3', 'Body4'


def spine(g, p, d, L=0.22, w=0.065):
    p = Vector(p); d = Vector(d).normalized()
    g.spike(SPN, tuple(p), tuple(p + d * L), w, w, up=(0, 1, 0) if abs(d.y) < 0.9 else (1, 0, 0))


def spines_face(g, face, pl, pts, L=0.22):
    n = {'F': (0, 0, 1), 'K': (0, 0, -1), 'S': (1, 0, 0), 'N': (-1, 0, 0), 'T': (0, 1, 0)}[face]
    for (u, v) in pts:
        if face in ('F', 'K'): p = (u, v, pl)
        elif face in ('S', 'N'): p = (pl, v, u)
        else: p = (u, pl, v)
        spine(g, p, (n[0] + 0.25, n[1] + 0.35, n[2] + 0.2), L)


def flower(g, c, s=1.0, glow=False, up=True):
    x, y, z = c
    for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        g.b(PK, x + dx * 0.10 * s - 0.09 * s, x + dx * 0.10 * s + 0.09 * s, y, y + 0.10 * s,
            z + dz * 0.10 * s - 0.09 * s, z + dz * 0.10 * s + 0.09 * s)
    g.b(PK, x - 0.08 * s, x + 0.08 * s, y + 0.06 * s, y + 0.18 * s, z - 0.08 * s, z + 0.08 * s)
    g.b(G if glow else SPN, x - 0.05 * s, x + 0.05 * s, y + 0.18 * s, y + 0.22 * s, z - 0.05 * s, z + 0.05 * s)


def ribbed(g, cx, cz, r, y0, y1, face=True):
    """saguaro column: octagonal with dark rib grooves on the front + sides"""
    octcol(g, GR, cx, cz, r, y0, y1)
    for u in (-r * 0.36, r * 0.36):
        g.b(D, cx + u - 0.025, cx + u + 0.025, y0 + 0.04, y1 - 0.04, cz + r - 0.02, cz + r + 0.01, flat=True)
    if face:
        for u in (-r * 0.36, r * 0.36):
            g.b(D, cx + r - 0.02, cx + r + 0.01, y0 + 0.04, y1 - 0.04, cz + u - 0.025, cz + u + 0.025, flat=True)


def zigzag(g, face, pl, u0, u1, v, n, h=0.10, kind=SPN):
    w = (u1 - u0) / n
    for i in range(n):
        a = u0 + i * w
        q = [(a, v), (a + w * 0.5, v + h), (a + w, v)]
        g.hull(kind, [fp(face, pl, uu, vv, tt) for (uu, vv) in q for tt in (0, 0.03)] +
               [fp(face, pl, uu, vv + 0.05, tt) for (uu, vv) in q for tt in (0, 0.03)], flat=True)


def pad(g, c, rx, ry, rot, t=0.16, kind=GR, spines=True, z_out=1):
    """prickly-pear pad: ellipse in the XY plane (thin along Z)"""
    x, y, z = c
    pts = []
    for k in range(10):
        a = 2 * math.pi * k / 10
        u, v = rx * math.cos(a), ry * math.sin(a)
        p = rotZ((u, v, 0), rot)
        for s in (-t / 2, t / 2):
            pts.append((x + p[0], y + p[1], z + s))
    g.hull(kind, pts)
    if spines:
        for (u, v) in ((0.4, 0.3), (-0.35, 0.45), (0.0, -0.3), (-0.45, -0.25), (0.45, -0.40)):
            p = rotZ((u * rx, v * ry, 0), rot)
            q = (x + p[0], y + p[1], z + z_out * t / 2)
            spine(g, q, (0.2, 0.3, z_out), 0.18, 0.06)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # terracotta flower-pot shin
        octcone(g, POT, LX, 0.0, 0.52, 0.66, 1.10, 1.76)
        octcol(g, POT, LX, 0.0, 0.74, 1.74, 1.92)
        octcol(g, D, LX, 0.0, 0.70, 1.92, 1.96)
        zigzag(g, 'F', 0.62, LX - 0.46, LX + 0.46, 1.36, 4)
        zigzag(g, 'S', LX + 0.62, -0.40, 0.40, 1.36, 3)
        g.neon(R.at(1), 'F', 0.74, LX - 0.50, LX + 0.50, 1.81, 1.85, t=0.03)
        g.neon(R.at(2), 'S', LX + 0.74, -0.40, 0.40, 1.81, 1.85, t=0.03)

    def foot(g, R):                                                                # saucer boot
        g.b(D, LX - 0.72, LX + 0.72, 0.0, 0.14, -0.96, 1.20)
        g.b(POT, LX - 0.70, LX + 0.70, 0.14, 0.36, -0.94, 1.18)
        g.b(POT, LX - 0.58, LX + 0.58, 0.36, 0.78, -0.80, 0.96)
        g.b(D, LX - 0.72, LX + 0.72, 0.34, 0.38, -0.96, 1.20, flat=True)
        zigzag(g, 'F', 1.18, LX - 0.56, LX + 0.56, 0.20, 4, h=0.08)
        g.b(A, LX - 0.30, LX + 0.30, 0.44, 0.66, 0.96, 1.02)

    def thigh(g, R):
        spines_face(g, 'F', 0.60, [(LX - 0.30, 2.30), (LX + 0.28, 2.62)])
        spines_face(g, 'S', LX + 0.58, [(-0.20, 2.40), (0.24, 2.60)])
        if R.at(2):
            flower(g, (LX + 0.40, 2.74, 0.30), 0.9, glow=True)

    def knee(g, R):
        g.b(GR, LX - 0.40, LX + 0.40, 1.80, 2.22, 0.46, 0.66)
        g.b(D, LX - 0.02, LX + 0.02, 1.84, 2.18, 0.66, 0.68, flat=True)
        spine(g, (LX, 2.06, 0.66), (0.2, 0.3, 1))
    leg(g, R, thigh=GR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=GR, chest=GR, belly=GR)
    g.b(POT, -1.06, 1.06, 2.96, 3.34, -0.68, 0.70)                                 # pot-rim belt
    g.b(D, -1.08, 1.08, 3.34, 3.38, -0.70, 0.72)
    zigzag(g, 'F', 0.70, -0.96, 0.96, 3.06, 8)
    for x in (0.94, 1.30):                                                         # rib grooves on the pecs
        g.b(D, x - 0.025, x + 0.025, 4.70, 5.64, 0.98, 1.00, flat=True, sym=True)
    spines_face(g, 'F', 0.98, [(1.12, 5.40), (-1.12, 5.40), (0.84, 4.86), (-0.84, 4.86)])
    spines_face(g, 'S', 1.48, [(-0.40, 4.40), (0.10, 4.90)])
    spines_face(g, 'N', -1.48, [(-0.40, 4.40), (0.10, 4.90)])
    flower(g, (1.18, 5.64, 0.70), 1.1, glow=R.at(2))
    g.neon(R.at(2), 'F', 0.70, -0.96, 0.96, 3.26, 3.29, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    ribbed(g, 0.0, -0.02, 0.70, 6.10, 7.36)
    octcol(g, GR, 0.0, -0.02, 0.54, 7.36, 7.56)
    octcol(g, GR, 0.0, -0.02, 0.32, 7.56, 7.66)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.14, sx * 0.46))
        g.b(D, x0, x1, 6.66, 6.96, 0.66, 0.72)
        g.b('Eyes', x0 + 0.05, x1 - 0.05, 6.70, 6.92, 0.70, 0.75)
        g.b(PK, sx * 0.52 - 0.08, sx * 0.52 + 0.08, 6.48, 6.56, 0.66, 0.71, flat=True)   # blush
    g.b(D, -0.16, 0.16, 6.40, 6.46, 0.66, 0.72)
    g.b(D, -0.22, -0.16, 6.46, 6.52, 0.66, 0.72); g.b(D, 0.16, 0.22, 6.46, 6.52, 0.66, 0.72)
    spines_face(g, 'F', 0.68, [(-0.50, 7.20), (0.50, 7.20), (0.0, 7.30), (-0.60, 6.30), (0.60, 6.30)])
    spines_face(g, 'S', 0.70, [(-0.30, 6.60), (0.30, 7.10)])
    spines_face(g, 'N', -0.70, [(-0.30, 6.60), (0.30, 7.10)])
    # little side arm bud + flower crown
    octax(g, GR, (0.66, 6.80, 0.0), (0.98, 6.80, 0.0), 0.16, 0.16)
    octax(g, GR, (0.98, 6.70, 0.0), (0.98, 7.40, 0.0), 0.16, 0.14)
    flower(g, (0.98, 7.40, 0.0), 0.8)
    flower(g, (0.0, 7.66, 0.0), 1.6, glow=R.at(2))
    g.vent('K', -0.70, -0.36, 0.36, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    def fore(g, R):
        ribbed(g, 2.09, 0.0, 0.64, 2.84, 3.96)
        spines_face(g, 'F', 0.64, [(1.80, 3.20), (2.40, 3.70), (2.30, 3.10)])
        # prickly-pear pad shield on the outer side (in the ZY plane)
        pts = []
        for k in range(10):
            a = 2 * math.pi * k / 10
            for s in (2.74, 2.92):
                pts.append((s, 3.44 + 0.66 * math.sin(a), 0.10 + 0.52 * math.cos(a)))
        g.hull(GR, pts)
        for (z, y) in ((0.30, 3.70), (-0.20, 3.30), (0.40, 3.10), (-0.10, 3.80)):
            spine(g, (2.92, y, z), (1, 0.3, 0.2))
        flower(g, (2.83, 4.08, 0.20), 0.8, glow=R.at(2))
        g.neon(R.at(1), 'S', 2.92, -0.20, 0.40, 3.40, 3.44, t=0.02)

    def upper(g, R):
        g.b(D, 2.36, 2.38, 4.36, 5.04, -0.20, -0.16, flat=True)
        g.b(D, 2.36, 2.38, 4.36, 5.04, 0.16, 0.20, flat=True)
        spines_face(g, 'S', 2.36, [(0.0, 4.80)])

    def fist(g, R):
        block_fist(g, R, shell=GR, knuckle=SPN)
    arm(g, R, upper=GR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=POT, layers=2, skip=('front', 'crest', 'side'))
    zigzag(g, 'F', 0.76, 1.30, 2.76, 5.98, 5)
    zigzag(g, 'S', 2.84, -0.66, 0.66, 5.98, 4)
    g.b(D, 1.40, 2.66, 6.62, 6.70, -0.58, 0.58)                                   # soil
    # saguaro arm rising from the pauldron
    ribbed(g, 1.86, 0.0, 0.30, 6.70, 7.40, face=False)
    octcol(g, GR, 1.86, 0.0, 0.22, 7.40, 7.54)
    octax(g, GR, (1.96, 6.96, 0.0), (2.70, 6.96, 0.0), 0.20, 0.20)
    octax(g, GR, (2.70, 6.86, 0.0), (2.70, 7.30, 0.0), 0.20, 0.18)
    octcol(g, GR, 2.70, 0.0, 0.12, 7.30, 7.36)
    for (p_, d) in (((1.86, 7.10, 0.30), (0.2, 0.3, 1)), ((2.30, 7.16, 0.20), (0, 1, 0.4)), ((2.70, 7.20, 0.20), (0.3, 0.3, 1)),
                    ((2.90, 7.00, 0.0), (1, 0.2, 0)), ((1.56, 7.00, 0.0), (-1, 0.3, 0))):
        spine(g, p_, d)
    flower(g, (2.70, 7.34, 0.0), 0.9, glow=R.at(2))
    g.neon(R.at(1), 'S', 2.84, -0.50, 0.50, 6.40, 6.44)


def reactor(p, g, R):
    base.reactor(g, R, shell=POT)
    cz = -1.32
    octcone(g, POT, 0.0, cz, 0.62, 0.80, 4.70, 5.40)
    octcol(g, POT, 0.0, cz, 0.86, 5.40, 5.56)
    octcol(g, D, 0.0, cz, 0.78, 5.56, 5.60)
    zigzag(g, 'K', cz - 0.74, -0.60, 0.60, 4.96, 5)
    ribbed(g, 0.0, cz, 0.28, 5.60, 6.62, face=False)                               # potted saguaro
    octcol(g, GR, 0.0, cz, 0.18, 6.62, 6.74)
    octax(g, GR, (0.20, 6.00, cz), (0.62, 6.00, cz), 0.14, 0.14)
    octax(g, GR, (0.62, 5.92, cz), (0.62, 6.50, cz), 0.14, 0.12)
    pad(g, (-0.52, 5.96, cz - 0.10), 0.26, 0.34, 0.4, kind=GR, z_out=-1)
    flower(g, (0.62, 6.50, cz), 0.8, glow=R.at(1))
    flower(g, (0.0, 6.74, cz), 1.0)
    for (y, z) in ((5.90, cz - 0.28), (6.30, cz - 0.28)):
        spine(g, (0.0, y, z), (0.2, 0.3, -1))
    g.vent('K', -1.40, -0.50, 0.50, 3.80, 4.40, 3, back=G)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(GR, 0.90, 1.36, 5.30, 6.10, -1.84, -1.56)
    z = -1.74
    # branching prickly-pear pads
    pad(g, (1.56, 6.20, z), 0.42, 0.62, -0.40, z_out=-1)
    pad(g, (2.36, 6.86, z - 0.04), 0.34, 0.50, -0.80, z_out=-1)
    pad(g, (2.50, 5.50, z + 0.02), 0.36, 0.52, -1.30, z_out=-1)
    pad(g, (3.10, 6.10, z - 0.02), 0.26, 0.36, -1.10, z_out=-1)
    for c in ((1.40, 6.82, z), (2.20, 7.40, z), (3.30, 6.42, z), (3.00, 5.30, z)):
        flower(g, c, 0.8, glow=R.at(2))


def core(p, g, R):
    import corebase
    def heart(g, R):
        ribbed(g, 0.0, 0.0, 0.26, -0.72, 0.56, face=True)
        octcol(g, GR, 0.0, 0.0, 0.18, 0.56, 0.66)
        octax(g, GR, (0.20, -0.10, 0.0), (0.52, -0.10, 0.0), 0.12, 0.12)
        octax(g, GR, (0.52, -0.18, 0.0), (0.52, 0.30, 0.0), 0.12, 0.10)
        octax(g, GR, (-0.20, 0.06, 0.0), (-0.46, 0.06, 0.0), 0.11, 0.11)
        octax(g, GR, (-0.46, -0.02, 0.0), (-0.46, 0.40, 0.0), 0.11, 0.09)
        flower(g, (0.0, 0.66, 0.0), 1.1, glow=True)
        for (y, x) in ((-0.30, 0.28), (0.10, -0.28), (0.30, 0.28)):
            spine(g, (x, y, 0.10), (x * 3, 0.2, 0.6))
    corebase.crystal(g, R, body=POT, heart=heart)
    g.ring('Ring1', 1.10, 0.06, 0.06, n=12, nodes=0.06)
