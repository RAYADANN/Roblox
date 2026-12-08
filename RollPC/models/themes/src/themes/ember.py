# EMBER — Root components (rank 10, tier 1), Overflow core (Fusion reactor with a fire heart)
# Read: living lava-rock / coal golem — charcoal plates split by red-hot cracks, flame-hair crown, coal braziers on the
# shoulders, furnace backpack with chimney, flame-tongue wings. Flames are PAINT (orange/yellow), glow = rarity neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone
from w3elib import cyl, ringc, ball, flame

THEME = {
    'name': 'ember', 'core': 'reactor',
    'colors': {'Body': (0.86, 0.20, 0.06), 'Body2': (1.00, 0.50, 0.06), 'Body3': (0.25, 0.19, 0.17),
               'Body4': (1.00, 0.86, 0.28), 'Dark': (0.08, 0.06, 0.06), 'Ring1': (1.00, 0.50, 0.06)},
}
RED, ORA, COAL, YEL = 'Body', 'Body2', 'Body3', 'Body4'
FL = (RED, ORA, YEL)


def crack(g, pts, face, w=0.07, t=0.03, kind=RED):
    """zig-zag hot crack on a face: pts are (u, v) pairs, face F/K/S/N with plane value face[1]"""
    f, pl = face
    from lib6 import fp
    P = [fp(f, pl, u, v, t / 2) for (u, v) in pts]
    up = (0, 0, 1) if f in 'FK' else (1, 0, 0)
    for a, b in zip(P[:-1], P[1:]):
        g.st(kind, a, b, w, t, up=up)


