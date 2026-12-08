# TINKER - Encrypted components (rank 8, T1), seed Hacked (rank 7, T1).
# Idea: sunflower whose petals are cog teeth - organic sunflower first (big disc, seed spiral, green bracts, heart leaves),
# the cog is only in the petal outline and leaf serration. Pot = terracotta pot with a cog-tooth rim and seed stripes,
# stem = thick hairy sunflower stalk, bloom = big sunflower facing front with a cog-tooth petal ring + pointed back
# petals, leaves = heart-shaped leaves with cog serration, fruits = nodding mini sunflowers, frond = big leaf fan with
# a back sunflower, vines = curly tendril with small cog blossoms. Seed = striped sunflower seed with a spinning cog ring.
import math
from pbase import *

SUN, SUN2, DISC, DISC2, SEEDC, LEAF, LEAF2 = (1.0, 0.80, 0.12), (1.0, 0.56, 0.10), (0.40, 0.24, 0.12), (0.56, 0.34, 0.14), (0.16, 0.12, 0.10), (0.24, 0.56, 0.22), (0.44, 0.72, 0.28)
CLAY, CLAY2, SOILC = (0.80, 0.42, 0.25), (0.62, 0.30, 0.18), (0.20, 0.13, 0.10)
THEME = {
    'name': 'tinker',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': SUN, 'Body4': DISC, 'Dark': SOILC, 'Ring1': SUN2},
    'slot_colors': {
        'legs': {'Body': CLAY, 'Body2': CLAY2, 'Body3': SUN, 'Body4': SEEDC},
        'head': {'Body': SUN, 'Body2': SUN2, 'Body3': DISC, 'Body4': DISC2},
        'shoulders': {'Body': SUN, 'Body2': SUN2, 'Body3': DISC, 'Body4': LEAF},
        'reactor': {'Body': LEAF, 'Body2': LEAF2, 'Body3': SUN, 'Body4': DISC},
        'wings': {'Body': LEAF, 'Body2': LEAF2, 'Body3': SUN, 'Body4': DISC},
        'core': {'Body': SEEDC, 'Body2': (0.95, 0.93, 0.86), 'Body3': SUN, 'Body4': LEAF2},
    },
}
heart = lambda t: max(0.15, math.sin(math.pi * (0.32 + 0.66 * t))) ** 0.7


def sunflower(x, R, c, s, M=None, pet=B, pet2=B2, disc=B3, disc2=B4, back=B, n=12, glow=True, bract=None):
    """sunflower head in a local frame whose +Y is the facing direction; s = petal radius"""
    f = x.sub(M, c); rd = 0.52 * s
    f.cyl(disc, (0, 0.02, 0), rd, 0.2 * s / 1.0 + 0.02, n=12)
    f.cyl(disc2, (0, 0.16 * s, 0), rd * 0.62, 0.12, n=10)
    for i in range(14):                                                             # seed spiral
        t = (i + 1) / 14; a = i * 2.399; r = rd * 0.9 * math.sqrt(t)
        if r > rd * 0.6: f.bc(disc2 if i % 2 else DK, (r * math.cos(a), 0.13 * s + 0.02, r * math.sin(a)), (0.045 * s, 0.03, 0.045 * s))
    for i in range(n):                                                              # cog-tooth petals (front ring)
        a = 2 * math.pi * i / n; g = f.sub(Ry(-a))
        g.hull(pet, [(rd * 0.92, y, z) for y in (-0.03, 0.07) for z in (-0.2 * s, 0.2 * s)] + [(s * 0.9, y, z) for y in (-0.03, 0.07) for z in (-0.14 * s, 0.14 * s)] +
               [(s, 0.02, 0)])
    for i in range(n):                                                              # pointed petals behind, offset
        a = 2 * math.pi * (i + 0.5) / n; g = f.sub(Ry(-a))
        g.hull(pet2, [(rd * 0.8, y, z) for y in (-0.12, -0.05) for z in (-0.16 * s, 0.16 * s)] + [(s * 1.08, -0.1, 0), (s * 1.08, -0.06, 0)])
    if glow and R.at(1): f.ring(GL, (0, 0.06, 0), rd - 0.02, rd + 0.05, 0.06, n=12)
    f.cyl(bract or back, (0, -0.18, 0), rd * 1.05, 0.12, n=10)
    for i in range(8):
        a = 2 * math.pi * (i + 0.25) / 8; g = f.sub(Ry(-a))
        g.hull(bract or back, [(rd * 0.6, -0.16, z) for z in (-0.12 * s, 0.12 * s)] + [(rd * 0.6, -0.24, 0), (rd * 1.35, -0.2, 0)])
    return f


