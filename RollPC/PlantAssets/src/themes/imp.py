# IMP - Encrypted components (rank 8, T1), seed Hacked (rank 7, T1).
# Idea: devil-horn chili pepper plant. A real chili bush whose two biggest red chilis curve up like devil horns; cheeky
# slit-eyed leaf face, spade-tipped devil-tail vine. Pot = dark cauldron pot with flame tongues, stem = green stem with
# small chilis, bloom = leafy chili bush with two horn chilis + white chili flowers, leaves = glossy pepper leaves with
# a hanging chili, fruits = hanging curved chilis, frond = flame-shaped leaf fan with an upright chili,
# vines = devil-tail vine with a spade tip. Seed = red devil seed with two little horns and a flame sprout.
import math
from pbase import *

RED, RED2, ORNG, LEAF, LEAF2, WHITE = (0.90, 0.10, 0.10), (0.62, 0.05, 0.10), (1.0, 0.48, 0.08), (0.20, 0.52, 0.20), (0.42, 0.72, 0.28), (0.98, 0.96, 0.90)
POTC, POTC2, SOILC = (0.20, 0.12, 0.22), (0.34, 0.18, 0.32), (0.20, 0.13, 0.10)
THEME = {
    'name': 'imp',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': RED, 'Body4': ORNG, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': POTC, 'Body2': POTC2, 'Body3': RED, 'Body4': ORNG},
        'head': {'Body': LEAF, 'Body2': LEAF2, 'Body3': RED, 'Body4': WHITE},
        'shoulders': {'Body': RED, 'Body2': ORNG, 'Body3': LEAF, 'Body4': RED2},
        'reactor': {'Body': LEAF, 'Body2': RED, 'Body3': ORNG, 'Body4': LEAF2},
        'wings': {'Body': RED2, 'Body2': RED, 'Body3': LEAF, 'Body4': ORNG},
        'core': {'Body': RED, 'Body2': RED2, 'Body3': LEAF, 'Body4': ORNG},
    },
}
oval = lambda t: max(0.2, math.sin(math.pi * (0.08 + 0.84 * t))) ** 0.9


def chili(x, pts, r0, k=B, cap=B3, tipk=None, n=10):
    """curved tapering chili pod from the stalk end pts[0] to the tip pts[-1] + star calyx"""
    c = crv(pts, n)
    for i in range(n):
        t = (i + 0.5) / n; r = r0 * (1.0 - 0.85 * t ** 1.4) * (0.85 + 0.15 * math.sin(math.pi * min(1, t * 3)))
        x.st(tipk if (tipk and i >= n - 2) else k, tuple(c[i]), tuple(c[i + 1] + (c[i + 1] - c[i]) * 0.2), 2 * r, 2 * r)
    d = (c[1] - c[0]).normalized(); p0 = c[0] - d * 0.04
    x.cyl(cap, tuple(p0), r0 * 0.9, 0.08, n=6) if abs(d.y) > 0.7 else x.bc(cap, tuple(p0), r0 * 0.7)
    x.st(cap, tuple(p0), tuple(p0 - d * 0.22 + Vector((0, 0.05, 0))), 0.07)
    for i in range(5):
        a = 2 * math.pi * i / 5; s1 = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized(); s2 = d.cross(s1)
        x.taper(cap, tuple(p0), tuple(p0 + (s1 * math.cos(a) + s2 * math.sin(a)) * r0 * 1.2 + d * 0.08), 0.1, 0.02)


def flame(f, k, h, w, tipk=None, th=0.1):
    """flat flame tongue in local XY (face +Z), base at origin"""
    f.hull(k, [(sx * w, 0, z) for sx in (-1, 1) for z in (-th / 2, th / 2)] + [(sx * w * 0.8, h * 0.45, z) for sx in (-1, 1) for z in (-th / 2, th / 2)] +
           [(w * 0.3, h, 0)])
    if tipk: f.hull(tipk, [(sx * w * 0.45, h * 0.2, th / 2 + z) for sx in (-1, 1) for z in (0.0, 0.03)] + [(w * 0.15, h * 0.7, th / 2), (w * 0.15, h * 0.7, th / 2 + 0.03)])


