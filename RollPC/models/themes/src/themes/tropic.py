# TROPIC — Exploit components (rank 13, tier 2), Zero-Day core (Fusion reactor around a tiny palm-tree island)
# Read: TROPICAL TIKI ISLAND — carved bamboo/wood tiki, palm-green fronds, coral hibiscus flowers, coconut brown.
# Head = tiki mask: tall carved block, heavy brow, big square eyes, wide toothy mouth, palm-frond crown;
# pads = halved coconuts with frond tufts and a hibiscus; legs = bamboo shins with grass-skirt fringe on the thigh,
# sandal feet with a flower; forearms = bamboo bracers wrapped in rope with a flower lei cuff; fists = carved
# wooden knuckles; back = coconut-palm backpack (trunk + crown of fronds + coconuts); wings = giant palm fronds.
# Tier 2: glowing tiki eyes/carvings, sunset neon lines.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5qlib import cyl, ringc, ball, horn, bezier, rbox, fringe, leaf3

THEME = {
    'name': 'tropic', 'core': 'reactor',
    'colors': {'Body': (0.82, 0.62, 0.34), 'Body2': (0.16, 0.62, 0.26), 'Body3': (0.98, 0.36, 0.40),
               'Body4': (0.44, 0.27, 0.14), 'Dark': (0.12, 0.09, 0.07), 'Ring1': (0.16, 0.62, 0.26), 'Ring2': (0.98, 0.36, 0.40)},
}
WOOD, PALM, CORAL, NUT = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def hibiscus(g, c, r, axis='z'):
    """5-petal flower with a dark centre"""
    for k in range(5):
        a = PI / 2 + 2 * PI * k / 5
        u, v = math.cos(a), math.sin(a)
        if axis == 'z': a0, a1, n = (c[0], c[1], c[2]), (c[0] + u * r, c[1] + v * r, c[2]), (0, 0, 1)
        elif axis == 'x': a0, a1, n = (c[0], c[1], c[2]), (c[0], c[1] + v * r, c[2] + u * r), (1, 0, 0)
        else: a0, a1, n = (c[0], c[1], c[2]), (c[0] + u * r, c[1], c[2] + v * r), (0, 1, 0)
        leaf3(g, CORAL, a0, a1, r * 0.45, t=0.04, nrm=n, n=6)
    ball(g, 'Body2' if r < 0.15 else D, c, r * 0.22, n=6)


def frond(g, a, b, w, nrm=(0, 0, 1), notch=True):
    """palm frond: long leaf + dark midrib + serrated leaflets"""
    leaf3(g, PALM, a, b, w, t=0.05, nrm=nrm, n=8, pw=0.6)
    g.st(NUT, a, tuple(Vector(a).lerp(Vector(b), 0.9)), 0.05, 0.06, up=nrm)


def bamboo(g, cx, cz, r, y0, y1, nodes=2, axis='y'):
    octcol(g, WOOD, cx, cz, r, y0, y1)
    for i in range(1, nodes + 1):
        y = y0 + (y1 - y0) * i / (nodes + 1)
        octcol(g, NUT, cx, cz, r + 0.04, y - 0.04, y + 0.04)


