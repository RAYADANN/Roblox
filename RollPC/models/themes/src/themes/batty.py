# BATTY — Bluescreen components (rank 20, tier 3), Bluescreen core (Gyro gate held by a hanging bat)
# Read: dark violet fur, huge pointed ears, ivory fangs, crimson inner-ear/membrane trim, big scalloped
# membrane wings stretched over finger bones, hooked thumb claws, clawed feet. Tier 3: biggest silhouette
# (ear crest, full wing span), layered armour, lots of neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'batty', 'core': 'gyro',
    'colors': {'Body': (0.33, 0.21, 0.45), 'Body2': (0.60, 0.30, 0.72), 'Body3': (0.95, 0.91, 0.82),
               'Body4': (0.80, 0.08, 0.20), 'Dark': (0.07, 0.05, 0.09), 'Ring1': (0.50, 0.24, 0.60),
               'Ring2': (0.80, 0.08, 0.20)},
}
FUR, MEM, BONE, CR = 'Body', 'Body2', 'Body3', 'Body4'


def claw(g, a, b, w=0.12, kind=BONE):
    """hooked claw: two tapered segments bending down at the tip"""
    a, b = Vector(a), Vector(b)
    m = a.lerp(b, 0.6) + Vector((0, 0.06, 0))
    g.taper(kind, tuple(a), tuple(m), w, w, w * 0.7, w * 0.7)
    g.spike(kind, tuple(m), tuple(b), w * 0.7)


def membrane(g, root, tips, z, t=0.08, bone_w=0.11, scallop=0.30, glow=False):
    """bat wing: finger bones from root to each tip, membrane panels between neighbours with scalloped trailing edge"""
    root = Vector(root)
    pts = [Vector(p) for p in tips]
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        mid = (p0 + p1) / 2
        inner = root.lerp(mid, 0.45)                     # scallop: membrane edge cuts in toward the root
        edge = mid + (root - mid).normalized() * scallop
        for (a, b, c) in ((root, p0, edge), (root, edge, p1)):
            g.hull(MEM, [(q.x, q.y, z + dz) for q in (a, b, c) for dz in (-t / 2, t / 2)], flat=True)
        g.hull(CR, [(q.x, q.y, z + dz) for q in (inner, root.lerp(p0, 0.5), root.lerp(p1, 0.5)) for dz in (-t / 2 - 0.02, t / 2 + 0.02)], flat=True)
    for k, p_ in enumerate(pts):
        g.taper(BONE, tuple(root), tuple(p_), bone_w * 1.2, bone_w * 1.2, bone_w * 0.6, bone_w * 0.6)
        if glow and k % 2 == 1:
            g.taper(G, tuple(root.lerp(p_, 0.25)), tuple(root.lerp(p_, 0.85)), 0.05, 0.05, 0.04, 0.04, up=(0, 0, 1))


def ear(g, base_c, h, w, lean=0.0, inner=True):
    """tall pointed bat ear on the XY plane: fur outer, crimson inner"""
    x, y, z = base_c
    g.hull(FUR, [(x - w, y, z - 0.12), (x + w, y, z - 0.12), (x - w, y, z + 0.12), (x + w, y, z + 0.12),
                 (x + lean, y + h, z - 0.04), (x + lean, y + h, z + 0.04)])
    if inner:
        g.hull(CR, [(x - w * 0.55, y + 0.08, z + 0.12), (x + w * 0.55, y + 0.08, z + 0.12), (x - w * 0.55, y + 0.08, z + 0.16),
                    (x + w * 0.55, y + 0.08, z + 0.16), (x + lean * 0.8, y + h * 0.78, z + 0.08), (x + lean * 0.8, y + h * 0.78, z + 0.12)], flat=True)


def legs(p, g, R):
    def talons(g, R):
        g.b(FUR, LX - 0.62, LX + 0.62, 0.20, 0.76, -0.86, 0.96)
        g.b(D, LX - 0.66, LX + 0.66, 0.70, 0.80, -0.88, 0.98)
        for k in (-1, 0, 1):
            x = LX + k * 0.40
            claw(g, (x, 0.44, 0.90), (x + k * 0.06, 0.06, 1.62), w=0.20)
        claw(g, (LX, 0.40, -0.90), (LX, 0.06, -1.30), w=0.16)                        # back hallux
    base.legs(g, R, shell=FUR, plate=MEM, foot=talons, skip=('shinplate',))
    # shin = membrane-wrapped greave with bone ribs and crimson veins
    g.b(MEM, LX - 0.58, LX + 0.58, 1.12, 1.84, 0.60, 0.74)
    for x in (-0.34, 0.0, 0.34):
        g.taper(BONE, (LX + x * 0.6, 1.80, 0.78), (LX + x, 1.14, 0.80), 0.10, 0.08, 0.06, 0.06)
    g.neon(R.at(2), 'F', 0.82, LX - 0.04, LX + 0.04, 1.20, 1.76)
    # fur tufts at the thigh and a wing-spur on the outer calf
    for (y, z) in ((2.70, 0.40), (2.56, 0.10), (2.70, -0.20)):
        g.spike(FUR, (LX + 0.60, y, z), (LX + 0.86, y - 0.30, z - 0.10), 0.20, 0.14, up=(0, 0, 1))
    g.spike(BONE, (LX + 0.62, 1.70, -0.30), (LX + 1.02, 1.30, -0.70), 0.18, 0.12, up=(0, 1, 0))


