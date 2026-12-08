# SHARK - Zero-Day components (rank 11 -> T2 via THEME['tierup']), seed Encrypted (rank 8, T1).
# Idea: shark-tooth aloe with fin leaves. Plant first: a tree aloe whose crown is a JAW-like rosette of thick toothed
# leaves (white teeth along the edges) with coral flower spikes rising from it; fin-shaped leaves, tubular coral
# flower clusters. Pot = ocean-blue pot with white foam wave crests and bubbles, sand soil; stem = aloe trunk with
# spiral leaf stubs; bloom = toothy aloe rosette + coral flower spikes; leaves = pectoral-fin leaves with toothed
# leading edge; fruits = drooping clusters of tubular coral flowers; frond = crescent shark-tail fin with toothed
# aloe blades; vines = sawtooth tendrils ending in small fins, bubble beads. Seed = big serrated tooth with a dorsal
# fin topper (aileron) and a spinning jaw ring of teeth (Ring1).
import math
from mathutils import Vector
from pbase import *

GREY, GREY2, BELLY, DEEP, CORAL, CORAL2, SAND, ALOE = (0.42, 0.56, 0.68), (0.30, 0.42, 0.55), (0.95, 0.96, 0.97), (0.10, 0.26, 0.55), (1.0, 0.42, 0.30), (1.0, 0.68, 0.30), (0.92, 0.82, 0.58), (0.36, 0.60, 0.58)
THEME = {
    'name': 'shark', 'tierup': (10, 2),
    'colors': {'Body': GREY, 'Body2': GREY2, 'Body3': BELLY, 'Body4': CORAL, 'Dark': (0.08, 0.12, 0.22), 'Ring1': BELLY},
    'slot_colors': {
        'legs': {'Body': DEEP, 'Body2': BELLY, 'Body3': (0.20, 0.48, 0.80), 'Body4': SAND},
        'torso': {'Body': GREY2, 'Body2': GREY, 'Body3': BELLY, 'Body4': ALOE},
        'head': {'Body': ALOE, 'Body2': GREY, 'Body3': BELLY, 'Body4': CORAL},
        'shoulders': {'Body': CORAL, 'Body2': CORAL2, 'Body3': GREY2, 'Body4': BELLY},
        'core': {'Body': BELLY, 'Body2': (0.86, 0.88, 0.90), 'Body3': GREY, 'Body4': GREY2},
    },
}


def tooth_leaf(x, R, k, a, b, w, nrm, teeth=B3, th=0.16, nt=4, ts=0.13):
    """thick aloe blade a->b (face normal nrm) with white teeth along both edges"""
    x.blade(k, a, b, w, th=th, up=nrm, mid=0.3, base=0.75)
    A = Vector(a); Bv = Vector(b); d = (Bv - A); L = d.length; d.normalize(); n = Vector(nrm).normalized(); side = d.cross(n).normalized()
    for i in range(nt):
        t = 0.18 + 0.62 * i / max(1, nt - 1); ww = w * (0.75 + 0.25 * math.sin(math.pi * min(1, t / 0.3) / 2)) if t < 0.3 else w * (1 - (t - 0.3) / 0.7 * 0.95)
        p = A + d * L * t
        for sg in (-1, 1):
            e = p + side * sg * ww * 0.48
            x.shard(teeth, tuple(e - side * sg * 0.03), tuple(e + side * sg * ts + d * ts * 0.5), ts * 0.4, n=4, tip=0.7)


