# DAPPER - Cracked components (rank 6, T1), seed Legendary (rank 4, T0).
# Idea: top-hat tulip. A real red tulip wearing a tilted mini top hat; bow-tie shaped leaves.
# Pot = upside-down black top hat (brim = rim, red band, gold buckle, tulip boutonniere), stem = slim stem with a red
# bow tie at the collar, bloom = red tulip with a tilted top hat, leaves = strap leaf + two bow-tie leaves,
# fruits = hanging tulip buds with a gold chain and monocle, frond = fan of strap leaves with a tall bud,
# vines = black walking-cane tendril with gold bands + bud tendril. Seed = tulip bulb with top hat and bow tie.
import math
from pbase import *

RED, RED2, DGREEN, GREEN2 = (0.86, 0.10, 0.18), (1.0, 0.38, 0.42), (0.18, 0.52, 0.26), (0.38, 0.72, 0.32)
BLACK, CHAR, GOLD, TAN, SOILC = (0.10, 0.10, 0.12), (0.24, 0.24, 0.27), (1.0, 0.78, 0.25), (0.86, 0.66, 0.45), (0.20, 0.13, 0.10)
THEME = {
    'name': 'dapper',
    'colors': {'Body': DGREEN, 'Body2': GREEN2, 'Body3': RED, 'Body4': BLACK, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': BLACK, 'Body2': CHAR, 'Body3': RED, 'Body4': GOLD},
        'head': {'Body': RED, 'Body2': RED2, 'Body3': DGREEN, 'Body4': BLACK},
        'shoulders': {'Body': RED, 'Body2': RED2, 'Body3': DGREEN, 'Body4': GOLD},
        'wings': {'Body': DGREEN, 'Body2': RED, 'Body3': GOLD, 'Body4': BLACK},
        'core': {'Body': TAN, 'Body2': BLACK, 'Body3': RED, 'Body4': GREEN2},
    },
}
strap = lambda t: max(0.25, math.sin(math.pi * (0.1 + 0.85 * t))) ** 0.6


def hat(x, c, s, M=None, crown=B4, band=B2, brim=None):
    f = x.sub(M, c)
    f.cyl(brim or crown, (0, 0.04 * s, 0), 0.62 * s, 0.08 * s, n=10)
    f.cyl(crown, (0, 0.36 * s, 0), 0.4 * s, 0.56 * s, n=10, r2=0.44 * s)
    f.cyl(band, (0, 0.18 * s, 0), 0.43 * s, 0.14 * s, n=10)
    return f


def bowtie(x, c, s, k, knot, stripe=None, M=None, th=0.1):
    """bow tie in the local XY plane (face +Z), centred on c"""
    f = x.sub(M, c)
    for sx in (1, -1):
        f.hull(k, [(sx * 0.1 * s, y * 0.12 * s, z) for y in (-1, 1) for z in (-th / 2, th / 2)] +
               [(sx * 0.75 * s, y * 0.42 * s, z) for y in (-1, 1) for z in (-th / 2, th / 2)])
        if stripe:
            for y in (-0.2, 0.2): f.st(stripe, (sx * 0.2 * s, y * 0.5 * s, th / 2), (sx * 0.68 * s, y * 1.5 * s, th / 2), 0.05 * s, 0.05)
    f.bc(knot, (0, 0, 0), (0.13 * s, 0.16 * s, th * 0.8))


def tulip(x, c, H, W, k=B, tip=B2, M=None, lean=0.25):
    f = x.sub(M, c)
    for j, (r, off, h, w, ln) in enumerate(((0.3 * W, 0, H, W, lean), (0.17 * W, 60, H * 0.96, W * 0.85, lean * 0.6))):
        for i in range(3):
            a = D(90 + 120 * i + off)
            g = f.sub(Ry(-a), (r * math.cos(a), 0.03 * j, r * math.sin(a)))
            cup_petal(g, k, h, w, ln, n=5, th=0.13, tipk=tip)
    f.cyl(k, (0, H * 0.4, 0), 0.28 * W, H * 0.7, n=6)


