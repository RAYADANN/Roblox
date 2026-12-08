# PYLON - Blackhat components (rank 14, T2 + extra glow), seed Kernel (rank 12, T2).
# Idea: traffic-cone tulips. Plant first: a tulip clump whose flowers are tall closed tulip cups shaped like traffic
# cones (6 petal lobes, orange, two white reflective bands, square dark calyx plate). Bloom = one hero cone tulip + two
# leaning side tulips in wrapping leaf sheaths. Leaves = long arching tulip leaves with white midstripe, fruits = mini
# cone buds hanging, frond = tall tulip leaf fan with cone buds, vines = runners + barrier-tape tendril.
# Pot = orange cone pot with white bands on a square asphalt plate.
import math
from mathutils import Vector
from pbase import *

OR, OR2, WH, ASPH, LIME, GRN, GRN2, YEL = (1.0, 0.45, 0.08), (0.92, 0.30, 0.05), (0.97, 0.97, 0.95), (0.20, 0.21, 0.25), \
    (0.62, 0.88, 0.22), (0.24, 0.62, 0.22), (0.16, 0.45, 0.20), (1.0, 0.85, 0.10)
THEME = {
    'name': 'pylon', 'tierup': (10, 2),
    'colors': {'Body': GRN, 'Body2': WH, 'Body3': OR, 'Body4': LIME, 'Dark': ASPH, 'Ring1': OR, 'Ring2': WH},
    'slot_colors': {
        'legs': {'Body': OR, 'Body2': WH, 'Body3': YEL, 'Body4': LIME},
        'torso': {'Body': GRN, 'Body2': GRN2, 'Body3': OR, 'Body4': WH},
        'head': {'Body': OR, 'Body2': WH, 'Body3': GRN, 'Body4': LIME},
        'shoulders': {'Body': GRN, 'Body2': WH, 'Body3': OR, 'Body4': LIME},
        'wings': {'Body': GRN, 'Body2': WH, 'Body3': OR, 'Body4': LIME},
        'core': {'Body': OR, 'Body2': WH, 'Body3': GRN, 'Body4': OR2},
    },
}
CONE = [(0.0, 0.0), (0.04, 0.82), (0.11, 1.0), (0.3, 0.8), (0.55, 0.54), (0.8, 0.28), (0.94, 0.12), (1.0, 0.0)]


def _rc(t):
    for (y0, r0), (y1, r1) in zip(CONE[:-1], CONE[1:]):
        if y0 <= t <= y1: return r0 + (r1 - r0) * (t - y0) / (y1 - y0)
    return 0.0


def cone_tulip(x, R, c, M, h, r, k=B, band=B2, plate=DK, glow=False, tips=True):
    # traffic-cone tulip: 6-lobed cone cup along local +Y, two reflective bands, pointed petal tips, square calyx plate
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(t * h, q * r) for (t, q) in CONE], n=12, lobes=6, dent=0.16)
    for i, (t0, t1) in enumerate(((0.36, 0.47), (0.62, 0.71))):
        kk = GL if (glow and i == 1) else band
        lathe(f, kk, (0, 0, 0), [(t0 * h, _rc(t0) * r + 0.035), (t1 * h, _rc(t1) * r + 0.035)], n=12)
    if tips:
        for i in range(3):
            a = 2 * math.pi * i / 3 + 0.5; d = Vector((math.cos(a), 0, math.sin(a)))
            f.shard(k, tuple(d * 0.18 * r + Vector((0, 0.86 * h, 0))), tuple(d * 0.42 * r + Vector((0, 1.06 * h, 0))), 0.07 * r + 0.02, n=4, tip=0.2)
    f.cyl(plate, (0, -0.03, 0), r * 0.95, 0.08, n=4, rot=0.0)
    if glow: puff(f, GL, (0, h + 0.05, 0), 0.07 + 0.05 * r, n=6)
    return f


