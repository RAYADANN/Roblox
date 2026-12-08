# SPOTS - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: GIRAFFE-SPOTTED TALL ACACIA (plant first: a flat-topped umbrella acacia; giraffe = pattern + ossicones accent).
# Pot = tan pot with brown giraffe patches and golden savanna grass; stem = tall giraffe-neck trunk (patches, brown mane
# ridge, white acacia thorns); bloom = wide flat umbrella canopy tiers in giraffe pattern (brown patches, cream network,
# glowing network T1+), yellow acacia pom-poms on top, umbrella branches below, giraffe ossicones + ears on top, orbiting
# pom-poms (T3); leaves = olive-gold bipinnate acacia leaf with thorns and a pom-pom; fruits = twisted brown acacia pods +
# pom-pom cluster; frond = fan of acacia fronds with pom-poms; vines = spotted thorny vines. Seed = spotted seed with
# ossicones + spinning pom-pom ring.
import math, random
from mathutils import Vector, Matrix
from pbase import *

TAN, BROWN, YEL, CREAM, OLIVE = (0.97, 0.78, 0.42), (0.58, 0.30, 0.11), (1.0, 0.88, 0.16), (0.99, 0.95, 0.84), (0.74, 0.70, 0.24)
THEME = {
    'name': 'spots',
    'colors': {'Body': TAN, 'Body2': BROWN, 'Body3': YEL, 'Body4': CREAM, 'Dark': (0.18, 0.10, 0.05),
               'Ring1': YEL, 'Ring2': CREAM},
    'slot_colors': {
        'arms': {'Body': OLIVE, 'Body2': BROWN, 'Body3': YEL, 'Body4': CREAM},
        'reactor': {'Body': OLIVE, 'Body2': BROWN, 'Body3': YEL, 'Body4': CREAM},
    },
}


def patches_top(x, c, r0, r1, y, n, seed, k=B2, th=0.04):
    """giraffe patches on a flat annulus (r0..r1) at height y: irregular polygons with gaps (network shows through)"""
    rnd = random.Random(seed)
    for i in range(n):
        a = 2 * math.pi * (i + rnd.uniform(0.2, 0.4)) / n; da = 2 * math.pi / n * 0.36
        ra = r0 + (r1 - r0) * rnd.uniform(0.15, 0.3); rb = r1 - (r1 - r0) * rnd.uniform(0.08, 0.2)
        pts = []
        for (aa, rr) in ((a - da, ra), (a + da * 1.1, ra), (a + da * 0.8, rb), (a - da * 0.9, rb), (a + rnd.uniform(-0.2, 0.2) * da, (ra + rb) / 2 + 0.06)):
            for dy in (-0.02, th): pts.append((c[0] + rr * math.cos(aa), y + dy, c[2] + rr * math.sin(aa)))
        x.hull(k, pts)


def side_patches(f, r, y0, y1, n, seed, k=B2, a0=-80, a1=80):
    """giraffe patches on a vertical cylinder surface (frame with Y up), angles a0..a1 deg (0 = +X)"""
    rnd = random.Random(seed)
    for j, yc in enumerate([y0 + (y1 - y0) * (i + 0.5) / max(1, round((y1 - y0) / 0.42)) for i in range(max(1, round((y1 - y0) / 0.42)))]):
        for i in range(n):
            a = D(a0 + (a1 - a0) * (i + 0.5 + 0.5 * (j % 2)) / (n + 0.5)); da = D((a1 - a0) / n * 0.34)
            if a > D(a1) or a < D(a0): continue
            h = 0.15 + 0.03 * rnd.random(); pts = []
            for (aa, yy) in ((a - da, yc - h), (a + da, yc - h * 0.8), (a + da * 1.1, yc + h), (a - da * 0.8, yc + h * 0.9), (a, yc + h * 1.2)):
                for dr in (-0.02, 0.03): pts.append(((r + dr) * math.cos(aa), yy, (r + dr) * math.sin(aa)))
            f.hull(k, pts)


def pom(x, k, c, r):
    puff(x, k, c, r, n=6)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.4; x.bc(k, (c[0] + r * 0.8 * math.cos(a), c[1] + r * 0.3, c[2] + r * 0.8 * math.sin(a)), r * 0.35)


def ossicone(x, c, s=1.0, k=B, knob=B2):
    x.cyl(k, (c[0], c[1] + 0.18 * s, c[2]), 0.08 * s, 0.36 * s, n=6, r2=0.06 * s)
    puff(x, knob, (c[0], c[1] + 0.4 * s, c[2]), 0.1 * s, n=6)