def serrate(x, k, yaw, base, L, W, rise, droop, n=7, roll=0.0, r0=0.0, th=0.1, rib=None):
    """heart leaf (vleaf) + cog-tooth serration blocks along both edges"""
    vleaf(x, k, yaw, base, L, W, rise=rise, droop=droop, th=th, n=n, r0=r0, shape=heart, rib=rib, roll=roll)
    f = x.sub(Ry(yaw) @ Rx(roll), base)
    for i in range(1, n - 1):
        tc = (i + 0.5) / n; w = W / 2 * heart(tc); y = rise * tc - droop * tc * tc; u = r0 + L * tc
        for sg in (-1, 1): f.b(k, u - 0.06, u + 0.06, y - th / 2, y + th / 2, sg * w - (0.0 if sg > 0 else 0.1), sg * w + (0.1 if sg > 0 else 0.0))


def legs(x, R):                                   # POT: terracotta pot with cog-tooth rim + seed stripes
    prof = [(0.0, 0.98, B), (0.25, 1.06, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.34, rim_out=0.08, band=0.5, clumps=B3)
    for f in x.around(7, -84, 84): f.b(B2, 1.36, 1.45, RIM_Y - 0.3, RIM_Y - 0.04, -0.11, 0.11)   # cog teeth on the rim
    rr = lambda y: 1.06 + 0.24 * (y - 0.25) / 2.31
    for i, f in enumerate(x.around(5, -78, 78)):                                    # sunflower seeds (striped teardrops)
        y = 1.45; r = rr(y)
        f.hull(B4, [(r - 0.02, y - 0.38, 0), (r - 0.02, y + 0.38, 0)] + [(r + 0.06, y + dy, dz) for (dy, dz) in ((-0.2, -0.16), (-0.2, 0.16), (0.15, -0.12), (0.15, 0.12))])
        f.b(B3 if i % 2 else 'Body2', r + 0.04, r + 0.08, y - 0.18, y + 0.2, -0.025, 0.025)
    x.sub(Ry(-D(40))).ball(B3, (0.6, SOIL_Y + 0.08, 0.0), (0.12, 0.08, 0.12), n=6)
    for (px, pz) in ((0.55, 0.55), (0.9, -0.25), (0.35, -0.6)): x.bc(B4, (px, SOIL_Y + 0.03, pz), (0.06, 0.03, 0.04))


def torso(x, R):                                  # STEM: thick hairy sunflower stalk
    pts = [(0, 2.5, 0), (0.06, 3.5, 0.03), (-0.04, 4.6, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.34, kinds=(B, B2, B), n=8, collar=B2)
    for i in range(14):                                                             # hairs
        a = i * 2.2; y = 2.9 + 0.22 * i; r = 0.42 - 0.025 * (y - 2.5)
        x.bc(B2, (r * math.cos(a), y, r * math.sin(a)), 0.045)
    serrate(x, B2, D(-35), (0.3, 3.9, 0.1), 0.58, 0.5, 0.35, 0.3, n=5, r0=0.0, th=0.08, rib=B)
    serrate(x, B, D(150), (-0.3, 4.6, 0.05), 0.55, 0.46, 0.35, 0.3, n=5, r0=0.0, th=0.08, rib=B2)


def head(x, R):                                   # BLOOM: big sunflower facing front
    neck(x, R, B4)
    x.tube(B4, [(0, 6.2, 0), (0, 6.55, -0.05), (0, 6.9, -0.12)], 0.2, 0.18)
    sunflower(x, R, (0, 7.1, 0.0), 1.08, M=Rx(D(78)))


def arms(x, R):                                   # LEAVES: heart leaves with cog serration
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    serrate(x, B, D(-15), to, 1.7, 1.1, 0.3, 1.0, n=7, roll=D(35), rib=B2)
    serrate(x, B2, D(-60), (0.6, 5.5, 0.06), 1.05, 0.7, 0.3, 0.7, n=5, roll=D(25), rib=B)
    if R.at(1): x.bc(GL, (0.86, 5.62, 0.18), 0.05)


def shoulders(x, R):                              # FRUITS: nodding mini sunflowers
    to = twig(x, R, B4, to=(1.4, 6.65, 0.05))
    x.tube(B4, [to, (1.95, 6.78, 0.1), (2.4, 6.65, 0.12)], 0.07, 0.05)
    sunflower(x, R, (1.45, 6.1, 0.3), 0.44, M=Rx(D(45)), pet=B, pet2=B2, disc=B3, disc2=B3, back=B4, n=10)
    sunflower(x, R, (2.4, 6.15, 0.3), 0.36, M=Rx(D(50)) @ Rz(D(-10)), pet=B2, pet2=B, disc=B3, disc2=B3, back=B4, n=8)
    for p in ((1.4, 6.65, 0.05), (2.4, 6.65, 0.12)): x.st(B4, p, (p[0], p[1] - 0.45, p[2] + 0.12), 0.08)


def reactor(x, R):                                # FROND: big leaf fan + back sunflower
    b = frond_mount(x, R, B4)
    for (ang, L, k) in ((90, 1.7, B), (62, 1.45, B2), (118, 1.45, B2), (40, 1.1, B), (140, 1.1, B)):
        vleaf(x, k, 0, (0, b[1] - 0.1, -1.12), L, 0.8, rise=0.0, droop=0.1, th=0.1, n=6, r0=0.1, rib=B2 if k == B else B, shape=heart,
              M=Rz(D(ang)) @ Rx(D(90)))
    sunflower(x, R, (0, 6.25, -1.32), 0.62, M=Rx(D(90)), pet=B3, pet2=B3, disc=B4, disc2=B4, back=B, n=10)


def wings(x, R):                                  # VINES: curly tendril with small cog blossoms
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.3), (2.2, 6.75, -1.5), (2.9, 6.6, -1.65)], 0.1, 0.06)
    c = (3.05, 6.25, -1.7); q = [(2.9, 6.6, -1.65)]                                  # spring curl
    for i in range(14):
        t = i / 13; a = math.pi / 2 - t * 2 * math.pi * 1.4; r = 0.34 * (1 - 0.6 * t)
        q.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] - 0.1 * t))
    x.chain(B2, q, 0.06, 0.045)
    x.tube(B, [s, (1.25, 5.35, -1.4), (1.95, 4.95, -1.7), (2.5, 4.8, -1.85)], 0.08, 0.05)
    for (p, sz) in (((2.2, 6.88, -1.55), 0.3), ((2.55, 4.85, -1.95), 0.28), ((1.4, 6.5, -1.35), 0.22)):
        sunflower(x, R, p, sz, M=Rx(D(80)), pet=B3, pet2=B3, disc=B4, disc2=B4, back=B, n=8, glow=False)
    for (p, yaw) in (((1.8, 6.6, -1.4), 50), ((1.6, 5.15, -1.5), -40)):
        serrate(x, B2, D(yaw), p, 0.6, 0.42, 0.3, 0.2, n=4, r0=0.03, th=0.07)
    if R.at(1): x.bc(GL, q[-1], 0.05)


