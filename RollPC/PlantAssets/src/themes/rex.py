# REX - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: T-REX JAW GIANT FLYTRAP (plant first: a giant Venus flytrap whose open trap is a T-rex skull - jade lobes,
# crimson inside, bone teeth on the rim + long flytrap cilia, eyes and brow ridges on the upper lobe, nostrils).
# Pot = fossil stone pot with embedded bones, an amber gem and claw gashes; stem = thick jade scaly trunk with orange
# stripes, back spikes and two tiny T-rex arms; bloom = big open T-rex trap with glowing throat / trigger hairs, orange
# back crest, two small side traps, orbiting amber shards (T3); leaves = classic flytrap leaf (winged petiole + small
# trap); fruits = amber fossil pod with a mosquito + closed trap bud; frond = fan of banded dorsal spikes; vines =
# tendrils with snapping mini traps. Seed = cracked dino egg with a trap peeking out + spinning amber/teeth ring.
import math
from mathutils import Vector, Matrix
from pbase import *

JADE, CRIM, BONE, ORNG, STONE, AMBER = (0.08, 0.50, 0.44), (0.86, 0.10, 0.18), (0.96, 0.92, 0.78), (1.0, 0.52, 0.10), \
    (0.58, 0.55, 0.52), (1.0, 0.66, 0.12)
THEME = {
    'name': 'rex',
    'colors': {'Body': JADE, 'Body2': CRIM, 'Body3': BONE, 'Body4': ORNG, 'Dark': (0.05, 0.08, 0.07),
               'Ring1': AMBER, 'Ring2': BONE},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': AMBER, 'Body3': BONE, 'Body4': ORNG},
        'shoulders': {'Body': JADE, 'Body2': AMBER, 'Body3': BONE, 'Body4': ORNG},
        'core': {'Body': BONE, 'Body2': JADE, 'Body3': CRIM, 'Body4': ORNG},
    },
}


def lobe(f, R, L, W, H, up, k=B, inner=B2, tk=B3, teeth=6, cilia=True, glow=False):
    """one trap lobe in frame f: hinge at origin, reaches +Z; up=+1 upper lobe (shell above), -1 lower (shell below)"""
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
        t = 0.12 + 0.8 * (i + 0.5) / teeth; w, h = wh(t); z = L * t; tl = 0.2 * (1 - 0.3 * t) * (L / 1.6) + 0.05
        for s_ in (-1, 1):
            f.shard(tk, (s_ * w * 0.9, -up * 0.05, z), (s_ * w * 0.86, -up * (0.05 + tl), z + 0.02), 0.045 * max(0.6, L / 1.6), n=4, tip=0.3)
            if cilia and i % 2 == 0:
                f.shard(tk, (s_ * w * 0.98, 0.0, z), (s_ * (w + 0.38 * L / 1.6), up * 0.12, z + 0.08), 0.025, n=4, tip=0.6)
    if glow:
        for t in (0.3, 0.55):
            for s_ in (-1, 1): f.shard(GL, (s_ * W * 0.25, -up * 0.07, L * t), (s_ * W * 0.25, -up * 0.22, L * t + 0.03), 0.03, n=4, tip=0.4)


def trap(x, R, hinge, s, up_a, dn_a, big=True, glow=True):
    """T-rex flytrap: hinge at 'hinge', lobes reach +Z; up_a / dn_a = opening angles (deg) of the upper / lower lobe"""
    f = x.sub(None, hinge, s)
    u = f.sub(Rx(D(-up_a))); d = f.sub(Rx(D(dn_a)))
    L, W = 1.65, 0.85
    lobe(u, R, L, W, 0.5, +1, teeth=6 if big else 3, glow=glow and R.at(2))
    lobe(d, R, L * 0.92, W * 0.9, 0.36, -1, teeth=6 if big else 3, glow=False)
    puff(f, B, (0, 0, -0.05), 0.42, ry=0.36, n=8)
    if glow: puff(f, GL if R.at(1) else B2, (0, 0.0, 0.25), 0.26, ry=0.12, n=8)
    for sd in (1, -1):                                                        # eyes + brow ridges + nostrils on the upper lobe
        if big: eyeball(u, (0.4 * sd, 0.42, 0.35), 0.15, look=(0.3 * sd, 0.25, 1), white=B3, iris=DK, pupil=EY)
        else:
            puff(u, B3, (0.4 * sd, 0.4, 0.35), 0.14, n=6); puff(u, DK, (0.42 * sd, 0.43, 0.47), 0.07, n=5)
        u.st(B4 if big else B, (0.2 * sd, 0.58, 0.55), (0.56 * sd, 0.55, 0.18), 0.1, 0.12)
        u.bc(DK, (0.15 * sd, 0.27, 1.55), (0.05, 0.03, 0.06))
    return f, u


