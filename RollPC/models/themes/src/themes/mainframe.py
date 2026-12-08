# MAINFRAME — Root components (rank 10, tier 1), Root core (Cube vault server with a tape-reel heart + satellite dish)
# Read: 1970s room-sized mainframe computer — cream cabinets, steel-blue panels, spinning tape reels, rows of blinking
# lights, punch cards, coiled cables. Head = CRT terminal with a whip antenna; pads = rack units with LED slots;
# legs = cabinets on caster wheels; forearms = punch-card readers; back = tape-drive tower; wings = satellite dishes.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring
from w4ilib import cyl, ringc, ball, horn, _frame, rbox

THEME = {
    'name': 'mainframe', 'core': 'cube',
    'colors': {'Body': (0.87, 0.83, 0.71), 'Body2': (0.22, 0.38, 0.58), 'Body3': (0.80, 0.82, 0.86),
               'Body4': (0.96, 0.52, 0.14), 'Dark': (0.10, 0.11, 0.13), 'Ring1': (0.22, 0.38, 0.58), 'Ring2': (0.96, 0.52, 0.14)},
}
CAB, PAN, REEL, BTN = 'Body', 'Body2', 'Body3', 'Body4'


def reel(g, c, r, d=1, t=0.07, glow=False):
    """tape reel facing +Z (d=1) or -Z (d=-1)"""
    x, y, z = c
    disc(g, REEL, (x, y, z + d * t / 2), r, t, axis='z', n=10)
    ring(g, D, (x, y, z + d * (t + 0.02)), r * 0.42, r * 0.86, 0.05, axis='z', n=10)
    disc(g, G if glow else BTN, (x, y, z + d * (t + 0.04)), r * 0.26, 0.05, axis='z', n=6)
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        g.b(D, x + r * 0.30 * math.cos(a) - 0.04, x + r * 0.30 * math.cos(a) + 0.04,
            y + r * 0.30 * math.sin(a) - 0.04, y + r * 0.30 * math.sin(a) + 0.04, *sorted((z + d * (t + 0.05), z + d * (t + 0.08))))


def leds(g, face, pl, u0, u1, v, n, R, sz=0.08, seed=0, sym=False):
    """row of indicator lights: glow / orange / dark pattern"""
    pat = (G, BTN, G, D, G, G, BTN, D)
    for i in range(n):
        u = u0 + (u1 - u0) * (i + 0.5) / n
        k = pat[(i + seed) % len(pat)]
        if k == G and not R.at(1) and i % 2: k = BTN
        g.f(k, face, pl, u - sz / 2, u + sz / 2, v - sz / 2, v + sz / 2, 0, 0.04, sym=sym, flat=(k != G))


