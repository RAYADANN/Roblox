# HYDRA - Bricked components (rank 21, T3 top tier), seed Bricked (T3).
# Idea: MULTI-HEADED HYDRA FLYTRAP (plant first: a Venus flytrap with three traps on serpentine necks - max 3 heads).
# Pot = teal scale pot with violet fang rim teeth; stem = scaled serpent stalk with back spines; bloom = three violet
# traps (lime glowing inside, bone teeth + cilia, eyes on the upper lobes) on curving necks - a big centre head and two
# smaller side heads - over a cobra-hood frill, orbit + floating fangs (T3); leaves = forked serpent-tongue blades with
# scale bands; fruits = speckled hydra eggs; frond = cobra-hood fan with lime eye spots; vines = scaled serpent necks
# ending in mini traps. Seed = scaly egg with three trap sprouts + spinning fang ring.
# Differs from rex (single jade T-rex trap) / servo (pincer): violet + lime, three serpent heads, cobra hood.
import math
from mathutils import Vector, Matrix
from pbase import *

VIOLET, LIME, BONE, TEAL = (0.46, 0.20, 0.72), (0.62, 0.95, 0.22), (0.96, 0.92, 0.78), (0.10, 0.66, 0.64)
THEME = {
    'name': 'hydra',
    'colors': {'Body': VIOLET, 'Body2': LIME, 'Body3': BONE, 'Body4': TEAL, 'Dark': (0.06, 0.04, 0.09),
               'Ring1': BONE, 'Ring2': VIOLET},
    'slot_colors': {
        'legs': {'Body': TEAL, 'Body2': LIME, 'Body3': BONE, 'Body4': VIOLET},
        'shoulders': {'Body': TEAL, 'Body2': LIME, 'Body3': BONE, 'Body4': VIOLET},
        'core': {'Body': TEAL, 'Body2': LIME, 'Body3': BONE, 'Body4': VIOLET},
    },
}
EGG = [(0.0, 0.0), (0.15, 0.62), (0.4, 0.9), (0.65, 0.88), (0.85, 0.66), (1.0, 0.3), (1.06, 0.0)]


def lobe(f, R, L, W, H, up, k=B, inner=B2, tk=B3, teeth=6, glow=False, cilia=True):
    """trap lobe (from rex): hinge at origin, reaches +Z; up=+1 upper lobe, -1 lower"""
    seg = 5
    def wh(t): return W * (1 - 0.38 * t), H * (1 - 0.55 * t)
    for i in range(seg):
        t0, t1 = i / seg, (i + 1) / seg; (w0, h0), (w1, h1) = wh(t0), wh(t1); z0, z1 = L * t0 - 0.01, L * t1 + 0.01
        pts = []
        for (w, h, z) in ((w0, h0, z0), (w1, h1, z1)):
            pts += [(s_ * w, 0.0, z) for s_ in (-1, 1)] + [(s_ * w * 0.7, up * h, z) for s_ in (-1, 1)] + [(0, up * h * 1.1, z)]
        f.hull(k, pts)
        f.hull(inner, [(s_ * w * 0.86, -up * dy, z) for (w, h, z) in ((w0, h0, z0 + 0.03), (w1, h1, z1 - 0.03)) for s_ in (-1, 1) for dy in (0.03, 0.07)])
    f.hull(k, [(s_ * W * 0.62, 0.0, L) for s_ in (-1, 1)] + [(0, up * H * 0.45, L + 0.12), (0, 0.0, L + 0.14)])
    for i in range(teeth):
        t = 0.12 + 0.8 * (i + 0.5) / teeth; w, h = wh(t); z = L * t; tl = 0.2 * (1 - 0.3 * t) + 0.05
        for s_ in (-1, 1):
            f.shard(tk, (s_ * w * 0.9, -up * 0.05, z), (s_ * w * 0.86, -up * (0.05 + tl), z + 0.02), 0.045, n=4, tip=0.3)
            if cilia and i % 2 == 0: f.shard(tk, (s_ * w * 0.98, 0.0, z), (s_ * (w + 0.36), up * 0.12, z + 0.08), 0.025, n=4, tip=0.6)
    if glow:
        for t in (0.3, 0.55):
            for s_ in (-1, 1): f.shard(GL, (s_ * W * 0.25, -up * 0.07, L * t), (s_ * W * 0.25, -up * 0.22, L * t + 0.03), 0.03, n=4, tip=0.4)


