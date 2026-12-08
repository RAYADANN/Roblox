# GEODE — Bricked components (rank 21, tier 3), Bricked core (Crystal pedestal with an amethyst cluster heart)
# Read: geode — rough grey-brown rock shells cracked open to show teal agate bands, pale quartz and purple amethyst
# points. Head = rock helmet with a cut-geode face and a vertical crystal crown; shoulders = half-geode bowls with
# outward crystals; back = a big halved geode (concentric bands); wings = huge amethyst spires (tier 3 silhouette).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone
from w3elib import cyl, ball, shard

THEME = {
    'name': 'geode', 'core': 'crystal',
    'colors': {'Body': (0.50, 0.45, 0.43), 'Body2': (0.60, 0.28, 0.94), 'Body3': (0.90, 0.82, 1.00),
               'Body4': (0.24, 0.74, 0.78), 'Dark': (0.12, 0.10, 0.12), 'Ring1': (0.60, 0.28, 0.94)},
}
ROCK, AME, QTZ, AGT = 'Body', 'Body2', 'Body3', 'Body4'


def rock(g, c, h, rot=(0.2, 0.3, 0.1), kind=ROCK):
    g.ob(kind, c, h, rot=rot)


def slice_(g, c, r, axis='z', sgn=1, pts=8, bands=True, glow=False):
    """polished geode cut face: rock rim, agate band, quartz, amethyst points pointing out of the face"""
    x, y, z = c
    def ringp(rr, w):
        out = []
        for i in range(8):
            a = math.pi / 8 + i * math.pi / 4
            u, v = rr * math.cos(a), rr * math.sin(a)
            out.append((x + u, y + v, z + sgn * w) if axis == 'z' else (x + sgn * w, y + v, z + u) if axis == 'x'
                       else (x + u, y + sgn * w, z + v))
        return out
    g.hull(AGT, ringp(r * 0.86, 0.0) + ringp(r * 0.86, 0.04))
    g.hull(QTZ, ringp(r * 0.66, 0.04) + ringp(r * 0.66, 0.08))
    g.hull(G if glow else AME, ringp(r * 0.30, 0.08) + ringp(r * 0.30, 0.10))
    for i in range(pts):
        a = i * 2 * math.pi / pts + 0.2
        rr = r * (0.42 if i % 2 else 0.52)
        u, v = rr * math.cos(a), rr * math.sin(a)
        L = r * (0.34 if i % 2 else 0.46)
        if axis == 'z':
            b0 = (x + u, y + v, z + sgn * 0.06); b1 = (x + u * 0.7, y + v * 0.7, z + sgn * (0.06 + L))
        elif axis == 'x':
            b0 = (x + sgn * 0.06, y + v, z + u); b1 = (x + sgn * (0.06 + L), y + v * 0.7, z + u * 0.7)
        else:
            b0 = (x + u, y + sgn * 0.06, z + v); b1 = (x + u * 0.7, y + sgn * (0.06 + L), z + v * 0.7)
        shard(g, AME if i % 3 else QTZ, b0, b1, r * 0.09, tip=0.4)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, ROCK, LX, 0.0, 0.64, 1.10, 1.86, rz=0.60)
        rock(g, (LX + 0.10, 1.50, 0.48), (0.42, 0.30, 0.20), rot=(0.2, 0.1, 0.25))
        slice_(g, (LX, 1.48, 0.62), 0.38, axis='z', pts=6)
        for (y, L, dz) in ((1.30, 0.70, 0.0), (1.60, 0.54, -0.30)):                 # calf crystals
            shard(g, AME, (LX + 0.56, y, dz), (LX + 0.56 + L * 0.7, y + L * 0.6, dz - L * 0.3), 0.13)
        if R.at(3):
            shard(g, QTZ, (LX + 0.50, 1.70, 0.30), (LX + 0.94, 2.10, 0.40), 0.10)
        g.neon(R.at(1), 'K', -0.62, LX - 0.30, LX + 0.30, 1.40, 1.44, t=0.03)

    def foot(g, R):                                                                # boulder boot
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.16, -0.94, 1.20)
        rock(g, (LX, 0.46, 0.10), (0.66, 0.32, 0.96), rot=(0.05, 0.0, 0.04))
        rock(g, (LX - 0.24, 0.40, 0.96), (0.30, 0.24, 0.30), rot=(0.3, 0.4, 0.2))
        rock(g, (LX + 0.30, 0.36, 1.00), (0.28, 0.20, 0.26), rot=(0.1, -0.5, 0.3))
        for (dx, dz) in ((-0.30, 1.20), (0.0, 1.30), (0.30, 1.22)):
            shard(g, AME, (LX + dx, 0.30, dz - 0.10), (LX + dx * 1.1, 0.40, dz + 0.24), 0.08)
        g.b(AGT, LX - 0.70, LX + 0.70, 0.16, 0.22, -0.96, 1.10)

    def thigh(g, R):
        rock(g, (LX + 0.30, 2.48, 0.48), (0.34, 0.26, 0.16), rot=(0.1, 0.2, 0.3))
        shard(g, AME, (LX - 0.30, 2.40, 0.56), (LX - 0.46, 2.86, 0.92), 0.10)

    def knee(g, R):
        rock(g, (LX, 2.00, 0.56), (0.44, 0.24, 0.20), rot=(0.1, 0.0, 0.1))
        shard(g, AME, (LX, 2.04, 0.70), (LX, 2.40, 1.10), 0.13)
    leg(g, R, thigh=ROCK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=ROCK, chest=ROCK, belly=ROCK)
    # agate ring framing the core bay
    for (x0, x1, y0, y1) in ((-0.86, 0.86, 5.30, 5.42), (-0.86, 0.86, 3.86, 3.98), (-0.86, -0.74, 3.98, 5.30), (0.74, 0.86, 3.98, 5.30)):
        g.b(AGT, x0, x1, y0, y1, 0.66, 0.78)
    for (x, y, sx) in ((1.10, 5.20, 1), (-1.10, 5.20, -1)):                          # rock chunks on the pecs
        rock(g, (x, y, 0.84), (0.34, 0.40, 0.16), rot=(0.1, 0.1, sx * 0.3))
        slice_(g, (x, y, 0.92), 0.30, axis='z', pts=5, glow=R.at(3))
    for sx in (-1, 1):                                                             # crystals breaking out
        shard(g, AME, (sx * 1.30, 5.50, -0.30), (sx * 1.80, 6.50, -0.60), 0.22)
        shard(g, QTZ, (sx * 1.20, 5.50, -0.60), (sx * 1.40, 6.10, -0.90), 0.11)
        shard(g, AME, (sx * 0.96, 3.10, 0.40), (sx * 1.40, 3.30, 0.80), 0.11)


