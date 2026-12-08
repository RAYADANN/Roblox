# BRONTO — Hacked components (rank 7, tier 1), Cracked core (Crystal pedestal holding a cracked dino egg)
# Read: friendly sauropod — teal-green hide with dark spots, cream belly scutes, orange stegosaur back plates
# (crest), stubby pillar legs with cream toenails, clawed hands, dino head with snout, egg-in-nest backpack.
# Tier 1: modest silhouette, a few neon lines.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc

THEME = {
    'name': 'bronto', 'core': 'crystal',
    'colors': {'Body': (0.30, 0.70, 0.48), 'Body2': (0.96, 0.89, 0.68), 'Body3': (0.15, 0.44, 0.33),
               'Body4': (0.98, 0.55, 0.18), 'Dark': (0.10, 0.15, 0.12), 'Ring1': (0.98, 0.55, 0.18)},
}
GR, CR, SP, OR = 'Body', 'Body2', 'Body3', 'Body4'


def plate(g, x, y, z, h, w, t=0.10, rz=0.0, kind=OR, glow=False, face='x'):
    """stegosaur plate (pentagon). face 'x': thin along X (crest on a midline); 'z': thin along Z (fan seen from
    the front/back). Tilted by rz around Z."""
    P3 = (lambda s, v, u: (s, v, u)) if face == 'x' else (lambda s, v, u: (u, v, s))
    poly = [(-w, 0), (w, 0), (w * 0.9, h * 0.55), (0, h), (-w * 0.9, h * 0.55)]
    pts = []
    for (u, v) in poly:
        for s in (-t / 2, t / 2):
            p = rotZ(P3(s, v, u), rz)
            pts.append((x + p[0], y + p[1], z + p[2]))
    g.hull(kind, pts)
    if glow:
        pts = []
        for (u, v) in [(-w * 0.5, h * 0.15), (w * 0.5, h * 0.15), (0, h * 0.75)]:
            for s in (-t / 2 - 0.02, t / 2 + 0.02):
                p = rotZ(P3(s, v, u), rz)
                pts.append((x + p[0], y + p[1], z + p[2]))
        g.hull(G, pts)


def spots(g, face, pl, pts, s=0.08):
    for (u, v) in pts:
        g.f(SP, face, pl, u - s, u + s, v - s * 0.8, v + s * 0.8, 0, 0.03, flat=True)


def legs(p, g, R):
    def shin(g, R):
        octcol(g, GR, LX, 0.0, 0.66, 1.10, 1.86)                                   # pillar shin
        octcol(g, SP, LX, 0.0, 0.70, 1.52, 1.62)                                   # skin fold
        spots(g, 'S', LX + 0.66, [(-0.30, 1.30), (0.20, 1.74), (0.34, 1.30)])
        spots(g, 'F', 0.66, [(LX - 0.30, 1.76), (LX + 0.26, 1.34)])
        g.neon(R.at(1), 'S', LX + 0.70, -0.30, 0.30, 1.55, 1.59, t=0.03)

    def foot(g, R):
        octcol(g, D, LX, 0.12, 0.78, 0.0, 0.18)                                    # sole
        octcol(g, GR, LX, 0.10, 0.74, 0.18, 0.80)                                  # round elephant foot
        octcol(g, SP, LX, 0.10, 0.76, 0.60, 0.68)
        for dx in (-0.40, 0.0, 0.40):                                              # cream toenails
            g.b(CR, LX + dx - 0.15, LX + dx + 0.15, 0.06, 0.40, 0.70, 0.92)
            g.b(CR, LX + dx - 0.10, LX + dx + 0.10, 0.06, 0.30, 0.92, 0.98)
        g.b(D, LX - 0.40, LX + 0.40, 0.18, 0.62, -0.70, -0.60)

    def thigh(g, R):
        spots(g, 'S', LX + 0.58, [(-0.20, 2.56), (0.24, 2.32)], s=0.10)
        g.b(CR, LX - 0.36, LX + 0.36, 2.24, 2.36, 0.60, 0.66)                      # belly scute band

    def knee(g, R):
        g.b(GR, LX - 0.40, LX + 0.40, 1.80, 2.22, 0.46, 0.66)
        g.b(SP, LX - 0.26, LX + 0.26, 1.90, 2.12, 0.66, 0.72)
    leg(g, R, thigh=GR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=GR, chest=GR, belly=CR, skip=('abs',))
    # cream belly scutes (horizontal bands) over the abdomen
    for i, y in enumerate((3.34, 3.56, 3.78)):
        w = 0.74 - i * 0.04
        g.b(CR, -w, w, y, y + 0.18, 0.40, 0.56)
    g.neon(R.at(1), 'F', 0.56, -0.60, 0.60, 3.53, 3.55, t=0.03)
    spots(g, 'F', 0.98, [(1.10, 5.44), (-1.04, 5.10), (0.86, 4.96)])
    spots(g, 'S', 1.48, [(-0.50, 4.40), (0.20, 4.20)], s=0.10)
    # small back plates along the spine (above the reactor)
    for (y, h) in ((5.56, 0.30), (5.80, 0.38)):
        plate(g, 0.0, y, -0.94, h, 0.18, t=0.10)


