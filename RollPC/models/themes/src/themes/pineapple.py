# PINEAPPLE — Meltdown components (rank 23, tier 3), Meltdown core (Fusion reactor around a glowing pineapple slice)
# Read: tropical pineapple — golden diamond-studded skin, orange grooves, spiky green crown leaves, tiki-party fun.
# Head = pineapple with a tall spiky leaf crown and cool shades; pads = big pineapple-slice rings with leaf spikes;
# forearms = diamond skin with leaf blades; legs = diamond-skin shins + leaf-frond ankles; waist = grass skirt;
# back = halved-pineapple tiki drink with straw and paper umbrella; wings = giant fanned crown leaves.
# Tier 3: biggest silhouette (crown + leaf fans), lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring
from w4jlib import cyl, ringc, ball, horn, bezier, curl, leaf3, star, sparkle, diamonds

THEME = {
    'name': 'pineapple', 'core': 'reactor',
    'colors': {'Body': (1.00, 0.78, 0.16), 'Body2': (0.24, 0.70, 0.26), 'Body3': (0.88, 0.46, 0.10),
               'Body4': (0.08, 0.38, 0.20), 'Dark': (0.14, 0.09, 0.04), 'Ring1': (1.00, 0.78, 0.16), 'Ring2': (0.24, 0.70, 0.26)},
}
YEL, LEAF, ORG, DGR = 'Body', 'Body2', 'Body3', 'Body4'


def slice_(g, c, r, axis='x', t=0.18, glow=False):
    """pineapple slice ring: orange rind, yellow flesh, core hole, radial fibres"""
    ringc(g, ORG, c, r * 0.86, r, t, axis=axis, n=12)
    ringc(g, YEL, c, r * 0.24, r * 0.86, t * 0.9, axis=axis, n=12)
    ringc(g, G if glow else 'Dark', c, r * 0.16, r * 0.24, t * 0.6, axis=axis, n=8)
    for k in range(8):
        a = k * math.pi / 4
        if axis == 'x':
            p0 = (c[0] + t * 0.46, c[1] + r * 0.30 * math.sin(a), c[2] + r * 0.30 * math.cos(a))
            p1 = (c[0] + t * 0.46, c[1] + r * 0.80 * math.sin(a), c[2] + r * 0.80 * math.cos(a))
        else:
            p0 = (c[0] + r * 0.30 * math.cos(a), c[1] + r * 0.30 * math.sin(a), c[2] + t * 0.46)
            p1 = (c[0] + r * 0.80 * math.cos(a), c[1] + r * 0.80 * math.sin(a), c[2] + t * 0.46)
        g.st(ORG, p0, p1, 0.03, 0.02)


def crown(g, c, h, spread, n=9, glow=False, kinds=(LEAF, DGR)):
    """spiky pineapple leaf crown rising from c"""
    x, y, z = c
    for k in range(n):
        a = 2 * math.pi * k / n
        lean = spread * (0.55 + 0.45 * ((k * 3) % n) / n)
        hh = h * (0.70 + 0.30 * ((k * 5) % n) / n)
        tip = (x + math.cos(a) * lean, y + hh, z + math.sin(a) * lean)
        leaf3(g, kinds[k % 2], (x + math.cos(a) * 0.08, y, z + math.sin(a) * 0.08), tip, 0.13, t=0.05,
              nrm=(math.cos(a), 0.2, math.sin(a)), pw=0.45, vein=G if glow and k % 3 == 0 else None)
    leaf3(g, LEAF, (x, y, z), (x, y + h * 1.12, z), 0.12, t=0.05, nrm=(0, 0, 1), pw=0.45)


