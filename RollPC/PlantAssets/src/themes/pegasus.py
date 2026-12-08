# PEGASUS - Overflow components (rank 9, T1), seed Encrypted (rank 8, T1).
# Idea: winged white lily. Plant first: a big white star lily (Lilium) with sky-blue stripes and gold anthers; the pegasus
# is in the feathered wings growing from the bloom and the vines, the flowing mane ribbon and cloud pot.
# (Differs from seraph: lily star + spread wings, sky-blue/lavender palette, clouds; seraph = gold trumpet + halo.)
# Pot = puffy cloud pot with a gold horseshoe, stem = lily stalk with whorled leaves + mane ribbon, bloom = big star lily
# with two feather wings, leaves = feather-shaped lily leaves, fruits = nodding winged lily buds, frond = lily-leaf fan
# rising from clouds, vines = a big spread feather wing with a lily bud. Seed = lily bulb with wings + horseshoe (Ring1).
import math
from mathutils import Vector
from pbase import *

WHITE, SKY, LAV, MANE, LEAF, LEAF2, GOLD = (0.97, 0.97, 1.0), (0.55, 0.78, 1.0), (0.74, 0.64, 0.98), (0.42, 0.50, 0.90), (0.34, 0.66, 0.50), (0.56, 0.82, 0.62), (1.0, 0.82, 0.38)
SOILC = (0.20, 0.13, 0.10)
THEME = {
    'name': 'pegasus',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': WHITE, 'Body4': MANE, 'Dark': SOILC, 'Ring1': GOLD},
    'slot_colors': {
        'legs': {'Body': WHITE, 'Body2': SKY, 'Body3': GOLD, 'Body4': LAV},
        'torso': {'Body': LEAF, 'Body2': LEAF2, 'Body3': MANE, 'Body4': LAV},
        'head': {'Body': WHITE, 'Body2': SKY, 'Body3': LAV, 'Body4': GOLD},
        'shoulders': {'Body': WHITE, 'Body2': LAV, 'Body3': LEAF, 'Body4': SKY},
        'reactor': {'Body': LEAF, 'Body2': LEAF2, 'Body3': WHITE, 'Body4': SKY},
        'wings': {'Body': WHITE, 'Body2': SKY, 'Body3': LEAF, 'Body4': LAV},
        'core': {'Body': WHITE, 'Body2': LAV, 'Body3': SKY, 'Body4': LEAF},
    },
}


def wing(x, R, root, span, k=B, k2=B2, rows=((7, 1.0, 0.36), (6, 0.62, 0.32)), a0=8, a1=88, z=0.0, side=1, up=(0, 0, 1)):
    """spread feather wing in the XY plane at depth z: rows of feathers fanned from angle a0..a1 (deg, 90 = up),
    length scaled by span; side = +1 grows to +X"""
    r0 = Vector(root)
    for j, (n, Ls, W) in enumerate(rows):
        for i in range(n):
            t = i / max(1, n - 1); a = D(a0 + (a1 - a0) * t)
            L = span * Ls * (0.65 + 0.35 * math.sin(math.pi * (0.2 + 0.7 * t)))
            d = Vector((side * math.cos(a), math.sin(a), 0))
            p0 = r0 + d * 0.12 + Vector((0, 0, z + 0.09 * j + 0.022 * (i % 3))); p1 = p0 + d * L
            feather(x, k if (i + j) % 2 == 0 else k2, tuple(p0), tuple(p1), W, n=4, quill=k2 if j == 0 else k, up=up)


def lily(x, R, c, M, s, pet=B, stripe=B2, tip=B3, anther=B4, n=6):
    """star lily facing local +Y; s = petal length"""
    petal_ring(x, c, M, n, 0.15, s, s * 0.5, kinds=(pet,), th=0.12, cup=s * 0.58, seg=4, mid=0.4, tip=0.1,
               tipk=tip, rib=stripe, rot=math.pi / 2)
    f = x.sub(M, c)
    f.cyl(stripe, (0, 0.05, 0), 0.2 * s, 0.16, n=6)
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6; e = (0.5 * s * math.cos(a), 0.75 * s, 0.5 * s * math.sin(a))
        f.st(stripe if not R.at(1) else GL, (0, 0.05, 0), e, 0.04, 0.04)
        f.bc(anther, e, (0.09, 0.05, 0.09))
    f.st(tip, (0, 0.05, 0), (0, 0.85 * s, 0), 0.07, 0.07)
    return f