def dish(g, c, nrm, r, depth=0.26, t=0.05, n=10, kind=REEL, feed=True, R=None):
    """parabolic satellite dish: concave bowl opening along nrm, feed horn on struts"""
    C = Vector(c); d, s1, s2 = _frame(nrm)
    def P(rr, a, off=0.0):
        return C + (s1 * math.cos(a) + s2 * math.sin(a)) * rr + d * (depth * (rr / r) ** 2 + off)
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        for (ra, rb, k) in ((0.0, r * 0.5, kind), (r * 0.5, r * 0.92, kind), (r * 0.92, r, D)):
            pts = [tuple(P(rr, a, o)) for a in (a0, a1) for rr in (ra, rb) for o in (-t, 0.0)]
            g.hull(k, pts)
    # back hub + mount
    cyl(g, D, tuple(C - d * 0.10), r * 0.22, 0.20, axis='y', n=6) if False else None
    g.hull(D, [tuple(C - d * 0.04 + (s1 * math.cos(a) + s2 * math.sin(a)) * r * 0.22) for a in [k * math.pi / 3 for k in range(6)]]
           + [tuple(C - d * 0.22 + (s1 * math.cos(a) + s2 * math.sin(a)) * r * 0.14) for a in [k * math.pi / 3 for k in range(6)]])
    if feed:
        F = C + d * (depth + r * 0.45)
        for k in range(3):
            a = math.pi / 2 + k * 2 * math.pi / 3
            g.st(D, tuple(P(r * 0.95, a)), tuple(F), 0.04, 0.04)
        g.hull(BTN, [tuple(F + (s1 * math.cos(a) + s2 * math.sin(a)) * 0.09 + d * o) for a in [k * math.pi / 3 for k in range(6)] for o in (-0.08, 0.06)])
        if R is not None and R.at(1):
            ball(g, G, tuple(F + d * 0.09), 0.05, n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(CAB, LX - 0.60, LX + 0.60, 1.10, 1.86, -0.58, 0.58)
        g.b(PAN, LX - 0.48, LX + 0.48, 1.18, 1.80, 0.58, 0.66)
        for j, v in enumerate((1.68, 1.52)):
            leds(g, 'F', 0.66, LX - 0.40, LX + 0.40, v, 5, R, seed=j * 3)
        g.b(D, LX - 0.40, LX + 0.40, 1.24, 1.36, 0.66, 0.70)                       # punch-card slot
        g.b(BTN, LX - 0.30, LX + 0.30, 1.29, 1.31, 0.70, 0.86, flat=True)           # card sticking out
        g.vent('S', LX + 0.60, -0.46, 0.46, 1.18, 1.78, 4, back=G if R.at(1) else D)
        reel(g, (LX + 0.62, 1.48, 0.0), 0.0, t=0.0) if False else None

    def foot(g, R):                                                                  # cabinet plinth on casters
        g.b(D, LX - 0.66, LX + 0.66, 0.16, 0.30, -0.92, 1.10)
        rbox(g, CAB, LX - 0.62, LX + 0.62, 0.30, 0.78, -0.86, 1.04, c=0.08)
        g.b(BTN, LX - 0.50, LX + 0.50, 0.36, 0.52, 1.04, 1.10)                      # orange kick plate
        g.b(PAN, LX - 0.50, LX + 0.50, 0.56, 0.72, 1.00, 1.08)
        for (x, z) in ((LX - 0.40, 0.72), (LX + 0.40, 0.72), (LX - 0.40, -0.66), (LX + 0.40, -0.66)):
            disc(g, D, (x, 0.16, z), 0.16, 0.14, axis='x', n=8)                     # caster wheels
            disc(g, REEL, (x, 0.16, z), 0.07, 0.17, axis='x', n=6)
        g.neon(R.at(1), 'S', LX + 0.62, -0.70, 0.90, 0.60, 0.64, t=0.03)

    def knee(g, R):
        reel(g, (LX, 2.00, 0.48), 0.30, glow=R.at(2))

    def thigh(g, R):
        g.b(PAN, LX - 0.46, LX + 0.46, 2.22, 2.66, 0.60, 0.66)
        for i in range(4):
            x = LX - 0.36 + i * 0.24
            g.b(D, x - 0.05, x + 0.05, 2.30, 2.58, 0.66, 0.69, flat=True)
    leg(g, R, thigh=CAB, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=CAB, chest=PAN, belly=PAN, skip=('pecs',))
    for sx in (-1, 1):                                                              # twin tape reels on the chest
        g.b(PAN, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.70, 0.62, 0.70)
        reel(g, (sx * 1.09, 5.18, 0.70), 0.34, glow=R.at(1))
    # console strip under the bay: switches + lights
    g.b(PAN, -0.80, 0.80, 3.40, 3.92, 0.45, 0.60)
    leds(g, 'F', 0.60, -0.70, 0.70, 3.80, 8, R)
    for i in range(6):
        x = -0.60 + i * 0.24
        g.b(D, x - 0.03, x + 0.03, 3.48, 3.62, 0.60, 0.66)
        g.b(BTN if i % 2 else REEL, x - 0.05, x + 0.05, 3.60, 3.68, 0.60, 0.74)
    # coiled cables from the chest into the pelvis
    for sx in (-1, 1):
        g.cable([(sx * 1.30, 4.60, 0.50), (sx * 1.20, 4.00, 0.70), (sx * 0.95, 3.30, 0.70)], sz=0.10, kinds=(D, PAN))


def head(p, g, R):
    base.neck(g, R)
    rbox(g, CAB, -0.76, 0.76, 6.12, 7.40, -0.62, 0.52, c=0.10)                      # CRT terminal case
    rbox(g, CAB, -0.56, 0.56, 6.26, 7.20, -1.00, -0.60, c=0.10)                     # tube bulge
    g.vent('K', -1.00, -0.40, 0.40, 6.40, 7.06, 3, back=G if R.at(1) else D)
    g.b(PAN, -0.66, 0.66, 6.30, 7.28, 0.52, 0.60)                                   # bezel
    g.b(D, -0.54, 0.54, 6.52, 7.18, 0.60, 0.64)                                     # screen
    for sx in (-1, 1):                                                              # pixel eyes
        g.b('Eyes', *sorted((sx * 0.14, sx * 0.38)), 6.86, 7.06, 0.64, 0.68)
    g.b(G, -0.34, 0.34, 6.62, 6.68, 0.64, 0.67)                                      # >_ prompt line
    g.b(G, -0.42, -0.36, 6.60, 6.70, 0.64, 0.68)
    for i, x in enumerate((-0.44, -0.20, 0.30)):                                    # knobs + lights under the screen
        disc(g, BTN if i < 2 else REEL, (x, 6.40, 0.62), 0.07, 0.06, axis='z', n=6)
    g.b(G if R.at(1) else BTN, 0.44, 0.52, 6.36, 6.44, 0.60, 0.64)
    g.b(PAN, -0.80, 0.80, 7.40, 7.48, -0.66, 0.56)                                  # top cap
    # whip antenna with a blinking tip
    g.b(D, 0.36, 0.56, 7.48, 7.58, -0.40, -0.20)
    g.st(D, (0.46, 7.55, -0.30), (0.62, 8.06, -0.36), 0.04, 0.04)
    ball(g, G if R.at(1) else BTN, (0.62, 8.08, -0.36), 0.07, n=6)
    for sx in (-1, 1):                                                              # ear speaker grilles
        g.b(D, *sorted((sx * 0.76, sx * 0.86)), 6.46, 7.00, -0.30, 0.20)
        for y in (6.56, 6.70, 6.84):
            g.b(REEL, *sorted((sx * 0.86, sx * 0.89)), y, y + 0.06, -0.24, 0.14, flat=True)


def arms(p, g, R):
    def fore(g, R):
        rbox(g, CAB, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62, c=0.06)
        g.b(PAN, 2.74, 2.82, 2.94, 3.86, -0.52, 0.52)
        for j, v in enumerate((3.72, 3.52, 3.32)):
            leds(g, 'S', 2.82, -0.40, 0.40, v, 5, R, seed=j * 2)
        g.b(D, 2.82, 2.86, 2.98, 3.16, -0.44, 0.44)                                 # tape window
        reel(g, (2.09, 3.40, 0.62), 0.32)                                           # small reel on the front
        # punch card reader slot on top of the wrist with a card
        g.b(D, 1.60, 2.58, 3.90, 3.98, -0.30, 0.30)
        g.b(BTN, 1.70, 2.48, 3.96, 4.18, -0.02, 0.02, flat=True)
        g.cable([(1.60, 3.90, -0.62), (1.50, 3.40, -0.72), (1.60, 2.90, -0.70)], sz=0.10, kinds=(D, PAN))

    def upper(g, R):
        g.b(PAN, 1.56, 2.40, 4.40, 4.56, -0.44, 0.44)
        leds(g, 'S', 2.40, -0.30, 0.30, 4.90, 3, R)

    def fist(g, R):
        block_fist(g, R, shell=CAB, knuckle=BTN, palm=D)
    arm(g, R, upper=CAB, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CAB, layers=1, skip=('front', 'crest'))
    g.b(PAN, 1.36, 2.70, 5.92, 6.32, 0.76, 0.80)
    leds(g, 'F', 0.80, 1.44, 2.62, 6.12, 6, R)
    # rack unit on the pad: 4 x 1U slots with handles and lights
    g.b(D, 1.30, 2.80, 6.50, 7.46, -0.62, 0.62)
    for j in range(4):
        y0 = 6.54 + j * 0.23
        g.b(CAB if j % 2 == 0 else REEL, 1.36, 2.74, y0, y0 + 0.19, 0.50, 0.66)
        leds(g, 'F', 0.66, 1.56, 2.40, y0 + 0.095, 4, R, sz=0.07, seed=j)
        for x in (1.38, 2.64):
            g.b(PAN, x, x + 0.08, y0 + 0.02, y0 + 0.17, 0.66, 0.74)
    g.b(PAN, 1.26, 2.84, 7.40, 7.50, -0.66, 0.66)
    g.vent('S', 2.80, -0.50, 0.50, 6.60, 7.36, 4, back=G if R.at(1) else D)
    g.cable([(1.50, 7.10, -0.62), (1.60, 6.80, -0.82), (1.70, 6.20, -0.82)], sz=0.10, kinds=(D, BTN))


def reactor(p, g, R):
    base.reactor(g, R, shell=CAB)
    # tape drive tower with two big reels facing back
    rbox(g, PAN, -0.82, 0.82, 3.62, 6.70, -1.78, -1.36, c=0.08)
    g.b(D, -0.70, 0.70, 3.80, 6.56, -1.82, -1.78)
    reel(g, (0.0, 5.92, -1.82), 0.56, d=-1, t=0.06, glow=R.at(1))
    reel(g, (0.0, 4.66, -1.82), 0.56, d=-1, t=0.06, glow=R.at(2))
    leds(g, 'K', -1.82, -0.60, 0.60, 3.94, 6, R)
    g.b(CAB, -0.86, 0.86, 6.62, 6.78, -1.82, -1.30)
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.62, sx * 0.66)), 4.66, 5.92, -1.92, -1.88)         # tape path
    g.cable([(0.70, 6.60, -1.40), (0.90, 6.00, -1.30), (0.95, 4.40, -1.20), (0.70, 3.70, -1.10)], sz=0.10, kinds=(D, BTN))


