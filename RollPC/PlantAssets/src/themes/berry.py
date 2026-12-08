# BERRY - Corrupted components (rank 22, T3 top tier), seed Corrupted (T3).
# Idea: GIANT MAGICAL BERRY BUSH (plant first: a real bramble berry bush - thorny canes, serrated trifoliate leaves,
# white 5-petal blossoms, drupelet berries - made giant). Pot = blue berry punnet basket with white lattice; stem = plum
# thorny bramble cane; bloom = giant raspberry of drupelets cupped in a green star calyx, two big blueberries with star
# crowns flanking it, white blossoms, glowing drupelets, orbit + floating berry halo (T3); leaves = serrated trifoliate
# berry leaves; fruits = hanging blueberry + blackberry clusters; frond = arching thorny canes with blossoms; vines =
# bramble vine with berries. Seed = berry seed in a green calyx + spinning berry ring.
# Differs from jingle (holly) / boba (pearls) / ruby (rose): raspberry-pink drupelets + blueberry indigo.
import math
from mathutils import Vector
from pbase import *

RASP, BLUE, WHITE, LEAF, PLUM = (0.95, 0.16, 0.42), (0.28, 0.30, 0.80), (0.98, 0.95, 0.95), (0.30, 0.66, 0.26), (0.34, 0.10, 0.36)
THEME = {
    'name': 'berry',
    'colors': {'Body': RASP, 'Body2': BLUE, 'Body3': WHITE, 'Body4': LEAF, 'Dark': (0.07, 0.03, 0.08),
               'Ring1': RASP, 'Ring2': BLUE},
    'slot_colors': {
        'legs': {'Body': BLUE, 'Body2': WHITE, 'Body3': RASP, 'Body4': LEAF},
        'torso': {'Body': PLUM, 'Body2': RASP, 'Body3': WHITE, 'Body4': LEAF},
        'arms': {'Body': LEAF, 'Body2': RASP, 'Body3': WHITE, 'Body4': PLUM},
        'shoulders': {'Body': BLUE, 'Body2': PLUM, 'Body3': WHITE, 'Body4': LEAF},
        'reactor': {'Body': PLUM, 'Body2': RASP, 'Body3': WHITE, 'Body4': LEAF},
        'wings': {'Body': PLUM, 'Body2': RASP, 'Body3': WHITE, 'Body4': LEAF},
    },
}


def drupes(x, k, c, r, h, rows=5, per=8, d=0.1, glow=None, every=7):
    """raspberry / blackberry: rows of drupelet balls on an egg-like surface (base at c, height h, radius r)"""
    j = 0
    for i in range(rows):
        t = (i + 0.5) / rows; y = c[1] + h * t; rr = r * math.sin(math.pi * (0.15 + 0.8 * t)) ** 0.8
        m = max(4, int(per * rr / r + 0.5))
        for q in range(m):
            a = 2 * math.pi * q / m + 0.4 * i; j += 1
            x.ball(glow if (glow and j % every == 0) else k, (c[0] + rr * math.cos(a), y, c[2] + rr * math.sin(a)), d * (0.9 + 0.2 * (i % 2)), n=5)
    x.ball(k, (c[0], c[1] + h * 0.5, c[2]), (r * 0.85, h * 0.5, r * 0.85), n=8)


def blueberry(x, k, c, r, crown=DK, n=10):
    puff(x, k, c, r, ry=r * 0.9, n=n)
    for i in range(5):
        a = 2 * math.pi * i / 5
        x.shard(crown, (c[0] + r * 0.18 * math.cos(a), c[1] + r * 0.86, c[2] + r * 0.18 * math.sin(a)),
                (c[0] + r * 0.42 * math.cos(a), c[1] + r * 1.02, c[2] + r * 0.42 * math.sin(a)), r * 0.09, n=4, tip=0.5)


