# COCOA - Hacked components (rank 7, T1), seed Cracked (rank 6, T1).
# Idea: cacao tree. Big ribbed cocoa pods are the signature; real cacao traits: pods and tiny flowers grow straight from the
# trunk (cauliflory), young leaves hang red. Pot = dark chocolate pot with bar segments and a melted milk-chocolate rim,
# stem = bark trunk with a trunk pod and flower clusters, bloom = umbrella crown of drooping leaves with a red young tuft,
# leaves = long drooping cacao leaves, fruits = hanging ribbed pods (orange + yellow), frond = leaf fan with a pod,
# vines = branch with small pods and flowers. Seed = cocoa bean with a split glowing seam and a sprout.
import math
from pbase import *

LEAF, LEAF2, YOUNG, POD, POD2, BARK = (0.22, 0.52, 0.22), (0.40, 0.68, 0.28), (0.82, 0.28, 0.22), (0.96, 0.52, 0.10), (1.0, 0.80, 0.22), (0.45, 0.28, 0.16)
CHOC, MILKC, CREAM, SOILC = (0.32, 0.17, 0.09), (0.62, 0.38, 0.20), (1.0, 0.92, 0.86), (0.20, 0.11, 0.06)
THEME = {
    'name': 'cocoa',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': YOUNG, 'Body4': POD, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': CHOC, 'Body2': MILKC, 'Body3': (0.44, 0.24, 0.12), 'Body4': POD},
        'torso': {'Body': BARK, 'Body2': (0.56, 0.36, 0.20), 'Body3': CREAM, 'Body4': POD},
        'shoulders': {'Body': POD, 'Body2': POD2, 'Body3': BARK, 'Body4': (0.84, 0.36, 0.08)},
        'reactor': {'Body': LEAF, 'Body2': LEAF2, 'Body3': BARK, 'Body4': POD2},
        'wings': {'Body': BARK, 'Body2': LEAF2, 'Body3': CREAM, 'Body4': POD},
        'core': {'Body': (0.50, 0.28, 0.14), 'Body2': MILKC, 'Body3': LEAF2, 'Body4': CHOC},
    },
}
lng = lambda t: max(0.2, math.sin(math.pi * (0.06 + 0.88 * t))) ** 0.8


def pod(x, top, L, r, k=B, rib=B4, stalk=B3, tilt=(0.0, 0.0)):
    """hanging ribbed cocoa pod under 'top' (length L, radius r)"""
    tx, ty, tz = top; bot = Vector((tx + tilt[0], ty - L, tz + tilt[1])); a = Vector(top)
    d = (bot - a).normalized(); s1 = d.cross(Vector((0, 0, 1))).normalized(); s2 = d.cross(s1).normalized()
    x.cyl(stalk, (tx, ty + 0.02, tz), 0.07, 0.14, n=6)
    for i in range(5):
        t = (i + 0.5) / 5; c = a.lerp(bot, 0.06 + 0.82 * t); rr = r * (0.55 + 0.45 * math.sin(math.pi * min(1, t * 1.1)))
        x.cyl(k, tuple(c), rr, L * 0.2, n=10) if abs(d.y) > 0.98 else x.ball(k, tuple(c), rr, n=8)
    for j in range(5):                                                         # ribs
        ang = 2 * math.pi * j / 5; off = s1 * math.cos(ang) + s2 * math.sin(ang); q = []
        for i in range(4):
            t = 0.12 + 0.76 * i / 3; rr = r * (0.55 + 0.45 * math.sin(math.pi * min(1, t * 1.1))) + 0.03
            q.append(tuple(a.lerp(bot, t) + off * rr))
        for p0, p1 in zip(q[:-1], q[1:]): x.st(rib, p0, p1, 0.08, 0.08)
    x.taper(k, tuple(a.lerp(bot, 0.9)), tuple(bot), r * 0.7, 0.04)


def flowers(x, c, k=B3, eye=B4):
    for (dx, dz) in ((0.0, 0.0), (0.12, 0.08), (-0.1, 0.1)):
        p = (c[0] + dx, c[1] - abs(dx), c[2] + dz)
        x.bc(k, p, (0.07, 0.04, 0.07)); x.bc(eye, (p[0], p[1] - 0.04, p[2]), 0.03)