def torso(p, g, R):
    base.torso(g, R, shell=FUR, chest=MEM, belly=FUR)
    # fur ruff collar with ivory fang-points
    for x in (-0.84, -0.42, 0.0, 0.42, 0.84):
        g.spike(FUR, (x, 5.90, 0.40), (x * 1.1, 5.54, 0.86), 0.34, 0.20, up=(0, 0, 1))
    # bat emblem on the belly plate (spread wings)
    g.b(D, -0.50, 0.50, 3.38, 3.84, 0.56, 0.60)
    g.hull(CR if not R.at(3) else G, [(x, y, z) for (x, y) in ((-0.44, 3.74), (0.44, 3.74), (-0.30, 3.48), (0.30, 3.48), (0.0, 3.42)) for z in (0.60, 0.64)], flat=True)
    for sx in (-1, 1):
        g.b(D, sx * 0.08 - 0.03, sx * 0.08 + 0.03, 3.74, 3.84, 0.60, 0.66)                   # emblem ears
    # crimson sash of membrane over the hips
    g.b(MEM, -1.06, 1.06, 2.96, 3.06, -0.66, 0.70)


def head(p, g, R):
    base.neck(g, R)
    g.b(FUR, -0.70, 0.70, 6.12, 7.12, -0.62, 0.52)
    g.b(FUR, -0.56, 0.56, 7.12, 7.26, -0.50, 0.40)
    # pug snout + nose leaf
    g.b(FUR, -0.32, 0.32, 6.22, 6.62, 0.52, 0.76)
    g.b(D, -0.14, 0.14, 6.48, 6.60, 0.76, 0.80)
    g.hull(CR, [(-0.10, 6.62, 0.74), (0.10, 6.62, 0.74), (0.0, 6.86, 0.70), (-0.10, 6.62, 0.78), (0.10, 6.62, 0.78), (0.0, 6.86, 0.74)])
    # fangs
    for sx in (-1, 1):
        g.spike(BONE, (sx * 0.18, 6.30, 0.70), (sx * 0.18, 6.04, 0.72), 0.12, 0.08, up=(0, 0, 1))
    g.b(D, -0.30, 0.30, 6.26, 6.32, 0.70, 0.78, flat=True)
    # angry glowing eyes under a heavy brow
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.16, sx * 0.56))
        g.b(D, x0 - 0.04, x1 + 0.04, 6.70, 7.00, 0.50, 0.56)
        g.st('Eyes', (sx * 0.16, 6.78, 0.56), (sx * 0.56, 6.92, 0.56), 0.16, 0.08)
        g.st(FUR, (sx * 0.10, 7.02, 0.56), (sx * 0.64, 7.16, 0.56), 0.12, 0.10)
    # huge ears (tier 3 = tallest silhouette)
    for sx in (-1, 1):
        g.hull(FUR, [(sx * 0.30, 7.10, -0.18), (sx * 0.78, 7.10, -0.18), (sx * 0.30, 7.10, 0.14), (sx * 0.78, 7.10, 0.14),
                     (sx * 0.92, 8.18, -0.06), (sx * 0.92, 8.18, 0.0)])
        g.hull(CR, [(sx * 0.42, 7.20, 0.14), (sx * 0.70, 7.20, 0.14), (sx * 0.42, 7.20, 0.18), (sx * 0.70, 7.20, 0.18),
                    (sx * 0.86, 7.94, 0.06), (sx * 0.86, 7.94, 0.10)], flat=True)
        g.neon(R.at(3), 'F', 0.18, sx * 0.54 - 0.03, sx * 0.54 + 0.03, 7.30, 7.70)
    g.vent('K', -0.62, -0.40, 0.40, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    def hand(g, R):
        g.b(FUR, 1.46, 2.72, 2.30, 2.72, -0.56, 0.56)
        g.b(D, 1.42, 2.76, 2.24, 2.32, -0.60, 0.60)
        for (x, z) in ((1.66, 0.30), (2.08, 0.36), (2.50, 0.30)):
            claw(g, (x, 2.30, z), (x, 1.84, z + 0.34), w=0.18)
        claw(g, (1.48, 2.50, 0.10), (1.20, 2.10, 0.40), w=0.16)
    base.arms(g, R, shell=FUR, gaunt=FUR, fist=hand, skip=('gauntside', 'gauntfront', 'spikes'))
    # forearm = folded wing: membrane flap hanging from the forearm, bone rods, thumb claw at the elbow
    g.b(MEM, 2.74, 2.84, 2.70, 3.94, -0.64, 0.64)
    g.hull(MEM, [(2.80, 2.70, -0.64), (2.80, 2.70, 0.64), (2.86, 2.70, -0.64), (2.86, 2.70, 0.64), (2.80, 2.30, 0.0), (2.86, 2.30, 0.0)])
    for z in (-0.40, 0.0, 0.40):
        g.taper(BONE, (2.88, 3.92, z * 0.4), (2.88, 2.50, z), 0.08, 0.06, 0.05, 0.05)
    g.b(CR, 2.84, 2.88, 3.60, 3.70, -0.60, 0.60)
    g.panel('F', 0.62, 1.56, 2.62, 2.94, 3.86, fk=D, ik=MEM, d=0.06, rk=A, glow=(0.5, 0.12) if R.at(2) else None)
    claw(g, (2.10, 4.20, -0.60), (2.16, 4.70, -1.10), w=0.22)                         # wing thumb claw
    g.neon(R.at(2), 'S', 2.90, -0.04, 0.04, 2.80, 3.86)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=FUR, layers=3, skip=('crest',))
    # folded wing knuckle on the pad: big bone joint + claw hook rising up and out
    g.b(BONE, 1.80, 2.36, 6.82, 7.06, -0.22, 0.22)
    claw(g, (2.08, 7.00, 0.0), (2.70, 7.56, -0.10), w=0.26)
    # draped membrane down the outside
    g.hull(MEM, [(3.02, 6.50, -0.70), (3.02, 6.50, 0.70), (3.08, 6.50, -0.70), (3.08, 6.50, 0.70),
                 (3.04, 5.40, -0.40), (3.10, 5.40, 0.40), (3.04, 5.20, 0.0), (3.10, 5.20, 0.0)])
    for z in (-0.36, 0.36):
        g.taper(BONE, (3.12, 6.50, z * 1.6), (3.12, 5.36, z * 0.6), 0.07, 0.05, 0.05, 0.04)
    g.neon(R.at(3), 'F', 0.76, 1.40, 2.66, 6.66, 6.70)


