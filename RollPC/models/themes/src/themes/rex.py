# REX — Bluescreen components (rank 20, tier 3), Bluescreen core (Crystal pedestal holding a fossil T-rex skull)
# Read: tyrannosaurus — jungle-green scaly hide, dark stripes, golden belly scales, bone-white teeth & claws.
# Head = T-rex skull with open toothy jaws + brow ridges; pads = scaly domes with a row of bone spikes and a hanging
# fang trophy; legs = digitigrade dino legs with 3 big taloned toes + heel spur; forearms = scaly bracers with a scute
# fin, 3-claw dino hands; back = heavy striped tail sweeping out to the side; wings = pterosaur membrane wings.
# Tier 3: fossil-glow veins, bone crest, extra spikes.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc
from w5mlib import cyl, ringc, ball, horn, bezier, shard, leaf3

THEME = {
    'name': 'rex', 'core': 'crystal',
    'colors': {'Body': (0.30, 0.60, 0.22), 'Body2': (0.96, 0.76, 0.36), 'Body3': (0.13, 0.32, 0.12),
               'Body4': (0.96, 0.93, 0.84), 'Dark': (0.11, 0.13, 0.10), 'Ring1': (0.96, 0.76, 0.36), 'Ring2': (0.96, 0.93, 0.84)},
}
SCL, BEL, STR, BONE = 'Body', 'Body2', 'Body3', 'Body4'


def tooth(g, a, b, w=0.10):
    g.spike(BONE, a, b, w, w * 0.8, up=(1, 0, 0))


def scutes(g, pts, h=0.22, w=0.20, kind=STR, d=(0, 1, 0)):
    """row of small triangular back scutes along a polyline, pointing along d"""
    d = Vector(d).normalized()
    for p in pts:
        p = Vector(p)
        g.spike(kind, tuple(p), tuple(p + d * h), w, w * 0.45, up=(1, 0, 0) if abs(d.x) < 0.5 else (0, 0, 1))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # bulging muscled thigh + stripes
        ball(g, SCL, (LX + 0.04, 2.42, -0.02), (0.70, 0.40, 0.64), n=8)
        for k, y in enumerate((2.24, 2.44, 2.64)):
            g.ob(STR, (LX + 0.70, y, -0.12 + k * 0.04), (0.04, 0.05, 0.30), rot=(0.5, 0, 0))
        g.b(BEL, LX - 0.40, LX + 0.40, 2.20, 2.62, 0.56, 0.66)
        g.neon(R.at(3), 'F', 0.66, LX - 0.03, LX + 0.03, 2.24, 2.58, t=0.03)

    def knee(g, R):                                                               # bony knee scute
        g.b(STR, LX - 0.30, LX + 0.30, 1.86, 2.16, 0.46, 0.60)
        g.spike(BONE, (LX, 2.00, 0.56), (LX, 2.16, 0.98), 0.28, 0.20, up=(1, 0, 0))

    def shin(g, R):                                                               # scaly shin + reverse heel spur
        octcone(g, SCL, LX, 0.0, 0.46, 0.58, 1.10, 1.86)
        for i, y in enumerate((1.18, 1.42, 1.66)):                                # golden belly scales on the front
            g.b(BEL, LX - 0.34 + i * 0.02, LX + 0.34 - i * 0.02, y, y + 0.18, 0.46, 0.60)
            g.b(D, LX - 0.36, LX + 0.36, y - 0.02, y, 0.46, 0.61, flat=True)
        for y in (1.30, 1.64):
            g.ob(STR, (LX + 0.56, y, -0.10), (0.04, 0.05, 0.32), rot=(0.45, 0, 0))
        g.taper(SCL, (LX, 1.60, -0.40), (LX, 1.18, -0.96), 0.50, 0.40, 0.30, 0.22, up=(1, 0, 0))
        tooth(g, (LX, 1.20, -0.92), (LX, 0.98, -1.18), 0.18)
        g.neon(R.at(2), 'S', LX + 0.52, -0.30, 0.30, 1.48, 1.52, t=0.03)

    def foot(g, R):                                                               # 3 taloned toes + back toe
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.16, -0.70, 0.46)
        g.b(SCL, LX - 0.52, LX + 0.52, 0.16, 0.78, -0.64, 0.38)
        g.b(STR, LX - 0.54, LX + 0.54, 0.50, 0.58, -0.66, 0.40)
        for (dx, L) in ((-0.34, 0.78), (0.0, 0.98), (0.34, 0.78)):
            x = LX + dx
            g.taper(SCL, (x, 0.34, 0.20), (x, 0.22, 0.30 + L), 0.30, 0.40, 0.24, 0.26, up=(0, 1, 0))
            g.b(BEL, x - 0.10, x + 0.10, 0.38, 0.46, 0.40, 0.30 + L * 0.8)
            g.spike(BONE, (x, 0.24, 0.24 + L), (x, 0.02, 0.48 + L), 0.20, 0.18, up=(1, 0, 0))
        g.spike(BONE, (LX + 0.30, 0.30, -0.56), (LX + 0.40, 0.06, -0.98), 0.18, up=(1, 0, 0))
        g.neon(R.at(1), 'S', LX + 0.52, -0.50, 0.20, 0.62, 0.66, t=0.03)
    leg(g, R, thigh=SCL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SCL, chest=SCL, belly=BEL, skip=('abs', 'pecs'))
    # ribbed golden belly plates
    for i, y in enumerate((3.32, 3.50, 3.68)):
        w = 0.74 - i * 0.02
        g.b(BEL, -w, w, y, y + 0.16, 0.44, 0.58 - i * 0.02)
    g.neon(R.at(1), 'F', 0.58, -0.70, 0.70, 3.49, 3.50, t=0.03)
    # scaly pecs with dark tiger stripes
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(SCL, x0, x1, 4.66, 5.62, 0.70, 0.86)
        for k in range(3):
            xc = sx * (0.92 + k * 0.20)
            g.ob(STR, (xc, 5.14, 0.88), (0.05, 0.36, 0.03), rot=(0, 0, sx * 0.35))
        g.neon(R.at(2), 'F', 0.88, x0 + 0.10, x1 - 0.10, 4.70, 4.73, t=0.02)
    # tooth necklace across the collar
    g.st(D, (-1.30, 5.72, 0.74), (1.30, 5.72, 0.74), 0.06, 0.06)
    for k in range(9):
        x = -1.20 + k * 0.30
        if abs(x) < 0.05: continue
        h = 0.30 if abs(x) > 0.5 else 0.22
        tooth(g, (x, 5.70, 0.80), (x * 1.02, 5.70 - h, 0.86), 0.12)
    if R.at(3):                                                                   # fossil centrepiece fang
        tooth(g, (0.0, 5.70, 0.82), (0.0, 5.30, 0.90), 0.18)
        g.b(G, -0.04, 0.04, 5.46, 5.62, 0.88, 0.92)
    # side stripes
    for sx in (-1, 1):
        for y in (4.30, 4.62):
            g.ob(STR, (sx * 1.22, y, 0.0), (0.04, 0.05, 0.40), rot=(0.4, 0, 0))


