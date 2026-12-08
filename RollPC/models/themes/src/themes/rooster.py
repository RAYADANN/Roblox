# ROOSTER — Blackhat components (rank 14, tier 2), Kernel core (Crystal pedestal with a tiny rooster head + comb)
# Read: farmyard rooster — cream-white plumage, fire-red comb & wattles, golden-orange hackles, emerald-black sickle tail.
# Head = rooster head with tall 5-point comb, yellow beak, hanging wattles; pads = drooping golden hackle-feather capes;
# legs = feathered thighs over scaly yellow shanks with spurs and 4 clawed toes; forearms = feather-fringed bracers with
# talon hands; back = tall arched sickle tail fan; wings = folded barred wing feathers.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc
from w5mlib import cyl, ringc, ball, horn, bezier, leaf3

THEME = {
    'name': 'rooster', 'core': 'crystal',
    'colors': {'Body': (0.97, 0.94, 0.86), 'Body2': (0.88, 0.10, 0.10), 'Body3': (0.98, 0.62, 0.14),
               'Body4': (0.06, 0.34, 0.28), 'Dark': (0.16, 0.12, 0.10), 'Ring1': (0.98, 0.62, 0.14), 'Ring2': (0.88, 0.10, 0.10)},
}
WH, RED, GOLD, TAIL = 'Body', 'Body2', 'Body3', 'Body4'


def fea(g, a, b, w, nrm, kind=WH, t=0.05, cup=0.0):
    leaf3(g, kind, a, b, w, t=t, nrm=nrm, pw=0.6, cup=cup)


def comb(g, x, y0, z0, z1, n, h, kind=RED, w=0.10):
    """serrated comb: n rounded lobes along z on top of y0"""
    for k in range(n):
        f = k / max(1, n - 1)
        z = z0 + (z1 - z0) * f
        hh = h * (0.70 + 0.30 * math.sin(math.pi * f))
        g.taper(kind, (x, y0 - 0.04, z), (x, y0 + hh, z - 0.04), 0.20, w, 0.10, w * 0.8, up=(1, 0, 0))
        ball(g, kind, (x, y0 + hh, z - 0.04), (w * 0.55, 0.08, 0.09), n=6)
    g.b(kind, x - w / 2, x + w / 2, y0 - 0.06, y0 + h * 0.45, min(z0, z1) - 0.06, max(z0, z1) + 0.06)


