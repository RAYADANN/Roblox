# RONIN - Blackout components (rank 25, the highest rarity, T3), seed Blackout (T3). Blackout trio with kunai / kaboom:
# dark body + ONE accent (gold here; kunai = red, kaboom = orange) + white / neon highlights.
# Idea: SAMURAI BONSAI WITH A KASA-HAT BLOOM (plant first: a gnarled, cloud-pruned black pine bonsai whose flower is a
# wide conical kasa straw hat). Pot = charcoal bonsai pot with a twisted gold shimenawa rope, white shide zigzags, gold
# mon crest and raked white gravel; stem = gnarled bark trunk with gold kintsugi cracks (glowing T1); bloom = wide
# stepped kasa hat with gold ribs, rim and knob over a dark bud with two glowing eye slits ("the ronin under the hat"),
# white hat cords with gold beads, white petal halo + orbits (T3); leaves = cloud-pruned pine pads on a gold-veined
# branch; fruits = hanging dark pine cones with gold scale tips; frond = white full moon with a gold ring and pine
# silhouettes; vines = wind-swept pine branches with white shide streamers. Seed = dark seed under a mini kasa with
# glowing eyes + spinning gold / white petal ring.
import math
from mathutils import Vector, Matrix
from pbase import *

CHAR, GOLD, WHITE, PINE, BARK, STONE, PINE2, CONE = (0.16, 0.16, 0.20), (1.0, 0.74, 0.20), (0.96, 0.95, 0.92), (0.10, 0.32, 0.28), \
    (0.24, 0.15, 0.12), (0.32, 0.32, 0.36), (0.18, 0.48, 0.40), (0.30, 0.18, 0.12)
THEME = {
    'name': 'ronin',
    'colors': {'Body': CHAR, 'Body2': GOLD, 'Body3': WHITE, 'Body4': PINE, 'Dark': (0.05, 0.05, 0.07),
               'Ring1': GOLD, 'Ring2': WHITE},
    'slot_colors': {
        'legs': {'Body': CHAR, 'Body2': GOLD, 'Body3': WHITE, 'Body4': STONE},
        'torso': {'Body': BARK, 'Body2': GOLD, 'Body3': WHITE, 'Body4': PINE},
        'arms': {'Body': PINE, 'Body2': GOLD, 'Body3': PINE2, 'Body4': BARK},
        'shoulders': {'Body': CONE, 'Body2': GOLD, 'Body3': WHITE, 'Body4': PINE},
        'reactor': {'Body': WHITE, 'Body2': GOLD, 'Body3': PINE, 'Body4': BARK},
        'wings': {'Body': BARK, 'Body2': GOLD, 'Body3': WHITE, 'Body4': PINE},
        'core': {'Body': CHAR, 'Body2': GOLD, 'Body3': WHITE, 'Body4': BARK},
    },
}


def kasa(x, c, R_, H, k=B, rib=B2, rim=B2, knob=B2, steps=5, ribs=10, glow=None):
    """stepped conical kasa hat: brim radius R_ at c, apex c + H; gold radial ribs, rim and knob"""
    for i in range(steps):
        t0, t1 = i / steps, (i + 1) / steps
        x.cyl(k, (c[0], c[1] + H * (t0 + t1) / 2 * 0.92, c[2]), R_ * (1 - t0) + 0.02, H * 0.92 / steps, n=16, r2=R_ * (1 - t1) + 0.02)
    for i in range(ribs):
        a = 2 * math.pi * i / ribs + 0.1; d = Vector((math.cos(a), 0, math.sin(a)))
        p0 = Vector(c) + d * (R_ * 0.98) + Vector((0, 0.02, 0)); p1 = Vector(c) + d * 0.12 + Vector((0, H * 0.9, 0))
        n_ = Vector((d.x * H, R_, d.z * H)).normalized()
        x.st(rib, tuple(p0 + n_ * 0.04), tuple(p1 + n_ * 0.04), 0.06, 0.05, up=tuple(n_))
    torus(x, glow or rim, (c[0], c[1] - 0.02, c[2]), R_, 0.06, n=20, m=4)
    x.cyl(knob, (c[0], c[1] + H * 0.95, c[2]), 0.13, 0.16, n=8, r2=0.06)


