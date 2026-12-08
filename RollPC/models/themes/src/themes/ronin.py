# RONIN — Blackout components (rank 25, tier 3), Blackout core (Crystal shrine: spirit flame, katana-guard rings)
# Read: crimson + black lacquer samurai armour, gold crescent maedate on a kabuto, menpo mask, lamellar plates,
# big o-sode shoulder plates, kusazuri skirt, wrist katanas, crossed katanas on the back, katana-fan wings.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'ronin', 'core': 'crystal',
    'colors': {'Body': (0.62, 0.07, 0.09), 'Body2': (0.96, 0.74, 0.26), 'Body3': (0.78, 0.80, 0.86),
               'Body4': (0.18, 0.16, 0.40), 'Dark': (0.05, 0.05, 0.07), 'Ring1': (0.96, 0.74, 0.26), 'Ring2': (0.78, 0.80, 0.86)},
}
RED, GOLD, STEEL, CORD = 'Body', 'Body2', 'Body3', 'Body4'


def lamellar(g, face, pl, u0, u1, v0, v1, rows, kind=RED, t=0.08, lace=True, sym=False):
    """stack of overlapping horizontal plates with dark gaps and gold lacing knots"""
    h = (v1 - v0) / rows
    for i in range(rows):
        a = v0 + i * h
        g.f(kind, face, pl, u0, u1, a + 0.03, a + h, 0, t + 0.02 * (rows - i) / rows, sym=sym)
        g.f(D, face, pl, u0, u1, a, a + 0.03, 0, t * 0.6, sym=sym, flat=True)
        if lace:
            for k in range(2):
                u = u0 + (u1 - u0) * (0.25 + 0.5 * k)
                g.f(GOLD, face, pl, u - 0.03, u + 0.03, a + h * 0.35, a + h * 0.65, 0, t + 0.04, sym=sym, flat=True)


def katana(g, hilt, tip, w=0.13, edge=False, saya=None):
    """hilt end -> blade tip; saya = scabbard kind (sheathed)"""
    a, b = Vector(hilt), Vector(tip); d = (b - a); L = d.length; dn = d.normalized()
    g.taper(CORD, tuple(a), tuple(a + dn * 0.42), w * 0.9, w * 0.8, w * 0.9, w * 0.8)            # tsuka
    g.taper(GOLD, tuple(a - dn * 0.04), tuple(a + dn * 0.02), w * 1.0, w * 1.0, w * 0.9, w * 0.9)  # kashira
    g.taper(GOLD, tuple(a + dn * 0.42), tuple(a + dn * 0.48), w * 2.4, w * 2.4, w * 2.0, w * 2.0)  # tsuba
    if saya:
        g.taper(saya, tuple(a + dn * 0.48), tuple(b), w * 1.1, w * 1.1, w * 0.85, w * 0.7)
        g.taper(GOLD, tuple(b - dn * 0.10), tuple(b), w * 1.15, w * 1.15, w * 0.9, w * 0.75)
    else:
        g.taper(STEEL, tuple(a + dn * 0.48), tuple(b), w, w * 0.3, w * 0.75, w * 0.35)
        if edge:
            g.taper(G, tuple(a + dn * 0.56), tuple(b - dn * 0.08), w * 0.25, w * 0.1, w * 0.9, w * 0.45)