def head(p, g, R):
    base.neck(g, R)
    rock(g, (0.0, 6.72, -0.04), (0.72, 0.58, 0.60), rot=(0.0, 0.0, 0.0))
    rock(g, (0.40, 7.12, -0.10), (0.40, 0.24, 0.50), rot=(0.1, 0.2, -0.25))
    rock(g, (-0.42, 7.10, -0.10), (0.40, 0.24, 0.50), rot=(-0.1, -0.2, 0.25))
    # cut geode face plate
    g.b(AGT, -0.60, 0.60, 6.24, 7.06, 0.56, 0.62)
    g.b(QTZ, -0.48, 0.48, 6.34, 6.96, 0.60, 0.66)
    g.b(D, -0.42, 0.42, 6.62, 6.86, 0.64, 0.70)
    g.b('Eyes', 0.10, 0.36, 6.68, 6.80, 0.68, 0.72); g.b('Eyes', -0.36, -0.10, 6.68, 6.80, 0.68, 0.72)
    for (x, L) in ((-0.30, 0.20), (-0.10, 0.28), (0.12, 0.24), (0.32, 0.18)):        # amethyst "teeth"
        shard(g, AME, (x, 6.36, 0.62), (x, 6.36 + L, 0.70), 0.07)
    # vertical crystal crown
    for (x, z, L, r, k) in ((0.0, -0.10, 1.00, 0.20, AME), (-0.32, 0.06, 0.74, 0.15, AME), (0.34, 0.0, 0.80, 0.16, AME),
                            (-0.16, -0.34, 0.62, 0.13, QTZ), (0.22, -0.36, 0.66, 0.13, AME), (0.52, -0.20, 0.50, 0.11, QTZ),
                            (-0.54, -0.20, 0.52, 0.11, AME)):
        shard(g, k, (x, 7.16, z), (x * 1.25, min(8.18, 7.16 + L), z), r * 1.35)
    if R.at(3):
        g.b(G, -0.12, 0.12, 7.30, 7.36, -0.20, 0.00)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, ROCK, 2.09, 0.0, 0.64, 2.84, 3.96, rz=0.62)
        slice_(g, (2.09, 3.40, 0.62), 0.42, axis='z', pts=6)
        # fin of crystals along the outer forearm, pointing back
        for (y, L) in ((3.80, 0.90), (3.40, 1.10), (3.00, 0.80)):
            shard(g, AME, (2.70, y, -0.10), (3.10, y + 0.20, -0.10 - L), 0.14)
        if R.at(3):
            shard(g, QTZ, (2.60, 3.60, 0.30), (3.20, 3.90, 0.10), 0.10)
        g.neon(R.at(1), 'S', 2.74, 0.20, 0.50, 3.10, 3.14, t=0.03)

    def upper(g, R):
        rock(g, (2.00, 4.70, 0.40), (0.36, 0.30, 0.14), rot=(0.1, 0.0, 0.2))

    def fist(g, R):
        g.b(D, 1.42, 2.74, 2.30, 2.72, -0.60, 0.60)
        for i in range(4):
            x0 = 1.43 + i * 0.33
            rock(g, (x0 + 0.15, 2.12, 0.24), (0.15, 0.26, 0.38), rot=(0.0, 0.0, 0.08 * (i - 1.5)))
            shard(g, AME, (x0 + 0.15, 2.30, 0.56), (x0 + 0.15, 2.40, 0.86), 0.08)
        rock(g, (1.36, 2.30, 0.22), (0.10, 0.24, 0.24))
    arm(g, R, upper=ROCK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ROCK, layers=1, skip=('crest', 'side'))
    # half-geode bowl, open face tilted up/outward
    rock(g, (2.06, 6.56, 0.0), (0.84, 0.26, 0.78), rot=(0.0, 0.0, 0.12))
    slice_(g, (2.06, 6.80, 0.0), 0.80, axis='y', pts=10, glow=R.at(3))
    for (x, z, dx, L) in ((2.70, 0.30, 0.8, 0.70), (2.80, -0.24, 0.9, 0.60), (2.40, 0.0, 0.5, 0.80)):
        shard(g, AME, (x, 6.70, z), (min(3.40, x + dx * L), min(7.58, 6.70 + L * 0.8), z), 0.15)
    g.b(AGT, 2.84, 2.96, 5.70, 6.40, -0.60, 0.60)


