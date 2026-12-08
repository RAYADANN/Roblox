# STRIKER - Overmind components (rank 15, T2 + strong glow), seed Kernel (rank 12, T2).
# Idea: soccer-ball allium. Plant first: an ornamental allium (tall scape, strap leaves, papery spathe) whose round
# flower head is a soccer ball made of florets - 12 black pentagon florets + 20 white star florets on pedicels.
# T2 adds a glowing "kick" swoosh ring and sparks. Leaves = arching strap leaves with a white keel, fruits = mini
# soccer-allium puffs, frond = strap-leaf fan with purple classic alliums, vines = runners with purple floret clusters.
# Pot = mowed-turf pot with white pitch lines and a black/white hexagon band.
import math
from mathutils import Vector, Matrix
from pbase import *

WH, BLK, GRASS, GRASS2, LIME, ALL, ALL2, PITCH = (0.97, 0.97, 0.97), (0.12, 0.12, 0.15), (0.28, 0.76, 0.26), \
    (0.16, 0.54, 0.20), (0.66, 0.92, 0.26), (0.64, 0.32, 0.92), (0.82, 0.56, 1.0), (0.10, 0.30, 0.12)
THEME = {
    'name': 'striker', 'tierup': (10, 2),
    'colors': {'Body': GRASS, 'Body2': GRASS2, 'Body3': ALL, 'Body4': WH, 'Dark': BLK, 'Ring1': WH, 'Ring2': BLK},
    'slot_colors': {
        'legs': {'Body': GRASS, 'Body2': GRASS2, 'Body3': WH, 'Body4': LIME},
        'torso': {'Body': GRASS, 'Body2': GRASS2, 'Body3': ALL, 'Body4': WH},
        'head': {'Body': WH, 'Body2': GRASS, 'Body3': ALL, 'Body4': LIME},
        'shoulders': {'Body': GRASS, 'Body2': WH, 'Body3': ALL, 'Body4': LIME},
        'reactor': {'Body': GRASS, 'Body2': GRASS2, 'Body3': ALL, 'Body4': ALL2},
        'wings': {'Body': GRASS, 'Body2': GRASS2, 'Body3': ALL, 'Body4': ALL2},
        'core': {'Body': WH, 'Body2': GRASS, 'Body3': ALL, 'Body4': LIME},
    },
}
_p = (1 + 5 ** 0.5) / 2
ICO = [Vector(v).normalized() for v in ((0, 1, _p), (0, 1, -_p), (0, -1, _p), (0, -1, -_p), (1, _p, 0), (1, -_p, 0), (-1, _p, 0),
                                         (-1, -_p, 0), (_p, 0, 1), (_p, 0, -1), (-_p, 0, 1), (-_p, 0, -1))]
FACES = []
for i in range(12):
    for j in range(i + 1, 12):
        for k in range(j + 1, 12):
            if max((ICO[i] - ICO[j]).length, (ICO[j] - ICO[k]).length, (ICO[i] - ICO[k]).length) < 1.1:
                FACES.append((ICO[i] + ICO[j] + ICO[k]).normalized())


def _M(v):
    return v.to_track_quat('Y', 'Z').to_matrix()


def ball(x, R, c, r, white=B, black=DK, ped=B2, florets=True, n=12):
    # soccer-ball allium head: core puff, 12 black pentagon florets, 20 white star florets on pedicels
    C = Vector(c)
    puff(x, white, c, r * 0.84, n=n)
    for v in ICO:
        x.sub(_M(v), tuple(C + v * r * 0.84)).cyl(black, (0, 0, 0), r * 0.36, 0.1 * r + 0.04, n=5)
        if florets:
            x.st(black, tuple(C + v * r * 0.84), tuple(C + v * r * 1.0), 0.05 * r + 0.02)
            puff(x, black, tuple(C + v * r * 1.03), r * 0.11, ry=r * 0.07, n=5, M=_M(v))
    if florets:
        for v in FACES:
            x.st(ped, tuple(C + v * r * 0.8), tuple(C + v * r * 0.98), 0.05 * r + 0.02)
            puff(x, white, tuple(C + v * r * 1.02), r * 0.13, ry=r * 0.08, n=5, M=_M(v))


