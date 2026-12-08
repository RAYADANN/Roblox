# pgen.py - Make a Plant GENERIC (non-themed) parts: the 92 robot generic ids (gpu/motherboard/cpu/ram/storage/psu/cooling).
# What new players roll first (Common..Legendary). A clear step BELOW the themed sets: simple readable plant shapes.
# Daniil's rules (from the robot std v2 line): (1) WHOLE part colour = rarity colour family, (2) every format suffix has its
# own shape. Detail grows with rank: Common clean, Uncommon + second piece / band, Rare + trims, Accent label, more pieces,
# Epic bigger + first glow (tier 1 chassis neon), Legendary crest / extra silhouette + tier 2 glow.
# Kinds per slot (see SLOTMAP): Body/Body2/Body3/Body4 = rarity family paints (fixed per item, in parts.json), Dark = soil,
# Accent = rarity tint (runtime), Glow = energy (Epic/Legendary only). Joints/envelopes = pbase header (same as themes).
import math
from pbase import *

# ---------------------------------------------------------------- rarity colour families (rank 0..4)
FAM = {
    0: dict(F=(0.50, 0.62, 0.44), F2=(0.72, 0.80, 0.60), F3=(0.33, 0.42, 0.29), P=(0.94, 0.92, 0.85), P2=(0.78, 0.79, 0.76),
            C=(0.98, 0.80, 0.34), PT=(0.62, 0.63, 0.66), PT2=(0.82, 0.82, 0.83)),                       # Common: sage + stone
    1: dict(F=(0.26, 0.66, 0.27), F2=(0.58, 0.88, 0.34), F3=(0.13, 0.42, 0.17), P=(0.80, 0.95, 0.30), P2=(0.97, 1.0, 0.72),
            C=(1.0, 0.80, 0.22), PT=(0.24, 0.56, 0.31), PT2=(0.50, 0.80, 0.44)),                        # Uncommon: fresh green
    2: dict(F=(0.16, 0.50, 0.82), F2=(0.44, 0.75, 1.0), F3=(0.08, 0.27, 0.56), P=(0.32, 0.80, 1.0), P2=(0.82, 0.94, 1.0),
            C=(1.0, 0.90, 0.40), PT=(0.18, 0.42, 0.80), PT2=(0.52, 0.74, 1.0)),                          # Rare: blue
    3: dict(F=(0.52, 0.28, 0.84), F2=(0.76, 0.56, 1.0), F3=(0.30, 0.13, 0.55), P=(0.98, 0.42, 0.88), P2=(1.0, 0.80, 0.98),
            C=(1.0, 0.86, 0.36), PT=(0.44, 0.22, 0.74), PT2=(0.72, 0.52, 0.96)),                         # Epic: purple / magenta
    4: dict(F=(0.94, 0.68, 0.16), F2=(1.0, 0.87, 0.42), F3=(0.68, 0.40, 0.07), P=(1.0, 0.50, 0.14), P2=(1.0, 0.93, 0.62),
            C=(1.0, 0.98, 0.82), PT=(0.92, 0.64, 0.14), PT2=(1.0, 0.86, 0.46)),                          # Legendary: gold / orange
}
SOIL = (0.26, 0.19, 0.14)
GLOWC = {0: (0.75, 1.0, 0.6), 1: (0.75, 1.0, 0.6), 2: (0.55, 0.9, 1.0), 3: (0.88, 0.62, 1.0), 4: (1.0, 0.88, 0.45)}
SLOTMAP = {'legs': ('PT', 'PT2', 'PT3', 'F2'), 'torso': ('F', 'F2', 'F3', 'P'), 'head': ('P', 'P2', 'F', 'C'),
           'arms': ('F', 'F2', 'F3', 'P'), 'shoulders': ('P', 'P2', 'F', 'F3'), 'reactor': ('F', 'F2', 'F3', 'P'),
           'wings': ('F', 'F2', 'F3', 'P')}


def palette(rank, slot):
    f = dict(FAM[max(0, min(4, rank))]); f['PT3'] = tuple(round(c * 0.66, 4) for c in f['PT'])
    m = SLOTMAP[slot]
    return {'Body': f[m[0]], 'Body2': f[m[1]], 'Body3': f[m[2]], 'Body4': f[m[3]], 'Dark': SOIL}


class GR:
    """generic rarity: L = rank 0..4 (detail steps), t = chassis glow tier (Epic 1, Legendary 2; lower = none)"""
    def __init__(s, rank):
        s.rank = rank; s.L = max(0, min(4, rank)); s.t = (0, 0, 0, 1, 2)[s.L]
    def at(s, t): return s.t >= t
    def lv(s, n): return s.L >= n
    def pick(s, *v): return v[min(s.L, len(v) - 1)]


rnd = lambda t: max(0.22, math.sqrt(max(0.0, 1 - (2 * t - 0.9) ** 2)))
lance = lambda t: max(0.12, math.sin(math.pi * (0.08 + 0.9 * t)) ** 1.4)


def leaflet(f, k, yaw, y, L, W, roll=D(30), pitch=D(18), tipk=None):
    """small stem leaf on a radial frame f (from x.sub(Ry(a), (0, y, 0)))"""
    f.st(k, (0.22, y, 0), (0.42, y + 0.14, 0), 0.07)
    vleaf(f, k, yaw, (0.38, y + 0.12, 0), L, W, rise=0.2, droop=0.12, th=0.07, n=4, r0=0.02, pitch=pitch, roll=roll, tipk=tipk)


# ================================================================ POT (gpu / legs) - HALF pot at +X
def _rf(prof):
    return lambda y: next((r0 + (r1 - r0) * (y - y0) / max(1e-6, y1 - y0) for (y0, r0, _), (y1, r1, _) in zip(prof[:-1], prof[1:])
                           if y0 <= y <= y1), prof[-1][1])


