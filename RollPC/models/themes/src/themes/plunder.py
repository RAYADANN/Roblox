# PLUNDER — Kernel components (rank 12, tier 2), Root core (Cube vault holding a tiny treasure chest)
# Read: pirate captain — red coat with gold buttons and cuffs, black tricorne with skull & crossbones (topper
# "tricorne"), eyepatch, gold fringed epaulettes, cuffed buccaneer boots, hook hands, a treasure chest backpack
# spilling gold, and black Jolly Roger sails on wooden masts as wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ball, horn, bezier

THEME = {
    'name': 'plunder', 'core': 'cube',
    'colors': {'Body': (0.68, 0.10, 0.12), 'Body2': (0.98, 0.76, 0.24), 'Body3': (0.50, 0.30, 0.14),
               'Body4': (0.95, 0.92, 0.84), 'Dark': (0.09, 0.08, 0.09), 'Ring1': (0.98, 0.76, 0.24)},
}
RED, GOLD, WOOD, BONE = 'Body', 'Body2', 'Body3', 'Body4'


def skull(g, face, pl, u, v, s, bones=True, sym=False, k=BONE):
    """skull & crossbones on a face ('F' / 'K' / 'S')"""
    def P(a, b, w):
        from lib6 import fp
        return fp(face, pl, u + a * s, v + b * s, w)
    if bones:
        for sg in (-1, 1):
            g.hull(k, [P(-0.55 * sg, -0.55, t) for t in (0, 0.03)] + [P(-0.45 * sg, -0.62, t) for t in (0, 0.03)]
                   + [P(0.55 * sg, 0.05, t) for t in (0, 0.03)] + [P(0.45 * sg, 0.12, t) for t in (0, 0.03)], sym=sym)
            for (a, b) in ((-0.55 * sg, -0.58), (0.52 * sg, 0.10)):
                g.hull(k, [P(a + da, b + db, t) for da in (-0.09, 0.09) for db in (-0.09, 0.09) for t in (0, 0.04)], sym=sym)
    g.hull(k, [P(a, b, t) for a in (-0.34, 0.34) for b in (-0.12, 0.46) for t in (0.02, 0.07)], sym=sym)      # cranium
    g.hull(k, [P(a, b, t) for a in (-0.20, 0.20) for b in (-0.34, -0.10) for t in (0.02, 0.07)], sym=sym)     # jaw
    for a in (-0.15, 0.15):
        g.hull(D, [P(a + da, 0.14 + db, t) for da in (-0.09, 0.09) for db in (-0.08, 0.08) for t in (0.07, 0.09)], sym=sym)


def coin(g, c, r=0.12, axis='y'):
    disc(g, GOLD, c, r, 0.04, axis=axis, n=8)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # tall black boot + flared leather cuff
        octcol(g, D, LX, 0.0, 0.58, 1.10, 1.70)
        octcone(g, WOOD, LX, 0.02, 0.62, 0.78, 1.62, 1.96)
        g.b(GOLD, LX - 0.20, LX + 0.20, 1.28, 1.44, 0.56, 0.62)                       # strap buckle
        g.b(D, LX - 0.10, LX + 0.10, 1.32, 1.40, 0.62, 0.64)
        g.b(WOOD, LX - 0.60, LX + 0.60, 1.32, 1.40, -0.60, 0.56)
        g.neon(R.at(1), 'S', LX + 0.58, -0.30, 0.30, 1.20, 1.23, t=0.03)
        g.neon(R.at(2), 'F', 0.78, LX - 0.30, LX + 0.30, 1.86, 1.89, t=0.03)

    def foot(g, R):                                                               # square-toe boot with gold buckle
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.18, -0.84, 1.16)
        g.b(D, LX - 0.56, LX + 0.56, 0.18, 0.78, -0.76, 0.40)
        g.hull(D, [(LX - 0.54, 0.18, 0.40), (LX + 0.54, 0.18, 0.40), (LX - 0.50, 0.60, 0.40), (LX + 0.50, 0.60, 0.40),
                   (LX - 0.44, 0.18, 1.12), (LX + 0.44, 0.18, 1.12), (LX - 0.40, 0.34, 1.12), (LX + 0.40, 0.34, 1.12)])
        g.b(GOLD, LX - 0.26, LX + 0.26, 0.40, 0.62, 0.52, 0.64)
        g.b(D, LX - 0.14, LX + 0.14, 0.46, 0.56, 0.64, 0.66)
        g.b(WOOD, LX - 0.40, LX + 0.40, 0.0, 0.10, -0.90, -0.60)                       # heel
        g.neon(R.at(1), 'S', LX + 0.56, -0.60, 0.30, 0.34, 0.37, t=0.03)

    def knee(g, R):
        g.b(GOLD, LX - 0.14, LX + 0.14, 1.92, 2.10, 0.74, 0.82)
        if R.at(2):
            g.b(G, LX - 0.06, LX + 0.06, 1.96, 2.06, 0.82, 0.84)

    def thigh(g, R):                                                              # white breeches with a red sash band
        g.b(BONE, LX - 0.60, LX + 0.60, 2.16, 2.66, -0.54, 0.54)
        g.b(RED, LX - 0.62, LX + 0.62, 2.56, 2.70, -0.56, 0.56)
    leg(g, R, thigh=BONE, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)



