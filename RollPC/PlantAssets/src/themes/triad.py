# TRIAD - Encrypted components (rank 8, T1), seed Hacked (rank 7, T1).
# Idea: three-headed tulip triplet. One stem splits into three tulips (pink centre, yellow + violet sides); everything comes in threes.
# Pot = cream pot with three coloured bands on three feet, stem = stem with a three-way node, bloom = tulip triplet,
# leaves = three strap leaves + a bud, fruits = three hanging buds on a trident twig, frond = strap-leaf fan with a
# trident of small tulips, vines = three-strand braided vine ending in a tri-bud. Seed = bulb with three coloured sprouts.
import math
from pbase import *

PINK, PINK2, YEL, VIO, GREEN, GREEN2 = (1.0, 0.36, 0.60), (1.0, 0.66, 0.80), (1.0, 0.80, 0.20), (0.58, 0.34, 0.92), (0.22, 0.58, 0.28), (0.44, 0.76, 0.34)
CREAM, TAN, SOILC = (0.97, 0.92, 0.82), (0.86, 0.70, 0.50), (0.20, 0.13, 0.10)
THEME = {
    'name': 'triad',
    'colors': {'Body': GREEN, 'Body2': GREEN2, 'Body3': PINK, 'Body4': YEL, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': CREAM, 'Body2': PINK, 'Body3': YEL, 'Body4': VIO},
        'head': {'Body': PINK, 'Body2': YEL, 'Body3': VIO, 'Body4': GREEN},
        'shoulders': {'Body': PINK, 'Body2': YEL, 'Body3': VIO, 'Body4': GREEN},
        'reactor': {'Body': GREEN, 'Body2': GREEN2, 'Body3': PINK, 'Body4': VIO},
        'wings': {'Body': GREEN, 'Body2': GREEN2, 'Body3': PINK, 'Body4': VIO},
        'core': {'Body': TAN, 'Body2': PINK, 'Body3': YEL, 'Body4': VIO},
    },
}
strap = lambda t: max(0.25, math.sin(math.pi * (0.1 + 0.85 * t))) ** 0.6


def tulip(x, c, H, W, k, tip=None, M=None, lean=0.25, R=None):
    f = x.sub(M, c)
    for j, (r, off, h, w, ln) in enumerate(((0.3 * W, 0, H, W, lean), (0.17 * W, 60, H * 0.96, W * 0.85, lean * 0.6))):
        for i in range(3):
            a = D(90 + 120 * i + off)
            g = f.sub(Ry(-a), (r * math.cos(a), 0.03 * j, r * math.sin(a)))
            cup_petal(g, k, h, w, ln, n=5, th=0.13, tipk=tip, stripe=None)
    f.cyl(k, (0, H * 0.4, 0), 0.28 * W, H * 0.7, n=6)
    if R is not None and R.at(1): f.cyl(GL, (0, H * 0.78, 0), 0.07 * W / 0.7, H * 0.12, n=6)
    return f


def bud(x, top, s, k, M=None, tip=None):
    f = x.sub(M, top)
    f.cyl(B4 if k != B4 else B, (0, -0.06 * s, 0), 0.16 * s, 0.14 * s, n=6, r2=0.08 * s)
    for i in range(3):
        a = D(90 + 120 * i)
        g = f.sub(Rz(math.pi) @ Ry(-a), (0.1 * s * math.cos(a), -0.1 * s, 0.1 * s * math.sin(a)))
        cup_petal(g, k, 0.85 * s, 0.62 * s, -0.12 * s, n=5, th=0.12, tipk=tip)


def braid(x, pts, r, w, kinds, turns=3.0, seg=36):
    """three strands twisted around a curve"""
    c = crv(pts, seg)
    for s_ in range(3):
        q = []
        for i, p in enumerate(c):
            d = (c[min(i + 1, seg)] - c[max(i - 1, 0)]).normalized()
            n1 = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))).normalized(); n2 = d.cross(n1)
            a = 2 * math.pi * (turns * i / seg + s_ / 3)
            q.append(tuple(p + (n1 * math.cos(a) + n2 * math.sin(a)) * r))
        for i in range(0, seg, 2): x.st(kinds[s_], q[i], q[min(i + 2, seg)], w, w)