def _pot_tiers(x, R, rf, ys, yl, ribs=(0.4, 2.0)):
    """shared rarity steps on a pot: L1 painted stripe, L2 Accent label + rim studs, L3 relief ribs, L4 crest leaves"""
    if R.lv(1): x.hring(B2, ys - 0.07, ys + 0.07, rf(ys) - 0.04, rf(ys) + 0.035, 12)
    if R.lv(2):
        for f in x.around(1, 58, 58):
            r = rf(yl); f.b(AC, r - 0.06, r + 0.06, yl - 0.2, yl + 0.2, -0.24, 0.24)
            f.b(B2, r + 0.03, r + 0.08, yl - 0.12, yl + 0.12, -0.15, 0.15)
        for f in x.around(4, -70, 70): f.bc(B3, (rf(2.55) + 0.12, 2.6, 0), (0.05, 0.06, 0.07))
    if R.lv(3):
        for f in x.around(4, -75, 30):
            y0, y1 = ribs; f.st(B3, (rf(y0) + 0.015, y0, 0), (rf(y1) + 0.015, y1, 0), 0.12, 0.1)
    if R.lv(4):
        for f in x.around(3, -60, 40):
            vleaf(f, B4, 0, (rf(1.5) + 0.03, 1.2, 0), 0.5, 0.36, rise=0.06, droop=0.0, th=0.06, n=4, r0=0.0,
                  M=Matrix(((0, 1, 0), (1, 0, 0), (0, 0, -1))))


def pot_std(x, R):                                   # classic clay flower pot + saucer
    prof = [(0.16, 0.86, B), (2.30, 1.2, B)]
    x.hcyl(B3, 0.0, 0.16, 1.0, 1.08)
    x.hring(B2, 0.06, 0.2, 0.96, 1.14)
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.52, rim_out=0.12, band=1.2, clumps=B4)
    _pot_tiers(x, R, _rf(prof), 0.9, 1.6)


def pot_compact(x, R):                               # squat round bowl on stubby feet
    prof = [(0.75, 0.55, B), (1.05, 1.0, B), (1.45, 1.28, B), (1.95, 1.34, B), (2.30, 1.24, B)]
    x.hcyl(B3, 0.55, 0.8, 0.4, 0.58)
    for f in x.around(2, -55, 55):
        f.taper(B3, (0.55, 0.85, 0), (0.92, 0.1, 0), 0.34, 0.26)
        f.b(B3, 0.78, 1.12, 0.0, 0.14, -0.2, 0.2)
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.5, rim_out=0.1, band=1.6, clumps=B4)
    for f in x.around(5, -80, 80): f.bc(B2, (1.33, 1.95, 0), (0.06, 0.08, 0.08))
    _pot_tiers(x, R, _rf(prof), 1.3, 1.62, ribs=(1.05, 2.2))


def pot_dual(x, R):                                  # two-tier stacked pot (wide base tier + upper tier)
    prof = [(0.1, 1.06, B), (1.15, 1.30, B), (1.18, 0.96, B), (2.30, 1.14, B)]
    x.hcyl(B3, 0.0, 0.14, 0.95, 1.12)
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.5, rim_out=0.12, band=1.75, clumps=B4)
    x.hring(B2, 1.08, 1.26, 1.22, 1.40)
    rf = _rf(prof)
    for f in x.around(6, -82, 82): f.st(B3, (rf(0.2) + 0.02, 0.2, 0), (rf(1.0) + 0.02, 1.0, 0), 0.12, 0.1)
    _pot_tiers(x, R, rf, 1.5, 1.85, ribs=(1.35, 2.1))


def pot_blower(x, R):                                # woven wicker basket on a ring stand
    prof = [(0.30, 0.6, B), (0.55, 0.98, B), (0.95, 1.2, B), (1.6, 1.3, B), (2.30, 1.3, B)]
    x.hcyl(B3, 0.0, 0.34, 0.5, 0.56)
    pot(x, R, prof, rim=B3, soil=DK, rim_h=0.5, rim_out=0.1, band=1.95, clumps=B4)
    rf = _rf(prof)
    for j, y in enumerate((0.78, 1.12, 1.46, 1.8, 2.14)):
        off = 8 if j % 2 else -6
        for i, f in enumerate(x.around(6, -84 + off, 84 + off)):
            r = rf(y); f.b(B2 if (i + j) % 2 else B3, r - 0.04, r + 0.06 + 0.01 * (j % 2), y - 0.13, y + 0.13, -0.16, 0.16)
    for i, f in enumerate(x.around(7, -84, 84)):         # braided rim
        f.st(B2 if i % 2 else B3, (1.33, 2.54, -0.16), (1.33, 2.72, 0.16), 0.09, 0.09)
    x.tube(B3, [(1.26, 2.4, 0.0), (1.37, 2.3, 0.0), (1.37, 1.94, 0.0), (1.26, 1.84, 0.0)], 0.05, 0.05)   # side handle
    if R.lv(1): x.hring(B2, 1.96, 2.0, 1.28, 1.39, 12)
    if R.lv(2):
        for f in x.around(1, 58, 58): f.b(AC, 1.3, 1.4, 1.3, 1.6, -0.2, 0.2)


# ================================================================ STEM (motherboard / torso)
def stem_std(x, R):                                  # smooth green stalk with node rings + side leaves
    pts = [(0, 2.5, 0), (0.05, 3.4, 0.02), (-0.04, 4.5, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B, B2), collar=B3)
    for y in (3.5, 4.8): x.cyl(B2, (0, y, 0), 0.42, 0.1, n=8)
    leaflet(x.sub(Ry(0.6), (0, 0, 0)), B2, 0, 4.0, 0.45, 0.34)
    if R.lv(1): leaflet(x.sub(Ry(3.6), (0, 0, 0)), B2, 0, 5.15, 0.42, 0.32)
    if R.lv(2):
        leaflet(x.sub(Ry(2.0), (0, 0, 0)), B, 0, 3.2, 0.4, 0.3, tipk=AC)
        x.ball(B4, (0.0, 4.95, 0.36), 0.12, n=6)
        x.cyl(AC, (0, 4.15, 0), 0.4, 0.08, n=8)
    if R.lv(4):
        for a in (1.3, 4.4): leaflet(x.sub(Ry(a), (0, 0, 0)), B4, 0, 5.45, 0.38, 0.3, tipk=GL)