def legs(p, g, R):
    def tabi(g, R):
        g.b(GOLD, LX - 0.66, LX + 0.66, 0.20, 0.30, -0.90, 1.30)                      # straw sole
        g.b(D, LX - 0.60, LX + 0.60, 0.30, 0.80, -0.86, 1.10)
        g.b(D, LX - 0.56, LX - 0.06, 0.30, 0.60, 1.10, 1.36)                           # split toe
        g.b(D, LX + 0.02, LX + 0.56, 0.30, 0.56, 1.10, 1.30)
        g.st(CORD, (LX - 0.56, 0.62, 0.90), (LX + 0.56, 0.48, 0.90), 0.08, 0.06)
    base.legs(g, R, shell=RED, plate=STEEL, foot=tabi, skip=('shinplate',))
    # suneate: vertical steel splints with gold hinges
    for k in range(4):
        x = LX - 0.42 + k * 0.28
        g.b(STEEL, x - 0.10, x + 0.10, 1.12, 1.88, 0.60, 0.74)
        g.b(GOLD, x - 0.06, x + 0.06, 1.30, 1.38, 0.74, 0.78)
        g.b(GOLD, x - 0.06, x + 0.06, 1.64, 1.72, 0.74, 0.78)
    g.neon(R.at(3), 'F', 0.74, LX - 0.50, LX + 0.50, 1.10, 1.14)
    # haidate: lamellar thigh guard
    lamellar(g, 'F', 0.64, LX - 0.58, LX + 0.58, 2.14, 2.80, 4)
    lamellar(g, 'S', LX + 0.66, -0.50, 0.50, 2.16, 2.76, 3, t=0.06)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=D, skip=('pecs', 'abs'))
    # do: lamellar chest plates around the bay
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.46))
        g.b(RED, x0, x1, 4.62, 5.70, 0.70, 0.80)
        lamellar(g, 'F', 0.80, x0, x1, 4.62, 5.70, 4)
    lamellar(g, 'F', 0.45, -0.80, 0.80, 3.30, 3.96, 3, kind=D, t=0.06)
    # gold kamon on the bay top + gold bay frame
    g.b(GOLD, -0.76, 0.76, 5.30, 5.38, 0.70, 0.78)
    g.b(GOLD, 0.70, 0.78, 3.98, 5.38, 0.70, 0.78, sym=True)
    # kusazuri: hanging skirt plates
    for (x, w_) in ((-0.70, 0.36), (0.0, 0.30), (0.70, 0.36)):
        g.b(RED, x - w_, x + w_, 2.28, 3.10, 0.66, 0.78)
        for y in (2.50, 2.72, 2.94):
            g.b(D, x - w_, x + w_, y, y + 0.03, 0.78, 0.80, flat=True)
        g.b(GOLD, x - 0.05, x + 0.05, 2.36, 3.02, 0.78, 0.82, flat=True)
    g.b(RED, 0.96, 1.10, 2.30, 3.10, -0.50, 0.50, sym=True)
    g.b(CORD, -1.06, 1.06, 3.08, 3.26, -0.66, 0.70)                              # obi sash
    g.b(CORD, 0.30, 0.56, 2.86, 3.30, 0.70, 0.78)
    g.neon(R.at(3), 'F', 0.80, -0.70, 0.70, 3.04, 3.08)


def head(p, g, R):
    base.neck(g, R)
    # menpo face mask
    g.b(D, -0.58, 0.58, 6.12, 6.98, -0.48, 0.58)
    g.b(RED, -0.50, 0.50, 6.14, 6.50, 0.56, 0.66)                                 # lacquered mask lower half
    for x in (-0.30, -0.10, 0.10, 0.30):
        g.b(D, x - 0.03, x + 0.03, 6.18, 6.40, 0.66, 0.68, flat=True)
    g.st(GOLD, (-0.06, 6.52, 0.68), (-0.40, 6.44, 0.66), 0.08, 0.05)              # mustache
    g.st(GOLD, (0.06, 6.52, 0.68), (0.40, 6.44, 0.66), 0.08, 0.05)
    g.st('Eyes', (0.10, 6.72, 0.60), (0.46, 6.82, 0.60), 0.13, 0.08)
    g.st('Eyes', (-0.10, 6.72, 0.60), (-0.46, 6.82, 0.60), 0.13, 0.08)
    # kabuto bowl
    g.b(RED, -0.74, 0.74, 6.96, 7.26, -0.74, 0.66)
    g.b(RED, -0.62, 0.62, 7.26, 7.48, -0.62, 0.54)
    g.b(RED, -0.42, 0.42, 7.48, 7.62, -0.42, 0.36)
    g.b(GOLD, -0.12, 0.12, 7.62, 7.70, -0.12, 0.12)
    for x in (-0.48, -0.24, 0.0, 0.24, 0.48):
        g.b(D, x - 0.025, x + 0.025, 7.00, 7.50, 0.56, 0.70, flat=True)
        g.b(GOLD, x - 0.04, x + 0.04, 7.30, 7.38, 0.56, 0.68, flat=True)
    g.b(GOLD, -0.78, 0.78, 6.94, 7.02, -0.78, 0.70)                                # brim
    # shikoro: flaring neck guard layers (sides + back)
    for i in range(3):
        y1 = 6.96 - i * 0.22; y0 = y1 - 0.24; o = 0.78 + i * 0.10
        g.b(RED, o - 0.10, o + 0.02, y0, y1, -0.86 - i * 0.08, 0.30 - i * 0.06)
        g.b(RED, -o - 0.02, -o + 0.10, y0, y1, -0.86 - i * 0.08, 0.30 - i * 0.06)
        g.b(RED, -o, o, y0, y1, -0.90 - i * 0.10, -0.76 - i * 0.10)
        g.b(D, -o - 0.02, o + 0.02, y0, y0 + 0.03, -0.92 - i * 0.10, 0.30 - i * 0.06, flat=True)
    for sx in (-1, 1):                                                             # fukigaeshi
        g.b(RED, sx * 0.78 - 0.14, sx * 0.78 + 0.14, 6.70, 7.08, 0.30, 0.62)
        g.b(GOLD, sx * 0.78 - 0.16, sx * 0.78 + 0.16, 6.66, 6.72, 0.28, 0.64)
    # golden crescent maedate + crest
    for sx in (-1, 1):
        g.st(GOLD, (sx * 0.10, 7.30, 0.74), (sx * 0.62, 7.78, 0.78), 0.20, 0.08)
        g.st(GOLD, (sx * 0.60, 7.74, 0.78), (sx * 0.92, 8.18, 0.70), 0.14, 0.07)
    g.b(D, -0.16, 0.16, 7.10, 7.42, 0.66, 0.78)
    g.b(G if R.at(2) else A, -0.10, 0.10, 7.16, 7.36, 0.78, 0.82)


