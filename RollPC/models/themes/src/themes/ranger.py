# RANGER — Exploit components (rank 13, tier 2), Zero-Day core (Power Cell with a sheriff star)
# Read: frontier RANGER / cowboy — tan leather, denim, brass sheriff star, red bandana, stetson, spurs, lasso.
# Head = stetson hat (wide brim curled up at the sides, creased crown, star on the band) over a red bandana mask;
# pads = fringed leather pauldrons with a brass-bullet bandolier; legs = fringed chaps + pointed cowboy boots with
# star spurs; forearms = laced leather bracers with a coiled lasso; chest = leather vest over denim, sheriff star,
# big belt buckle; back = bedroll + saddlebags + coiled rope; wings = lever-action rifles with swinging lasso loops.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring
from w4llib import cyl, ringc, ball, horn, rbox, star5, fringe

THEME = {
    'name': 'ranger', 'core': 'cell',
    'colors': {'Body': (0.74, 0.50, 0.28), 'Body2': (0.24, 0.36, 0.60), 'Body3': (0.96, 0.76, 0.28),
               'Body4': (0.78, 0.14, 0.12), 'Dark': (0.21, 0.13, 0.09), 'Ring1': (0.96, 0.76, 0.28), 'Ring2': (0.74, 0.50, 0.28)},
}
LTH, DEN, BRS, BAN = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def sheriff(g, c, r, axis='z', t=0.05, glow=False):
    star5(g, BRS, c, r, t, axis=axis, ri=0.48)
    for k in range(5):
        a = PI / 2 + 2 * PI * k / 5
        x, y, z = c
        if axis == 'z': p = (x + r * 1.02 * math.cos(a), y + r * 1.02 * math.sin(a), z)
        else: p = (x, y + r * 1.02 * math.sin(a), z + r * 1.02 * math.cos(a))
        ball(g, BRS, p, r * 0.13, n=6)
    x, y, z = c
    if axis == 'z':
        g.b(G if glow else D, x - r * 0.18, x + r * 0.18, y - r * 0.18, y + r * 0.18, z, z + t / 2 + 0.03)
    else:
        g.b(G if glow else D, x, x + t / 2 + 0.03, y - r * 0.18, y + r * 0.18, z - r * 0.18, z + r * 0.18)


