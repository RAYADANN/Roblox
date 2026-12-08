# FROSTY - Zero-Day components (rank 11 -> T2 via THEME['tierup']), seed Zero-Day (T2).
# Idea: snowy pine bonsai. Plant first: a gnarled bonsai trunk carrying layered cloud-pads of pine needles, each with a
# thick snow cap and icicles, real stacked-scale pine cones as fruits. (Differs from glacier = blue ice-crystal fern:
# here green pine + white snow, bonsai silhouette.)
# Pot = blue glazed bonsai pot with snow rim, icicles and a snowflake, snow soil; stem = gnarled S-trunk with snow
# on the bends and a side pad; bloom = asymmetric bonsai crown of snowy pine pads + snowflake top; leaves = pine
# bough with snowy pads; fruits = hanging pine cones (stacked scale rings) with snow caps; frond = two snowy pine
# trees + bough fan; vines = pine garland with icicles and hanging snowflakes. Seed = pine-cone seed with a snow cap
# (neige) and a spinning ring of snowflakes (Ring1).
import math
from mathutils import Vector
from pbase import *

PINE, PINE2, SNOW, ICE, WOOD, WOOD2, GLAZE, BERRY = (0.10, 0.38, 0.24), (0.18, 0.52, 0.32), (0.96, 0.98, 1.0), (0.58, 0.84, 1.0), (0.44, 0.27, 0.15), (0.60, 0.40, 0.22), (0.18, 0.34, 0.72), (0.86, 0.12, 0.16)
THEME = {
    'name': 'frosty', 'tierup': (10, 2),
    'colors': {'Body': PINE, 'Body2': PINE2, 'Body3': WOOD, 'Body4': SNOW, 'Dark': (0.10, 0.10, 0.16), 'Ring1': ICE},
    'slot_colors': {
        'legs': {'Body': GLAZE, 'Body2': SNOW, 'Body3': ICE, 'Body4': (0.10, 0.20, 0.50)},
        'torso': {'Body': WOOD, 'Body2': WOOD2, 'Body3': PINE, 'Body4': SNOW},
        'shoulders': {'Body': WOOD2, 'Body2': WOOD, 'Body3': PINE, 'Body4': SNOW},
        'wings': {'Body': PINE, 'Body2': PINE2, 'Body3': ICE, 'Body4': SNOW},
        'core': {'Body': WOOD2, 'Body2': WOOD, 'Body3': PINE, 'Body4': SNOW},
    },
}


def flake(x, k, c, r, th=0.06, M=None):
    """6-arm snowflake in the XY plane of frame (M, c)"""
    f = x.sub(M, c); f.cyl(k, (0, 0, 0), r * 0.22, th, n=6) if False else f.bc(k, (0, 0, 0), (r * 0.18, r * 0.18, th / 2))
    for i in range(6):
        a = math.pi / 2 + 2 * math.pi * i / 6; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        f.st(k, (0, 0, 0), tuple(d * r), r * 0.14, th, up=(0, 0, 1))
        m = d * r * 0.6
        for sg in (-1, 1): f.st(k, tuple(m), tuple(m + (d + sd * sg * 1.2).normalized() * r * 0.3), r * 0.1, th * 0.9, up=(0, 0, 1))


def pad(x, R, c, r, h=None, k=B, k2=B2, snow=B4, needles=10, ice=None):
    """bonsai pine pad: flattened needle cloud + snow cap + needle tufts on the rim (+ icicles if ice kind given)"""
    h = h or r * 0.42
    puff(x, k, c, r, h, n=10, kinds=(k, k2, k, k2, k, k2))
    lathe(x, snow, (c[0], c[1] + h * 0.35, c[2]), [(0.0, r * 0.93), (h * 0.35, r * 0.82), (h * 0.62, r * 0.5), (h * 0.74, 0.0)], n=10, rot=0.3)
    for i in range(needles):
        a = 2 * math.pi * (i + 0.5) / needles; d = Vector((math.cos(a), 0, math.sin(a)))
        p0 = Vector(c) + d * r * 0.8 - Vector((0, h * 0.2, 0))
        x.shard(k2 if i % 2 else k, tuple(p0), tuple(p0 + d * r * 0.38 - Vector((0, h * 0.25, 0))), r * 0.09, n=4, tip=0.6, rot=a)
    if ice:
        for i in range(0, needles, 2):
            a = 2 * math.pi * (i + 1) / needles; d = Vector((math.cos(a), 0, math.sin(a)))
            p0 = Vector(c) + d * r * 0.7 - Vector((0, h * 0.5, 0))
            x.shard(ice, tuple(p0), tuple(p0 - Vector((0, 0.18 + 0.1 * (i % 3), 0))), 0.04, n=4, tip=0.8)


