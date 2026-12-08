# SPOTS — Segfault components (rank 19, tier 3), Segfault core (Cube vault holding a little giraffe head)
# Read: GIRAFFE — warm yellow coat with big brown patches, cream belly/muzzle, dark-brown mane and hooves,
# knobby ossicones (topper = girafe).
# Head = giraffe head with long muzzle, ossicones, side ears and a mane; pads = spotted domes with a mane crest and
# ossicone knobs; forearms = long spotted forelegs ending in cloven hoof fists; legs = spotted shins, knobby knees,
# cream socks and cloven hooves; chest = spotted with cream belly; back = long tufted tail on a spotted pack;
# wings = spotted membranes on brown bones with a mane fringe. Tier 3: glowing spot outlines / veins.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5nlib import cyl, ringc, ball, horn, bezier, rbox, blob, fringe

THEME = {
    'name': 'spots', 'core': 'cube',
    'colors': {'Body': (0.98, 0.76, 0.32), 'Body2': (0.60, 0.33, 0.13), 'Body3': (0.99, 0.93, 0.78),
               'Body4': (0.32, 0.18, 0.08), 'Dark': (0.12, 0.10, 0.09), 'Ring1': (0.98, 0.76, 0.32), 'Ring2': (0.60, 0.33, 0.13)},
}
YEL, SPOT, CRM, MANE = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def spots(g, face, pl, u0, u1, v0, v1, nu, nv, r, seed=0, t=0.03):
    """jittered grid of irregular brown patches on an axis face"""
    import random
    rnd = random.Random(seed)
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for j in range(nv):
        for i in range(nu):
            u = u0 + du * (i + 0.5 + (0.25 if j % 2 else -0.15) + rnd.uniform(-0.1, 0.1))
            v = v0 + dv * (j + 0.5 + rnd.uniform(-0.12, 0.12))
            if not (u0 < u < u1): continue
            rr = r * rnd.uniform(0.80, 1.05)
            rr = min(rr, (u - u0) * 0.95, (u1 - u) * 0.95, (v - v0) * 0.95, (v1 - v) * 0.95)
            if rr < r * 0.45: continue
            blob(g, SPOT, face, pl, u, v, rr, t=t, n=7, seed=seed * 31 + i * 7 + j)


def ossicone(g, base_pt, tip_pt, r=0.10):
    octax(g, YEL, base_pt, tip_pt, r, r * 0.80)
    ball(g, MANE, tip_pt, r * 1.25, n=8)


