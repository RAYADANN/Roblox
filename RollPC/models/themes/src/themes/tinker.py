# TINKER — Encrypted components (rank 8, tier 1), Hacked core (Gyro around a spinning brass cog)
# Read: steampunk tinkerer — polished brass, copper pipes, leather straps, steel bolts, steam. Head = riveted
# boiler dome with round goggles and a copper smokestack puffing steam (topper "cheminee"); pads = big upright
# brass cogs; legs = exposed steam pistons on heavy riveted boots; forearms = copper pressure tanks with gauges,
# hands hold a wrench; back = horizontal boiler with valves; wings = ornithopter frames with leather canvas.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'tinker', 'core': 'gyro',
    'colors': {'Body': (0.82, 0.62, 0.26), 'Body2': (0.74, 0.38, 0.20), 'Body3': (0.36, 0.22, 0.13),
               'Body4': (0.66, 0.68, 0.70), 'Dark': (0.12, 0.10, 0.09), 'Ring1': (0.82, 0.62, 0.26), 'Ring2': (0.74, 0.38, 0.20)},
}
BRS, COP, LTH, STL = 'Body', 'Body2', 'Body3', 'Body4'


def cog(g, kind, c, r, t, axis='z', n=8, hub=STL, tooth=0.16):
    """gear: disc + n square teeth + hub, facing axis"""
    disc(g, kind, c, r, t, axis=axis, n=2 * n)
    for i in range(n):
        a = 2 * math.pi * i / n
        u, v = (r + tooth / 2) * math.cos(a), (r + tooth / 2) * math.sin(a)
        if axis == 'z':
            g.ob(kind, (c[0] + u, c[1] + v, c[2]), (tooth / 2, tooth * 0.55, t / 2), rot=(0, 0, a))
        elif axis == 'x':
            g.ob(kind, (c[0], c[1] + v, c[2] + u), (t / 2, tooth * 0.55, tooth / 2), rot=(-a, 0, 0))
        else:
            g.ob(kind, (c[0] + u, c[1], c[2] + v), (tooth / 2, t / 2, tooth * 0.55), rot=(0, -a, 0))
    disc(g, hub, c, r * 0.32, t + 0.06, axis=axis, n=8)


def gauge(g, c, r, axis='z'):
    """pressure gauge: brass rim, cream face, needle"""
    x, y, z = c
    disc(g, BRS, c, r, 0.10, axis=axis, n=10)
    if axis == 'z':
        disc(g, STL, (x, y, z + 0.05), r * 0.78, 0.02, axis='z', n=10)
        g.st(D, (x, y, z + 0.07), (x + r * 0.5, y + r * 0.45, z + 0.07), 0.04, 0.02)
    else:
        sx = 1 if axis == 'x' else 0
        disc(g, STL, (x + 0.05, y, z), r * 0.78, 0.02, axis='x', n=10)
        g.st(D, (x + 0.07, y, z), (x + 0.07, y + r * 0.45, z + r * 0.5), 0.04, 0.02, up=(1, 0, 0))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # leather strapped brass thigh
        g.b(BRS, LX - 0.60, LX + 0.60, 2.16, 2.70, -0.54, 0.54)
        for y in (2.26, 2.52):
            g.b(LTH, LX - 0.63, LX + 0.63, y, y + 0.10, -0.57, 0.57)
            g.b(STL, LX + 0.10, LX + 0.26, y - 0.02, y + 0.12, 0.57, 0.60)

    def shin(g, R):                                                               # exposed steam piston
        g.b(D, LX - 0.40, LX + 0.40, 1.10, 1.86, -0.40, 0.10)
        octcol(g, COP, LX, 0.24, 0.26, 1.50, 1.86)                                 # cylinder
        octcol(g, STL, LX, 0.24, 0.10, 1.10, 1.52)                                 # rod
        octcol(g, BRS, LX, 0.24, 0.30, 1.44, 1.52)
        octcol(g, BRS, LX, 0.24, 0.28, 1.80, 1.88)
        for sx in (-1, 1):                                                        # side guard plates
            g.b(BRS, LX + sx * 0.44 - 0.06, LX + sx * 0.44 + 0.06, 1.10, 1.86, -0.50, 0.30)
        g.rivets(STL, 'S', LX + 0.50, -0.40, 0.20, 1.76, 3, sz=0.07)
        cog(g, BRS, (LX + 0.54, 1.30, -0.16), 0.20, 0.08, axis='x', n=6, tooth=0.10)
        g.neon(R.at(1), 'F', 0.54, LX - 0.04, LX + 0.04, 1.54, 1.80, t=0.03)

    def foot(g, R):                                                               # heavy riveted boot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.16, -0.80, 1.10)
        g.b(LTH, LX - 0.56, LX + 0.56, 0.16, 0.78, -0.72, 0.46)
        g.hull(BRS, [(LX - 0.54, 0.16, 0.46), (LX + 0.54, 0.16, 0.46), (LX - 0.50, 0.58, 0.46), (LX + 0.50, 0.58, 0.46),
                     (LX - 0.46, 0.16, 1.06), (LX + 0.46, 0.16, 1.06), (LX - 0.40, 0.36, 1.06), (LX + 0.40, 0.36, 1.06)])
        g.rivets(STL, 'F', 1.06, LX - 0.40, LX + 0.40, 0.26, 4, sz=0.07, t=0.03)
        g.b(STL, LX - 0.60, LX + 0.60, 0.50, 0.60, -0.74, 0.48)
        g.neon(R.at(1), 'S', LX + 0.56, -0.50, 0.30, 0.34, 0.37, t=0.03)
    leg(g, R, thigh=BRS, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=BRS, chest=BRS, belly=COP, skip=('abs', 'pecs'))
    # leather apron belly with tool pockets
    g.b(LTH, -0.80, 0.80, 3.30, 3.96, 0.44, 0.54)
    for x in (-0.44, 0.0, 0.44):
        g.b(LTH, x - 0.16, x + 0.16, 3.36, 3.66, 0.54, 0.60)
    g.b(STL, -0.50, -0.38, 3.60, 3.94, 0.56, 0.62)                                # screwdriver
    g.b(COP, 0.38, 0.50, 3.60, 3.86, 0.56, 0.62)
    # riveted brass chest plates with copper pipes
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(BRS, x0, x1, 4.64, 5.64, 0.70, 0.82)
        g.rivets(STL, 'F', 0.82, x0 + 0.08, x1 - 0.08, 5.54, 4, sz=0.07, t=0.03)
        g.rivets(STL, 'F', 0.82, x0 + 0.08, x1 - 0.08, 4.74, 4, sz=0.07, t=0.03)
        horn(g, COP, [(sx * 0.80, 5.10, 0.90), (sx * 1.20, 5.10, 0.90), (sx * 1.40, 4.90, 0.80)], 0.07, 0.07, n=6)
    gauge(g, (0.0, 5.50, 0.74), 0.20)
    # leather braces
    for sx in (-1, 1):
        g.b(LTH, sx * 0.62 - 0.08, sx * 0.62 + 0.08, 3.96, 5.76, 0.70, 0.76)