def allium(x, c, r, k=B3, k2=B4, n=14, seed=1):
    # classic purple allium: puff + star florets on a shell
    C = Vector(c); puff(x, k, c, r * 0.8, n=8)
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n; q = math.sqrt(1 - y * y); a = i * 2.39996 + seed
        v = Vector((q * math.cos(a), y, q * math.sin(a)))
        x.shard((k, k2)[i % 2], tuple(C + v * r * 0.7), tuple(C + v * r * 1.08), 0.06 * r + 0.02, n=4, tip=0.3)


def legs(x, R):                                   # POT: mowed-turf pot, white pitch lines, hexagon band
    prof = [(0.0, 0.92, B2), (0.45, 1.0, B), (0.9, 1.06, B2), (1.35, 1.12, B), (1.8, 1.18, B2), (2.2, 1.24, B), (2.56, 1.32, B2)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.3, clumps=B4)
    x.hring(B3, 2.28, 2.36, 1.2, 1.3, 12)
    for i, f in enumerate(x.around(5, -72, 72)):                     # hexagon band
        f.sub(Rz(D(-90)), (1.13, 1.55, 0)).cyl((B3, DK)[i % 2], (0, 0, 0), 0.2, 0.12, n=6, rot=0.0)
    g = x.sub(Ry(-D(45))).sub(Rz(D(-90)), (1.06, 0.75, 0))
    g.ring(B3, (0, 0, 0), 0.2, 0.27, 0.1, n=10)
    for (px, pz) in ((0.5, 0.4), (0.8, -0.2), (0.35, -0.7), (0.9, 0.55)):
        for a in (-20, 15):
            x.shard(B4, (px, SOIL_Y, pz), (px + 0.1 * math.sin(D(a)), SOIL_Y + 0.25, pz), 0.04, n=4, tip=0.1)


def torso(x, R):                                  # STEM: tall allium scape wrapped by strap-leaf bases
    pts = [(0, 2.5, 0), (0.02, 3.7, 0.01), (-0.01, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B2), n=8, collar=B4)
    for a in (0.6, 2.7, 4.8):
        vleaf(x, B2, -a, (0.28 * math.cos(a), 2.8, 0.28 * math.sin(a)), 0.62, 0.26, rise=0.9, droop=0.25, th=0.06, n=4, r0=0.0, rib=B4)
    x.ring(B3, (0, 5.4, 0), 0.28, 0.4, 0.14, n=8)
    for sg in (-1, 1): x.shard(B3, (sg * 0.3, 5.4, 0.25), (sg * 0.55, 5.15, 0.4), 0.08, n=4, tip=0.3)


def head(x, R):                                   # BLOOM: big soccer-ball allium head with papery spathe
    neck(x, R, B2)
    for sg in (-1, 1):
        f = x.sub(Ry(D(90 - 90 * sg)) @ Rz(D(-30)), (sg * 0.15, 6.15, -0.1))
        cup_petal(f, B4, 0.75, 0.36, 0.3, n=4, th=0.06)
    ball(x, R, (0, 7.12, 0.02), 0.92, white=B, black=DK, ped=B2)
    if R.at(2):
        x.sub(Rz(D(22)) @ Rx(D(18)), (0, 7.12, 0.02)).ring(GL, (0, 0, 0), 1.18, 1.26, 0.06, n=16)
        for i in range(3):
            a = D(200 + 25 * i); x.st(GL, (1.25 * math.cos(a), 7.12 + 0.3 * i - 0.3, -0.6), (1.6 * math.cos(a), 7.15 + 0.3 * i - 0.3, -0.9), 0.05, 0.04)
        motes(x, (0, 7.2, 0), 1.85, 14, (GL, B4, AC), seed=86, size=0.065, yr=0.7, shard=True)


