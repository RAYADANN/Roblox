# DRAKE - Firmware components (rank 18, pushed to T3 via tierup), seed Blackhat (rank 14, T2).
# Idea: DRAGON SNAPDRAGON (snapdragon florets ARE little dragon heads). Pot = slate pot of overlapping dragon scales
# with gold claws gripping the rim; stem = scaled snapdragon stalk with closed buds and back spines; bloom = big
# dragon-head snapdragon (domed upper lip skull, open lower lip jaw with cream teeth and a glowing throat, gold horns,
# eyes on the brow, orange membrane fins) over an orange petal calyx, with two small dragon florets on the raceme,
# orbiting ember shards (T3); leaves = bat-wing leaves (gold finger ribs, orange membrane); fruits = scaled dragon
# eggs; frond = dragon wing sail fan; vines = spiked dragon-tail vine with a spade tip. Seed = dragon egg with a
# glowing crack and gold horn nubs + spinning wing ring.
# Differs from pegasus (white feather wings) / imp / ember (red-orange): blue scales + orange bat membranes + gold.
import math
from mathutils import Vector
from pbase import *

BLUE, ORANGE, GOLD, CREAM, SLATE = (0.10, 0.42, 0.72), (1.0, 0.48, 0.14), (1.0, 0.78, 0.25), (0.98, 0.94, 0.82), (0.17, 0.21, 0.36)
THEME = {
    'name': 'drake', 'tierup': (18, 3),
    'colors': {'Body': BLUE, 'Body2': ORANGE, 'Body3': GOLD, 'Body4': CREAM, 'Dark': (0.07, 0.07, 0.13),
               'Ring1': ORANGE, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': SLATE, 'Body2': BLUE, 'Body3': GOLD, 'Body4': CREAM},
        'shoulders': {'Body': BLUE, 'Body2': GOLD, 'Body3': ORANGE, 'Body4': CREAM},
    },
}
EGG = [(0.0, 0.0), (0.15, 0.62), (0.4, 0.9), (0.65, 0.88), (0.85, 0.66), (1.0, 0.3), (1.06, 0.0)]


def dragon_head(f, R, big=True):
    """dragon-head snapdragon floret in local frame f: skull centre ~(0,0,0), snout along +Z, size ~1 (scale via sub)"""
    lathe(f, B, (0, 0.1, -0.55), [(0.0, 0.0), (0.12, 0.48), (0.5, 0.58), (1.0, 0.46), (1.4, 0.3), (1.6, 0.0)], n=10, M=Rx(D(97)))
    lathe(f, B2, (0, -0.2, -0.35), [(0.0, 0.0), (0.1, 0.34), (0.6, 0.34), (1.05, 0.22), (1.25, 0.0)], n=8, M=Rx(D(122)))
    puff(f, GL if R.at(2) else B2, (0, -0.12, 0.25), 0.3, ry=0.16, n=8)
    nt = 5 if big else 2
    for i in range(nt):                                                      # teeth
        t = (i + 0.5) / nt; z = 0.15 + 0.75 * t; w = 0.42 * (1 - 0.6 * t)
        for sd in (1, -1):
            f.shard(B4, (sd * w, -0.08 - 0.06 * t, z), (sd * w * 0.95, -0.3 - 0.06 * t, z + 0.03), 0.045, n=4, tip=0.5)
    for sd in (1, -1):
        eyeball(f, (0.3 * sd, 0.5, 0.25), 0.16, look=(0.35 * sd, 0.25, 1), white=B4, iris=DK, pupil=EY)
        f.st(B3, (0.12 * sd, 0.66, 0.42), (0.46 * sd, 0.72, 0.1), 0.08, 0.1)                       # brow ridge
        horn(f, B3, [(0.28 * sd, 0.55, -0.35), (0.55 * sd, 0.85, -0.85), (0.72 * sd, 0.95, -1.35)], 0.13, 0.02, n=5, seg=5 if big else 3,
             bands=2 if big else None, bk=B4)
        f.blade(B2, (0.42 * sd, 0.2, -0.4), (1.05 * sd, 0.55, -0.95), 0.42, th=0.06, up=(0.6 * sd, 0.2, 0.75), mid=0.4)
        if big: puff(f, DK, (0.13 * sd, 0.12, 1.0), 0.05, n=6)                                      # nostrils
    if big:
        for i in range(3): f.shard(B3, (0, 0.62 - 0.05 * i, -0.2 - 0.35 * i), (0, 0.95 - 0.05 * i, -0.35 - 0.35 * i), 0.07, n=4, tip=0.4)