def cone(x, c, s, k=B, k2=B2, snow=B4, rings=6):
    """hanging pine cone: tip at the bottom (c), stacked downward-pointing scale rings, snow cap on top"""
    for i in range(rings):
        t = (i + 0.5) / rings; R_ = s * (0.18 + 0.32 * math.sin(math.pi * (0.15 + 0.7 * t)))
        y = c[1] + s * 1.1 * i / rings
        lathe(x, k if i % 2 else k2, (c[0], y, c[2]), [(0.0, R_), (s * 1.1 / rings * 1.25, R_ * 0.6)], n=8, rot=0.39 * (i % 2))
    x.cyl(k, (c[0], c[1] - 0.02, c[2]), s * 0.08, s * 0.1, n=6)
    lathe(x, snow, (c[0], c[1] + s * 1.1, c[2]), [(0.0, s * 0.3), (s * 0.08, s * 0.26), (s * 0.14, 0.0)], n=8)


def legs(x, R):                                   # POT: blue bonsai pot, snow rim, icicles, snowflake, snow soil
    prof = [(0.0, 1.05, B4), (0.25, 1.05, B4), (0.3, 1.0, B), (1.4, 1.2, B), (2.3, 1.36, B), (2.56, 1.38, B)]
    pot(x, R, prof, rim=B2, soil=B2, n=8, rim_h=0.28, rim_out=0.08, band=1.0, clumps=B3)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):                     # icicles under the snow rim
        for j, (zz, L) in enumerate(((-0.3, 0.35), (0.0, 0.55), (0.3, 0.3))):
            f.shard(B3, (1.4, RIM_Y - 0.26, zz + 0.05 * (i % 2)), (1.4, RIM_Y - 0.26 - L, zz + 0.05 * (i % 2)), 0.06, n=4, tip=0.8)
    for f in x.around(4, -90 + 22.5, 90 - 22.5): f.hull(B2, [(1.36, RIM_Y - 0.1, -0.5), (1.36, RIM_Y - 0.1, 0.5), (1.43, RIM_Y - 0.36, -0.2), (1.43, RIM_Y - 0.4, 0.15), (1.3, RIM_Y - 0.1, 0)])
    flake(x, B2, (0.55, 1.35, 1.12), 0.3, th=0.06, M=Ry(D(23)))
    flake(x, B3, (1.12, 1.05, 0.45), 0.2, th=0.05, M=Ry(D(68)))
    for (px, pz, s) in ((0.6, 0.4, 0.14), (0.9, -0.3, 0.1), (0.35, -0.7, 0.12)): puff(x, B2, (px, SOIL_Y + 0.04, pz), s, s * 0.6, n=6)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.42, 1.9, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: gnarled S-trunk, snow on bends, side pad
    pts = [(0, 2.5, 0), (0.35, 3.3, 0.05), (0.3, 4.1, 0.0), (-0.3, 4.9, -0.05), (0, 5.95, 0)]
    stem(x, R, pts, 0.46, 0.3, kinds=(B, B2, B), n=8, collar=B)
    for (p, r) in (((0.42, 3.62, 0.0), 0.32), ((-0.22, 4.95, 0.0), 0.3)):
        lathe(x, B4, p, [(0.0, r), (0.08, r * 0.8), (0.14, 0.0)], n=8)
    x.tube(B, [(0.3, 4.2, 0.0), (0.6, 4.4, 0.25), (0.75, 4.5, 0.4)], 0.09, 0.06)
    pad(x, R, (0.62, 4.55, 0.42), 0.32, needles=6)
    for (y, a) in ((3.0, 2.0), (4.4, 0.6), (5.4, 3.8)):                               # bark ridges
        x.st(B2, (0.42 * math.cos(a), y - 0.25, 0.42 * math.sin(a)), (0.42 * math.cos(a + 0.3), y + 0.25, 0.42 * math.sin(a + 0.3)), 0.09, 0.09)
    if R.at(2):
        for (a, y) in ((0.9, 3.6), (3.1, 4.4), (5.2, 5.2)): x.bc(GL, (0.42 * math.cos(a), y, 0.42 * math.sin(a)), 0.07)