def head(p, g, R):
    base.neck(g, R)
    g.b(GR, -0.62, 0.62, 6.12, 7.20, -0.62, 0.40)                                  # skull
    g.b(GR, -0.52, 0.52, 7.20, 7.36, -0.50, 0.30)
    g.b(GR, -0.54, 0.54, 6.16, 6.90, 0.40, 1.16)                                   # snout
    g.b(GR, -0.44, 0.44, 6.90, 7.00, 0.40, 1.02)
    g.b(CR, -0.50, 0.50, 6.10, 6.34, 0.20, 1.14)                                   # cream jaw
    g.b(D, -0.40, 0.40, 6.34, 6.40, 1.12, 1.18)                                    # smile
    g.b(D, -0.46, -0.36, 6.40, 6.48, 1.12, 1.18); g.b(D, 0.36, 0.46, 6.40, 6.48, 1.12, 1.18)
    for sx in (-1, 1):
        g.b(D, sx * 0.20 - 0.05, sx * 0.20 + 0.05, 6.72, 6.80, 1.16, 1.19, flat=True)   # nostrils
        x0, x1 = sorted((sx * 0.18, sx * 0.54))
        g.b(CR, x0, x1, 6.88, 7.20, 0.38, 0.46)                                    # big friendly eyes
        g.b('Eyes', x0 + 0.08, x1 - 0.08, 6.92, 7.14, 0.44, 0.50)
        g.b(D, sx * 0.36 - 0.06, sx * 0.36 + 0.06, 6.98, 7.08, 0.48, 0.52, flat=True)
    spots(g, 'T', 7.36, [(0.24, -0.10), (-0.20, 0.10)], s=0.09)
    # orange crest plates on the head midline (crete)
    for (z, h) in ((0.10, 0.50), (-0.28, 0.80), (-0.62, 0.56)):
        plate(g, 0.0, 7.30, z, h, 0.20, t=0.12, glow=R.at(1) and h > 0.7)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, GR, 2.09, 0.0, 0.64, 2.84, 3.96)                                 # chunky scaly forearm
        g.b(CR, 1.52, 2.66, 2.92, 3.86, 0.56, 0.66)                                # cream underside scutes
        for y in (3.18, 3.50):
            g.b(GR, 1.52, 2.66, y, y + 0.06, 0.60, 0.68)
        for y in (3.10, 3.50):                                                     # little outer back plates
            plate(g, 2.70, y, -0.10, 0.34, 0.16, t=0.10, rz=-1.2)
        spots(g, 'S', 2.73, [(0.20, 3.70), (-0.30, 3.10)], s=0.09)
        g.neon(R.at(1), 'F', 0.66, 1.64, 2.54, 3.38, 3.42, t=0.03)

    def fist(g, R):
        g.b(GR, 1.48, 2.70, 2.10, 2.72, -0.56, 0.56)                               # mitten hand
        g.b(SP, 1.48, 2.70, 2.10, 2.20, -0.56, 0.56)
        for x in (1.62, 2.06, 2.50):                                               # three cream claws
            g.b(CR, x - 0.14, x + 0.14, 1.88, 2.20, 0.28, 0.66)
            g.spike(CR, (x, 2.04, 0.66), (x, 1.92, 0.92), 0.22, 0.20, up=(1, 0, 0))
        g.b(GR, 1.32, 1.50, 2.20, 2.56, 0.00, 0.40)

    def upper(g, R):
        spots(g, 'S', 2.36, [(-0.20, 4.90), (0.20, 4.46)])
    arm(g, R, upper=GR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=GR, layers=1, skip=('side', 'front'))
    g.b(GR, 1.30, 2.76, 6.40, 6.56, -0.66, 0.66)                                   # rounded hide hump
    g.b(GR, 1.48, 2.58, 6.56, 6.68, -0.50, 0.50)
    g.b(CR, 1.30, 2.76, 5.70, 5.82, 0.76, 0.80)
    spots(g, 'S', 2.84, [(-0.30, 6.10), (0.36, 5.96)], s=0.10)
    # two stegosaur plates per pad
    plate(g, 1.96, 6.62, 0.18, 0.62, 0.26, t=0.12, rz=-0.20, glow=R.at(1))
    plate(g, 2.22, 6.58, -0.34, 0.48, 0.22, t=0.12, rz=-0.30)


