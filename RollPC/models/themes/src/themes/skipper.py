# SKIPPER — Overmind components (rank 15, tier 2), Exploit core (Gyro gate holding a ship's wheel)
# Read: SEA CAPTAIN — navy double-breasted coat, white cap with black visor + gold anchor badge, white beard,
# brass portholes, gold epaulettes and sleeve stripes, rope, wooden ship's wheel (topper = gouvernail), white sails.
# Head = captain face with white beard and captain's cap; pads = gold-fringed epaulettes; forearms = navy sleeves with
# gold captain stripes and rope coils, anchor fists; legs = navy trousers with porthole knees + deck boots;
# chest = double-breasted coat with brass buttons and an anchor; back = big wooden ship's wheel; wings = white sails.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring, octax
from w5nlib import cyl, ringc, ball, horn, bezier, rbox, fringe

THEME = {
    'name': 'skipper', 'core': 'gyro',
    'colors': {'Body': (0.12, 0.22, 0.46), 'Body2': (0.97, 0.97, 0.95), 'Body3': (0.98, 0.76, 0.26),
               'Body4': (0.56, 0.33, 0.16), 'Dark': (0.09, 0.09, 0.12), 'Ring1': (0.98, 0.76, 0.26), 'Ring2': (0.56, 0.33, 0.16)},
}
NAVY, WHT, BRASS, WOOD = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def wheel(g, c, r, axis='z', t=0.12, spokes=8, rim=WOOD, hub=BRASS, handles=True, s=1.0):
    """ship's wheel: wooden rim ring, spokes extending to handles, brass hub"""
    ringc(g, rim, c, r * 0.80, r, t, axis=axis, n=16)
    for i in range(spokes):
        a = 2 * PI * i / spokes
        u, v = math.cos(a), math.sin(a)
        def M(k):
            x, y, z = c
            if axis == 'z': return (x + u * k, y + v * k, z)
            if axis == 'x': return (x, y + v * k, z + u * k)
            return (x + u * k, y, z + v * k)
        octax(g, rim, M(r * 0.18), M(r * 0.84), 0.045 * s, 0.04 * s)
        if handles:
            octax(g, rim, M(r * 0.98), M(r * 1.30), 0.07 * s, 0.05 * s)
            ball(g, rim, M(r * 1.32), 0.07 * s, n=6)
    cyl(g, hub, c, r * 0.24, t * 1.5, axis=axis, n=10)
    cyl(g, D, c, r * 0.10, t * 1.8, axis=axis, n=8)


def anchor(g, c, h, kind=BRASS, t=0.06, axis='z'):
    """anchor in the plane normal to axis (shank up), height h"""
    x, y, z = c
    def M(u, v, w=0.0):
        if axis == 'z': return (x + u, y + v, z + w)
        return (x + w, y + v, z + u)
    w = h * 0.08
    g.hull(kind, [M(du, v, dw) for du in (-w, w) for v in (-h * 0.42, h * 0.36) for dw in (-t / 2, t / 2)])      # shank
    g.hull(kind, [M(u, h * 0.22 + dv, dw) for u in (-h * 0.24, h * 0.24) for dv in (-w * 0.7, w * 0.7) for dw in (-t / 2, t / 2)])  # stock
    ringc(g, kind, M(0, h * 0.44), h * 0.06, h * 0.12, t, axis='z' if axis == 'z' else 'x', n=8)
    pts = [(h * 0.40 * math.cos(a), -h * 0.10 + h * 0.40 * math.sin(a)) for a in [PI + PI * k / 6 for k in range(7)]]
    for (p0, p1) in zip(pts[:-1], pts[1:]):                                       # curved arms
        g.hull(kind, [M(p[0] + du, p[1] + dv, dw) for p in (p0, p1) for du in (-w * 0.7, w * 0.7) for dv in (-w * 0.7, w * 0.7) for dw in (-t / 2, t / 2)])
    for sx in (-1, 1):                                                           # flukes
        tip = (sx * h * 0.40, -h * 0.10)
        g.hull(kind, [M(tip[0] + du, tip[1] + dv, dw) for (du, dv) in ((0, w * 2.4), (sx * w * 1.6, -w * 0.4), (-sx * w * 1.2, -w * 0.4)) for dw in (-t / 2, t / 2)])


