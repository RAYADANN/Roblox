# SURF — Fatal Error components (rank 16, tier 2), Exploit core (Fusion reactor with a mini surfboard in a glowing
# water column)
# Read: beach surfer — ocean turquoise, sunny sand, coral, white sea foam. Head = tanned surfer face with big shades
# and a coral sun-visor cap; pads = huge breaking wave curls with foam; legs = flower-print board shorts, ankle leash,
# swim-fin feet; forearms = wetsuit sleeves, hands throw the "shaka"; back = coral beach cooler with a starfish;
# wings = two surfboards (topper "planche") with a fin and stripe. Tier 2: glow lines, foam spray.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc
from w5plib import cyl, ringc, ball, horn, bezier, curl

THEME = {
    'name': 'surf', 'core': 'reactor',
    'colors': {'Body': (0.10, 0.68, 0.76), 'Body2': (0.95, 0.80, 0.56), 'Body3': (0.98, 0.44, 0.32),
               'Body4': (0.96, 0.98, 1.00), 'Dark': (0.07, 0.12, 0.20), 'Ring1': (0.96, 0.98, 1.00)},
}
SEA, SND, COR, FOAM = 'Body', 'Body2', 'Body3', 'Body4'


def flower(g, c, s=1.0, face='F', petal=COR, mid='Body2'):
    """5-petal hibiscus on a face (F: XY plane facing +z, S: ZY plane facing +x)"""
    x, y, z = c
    for k in range(5):
        a = math.pi / 2 + 2 * math.pi * k / 5
        du, dv = 0.13 * s * math.cos(a), 0.13 * s * math.sin(a)
        if face == 'F':
            ball(g, petal, (x + du, y + dv, z), (0.10 * s, 0.10 * s, 0.03), n=6)
        else:
            ball(g, petal, (x, y + dv, z + du), (0.03, 0.10 * s, 0.10 * s), n=6)
    if face == 'F':
        ball(g, mid, (x, y, z + 0.03), (0.06 * s, 0.06 * s, 0.03), n=6)
    else:
        ball(g, mid, (x + 0.03, y, z), (0.03, 0.06 * s, 0.06 * s), n=6)