def legs(x, R):                                   # POT: dark chocolate pot with a melted rim
    prof = [(0.0, 0.95, B), (0.25, 1.18, B), (2.56, 1.34, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.08, band=0.35, clumps=B4)
    for j, y in enumerate((0.85, 1.45)):                                        # chocolate bar segments
        r = 1.18 + 0.16 * (y - 0.25) / 2.31
        for f in x.around(4, -82, 82):
            f.b(B3, r - 0.03, r + 0.07, y - 0.24, y + 0.24, -0.26, 0.26)
            f.b(B, r + 0.04, r + 0.1, y - 0.16, y + 0.16, -0.18, 0.18)
    for i, f in enumerate(x.around(6, -84, 84)):                                # melted drips
        L = (0.32, 0.55, 0.25, 0.45, 0.3, 0.6)[i]; r = 1.33
        f.b(B2, r - 0.04, r + 0.06, RIM_Y - 0.2 - L, RIM_Y - 0.1, -0.1, 0.1)
        f.ball(B2, (r + 0.01, RIM_Y - 0.2 - L, 0), (0.08, 0.09, 0.1), n=6)
    for (px, pz, a) in ((0.55, 0.45, 0.3), (0.8, -0.2, 1.2)):                     # cocoa beans on the soil
        x.sub(Ry(a), (px, SOIL_Y + 0.06, pz)).ball(B4, (0, 0, 0), (0.16, 0.08, 0.1), n=6)


def torso(x, R):                                  # STEM: bark trunk with a trunk pod and flowers
    pts = [(0, 2.5, 0), (0.08, 3.4, 0.03), (-0.06, 4.5, -0.02), (0.02, 5.95, 0)]
    stem(x, R, pts, 0.46, 0.34, kinds=(B, B2, B), n=8, collar=B2)
    for (a, y0, y1) in ((0.4, 2.8, 3.6), (2.1, 3.4, 4.3), (3.9, 2.9, 3.8), (5.3, 4.2, 5.1)):   # bark ridges
        r = 0.42 - 0.03 * (y0 - 2.5); x.sub(Ry(-a)).b(B2, r - 0.04, r + 0.05, y0, y1, -0.06, 0.06)
    pod(x, (0.4, 4.35, 0.32), 0.75, 0.24, k=B4, rib=B2, stalk=B2, tilt=(0.18, 0.12))
    for c in ((-0.42, 3.6, 0.25), (0.15, 5.0, 0.4), (-0.3, 4.75, -0.3)): flowers(x, c)
    if R.at(1): x.bc(GL, (0.4, 4.25, 0.5), 0.05)


def head(x, R):                                   # BLOOM: umbrella crown of drooping leaves + red young tuft
    neck(x, R, B)
    x.cyl(B, (0, 6.45, 0), 0.3, 0.5, n=8, r2=0.2)
    for i in range(9):
        a = 2 * math.pi * i / 9
        vleaf(x, B if i % 2 else B2, -a, (0, 6.65, 0), 1.55, 0.62, rise=0.45, droop=1.0, th=0.12, n=7, r0=0.15, rib=B2 if i % 2 else B,
              shape=lng, pitch=D(10))
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6
        vleaf(x, B, -a, (0, 6.85, 0), 1.0, 0.5, rise=0.55, droop=0.6, th=0.1, n=5, r0=0.1, rib=B2, shape=lng, pitch=D(25))
    for i in range(4):                                                         # red young leaves hanging from the top
        a = 2 * math.pi * i / 4 + 0.4
        vleaf(x, B3, -a, (0, 7.25, 0), 0.75, 0.32, rise=0.35, droop=0.75, th=0.08, n=4, r0=0.05, shape=lng, pitch=D(30))
    x.st(B3, (0, 6.9, 0), (0.02, 7.45, 0), 0.12)
    if R.at(1):
        for a in (0.5, 2.6, 4.7): x.bc(GL, (0.3 * math.cos(a), 7.0, 0.3 * math.sin(a)), 0.05)


def arms(x, R):                                   # LEAVES: long drooping cacao leaves
    to = petiole(x, R, B, to=(0.9, 5.55, 0.05))
    vleaf(x, B, D(-10), to, 1.95, 0.72, rise=0.35, droop=1.8, th=0.12, n=9, r0=0.0, rib=B2, shape=lng, roll=D(30))
    vleaf(x, B2, D(-50), (0.6, 5.45, 0.06), 1.3, 0.5, rise=0.3, droop=1.1, th=0.1, n=6, r0=0.0, rib=B, shape=lng, roll=D(25))
    vleaf(x, B3, D(30), (1.0, 5.6, 0.02), 0.75, 0.3, rise=0.2, droop=0.6, th=0.07, n=4, r0=0.0, shape=lng)


def shoulders(x, R):                              # FRUITS: hanging ribbed cocoa pods
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.72, 0.1), (2.35, 6.62, 0.15)], 0.07, 0.05)
    pod(x, (1.4, 6.5, 0.12), 1.35, 0.42, k=B, rib=B4, tilt=(0.05, 0.1))
    pod(x, (2.35, 6.52, 0.18), 1.05, 0.34, k=B2, rib=B, tilt=(0.1, 0.05))
    if R.at(1): x.bc(GL, (1.42, 5.9, 0.56), (0.05, 0.08, 0.03))


