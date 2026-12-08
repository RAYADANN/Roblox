# BATTY - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: BLACK BAT ORCHID (Tacca chantrieri - plant first: its two huge black bracts ARE bat wings and its long
# filaments are whiskers). Pot = purple-grey crypt-stone pot with a scalloped bat-wing collar and red gems; stem = black
# stalk with violet ridges, red rings and pleated leaf sheaths; bloom = bat face flower cluster (pointy ears, red eyes,
# fangs) between two giant scalloped bat-wing bracts with glowing veins, long lilac whisker filaments hanging below,
# orbiting red/violet shards (T3); leaves = violet pleated Tacca leaf with red ribs; fruits = sleeping upside-down bat
# pods; frond = bat-wing sail in front of a lilac full moon; vines = curling whisker filaments with lilac beads.
# Seed = black bat seed with ears, red eyes, fangs + spinning wing ring.
# Differs from drake (blue/orange dragon bat-leaves): black/violet/red palette, scalloped bracts, moon + whiskers.
import math
from mathutils import Vector, Matrix
from pbase import *

BLACK, VIOLET, RED, LILAC, STONE = (0.13, 0.08, 0.18), (0.50, 0.18, 0.74), (0.90, 0.10, 0.24), (0.86, 0.76, 0.98), (0.36, 0.31, 0.46)
THEME = {
    'name': 'batty',
    'colors': {'Body': BLACK, 'Body2': VIOLET, 'Body3': RED, 'Body4': LILAC, 'Dark': (0.04, 0.02, 0.06),
               'Ring1': VIOLET, 'Ring2': RED},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': VIOLET, 'Body3': RED, 'Body4': LILAC},
        'arms': {'Body': VIOLET, 'Body2': BLACK, 'Body3': RED, 'Body4': LILAC},
    },
}


def bat_wing(x, R, base, M, fingers, mem=B, bone=B2, glow=True, z=0.0):
    """scalloped bat wing in frame (M, base), local XY plane (face +Z): fingers = [(angle_deg, L)]"""
    f = x.sub(M, base); tips = []
    for (a, L) in fingers:
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); tips.append(d * L)
        horn(f, bone, [(0, 0, 0.04), tuple(d * L * 0.5 + Vector((0, 0.05, 0.04))), tuple(d * L + Vector((0, 0, 0.04)))], 0.06, 0.02, n=4, seg=3)
    for i in range(len(tips) - 1):
        a, b = tips[i], tips[i + 1]; m = (a + b) * 0.42
        f.hull(mem, [(0, 0, dz) for dz in (-0.03, 0.03)] + [tuple(p * 0.97 + Vector((0, 0, dz + 0.004 * (i % 2)))) for p in (a, m, b) for dz in (-0.03, 0.03)])
        if glow and R.at(2): f.st(GL, tuple((a + b) * 0.12), tuple((a + b) * 0.36), 0.04, 0.08, up=(0, 0, 1))
    return f


def bat_face(x, R, c, r, closed=False):
    puff(x, B, c, r, n=10)
    for sd in (1, -1):
        pointy_ear(x, B, (c[0] + sd * r * 0.5, c[1] + r * 0.6, c[2] - r * 0.1), r * 1.5, out=sd * 1.5, inner=B2, lean=0.05)
        if closed: x.st(B4, (c[0] + sd * r * 0.18, c[1] + r * 0.12, c[2] + r * 0.9), (c[0] + sd * r * 0.55, c[1] + r * 0.2, c[2] + r * 0.75), r * 0.12, r * 0.1)
        else: eyeball(x, (c[0] + sd * r * 0.36, c[1] + r * 0.16, c[2] + r * 0.74), r * 0.3, look=(0.1 * sd, 0, 1), white=B4, iris=B3, pupil=EY)
        x.shard(B4, (c[0] + sd * r * 0.18, c[1] - r * 0.35, c[2] + r * 0.86), (c[0] + sd * r * 0.16, c[1] - r * 0.7, c[2] + r * 0.9), r * 0.08, n=4, tip=0.5)
    puff(x, B2, (c[0], c[1] - r * 0.12, c[2] + r * 0.92), r * 0.16, ry=r * 0.08, n=6, M=Rx(D(90)))   # nose