def core(x, R):                                   # SEED: striped sunflower seed + spinning cog ring (Ring1)
    seed_base(x, R, DK)
    x.hull(B, [(0, 1.25, 0), (0, -1.05, 0)] + [(0.62 * math.cos(a), -0.15, 0.4 * math.sin(a)) for a in [2 * math.pi * i / 10 for i in range(10)]] +
           [(0.45 * math.cos(a), 0.55, 0.28 * math.sin(a)) for a in [2 * math.pi * i / 10 for i in range(10)]])
    for sx in (-0.22, 0.22):                                                        # white stripes (front)
        x.st(B2, (sx * 0.7, 0.95, 0.12), (sx * 1.3, 0.2, 0.36), 0.09, 0.06, up=(0, 0, 1))
        x.st(B2, (sx * 1.3, 0.2, 0.36), (sx * 1.0, -0.6, 0.3), 0.09, 0.06, up=(0, 0, 1))
    if R.at(1): x.st(GL, (0, 0.9, 0.2), (0, -0.7, 0.38), 0.07, 0.05, up=(0, 0, 1))
    n = 20
    for i in range(n):                                                              # cog ring in the XY plane
        t0 = 2 * math.pi * i / n; t1 = 2 * math.pi * (i + 1) / n; r = 1.12
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0) - 0.05, 0), (r * math.cos(t1), r * math.sin(t1) - 0.05, 0), 0.1, 0.12, up=(0, 0, 1))
        if i % 2 == 0: x.st('Ring1', ((r + 0.02) * math.cos(t0 + 0.15), (r + 0.02) * math.sin(t0 + 0.15) - 0.05, 0), ((r + 0.2) * math.cos(t0 + 0.15), (r + 0.2) * math.sin(t0 + 0.15) - 0.05, 0), 0.14, 0.12, up=(0, 0, 1))
    vleaf(x, B4, D(-30), (0, 1.2, 0), 0.4, 0.26, rise=0.3, droop=0.1, th=0.06, n=3, r0=0.0, pitch=D(30), shape=heart)