def reactor(p, g, R):
    base.reactor(g, R, shell=FUR)
    # sonar emitter: crimson dish with glowing rings, two folded mini-wings
    g.ring_xy(D, 0.0, 4.52, 0.50, 0.66, -1.52, -1.40)
    g.ring_xy(CR, 0.0, 4.52, 0.32, 0.50, -1.50, -1.42)
    g.ring_xy(G, 0.0, 4.52, 0.18, 0.26, -1.54, -1.46)
    g.b(D, -0.12, 0.12, 4.40, 4.64, -1.60, -1.40)
    for sx in (-1, 1):
        g.hull(MEM, [(sx * 0.60, 5.40, -1.20), (sx * 0.60, 5.40, -1.30), (sx * 1.30, 6.30, -1.20), (sx * 1.30, 6.30, -1.30),
                     (sx * 1.10, 5.20, -1.20), (sx * 1.10, 5.20, -1.30)], flat=True)
        g.taper(BONE, (sx * 0.60, 5.40, -1.32), (sx * 1.30, 6.30, -1.32), 0.08, 0.06, 0.05, 0.05)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    root = (1.10, 5.90, z)
    # the signature: full scalloped bat wing, 4 finger bones, thumb claw on the leading edge
    tips = [(1.70, 7.74, z), (2.90, 7.70, z), (3.56, 6.80, z), (3.56, 5.30, z), (2.90, 4.10, z), (1.80, 4.00, z)]
    membrane(g, root, tips, z, t=0.08, bone_w=0.12, scallop=0.36, glow=R.at(2))
    g.taper(BONE, (1.10, 5.90, z), (1.62, 7.56, z), 0.20, 0.20, 0.14, 0.14)          # leading arm bone
    claw(g, (1.64, 7.60, z), (1.40, 7.84, z + 0.30), w=0.20)
    g.b(FUR, 0.96, 1.30, 5.50, 6.30, -1.86, -1.62)


def core(p, g, R):
    import corebase
    def bat(g, R):
        # bat hanging upside down inside the gate, wings wrapped, glowing eyes
        g.vsphere(FUR, (0, 0.0, 0), (0.30, 0.46, 0.30), n=3)
        g.hull(MEM, [(x, y, z) for (x, y) in ((-0.40, 0.40), (0.40, 0.40), (-0.36, -0.40), (0.36, -0.40), (0.0, -0.56)) for z in (0.14, 0.30)])
        for sx in (-1, 1):
            g.b('Eyes', sx * 0.16 - 0.06, sx * 0.16 + 0.06, -0.30, -0.22, 0.28, 0.34)
            g.spike(FUR, (sx * 0.14, -0.40, 0.10), (sx * 0.22, -0.70, 0.10), 0.12, 0.10)        # ears point down
            claw(g, (sx * 0.08, 0.44, 0.0), (sx * 0.08, 0.80, 0.06), w=0.08)                     # feet grip the top bar
    corebase.gyro(g, R, body=FUR, heart=bat)
    corebase.gyro_rings(g, R)
    for sx in (-1, 1):                                                                            # wing points on the posts
        g.hull(MEM, [(sx * 1.40, 0.90, -0.10), (sx * 1.40, 0.90, 0.10), (sx * 1.80, 1.40, -0.04), (sx * 1.80, 1.40, 0.04),
                     (sx * 1.40, 0.30, -0.10), (sx * 1.40, 0.30, 0.10)], flat=True)
