# DIVER - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: CORAL PLANT (plant first: a big branching coral crown; diving helmet = the accent "bubble pod" at its heart).
# Pot = brass diving-bell pot with rivet bands, aqua portholes, shells and a starfish; stem = coral trunk with polyp
# bumps and side branchlets; bloom = brass diving-helmet pod (aqua portholes, valve) crowned by wide branching coral
# antlers with polyp tips, rising bubbles (T2), orbiting bubbles + purple inner tines (T3); leaves = purple gorgonian
# sea-fan lattice; fruits = hanging bubble-pod grapes + a mini helmet pod; frond = big coral sea-fan lattice; vines =
# teal kelp vines with bubbles and starfish. Seed = mini diving helmet + spinning bubble ring.
import math
from mathutils import Vector, Matrix
from pbase import *

CORAL, BRASS, AQUA, DEEP, CREAM, PURP, KELP = (1.0, 0.42, 0.38), (0.95, 0.68, 0.22), (0.25, 0.88, 0.92), (0.10, 0.25, 0.55), \
    (1.0, 0.90, 0.78), (0.58, 0.30, 0.90), (0.10, 0.55, 0.62)
THEME = {
    'name': 'diver',
    'colors': {'Body': CORAL, 'Body2': BRASS, 'Body3': AQUA, 'Body4': CREAM, 'Dark': (0.06, 0.08, 0.16),
               'Ring1': AQUA, 'Ring2': BRASS},
    'slot_colors': {
        'legs': {'Body': BRASS, 'Body2': DEEP, 'Body3': AQUA, 'Body4': CORAL},
        'arms': {'Body': PURP, 'Body2': CORAL, 'Body3': AQUA, 'Body4': CREAM},
        'wings': {'Body': KELP, 'Body2': CORAL, 'Body3': AQUA, 'Body4': CREAM},
        'core': {'Body': BRASS, 'Body2': DEEP, 'Body3': AQUA, 'Body4': CORAL},
    },
}


def coral(x, R, a, d, L, r, depth, k=B, tip=B4, spread=32, out=None):
    """branching coral: tine a->a+d*L, then splits in two (rotated about 'out' axis) until depth 0; polyp tips"""
    a = Vector(a); d = Vector(d).normalized(); b = a + d * L
    horn(x, k, [tuple(a), tuple(b)], r, r * 0.7, n=5, seg=1)
    if depth == 0:
        x.bc(GL if (R.at(2) and int(abs(b.x + b.z) * 10) % 3 == 0) else tip, tuple(b), r * 1.05)
        return
    ax = Vector(out) if out else d.cross(Vector((0, 1, 0)))
    if ax.length < 0.1: ax = Vector((1, 0, 0))
    ax.normalize()
    for sg in (1, -1):
        M = Matrix.Rotation(D(spread * sg), 3, ax)
        coral(x, R, b, M @ d, L * 0.72, r * 0.72, depth - 1, k, tip, spread, out)


def porthole(x, c, r, M, glass=B3, frame=B2):
    f = x.sub(M, c)
    torus(f, frame, (0, 0, 0), r, r * 0.22, n=10, m=5)
    f.cyl(glass, (0, -0.02, 0), r * 0.95, 0.06, n=10)
    return f


def helmet(x, R, c, s, k=B2, glass=B3):
    f = x.sub(None, c, s)
    puff(f, k, (0, 0, 0), 0.62, ry=0.58, n=12)
    porthole(f, (0, 0.0, 0.58), 0.3, Rx(D(90)), glass, k)
    for sd in (1, -1): porthole(f, (0.58 * sd, 0.05, 0.0), 0.17, Rz(D(-90 * sd)), glass, k)
    f.cyl(k, (0, -0.55, 0), 0.5, 0.14, n=10)
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6; f.bc(DK, (0.52 * math.cos(a), -0.55, 0.52 * math.sin(a)), 0.045)
    f.cyl(k, (0, 0.62, 0), 0.12, 0.12, n=6)
    return f