def legs(x, R):                                   # POT: fossil stone pot, bones, amber, claw gashes
    prof = [(0.0, 1.05, B), (0.3, 1.2, B), (1.5, 1.27, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=10, rim_h=0.24, rim_out=0.1, band=0.4, clumps=B4)
    for i, f in enumerate(x.around(3, -70, 70)):
        if i == 1:
            puff(f, GL if R.at(1) else B2, (1.25, 1.5, 0), 0.24, ry=0.1, n=8, M=Rz(D(-90)))   # amber gem
            puff(f, DK, (1.36, 1.52, 0), 0.05, n=5)
            continue
        f.st(B3, (1.27, 1.0, -0.28), (1.29, 2.0, 0.22), 0.1, 0.06, up=(1, 0, 0))   # fossil bone
        for (yy, zz) in ((1.0, -0.28), (2.0, 0.22)):
            for dz in (-0.07, 0.07): puff(f, B3, (1.28, yy, zz + dz), 0.08, n=5)
    for i, f in enumerate(x.around(1, 50, 50)):                               # claw gashes
        for j in range(3): f.st(DK, (1.25, 0.6 + 0.18 * j, -0.3), (1.25, 1.05 + 0.18 * j, 0.25), 0.07, 0.05, up=(1, 0, 0))
    x.shard(B3, (0.6, SOIL_Y, 0.4), (0.75, SOIL_Y + 0.3, 0.55), 0.07, n=4, tip=0.5)


def torso(x, R):                                  # STEM: jade scaly trunk, stripes, spikes, tiny arms
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.44, 0.34, kinds=(B, B), n=8, collar=B4)
    for y in (3.0, 3.6, 4.2, 4.8, 5.4):                                       # orange stripes (front half)
        x.hull(B4, [(0.44 * math.cos(a), y + dy + 0.06 * math.cos(a), 0.44 * math.sin(a)) for a in (D(20), D(90), D(160)) for dy in (-0.05, 0.05)] +
               [(0.36 * math.cos(a), y, 0.36 * math.sin(a)) for a in (D(20), D(160))])
    for i in range(6):
        y = 2.9 + 0.48 * i; x.shard(B4 if i % 2 else B, (0, y, -0.36), (0, y + 0.18, -0.7), 0.1, n=4, tip=0.4)
    for sd in (1, -1):                                                        # tiny T-rex arms
        x.st(B, (0.36 * sd, 4.55, 0.22), (0.55 * sd, 4.35, 0.45), 0.12, 0.12)
        x.st(B, (0.55 * sd, 4.35, 0.45), (0.58 * sd, 4.45, 0.68), 0.1, 0.1)
        for dx in (-0.05, 0.05): x.shard(B3, (0.58 * sd + dx, 4.45, 0.7), (0.58 * sd + dx * 1.5, 4.32, 0.82), 0.03, n=4, tip=0.5)


