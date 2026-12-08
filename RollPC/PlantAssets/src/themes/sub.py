# SUB - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: GIANT KELP WITH A PERISCOPE STEM (plant first: a kelp stipe that rises and bends forward like a periscope; its
# head is a big yellow gas bladder with a glowing lens eye). Pot = sandstone sea-rock pot with barnacles, a coral starfish
# and a shell; stem = amber kelp stipe with yellow bladder nodes and navy bands; bloom = periscope bladder head (navy
# lens rim, glowing aqua lens), crowned by a fan of wavy amber kelp blades with yellow float beads, bubbles orbiting
# (T3); leaves = long wavy kelp blade with a float; fruits = hanging yellow gas-bladder floats; frond = fan of kelp
# blades; vines = streaming kelp ribbons with bladder beads. Seed = yellow bladder seed with a periscope lens +
# spinning bubble ring.
# Differs from surf (teal wave kelp + surfboards) and diver (coral/portholes): amber-yellow-navy, periscope bladder.
import math
from mathutils import Vector, Matrix
from pbase import *

KELP, YELLOW, NAVY, AQUA, SAND, CORAL = (0.74, 0.50, 0.12), (1.0, 0.84, 0.16), (0.08, 0.22, 0.52), (0.40, 0.92, 0.98), \
    (0.86, 0.74, 0.52), (1.0, 0.45, 0.38)
THEME = {
    'name': 'sub',
    'colors': {'Body': KELP, 'Body2': YELLOW, 'Body3': NAVY, 'Body4': AQUA, 'Dark': (0.04, 0.07, 0.13),
               'Ring1': AQUA, 'Ring2': NAVY},
    'slot_colors': {
        'legs': {'Body': SAND, 'Body2': CORAL, 'Body3': NAVY, 'Body4': AQUA},
        'arms': {'Body': (0.46, 0.30, 0.10), 'Body2': YELLOW, 'Body3': NAVY, 'Body4': AQUA},
        'reactor': {'Body': (0.46, 0.30, 0.10), 'Body2': YELLOW, 'Body3': NAVY, 'Body4': AQUA},
        'wings': {'Body': (0.46, 0.30, 0.10), 'Body2': YELLOW, 'Body3': NAVY, 'Body4': AQUA},
        'core': {'Body': YELLOW, 'Body2': KELP, 'Body3': NAVY, 'Body4': AQUA},
    },
}
FACE = Rx(D(90))


def ribbon(x, k, pts, w0, w1, th=0.06, up=(0, 0, 1), n=10, wave=0.07, kinds=None):
    """wavy kelp blade along a curve: width w0 -> w1 (pointed tip), rippling along 'up'"""
    c = crv(pts, n); u = Vector(up).normalized(); q = []
    for i, p in enumerate(c): q.append(p + u * wave * math.sin(i * 1.5))
    for i in range(n):
        a, b = q[i], q[i + 1]; d = (b - a).normalized(); s = d.cross(u).normalized(); nn = s.cross(d).normalized()
        ta, tb = i / n, (i + 1) / n
        wa = (w0 + (w1 - w0) * ta) * (1 if i else 0.6); wb = (w0 + (w1 - w0) * tb) * (0.25 if i == n - 1 else 1)
        kk = kinds[i % len(kinds)] if kinds else k
        x.hull(kk, [tuple(p + s * sg * w / 2 + nn * j * th / 2) for (p, w) in ((a, wa), (b, wb)) for sg in (-1, 1) for j in (-1, 1)])
    return q


def lens(x, R, c, r, M=FACE):
    """periscope lens facing local +Y of M: navy rim torus + aqua (glow) lens + dark pupil"""
    torus(x, B3, c, r, r * 0.22, M=M, n=12, m=5)
    d = M @ Vector((0, 1, 0))
    puff(x, GL if R.at(1) else B4, tuple(Vector(c) - d * 0.02), r * 0.92, ry=r * 0.12, n=10, M=M)
    puff(x, DK, tuple(Vector(c) + d * r * 0.12), r * 0.38, ry=r * 0.08, n=8, M=M)
    puff(x, B4, tuple(Vector(c) + d * r * 0.18 + Vector((r * 0.3, r * 0.3, 0))), r * 0.12, ry=r * 0.04, n=6, M=M)