def legs(x, R):                                   # POT: puffy cloud pot + gold horseshoe
    prof = [(0.0, 0.85, B2), (0.25, 1.05, B), (1.2, 1.28, B), (2.0, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.22, rim_out=0.1, band=0.3, clumps=B4)
    for i, f in enumerate(x.around(5, -80, 80)):                                    # cloud puffs
        y = 1.25 + 0.55 * (i % 2)
        f.vball(B, (1.22, y, 0), (0.26, 0.24, 0.34), n=4)
        f.vball(B, (1.22, y + 0.14, 0.2), (0.2, 0.2, 0.2), n=4)
    for i in range(5):                                                            # horseshoe on the front (half, x >= 0)
        a0 = D(-40 + 26 * i); a1 = D(-40 + 26 * (i + 1)); r = 0.36
        x.st(B3, (r * math.cos(a0), 0.95 + r * math.sin(a0), 1.25), (r * math.cos(a1), 0.95 + r * math.sin(a1), 1.25), 0.13, 0.1)
    for a in (-25, 20, 65): x.bc(B4, (0.36 * math.cos(D(a)), 0.95 + 0.36 * math.sin(D(a)), 1.31), 0.035)
    for (px, pz) in ((0.5, 0.45), (0.85, -0.3)): x.bc(B, (px, SOIL_Y + 0.06, pz), (0.14, 0.07, 0.12))


def torso(x, R):                                  # STEM: lily stalk with whorled leaves + mane ribbon
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    for y, off in ((3.3, 0.0), (4.6, 0.6)):
        for i in range(4):
            a = off + math.pi / 2 * i
            vleaf(x, B2 if i % 2 else B, a, (0, y, 0), 0.75, 0.24, rise=0.55, droop=0.35, n=4, r0=0.2)
    c = crv([(0.35, 5.7, -0.2), (0.45, 5.0, 0.3), (-0.2, 4.3, 0.45), (-0.45, 3.6, -0.1), (0.1, 3.0, -0.45)], 14)
    for i in range(14):                                                           # flowing mane ribbon
        a, b = c[i], c[i + 1]; tw = math.sin(i * 0.6) * 0.6
        x.st(B3 if i % 3 else B4, tuple(a), tuple(b + (b - a) * 0.15), 0.3, 0.06, up=(math.cos(tw), 0.2, math.sin(tw)))


def head(x, R):                                   # BLOOM: big star lily with two feather wings
    neck(x, R, B3)
    for sg in (-1, 1):                                                            # wings behind the lily
        for j, (ang, L, W) in enumerate(((22, 1.58, 0.44), (40, 1.45, 0.4), (58, 1.2, 0.36), (6, 1.28, 0.36))):
            a = D(ang); p0 = (sg * 0.35, 6.85, -0.55 - 0.1 * j)
            feather(x, B if j % 2 == 0 else B2, p0, (sg * (0.35 + L * math.cos(a)), 6.85 + L * math.sin(a) * 0.75, -0.7 - 0.1 * j),
                    W, n=4, quill=B3)
    lily(x, R, (0, 6.38, 0.12), Rx(D(36)), 1.45)
    if R.at(1): x.bc(GL, (0, 6.75, 0.35), 0.1)


def arms(x, R):                                   # LEAVES: feather-shaped lily leaves
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    feather(x, B, to, (2.95, 4.75, 0.5), 0.95, n=7, quill=B2, vk=B2)
    feather(x, B2, (0.75, 5.55, 0.05), (2.15, 6.45, -0.1), 0.6, n=5, quill=B)
    feather(x, B, (0.8, 5.5, 0.1), (1.9, 4.0, 0.7), 0.55, n=5, quill=B2)
    for p in ((2.95, 4.75, 0.5), (2.15, 6.45, -0.1)): x.bc(GL if R.at(1) else B2, p, 0.06)


def shoulders(x, R):                              # FRUITS: nodding lily buds with little wings
    to = twig(x, R, B3, to=(1.45, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.8, 0.1), (2.3, 6.62, 0.12)], 0.07, 0.05)
    for (top, L, r) in (((1.45, 6.6, 0.05), 1.55, 0.36), ((2.3, 6.62, 0.12), 1.2, 0.3)):
        b = (top[0] + 0.05, top[1] - 0.25, top[2] + 0.05)
        x.st(B3, top, b, 0.07, 0.07)
        x.cyl(B3, (b[0], b[1] - 0.06, b[2]), r * 0.55, 0.14, n=6)
        for i in range(3):                                                        # bud = 3 twisted petals
            a = 2 * math.pi * i / 3
            x.hull(B if i else B2, [(b[0] + r * 0.5 * math.cos(a + s_), b[1] - 0.1, b[2] + r * 0.5 * math.sin(a + s_)) for s_ in (-0.9, 0.9)] +
                   [(b[0] + r * math.cos(a), b[1] - L * 0.45, b[2] + r * math.sin(a)), (b[0] + r * 0.9 * math.cos(a + 0.6), b[1] - L * 0.5, b[2] + r * 0.9 * math.sin(a + 0.6))] +
                   [(b[0], b[1] - L, b[2])])
        x.bc(B4, (b[0], b[1] - L - 0.02, b[2]), 0.06)
        for sg in (-1, 1):
            feather(x, B, (b[0] + sg * 0.12, b[1] - 0.15, b[2] - 0.1), (b[0] + sg * 0.5, b[1] + 0.25, b[2] - 0.2), 0.24, n=3, quill=B4)
        if R.at(1): x.st(GL, (b[0], b[1] - L * 0.3, b[2] + r * 0.55), (b[0], b[1] - L * 0.7, b[2] + r * 0.4), 0.05, 0.05)