def legs(x, R):                                   # POT: crypt stone + scalloped bat-wing collar + red gems
    prof = [(0.0, 0.95, B), (0.3, 1.12, B), (1.6, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.7, clumps=B3)
    for y in (0.4, 1.2): x.hring(DK, y - 0.03, y + 0.03, 1.0 + 0.1 * y, 1.17 + 0.05 * y, 12)
    for f in x.around(5, -84, 84):                                           # bat-wing scallops under the rim
        for sg in (-1, 1):
            f.blade(B2, (1.36, 2.6, 0.0), (1.3, 1.95, sg * 0.3), 0.36, th=0.06, up=(1, 0, 0), mid=0.4, base=0.9)
    for f in x.around(3, -60, 60):
        puff(f, B3, (1.22, 1.35, 0), 0.13, ry=0.06, n=6, M=Rz(D(-90)))
        if R.at(2): puff(f, GL, (1.27, 1.35, 0), 0.06, ry=0.03, n=6, M=Rz(D(-90)))


def torso(x, R):                                  # STEM: black stalk, violet ridges, red rings, pleated sheaths
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.31, kinds=(B, B), n=8, collar=B2)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        x.st(B2, (0.36 * math.cos(a), 3.1, 0.36 * math.sin(a)), (0.31 * math.cos(a), 5.6, 0.31 * math.sin(a)), 0.07, 0.07)
    for y in (4.1, 5.0): x.ring(B3, (0, y, 0), 0.3, 0.42, 0.1, n=8)
    for i in range(3):                                                       # pleated leaf sheaths at the base
        a = D(90 + 120 * i); d = Vector((math.cos(a), 0, math.sin(a)))
        x.blade(B2, tuple(d * 0.36 + Vector((0, 2.7, 0))), tuple(d * 0.62 + Vector((0, 3.75, 0))), 0.42, th=0.06, up=tuple(d), mid=0.35)