def stem_compact(x, R):                              # fat segmented succulent stalk with spines
    stem(x, R, [(0, 2.5, 0), (0, 4.2, 0), (0, 5.95, 0)], 0.34, 0.31, kinds=(B,), collar=B3)
    segs = [(2.62, 3.36), (3.4, 4.14), (4.18, 4.92), (4.96, 5.72)]
    for i, (y0, y1) in enumerate(segs):
        r = 0.62 - 0.05 * i; ym = (y0 + y1) / 2
        x.cyl(B, (0, (y0 + ym) / 2, 0), r * 0.74, ym - y0, n=8, r2=r)
        x.cyl(B, (0, (ym + y1) / 2, 0), r, y1 - ym, n=8, r2=r * 0.74)
        x.cyl(B3, (0, y1 + 0.02, 0), r * 0.7, 0.07, n=8)
        for j in range(R.pick(3, 4, 5)):
            a = 2 * math.pi * j / R.pick(3, 4, 5) + 0.5 * i; ca, sa = math.cos(a), math.sin(a)
            x.shard(B2, (r * 0.92 * ca, ym, r * 0.92 * sa), ((r + 0.2) * ca, ym + 0.12, (r + 0.2) * sa), 0.05, n=4, tip=0.7)
    if R.lv(1):
        for i, (y0, y1) in enumerate(segs[:3]):
            r = 0.62 - 0.05 * i; x.cyl(B2, (0, (y0 + y1) / 2, 0), r + 0.015, 0.06, n=8)
    if R.lv(2):
        x.ball(B4, (0.36, 5.4, 0.3), 0.14, n=6); x.ball(AC, (-0.4, 4.6, 0.28), 0.1, n=6)


def stem_extended(x, R):                             # woody trunk with bark strips, roots and branch stubs
    pts = [(0, 2.5, 0), (0.03, 3.4, 0.02), (-0.02, 4.4, 0.0), (0.0, 5.95, 0)]
    stem(x, R, pts, 0.44, 0.33, kinds=(B3,), collar=B3, flare=B3)
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.25; ca, sa = math.cos(a), math.sin(a)
        r0, r1 = 0.44 + 0.02, 0.36 + 0.02
        x.st(DK, (r0 * ca, 2.75 + 0.1 * (i % 2), r0 * sa), (r1 * ca, 5.4 - 0.2 * (i % 3), r1 * sa), 0.08, 0.07)
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.7; ca, sa = math.cos(a), math.sin(a)
        x.taper(B3, (0.3 * ca, 2.78, 0.3 * sa), (0.86 * ca, 2.6, 0.86 * sa), 0.24, 0.08)
    for (a, y) in ((0.4, 4.2), (3.5, 4.9)) + (((2.0, 3.6),) if R.lv(1) else ()):
        f = x.sub(Ry(a), (0, y, 0))
        f.taper(B3, (0.3, 0, 0), (0.66, 0.32, 0), 0.18, 0.1)
        vleaf(f, B, 0, (0.62, 0.3, 0), 0.32, 0.3, rise=0.3, droop=0.05, th=0.07, n=3, r0=0.0, pitch=D(40), shape=rnd)
        vleaf(f, B2, D(70), (0.62, 0.3, 0), 0.26, 0.24, rise=0.25, droop=0.05, th=0.06, n=3, r0=0.0, pitch=D(50), shape=rnd)
    if R.lv(2):
        x.cyl(B, (0, 5.55, 0), 0.4, 0.1, n=8)
        x.bc(AC, (0.0, 3.2, 0.46), (0.1, 0.12, 0.04))
    if R.lv(3):
        for (a, y) in ((1.2, 5.3), (4.6, 3.9)):
            f = x.sub(Ry(a), (0, y, 0)); f.ball(B4, (0.5, 0.05, 0), 0.13, n=6)


def stem_mini(x, R):                                 # two slender stalks braided together
    x.cyl(B, (0, SOIL_Y + 0.04, 0), 0.42, 0.2, n=8)
    for s_, k in ((0.0, B), (math.pi, B2)):
        pts = [(0.17 * math.cos(s_ + 1.8 * t), 2.55 + 2.5 * t, 0.17 * math.sin(s_ + 1.8 * t)) for t in [i / 12 for i in range(13)]]
        x.tube(k, pts, 0.14, 0.12, seg=12)
    x.cyl(B, (0, 5.45, 0), 0.33, 1.0, n=8, r2=0.32)
    x.cyl(B3, (0, 4.98, 0), 0.38, 0.12, n=8)
    x.cyl(B3, (0, COLLAR_Y, 0), 0.40, 0.22, n=8)
    leaflet(x.sub(Ry(0.9), (0, 0, 0)), B2, 0, 5.3, 0.4, 0.3)
    leaflet(x.sub(Ry(4.0), (0, 0, 0)), B, 0, 3.6, 0.36, 0.28)


# ================================================================ BLOOM (cpu / head)  Body = petal, B3 = green, B4 = centre
def bloom_std(x, R):                                 # daisy: flat petal ring facing front
    neck(x, R, B3)
    x.tube(B3, [(0, 6.1, 0), (0, 6.45, 0.06), (0, 6.8, 0.16)], 0.16, 0.14)
    c = (0, 7.07, 0.24); M = Rx(D(55)); n = R.pick(10, 12, 12, 14, 14); L = 0.86 + 0.03 * R.L
    f = petal_ring(x, c, M, n, 0.34, L, 0.36, kinds=(B,), th=0.1, cup=0.1, seg=3, base=0.5, mid=0.55, tip=0.5)
    f.cyl(B3, (0, -0.1, 0), 0.38, 0.12, n=8)
    if R.lv(1): petal_ring(x, c, M, n, 0.3, L * 0.72, 0.3, kinds=(B2,), th=0.1, cup=0.2, seg=2, base=0.5, mid=0.55, tip=0.5,
                           lift=0.1, rot=math.pi / n)
    f.cyl(B4, (0, 0.12, 0), 0.4, 0.22, n=10)
    f.cyl(B4, (0, 0.28, 0), 0.28, 0.12, n=10)
    if R.lv(2):
        for i in range(8):
            a = 2 * math.pi * i / 8; f.bc(AC if i % 2 else DK, (0.33 * math.cos(a), 0.25, 0.33 * math.sin(a)), 0.045)
    if R.at(1): f.cyl(GL, (0, 0.37, 0), 0.13, 0.06, n=8)
    if R.lv(4):
        petal_ring(x, c, M, n, 0.36, L * 0.94, 0.22, kinds=(B4,), th=0.08, cup=-0.05, seg=2, base=0.4, mid=0.5, tip=0.2,
                   lift=-0.09, rot=math.pi / n)
    for sg in (1, -1):
        vleaf(x, B3, 0 if sg > 0 else math.pi, (0, 6.25, 0.04), 0.75, 0.4, rise=0.35, droop=0.3, th=0.08, n=4, r0=0.12,
              roll=sg * D(40), rib=B4 if R.lv(3) else None)