def legs(x, R):                                   # POT: giraffe-patch pot + savanna grass
    prof = [(0.0, 1.0, B), (0.3, 1.15, B), (1.5, 1.26, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.4, clumps=B3)
    for row, (y0, y1, r) in enumerate(((0.55, 1.4, 1.2), (1.4, 2.4, 1.27))):
        side_patches(x, r, y0, y1, 4, 11 + row, k=B2, a0=-82, a1=82)
    for (px, pz, a) in ((0.6, 0.35, 0.3), (0.85, -0.25, -0.4), (0.35, -0.7, 0.1)):
        for j in range(3):
            q = a + (j - 1) * 0.5
            x.taper(B3, (px, SOIL_Y, pz), (px + 0.15 * math.cos(q), SOIL_Y + 0.3, pz + 0.15 * math.sin(q)), 0.06, 0.01)
    pom(x, B3, (0.75, SOIL_Y + 0.08, 0.6), 0.1)


def torso(x, R):                                  # STEM: tall giraffe-neck trunk, mane, thorns
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.03), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.33, kinds=(B, B), n=8, collar=B2)
    side_patches(x, 0.37, 2.8, 5.7, 7, 21, k=B2, a0=-180, a1=180)
    for i in range(7):                                                        # mane ridge on the back
        y = 2.9 + 0.42 * i; x.b(B2, -0.05, 0.05, y, y + 0.3, -0.48, -0.33)
    for (a, y) in ((0.4, 3.4), (2.6, 4.0), (4.4, 4.7), (1.5, 5.3)):          # acacia thorn pairs
        for sg in (-1, 1):
            q = a + sg * 0.35; x.shard(B4, (0.36 * math.cos(q), y, 0.36 * math.sin(q)), (0.75 * math.cos(q), y + 0.12, 0.75 * math.sin(q)), 0.04, n=4, tip=0.7)


def head(x, R):                                   # BLOOM: flat umbrella canopy in giraffe pattern + pom-poms
    neck(x, R, B)
    for i in range(5):                                                        # umbrella branches
        a = 2 * math.pi * i / 5 + 0.3
        x.tube(B, [(0, 6.2, 0), (0.45 * math.cos(a), 6.65, 0.45 * math.sin(a)), (1.05 * math.cos(a), 7.0, 1.05 * math.sin(a))], 0.12, 0.08)
    tiers = ((6.95, 7.2, 1.25), (7.18, 7.5, 1.95), (7.48, 7.72, 1.75), (7.7, 7.88, 1.25))
    for j, (y0, y1, r) in enumerate(tiers):
        x.cyl(B, (0, (y0 + y1) / 2, 0), r, y1 - y0, n=14, rot=D(12 * (j % 2)))
        if j: patches_top(x, (0, 0, 0), tiers[j + 1][2] - 0.05 if j < 3 else 0.2, r - 0.06, y1, 8 + 2 * (j < 3), 30 + j)
    f = x.sub(); side_patches(f, 1.95, 7.2, 7.48, 10, 41, a0=-180, a1=180)
    if R.at(1):
        for i in range(8):                                                    # glowing network seams on the top tier
            a = 2 * math.pi * i / 8 + 0.2
            x.st(GL, (0.3 * math.cos(a), 7.9, 0.3 * math.sin(a)), (1.2 * math.cos(a), 7.9, 1.2 * math.sin(a)), 0.05, 0.025)
    rnd = random.Random(7)
    for i in range(14):                                                       # pom-poms on the rims
        a = 2 * math.pi * (i + rnd.uniform(-0.2, 0.2)) / 14; r = 1.82 if i % 2 else 1.55; y = 7.56 if i % 2 else 7.78
        pom(x, GL if (R.at(2) and i % 5 == 0) else B3, (r * math.cos(a), y + 0.08, r * math.sin(a)), 0.13)
    for sd in (1, -1):                                                        # ossicones + ears
        ossicone(x, (0.22 * sd, 7.86, 0.1), 0.75)
        x.blade(B, (0.35 * sd, 7.95, 0.12), (0.62 * sd, 8.08, 0.2), 0.18, th=0.06, up=(0, 0.3, 1))
        eyeball(x, (0.24 * sd, 7.98, 0.4), 0.1, look=(0.2 * sd, 0, 1), white=B4, iris=DK, pupil=EY)
    puff(x, B, (0, 7.96, 0.3), 0.26, ry=0.12, n=8)
    if R.at(3): orbit(x, (0, 7.7, 0.0), 1.95, 10, M=Rx(D(8)), kinds=(B3, GL, AC), size=0.075, shard=True)


def arms(x, R):                                   # LEAVES: bipinnate acacia leaf + thorns + pom-pom
    petiole(x, R, B2, to=(0.75, 5.55, 0.1))
    palm_frond(x, B, (0.75, 5.55, 0.12), Ry(D(-8)), 1.95, 0.55, n=9, rise=0.35, droop=0.85, th=0.06, rib=B2)
    palm_frond(x, B, (0.7, 5.5, 0.0), Ry(D(-48)), 1.25, 0.4, n=6, rise=0.25, droop=0.6, th=0.05, rib=B2)
    for sg in (-1, 1): x.shard(B4, (0.6, 5.45, 0.08), (0.75, 5.3, 0.08 + 0.45 * sg), 0.035, n=4, tip=0.7)
    pom(x, GL if R.at(2) else B3, (1.45, 5.88, 0.25), 0.14)
    if R.at(3): motes(x, (1.8, 5.65, 0.2), 0.75, 7, (GL, AC, B3), seed=5, size=0.05, yr=0.4, shard=True)