def coconut(g, c, r):
    ball(g, NUT, c, r, n=8)
    for k in range(3):
        a = 2 * PI * k / 3
        g.b(D, c[0] + r * 0.3 * math.cos(a) - 0.03, c[0] + r * 0.3 * math.cos(a) + 0.03, c[1] + r * 0.80, c[1] + r * 0.98,
            c[2] + r * 0.3 * math.sin(a) - 0.03, c[2] + r * 0.3 * math.sin(a) + 0.03)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # grass skirt
        g.b(NUT, LX - 0.66, LX + 0.66, 2.70, 2.84, -0.62, 0.62)
        fringe(g, PALM, LX - 0.60, LX + 0.60, 2.78, 0.66, 0.66, 7, w=0.14, t=0.05)
        fringe(g, PALM, -0.60, 0.60, 2.78, 0.62, LX + 0.66, 7, w=0.14, t=0.05, axis='z')
        fringe(g, PALM, LX - 0.60, LX + 0.60, 2.78, 0.60, -0.66, 6, w=0.14, t=0.05)

    def shin(g, R):                                                               # bamboo shin, rope wrap
        bamboo(g, LX, 0.0, 0.52, 1.10, 1.86, nodes=1)
        for y in (1.24, 1.32):
            octcol(g, NUT, LX, 0.0, 0.56, y, y + 0.04)
        g.neon(R.at(2), 'F', 0.54, LX - 0.03, LX + 0.03, 1.56, 1.80, t=0.03)
        if R.at(2):
            g.neon(True, 'S', LX + 0.54, -0.03, 0.03, 1.56, 1.80, t=0.03)

    def foot(g, R):                                                               # carved wooden sandal + flower
        rbox(g, NUT, LX - 0.58, LX + 0.58, 0.0, 0.24, -0.86, 1.10, c=0.08)
        rbox(g, WOOD, LX - 0.48, LX + 0.48, 0.24, 0.64, -0.70, 0.84, c=0.12)
        for z in (0.20, 0.60):                                                    # sandal straps
            g.b(PALM, LX - 0.52, LX + 0.52, 0.30, 0.42, z, z + 0.12)
        hibiscus(g, (LX, 0.50, 0.90), 0.22, axis='z')
        g.neon(R.at(1), 'S', LX + 0.58, -0.70, 0.90, 0.10, 0.14, t=0.03)
    leg(g, R, thigh=WOOD, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WOOD, chest=WOOD, belly=NUT, skip=('pecs',))
    for sx in (-1, 1):                                                            # carved tiki chest plates
        rbox(g, WOOD, sx * 0.70, sx * 1.44, 4.66, 5.66, 0.70, 0.88, c=0.06)
        for k, y in enumerate((4.86, 5.18, 5.46)):
            g.b(NUT, sx * 0.78, sx * 1.36, y, y + 0.07, 0.88, 0.92)
    # flower lei across the collar
    for k in range(9):
        a = PI * (0.08 + 0.84 * k / 8)
        x = -1.20 * math.cos(a); y = 5.70 - 0.50 * math.sin(a)
        if k % 2: hibiscus(g, (x, y, 0.94), 0.16, axis='z')
        else: ball(g, PALM, (x, y, 0.92), 0.10, n=6)
    g.neon(R.at(2), 'F', 0.92, -0.04, 0.04, 4.70, 5.10, t=0.02)
    g.b(PALM, -1.06, 1.06, 3.08, 3.24, -0.66, 0.66)                               # leaf belt


def head(p, g, R):
    base.neck(g, R)
    rbox(g, WOOD, -0.62, 0.62, 6.12, 7.56, -0.60, 0.50, c=0.10)                  # tall carved block
    g.b(NUT, -0.66, 0.66, 7.10, 7.30, 0.40, 0.66)                                 # heavy brow
    for sx in (-1, 1):                                                            # big square eyes
        g.b(D, sx * 0.34 - 0.20, sx * 0.34 + 0.20, 6.70, 7.06, 0.48, 0.56)
        g.b('Eyes', sx * 0.34 - 0.10, sx * 0.34 + 0.10, 6.80, 6.96, 0.54, 0.60, flat=True)
        g.b(WOOD, sx * 0.66, sx * 0.80, 6.30, 7.00, -0.20, 0.20)                  # ear plugs
        ball(g, CORAL, (sx * 0.82, 6.40, 0.0), 0.08, n=6)
    g.b(WOOD, -0.12, 0.12, 6.50, 7.10, 0.50, 0.70)                                # nose
    g.b(WOOD, -0.20, 0.20, 6.46, 6.56, 0.50, 0.74)
    g.b(D, -0.50, 0.50, 6.16, 6.42, 0.48, 0.58)                                   # wide mouth
    for k in range(6):                                                            # teeth
        x = -0.40 + k * 0.16
        g.b(WOOD, x - 0.06, x + 0.06, 6.30, 6.42, 0.54, 0.60)
    for sx in (-1, 1):
        g.b(NUT, sx * 0.54 - 0.04, sx * 0.54 + 0.04, 6.14, 6.60, 0.50, 0.56)     # mouth corners carved
    # palm-frond crown fanning up and back
    for k, a in enumerate((-1.1, -0.55, 0.0, 0.55, 1.1)):
        dx, dy = math.sin(a) * 0.62, math.cos(a) * 0.56
        frond(g, (0.0, 7.50, -0.10), (dx * 1.20, 7.50 + dy, -0.30 - 0.10 * abs(a)), 0.18, nrm=(0, 0, 1))
    coconut(g, (0.0, 7.58, -0.06), 0.14)
    if R.at(2):                                                                   # glowing carved forehead mark
        g.b(G, -0.20, 0.20, 7.36, 7.40, 0.50, 0.53)
    hibiscus(g, (-0.54, 7.40, 0.52), 0.18, axis='z')