def wings(p, g, R):
    base.wing_root(g, R)
    # lattice boom out to a satellite dish facing out/back
    g.b(D, 1.10, 1.50, 5.40, 5.90, -1.50, -1.20)
    for (a, b) in (((1.40, 5.80, -1.35), (2.40, 6.80, -1.50)), ((1.40, 5.50, -1.35), (2.50, 6.60, -1.55))):
        g.st(D if R.t < 1 else CAB, a, b, 0.08, 0.08)
    s = R.pick(0.80, 0.88, 0.90, 0.92)
    dish(g, (2.62, 6.95, -1.22), (0.72, 0.32, -0.62), s, depth=0.22, R=R)
    if R.at(1):
        g.st(PAN, (1.30, 5.20, -1.30), (2.10, 4.80, -1.40), 0.08, 0.08)            # small secondary horn antenna
        dish(g, (2.30, 4.70, -1.40), (0.7, -0.2, -0.6), 0.34, depth=0.12, feed=False)


def core(p, g, R):
    import corebase
    def heart(g, R):
        reel(g, (0.0, 0.02, 0.52), 0.40, glow=True)
    corebase.cube(g, R, body=CAB, heart=heart, skip=('crown',))
    top = 0.94
    g.b(D, -0.40, 0.40, top, top + 0.10, -0.40, 0.40)
    g.b(D, -0.06, 0.06, top + 0.10, top + 0.36, -0.06, 0.06)
    dish(g, (0.0, top + 0.40, 0.0), (0.0, 0.75, 0.66), 0.62, depth=0.18, R=R)
    g.ring('Ring1', 1.46, 0.10, 0.10, n=16)
    for k in range(8):
        a = k * math.pi / 4
        g.ob('Ring2', (1.46 * math.cos(a), 1.46 * math.sin(a), 0.0), (0.07, 0.07, 0.09), rot=(0, 0, a))
