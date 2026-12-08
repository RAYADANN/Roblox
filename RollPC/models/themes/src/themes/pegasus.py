# PEGASUS — Overflow components (rank 9, tier 1), Encrypted core (Gyro gate holding a golden winged horseshoe)
# Read: winged sky horse — pearl-white body, sky-blue flowing mane/tail, gold horseshoes & bridle, pale feathers, clouds.
# Head = horse head with long muzzle, pricked ears, gold bridle and a blue mane crest; pads = cloud puffs carrying
# a gold horseshoe; forearms = feather-fringed bracers ending in hoof fists; legs = feathered fetlocks + shod hooves;
# back = flowing blue horse tail on a gold clasp; wings = big layered white feather wings.
# Tier 1: clear silhouette (wings), a little neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4jlib import cyl, ringc, ball, horn, bezier, curl, leaf3, star, sparkle

THEME = {
    'name': 'pegasus', 'core': 'gyro',
    'colors': {'Body': (0.95, 0.95, 0.99), 'Body2': (0.40, 0.68, 1.00), 'Body3': (1.00, 0.78, 0.26),
               'Body4': (0.80, 0.84, 0.98), 'Dark': (0.12, 0.13, 0.26), 'Ring1': (1.00, 0.78, 0.26), 'Ring2': (0.40, 0.68, 1.00)},
}
WH, MANE, GOLD, FEA = 'Body', 'Body2', 'Body3', 'Body4'


def horseshoe(g, c, r, axis='z', w=0.09, kind=GOLD, open_down=True, nails=True):
    """U-shaped horseshoe in the plane normal to axis, opening down"""
    pts = []
    for i in range(9):
        a = math.radians(-30 + 240 * i / 8) if open_down else math.radians(150 + 240 * i / 8)
        pts.append((r * math.cos(a), r * math.sin(a)))
    def M(u, v, wv=0.0):
        x, y, z = c
        if axis == 'z': return (x + u, y + v, z + wv)
        if axis == 'x': return (x + wv, y + v, z + u)
        return (x + u, y + wv, z + v)
    horn(g, kind, [M(u, v) for (u, v) in pts], w, w, n=6)
    for (u, v) in (pts[0], pts[-1]):
        g.hull(kind, [M(u + du, v + dv, dw) for du in (-w, w) for dv in (-w * 1.3, w * 0.3) for dw in (-w, w)])
    if nails:
        for (u, v) in pts[1:-1:2]:
            g.hull(D, [M(u * 1.0 + du, v * 1.0 + dv, dw) for du in (-0.025, 0.025) for dv in (-0.025, 0.025) for dw in (w * 0.6, w * 1.15)])


def feather(g, a, b, w, nrm, kind=WH, tip=None, t=0.05):
    leaf3(g, kind, a, b, w, t=t, nrm=nrm, pw=0.5)
    if tip:
        A3, B3 = Vector(a), Vector(b)
        leaf3(g, tip, tuple(A3.lerp(B3, 0.72)), tuple(B3 + (B3 - A3).normalized() * 0.02), w * 0.85, t=t + 0.02, nrm=nrm, pw=0.5)