def head(p, g, R):
    base.neck(g, R)
    # cranium + heavy brow
    g.b(SCL, -0.64, 0.64, 6.42, 7.44, -0.66, 0.40)
    g.b(SCL, -0.52, 0.52, 6.12, 6.44, -0.52, 0.30)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.22, sx * 0.70))
        g.b(STR, x0, x1, 7.36, 7.54, -0.10, 0.56)                                 # brow ridge
    # upper snout (big blocky muzzle) + lower jaw slightly open
    g.taper(SCL, (0.0, 7.08, 0.28), (0.0, 6.96, 1.56), 1.24, 0.64, 0.94, 0.46, up=(0, 1, 0))
    g.taper(SCL, (0.0, 6.38, 0.20), (0.0, 6.24, 1.34), 1.08, 0.30, 0.80, 0.22, up=(0, 1, 0))
    g.b(D, -0.44, 0.44, 6.44, 6.78, 0.30, 1.28)                                   # mouth cavity
    g.b(BEL, -0.38, 0.38, 6.26, 6.36, 0.30, 1.24)                                 # chin scales
    for k in range(6):                                                            # teeth
        z = 0.44 + k * 0.17; w = 0.56 - k * 0.025
        for sx in (-1, 1):
            tooth(g, (sx * w * 0.86, 6.78, z), (sx * w * 0.86, 6.50, z + 0.02), 0.12)
            if k < 5:
                tooth(g, (sx * w * 0.80, 6.38, z + 0.08), (sx * w * 0.80, 6.60, z + 0.08), 0.10)
    tooth(g, (0.0, 6.78, 1.46), (0.0, 6.52, 1.50), 0.13)
    for sx in (-1, 1):                                                            # nostrils
        g.b(D, sx * 0.22 - 0.07, sx * 0.22 + 0.07, 7.16, 7.22, 1.30, 1.44)
    for z in (0.56, 0.90):                                                        # snout stripes
        g.b(STR, -0.56, 0.56, 7.26, 7.30, z, z + 0.12)
    for sx in (-1, 1):                                                            # eyes: side socket + front glint
        g.b(D, sx * 0.62 - 0.04, sx * 0.62 + 0.04, 7.02, 7.26, 0.06, 0.36)
        g.b('Eyes', sx * 0.66 - 0.02, sx * 0.66 + 0.02, 7.06, 7.20, 0.12, 0.30, flat=True)
        g.b('Eyes', sx * 0.42 - 0.12, sx * 0.42 + 0.12, 7.10, 7.22, 0.40, 0.44, flat=True)
    for z in (-0.44, -0.14):                                                      # crown stripes + scutes
        g.b(STR, -0.66, 0.66, 7.16, 7.46, z, z + 0.10)
    scutes(g, [(0.0, 7.44, z) for z in (0.12, -0.18, -0.48)], h=0.20, w=0.22, kind=STR)
    if R.at(3):                                                                   # bone crest horns
        for sx in (-1, 1):
            g.spike(BONE, (sx * 0.44, 7.44, -0.40), (sx * 0.68, 7.86, -0.72), 0.20, 0.20, up=(0, 0, 1))
    g.neon(R.at(1), 'F', 0.40, -0.44, 0.44, 6.18, 6.21, t=0.03)


