# SHARK — Zero-Day components (rank 11, tier 1), Encrypted core (Fusion Reactor = aquarium tank with a circling fin)
# Read: blue-grey hide + white belly, toothy snout, dorsal fin on head and back, gills, crescent tail-fin wings.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'shark', 'core': 'reactor',
    'colors': {'Body': (0.36, 0.49, 0.62), 'Body2': (0.93, 0.94, 0.95), 'Body3': (0.80, 0.20, 0.26), 'Dark': (0.10, 0.12, 0.16)},
}
B, W, RED = 'Body', 'Body2', 'Body3'


def fin(g, kind, x, poly, t=0.09, edge=None, glow=None):
    """vertical fin in the ZY plane at x; poly = [(z, y)...]; edge = (p, q) leading edge for an Accent strip"""
    g.plate(kind, 'ZY', poly, x - t, x + t)
    if edge:
        (z0, y0), (z1, y1) = edge
        g.taper(A, (x, y0, z0), (x, y1, z1), t * 2 + 0.06, 0.10, t * 2 + 0.02, 0.05, up=(1, 0, 0))
    if glow:
        (z0, y0), (z1, y1) = glow
        g.taper(G, (x, y0, z0), (x, y1, z1), t * 2 + 0.04, 0.05, t * 2 + 0.04, 0.03, up=(1, 0, 0))


def legs(p, g, R):
    base.legs(g, R, shell=B, plate=W, foot='claw')
    # calf fin (raked back)
    fin(g, B, LX, [(-0.60, 1.84), (-0.60, 1.20), (-1.30, 1.10), (-1.05, 1.40)], t=0.08,
        edge=((-0.62, 1.82), (-1.28, 1.12)))
    g.teeth(W, 'F', 1.26, LX - 0.56, LX + 0.56, 0.78, 5, h=0.16, t=0.05)
    # gills on the outer thigh
    for k in range(3):
        z = 0.10 - k * 0.20
        g.f(D, 'S', LX + 0.60, z - 0.04, z + 0.04, 2.26, 2.70, 0, 0.05, flat=True)
    # white tooth claws on the toes
    for k in (-1, 0, 1):
        x = LX + k * 0.45
        g.spike(W, (x, 0.30, 1.56), (x, 0.08, 1.86), 0.20, 0.16, up=(1, 0, 0))


def torso(p, g, R):
    base.torso(g, R, shell=B, chest=B, belly=W, skip=('pecs',))
    # pec plates with gill slits
    g.b(B, 0.70, 1.42, 4.70, 5.64, 0.70, 0.84, sym=True)
    g.b(W, 0.74, 1.30, 4.70, 4.90, 0.84, 0.90, sym=True)
    for k in range(3):
        x = 0.86 + k * 0.17
        g.f(D, 'F', 0.84, x, x + 0.07, 4.98, 5.52, 0, 0.05, sym=True, flat=True)
    g.neon(R.at(1), 'F', 0.84, 1.36, 1.40, 4.96, 5.56, sym=True)
    # white belly chevron under the core bay
    g.hull(W, [(x, y, z) for (x, y) in ((-0.70, 3.94), (0.70, 3.94), (0.0, 3.40)) for z in (0.45, 0.62)])
    g.b(W, -0.84, 0.84, 3.30, 3.40, -0.50, 0.50)
    g.b(W, -0.40, 0.40, 2.64, 3.12, 0.78, 0.84)
    # top dorsal ridge stub on the back
    fin(g, B, 0.0, [(-0.86, 5.56), (-1.02, 5.56), (-1.18, 5.90), (-1.04, 5.92)], t=0.07)


def head(p, g, R):
    base.neck(g, R)
    # skull + snout
    g.b(B, -0.72, 0.72, 6.12, 7.26, -0.74, 0.46)
    g.hull(B, [(x, y, z) for (x, y, z) in ((-0.70, 6.62, 0.46), (0.70, 6.62, 0.46), (-0.70, 7.26, 0.46), (0.70, 7.26, 0.46),
                                           (-0.36, 6.80, 1.26), (0.36, 6.80, 1.26), (-0.28, 7.12, 1.20), (0.28, 7.12, 1.20))])
    g.b(D, -0.76, 0.76, 7.18, 7.30, -0.78, 0.40)                                   # brow band
    # lower jaw (white) + open mouth
    g.hull(W, [(x, y, z) for (x, y, z) in ((-0.64, 6.10, 0.40), (0.64, 6.10, 0.40), (-0.64, 6.38, 0.40), (0.64, 6.38, 0.40),
                                           (-0.38, 6.16, 1.06), (0.38, 6.16, 1.06), (-0.38, 6.38, 1.06), (0.38, 6.38, 1.06))])
    g.b(RED, -0.52, 0.52, 6.36, 6.64, 0.30, 0.98)
    g.b(D, -0.44, 0.44, 6.40, 6.58, 0.94, 1.00)
    g.teeth(W, 'F', 1.00, -0.50, 0.50, 6.66, 7, h=0.18, t=0.06)
    g.teeth(W, 'F', 1.02, -0.40, 0.40, 6.36, 6, h=0.14, t=0.06, down=False)
    for sx in (-1, 1):
        x = sx * 0.56
        g.teeth(W, 'S' if sx > 0 else 'N', x, 0.40, 0.92, 6.66, 3, h=0.14, t=0.05)
    g.b(W, -0.60, 0.60, 6.10, 6.36, -0.62, 0.42)                                   # white throat
    # angry slanted eyes on the snout sides
    g.st('Eyes', (0.32, 7.06, 0.98), (0.66, 6.92, 0.60), 0.15, 0.10)
    g.st('Eyes', (-0.32, 7.06, 0.98), (-0.66, 6.92, 0.60), 0.15, 0.10)
    g.st(D, (0.26, 7.20, 1.02), (0.70, 7.06, 0.52), 0.08, 0.08)
    g.st(D, (-0.26, 7.20, 1.02), (-0.70, 7.06, 0.52), 0.08, 0.08)
    # gills
    for k in range(3):
        z = -0.06 - k * 0.18
        g.f(D, 'S', 0.72, z - 0.04, z + 0.04, 6.40, 6.96, 0, 0.05, sym=True, flat=True)
    g.neon(R.at(1), 'S', 0.72, -0.64, -0.58, 6.40, 6.96, sym=True)
    # dorsal fin
    fin(g, B, 0.0, [(0.10, 7.26), (-0.62, 7.26), (-0.86, 8.12), (-0.60, 8.06)], t=0.10,
        edge=((0.07, 7.28), (-0.80, 8.08)), glow=((-0.30, 7.32), (-0.66, 7.86)) if R.at(1) else None)
    g.vent('K', -0.74, -0.40, 0.40, 6.40, 7.00, 3, back=G if R.at(1) else D)