def coil(g, c, r, axis='x', loops=3, kind=LTH, w=0.06):
    for i in range(loops):
        o = (i - (loops - 1) / 2) * w * 1.6
        cc = (c[0] + (o if axis == 'x' else 0), c[1] + (o if axis == 'y' else 0), c[2] + (o if axis == 'z' else 0))
        ringc(g, kind, cc, r - w, r, w * 1.4, axis=axis, n=10)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                   # leather chaps with fringe
        octcol(g, DEN, LX, 0.0, 0.54, 1.10, 1.86)
        g.b(LTH, LX - 0.40, LX + 0.62, 1.10, 1.86, -0.58, 0.62)
        fringe(g, LTH, -0.50, 0.50, 1.80, 0.60, LX + 0.66, 7, axis='z')
        g.b(BRS, LX + 0.60, LX + 0.66, 1.70, 1.80, -0.08, 0.08)
        g.neon(R.at(2), 'F', 0.62, LX - 0.30, LX + 0.30, 1.30, 1.33, t=0.03)

    def foot(g, R):                                                                   # pointed cowboy boot + spur
        g.b(D, LX - 0.52, LX + 0.52, 0.0, 0.12, -0.70, 0.90)
        g.b(D, LX - 0.46, LX + 0.46, 0.0, 0.30, -0.80, -0.40)                         # heel
        g.b(LTH, LX - 0.50, LX + 0.50, 0.12, 0.78, -0.66, 0.30)
        g.hull(LTH, [(LX + sx * 0.48, 0.12, 0.28) for sx in (-1, 1)] + [(LX + sx * 0.44, 0.52, 0.28) for sx in (-1, 1)]
               + [(LX + sx * 0.10, 0.12, 1.30) for sx in (-1, 1)] + [(LX, 0.26, 1.30)])
        g.b(BRS, LX - 0.06, LX + 0.06, 0.40, 0.72, 0.30, 0.36)                         # stitching
        g.b(D, LX - 0.54, LX + 0.54, 0.66, 0.74, -0.70, 0.32)
        g.b(D, LX - 0.04, LX + 0.04, 0.24, 0.32, -0.82, -1.00)                         # spur shank
        star5(g, BRS, (LX, 0.28, -1.06), 0.16, 0.04, axis='x', ri=0.40, n=6)
        g.neon(R.at(1), 'S', LX + 0.50, -0.50, 0.20, 0.40, 0.43, t=0.03)

    def knee(g, R):
        disc(g, BRS, (LX, 2.00, 0.52), 0.20, 0.06, axis='z', n=8)
        g.b(D, LX - 0.08, LX + 0.08, 1.92, 2.08, 0.55, 0.58)

    def thigh(g, R):                                                                  # holster on the outer thigh
        g.b(D, LX - 0.60, LX + 0.60, 2.60, 2.70, -0.56, 0.56)
        g.b(LTH, LX + 0.58, LX + 0.74, 2.10, 2.66, -0.22, 0.26)
        g.b(D, LX + 0.62, LX + 0.80, 2.50, 2.86, -0.10, 0.12)                          # revolver grip
        g.b(BRS, LX + 0.72, LX + 0.76, 2.34, 2.42, -0.20, 0.24)
    leg(g, R, thigh=DEN, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=DEN, chest=LTH, belly=DEN, skip=('pecs',))
    for sx in (-1, 1):                                                                # leather vest panels
        g.b(LTH, *sorted((sx * 0.72, sx * 1.48)), 3.96, 5.66, 0.62, 0.74)
        fringe(g, LTH, *sorted((sx * 0.76, sx * 1.44)), 3.98, 0.24, 0.72, 5)
        g.b(D, *sorted((sx * 0.72, sx * 0.80)), 3.96, 5.66, 0.74, 0.78)
    sheriff(g, (1.10, 5.20, 0.76), 0.30, glow=R.at(2))
    g.b(BRS, -1.10, -0.86, 5.30, 5.40, 0.74, 0.78)                                    # pocket flap stitch
    # gun belt with a big buckle + bullet loops
    g.b(D, -1.06, 1.06, 3.04, 3.30, -0.66, 0.68)
    g.b(BRS, -0.26, 0.26, 2.98, 3.36, 0.68, 0.76)
    g.b(D, -0.14, 0.14, 3.10, 3.24, 0.76, 0.78)
    for i in range(6):
        x = 0.38 + i * 0.11
        g.b(BRS, x, x + 0.06, 3.08, 3.26, 0.68, 0.72, sym=True)
    g.neon(R.at(1), 'F', 0.74, 0.80, 1.40, 4.72, 4.75, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, DEN, -0.64, 0.64, 6.12, 7.16, -0.60, 0.58, c=0.12)
    g.b(D, -0.54, 0.54, 6.72, 6.94, 0.56, 0.64)                                       # shaded visor
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.14, sx * 0.40)), 6.76, 6.90, 0.62, 0.68)
    # red bandana over the lower face (folded triangle)
    g.b(BAN, -0.68, 0.68, 6.42, 6.66, -0.64, 0.64)
    g.hull(BAN, [(-0.66, 6.66, 0.64), (0.66, 6.66, 0.64), (0.0, 6.08, 0.72), (-0.66, 6.66, 0.70), (0.66, 6.66, 0.70), (0.0, 6.12, 0.76)])
    for (x, y) in ((-0.30, 6.54), (0.24, 6.38), (0.0, 6.56)):
        g.b(DEN, x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.72, 0.76)
    # stetson: brim with curled-up sides + creased crown + band with star
    g.hull(LTH, [(1.20 * math.cos(a), 7.12, 1.06 * math.sin(a)) for a in [i * PI / 6 for i in range(12)]]
           + [(1.20 * math.cos(a), 7.20, 1.06 * math.sin(a)) for a in [i * PI / 6 for i in range(12)]])
    for sx in (-1, 1):
        g.hull(LTH, [(sx * 0.90, 7.16, z) for z in (-0.66, 0.66)] + [(sx * 1.36, 7.56, z) for z in (-0.46, 0.46)]
               + [(sx * 0.90, 7.24, z) for z in (-0.66, 0.66)] + [(sx * 1.30, 7.62, z) for z in (-0.46, 0.46)])
    rbox(g, LTH, -0.62, 0.62, 7.18, 8.08, -0.54, 0.54, c=0.18)
    g.b(D, -0.10, 0.10, 7.94, 8.12, -0.40, 0.40)                                      # centre crease
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.40, sx * 0.50)), 7.70, 7.90, -0.20, 0.30)              # pinch dents
    octcol(g, D, 0.0, 0.0, 0.66, 7.20, 7.38, rz=0.58)
    sheriff(g, (0.0, 7.30, 0.60), 0.17, glow=R.at(2))
    g.neon(R.at(1), 'F', 0.58, -0.40, 0.40, 7.00, 7.03, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                                  # laced leather bracer + coiled lasso
        octcol(g, LTH, 2.09, 0.0, 0.62, 2.84, 3.96)
        for i in range(4):
            y = 3.00 + i * 0.24
            g.ob(D, (2.09, y, 0.64), (0.26, 0.025, 0.02), rot=(0, 0, 0.35))
            g.ob(D, (2.09, y + 0.10, 0.64), (0.26, 0.025, 0.02), rot=(0, 0, -0.35))
        coil(g, (2.78, 3.40, 0.0), 0.44, axis='x', loops=3, kind=BRS, w=0.06)
        g.neon(R.at(2), 'S', 2.70, -0.06, 0.06, 3.00, 3.80, t=0.03)

    def upper(g, R):                                                                  # rolled denim sleeve
        g.b(DEN, 1.56, 2.40, 4.90, 5.06, -0.46, 0.46)
        g.b(DEN, 1.58, 2.38, 4.40, 4.56, -0.46, 0.46)

    def fist(g, R):
        block_fist(g, R, shell=LTH, knuckle=D, palm=D)
    arm(g, R, upper=LTH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=LTH, layers=1, skip=('front', 'side', 'crest', 'back'))
    rbox(g, LTH, 1.24, 2.94, 6.30, 6.74, -0.82, 0.82, c=0.12)
    fringe(g, LTH, -0.74, 0.74, 5.70, 0.46, 2.96, 9, axis='z')                       # outer fringe
    fringe(g, LTH, 1.40, 2.80, 5.70, 0.30, 0.84, 6)
    # brass bullet bandolier across the pad
    g.b(D, 1.30, 2.90, 6.74, 6.86, -0.20, 0.20)
    for i in range(7):
        x = 1.40 + i * 0.22
        cyl(g, BRS, (x, 6.94, 0.0), 0.06, 0.20, axis='y', n=6)
        ball(g, D if not R.at(2) else G, (x, 7.06, 0.0), 0.05, n=6) if i % 3 == 1 else None
    sheriff(g, (2.96, 6.46, 0.0), 0.20, axis='x', glow=R.at(2))
    g.neon(R.at(1), 'F', 0.82, 1.40, 2.66, 6.40, 6.43, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=LTH)
    # bedroll across the top, saddlebags at the sides, a coiled rope in the middle
    cyl(g, BAN, (0.0, 5.62, -1.30), 0.30, 2.10, axis='x', n=10)
    for x in (-0.86, 0.86):
        ringc(g, D, (x, 5.62, -1.30), 0.29, 0.34, 0.08, axis='x', n=10)
    for x in (-0.40, 0.0, 0.40):
        ringc(g, 'Body3', (x, 5.62, -1.30), 0.29, 0.32, 0.05, axis='x', n=10)
    for sx in (-1, 1):
        rbox(g, LTH, *sorted((sx * 0.50, sx * 1.12)), 3.70, 4.80, -1.80, -1.38, c=0.10)
        g.b(LTH, *sorted((sx * 0.48, sx * 1.14)), 4.40, 4.86, -1.84, -1.36)
        g.b(BRS, *sorted((sx * 0.76, sx * 0.86)), 4.30, 4.46, -1.86, -1.82)
        fringe(g, LTH, *sorted((sx * 0.52, sx * 1.10)), 3.72, 0.24, -1.82, 4)
    coil(g, (0.0, 4.50, -1.56), 0.40, axis='z', loops=3, kind=BRS, w=0.07)
    if R.at(2):
        sheriff(g, (0.0, 4.50, -1.70), 0.14, glow=True)
    g.neon(R.at(1), 'K', -1.38, -0.30, 0.30, 3.80, 3.83, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.74
    for (a, b, sc) in (((1.10, 5.30), (3.10, 7.50), 1.0), ((1.10, 5.00), (3.20, 5.74), 0.85)):
        a3 = Vector((a[0], a[1], z)); b3 = Vector((b[0], b[1], z)); d = (b3 - a3).normalized(); L = (b3 - a3).length
        g.taper(LTH, tuple(a3), tuple(a3 + d * L * 0.32), 0.34 * sc, 0.14, 0.22 * sc, 0.14)       # stock
        g.taper(BRS, tuple(a3 + d * L * 0.32), tuple(a3 + d * L * 0.46), 0.24 * sc, 0.16, 0.22 * sc, 0.16)   # receiver
        g.taper(D, tuple(a3 + d * L * 0.46), tuple(b3), 0.09, 0.09, 0.08, 0.08)                     # barrel
        g.taper(LTH, tuple(a3 + d * L * 0.48), tuple(a3 + d * L * 0.78), 0.12, 0.12, 0.10, 0.10)    # fore-end
        nn = Vector((-d.y, d.x, 0))
        lv = a3 + d * L * 0.36 - nn * 0.18
        ringc(g, D, tuple(lv), 0.06, 0.10, 0.04, axis='z', n=6)                                       # lever loop
    coil(g, (2.66, 6.46, z - 0.10), 0.44, axis='z', loops=2, kind=BRS, w=0.06)                       # swinging lasso
    horn(g, BRS, [(2.28, 6.28, z - 0.10), (2.10, 6.00, z - 0.10), (1.70, 5.90, z - 0.08)], 0.05, 0.05, n=5)
    rbox(g, LTH, 0.90, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)
    if R.at(2):
        star5(g, G, (2.66, 6.46, z - 0.12), 0.14, 0.04)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                  # sheriff star in the charge window
        g.f(D, 'F', 0.56, -0.50, 0.50, -0.76, 0.48, 0, 0.04, flat=True)
        sheriff(g, (0.0, -0.14, 0.64), 0.44, glow=True, t=0.08)
    corebase.cell(g, R, body=LTH, heart=heart)