def legs(x, R):                                   # POT: upside-down top hat
    prof = [(0.0, 1.22, B), (0.12, 1.28, B), (2.3, 1.13, B), (2.56, 1.1, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.14, rim_out=0.32, band=0.9, clumps=B3)
    x.hring(B2, RIM_Y - 0.02, RIM_Y + 0.1, 1.31, 1.42, 12)                       # curled brim lip
    x.hring(B3, 1.85, 2.3, 1.12, 1.19, 12)                                       # red satin band
    x.hb(B4, 0.2, 1.88, 2.27, 1.17, 1.21); x.hb(B3, 0.1, 1.97, 2.18, 1.2, 1.23)   # gold buckle
    q = Ry(-D(48)); f = x.sub(q, (0, 0, 0))                                       # tulip boutonniere in the band
    f.st(B, (1.18, 1.95, 0), (1.32, 2.55, 0), 0.06)
    f.cyl(B3, (1.33, 2.62, 0), 0.12, 0.2, n=6, r2=0.08)
    vleaf(f, B4, 0, (1.2, 2.05, 0), 0.3, 0.14, rise=0.2, droop=0.0, th=0.05, n=3, r0=0.0, pitch=D(55))


def torso(x, R):                                  # STEM: slim stem with a red bow tie
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    bowtie(x, (0, 5.5, 0.36), 0.62, B3, B4, stripe=B4)
    for side in (1, -1):                                                         # clasping strap leaves
        vleaf(x, B2, 0 if side > 0 else math.pi, (0, 2.7, 0.05), 1.2, 0.42, rise=1.0, droop=0.15, th=0.08, n=6, r0=0.15,
              pitch=D(55), shape=strap, rib=B, roll=side * D(20))


def head(x, R):                                   # BLOOM: red tulip wearing a tilted top hat
    neck(x, R, B3)
    x.cyl(B3, (0, 6.34, 0), 0.3, 0.2, n=8, r2=0.46)
    for side in (1, -1):
        vleaf(x, B3, 0 if side > 0 else math.pi, (0, 6.25, 0.05), 0.75, 0.32, rise=0.55, droop=0.2, th=0.08, n=4, r0=0.25,
              pitch=D(20), shape=strap)
    tulip(x, (0, 6.38, 0), 1.15, 1.0, lean=0.32)
    hat(x, (0.06, 7.42, 0.02), 1.0, M=Rz(D(-12)) @ Rx(D(8)))
    if R.at(1): x.sub(Rz(D(-12)) @ Rx(D(8)), (0.06, 7.42, 0.02)).bc(GL, (0, 0.18, 0.43), (0.08, 0.06, 0.03))


def arms(x, R):                                   # LEAVES: strap leaf + two bow-tie leaves
    to = petiole(x, R, B, to=(0.85, 5.5, 0.05))
    vleaf(x, B, D(-15), to, 1.55, 0.55, rise=0.3, droop=1.25, th=0.1, n=7, r0=0.0, shape=strap, rib=B2, roll=D(30))
    x.tube(B, [to, (1.3, 5.7, 0.12), (1.75, 5.82, 0.18)], 0.06, 0.05)
    bowtie(x, (1.9, 5.82, 0.2), 0.95, B2, B3, stripe=B, M=Ry(D(-10)))
    x.tube(B, [(1.25, 5.45, 0.1), (1.9, 4.95, 0.2), (2.35, 4.45, 0.24)], 0.05, 0.04)
    bowtie(x, (2.4, 4.38, 0.25), 0.72, B2, B3, stripe=B, M=Ry(D(-10)) @ Rz(D(-25)))


def bud(x, top, s, M=None):
    f = x.sub(M, top)
    f.cyl(B3, (0, -0.06 * s, 0), 0.16 * s, 0.14 * s, n=6, r2=0.08 * s)
    for i in range(3):
        a = D(90 + 120 * i)
        g = f.sub(Rz(math.pi) @ Ry(-a), (0.1 * s * math.cos(a), -0.1 * s, 0.1 * s * math.sin(a)))
        cup_petal(g, B if i else B2, 0.9 * s, 0.7 * s, -0.12 * s, n=5, th=0.12)


def shoulders(x, R):                              # FRUITS: hanging tulip buds, gold chain + monocle
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.72, 0.1), (2.35, 6.6, 0.12)], 0.06, 0.045)
    bud(x, hang(x, B3, (1.4, 6.6, 0.05), 0.12), 1.0)
    bud(x, hang(x, B3, (2.35, 6.6, 0.12), 0.1), 0.8)
    x.chain(B4, [(1.45, 6.4, 0.22), (1.9, 6.08, 0.3), (2.35, 6.38, 0.26)], 0.035, 0.035)
    x.sub(Rx(D(90)), (1.9, 5.92, 0.3)).ring(B4, (0, 0, 0), 0.1, 0.16, 0.05, n=8)
    if R.at(1): x.bc(GL, (1.9, 5.92, 0.3), (0.06, 0.06, 0.02))


