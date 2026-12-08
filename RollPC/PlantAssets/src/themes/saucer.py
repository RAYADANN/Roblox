# SAUCER - Overmind components (rank 15, T2 + strong glow, floating spores), seed Kernel (rank 12, T2).
# Idea: UFO saucer mushroom. Plant first: a mushroom whose wide lens-shaped cap is a flying saucer (violet cap, mint
# rim with a ring of lights, cyan dome with glowing windows, dark gills underneath) on a cream stipe with a skirt;
# T2 adds a glowing tractor-beam cage under the cap. Leaves = mint leaf with a baby saucer on the petiole, fruits =
# ringed planet spore pods, frond = fan of little saucer mushrooms, vines = mycelium runners with glowing bulbs.
# Pot = moon-rock pot with craters and glow crystals. Differs from shroom (cluster of red caps): one hero lens cap.
import math
from mathutils import Vector
from pbase import *

VIOL, NAVY, CYAN, CREAM, MINT, ROCK, ROCK2, LEAF, LEAF2 = (0.58, 0.40, 0.95), (0.20, 0.14, 0.40), (0.50, 0.95, 1.0), \
    (0.96, 0.92, 0.84), (0.30, 0.95, 0.70), (0.62, 0.60, 0.74), (0.40, 0.38, 0.54), (0.30, 0.84, 0.66), (0.16, 0.58, 0.52)
THEME = {
    'name': 'saucer', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': VIOL, 'Body4': CREAM, 'Dark': NAVY, 'Ring1': CYAN, 'Ring2': MINT},
    'slot_colors': {
        'legs': {'Body': ROCK, 'Body2': ROCK2, 'Body3': MINT, 'Body4': CYAN},
        'torso': {'Body': CREAM, 'Body2': (0.86, 0.80, 0.92), 'Body3': VIOL, 'Body4': CYAN},
        'head': {'Body': VIOL, 'Body2': NAVY, 'Body3': CYAN, 'Body4': CREAM},
        'shoulders': {'Body': CREAM, 'Body2': VIOL, 'Body3': MINT, 'Body4': CYAN},
        'reactor': {'Body': CREAM, 'Body2': VIOL, 'Body3': CYAN, 'Body4': LEAF},
        'wings': {'Body': CREAM, 'Body2': VIOL, 'Body3': CYAN, 'Body4': LEAF},
        'core': {'Body': VIOL, 'Body2': NAVY, 'Body3': CYAN, 'Body4': MINT},
    },
}


def cap(x, R, c, M, r, cap_k=B, gill=DK, dome=B3, rim=DK, lights=12, lk=(GL, B3), beam=False, n=14):
    # UFO saucer cap along local +Y of frame (M, c): lens lathe, rim band, ring of lights, dome with windows, gills
    f = x.sub(M, c)
    prof = [(-0.12, 0.0), (-0.09, 0.5), (-0.03, 0.86), (0.01, 1.0), (0.07, 0.92), (0.15, 0.66), (0.21, 0.36), (0.24, 0.0)]
    lathe(f, cap_k, (0, 0, 0), [(y * r, q * r) for (y, q) in prof], n=n, kinds=(gill, gill, rim, rim, cap_k, cap_k, cap_k))
    for i in range(lights):
        a = 2 * math.pi * (i + 0.5) / lights
        p = (0.97 * r * math.cos(a), 0.015 * r, 0.97 * r * math.sin(a)); sz = 0.03 + 0.03 * r
        if r > 1.0: puff(f, lk[i % len(lk)], p, sz, n=5)
        else: f.bc(lk[i % len(lk)], p, (sz, sz * 0.8, sz))
    if dome:
        lathe(f, dome, (0, 0.2 * r, 0), [(0, 0.4 * r), (0.1 * r, 0.37 * r), (0.2 * r, 0.26 * r), (0.26 * r, 0.12 * r), (0.28 * r, 0.0)], n=12 if r > 1 else 8)
        for i in range(6 if r > 0.45 else 0):
            a = 2 * math.pi * i / 6 + 0.3
            f.bc(GL if R.at(2) else rim, (0.36 * r * math.cos(a), 0.28 * r, 0.36 * r * math.sin(a)), (0.035 * r + 0.02, 0.03 * r + 0.015, 0.035 * r + 0.02))
    for i in range(10 if r > 0.45 else 0):                           # gills
        a = 2 * math.pi * i / 10
        f.st(gill, (0.2 * r * math.cos(a), -0.1 * r, 0.2 * r * math.sin(a)), (0.82 * r * math.cos(a), -0.05 * r, 0.82 * r * math.sin(a)), 0.025 + 0.01 * r, 0.06 * r)
    if beam:
        for i in range(8):
            a = 2 * math.pi * (i + 0.5) / 8
            f.st(GL, (0.55 * r * math.cos(a), -0.1 * r, 0.55 * r * math.sin(a)), (0.25 * r * math.cos(a), -0.48 * r, 0.25 * r * math.sin(a)), 0.03, 0.03)
        f.ring(GL, (0, -0.48 * r, 0), 0.22 * r, 0.3 * r, 0.04, n=10)
    return f