def arms(p, g, R):
    def upper(g, R):
        for y in (4.50, 4.88):
            octcol(g, NUT, 1.98, 0.0, 0.44, y, y + 0.06)

    def fore(g, R):                                                               # bamboo bracer + rope + lei cuff
        for k, (dx, dz) in enumerate(((-0.30, -0.30), (0.30, -0.30), (-0.30, 0.30), (0.30, 0.30))):
            bamboo(g, 2.09 + dx, dz, 0.24, 2.86, 3.94, nodes=1)
        for y in (3.06, 3.66):
            octcol(g, NUT, 2.09, 0.0, 0.62, y, y + 0.07)
        for k in range(4):                                                        # lei cuff
            hibiscus(g, (2.09 + 0.62 * math.cos(k * PI / 2 + 0.4), 3.86, 0.62 * math.sin(k * PI / 2 + 0.4)), 0.16, axis='y')
        g.neon(R.at(2), 'S', 2.69, -0.03, 0.03, 3.14, 3.62, t=0.03)

    def fist(g, R):                                                               # carved wooden fist
        rbox(g, WOOD, 1.50, 2.68, 1.88, 2.72, -0.54, 0.56, c=0.10)
        for i in range(4):
            x0 = 1.54 + i * 0.28
            g.b(NUT, x0, x0 + 0.24, 2.16, 2.40, 0.56, 0.62)
        g.b(NUT, 1.50, 2.68, 2.50, 2.56, -0.56, 0.58)
    arm(g, R, upper=WOOD, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WOOD, layers=1, skip=('front', 'side', 'crest'))
    # halved coconut shell dome with white flesh rim
    ball(g, NUT, (2.06, 6.30, 0.0), (0.88, 0.62, 0.84), n=10)
    ringc(g, 'Body', (2.06, 6.04, 0.0), 0.76, 0.92, 0.10, axis='y', n=10)
    for k in range(3):                                                            # fibre lines
        a = -0.6 + k * 0.6
        g.st(D, (2.06 + 0.86 * math.cos(a) * 0.55, 6.70, 0.84 * math.sin(a) * 0.55), (2.06 + 0.86 * math.cos(a), 6.30, 0.84 * math.sin(a)), 0.04, 0.04)
    # frond tuft on top + hibiscus
    for k, a in enumerate((-0.9, 0.0, 0.9)):
        frond(g, (2.00, 6.86, 0.0), (2.00 + math.sin(a) * 0.80, 7.40, -0.40 + math.cos(a) * 0.10 + a * 0.4), 0.16, nrm=(0, 0, 1))
    hibiscus(g, (2.90, 6.40, 0.20), 0.24, axis='x')
    g.neon(R.at(1), 'F', 0.86, 1.60, 2.50, 5.98, 6.01, t=0.02)
    if R.at(2):
        ball(g, G, (2.06, 6.94, 0.0), 0.08, n=6)


