# DRAKE — Firmware components (rank 18, tier 2 top), Blackhat core (Crystal with a cracked dragon egg + little wings)
# Read: purple dragon with a gold belly. Long-snouted dragon head with teeth, swept-back horns and ear fins,
# overlapping scale shingles, gold segmented belly plates, talon feet and talon hands, spiked scale pauldrons,
# dragon egg in a bone nest + spine plates on the back, big bat wings (bone fingers + orange membrane).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol
from w2clib import cyl, ring
from w3dlib import scales, tine

THEME = {
    'name': 'drake', 'core': 'crystal',
    'colors': {'Body': (0.44, 0.22, 0.72), 'Body2': (0.98, 0.76, 0.28), 'Body3': (1.00, 0.44, 0.24),
               'Body4': (0.96, 0.92, 0.80), 'Dark': (0.09, 0.07, 0.12), 'Ring1': (0.98, 0.76, 0.28), 'Ring2': (0.96, 0.92, 0.80)},
}
SC_, BELLY, MEMB, BONE = 'Body', 'Body2', 'Body3', 'Body4'


def talon(g, a, b, w=0.16):
    """curved claw: base a -> tip b, bends down at the end"""
    a, b = Vector(a), Vector(b)
    m = a.lerp(b, 0.6) + Vector((0, 0.06, 0))
    g.taper(BONE, tuple(a), tuple(m), w, w, w * 0.7, w * 0.7)
    g.taper(BONE, tuple(m), tuple(b), w * 0.7, w * 0.7, w * 0.12, w * 0.12)


def spine_plate(g, c, h, w=0.10, d=0.36, kind=BONE, back=True):
    """triangular dorsal plate standing on c, pointing up and back"""
    x, y, z = c
    g.hull(kind, [(x - w / 2, y, z + d / 2), (x + w / 2, y, z + d / 2), (x - w / 2, y, z - d / 2), (x + w / 2, y, z - d / 2),
                  (x - w * 0.2, y + h, z - d * (0.9 if back else 0.0)), (x + w * 0.2, y + h, z - d * (0.9 if back else 0.0))])