def head(x, R):                                   # BLOOM: asymmetric bonsai crown of snowy pads + snowflake top
    neck(x, R, B3)
    for (a, b, r) in (((0, 6.2, 0), (-0.75, 6.9, 0.1), 0.15), ((0, 6.3, 0), (0.88, 7.1, -0.1), 0.15), ((0, 6.2, 0), (0.1, 7.6, 0.0), 0.14),
                      ((0, 6.3, 0), (0.35, 6.75, 0.65), 0.1)):
        x.tube(B3, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 0.05, (a[2] + b[2]) / 2), b], r, r * 0.7)
    ice = B3 if R.at(2) else None
    pad(x, R, (-1.0, 7.1, 0.12), 0.88, ice=ice)
    pad(x, R, (0.98, 7.32, -0.12), 0.84, ice=ice)
    pad(x, R, (0.1, 7.78, -0.05), 0.72, ice=ice)
    pad(x, R, (0.45, 6.9, 0.75), 0.5, needles=8, ice=ice)
    flake(x, GL if R.at(1) else B4, (0.1, 8.0, 0.25), 0.17, th=0.06)
    if R.at(1):
        for p in ((-1.4, 7.25, 0.6), (1.5, 7.45, 0.5), (0.5, 8.0, 0.4)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (0, 7.5, 0.1), 1.6, 9, (GL, B4), seed=51, size=0.045, yr=0.5)


def arms(x, R):                                   # LEAVES: pine bough with snowy pads
    to = petiole(x, R, B3, to=(1.0, 5.55, 0.05))
    x.tube(B3, [to, (1.7, 5.4, 0.12), (2.4, 5.0, 0.1)], 0.09, 0.05)
    x.tube(B3, [(1.5, 5.45, 0.1), (1.9, 6.0, 0.0)], 0.06, 0.05)
    ice = B4 if R.at(2) else None
    pad(x, R, (2.35, 5.1, 0.1), 0.62, needles=9, ice=ice)
    pad(x, R, (1.25, 5.62, 0.1), 0.48, needles=8, ice=ice)
    pad(x, R, (1.95, 6.05, 0.0), 0.45, needles=8, ice=ice)
    cone(x, (1.75, 4.7, 0.3), 0.55, k=B3, k2=B3, snow=B4)
    x.st(B3, (1.75, 5.32, 0.25), (1.75, 5.25, 0.3), 0.05, 0.05)
    if R.at(1):
        for p in ((2.0, 5.3, 0.6), (1.1, 5.7, 0.55)): x.bc(GL, p, 0.055)
    if R.at(2): motes(x, (1.9, 6.0, 0.1), 0.5, 5, (GL, B4), seed=6, size=0.045, yr=0.25)