def arms(x, R):                                   # LEAVES: arching strap leaves with white keel + small allium
    to = petiole(x, R, B, to=(0.65, 5.45, 0.05))
    vleaf(x, B, D(-10), to, 2.1, 0.5, rise=0.85, droop=1.35, th=0.1, n=7, r0=0.05, rib=B2, roll=D(25), tipk=B4)
    vleaf(x, B2, D(30), (0.55, 5.35, -0.1), 1.35, 0.4, rise=0.95, droop=0.6, th=0.09, n=5, r0=0.0, rib=B, roll=D(-10))
    x.tube(B, [(0.6, 5.45, 0.1), (1.1, 6.0, 0.25), (1.25, 6.3, 0.3)], 0.05, 0.04)
    allium(x, (1.28, 6.38, 0.3), 0.24, k=B3, k2=B4, n=12, seed=3)
    if R.at(2):
        vein(x, R, [(0.85, 5.75, 0.1), (1.6, 5.85, 0.0), (2.3, 5.35, -0.05)], t=2, w=0.04)
        motes(x, (1.9, 5.8, 0.2), 0.55, 6, (GL, B4), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: mini soccer-allium puffs on curved pedicels
    to = twig(x, R, B, to=(1.3, 6.35, 0.05))
    for (end, s) in (((1.35, 5.85, 0.1), 0.3), ((2.0, 6.3, 0.0), 0.26), ((2.55, 5.85, 0.05), 0.3)):
        x.tube(B, [to, ((to[0] + end[0]) / 2, max(to[1], end[1]) + 0.25, end[2]), (end[0], end[1] + s, end[2])], 0.05, 0.04, seg=4)
        ball(x, R, end, s, white=B2, black=DK, ped=B, florets=False, n=10)
        if R.at(2): x.sub(Rz(D(25)), end).ring(GL, (0, 0, 0), s * 1.12, s * 1.24, 0.04, n=10)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: strap-leaf fan with three purple alliums
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((55, 1.3), (75, 1.55), (105, 1.55), (125, 1.3))):
        vleaf(x, (B, B2)[i % 2], 0, (0, 4.95, -1.1 - 0.07 * (i % 2)), L, 0.36, rise=0.0, droop=0.15, th=0.07, n=5, r0=0.1, M=Rz(D(a)) @ Rx(D(90)))
    for (t, r) in (((0.0, 6.55, -1.45), 0.36), ((-0.62, 6.05, -1.3), 0.28), ((0.62, 5.95, -1.6), 0.28)):
        x.st(B, (0, 4.95, -1.2), (t[0], t[1] - r * 0.6, t[2]), 0.06)
        allium(x, t, r, k=B3, k2=B4, n=14, seed=t[0])
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.1, -1.4), 0.7, 8, (GL, B4), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: runners with purple floret clusters + a mini ball
    s = vine_root(x, R, B)
    for (pts, end, r) in (([s, (1.4, 6.5, -1.2), (2.3, 6.95, -1.45)], (2.6, 7.1, -1.5), 0.26),
                          ([s, (1.3, 5.45, -1.3), (2.2, 5.0, -1.5)], (2.55, 5.05, -1.55), 0.22)):
        x.tube(B, list(pts) + [end], 0.08, 0.05, seg=10)
        p = Vector(pts[1])
        for sg in (-1, 1): vleaf(x, B2, 0, tuple(p), 0.5, 0.16, rise=0.1, droop=0.1, th=0.05, n=3, r0=0.0, M=Rz(D(60 * sg)) @ Rx(D(80)))
        allium(x, (end[0] + 0.15, end[1] + 0.1, end[2]), r, k=B3, k2=B4, n=10, seed=end[1])
    x.tube(B, [(1.4, 6.5, -1.2), (1.7, 6.95, -1.3)], 0.04, 0.03)
    ball(x, R, (1.75, 7.2, -1.32), 0.22, white=B4, black=DK, ped=B, florets=False, n=8)
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: soccer-ball seed
    seed_base(x, R, DK)
    ball(x, R, (0, 0.0, 0), 0.92, white=B, black=DK, ped=B2, florets=False, n=12)
    if R.at(2): x.sub(Rz(D(20)), (0, 0, 0)).ring(GL, (0, 0, 0), 1.0, 1.06, 0.05, n=16)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    for i in range(16):
        a = 2 * math.pi * i / 16; a2 = 2 * math.pi * (i + 1) / 16
        x.hull('Ring1' if i % 2 else 'Ring2', [(r * math.cos(b), r * math.sin(b), z) for b in (a + 0.03, a2 - 0.03) for r in (1.16, 1.34) for z in (-0.07, 0.07)])