def bloom_apu(x, R):                                 # tulip: upright cup of 3 + 3 petals
    neck(x, R, B3)
    x.tube(B3, [(0, 6.1, 0), (0, 6.36, 0)], 0.16, 0.15)
    x.cyl(B3, (0, 6.42, 0), 0.2, 0.16, n=8, r2=0.3)
    H = 1.3 + 0.06 * R.L
    for (r, y, off, k, lean, W) in ((0.18, 6.42, 0, B, 0.34, 0.95), (0.1, 6.5, 60, B2, 0.2, 0.85)):
        for i in range(3):
            a = D(90 + 120 * i + off)
            f = x.sub(Ry(-a), (r * math.cos(a), y, r * math.sin(a)))
            cup_petal(f, k, H if k == B else H * 0.94, W, lean, n=6, th=0.12, tipk=(AC if (R.lv(2) and k == B) else None))
    if R.lv(1):
        for i in range(3):
            a = D(150 + 120 * i); x.st(B4, (0.05 * math.cos(a), 6.6, 0.05 * math.sin(a)), (0.2 * math.cos(a), 7.35, 0.2 * math.sin(a)), 0.06)
    if R.at(1): x.cyl(GL, (0, 7.45, 0), 0.1, 0.18, n=6)
    for sg in (1, -1):
        vleaf(x, B3, 0 if sg > 0 else math.pi, (0, 6.2, 0.05), 0.95, 0.42, rise=0.55, droop=0.3, th=0.08, n=5, r0=0.1,
              roll=sg * D(50), shape=lance, rib=(B4 if R.lv(3) else None))
    if R.lv(4):
        for sg in (1, -1):
            vleaf(x, B4, D(90) if sg > 0 else D(-90), (0, 6.22, 0.0), 0.7, 0.34, rise=0.5, droop=0.25, th=0.07, n=4, r0=0.1, shape=lance)


def bloom_oem(x, R):                                 # campanula: arching stalk with three hanging bells
    neck(x, R, B3)
    x.tube(B3, [(0, 6.1, 0), (0.04, 6.8, 0.05), (0, 7.55, 0.02), (-0.35, 7.9, 0.06), (-0.75, 7.82, 0.12)], 0.13, 0.07)
    x.tube(B3, [(0.03, 7.25, 0.04), (0.35, 7.55, 0.16), (0.58, 7.5, 0.26)], 0.06, 0.05)
    x.tube(B3, [(0.02, 6.75, 0.05), (-0.3, 6.95, 0.25), (-0.4, 7.0, 0.38)], 0.06, 0.05)
    bell(x, (0.58, 7.42, 0.26), Rz(D(-18)), 0.36, 0.62, k=B, k2=B2, clap=B4)
    bell(x, (-0.78, 7.72, 0.12), Rz(D(22)), 0.34, 0.56, k=B, k2=B2, clap=B4)
    bell(x, (-0.42, 6.92, 0.4), Rx(D(-15)), 0.3, 0.5, k=B, k2=B2, clap=B4)
    for sg in (1, -1):
        heart(x, B3, (0.0, 6.2, 0.02), 0.7, 0.55, Ry(0 if sg > 0 else math.pi) @ Rz(D(18)) @ Rx(D(sg * 35)), rise=0.2, droop=0.35, th=0.08, n=5)


def bloom_pga(x, R):                                 # star flower: pointed 5-petal star with stamens
    neck(x, R, B3)
    x.tube(B3, [(0, 6.1, 0), (0, 6.45, 0.06), (0, 6.72, 0.12)], 0.15, 0.13)
    c = (0, 6.9, 0.15); M = Rx(D(30))
    f = petal_ring(x, c, M, 5, 0.18, 1.02 + 0.04 * R.L, 0.52, kinds=(B,), th=0.1, cup=0.35, seg=3, base=0.35, mid=0.38, tip=0.03,
                   rot=D(-90), rib=(B2 if R.lv(1) else None))
    petal_ring(x, c, M, 5, 0.15, 0.66, 0.34, kinds=(B2,), th=0.1, cup=0.5, seg=2, base=0.4, mid=0.4, tip=0.05,
               rot=D(-90) + math.pi / 5, lift=0.07)
    f.cyl(B3, (0, -0.08, 0), 0.26, 0.16, n=6)
    f.cyl(B4, (0, 0.14, 0), 0.16, 0.2, n=6)
    for i in range(5):
        a = D(-90) + 2 * math.pi * (i + 0.5) / 5; ca, sa = math.cos(a), math.sin(a)
        f.st(B4, (0.06 * ca, 0.18, 0.06 * sa), (0.32 * ca, 0.62, 0.32 * sa), 0.04)
        f.bc(AC if R.lv(2) else DK, (0.33 * ca, 0.64, 0.33 * sa), 0.055)
    for sg in (1, -1):
        vleaf(x, B3, 0 if sg > 0 else math.pi, (0, 6.3, 0.05), 0.8, 0.36, rise=0.3, droop=0.35, th=0.08, n=4, r0=0.12,
              roll=sg * D(40), shape=lance)