def legs(x, R):                                   # POT: sandstone sea rock + barnacles + starfish + shell
    prof = [(0.0, 1.05, B), (0.35, 1.22, B), (1.4, 1.2, B), (2.0, 1.28, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.6, clumps=B2)
    for i, f in enumerate(x.around(6, -84, 84)):                             # barnacles
        y = 1.0 + 0.45 * (i % 3)
        lathe(f, B4 if i % 2 else B3, (1.2, y, 0.12 * (i % 2)), [(0.0, 0.13), (0.14, 0.09), (0.18, 0.0)], n=6, M=Rz(D(-90)))
    f = x.around(1, 30, 30)[0]
    f.star(B2, (1.33, 1.55, 0.0), 0.36, th=0.1, n=5, M=Ry(D(90)))          # coral starfish
    f = x.around(1, -40, -40)[0]
    lathe(f, B2, (1.22, 2.05, 0.0), [(0.0, 0.2), (0.12, 0.16), (0.2, 0.0)], n=8, lobes=5, dent=0.05, M=Rz(D(-90)))
    if R.at(2):
        for f in x.around(3, -60, 60): puff(f, GL, (1.3, 0.75, 0), 0.06, n=6)


def torso(x, R):                                  # STEM: amber kelp stipe + yellow bladder nodes + navy bands
    pts = [(0, 2.5, 0), (0.0, 3.6, 0.0), (0.0, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.32, kinds=(B, B), n=8, collar=B3)
    for y in (3.15, 4.1, 5.05): puff(x, B2, (0, y, 0), 0.45, ry=0.2, n=10)
    for y in (3.6, 4.55, 5.5): x.ring(B3, (0, y, 0), 0.28, 0.4, 0.08, n=8)
    for (sd, y) in ((1, 3.4), (-1, 4.35)):                                   # small blade stubs
        ribbon(x, B, [(0.3 * sd, y, 0.0), (0.6 * sd, y + 0.35, 0.15), (0.75 * sd, y + 0.8, 0.25)], 0.22, 0.12, th=0.05, n=4, wave=0.04)


def head(x, R):                                   # BLOOM: periscope bladder head + kelp blade crown
    neck(x, R, B)
    x.trunk(B, [(0, 6.1, 0), (0, 6.8, -0.05), (0, 7.2, -0.12)], 0.24, 0.24, n=8, step=0.25)
    for y in (6.45, 6.95): x.ring(B3, (0, y, -0.06), 0.18, 0.32, 0.08, n=8)
    for (a, L, k) in ((20, 1.6, B), (52, 1.2, B), (90, 0.88, B), (128, 1.2, B), (160, 1.6, B)):   # kelp crown
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 7.2, -0.45))
        pts = [tuple(p0), tuple(p0 + d * L * 0.45 + Vector((0, 0.1, -0.12))), tuple(p0 + d * L + Vector((0, 0.0, -0.25)))]
        ribbon(x, k, pts, 0.5, 0.36, th=0.06, up=(0, 0, 1), n=7, wave=0.06)
        puff(x, B2, tuple(p0 + d * 0.32 + Vector((0, 0, 0.05))), 0.14, n=8)
        if R.at(2): x.st(GL, tuple(p0 + d * 0.5 + Vector((0, 0, 0.07))), tuple(p0 + d * L * 0.8 + Vector((0, 0.06, -0.12))), 0.04, 0.04, up=(0, 0, 1))
    lathe(x, B2, (0, 7.35, -0.4), [(0.0, 0.34), (0.35, 0.6), (0.8, 0.66), (1.1, 0.6), (1.2, 0.0)], n=12, M=FACE)   # bladder head
    puff(x, B2, (0, 7.3, -0.15), 0.32, n=10)                                                          # elbow
    for z in (-0.05, 0.37): torus(x, B3, (0, 7.35, z), 0.65, 0.05, M=FACE, n=12, m=4)
    lens(x, R, (0, 7.35, 0.82), 0.5)
    x.b(B3, -0.55, 0.55, 7.97, 8.07, -0.1, 0.6)                                                            # hood brim
    if R.at(3):
        orbit(x, (0, 7.45, -0.25), 1.72, 9, M=Rx(D(12)), kinds=(GL, B4, AC), size=0.08, shard=False)


def arms(x, R):                                   # LEAVES: long wavy kelp blade + float
    petiole(x, R, B, to=(0.75, 5.5, 0.1))
    puff(x, B2, (0.85, 5.5, 0.12), 0.22, n=8)
    q = ribbon(x, B, [(0.95, 5.5, 0.15), (1.7, 5.75, 0.3), (2.45, 5.35, 0.4), (2.8, 4.6, 0.45), (2.95, 3.9, 0.4)], 0.62, 0.3,
               th=0.07, up=(0, 0.25, 1), n=10, wave=0.09)
    if R.at(2): x.tube(GL, [tuple(p + Vector((0, 0, 0.06))) for p in q[1:8]], 0.035, 0.03)
    if R.at(3): motes(x, (2.0, 4.9, 0.4), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.6, shard=False)


