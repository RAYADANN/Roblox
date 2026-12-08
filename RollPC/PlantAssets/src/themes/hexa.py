# HEXA - Cracked components (rank 6, T1), seed Legendary (rank 4, T0). Slim-variant theme: kept slender.
# Idea: honeycomb succulent. Leaves are chains of fat hexagonal cells with amber "windows" (like Haworthia windows).
# Pot = hexagonal honey pot with honeycomb patches and drips, stem = slim hex-jointed stalk, bloom = hex-cell rosette around
# a honeycomb tower, leaves = drooping hex-cell leaves, fruits = hanging honeycomb chunk + amber honey drop,
# frond = three upright hex-cell leaves, vines = tendrils with hex buds. Seed = hexagonal honey seed with a hex sprout.
import math
from pbase import *

SAGE, HONEY, AMBER, WAX, SOILC = (0.50, 0.75, 0.36), (1.0, 0.74, 0.15), (0.92, 0.45, 0.08), (1.0, 0.93, 0.62), (0.32, 0.20, 0.08)
SAGE2 = (0.70, 0.88, 0.42)
THEME = {
    'name': 'hexa',
    'colors': {'Body': SAGE, 'Body2': HONEY, 'Body3': AMBER, 'Body4': SAGE2, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': HONEY, 'Body2': WAX, 'Body3': AMBER, 'Body4': SAGE},
        'shoulders': {'Body': HONEY, 'Body2': WAX, 'Body3': AMBER, 'Body4': SAGE},
        'core': {'Body': HONEY, 'Body2': WAX, 'Body3': AMBER, 'Body4': SAGE},
    },
}
C30 = math.cos(math.pi / 6)


def frame(t, up=(0, 1, 0.4)):
    t = Vector(t).normalized(); u = Vector(up).normalized()
    if abs(t.dot(u)) > 0.95: u = Vector((0, 0, 1))
    n = (u - t * u.dot(t)).normalized(); s = t.cross(n)
    return Matrix((t, n, s)).transposed()


def hexleaf(x, pts, sizes, k=B, win=B2, up=(0, 1, 0.4), glow=False):
    """leaf of hexagonal cells along a curve; each cell has a raised window (glow on the tip cell if glow)"""
    m = len(sizes) - 1; c = crv(pts, m)
    for i, (p, r) in enumerate(zip(c, sizes)):
        t = c[min(i + 1, m)] - c[max(i - 1, 0)]
        f = x.sub(frame(t, up), tuple(p)); th = 0.15 + 0.03 * (i % 2)
        f.cyl(k, (0, 0, 0), r, th, n=6, rot=0)
        f.cyl(GL if (glow and i == m) else win, (0, th / 2, 0), r * 0.55, 0.07, n=6, rot=0)


def comb(x, c, M, r, h, k=B, cell=B3, ring=1):
    """honeycomb chunk: centre + 6 hex prisms (axis = local Y of M), amber cell holes on top"""
    f = x.sub(M, c)
    for i in range(7 if ring else 1):
        a = math.pi / 6 + math.pi / 3 * (i - 1); d = 0 if i == 0 else math.sqrt(3) * r * 1.04
        p = (d * math.cos(a), 0.06 * (i % 3), d * math.sin(a))
        f.cyl(k, p, r, h, n=6, rot=0)
        f.cyl(cell, (p[0], p[1] + h / 2, p[2]), r * 0.62, 0.06, n=6, rot=0)


