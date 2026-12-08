# PYLON — Blackhat components (rank 14, tier 2), Kernel core (Crystal pedestal holding a tiny traffic cone)
# Read: road works — traffic-orange cones with white reflective bands and black rubber bases (topper "plot"),
# hi-vis vest stripes, striped A-frame barricades with amber flashers, concrete jersey-barrier feet, chevron signs,
# a stack of cones on the back and striped boom-gate arms as wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ball
from w4klib import cone_stack

THEME = {
    'name': 'pylon', 'core': 'crystal',
    'colors': {'Body': (1.00, 0.42, 0.05), 'Body2': (0.97, 0.97, 0.95), 'Body3': (1.00, 0.80, 0.08),
               'Body4': (0.62, 0.62, 0.60), 'Dark': (0.10, 0.10, 0.11), 'Ring1': (1.00, 0.42, 0.05), 'Ring2': (0.97, 0.97, 0.95)},
}
ORG, WHT, AMB, CON = 'Body', 'Body2', 'Body3', 'Body4'


def flasher(g, c, r=0.14, glow=False, axis='z'):
    """amber warning lamp: dark housing + amber lens (glows at high tier)"""
    x, y, z = c
    cyl(g, D, (x, y, z), r + 0.04, 0.10, axis=axis, n=8)
    off = {'z': (0, 0, 0.07), 'y': (0, 0.07, 0), 'x': (0.07, 0, 0)}[axis]
    cyl(g, G if glow else AMB, (x + off[0], y + off[1], z + off[2]), r, 0.06, axis=axis, n=8)


def stripes(g, x0, x1, y0, y1, z, n, k1=ORG, k2=WHT, slant=0.18, t=0.06):
    """diagonal barricade stripes on a board facing +Z"""
    g.b(k2, x0, x1, y0, y1, z - t, z)
    w = (x1 - x0) / n
    for i in range(n):
        if i % 2: continue
        a = x0 + i * w
        q = [(max(x0, a), y0), (min(x1, a + w), y0), (min(x1, a + w + slant), y1), (max(x0, a + slant), y1)]
        g.hull(k1, [(u, v, z + s) for (u, v) in q for s in (0.0, 0.02)], flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # striped bollard
        for i, (y0, y1) in enumerate(((1.10, 1.32), (1.32, 1.44), (1.44, 1.66), (1.66, 1.78), (1.78, 1.86))):
            octcol(g, WHT if i % 2 else ORG, LX, 0.0, 0.60 + (0.02 if i % 2 else 0), y0, y1)
        flasher(g, (LX, 1.54, 0.66), 0.10, glow=R.at(2))
        g.neon(R.at(1), 'S', LX + 0.62, -0.30, 0.30, 1.37, 1.40, t=0.03)

    def foot(g, R):                                                               # concrete jersey barrier
        prof = [(-0.62, 0.0), (0.62, 0.0), (0.56, 0.24), (0.34, 0.40), (0.30, 0.78), (-0.30, 0.78), (-0.34, 0.40), (-0.56, 0.24)]
        g.hull(CON, [(LX + u * 1.08, v, z) for (u, v) in prof for z in (-0.90, 1.16)])
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.06, -0.94, 1.20)
        for i in range(4):                                                         # reflective stripe band
            z0 = 1.16
            x = LX - 0.32 + i * 0.16
            g.b(ORG if i % 2 == 0 else WHT, x, x + 0.16, 0.48, 0.66, z0, z0 + 0.04, flat=True)
        g.b(ORG, LX + 0.34, LX + 0.38, 0.48, 0.66, -0.70, 0.90)
        g.neon(R.at(1), 'S', LX + 0.38, -0.60, 0.60, 0.70, 0.73, t=0.03)

    def knee(g, R):
        flasher(g, (LX, 2.02, 0.50), 0.18, glow=R.at(2))

    def thigh(g, R):
        g.b(WHT, LX - 0.60, LX + 0.60, 2.36, 2.48, -0.54, 0.56)
    leg(g, R, thigh=ORG, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=ORG, chest=ORG, belly=ORG, skip=('abs',))
    # hi-vis vest: reflective white bands + straps over the shoulders
    g.b(WHT, -0.86, 0.86, 3.30, 3.44, -0.60, 0.54)
    g.b(WHT, -0.86, 0.86, 3.70, 3.84, -0.60, 0.54)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.82, sx * 1.04))
        g.b(WHT, x0, x1, 3.96, 5.72, 0.66, 0.82)
        g.b(AMB, *sorted((sx * 1.10, sx * 1.46)), 4.10, 4.20, 0.66, 0.78)
        g.b(WHT, *sorted((sx * 1.10, sx * 1.46)), 4.60, 4.72, 0.70, 0.80)
    g.hazard('F', 0.54, -0.86, 0.86, 3.12, 3.28, 8, k1=AMB)
    g.neon(R.at(2), 'F', 0.82, -0.94, -0.92, 4.00, 5.60, t=0.02)
    g.neon(R.at(2), 'F', 0.82, 0.92, 0.94, 4.00, 5.60, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    # traffic cone head on a square rubber base; visor band with eyes; amber beacon on the tip
    g.b(D, -0.76, 0.76, 6.10, 6.26, -0.72, 0.72)
    cone_stack(g, 0.0, 0.0, 6.26, 1.62, 0.66, 0.16, bands=((0.50, 0.62), (0.74, 0.84)), k=ORG, kb=WHT, n=8)
    g.b(D, -0.56, 0.56, 6.48, 6.74, 0.38, 0.62)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.10, sx * 0.42)), 6.54, 6.66, 0.60, 0.64)
    cyl(g, D, (0.0, 7.90, 0.0), 0.16, 0.08, axis='y', n=8)
    cyl(g, G if R.at(2) else AMB, (0.0, 8.02, 0.0), 0.13, 0.16, axis='y', n=8, r2=0.08)
    for (x, z) in ((0.54, 0.54), (-0.54, 0.54)):
        g.b(AMB, x - 0.06, x + 0.06, 6.12, 6.24, z, z + 0.20)


