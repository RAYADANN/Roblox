# ELK - Kill Switch components (rank 17, T2 hero: glowing sap veins, floating leaves), seed Exploit (13, T2 via tierup).
# Idea: giant ANTLER MAPLE (plant first; antlers are the branches). Pot = bark log pot with fallen maple leaves,
# stem = bark trunk with two little antler twigs and a glowing sap knot, bloom = autumn maple crown (two rings of
# red/orange/gold maple leaves) with a big cream antler rack whose tines carry small leaves, leaves = big red maple
# leaves, fruits = hanging amber maple-syrup sap drops with a maple-leaf cap, frond = fan of three maple leaves with an
# antler pair, vines = antler branches with leaves. Seed = maple nut with antlers and a spinning leaf ring.
# Differs from stag (green staghorn fern) and chopper (samaras): autumn red palette + cream antler rack.
import math
from mathutils import Vector
from pbase import *

RED, ORANGE, GOLD, BARK, BARK2, CREAM, AMBER = (0.82, 0.16, 0.12), (0.97, 0.52, 0.12), (1.0, 0.80, 0.25), \
    (0.42, 0.26, 0.15), (0.28, 0.17, 0.10), (0.93, 0.86, 0.68), (1.0, 0.60, 0.08)
THEME = {
    'name': 'elk', 'tierup': (10, 2),
    'colors': {'Body': RED, 'Body2': ORANGE, 'Body3': CREAM, 'Body4': GOLD, 'Dark': (0.14, 0.09, 0.06),
               'Ring1': ORANGE, 'Ring2': CREAM},
    'slot_colors': {
        'legs': {'Body': BARK, 'Body2': BARK2, 'Body3': CREAM, 'Body4': RED},
        'torso': {'Body': BARK, 'Body2': BARK2, 'Body3': CREAM, 'Body4': AMBER},
        'shoulders': {'Body': AMBER, 'Body2': BARK2, 'Body3': RED, 'Body4': GOLD},
        'core': {'Body': BARK, 'Body2': RED, 'Body3': CREAM, 'Body4': GOLD},
    },
}
DROP = [(0.0, 0.0), (0.08, 0.5), (0.25, 0.84), (0.45, 0.92), (0.65, 0.72), (0.85, 0.36), (1.0, 0.0)]


def maple(x, k, base, yaw, pitch, L, W, R, rib=True, face=None, kinds=None, seg=4, lobes=5, spread=150):
    """maple leaf radiating along yaw/pitch (face up) or, with face=deg, in a front-facing frame tilted by 'face'"""
    M = Ry(-D(yaw)) @ Rz(D(pitch)) if face is None else Rz(D(pitch)) @ Rx(D(face))
    lobed_leaf(x, k, base, M, L, W, lobes=lobes, spread=spread, th=0.09, rib=(GL if (rib and R.at(2)) else B4) if rib else None,
               seg=seg, kinds=kinds, droop=0.15)


def antler(x, R, pts, r0, tines, k=B3, leaf=None):
    """antler beam along pts + tines [(t, dir(x,y,z), L)]; leaf = kind of a small maple leaf on each tine tip"""
    c = horn(x, k, pts, r0, r0 * 0.35, n=6, seg=7)
    for (t, d, L) in tines:
        i = min(int(t * 7), 6); p = c[i].lerp(c[i + 1], t * 7 - i); dv = Vector(d).normalized()
        tip = p + dv * L
        horn(x, k, [tuple(p), tuple(p + dv * L * 0.5 + Vector((0, 0.06, 0))), tuple(tip)], r0 * 0.6, 0.02, n=5, seg=3)
        if leaf and L >= 0.3: maple(x, leaf, tuple(tip), math.degrees(math.atan2(dv.z, dv.x)), 35, 0.4, 0.4, R, rib=False, seg=2, lobes=3)
    return c