def eye(f, c, r, look):
    """cheap eye (~220 tris vs eyeball ~530): lime white puff + flat iris disc + pupil disc"""
    puff(f, B2, c, r, n=6)
    d = Vector(look).normalized(); M = d.to_track_quat('Y', 'Z').to_matrix()
    lathe(f, DK, tuple(Vector(c) + d * r * 0.78), [(0.0, r * 0.6), (r * 0.18, r * 0.45), (r * 0.26, 0.0)], n=6, M=M)
    lathe(f, EY, tuple(Vector(c) + d * r * 0.98), [(0.0, r * 0.28), (r * 0.1, 0.0)], n=5, M=M)


def trap(x, R, hinge, s, up_a, dn_a, M=None, big=True, horns=True, eyes=None):
    """big = full detail (eyeballs, cilia, horns); big=False = light mini trap (stem buds, vines, seed)"""
    eyes = big if eyes is None else eyes
    f = x.sub(M, hinge, s)
    u = f.sub(Rx(D(-up_a))); d = f.sub(Rx(D(dn_a)))
    lobe(u, R, 1.65, 0.85, 0.5, +1, teeth=4 if big else 2, glow=R.at(2) and big, cilia=big)
    lobe(d, R, 1.5, 0.76, 0.36, -1, teeth=4 if big else 2, cilia=False)
    puff(f, B, (0, 0, -0.05), 0.42, ry=0.36, n=6)
    if eyes: puff(f, GL if R.at(1) else B2, (0, 0.0, 0.25), 0.26, ry=0.12, n=6)
    for sd in (1, -1):
        if eyes:
            if big: eyeball(u, (0.38 * sd, 0.42, 0.35), 0.16, look=(0.3 * sd, 0.25, 1), white=B2, iris=DK, pupil=EY)
            else: eye(u, (0.38 * sd, 0.42, 0.35), 0.17, (0.3 * sd, 0.25, 1))
            u.st(B4, (0.18 * sd, 0.6, 0.55), (0.56 * sd, 0.56, 0.18), 0.1, 0.12)
        else:
            u.bc(B2, (0.36 * sd, 0.42, 0.4), (0.13, 0.11, 0.08)); u.bc(DK, (0.38 * sd, 0.44, 0.47), (0.06, 0.06, 0.03))
        if horns and big: horn(u, B3, [(0.35 * sd, 0.45, -0.1), (0.6 * sd, 0.75, -0.45), (0.7 * sd, 0.85, -0.8)], 0.1, 0.02, n=4, seg=3)
    return f


def neck_(x, R, pts, r0, r1):
    c = horn(x, B, pts, r0, r1, n=6, seg=6)
    for i in range(1, 6):
        a, b = c[i], c[i + 1]; d = (b - a).normalized(); bk = Vector((0, 0, -1)) - d * d.z
        if bk.length < 0.1: bk = Vector((0, 1, 0))
        x.shard(B4, tuple(a), tuple(a + bk.normalized() * 0.18), 0.05, n=4, tip=0.4)
    return c


def legs(x, R):                                   # POT: teal scale pot + fang rim
    prof = [(0.0, 0.96, B), (0.3, 1.12, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.42, clumps=B2)
    for row in range(4):
        y = 0.75 + 0.42 * row; rr = 1.15 + 0.03 * row
        for i, f in enumerate(x.around(5, -84 + 9 * (row % 2), 84 + 9 * (row % 2))):
            if abs(-84 + 9 * (row % 2) + 168 * (i + 0.5) / 5) > 86: continue
            puff(f, B4 if (row + i) % 2 else B, (rr, y, 0), 0.22, ry=0.2, n=6, M=Rz(D(-90)) @ Rx(D(-12)))
    for f in x.around(5, -80, 80): f.shard(B3, (1.36, 2.62, 0), (1.42, 2.3, 0), 0.06, n=4, tip=0.5)


def torso(x, R):                                  # STEM: scaled serpent stalk + back spines
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B4, B), n=8, collar=B4)
    for i, y in enumerate((3.0, 3.5, 4.0, 4.5, 5.0, 5.5)):
        x.shard(B2 if i % 2 else B3, (0, y, -0.33), (0, y + 0.2, -0.62), 0.09, n=4, tip=0.4)
    for (sd, y) in ((1, 3.85), (-1, 4.75)):                                  # tiny trap buds
        x.st(B, (0.25 * sd, y - 0.2, 0.1), (0.55 * sd, y + 0.15, 0.2), 0.07, 0.07)
        trap(x, R, (0.6 * sd, y + 0.2, 0.25), 0.2, 20, 15, M=Ry(D(25 * sd)), big=False, horns=False)