def hoof(g, c, w, h, d, up=False):
    """cloven hoof: two dark-brown halves with a gap, cream fetlock band"""
    x, y, z = c
    for sx in (-1, 1):
        x0, x1 = sorted((x + sx * 0.03, x + sx * w))
        rbox(g, MANE, x0, x1, y, y + h, z - d, z + d, c=min(0.10, w * 0.3))
    yb = (y + h, y + h + 0.16) if not up else (y - 0.16, y)
    g.b(CRM, x - w - 0.04, x + w + 0.04, *yb, z - d - 0.04, z + d + 0.04)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(YEL, LX - 0.52, LX + 0.52, 1.10, 1.86, -0.52, 0.52)
        spots(g, 'F', 0.52, LX - 0.50, LX + 0.50, 1.12, 1.84, 2, 2, 0.17, seed=1)
        spots(g, 'S', LX + 0.52, -0.50, 0.50, 1.12, 1.84, 2, 2, 0.17, seed=2)
        if R.at(3):
            g.neon(True, 'S', LX + 0.52, -0.46, 0.46, 1.12, 1.15, t=0.03)

    def foot(g, R):                                                               # cloven hoof + cream sock
        g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.08, -0.74, 0.92)
        for sx in (-1, 1):
            x0, x1 = sorted((LX + sx * 0.04, LX + sx * 0.58))
            rbox(g, MANE, x0, x1, 0.08, 0.56, -0.70, 0.88, c=0.14)
        g.b(CRM, LX - 0.56, LX + 0.56, 0.52, 0.80, -0.56, 0.62)
        g.b(MANE, LX - 0.04, LX + 0.04, 0.10, 0.50, 0.70, 0.90)
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 0.64, 0.68, t=0.03)

    def knee(g, R):                                                               # knobby knee
        ball(g, CRM, (LX, 2.00, 0.44), (0.36, 0.24, 0.22), n=8)
        if R.at(3):
            ball(g, G, (LX, 2.00, 0.66), 0.06, n=6)

    def thigh(g, R):
        spots(g, 'F', 0.60, LX - 0.56, LX + 0.56, 2.16, 2.72, 2, 2, 0.17, seed=3)
        spots(g, 'S', LX + 0.58, -0.50, 0.50, 2.16, 2.72, 2, 2, 0.17, seed=4)
    leg(g, R, thigh=YEL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=YEL, chest=YEL, belly=CRM, skip=('pecs',))
    for sx in (-1, 1):
        rbox(g, YEL, *sorted((sx * 0.72, sx * 1.44)), 4.66, 5.66, 0.60, 0.80, c=0.10)
        spots(g, 'F', 0.80, *sorted((sx * 0.74, sx * 1.42)), 4.68, 5.64, 2, 2, 0.24, seed=10 + sx)
    g.b(CRM, -0.84, 0.84, 3.30, 3.96, 0.42, 0.50)
    # mane down the back of the collar
    for k in range(6):
        y = 6.00 - k * 0.12
        g.hull(MANE, [(-0.10, y, -0.62 - k * 0.04), (0.10, y, -0.62 - k * 0.04), (-0.10, y - 0.10, -0.62 - k * 0.04), (0.10, y - 0.10, -0.62 - k * 0.04),
                      (0.0, y + 0.12, -0.86 - k * 0.04), (0.0, y, -0.90 - k * 0.04)])
    spots(g, 'S', 1.48, -0.80, 0.60, 3.98, 5.70, 3, 3, 0.16, seed=12)
    spots(g, 'N', -1.48, -0.80, 0.60, 3.98, 5.70, 3, 3, 0.16, seed=13)
    g.neon(R.at(1), 'F', 0.80, 0.80, 1.36, 4.62, 4.65, t=0.03, sym=True)
    if R.at(3):
        g.neon(True, 'F', 0.50, -0.70, 0.70, 3.60, 3.63, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, YEL, -0.52, 0.52, 6.10, 7.00, -0.62, 0.40, c=0.16)                  # skull
    g.taper(YEL, (0.0, 6.62, 0.30), (0.0, 6.36, 1.04), 0.84, 0.70, 0.66, 0.56, up=(0, 1, 0))   # long muzzle
    g.taper(CRM, (0.0, 6.36, 0.96), (0.0, 6.30, 1.30), 0.66, 0.56, 0.58, 0.48, up=(0, 1, 0))   # cream snout
    g.b(D, -0.24, 0.24, 6.04, 6.10, 0.94, 1.24)
    for sx in (-1, 1):
        g.b(D, sx * 0.15 - 0.07, sx * 0.15 + 0.07, 6.40, 6.50, 1.28, 1.34)        # nostrils
        g.b(D, sx * 0.50, sx * 0.55, 6.62, 6.86, -0.10, 0.24)                     # side eye socket
        g.b('Eyes', sx * 0.53 - 0.02, sx * 0.53 + 0.04, 6.66, 6.82, -0.04, 0.18, flat=True)
        g.b('Eyes', sx * 0.26 - 0.10, sx * 0.26 + 0.10, 6.78, 6.90, 0.38, 0.44, flat=True)
        # ears sticking out sideways
        g.hull(YEL, [(sx * 0.50, 6.86, -0.30), (sx * 0.50, 6.98, -0.30), (sx * 0.50, 6.86, -0.10), (sx * 0.50, 6.98, -0.10),
                     (sx * 0.96, 7.06, -0.24), (sx * 0.96, 7.12, -0.20)])
        g.hull(CRM, [(sx * 0.56, 6.92, -0.12), (sx * 0.56, 6.96, -0.12), (sx * 0.90, 7.06, -0.18), (sx * 0.56, 6.92, -0.09)])
        ossicone(g, (sx * 0.22, 6.96, -0.24), (sx * 0.30, 7.62, -0.34), r=0.11)
    spots(g, 'S', 0.52, -0.60, 0.20, 6.14, 6.62, 2, 1, 0.14, seed=21)
    spots(g, 'N', -0.52, -0.60, 0.20, 6.14, 6.62, 2, 1, 0.14, seed=22)
    spots(g, 'T', 7.00, -0.40, 0.40, -0.58, 0.10, 2, 1, 0.14, seed=23)
    blob(g, SPOT, 'F', 0.40, 0.0, 6.80, 0.14, t=0.03, seed=5)
    for (x, z, r) in ((-0.18, 0.62, 0.10), (0.16, 0.80, 0.09)):                 # spots on the muzzle top
        g.hull(SPOT, [(x + r * math.cos(a), 6.60 - (z - 0.30) * 0.30 + 0.01 + dy, z + r * math.sin(a)) for a in [k * PI / 3.5 for k in range(7)] for dy in (0.0, 0.04)])
    for k in range(5):                                                            # mane down the back of the head
        y = 6.96 - k * 0.18
        g.hull(MANE, [(-0.08, y, -0.62), (0.08, y, -0.62), (-0.08, y - 0.14, -0.62), (0.08, y - 0.14, -0.62), (0.0, y + 0.06, -0.84)])
    if R.at(3):
        for sx in (-1, 1):
            ball(g, G, (sx * 0.30, 7.62, -0.34), 0.05, n=6)
    g.neon(R.at(1), 'F', 0.40, -0.40, 0.40, 6.16, 6.19, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                               # long spotted foreleg
        g.b(YEL, 1.48, 2.70, 2.84, 3.96, -0.58, 0.58)
        g.b(CRM, 1.40, 1.48, 2.90, 3.90, -0.40, 0.40)
        spots(g, 'F', 0.58, 1.50, 2.68, 2.86, 3.94, 3, 2, 0.17, seed=31)
        spots(g, 'S', 2.70, -0.56, 0.56, 2.86, 3.94, 3, 2, 0.17, seed=32)
        spots(g, 'K', -0.58, 1.50, 2.68, 2.86, 3.94, 3, 2, 0.17, seed=33)
        if R.at(3):
            g.neon(True, 'F', 0.58, 1.54, 2.64, 3.90, 3.93, t=0.03)

    def upper(g, R):
        spots(g, 'S', 2.36, -0.40, 0.40, 4.32, 5.06, 2, 2, 0.15, seed=34)

    def elbow(g, R):
        ball(g, CRM, (2.0, 4.12, -0.42), (0.26, 0.20, 0.20), n=8)

    def fist(g, R):                                                               # cloven hoof fist
        g.b(D, 1.46, 2.72, 2.56, 2.72, -0.58, 0.58)
        g.b(CRM, 1.44, 2.74, 2.40, 2.58, -0.60, 0.60)
        for sx in (-1, 1):
            x0, x1 = sorted((2.09 + sx * 0.04, 2.09 + sx * 0.62))
            rbox(g, MANE, x0, x1, 1.88, 2.42, -0.56, 0.62, c=0.14)
        if R.at(3):
            g.b(G, 2.06, 2.12, 1.92, 2.38, 0.60, 0.64)
    arm(g, R, upper=YEL, fore=fore, fist=fist, upper_deco=upper, elbow=elbow)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=YEL, layers=1, skip=('front', 'side', 'crest'))
    rbox(g, YEL, 1.24, 2.84, 6.30, 6.86, -0.74, 0.74, c=0.22)                    # spotted dome
    spots(g, 'F', 0.76, 1.26, 2.84, 5.66, 6.36, 3, 1, 0.18, seed=41)
    spots(g, 'S', 2.84, -0.70, 0.70, 5.66, 6.36, 3, 1, 0.18, seed=42)
    spots(g, 'T', 6.86, 1.40, 2.68, -0.60, 0.60, 2, 2, 0.18, seed=43)
    g.b(CRM, 1.22, 2.86, 5.62, 5.70, -0.78, 0.78)
    # dark mane crest running front-to-back + two ossicone knobs
    for k in range(7):
        z = -0.66 + k * 0.22
        g.hull(MANE, [(1.94, 6.86, z - 0.08), (2.14, 6.86, z - 0.08), (1.94, 6.86, z + 0.08), (2.14, 6.86, z + 0.08),
                      (2.04, 7.22 - 0.06 * abs(k - 3), z)])
    ossicone(g, (2.56, 6.86, 0.36), (2.70, 7.30, 0.40), r=0.10)
    ossicone(g, (2.56, 6.86, -0.36), (2.70, 7.30, -0.40), r=0.10)
    if R.at(3):
        g.neon(True, 'F', 0.76, 1.40, 2.66, 6.40, 6.44, t=0.03)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.66, 5.72, 5.76, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=YEL)
    spots(g, 'K', -1.40, -0.86, 0.86, 3.64, 5.40, 3, 3, 0.20, seed=51)
    cz = -1.50
    # long thin tail with a dark tuft
    pts = bezier((0.0, 5.40, cz), (0.40, 5.00, cz - 0.40), (0.12, 4.36, cz - 0.30), n=5)
    horn(g, YEL, pts, 0.09, 0.07, n=6)
    tip = Vector(pts[-1])
    for k in range(5):
        a = -0.6 + k * 0.3
        horn(g, MANE, [tuple(tip), tuple(tip + Vector((0.20 * math.sin(a), -0.56, 0.10 * math.cos(a) - 0.05)))], 0.11, 0.03, n=5)
    cyl(g, MANE, (0.0, 5.40, cz + 0.04), 0.16, 0.14, axis='z', n=8)
    if R.at(3):
        ball(g, G, (0.0, 5.40, cz - 0.06), 0.07, n=6)
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.80, 3.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    root = Vector((1.10, 5.90, z))
    tips = [Vector((2.36, 7.66, z)), Vector((3.06, 7.00, z)), Vector((3.04, 5.74, z)), Vector((2.36, 4.84, z))]
    # membrane panels between bones (yellow with brown spots), then bones on top
    for a, b in zip(tips[:-1], tips[1:]):
        m = (a + b) / 2
        g.hull(YEL, [tuple(root + Vector((0, 0, dz))) for dz in (-0.03, 0.03)] + [tuple(a + Vector((0, 0, dz))) for dz in (-0.03, 0.03)]
               + [tuple(b + Vector((0, 0, dz))) for dz in (-0.03, 0.03)] + [tuple(root.lerp(m, 0.92) + Vector((0, 0, dz))) for dz in (-0.03, 0.03)])
        c = root.lerp(m, 0.62)
        for face, pl in (('F', z + 0.03), ('K', z - 0.03)):
            blob(g, SPOT, face, pl, c.x, c.y, 0.24, t=0.03, seed=int(c.x * 10))
            c2 = root.lerp(m, 0.30)
            blob(g, SPOT, face, pl, c2.x, c2.y, 0.14, t=0.03, seed=int(c.y * 10))
    for i, t in enumerate(tips):
        octax(g, MANE, root, t, 0.10, 0.06)
        ball(g, MANE if i else YEL, tuple(t), 0.11, n=6)
        if R.at(3):
            g.st(G, tuple(root.lerp(t, 0.15) + Vector((0, 0, -0.10))), tuple(root.lerp(t, 0.85) + Vector((0, 0, -0.10))), 0.03, 0.02)
    # mane fringe along the top bone
    top = tips[0]
    for k in range(6):
        q = root.lerp(top, (k + 0.5) / 6)
        g.hull(MANE, [tuple(q + Vector((dx, 0, dz))) for dx in (-0.08, 0.08) for dz in (-0.04, 0.04)] + [tuple(q + Vector((-0.12, 0.20, 0)))])
    ossicone(g, tuple(tips[1]), tuple(tips[1] + Vector((0.08, 0.24, 0))), r=0.08)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # little giraffe head
        rbox(g, YEL, -0.30, 0.30, -0.36, 0.20, -0.30, 0.20, c=0.10)
        g.taper(CRM, (0.0, -0.20, 0.16), (0.0, -0.30, 0.56), 0.46, 0.36, 0.38, 0.30, up=(0, 1, 0))
        for sx in (-1, 1):
            ossicone(g, (sx * 0.14, 0.20, -0.10), (sx * 0.18, 0.56, -0.14), r=0.07)
            g.b('Eyes', sx * 0.16 - 0.06, sx * 0.16 + 0.06, -0.04, 0.06, 0.20, 0.24)
            g.hull(YEL, [(sx * 0.30, 0.10, -0.16), (sx * 0.30, 0.16, -0.16), (sx * 0.56, 0.22, -0.16), (sx * 0.30, 0.10, -0.06)])
        blob(g, SPOT, 'S', 0.30, -0.10, -0.10, 0.10, t=0.02, seed=1)
        blob(g, SPOT, 'N', -0.30, -0.10, -0.10, 0.10, t=0.02, seed=2)
        g.b(G, -0.20, 0.20, -0.62, -0.56, -0.20, 0.20)
    corebase.cube(g, R, body=YEL, heart=heart)
