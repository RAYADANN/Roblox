# HOOT — Segfault components (rank 19, tier 3), Segfault core (Crystal pedestal with a crescent moon + glowing owl eyes)
# Read: a great horned OWL — brown feathers with dark tips layered like scales, cream belly with brown chevrons,
# HUGE round amber eyes in a pale facial disc, hooked beak, tall ear tufts; feather-plume pads, talon feet/fists,
# a branch perch with lantern + books on the back, giant layered owl wings. Tier 3: big wings, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, disc
from w2clib import cyl

THEME = {
    'name': 'hoot', 'core': 'crystal',
    'colors': {'Body': (0.55, 0.36, 0.20), 'Body2': (0.97, 0.86, 0.68), 'Body3': (1.00, 0.68, 0.12),
               'Body4': (0.33, 0.20, 0.11), 'Dark': (0.11, 0.08, 0.07), 'Ring1': (0.97, 0.86, 0.68), 'Ring2': (1.00, 0.68, 0.12)},
}
BR, CR, AMB, DB = 'Body', 'Body2', 'Body3', 'Body4'


def feather(g, kind, root, tip, w, z, t=0.06, tipk=None):
    """single pointed feather plate in the XY plane (depth z)"""
    a = Vector((root[0], root[1], z)); b = Vector((tip[0], tip[1], z)); d = b - a; L = d.length; d.normalize()
    n = Vector((-d.y, d.x, 0))
    poly = [a + n * w * 0.5, a - n * w * 0.5, a + d * L * 0.7 + n * w * 0.5, a + d * L * 0.7 - n * w * 0.5, b]
    g.hull(kind, [(p.x, p.y, z + s) for p in poly for s in (-t / 2, t / 2)])
    if tipk:
        c = a + d * L * 0.72
        poly2 = [c + n * w * 0.52, c - n * w * 0.52, b]
        g.hull(tipk, [(p.x, p.y, z + s) for p in poly2 for s in (-t / 2 - 0.01, t / 2 + 0.01)])


def scales(g, face, pl, u0, u1, v0, v1, nu, nv, k1=BR, k2=DB, t=0.05):
    """overlapping feather scallops on a face: rows of downward-pointing small plates"""
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for j in range(nv):
        off = du / 2 if j % 2 else 0.0
        for i in range(nu if not j % 2 else nu - 1):
            u = u0 + off + i * du + du / 2; v = v1 - j * dv
            q = [(u - du * 0.48, v), (u + du * 0.48, v), (u + du * 0.40, v - dv * 0.8), (u, v - dv * 1.2), (u - du * 0.40, v - dv * 0.8)]
            g.hull(k1 if (i + j) % 3 else k2, [fp(face, pl, a, b, tt + j * 0.004) for (a, b) in q for tt in (0, t)], flat=True)


def chevrons(g, x0, x1, y0, y1, z, n, kind=DB):
    h = (y1 - y0) / n
    for j in range(n):
        y = y1 - (j + 0.5) * h
        for i, x in enumerate((x0 + (x1 - x0) * (k + 0.5) / 4 for k in range(4))):
            if (i + j) % 2: continue
            g.hull(kind, [(x - 0.10, y + 0.04, z), (x + 0.10, y + 0.04, z), (x, y - 0.07, z),
                          (x - 0.10, y + 0.04, z + 0.03), (x + 0.10, y + 0.04, z + 0.03), (x, y - 0.07, z + 0.03)], flat=True)