def legs(x, R):                                   # POT: dark cauldron pot with flame tongues
    prof = [(0.0, 0.8, B), (0.3, 1.15, B), (1.3, 1.4, B), (2.3, 1.28, B), (2.56, 1.22, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.14, band=2.32, clumps=B3)
    for i, f in enumerate(x.around(6, -84, 84)):                                    # flame tongues around the belly
        r = 1.36; h = (0.95, 0.7, 1.05, 0.75, 1.0, 0.7)[i]
        g = f.sub(Ry(D(90)), (r + 0.02, 0.45, 0))
        flame(g, B3, h, 0.2, tipk=B4, th=0.08)
    for f in x.around(3, -60, 60): f.b(B2, 0.5, 0.95, 0.0, 0.2, -0.16, 0.16)        # stubby feet
    for (px, pz) in ((0.55, 0.5), (0.8, -0.3)):
        chili(x, [(px, SOIL_Y + 0.1, pz), (px + 0.2, SOIL_Y + 0.08, pz + 0.1), (px + 0.38, SOIL_Y + 0.12, pz + 0.25)], 0.08, k=B3, cap=B2)


def torso(x, R):                                  # STEM: green stem with small chilis + leaves
    pts = [(0, 2.5, 0), (0.07, 3.5, 0.03), (-0.05, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B, B2), n=8, collar=B2)
    for (a, y, yaw) in ((D(30), 3.7, -30), (D(200), 4.6, 160)):
        vleaf(x, B2, D(yaw), (0.3 * math.cos(a), y, -0.3 * math.sin(a)), 0.7, 0.34, rise=0.3, droop=0.3, th=0.07, n=4, r0=0.0, shape=oval, rib=B)
    chili(x, [(0.33, 4.15, 0.2), (0.45, 3.85, 0.3), (0.48, 3.5, 0.35)], 0.1, k=B3, cap=B)
    chili(x, [(-0.3, 5.0, 0.25), (-0.42, 4.7, 0.32), (-0.4, 4.4, 0.4)], 0.09, k=B4, cap=B)


def head(x, R):                                   # BLOOM: chili bush with two devil-horn chilis + slit-eyed face
    neck(x, R, B)
    x.ball(B, (0, 6.88, 0), (1.0, 0.72, 0.92), n=10)
    x.ball(B2, (0, 7.2, -0.1), (0.75, 0.5, 0.7), n=8)
    for i in range(7):                                                              # pepper leaves around the bush
        a = 2 * math.pi * (i + 0.5) / 7
        vleaf(x, B2 if i % 2 else B, -a, (0, 6.7 + 0.08 * (i % 2), 0), 0.95, 0.5, rise=0.3, droop=0.4, th=0.09, n=5, r0=0.65, shape=oval, rib=B)
    for sg in (-1, 1):                                                              # devil-horn chilis
        chili(x, [(sg * 0.5, 7.35, 0.05), (sg * 0.95, 7.55, 0.1), (sg * 1.3, 7.85, 0.05), (sg * 1.35, 8.15, -0.05)], 0.26, k=B3, cap=B)
    for sg in (-1, 1): x.hull(DK, [(sg * 0.06, 6.8, z) for z in (0.8, 0.96)] + [(sg * 0.64, 7.08, z) for z in (0.8, 0.96)] + [(sg * 0.6, 6.76, z) for z in (0.8, 0.96)])
    for sg in (-1, 1):                                                              # slanted slit eyes
        x.hull(EY if R.at(1) else B4, [(sg * 0.12, 6.86, z) for z in (0.95, 1.01)] + [(sg * 0.56, 7.0, z) for z in (0.95, 1.01)] +
               [(sg * 0.5, 6.84, z) for z in (0.95, 1.01)] + [(sg * 0.2, 6.78, z) for z in (0.95, 1.01)])
    x.hull(B4, [(-0.32, 6.72, z) for z in (0.95, 1.0)] + [(0.32, 6.72, z) for z in (0.95, 1.0)] + [(0.0, 6.66, z) for z in (0.95, 1.0)])  # grin
    for (px, py, pz) in ((0.55, 7.5, -0.4), (-0.45, 7.5, -0.5), (0.0, 7.6, -0.2)):   # white chili flowers on top
        x.bc(B4, (px, py, pz), (0.13, 0.04, 0.13)); x.bc(B3, (px, py + 0.05, pz), 0.05)


def arms(x, R):                                   # LEAVES: glossy pepper leaves + hanging chili
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    vleaf(x, B, D(-15), to, 1.75, 0.8, rise=0.35, droop=1.1, th=0.11, n=7, r0=0.0, shape=oval, rib=B2, roll=D(30))
    vleaf(x, B2, D(-55), (0.6, 5.5, 0.06), 1.2, 0.56, rise=0.3, droop=0.8, th=0.1, n=5, r0=0.0, shape=oval, rib=B, roll=D(25))
    vleaf(x, B2, D(35), (0.9, 5.6, 0.0), 1.1, 0.5, rise=0.5, droop=0.3, th=0.09, n=5, r0=0.0, shape=oval, rib=B)
    chili(x, [(1.5, 5.3, 0.4), (1.62, 4.9, 0.5), (1.6, 4.45, 0.55), (1.75, 4.15, 0.5)], 0.17, k=B3, cap=B)
    if R.at(1): x.bc(GL, (1.75, 4.13, 0.5), 0.05)


def shoulders(x, R):                              # FRUITS: hanging curved chilis
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.75, 0.1), (2.4, 6.62, 0.12)], 0.07, 0.05)
    chili(x, [(1.4, 6.5, 0.1), (1.48, 6.0, 0.18), (1.38, 5.4, 0.22), (1.6, 4.95, 0.2)], 0.3, k=B, cap=B3)
    chili(x, [(2.4, 6.52, 0.14), (2.48, 6.1, 0.2), (2.4, 5.65, 0.22), (2.6, 5.3, 0.2)], 0.24, k=B2, cap=B3)
    chili(x, [(1.9, 6.68, 0.15), (1.95, 6.4, 0.3), (1.9, 6.05, 0.38)], 0.14, k=B4, cap=B3)
    if R.at(1):
        for p in ((1.6, 4.93, 0.2), (2.6, 5.28, 0.2)): x.bc(GL, p, 0.05)