def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=BONE, skip=('abs', 'pecs'))
    # coat lapels with double gold button rows, black belt with big buckle, ruffled shirt at the collar
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.40))
        g.b(RED, x0, x1, 4.10, 5.70, 0.70, 0.80)
        g.b(GOLD, *sorted((sx * 0.74, sx * 0.82)), 4.10, 5.70, 0.80, 0.83, flat=True)
        for y in (4.40, 4.84, 5.28):
            ball(g, GOLD, (sx * 1.10, y, 0.86), 0.08, n=6)
    g.b(D, -0.90, 0.90, 3.40, 3.66, -0.64, 0.58)
    g.b(GOLD, -0.24, 0.24, 3.36, 3.70, 0.58, 0.64)
    g.b(D, -0.14, 0.14, 3.44, 3.62, 0.64, 0.66)
    for (x, y) in ((-0.20, 5.78), (0.0, 5.70), (0.20, 5.78)):                       # shirt ruffle
        g.b(BONE, x - 0.14, x + 0.14, y - 0.10, y + 0.10, 0.66, 0.84)
    skull(g, 'F', 0.58, 0.0, 3.06, 0.26)
    g.neon(R.at(2), 'F', 0.66, -0.70, 0.70, 3.50, 3.53, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    g.b(BONE, -0.64, 0.64, 6.12, 7.14, -0.58, 0.52)                                # face block
    g.b(D, -0.66, 0.66, 6.12, 6.36, -0.60, 0.54)                                   # beard / jaw
    for x in (-0.48, -0.24, 0.0, 0.24, 0.48):
        g.b(D, x - 0.10, x + 0.10, 6.02, 6.16, 0.36, 0.56)
    g.b(RED, -0.18, 0.18, 6.36, 6.42, 0.52, 0.56)                                   # grin
    g.b(GOLD, 0.06, 0.14, 6.36, 6.42, 0.56, 0.58)                                   # gold tooth
    g.b(D, -0.50, -0.12, 6.62, 6.92, 0.52, 0.58)                                    # eyepatch + strap
    g.st(D, (-0.62, 7.06, 0.40), (0.62, 6.70, 0.56), 0.05, 0.03)
    g.b('Eyes', 0.16, 0.46, 6.70, 6.84, 0.52, 0.56)
    g.b(D, 0.14, 0.48, 6.88, 6.92, 0.52, 0.57)
    # black tricorne: crown + triangular brim with upturned walls + gold trim + skull
    g.b(D, -0.52, 0.52, 7.14, 7.66, -0.44, 0.40)
    g.b(D, -0.42, 0.42, 7.66, 7.78, -0.36, 0.32)
    F, Lb, Rb = Vector((0.0, 7.12, 1.12)), Vector((-1.16, 7.12, -0.66)), Vector((1.16, 7.12, -0.66))
    g.hull(D, [tuple(v + Vector((0, s, 0))) for v in (F, Lb, Rb) for s in (0.0, 0.10)])
    cen = (F + Lb + Rb) / 3
    for (a, b) in ((F, Lb), (Lb, Rb), (Rb, F)):
        ai = a.lerp(cen, 0.26) + Vector((0, 0.66, 0)); bi = b.lerp(cen, 0.26) + Vector((0, 0.66, 0))
        g.hull(D, [tuple(a), tuple(b), tuple(ai), tuple(bi), tuple(a.lerp(cen, 0.12)), tuple(b.lerp(cen, 0.12))])
        g.st(GOLD, tuple(ai + Vector((0, 0.02, 0))), tuple(bi + Vector((0, 0.02, 0))), 0.06, 0.05)
    skull(g, 'F', 0.80, 0.0, 7.44, 0.30, k=BONE)
    if R.at(2):
        horn(g, RED, bezier((0.40, 7.70, -0.30), (0.70, 8.16, -0.40), (0.90, 7.90, -0.80), n=4), 0.10, 0.05, n=6)   # plume


def arms(p, g, R):
    def fore(g, R):                                                               # red sleeve with big gold cuff
        octcol(g, RED, 2.09, 0.0, 0.60, 3.20, 3.96)
        octcol(g, GOLD, 2.09, 0.0, 0.70, 2.84, 3.24)
        for z in (-0.30, 0.0, 0.30):
            ball(g, D, (2.80, 3.04, z), 0.06, n=6)
        g.b(RED, 2.68, 2.76, 3.40, 3.80, -0.30, 0.30)
        if R.at(2):
            g.b(G, 1.70, 2.48, 3.16, 3.20, 0.70, 0.73)

    def fist(g, R):                                                               # lace ruffle + bone hook
        for (x, z) in ((1.70, 0.40), (2.09, 0.48), (2.48, 0.40), (1.70, -0.40), (2.48, -0.40), (2.09, -0.48)):
            g.b(BONE, x - 0.16, x + 0.16, 2.50, 2.72, z - 0.14, z + 0.14)
        octcone(g, D, 2.09, 0.0, 0.40, 0.24, 2.20, 2.52)
        pts = bezier((2.09, 2.24, 0.0), (2.09, 1.60, 0.06), (2.09, 1.98, 0.76), n=6)
        horn(g, BONE, pts, 0.17, 0.06, n=6)
        g.spike(BONE, (2.09, 1.98, 0.70), (2.09, 2.20, 0.64), 0.10, 0.10)
        g.b(GOLD, 2.02, 2.16, 2.14, 2.24, -0.10, 0.10)
    arm(g, R, upper=RED, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=1, skip=('front', 'side', 'crest'))
    # gold epaulette: oval board + fringe of hanging cords
    octcol(g, GOLD, 2.04, 0.0, 0.82, 6.56, 6.74, rz=0.70)
    octcol(g, RED, 2.04, 0.0, 0.54, 6.74, 6.82, rz=0.44)
    ball(g, GOLD, (2.04, 6.88, 0.0), (0.22, 0.10, 0.22), n=8)
    for i in range(9):
        a = -math.pi / 2 + math.pi * i / 8
        x = 2.04 + 0.84 * math.cos(a); z = 0.74 * math.sin(a)
        L = 0.46 + (0.10 if i % 2 else 0.0)
        g.b(GOLD, x - 0.05, x + 0.05, 6.56 - L, 6.58, z - 0.05, z + 0.05)
        ball(g, GOLD, (x, 6.56 - L, z), 0.07, n=6)
    if R.at(2):                                                                   # gold-and-glow anchor badge
        g.b(GOLD, 2.86, 2.92, 6.00, 6.40, -0.04, 0.04)
        g.b(G, 2.92, 2.94, 6.06, 6.34, -0.02, 0.02)
    g.neon(R.at(1), 'F', 0.80, 1.40, 2.80, 6.30, 6.33, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # treasure chest backpack: wooden box, iron bands, gold lock, open lid with coins + a gem
    g.b(WOOD, -0.86, 0.86, 3.70, 5.00, -1.86, -1.38)
    for x in (-0.60, 0.60):
        g.b(D, x - 0.08, x + 0.08, 3.68, 5.02, -1.90, -1.36)
    g.b(D, -0.88, 0.88, 4.94, 5.04, -1.90, -1.36)
    g.b(GOLD, -0.16, 0.16, 4.64, 4.94, -1.94, -1.86)
    g.b(D, -0.05, 0.05, 4.70, 4.82, -1.96, -1.94)
    # open lid tilted back
    g.ob(WOOD, (0.0, 5.48, -1.30), (0.86, 0.06, 0.26), rot=(1.10, 0, 0))
    g.ob(D, (-0.60, 5.48, -1.29), (0.08, 0.07, 0.27), rot=(1.10, 0, 0))
    g.ob(D, (0.60, 5.48, -1.29), (0.08, 0.07, 0.27), rot=(1.10, 0, 0))
    # gold pile
    for (x, y, z) in ((-0.50, 5.10, -1.70), (-0.20, 5.18, -1.62), (0.10, 5.22, -1.68), (0.40, 5.12, -1.62), (0.62, 5.06, -1.72),
                      (-0.32, 5.30, -1.66), (0.24, 5.34, -1.60), (0.0, 5.40, -1.66)):
        coin(g, (x, y, z), 0.13)
    g.hull(G if R.at(1) else RED, [(-0.06, 5.36, -1.66), (0.06, 5.36, -1.66), (0.0, 5.56, -1.66), (0.0, 5.36, -1.58), (0.0, 5.36, -1.74)])
    for (x, y) in ((-0.70, 4.40), (0.70, 4.30)):
        coin(g, (x, y, -1.92), 0.10, axis='z')


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(WOOD, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)
    z = -1.62
    g.st(WOOD, (1.20, 5.60, z), (2.30, 5.60, z), 0.14, 0.14)                         # boom to the mast
    octcol(g, WOOD, 2.30, z, 0.10, 4.30, 7.70)                                       # mast
    for (y, w) in ((7.30, 1.10), (4.70, 1.20)):                                     # yards
        g.b(WOOD, 2.30 - w, 2.30 + w, y - 0.06, y + 0.06, z - 0.06, z + 0.06)
    # billowed black sail (3 slabs bowing backwards)
    for (y0, y1, bz) in ((4.80, 5.60, 0.06), (5.60, 6.40, 0.12), (6.40, 7.22, 0.06)):
        w0 = 1.02 + (0.06 if y0 < 5 else 0); w1 = 1.02
        g.hull(D, [(2.30 + sx * w, y, z - 0.12 - bz * (1 - abs(sx) * 0.4) + s) for sx in (-1, 1) for (y, w) in ((y0, w0), (y1, w1)) for s in (0, -0.05)])
    skull(g, 'K', z - 0.29, 2.30, 6.00, 0.62, k=BONE)
    skull(g, 'F', z + 0.08, 2.30, 6.00, 0.40, bones=False, k=BONE)
    if R.at(2):                                                                   # red pennant on the mast top
        g.hull(RED, [(2.30, 7.62, z - 0.03), (2.30, 7.88, z - 0.03), (2.30, 7.62, z + 0.03), (2.30, 7.88, z + 0.03), (3.10, 7.76, z - 0.03), (3.10, 7.76, z + 0.03)])
        ball(g, GOLD, (2.30, 7.76, z), 0.08, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny treasure chest
        g.b(WOOD, -0.44, 0.44, -0.40, 0.06, -0.30, 0.30)
        g.b(D, -0.46, 0.46, -0.02, 0.06, -0.32, 0.32)
        for x in (-0.30, 0.30):
            g.b(D, x - 0.05, x + 0.05, -0.42, 0.08, -0.32, 0.32)
        g.b(GOLD, -0.08, 0.08, -0.18, 0.00, 0.30, 0.34)
        g.ob(WOOD, (0.0, 0.28, -0.24), (0.44, 0.04, 0.16), rot=(1.20, 0, 0))
        for (x, y) in ((-0.20, 0.12), (0.10, 0.14), (0.26, 0.10), (-0.04, 0.22)):
            disc(g, GOLD, (x, y, 0.02), 0.10, 0.04, axis='y')
        g.hull('Glow', [(-0.08, 0.20, 0.10), (0.08, 0.20, 0.10), (0.0, 0.42, 0.10), (0.0, 0.20, 0.18), (0.0, 0.20, 0.02)])
    corebase.cube(g, R, body=RED, heart=heart)
    g.ring('Ring1', 1.12, 0.08, 0.08, n=8)