def arms(p, g, R):
    def upper(g, R):
        for y in (4.46, 4.86):
            g.ob(STR, (2.38, y, 0.0), (0.04, 0.05, 0.36), rot=(0.4, 0, 0))

    def fore(g, R):                                                               # scaly bracer + scute fin
        octcone(g, SCL, 2.09, 0.0, 0.54, 0.64, 2.84, 3.96)
        for y in (2.96, 3.26, 3.56):
            g.b(BEL, 1.76, 2.42, y, y + 0.22, 0.52, 0.64)
        for y in (3.10, 3.50):
            g.ob(STR, (2.70, y, 0.0), (0.04, 0.05, 0.40), rot=(0.4, 0, 0))
        scutes(g, [(2.72, y, -0.10) for y in (3.00, 3.30, 3.60, 3.86)], h=0.30, w=0.24, kind=STR, d=(1, 0.3, 0))
        g.neon(R.at(2), 'F', 0.64, 2.04, 2.14, 2.96, 3.86, t=0.03)

    def fist(g, R):                                                               # 3-claw dino hand
        g.b(SCL, 1.52, 2.66, 2.30, 2.72, -0.50, 0.50)
        g.b(D, 1.50, 2.68, 2.24, 2.32, -0.52, 0.52)
        for z in (-0.32, 0.02, 0.36):
            g.taper(SCL, (2.09, 2.30, z), (2.09, 1.98, z + 0.12), 0.40, 0.26, 0.30, 0.20, up=(1, 0, 0))
            g.spike(BONE, (2.09, 2.04, z + 0.12), (2.09, 1.84, z + 0.40), 0.20, 0.16, up=(1, 0, 0))
        g.taper(SCL, (1.52, 2.44, 0.20), (1.40, 2.20, 0.40), 0.22, 0.22, 0.16, 0.16, up=(0, 1, 0))
        g.spike(BONE, (1.40, 2.22, 0.40), (1.36, 2.04, 0.58), 0.14, up=(0, 1, 0))
    arm(g, R, upper=SCL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SCL, layers=1, skip=('front', 'side', 'crest'))
    ball(g, SCL, (2.10, 6.34, 0.0), (0.80, 0.38, 0.76), n=10)                     # scaly dome
    for k, z in enumerate((-0.48, -0.16, 0.16, 0.48)):
        g.ob(STR, (2.10, 6.58, z), (0.62, 0.05, 0.05), rot=(0, 0, -0.10))
    for k, (x, h) in enumerate(((1.66, 0.44), (2.08, 0.62), (2.50, 0.44))):        # bone spikes on the ridge
        g.spike(BONE, (x + 0.04, 6.64, 0.0), (x + 0.20, 6.64 + h, -0.06), 0.30, 0.24, up=(0, 0, 1))
    if R.at(3):
        g.spike(BONE, (2.80, 6.50, 0.0), (3.20, 6.86, 0.0), 0.26, 0.22, up=(0, 0, 1))
    # hanging fang trophy on the outer side
    g.st(D, (2.92, 6.36, -0.20), (2.98, 6.00, 0.0), 0.05, 0.05)
    g.st(D, (2.92, 6.36, 0.20), (2.98, 6.00, 0.0), 0.05, 0.05)
    tooth(g, (2.98, 6.02, 0.0), (3.02, 5.56, 0.06), 0.20)
    g.neon(R.at(1), 'F', 0.86, 1.60, 2.56, 6.12, 6.16, t=0.03)
    g.neon(R.at(3), 'S', 2.94, -0.30, 0.30, 6.46, 6.50, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=SCL)
    for y in (3.90, 4.40, 4.90):
        g.b(STR, -0.92, 0.92, y, y + 0.12, -1.44, -1.40)
    # heavy tail sweeping down and out to the left side
    pts = [(0.0, 4.60, -1.36), (0.20, 4.20, -1.56), (0.70, 3.86, -1.66), (1.30, 3.72, -1.66), (1.90, 3.74, -1.56)]
    horn(g, SCL, pts, 0.42, 0.10, n=8)
    for i, t in enumerate((0.25, 0.48, 0.70)):
        a = Vector(pts[i + 1]); r = 0.42 - 0.32 * (i + 1) / 4 + 0.02
        ringc(g, STR, tuple(a), r * 0.9, r + 0.02, 0.10, axis='x' if i > 0 else 'y', n=8)
    scutes(g, [pts[1], pts[2], pts[3]], h=0.26, w=0.22, kind=STR)
    # dorsal spine plates up the back
    for k, y in enumerate((4.10, 4.60, 5.10)):
        g.spike(STR if k % 2 else BONE, (0.0, y, -1.42), (0.0, y + 0.44, -1.74), 0.40, 0.08, up=(1, 0, 0))
    g.neon(R.at(2), 'K', -1.44, -0.50, 0.50, 5.28, 5.32, t=0.03)
    if R.at(3):
        horn(g, G, [(0.0, 4.6, -1.62), (0.6, 4.02, -1.86), (1.3, 3.90, -1.84)], 0.04, 0.03, n=4)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    # pterosaur arm: shoulder -> elbow -> wrist -> long finger to the tip
    bone = [(1.10, 5.80), (1.80, 6.90), (2.50, 7.58), (3.40, 6.70)]
    horn(g, SCL, [(x, y, z) for x, y in bone], 0.16, 0.07, n=6)
    ball(g, SCL, (2.50, 7.58, z), 0.14, n=6)
    g.spike(BONE, (2.50, 7.62, z), (2.40, 7.88, z + 0.10), 0.12, up=(0, 0, 1))      # wrist claw
    # membrane: 3 convex scallops from the bone down to the trailing edge
    mem = [((1.10, 5.80), (1.80, 6.90), (1.70, 5.00)), ((1.80, 6.90), (2.50, 7.58), (2.40, 5.30), (1.70, 5.00)),
           ((2.50, 7.58), (3.40, 6.70), (3.10, 5.90), (2.40, 5.30))]
    for i, poly in enumerate(mem):
        g.hull(STR if i % 2 else 'Body', [(x, y, z + s) for (x, y) in poly for s in (-0.03, 0.03)])
    for (a, b) in (((1.80, 6.90), (1.70, 5.00)), ((2.50, 7.58), (2.40, 5.30)), ((2.90, 7.14), (3.10, 5.90))):
        g.st(BEL, (a[0], a[1], z + 0.04), (b[0], b[1], z + 0.04), 0.05, 0.03)
    if R.at(3):
        g.st(G, (2.50, 7.40, z + 0.06), (2.10, 5.60, z + 0.06), 0.03, 0.02)
        g.st(G, (3.00, 6.96, z + 0.06), (2.80, 5.80, z + 0.06), 0.03, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # fossil T-rex skull with glowing eyes
        g.b(BONE, -0.30, 0.30, -0.40, 0.16, -0.36, 0.16)
        g.taper(BONE, (0.0, 0.02, 0.10), (0.0, -0.06, 0.66), 0.56, 0.30, 0.42, 0.22, up=(0, 1, 0))
        g.taper(BONE, (0.0, -0.36, 0.06), (0.0, -0.46, 0.58), 0.50, 0.14, 0.36, 0.10, up=(0, 1, 0))
        g.b(D, -0.20, 0.20, -0.32, -0.18, 0.12, 0.56)
        for k in range(4):
            for sx in (-1, 1):
                g.spike(BONE, (sx * 0.16, -0.18, 0.22 + k * 0.10), (sx * 0.16, -0.32, 0.24 + k * 0.10), 0.06)
        for sx in (-1, 1):
            g.b(D, sx * 0.18 - 0.08, sx * 0.18 + 0.08, -0.06, 0.08, 0.14, 0.20)
            g.b('Glow', sx * 0.18 - 0.05, sx * 0.18 + 0.05, -0.04, 0.06, 0.18, 0.22)
        g.b(STR, -0.32, 0.32, 0.10, 0.18, -0.30, 0.10)
    corebase.crystal(g, R, body=SCL, heart=heart)