def legs(x, R):                                   # POT: cream pot, three bands, three feet
    prof = [(0.25, 1.0, B), (0.5, 1.22, B), (1.8, 1.35, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.08, band=0.38, clumps=B3)
    rr = lambda y: 1.22 + 0.13 * (y - 0.5) / 1.3 if y < 1.8 else 1.35 - 0.05 * (y - 1.8) / 0.76
    for (y, k) in ((0.85, B4), (1.35, B3), (1.85, B2)):                                # three coloured bands
        x.hring(k, y - 0.13, y + 0.13, rr(y) - 0.02, rr(y) + 0.06, 12)
    for a in (-60, 60):                                                              # 3 feet (third mirrored at back/front)
        f = x.sub(Ry(-D(a))); f.b(B, 0.55, 1.05, 0.0, 0.3, -0.22, 0.22); f.b(B2, 0.9, 1.08, 0.08, 0.26, -0.15, 0.15)
    for i, f in enumerate(x.around(3, -60, 60)):                                    # three small tulip emblems
        y = 2.25; r0 = rr(y) + 0.02
        f.b((B2, B3, B4)[i], r0, r0 + 0.06, y - 0.12, y + 0.12, -0.12, 0.12)
        f.b(B, r0, r0 + 0.05, y - 0.22, y - 0.12, -0.03, 0.03)
    for (px, pz) in ((0.6, 0.45), (0.85, -0.25)): x.bc(B3, (px, SOIL_Y + 0.08, pz), 0.08)


def torso(x, R):                                  # STEM: stem with a three-way node and clasping leaves
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B2)
    for i in range(3):
        a = 2 * math.pi * i / 3 + D(90)
        vleaf(x, (B, B2, B)[i], -a, (0, 2.7, 0), 1.15, 0.42, rise=1.0, droop=0.15, th=0.08, n=6, r0=0.15, pitch=D(55), shape=strap, rib=B2)
    x.cyl(B2, (0, 4.4, 0), 0.4, 0.22, n=6)
    for i in range(3):
        a = 2 * math.pi * i / 3 + D(90); x.bc((B3, B4, B3)[i], (0.42 * math.cos(a), 4.4, 0.42 * math.sin(a)), 0.07)


def head(x, R):                                   # BLOOM: tulip triplet (pink centre, yellow left, violet right)
    neck(x, R, B4)
    x.cyl(B4, (0, 6.4, 0), 0.28, 0.3, n=8)
    x.tube(B4, [(0, 6.4, 0), (0, 6.75, 0.02), (0, 7.05, 0.04)], 0.11, 0.09)
    for sg in (-1, 1): x.tube(B4, [(0, 6.4, 0), (sg * 0.45, 6.5, 0.05), (sg * 0.82, 6.68, 0.1)], 0.1, 0.08)
    tulip(x, (0, 7.02, 0.04), 1.05, 0.95, B, lean=0.3, R=R)
    tulip(x, (0.86, 6.66, 0.1), 0.82, 0.72, B2, M=Rz(D(-22)), lean=0.26, R=R)
    tulip(x, (-0.86, 6.66, 0.1), 0.82, 0.72, B3, M=Rz(D(22)), lean=0.26, R=R)
    for sg in (-1, 1):
        vleaf(x, B4, 0 if sg > 0 else math.pi, (0, 6.3, 0.15), 0.6, 0.26, rise=0.4, droop=0.2, th=0.07, n=4, r0=0.2, pitch=D(10), shape=strap)
    if R.at(1): x.ring(GL, (0, 6.42, 0), 0.28, 0.36, 0.06, n=8)


def arms(x, R):                                   # LEAVES: three strap leaves + a bud
    to = petiole(x, R, B, to=(0.8, 5.55, 0.05))
    for j, (yaw, L, dr, k) in enumerate(((D(-20), 1.7, 1.2, B), (D(15), 1.45, 0.6, B2), (D(-55), 1.25, 0.9, B))):
        vleaf(x, k, yaw, to, L, 0.5, rise=0.5, droop=dr, th=0.1, n=7, r0=0.0, shape=strap, rib=B2 if k == B else B, roll=D(28))
    x.tube(B, [to, (1.2, 5.85, 0.1), (1.45, 6.05, 0.15)], 0.05, 0.04)
    x.sub(None, (1.45, 6.08, 0.15)).cyl(B3, (0, 0.18, 0), 0.14, 0.38, n=6, r2=0.05)
    if R.at(1): x.bc(GL, (1.45, 6.05, 0.3), 0.05)