def board(g, a, b, w, t, kind=FOAM, stripe=COR, fin=True, R=None):
    """surfboard from tail a to nose b in the XY plane (thickness along z): pointed nose, rounded tail"""
    a, b = Vector(a), Vector(b); d = (b - a); L = d.length; d.normalize()
    n = Vector((-d.y, d.x, 0))
    pts = []
    for k in range(9):
        u = k / 8
        wv = w * (math.sin(math.pi * (0.10 + 0.86 * u)) ** 0.7) * (1 - 0.35 * u)
        p = a + d * L * u
        pts += [p + n * wv / 2, p - n * wv / 2]
    pts.append(b)
    g.hull(kind, [(p.x, p.y, p.z + s) for p in pts for s in (-t / 2, t / 2)])
    # centre stripe
    g.st(stripe, tuple(a + d * L * 0.08 + Vector((0, 0, t / 2))), tuple(a + d * L * 0.86 + Vector((0, 0, t / 2))), 0.10, 0.02)
    if fin:
        c = a + d * L * 0.12
        g.hull(D, [tuple(c + Vector((0, 0, -t / 2))), tuple(c + d * 0.30 + Vector((0, 0, -t / 2))),
                   tuple(c + Vector((0, 0, -t / 2 - 0.26))), tuple(c + Vector((0.02, 0, -t / 2))), tuple(c + d * 0.30 + Vector((0.02, 0, -t / 2)))])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # flower-print board shorts
        g.b(COR, LX - 0.64, LX + 0.64, 2.06, 2.74, -0.58, 0.58)
        g.b(FOAM, LX + 0.62, LX + 0.66, 2.10, 2.70, -0.10, 0.10)                  # side seam
        flower(g, (LX - 0.20, 2.40, 0.60), 0.9)
        flower(g, (LX + 0.66, 2.30, 0.24), 0.8, face='S', mid=SND)
        g.b(SEA, LX - 0.66, LX + 0.66, 2.04, 2.14, -0.60, 0.60)                   # hem
        g.neon(R.at(2), 'F', 0.60, LX - 0.50, LX + 0.50, 2.08, 2.11, t=0.03)

    def shin(g, R):                                                               # tanned shin + leash cuff
        octcone(g, SND, LX, 0.0, 0.48, 0.56, 1.10, 1.86)
        octcol(g, D, LX, 0.0, 0.54, 1.12, 1.30)
        g.b(SEA, LX + 0.50, LX + 0.62, 1.14, 1.28, -0.12, 0.12)
        horn(g, SEA, [(LX + 0.10, 1.16, -0.56)] + [(LX + 0.1 + 0.10 * math.cos(t), 1.06 - 0.12 * t, -0.70 + 0.10 * math.sin(t)) for t in [i * 0.9 for i in range(7)]],
             0.04, 0.04, n=4)
        g.neon(R.at(2), 'S', LX + 0.54, -0.30, 0.30, 1.60, 1.64, t=0.03)

    def foot(g, R):                                                               # swim fin
        g.b(D, LX - 0.52, LX + 0.52, 0.0, 0.14, -0.70, 0.40)
        g.b(SEA, LX - 0.50, LX + 0.50, 0.14, 0.78, -0.62, 0.40)
        g.hull(SEA, [(LX - 0.50, 0.0, 0.40), (LX + 0.50, 0.0, 0.40), (LX - 0.50, 0.50, 0.40), (LX + 0.50, 0.50, 0.40),
                     (LX - 0.70, 0.0, 1.50), (LX + 0.70, 0.0, 1.50), (LX - 0.70, 0.12, 1.50), (LX + 0.70, 0.12, 1.50)])
        for dx in (-0.40, 0.0, 0.40):                                             # fin ribs
            g.st(FOAM, (LX + dx * 0.7, 0.36, 0.44), (LX + dx, 0.12, 1.46), 0.07, 0.04, up=(0, 1, 0))
        g.b(FOAM, LX - 0.70, LX + 0.70, 0.0, 0.10, 1.40, 1.52)
        g.b(SND, LX - 0.40, LX + 0.40, 0.50, 0.78, 0.10, 0.42)                    # foot top
        g.neon(R.at(1), 'S', LX + 0.50, -0.50, 0.30, 0.40, 0.44, t=0.03)
    leg(g, R, thigh=COR, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SEA, chest=SEA, belly=SND, skip=('abs', 'pecs'))
    # tanned belly
    g.b(SND, -0.78, 0.78, 3.30, 3.96, 0.42, 0.54)
    for x in (-0.24, 0.24):
        g.b(SND, x - 0.20, x + 0.20, 3.40, 3.88, 0.54, 0.60)
    # open hawaiian shirt panels with hibiscus prints
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.72, sx * 1.46))
        g.b(SEA, x0, x1, 4.10, 5.66, 0.70, 0.80)
        flower(g, (sx * 1.08, 5.28, 0.82), 1.1)
        flower(g, (sx * 0.96, 4.50, 0.82), 0.8, petal=FOAM, mid=COR)
        g.b(FOAM, *sorted((sx * 0.72, sx * 0.78)), 4.10, 5.66, 0.80, 0.83, flat=True)
    # flower lei around the collar
    for k in range(11):
        t = k / 10
        x = -1.10 + 2.20 * t; y = 5.78 - 0.34 * math.sin(math.pi * t)
        ball(g, (COR, FOAM, SND)[k % 3], (x, y, 0.78 + 0.08 * math.sin(math.pi * t)), 0.13, n=6)
    g.neon(R.at(2), 'F', 0.80, -0.60, 0.60, 3.34, 3.37, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(SND, -0.62, 0.62, 6.12, 7.10, -0.56, 0.52)                                 # tanned face
    g.b(SND, -0.50, 0.50, 6.06, 6.20, -0.40, 0.46)
    # big wraparound shades
    g.b(D, -0.68, 0.68, 6.62, 6.90, 0.40, 0.62)
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.64, sx * 0.68)), 6.70, 6.84, -0.30, 0.42)
    g.b('Eyes', -0.56, -0.08, 6.68, 6.84, 0.62, 0.65, flat=True)
    g.b('Eyes', 0.08, 0.56, 6.68, 6.84, 0.62, 0.65, flat=True)
    g.b(FOAM, -0.50, -0.30, 6.80, 6.84, 0.65, 0.66, flat=True)
    # smile + zinc nose stripe
    g.b(FOAM, -0.10, 0.10, 6.50, 6.62, 0.52, 0.58)
    g.hull(D, [(-0.26, 6.34, 0.52), (0.26, 6.34, 0.52), (0.0, 6.24, 0.52), (-0.26, 6.34, 0.55), (0.26, 6.34, 0.55), (0.0, 6.24, 0.55)])
    # coral sun-visor cap with turquoise band and long visor
    g.b(COR, -0.66, 0.66, 7.06, 7.44, -0.60, 0.48)
    g.b(COR, -0.52, 0.52, 7.44, 7.58, -0.46, 0.34)
    g.b(SEA, -0.68, 0.68, 7.06, 7.18, -0.62, 0.50)
    g.hull(COR, [(-0.60, 7.06, 0.48), (0.60, 7.06, 0.48), (-0.60, 7.14, 0.48), (0.60, 7.14, 0.48),
                 (-0.48, 7.00, 1.10), (0.48, 7.00, 1.10), (-0.48, 7.06, 1.10), (0.48, 7.06, 1.10)])
    flower(g, (0.66, 7.24, 0.10), 1.0, face='S', petal=FOAM, mid=COR)              # flower tucked on the cap
    # wet hair tufts out of the back
    for (x, y) in ((-0.40, 6.90), (0.0, 6.96), (0.40, 6.90)):
        g.spike(SND, (x, y, -0.56), (x * 1.2, y - 0.30, -0.86), 0.28, 0.16, up=(1, 0, 0))
    if R.at(2):
        g.neon(True, 'S', 0.68, -0.30, 0.30, 7.10, 7.14, t=0.03, sym=True)