def legs(x, R):                                   # POT: hexagonal honey pot with comb patches
    prof = [(0.0, 0.92, B), (0.3, 1.22, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=6, rim_h=0.22, rim_out=0.1, band=0.6, clumps=B4)
    for ang, rows in ((0, ((1.0, (-0.18, 0.18)), (1.3, (-0.36, 0.0, 0.36)), (1.6, (-0.18, 0.18)), (1.9, (0.0,)))),
                      (60, ((1.6, (-0.18, 0.18)), (1.9, (0.0, 0.36)))), (-60, ((1.15, (0.0,)), (1.45, (-0.18, 0.18))))):
        f = x.sub(Ry(-D(ang)))
        for y, zs in rows:
            ap = (1.22 + 0.1 * (y - 0.3) / 2.26) * C30
            for j, z in enumerate(zs):
                g = f.sub(Rz(D(-90)), (ap, y, z))
                g.cyl(B3, (0, 0.0, 0), 0.165, 0.1, n=6, rot=0)
                g.cyl(B if j % 2 else B2, (0, 0.05, 0), 0.09, 0.05, n=6, rot=0)
    for a, L in ((22, 0.55), (-35, 0.35), (75, 0.45)):                                # honey drips from the rim
        f = x.sub(Ry(-D(a))); ap = 1.31 * C30 / math.cos(D(((a + 30) % 60) - 30))
        f.b(B3, ap - 0.04, ap + 0.05, 2.56 - L, 2.6, -0.08, 0.08)
        f.ball(B3, (ap + 0.01, 2.56 - L, 0), (0.08, 0.1, 0.1), n=6)


def torso(x, R):                                  # STEM: slim hex-jointed stalk
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.3, kinds=(B, B, B4), n=6, collar=B2)
    for y in (3.3, 4.4, 5.35):
        x.cyl(B2, (0, y, 0), 0.4, 0.12, n=6, rot=0)
    hexleaf(x, [(0.3, 3.85, 0.05), (0.6, 4.1, 0.2), (0.78, 4.4, 0.3)], (0.16, 0.15, 0.12))
    hexleaf(x, [(-0.3, 4.9, -0.05), (-0.6, 5.15, 0.1), (-0.75, 5.45, 0.2)], (0.15, 0.14, 0.11))


def head(x, R):                                   # BLOOM: hex-cell rosette around a honeycomb tower
    neck(x, R, B)
    x.cyl(B, (0, 6.32, 0), 0.32, 0.2, n=6, r2=0.6, rot=0)
    for i in range(6):                                                              # outer ring
        a = 2 * math.pi * i / 6; ca, sa = math.cos(a), math.sin(a)
        hexleaf(x, [(0.4 * ca, 6.42, 0.4 * sa), (0.95 * ca, 6.55, 0.95 * sa), (1.5 * ca, 6.6, 1.5 * sa)], (0.27, 0.27, 0.24, 0.19),
                k=B, win=B2, glow=R.at(1) and i % 2 == 0)
    for i in range(6):                                                              # inner ring, more upright
        a = 2 * math.pi * (i + 0.5) / 6; ca, sa = math.cos(a), math.sin(a)
        hexleaf(x, [(0.35 * ca, 6.55, 0.35 * sa), (0.7 * ca, 6.95, 0.7 * sa), (0.9 * ca, 7.3, 0.9 * sa)], (0.22, 0.2, 0.16),
                k=B4, win=B2)
    r = 0.17
    for i, top in enumerate((7.95, 7.35, 7.6, 7.25, 7.5, 7.3, 7.65)):              # honeycomb tower
        a = math.pi / 6 + math.pi / 3 * (i - 1); d = 0 if i == 0 else math.sqrt(3) * r * 1.05
        cx, cz = d * math.cos(a), d * math.sin(a)
        x.cyl(B2, (cx, (6.4 + top) / 2, cz), r, top - 6.4, n=6, rot=0)
        x.cyl(B3, (cx, top + 0.01, cz), r * 0.62, 0.06, n=6, rot=0)
    x.b(B3, 0.2, 0.3, 6.95, 7.3, 0.3, 0.36)                                          # honey drip on the tower
    if R.at(1): x.cyl(GL, (0, 7.97, 0), 0.08, 0.06, n=6)


def arms(x, R):                                   # LEAVES: drooping hex-cell leaves
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    hexleaf(x, [to, (1.6, 5.5, 0.12), (2.2, 5.0, 0.2), (2.6, 4.3, 0.25)], (0.28, 0.32, 0.32, 0.28, 0.23, 0.17), up=(0, 1, 0.6))
    hexleaf(x, [(0.62, 5.45, 0.08), (1.05, 5.0, 0.35), (1.3, 4.4, 0.5)], (0.2, 0.2, 0.17, 0.13), k=B4, up=(0, 1, 0.8))
    if R.at(1): x.bc(GL, (2.62, 4.08, 0.28), 0.05)