def blossom(x, c, M, s, R, k=B3, eye=None):
    petal_ring(x, c, M, 5, 0.05 * s, 0.32 * s, 0.26 * s, kinds=(k,), th=0.045, cup=0.08 * s, rot=0.3, seg=2)
    f = x.sub(M, c); f.ball(eye or (GL if R.at(2) else B), (0, 0.04, 0), 0.08 * s, n=5)


def calyx(x, c, n, L, W, k=B4, cup=0.15):
    petal_ring(x, c, None, n, 0.1, L, W, kinds=(k,), th=0.06, cup=cup, rot=0.2, seg=2, tip=0.05)


def thorns(x, k, pts, every=2, L=0.14):
    c = crv(pts, 10)
    for i in range(1, 10, every):
        a, b = c[i], c[i + 1]; d = (b - a).normalized(); sd = Vector((0, 1, 0)) if i % 4 else Vector((0, 0, 1))
        n_ = (sd - d * d.dot(sd)).normalized()
        x.shard(k, tuple(a), tuple(a + n_ * L + d * 0.05), 0.035, n=4, tip=0.6)


def legs(x, R):                                   # POT: blue berry punnet + white lattice
    prof = [(0.0, 1.0, B), (0.3, 1.14, B), (1.5, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.4, clumps=B3)
    for f in x.around(5, -84, 84):                                           # lattice diagonals
        f.st(B2, (1.18, 0.6, -0.25), (1.27, 2.4, 0.25), 0.07, 0.04, up=(1, 0, 0))
        f.st(B2, (1.18, 0.6, 0.25), (1.275, 2.4, -0.25), 0.07, 0.04, up=(1, 0, 0))
    for (px, pz, k) in ((0.5, 0.45, B3), (0.75, -0.3, B), (0.3, -0.7, B3)):  # spilled berries on the soil
        x.ball(k, (px, SOIL_Y + 0.08, pz), 0.12, n=6)


def torso(x, R):                                  # STEM: thorny bramble cane
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.03), (-0.06, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B), n=8, collar=B4)
    for i, y in enumerate((3.0, 3.45, 3.9, 4.35, 4.8, 5.25, 5.65)):
        a = 1.3 * i; r = 0.34
        x.shard(B2, (r * math.cos(a), y, r * math.sin(a)), (0.55 * math.cos(a), y + 0.1, 0.55 * math.sin(a)), 0.05, n=4, tip=0.6)
    for (sd, y) in ((1, 3.75), (-1, 4.6)):
        x.st(B, (0.25 * sd, y, 0.1), (0.55 * sd, y + 0.25, 0.2), 0.06, 0.06)
        blossom(x, (0.58 * sd, y + 0.28, 0.22), Rx(D(50)), 0.8, R)


def head(x, R):                                   # BLOOM: giant raspberry + blueberries + blossoms
    neck(x, R, B4)
    calyx(x, (0, 6.38, 0), 6, 0.72, 0.36, cup=-0.1)
    drupes(x, B, (0, 6.42, 0.0), 0.66, 1.5, rows=6, per=10, d=0.15, glow=GL if R.at(2) else None)
    for sd in (1, -1):                                                       # flanking blueberries
        x.st(B4, (0.15 * sd, 6.4, -0.1), (0.95 * sd, 7.0, -0.1), 0.07, 0.07)
        blueberry(x, B2, (1.12 * sd, 7.28, -0.1), 0.36, crown=DK)
        calyx(x, (1.05 * sd, 6.95, -0.1), 5, 0.3, 0.18, cup=0.12)
        blossom(x, (0.72 * sd, 7.85, 0.15), Rx(D(40)) @ Rz(D(-25 * sd)), 1.0, R)
    if R.at(3):
        orbit(x, (0, 7.4, 0), 1.9, 10, M=Rx(D(12)), kinds=(GL, B3, AC), size=0.08, shard=True)
        orbit(x, (0, 8.08, 0), 0.5, 5, kinds=(B, GL), size=0.065)