def reactor(x, R):                                # FROND: lily-leaf fan rising from clouds
    b = frond_mount(x, R, B4)
    fan(x, B, (0, 4.4, -1.05), 7, 2.4, 0.5, 70, 110, rib=B2, th=0.1, seg=7, kinds=(B, B2), dz=-0.05)
    for (cx, cy, cz, r) in ((-0.55, 4.25, -1.25, 0.34), (0.5, 4.3, -1.3, 0.38), (0.0, 4.0, -1.45, 0.42), (0.0, 6.2, -1.5, 0.3)):
        x.vball(B3, (cx, cy, cz), (r * 1.2, r * 0.8, r), n=4)
    x.vball(B3, (0.45, 6.15, -1.4), (0.3, 0.22, 0.26), n=4)
    if R.at(1): x.star(GL, (0, 6.62, -1.3), 0.3, th=0.08)
    else: x.star(B4, (0, 6.62, -1.3), 0.3, th=0.08)


def wings(x, R):                                  # VINES: big spread feather wing + lily bud tendril
    s = vine_root(x, R, B3)
    wing(x, R, (0.75, 5.6, -1.15), 2.4, rows=((7, 1.0, 0.4), (6, 0.66, 0.36), (5, 0.38, 0.3)), a0=-8, a1=64, z=-0.05)
    x.tube(B3, [s, (1.2, 5.0, -1.3), (1.8, 4.5, -1.5), (2.3, 4.25, -1.55)], 0.07, 0.05)
    lily(x, R, (2.3, 4.2, -1.55), Rz(D(-150)), 0.45, pet=B, stripe=B2, tip=B4, anther=B2)
    if R.at(1):
        for p in ((1.1, 6.2, -1.0), (1.5, 5.75, -1.0)): x.bc(GL, p, 0.06)


def core(x, R):                                   # SEED: lily bulb with wings + gold horseshoe (Ring1)
    seed_base(x, R, B4)
    for i, (r, h, y) in enumerate(((0.78, 1.3, -0.15), (0.6, 1.5, -0.05), (0.38, 1.6, 0.05))):
        for j in range(6):
            a = 2 * math.pi * (j + 0.5 * i) / 6
            x.hull(B if (i + j) % 2 == 0 else B2, [(r * 0.8 * math.cos(a + s_), y - h * 0.4, r * 0.8 * math.sin(a + s_)) for s_ in (-0.5, 0.5)] +
                   [(r * math.cos(a + s_), y, r * math.sin(a + s_)) for s_ in (-0.5, 0.5)] + [(0.1 * math.cos(a), y + h * 0.5, 0.1 * math.sin(a))])
    x.cyl(B3, (0, -0.72, 0), 0.5, 0.14, n=8)
    for sg in (-1, 1):
        for j, (ang, L) in enumerate(((40, 0.9), (18, 0.75), (-4, 0.55))):
            a = D(ang); p0 = (sg * 0.5, 0.05 - 0.08 * j, -0.3)
            feather(x, B3 if j else B, p0, (sg * (0.5 + L * math.cos(a)), p0[1] + L * math.sin(a), -0.38), 0.3, n=3, quill=B2)
    if R.at(1): x.b(GL, -0.08, 0.08, -0.3, 0.5, 0.42, 0.5)
    for i in range(10):                                                           # horseshoe (Ring1, XY plane)
        a0 = D(-60 + 30 * i); a1 = D(-60 + 30 * (i + 1)); r = 1.25
        x.st('Ring1', (r * math.cos(a0 - D(90)) , r * math.sin(a0 - D(90)), 0.2), (r * math.cos(a1 - D(90)), r * math.sin(a1 - D(90)), 0.2), 0.2, 0.14, up=(0, 0, 1))
    for i in range(5):
        a = D(-60 + 60 * i - 90); x.bc('Ring1', (1.25 * math.cos(a), 1.25 * math.sin(a), 0.3), 0.05)
