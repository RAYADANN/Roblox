# SUSHI — Meltdown components (rank 23, tier 3), Meltdown core (Cube Vault = bento box, conveyor ring of nigiri)
# Read: rice-white body, salmon slabs with fat stripes, nori wraps, maki-roll cross sections, chopsticks, soy bottle.
# Tier 3: biggest silhouette (chopstick crest, chopstick fan wings), layered slabs, lots of neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'sushi', 'core': 'cube',
    'colors': {'Body': (0.97, 0.96, 0.91), 'Body2': (1.00, 0.46, 0.40), 'Body3': (0.78, 0.10, 0.14),
               'Body4': (0.52, 0.80, 0.22), 'Dark': (0.06, 0.11, 0.09), 'Ring1': (1.00, 0.46, 0.40)},
}
RICE, SAL, RED, GRN = 'Body', 'Body2', 'Body3', 'Body4'


def slab(g, x0, x1, y0, y1, z0, z1, stripes=3, axis='x', kind=SAL):
    """fish slab with white fat stripes running across"""
    g.b(kind, x0, x1, y0, y1, z0, z1)
    for k in range(stripes):
        t = (k + 1) / (stripes + 1)
        if axis == 'x':
            x = x0 + (x1 - x0) * t
            g.b(RICE, x - 0.045, x + 0.045, y1, y1 + 0.02, z0 + 0.04, z1 - 0.04, flat=True)
            g.b(RICE, x - 0.045, x + 0.045, y0 + 0.04, y1 - 0.02, z1, z1 + 0.02, flat=True)
        else:
            z = z0 + (z1 - z0) * t
            g.b(RICE, x0 + 0.04, x1 - 0.04, y1, y1 + 0.02, z - 0.03, z + 0.03, flat=True)
            g.b(RICE, x1, x1 + 0.02, y0 + 0.04, y1 - 0.02, z - 0.03, z + 0.03, flat=True)


def nigiri(g, x, y, z, w, d, h, kind=SAL, band=True):
    g.b(RICE, x - w * 0.90, x + w * 0.90, y, y + h, z - d * 0.90, z + d * 0.90)
    slab(g, x - w, x + w, y + h, y + h + 0.14, z - d, z + d, stripes=3, axis='x', kind=kind)
    g.b(kind, x - w, x + w, y + h - 0.10, y + h, z + d - 0.06, z + d + 0.04)        # front drape
    if band:
        g.b(D, x - 0.10, x + 0.10, y - 0.02, y + h + 0.18, z - d * 0.92, z + d * 0.92)


def maki_face(g, face, pl, u, v, r, sym=False):
    """maki cross-section on a face: nori ring, rice, salmon + cucumber filling"""
    g.f(D, face, pl, u - r, u + r, v - r, v + r, 0, 0.06, sym=sym)
    g.f(RICE, face, pl, u - r * 0.84, u + r * 0.84, v - r * 0.84, v + r * 0.84, 0, 0.08, sym=sym)
    g.f(SAL, face, pl, u - r * 0.40, u + r * 0.10, v - r * 0.30, v + r * 0.30, 0, 0.10, sym=sym)
    g.f(GRN, face, pl, u + r * 0.10, u + r * 0.42, v - r * 0.26, v + r * 0.26, 0, 0.10, sym=sym)


def chopstick(g, a, b, w=0.12):
    a, b = Vector(a), Vector(b)
    g.taper(RED, tuple(a), tuple(b), w, w, w * 0.55, w * 0.55)
    d = (b - a)
    g.taper(D, tuple(a + d * 0.30), tuple(a + d * 0.34), w + 0.03, w + 0.03, w + 0.02, w + 0.02)
    g.taper(A, tuple(b - d * 0.06), tuple(b), w * 0.62, w * 0.62, w * 0.56, w * 0.56)


def legs(p, g, R):
    base.legs(g, R, shell=RICE, plate=SAL, foot='block', skip=('shinplate', 'kneecap'))
    # maki-roll shin: nori wrap with rice rims and a cross-section on the front
    g.b(D, LX - 0.66, LX + 0.66, 1.22, 1.74, -0.64, 0.70)
    g.b(RICE, LX - 0.68, LX + 0.68, 1.12, 1.22, -0.66, 0.72)
    g.b(RICE, LX - 0.68, LX + 0.68, 1.74, 1.84, -0.66, 0.72)
    maki_face(g, 'F', 0.70, LX, 1.48, 0.30)
    g.neon(R.at(2), 'S', LX + 0.66, -0.50, 0.50, 1.46, 1.50)
    # salmon knee slab
    slab(g, LX - 0.46, LX + 0.46, 1.86, 2.22, 0.48, 0.86, stripes=3, axis='x')
    # tuna nigiri on the toe
    slab(g, LX - 0.52, LX + 0.52, 0.76, 0.92, 0.20, 1.20, stripes=3, axis='x', kind=RED)
    g.b(D, LX - 0.10, LX + 0.10, 0.62, 0.96, 0.16, 1.26)
    # nori band around the thigh
    g.b(D, LX - 0.64, LX + 0.64, 2.40, 2.60, -0.58, 0.68)
    g.neon(R.at(3), 'F', 0.68, LX - 0.50, LX + 0.50, 2.48, 2.52)