def legs(x, R):                                   # POT: bark log pot, bark strips, knots, fallen leaves
    prof = [(0.0, 1.05, B), (0.3, 1.14, B), (1.4, 1.2, B), (2.55, 1.28, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=10, rim_h=0.24, rim_out=0.1, band=0.9, clumps=B4)
    for i, f in enumerate(x.around(5, -80, 80)):
        f.b(B2, 1.15, 1.29, 0.35 + 0.1 * (i % 2), 2.35 - 0.12 * (i % 3), -0.11, 0.11)
        if i in (1, 3): puff(f, DK, (1.3, 1.3 + 0.3 * (i == 3), 0.26), 0.12, ry=0.12, n=6, M=Rz(D(-90)))
        if R.at(2) and i % 2 == 0: f.st(GL, (1.3, 0.55, 0), (1.3, 1.55, 0), 0.05, 0.05, up=(1, 0, 0))
    for (px, pz, a, k) in ((0.55, 0.55, 30, B4), (0.95, -0.35, -60, B3), (0.35, -0.8, 110, B4)):
        maple(x, k if k != B3 else B4, (px, SOIL_Y + 0.08, pz), a, 4, 0.42, 0.42, R, rib=False)
    horn(x, B3, [(0.75, SOIL_Y - 0.1, 0.3), (0.95, SOIL_Y + 0.25, 0.35), (1.05, SOIL_Y + 0.22, 0.55)], 0.07, 0.02, n=5, seg=4)


def torso(x, R):                                  # STEM: bark trunk, antler twigs, glowing sap knot
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.33, kinds=(B, B2), n=8, collar=B2)
    for sd in (1, -1):
        horn(x, B3, [(0.25 * sd, 4.1, 0.15), (0.55 * sd, 4.45, 0.3), (0.78 * sd, 5.0, 0.28)], 0.09, 0.02, n=5, seg=4)
        horn(x, B3, [(0.5 * sd, 4.38, 0.28), (0.62 * sd, 4.5, 0.6)], 0.05, 0.015, n=4, seg=2)
    for y in (3.2, 4.7):
        x.cyl(B2, (0, y, 0), 0.44, 0.1, n=8, rot=0.2)
    puff(x, DK, (0.0, 3.9, 0.36), 0.18, ry=0.24, n=8, M=Rx(D(90)))
    puff(x, GL if R.at(2) else B4, (0.0, 3.9, 0.42), 0.1, ry=0.15, n=6, M=Rx(D(90)))
    x.st(B4, (0.02, 3.7, 0.4), (0.03, 3.35, 0.38), 0.07, 0.05)