def legs(x, R):                                   # POT: moon-rock pot with craters and glow crystals
    prof = [(0.0, 0.85, B2), (0.3, 1.1, B), (1.2, 1.3, B), (2.0, 1.32, B), (2.56, 1.26, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.32, clumps=B2)
    for (yaw, y, s) in ((15, 1.0, 1.0), (55, 1.75, 0.8), (-35, 1.6, 0.9), (75, 0.75, 0.7), (-70, 2.2, 0.6)):
        g = x.sub(Ry(-D(yaw))).sub(Rz(D(-90)), (1.3 + 0.02, y, 0))
        g.ring(B2, (0, 0, 0), 0.1 * s, 0.2 * s, 0.1, n=8)
        g.cyl(DK, (0, -0.02, 0), 0.11 * s, 0.06, n=8)
    for (px, pz, h, a) in ((0.55, 0.45, 0.32, 15), (0.8, -0.2, 0.26, -20), (0.35, -0.65, 0.22, 10)):
        x.shard(GL if R.at(2) else B4, (px, SOIL_Y - 0.05, pz), (px + h * math.sin(D(a)), SOIL_Y + h, pz), 0.07, n=5, tip=0.2)


def torso(x, R):                                  # STEM: cream stipe with scales and two baby saucers
    pts = [(0, 2.5, 0), (0.05, 3.7, 0.02), (-0.03, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.33, kinds=(B, B2), n=8, collar=B3)
    for j in range(6):
        y = 3.0 + 0.45 * j
        for i in range(3):
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / 3 + 0.4; r = 0.38 - 0.01 * j
            x.shard(B2, (r * math.cos(a), y, r * math.sin(a)), ((r + 0.12) * math.cos(a), y - 0.1, (r + 0.12) * math.sin(a)), 0.06, n=4, tip=0.4)
    for (a, y, r) in ((0.9, 3.6, 0.38), (3.9, 4.5, 0.3)):
        d = Vector((math.cos(a), 0, math.sin(a)))
        x.st(B, tuple(d * 0.3 + Vector((0, y, 0))), tuple(d * 0.62 + Vector((0, y + 0.22, 0))), 0.08)
        cap(x, R, tuple(d * 0.66 + Vector((0, y + 0.28, 0))), Ry(-a) @ Rz(D(-20)), r, cap_k=B3, gill=B2, dome=B4, rim=B2, lights=6, n=10)


def head(x, R):                                   # BLOOM: giant UFO saucer cap on a skirted stipe
    neck(x, R, B4)
    x.cyl(B4, (0, 6.62, 0), 0.32, 0.9, n=10)
    x.cyl(B4, (0, 6.62, 0), 0.62, 0.16, n=12, r2=0.36)
    for i in range(8):
        a = 2 * math.pi * i / 8; x.st(B4, (0.5 * math.cos(a), 6.56, 0.5 * math.sin(a)), (0.64 * math.cos(a), 6.42, 0.64 * math.sin(a)), 0.07, 0.05)
    cap(x, R, (0, 7.2, 0.05), Rx(D(8)), 1.86, lights=14, beam=R.at(2), n=16)
    if R.at(2):
        motes(x, (0, 7.2, 0), 1.95, 16, (GL, B3, AC), seed=84, size=0.07, yr=0.75)
        for (p, s) in (((-1.45, 7.85, -0.6), 0.22), ((1.5, 7.75, 0.55), 0.18)):          # floating mini saucers
            cap(x, R, p, Rz(D(10)), s, lights=4, n=8)


def arms(x, R):                                   # LEAVES: mint leaf + baby saucer growing on the petiole
    to = petiole(x, R, B, to=(0.75, 5.45, 0.05))
    vleaf(x, B, D(-10), to, 1.85, 0.95, rise=0.35, droop=0.65, th=0.11, n=7, r0=0.05, rib=B2, roll=D(25), tipk=B3)
    vleaf(x, B2, D(30), (0.6, 5.35, -0.1), 1.1, 0.55, rise=0.1, droop=0.45, th=0.09, n=5, r0=0.0, rib=B, roll=D(-12))
    x.st(B4, (0.9, 5.5, 0.05), (1.0, 5.95, 0.1), 0.08)
    cap(x, R, (1.0, 6.0, 0.1), Rz(D(-10)), 0.5, cap_k=B3, gill=DK, dome=B4, rim=DK, lights=8, beam=R.at(2), n=12)
    if R.at(2): motes(x, (2.0, 5.9, 0.1), 0.6, 6, (GL, B3), seed=6, size=0.06, yr=0.4)


def shoulders(x, R):                              # FRUITS: ringed planet spore pods hanging on threads
    to = twig(x, R, B, to=(1.35, 6.4, 0.05))
    x.tube(B, [to, (1.95, 6.6, 0.08), (2.5, 6.45, 0.1)], 0.06, 0.045)
    for (p, s, tilt) in (((1.35, 6.4, 0.05), 1.0, 20), ((1.95, 6.6, 0.08), 0.8, -25), ((2.5, 6.45, 0.1), 0.9, 15)):
        b = hang(x, B, p, 0.4 * s)
        c = (b[0], b[1] - 0.3 * s, b[2])
        puff(x, B2, c, 0.3 * s, n=10, kinds=(B2, B3, B2, B3, B2, B2))
        x.sub(Rz(D(tilt)) @ Rx(D(12)), c).ring(B4 if R.at(2) else B3, (0, 0, 0), 0.38 * s, 0.5 * s, 0.05, n=12)
        if R.at(2): puff(x, GL, (c[0] + 0.15 * s, c[1] + 0.2 * s, c[2] + 0.12 * s), 0.05, n=6)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4)


def reactor(x, R):                                # FROND: fan of little saucer mushrooms + backing leaves
    frond_mount(x, R, B2)
    for i, a in enumerate((60, 90, 120)):
        vleaf(x, B4, 0, (0, 4.95, -1.15 - 0.06 * i), 1.2, 0.5, rise=0.0, droop=0.0, th=0.07, n=5, r0=0.1, M=Rz(D(a)) @ Rx(D(90)))
    for i, (a, L, s) in enumerate(((48, 1.15, 0.32), (70, 1.5, 0.38), (90, 1.7, 0.42), (110, 1.5, 0.38), (132, 1.15, 0.32))):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); b = Vector((0, 4.95, -1.0)); t = b + d * L
        x.st(B, tuple(b), tuple(t), 0.08)
        cap(x, R, tuple(t + Vector((0, 0, -0.05 * (i % 2)))), Rz(D(a - 90)), s, cap_k=B2, gill=DK, dome=B3, rim=DK, lights=6, n=10)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.0, -1.3), 0.7, 8, (GL, B3), seed=10, size=0.06, yr=0.8)