def cloud(g, c, s=1.0, kind=FEA):
    x, y, z = c
    for (dx, dy, dz, r) in ((0, 0, 0, 0.42), (0.40, -0.08, 0.10, 0.32), (-0.40, -0.06, -0.08, 0.34), (0.10, 0.16, -0.22, 0.30),
                            (-0.16, -0.04, 0.32, 0.28), (0.30, 0.02, -0.34, 0.26)):
        ball(g, kind, (x + dx * s, y + dy * s, z + dz * s), (r * s, r * s * 0.78, r * s), n=8)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, WH, LX, 0.0, 0.56, 1.10, 1.86)
        g.b(GOLD, LX - 0.60, LX + 0.60, 1.74, 1.86, -0.60, 0.60)
        g.neon(R.at(1), 'F', 0.58, LX - 0.30, LX + 0.30, 1.47, 1.50, t=0.03)
        for k in range(7):                                                         # feathered fetlock (feathers fanning down)
            a = -0.5 + k * math.pi * 1.25 / 6
            d = Vector((math.sin(a), 0, math.cos(a)))
            p0 = Vector((LX, 1.40, 0.0)) + d * 0.50; p1 = Vector((LX, 0.84, 0.0)) + d * 0.78
            feather(g, tuple(p0), tuple(p1), 0.15, tuple(d), kind=WH if k % 2 else FEA)

    def foot(g, R):                                                                # shod hoof
        octcone(g, D, LX, 0.18, 0.66, 0.52, 0.0, 0.66)
        octcol(g, WH, LX, 0.18, 0.54, 0.62, 0.78)
        horseshoe(g, (LX, 0.05, 0.18), 0.66, axis='y', w=0.08)
        g.b(GOLD, LX - 0.10, LX + 0.10, 0.30, 0.52, 0.80, 0.86)

    def knee(g, R):
        g.b(GOLD, LX - 0.34, LX + 0.34, 1.84, 2.18, 0.46, 0.62)
        for sx in (-1, 1):
            feather(g, (LX + sx * 0.20, 2.06, 0.64), (LX + sx * 0.62, 2.34, 0.62), 0.09, (0, 0, 1), kind=FEA)
        g.b(G if R.at(1) else D, LX - 0.06, LX + 0.06, 1.92, 2.10, 0.62, 0.66)

    def thigh(g, R):
        g.b(MANE, LX - 0.62, LX + 0.62, 2.60, 2.70, -0.56, 0.62)
    leg(g, R, thigh=WH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=FEA)
    # gold winged emblem on the chest top + bridle-style harness straps
    horseshoe(g, (0.0, 5.50, 0.80), 0.20, axis='z', w=0.06)
    for sx in (-1, 1):
        for k in range(3):
            feather(g, (sx * 0.24, 5.52 - k * 0.04, 0.82), (sx * (0.80 + k * 0.10), 5.70 - k * 0.20, 0.86), 0.09 - k * 0.01,
                    (0, 0, 1), kind=GOLD)
        g.st(GOLD, (sx * 1.10, 5.70, 0.74), (sx * 0.40, 3.40, 0.66), 0.10, 0.05)
    # blue mane flowing from the collar down the back
    for k in range(5):
        x = -0.60 + k * 0.30
        horn(g, MANE, [(x, 5.96, -0.40), (x * 1.1, 5.80, -0.96), (x * 1.2, 5.30, -1.06)], 0.11, 0.04)


def head(p, g, R):
    base.neck(g, R)
    g.b(WH, -0.50, 0.50, 6.10, 7.10, -0.56, 0.40)                                 # skull
    g.taper(WH, (0.0, 6.72, 0.20), (0.0, 6.36, 1.10), 0.84, 0.74, 0.62, 0.56, up=(0, 1, 0))    # long muzzle, angled down
    g.taper(FEA, (0.0, 6.40, 1.02), (0.0, 6.30, 1.36), 0.64, 0.58, 0.58, 0.50, up=(0, 1, 0))   # soft nose
    g.b(D, -0.26, 0.26, 6.06, 6.14, 0.96, 1.30)                                   # mouth line
    for sx in (-1, 1):
        g.b(D, sx * 0.15 - 0.07, sx * 0.15 + 0.07, 6.38, 6.50, 1.34, 1.40)          # nostrils
        g.b(D, sx * 0.52, sx * 0.56, 6.70, 6.92, -0.06, 0.30)                        # eye socket (side)
        g.b('Eyes', sx * 0.55 - 0.02, sx * 0.55 + 0.03, 6.74, 6.88, 0.0, 0.22, flat=True)
        g.b('Eyes', sx * 0.30 - 0.12, sx * 0.30 + 0.12, 6.80, 6.90, 0.40, 0.44, flat=True)  # front-facing eye glint
        # pricked ears
        g.hull(WH, [(sx * 0.18, 7.10, -0.20), (sx * 0.46, 7.10, -0.20), (sx * 0.18, 7.10, 0.06), (sx * 0.46, 7.10, 0.06),
                    (sx * 0.38, 7.72, -0.10)])
        g.hull(FEA, [(sx * 0.24, 7.12, 0.07), (sx * 0.40, 7.12, 0.07), (sx * 0.36, 7.56, -0.04), (sx * 0.24, 7.12, 0.09),
                     (sx * 0.40, 7.12, 0.09)])
    # gold bridle: nose band + cheek straps + brow band
    g.b(GOLD, -0.46, 0.46, 6.42, 6.56, 0.62, 0.84)
    g.b(GOLD, -0.47, 0.47, 6.52, 6.58, 0.96, 1.00) if False else None
    for sx in (-1, 1):
        g.b(GOLD, sx * 0.52 - 0.03, sx * 0.52 + 0.03, 6.30, 7.04, 0.24, 0.34)
    g.b(GOLD, -0.54, 0.54, 6.96, 7.06, 0.30, 0.42)
    g.b(A, -0.08, 0.08, 6.92, 7.10, 0.42, 0.46)
    # blue mane crest from forelock over the crown down the back of the head
    for k, (y, z, h) in enumerate(((7.10, 0.34, 0.30), (7.16, 0.08, 0.40), (7.14, -0.18, 0.44), (7.04, -0.42, 0.40), (6.80, -0.60, 0.36), (6.48, -0.66, 0.30))):
        g.taper(MANE, (0.0, y - 0.06, z), (0.0, y + h, z - 0.22), 0.22, 0.20, 0.06, 0.06, up=(1, 0, 0))
    horn(g, MANE, [(0.0, 7.10, 0.40), (0.10, 6.96, 0.60), (0.16, 6.76, 0.62)], 0.08, 0.03)   # forelock


