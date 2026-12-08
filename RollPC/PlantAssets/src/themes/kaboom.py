# KABOOM - Blackout components (rank 25, the highest rarity, T3), seed Blackout (T3). Blackout trio with kunai / ronin:
# dark body + ONE accent (orange here; kunai = red, ronin = gold) + white / neon highlights.
# Idea: BOMB-BERRY EXPLOSIVE POD PLANT (plant first: a berry plant whose round berries are cartoon bombs - the calyx
# is the fuse cap, the fuse is the berry stalk). Fun cartoon, not violent: fizzing sparks, smoke puffs, no shrapnel.
# Pot = navy powder-keg barrel with orange hoops and white stars, mini bomb-berries on the soil; stem = navy stalk with a
# spiralling orange fuse cord and glowing spark beads; bloom = big navy bomb-berry with white shine, slate calyx, curly
# fuse and fizzing spark, in front of an orange cartoon explosion burst with white tips, smoke-puff + spark orbits and a
# spark halo (T3); leaves = spiky slate leaves with orange midribs; fruits = hanging mini bomb-berries with lit fuses;
# frond = explosion cloud (orange burst + white smoke ring); vines = curling lit fuse cords with sparks and a mini bomb.
# Seed = bomb seed with a fizzing fuse + spinning spark / smoke ring.
import math
from mathutils import Vector, Matrix
from pbase import *

NAVY, ORANGE, WHITE, SLATE, SLATE2 = (0.11, 0.12, 0.20), (1.0, 0.45, 0.08), (0.97, 0.97, 0.98), (0.26, 0.30, 0.40), (0.20, 0.24, 0.34)
THEME = {
    'name': 'kaboom',
    'colors': {'Body': NAVY, 'Body2': ORANGE, 'Body3': WHITE, 'Body4': SLATE, 'Dark': (0.04, 0.04, 0.07),
               'Ring1': ORANGE, 'Ring2': WHITE},
    'slot_colors': {
        'arms': {'Body': SLATE2, 'Body2': ORANGE, 'Body3': WHITE, 'Body4': NAVY},
    },
}


def spark(x, c, r, k=GL, k2=B3):
    """fizzing spark: star + 4 tiny rays"""
    x.star(k, c, r, th=0.05, n=6)
    for i in range(4):
        a = D(45 + 90 * i); d = Vector((math.cos(a), math.sin(a), 0.3))
        x.shard(k2, tuple(Vector(c) + d * r * 1.05), tuple(Vector(c) + d * r * 1.45), r * 0.12, n=4, tip=0.5, btip=0.5)


def bomb(x, R, c, r, fuse=((0.3, 0.45),), k=B, shine=B3, cal=B4, cord=B2, lit=True, n=12):
    """bomb-berry: round body, white shine, calyx cap, curly fuse cord ending in a spark (fuse given as (dx, dy) steps
    relative to the cap, in units of r)"""
    puff(x, k, c, r, n=n)
    M = Matrix.Rotation(D(-35), 3, 'Z') @ Matrix.Rotation(D(30), 3, 'Y')
    sh = Vector(c) + Vector((-0.42 * r, 0.42 * r, 0.62 * r))
    puff(x, shine, tuple(sh), 1.0, ry=0.04 * r / 0.7, n=6, M=Rx(D(60)) @ Rz(D(35)) @ Matrix.Diagonal((0.2 * r, 1, 0.09 * r)))
    x.ball(shine, tuple(sh + Vector((0.2 * r, 0.12 * r, 0.06 * r))), 0.06 * r, n=4)
    top = Vector((c[0], c[1] + r * 0.95, c[2]))
    x.cyl(cal, tuple(top), r * 0.3, r * 0.22, n=8)
    for i in range(5):                                                        # calyx sepals
        a = 2 * math.pi * i / 5 + 0.3; d = Vector((math.cos(a), -0.35, math.sin(a)))
        x.shard(cal, tuple(top + Vector((0, 0.03, 0))), tuple(top + d * r * 0.5), r * 0.12, n=4, tip=0.4)
    pts = [top + Vector((0, r * 0.1, 0))]
    for (dx, dy) in fuse: pts.append(pts[-1] + Vector((dx * r, dy * r, 0.0)))
    x.tube(cord, [tuple(p) for p in pts], 0.05 * r / 0.5 + 0.02, 0.04)
    if lit: spark(x, tuple(pts[-1]), 0.1 * r / 0.5 + 0.04, k=GL if R.at(1) else cord)
    return pts[-1]