def pad(x, c, r, k=B, k2=B3, needle=None, glow=None, n=8):
    """cloud-pruned pine pad: flattened layered puffs + needle tufts on the rim"""
    puff(x, k, c, r, ry=r * 0.36, n=n)
    puff(x, k2, (c[0] + r * 0.12, c[1] + r * 0.2, c[2] + r * 0.05), r * 0.68, ry=r * 0.3, n=n)
    for i in range(7):
        a = 2 * math.pi * i / 7 + c[0]
        p = Vector((c[0] + r * 0.92 * math.cos(a), c[1] - r * 0.05, c[2] + r * 0.92 * math.sin(a)))
        d = Vector((math.cos(a), -0.25, math.sin(a)))
        x.shard((glow if (glow and i % 3 == 0) else (needle or k)), tuple(p), tuple(p + d * r * 0.35), r * 0.1, n=4, tip=0.4)


def legs(x, R):                                   # POT: charcoal bonsai pot, gold rope, white shide, mon, gravel
    prof = [(0.0, 1.12, B), (0.22, 1.2, B), (0.32, 1.12, B), (1.7, 1.26, B), (2.56, 1.36, B)]
    x.hcyl(DK, 0.0, 0.22, 1.0, 1.0, 8)
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.2, rim_out=0.08, band=0.6, clumps=B4)
    for i in range(14):                                                       # twisted gold shimenawa rope
        a = D(-90 + 180 * (i + 0.5) / 14)
        p = (1.33 * math.cos(a), 2.05, 1.33 * math.sin(a))
        x.sub(Ry(-a) @ Rx(D(35 if i % 2 else -35)), p).b(B2, -0.08, 0.08, -0.11, 0.11, -0.1, 0.1)
    for f in x.around(3, -60, 60):                                            # white shide zigzags
        for j in range(3):
            y = 1.9 - 0.2 * j; z = 0.06 * (1 if j % 2 else -1)
            f.st(B3, (1.36, y, z - 0.08), (1.38, y - 0.2, z + 0.08), 0.1, 0.03, up=(1, 0, 0))
    f = x.sub(Ry(-D(40)))                                                     # gold mon crest
    m = f.sub(Rz(D(90)) @ Rx(D(0)), (1.3, 1.05, 0))
    m.ring(B2, (0, 0, 0), 0.15, 0.25, 0.08, n=8)
    m.cyl(GL if R.at(1) else B3, (0, 0, 0), 0.1, 0.09, n=6)
    for j in range(3):                                                        # raked gravel lines
        x.hring(B3, SOIL_Y - 0.01, SOIL_Y + 0.035, 0.45 + 0.22 * j, 0.5 + 0.22 * j, 8)
    puff(x, B4, (0.75, SOIL_Y + 0.05, -0.55), 0.18, ry=0.12, n=6)


