# NEBULA - Root components (rank 10 -> T2 via THEME['tierup'], wave 5 lead decision), seed Root (T2).
# Idea: cosmic purple tree. Plant first: a twisted violet trunk carrying a brick NEBULA CLOUD canopy (stacked slabs
# banded purple / magenta / blue like a gas cloud) speckled with stars, an orbit ring and a floating ringed planet.
# Pot = planet pot with a Saturn ring flange + stars, stem = two-strand twisted trunk with star knots,
# bloom = nebula cloud canopy, leaves = stardust leaves with star tips, fruits = hanging planets (ringed + cratered),
# frond = comet-tail fan with a crescent moon, vines = galaxy-spiral tendrils with star drops.
# Seed = banded planet seed with a mini planet topper (planete) and a spinning orbit ring with moons (Ring1).
import math
from mathutils import Vector
from pbase import *

PURP, MAG, BLUE, STARC, INK = (0.40, 0.18, 0.70), (0.86, 0.26, 0.72), (0.22, 0.30, 0.86), (1.0, 0.92, 0.55), (0.08, 0.06, 0.16)
VIOL, TEAL = (0.58, 0.42, 0.95), (0.20, 0.75, 0.85)
THEME = {
    'name': 'nebula', 'tierup': (10, 2),
    'colors': {'Body': PURP, 'Body2': MAG, 'Body3': BLUE, 'Body4': STARC, 'Dark': INK, 'Ring1': TEAL, 'Ring2': STARC},
    'slot_colors': {
        'legs': {'Body': (0.16, 0.12, 0.36), 'Body2': VIOL, 'Body3': MAG, 'Body4': STARC},
        'torso': {'Body': (0.30, 0.16, 0.50), 'Body2': VIOL, 'Body3': MAG, 'Body4': STARC},
        'arms': {'Body': PURP, 'Body2': VIOL, 'Body3': BLUE, 'Body4': STARC},
    },
}


def tip_pt(to, yaw, roll, L, rise, droop):
    return Vector(to) + Ry(D(yaw)) @ (Rx(D(roll)) @ Vector((L, rise - droop, 0)))


def legs(x, R):                                   # POT: planet pot with a Saturn ring + stars
    prof = [(0.0, 0.75, B), (0.3, 1.05, B), (0.8, 1.28, B), (1.5, 1.34, B), (2.2, 1.24, B), (2.56, 1.22, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.5, clumps=B4)
    x.hring(B2, 1.40, 1.52, 1.25, 1.46, 12)                                       # ring flange
    x.hring(B3, 1.28, 1.40, 1.25, 1.40, 12)
    for i, f in enumerate(x.around(3, -60, 60)):
        f.star(B4, (1.29, 2.0 - 0.12 * (i % 2), 0), 0.17 if i != 1 else 0.22, th=0.08, M=Ry(D(90)))
        f.star(B3, (1.3, 0.95, 0.15), 0.11, th=0.06, M=Ry(D(90)))
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.47, 1.46, 0), (0.035, 0.05, 0.08))


def torso(x, R):                                  # STEM: two-strand twisted trunk with star knots
    pts = [(0, 2.5, 0), (0.12, 3.5, 0.05), (-0.1, 4.6, -0.05), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.3, kinds=(B, B, B2), n=8, collar=B3)
    q = []
    for i in range(15):
        t = i / 14; a = t * 2 * math.pi * 1.1 + 2.0; r = 0.4 - 0.1 * t
        q.append((r * math.cos(a), 2.7 + 3.0 * t, r * math.sin(a)))
    x.tube(B2, q, 0.12, 0.08)
    for (y, a) in ((3.2, 1.2), (4.25, 3.6), (5.15, 5.8)):
        x.star(B4, (0.44 * math.cos(a), y, 0.44 * math.sin(a)), 0.17, th=0.06, M=Ry(math.pi / 2 - a))
    vleaf(x, B3, D(-30), (0.3, 3.9, 0.1), 0.6, 0.28, rise=0.4, droop=0.3, n=4, r0=0.0, roll=D(15), tipk=B4)