def toes(g, cx, y, cz, kind=GOLD, claw=D, L=0.56):
    for ang in (-0.50, 0.0, 0.50):
        d = Vector((math.sin(ang), 0, math.cos(ang)))
        a = Vector((cx, y, cz)); b = a + d * L
        g.taper(kind, tuple(a), tuple(b), 0.18, 0.16, 0.12, 0.12, up=(0, 1, 0))
        g.spike(claw, tuple(b), tuple(b + d * 0.18 + Vector((0, -0.08, 0))), 0.12, 0.10, up=(0, 1, 0))
    g.taper(kind, (cx, y, cz), (cx, y, cz - 0.40), 0.16, 0.14, 0.12, 0.12, up=(0, 1, 0))
    g.spike(claw, (cx, y, cz - 0.40), (cx, y - 0.06, cz - 0.56), 0.10, up=(0, 1, 0))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # fluffy feather "trousers"
        for k in range(7):
            a = -0.9 + k * math.pi * 1.4 / 6
            d = Vector((math.sin(a), 0, math.cos(a)))
            p0 = Vector((LX, 2.60, 0.0)) + d * 0.58; p1 = Vector((LX, 1.96, 0.0)) + d * 0.70
            fea(g, tuple(p0), tuple(p1), 0.18, tuple(d), kind=WH if k % 2 else GOLD)

    def knee(g, R):
        g.neon(R.at(2), 'F', 0.46, LX - 0.20, LX + 0.20, 1.98, 2.02, t=0.03)

    def shin(g, R):                                                               # scaly yellow shank + spur
        octcone(g, GOLD, LX, 0.0, 0.34, 0.42, 1.10, 1.90)
        for y in (1.22, 1.42, 1.62):
            g.b(D, LX - 0.40, LX + 0.40, y, y + 0.03, 0.30, 0.42, flat=True)
        g.spike(D if not R.at(2) else RED, (LX, 1.30, -0.30), (LX - 0.05, 1.24, -0.72), 0.16, up=(1, 0, 0))   # spur

    def foot(g, R):                                                               # 4 clawed chicken toes
        g.b(D, LX - 0.42, LX + 0.42, 0.0, 0.12, -0.44, 0.40)
        octcone(g, GOLD, LX, 0.0, 0.40, 0.34, 0.12, 0.78)
        toes(g, LX, 0.16, 0.16, L=0.78)
        g.neon(R.at(1), 'F', 0.36, LX - 0.16, LX + 0.16, 0.58, 0.62, t=0.03)
    leg(g, R, thigh=WH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=WH, skip=('pecs',))
    # breast: overlapping golden/white scale-feathers
    for sx in (-1, 1):
        for row, y in enumerate((5.50, 5.16, 4.82)):
            for c in range(3):
                x = sx * (0.86 + c * 0.24 + (0.12 if row % 2 else 0.0))
                if abs(x) > 1.44: continue
                fea(g, (x, y + 0.10, 0.78), (x, y - 0.30, 0.88), 0.14, (0, 0, 1), kind=GOLD if (row + c) % 2 else WH, t=0.06)
    # red collar + gold hackle fringe at the neck
    g.b(RED, -0.94, 0.94, 5.70, 5.80, -0.64, 0.46)
    for k in range(9):
        x = -0.80 + k * 0.20
        fea(g, (x, 5.80, 0.48), (x * 1.05, 5.42, 0.62), 0.09, (0, 0.3, 1), kind=GOLD)
    g.neon(R.at(2), 'F', 0.66, -0.72, 0.72, 5.38, 5.41, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    ball(g, WH, (0.0, 6.78, 0.0), (0.62, 0.66, 0.62), n=10)                      # head
    for k in range(8):                                                            # golden hackles flowing down the back
        a = -1.2 + k * 2.4 / 7
        d = Vector((math.sin(a), 0, -math.cos(a)))
        p0 = Vector((0, 6.86, 0)) + d * 0.50; p1 = Vector((0, 6.12, 0)) + d * 0.78
        fea(g, tuple(p0), tuple(p1), 0.16, tuple(d), kind=GOLD if k % 2 else RED)
    # beak (upper + lower)
    g.taper(GOLD, (0.0, 6.80, 0.50), (0.0, 6.66, 1.08), 0.40, 0.24, 0.04, 0.04, up=(0, 1, 0))
    g.taper(GOLD, (0.0, 6.62, 0.50), (0.0, 6.58, 0.86), 0.30, 0.14, 0.04, 0.04, up=(0, 1, 0))
    g.b(D, -0.18, 0.18, 6.62, 6.66, 0.50, 0.80)
    # wattles + red face patch
    for sx in (-1, 1):
        ball(g, RED, (sx * 0.12, 6.36, 0.54), (0.12, 0.22, 0.10), n=6)
        ball(g, RED, (sx * 0.34, 6.86, 0.42), (0.20, 0.20, 0.14), n=6)
        g.b(D, sx * 0.34 - 0.08, sx * 0.34 + 0.08, 6.82, 6.98, 0.52, 0.58)
        g.b('Eyes', sx * 0.34 - 0.05, sx * 0.34 + 0.05, 6.86, 6.95, 0.56, 0.60)
    # tall 5-lobe comb (the topper)
    comb(g, 0.0, 7.36, 0.40, -0.44, 5, R.pick(0.56, 0.60, 0.70, 0.76), w=0.14)
    if R.at(2):
        g.b(G, -0.08, 0.08, 7.40, 7.60, -0.30, 0.30)


def arms(p, g, R):
    def upper(g, R):
        for k in range(3):
            fea(g, (2.36, 5.00 - k * 0.22, -0.30 + k * 0.2), (2.62, 4.56 - k * 0.22, -0.40 + k * 0.2), 0.12, (1, 0, 0), kind=GOLD)

    def fore(g, R):
        octcol(g, WH, 2.09, 0.0, 0.60, 2.84, 3.96)
        octcol(g, RED, 2.09, 0.0, 0.63, 3.84, 3.94)
        for k in range(5):                                                         # barred wing-feather fringe
            y = 3.90 - k * 0.22
            fea(g, (2.62, y, -0.40 + k * 0.08), (3.20, y - 0.40, -0.70 + k * 0.08), 0.13, (1, 0, 0),
                kind=(TAIL, GOLD, WH)[k % 3])
        g.neon(R.at(2), 'F', 0.62, 1.70, 2.48, 3.39, 3.42, t=0.03)

    def fist(g, R):                                                               # talon hand
        octcone(g, GOLD, 2.09, 0.0, 0.40, 0.50, 2.30, 2.72)
        for ang in (-0.6, 0.0, 0.6):
            d = Vector((math.sin(ang) * 0.4, -1.0, math.cos(ang) * 0.6 + 0.3)).normalized()
            a = Vector((2.09 + math.sin(ang) * 0.30, 2.32, math.cos(ang) * 0.22))
            b = a + d * 0.32
            g.taper(GOLD, tuple(a), tuple(b), 0.16, 0.16, 0.12, 0.12, up=(1, 0, 0))
            g.spike(D, tuple(b), (b.x, max(1.86, b.y - 0.12), b.z + 0.14), 0.12, up=(1, 0, 0))
        g.taper(GOLD, (2.09, 2.36, -0.30), (2.09, 2.10, -0.52), 0.14, 0.14, 0.10, 0.10, up=(1, 0, 0))
        g.spike(D, (2.09, 2.10, -0.52), (2.09, 1.92, -0.56), 0.10, up=(1, 0, 0))
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=1, skip=('front', 'side', 'crest'))
    ball(g, GOLD, (2.04, 6.52, 0.0), (0.84, 0.36, 0.80), n=10)
    # drooping golden hackle cape: three rows of long pointed feathers hanging over the pad edge
    for row, (y0, L, kind) in enumerate(((6.84, 1.02, RED), (6.66, 0.88, GOLD), (6.48, 0.72, RED))):
        for k in range(6):
            a = -1.35 + k * 2.7 / 5
            d = Vector((math.cos(a) * 0.9 + 0.3, 0, math.sin(a)))
            d.normalize()
            p0 = Vector((2.04, y0 + 0.06, 0.0)) + d * (0.84 + row * 0.04)
            p1 = Vector((2.04, y0 - L, 0.0)) + d * (1.06 + row * 0.02)
            fea(g, tuple(p0), tuple(p1), 0.20, tuple(d), kind=kind, t=0.06)
    if R.at(2):
        for z in (-0.30, 0.30):
            g.spike(TAIL, (2.04, 6.80, z), (2.30, 7.30, z * 1.4), 0.18, 0.08, up=(0, 0, 1))
    g.neon(R.at(1), 'F', 0.80, 1.50, 2.60, 6.28, 6.31, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    cz = -1.44
    # tall arched sickle tail: feathers fanning up and out in the back plane
    for k in range(7):
        a = -1.05 + k * 2.1 / 6
        kind = TAIL if k % 2 == 0 else GOLD
        h = 2.50 - abs(a) * 0.70
        p0 = (0.0, 4.70, cz)
        p1 = (math.sin(a) * 0.70, 4.70 + h * 0.70, cz - 0.30)
        p2 = (math.sin(a) * 1.30, 4.70 + h * 0.70 - 0.40 - abs(a) * 0.4, cz - 0.42)
        horn(g, kind, bezier(p0, p1, p2, n=4), 0.15, 0.05, n=6)
    for sx in (-1, 1):                                                            # big emerald sickles
        horn(g, TAIL, bezier((sx * 0.20, 4.90, cz - 0.06), (sx * 0.80, 7.70, cz - 0.30), (sx * 1.86, 5.20, cz - 0.46), n=7), 0.22, 0.05, n=6)
    octcol(g, RED, 0.0, cz + 0.04, 0.30, 4.50, 4.90, rz=0.22)
    if R.at(2):
        for sx in (-1, 1):
            horn(g, G, bezier((sx * 0.22, 4.96, cz - 0.22), (sx * 0.82, 7.60, cz - 0.38), (sx * 1.80, 5.24, cz - 0.50), n=6), 0.04, 0.03, n=4)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    bone = [(1.10, 5.84), (1.90, 6.90), (2.66, 7.20), (3.22, 6.70)]
    horn(g, WH, [(x, y, z) for x, y in bone], 0.18, 0.08, n=6)
    rows = [((3.16, 6.80), (3.22, 5.20)), ((2.92, 7.00), (2.98, 4.90)), ((2.70, 7.14), (2.70, 4.70)),
            ((2.36, 7.10), (2.30, 4.66)), ((2.00, 6.96), (1.90, 4.70)), ((1.62, 6.50), (1.50, 4.80))]
    for i, (a, b) in enumerate(rows):
        fea(g, (a[0], a[1], z - 0.02 * (i % 2)), (b[0], b[1], z - 0.02 * (i % 2)), 0.20, (0, 0, 1), kind=TAIL if i < 3 else GOLD)
    for i, (a, b) in enumerate(rows[:-1]):                                        # red-gold coverts
        aa = Vector((a[0], a[1], z + 0.06)); bb = aa.lerp(Vector((b[0], b[1], z + 0.06)), 0.40)
        fea(g, tuple(aa), tuple(bb), 0.19, (0, 0, 1), kind=RED if i % 2 else GOLD)
    g.neon(R.at(2), 'F', z + 0.12, 2.40, 2.90, 7.00, 7.04, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny rooster head on the pedestal
        ball(g, WH, (0.0, -0.18, 0.0), (0.40, 0.44, 0.40), n=8)
        g.taper(GOLD, (0.0, -0.14, 0.32), (0.0, -0.22, 0.72), 0.26, 0.16, 0.03, 0.03, up=(0, 1, 0))
        ball(g, RED, (0.0, -0.46, 0.34), (0.08, 0.14, 0.07), n=6)
        for sx in (-1, 1):
            g.b('Glow', sx * 0.20 - 0.05, sx * 0.20 + 0.05, -0.08, 0.02, 0.30, 0.36)
        comb(g, 0.0, 0.22, 0.24, -0.28, 4, 0.36, w=0.10)
    corebase.crystal(g, R, body=WH, heart=heart)