def shoulders(x, R):                              # FRUITS: hanging pine cones with snow caps
    to = twig(x, R, B2, to=(1.35, 6.62, 0.05))
    x.tube(B2, [to, (1.9, 6.82, 0.08), (2.45, 6.68, 0.1)], 0.07, 0.05)
    for (top, s) in (((1.35, 6.62, 0.05), 0.95), ((2.45, 6.68, 0.1), 0.72)):
        b = (top[0], top[1] - 0.12, top[2]); x.st(B2, top, b, 0.06, 0.06)
        cone(x, (b[0], b[1] - s * 1.24, b[2]), s, k=B, k2=B2, snow=B4)
    pad(x, R, (1.9, 6.82, 0.08), 0.3, needles=6)
    if R.at(1): x.bc(GL, (1.35, 5.7, 0.4), (0.07, 0.07, 0.03))
    if R.at(2): motes(x, (1.9, 5.7, 0.1), 0.65, 4, (GL, B4), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: two snowy pine trees + bough fan
    frond_mount(x, R, B3)
    for (xx, z, h, r) in ((-0.58, -1.35, 3.0, 0.48), (0.6, -1.5, 2.4, 0.44)):
        x.cyl(B3, (xx, 3.75, z), 0.1, 0.6, n=6)
        for i in range(4):                                                          # stacked cone tiers + snow lips
            y = 4.0 + h * 0.8 * i / 4; rr = r * (1 - 0.2 * i)
            lathe(x, B if i % 2 else B2, (xx, y, z), [(0.0, rr), (h * 0.3, rr * 0.25)], n=8, rot=0.2 * i)
            lathe(x, B4, (xx, y + h * 0.08, z), [(0.0, rr * 0.78), (h * 0.06, rr * 0.62)], n=8, rot=0.2 * i + 0.2)
        flake(x, GL if R.at(1) else B4, (xx, 4.0 + h * 0.8 + 0.25, z + 0.05), 0.16, th=0.05)
    fan(x, B, (0, 4.85, -1.0), 5, 1.15, 0.36, 60, 120, kinds=(B, B2), tipk=B4, dz=-0.05)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.7, 6, (GL, B4), seed=9, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: pine garland with icicles + hanging snowflakes
    s = vine_root(x, R, B3)
    for path, r0 in (([s, (1.4, 6.35, -1.25), (2.3, 6.8, -1.5), (3.2, 6.55, -1.6)], 0.1), ([s, (1.3, 5.3, -1.3), (2.1, 4.85, -1.5), (3.0, 4.95, -1.6)], 0.09)):
        x.tube(B2, path, r0, 0.06)
        c = crv(path, 9)
        for i in range(1, 10):                                                      # needle tufts
            p = c[i]
            for j in range(3):
                a = 2.1 * j + i; d = Vector((0.3 * math.cos(a), 0.8 + 0.3 * math.sin(a), 0.3 * math.sin(a))).normalized()
                x.shard(B if (i + j) % 2 else B2, tuple(p), tuple(p + d * 0.3), 0.05, n=4, tip=0.6)
            if i % 2: x.shard(B3, tuple(p - Vector((0, 0.06, 0))), tuple(p - Vector((0, 0.3 + 0.1 * (i % 3), 0))), 0.04, n=4, tip=0.8)
        for i in (3, 7): lathe(x, B4, tuple(c[i] + Vector((0, 0.08, 0))), [(0.0, 0.16), (0.07, 0.12), (0.12, 0.0)], n=8)
    for (top, L, r) in (((2.3, 6.75, -1.5), 0.45, 0.22), ((1.7, 5.05, -1.42), 0.35, 0.18), ((3.2, 6.5, -1.6), 0.3, 0.17)):
        b = hang(x, B4, top, L, w=0.03); flake(x, B4 if not R.at(1) else GL, (b[0], b[1] - r, b[2]), r, th=0.05)
    if R.at(2): motes(x, (2.4, 5.8, -1.4), 0.75, 6, (GL, B4), seed=23, size=0.045, yr=0.9)


def core(x, R):                                   # SEED: pine-cone seed + snow cap (neige) + ring of snowflakes
    seed_base(x, R, DK)
    cone(x, (0, -0.85, 0), 1.45, k=B, k2=B2, snow=B4, rings=7)
    lathe(x, B4, (0, 0.72, 0), [(0.0, 0.5), (0.18, 0.46), (0.36, 0.3), (0.46, 0.0)], n=10)
    for (p, r) in (((0.32, 0.75, 0.3), 0.12), ((-0.3, 0.8, 0.2), 0.1)): puff(x, B4, p, r, n=6)
    if R.at(1): x.bc(GL, (0, 0.95, 0.38), 0.07)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.05, 0.05, up=(0, 0, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.26; flake(x, 'Ring1', (1.2 * math.cos(a), 1.2 * math.sin(a), 0), 0.2, th=0.05)
