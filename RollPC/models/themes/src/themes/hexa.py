# HEXA — Cracked components (rank 6, tier 1), Legendary core (Cube vault with a hex-prism heart, tier 0)
# Read: hexagon tech — teal armour built from HEX prisms, white hex tiles, hex-nut joints, cyan glass hex cells.
# Head = hexagonal prism helmet with a hex visor; pads = giant hex NUTS (with a hole, axis sideways);
# SLIM VARIANT (manifest slimVariant=true): every slot is post-squeezed by _slim() — joints kept, limbs/shells thinner.
# back = hex battery pack (cells seen end-on); wings = hex-tile energy-shield panels. Low tier: clean, few extras.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist
from w3flib import hexp, hexring

THEME = {
    'name': 'hexa', 'core': 'cube',
    'colors': {'Body': (0.10, 0.68, 0.66), 'Body2': (0.93, 0.96, 0.97), 'Body3': (0.10, 0.22, 0.38),
               'Body4': (0.55, 0.92, 0.96), 'Dark': (0.07, 0.11, 0.15), 'Ring1': (0.93, 0.96, 0.97), 'Ring2': (0.10, 0.68, 0.66)},
}
TL, WH, NV, GL = 'Body', 'Body2', 'Body3', 'Body4'


def hextiles(g, face, pl, u0, u1, v0, v1, r=0.16, kinds=(WH, GL), t=0.05, gap=0.02):
    """flat hex tiles (honeycomb layout) covering a rect on a face; tiles must fit fully inside"""
    w = math.sqrt(3) * r; h = 1.5 * r
    j = 0; v = v0 + r
    while v + r <= v1 + 1e-6:
        off = (w / 2) if j % 2 else 0.0
        u = u0 + w / 2 + off; i = 0
        while u + w / 2 <= u1 + 1e-6:
            k = kinds[(i + j) % len(kinds)]
            poly = [(u + (r - gap) * math.cos(math.pi / 6 + a * math.pi / 3), v + (r - gap) * math.sin(math.pi / 6 + a * math.pi / 3)) for a in range(6)]
            g.hull(k, [fp(face, pl, pu, pv, tt) for (pu, pv) in poly for tt in (0, t)], flat=True)
            u += w; i += 1
        v += h; j += 1


def hexnut(g, c, r, h, axis='x', kind=TL, hole=NV):
    hexp(g, kind, c, r, h, axis, rot=0.0)
    hexp(g, hole, c, r * 0.42, h + 0.04, axis, rot=0.0)


# ---------------------------------------------------------------------------------------------------------------
def _legs(p, g, R):
    def shin(g, R):
        hexp(g, TL, (LX, 1.48, 0.0), 0.68, 0.76, 'y', rot=math.pi / 6)
        hextiles(g, 'F', 0.60, LX - 0.30, LX + 0.30, 1.16, 1.80, r=0.15)
        g.neon(R.at(1), 'S', LX + 0.60, -0.10, 0.10, 1.20, 1.76, t=0.03)

    def foot(g, R):                                                                # hexagonal hoof-foot
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.14, -0.96, 1.16)
        hexp(g, TL, (LX, 0.42, 0.10), 0.86, 0.56, 'y', rot=0.0)
        hexp(g, WH, (LX, 0.74, 0.10), 0.62, 0.08, 'y', rot=0.0)
        hexp(g, GL, (LX, 0.30, 0.94), 0.16, 0.10, 'z', rot=0.0)
        g.neon(R.at(1), 'S', LX + 0.74, -0.40, 0.40, 0.40, 0.44, t=0.03)

    def knee(g, R):
        hexnut(g, (LX, 2.00, 0.58), 0.30, 0.24, axis='z')

    def thigh(g, R):
        hextiles(g, 'F', 0.52, LX - 0.46, LX + 0.46, 2.18, 2.70, r=0.13, kinds=(WH, TL))
    leg(g, R, thigh=TL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def _torso(p, g, R):
    base.torso(g, R, shell=TL, chest=WH, belly=TL, skip=('pecs',))
    # hex frame around the core bay + white hex tiles on the pecs + navy hex belly plate
    hexring(g, WH, (0.0, 4.64, 0.78), 0.92, 1.12, 0.12, 'z', rot=0.0)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.46))
        hextiles(g, 'F', 0.70, x0, x1, 4.70, 5.70, r=0.17, kinds=(WH, GL))
    hexp(g, NV, (0.0, 3.62, 0.48), 0.40, 0.10, 'z', rot=0.0)
    hexp(g, GL if not R.at(1) else G, (0.0, 3.62, 0.54), 0.24, 0.06, 'z', rot=0.0)