def reactor(x, R):                                # FROND: strap leaf fan with a tall bud
    b = frond_mount(x, R, B4)
    fan(x, B, (0, b[1] - 0.1, -1.1), 5, 1.55, 0.5, 64, 116, rib=B2, th=0.1, kinds=(B, B2))
    x.tube(B, [(0, b[1], -1.2), (0.02, 6.0, -1.3), (0, 6.35, -1.32)], 0.07, 0.06)
    tulip(x, (0, 6.32, -1.32), 0.62, 0.6, k=B3, tip=B4, lean=0.05)
    if R.at(1): x.bc(GL, (0, 6.6, -1.0), (0.05, 0.05, 0.03))


def wings(x, R):                                  # VINES: black walking-cane tendril + bud tendril
    s = vine_root(x, R, B)
    cane = [s, (1.4, 6.3, -1.3), (2.2, 6.9, -1.5), (2.9, 7.35, -1.6), (3.3, 7.3, -1.7), (3.42, 6.95, -1.72), (3.22, 6.75, -1.7)]
    x.tube(B4, cane, 0.1, 0.09)
    for p in ((1.4, 6.3, -1.3), (2.9, 7.35, -1.6)): x.bc(B3, p, 0.12)
    x.bc(B3, (3.22, 6.75, -1.7), 0.11)
    for (p, yaw) in (((1.8, 6.62, -1.4), 50), ((2.5, 7.15, -1.55), -50)):
        vleaf(x, B, D(yaw), p, 0.6, 0.3, rise=0.35, droop=0.15, th=0.07, n=4, r0=0.03, shape=strap)
    x.tube(B, [s, (1.3, 5.35, -1.4), (2.0, 4.85, -1.6), (2.55, 4.85, -1.78)], 0.07, 0.05)
    tulip(x, (2.6, 4.85, -1.78), 0.5, 0.5, k=B2, tip=B3, lean=0.08)


def core(x, R):                                   # SEED: tulip bulb with top hat and bow tie
    x.ball(B, (0, -0.35, 0), (0.92, 0.85, 0.92), n=10)
    x.taper(B, (0, 0.2, 0), (0, 0.75, 0), 0.9, 0.3)
    for a in (0.3, 1.5, 2.7, 3.9, 5.1):
        ca, sa = math.cos(a), math.sin(a)
        x.st(DK, (0.86 * ca, -0.6, 0.86 * sa), (0.62 * ca, 0.15, 0.62 * sa), 0.05)
    for a in (0.5, 2.6, 4.4): x.st(DK, (0.3 * math.cos(a), -1.1, 0.3 * math.sin(a)), (0.45 * math.cos(a), -1.35, 0.45 * math.sin(a)), 0.07)
    vleaf(x, B4, D(-60), (0.1, 0.7, 0.0), 0.55, 0.22, rise=0.4, droop=0.05, th=0.06, n=3, r0=0.0, pitch=D(40), shape=strap)
    hat(x, (0.04, 0.7, 0), 0.9, M=Rz(D(10)), crown=B2, band=B3)
    bowtie(x, (0, -0.2, 0.9), 0.6, B3, B2)