def fin(x, k, base, M, L, H, th=0.12, belly=None, teeth=None):
    """fin in the local XY plane of frame (M, base), face +Z: root along +X, swept tip up-back"""
    f = x.sub(M, base); hz = th / 2
    lo = [(0, 0), (L, 0), (L * 0.62, H * 0.5), (L * 0.18, H * 0.42)]
    hi = [(L * 0.18, H * 0.42), (L * 0.62, H * 0.5), (L * 0.95, H)]
    f.hull(k, [(p[0], p[1], z) for p in lo for z in (-hz, hz)])
    f.hull(k, [(p[0], p[1], z * 0.8) for p in hi for z in (-hz, hz)])
    if belly: f.hull(belly, [(p[0], p[1], z) for p in ((0.05 * L, -0.05), (0.95 * L, -0.05), (0.85 * L, 0.12), (0.1 * L, 0.12)) for z in (-hz * 1.15, hz * 1.15)])
    if teeth:
        for i in range(4):
            t = 0.25 + 0.17 * i; p = Vector((L * 0.18 + (L * 0.95 - L * 0.18) * t, H * 0.42 + (H - H * 0.42) * t, 0))
            f.shard(teeth, tuple(p), tuple(p + Vector((-0.1, 0.14, 0))), 0.05, n=4, tip=0.7)
    return f


def legs(x, R):                                   # POT: ocean pot, foam wave crests, bubbles, sand soil
    prof = [(0.0, 0.85, B), (0.3, 1.0, B), (1.2, 1.24, B), (2.2, 1.36, B), (2.56, 1.36, B)]
    pot(x, R, prof, rim=B2, soil=B4, n=12, rim_h=0.24, rim_out=0.1, band=0.55, clumps=B3)
    x.hring(B3, 1.55, 1.95, 1.2, 1.35, 12, ro1=1.37)
    for i, f in enumerate(x.around(6, -85, 85)):                                    # wave crest curls
        q = [(1.33, 1.95, -0.26), (1.38, 2.22, -0.08), (1.39, 2.3, 0.1), (1.36, 2.18, 0.2), (1.38, 2.08, 0.12)]
        f.tube(B2, q, 0.07, 0.05, up=(1, 0, 0))
    for (p, r) in (((0.7, 0.9, 1.05), 0.1), ((1.1, 1.25, 0.6), 0.08), ((0.4, 1.15, 1.2), 0.07), ((1.25, 0.7, -0.3), 0.08)): puff(x, B2, p, r, n=6)
    x.shard(B2, (0.6, SOIL_Y, 0.35), (0.62, SOIL_Y + 0.3, 0.42), 0.1, n=4, tip=0.6, rot=0.3)          # tooth in the sand
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.42, RIM_Y - 0.12, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: aloe trunk with spiral toothed leaf stubs
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.03), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B2, B), n=8, collar=B3)
    for i in range(7):
        a = i * 2.4 + 0.3; y = 2.95 + 0.42 * i; d = Vector((math.cos(a), 0.55, math.sin(a))).normalized()
        p = Vector((0.3 * math.cos(a), y, 0.3 * math.sin(a))); t = Vector((-math.sin(a), 0, math.cos(a)))
        tooth_leaf(x, R, B4 if i % 2 else B2, tuple(p), tuple(p + d * 0.62), 0.32, tuple(t.cross(d)), nt=2, ts=0.08, th=0.12)
    if R.at(2):
        for (a, y) in ((1.6, 3.9), (4.0, 5.1)): x.bc(GL, (0.42 * math.cos(a), y, 0.42 * math.sin(a)), 0.07)


def head(x, R):                                   # BLOOM: toothy aloe rosette jaw + coral flower spikes
    neck(x, R, B2)
    x.cyl(B2, (0, 6.42, 0), 0.34, 0.4, n=8)
    for j, (n, L, el, w, k, ro) in enumerate(((10, 1.85, 30, 0.5, B, 0.0), (7, 1.3, 52, 0.42, B2, 0.45))):
        for i in range(n):
            a = 2 * math.pi * i / n + ro; d = Vector((math.cos(a) * math.cos(D(el)), math.sin(D(el)), math.sin(a) * math.cos(D(el))))
            t = Vector((-math.sin(a), 0, math.cos(a))); p = Vector((0.2 * math.cos(a), 6.5 + 0.08 * j, 0.2 * math.sin(a)))
            tooth_leaf(x, R, k, tuple(p), tuple(p + d * L), w, tuple(t.cross(d)), nt=3 if j == 0 else 2, ts=0.1)
    for (dx, dz, h) in ((0.0, 0.0, 1.62), (0.32, 0.18, 1.25), (-0.3, -0.1, 1.38)):     # coral flower spikes
        b = (dx, 6.5, dz); top = (dx * 1.3, 6.5 + h, dz * 1.3)
        x.st(B2, b, top, 0.07, 0.07)
        for i in range(5):
            t = 0.45 + 0.11 * i; c = Vector(b).lerp(Vector(top), t); rr = 0.17 * (1 - 0.13 * i)
            lathe(x, B4, tuple(c), [(0.0, 0.03), (0.06, rr), (0.18, rr * 0.85), (0.24, 0.02)], n=6, kinds=(B4, B4, B3) if i == 4 else (B4,))
    if R.at(1):
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3; x.st(GL, (0.3 * math.cos(a), 6.55, 0.3 * math.sin(a)), (1.1 * math.cos(a) * 0.87, 6.55 + 0.55, 1.1 * math.sin(a) * 0.87), 0.05, 0.05)
    if R.at(2): motes(x, (0, 7.5, 0), 1.75, 8, (GL, B3), seed=81, size=0.045, yr=0.5)