def _head(p, g, R):
    base.neck(g, R)
    # hexagonal prism helmet, axis front-back: a hexagon silhouette from the front
    hexp(g, TL, (0.0, 6.92, 0.0), 0.92, 1.20, 'z', rot=0.0)
    hexring(g, WH, (0.0, 6.92, 0.60), 0.80, 0.96, 0.10, 'z', rot=0.0)
    hexp(g, NV, (0.0, 6.92, 0.58), 0.62, 0.06, 'z', rot=0.0)
    # hex visor eyes
    for sx in (-1, 1):
        hexp(g, 'Eyes', (sx * 0.24, 6.96, 0.62), 0.16, 0.06, 'z', rot=0.0)
    g.b(GL, -0.20, 0.20, 6.62, 6.68, 0.60, 0.64)
    hexp(g, WH, (0.0, 7.86, 0.0), 0.16, 0.20, 'y', rot=0.0)                               # top bolt
    if R.at(1):
        hexp(g, G, (0.0, 7.98, 0.0), 0.08, 0.06, 'y')


def _arms(p, g, R):
    def fore(g, R):
        hexp(g, TL, (2.09, 3.40, 0.0), 0.74, 1.12, 'y', rot=math.pi / 6)
        hextiles(g, 'S', 2.74, -0.36, 0.36, 2.92, 3.88, r=0.15)
        hexp(g, WH, (2.09, 3.98, 0.0), 0.60, 0.06, 'y', rot=math.pi / 6)
        g.neon(R.at(1), 'F', 0.64, 1.80, 2.38, 3.38, 3.41, t=0.03)

    def upper(g, R):
        hexnut(g, (2.42, 4.68, 0.0), 0.26, 0.16, axis='x')

    def fist(g, R):
        block_fist(g, R, shell=TL, knuckle=WH, palm=NV)
    arm(g, R, upper=TL, fore=fore, fist=fist, upper_deco=upper)


def _shoulders(p, g, R):
    base.shoulders(g, R, shell=TL, layers=1, skip=('front', 'crest', 'side'))
    # giant hex nut lying on the pad, hole facing outwards (+X)
    hexp(g, WH, (2.06, 6.66, 0.0), 0.84, 0.92, 'x', rot=0.0)
    hexp(g, NV, (2.06, 6.66, 0.0), 0.36, 0.96, 'x', rot=0.0)
    hexring(g, TL, (2.52, 6.66, 0.0), 0.36, 0.60, 0.06, 'x', rot=0.0)
    if R.at(1):
        hexp(g, G, (2.06, 6.66, 0.0), 0.18, 1.00, 'x', rot=0.0)


def _reactor(p, g, R):
    base.reactor(g, R, shell=TL)
    # hex battery pack: honeycomb of hex cells seen end-on (axis Z), glass caps
    cz = -1.56
    cells = [(0.0, 4.50), (-0.50, 4.21), (0.50, 4.21), (-0.50, 4.79), (0.50, 4.79), (0.0, 3.92), (0.0, 5.08), (-0.50, 5.37), (0.50, 5.37), (0.0, 5.66)]
    for i, (x, y) in enumerate(cells):
        hexp(g, TL if i else WH, (x, y, cz), 0.30, 0.56, 'z', rot=0.0)
        hexp(g, G if (R.at(1) and i == 0) else GL, (x, y, cz - 0.30), 0.20, 0.06, 'z', rot=0.0)


def _wings(p, g, R):
    base.wing_root(g, R)
    g.b(TL, 0.90, 1.30, 5.30, 6.10, -1.80, -1.56)
    # energy shield panel of hex tiles in a wing outline (rows shrink outwards)
    r = 0.28; w = math.sqrt(3) * r
    rows = [(4.90, 1.50, 4), (5.32, 1.50, 4), (5.74, 1.74, 4), (6.16, 1.74, 3), (6.58, 1.98, 3), (7.00, 2.22, 2), (7.42, 2.46, 1)]
    for j, (y, x0, n) in enumerate(rows):
        for i in range(n):
            x = x0 + i * w
            if x + w / 2 > 3.6: continue
            k = GL if (i + j) % 3 else WH
            hexp(g, k, (x, y, -1.74), r - 0.03, 0.06, 'z', rot=math.pi / 6)
            hexp(g, NV, (x, y, -1.80), r, 0.06, 'z', rot=math.pi / 6)
    g.st(TL, (1.20, 5.60, -1.86), (3.10, 7.20, -1.86), 0.12, 0.08)
    if R.at(1):
        g.st(G, (1.20, 5.20, -1.66), (3.30, 5.20, -1.66), 0.05, 0.02)