def lattice(x, k, base, M, R_, a0, a1, nr=6, rings=(0.45, 0.72, 0.95), w=0.06, kk=None):
    """gorgonian sea-fan lattice in the local XY plane (face +Z) of frame (M, base): radial ribs + arc chords"""
    f = x.sub(M, base); n = nr
    ang = [D(a0 + (a1 - a0) * i / (n - 1)) for i in range(n)]
    for i, a in enumerate(ang):
        f.st(k, (0, 0, 0), (R_ * math.cos(a), R_ * math.sin(a), 0.0), w * 1.3, w * 1.3)
    for j, t in enumerate(rings):
        for i in range(n - 1):
            p0 = (R_ * t * math.cos(ang[i]), R_ * t * math.sin(ang[i]), 0.012 * (j % 2))
            p1 = (R_ * t * math.cos(ang[i + 1]), R_ * t * math.sin(ang[i + 1]), 0.012 * (j % 2))
            f.st(kk or k, p0, p1, w, w * 0.9)
    return f


def legs(x, R):                                   # POT: brass diving bell, portholes, shells, starfish
    prof = [(0.0, 1.05, B), (0.3, 1.2, B), (1.5, 1.28, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.35, clumps=B4)
    for y in (0.62, 2.3):
        for f in x.around(7, -84, 84): f.bc(B2, (1.27, y, 0), 0.05)
    for i, f in enumerate(x.around(3, -60, 60)):
        porthole(f, (1.27, 1.5, 0), 0.26, Rz(D(-90)), B3, B)
        if R.at(2) and i == 1: puff(f, GL, (1.31, 1.5, 0), 0.08, ry=0.03, n=6, M=Rz(D(-90)))
    x.star(B4, (0.6, SOIL_Y + 0.06, 0.35), 0.28, th=0.08, n=5, M=Rx(D(-90)))
    lathe(x, B4, (0.75, SOIL_Y, -0.45), [(0.0, 0.2), (0.12, 0.17), (0.2, 0.0)], n=8, lobes=6, dent=0.2)


def torso(x, R):                                  # STEM: coral trunk with polyps and branchlets
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B), n=8, collar=B2)
    for i in range(14):
        a = 2.4 * i; y = 2.85 + 0.22 * i; r = 0.38 - 0.005 * i
        puff(x, B4 if i % 3 else B3, (r * math.cos(a), y, r * math.sin(a)), 0.07, n=5)
    for (sd, y) in ((1, 3.7), (-1, 4.6), (1, 5.2)):
        coral(x, R, (0.3 * sd, y, 0.05), (sd * 0.8, 1, 0.2), 0.32, 0.07, 1, spread=35, out=(0, 0, 1))


def head(x, R):                                   # BLOOM: brass helmet pod + branching coral crown
    neck(x, R, B2)
    helmet(x, R, (0, 6.82, 0.1), 1.0)
    for i in range(5):                                                        # main coral branches
        a = D(-90 + 72 * i + 36)
        d = Vector((math.cos(a) * 0.9, 0.47, math.sin(a) * 0.9))
        base = (0.35 * math.cos(a), 7.06, 0.35 * math.sin(a) + 0.05)
        coral(x, R, base, d, 0.66, 0.18, 2, spread=30)
    coral(x, R, (0, 7.3, 0.0), (0, 1, 0.15), 0.3, 0.1, 1, spread=35, out=(0, 0, 1))
    if R.at(2):
        for (px, py, pz, r) in ((0.2, 7.0, 0.95, 0.08), (0.35, 7.25, 1.05, 0.06), (0.15, 7.5, 1.1, 0.05)): puff(x, GL, (px, py, pz), r, n=6)
    if R.at(3):
        for i in range(4):
            a = D(45 + 90 * i)
            coral(x, R, (0.2 * math.cos(a), 7.4, 0.2 * math.sin(a)), (math.cos(a) * 0.4, 1, math.sin(a) * 0.4), 0.3, 0.07, 1, k=B3, tip=B4, spread=30)
        orbit(x, (0, 7.6, 0.0), 1.85, 10, M=Rx(D(10)), kinds=(B3, GL, AC), size=0.08)