def arms(p, g, R):
    def fore(g, R):                                                               # orange vambrace + chevron sign
        octcol(g, ORG, 2.09, 0.0, 0.62, 2.84, 3.96)
        octcol(g, WHT, 2.09, 0.0, 0.64, 3.50, 3.62)
        g.b(D, 2.72, 2.80, 2.92, 3.88, -0.70, 0.70)                                   # sign board on the outer side
        g.b(AMB, 2.80, 2.84, 2.96, 3.84, -0.66, 0.66)
        for zc in (-0.36, 0.06, 0.48):                                              # chevrons pointing forward
            for sg in (-1, 1):
                g.hull(D, [(2.84 + s, 3.40 + sg * v, zc + u) for (u, v) in ((-0.20, 0.36), (-0.06, 0.36), (0.10, 0.0), (-0.04, 0.0)) for s in (0, 0.03)], flat=True)
        flasher(g, (2.90, 3.98, 0.56), 0.10, glow=R.at(2), axis='y')

    def upper(g, R):
        g.b(WHT, 1.58, 2.38, 4.70, 4.82, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=ORG, knuckle=WHT, palm=D)
    arm(g, R, upper=ORG, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ORG, layers=1, skip=('front', 'crest'))
    # A-frame barricade: striped board on two legs + amber flasher on top
    for x in (1.36, 2.76):
        g.st(CON, (x, 6.50, 0.20), (x, 7.10, 0.44), 0.10, 0.10, up=(1, 0, 0))
        g.st(CON, (x, 6.50, -0.30), (x, 7.10, 0.36), 0.10, 0.10, up=(1, 0, 0))
    g.b(D, 1.18, 2.94, 6.70, 7.16, 0.40, 0.46)
    stripes(g, 1.20, 2.92, 6.72, 7.14, 0.52, 8)
    flasher(g, (1.36, 7.30, 0.42), 0.13, glow=R.at(2), axis='z')
    g.b(D, 1.32, 1.40, 7.14, 7.20, 0.38, 0.46)
    g.neon(R.at(1), 'S', 2.90, -0.40, 0.40, 6.20, 6.23, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=ORG)
    # stack of 3 nested traffic cones (rims visible) + two side flashers
    cz = -1.50
    g.b(D, -0.56, 0.56, 3.56, 3.70, cz - 0.42, cz + 0.42)
    for i, y in enumerate((3.70, 3.96, 4.22)):
        g.b(D, -0.50, 0.50, y, y + 0.06, cz - 0.38, cz + 0.38)
    cone_stack(g, 0.0, cz, 4.28, 2.40, 0.38, 0.10, bands=((0.40, 0.52), (0.64, 0.74)), k=ORG, kb=WHT, n=8)
    for sx in (-1, 1):
        flasher(g, (sx * 0.74, 5.20, -1.44), 0.14, glow=R.at(2), axis='z')
        g.b(D, *sorted((sx * 0.62, sx * 0.86)), 4.90, 5.08, -1.46, -1.36)
    if R.at(2):
        cyl(g, G, (0.0, 6.72, cz), 0.06, 0.08, axis='y', n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(CON, 0.88, 1.40, 5.10, 6.30, -1.86, -1.54)                                   # gate pedestal
    g.b(D, 0.86, 1.42, 5.66, 5.76, -1.88, -1.52)
    z = -1.70
    for (a, b, w) in (((1.30, 6.00), (3.36, 7.62), 0.34), ((1.30, 5.50), (3.50, 5.10), 0.30)):
        a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = (b3 - a3); L = d.length; d.normalize()
        n = 7
        for i in range(n):
            p0 = a3 + d * L * i / n; p1 = a3 + d * L * (i + 1) / n
            g.taper(ORG if i % 2 == 0 else WHT, tuple(p0), tuple(p1), w, 0.18, w, 0.18)
        flasher(g, tuple(b3 - d * 0.10 + Vector((0, 0, 0.12))), 0.08, glow=R.at(2))
        g.b(D, a3.x - 0.10, a3.x + 0.10, a3.y - 0.10, a3.y + 0.10, z - 0.12, z + 0.12)
    # hanging skirt under the long arm
    for i in range(4):
        x = 1.80 + i * 0.40; y = 6.00 + (x - 1.30) * (1.70 / 2.10)
        g.b(D, x - 0.02, x + 0.02, y - 0.50, y - 0.10, z - 0.02, z + 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny traffic cone with a glowing tip
        g.b(D, -0.46, 0.46, -0.72, -0.62, -0.46, 0.46)
        cone_stack(g, 0.0, 0.0, -0.62, 1.04, 0.38, 0.08, bands=((0.40, 0.54), (0.66, 0.78)), k=ORG, kb=WHT, n=8)
        cyl(g, 'Glow', (0.0, 0.48, 0.0), 0.08, 0.10, axis='y', n=6)
    corebase.crystal(g, R, body=ORG, heart=heart)
    g.ring('Ring1', 1.10, 0.06, 0.06, n=12, nodes=0.06)