def reactor(x, R):                                # FROND: flame-shaped leaf fan + upright chili
    b = frond_mount(x, R, B)
    for i, (ang, h, k) in enumerate(((90, 2.0, B2), (66, 1.6, B), (114, 1.6, B), (44, 1.15, B2), (136, 1.15, B2))):
        g = x.sub(Rz(D(ang - 90)), (0, b[1] - 0.25, -1.3 - 0.04 * i))
        flame(g, k, h, 0.34, tipk=B3 if k == B else (GL if R.at(1) else B3), th=0.09)
    for i, (ang, h) in enumerate(((78, 1.3), (102, 1.3))):
        g = x.sub(Rz(D(ang - 90)), (0, b[1] - 0.2, -1.12)); flame(g, B4, h, 0.24, th=0.08)
    chili(x, [(0, 5.35, -1.0), (0.05, 5.75, -1.05), (-0.04, 6.15, -1.1), (0.05, 6.45, -1.12)], 0.17, k=B2, cap=B)


def wings(x, R):                                  # VINES: devil-tail vine with a spade tip
    s = vine_root(x, R, B3)
    tail = [s, (1.35, 6.3, -1.3), (2.2, 6.8, -1.55), (2.95, 6.65, -1.7), (3.25, 6.15, -1.8), (2.95, 5.75, -1.85)]
    x.tube(B, tail, 0.09, 0.06)
    tip = Vector(tail[-1]); d = (tip - Vector(tail[-2])).normalized()
    f = x.sub(Rz(math.atan2(d.y, d.x) - math.pi / 2), tuple(tip))                 # spade arrowhead (flat, face +Z)
    f.hull(B2, [(0, 0.0, z) for z in (-0.06, 0.06)] + [(sx * 0.34, 0.2, z) for sx in (-1, 1) for z in (-0.06, 0.06)] + [(0, 0.62, 0)] +
           [(sx * 0.12, 0.05, z) for sx in (-1, 1) for z in (-0.06, 0.06)])
    if R.at(1): f.st(GL, (0, 0.12, 0.07), (0, 0.45, 0.07), 0.05, 0.03)
    for (p, yaw) in (((1.6, 6.5, -1.38), 40), ((2.6, 6.8, -1.6), -40)):
        vleaf(x, B3, D(yaw), p, 0.6, 0.3, rise=0.3, droop=0.2, th=0.07, n=4, r0=0.03, shape=oval)
    x.tube(B3, [s, (1.25, 5.35, -1.4), (1.95, 4.95, -1.65)], 0.07, 0.05)
    chili(x, [(1.95, 4.95, -1.65), (2.05, 4.6, -1.7), (2.0, 4.2, -1.75), (2.2, 3.95, -1.75)], 0.17, k=B2, cap=B3)
    chili(x, [(2.2, 6.75, -1.55), (2.25, 6.45, -1.6), (2.2, 6.15, -1.62)], 0.1, k=B4, cap=B3)


def core(x, R):                                   # SEED: red devil seed with little horns + flame sprout
    seed_base(x, R, DK)
    x.ball(B, (0, -0.2, 0), (0.85, 0.95, 0.75), n=12)
    x.b(B2, -0.55, 0.55, -0.95, -0.82, -0.4, 0.4)
    for sg in (-1, 1):
        x.shard(B4, (sg * 0.4, 0.55, 0.1), (sg * 0.75, 1.15, 0.15), 0.14, n=5, tip=0.55)
    x.b(DK, -0.5, 0.5, -0.12, 0.25, 0.62, 0.74)
    for sg in (-1, 1):
        x.hull(GL if R.at(1) else B4, [(sg * 0.1, 0.04, z) for z in (0.72, 0.78)] + [(sg * 0.42, 0.16, z) for z in (0.72, 0.78)] +
               [(sg * 0.38, 0.02, z) for z in (0.72, 0.78)])
    g = x.sub(None, (0, 0.62, -0.2)); flame(g, B3, 0.75, 0.2, tipk=B4, th=0.08)