def head(p, g, R):
    base.neck(g, R)
    octcol(g, BRS, 0.0, -0.04, 0.72, 6.12, 7.04, rz=0.62)                         # boiler drum
    octcone(g, BRS, 0.0, -0.04, 0.72, 0.44, 7.04, 7.38)                           # dome
    for y in (6.20, 6.98):
        octcol(g, COP, 0.0, -0.04, 0.76, y, y + 0.08, rz=0.66)
    g.rivets(STL, 'F', 0.62, -0.50, 0.50, 7.02, 6, sz=0.06, t=0.03)
    # goggles
    g.b(LTH, -0.78, 0.78, 6.58, 6.76, -0.30, 0.64)
    for sx in (-1, 1):
        cyl(g, BRS, (sx * 0.30, 6.68, 0.66), 0.25, 0.20, axis='z', n=10)
        disc(g, 'Eyes', (sx * 0.30, 6.68, 0.77), 0.18, 0.03, axis='z', n=10)
        g.b(D, sx * 0.30 - 0.18, sx * 0.30 + 0.18, 6.67, 6.69, 0.785, 0.80, flat=True)
    # mouth grille
    for x in (-0.24, -0.08, 0.08, 0.24):
        g.b(D, x - 0.04, x + 0.04, 6.26, 6.44, 0.60, 0.66)
    # copper smokestack (topper) with flared rim + steam puffs
    octcol(g, COP, 0.0, -0.10, 0.24, 7.30, 7.78)
    octcol(g, BRS, 0.0, -0.10, 0.27, 7.46, 7.54)
    octcone(g, COP, 0.0, -0.10, 0.26, 0.38, 7.76, 7.92)
    octcol(g, D, 0.0, -0.10, 0.26, 7.92, 7.94)
    for (x, y, r) in ((0.06, 8.04, 0.16), (0.32, 8.06, 0.13), (0.54, 8.08, 0.10)):
        ball(g, G if R.at(1) else STL, (x, y, -0.10), (r, min(r, 0.12), r), n=6)
    g.neon(R.at(1), 'F', 0.66, -0.56, 0.56, 6.12, 6.15, t=0.03)