def torso(x, R):                                  # STEM: gnarled bark trunk with gold kintsugi cracks
    pts = [(0, 2.5, 0), (0.28, 3.3, 0.05), (-0.25, 4.3, 0.0), (0.18, 5.2, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.3, kinds=(B, B), n=8, collar=B2, veins=False)
    for i in range(3):                                                        # surface roots
        a = D(90 + 120 * i + 20); d = Vector((math.cos(a), 0, math.sin(a)))
        x.shard(B, tuple(d * 0.25 + Vector((0, SOIL_Y + 0.15, 0))), tuple(d * 0.85 + Vector((0, SOIL_Y - 0.05, 0))), 0.14, n=5, tip=0.3)
    c = crv(pts, 12)
    q = [tuple(c[i] + Vector((0.08 * math.sin(i * 1.7), 0, 0.36 + 0.03 * (i % 2)))) for i in range(1, 12)]
    x.chain(B2, q, 0.045, 0.045, step=0.07)                                   # kintsugi crack (front)
    if R.at(1):
        for i in (3, 6, 9): x.ball(GL, q[i - 1], 0.07, n=5)
    x.tube(B, [tuple(c[6]), (0.45, 4.75, -0.25), (0.55, 4.95, -0.35)], 0.13, 0.08)  # branch stub with a pad
    pad(x, (0.52, 5.02, -0.35), 0.28, B4, B4, needle=B4)


def head(x, R):                                   # BLOOM: kasa hat over a dark bud with glowing eye slits
    neck(x, R, B)
    puff(x, DK, (0, 6.75, 0.0), 0.62, ry=0.55, n=10)                           # shadowed bud
    for sd in (1, -1):
        x.st(EY, (0.08 * sd, 6.86, 0.55), (0.34 * sd, 6.92, 0.47), 0.09, 0.06, up=(0, 1, 0.2))
        x.st(B3, (0.9 * sd, 7.12, 0.25), (0.75 * sd, 6.45, 0.4), 0.06, 0.06)                 # hat cords
        x.ball(B2, (0.73 * sd, 6.38, 0.42), 0.1, n=6)
    petal_ring(x, (0, 6.32, 0), None, 6, 0.3, 0.55, 0.34, kinds=(B4,), th=0.06, cup=0.2, rot=0.0, seg=2, tip=0.3)
    kasa(x, (0, 7.12, 0), 1.92, 1.02, k=B, rib=B2, rim=B2, glow=GL if R.at(2) else None)
    if R.at(3):
        for i in range(8):                                                    # white petal halo over the hat
            a = 2 * math.pi * i / 8; p = Vector((0.5 * math.cos(a), 8.1, 0.5 * math.sin(a)))
            x.blade(B3 if i % 2 else AC, tuple(p - Vector((-math.sin(a), 0, math.cos(a))) * 0.12), tuple(p + Vector((-math.sin(a), 0, math.cos(a))) * 0.12),
                    0.12, th=0.04, up=(0, 1, 0), mid=0.5)
        orbit(x, (0, 7.0, 0), 1.98, 14, M=Rx(D(10)), kinds=(GL, B3, AC, B2), size=0.085, shard=True)
        orbit(x, (0, 6.6, 0.0), 1.2, 7, M=Rx(D(-8)), kinds=(B3, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: cloud-pruned pine pads on a gold-veined branch
    petiole(x, R, B4, to=(0.6, 5.45, 0.05))
    pts = [(0.6, 5.45, 0.05), (1.3, 5.2, 0.2), (1.9, 5.65, 0.25), (2.55, 5.3, 0.3)]
    x.tube(B4, pts, 0.12, 0.07)
    c = crv(pts, 8)
    x.chain(B2, [tuple(p + Vector((0, 0.1, 0.06))) for p in c[1:7]], 0.035, 0.035, step=0.07)
    for (p, r) in (((1.4, 5.5, 0.25), 0.55), ((2.45, 5.6, 0.35), 0.55), ((1.95, 4.65, 0.4), 0.42)):
        pad(x, p, r, B, B3, glow=GL if R.at(2) else None)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def pinecone(x, c, r, h, glow=None):
    """hanging pine cone (tip down from c): rows of scales with gold tips"""
    for i in range(5):
        t = (i + 0.5) / 5; y = c[1] - h * t; rr = r * math.sin(math.pi * (0.2 + 0.7 * (1 - t))) ** 0.7
        m = 7
        for q in range(m):
            a = 2 * math.pi * (q + 0.5 * (i % 2)) / m; d = Vector((math.cos(a), -0.5, math.sin(a))).normalized()
            p = Vector((c[0] + rr * 0.6 * math.cos(a), y, c[2] + rr * 0.6 * math.sin(a)))
            x.shard(B, tuple(p), tuple(p + d * rr * 0.6), rr * 0.32, n=4, tip=0.5)
            if q % 2 == i % 2: x.ball(glow if (glow and q == 0) else B2, tuple(p + d * rr * 0.55), 0.04, n=4)
    x.cyl(B, (c[0], c[1] - h * 0.5, c[2]), r * 0.45, h * 0.95, n=8, r2=r * 0.5)


def shoulders(x, R):                              # FRUITS: hanging dark pine cones with gold scale tips
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r, h) in (((1.3, 6.55, 0.0), 0.38, 0.95), ((2.45, 6.6, 0.05), 0.3, 0.75)):
        b = hang(x, B3, p, 0.15, 0.04)
        pinecone(x, b, r, h, glow=GL if R.at(2) else None)
    pad(x, (1.9, 6.75, 0.05), 0.22, B4, B4, needle=B4)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: white full moon with gold ring + pine silhouettes
    frond_mount(x, R, B4)
    f = x.sub(Rx(D(90)), (0, 5.4, -1.55))
    f.cyl(B, (0, 0, 0), 0.9, 0.1, n=16)
    torus(x, GL if R.at(2) else B2, (0, 5.4, -1.5), 0.9, 0.06, M=Rx(D(90)), n=20, m=4)
    for (p, r) in (((-0.85, 5.6, -1.4), 0.28), ((0.95, 5.65, -1.4), 0.23), ((0.55, 6.15, -1.38), 0.36)):   # crater spots
        x.sub(Rx(D(90)), (p[0] * 0.5, p[1], -1.49)).cyl(B3, (0, 0, 0), r * 0.5, 0.03, n=8)
    pts = [(0, 4.85, -1.2), (-0.45, 5.0, -1.35), (-0.75, 5.35, -1.35), (-0.95, 5.25, -1.35)]
    x.tube(B4, pts, 0.09, 0.05)
    for (p, r) in (((-0.55, 5.2, -1.3), 0.38), ((-0.15, 4.95, -1.25), 0.3), ((0.6, 4.6, -1.32), 0.3)):
        pad(x, p, r, B3, B3, needle=B3)
    if R.at(3): orbit(x, (0, 5.4, -1.62), 0.97, 8, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: wind-swept pine branches + white shide streamers
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (3.0, 6.75, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.6, -1.5), (2.9, 4.6, -1.6)])):
        x.tube(B, pts, 0.1, 0.05)
        c = crv(pts, 10)
        pad(x, tuple(c[-1] + Vector((0, 0.12, 0))), 0.42, B4, B4, needle=B4, glow=GL if R.at(2) else None)
        pad(x, tuple(c[5] + Vector((0, 0.14, 0))), 0.3, B4, B4, needle=B4)
        b = c[7]
        for i in range(3):                                                    # shide zigzag
            y = b[1] - 0.12 - 0.2 * i; z = b[2] + 0.06 * (1 if i % 2 else -1)
            x.st(B3, (b[0] - 0.08, y + 0.1, z), (b[0] + 0.08, y - 0.1, z + 0.02), 0.14, 0.03, up=(0, 0, 1))
        x.chain(B2, [tuple(c[2] + Vector((0, 0.08, 0.05))), tuple(c[5] + Vector((0, 0.08, 0.05)))], 0.035, 0.035, step=0.07)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: dark seed under a mini kasa + spinning petal ring
    seed_base(x, R, DK)
    lathe(x, B4, (0, -1.1, 0), [(0.0, 0.0), (0.25, 0.55), (0.8, 0.8), (1.3, 0.75), (1.6, 0.5)], n=12)
    for sd in (1, -1): x.st(EY, (0.08 * sd, 0.2, 0.74), (0.36 * sd, 0.26, 0.66), 0.1, 0.07, up=(0, 1, 0.2))
    kasa(x, (0, 0.5, 0), 1.25, 0.95, k=B, rib=B2, rim=B2, steps=4, ribs=8, glow=GL if R.at(1) else None)
    for i in range(8):                                                        # Ring1 gold / white petals, XY plane
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        p = d * 1.28
        x.blade('Ring1' if i % 2 else 'Ring2', tuple(p - tg * 0.16), tuple(p + tg * 0.16), 0.16, th=0.06, up=(0, 0, 1), mid=0.5)
    torus(x, 'Ring1', (0, 0, 0), 1.28, 0.03, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