def arms(p, g, R):
    def fore(g, R):
        octcol(g, WH, 2.09, 0.0, 0.60, 2.84, 3.96)
        for y in (2.88, 3.80):
            octcol(g, GOLD, 2.09, 0.0, 0.64, y, y + 0.12)
        for k in range(4):                                                         # feather fringe on the outer side
            y = 3.84 - k * 0.24
            feather(g, (2.66, y, -0.30 + k * 0.10), (3.10, y - 0.36, -0.55 + k * 0.10), 0.12, (1, 0, 0), kind=WH if k % 2 else FEA)
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 3.39, 3.42, t=0.03)

    def upper(g, R):
        g.b(MANE, 1.58, 2.38, 4.80, 4.92, -0.44, 0.44)

    def fist(g, R):                                                                # hoof fist
        octcone(g, D, 2.09, 0.0, 0.58, 0.66, 2.0, 2.72)
        octcol(g, WH, 2.09, 0.0, 0.62, 2.56, 2.72)
        horseshoe(g, (2.09, 1.94, 0.0), 0.62, axis='y', w=0.08)
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=1, skip=('front',))
    cloud(g, (2.04, 6.66, 0.0), s=1.15)
    horseshoe(g, (2.04, 7.18, 0.0), 0.34, axis='z', w=0.08)                        # gold horseshoe on the cloud
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=D)
    g.neon(R.at(1), 'F', 0.80, 1.60, 2.50, 6.24, 6.27, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    cz = -1.46
    octcol(g, GOLD, 0.0, cz, 0.30, 5.06, 5.46, rz=0.22)                            # gold tail clasp
    g.b(G if R.at(1) else D, -0.06, 0.06, 5.16, 5.36, cz - 0.24, cz - 0.20)
    for k, (x, r) in enumerate(((-0.30, 0.17), (-0.12, 0.20), (0.08, 0.20), (0.26, 0.17), (-0.02, 0.15), (0.16, 0.14), (-0.20, 0.13))):
        w = 1 if k % 2 else -1                                                   # thick flowing blue horse tail
        horn(g, MANE if k < 4 else FEA, [(x * 0.5, 5.30, cz - 0.14), (x * 1.0, 5.14, cz - 0.42), (x * 1.6 + w * 0.06, 4.60, cz - 0.52),
                                         (x * 2.0 - w * 0.08, 4.04, cz - 0.42), (x * 2.2 + w * 0.04, 3.56, cz - 0.50)], r, 0.05, n=8)
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.76, 3.80, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    bone = [(1.10, 5.80), (1.90, 7.20), (2.60, 7.75), (3.50, 7.35)]
    horn(g, WH, [(x, y, z) for x, y in bone], 0.16, 0.08, n=6)
    # primaries along the outer bone, secondaries along the inner bone (pointing down-out), coverts on top
    rows = [((3.50, 7.35), (3.58, 6.10), 0.20), ((3.20, 7.50), (3.30, 5.60), 0.20), ((2.90, 7.62), (2.90, 5.20), 0.20),
            ((2.60, 7.70), (2.48, 4.90), 0.20), ((2.20, 7.45), (2.04, 4.80), 0.20), ((1.80, 7.00), (1.66, 4.90), 0.18),
            ((1.40, 6.40), (1.30, 5.00), 0.16)]
    for i, (a, b, w) in enumerate(rows):
        feather(g, (a[0], a[1], z - 0.02 * (i % 2)), (b[0], b[1], z - 0.02 * (i % 2)), w, (0, 0, 1), kind=WH,
                tip=MANE if i < 4 else None)
    for i, (a, b, w) in enumerate(rows[:-1]):                                     # coverts
        aa = Vector((a[0], a[1], z + 0.05)); bb = aa.lerp(Vector((b[0], b[1], z + 0.05)), 0.45)
        feather(g, tuple(aa), tuple(bb), w * 0.9, (0, 0, 1), kind=FEA)
    g.neon(R.at(1), 'F', z + 0.10, 2.40, 2.80, 7.30, 7.34, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):
        horseshoe(g, (0.0, -0.02, 0.10), 0.46, axis='z', w=0.10)
        for sx in (-1, 1):
            for k in range(3):
                feather(g, (sx * 0.30, 0.10 - k * 0.12, 0.14), (sx * (0.78 - k * 0.08), 0.42 - k * 0.20, 0.16), 0.09, (0, 0, 1), kind=GOLD)
        star(g, G, (0.0, 0.0, 0.18), 0.22, t=0.08)
    corebase.gyro(g, R, body=WH, heart=heart)
    corebase.gyro_rings(g, R)
