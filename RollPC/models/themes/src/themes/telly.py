# TELLY — Cracked components (rank 6, tier 1), Supercharged core (Cube vault holding a tiny glowing TV)
# Read: retro CRT television — walnut wood cabinet, cream bezels, dark glass screens, chrome knobs, test-pattern
# colour bars. Head = CRT TV with a pixel face on the screen + rabbit-ear antennas (topper "antennes"); pads =
# big chrome channel dials; legs = splayed mid-century TV-stand legs with chrome ferrules; forearms = speaker
# cabinets, hands hold a remote; back = VHS cassette + coiled cable; wings = rooftop Yagi aerials.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier, pix

THEME = {
    'name': 'telly', 'core': 'cube',
    'colors': {'Body': (0.52, 0.30, 0.16), 'Body2': (0.92, 0.86, 0.72), 'Body3': (0.14, 0.27, 0.30),
               'Body4': (0.80, 0.82, 0.86), 'Dark': (0.10, 0.09, 0.09), 'Ring1': (0.80, 0.82, 0.86)},
}
WOOD, CRM, GLS, CHR = 'Body', 'Body2', 'Body3', 'Body4'
BARS = (CRM, CHR, GLS, A, WOOD, D)


def knob(g, c, r, axis='z', grip=True):
    """chrome knob with grip ridges and a pointer, facing +axis"""
    x, y, z = c
    cyl(g, CHR, c, r, 0.12, axis=axis, n=10)
    if axis == 'z':
        cyl(g, D, (x, y, z + 0.08), r * 0.70, 0.06, axis='z', n=10)
        g.b(CHR, x - 0.03, x + 0.03, y, y + r * 0.68, z + 0.10, z + 0.13, flat=True)
    else:
        cyl(g, D, (x + 0.08, y, z), r * 0.70, 0.06, axis='x', n=10)
        g.b(CHR, x + 0.10, x + 0.13, y, y + r * 0.68, z - 0.03, z + 0.03, flat=True)