# ================================================================ LEAVES (ram / arms)  +X side
def leaves_std(x, R):                                # big oval drooping leaf (+ second leaf)
    s = 1 + 0.05 * R.L
    to = petiole(x, R, B, to=(1.0, 5.6, 0.06))
    vleaf(x, B, D(-8), to, 1.62 * s, 1.12 * s, rise=0.35, droop=1.5, th=0.13, n=8, r0=0.05, rib=(GL if R.at(2) else B2),
          roll=D(28), tipk=(AC if R.lv(2) else None))
    if R.lv(1): vleaf(x, B2, D(-55), (0.55, 5.45, 0.05), 1.05, 0.7, rise=0.3, droop=0.9, th=0.1, n=6, r0=0.05, rib=B, roll=D(25))
    if R.lv(4): vleaf(x, B2, D(45), (0.6, 5.5, -0.05), 0.95, 0.62, rise=0.65, droop=0.6, th=0.1, n=6, r0=0.05, rib=B3, roll=D(20),
                      tipk=GL)


def leaves_low(x, R):                                # wide round leaves held flat and low
    to = petiole(x, R, B, to=(0.95, 5.25, 0.1))
    vleaf(x, B, D(-5), to, 1.5, 1.42, rise=0.05, droop=0.4, th=0.12, n=7, r0=0.05, rib=B2, shape=rnd, roll=D(14))
    vleaf(x, B2, D(-48), (0.6, 5.3, 0.05), 0.9, 0.84, rise=0.05, droop=0.3, th=0.1, n=5, r0=0.05, rib=B, shape=rnd, roll=D(12))
    if R.lv(1): vleaf(x, B3, D(40), (0.6, 5.32, -0.05), 0.8, 0.74, rise=0.05, droop=0.3, th=0.1, n=5, r0=0.05, rib=B2, shape=rnd, roll=D(8))
    if R.lv(2):
        x.ball(AC, (1.9, 5.02, 0.18), 0.09, n=6); x.ball(B4, (2.3, 4.95, -0.05), 0.07, n=6)


def leaves_sodimm(x, R):                             # compound fern leaf: leaflets along a rachis
    to = petiole(x, R, B, to=(0.8, 5.55, 0.05))
    pts = [to, (1.45, 5.72, 0.12), (2.08, 5.5, 0.2), (2.6, 5.05, 0.25)]
    x.tube(B, pts, 0.07, 0.04)
    P = crv(pts, 9)
    for i in range(1, 9):
        p = P[i]; d = P[i + 1] - P[i - 1]; a0 = math.degrees(math.atan2(d.y, d.x)); sz = 1.0 - 0.06 * i
        for j, sg in enumerate((1, -1)):
            vleaf(x, B2 if (i + j) % 2 else B, 0, (p.x, p.y, p.z + 0.02 * sg), 0.5 * sz, 0.26 * sz, rise=0.0, droop=0.0, th=0.07, n=3,
                  r0=0.02, M=Rz(D(a0 + sg * 62)) @ Rx(D(90)))
    vleaf(x, B, 0, tuple(P[-1]), 0.45, 0.28, rise=0, droop=0, th=0.07, n=3, r0=0.0, M=Rz(D(-40)) @ Rx(D(90)))


def leaves_tall(x, R):                               # long sword blades fanning up and out
    petiole(x, R, B, to=(0.7, 5.55, 0.0))
    bl = [((0.62, 5.52, 0.06), (1.65, 6.58, 0.18), 0.5, B), ((0.66, 5.46, -0.04), (2.75, 6.05, 0.02), 0.52, B2),
          ((0.64, 5.4, 0.1), (2.85, 4.75, 0.24), 0.46, B)]
    if R.lv(1): bl.append(((0.6, 5.48, -0.12), (2.25, 6.5, -0.2), 0.42, B3))
    for (a, b, w, k) in bl:
        x.blade(k, a, b, w * (1 + 0.04 * R.L), th=0.08, up=(0, 0, 1), mid=0.45, base=0.35)
        if R.lv(2): x.blade(B4 if k != B2 else B, a, b, w * 0.22, th=0.11, up=(0, 0, 1), mid=0.45, base=0.6)
    if R.lv(3):
        for (a, b, w, k) in bl[:2]: x.bc(GL, tuple(Vector(b) + (Vector(a) - Vector(b)).normalized() * 0.22), (0.05, 0.05, 0.08))


# ================================================================ FRUITS (storage / shoulders)  Body = fruit, B3 = leaf, B4 = stalk
def fruits_card(x, R):                               # berry cluster
    to = twig(x, R, B4, to=(1.55, 6.5, 0.05))
    x.tube(B4, [to, (2.0, 6.55, 0.08), (2.4, 6.36, 0.12)], 0.05, 0.04)
    for (bx, by, bz, r) in ((1.5, 5.9, 0.1, 0.22), (1.78, 5.72, -0.06, 0.2), (2.05, 5.95, 0.16, 0.21), (2.38, 5.8, 0.02, 0.2), (1.92, 5.48, 0.12, 0.19)):
        x.st(B4, (bx, 6.46 if bx < 2.2 else 6.32, bz * 0.5), (bx, by + r * 0.9, bz), 0.04)
        x.ball(B, (bx, by, bz), r, n=6)
        x.bc(B2, (bx - 0.06, by + 0.07, bz + r * 0.9), 0.045)
    vleaf(x, B3, D(25), (2.0, 6.55, 0.08), 0.7, 0.42, rise=0.3, droop=0.12, th=0.08, n=4, r0=0.0, roll=D(20))


def _cherry(x, c, r):
    puff(x, B, c, r, ry=r * 0.9, n=10)
    x.cyl(B4, (c[0], c[1] + r * 0.86, c[2]), r * 0.22, 0.06, n=6)
    x.bc(B2, (c[0] - r * 0.35, c[1] + r * 0.3, c[2] + r * 0.84), (0.06, 0.08, 0.04))