def reactor(p, g, R):
    base.reactor(g, R, shell=WOOD)
    # palm-tree backpack: segmented brown trunk rising above the shoulders, fan of drooping fronds, coconuts
    pts = [(0.0, 3.70, -1.58), (0.06, 4.40, -1.66), (0.12, 5.10, -1.72), (0.08, 5.80, -1.74), (0.0, 6.40, -1.72)]
    horn(g, NUT, pts, 0.30, 0.20, n=8)
    for i in range(1, 5):
        c = Vector(pts[i - 1]).lerp(Vector(pts[i]), 0.5)
        ringc(g, WOOD, tuple(c), 0.22, 0.31 - i * 0.025, 0.06, axis='y', n=8)
    top = Vector((0.0, 6.46, -1.74))
    for k, a in enumerate((-2.5, -1.6, -0.75, 0.0, 0.75, 1.6, 2.5)):            # fan seen from behind
        dx, dy = math.sin(a), math.cos(a)
        mid = top + Vector((dx * 0.60, 0.24 * dy + 0.10, -0.04))
        tip = top + Vector((dx * 1.00, -0.40 + 0.40 * dy, -0.10))
        if tip.y > 6.78: tip.y = 6.78
        frond(g, tuple(top), tuple(mid), 0.20, nrm=(0, 0, 1))
        frond(g, tuple(mid), tuple(tip), 0.16, nrm=(0, 0, 1))
    for k in range(3):
        a = 2 * PI * k / 3 + 0.5
        coconut(g, (math.cos(a) * 0.16, 6.26, -1.74 + math.sin(a) * 0.12), 0.13)
    g.neon(R.at(1), 'K', -1.46, -0.60, 0.60, 3.80, 3.84, t=0.03)
    if R.at(2):
        g.st(G, (0.0, 3.80, -1.90), (0.0, 5.40, -1.90), 0.04, 0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    stem = [(1.04, 5.70, z), (1.74, 6.40, z), (2.44, 6.90, z), (3.10, 7.00, z)]
    horn(g, NUT, stem, 0.10, 0.04, n=6)
    g.st(WOOD, (0.96, 5.62, z), (1.30, 5.94, z), 0.20, 0.20)                       # wooden sleeve (Body host)
    # leaflets both sides of the rib, longer in the middle
    for i in range(9):
        t = (i + 0.5) / 9
        q = Vector(stem[0]).lerp(Vector(stem[-1]), t)
        q.y = 5.70 + (7.0 - 5.70) * (1 - (1 - t) ** 1.6)
        L = 0.30 + 0.80 * math.sin(PI * min(1.0, t * 1.1))
        for sg in (1, -1):
            d = Vector((0.30, -0.95, 0)).normalized() if sg > 0 else Vector((0.15, 1.0, 0)).normalized()
            Li = L if sg > 0 else min(L * 0.75, 7.85 - q.y)
            leaf3(g, PALM if (i + (sg > 0)) % 2 else 'Body2', tuple(q), tuple(q + d * Li), 0.12, t=0.04, nrm=(0, 0, 1), n=6)
    hibiscus(g, (1.40, 5.96, z + 0.10), 0.20, axis='z')
    if R.at(2):
        g.st(G, (1.50, 6.10, z + 0.06), (3.00, 7.00, z + 0.06), 0.03, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny palm island
        cyl(g, 'Body', (0.0, -0.40, 0.0), 0.50, 0.16, axis='y', n=10, r2=0.40)  # sand
        horn(g, NUT, [(0.0, -0.32, 0.0), (0.06, 0.0, 0.02), (0.14, 0.30, 0.04)], 0.08, 0.05, n=6)
        for k in range(5):
            a = 2 * PI * k / 5
            leaf3(g, PALM, (0.14, 0.32, 0.04), (0.14 + math.cos(a) * 0.42, 0.20, 0.04 + math.sin(a) * 0.30), 0.10,
                  t=0.03, nrm=(0, 1, 0), n=6)
        ball(g, 'Glow', (0.10, 0.24, 0.10), 0.07, n=6)
    corebase.reactor(g, R, body=WOOD, heart=heart)