def arms(x, R):                                   # LEAVES: serrated trifoliate berry leaf
    petiole(x, R, B4, to=(0.8, 5.5, 0.1))
    for (yaw, L, W, dz) in ((-8, 1.45, 0.62, 0.0), (32, 1.05, 0.48, 0.03), (-48, 1.05, 0.48, 0.03)):
        vleaf(x, B, D(yaw), (0.8, 5.5 + dz, 0.1), L, W, rise=0.4, droop=0.8, th=0.08, n=6, r0=0.0, rib=B2, roll=D(50), ribw=0.035)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging blueberry + blackberry clusters
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    b = hang(x, B4, (1.3, 6.55, 0.0), 0.15, 0.04)
    for (dx, dy, dz, r) in ((0.0, -0.25, 0.05, 0.25), (0.22, -0.55, 0.0, 0.22), (-0.2, -0.6, 0.08, 0.2), (0.05, -0.85, 0.05, 0.18)):
        x.st(B4, b, (b[0] + dx, b[1] + dy + r, b[2] + dz), 0.03, 0.03)
        blueberry(x, B, (b[0] + dx, b[1] + dy, b[2] + dz), r, crown=DK, n=8)
    b = hang(x, B4, (2.4, 6.55, 0.05), 0.12, 0.04)
    calyx(x, (b[0], b[1] - 0.02, b[2]), 5, 0.22, 0.12, cup=0.05)
    drupes(x, B2, (b[0], b[1] - 0.72, b[2]), 0.25, 0.68, rows=4, per=7, d=0.08, glow=GL if R.at(2) else None, every=5)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: arching thorny canes with blossoms
    frond_mount(x, R, B)
    c = Vector((0, 4.85, -1.1))
    for i in range(5):
        a = D(42 + 96 * i / 4); L = 1.4 + 0.4 * math.sin(math.pi * i / 4)
        d = Vector((math.cos(a) * 0.5, math.sin(a), -0.35)).normalized()
        pts = [tuple(c), tuple(c + d * L * 0.5 + Vector((0, 0.12, 0))), tuple(c + d * L)]
        x.tube(B, pts, 0.07, 0.045)
        thorns(x, B2, pts, every=3, L=0.12)
        blossom(x, tuple(c + d * L + Vector((0, 0, 0.05))), Rx(D(80)), 0.9, R)
        vleaf(x, B4, a + D(-90), tuple(c + d * L * 0.6), 0.45, 0.24, rise=0.15, droop=0.25, th=0.05, n=3, r0=0.0, roll=D(70))
    if R.at(3): orbit(x, (0, 5.5, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: bramble vine with berries + blossoms
    s = vine_root(x, R, B)
    for (pts, top) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.9, 7.0, -1.5)], True),
                       ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.3, -1.6)], False)):
        x.tube(B, pts, 0.08, 0.05)
        thorns(x, B2, pts, every=2)
        c = crv(pts, 10); e = c[-1]
        if top: blossom(x, tuple(e), Rx(D(60)), 1.2, R)
        else: drupes(x, B2, (e[0], e[1] - 0.5, e[2]), 0.2, 0.5, rows=3, per=6, d=0.08, glow=GL if R.at(2) else None, every=4)
        x.ball(B2, tuple(c[5] + Vector((0, -0.2, 0.05))), 0.12, n=6)
        vleaf(x, B4, D(-30), tuple(c[4]), 0.5, 0.26, rise=0.2, droop=0.3, th=0.05, n=3, r0=0.0, roll=D(60))
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: berry seed in a green calyx + spinning berry ring
    seed_base(x, R, DK)
    drupes(x, B, (0, -0.85, 0), 0.82, 1.9, rows=6, per=11, d=0.16, glow=GL if R.at(1) else None, every=6)
    calyx(x, (0, 1.0, 0), 6, 0.55, 0.3, cup=0.2)
    for i in range(8):                                                       # Ring1 berries in the XY plane
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0))
        x.ball('Ring1' if i % 2 else 'Ring2', tuple(d * 1.15), 0.14, n=6)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