def reactor(p, g, R):
    base.reactor(g, R, shell=GR)
    # nest of sticks + big spotted egg
    for (x0, x1, y) in ((-0.90, 0.90, 4.80), (-0.80, 0.84, 4.92), (-0.86, 0.70, 5.02)):
        g.b(D, x0, x1, y, y + 0.10, -1.62, -1.02)
    g.b(OR, -0.94, 0.94, 4.70, 4.80, -1.60, -1.00)
    g.vsphere(CR, (0.0, 5.60, -1.30), (0.44, 0.62, 0.36), n=4)
    for (x, y, z) in ((0.20, 5.84, -0.98), (-0.24, 5.50, -0.97), (0.30, 5.30, -1.00), (-0.10, 6.06, -1.08)):
        g.b(SP, x - 0.08, x + 0.08, y - 0.07, y + 0.07, z - 0.70, z, flat=True)
    if R.at(1):                                                                   # glowing crack
        for (a, b) in (((-0.30, 5.70), (-0.10, 5.62)), ((-0.10, 5.62), (0.08, 5.76)), ((0.08, 5.76), (0.30, 5.66))):
            g.st(G, (a[0], a[1], -1.66), (b[0], b[1], -1.66), 0.05, 0.04)
    g.vent('K', -1.40, -0.50, 0.50, 3.80, 4.50, 3, back=G if R.at(1) else D)


def wings(p, g, R):
    base.wing_root(g, R)
    # three big stegosaur back plates fanning outwards
    for (x, y, h, w, rz) in ((0.95, 5.70, 2.10, 0.50, -0.20), (1.80, 5.40, 1.80, 0.45, -0.60), (2.40, 5.00, 1.20, 0.36, -1.00)):
        plate(g, x, y, -1.60, h, w, t=0.14, rz=rz, glow=R.at(1), face='z')
        plate(g, x, y, -1.60, h * 0.55, w * 0.55, t=0.18, rz=rz, kind=GR, face='z')


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.vsphere(CR, (0.0, 0.0, 0.0), (0.42, 0.60, 0.42), n=4)
        for (x, y, z) in ((0.30, 0.20, 0.30), (-0.30, -0.16, 0.30), (0.0, 0.40, 0.38), (0.36, -0.30, -0.10)):
            g.b(SP, x - 0.08, x + 0.08, y - 0.07, y + 0.07, z - 0.04, z + 0.05, flat=True)
        # glowing zig-zag crack all around
        for k in range(8):
            a = k * math.pi / 4; b = a + math.pi / 4
            y0 = 0.10 if k % 2 == 0 else -0.06; y1 = -0.06 if k % 2 == 0 else 0.10
            g.st(G, (0.43 * math.sin(a), y0, 0.43 * math.cos(a)), (0.43 * math.sin(b), y1, 0.43 * math.cos(b)), 0.06, 0.06)
    corebase.crystal(g, R, body=GR, heart=heart)
    g.ring('Ring1', 1.10, 0.06, 0.06, n=12, nodes=0.06)