def pod(x, c, L, k=B2, bump=B, turns=1.2, r=0.07):
    pts = [(c[0] + 0.12 * math.cos(turns * 2 * math.pi * t), c[1] - L * t, c[2] + 0.12 * math.sin(turns * 2 * math.pi * t)) for t in (0, 0.2, 0.4, 0.6, 0.8, 1.0)]
    x.tube(k, pts, r, r * 0.6)
    cc = crv(pts, 6)
    for i in (1, 3, 5): puff(x, bump, tuple(cc[i]), r * 0.95, n=5)


def shoulders(x, R):                              # FRUITS: twisted acacia pods + pom-pom cluster
    to = twig(x, R, B2, to=(1.35, 6.5, 0.0))
    x.tube(B2, [to, (1.9, 6.65, 0.0), (2.4, 6.45, 0.0)], 0.07, 0.05)
    for dx in (-0.12, 0.15): pod(x, (1.35 + dx, 6.45, 0.0), 1.2 - 0.25 * (dx > 0))
    for (dx, dy, dz) in ((0, -0.1, 0), (0.2, -0.25, 0.1), (-0.15, -0.3, 0.08), (0.05, -0.42, -0.1)):
        pom(x, B3, (2.4 + dx, 6.3 + dy, dz), 0.15)
    pod(x, (2.6, 6.4, 0.0), 0.8)
    if R.at(2): puff(x, GL, (1.9, 6.75, 0.05), 0.08, n=6)
    if R.at(3): motes(x, (1.9, 5.7, 0.05), 0.6, 6, (GL, AC, B3), seed=8, size=0.045, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: fan of acacia fronds with pom-poms
    frond_mount(x, R, B2)
    for i, a in enumerate((62, 78, 90, 102, 118)):
        L = 1.95 - 0.3 * abs(i - 2) / 2
        palm_frond(x, B, (0, 4.95, -1.15 - 0.08 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, 0.42, n=7, rise=0.0, droop=0.0, th=0.05, rib=B2)
        pom(x, GL if (R.at(2) and i % 2 == 0) else B3, (L * math.cos(D(a)), 4.95 + L * math.sin(D(a)), -1.25), 0.13)
    if R.at(3): orbit(x, (0, 5.9, -1.3), 0.85, 6, M=Rx(D(90)), kinds=(GL, B3), size=0.06, shard=True)


def wings(x, R):                                  # VINES: spotted thorny vines with pom-poms
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.7, 7.25, -1.5), (3.1, 7.05, -1.55)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.5, -1.45), (2.6, 4.2, -1.55), (3.0, 4.2, -1.55)], 0.1)):
        c = crv(pts, 8); x.tube(B, pts, r0, 0.05, kinds=(B, B2))
        for i in (2, 3, 5, 6):
            p = c[i]; x.shard(B4, tuple(p), (p[0], p[1] + 0.35 * (1 if i % 2 else -1), p[2] + 0.1), 0.035, n=4, tip=0.7)
        for i in (4, 8): pom(x, GL if (R.at(2) and i == 8) else B3, tuple(c[i]), 0.14)
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B3), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: spotted seed with ossicones + spinning pom-pom ring
    seed_base(x, R, DK)
    puff(x, B, (0, 0.0, 0), 0.82, ry=0.95, n=12)
    rnd = random.Random(3)
    for i in range(14):
        a = 2.39 * i; e = math.asin(max(-0.9, min(0.9, -0.85 + 1.75 * i / 13)))
        d = Vector((math.cos(a) * math.cos(e), math.sin(e) * 0.95 / 0.82, math.sin(a) * math.cos(e))).normalized()
        p = Vector((d.x * 0.81, d.y * 0.94, d.z * 0.81))
        puff(x, B2, tuple(p), 0.2 + 0.04 * rnd.random(), ry=0.04, n=6, M=d.to_track_quat('Y', 'Z').to_matrix())
    for sd in (1, -1): ossicone(x, (0.28 * sd, 0.82, 0.0), 1.3)
    if R.at(1): x.st(GL, (-0.3, -0.25, 0.8), (0.3, -0.25, 0.8), 0.05, 0.05)
    torus(x, 'Ring2', (0, 0, 0), 1.2, 0.06, M=Rx(D(90)), n=18, m=5)
    for i in range(8):
        a = 2 * math.pi * i / 8; pom(x, 'Ring1', (1.2 * math.cos(a), 1.2 * math.sin(a), 0.0), 0.16)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