def grille(g, face, pl, u0, u1, v0, v1, n, sym=False):
    g.f(CRM, face, pl, u0, u1, v0, v1, 0, 0.04, sym=sym)
    dv = (v1 - v0) / n
    for i in range(n):
        v = v0 + dv * (i + 0.3)
        g.f(D, face, pl, u0 + 0.06, u1 - 0.06, v, v + dv * 0.4, 0.04, 0.05, sym=sym, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # wooden cabinet thigh
        g.b(WOOD, LX - 0.60, LX + 0.60, 2.16, 2.70, -0.54, 0.54)
        g.b(CRM, LX - 0.46, LX + 0.46, 2.24, 2.62, 0.54, 0.60)
        for k, x in enumerate((LX - 0.24, LX, LX + 0.24)):                        # colour-bar strip
            g.b(BARS[k], x - 0.12, x + 0.12, 2.30, 2.56, 0.60, 0.64)

    def shin(g, R):                                                               # splayed tapered TV-stand leg
        g.taper(WOOD, (LX, 1.90, 0.0), (LX + 0.10, 1.06, 0.06), 0.80, 0.80, 0.50, 0.50, up=(0, 0, 1))
        g.b(D, LX - 0.42, LX + 0.42, 1.80, 1.88, -0.42, 0.42)
        g.b(CHR, LX - 0.30, LX + 0.34, 1.06, 1.22, -0.30, 0.34)                    # chrome ferrule
        g.neon(R.at(1), 'F', 0.42, LX - 0.06, LX + 0.06, 1.30, 1.74, t=0.03)

    def foot(g, R):                                                               # rounded cream base with chrome toe cap
        g.b(D, LX - 0.58, LX + 0.58, 0.0, 0.12, -0.70, 0.86)
        g.b(CRM, LX - 0.54, LX + 0.54, 0.12, 0.70, -0.62, 0.62)
        g.hull(CRM, [(LX - 0.52, 0.12, 0.62), (LX + 0.52, 0.12, 0.62), (LX - 0.46, 0.56, 0.62), (LX + 0.46, 0.56, 0.62),
                     (LX - 0.46, 0.12, 0.94), (LX + 0.46, 0.12, 0.94), (LX - 0.40, 0.32, 0.94), (LX + 0.40, 0.32, 0.94)])
        g.b(CHR, LX - 0.48, LX + 0.48, 0.12, 0.26, 0.86, 1.00)
        g.b(WOOD, LX - 0.56, LX + 0.56, 0.46, 0.54, -0.64, 0.64)
        g.neon(R.at(1), 'S', LX + 0.54, -0.40, 0.40, 0.30, 0.34, t=0.03)
    leg(g, R, thigh=WOOD, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WOOD, chest=WOOD, belly=CRM, skip=('abs', 'pecs'))
    # speaker grilles on the pecs
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(WOOD, x0, x1, 4.64, 5.64, 0.70, 0.80)
        grille(g, 'F', 0.80, x0 + 0.06, x1 - 0.06, 4.72, 5.56, 5)
    # test-pattern colour bars across the belly
    for k in range(6):
        x = -0.78 + k * 0.26
        g.b(BARS[k], x, x + 0.26, 3.36, 3.92, 0.44, 0.56)
    g.neon(R.at(1), 'F', 0.56, -0.78, 0.78, 3.30, 3.34, t=0.03)
    # control strip with knobs + button row under the collar
    g.b(CRM, -0.62, 0.62, 5.30, 5.70, 0.70, 0.78)
    knob(g, (-0.36, 5.50, 0.80), 0.15)
    knob(g, (0.36, 5.50, 0.80), 0.15)
    for x in (-0.10, 0.10):
        g.b(D, x - 0.06, x + 0.06, 5.44, 5.56, 0.78, 0.84)
    g.neon(R.at(1), 'F', 0.84, -0.04, 0.04, 5.46, 5.54, t=0.02, kind='Glow')


def head(p, g, R):
    base.neck(g, R)
    # wooden cabinet
    g.b(WOOD, -0.92, 0.92, 6.12, 7.44, -0.60, 0.50)
    g.b(D, -0.88, 0.88, 6.10, 6.18, -0.62, 0.52)
    g.b(WOOD, -0.60, 0.60, 6.24, 7.10, -0.86, -0.60)                              # CRT bulge at the back
    g.b(D, -0.40, 0.40, 6.40, 6.90, -0.92, -0.86)
    # cream bezel + bulging glass screen (left) + knob column (right)
    g.b(CRM, -0.86, 0.42, 6.18, 7.38, 0.50, 0.58)
    g.hull(GLS, [(-0.78, 6.26, 0.58), (0.34, 6.26, 0.58), (-0.78, 7.30, 0.58), (0.34, 7.30, 0.58),
                 (-0.68, 6.34, 0.68), (0.24, 6.34, 0.68), (-0.68, 7.22, 0.68), (0.24, 7.22, 0.68)])
    for y in (6.42, 6.62, 6.82, 7.02):                                            # scanlines
        g.b(D, -0.66, 0.22, y, y + 0.02, 0.68, 0.69, flat=True)
    # pixel face on the screen
    eye = 'Eyes'
    pix(g, ['X...X', 'X...X', '.....', 'X...X', '.XXX.'], 'F', 0.68, -0.55, 7.12, 0.14, 0.02, {'X': eye})
    g.b(CRM, 0.42, 0.86, 6.18, 7.38, 0.50, 0.54)
    knob(g, (0.64, 7.10, 0.54), 0.15)
    knob(g, (0.64, 6.76, 0.54), 0.12)
    for y in (6.30, 6.40, 6.50):
        g.b(D, 0.48, 0.74, y, y + 0.05, 0.54, 0.57, flat=True)
    # rabbit-ear antennas (topper)
    g.b(D, -0.30, 0.30, 7.44, 7.54, -0.30, 0.10)
    ball(g, CHR, (0.0, 7.60, -0.10), (0.24, 0.10, 0.20), n=8)
    for sx in (-1, 1):
        g.st(CHR, (sx * 0.06, 7.64, -0.10), (sx * 0.86, 8.10, -0.20), 0.06, 0.06)
        ball(g, G if R.at(1) else CHR, (sx * 0.88, 8.12, -0.20), 0.08, n=6)
    g.neon(R.at(1), 'S', 0.86, -0.40, 0.40, 6.60, 6.64, t=0.03, sym=True)


def arms(p, g, R):
    def fore(g, R):                                                               # wooden speaker cabinet
        g.b(WOOD, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        g.b(D, 1.40, 2.78, 3.90, 3.96, -0.64, 0.64)
        grille(g, 'S', 2.74, -0.48, 0.48, 2.96, 3.82, 5)
        g.b(CRM, 1.56, 2.62, 2.96, 3.84, 0.62, 0.68)
        knob(g, (2.09, 3.56, 0.68), 0.14)
        g.neon(R.at(1), 'F', 0.70, 1.70, 2.48, 3.10, 3.14, t=0.03)

    def fist(g, R):                                                               # fist clutching a TV remote
        block_fist(g, R, shell=CRM, knuckle=WOOD)
        g.b(D, 1.90, 2.28, 1.70, 2.80, 0.66, 0.84)
        for (y, k) in ((2.62, A), (2.48, GLS), (2.34, CRM)):
            g.b(k, 1.98, 2.20, y, y + 0.08, 0.84, 0.88)
        g.b('Glow' if R.at(1) else CHR, 2.04, 2.14, 2.70, 2.76, 0.84, 0.88)
    arm(g, R, upper=WOOD, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WOOD, layers=1, skip=('front', 'side', 'crest'))
    # big chrome channel dial on top of each pad, facing up, with numbers ring
    cyl(g, CRM, (2.04, 6.54, 0.0), 0.80, 0.16, axis='y', n=12)
    cyl(g, CHR, (2.04, 6.72, 0.0), 0.62, 0.24, axis='y', n=12)
    for k in range(12):                                                           # grip ridges
        a = 2 * math.pi * k / 12
        g.ob(D, (2.04 + 0.63 * math.cos(a), 6.72, 0.63 * math.sin(a)), (0.04, 0.11, 0.06), rot=(0, -a, 0))
    cyl(g, D, (2.04, 6.88, 0.0), 0.40, 0.08, axis='y', n=10)
    g.b(CHR, 2.00, 2.08, 6.88, 6.98, 0.0, 0.48)                                   # pointer
    for k in range(6):                                                            # channel ticks on the cream ring
        a = math.pi * (0.1 + k / 5 * 0.8)
        g.b(D, 2.04 + 0.72 * math.cos(a) - 0.03, 2.04 + 0.72 * math.cos(a) + 0.03, 6.62, 6.64, 0.72 * math.sin(a) - 0.03,
            0.72 * math.sin(a) + 0.03, flat=True)
    # side: colour bars
    for k in range(5):
        z = -0.60 + k * 0.24
        g.b(BARS[k], 2.84, 2.90, 5.80, 6.30, z, z + 0.24)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.70, 5.98, 6.02, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=WOOD)
    # VHS cassette backpack
    g.b(D, -0.92, 0.92, 3.86, 5.10, -1.80, -1.40)
    g.b(CRM, -0.62, 0.62, 4.70, 5.00, -1.82, -1.80)                               # label
    g.b(A, -0.58, 0.58, 4.86, 4.92, -1.84, -1.82, flat=True)
    g.b(GLS, -0.56, 0.56, 4.04, 4.56, -1.82, -1.80)                               # tape window
    for x in (-0.34, 0.34):
        ringc(g, CRM, (x, 4.30, -1.82), 0.10, 0.20, 0.04, axis='z', n=8)
        for a in (0.0, 1.05, 2.10):
            g.ob(CRM, (x, 4.30, -1.83), (0.10, 0.02, 0.01), rot=(0, 0, a))
    g.neon(R.at(1), 'K', -1.84, -0.08, 0.08, 4.20, 4.40, t=0.02)
    # coiled power cable + plug
    pts = [(0.92, 4.00, -1.50)] + [(1.04 + 0.12 * math.cos(t), 3.90 - 0.05 * t, -1.50 + 0.12 * math.sin(t)) for t in [i * 0.9 for i in range(10)]]
    horn(g, D, pts, 0.05, 0.05, n=4)
    g.b(CHR, 1.00, 1.18, 3.20, 3.40, -1.60, -1.42)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.62
    g.b(WOOD, 0.88, 1.24, 5.30, 6.10, -1.86, -1.56)                               # mast clamp
    g.st(CHR, (1.10, 5.70, z - 0.10), (3.50, 7.30, z - 0.10), 0.13, 0.13)          # boom
    for k in range(6):                                                            # Yagi elements, shrinking outwards
        t = 0.12 + k * 0.16
        cx, cy = 1.10 + 2.40 * t, 5.70 + 1.60 * t
        L = 0.70 - k * 0.08
        g.st(CHR, (cx - 0.30 * L, cy + 0.45 * L, z - 0.10), (cx + 0.30 * L, cy - 0.45 * L, z - 0.10), 0.07, 0.07)
        g.b(D, cx - 0.05, cx + 0.05, cy - 0.05, cy + 0.05, z - 0.18, z - 0.02)
    ball(g, G if R.at(1) else CHR, (3.52, 7.32, z - 0.10), 0.09, n=6)
    g.b(CRM, 1.50, 1.80, 5.84, 6.10, z - 0.20, z)                                 # balun box
    squeeze_x(p, 1.2, 3.40)                                                       # wing width budget (<= 4.3 raw)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny CRT TV
        g.b(WOOD, -0.46, 0.46, -0.42, 0.28, -0.30, 0.30)
        g.b(CRM, -0.40, 0.18, -0.36, 0.22, 0.30, 0.34)
        g.b('Glow', -0.34, 0.12, -0.30, 0.16, 0.34, 0.37)
        for y in (0.06, -0.12):
            g.b(CHR, 0.24, 0.38, y - 0.06, y + 0.06, 0.30, 0.36)
        for sx in (-1, 1):
            g.st(CHR, (sx * 0.04, 0.28, 0.0), (sx * 0.34, 0.62, 0.0), 0.04, 0.04)
    corebase.cube(g, R, body=WOOD, heart=heart)
    g.ring('Ring1', 1.12, 0.08, 0.08, n=8)