def membrane(g, pts, z, t=0.06):
    """fan-triangulated so every hull is a simple prism (thin multi-point hulls can drop)"""
    for i in range(1, len(pts) - 1):
        tri = (pts[0], pts[i], pts[i + 1])
        g.hull(MEMB, [(x, y, z + s) for (x, y) in tri for s in (-t / 2, t / 2)], flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(D, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.54, 0.54)
        scales(g, (SC_,), 'F', 0.54, LX - 0.56, LX + 0.56, 1.10, 1.80, 3, 3, t=0.08)
        scales(g, (SC_,), 'S', LX + 0.56, -0.54, 0.54, 1.10, 1.80, 3, 3, t=0.08)
        g.b(BELLY, LX - 0.30, LX + 0.30, 1.12, 1.84, 0.60, 0.68)
        for y in (1.30, 1.52, 1.74):
            g.b(D, LX - 0.32, LX + 0.32, y - 0.02, y, 0.62, 0.70, flat=True)
        for (y, h) in ((1.20, 0.30), (1.56, 0.36)):                                       # calf spikes
            spine_plate(g, (LX, y, -0.58), h, w=0.12, d=0.20)
        g.neon(R.at(2), 'S', LX + 0.66, -0.40, 0.40, 1.88, 1.91, t=0.03)

    def foot(g, R):                                                                      # talon foot: 3 toes + spur
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.18, -0.86, 0.70)
        g.b(SC_, LX - 0.54, LX + 0.54, 0.18, 0.78, -0.80, 0.66)
        scales(g, (SC_,), 'F', 0.66, LX - 0.54, LX + 0.54, 0.26, 0.76, 3, 2, t=0.06)
        for k in (-1, 0, 1):
            x = LX + k * 0.36
            g.taper(SC_, (x, 0.30, 0.50), (x + k * 0.10, 0.22, 1.10), 0.30, 0.34, 0.24, 0.26, up=(1, 0, 0))
            talon(g, (x + k * 0.10, 0.26, 1.08), (x + k * 0.14, 0.02, 1.52), 0.20)
        talon(g, (LX, 0.30, -0.78), (LX, 0.04, -1.20), 0.18)
        g.neon(R.at(1), 'S', LX + 0.56, -0.70, 0.60, 0.10, 0.14, t=0.03)

    def thigh(g, R):
        scales(g, (SC_,), 'S', LX + 0.58, -0.52, 0.52, 2.16, 2.72, 3, 3, t=0.06)
        g.b(BELLY, LX - 0.40, LX + 0.40, 2.16, 2.74, 0.60, 0.66)

    def knee(g, R):
        g.b(SC_, LX - 0.36, LX + 0.36, 1.86, 2.16, 0.46, 0.66)
        g.spike(BONE, (LX, 2.02, 0.62), (LX, 2.40, 1.06), 0.24, 0.18, up=(1, 0, 0))
    leg(g, R, thigh=SC_, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SC_, chest=SC_, belly=BELLY, skip=('pecs', 'abs'))
    # gold segmented belly plates (abdomen) + chest scales
    for i, (y0, y1) in enumerate(((3.30, 3.52), (3.54, 3.74), (3.76, 3.96))):
        w = 0.70 - i * 0.04
        g.b(BELLY, -w, w, y0, y1, 0.44, 0.60 - i * 0.02)
    g.b(BELLY, -0.40, 0.40, 2.70, 3.28, 0.60, 0.80)
    for y in (2.86, 3.06):
        g.b(D, -0.42, 0.42, y - 0.02, y, 0.78, 0.82, flat=True)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.46))
        g.b(D, x0, x1, 4.66, 5.70, 0.70, 0.76)
        scales(g, (SC_,), 'F', 0.76, x0, x1, 4.66, 5.60, 3, 4, t=0.08)
    g.b(BELLY, -0.76, 0.76, 5.30, 5.40, 0.70, 0.80)
    # collar spikes + dorsal spine plates down the back
    for x in (-0.70, -0.24, 0.24, 0.70):
        g.spike(BONE, (x, 5.92, 0.10), (x * 1.25, 6.30, -0.20), 0.16, 0.12, up=(1, 0, 0))
    for (y, h) in ((5.20, 0.40), (4.60, 0.36), (4.00, 0.30)):
        g.hull(BONE, [(-0.06, y, -1.00), (0.06, y, -1.00), (-0.06, y + 0.40, -1.00), (0.06, y + 0.40, -1.00),
                      (-0.02, y + 0.40, -1.00 - h), (0.02, y + 0.40, -1.00 - h)])
    g.neon(R.at(2), 'F', 0.62, -0.60, 0.60, 3.53, 3.54, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # skull
    g.b(SC_, -0.64, 0.64, 6.20, 7.20, -0.66, 0.40)
    g.b(SC_, -0.52, 0.52, 7.20, 7.36, -0.56, 0.26)
    g.b(D, -0.66, 0.66, 6.80, 6.86, -0.68, 0.30, flat=True)
    # snout + jaw with teeth
    g.hull(SC_, [(x, y, z) for x in (-0.50, 0.50) for (y, z) in ((6.60, 0.40), (7.10, 0.40))] +
           [(x, y, z) for x in (-0.36, 0.36) for (y, z) in ((6.62, 1.24), (6.92, 1.18))])
    g.hull(BELLY, [(x, y, z) for x in (-0.46, 0.46) for (y, z) in ((6.20, 0.30), (6.46, 0.30))] +
           [(x, y, z) for x in (-0.30, 0.30) for (y, z) in ((6.30, 1.12), (6.46, 1.14))])
    for sx in (-1, 1):                                                                   # fangs
        for z in (0.70, 1.00):
            g.spike(BONE, (sx * 0.30, 6.62, z), (sx * 0.30, 6.42, z + 0.02), 0.09, 0.09, up=(1, 0, 0))
        g.spike(BONE, (sx * 0.26, 6.46, 1.04), (sx * 0.26, 6.64, 1.06), 0.08, 0.08, up=(1, 0, 0))
        g.b(D, sx * 0.16 - 0.06, sx * 0.16 + 0.06, 6.84, 6.92, 1.18, 1.24)                # nostrils
        # angry slit eyes + brow ridge
        g.st('Eyes', (sx * 0.20, 7.02, 0.44), (sx * 0.54, 7.10, 0.38), 0.12, 0.06)
        g.st(SC_, (sx * 0.14, 7.22, 0.46), (sx * 0.62, 7.30, 0.34), 0.16, 0.14)
        # swept-back horns + ear fins
        tine(g, BONE, [(sx * 0.40, 7.26, -0.10), (sx * 0.62, 7.66, -0.46), (sx * 0.76, 7.96, -0.92), (sx * 0.80, 8.12, -1.30)], 0.17, 0.04)
        tine(g, BONE, [(sx * 0.46, 7.28, 0.22), (sx * 0.60, 7.62, 0.12), (sx * 0.66, 7.86, -0.06)], 0.09, 0.02)
        g.hull(MEMB, [(sx * 0.64, 6.90, -0.10), (sx * 0.64, 6.50, -0.30), (sx * 1.10, 7.10, -0.60), (sx * 0.70, 6.90, -0.10),
                      (sx * 0.70, 6.50, -0.30), (sx * 1.14, 6.70, -0.70)])
        tine(g, BONE, [(sx * 0.66, 6.88, -0.12), (sx * 1.12, 7.12, -0.62)], 0.04, 0.02)
    for (y, h) in ((7.30, 0.30), (7.00, 0.26), (6.60, 0.22)):                            # head crest
        spine_plate(g, (0.0, y, -0.60), h, w=0.10, d=0.24)
    g.neon(R.at(2), 'F', 1.24, -0.06, 0.06, 6.68, 6.80, t=0.02)
    if R.rank >= 18:                                                                    # firmware: ember glow in the mouth
        g.b(G, -0.28, 0.28, 6.46, 6.58, 0.40, 1.04)


def arms(p, g, R):
    def fore(g, R):
        g.b(D, 1.48, 2.70, 2.84, 3.96, -0.58, 0.58)
        scales(g, (SC_,), 'S', 2.70, -0.58, 0.58, 2.86, 3.90, 3, 4, t=0.08)
        scales(g, (SC_,), 'F', 0.58, 1.48, 2.70, 2.86, 3.90, 3, 4, t=0.08)
        g.b(BELLY, 1.44, 1.60, 2.90, 3.90, -0.40, 0.40)
        for (y, h) in ((3.00, 0.34), (3.36, 0.44), (3.72, 0.38)):                         # forearm fin spikes (outer, back)
            g.hull(BONE, [(2.78, y, -0.20), (2.78, y + 0.26, -0.20), (2.86, y, -0.20), (2.86, y + 0.26, -0.20),
                          (2.84 + h * 0.5, y + 0.30, -0.70), (2.82 + h * 0.5, y + 0.34, -0.70)])
        g.neon(R.at(2), 'F', 0.66, 1.60, 2.58, 3.38, 3.41, t=0.03)

    def upper(g, R):
        scales(g, (SC_,), 'S', 2.36, -0.42, 0.42, 4.30, 5.00, 2, 3, t=0.06)

    def fist(g, R):                                                                       # talon hand
        g.b(D, 1.44, 2.74, 2.30, 2.72, -0.58, 0.58)
        g.b(SC_, 1.44, 2.74, 2.30, 2.72, -0.30, 0.60)
        for i in range(4):
            x = 1.60 + i * 0.32
            g.b(SC_, x - 0.12, x + 0.12, 2.02, 2.34, 0.18, 0.56)
            talon(g, (x, 2.10, 0.50), (x, 1.82, 0.86), 0.16)
        g.b(SC_, 1.30, 1.46, 2.10, 2.50, 0.0, 0.40)
        talon(g, (1.36, 2.20, 0.36), (1.20, 1.96, 0.70), 0.14)
    arm(g, R, upper=SC_, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=D, layers=1, skip=('front', 'crest', 'side'))
    # layered scale pauldron (3 tiers of shingles stepping down the outside) + a row of bone spikes
    for i, (y0, y1, x1) in enumerate(((6.30, 6.66, 2.66), (5.96, 6.36, 2.86), (5.56, 6.00, 3.02))):
        g.b(SC_, 1.24, x1, y0, y1, -0.80 + i * 0.02, 0.80 - i * 0.02)
        g.b(D, 1.22, x1 + 0.02, y0 - 0.03, y0, -0.82, 0.82, flat=True)
        g.f(BELLY, 'S', x1, -0.70, 0.70, y0 + 0.02, y0 + 0.06, 0, 0.03)
    scales(g, (SC_,), 'F', 0.80, 1.30, 2.96, 5.60, 6.60, 3, 3, t=0.06)
    for (z, h, lean) in ((-0.46, 0.66, -0.20), (0.0, 0.86, -0.10), (0.46, 0.58, 0.0)):
        g.spike(BONE, (2.10, 6.62, z), (2.30, 6.62 + h, z + lean), 0.30, 0.22, up=(1, 0, 0))
    g.spike(BONE, (2.96, 6.10, 0.0), (3.40, 6.40, 0.0), 0.24, 0.20, up=(0, 0, 1))
    g.neon(R.at(2), 'S', 3.04, -0.60, 0.60, 5.70, 5.73, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=SC_)
    # bone nest cradling a dragon egg with glowing cracks
    for k in range(7):
        a = k * math.pi / 6 - math.pi / 2 * 0
        g.st(BONE, (-0.70 + k * 0.23, 3.70, -1.30), (-0.80 + k * 0.26, 4.20, -1.94 + 0.04 * (k % 2)), 0.10, 0.10)
    g.b(D, -0.80, 0.80, 3.62, 3.84, -1.92, -1.20)
    g.vsphere(SC_, (0.0, 4.72, -1.48), (0.52, 0.80, 0.42), n=4)
    for (x, y) in ((0.30, 5.10), (-0.24, 4.40), (0.10, 4.90), (-0.30, 5.10)):
        g.b(BELLY, x - 0.07, x + 0.07, y - 0.07, y + 0.07, -1.94, -1.86, flat=True)
    if R.at(2):
        g.st(G, (-0.10, 5.30, -1.92), (0.12, 4.90, -1.92), 0.05, 0.02)
        g.st(G, (0.12, 4.90, -1.92), (-0.06, 4.56, -1.92), 0.05, 0.02)
        g.st(G, (-0.06, 4.56, -1.92), (0.16, 4.24, -1.90), 0.05, 0.02)
    # spine plates above the nest
    for (y, h) in ((5.60, 0.42), (6.10, 0.34)):
        g.hull(BONE, [(-0.06, y, -1.00), (0.06, y, -1.00), (-0.06, y + 0.40, -1.00), (0.06, y + 0.40, -1.00),
                      (-0.02, y + 0.36, -1.00 - h * 2), (0.02, y + 0.36, -1.00 - h * 2)])


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.72
    sh = (1.10, 5.70); el = (2.10, 7.10); wr = (3.10, 7.70)
    tine(g, SC_, [(sh[0], sh[1], -1.50), (el[0], el[1], z), (wr[0], wr[1], z)], 0.15, 0.10)
    g.spike(BONE, (wr[0], wr[1], z), (3.50, 7.86, z), 0.16, 0.14, up=(0, 0, 1))             # wrist claw
    tips = [(3.50, 4.70), (2.70, 3.70), (1.80, 3.50)]
    for (tx, ty) in tips:
        tine(g, BONE, [(wr[0], wr[1], z), (tx, ty, z)], 0.07, 0.03)
    # membrane panels between the bones (scalloped by panel edges)
    for tri in ((el, wr, (3.50, 4.70)), (el, (3.50, 4.70), (2.70, 3.70)), (wr, (3.50, 4.70), (2.70, 3.70)),
                (el, (2.70, 3.70), (1.80, 3.50)), (el, (1.80, 3.50), (1.20, 5.20)), (el, (1.20, 5.20), sh)):
        membrane(g, list(tri), z - 0.04)
    if R.at(2):                                                                           # glowing veins
        for (tx, ty) in tips:
            g.st(G, ((wr[0] + tx) / 2 + 0.02, (wr[1] + ty) / 2, z - 0.08), (tx * 0.8 + wr[0] * 0.2, ty * 0.8 + wr[1] * 0.2, z - 0.08), 0.04, 0.02)


def core(p, g, R):
    import corebase
    from cores7 import gem
    def egg(g, R):
        g.vsphere(SC_, (0.0, -0.10, 0.0), (0.40, 0.58, 0.36), n=4)
        for (x, y) in ((0.20, 0.16), (-0.16, -0.30), (0.06, 0.28)):
            g.b(BELLY, x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.34, 0.39, flat=True)
        g.st(G, (-0.06, 0.40, 0.38), (0.10, 0.10, 0.38), 0.05, 0.02)
        g.st(G, (0.10, 0.10, 0.38), (-0.08, -0.20, 0.38), 0.05, 0.02)
        g.st(G, (-0.08, -0.20, 0.38), (0.12, -0.46, 0.36), 0.05, 0.02)
    corebase.crystal(g, R, body=SC_, heart=egg)
    for sx in (-1, 1):                                                                    # little bat wings on the sides
        g.st(BONE, (sx * 0.80, 0.30, -0.20), (sx * 1.50, 1.04, -0.30), 0.08, 0.08)
        g.hull(MEMB, [(sx * 0.80, 0.30, -0.26), (sx * 1.50, 1.04, -0.34), (sx * 1.56, 0.10, -0.34), (sx * 1.10, -0.30, -0.30),
                      (sx * 0.80, 0.30, -0.30), (sx * 1.50, 1.04, -0.38), (sx * 1.56, 0.10, -0.38), (sx * 1.10, -0.30, -0.34)])
    g.ring('Ring1', 1.16, 0.08, 0.08, n=8, nodes=0.06)