def head(x, R):                                   # BLOOM: nebula cloud canopy + orbit ring + floating planet
    neck(x, R, B)
    x.cyl(B, (0, 6.45, 0), 0.3, 0.45, n=8)
    puff(x, B, (0, 7.33, 0), 1.25, 0.84, n=12, kinds=(B3, B, B2, B2, B, B3))
    puff(x, B2, (1.22, 7.66, 0.12), 0.68, 0.5, kinds=(B, B2, B3, B3, B2, B), rot=0.3)
    puff(x, B3, (-1.2, 7.64, 0.05), 0.68, 0.48, kinds=(B2, B3, B, B, B3, B2), rot=0.1)
    puff(x, B, (0.15, 7.66, -0.82), 0.78, 0.5, kinds=(B3, B, B2, B2, B, B3), rot=0.2)
    puff(x, B2, (-0.3, 7.86, 0.45), 0.52, 0.32, kinds=(B, B2, B2, B2, B2, B), rot=0.4)
    for (c, r) in (((0.55, 7.55, 1.06), 0.2), ((-0.75, 7.25, 0.95), 0.15), ((1.55, 7.75, 0.6), 0.14), ((-1.45, 7.85, 0.5), 0.13), ((0.1, 7.05, 1.0), 0.12)):
        x.star(B4, c, r, th=0.07)
    f = x.sub(Rx(D(18)) @ Rz(D(-8)), (0, 7.35, 0))                                # orbit ring of star dots
    for i in range(22):
        a = 2 * math.pi * i / 22
        f.bc(GL if (i % 4 == 0 and R.at(1)) else B4, (1.82 * math.cos(a), 0, 1.82 * math.sin(a)), (0.06, 0.05, 0.06))
    if R.at(1): motes(x, (0, 7.4, 0.1), 1.25, 10, (GL, B4), seed=11, size=0.045, yr=0.75)
    if R.at(2):                                                                     # floating ringed planet
        x.vball(B3, (-1.05, 8.0, 0.55), 0.18, n=3, kinds=(B3, B2))
        x.sub(Rz(D(25)), (-1.05, 8.0, 0.55)).ring(B4, (0, 0, 0), 0.24, 0.33, 0.04, n=10)


def arms(x, R):                                   # LEAVES: stardust leaves with star tips
    to = petiole(x, R, B, to=(0.95, 5.6, 0.05))
    for (yaw, L, W, rise, droop, roll, k) in ((-5, 1.9, 0.82, 0.45, 0.95, 25, B), (-45, 1.4, 0.58, 0.5, 0.75, 15, B2), (35, 1.3, 0.54, 0.75, 0.4, -12, B3)):
        vleaf(x, k, D(yaw), to, L, W, rise=rise, droop=droop, n=7, r0=0.0, rib=GL if R.at(1) else B4, roll=D(roll), tipk=B4)
        t = tip_pt(to, yaw, roll, L, rise, droop) + Ry(D(yaw)) @ Vector((0.14, 0.05, 0))
        x.star(B4, tuple(t), 0.15, th=0.06)
    if R.at(2): motes(x, (2.0, 6.15, 0.2), 0.45, 5, (GL, B4), seed=5, size=0.045, yr=0.25)


def shoulders(x, R):                              # FRUITS: hanging planets (ringed + cratered)
    to = twig(x, R, B, to=(1.4, 6.62, 0.05))
    x.tube(B, [to, (1.95, 6.82, 0.1), (2.42, 6.66, 0.1)], 0.07, 0.05)
    b = hang(x, B4, (1.4, 6.62, 0.05), 0.3); c = (1.4, b[1] - 0.48, 0.05)
    x.cyl(B4, (b[0], b[1] - 0.03, b[2]), 0.12, 0.08, n=6)
    puff(x, B2, c, 0.5, kinds=(B2, B, B2, B3, B2, B2))
    x.sub(Rz(D(-20)) @ Rx(D(15)), c).ring(B4, (0, 0, 0), 0.62, 0.84, 0.06, n=12)
    b2 = hang(x, B4, (2.42, 6.66, 0.1), 0.24); c2 = (2.42, b2[1] - 0.36, 0.1)
    puff(x, B3, c2, 0.36, n=8, kinds=(B3, B, B3, B, B3, B))
    for (dx, dy, s) in ((0.12, 0.08, 0.08), (-0.1, -0.12, 0.06), (0.05, -0.02, 0.05)):
        x.bc(DK, (c2[0] + dx, c2[1] + dy, c2[2] + 0.335), (s, s, 0.03))
    if R.at(1): x.bc(GL, (c[0] - 0.1, c[1] + 0.12, c[2] + 0.47), (0.08, 0.06, 0.02))
    if R.at(2):
        x.vball(GL, (c2[0] + 0.45, c2[1] + 0.3, c2[2] + 0.1), 0.08, n=2)
        motes(x, (1.9, 5.9, 0.1), 0.6, 4, (GL, B4), seed=12, size=0.04, yr=0.3)