def burst(x, c, r0, r1, n, kinds=(B2,), tipk=B3, th=0.08, M=None, lo=1.0):
    """cartoon explosion burst: jagged ring of flat flame spikes in the frame's XY plane, alternate long/short"""
    f = x.sub(M, c)
    for i in range(n):
        a = 2 * math.pi * i / n + 0.15; L = (r1 if i % 2 == 0 else r1 * 0.72) * (1.0 if math.sin(a) > -0.15 else lo)
        d = Vector((math.cos(a), math.sin(a), 0))
        f.blade(kinds[i % len(kinds)], tuple(d * r0), tuple(d * L), 0.5 * L / 1.5 + 0.1, th=th, up=(0, 0, 1), mid=0.3, base=0.9)
        f.blade(tipk, tuple(d * L * 0.7 + Vector((0, 0, 0.04))), tuple(d * L * 1.02 + Vector((0, 0, 0.04))), 0.18 * L / 1.5 + 0.05, th=th, up=(0, 0, 1), mid=0.2, base=0.9)


def legs(x, R):                                   # POT: navy powder-keg barrel, orange hoops, white stars
    prof = [(0.0, 1.0, B), (0.3, 1.12, B), (1.3, 1.3, B), (2.3, 1.22, B), (2.56, 1.24, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=1.3, clumps=B4)
    for (y0, y1, r0, r1) in ((0.42, 0.62, 1.14, 1.18), (1.9, 2.1, 1.28, 1.26)):
        x.hring(B2, y0, y1, r0 - 0.06, r0 + 0.06, 12, ro1=r1 + 0.06)
    for f in x.around(6, -84, 84):                                            # stave grooves
        f.st(B4, (1.06, 0.7, 0.0), (1.3, 1.85, 0.0), 0.04, 0.04, up=(1, 0, 0))
    f = x.sub(Ry(-D(42)))
    f.star(B3, (1.33, 1.15, 0), 0.24, th=0.08, M=Ry(D(90)))
    for (p, r, fz) in (((0.55, SOIL_Y + 0.13, 0.45), 0.15, ((0.3, 0.35),)), ((0.95, SOIL_Y + 0.11, -0.3), 0.12, ((-0.3, 0.35),))):
        bomb(x, R, p, r, fuse=fz, n=8, lit=False)


def torso(x, R):                                  # STEM: navy stalk with a spiralling orange fuse cord + sparks
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B4, veins=False)
    q = []
    for i in range(25):
        t = i / 24; a = t * 2 * math.pi * 2.0 + 0.4; r = 0.4 - 0.04 * t
        q.append((r * math.cos(a), 2.75 + 3.0 * t, r * math.sin(a)))
    x.tube(B2, q, 0.07, 0.07)
    for i in (6, 14, 21):
        if R.at(1): x.star(GL, q[i], 0.13, th=0.04, n=6, M=Ry(D(-math.degrees(math.atan2(q[i][2], q[i][0])) + 90)))
    for y in (3.2, 5.45): x.cyl(B3, (0, y, 0), 0.4, 0.08, n=8)


def head(x, R):                                   # BLOOM: bomb-berry in front of a cartoon explosion burst
    neck(x, R, B4)
    burst(x, (0, 7.2, -0.4), 0.3, 1.95, 14, kinds=(B2,), tipk=B3, M=Matrix.Diagonal((1.0, 0.5, 1.0)), lo=0.62)
    burst(x, (0, 7.2, -0.28), 0.25, 1.35, 12, kinds=(B3,), tipk=B2, M=Matrix.Diagonal((1.0, 0.6, 1.0)) @ Rz(D(15)), lo=0.7)
    end = bomb(x, R, (0, 7.0, 0.1), 0.72, fuse=((0.25, 0.22), (0.3, 0.1), (0.15, -0.12)), n=14)
    x.ring(B2, (0, 6.62, 0.1), 0.6, 0.66, 0.1, n=12)                           # orange belly band
    if R.at(2):
        for (p, r) in (((1.25, 7.85, 0.2), 0.12), ((-1.35, 7.7, 0.2), 0.14), ((-0.8, 8.0, 0.1), 0.1)): spark(x, p, r)
    if R.at(3):
        torus(x, GL, (0, 8.12, -0.1), 0.42, 0.045, n=14, m=4)
        orbit(x, (0, 7.3, 0), 1.95, 12, M=Rx(D(12)), kinds=(GL, B3, AC, B2), size=0.085, shard=True)
        f = orbit(x, (0, 7.75, -0.1), 1.35, 6, M=Rx(D(-10)), kinds=(B3,), size=0.13)   # smoke-puff ring