def arms(p, g, R):
    def upper(g, R):
        g.b(SND, 1.58, 2.38, 4.30, 5.06, -0.44, 0.44)
        g.b(D, 1.56, 2.40, 4.66, 4.76, -0.46, 0.46)                               # tribal band

    def fore(g, R):                                                               # wetsuit sleeve with wave stripe
        octcone(g, D, 2.09, 0.0, 0.56, 0.62, 2.84, 3.96)
        for k in range(5):
            y = 3.00 + k * 0.20
            g.ob(SEA, (2.70, y, 0.20 * math.sin(k * 1.4)), (0.04, 0.10, 0.22), rot=(0.3 * math.cos(k * 1.4), 0, 0))
        g.b(SEA, 1.46, 2.72, 3.80, 3.90, -0.64, 0.64)
        g.neon(R.at(2), 'F', 0.62, 2.04, 2.14, 2.96, 3.80, t=0.03)

    def fist(g, R):                                                               # shaka hand
        g.b(SND, 1.56, 2.62, 2.20, 2.72, -0.44, 0.44)                              # palm
        for x in (1.78, 2.06, 2.34):                                              # 3 curled fingers
            g.b(SND, x - 0.13, x + 0.13, 1.96, 2.30, 0.10, 0.56)
            g.b(D, x - 0.14, x + 0.14, 2.20, 2.22, 0.44, 0.57, flat=True)
        g.taper(SND, (2.50, 2.30, 0.20), (2.86, 1.88, 0.30), 0.22, 0.22, 0.18, 0.18, up=(0, 0, 1))     # pinky out
        g.taper(SND, (1.62, 2.50, 0.30), (1.24, 2.80, 0.46), 0.24, 0.24, 0.20, 0.20, up=(0, 0, 1))     # thumb out
        g.b(SEA, 1.52, 2.66, 2.60, 2.72, -0.46, 0.46)
    arm(g, R, upper=SND, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SEA, layers=1, skip=('front', 'side', 'crest'))
    # breaking wave: rises on the outer side, crests and curls over towards the head (C-shaped barrel, front view)
    g.b(SEA, 1.24, 2.84, 6.36, 6.56, -0.70, 0.70)
    prof = [(2.84, 6.40), (2.98, 6.72), (2.92, 7.06), (2.66, 7.30), (2.28, 7.34), (1.94, 7.18), (1.76, 6.92), (1.84, 6.72)]
    th = [0.40, 0.38, 0.34, 0.30, 0.26, 0.22, 0.18, 0.14]
    for k in range(len(prof) - 1):
        (x0, y0), (x1, y1) = prof[k], prof[k + 1]
        d = Vector((x1 - x0, y1 - y0)).normalized(); n = Vector((d.y, -d.x))      # inward normal (towards barrel)
        q = []
        for (x, y, t) in ((x0, y0, th[k]), (x1, y1, th[k + 1])):
            for o in (0.0, t):
                for zz in (-0.62, 0.62):
                    q.append((x + n.x * o, y + n.y * o, zz))
        g.hull(SEA if k < 3 else FOAM, q)
    for (x, y, zz) in ((2.70, 7.38, -0.36), (2.36, 7.44, 0.10), (2.02, 7.30, 0.44), (1.80, 7.02, -0.20)):  # foam spray
        ball(g, FOAM, (x, y, zz), 0.14, n=6)
    for zz in (-0.40, 0.20):
        g.b(FOAM, 2.86, 3.02, 6.60, 6.70, zz - 0.14, zz + 0.14, flat=True)
    if R.at(2):                                                                   # glowing inner barrel line
        for zz in (-0.63, 0.63):
            g.st(G, (2.70, 6.64, zz), (2.40, 7.06, zz), 0.04, 0.02, up=(0, 0, 1))
    g.neon(R.at(1), 'F', 0.70, 1.40, 2.70, 5.90, 5.94, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=SEA)
    # coral beach cooler with white lid, handle, starfish badge
    g.b(COR, -0.90, 0.90, 3.80, 5.00, -1.90, -1.40)
    g.b(FOAM, -0.94, 0.94, 5.00, 5.22, -1.94, -1.36)
    g.b(FOAM, -0.94, 0.94, 3.76, 3.86, -1.94, -1.36)
    g.b(D, -0.40, 0.40, 5.22, 5.30, -1.70, -1.60)
    for sx in (-1, 1):
        g.b(D, sx * 0.40 - 0.06, sx * 0.40 + 0.06, 5.22, 5.46, -1.70, -1.60)
    g.b(D, -0.46, 0.46, 5.42, 5.50, -1.70, -1.60)
    for k in range(5):                                                            # starfish
        a = math.pi / 2 + 2 * math.pi * k / 5
        g.taper(SND, (0.0, 4.40, -1.92), (0.36 * math.cos(a), 4.40 + 0.36 * math.sin(a), -1.92), 0.20, 0.06, 0.04, 0.04,
                up=(0, 0, 1))
    ball(g, SND, (0.0, 4.40, -1.94), (0.10, 0.10, 0.04), n=6)
    g.neon(R.at(2), 'K', -1.94, -0.80, 0.80, 4.94, 4.97, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(SEA, 0.86, 1.26, 5.40, 6.10, -1.86, -1.56)                                # rack clamp
    board(g, (1.00, 4.70, -1.78), (3.20, 7.86, -1.78), 0.86, 0.12, kind=FOAM, stripe=COR)
    g.b(D, 1.36, 2.26, 5.66, 5.80, -1.88, -1.66)                                  # strap across the board
    if R.at(2):
        g.st(G, (1.30, 5.10, -1.70), (2.90, 7.40, -1.70), 0.04, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # mini surfboard in a glowing water column
        from cores7 import octprism
        g.hull('Glow', octprism(-0.80, 0.80, 0.30, 0.30))
        g.hull(FOAM, [(x, y, z) for x in (-0.14, 0.14) for y in (-0.70, 0.56) for z in (0.30, 0.36)] + [(0.0, 0.80, 0.33)])
        g.b(COR, -0.03, 0.03, -0.60, 0.50, 0.36, 0.38)
        for y in (-0.40, 0.10, 0.60):
            ball(g, SEA, (0.0, y, 0.0), (0.42, 0.06, 0.42), n=8)
    corebase.reactor(g, R, body=SEA, heart=heart)
    corebase.reactor_ring(g, R)