def torso(p, g, R):
    base.torso(g, R, shell=RICE, chest=SAL, belly=RICE, skip=('pecs',))
    # the chest IS a giant maki roll: nori ring, rice ring, fillings around the core
    g.ring_xy(D, 0.0, 4.64, 1.12, 1.32, 0.66, 0.96)
    g.ring_xy(RICE, 0.0, 4.64, 0.80, 1.12, 0.70, 0.92)
    for k in range(8):
        a = math.pi / 8 + k * math.pi / 4
        x, y = 0.96 * math.cos(a), 4.64 + 0.96 * math.sin(a)
        g.b(RICE, x - 0.07, x + 0.07, y - 0.07, y + 0.07, 0.92, 0.96, flat=True)
    for (a, kind) in ((0.8, SAL), (2.35, GRN), (3.9, SAL), (5.5, GRN)):
        x, y = 0.78 * math.cos(a), 4.64 + 0.78 * math.sin(a)
        g.b(kind, x - 0.12, x + 0.12, y - 0.12, y + 0.12, 0.74, 0.96)
    g.neon(R.at(3), 'F', 0.96, -0.20, 0.20, 5.90, 5.94)
    g.b(D, -1.06, 1.06, 3.02, 3.30, -0.66, 0.70)                                   # nori belt
    g.b(GRN, -0.22, 0.22, 3.06, 3.26, 0.70, 0.78)                                  # wasabi buckle
    for x in (-0.80, 0.80):                                                         # salmon roe on the hips
        g.b(A, x - 0.08, x + 0.08, 3.06, 3.22, 0.70, 0.80)