def skin_col(g, cx, cz, r, y0, y1, rows, cols, rz=None):
    octcol(g, ORG, cx, cz, r * 0.97, y0, y1, rz=(rz or r) * 0.97)
    diamonds(g, YEL, DGR, cx, cz, r * 0.96, y0, y1, rows=rows, cols=cols, rz=(rz or r) * 0.96, t=0.07)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        skin_col(g, LX, 0.0, 0.58, 1.10, 1.86, 3, 8)
        g.neon(R.at(1), 'S', LX + 0.64, -0.06, 0.06, 1.16, 1.80, t=0.03)

    def foot(g, R):
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.90, 1.16)
        g.b(ORG, LX - 0.58, LX + 0.58, 0.16, 0.66, -0.84, 0.96)
        g.b(YEL, LX - 0.58, LX + 0.58, 0.16, 0.44, 0.96, 1.12)
        for k in range(5):                                                         # leaf fronds fanning from the ankle
            a = math.radians(-60 + k * 30)
            d = Vector((math.sin(a), 0.0, -math.cos(a)))
            leaf3(g, LEAF if k % 2 else DGR, (LX + d.x * 0.30, 0.70, d.z * 0.30), (LX + d.x * 0.80, 1.10, d.z * 0.90), 0.12,
                  nrm=(d.x, 0.3, d.z), pw=0.5)
        g.neon(R.at(1), 'F', 1.12, LX - 0.40, LX + 0.40, 0.28, 0.32, t=0.03)

    def knee(g, R):
        slice_(g, (LX, 2.00, 0.60), 0.32, axis='z', t=0.12, glow=R.at(2))

    def thigh(g, R):
        diamonds(g, YEL, DGR, LX, 0.0, 0.60, 2.18, 2.70, rows=2, cols=8, start=0.2, t=0.07)
    leg(g, R, thigh=YEL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=YEL, chest=ORG, belly=YEL)
    # grass skirt around the waist
    for k in range(16):
        a = 2 * math.pi * k / 16
        x, z = 1.10 * math.sin(a), 0.72 * math.cos(a)
        leaf3(g, LEAF if k % 2 else DGR, (x, 3.30, z), (x * 1.18, 2.50, z * 1.22), 0.12, t=0.04,
              nrm=(math.sin(a), 0, math.cos(a)), pw=0.5)
    g.b(ORG, -1.10, 1.10, 3.24, 3.36, -0.74, 0.74)
    # leaf lei around the collar
    for k in range(9):
        x = -0.96 + k * 0.24
        leaf3(g, LEAF if k % 2 else DGR, (x, 5.86, 0.44), (x * 1.10, 5.56, 0.76), 0.10, nrm=(0, 0.5, 1), pw=0.5)
    if R.at(3):
        for sx in (-1, 1):
            g.b(G, sx * 1.06 - 0.02, sx * 1.06 + 0.02, 4.20, 4.50, 0.62, 0.66)


def head(p, g, R):
    base.neck(g, R)
    skin_col(g, 0.0, 0.0, 0.66, 6.12, 7.22, 3, 10, rz=0.60)
    g.b(YEL, -0.40, 0.40, 6.20, 7.10, -0.40, 0.40)
    octcol(g, YEL, 0.0, 0.0, 0.52, 7.22, 7.34, rz=0.48)
    g.b(D, -0.66, 0.66, 6.74, 6.98, 0.50, 0.68)                                   # cool shades
    for sx in (-1, 1):
        g.b('Eyes', sx * 0.32 - 0.24, sx * 0.32 + 0.24, 6.76, 6.96, 0.66, 0.70)
        g.b(D, sx * 0.64 - 0.04, sx * 0.64 + 0.04, 6.84, 6.92, -0.20, 0.60)
    g.b(D, -0.20, 0.20, 6.40, 6.46, 0.60, 0.68)                                   # grin
    g.b(D, 0.20, 0.28, 6.46, 6.52, 0.60, 0.68)
    crown(g, (0.0, 7.30, 0.0), 0.86, 0.62, n=11, glow=R.at(3))                   # tall spiky crown, top <= 8.2


def arms(p, g, R):
    def fore(g, R):
        skin_col(g, 2.09, 0.0, 0.62, 2.84, 3.96, 3, 8)
        for (y, L) in ((3.80, 0.90), (3.40, 0.78), (3.00, 0.62)):                   # leaf blades sweeping back
            leaf3(g, LEAF if y > 3.5 else DGR, (2.62, y, 0.10), (2.96, y + 0.24, 0.10 - L), 0.13, nrm=(1, 0.2, 0), pw=0.45,
                  vein=G if R.at(2) else None)
        g.neon(R.at(1), 'F', 0.66, 2.04, 2.14, 2.90, 3.90, t=0.03)

    def upper(g, R):
        g.b(LEAF, 1.58, 2.38, 4.80, 4.92, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=YEL, knuckle=ORG, palm=D)
    arm(g, R, upper=YEL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=YEL, layers=2, skip=('front', 'crest'))
    g.vent('F', 0.62, 1.40, 2.66, 6.42, 6.66, 3, back=G)
    for k in range(5):                                                             # leaf spikes behind the slice
        a = math.radians(-50 + k * 25)
        leaf3(g, LEAF if k % 2 else DGR, (2.10, 6.80, -0.10), (2.10 + 0.9 * math.sin(a), 6.80 + 0.70 * math.cos(a), -0.30), 0.12,
              nrm=(0, 0, 1), pw=0.45)
    slice_(g, (2.04, 7.02, 0.10), 0.56, axis='z', t=0.18, glow=R.at(3))            # big pineapple slice (faces front)
    g.b(D, 1.86, 2.22, 6.80, 6.92, -0.16, 0.30)