def arms(p, g, R):
    def fore(g, R):                                                               # copper pressure tank + gauge
        octcol(g, COP, 2.09, 0.0, 0.62, 2.88, 3.92)
        for y in (2.96, 3.80):
            octcol(g, BRS, 2.09, 0.0, 0.66, y - 0.05, y + 0.05)
        gauge(g, (2.72, 3.40, 0.0), 0.22, axis='x')
        horn(g, BRS, [(1.80, 3.80, 0.56), (1.80, 3.40, 0.72), (1.90, 3.00, 0.62)], 0.06, 0.06, n=6)
        g.neon(R.at(1), 'F', 0.64, 2.04, 2.14, 3.00, 3.80, t=0.03)

    def fist(g, R):                                                               # fist holding a big wrench
        block_fist(g, R, shell=LTH, knuckle=BRS)
        g.b(STL, 2.00, 2.20, 2.10, 2.32, 0.20, 1.30)                               # handle held forward
        g.b(LTH, 1.98, 2.22, 2.08, 2.34, 0.70, 1.00)                               # leather grip
        g.b(STL, 1.86, 2.34, 2.02, 2.40, 1.30, 1.54)                               # head
        g.b(STL, 1.88, 2.32, 1.90, 2.06, 1.54, 1.86)                               # lower jaw
        g.b(STL, 1.88, 2.32, 2.36, 2.50, 1.54, 1.80)                               # upper jaw
        g.b(BRS, 2.34, 2.40, 2.12, 2.30, 1.34, 1.50)                               # adjuster screw
    arm(g, R, upper=BRS, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=BRS, layers=1, skip=('front', 'side', 'crest'))
    g.b(LTH, 1.30, 2.76, 6.40, 6.52, -0.64, 0.64)
    cog(g, BRS, (2.06, 7.00, 0.0), 0.50, 0.16, axis='z', n=8, tooth=0.18)          # big upright cog
    cog(g, COP, (2.70, 6.66, 0.14), 0.24, 0.12, axis='z', n=6, tooth=0.12)         # small meshing cog
    g.b(D, 1.92, 2.20, 6.48, 6.62, -0.10, 0.10)
    gauge(g, (2.90, 6.02, 0.0), 0.20, axis='x')
    g.rivets(STL, 'F', 0.76, 1.40, 2.70, 6.00, 5, sz=0.07, t=0.03)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.70, 5.80, 5.84, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=BRS)
    # horizontal copper boiler with brass bands, valves and twin exhaust stacks
    cyl(g, COP, (0.0, 4.56, -1.80), 0.56, 1.90, axis='x', n=10)
    for x in (-0.70, 0.0, 0.70):
        cyl(g, BRS, (x, 4.56, -1.80), 0.60, 0.10, axis='x', n=10)
    disc(g, BRS, (0.98, 4.56, -1.80), 0.40, 0.06, axis='x', n=10)
    disc(g, BRS, (-0.98, 4.56, -1.80), 0.40, 0.06, axis='x', n=10)
    for sx in (-1, 1):
        octcol(g, D, sx * 0.40, -1.80, 0.12, 5.06, 5.70)
        octcone(g, COP, sx * 0.40, -1.80, 0.13, 0.20, 5.62, 5.82)
    cyl(g, STL, (0.0, 5.18, -1.80), 0.08, 0.20, axis='y', n=6)                     # valve wheel
    ringc(g, LTH, (0.0, 5.30, -1.80), 0.14, 0.22, 0.04, axis='y', n=8)
    g.neon(R.at(1), 'K', -2.36, -0.30, 0.30, 4.50, 4.62, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(BRS, 0.86, 1.24, 5.30, 6.20, -1.86, -1.56)
    cog(g, COP, (1.20, 6.00, z - 0.14), 0.22, 0.08, axis='z', n=6, tooth=0.10)
    # brass ribs fanning out from the hinge, leather canvas between them
    tips = [(3.30, 7.70), (3.56, 6.70), (3.30, 5.60), (2.70, 4.80)]
    root = (1.20, 6.00)
    for i, (x, y) in enumerate(tips):
        g.st(BRS, (root[0], root[1], z), (x, y, z), 0.09, 0.09)
        ball(g, STL, (x, y, z), 0.07, n=6)
    for i in range(3):
        (x0, y0), (x1, y1) = tips[i], tips[i + 1]
        g.hull(LTH if i % 2 == 0 else COP, [(root[0] + 0.3 * (x0 - root[0]), root[1] + 0.3 * (y0 - root[1]), z + s) for s in (-0.03, 0.03)]
               + [(x0, y0, z + s) for s in (-0.03, 0.03)] + [(x1, y1, z + s) for s in (-0.03, 0.03)]
               + [(root[0] + 0.3 * (x1 - root[0]), root[1] + 0.3 * (y1 - root[1]), z + s) for s in (-0.03, 0.03)])
    if R.at(1):
        g.st(G, (1.60, 6.10, z + 0.05), (3.20, 6.80, z + 0.05), 0.03, 0.02)
    squeeze_x(p, 1.2, 3.40)                                                       # wing width budget (<= 4.3 raw)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # brass cog with glowing hub
        cog(g, BRS, (0.0, 0.0, 0.0), 0.34, 0.14, axis='z', n=8, hub='Glow', tooth=0.14)
    corebase.gyro(g, R, body=BRS, heart=heart)
    corebase.gyro_rings(g, R)