def reactor(x, R):                                # FROND: comet-tail fan + crescent moon
    frond_mount(x, R, B)
    fan(x, B, (0, 4.75, -1.05), 7, 1.75, 0.46, 64, 116, kinds=(B, B2, B3), rib=GL if R.at(1) else B4, tipk=B4, dz=-0.07)
    cm = Vector((0, 6.15, -1.85)); pts = []
    for i in range(11):                                                             # crescent (opening up-right)
        a = D(100 + 26 * i); w = 0.08 + 0.2 * math.sin(math.pi * i / 10)
        pts.append((cm + Vector((math.cos(a), math.sin(a), 0)) * (0.62 - w / 2), w))
    for (p0, w0), (p1, w1) in zip(pts[:-1], pts[1:]):
        x.st(B4, tuple(p0), tuple(p1 + (p1 - p0) * 0.1), max(w0, w1) * 1.6, 0.14, up=(0, 0, 1))
    x.bc(GL if R.at(1) else B4, (0, 4.75, -0.97), (0.14, 0.14, 0.05))
    if R.at(2): motes(x, (0, 6.1, -1.3), 0.68, 6, (GL, B4), seed=9, size=0.05, yr=0.6)


def wings(x, R):                                  # VINES: galaxy-spiral tendrils with star drops
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.3, 6.4, -1.2), (2.2, 6.95, -1.5), (3.0, 6.7, -1.6), (3.25, 6.2, -1.6), (2.98, 5.88, -1.6), (2.76, 6.12, -1.6)], 0.1, 0.05)
    x.tube(B2, [s, (1.2, 5.3, -1.3), (1.9, 4.7, -1.5), (2.6, 4.45, -1.6), (2.92, 4.72, -1.6), (2.72, 5.0, -1.6)], 0.08, 0.04)
    x.star(B4, (2.98, 6.2, -1.62), 0.22, th=0.08)
    x.star(B4, (2.6, 4.78, -1.62), 0.18, th=0.08)
    for (top, L, r) in (((2.2, 6.9, -1.5), 0.45, 0.14), ((1.65, 4.95, -1.42), 0.35, 0.12), ((1.45, 6.6, -1.3), 0.3, 0.1)):
        b = hang(x, B4, top, L, w=0.035); x.star(B4, (b[0], b[1] - r, b[2]), r, th=0.06)
    vleaf(x, B3, D(-20), (1.3, 6.4, -1.2), 0.7, 0.3, rise=0.4, droop=0.3, n=4, r0=0.0, tipk=B4)
    vleaf(x, B2, D(-60), (1.9, 4.72, -1.5), 0.6, 0.26, rise=0.3, droop=0.3, n=4, r0=0.0, tipk=B4)
    if R.at(1):
        for p in ((1.75, 6.75, -1.4), (2.75, 6.9, -1.6), (2.3, 4.5, -1.58)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.6, -1.4), 0.7, 6, (GL, B4), seed=21, size=0.045, yr=0.9)


def core(x, R):                                   # SEED: banded planet + planete topper + orbit ring with moons
    seed_base(x, R, DK)
    puff(x, B, (0, 0, 0), 0.84, 0.86, n=12, kinds=(B3, B, B2, B2, B, B3))
    x.sub(Rz(D(18))).ring(B4, (0, 0, 0), 0.8, 0.92, 0.1, n=12)
    for (c, r) in (((0.3, 0.35, 0.8), 0.14), ((-0.35, -0.25, 0.78), 0.11)): x.star(B4, c, r, th=0.06)
    x.cyl(B, (0.1, 0.9, 0), 0.08, 0.2, n=6)                                         # topper: mini planet
    x.vball(B3, (0.18, 1.2, 0), 0.24, n=3, kinds=(B3, B2, B3))
    x.sub(Rz(D(-20)), (0.18, 1.2, 0)).ring(B4, (0, 0, 0), 0.3, 0.42, 0.05, n=10)
    if R.at(1): x.b(GL, -0.18, 0.18, -0.12, 0.12, 0.79, 0.84)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(18):                                                             # orbit ring (Ring1, XY plane)
        t0 = 2 * math.pi * i / 18; t1 = 2 * math.pi * (i + 1) / 18; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.07, 0.07, up=(0, 0, 1))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.4
        x.vball('Ring1', (1.2 * math.cos(a), 1.2 * math.sin(a), 0), 0.13, n=2)
