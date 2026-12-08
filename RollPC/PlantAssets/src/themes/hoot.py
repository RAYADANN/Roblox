# HOOT - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: OWL-FACE PANSY (plant first: a giant pansy whose face blotch is an owl face). Pot = twig nest pot with woven
# sticks, a speckled egg and feathers; stem = deep-purple stalk with cream feather sheaths and gold rings; bloom = big
# front-facing pansy: two deep-purple upper petals ending in owl ear tufts, two violet side petals, a broad lower
# petal, cream face discs with huge gold owl eyes, gold beak, glowing pansy veins, a glowing crescent moon behind and
# orbiting star shards (T3); leaves = feather fans (owl-wing leaves); fruits = small round owlet buds with eyes and
# tufts; frond = night-wing feather fan with a gold crescent; vines = purple vines with hanging feathers and mini
# pansies. Seed = speckled owl egg with peeking eyes + spinning feather ring.
import math
from mathutils import Vector, Matrix
from pbase import *

VIOLET, DEEP, GOLD, CREAM, BROWN, BROWN2 = (0.50, 0.26, 0.85), (0.26, 0.11, 0.48), (1.0, 0.78, 0.20), (0.98, 0.90, 0.74), \
    (0.52, 0.33, 0.18), (0.34, 0.21, 0.11)
THEME = {
    'name': 'hoot',
    'colors': {'Body': VIOLET, 'Body2': DEEP, 'Body3': GOLD, 'Body4': CREAM, 'Dark': (0.12, 0.07, 0.16),
               'Ring1': CREAM, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': BROWN, 'Body2': BROWN2, 'Body3': GOLD, 'Body4': CREAM},
        'core': {'Body': CREAM, 'Body2': VIOLET, 'Body3': GOLD, 'Body4': DEEP},
    },
}


def S(a, b, c): return Matrix(((a, 0, 0), (0, b, 0), (0, 0, c)))


def petal(x, k, c, r, M, sx=1.0, sy=1.0, th=0.09, n=10):
    """rounded flat pansy petal: flattened lathe ball (face along local +Y of M), stretched sx/sy in its plane"""
    puff(x, k, c, r, ry=th, n=n, M=M @ S(sx, 1, sy))


def owl_eye(x, R, c, r, look=(0, 0, 1)):
    eyeball(x, c, r, look=look, white=B3, iris=DK, pupil=EY)


def legs(x, R):                                   # POT: twig nest, woven sticks, speckled egg, feathers
    prof = [(0.0, 0.9, B), (0.3, 1.12, B), (1.4, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.45, clumps=B4)
    for row in range(3):                                                     # woven twigs
        y = 0.75 + 0.55 * row
        for i, f in enumerate(x.around(5, -84, 84)):
            sg = 1 if (i + row) % 2 else -1
            f.st(B2 if (i + row) % 2 else B, (1.21 + 0.02 * row, y - 0.2 * sg, -0.34), (1.23 + 0.02 * row, y + 0.2 * sg, 0.34), 0.09, 0.08, up=(1, 0, 0))
    for f in x.around(3, -60, 60):                                           # stick ends poking out of the rim
        f.st(B2, (1.25, 2.7, -0.1), (1.42, 2.92, 0.15), 0.07, 0.07)
    lathe(x, B4, (0.6, SOIL_Y - 0.05, 0.45), [(0.0, 0.0), (0.06, 0.15), (0.2, 0.2), (0.34, 0.15), (0.42, 0.0)], n=8, M=Rz(D(-20)))
    puff(x, B3, (0.66, SOIL_Y + 0.17, 0.62), 0.03, n=6)
    feather(x, B4, (0.9, SOIL_Y, -0.3), (1.15, SOIL_Y + 0.25, -0.75), 0.24, quill=B3, up=(0.3, 0.7, 0.2), n=4)
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.27, 2.1, 0), (0.04, 0.05, 0.05))


def torso(x, R):                                  # STEM: deep-purple stalk, cream feather sheaths, gold rings
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B2, B2), n=8, collar=B3)
    for i in range(6):
        a = D(90 + 60 * i + (30 if i % 2 else 0)); y = 2.75 if i % 2 else 3.0
        d = Vector((math.cos(a), 0, math.sin(a)))
        feather(x, B4 if i % 2 else B, tuple(d * 0.3 + Vector((0, y, 0))), tuple(d * 0.62 + Vector((0, y + 0.85, 0))), 0.34,
                quill=B3, up=tuple(d), n=4, th=0.06)
    for y in (4.2, 5.2): x.cyl(B3, (0, y, 0), 0.4, 0.1, n=8)