def wings(x, R):                                  # VINES: mycelium runners with glowing bulbs and a mini saucer
    s = vine_root(x, R, B)
    for (pts, end, sz) in (([s, (1.4, 6.5, -1.2), (2.3, 7.0, -1.45)], (2.6, 7.15, -1.5), 0.36),
                           ([s, (1.3, 5.45, -1.3), (2.2, 5.0, -1.5)], (2.55, 5.05, -1.55), 0.3)):
        x.tube(B, list(pts) + [end], 0.08, 0.05, seg=10)
        for t in (0.35, 0.7):
            p = Vector(pts[1]).lerp(Vector(pts[2]), t); puff(x, GL if R.at(2) else B3, tuple(p + Vector((0, 0.1, 0))), 0.09, n=6)
        p = Vector(pts[1])
        for sg in (-1, 1): vleaf(x, B4, 0, tuple(p), 0.45, 0.2, rise=0.1, droop=0.1, th=0.05, n=3, r0=0.0, M=Rz(D(60 * sg)) @ Rx(D(80)))
        cap(x, R, (end[0] + 0.1, end[1] + 0.1, end[2]), Rz(D(-25)), sz, cap_k=B2, gill=DK, dome=B3, rim=DK, lights=6, n=10)
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B3, AC), seed=22, size=0.06, yr=0.9)


def core(x, R):                                   # SEED: mini UFO saucer seed with dome and lights
    seed_base(x, R, DK)
    x.cyl(B4, (0, -0.4, 0), 0.3, 0.4, n=8)
    cap(x, R, (0, -0.1, 0), Rx(D(14)), 1.2, lights=10, beam=False, n=14)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 9, (GL, AC), seed=4, size=0.05, yr=0.7)
    for i in range(14):
        a = 2 * math.pi * i / 14; d = Vector((math.cos(a), math.sin(a), 0))
        puff(x, 'Ring1' if i % 2 else 'Ring2', tuple(d * 1.28), 0.11, n=6)