def reactor(p, g, R):
    base.reactor(g, R, shell=ROCK)
    zc = -1.40
    ball(g, ROCK, (0.0, 4.80, zc - 0.06), (0.94, 0.98, 0.40))                         # halved geode
    slice_(g, (0.0, 4.80, zc - 0.30), 0.90, axis='z', sgn=-1, pts=12, glow=R.at(3))
    if R.at(3):
        shard(g, AME, (0.50, 5.60, zc - 0.10), (0.80, 6.70, zc - 0.40), 0.16)
        shard(g, QTZ, (-0.50, 5.60, zc - 0.10), (-0.70, 6.50, zc - 0.30), 0.13)


def wings(p, g, R):
    base.wing_root(g, R)
    rock(g, (1.10, 5.70, -1.70), (0.34, 0.50, 0.24), rot=(0.0, 0.0, 0.2))
    for (ang, L, r, k) in ((1.05, 2.10, 0.26, AME), (0.60, 2.50, 0.30, AME), (0.20, 2.30, 0.26, QTZ),
                           (-0.30, 1.80, 0.22, AME), (0.85, 1.40, 0.16, QTZ)):
        a = (1.20, 5.80, -1.70)
        b = (min(3.56, a[0] + L * math.cos(ang)), min(7.86, a[1] + L * math.sin(ang)), -1.80)
        shard(g, k, a, b, r * 1.2, tip=0.28)
    if R.at(3):
        g.b(G, 1.04, 1.20, 5.60, 5.84, -1.96, -1.88)


def core(p, g, R):
    import corebase
    def heart(g, R):
        rock(g, (0.0, -0.60, 0.0), (0.40, 0.14, 0.40))
        for (x, z, L, r, k) in ((0.0, 0.0, 1.10, 0.16, 'Glow'), (0.22, 0.12, 0.80, 0.12, AME), (-0.20, 0.10, 0.70, 0.12, AME),
                                (0.10, -0.22, 0.66, 0.11, QTZ), (-0.14, -0.18, 0.60, 0.10, AME)):
            shard(g, k, (x, -0.50, z), (x * 1.8, -0.50 + L, z * 1.6), r)
    corebase.crystal(g, R, body=ROCK, heart=heart, claws=True)
    corebase.reactor_ring(g, R, R0=1.10)