def head(x, R):                                   # BLOOM: giant open T-rex flytrap
    neck(x, R, B)
    x.cyl(B, (0, 6.45, -0.25), 0.36, 0.5, n=8, r2=0.45)
    f, u = trap(x, R, (0, 6.95, -0.45), 1.05, 26, 12, big=True)
    for i in range(5):                                                        # orange back crest on the skull
        t = 0.1 + 0.16 * i; u.shard(B4, (0, 0.5 * (1 - 0.55 * t) * 1.05, 1.65 * t), (0, 0.5 * (1 - 0.55 * t) + 0.3 - 0.04 * i, 1.65 * t - 0.18), 0.08, n=4, tip=0.4)
    for sd in (1, -1):                                                        # small side traps on the raceme
        x.st(B, (0.25 * sd, 6.5, -0.3), (1.05 * sd, 6.85, -0.55), 0.1, 0.1)
        g = x.sub(Ry(D(65 * sd)), (1.15 * sd, 6.95, -0.6))
        trap(g, R, (0, 0, 0), 0.42, 30, 15, big=False, glow=False)
    if R.at(3): orbit(x, (0, 7.55, -0.2), 1.85, 10, M=Rx(D(12)), kinds=(GL, B4, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: winged flytrap leaf with a small trap
    petiole(x, R, B, to=(0.6, 5.5, 0.05))
    vleaf(x, B, D(-10), (0.6, 5.5, 0.08), 1.35, 0.55, rise=0.25, droop=0.25, th=0.09, n=5, r0=0.0, rib=B4, roll=D(10))
    g = x.sub(Ry(D(80)), (2.05, 5.5, 0.15))
    trap(g, R, (0, 0, 0), 0.42, 32, 14, big=False, glow=False)
    if R.at(2): puff(x, GL, (2.05, 5.5, 0.15), 0.08, n=6)
    if R.at(3): motes(x, (1.8, 5.75, 0.2), 0.75, 7, (GL, AC, B4), seed=5, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: amber fossil pod + closed trap bud
    to = twig(x, R, B, to=(1.35, 6.5, 0.0))
    x.tube(B, [to, (1.9, 6.65, 0.0), (2.4, 6.45, 0.0)], 0.07, 0.05)
    hang(x, B, (1.35, 6.5, 0.0), 0.12)
    lathe(x, B2, (1.35, 6.38, 0.0), [(-0.0, 0.0), (-0.12, 0.25), (-0.38, 0.36), (-0.65, 0.3), (-0.85, 0.15), (-0.95, 0.0)][::-1], n=8, lobes=6, dent=0.08)
    x.cyl(B3, (1.35, 6.38, 0.0), 0.15, 0.08, n=6)
    puff(x, GL if R.at(1) else DK, (1.35, 5.95, 0.28), 0.08, n=6)                 # trapped mosquito
    for sd in (1, -1): x.st(DK, (1.35, 5.95, 0.3), (1.35 + 0.15 * sd, 6.02, 0.34), 0.02, 0.02)
    g = x.sub(Rx(D(90)), (2.4, 6.35, 0.0))                                   # closed trap bud hanging down
    trap(g, R, (0, 0, 0), 0.5, 3, 3, big=False, glow=False)
    if R.at(3): motes(x, (1.9, 5.7, 0.05), 0.6, 6, (GL, AC, B4), seed=8, size=0.045, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: fan of banded dorsal spikes
    frond_mount(x, R, B)
    for i in range(7):
        a = D(60 + 60 * i / 6); L = 1.95 - 0.4 * abs(i - 3) / 3
        d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((0, 4.95, -1.15 - 0.1 * (i % 2)))
        horn(x, B, [tuple(p), tuple(p + d * L * 0.55 + Vector((0, 0, -0.12))), tuple(p + d * L)], 0.2, 0.02, n=5, seg=5, bands=2, bk=B4)
        if R.at(2) and i % 2 == 0: x.shard(GL, tuple(p + d * (L - 0.05)), tuple(p + d * (L + 0.08)), 0.05, n=4, tip=0.5)
    puff(x, B3, (0, 4.95, -1.1), 0.22, n=8)
    if R.at(3): orbit(x, (0, 5.9, -1.3), 0.85, 6, M=Rx(D(90)), kinds=(GL, B4), size=0.06, shard=True)


def wings(x, R):                                  # VINES: tendrils with snapping mini traps
    s = vine_root(x, R, B)
    for (pts, r0, ya) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.6, 7.2, -1.45)], 0.11, 70),
                          ([s, (1.25, 5.1, -1.25), (2.0, 4.5, -1.45), (2.5, 4.3, -1.5)], 0.1, 100)):
        c = crv(pts, 8); x.tube(B, pts, r0, 0.06, kinds=(B, B4))
        for i in (2, 5): x.shard(B3, tuple(c[i]), (c[i][0], c[i][1] + 0.3, c[i][2] - 0.1), 0.05, n=4, tip=0.5)
        e = c[-1]; g = x.sub(Ry(D(ya)), (e[0], e[1], e[2]))
        trap(g, R, (0, 0, 0), 0.38, 35, 15, big=False, glow=False)
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B4), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: cracked dino egg + trap peeking out + spinning ring
    seed_base(x, R, DK)
    EGG = [(0.0, 0.0), (0.15, 0.62), (0.4, 0.9), (0.65, 0.88), (0.85, 0.66), (0.93, 0.45)]
    lathe(x, B, (0, -1.0, 0), [(y * 1.9, q * 0.8) for (y, q) in EGG], n=12)
    for (a, y) in ((0.5, -0.3), (2.0, 0.1), (3.4, -0.5), (4.8, 0.2), (1.2, 0.4), (5.6, -0.1)):
        d = Vector((math.cos(a), 0, math.sin(a))); p = d * 0.74 + Vector((0, y, 0))
        puff(x, B2, tuple(p), 0.13, ry=0.04, n=6, M=d.to_track_quat('Y', 'Z').to_matrix())
    for i in range(8):                                                        # jagged crack rim
        a = 2 * math.pi * i / 8; x.shard(B, (0.62 * math.cos(a), 0.68, 0.62 * math.sin(a)), (0.6 * math.cos(a), 0.92 + 0.08 * (i % 2), 0.6 * math.sin(a)), 0.1, n=4, tip=0.6)
    f = x.sub(None, (0, 0.82, -0.1), 0.55)
    lobe(f.sub(Rx(D(-75))), R, 1.4, 0.7, 0.4, +1, k='Body2', inner='Body3', teeth=3)
    lobe(f.sub(Rx(D(-15))), R, 1.2, 0.62, 0.3, -1, k='Body2', inner='Body3', teeth=3)
    if R.at(1): puff(x, GL, (0, 0.9, 0.1), 0.14, n=6)
    torus(x, 'Ring1', (0, 0, 0), 1.22, 0.08, M=Rx(D(90)), n=18, m=5)
    for i in range(10):
        a = 2 * math.pi * i / 10; d = Vector((math.cos(a), math.sin(a), 0))
        x.shard('Ring2', tuple(d * 1.28), tuple(d * 1.45), 0.05, n=4, tip=0.6)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