def arms(x, R):                                   # LEAVES: purple gorgonian sea-fan
    petiole(x, R, B, to=(0.75, 5.5, 0.1))
    lattice(x, B, (0.75, 5.45, 0.12), Ry(D(-12)) @ Rx(D(-10)), 1.45, -30, 30, nr=6, rings=(0.38, 0.62, 0.84, 1.0), w=0.07, kk=B)
    for (u, v) in ((1.0, 0.25), (1.35, -0.12), (1.2, 0.6)): puff(x, B4, (0.75 + u, 5.45 + v, 0.15), 0.07, n=6)
    if R.at(2): puff(x, GL, (0.82, 5.5, 0.2), 0.08, n=6)
    if R.at(3): motes(x, (1.9, 5.8, 0.2), 0.75, 7, (GL, AC, B3), seed=5, size=0.05, yr=0.45)


def shoulders(x, R):                              # FRUITS: bubble-pod grapes + mini helmet
    to = twig(x, R, B, to=(1.3, 6.5, 0.0))
    x.tube(B, [to, (1.9, 6.65, 0.0), (2.4, 6.45, 0.0)], 0.07, 0.05)
    for i, (dx, dy, dz, r) in enumerate(((0, -0.25, 0, 0.2), (0.2, -0.5, 0.1, 0.17), (-0.18, -0.5, -0.05, 0.17), (0.0, -0.75, 0.05, 0.15),
                                          (0.18, -0.95, -0.05, 0.12), (-0.12, -0.98, 0.1, 0.11))):
        puff(x, B3, (1.3 + dx, 6.5 + dy, dz), r, n=8)
        puff(x, GL if R.at(2) else B4, (1.3 + dx + r * 0.35, 6.5 + dy + r * 0.4, dz + r * 0.5), r * 0.22, n=6)
    hang(x, B, (2.4, 6.45, 0.0), 0.15)
    helmet(x, R, (2.4, 5.85, 0.05), 0.55)
    if R.at(3): motes(x, (1.9, 5.7, 0.05), 0.6, 6, (GL, AC, B3), seed=8, size=0.045, yr=0.35)


def reactor(x, R):                                # FROND: big coral sea-fan lattice
    frond_mount(x, R, B2)
    lattice(x, B, (0, 4.9, -1.3), None, 2.0, 62, 118, nr=7, rings=(0.35, 0.58, 0.8, 1.0), w=0.075, kk=B4)
    for i in range(7):
        a = D(62 + 56 * i / 6); puff(x, GL if (R.at(2) and i % 2) else B4, (2.0 * math.cos(a), 4.9 + 2.0 * math.sin(a) - 0.02, -1.3), 0.08, n=6)
    if R.at(3): orbit(x, (0, 5.9, -1.3), 0.85, 6, M=Rx(D(90)), kinds=(GL, B3), size=0.06)


def wings(x, R):                                  # VINES: kelp vines, bubbles, starfish
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.7, 7.25, -1.5), (3.05, 7.05, -1.55)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.5, -1.45), (2.6, 4.2, -1.55), (3.0, 4.2, -1.55)], 0.1)):
        c = crv(pts, 8); x.tube(B, pts, r0, 0.05)
        for i in (2, 4, 6):
            p = c[i]; vleaf(x, B, D(-20), tuple(p), 0.45, 0.2, rise=0.25, droop=0.1, th=0.05, n=4, r0=0.0, roll=D(40))
            puff(x, B3, (p[0], p[1] + 0.3, p[2] + 0.1), 0.06 + 0.01 * i, n=6)
        e = c[-1]; x.star(B2, (e[0], e[1], e[2] + 0.12), 0.25, th=0.08, n=5)
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B3), seed=22, size=0.05, yr=1.0)


def core(x, R):                                   # SEED: mini diving helmet + spinning bubble ring
    seed_base(x, R, DK)
    helmet(x, R, (0, 0.05, 0), 1.4, k=B, glass=B3)
    if R.at(1): puff(x, GL, (0, 0.05, 0.86), 0.18, ry=0.04, n=8, M=Rx(D(90)))
    torus(x, 'Ring2', (0, 0, 0), 1.22, 0.06, M=Rx(D(90)), n=18, m=5)
    orbit(x, (0, 0, 0), 1.22, 8, M=Rx(D(90)), kinds=('Ring1',), size=0.15)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