def arms(p, g, R):
    base.arms(g, R, shell=B, gaunt=B)
    g.f(W, 'F', 0.62, 1.60, 2.58, 2.86, 2.94, 0, 0.06)                              # white underside band
    # pectoral fin off the outer forearm, swept back
    fin(g, B, 2.92, [(0.30, 3.92), (-0.40, 3.92), (-1.14, 2.98), (-0.80, 2.98)], t=0.07,
        edge=((0.28, 3.94), (-1.10, 3.00)))
    # tooth knuckles
    for i in range(4):
        x = 1.43 + i * 0.33 + 0.15
        g.spike(W, (x, 2.28, 0.70), (x, 2.28, 0.96), 0.16, 0.14, up=(1, 0, 0))


def shoulders(p, g, R):
    base.shoulders(g, R, shell=B)
    g.teeth(W, 'S', 3.04 if R.at(3) else 2.96, -0.70, 0.70, 5.64, 7, h=0.20, t=0.06)
    g.b(W, 1.22, 2.84, 5.58, 5.66, -0.78, 0.78)
    fin(g, B, 2.02, [(0.30, 6.66), (-0.30, 6.66), (-0.62, 7.34), (-0.42, 7.30)], t=0.07, edge=((0.28, 6.68), (-0.58, 7.30)))


def reactor(p, g, R):
    base.reactor(g, R, shell=B)
    # big dorsal fin
    fin(g, B, 0.0, [(-0.98, 5.40), (-1.62, 5.40), (-1.92, 6.84), (-1.66, 6.80)], t=0.12,
        edge=((-1.00, 5.44), (-1.88, 6.80)), glow=((-1.30, 5.56), (-1.70, 6.50)) if R.at(1) else None)
    g.b(D, -0.30, 0.30, 5.40, 5.52, -1.62, -1.00)
    # twin torpedo tanks
    for sx in (-1, 1):
        x = sx * 1.08
        g.b(W, x - 0.16, x + 0.16, 3.80, 5.10, -1.38, -1.06)
        g.b(W, x - 0.12, x + 0.12, 3.70, 5.20, -1.34, -1.10)
        g.b(RED, x - 0.10, x + 0.10, 5.10, 5.34, -1.30, -1.14)
        g.b(D, x - 0.18, x + 0.18, 4.20, 4.30, -1.40, -1.04)
        g.b(D, x - 0.18, x + 0.18, 4.70, 4.80, -1.40, -1.04)
        g.neon(R.at(1), 'K', -1.40, x - 0.06, x + 0.06, 3.84, 4.16)
    g.vent('K', -1.40, -0.62, 0.62, 3.86, 5.10, 4, back=G if R.at(1) else D)


def wings(p, g, R):
    base.wing_root(g, R)
    z0, z1 = -1.86, -1.62
    # crescent tail fin: upper lobe + lower lobe
    up = [(1.00, 6.20), (1.16, 5.50), (3.20, 7.50), (2.80, 7.70)]
    lo = [(1.10, 5.40), (1.24, 5.00), (2.50, 4.36), (2.40, 4.70)]
    g.plate(B, 'XY', up, z0, z1)
    g.plate(B, 'XY', lo, z0, z1)
    g.taper(A, (1.30, 5.60, -1.74), (3.12, 7.52, -1.74), 0.14, 0.30, 0.08, 0.28)     # trailing edge
    g.taper(A, (1.30, 5.10, -1.74), (2.44, 4.44, -1.74), 0.12, 0.30, 0.06, 0.28)
    g.taper(W, (1.06, 6.12, -1.74), (2.84, 7.64, -1.74), 0.10, 0.28, 0.05, 0.26)     # leading edge white
    if R.at(1):
        g.taper(G, (1.40, 6.00, -1.74), (2.80, 7.30, -1.74), 0.06, 0.34, 0.04, 0.32)
    g.b(D, 1.00, 1.36, 5.20, 6.10, -1.92, -1.56)
    g.rivets(A, 'K', -1.92, 1.06, 1.30, 5.90, 2, sz=0.07)


def core(p, g, R):
    import corebase
    corebase.reactor(g, R, body=B)
    # shark silhouette fin riding the spinning ring
    corebase.reactor_ring(g, R, 'Ring1', 1.00)
    g.plate('Ring1', 'XY', [(-0.30, 1.04), (0.24, 1.04), (-0.10, 1.56), (-0.22, 1.50)], -0.07, 0.07)
    # white belly band + teeth around the bottom cap
    g.teeth(W, 'F', 0.92, -0.60, 0.60, -0.88, 6, h=0.16, t=0.05, down=False)
    g.teeth(W, 'F', 0.92, -0.60, 0.60, 0.88, 6, h=0.16, t=0.05)