def reactor(x, R):                                # FROND: leaf fan with a pod
    b = frond_mount(x, R, B3)
    fan(x, B, (0, b[1] - 0.1, -1.12), 5, 1.65, 0.62, 62, 118, rib=B2, th=0.11, kinds=(B, B2), droop=0.15)
    pod(x, (0.0, b[1] + 0.05, -1.35), 0.9, 0.3, k=B4, rib=B3, stalk=B3)
    if R.at(1): x.bc(GL, (0, b[1] + 0.15, -1.2), (0.06, 0.06, 0.04))


def wings(x, R):                                  # VINES: branch with small pods and flowers
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.3), (2.2, 6.75, -1.5), (2.95, 6.6, -1.65), (3.25, 6.2, -1.75)], 0.1, 0.06)
    x.tube(B, [s, (1.25, 5.35, -1.4), (1.95, 4.95, -1.7), (2.5, 4.75, -1.85)], 0.08, 0.05)
    pod(x, (2.2, 6.7, -1.5), 0.7, 0.22, k=B4, rib=B2, stalk=B)
    pod(x, (2.5, 4.72, -1.85), 0.6, 0.2, k=B4, rib=B2, stalk=B)
    for c in ((1.4, 6.3, -1.3), (3.2, 6.15, -1.75), (1.95, 4.9, -1.7)): flowers(x, c, k=B3, eye=B4)
    for (p, yaw) in (((2.95, 6.6, -1.65), -40), ((1.25, 5.35, -1.4), 30)):
        vleaf(x, B2, D(yaw), p, 0.65, 0.3, rise=0.3, droop=0.3, th=0.08, n=4, r0=0.03, shape=lng)


def core(x, R):                                   # SEED: cocoa bean with a split seam and a sprout
    x.ball(B, (0, -0.2, 0), (0.95, 0.75, 0.75), n=12)
    x.b(B4, -0.85, 0.85, -0.22, -0.14, 0.55, 0.72)                                 # seam
    if R.at(1): x.b(GL, -0.6, 0.6, -0.21, -0.15, 0.68, 0.76)                      # T1 glowing seam
    x.ball(B2, (-0.5, 0.2, 0.42), (0.2, 0.12, 0.12), n=6)
    x.b(B2, -0.95, 0.95, -0.9, -0.82, -0.45, 0.45)                                # melted chocolate base
    for px in (-0.6, 0.1, 0.65): x.ball(B2, (px, -0.92, 0.42), (0.1, 0.1, 0.08), n=6)
    x.st(B3, (0.1, 0.48, 0), (0.15, 0.85, 0), 0.1)
    for yaw in (0.3, math.pi - 0.3):
        vleaf(x, B3, yaw, (0.15, 0.82, 0.0), 0.55, 0.3, rise=0.15, droop=0.08, th=0.06, n=4, r0=0.02, pitch=D(25), shape=lng)