def reactor(p, g, R):
    base.reactor(g, R, shell=YEL)
    cz = -1.50
    # halved-pineapple tiki drink
    skin_col(g, 0.0, cz, 0.66, 3.70, 4.90, 3, 10, rz=0.46)
    octcone(g, YEL, 0.0, cz, 0.50, 0.66, 3.56, 3.70)
    octcol(g, ORG, 0.0, cz, 0.62, 4.90, 4.98, rz=0.43)
    octcol(g, YEL, 0.0, cz, 0.54, 4.98, 5.02, rz=0.36)
    octcol(g, G if R.at(2) else ORG, 0.0, cz, 0.30, 5.02, 5.06, rz=0.20)
    # straw (striped) + paper umbrella
    for i in range(4):
        a = Vector((0.18, 5.00 + i * 0.28, cz)); b = Vector((0.24, 5.28 + i * 0.28, cz - 0.04))
        g.st(LEAF if i % 2 else ORG, tuple(a), tuple(b), 0.08, 0.08)
    g.st(YEL, (-0.20, 4.96, cz - 0.10), (-0.55, 6.30, cz - 0.24), 0.06, 0.06)
    for k in range(8):
        a0 = 2 * math.pi * k / 8; a1 = a0 + 2 * math.pi / 8
        top = (-0.55, 6.76, cz - 0.24)
        e0 = (-0.55 + 0.78 * math.cos(a0), 6.30, cz - 0.24 + 0.70 * math.sin(a0) * 0.62)
        e1 = (-0.55 + 0.78 * math.cos(a1), 6.30, cz - 0.24 + 0.70 * math.sin(a1) * 0.62)
        g.hull((ORG, LEAF, YEL, 'Accent')[k % 4], [top, e0, e1, (top[0], top[1] - 0.04, top[2]), (e0[0], e0[1] - 0.03, e0[2]), (e1[0], e1[1] - 0.03, e1[2])])
    slice_(g, (0.56, 4.90, cz + 0.10), 0.22, axis='z', t=0.08)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(YEL, 0.90, 1.24, 5.30, 6.10, -1.80, -1.58)
    z = -1.76
    tips = [(1.70, 7.85), (2.40, 7.80), (3.10, 7.50), (3.55, 6.80), (3.55, 6.00), (3.30, 5.10), (2.70, 4.50)]
    for i, (x, y) in enumerate(tips):                                               # giant fanned crown leaves
        k = LEAF if i % 2 == 0 else DGR
        leaf3(g, k, (1.10, 5.80, z - 0.02 * (i % 2)), (x, y, z - 0.02 * (i % 2)), 0.24, t=0.06, nrm=(0, 0, 1), pw=0.40,
              vein=G if R.at(3) and i % 2 == 0 else DGR)
        # saw-tooth spikes along the leaf
        A3, B3 = Vector((1.10, 5.80, z)), Vector((x, y, z)); d = (B3 - A3).normalized(); nn = Vector((-d.y, d.x, 0))
        for f in (0.45, 0.70):
            p0 = A3.lerp(B3, f) + nn * 0.16
            g.spike(k, tuple(p0), tuple(p0 + nn * 0.16 + d * 0.10), 0.08, 0.04)
    ball(g, ORG, (1.10, 5.80, z), 0.24, n=8)


def core(p, g, R):
    import corebase
    def heart(g, R):
        slice_(g, (0.0, 0.0, 0.10), 0.62, axis='z', t=0.20, glow=True)
        crown(g, (0.0, 0.40, 0.10), 0.40, 0.30, n=5, kinds=(LEAF, DGR))
    corebase.reactor(g, R, body=YEL, heart=heart)
    corebase.reactor_ring(g, R, kind='Ring1', R0=1.00)
    for k in range(6):
        a = k * math.pi / 3
        leaf3(g, 'Ring2', (0.92 * math.cos(a), 0.92 * math.sin(a), 0.1), (1.24 * math.cos(a + 0.3), 1.24 * math.sin(a + 0.3), 0.1), 0.08,
              nrm=(0, 0, 1), pw=0.45)