def head(x, R):                                   # BLOOM: three serpent-neck flytrap heads + cobra frill
    neck(x, R, B4)
    for sd in (1, -1):                                                       # cobra-hood frill behind
        x.blade(B4, (0.1 * sd, 6.6, -0.45), (0.95 * sd, 7.75, -0.6), 0.75, th=0.07, up=(0, 0, 1), mid=0.45)
    neck_(x, R, [(0, 6.2, 0), (0.05, 6.65, 0.0), (0, 7.05, 0.05), (0, 7.3, 0.12)], 0.26, 0.2)
    trap(x, R, (0, 7.3, 0.22), 0.68, 30, 22, M=Rx(D(-10)), big=True)
    for sd in (1, -1):
        neck_(x, R, [(0.12 * sd, 6.25, 0), (0.6 * sd, 6.5, -0.05), (0.95 * sd, 6.95, -0.02), (1.15 * sd, 7.22, 0.05)], 0.19, 0.15)
        trap(x, R, (1.18 * sd, 7.26, 0.08), 0.56, 30, 20, M=Ry(D(42 * sd)) @ Rx(D(-14)), big=False, eyes=True)
    if R.at(3):
        orbit(x, (0, 7.45, -0.1), 1.88, 9, M=Rx(D(12)), kinds=(GL, B3, AC), size=0.08, shard=True)
        for i in range(3):
            a = D(-30 + 30 * i); p = Vector((0.45 * math.sin(a), 8.0, -0.25))
            x.shard((GL, AC, GL)[i], tuple(p), tuple(p + Vector((0, -0.2, 0))), 0.05, n=4, tip=0.5, btip=0.4)