def legs(x, R):                                   # POT: orange cone pot with white bands on a square asphalt plate
    x.hb(DK, 1.42, 0.0, 0.2, -1.42, 1.42)
    x.hb(B3, 1.3, 0.2, 0.26, -1.3, 1.3)
    prof = [(0.26, 0.98, B), (0.7, 1.04, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.5, clumps=B4)
    for (y0, y1) in ((1.0, 1.32), (1.75, 2.05)):
        r0 = 1.04 + (1.3 - 1.04) * (y0 - 0.7) / 1.86; r1 = 1.04 + (1.3 - 1.04) * (y1 - 0.7) / 1.86
        x.hring(B2, y0, y1, r0 - 0.1, r0 + 0.04, 12, ro1=r1 + 0.04, ri1=r1 - 0.1)
    for f in x.around(6, -75, 75):                                   # hazard chevrons under the rim
        f.st(DK, (1.33, 2.32, -0.12), (1.37, 2.48, 0.08), 0.08, 0.06)
    if R.at(2):
        for f in x.around(3, -60, 60): puff(f, GL, (1.12, 0.48, 0), 0.08, n=6)


def torso(x, R):                                  # STEM: tulip stem wrapped by barrier tape
    pts = [(0, 2.5, 0), (0.04, 3.7, 0.02), (-0.03, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B4)
    q = []
    for i in range(23):
        t = i / 22; y = 2.85 + 2.7 * t; a = t * 2 * math.pi * 1.4 + 3.4; r = 0.37 - 0.04 * t
        q.append((r * math.cos(a), y, r * math.sin(a)))
    for j, (p0, p1) in enumerate(zip(q[:-1], q[1:])):
        x.st((B3, B4)[j % 2], p0, p1, 0.16, 0.05, up=(p0[0], 0, p0[2]))
    for (a, y) in ((0.7, 3.4), (3.6, 4.3)):
        vleaf(x, B2, -a, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.7, 0.26, rise=0.45, droop=0.2, th=0.06, n=4, r0=0.0, tipk=B3)


def head(x, R):                                   # BLOOM: hero cone tulip + two leaning side tulips in leaf sheaths
    neck(x, R, B4)
    for sg in (-1, 1):                                               # wrapping leaf sheaths
        f = x.sub(Ry(D(90 - 90 * sg)) @ Rz(D(-8)), (sg * 0.25, 6.15, -0.05))
        cup_petal(f, B3, 1.2, 0.55, 0.35, n=5, th=0.08, stripe=B4)
    cone_tulip(x, R, (0, 6.22, 0.08), Rx(D(6)), 1.8, 0.82, glow=R.at(2))
    for sg in (-1, 1):
        cone_tulip(x, R, (sg * 0.32, 6.26, 0.18), Rz(D(-34 * sg)) @ Rx(D(14)), 1.2, 0.5, glow=R.at(2))
    if R.at(2):
        motes(x, (0, 7.25, 0), 1.8, 14, (GL, B, B2, AC), seed=82, size=0.065, yr=0.7, shard=True)


def arms(x, R):                                   # LEAVES: long arching tulip leaves with white midstripe
    to = petiole(x, R, B, to=(0.7, 5.45, 0.05))
    vleaf(x, B, D(-10), to, 2.05, 0.66, rise=0.75, droop=1.25, th=0.1, n=7, r0=0.05, rib=B2, roll=D(22), tipk=B4)
    vleaf(x, B4, D(28), (0.55, 5.35, -0.1), 1.3, 0.48, rise=0.9, droop=0.55, th=0.09, n=5, r0=0.0, rib=B2, roll=D(-10))
    if R.at(2):
        vein(x, R, [(0.9, 5.75, 0.1), (1.6, 5.85, 0.0), (2.3, 5.35, -0.05)], t=2, w=0.04)
        motes(x, (1.9, 5.8, 0.2), 0.55, 6, (GL, B3), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: mini cone buds hanging from an arched twig
    to = twig(x, R, B, to=(1.35, 6.35, 0.05))
    x.tube(B, [to, (1.95, 6.55, 0.08), (2.5, 6.35, 0.1)], 0.06, 0.045)
    for (p, s) in (((1.35, 6.32, 0.05), 1.0), ((1.95, 6.52, 0.08), 0.82), ((2.5, 6.32, 0.1), 0.92)):
        for i in range(3):
            a = 2 * math.pi * i / 3 + 0.4
            x.shard(B, (p[0], p[1] - 0.04, p[2]), (p[0] + 0.24 * math.cos(a), p[1] - 0.16, p[2] + 0.24 * math.sin(a)), 0.06, n=4, tip=0.3)
        cone_tulip(x, R, (p[0], p[1] - 0.1, p[2]), Rz(D(180)), 1.05 * s, 0.3 * s, k=B3, band=B2, plate=B4, glow=R.at(2), tips=False)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: tall tulip-leaf fan with two cone buds
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((55, 1.3), (72, 1.65), (90, 1.75), (108, 1.65), (125, 1.3))):
        vleaf(x, (B, B4)[i % 2], 0, (0, 4.95, -1.1 - 0.07 * (i % 2)), L, 0.5, rise=0.0, droop=0.0, th=0.08, n=5, r0=0.1,
              rib=B2, tipk=B3, M=Rz(D(a)) @ Rx(D(90)))
    for sg in (-1, 1):
        x.tube(B, [(0, 4.95, -1.3), (sg * 0.45, 5.7, -1.35), (sg * 0.62, 6.1, -1.4)], 0.05, 0.04)
        cone_tulip(x, R, (sg * 0.62, 6.1, -1.4), Rz(D(-14 * sg)), 0.8, 0.3, glow=R.at(2), tips=False)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.1, -1.4), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: runner with cone buds + barrier-tape tendril
    s = vine_root(x, R, B)
    pts = [s, (1.3, 6.4, -1.2), (2.2, 6.9, -1.4), (2.9, 6.7, -1.5)]
    x.tube(B, pts, 0.08, 0.05, seg=10)
    for (p, h) in (((1.3, 6.4, -1.2), 0.6), ((2.2, 6.9, -1.4), 0.7), ((2.9, 6.7, -1.5), 0.62)):
        cone_tulip(x, R, p, Rz(D(-18)), h, 0.24, k=B3, band=B2, plate=B4, glow=R.at(2), tips=False)
    q = []
    for i in range(17):
        t = i / 16; q.append((0.7 + 2.2 * t, 5.6 - 0.9 * t + 0.25 * math.sin(t * 9), -1.0 - 0.45 * t + 0.15 * math.cos(t * 9)))
    for j, (p0, p1) in enumerate(zip(q[:-1], q[1:])):
        x.st((B3, B2)[j % 2], p0, p1, 0.16, 0.05, up=(0, 0, 1))
    for (p, a) in (((1.6, 6.55, -1.25), 40), ((2.55, 6.85, -1.45), -30)):
        vleaf(x, B4, 0, p, 0.5, 0.2, rise=0.1, droop=0.1, th=0.05, n=3, r0=0.0, M=Rz(D(a)) @ Rx(D(80)))
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B3, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: cone-tulip bulb with white bands, roots and a sprout
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.55, 0), [(0.0, 0.0), (0.12, 0.5), (0.4, 0.74), (0.7, 0.7), (1.0, 0.45), (1.3, 0.14), (1.42, 0.0)], n=12, lobes=6, dent=0.12)
    for (y0, y1, r0, r1) in ((-0.2, -0.04, 0.76, 0.74), (0.3, 0.42, 0.52, 0.42)):
        lathe(x, GL if (R.at(2) and y0 > 0) else B2, (0, 0, 0), [(y0, r0), (y1, r1)], n=12)
    x.cyl(DK, (0, -0.56, 0), 0.68, 0.08, n=4, rot=0.0)
    for i in range(5):
        a = 2 * math.pi * i / 5; x.st(B4, (0.2 * math.cos(a), -0.55, 0.2 * math.sin(a)), (0.4 * math.cos(a), -0.78, 0.4 * math.sin(a)), 0.05)
    for sg in (-1, 1): vleaf(x, B3, D(90 + 90 * sg), (0, 0.8, 0), 0.5, 0.2, rise=0.45, droop=0.1, th=0.06, n=3, r0=0.0)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(16):
        a = 2 * math.pi * i / 16; a2 = 2 * math.pi * (i + 1) / 16
        x.hull('Ring1' if i % 2 else 'Ring2', [(r * math.cos(b), r * math.sin(b), z) for b in (a + 0.02, a2 - 0.02) for r in (1.08, 1.3) for z in (-0.08, 0.08)])