def head(x, R):                                   # BLOOM: autumn maple crown + antler rack with leafy tines
    neck(x, R, DK)
    x.cyl(B4, (0, 6.32, 0), 0.36, 0.16, n=8)
    for i in range(6):                                                       # lower ring, drooping out
        maple(x, B2 if i % 2 else B, (0.25 * math.cos(D(90 + 60 * i)), 6.45, 0.25 * math.sin(D(90 + 60 * i))),
              90 + 60 * i, -14, 1.15, 1.0, R, seg=3)
    for i in range(4):                                                       # upper ring, rising
        maple(x, B if i % 2 else B4, (0.15 * math.cos(D(135 + 90 * i)), 6.75, 0.15 * math.sin(D(135 + 90 * i))),
              135 + 90 * i, 38, 1.0, 0.95, R, seg=3, lobes=3)
    maple(x, B, (0, 7.05, 0.05), 90, 78, 0.72, 0.7, R, seg=3)
    for sd in (1, -1):                                                       # antler rack
        antler(x, R, [(0.22 * sd, 6.9, -0.15), (0.7 * sd, 7.15, -0.25), (1.15 * sd, 7.55, -0.2), (1.35 * sd, 8.05, -0.05)],
               0.17, [(0.28, (0.15 * sd, 1, 0.45), 0.5), (0.55, (0.3 * sd, 1, 0.2), 0.45), (0.8, (0.8 * sd, 0.5, 0.4), 0.3)],
               leaf=B4)
        x.shard(B3, (0.35 * sd, 6.9, 0.3), (0.55 * sd, 7.05, 0.75), 0.07, n=5, tip=0.4)
    puff(x, GL if R.at(2) else B4, (0, 7.12, 0.32), 0.14, n=6)
    if R.at(2):
        orbit(x, (0, 7.55, 0), 1.75, 6, M=Rx(D(8)), kinds=(GL, B4), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: big red maple leaf + orange leaf, antler spur
    to = petiole(x, R, B3, to=(0.75, 5.45, 0.05))
    maple(x, B, (0.75, 5.45, 0.08), 0, -18, 1.55, 1.3, R, face=62)
    maple(x, B2, (0.95, 5.3, 0.02), 0, -55, 1.1, 0.95, R, face=70)
    horn(x, B3, [(0.5, 5.42, 0.04), (0.62, 5.8, 0.12), (0.7, 6.1, 0.3)], 0.07, 0.015, n=5, seg=3)
    if R.at(2): motes(x, (2.0, 5.6, 0.2), 0.6, 5, (GL, B4), seed=3, size=0.05, yr=0.4, shard=True)


def drop(x, R, top, h, r):
    lathe(x, B, (top[0], top[1] - h, top[2]), [(y * h, q * r) for (y, q) in DROP], n=10)
    maple(x, B3, (top[0], top[1] - 0.02, top[2]), 90, 0, 0.32, 0.36, R, rib=False)
    puff(x, GL if R.at(2) else B4, (top[0] - r * 0.3, top[1] - h * 0.45, top[2] + r * 0.6), r * 0.18, n=6)


def shoulders(x, R):                              # FRUITS: amber maple-syrup sap drops
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.7, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.9, 0.36), ((2.4, 6.55, 0.05), 0.75, 0.3)):
        b = hang(x, B2, p, 0.12, 0.05)
        drop(x, R, b, h, r)
    maple(x, B3, (1.9, 6.72, 0.05), 90, 20, 0.45, 0.45, R, rib=False)
    if R.at(2): motes(x, (1.85, 5.5, 0.05), 0.55, 5, (GL, B4), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of three maple leaves + antler pair
    frond_mount(x, R, B3)
    for (a, L, W, k, dz) in ((72, 1.2, 0.85, B2, 0.0), (108, 1.2, 0.85, B2, 0.0), (90, 1.75, 1.05, B, -0.08)):
        maple(x, k, (0, 4.95, -1.25 + dz), 0, a, L, W, R, face=90, spread=110)
    for sd in (1, -1):
        horn(x, B3, [(0.15 * sd, 4.95, -1.0), (0.55 * sd, 5.15, -1.05), (0.85 * sd, 5.6, -1.0)], 0.08, 0.02, n=5, seg=4)
    puff(x, B4, (0, 4.95, -1.1), 0.18, n=8)
    if R.at(2): orbit(x, (0, 5.9, -1.4), 0.85, 5, M=Rx(D(90)), kinds=(GL, B4), size=0.055)


def wings(x, R):                                  # VINES: antler branches carrying small maple leaves
    s = vine_root(x, R, B3)
    antler(x, R, [s, (1.3, 6.2, -1.2), (2.2, 6.7, -1.5), (3.1, 7.4, -1.7)], 0.1,
           [(0.35, (0.2, 1, 0.1), 0.45), (0.65, (0.4, 1, -0.1), 0.5), (0.9, (0.7, 0.3, -0.2), 0.35)], leaf=B)
    antler(x, R, [s, (1.2, 5.2, -1.3), (2.0, 4.6, -1.6), (2.8, 4.3, -1.8)], 0.08,
           [(0.45, (0.2, -0.7, 0.0), 0.4), (0.8, (0.3, 0.8, -0.1), 0.35)], leaf=B2)
    for (p, k) in (((1.7, 6.75, -1.3), B4), ((2.4, 5.2, -1.6), B)):
        maple(x, k, p, 10, 20, 0.6, 0.6, R)
    if R.at(2): motes(x, (2.4, 6.0, -1.5), 0.8, 7, (GL, B4), seed=12, size=0.05, yr=0.8, shard=True)


def core(x, R):                                   # SEED: maple nut with antlers + spinning maple-leaf ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.05, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.85), (1.2, 0.8), (1.6, 0.55), (1.85, 0.0)], n=12, lobes=6, dent=0.08)
    x.cyl(B2, (0, 0.55, 0), 0.5, 0.18, n=10)
    for sd in (1, -1):
        horn(x, B3, [(0.2 * sd, 0.6, 0), (0.55 * sd, 0.95, 0.05), (0.75 * sd, 1.4, 0.0)], 0.1, 0.02, n=5, seg=5)
        horn(x, B3, [(0.45 * sd, 0.85, 0.04), (0.5 * sd, 1.2, 0.3)], 0.06, 0.015, n=4, seg=2)
    maple(x, B4, (0, 0.62, 0.0), 90, 70, 0.6, 0.55, R)
    if R.at(1):
        for a in (0.3, 2.4, 4.4): puff(x, GL, (0.83 * math.cos(a), -0.2, 0.83 * math.sin(a)), 0.1, ry=0.14, n=6)
    for i in range(6):                                                       # Ring1: maple leaves in the XY plane
        a = 2 * math.pi * i / 6; p = (1.0 * math.cos(a), 1.0 * math.sin(a), 0)
        lobed_leaf(x, 'Ring1', p, Rz(a) @ Rx(D(90)), 0.38, 0.38, lobes=5, spread=150, th=0.08, seg=3, droop=0.0)
    torus(x, 'Ring2', (0, 0, 0), 1.0, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 7, (GL, AC), seed=4, size=0.045, yr=0.8)