def talon(g, a, b, w=0.12):
    g.spike(D, a, b, w, w, up=(1, 0, 0))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # feathered "trousers"
        octcol(g, CR, LX, 0.0, 0.62, 1.10, 1.86)
        scales(g, 'F', 0.62, LX - 0.56, LX + 0.56, 1.16, 1.86, 4, 3, k1=CR, k2=BR)
        g.neon(R.at(1), 'S', LX + 0.64, -0.30, 0.30, 1.30, 1.33, t=0.03)
        g.neon(R.at(2), 'S', LX + 0.64, -0.30, 0.30, 1.60, 1.63, t=0.03)

    def foot(g, R):                                                                # scaly yellow foot + 3 talons
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.12, -0.90, 1.10)
        g.b(AMB, LX - 0.40, LX + 0.40, 0.12, 0.78, -0.50, 0.40)
        for dx in (-0.42, 0.0, 0.42):
            g.b(AMB, LX + dx - 0.15, LX + dx + 0.15, 0.12, 0.36, 0.30, 1.10)
            talon(g, (LX + dx, 0.30, 1.06), (LX + dx, 0.0, 1.56), 0.24)
        g.b(AMB, LX - 0.14, LX + 0.14, 0.12, 0.34, -1.06, -0.40)
        talon(g, (LX, 0.28, -1.00), (LX, 0.0, -1.36), 0.22)
        g.b(CR, LX - 0.52, LX + 0.52, 0.60, 0.80, -0.56, 0.52)                       # feather cuff
        g.neon(R.at(1), 'S', LX + 0.40, -0.40, 0.30, 0.50, 0.53, t=0.03)

    def knee(g, R):
        for k, dx in enumerate((-0.26, 0.0, 0.26)):
            feather(g, BR, (LX + dx, 2.24), (LX + dx * 1.3, 1.66), 0.30, 0.60 + k * 0.02, tipk=DB)

    def thigh(g, R):
        scales(g, 'F', 0.52, LX - 0.56, LX + 0.56, 2.16, 2.76, 4, 3)
        if R.at(3):
            for k in range(3):
                feather(g, BR, (LX + 0.60, 2.70 - k * 0.20), (LX + 0.96, 2.30 - k * 0.22), 0.20, 0.10 - k * 0.20, tipk=DB)
    leg(g, R, thigh=BR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=BR, chest=BR, belly=CR, skip=('pecs', 'abs'))
    # cream belly with brown chevrons (owl breast)
    g.b(CR, -0.80, 0.80, 3.30, 3.96, 0.40, 0.56)
    chevrons(g, -0.76, 0.76, 3.32, 3.94, 0.56, 3)
    for sx in (-1, 1):                                                              # breast plates around the bay
        x0, x1 = sorted((sx * 0.74, sx * 1.46))
        g.b(CR, x0, x1, 4.10, 5.70, 0.62, 0.74)
        chevrons(g, x0 + 0.04, x1 - 0.04, 4.16, 5.64, 0.74, 5)
    scales(g, 'F', 0.70, -0.70, 0.70, 5.32, 5.76, 6, 2)                              # feather collar ruff
    for sx in (-1, 1):
        for k in range(3):
            feather(g, BR, (sx * (1.20 + k * 0.08), 5.80), (sx * (1.46 + k * 0.10), 5.00 - k * 0.12), 0.26, 0.70 - k * 0.24, tipk=DB)
    g.neon(R.at(3), 'F', 0.58, -0.40, 0.40, 3.24, 3.27, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # round owl head: stepped dome + pale facial disc with HUGE amber eyes + beak + tall ear tufts
    g.vsphere(BR, (0.0, 6.92, 0.0), (0.86, 0.80, 0.72), n=4)
    for sx in (-1, 1):                                                              # facial disc (two rings)
        cyl(g, CR, (sx * 0.38, 6.98, 0.70), 0.42, 0.12, 'z', n=8)
        cyl(g, AMB, (sx * 0.38, 6.98, 0.78), 0.30, 0.06, 'z', n=8)
        cyl(g, D, (sx * 0.38, 6.98, 0.82), 0.17, 0.04, 'z', n=8)
        g.b('Eyes', sx * 0.38 - 0.06, sx * 0.38 + 0.06, 7.02, 7.14, 0.84, 0.86)
        g.b(DB, sx * 0.38 - 0.38, sx * 0.38 + 0.38, 7.36, 7.46, 0.56, 0.78)           # brow
    g.hull(AMB, [(-0.12, 6.86, 0.72), (0.12, 6.86, 0.72), (0.0, 6.86, 1.00), (-0.07, 6.50, 0.84), (0.07, 6.50, 0.84), (0.0, 6.54, 0.76)])
    for sx in (-1, 1):                                                              # ear tufts
        g.taper(BR, (sx * 0.52, 7.52, -0.05), (sx * 0.78, 8.16, -0.10), 0.32, 0.18, 0.06, 0.06)
        g.taper(DB, (sx * 0.56, 7.62, 0.02), (sx * 0.76, 8.02, -0.02), 0.16, 0.10, 0.04, 0.04)
    scales(g, 'K', -0.72, -0.60, 0.60, 6.40, 7.40, 5, 4)
    g.neon(R.at(1), 'F', 0.60, -0.30, 0.30, 6.40, 6.43, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        g.b(BR, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        scales(g, 'F', 0.62, 1.48, 2.70, 2.90, 3.92, 4, 4)
        # wing-feather fringe on the outer side, sweeping back
        for k in range(R.pick(3, 3, 4, 4)):
            g.taper(BR if k % 2 else DB, (2.74, 3.86 - k * 0.28, 0.20 - k * 0.20), (2.96, 3.40 - k * 0.30, -0.70 - k * 0.12), 0.24, 0.06, 0.05, 0.04, up=(1, 0, 0))
        g.neon(R.at(1), 'S', 2.76, -0.40, 0.40, 3.40, 3.43, t=0.03)

    def fist(g, R):                                                                # talon grip
        g.b(D, 1.42, 2.74, 2.36, 2.72, -0.60, 0.60)
        g.b(AMB, 1.50, 2.66, 1.96, 2.40, -0.40, 0.40)
        for x in (1.60, 2.08, 2.56):
            talon(g, (x, 2.10, 0.36), (x, 1.86, 0.86), 0.20)
        talon(g, (2.08, 2.10, -0.36), (2.08, 1.86, -0.80), 0.18)

    def upper(g, R):
        scales(g, 'S', 2.36, -0.40, 0.40, 4.36, 5.04, 3, 3)
    arm(g, R, upper=BR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=BR, layers=2, skip=('front', 'crest'))
    # layered feather plume cascading outwards (head = round face; pads = sweeping feathers)
    for k in range(R.pick(3, 4, 4, 5)):
        z = 0.50 - k * 0.24
        g.taper(BR if k % 2 == 0 else CR, (1.60, 6.70, z), (2.95, 6.10 - k * 0.06, z - 0.10), 0.40, 0.10, 0.10, 0.06, up=(0, 1, 0))
        g.taper(DB, (2.40, 6.30 - k * 0.03, z), (3.05, 6.04 - k * 0.06, z - 0.12), 0.20, 0.12, 0.05, 0.08, up=(0, 1, 0))
    for k, x in enumerate((1.60, 2.00, 2.40)):                                      # top crest feathers
        g.taper(DB if k == 1 else BR, (x, 6.80, 0.0), (x + 0.30, 7.50 - k * 0.12, -0.24), 0.22, 0.10, 0.05, 0.04)
    scales(g, 'F', 0.76, 1.30, 2.76, 5.70, 6.36, 4, 2)
    if R.at(2):
        g.f(G, 'S', 2.92, -0.40, 0.40, 5.74, 5.78, 0, 0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=BR)
    # tree-branch perch with a lantern and a stack of old books (the wise owl)
    g.st(DB, (-1.00, 3.80, -1.50), (1.00, 4.10, -1.50), 0.30, 0.30)
    g.st(DB, (0.40, 4.00, -1.50), (0.70, 6.30, -1.56), 0.18, 0.18)              # twig rising up the back
    g.st(DB, (0.62, 5.70, -1.56), (-0.30, 6.40, -1.56), 0.12, 0.12)
    g.b(D, 0.66, 0.72, 5.30, 5.90, -1.80, -1.74)                                       # lantern hanger
    octcol(g, D, 0.69, -1.80, 0.22, 4.70, 4.78)
    octcol(g, G if R.at(1) else AMB, 0.69, -1.80, 0.16, 4.78, 5.20)
    octcol(g, D, 0.69, -1.80, 0.24, 5.20, 5.30)
    for (x, y) in ((-0.30, 6.40), (0.70, 6.30), (0.20, 6.10)):
        g.hull(BR, [(x + u, y + v, -1.56 + t) for (u, v) in ((0, 0), (0.20, 0.14), (0.34, 0.0), (0.20, -0.12)) for t in (-0.02, 0.02)])
    for k in range(3):                                                              # leaves
        g.hull(CR if k == 1 else BR, [(-0.90 + k * 0.5 + u, 3.96 + v, -1.62 + t) for (u, v) in ((0, 0), (0.18, 0.12), (0.30, 0.0), (0.18, -0.10)) for t in (0, 0.04)])


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(BR, 0.90, 1.30, 5.20, 6.20, -1.80, -1.50)
    # owl wing: covert plate + rows of primaries (long dark-tipped feathers fanning out & down)
    g.hull(BR, [(1.10, 6.40, -1.70), (2.30, 7.20, -1.70), (3.20, 7.20, -1.70), (3.50, 6.50, -1.70), (1.20, 5.20, -1.70),
                (1.10, 6.40, -1.62), (2.30, 7.20, -1.62), (3.20, 7.20, -1.62), (3.50, 6.50, -1.62), (1.20, 5.20, -1.62)])
    n = R.pick(4, 5, 5, 6)
    for k in range(n):
        f = k / (n - 1)
        root = (1.40 + f * 2.00, 6.40 - f * 0.20)
        tip = (1.30 + f * 2.30, 4.40 + f * 1.30)
        feather(g, BR if k % 2 else CR, root, tip, 0.42, -1.78 - (k % 2) * 0.05, tipk=DB)
    if R.at(2):
        for k in range(3):
            g.st(G, (1.60 + k * 0.6, 6.80, -1.60), (1.50 + k * 0.7, 5.20, -1.60), 0.04, 0.02)
    if R.at(3):
        feather(g, CR, (2.60, 7.10), (3.55, 7.85), 0.30, -1.66, tipk=DB)


def core(p, g, R):
    import corebase
    def heart(g, R):
        # crescent moon (glow) with a little owl face in front
        for k in range(7):
            a = math.radians(-120 + k * 40)
            x, y = 0.52 * math.cos(a) - 0.10, 0.52 * math.sin(a) + 0.10
            g.ob(G, (x, y, 0.0), (0.13 - abs(k - 3) * 0.02, 0.12 - abs(k - 3) * 0.015, 0.10), rot=(0, 0, a))
        g.vsphere(BR, (0.06, -0.10, 0.12), (0.28, 0.26, 0.20), n=3)
        for sx in (-1, 1):
            cyl(g, AMB, (0.06 + sx * 0.11, -0.04, 0.30), 0.09, 0.05, 'z', n=8)
            g.b(D, 0.06 + sx * 0.11 - 0.03, 0.06 + sx * 0.11 + 0.03, -0.07, -0.01, 0.32, 0.34)
            g.taper(BR, (0.06 + sx * 0.18, 0.10, 0.10), (0.06 + sx * 0.26, 0.30, 0.08), 0.10, 0.08, 0.03, 0.03)
    corebase.crystal(g, R, body=BR, heart=heart)
    g.ring('Ring1', 1.18, 0.07, 0.07, n=12)
    for k in range(6):
        a = k * math.pi / 3
        g.ob('Ring2', (1.18 * math.cos(a), 1.18 * math.sin(a), 0.0), (0.16, 0.05, 0.05), rot=(0, 0, a + 0.5))