def arms(x, R):                                   # LEAVES: pectoral-fin leaves with toothed leading edge
    to = petiole(x, R, B, to=(0.8, 5.55, 0.05))
    fin(x, B, to, Ry(D(-12)) @ Rz(D(-28)), 2.0, 1.15, th=0.14, belly=B3, teeth=B3)
    fin(x, B2, (0.75, 5.7, -0.15), Ry(D(25)) @ Rz(D(5)), 1.2, 0.6, th=0.12, belly=B3)
    if R.at(1):
        f = x.sub(Ry(D(-12)) @ Rz(D(-28)), to); f.st(GL, (0.25, 0.2, 0.08), (1.3, 0.45, 0.08), 0.05, 0.03)
    if R.at(2): motes(x, (2.0, 5.2, 0.3), 0.5, 5, (GL, B3), seed=6, size=0.045, yr=0.35)


def shoulders(x, R):                              # FRUITS: drooping clusters of tubular coral flowers
    to = twig(x, R, B3, to=(1.4, 6.65, 0.05))
    x.tube(B3, [to, (1.95, 6.85, 0.08), (2.45, 6.7, 0.1)], 0.07, 0.05)
    TUBE = [(0.0, 0.05), (0.06, 0.1), (0.3, 0.12), (0.46, 0.1), (0.52, 0.0)]
    for (top, s) in (((1.4, 6.65, 0.05), 1.0), ((2.45, 6.7, 0.1), 0.8)):
        x.st(B3, top, (top[0], top[1] - 0.9 * s, top[2]), 0.06, 0.06)
        for i in range(9):                                                          # cone of hanging tubes
            t = i / 8; y = top[1] - 0.15 - 0.75 * s * t; a = i * 2.3; rr = s * (0.12 + 0.18 * math.sin(math.pi * (0.2 + 0.7 * t)))
            c = (top[0] + rr * math.cos(a), y, top[2] + rr * math.sin(a))
            M = Rz(math.pi + 0.5 * math.cos(a)) @ Rx(0.5 * math.sin(a))
            lathe(x, B4, c, [(yy * s, r * s) for (yy, r) in TUBE], n=6, M=M, kinds=(B4, B4, B, B, B2))
    if R.at(1): x.bc(GL, (1.4, 5.85, 0.32), (0.06, 0.06, 0.03))
    if R.at(2): motes(x, (1.9, 5.9, 0.1), 0.65, 4, (GL, B3), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: crescent shark-tail fin + toothed aloe blades
    frond_mount(x, R, B2)
    f = x.sub(None, (0, 0, 0)); z = -1.35; hz = 0.07
    up = [(0.0, 4.6), (0.5, 4.75), (0.85, 6.95), (0.2, 5.4), (-0.25, 5.0)]
    lo = [(0.0, 4.4), (0.55, 4.5), (0.8, 3.35), (0.1, 4.05)]
    f.hull(B, [(p[0], p[1], z + dz) for p in up for dz in (-hz, hz)])
    f.hull(B, [(p[0], p[1], z + dz) for p in lo for dz in (-hz, hz)])
    f.hull(B2, [(p[0], p[1], z + dz) for p in ((-0.45, 4.3), (0.15, 4.25), (0.15, 4.75), (-0.45, 4.7)) for dz in (-hz * 1.3, hz * 1.3)])
    f.hull(B3, [(p[0], p[1], z + dz) for p in ((0.3, 4.75), (0.6, 4.85), (0.8, 6.7)) for dz in (-hz * 1.2, hz * 1.2)])
    for (a, L) in ((105, 1.9), (125, 1.55), (85, 1.6)):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p = Vector((-0.1, 4.8, -1.05))
        tooth_leaf(x, R, B2 if a != 105 else B, tuple(p), tuple(p + d * L), 0.4, (0, 0, 1), nt=3, ts=0.11, th=0.12)
    if R.at(1): x.st(GL, (0.15, 4.8, z + 0.09), (0.7, 6.6, z + 0.09), 0.05, 0.03)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.7, 6, (GL, B3), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: sawtooth tendrils ending in small fins + bubble beads
    s = vine_root(x, R, B)
    p1 = [s, (1.4, 6.4, -1.25), (2.3, 6.85, -1.5), (3.05, 6.55, -1.6)]
    p2 = [s, (1.3, 5.3, -1.3), (2.1, 4.85, -1.5), (2.85, 4.95, -1.6)]
    for path, r0 in ((p1, 0.1), (p2, 0.09)):
        x.tube(B, path, r0, 0.06)
        c = crv(path, 9)
        for i in range(1, 9):                                                       # sawtooth along the top
            p = c[i]; d = (c[i + 1] - c[i]).normalized()
            x.shard(B3, tuple(p), tuple(p + Vector((0, 0.2, 0)) - d * 0.06), 0.06, n=4, tip=0.7)
    fin(x, B, (2.95, 6.5, -1.6), Rz(D(-10)), 0.55, 0.52, th=0.1, belly=B3)
    fin(x, B, (2.8, 4.9, -1.6), Rz(D(-35)), 0.55, 0.5, th=0.1, belly=B3)
    for (p, r) in (((1.9, 7.25, -1.45), 0.1), ((2.15, 7.5, -1.5), 0.07), ((2.4, 5.35, -1.55), 0.08), ((2.6, 5.6, -1.55), 0.06)):
        puff(x, B3 if not R.at(1) else GL, p, r, n=6)
    if R.at(2): motes(x, (2.3, 5.9, -1.4), 0.75, 6, (GL, B3), seed=23, size=0.045, yr=0.9)


def core(x, R):                                   # SEED: serrated tooth + dorsal fin topper + jaw ring of teeth
    seed_base(x, R, DK)
    T = [(-0.72, 0.15), (0.72, 0.15), (0.45, -0.15), (-0.45, -0.15)]
    x.hull(B, [(px, py, z) for (px, py) in T for z in (-0.3, 0.3)] + [(0.0, -1.0, z) for z in (-0.18, 0.18)])
    x.hull(B2, [(px * 0.7, 0.15, z) for px in (-0.72, 0.72) for z in (-0.26, 0.26)] + [(px * 0.55, 0.62, z) for px in (-0.72, 0.72) for z in (-0.2, 0.2)])
    for i in range(5):                                                              # serrations
        t = (i + 0.5) / 5
        for sg in (-1, 1):
            p = Vector((sg * 0.72 * (1 - t), 0.15 - 1.15 * t, 0))
            x.shard(B, tuple(p), tuple(p + Vector((sg * 0.12, 0.04, 0))), 0.06, n=4, tip=0.7)
    fin(x, B3, (-0.4, 0.6, 0), None, 0.85, 0.75, th=0.14, belly=B4)
    if R.at(1): x.b(GL, -0.18, 0.18, -0.35, -0.05, 0.27, 0.31)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(10):
        a = 2 * math.pi * i / 10; d = Vector((math.cos(a), math.sin(a), 0)); p = d * 1.2
        x.shard('Ring1', tuple(p), tuple(p - d * 0.22), 0.07, n=4, tip=0.75)