def arms(x, R):                                   # LEAVES: forked serpent-tongue blade with scale bands
    petiole(x, R, B4, to=(0.7, 5.5, 0.1))
    f = vleaf(x, B4, D(-6), (0.7, 5.5, 0.1), 1.9, 0.62, rise=0.5, droop=1.3, th=0.08, n=8, r0=0.0, rib=B, roll=D(60), ribw=0.06)
    for i in (2, 4, 6):
        t = i / 8; y = 0.5 * t - 1.3 * t * t
        f.b(B, 1.9 * t - 0.05, 1.9 * t + 0.05, y - 0.05, y + 0.06, -0.26 * math.sin(math.pi * (0.12 + 0.85 * t)), 0.26 * math.sin(math.pi * (0.12 + 0.85 * t)))
    for sd in (1, -1): f.blade(B, (1.85, -0.85, 0.0), (2.2, -1.05, 0.14 * sd), 0.12, th=0.06, up=(0, 1, 0), mid=0.3)
    if R.at(2): f.st(GL, (0.3, 0.17, 0), (1.5, -0.2, 0), 0.04, 0.04)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: speckled hydra eggs
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.85, 0.36), ((2.4, 6.55, 0.05), 0.72, 0.3)):
        b = hang(x, B4, p, 0.1, 0.05)
        lathe(x, B, (b[0], b[1] - h, b[2]), [(y * h * 0.94, q * r) for (y, q) in EGG], n=10, lobes=5, dent=0.1, kinds=(B, B4))
        x.cyl(B4, (b[0], b[1] - 0.05, b[2]), r * 0.4, 0.1, n=6)
        for (u, v) in ((0.0, 0.35), (0.5, 0.6), (-0.5, 0.55), (0.3, 0.2)):
            puff(x, B4, (b[0] + u * r * 0.8, b[1] - h * v, b[2] + r * 0.86), r * 0.12, ry=r * 0.06, n=6, M=Rx(D(90)))
        if R.at(2): x.st(GL, (b[0] - r * 0.3, b[1] - h * 0.45, b[2] + r * 0.9), (b[0] + r * 0.2, b[1] - h * 0.7, b[2] + r * 0.86), 0.04, 0.04, up=(0, 0, 1))
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: cobra-hood fan with lime eye spots
    frond_mount(x, R, B4)
    c = Vector((0, 5.15, -1.35))
    x.tube(B4, [(0, 4.9, -0.95), tuple(c)], 0.1, 0.1)
    F = x.sub(None, tuple(c))
    for (u0, u1, k, dz) in ((0.0, 0.98, B, 0.0), (0.0, 0.7, B4, 0.06)):     # hood = stacked hull slabs (heart-ish)
        pts = []
        for i in range(13):
            t = i / 12; a = math.pi * (0.5 - t) * 1.0
            yy = -1.6 + 3.1 * t; w = u1 * math.sin(math.pi * min(1.0, 0.12 + 0.95 * t)) ** 0.7
            pts.append((w, yy))
        for (w0, y0), (w1, y1) in zip(pts[:-1], pts[1:]):
            F.hull(k, [(sx * w, y, dz + dd) for (w, y) in ((w0, y0), (w1, y1)) for sx in (-1, 1) for dd in (-0.04, 0.04)])
    for sd in (1, -1):
        puff(F, GL if R.at(2) else B2, (0.38 * sd, 0.55, 0.12), 0.16, ry=0.16, n=8, M=Rx(D(90)) @ Matrix.Diagonal((1, 0.4, 1)))
        puff(F, DK, (0.38 * sd, 0.55, 0.15), 0.07, ry=0.07, n=6)
    for i in range(5): F.st(B3, (0, -1.2 + 0.5 * i, 0.08), (0, -1.0 + 0.5 * i, 0.08), 0.22 - 0.02 * i, 0.04)
    if R.at(3): orbit(x, (0, 5.4, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: scaled serpent necks ending in mini traps
    s = vine_root(x, R, B4)
    for (pts, sc, M) in (([s, (1.4, 6.3, -1.1), (2.2, 6.95, -1.35), (2.7, 7.15, -1.4)], 0.34, Ry(D(70)) @ Rx(D(-15))),
                         ([s, (1.3, 5.1, -1.3), (2.1, 4.5, -1.5), (2.65, 4.4, -1.5)], 0.3, Ry(D(80)) @ Rx(D(10)))):
        c = horn(x, B, pts, 0.15, 0.1, n=5, seg=7)
        for i in range(1, 7, 2):
            x.ring(B4, tuple(c[i]), 0.0, 0.14, 0.05, n=6) if False else puff(x, B4, tuple(c[i] + Vector((0, 0.08, 0))), 0.07, n=5)
        trap(x, R, tuple(c[-1] + Vector((0.12, 0, 0))), sc, 28, 18, M=M, big=False)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: scaly egg + three trap sprouts + spinning fang ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(y * 2.0, q * 0.8) for (y, q) in EGG], n=12, lobes=6, dent=0.1, kinds=(B, B4))
    if R.at(1): x.st(GL, (0.0, 0.2, 0.78), (0.15, -0.3, 0.78), 0.07, 0.06, up=(0, 0, 1))
    for (a, h) in ((0, 1.0), (-35, 0.85), (35, 0.85)):
        p = (0.3 * math.sin(D(a)), 0.85 + 0.25 * h, 0.05)
        x.st(B4, (0.12 * math.sin(D(a)), 0.9, 0), p, 0.08, 0.08)
        trap(x, R, p, 0.2, 30, 15, M=Rz(D(-a)) @ Rx(D(-50)), big=False, horns=False)
    for i in range(8):                                                       # Ring1 fangs in the XY plane
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        x.shard('Ring1', tuple(d * 0.98), tuple(d * 1.36 + tg * 0.12), 0.08, n=4, tip=0.4)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