def shoulders(x, R):                              # FRUITS: honeycomb chunk + amber honey drop
    to = twig(x, R, B4, to=(1.4, 6.6, 0.05))
    x.tube(B4, [to, (1.9, 6.72, 0.1), (2.35, 6.6, 0.12)], 0.06, 0.045)
    hang(x, B4, (1.4, 6.6, 0.05), 0.2)
    comb(x, (1.4, 5.95, -0.08), Rx(D(90)), 0.18, 0.28)
    x.b(B2, 1.15, 1.65, 6.32, 6.42, -0.12, 0.08)                                       # wax cap
    b = hang(x, B4, (2.35, 6.6, 0.12), 0.12)
    x.cyl(B2, (b[0], b[1] - 0.05, b[2]), 0.16, 0.1, n=6)
    x.ball(B3, (b[0], b[1] - 0.42, b[2]), (0.28, 0.32, 0.28), n=8)
    x.taper(B3, (b[0], b[1] - 0.6, b[2]), (b[0], b[1] - 0.95, b[2]), 0.3, 0.04)
    x.bc(B2, (b[0] - 0.1, b[1] - 0.3, b[2] + 0.24), (0.06, 0.08, 0.04))
    hexleaf(x, [(1.9, 6.72, 0.1), (2.05, 6.88, 0.05)], (0.15, 0.12), k=B4, win=B2)
    if R.at(1): x.bc(GL, (b[0], b[1] - 0.42, b[2] + 0.29), (0.06, 0.06, 0.03))


def reactor(x, R):                                # FROND: three upright hex-cell leaves
    b = frond_mount(x, R, B)
    for a, z, L, kk in ((64, -1.15, 1.65, B4), (90, -1.28, 1.85, B), (116, -1.15, 1.65, B4)):
        ca, sa = math.cos(D(a)), math.sin(D(a))
        hexleaf(x, [(0.15 * ca, b[1] - 0.2, z), (L * 0.5 * ca, b[1] - 0.2 + L * 0.5 * sa, z), (L * ca, b[1] - 0.2 + L * sa, z)],
                (0.24, 0.27, 0.28, 0.25, 0.2), k=kk, up=(0, 0, 1), glow=R.at(1) and a == 90)
    x.cyl(B2, (0, b[1] - 0.25, -1.2), 0.2, 0.3, n=6)


def wings(x, R):                                  # VINES: tendrils with hex leaflets + amber hex buds
    s = vine_root(x, R, B)
    p1 = [s, (1.4, 6.4, -1.3), (2.2, 6.85, -1.5), (2.9, 6.8, -1.65), (3.15, 6.45, -1.75)]
    p2 = [s, (1.25, 5.3, -1.4), (1.95, 4.7, -1.7), (2.55, 4.35, -1.9)]
    x.tube(B, p1, 0.09, 0.06); x.tube(B, p2, 0.08, 0.05)
    for p0, p1_ in (((1.4, 6.4, -1.3), (1.6, 6.8, -1.25)), ((2.2, 6.85, -1.5), (2.35, 7.25, -1.45)), ((1.95, 4.7, -1.7), (2.05, 5.1, -1.6))):
        hexleaf(x, [p0, p1_], (0.17, 0.14), k=B4, win=B2)
    for p in ((3.15, 6.45, -1.75), (2.55, 4.35, -1.9)):
        x.cyl(B3, (p[0], p[1] - 0.15, p[2]), 0.18, 0.3, n=6, rot=0)
        x.taper(B3, (p[0], p[1] - 0.3, p[2]), (p[0], p[1] - 0.55, p[2]), 0.28, 0.04)
        x.cyl(B2, (p[0], p[1] + 0.02, p[2]), 0.12, 0.08, n=6)


def core(x, R):                                   # SEED: hexagonal honey seed with a hex sprout
    x.cyl(B, (0, 0.0, 0), 0.9, 0.9, n=6, rot=0)
    x.cyl(B, (0, 0.65, 0), 0.9, 0.4, n=6, r2=0.4, rot=0)
    x.cyl(B, (0, -0.65, 0), 0.4, 0.4, n=6, r2=0.9, rot=0)
    x.cyl(B2, (0, 0.0, 0), 0.95, 0.16, n=6, rot=0)
    for ang in (-60, 0):
        ap = 0.9 * C30
        for (y, z) in ((0.28, -0.17), (0.28, 0.17), (-0.28, 0.0)):
            q = Ry(-D(ang + 60)); c = q @ Vector((ap, y, z))
            x.sub(q @ Rz(D(-90)), tuple(c)).cyl(B3, (0, 0, 0), 0.15, 0.08, n=6, rot=0)
    x.st(B4, (0, 0.82, 0), (0.04, 1.15, 0), 0.1)
    hexleaf(x, [(0.06, 1.1, 0), (0.35, 1.3, 0.05), (0.55, 1.45, 0.08)], (0.13, 0.13, 0.1), k=B4, win=B2)
    hexleaf(x, [(-0.02, 1.12, 0), (-0.3, 1.28, 0.02), (-0.45, 1.38, 0.03)], (0.12, 0.1), k=B4, win=B2)