def coals(g, cx, cy, cz, r, n=5, seed=0):
    for i in range(n):
        a = (i * 2.4 + seed) % (2 * math.pi); rr = r * (0.25 + 0.6 * ((i * 37 + seed * 11) % 10) / 10)
        x, z = cx + rr * math.cos(a), cz + rr * math.sin(a); s = 0.10 + 0.04 * (i % 3)
        g.ob(COAL if i % 2 else RED, (x, cy + s * 0.6, z), (s, s * 0.8, s), rot=(0.3 * i, 0.7 * i, 0.2 * i))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, COAL, LX, 0.0, 0.62, 1.10, 1.86)
        crack(g, [(LX - 0.34, 1.84), (LX - 0.10, 1.60), (LX - 0.24, 1.40), (LX + 0.08, 1.14)], ('F', 0.62))
        crack(g, [(LX + 0.30, 1.80), (LX + 0.18, 1.56)], ('F', 0.62), w=0.05)
        crack(g, [(-0.40, 1.80), (-0.10, 1.52), (0.30, 1.30)], ('S', LX + 0.62))
        g.neon(R.at(1), 'F', 0.66, LX - 0.06, LX + 0.06, 1.20, 1.76, t=0.03)
        flame(g, (LX + 0.56, 1.40, -0.10), 0.66, 0.46, lean=(0.20, -0.25))        # flame licking off the calf
        if R.at(1):
            flame(g, (LX - 0.56, 1.50, -0.20), 0.46, 0.34, lean=(-0.20, -0.25))

    def foot(g, R):                                                                # chunky lava-rock boot
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.18, -0.96, 1.22)
        g.b(ORA, LX - 0.70, LX + 0.70, 0.12, 0.20, -0.98, 1.24)                     # molten sole rim
        g.b(COAL, LX - 0.62, LX + 0.62, 0.20, 0.76, -0.84, 1.00)
        g.ob(COAL, (LX - 0.30, 0.38, 1.06), (0.26, 0.18, 0.22), rot=(0, 0.25, 0))  # rock toes
        g.ob(COAL, (LX + 0.28, 0.36, 1.10), (0.24, 0.16, 0.24), rot=(0, -0.3, 0.1))
        crack(g, [(LX - 0.50, 0.68), (LX - 0.20, 0.46), (LX + 0.10, 0.62), (LX + 0.48, 0.30)], ('F', 1.00))
        g.b(RED, LX - 0.50, LX + 0.50, 0.20, 0.30, 1.00, 1.04, flat=True)

    def thigh(g, R):
        crack(g, [(LX - 0.40, 2.72), (LX - 0.12, 2.46), (LX + 0.20, 2.58), (LX + 0.42, 2.26)], ('F', 0.60))

    def knee(g, R):
        g.b(COAL, LX - 0.42, LX + 0.42, 1.76, 2.24, 0.46, 0.76)
        g.b(ORA, LX - 0.28, LX + 0.28, 1.86, 2.14, 0.76, 0.84)
        g.b(YEL, LX - 0.12, LX + 0.12, 1.92, 2.08, 0.84, 0.88)
    leg(g, R, thigh=COAL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=COAL, chest=RED, belly=COAL)
    crack(g, [(-1.10, 4.04), (-0.86, 4.40), (-1.02, 4.80), (-0.78, 5.20), (-0.96, 5.70)], ('F', 0.70))
    crack(g, [(1.06, 5.70), (0.84, 5.30), (1.10, 4.90)], ('F', 0.70))
    crack(g, [(-0.60, 3.32), (-0.30, 3.60), (0.10, 3.40), (0.50, 3.70)], ('F', 0.58), w=0.06)
    for sx in (-1, 1):                                                             # flames from the belt
        flame(g, (sx * 0.92, 3.18, 0.30), 0.60, 0.44, lean=(sx * 0.25, 0.10))
    flame(g, (0.0, 5.80, 0.30), 0.34, 0.46, lean=(0, 0.05))                       # collar ember
    g.b(ORA, -1.18, 1.18, 3.94, 4.02, -0.84, 0.66)
    g.neon(R.at(1), 'F', 0.84, -1.10, -0.96, 4.90, 5.30, t=0.03)
    g.neon(R.at(1), 'F', 0.84, 0.96, 1.10, 4.90, 5.30, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(COAL, -0.74, 0.74, 6.12, 7.22, -0.64, 0.60)
    g.b(COAL, -0.62, 0.62, 7.22, 7.34, -0.54, 0.50)
    g.b(D, -0.78, 0.78, 6.06, 6.16, -0.66, 0.62)
    # angry brow + eyes
    g.ob(D, (0.34, 7.00, 0.64), (0.30, 0.07, 0.06), rot=(0, 0, 0.30))
    g.ob(D, (-0.34, 7.00, 0.64), (0.30, 0.07, 0.06), rot=(0, 0, -0.30))
    g.b('Eyes', 0.14, 0.52, 6.74, 6.90, 0.60, 0.66); g.b('Eyes', -0.52, -0.14, 6.74, 6.90, 0.60, 0.66)
    # furnace mouth: grate over molten glow
    g.b(D, -0.46, 0.46, 6.24, 6.56, 0.60, 0.64)
    g.b(ORA, -0.40, 0.40, 6.28, 6.52, 0.62, 0.66)
    for x in (-0.30, -0.10, 0.10, 0.30):
        g.b(D, x - 0.035, x + 0.035, 6.24, 6.56, 0.64, 0.70)
    crack(g, [(-0.10, 6.20), (0.20, 6.40), (0.0, 6.70), (0.30, 7.00)], ('S', 0.74))
    crack(g, [(0.20, 6.30), (-0.10, 6.70), (0.10, 7.10)], ('N', -0.74))
    # flame-hair crown (leans back)
    for (x, h, w, lx, z) in ((-0.46, 0.66, 0.56, -0.30, -0.20), (0.46, 0.70, 0.56, 0.30, -0.20),
                             (0.0, 0.92, 0.86, 0.0, 0.0)):
        flame(g, (x, 7.26, z), h, w, lean=(lx, -0.30), licks=False)
    if R.at(1):
        for sx in (-1, 1):
            flame(g, (sx * 0.74, 6.90, -0.20), 0.46, 0.36, lean=(sx * 0.50, -0.20))   # side sideburn flames


def arms(p, g, R):
    def fore(g, R):
        octcol(g, COAL, 2.09, 0.0, 0.64, 2.84, 3.96, rz=0.62)
        crack(g, [(1.66, 3.90), (1.94, 3.60), (1.80, 3.30), (2.20, 3.00)], ('F', 0.62))
        crack(g, [(2.40, 3.86), (2.30, 3.50)], ('F', 0.62), w=0.05)
        crack(g, [(0.40, 3.90), (0.0, 3.50), (0.30, 3.10), (-0.20, 2.90)], ('S', 2.73))
        g.b(ORA, 1.42, 2.76, 2.86, 2.96, -0.64, 0.64)                               # molten cuff ring
        flame(g, (2.60, 3.50, -0.40), 0.80, 0.54, lean=(0.40, -0.70))              # flames trailing back
        flame(g, (2.40, 3.10, -0.50), 0.60, 0.42, lean=(0.25, -0.70))
        g.neon(R.at(1), 'S', 2.76, -0.04, 0.04, 3.00, 3.80, t=0.03)

    def upper(g, R):
        crack(g, [(0.36, 5.00), (0.10, 4.70), (0.30, 4.40)], ('S', 2.36), w=0.06)

    def fist(g, R):
        block_fist(g, R, shell=COAL, knuckle=ORA, palm=D)
    arm(g, R, upper=COAL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=COAL, layers=1, skip=('crest', 'front'))
    crack(g, [(1.30, 6.30), (1.70, 6.00), (2.10, 6.24), (2.70, 5.90)], ('F', 0.76))
    # iron brazier bowl full of coals with one big flame
    cx, cz = 2.06, 0.0
    octcone(g, D, cx, cz, 0.50, 0.74, 6.50, 6.90)
    octcol(g, RED, cx, cz, 0.66, 6.86, 6.92)
    for k in range(4):                                                             # bowl rivet lugs
        a = math.pi / 4 + k * math.pi / 2
        g.b(ORA, cx + 0.70 * math.cos(a) - 0.06, cx + 0.70 * math.cos(a) + 0.06, 6.70, 6.84,
            cz + 0.70 * math.sin(a) - 0.06, cz + 0.70 * math.sin(a) + 0.06)
    coals(g, cx, 6.86, cz, 0.50, n=6, seed=1)
    flame(g, (cx, 6.84, cz), 0.74, 0.92, lean=(0.08, -0.12))
    if R.at(1):
        flame(g, (cx + 0.46, 6.84, cz - 0.20), 0.50, 0.40, lean=(0.30, -0.10), licks=False)


def reactor(p, g, R):
    base.reactor(g, R, shell=COAL)
    zb = -1.40
    # furnace door with glowing grate
    g.b(D, -0.62, 0.62, 3.76, 4.90, zb - 0.08, zb)
    g.b(ORA, -0.50, 0.50, 3.86, 4.62, zb - 0.10, zb - 0.06)
    g.b(YEL, -0.30, 0.30, 3.90, 4.20, zb - 0.12, zb - 0.08)
    for x in (-0.36, -0.12, 0.12, 0.36):
        g.b(D, x - 0.04, x + 0.04, 3.86, 4.62, zb - 0.16, zb - 0.10)
    g.b(RED, -0.56, 0.56, 4.70, 4.84, zb - 0.14, zb - 0.06)
    # chimney pipe with flame
    cyl(g, D, (0.52, 5.60, -1.50), 0.20, 1.10, n=8)
    cyl(g, COAL, (0.52, 6.18, -1.50), 0.26, 0.12, n=8)
    flame(g, (0.52, 6.22, -1.50), 0.56, 0.52, lean=(0.10, -0.20), face=-1)
    for y in (4.96, 5.24):
        g.b(RED, -0.92, 0.10, y, y + 0.08, zb - 0.06, zb)
    g.neon(R.at(1), 'K', zb - 0.08, -0.60, -0.10, 5.10, 5.14, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(COAL, 0.88, 1.36, 5.20, 6.20, -1.86, -1.54)
    g.b(RED, 0.86, 1.38, 5.60, 5.70, -1.88, -1.52)
    # fanned flame tongues (flat-ish in XY)
    for (bx_, by, h, w, lx, ly) in ((1.20, 5.80, 1.90, 0.92, 0.80, 0.0), (1.20, 5.40, 1.60, 0.80, 1.00, -0.10),
                                     (1.20, 5.10, 1.10, 0.66, 1.20, -0.30)):
        flame(g, (bx_, by, -1.72), h, w, lean=(lx, ly), d=0.30, face=-1)
    if R.at(1):
        flame(g, (1.10, 6.00, -1.84), 1.70, 0.62, lean=(0.40, 0.0), d=0.24, licks=False, face=-1)


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.hull(D, __import__('cores7').octprism(-0.80, -0.62, 0.44, 0.44))
        coals(g, 0.0, -0.64, 0.0, 0.30, n=5, seed=2)
        flame(g, (0.0, -0.62, 0.0), 1.36, 0.70, kinds=(RED, ORA, YEL))
    corebase.reactor(g, R, body=COAL, heart=heart)
    corebase.reactor_ring(g, R)