def rope(g, pts, r=0.06):
    horn(g, BRASS, pts, r, r, n=5)


def porthole(g, face, pl, u, v, r, glass=None):
    from lib6 import fp
    n = 10
    for i in range(n):
        a0 = 2 * PI * i / n; a1 = 2 * PI * (i + 1) / n
        g.hull(BRASS, [fp(face, pl, u + rr * math.cos(a), v + rr * math.sin(a), w) for a in (a0, a1) for rr in (r * 0.72, r) for w in (0, 0.08)])
    g.hull(glass or D, [fp(face, pl, u + r * 0.74 * math.cos(2 * PI * i / n), v + r * 0.74 * math.sin(2 * PI * i / n), w) for i in range(n) for w in (0, 0.04)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # navy trousers, white seam stripe
        g.b(NAVY, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.54, 0.54)
        g.b(WHT, LX + 0.56, LX + 0.62, 1.10, 1.86, -0.10, 0.10)
        for y in (1.30, 1.42):                                                    # rope lashing
            horn(g, BRASS, [(LX + 0.60 * math.cos(a), y + 0.02 * math.sin(3 * a), 0.58 * math.sin(a)) for a in [k * PI / 4 for k in range(9)]],
                 0.045, 0.045, n=5)
        g.neon(R.at(2), 'F', 0.54, LX - 0.30, LX + 0.30, 1.70, 1.73, t=0.03)

    def foot(g, R):                                                               # black deck boot with brass toe cap
        g.b(WOOD, LX - 0.58, LX + 0.58, 0.0, 0.14, -0.82, 1.10)
        rbox(g, D, LX - 0.54, LX + 0.54, 0.14, 0.80, -0.78, 0.70, c=0.14)
        rbox(g, D, LX - 0.50, LX + 0.50, 0.14, 0.50, 0.50, 1.10, c=0.16)
        g.b(BRASS, LX - 0.40, LX + 0.40, 0.14, 0.30, 1.00, 1.12)
        g.b(NAVY, LX - 0.56, LX + 0.56, 0.62, 0.76, -0.80, 0.72)
        g.neon(R.at(1), 'S', LX + 0.56, -0.50, 0.40, 0.40, 0.43, t=0.03)

    def knee(g, R):
        porthole(g, 'F', 0.46, LX, 2.00, 0.30, glass=G if R.at(2) else D)

    def thigh(g, R):
        g.b(WHT, LX + 0.58, LX + 0.64, 2.16, 2.74, -0.10, 0.10)
        g.b(D, LX - 0.62, LX + 0.62, 2.62, 2.72, -0.56, 0.56)                    # belt
        g.b(BRASS, LX - 0.14, LX + 0.14, 2.60, 2.74, 0.54, 0.60)
    leg(g, R, thigh=NAVY, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=NAVY, chest=NAVY, belly=NAVY, skip=('pecs', 'abs'))
    # double-breasted coat: lapels, two rows of brass buttons, white shirt collar
    for sx in (-1, 1):
        g.hull(NAVY, [(sx * 0.70, 5.70, 0.72), (sx * 1.44, 5.70, 0.72), (sx * 0.70, 4.66, 0.72), (sx * 1.44, 4.66, 0.72),
                      (sx * 0.70, 5.70, 0.86), (sx * 1.44, 5.70, 0.86), (sx * 0.70, 4.66, 0.80), (sx * 1.44, 4.66, 0.80)])
        g.hull(WHT, [(sx * 0.72, 5.74, 0.86), (sx * 1.10, 5.74, 0.86), (sx * 0.72, 5.20, 0.90), (sx * 0.72, 5.74, 0.92),
                     (sx * 1.10, 5.74, 0.92)])
        for k in range(3):
            y = 5.30 - k * 0.28
            ball(g, BRASS, (sx * 1.10, y, 0.84 if k == 0 else 0.86), (0.08, 0.08, 0.05), n=6)
        for k in range(2):
            ball(g, BRASS, (sx * 0.98, 3.70 - k * 0.30, 0.50), (0.07, 0.07, 0.05), n=6)
    g.b(NAVY, -0.82, 0.82, 3.30, 3.96, 0.40, 0.48)
    g.b(BRASS, -0.84, 0.84, 3.30, 3.40, 0.40, 0.52)                              # gold belt band
    anchor(g, (0.0, 3.66, 0.52), 0.46, t=0.06)
    g.neon(R.at(1), 'F', 0.86, 0.76, 0.84, 4.70, 5.60, t=0.02, sym=True)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, NAVY, -0.56, 0.56, 6.10, 7.00, -0.58, 0.54, c=0.12)                  # face block
    g.b(D, -0.46, 0.46, 6.56, 6.82, 0.52, 0.60)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.08, sx * 0.36)), 6.62, 6.76, 0.58, 0.64)
        ball(g, WHT, (sx * 0.24, 6.86, 0.60), (0.18, 0.05, 0.05), n=6)          # bushy brows
    # white beard + moustache
    g.hull(WHT, [(sx * 0.58, 6.56, z) for sx in (-1, 1) for z in (-0.10, 0.58)] + [(sx * 0.40, 6.02, z) for sx in (-1, 1) for z in (0.0, 0.62)]
           + [(0.0, 5.92, 0.50)])
    g.hull(WHT, [(sx * 0.42, 6.44, 0.62) for sx in (-1, 1)] + [(sx * 0.42, 6.52, 0.70) for sx in (-1, 1)] + [(0, 6.36, 0.72)])
    g.b(D, -0.16, 0.16, 6.26, 6.32, 0.62, 0.68)
    # pipe
    g.st(WOOD, (0.22, 6.32, 0.66), (0.52, 6.24, 0.96), 0.07, 0.07)
    cyl(g, WOOD, (0.56, 6.34, 0.98), 0.09, 0.22, axis='y', n=8)
    if R.at(2):
        ball(g, G, (0.56, 6.48, 0.98), 0.06, n=6)
    # captain's cap: white crown, navy band, black visor, gold badge + cord
    octcol(g, NAVY, 0.0, -0.02, 0.62, 6.98, 7.20, rz=0.62)
    octcone(g, WHT, 0.0, -0.06, 0.66, 0.80, 7.20, 7.52)
    octcol(g, WHT, 0.0, -0.08, 0.80, 7.52, 7.62)
    g.hull(D, [(sx * 0.56, 7.00, 0.40) for sx in (-1, 1)] + [(sx * 0.50, 6.94, 0.88) for sx in (-1, 1)]
           + [(sx * 0.56, 7.06, 0.40) for sx in (-1, 1)] + [(sx * 0.50, 7.00, 0.88) for sx in (-1, 1)])
    g.b(BRASS, -0.50, 0.50, 7.02, 7.06, 0.60, 0.66)
    anchor(g, (0.0, 7.26, 0.70), 0.30, t=0.05)
    for sx in (-1, 1):
        star_leaf = [(sx * 0.18, 7.34, 0.71), (sx * 0.44, 7.40, 0.66), (sx * 0.20, 7.24, 0.71), (sx * 0.44, 7.26, 0.66)]
        g.hull(BRASS, [(x, y, z + dz) for (x, y, z) in star_leaf for dz in (0, 0.04)])
    g.neon(R.at(1), 'F', 0.64, -0.40, 0.40, 7.08, 7.11, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                               # navy sleeve + gold captain stripes
        octcol(g, NAVY, 2.09, 0.0, 0.62, 2.84, 3.96)
        octcol(g, NAVY, 2.09, 0.0, 0.68, 2.84, 3.20)
        for y in (2.92, 3.06):
            octcol(g, BRASS, 2.09, 0.0, 0.70, y, y + 0.06)
        for i in range(4):                                                        # rope coil
            y = 3.36 + i * 0.13
            horn(g, BRASS if i % 2 else WOOD, [(2.09 + 0.66 * math.cos(a), y + 0.03 * math.sin(2 * a), 0.66 * math.sin(a)) for a in [k * PI / 4 for k in range(9)]],
                 0.055, 0.055, n=5)
        g.neon(R.at(2), 'F', 0.70, 1.70, 2.48, 3.24, 3.27, t=0.03)

    def upper(g, R):
        anchor(g, (2.38, 4.66, 0.0), 0.44, t=0.05, axis='x')

    def fist(g, R):
        block_fist(g, R, shell=WHT, knuckle=BRASS, palm=D)                         # white captain gloves
    arm(g, R, upper=NAVY, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=NAVY, layers=1, skip=('front', 'side', 'crest'))
    # gold epaulette: oval board with stripes, star, and long hanging bullion fringe
    rbox(g, BRASS, 1.20, 2.86, 6.40, 6.62, -0.78, 0.78, c=0.10)
    rbox(g, NAVY, 1.36, 2.70, 6.62, 6.72, -0.62, 0.62, c=0.05)
    for z in (-0.30, 0.0, 0.30):
        g.b(BRASS, 1.50, 2.56, 6.72, 6.76, z - 0.06, z + 0.06)
    anchor(g, (2.04, 6.92, 0.0), 0.34, t=0.05)
    for z in (-0.68, 0.68):
        fringe(g, BRASS, 1.30, 2.80, 6.42, 0.62, z, 8, w=0.10, t=0.08)
    fringe(g, BRASS, -0.66, 0.66, 6.42, 0.66, 2.90, 7, w=0.10, t=0.08, axis='z')
    if R.at(2):
        g.f(G, 'S', 2.86, -0.40, 0.40, 6.48, 6.52, 0, 0.03)
        g.neon(True, 'F', 0.78, 1.40, 2.66, 6.48, 6.52, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=NAVY)
    cz = -1.62
    wheel(g, (0.0, 4.80, cz), 0.92, axis='z', t=0.14, spokes=8)
    if R.at(2):
        cyl(g, G, (0.0, 4.80, cz - 0.12), 0.10, 0.04, axis='z', n=8)
    rope(g, [(-0.70, 3.70, -1.46), (-0.20, 3.60, -1.50), (0.40, 3.64, -1.48), (0.80, 3.80, -1.46)])
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.80, 3.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    # wooden mast + boom, two white sails (main + jib), rope rigging, a pennant
    octax(g, WOOD, (1.10, 5.30, z), (1.30, 7.80, z), 0.10, 0.08)
    octax(g, WOOD, (1.14, 5.60, z), (3.02, 5.52, z), 0.08, 0.07)
    g.hull(WHT, [(1.36, 7.60, z - 0.03), (1.36, 7.60, z + 0.03), (1.36, 5.72, z - 0.03), (1.36, 5.72, z + 0.03),
                 (2.96, 5.72, z - 0.03), (2.96, 5.72, z + 0.03), (2.40, 6.60, z - 0.06), (2.40, 6.60, z + 0.06)])
    for k in range(3):                                                           # seams / reef bands
        y = 6.10 + k * 0.40
        x1 = 1.36 + (2.96 - 1.36) * (7.60 - y) / (7.60 - 5.72) * 0.92
        g.b(NAVY, 1.38, x1, y, y + 0.06, z + 0.04, z + 0.08, flat=True)
    horn(g, BRASS, [(1.30, 7.76, z + 0.04), (2.20, 6.60, z + 0.10), (3.00, 5.56, z + 0.04)], 0.025, 0.025, n=4)
    g.hull(BRASS if not R.at(2) else G, [(1.30, 7.82, z), (1.30, 7.62, z), (1.90, 7.70, z), (1.30, 7.82, z + 0.04), (1.30, 7.62, z + 0.04)])
    anchor(g, (2.60, 6.02, z + 0.10), 0.36, t=0.05)
    # life buoy hanging under the boom (white / navy quarters)
    bc = (2.30, 4.96, z + 0.02)
    for i in range(8):
        a0 = 2 * PI * i / 8; a1 = 2 * PI * (i + 1) / 8
        kd = WHT if (i // 2) % 2 == 0 else NAVY
        g.hull(kd, [(bc[0] + r * math.cos(a), bc[1] + r * math.sin(a), bc[2] + w) for a in (a0, a1) for r in (0.22, 0.42) for w in (-0.09, 0.09)])
    horn(g, BRASS, [(2.30, 5.52, z), (2.30, 5.38, z)], 0.03, 0.03, n=4)
    if R.at(2):
        g.neon(True, 'F', z + 0.08, 1.40, 2.80, 5.78, 5.82, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):
        wheel(g, (0.0, 0.0, 0.10), 0.46, axis='z', t=0.10, spokes=8, s=0.8)
        cyl(g, G, (0.0, 0.0, 0.20), 0.10, 0.06, axis='z', n=8)
    corebase.gyro(g, R, body=NAVY, heart=heart)
    corebase.gyro_rings(g, R)