def _core(p, g, R):
    import corebase
    def heart(g, R):
        hexp(g, G, (0.0, 0.02, 0.0), 0.44, 0.90, 'z', rot=0.0)
        hexring(g, WH, (0.0, 0.02, 0.46), 0.30, 0.46, 0.06, 'z', rot=0.0)
    corebase.cube(g, R, body=TL, heart=heart, skip=('crown',))
    # SLIM variant: the case has no topper (manifest slimVariant) -> flat hex cap plate only
    hexp(g, NV, (0.0, 0.98, 0.0), 0.30, 0.06, 'y', rot=0.0)
    hexring(g, 'Ring1', (0.0, 0.0, 0.0), 1.16, 1.28, 0.10, 'z', rot=0.0)


# ================================================================= SLIM VARIANT (thinner in every slot, joints kept)
from lib6 import SC


def _lerp(y, y0, y1, a, b):
    if y <= y0: return a
    if y >= y1: return b
    return a + (b - a) * (y - y0) / (y1 - y0)


def _slim(p, f, kinds_skip=()):
    out = []
    for sd, k, pc in p.pieces:
        if k in kinds_skip:
            out.append((sd, k, pc)); continue
        q = dict(pc)
        q['pts'] = [tuple(c * SC for c in f(x / SC, y / SC, z / SC)) for (x, y, z) in pc['pts']]
        out.append((sd, k, q))
    p.pieces = out


def legs(p, g, R):            # leg narrower around its centre line; hip block stays full size
    _legs(p, g, R)
    _slim(p, lambda x, y, z: (LX + (x - LX) * _lerp(y, 2.30, 2.70, 0.78, 1.0), y, z * _lerp(y, 2.30, 2.70, 0.84, 1.0)))


def torso(p, g, R):           # V-taper: shoulder line kept, chest/waist narrower, front-back thinner (back plate fixed)
    _torso(p, g, R)
    _slim(p, lambda x, y, z: (x * _lerp(y, 4.0, 5.2, 0.80, 1.0), y, -0.86 + (z + 0.86) * 0.88 if z > -0.86 else z))


def head(p, g, R):            # helmet narrower and shallower; neck unchanged
    _head(p, g, R)
    _slim(p, lambda x, y, z: (x * _lerp(y, 6.10, 6.40, 1.0, 0.80), y, z * _lerp(y, 6.10, 6.40, 1.0, 0.84)))


def arms(p, g, R):            # shoulder ball kept; upper arm tapers into a thin forearm + fist
    _arms(p, g, R)
    c = 2.09
    _slim(p, lambda x, y, z: (c + (x - c) * _lerp(y, 4.40, 5.05, 0.76, 1.0), y, z * _lerp(y, 4.40, 5.05, 0.80, 1.0)))


def shoulders(p, g, R):       # pad kept on its inner edge, narrower + thinner outwards
    _shoulders(p, g, R)
    _slim(p, lambda x, y, z: (1.22 + (x - 1.22) * 0.80 if x > 1.22 else x, y, z * 0.82))


def reactor(p, g, R):         # narrower pack, back plate stays at z -0.86
    _reactor(p, g, R)
    _slim(p, lambda x, y, z: (x * 0.80, y, -0.86 + (z + 0.86) * 0.85 if z < -0.86 else z))


def wings(p, g, R):           # root kept, span narrower
    _wings(p, g, R)
    _slim(p, lambda x, y, z: (1.16 + (x - 1.16) * 0.84 if x > 1.16 else x, y, z))


def core(p, g, R):            # slimmer vault (rings stay round: they spin)
    _core(p, g, R)
    _slim(p, lambda x, y, z: (x * 0.82, y, z * 0.88), kinds_skip=('Ring1', 'Ring2'))