def head(p, g, R):
    base.neck(g, R)
    # rice block face
    g.b(RICE, -0.80, 0.80, 6.12, 7.16, -0.66, 0.60)
    g.b(RICE, -0.62, 0.62, 6.06, 6.12, -0.56, 0.52)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.16, sx * 0.56))
        g.b(D, x0 - 0.05, x1 + 0.05, 6.50, 6.88, 0.58, 0.64)
        g.st('Eyes', (sx * 0.16, 6.82, 0.64), (sx * 0.56, 6.62, 0.64), 0.18, 0.08)
    g.b(D, -0.20, 0.20, 6.28, 6.34, 0.58, 0.64)                                   # smile
    g.b(D, -0.26, -0.20, 6.34, 6.40, 0.58, 0.64); g.b(D, 0.20, 0.26, 6.34, 6.40, 0.58, 0.64)
    for sx in (-1, 1):
        g.b(SAL, sx * 0.56 - 0.10, sx * 0.56 + 0.10, 6.34, 6.42, 0.58, 0.64, flat=True)  # blush
    # big salmon slab draped over the top
    slab(g, -0.94, 0.94, 7.16, 7.42, -0.82, 0.72, stripes=4, axis='x')
    g.hull(SAL, [(x, y, z) for x in (-0.94, 0.94) for (y, z) in ((7.16, 0.72), (7.42, 0.72), (6.96, 0.88), (7.14, 0.92))])
    g.b(SAL, -0.94, 0.94, 6.92, 7.42, -0.88, -0.72)
    # nori band
    g.b(D, -0.18, 0.18, 7.10, 7.48, -0.90, 0.74)
    g.b(D, -0.18, 0.18, 6.90, 7.48, 0.70, 0.96)
    g.b(GRN, 0.40, 0.66, 7.44, 7.58, 0.06, 0.34)                                   # wasabi dab
    # crossed chopsticks crest
    chopstick(g, (-0.80, 7.30, -0.50), (0.70, 8.16, -0.40), w=0.16)
    chopstick(g, (0.80, 7.30, -0.50), (-0.70, 8.16, -0.40), w=0.16)
    g.neon(R.at(3), 'F', 0.96, -0.14, 0.14, 7.00, 7.36)
    g.vent('K', -0.66, -0.40, 0.40, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    base.arms(g, R, shell=RICE, gaunt=D, skip=('gauntside', 'gauntfront'))
    maki_face(g, 'F', 0.62, 2.09, 3.40, 0.44)
    # maki-roll forearm: rice rims + filling faces
    g.b(RICE, 1.44, 2.74, 3.80, 3.90, -0.64, 0.64)
    g.b(RICE, 1.44, 2.74, 2.86, 2.96, -0.64, 0.64)
    maki_face(g, 'S', 2.74, 0.0, 3.40, 0.44)
    g.neon(R.at(1), 'S', 2.84, -0.04, 0.04, 2.98, 3.06)
    # upper arm salmon slab
    slab(g, 1.56, 2.40, 4.36, 5.04, 0.42, 0.52, stripes=2, axis='x')
    # chopstick blade along the forearm
    chopstick(g, (2.90, 4.10, -0.40), (2.90, 2.30, 0.90), w=0.14)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RICE, layers=2, skip=('front', 'crest'))
    maki_face(g, 'F', 0.76, 2.04, 6.10, 0.34)
    nigiri(g, 2.04, 6.82, 0.0, 0.86, 0.70, 0.24)
    g.b(GRN, 2.36, 2.66, 7.24, 7.38, -0.34, -0.06)
    for (x, z) in ((1.52, 0.30), (1.70, 0.44), (1.56, 0.52)):                       # roe
        g.b(A, x - 0.07, x + 0.07, 7.22, 7.34, z - 0.07, z + 0.07)
    g.neon(R.at(3), 'S', 2.90, -0.60, 0.60, 6.96, 7.00)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # soy sauce bottle
    g.b(D, -0.40, 0.40, 5.40, 6.00, -1.34, -0.94)
    g.b(D, -0.30, 0.30, 6.00, 6.20, -1.28, -1.00)
    g.b(D, -0.16, 0.16, 6.20, 6.46, -1.22, -1.06)
    g.b(RED, -0.20, 0.20, 6.46, 6.70, -1.24, -1.04)
    g.b(RICE, -0.30, 0.30, 5.56, 5.84, -1.38, -1.34)
    g.b(G, -0.20, 0.20, 5.62, 5.78, -1.40, -1.38)
    # wasabi + ginger tanks
    for sx, col in ((-1, GRN), (1, SAL)):
        x = sx * 1.10
        g.b(col, x - 0.20, x + 0.20, 3.80, 5.10, -1.34, -1.00)
        g.b(D, x - 0.22, x + 0.22, 4.30, 4.40, -1.36, -0.98)
        g.b(RICE, x - 0.14, x + 0.14, 5.10, 5.24, -1.28, -1.06)
        g.neon(R.at(2), 'K', -1.34, x - 0.06, x + 0.06, 3.90, 4.20)
    maki_face(g, 'K', -1.40, 0.0, 4.50, 0.48)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    # fan of three nigiri slices between two big chopsticks
    for (ang, L) in ((0.35, 1.9), (0.85, 2.1), (1.35, 1.8)):
        c = Vector((1.10 + math.cos(ang) * L * 0.55, 5.70 + math.sin(ang) * L * 0.55, z))
        d = Vector((math.cos(ang), math.sin(ang), 0))
        g.taper(SAL, tuple(c - d * L * 0.42), tuple(c + d * L * 0.42), 0.50, 0.24, 0.44, 0.20)
        g.taper(RICE, tuple(c - d * L * 0.36 - Vector((0, 0, 0.12))), tuple(c + d * L * 0.36 - Vector((0, 0, 0.12))), 0.40, 0.14, 0.34, 0.12)
        for t in (-0.2, 0.05, 0.3):
            q = c + d * L * t
            g.taper(RICE, tuple(q - Vector((d.y, -d.x, 0)) * 0.22 + Vector((0, 0, 0.12))), tuple(q + Vector((d.y, -d.x, 0)) * 0.22 + Vector((0, 0, 0.12))), 0.05, 0.03, 0.05, 0.03)
    chopstick(g, (1.00, 5.40, -1.62), (3.30, 4.80, -1.64), w=0.16)
    chopstick(g, (1.00, 6.00, -1.62), (2.80, 7.80, -1.64), w=0.16)
    if R.at(3):
        g.taper(G, (1.30, 5.90, -1.90), (2.60, 7.30, -1.90), 0.06, 0.04, 0.06, 0.04)
        g.taper(G, (1.30, 5.50, -1.90), (3.00, 5.00, -1.90), 0.06, 0.04, 0.06, 0.04)


def core(p, g, R):
    import corebase
    corebase.cube(g, R, body=RED, skip=('crown',))
    nigiri(g, 0.0, 0.94, 0.0, 0.56, 0.42, 0.20)
    # conveyor ring with four mini nigiri
    g.ring('Ring1', 1.30, 0.08, 0.10, n=16)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        x, y = 1.30 * math.cos(a), 1.30 * math.sin(a)
        g.ob('Ring1', (x, y, 0.0), (0.16, 0.12, 0.10), rot=(0, 0, a))