def wing(x, R, base, M, fingers, z=0.0, mem=B2, bone=B3, glow=True):
    """bat wing in frame (M, base), local XY plane: fingers = [(angle_deg, L)], membrane panels between them"""
    f = x.sub(M, base); tips = []
    for (a, L) in fingers:
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); tips.append(d * L)
        horn(f, bone, [(0, 0, 0.03), tuple(d * L * 0.55 + Vector((0, 0.06, 0.03))), tuple(d * L + Vector((0, 0, 0.03)))], 0.06, 0.02, n=4, seg=3)
    for i in range(len(tips) - 1):
        a, b = tips[i], tips[i + 1]; m = (a + b) * 0.36
        f.hull(mem, [(0, 0, dz) for dz in (-0.03, 0.03)] + [tuple(p * 0.97 + Vector((0, 0, dz + 0.004 * (i % 2)))) for p in (a, m, b) for dz in (-0.03, 0.03)])
        if glow and R.at(2): f.st(GL, tuple(m * 0.25), tuple(m * 0.85), 0.04, 0.08, up=(0, 0, 1))
    return f


def legs(x, R):                                   # POT: dragon-scale pot + gold claws on the rim
    prof = [(0.0, 1.0, B), (0.25, 1.12, B), (1.3, 1.24, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=10, rim_h=0.22, rim_out=0.1, band=0.4, clumps=B2)
    for row in range(4):                                                     # overlapping scale rows
        y = 0.75 + 0.42 * row; rr = 1.15 + 0.03 * row
        for i, f in enumerate(x.around(5, -84 + 9 * (row % 2), 84 + 9 * (row % 2))):
            if abs(-84 + 9 * (row % 2) + 168 * (i + 0.5) / 5) > 86: continue
            puff(f, B2 if (row + i) % 2 else B, (rr, y, 0), 0.24, ry=0.22, n=6, M=Rz(D(-90)) @ Rx(D(-12)))
    for f in x.around(2, -50, 50):                                           # gold claws gripping the rim
        f.st(B3, (1.32, 2.85, 0), (1.42, 2.4, 0), 0.16, 0.12, up=(1, 0, 0))
        for dz in (-0.12, 0.0, 0.12):
            f.shard(B4, (1.4, 2.45, dz), (1.38, 2.18, dz * 1.2), 0.05, n=4, tip=0.5)


def torso(x, R):                                  # STEM: scaled stalk, closed snapdragon buds, back spines
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B), n=8, collar=B3)
    for i, y in enumerate((3.0, 3.5, 4.0, 4.5, 5.0, 5.5)):
        x.shard(B3, (0, y, -0.33), (0, y + 0.2, -0.62), 0.09, n=4, tip=0.4)
        if i % 2 == 0: puff(x, B2, (0.3 * (1 if i % 4 == 0 else -1), y, 0.25), 0.11, ry=0.06, n=6)
    for (sd, y) in ((1, 3.85), (-1, 4.75)):
        x.st(B, (0.25 * sd, y - 0.2, 0.1), (0.55 * sd, y + 0.15, 0.2), 0.07, 0.07)
        lathe(x, B2, (0.55 * sd, y + 0.12, 0.2), [(0.0, 0.0), (0.06, 0.13), (0.25, 0.14), (0.4, 0.0)], n=8, M=Rz(D(-30 * sd)))