def head(x, R):                                   # BLOOM: owl-face pansy + crescent moon + star orbit
    neck(x, R, B2)
    F = Rx(D(90))                                                           # face frame: petal faces +Z
    for sd in (1, -1):
        petal(x, B2, (0.55 * sd, 7.48, -0.25), 0.66, Rz(D(-22 * sd)) @ F, sx=0.95, sy=1.05)        # upper petals
        x.shard(B2, (0.75 * sd, 7.8, -0.25), (1.08 * sd, 8.08, -0.3), 0.13, n=4, tip=0.3)          # ear tufts
        x.shard(B, (0.62 * sd, 7.85, -0.2), (0.82 * sd, 8.06, -0.22), 0.08, n=4, tip=0.3)
        petal(x, B, (0.9 * sd, 7.0, -0.08), 0.64, Rz(D(-70 * sd)) @ F @ Rx(D(-12)), sx=1.1, sy=0.95)  # side petals
        petal(x, B4, (0.34 * sd, 7.2, 0.22), 0.42, F, th=0.07)                                    # face discs
        owl_eye(x, R, (0.34 * sd, 7.22, 0.36), 0.25, look=(0.12 * sd, 0.0, 1))
        x.st(B2, (0.12 * sd, 7.62, 0.3), (0.62 * sd, 7.46, 0.3), 0.08, 0.08)                         # brows
    petal(x, B, (0, 6.55, 0.0), 0.8, F @ Rx(D(-28)), sx=1.2, sy=0.85)                                 # lower petal
    x.shard(B3, (0, 7.02, 0.4), (0, 6.75, 0.55), 0.09, n=4, tip=0.4)                                 # beak
    x.cyl(B3, (0, 6.92, -0.12), 0.24, 0.3, n=8)
    vk = GL if R.at(2) else B2                                                                       # pansy veins
    for (a, b) in (((0, 6.72, 0.12), (0, 6.15, 0.36)), ((-0.15, 6.7, 0.12), (-0.55, 6.25, 0.3)), ((0.15, 6.7, 0.12), (0.55, 6.25, 0.3)),
                   ((0.6, 6.95, 0.12), (1.25, 6.75, 0.0)), ((-0.6, 6.95, 0.12), (-1.25, 6.75, 0.0))):
        x.st(vk, a, b, 0.05, 0.06, up=(0, 0.3, 1))
    if R.at(3):
        torus(x, GL, (0, 7.05, -0.7), 1.05, 0.07, M=Rx(D(90)), n=12, m=4, a0=D(200), a1=D(340))  # crescent halo
        orbit(x, (0, 7.4, -0.2), 1.75, 8, M=Rx(D(14)), kinds=(GL, B3, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: owl-wing feather fan
    petiole(x, R, B2, to=(0.65, 5.5, 0.05))
    for i, (a, L, k) in enumerate(((22, 2.0, B), (-2, 2.3, B2), (-28, 2.1, B), (-55, 1.7, B2))):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0.12))
        feather(x, k, (0.65, 5.5, 0.08 + 0.03 * i), tuple(Vector((0.65, 5.5, 0.08 + 0.03 * i)) + d * L), 0.62,
                quill=B3, up=(-0.05, 0.3, 1), n=6, th=0.07, vk=B4 if i % 2 == 0 else None)
        if R.at(2): x.st(GL, (0.75, 5.5 + 0.1 * d.y, 0.16 + 0.03 * i), tuple(Vector((0.65, 5.5, 0.16 + 0.03 * i)) + d * L * 0.7), 0.035, 0.05, up=(0, 0.3, 1))
    if R.at(3): motes(x, (2.0, 5.1, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def owlet(x, R, c, r):
    puff(x, B, c, r, n=10)
    petal(x, B4, (c[0], c[1] + r * 0.05, c[2] + r * 0.78), r * 0.62, Rx(D(90)), th=0.04, n=8)
    for sd in (1, -1):
        eyeball(x, (c[0] + sd * r * 0.32, c[1] + r * 0.1, c[2] + r * 0.86), r * 0.24, look=(0, 0, 1), white=B3, iris=DK, pupil=EY)
        x.shard(B2, (c[0] + sd * r * 0.45, c[1] + r * 0.75, c[2]), (c[0] + sd * r * 0.75, c[1] + r * 1.25, c[2]), r * 0.2, n=4, tip=0.3)
    x.shard(B3, (c[0], c[1] - r * 0.05, c[2] + r * 0.95), (c[0], c[1] - r * 0.3, c[2] + r * 1.05), r * 0.1, n=4, tip=0.4)


def shoulders(x, R):                              # FRUITS: owlet buds
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.34), ((2.4, 6.55, 0.05), 0.29)):
        b = hang(x, B2, p, 0.12, 0.05)
        owlet(x, R, (b[0], b[1] - r * 1.05, b[2]), r)
    x.star(B3, (1.9, 6.85, 0.05), 0.14, th=0.05)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: night-wing feather fan + gold crescent
    frond_mount(x, R, B2)
    for i, a in enumerate((56, 73, 90, 107, 124)):
        L = 2.15 if i == 2 else (1.95 if i in (1, 3) else 1.6)
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 4.7, -1.2 - 0.06 * (i % 2)))
        feather(x, B2 if i % 2 else B, tuple(p0), tuple(p0 + d * L), 0.6, quill=B3, up=(0, 0, 1), n=6, th=0.07, vk=B4)
    torus(x, B3, (0, 4.75, -1.05), 0.32, 0.07, M=Rx(D(90)), n=10, m=4, a0=D(40), a1=D(250))
    if R.at(3): orbit(x, (0, 5.9, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def mini_pansy(x, c, r):
    for i in range(5):
        a = D(90 + 72 * i)
        petal(x, B if i else B2, (c[0] + r * 0.5 * math.cos(a), c[1] + r * 0.5 * math.sin(a), c[2] + 0.01 * i), r * 0.55, Rx(D(90)), th=0.04, n=8)
    puff(x, B3, (c[0], c[1], c[2] + 0.06), r * 0.22, n=6)


def wings(x, R):                                  # VINES: purple vines with hanging feathers + mini pansies
    s = vine_root(x, R, B2)
    for (pts, j) in (([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.1, 7.2, -1.5)], 0), ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.1, -1.6)], 1)):
        c = crv(pts, 10)
        x.chain(B2, [tuple(p) for p in c], 0.09, 0.05, step=0.1)
        for t in (4, 8):
            p = c[t]; feather(x, B4 if t == 4 else B, tuple(p), tuple(p + Vector((0.15, -0.75, 0.05))), 0.32, quill=B3, up=(0, 0, 1), n=4, th=0.06)
        mini_pansy(x, tuple(c[10] + Vector((0, 0.1, 0.1))), 0.42)
        if R.at(2): puff(x, GL, tuple(c[6] + Vector((0, 0.12, 0))), 0.07, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: speckled owl egg with peeking eyes + feather ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.8), (1.25, 0.72), (1.75, 0.45), (2.05, 0.0)], n=12)
    for i in range(7):
        a = 2 * math.pi * i / 7 + 0.3; y = -0.65 + 0.32 * (i % 3)
        r = 0.78 if y < 0 else 0.72
        puff(x, B2, (r * math.cos(a), y, r * math.sin(a)), 0.08, ry=0.03, n=6, M=Vector((math.cos(a), 0, math.sin(a))).to_track_quat('Y', 'Z').to_matrix())
    for sd in (1, -1):
        eyeball(x, (0.24 * sd, 0.45, 0.6), 0.2, look=(0, 0.1, 1), white=B3, iris=DK, pupil=EY)
        x.shard(B4, (0.3 * sd, 0.95, 0.0), (0.5 * sd, 1.45, -0.05), 0.12, n=4, tip=0.3)
    x.shard(B3, (0, 0.3, 0.72), (0, 0.12, 0.84), 0.07, n=4, tip=0.4)
    if R.at(1):
        for a in (0.9, 2.2): puff(x, GL, (0.66 * math.cos(a + 3.14), -0.2, 0.66 * math.sin(a + 3.14)), 0.08, n=6)
    for i in range(6):                                                       # Ring1: feathers in the XY plane
        a = 2 * math.pi * i / 6; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        p = d * 1.12
        feather(x, 'Ring1', tuple(p - tg * 0.3), tuple(p + tg * 0.35), 0.3, quill='Ring2', up=(0, 0, 1), n=4, th=0.06)
    torus(x, 'Ring2', (0, 0, 0), 1.12, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