def head(x, R):                                   # BLOOM: bat face between giant bat-wing bracts + whiskers
    neck(x, R, B)
    x.cyl(B, (0, 6.5, -0.05), 0.32, 0.45, n=8, r2=0.4)
    for sd in (1, -1):
        fing = [(78, 1.05), (46, 1.5), (23, 1.72), (2, 1.58)]
        bat_wing(x, R, (0.36 * sd, 7.05, -0.15), None, [(a if sd > 0 else 180 - a, L) for (a, L) in fing])
        bat_wing(x, R, (0.32 * sd, 7.0, -0.28), None, [(a if sd > 0 else 180 - a, L) for (a, L) in ((58, 1.0), (32, 1.2))],
                 mem=B2, bone=B3, glow=False)
    bat_face(x, R, (0, 7.1, 0.15), 0.42)
    for i, (dx, L) in enumerate(((-0.6, 0.66), (-0.3, 0.8), (0.0, 0.72), (0.3, 0.8), (0.6, 0.66))):   # whiskers
        p0 = Vector((dx * 0.5, 6.85, 0.25)); p1 = Vector((dx, 6.85 - L * 0.6, 0.5)); p2 = Vector((dx * 1.25, 6.85 - L, 0.45))
        x.tube(B4 if i % 2 else B2, [tuple(p0), tuple(p1), tuple(p2)], 0.035, 0.025)
        puff(x, GL if (R.at(2) and i % 2 == 0) else B4, tuple(p2), 0.07, n=6)
    if R.at(3):
        orbit(x, (0, 7.4, -0.25), 1.75, 9, M=Rx(D(12)), kinds=(GL, B3, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: violet pleated Tacca leaf with red ribs
    petiole(x, R, B2, to=(0.7, 5.55, 0.1))
    f = vleaf(x, B, D(-8), (0.7, 5.55, 0.1), 1.9, 0.95, rise=0.35, droop=0.9, th=0.1, n=8, r0=0.0, rib=B3, roll=D(78))
    for t in (0.25, 0.45, 0.65):                                             # pleats
        for sg in (-1, 1):
            u = 1.9 * t; y = 0.35 * (u / 1.9) - 0.9 * (u / 1.9) ** 2
            f.st(B2, (u, y + 0.07, 0), (u + 0.35, y + 0.02, sg * 0.42), 0.05, 0.04)
    if R.at(2): f.st(GL, (0.1, 0.12, 0), (1.3, 0.06, 0), 0.04, 0.04)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: sleeping upside-down bat pods
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.9, 0.3), ((2.4, 6.55, 0.05), 0.75, 0.26)):
        b = hang(x, B, p, 0.1, 0.05)
        lathe(x, B, (b[0], b[1] - h, b[2]), [(0.0, 0.0), (0.12 * h, r * 0.85), (0.5 * h, r), (0.85 * h, r * 0.7), (h, 0.0)], n=8)
        for sd in (1, -1):                                                   # folded wings wrapped around
            x.blade(B2, (b[0] + sd * r * 0.75, b[1] - 0.12, b[2] + 0.1), (b[0] + sd * r * 0.5, b[1] - h * 0.85, b[2] + r * 0.6), r * 1.0,
                    th=0.05, up=(sd * 0.7, 0, 0.7), mid=0.35)
            x.shard(B3, (b[0] + sd * r * 0.25, b[1] - 0.02, b[2]), (b[0] + sd * r * 0.3, b[1] + 0.1, b[2] + 0.08), 0.035, n=4, tip=0.5)   # feet claws
            x.st(B4, (b[0] + sd * r * 0.12, b[1] - h * 0.62, b[2] + r * 0.82), (b[0] + sd * r * 0.4, b[1] - h * 0.6, b[2] + r * 0.72), 0.04, 0.04)
        if R.at(2): puff(x, GL, (b[0], b[1] - h * 0.35, b[2] + r * 0.85), r * 0.12, ry=r * 0.06, n=6, M=Rx(D(90)))
    x.shard(B3, (1.9, 6.75, 0.05), (1.9, 6.98, 0.05), 0.06, n=4, tip=0.4)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: bat-wing sail before a lilac full moon
    frond_mount(x, R, B)
    disc(x, B4, (0, 5.75, -1.95), Rx(D(90)), 0.98, 0.08, n=16)
    bat_wing(x, R, (0, 4.75, -1.35), None, [(50, 1.35), (70, 1.95), (90, 2.15), (110, 1.95), (130, 1.35)])
    bat_face(x, R, (0, 4.85, -1.2), 0.26, closed=True)
    if R.at(3): orbit(x, (0, 5.75, -1.5), 1.0, 7, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: curling whisker filaments with lilac beads
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.3, 6.4, -1.1), (2.1, 7.1, -1.35), (2.8, 7.4, -1.5), (3.2, 7.1, -1.55), (3.05, 6.8, -1.5)],
                             [s, (1.4, 5.7, -1.25), (2.3, 5.6, -1.45), (3.0, 5.3, -1.6), (3.3, 4.9, -1.65)],
                             [s, (1.2, 5.0, -1.3), (1.9, 4.2, -1.5), (2.4, 3.6, -1.7), (2.85, 3.45, -1.8)])):
        c = crv(pts, 14)
        x.chain(B if j != 1 else B2, [tuple(p) for p in c], 0.065, 0.035, step=0.1)
        for t in (5, 10):
            p = c[t]; puff(x, B4, tuple(p + Vector((0, -0.12, 0))), 0.07, n=6)
            x.st(B2, tuple(p), tuple(p + Vector((0.0, -0.1, 0))), 0.03, 0.03)
        puff(x, GL if R.at(2) else B3, tuple(c[-1]), 0.1, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: black bat seed + spinning wing ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.8), (1.3, 0.74), (1.8, 0.45), (2.05, 0.0)], n=12)
    for sd in (1, -1):
        pointy_ear(x, B, (0.36 * sd, 0.82, -0.05), 0.85, out=sd * 1.5, inner=B2, lean=0.05)
        eyeball(x, (0.26 * sd, 0.4, 0.62), 0.19, look=(0.05 * sd, 0, 1), white=B4, iris=B3, pupil=EY)
        x.shard(B4, (0.13 * sd, 0.0, 0.76), (0.12 * sd, -0.28, 0.8), 0.06, n=4, tip=0.5)
    puff(x, B2, (0, 0.18, 0.8), 0.09, ry=0.05, n=6, M=Rx(D(90)))
    if R.at(1):
        for a in (0.9, 2.2): puff(x, GL, (0.7 * math.cos(a + 3.14), -0.3, 0.7 * math.sin(a + 3.14)), 0.08, n=6)
    for i in range(3):                                                       # Ring1 bat wings in the XY plane
        a = 2 * math.pi * i / 3 + 0.5
        bat_wing(x, R, (0.92 * math.cos(a), 0.92 * math.sin(a), 0), Rz(a - D(90)), [(20, 0.42), (60, 0.5), (100, 0.42)],
                 mem='Ring1', bone='Ring2', glow=False)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