def arms(p, g, R):
    base.arms(g, R, shell=RED, gaunt=D)
    lamellar(g, 'S', 2.40, -0.40, 0.40, 4.32, 5.06, 3, t=0.06)                    # kote upper sleeve
    g.f(GOLD, 'F', 0.62, 1.46, 2.72, 3.86, 3.94, 0, 0.08)
    katana(g, (2.96, 4.20, -0.70), (2.96, 2.00, 1.36), w=0.18, edge=R.at(3))        # wrist katana


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=2)
    # o-sode: big lamellar plate hanging off the outer side
    g.b(RED, 2.86, 3.06, 4.62, 6.60, -0.78, 0.78)
    lamellar(g, 'S', 3.06, -0.76, 0.76, 4.62, 6.56, 6, t=0.06)
    g.f(GOLD, 'S', 3.12, -0.20, 0.20, 5.98, 6.38, 0, 0.06)                          # kamon
    g.f(D, 'S', 3.18, -0.10, 0.10, 6.08, 6.28, 0, 0.04)
    g.b(GOLD, 2.84, 3.10, 6.56, 6.66, -0.82, 0.82)
    g.neon(R.at(3), 'S', 3.12, -0.76, 0.76, 4.64, 4.68)
    g.st(CORD, (2.60, 6.70, 0.40), (3.00, 6.40, 0.70), 0.08, 0.06)
    g.st(CORD, (2.60, 6.70, -0.40), (3.00, 6.40, -0.70), 0.08, 0.06)


def reactor(p, g, R):
    base.reactor(g, R, shell=D)
    lamellar(g, 'K', -1.40, -0.80, 0.80, 3.70, 5.30, 4, kind=RED)
    # crossed katanas on the back (sheathed)
    katana(g, (-0.90, 6.70, -1.62), (1.10, 3.40, -1.60), w=0.15, saya=D)
    katana(g, (0.90, 6.70, -1.70), (-1.10, 3.40, -1.68), w=0.15, saya=RED)
    g.b(GOLD, -0.20, 0.20, 4.60, 5.00, -1.80, -1.40)


def wings(p, g, R):
    base.wing_root(g, R)
    # fan of katana blades
    for (ang, L) in ((0.15, 2.4), (0.55, 2.5), (0.95, 2.4), (1.32, 2.1)):
        d = Vector((math.cos(ang), math.sin(ang), 0))
        a = Vector((1.10, 5.66, -1.78))
        katana(g, tuple(a), tuple(a + d * L), w=0.24, edge=R.at(3))
    g.b(RED, 0.90, 1.34, 5.36, 5.98, -1.94, -1.56)                                 # lacquered fan hub
    g.b(GOLD, 0.96, 1.28, 5.44, 5.90, -1.98, -1.94)
    g.b(D, 1.04, 1.20, 5.52, 5.82, -2.02, -1.98)


def core(p, g, R):
    import corebase
    def flame(g, R):
        g.hull(G, gem(0.40, 1.20, -0.72, -0.26, 0.38, rot=0.0))
        g.hull(GOLD, [(x, y, z) for y in (-0.80, -0.70) for (x, z) in ((-0.50, -0.50), (0.50, -0.50), (0.50, 0.50), (-0.50, 0.50))])
    from cores7 import gem
    corebase.crystal(g, R, body=RED, heart=flame)
    # gold crescent on top + katana-guard rings
    g.st(GOLD, (0.0, 1.26, 0.0), (0.46, 1.52, 0.0), 0.12, 0.08); g.st(GOLD, (0.0, 1.26, 0.0), (-0.46, 1.52, 0.0), 0.12, 0.08)
    g.ring('Ring1', 1.12, 0.10, 0.10, n=8, nodes=0.07)
    g.ring('Ring2', 0.86, 0.06, 0.06, n=8, nodes=0.05, rot=math.pi / 8)