def shoulders(x, R):                              # FRUITS: hanging gas-bladder floats
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.95, 0.36), ((2.4, 6.55, 0.05), 0.8, 0.3)):
        b = hang(x, B, p, 0.12, 0.05)
        lathe(x, B2, (b[0], b[1] - h, b[2]), [(0.0, 0.0), (0.15 * h, r * 0.8), (0.45 * h, r), (0.8 * h, r * 0.75), (h, r * 0.18)], n=10)
        torus(x, B3, (b[0], b[1] - h * 0.5, b[2]), r * 1.0, 0.04, n=12, m=4)
        puff(x, B4 if not R.at(2) else GL, (b[0] + r * 0.3, b[1] - h * 0.3, b[2] + r * 0.72), r * 0.14, n=6)
    ribbon(x, B, [(1.9, 6.72, 0.05), (2.0, 6.95, 0.15), (2.1, 6.98, 0.3)], 0.16, 0.08, th=0.05, n=3, wave=0.02)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of kelp blades with floats
    frond_mount(x, R, B)
    for i, (a, L) in enumerate(((90, 2.1), (68, 1.75), (112, 1.75), (50, 1.25), (130, 1.25))):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 4.85, -1.3 - 0.06 * (i % 3)))
        ribbon(x, B, [tuple(p0), tuple(p0 + d * L * 0.5 + Vector((0, 0, -0.1))), tuple(p0 + d * L + Vector((0, 0, -0.2)))], 0.48, 0.3, th=0.06, n=8, wave=0.06)
        puff(x, B2, tuple(p0 + d * 0.3 + Vector((0, 0, 0.06))), 0.13, n=8)
    puff(x, B3, (0, 4.85, -1.2), 0.2, n=8)
    if R.at(2): x.st(GL, (0, 5.1, -1.2), (0, 6.6, -1.38), 0.05, 0.05, up=(0, 0, 1))
    if R.at(3): orbit(x, (0, 5.8, -1.5), 0.85, 7, M=FACE, kinds=(GL, AC), size=0.07)


def wings(x, R):                                  # VINES: streaming kelp ribbons with bladder beads + bubbles
    s = vine_root(x, R, B)
    for (pts, w) in (([s, (1.4, 6.3, -1.1), (2.3, 6.9, -1.35), (3.0, 7.3, -1.5), (3.45, 7.15, -1.55)], 0.36),
                     ([s, (1.4, 5.3, -1.25), (2.3, 4.7, -1.45), (3.0, 4.0, -1.6), (3.35, 3.5, -1.65)], 0.32)):
        q = ribbon(x, B, pts, w, w * 0.6, th=0.06, up=(0, 0.3, 1), n=12, wave=0.08)
        for t in (3, 7): puff(x, B2, tuple(q[t] + Vector((0, 0, 0.06))), 0.12, n=8)
        for j, t in enumerate((5, 10)):
            puff(x, GL if (R.at(2) and j == 0) else B4, tuple(q[t] + Vector((0.05, 0.35, 0.1))), 0.07, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0)


def core(x, R):                                   # SEED: yellow bladder seed + periscope lens + bubble ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.8), (1.3, 0.74), (1.8, 0.45), (2.05, 0.0)], n=12)
    x.ring(B3, (0, -0.3, 0), 0.74, 0.84, 0.1, n=12)
    lens(x, R, (0, 0.3, 0.72), 0.36)
    for (a, L) in ((60, 0.5), (90, 0.58), (120, 0.5)):                     # kelp sprout on top
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 0.92, 0))
        ribbon(x, B2, [tuple(p0), tuple(p0 + d * L * 0.5), tuple(p0 + d * L)], 0.26, 0.16, th=0.05, n=4, wave=0.04)
    if R.at(1):
        for a in (0.9, 2.2): puff(x, GL, (0.7 * math.cos(a + 3.14), -0.5, 0.7 * math.sin(a + 3.14)), 0.08, n=6)
    for i in range(10):                                                      # Ring1: bubble ring in the XY plane
        a = 2 * math.pi * i / 10
        puff(x, 'Ring1', (1.12 * math.cos(a), 1.12 * math.sin(a), 0), 0.13 if i % 2 else 0.09, n=8)
    torus(x, 'Ring2', (0, 0, 0), 1.12, 0.04, M=Rx(D(90)), n=20, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