def fruits_ext(x, R):                                # cherry pair on long joined stalks
    s = 1 + 0.06 * R.L
    to = twig(x, R, B4, to=(1.55, 6.7, 0.05)); r = 0.36 * s
    c1 = (1.42, 5.32, 0.2); c2 = (2.3, 5.48, -0.08)
    x.tube(B4, [to, (1.48, 6.2, 0.14), (c1[0], c1[1] + r * 0.9, c1[2])], 0.045, 0.04)
    x.tube(B4, [to, (1.98, 6.3, 0.0), (c2[0], c2[1] + r * 0.9, c2[2])], 0.045, 0.04)
    _cherry(x, c1, r); _cherry(x, c2, r)
    if R.lv(1):
        c3 = (1.95, 4.95, 0.28); x.tube(B4, [to, (1.75, 6.0, 0.2), (c3[0], c3[1] + r * 0.8, c3[2])], 0.04, 0.035); _cherry(x, c3, r * 0.85)
    vleaf(x, B3, D(20), to, 0.85, 0.44, rise=0.35, droop=0.15, th=0.08, n=5, r0=0.0, rib=B4, roll=D(25), tipk=(AC if R.lv(2) else None))


APPLE = [(-0.55, 0.0), (-0.5, 0.32), (-0.3, 0.56), (0.0, 0.62), (0.28, 0.6), (0.46, 0.42), (0.52, 0.16), (0.42, 0.0)]


def _apple(x, c, s):
    lathe(x, B, c, [(y * s, r * s) for (y, r) in APPLE], n=12)
    x.bc(B2, (c[0] - 0.22 * s, c[1] + 0.2 * s, c[2] + 0.52 * s), (0.08 * s, 0.11 * s, 0.05 * s))


def fruits_hdd(x, R):                                # one big apple with stalk and leaf
    s = 1 + 0.05 * R.L
    to = twig(x, R, B4, to=(1.72, 6.55, 0.05)); c = (2.0, 5.42, 0.1)
    x.tube(B4, [to, (1.95, 6.3, 0.08), (2.0, c[1] + 0.4 * s, 0.1)], 0.05, 0.045)
    _apple(x, c, s)
    vleaf(x, B3, D(-20), (1.96, 6.2, 0.08), 0.75, 0.42, rise=0.3, droop=0.1, th=0.08, n=4, r0=0.0, rib=B4, roll=D(30))
    if R.lv(2):
        x.tube(B4, [(1.4, 6.08, 0.0), (1.34, 5.9, -0.2)], 0.04, 0.04); _apple(x, (1.34, 5.5, -0.22), 0.55)
        x.bc(AC, (2.12, 5.78 + 0.1 * s, 0.4), (0.07, 0.07, 0.05))
    if R.at(1): x.ball(GL, (2.0, 5.45, 0.1 + 0.62 * s), 0.07, n=6)