def arms(x, R):                                   # LEAVES: spiky slate leaves with orange midribs
    petiole(x, R, B, to=(0.7, 5.45, 0.05))
    for j, (yaw, L, W) in enumerate(((-18, 1.8, 0.48), (14, 1.9, 0.45), (30, 1.4, 0.4))):
        f = vleaf(x, B, D(yaw), (0.7, 5.45 + 0.03 * j, 0.05), L, W, rise=0.5, droop=1.0, th=0.08, n=7, r0=0.0, rib=B2,
                  roll=D(45), ribw=0.045, tipk=B4)
        for i in range(1, 6):                                                 # spikes on both edges
            t = i / 6.5; y = 0.5 * t - 1.0 * t * t; w = W / 2 * max(0.18, math.sin(math.pi * (0.12 + 0.85 * t)))
            for sd in (1, -1):
                f.shard(B4 if i % 2 else B, (L * t, y, sd * w * 0.9), (L * t + 0.1, y + 0.02, sd * (w + 0.14)), 0.04, n=4, tip=0.5)
        if R.at(2): f.b(GL, 0.25, L * 0.5, 0.5 * 0.2 - 0.04 + 0.08, 0.5 * 0.2 - 0.04 + 0.11, -0.02, 0.02)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging mini bomb-berries with lit fuses
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.36), ((2.45, 6.6, 0.05), 0.3)):
        b = hang(x, B4, p, 0.06, 0.04)
        bomb(x, R, (b[0], b[1] - r * 1.15, b[2] + 0.03), r, fuse=((0.5, 0.15), (0.35, 0.2)), n=10)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: explosion cloud (orange burst + white smoke ring)
    frond_mount(x, R, B4)
    burst(x, (0, 5.3, -1.5), 0.2, 1.0, 12, kinds=(B2,), tipk=B3)
    for i in range(9):                                                        # smoke puffs ring
        a = 2 * math.pi * i / 9 + 0.2
        puff(x, B3, (0.62 * math.cos(a), 5.3 + 0.62 * math.sin(a), -1.38), 0.2 + 0.05 * (i % 2), ry=0.14, n=8, M=Rx(D(90)))
    puff(x, GL if R.at(2) else B2, (0, 5.3, -1.32), 0.3, ry=0.12, n=8, M=Rx(D(90)))
    bomb(x, R, (0.0, 4.35, -1.25), 0.3, fuse=((0.4, 0.3),), n=8, lit=False)
    if R.at(3): orbit(x, (0, 5.3, -1.62), 0.98, 8, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: curling lit fuse cords with sparks + a mini bomb
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.3, 6.1, -1.3), (1.95, 6.6, -1.6), (2.6, 6.5, -1.85), (3.05, 7.1, -2.0)],
                             [s, (1.25, 5.3, -1.4), (1.9, 4.9, -1.75), (2.5, 5.1, -1.8), (2.95, 4.65, -1.75)])):
        c = crv(pts, 14)
        x.tube(B, [tuple(p) for p in c], 0.08, 0.05)
        x.tube(B2, [tuple(p + Vector((0.07 * math.cos(i * 1.4), 0.07 * math.sin(i * 1.4), 0))) for i, p in enumerate(c)], 0.035, 0.035)
        if j == 0: spark(x, tuple(c[-1] + Vector((0.05, 0.05, 0))), 0.22, k=GL if R.at(1) else B2)
        else: bomb(x, R, tuple(c[-1] + Vector((0, -0.25, 0))), 0.3, fuse=((0.2, 0.5),), n=8, lit=False)
        if R.at(2): spark(x, tuple(c[7] + Vector((0, 0.1, 0.05))), 0.12)
        vleaf(x, B4, D(-30), tuple(c[3]), 0.55, 0.26, rise=0.25, droop=0.35, th=0.05, n=4, r0=0.0, roll=D(60), rib=B2, ribw=0.03)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: bomb seed with a fizzing fuse + spinning spark / smoke ring
    seed_base(x, R, DK)
    bomb(x, R, (0, -0.2, 0), 0.92, fuse=((0.2, 0.25), (0.25, 0.05)), n=14)
    x.ring(B2, (0, -0.65, 0), 0.74, 0.82, 0.12, n=12)
    for i in range(8):                                                        # Ring1 sparks / Ring2 smoke puffs, XY plane
        a = 2 * math.pi * i / 8 + 0.2; p = (1.25 * math.cos(a), 1.25 * math.sin(a), 0)
        if i % 2: x.star('Ring1', p, 0.2, th=0.07, n=6)
        else: puff(x, 'Ring2', p, 0.17, ry=0.12, n=8, M=Rx(D(90)))
    torus(x, 'Ring1', (0, 0, 0), 1.25, 0.03, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