def shoulders(x, R):                              # FRUITS: three hanging buds on a trident twig
    to = twig(x, R, B4, to=(1.5, 6.6, 0.05))
    for (dx, dz) in ((0.55, 0.0), (0.2, 0.35), (0.2, -0.35)):
        x.tube(B4, [to, (to[0] + dx * 0.6, to[1] + 0.15, to[2] + dz * 0.6), (to[0] + dx, to[1] + 0.05, to[2] + dz)], 0.05, 0.04)
    for (dx, dz, k, s) in ((0.55, 0.0, B, 0.95), (0.2, 0.35, B2, 0.8), (0.2, -0.35, B3, 0.8)):
        top = (to[0] + dx, to[1] + 0.05, to[2] + dz)
        bud(x, hang(x, B4, top, 0.12), s, k)
    if R.at(1): x.bc(GL, (to[0] + 0.25, to[1] + 0.12, to[2]), 0.06)


def reactor(x, R):                                # FROND: strap-leaf fan + trident of small tulips
    b = frond_mount(x, R, B)
    fan(x, B, (0, b[1] - 0.1, -1.1), 5, 1.5, 0.48, 60, 120, rib=B2, th=0.1, kinds=(B, B2), droop=0.1)
    for (dx, h, k) in ((0, 6.45, B3), (-0.55, 6.05, B4), (0.55, 6.05, 'Body3')):
        x.tube(B, [(0, b[1], -1.25), (dx * 0.6, h - 0.5, -1.35), (dx, h - 0.1, -1.4)], 0.06, 0.05)
        tulip(x, (dx, h - 0.12, -1.4), 0.55, 0.52, k, lean=0.12)
    if R.at(1): x.bc(GL, (0, b[1] + 0.2, -1.22), (0.06, 0.06, 0.04))


def wings(x, R):                                  # VINES: three-strand braid ending in a tri-bud
    s = vine_root(x, R, B)
    path = [s, (1.35, 6.3, -1.3), (2.2, 6.8, -1.55), (2.85, 6.7, -1.7), (3.15, 6.2, -1.8)]
    braid(x, path, 0.09, 0.08, (B, B2, B3))
    for (dx, dz, k) in ((0.0, 0.0, B3), (0.16, -0.12, B4), (-0.14, -0.1, B2)):
        bud(x, (3.15 + dx, 6.05, -1.8 + dz), 0.6, k)
    x.tube(B2, [s, (1.25, 5.35, -1.4), (2.0, 4.9, -1.65), (2.55, 4.85, -1.85)], 0.07, 0.05)
    for (p, yaw) in (((1.7, 6.6, -1.4), 40), ((2.55, 4.85, -1.85), -30), ((1.6, 5.15, -1.5), 60)):
        vleaf(x, B, D(yaw), p, 0.6, 0.28, rise=0.3, droop=0.2, th=0.07, n=4, r0=0.03, shape=strap)
    if R.at(1):
        for t in (0.3, 0.55, 0.8): x.bc(GL, tuple(crv(path, 20)[int(t * 20)] + Vector((0, 0.13, 0))), 0.05)


def core(x, R):                                   # SEED: bulb with three coloured sprouts
    seed_base(x, R, DK)
    x.ball(B, (0, -0.3, 0), (0.88, 0.8, 0.88), n=10)
    x.taper(B, (0, 0.2, 0), (0, 0.62, 0), 0.85, 0.3)
    for a in (0.3, 1.5, 2.7, 3.9, 5.1):
        ca, sa = math.cos(a), math.sin(a); x.st(DK, (0.84 * ca, -0.55, 0.84 * sa), (0.6 * ca, 0.15, 0.6 * sa), 0.05)
    for i, (k, a) in enumerate(((B2, 90), (B3, 210), (B4, 330))):
        ar = D(a); tip = (0.42 * math.cos(ar), 0.9, 0.42 * math.sin(ar))
        x.st(B4 if k != B4 else B3, (0.1 * math.cos(ar), 0.6, 0.1 * math.sin(ar)), tip, 0.08)
        bud(x, tip, 0.5, k, M=Rz(math.pi))
    if R.at(1): x.ring(GL, (0, -0.3, 0), 0.86, 0.92, 0.12, n=10)
    for a in (0.5, 2.6, 4.4): x.st(DK, (0.3 * math.cos(a), -1.0, 0.3 * math.sin(a)), (0.42 * math.cos(a), -1.22, 0.42 * math.sin(a)), 0.07)