def _pod(x, R, a, b, w, nseed):
    P = crv([a, ((a[0] + b[0]) / 2 + 0.15, (a[1] + b[1]) / 2 + 0.1, (a[2] + b[2]) / 2), b], 6)
    for i in range(6):
        t0, t1 = i / 6, (i + 1) / 6
        w0 = w * max(0.15, math.sin(math.pi * t0)); w1 = w * max(0.15, math.sin(math.pi * t1))
        q0, q1 = P[i], P[i + 1]
        x.taper(B, tuple(q0 + Vector((0, 0, -0.06))), tuple(q1 + Vector((0, 0, -0.06))), w0 * 1.25, w1 * 1.25, up=(0, 0, 1), t0=0.26, t1=0.26)
        x.taper(B2, tuple(q0 + Vector((0, 0.0, 0.08))), tuple(q1 + Vector((0, 0.0, 0.08))), w0 * 0.3, w1 * 0.3, up=(0, 0, 1), t0=0.1, t1=0.1)
        x.taper(B3, tuple(q0 + Vector((0, 0.02, -0.2))), tuple(q1 + Vector((0, 0.02, -0.2))), w0 * 0.7, w1 * 0.7, up=(0, 0, 1), t0=0.08, t1=0.08)
    for i in range(nseed):
        t = (i + 1) / (nseed + 1); q = crv([a, ((a[0] + b[0]) / 2 + 0.15, (a[1] + b[1]) / 2 + 0.1, (a[2] + b[2]) / 2), b], 20)[int(t * 20)]
        k = GL if ((R.at(2) and i % 2 == 0) or (R.at(1) and i == nseed // 2)) else B4
        puff(x, k, (q.x, q.y, q.z + 0.1), w * 0.3, n=8)


def fruits_m2(x, R):                                 # pea pods, open, with peas
    to = twig(x, R, B4, to=(1.45, 6.62, 0.05))
    x.tube(B4, [to, (1.5, 6.5, 0.08)], 0.05, 0.05)
    _pod(x, R, (1.5, 6.45, 0.1), (2.62, 4.7, 0.18), 0.5, 4)
    vleaf(x, B3, D(30), to, 0.8, 0.42, rise=0.35, droop=0.1, th=0.08, n=4, r0=0.0, rib=B4, roll=D(25))
    x.tube(B4, [to, (1.9, 6.75, 0.0), (2.3, 6.6, -0.1), (2.45, 6.85, -0.15)], 0.03, 0.025)
    if R.lv(4):
        x.tube(B4, [(1.8, 6.62, 0.0), (2.0, 6.5, -0.3)], 0.04, 0.04)
        _pod(x, R, (2.0, 6.5, -0.3), (2.7, 5.4, -0.45), 0.36, 3)


def fruits_ssd(x, R):                                # grape bunch (cone of berries)
    to = twig(x, R, B4, to=(1.75, 6.62, 0.05)); cx, cz = 2.0, 0.05
    x.tube(B4, [to, (2.0, 6.5, 0.05), (2.0, 6.25, 0.05)], 0.05, 0.05)
    rows = R.pick(5, 5, 6, 6)
    for j in range(rows):
        y = 6.12 - 0.26 * j; rr = max(0.0, 0.42 * (1 - j / rows) + 0.04)
        n = max(1, int(round(2 * math.pi * rr / 0.3))) if rr > 0.08 else 1
        for i in range(n):
            a = 2 * math.pi * i / n + 0.6 * j
            k = B2 if (i + j) % 4 == 0 else B
            if R.at(1) and (i + j) % 7 == 3: k = GL
            x.ball(k, (cx + rr * math.cos(a), y, cz + rr * math.sin(a) * 0.8), 0.17, n=6)
    lobed_leaf(x, B3, (1.85, 6.45, 0.1), Rz(D(30)) @ Rx(D(70)), 0.62, 0.4, lobes=3, spread=90, th=0.07, seg=3, droop=0.1)
    x.tube(B4, [(2.05, 6.4, 0.0), (2.4, 6.55, -0.1), (2.55, 6.35, -0.15), (2.4, 6.25, -0.15)], 0.03, 0.025)
    if R.lv(2): x.bc(AC, (2.0, 6.32, 0.05), (0.16, 0.05, 0.16))


# ================================================================ FROND (psu / reactor)  back fan
def frond_std(x, R):                                 # palm fan of oval leaves
    b = frond_mount(x, R, B3); s = 1 + 0.03 * R.L
    n = R.pick(5, 5, 6, 7, 7)
    fan(x, B, (0, b[1], -1.15), n, 1.5 * s, 0.62, 60, 120, rib=(GL if R.at(2) else B2), dz=-0.06, kinds=(B, B2),
        tipk=(AC if R.lv(2) else None))
    if R.at(1) and not R.at(2):
        for a in (75, 105): x.ball(GL, (1.3 * math.cos(D(a)), b[1] + 1.3 * math.sin(D(a)), -1.04), 0.07, n=6)
    if R.lv(4): fan(x, B4, (0, b[1], -1.05), 3, 0.9, 0.4, 70, 110, dz=-0.05)


def frond_modular(x, R):                             # three arched fern fronds
    b = frond_mount(x, R, B3); s = 1 + 0.04 * R.L
    for i, a in enumerate((68, 90, 112)):
        L = (1.7 if i != 1 else 1.85) * (1 + 0.02 * R.L)
        palm_frond(x, B if i != 1 else B2, (0, b[1], -1.15 - 0.08 * (i == 1)), Rz(D(a)) @ Rx(D(90)), L, 0.56, n=7, rise=0.15, droop=0.3,
                   th=0.07, rib=B3, tipk=(AC if R.lv(2) else (GL if R.at(1) else None)))
    if R.lv(3):
        for a in (58, 122): palm_frond(x, B2, (0, b[1] - 0.1, -1.05), Rz(D(a)) @ Rx(D(90)), 1.0, 0.4, n=4, rise=0.1, droop=0.2, th=0.06, rib=B3)
    if R.at(2): orbit(x, (0, 6.55, -1.3), 0.35, 5, Rx(D(80)), kinds=(GL, AC), size=0.06)


def frond_sfx(x, R):                                 # big upright heart leaf (shield)
    b = frond_mount(x, R, B3)
    heart(x, B, (0, b[1] - 0.1, -1.2), 1.85, 1.5, Rz(D(90)) @ Rx(D(90)), rise=0.15, droop=0.3, vein=B2, th=0.1, n=7)
    heart(x, B2, (0.05, b[1] - 0.2, -1.42), 1.25, 1.0, Rz(D(55)) @ Rx(D(90)), rise=0.1, droop=0.25, vein=B3, th=0.09, n=5)


def frond_short(x, R):                               # low tuft of grass blades
    b = frond_mount(x, R, B3, y=(4.35, 4.95)); s = 1 + 0.05 * R.L
    Ls = (1.1, 1.5, 1.25, 1.7, 1.35, 1.7, 1.25, 1.5, 1.1)
    for i in range(9):
        a = D(52 + 76 * i / 8); L = Ls[i] * s; z = -1.12 - 0.07 * (i % 3)
        x.blade(B if i % 2 else B2, (0.04 * math.cos(a), b[1], z), (L * math.cos(a), b[1] + L * math.sin(a), z), 0.24, th=0.06,
                up=(0, 0, 1), mid=0.22, base=0.9)
    if R.lv(1):
        for (a, L) in ((80, 1.9), (102, 1.75)):
            a = D(a); p = (L * math.cos(a) * s, b[1] + L * math.sin(a) * s, -1.36)
            x.st(B3, (0, b[1], -1.36), p, 0.05)
            x.ball(B4, (p[0], p[1] + 0.14, p[2]), (0.08, 0.2, 0.08), n=6)
    if R.lv(2): x.b(AC, -0.32, 0.32, b[1] - 0.06, b[1] + 0.06, -1.3, -1.0)


# ================================================================ VINES (cooling / wings)  +X side
def vines_stock(x, R):                               # curly tendril with round leaflets
    s0 = vine_root(x, R, B)
    pts = [s0, (1.35, 6.3, -1.25), (2.1, 6.6, -1.45), (2.75, 6.35, -1.55), (2.95, 5.8, -1.5), (2.65, 5.5, -1.45), (2.42, 5.75, -1.42)]
    x.tube(B, pts, 0.09, 0.05)
    for (p, yaw, L) in (((1.35, 6.3, -1.25), 40, 0.55), ((2.1, 6.6, -1.45), -60, 0.5), ((2.85, 6.05, -1.55), 10, 0.45)):
        vleaf(x, B2, D(yaw), p, L, 0.42, rise=0.3, droop=0.2, th=0.08, n=4, r0=0.03, shape=rnd, pitch=D(20), roll=D(30))
    if R.lv(1):
        x.tube(B3, [(1.35, 6.3, -1.25), (1.9, 5.7, -1.4), (2.2, 5.2, -1.5), (2.0, 4.95, -1.48), (1.85, 5.12, -1.46)], 0.06, 0.04)
        vleaf(x, B, D(30), (1.9, 5.7, -1.4), 0.45, 0.36, rise=0.2, droop=0.2, th=0.07, n=4, r0=0.03, shape=rnd, roll=D(30))


def vines_low(x, R):                                 # weeping vine: arc with hanging leafy strands
    s0 = vine_root(x, R, B)
    arc = [s0, (1.4, 6.25, -1.2), (2.2, 6.36, -1.4), (2.95, 6.0, -1.55)]
    x.tube(B, arc, 0.09, 0.06)
    strands = [((1.4, 6.22, -1.2), 1.6), ((2.2, 6.32, -1.4), 2.1), ((2.95, 5.98, -1.55), 1.85)]
    if R.lv(1): strands.append(((1.8, 6.3, -1.3), 1.25))
    for j, (tp, L) in enumerate(strands):
        q = [tp, (tp[0] + 0.08, tp[1] - L * 0.5, tp[2] - 0.05), (tp[0] - 0.02, tp[1] - L, tp[2])]
        x.tube(B3, q, 0.04, 0.035)
        P = crv(q, 8)
        for i in range(1, 9):
            p = P[i]; sg = 1 if i % 2 else -1
            vleaf(x, B2 if (i + j) % 2 else B, 0, (p.x, p.y, p.z), 0.34, 0.22, rise=0, droop=0, th=0.06, n=3, r0=0.02,
                  M=Rz(D(-90 + sg * 50)) @ Rx(D(90)))
        if R.lv(2): x.ball(AC if j % 2 else B4, (P[-1].x, P[-1].y - 0.08, P[-1].z), 0.08, n=6)


def vines_passive(x, R):                             # ivy arc with three-lobed ivy leaves
    s0 = vine_root(x, R, B3)
    pts = [s0, (1.3, 6.55, -1.3), (2.1, 6.85, -1.5), (2.8, 6.6, -1.7), (3.1, 6.0, -1.8)]
    x.tube(B3, pts, 0.08, 0.05)
    for (p, a, L, k) in (((1.3, 6.55, -1.3), 100, 0.62, B), ((1.75, 6.75, -1.4), -70, 0.5, B2), ((2.2, 6.85, -1.5), 95, 0.62, B),
                         ((2.55, 6.78, -1.6), -60, 0.52, B2), ((2.9, 6.45, -1.75), -20, 0.5, B), ((3.1, 6.0, -1.8), -95, 0.48, B2)):
        lobed_leaf(x, k, p, Rz(D(a)) @ Rx(D(90)), L, 0.42, lobes=3, spread=100, th=0.07, seg=3, droop=0.05, rib=B3)


def vines_aio(x, R):                                 # flowering vine: morning-glory trumpets
    s0 = vine_root(x, R, B)
    pts = [s0, (1.3, 6.4, -1.3), (2.05, 6.85, -1.5), (2.7, 6.65, -1.65), (2.95, 6.2, -1.75)]
    x.tube(B, pts, 0.09, 0.06)
    for (p, a) in (((1.3, 6.4, -1.3), -70), ((2.4, 6.8, -1.58), 80), ((2.75, 6.55, -1.68), -100)):
        heart(x, B2, p, 0.6, 0.5, Rz(D(a)) @ Rx(D(90)), rise=0.1, droop=0.2, vein=B3, th=0.08, n=5)
    fl = [((2.05, 6.88, -1.5), Rz(D(-20)) @ Rx(D(65)), 0.78, 0.5), ((2.95, 6.2, -1.75), Rz(D(-20)) @ Rx(D(70)), 0.66, 0.42)]
    if R.lv(4): fl.append(((1.55, 6.2, -1.32), Rz(D(30)) @ Rx(D(60)), 0.6, 0.4))
    for (c, M, L, r) in fl:
        trumpet(x, R, c, L, r, M=M, k=B4, k2=B4, cal=B3, gold=B2)
    if R.at(2): orbit(x, (2.1, 7.25, -1.2), 0.4, 6, Rx(D(20)), kinds=(GL, AC), size=0.05)


def vines_tower(x, R):                               # climber twining up a stake
    s0 = vine_root(x, R, B); px, pz = 2.1, -1.5
    x.st(DK, (px, 3.25, pz), (px, 7.6, pz), 0.12)
    x.cyl(B4 if R.lv(2) else DK, (px, 7.68, pz), 0.1, 0.16, n=6)
    x.tube(B, [s0, (1.35, 5.6, -1.2), (1.85, 5.2, -1.45)], 0.08, 0.07)
    turns = R.pick(2.0, 2.3, 2.6, 2.8); H = [5.2 + (7.45 - 5.2) * i / 24 for i in range(25)]
    hel = [(px + 0.2 * math.cos(math.pi + 2 * math.pi * turns * i / 24), H[i], pz + 0.2 * math.sin(math.pi + 2 * math.pi * turns * i / 24)) for i in range(25)]
    x.tube(B, hel, 0.07, 0.05, seg=24)
    for i in range(2, 25, 4 if not R.lv(1) else 3):
        a = math.pi + 2 * math.pi * turns * i / 24; p = hel[i]
        vleaf(x, B2 if i % 2 else B, -a, p, 0.42, 0.34, rise=0.15, droop=0.15, th=0.07, n=3, r0=0.04, shape=rnd, roll=D(20))
    if R.lv(2):
        for y in (4.2, 5.0): x.cyl(AC, (px, y, pz), 0.1, 0.08, n=6)
    if R.lv(2):
        for i in (8, 17):
            p = hel[i]; puff(x, B4, (p[0] + 0.12, p[1] + 0.05, p[2] + 0.15), 0.12, n=6)
    if R.at(1): x.ball(GL, (px, 7.82, pz), 0.08, n=6)


FN = {('legs', 'std'): pot_std, ('legs', 'compact'): pot_compact, ('legs', 'dual'): pot_dual, ('legs', 'blower'): pot_blower,
      ('torso', 'std'): stem_std, ('torso', 'compact'): stem_compact, ('torso', 'extended'): stem_extended, ('torso', 'mini'): stem_mini,
      ('head', 'std'): bloom_std, ('head', 'apu'): bloom_apu, ('head', 'oem'): bloom_oem, ('head', 'pga'): bloom_pga,
      ('arms', 'std'): leaves_std, ('arms', 'low'): leaves_low, ('arms', 'sodimm'): leaves_sodimm, ('arms', 'tall'): leaves_tall,
      ('shoulders', 'card'): fruits_card, ('shoulders', 'ext'): fruits_ext, ('shoulders', 'hdd'): fruits_hdd,
      ('shoulders', 'm2'): fruits_m2, ('shoulders', 'ssd'): fruits_ssd,
      ('reactor', 'std'): frond_std, ('reactor', 'modular'): frond_modular, ('reactor', 'sfx'): frond_sfx, ('reactor', 'short'): frond_short,
      ('wings', 'stock'): vines_stock, ('wings', 'low'): vines_low, ('wings', 'passive'): vines_passive, ('wings', 'aio'): vines_aio,
      ('wings', 'tower'): vines_tower}