def head(x, R):                                   # BLOOM: dragon-head snapdragon + florets + ember orbit
    neck(x, R, B)
    petal_ring(x, (0, 6.42, 0), None, 7, 0.2, 0.75, 0.42, kinds=(B2,), th=0.08, cup=-0.18, rot=0.2, tipk=B3)
    x.cyl(B, (0, 6.62, -0.15), 0.4, 0.4, n=8)
    dragon_head(x.sub(None, (0, 7.12, 0.1), 1.1), R, big=True)
    for sd in (1, -1):                                                       # raceme florets
        x.st(B, (0.2 * sd, 6.5, -0.15), (0.95 * sd, 6.65, -0.35), 0.1, 0.1)
        dragon_head(x.sub(Ry(D(55 * sd)), (1.2 * sd, 6.75, -0.35), 0.42), R, big=False)
    if R.at(2): x.shard(GL, (0, 7.1, 0.65), (0, 7.05, 1.15), 0.08, n=4, tip=0.5)
    if R.at(3):
        orbit(x, (0, 7.4, -0.2), 1.72, 9, M=Rx(D(12)), kinds=(GL, B3, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: bat-wing leaf
    petiole(x, R, B, to=(0.6, 5.5, 0.05))
    x.st(B3, (0.55, 5.45, 0.1), (0.85, 5.75, 0.18), 0.12, 0.12)
    wing(x, R, (0.75, 5.6, 0.15), Rx(D(-12)), [(28, 1.35), (6, 1.7), (-22, 1.65), (-50, 1.4), (-78, 1.05)])
    x.shard(B3, (0.8, 5.78, 0.18), (0.9, 6.25, 0.25), 0.08, n=4, tip=0.4)
    if R.at(3): motes(x, (2.0, 5.2, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: scaled dragon eggs
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.85, 0.36), ((2.4, 6.55, 0.05), 0.72, 0.3)):
        b = hang(x, B, p, 0.1, 0.05)
        lathe(x, B, (b[0], b[1] - h, b[2]), [(y * h * 0.94, q * r) for (y, q) in EGG], n=10, lobes=5, dent=0.1, kinds=(B, B3))
        x.cyl(B2, (b[0], b[1] - 0.05, b[2]), r * 0.4, 0.1, n=6)
        if R.at(2): puff(x, GL, (b[0], b[1] - h * 0.5, b[2] + r * 0.88), r * 0.16, ry=r * 0.08, n=6, M=Rx(D(90)))
    x.shard(B3, (1.9, 6.75, 0.05), (1.9, 7.0, 0.05), 0.07, n=4, tip=0.4)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: dragon wing sail fan
    frond_mount(x, R, B)
    wing(x, R, (0, 4.6, -1.3), None, [(52, 1.55), (72, 2.15), (90, 2.35), (108, 2.15), (128, 1.55)])
    puff(x, B3, (0, 4.6, -1.22), 0.2, n=8)
    if R.at(3): orbit(x, (0, 5.7, -1.4), 0.75, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: spiked dragon-tail vine with a spade tip
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.4, 6.3, -1.1), (2.2, 6.9, -1.35), (2.7, 7.4, -1.5), (3.05, 7.25, -1.55)], 0.15),
                      ([s, (1.3, 5.1, -1.25), (2.1, 4.4, -1.45), (2.65, 3.95, -1.6), (3.0, 3.7, -1.65)], 0.12)):
        c = horn(x, B, pts, r0, 0.05, n=6, seg=9)
        for i in range(1, 8):
            a, b = c[i], c[i + 1]; d = (b - a).normalized(); up = Vector((0, 1, 0)) - d * d.y
            x.shard(B3 if i % 2 else B2, tuple(a), tuple(a + up.normalized() * (0.22 - 0.015 * i)), 0.06, n=4, tip=0.4)
        e = c[-1]; d = (c[-1] - c[-2]).normalized()
        x.blade(B2, tuple(e - d * 0.1), tuple(e + d * 0.5), 0.42, th=0.08, up=(0, 0, 1), mid=0.45, base=0.3)
        if R.at(2): x.blade(GL, tuple(e), tuple(e + d * 0.3), 0.14, th=0.1, up=(0, 0, 1), mid=0.4)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: dragon egg with glowing crack + spinning wing ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(y * 2.3, q * 0.78) for (y, q) in EGG], n=12, lobes=6, dent=0.1, kinds=(B, B3))
    if R.at(1):
        pts = [(0.0, 1.0, 0.68), (0.15, 0.7, 0.75), (-0.05, 0.4, 0.8), (0.12, 0.1, 0.8), (0.0, -0.2, 0.76)]
        for a, b in zip(pts[:-1], pts[1:]): x.st(GL, a, b, 0.07, 0.07, up=(0, 0, 1))
    for sd in (1, -1): horn(x, B2, [(0.25 * sd, 1.0, 0.0), (0.42 * sd, 1.3, -0.1), (0.5 * sd, 1.5, -0.25)], 0.1, 0.02, n=5, seg=4)
    for i in range(3):                                                       # Ring1 wings in the XY plane
        a = 2 * math.pi * i / 3 + 0.4
        wing(x, R, (0.88 * math.cos(a), 0.88 * math.sin(a), 0), Rz(a - D(90)), [(20, 0.42), (60, 0.48), (100, 0.4)],
             mem='Ring1', bone='Ring2', glow=False)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
