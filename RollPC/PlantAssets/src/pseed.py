# pseed.py - Make a Plant SEEDS for the 47 case ids that are not theme sets (core slot only):
#   GEN  22 generic cases (case_common_* .. case_legendary_*)  -> out/seeds_generic
#   SPEC 13 case-only cases (Halloween event + Tower rewards)  -> out/seeds_special
#   TOP  12 new top crates above Blackout (Bootloop..Flatline) -> out/seeds_top  (ids NOT in manifest.json yet)
# Same rules as theme seeds (pbase header): authored at display size (~2.7 studs) centred on the origin, face +Z,
# envelope ENV['core']; pseed_build shrinks x SEED_FIT into SEED_SOCKET. Ring1/Ring2 = parts that spin around Z
# (each ring kind is built centred on its own bbox centre). Glow/Eyes = rarity energy colour (runtime Neon).
# Generic: whole seed = rarity colour family (pgen.FAM), each id its own shape, rings Rare+, glow Epic+.
# Every seed function: f(x) on an X frame; fixed rarity per id, so detail is authored per id (no tier switches).
import math, random
from mathutils import Vector, Matrix
from pbase import *
from pbase import lathe, puff, torus, orbit, eyeball, horn, motes, SPHERE
import pgen

FRONT = Rx(D(90))                                    # local +Y -> +Z: discs / tori facing the camera
R1, R2 = 'Ring1', 'Ring2'
def SQ(sx=1.0, sy=1.0, sz=1.0): return Matrix.Diagonal((sx, sy, sz))


def onb(c, r, ry, a, e, out=0.0, rz=None):
    """point on an ellipsoid (centre c, radii r / ry / rz) at azimuth a (deg, 90 = front +Z) and elevation e (deg)"""
    a, e = D(a), D(e); rz = r if rz is None else rz
    return (c[0] + (r + out) * math.cos(e) * math.cos(a), c[1] + (ry + out) * math.sin(e), c[2] + (rz + out) * math.cos(e) * math.sin(a))


def ring_xy(x, k, r, w=0.08, n=24, kinds=None, skip=0, t=None, c=(0, 0, 0), zig=0.0):
    """segmented ring in the XY plane (spins around Z); skip = drop every skip-th segment (dashed); zig = zigzag amp"""
    for i in range(n):
        if skip and i % skip == skip - 1: continue
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        r0 = r + (zig if i % 2 else -zig); r1 = r + (-zig if i % 2 else zig)
        x.st(kinds[i % len(kinds)] if kinds else k, (c[0] + r0 * math.cos(a0), c[1] + r0 * math.sin(a0), c[2]),
             (c[0] + r1 * math.cos(a1), c[1] + r1 * math.sin(a1), c[2]), w, t or w, up=(0, 0, 1))


def ring_dots(x, n, fn, r, phase=0.0, c=(0, 0, 0)):
    """fn(frame, i) at n points of a circle in the XY plane; frame local +X points radially out"""
    for i in range(n):
        a = phase + 2 * math.pi * i / n
        fn(x.sub(Rz(a), (c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2])), i)


def eyes(x, y, z, dx=0.3, r=0.2, plate=DK, k=EY, hl=None, sy=1.0):
    """front eyes: dark disc + inner eye (+ optional highlight cube) - read on any body colour"""
    for s in (-1, 1):
        puff(x, plate, (s * dx, y, z), r, ry=r * 0.4, n=8, M=FRONT @ SQ(1, 1, sy))
        puff(x, k, (s * dx, y + r * 0.1 * sy, z + r * 0.22), r * 0.58, ry=r * 0.3, n=8, M=FRONT @ SQ(1, 1, sy))
        if hl: x.bc(hl, (s * dx - r * 0.25, y + r * 0.38 * sy, z + r * 0.4), r * 0.14)


def stitches(x, k, a, b, n, w=0.16, z=0.0):
    a = Vector(a); b = Vector(b); d = (b - a); x.st(k, tuple(a), tuple(b), 0.05, 0.05, up=(0, 0, 1))
    p = Vector((-d.y, d.x, 0)).normalized() * w / 2
    for i in range(n):
        q = a + d * ((i + 0.5) / n); x.st(k, tuple(q - p), tuple(q + p), 0.05, 0.06, up=(0, 0, 1))


def half_shell(x, k, prof, c, s=1, tilt=0.0, n=12):
    """half lathe (x >= 0 side, mirrored when s=-1) - split seeds / walnut halves"""
    M = Rz(D(tilt * s)) @ (Matrix.Identity(3) if s > 0 else Ry(D(180)))
    f = x.sub(M, c)
    for (y0, r0), (y1, r1) in zip(prof[:-1], prof[1:]): f.hcyl(k, y0, y1, max(r0, 0.01), max(r1, 0.01), n=n)
    return f


def gpal(rank):
    f = pgen.FAM[rank]
    return {'Body': f['F'], 'Body2': f['P'], 'Body3': f['F3'], 'Body4': f['P2'], 'Dark': pgen.SOIL, 'Ring1': f['F2'], 'Ring2': f['C']}


# ================================================================ GENERIC - Common (sage / cream, clean, no glow, no ring)
def g_archivist(x):                                   # rolled scroll seed with tie band + tag
    M = Rz(D(90))
    lathe(x, B, (0, 0, 0), [(-1.05, 0.44), (-0.92, 0.6), (0.92, 0.6), (1.05, 0.44)], n=10, M=M)
    for s in (-1, 1):
        torus(x, B2, (s * 1.06, 0, 0), 0.3, 0.09, M=M, n=10, m=6)
        lathe(x, B3, (s * 1.02, 0, 0), [(0, 0.16), (0.12, 0.1)], n=8, M=Rz(D(-90 * s)))
    torus(x, B3, (0, 0, 0), 0.62, 0.07, M=M, n=14, m=6)
    for i, (x0, x1) in enumerate(((-0.8, -0.2), (0.2, 0.8), (-0.75, -0.3), (0.25, 0.7))):
        y = 0.18 if i < 2 else -0.12; x.b(B2, x0, x1, y - 0.035, y + 0.035, 0.53, 0.62)
    x.st(B3, (0.06, -0.5, 0.56), (0.18, -0.9, 0.62), 0.06)
    x.b(AC, 0.04, 0.36, -1.12, -0.86, 0.58, 0.68)


def g_deskline(x):                                    # striped sunflower seed
    f = x.sub(SQ(1, 1, 0.55))
    lathe(f, B, (0, -0.05, 0), [(-0.95, 0), (-0.8, 0.42), (-0.4, 0.7), (0.1, 0.74), (0.6, 0.55), (0.95, 0.25), (1.2, 0)],
          n=12, lobes=8, dent=0.05, kinds=(B, B2), rot=D(90))
    x.taper(B3, (0, 1.1, 0), (0, 1.38, 0), 0.16, 0.04)
    x.bc(AC, (0, -1.0, 0), (0.13, 0.08, 0.1))
    for s in (-1, 1): x.st(B3, (s * 0.2, -0.85, 0.2), (s * 0.4, -0.3, 0.34), 0.06, 0.05)


def g_ledger(x):                                      # flat pumpkin seed, raised panel + page lines + bookmark
    prof = [(-1.0, 0), (-0.85, 0.5), (-0.4, 0.78), (0.2, 0.8), (0.7, 0.58), (1.05, 0.2), (1.2, 0)]
    lathe(x.sub(SQ(1, 1, 0.34)), B, (0, 0, 0), prof, n=12)
    lathe(x.sub(SQ(0.8, 0.82, 0.48)), B2, (0, 0, 0), prof, n=12)
    for y, w in ((0.4, 0.3), (0.15, 0.36), (-0.1, 0.36), (-0.35, 0.28)): x.b(B3, -w, w, y - 0.035, y + 0.035, 0.27, 0.34)
    x.taper(AC, (0, 1.12, 0), (0, 1.4, 0), 0.18, 0.05)
    x.b(B3, 0.24, 0.38, -1.05, -0.5, 0.2, 0.3)


def g_relay(x):                                       # peanut: two linked lobes, waist band, net bumps
    for (c, r, ry) in (((0, -0.42, 0), 0.62, 0.58), ((0, 0.5, 0), 0.55, 0.52)):
        puff(x, B, c, r, ry=ry, n=10)
        for e in (-30, 10, 45):
            for a in range(40, 150, 35): x.bc(B3, onb(c, r, ry, a + (15 if e == 10 else 0), e, out=-0.02), 0.06)
    torus(x, B2, (0, 0.06, 0), 0.42, 0.1, n=12, m=6)
    x.taper(AC, (0, 0.98, 0), (0, 1.25, 0), 0.16, 0.05)


def g_vault(x):                                       # chestnut with a studded lid + lock plate
    puff(x, B, (0, -0.2, 0), 0.85, ry=0.78, n=12)
    lathe(x, B2, (0, 0.25, 0), [(0, 0.9), (0.3, 0.86), (0.55, 0.62), (0.72, 0.26), (0.78, 0)], n=12)
    for j, (y, r) in enumerate(((0.38, 0.9), (0.65, 0.76))):
        for i in range(12): a = 2 * math.pi * (i + 0.5 * j) / 12; x.bc(B3, (r * math.cos(a), y, r * math.sin(a)), 0.07)
    torus(x, B3, (0, 0.24, 0), 0.9, 0.06, n=14, m=6)
    x.cyl(B3, (0, 1.1, 0), 0.1, 0.26, n=6)
    x.b(AC, -0.16, 0.16, -0.38, 0.0, 0.74, 0.86); x.b(DK, -0.04, 0.04, -0.3, -0.1, 0.84, 0.9)
    x.bc(DK, (0, -0.08, 0.88), 0.06)


# ================================================================ GENERIC - Uncommon (green, + second piece / band)
def g_airbox(x):                                      # maple samara: nut + two veined wings
    puff(x, B, (0, -0.72, 0), 0.44, ry=0.38, n=10)
    for s in (-1, 1):
        x.blade(B2, (s * 0.12, -0.62, 0), (s * 1.08, 1.3, 0), 0.8, th=0.08, up=(0, 0, 1), mid=0.62, base=0.4)
        x.st(B3, (s * 0.15, -0.55, 0.05), (s * 0.98, 1.1, 0.05), 0.05, 0.05, up=(0, 0, 1))
        for t in (0.3, 0.55, 0.78):
            p = Vector((s * 0.15, -0.55, 0.05)).lerp(Vector((s * 0.98, 1.1, 0.05)), t)
            x.st(B3, tuple(p), tuple(p + Vector((s * 0.3, -0.05, 0))), 0.04, 0.05, up=(0, 0, 1))
    x.bc(AC, (0, -0.68, 0.38), (0.13, 0.13, 0.06))
    x.st(B3, (0, -1.06, 0), (0.05, -1.3, 0.05), 0.08)


def g_metro(x):                                       # open pea pod with a row of peas
    M = Rz(D(90))
    lathe(x.sub(SQ(1, 1, 0.7)), B, (0, 0, 0), [(-1.25, 0), (-1.0, 0.3), (-0.5, 0.5), (0, 0.55), (0.5, 0.5), (1.0, 0.3), (1.25, 0)], n=10, M=M)
    for xx in (-0.72, -0.24, 0.24, 0.72): puff(x, B2, (xx, 0, 0.3), 0.24, n=8)
    for y in (0.24, -0.24): x.st(B, (-0.95, y, 0.3), (0.95, y, 0.3), 0.1, 0.08)
    x.tube(B3, [(1.2, 0, 0), (1.35, 0.3, 0), (1.18, 0.55, 0)], 0.06, 0.05)
    x.star(B3, (1.12, 0, 0), 0.3, th=0.08, n=5, M=Ry(D(90)))
    x.taper(AC, (-1.18, 0, 0), (-1.42, 0.12, 0), 0.14, 0.04)


def g_office(x):                                      # green coffee bean with crease + leaf pair
    puff(x.sub(SQ(0.82, 1, 0.62)), B, (0, 0, 0), 0.95, ry=1.0, n=12)
    pts = [(xx, y, 0.59 * math.sqrt(max(0.0, 1 - y * y)) + 0.03) for (xx, y) in ((0.05, -0.85), (-0.1, -0.4), (0.1, 0.1), (-0.08, 0.55), (0.04, 0.88))]
    x.tube(B3, pts, 0.07, 0.07)
    for s in (-1, 1): x.blade(B2, (0, 0.95, 0), (s * 0.72, 1.4, 0.1), 0.42, th=0.06, up=(0, 0.3, 1))
    x.cyl(AC, (0, 1.0, 0), 0.14, 0.14, n=6)


def g_station(x):                                     # speckled kidney bean sprouting an antenna
    for c in ((-0.42, -0.4, 0), (0.42, -0.4, 0), (0, -0.52, 0)): puff(x, B, c, 0.6, ry=0.5, n=10)
    for c in ((-0.55, -0.3), (0.3, -0.55), (0.6, -0.2), (-0.2, -0.7)): puff(x, B2, (c[0], c[1], 0.5), 0.09, ry=0.03, n=6, M=FRONT)
    x.tube(B3, [(0, -0.05, 0.1), (0.05, 0.4, 0.1), (-0.05, 0.8, 0.05), (0, 1.05, 0)], 0.07, 0.055)
    for s in (-1, 1): x.blade(B2, (0, 0.75, 0.06), (s * 0.6, 1.0, 0.14), 0.36, th=0.06, up=(0, 0.2, 1))
    x.st(B3, (0, 1.0, 0), (0, 1.32, 0), 0.05); puff(x, AC, (0, 1.42, 0), 0.13, n=8)


def g_vector(x):                                      # grain-arrow: grain body, arrow head, fletching
    f = x.sub(SQ(0.75, 1, 0.6))
    lathe(f, B, (0, 0, 0), [(-0.9, 0), (-0.75, 0.4), (-0.2, 0.6), (0.4, 0.55), (0.9, 0.3), (1.05, 0)], n=10)
    torus(f, AC, (0, -0.45, 0), 0.56, 0.07, n=12, m=6)
    x.blade(B2, (0, 0.88, 0), (0, 1.62, 0), 0.95, th=0.14, up=(0, 0, 1), mid=0.06, base=1.0)
    for s in (-1, 1): x.blade(B2, (s * 0.1, -0.6, 0), (s * 0.62, -1.28, 0), 0.42, th=0.08, up=(0, 0, 1), mid=0.45)
    x.st(B3, (0, -0.55, 0.3), (0, 0.7, 0.28), 0.07, 0.08)


# ================================================================ GENERIC - Rare (blue, + trims, Ring1)
def g_grid(x):                                        # lotus pod: grid of seed holes + spinning grid ring
    f = x.sub(Rx(D(40)), (0, -0.1, 0))
    lathe(f, B, (0, 0, 0), [(-0.9, 0), (-0.85, 0.25), (-0.4, 0.55), (0.2, 0.85), (0.45, 0.92), (0.55, 0.88)], n=12)
    torus(f, B2, (0, 0.55, 0), 0.86, 0.06, n=14, m=6)
    for i in range(-2, 3):
        for j in range(-2, 3):
            px, pz = i * 0.3, j * 0.3
            if px * px + pz * pz > 0.62: continue
            f.cyl(DK, (px, 0.56, pz), 0.1, 0.06, n=6)
            if (i + j) % 2 == 0: puff(f, B2, (px, 0.6, pz), 0.08, n=6)
    f.cyl(B3, (0, -1.0, 0), 0.14, 0.3, n=6)
    f.bc(AC, (0, -0.15, 0.69), (0.16, 0.12, 0.06))
    ring_xy(x, R1, 1.32, w=0.07, n=28)
    ring_dots(x, 4, lambda g, i: g.bc(R1, (0, 0, 0), (0.11, 0.11, 0.09)), 1.32, phase=D(45))


def g_razor(x):                                       # almond with a sharp blade rim + serrations
    prof = [(-1.15, 0), (-0.8, 0.5), (-0.2, 0.75), (0.4, 0.7), (0.9, 0.4), (1.25, 0)]
    lathe(x.sub(SQ(0.7, 1, 0.5)), B, (0, 0, 0), prof, n=10)
    x.hull(B2, [(s * (r * 0.7 + 0.15), y * 1.04, z) for (y, r) in prof for s in (-1, 1) for z in (-0.04, 0.04)])
    for y in (-0.45, 0.05, 0.5):
        for s in (-1, 1): x.shard(B2, (s * 0.55, y, 0), (s * 0.92, y + 0.2, 0), 0.05, n=4)
    x.st(B3, (0, -0.85, 0.33), (0, 0.85, 0.3), 0.06, 0.06)
    x.taper(AC, (0, 1.2, 0), (0, 1.5, 0), 0.14, 0.02)
    ring_xy(x, R1, 1.32, w=0.07, n=28, skip=4)
    ring_dots(x, 3, lambda g, i: g.shard(R1, (-0.12, -0.08, 0), (0.14, 0.12, 0), 0.06, n=4), 1.32, phase=D(90))


def g_rift(x):                                        # walnut split open on a kernel
    prof = [(-0.95, 0.0), (-0.75, 0.55), (-0.3, 0.82), (0.2, 0.85), (0.65, 0.62), (1.0, 0.0)]
    for s in (1, -1):
        f = half_shell(x, B, prof, (0.22 * s, -0.05, 0), s=s, tilt=-8)
        for a in (-50, 0, 50):
            pts = [(r * math.cos(D(a)) + 0.02, y, r * math.sin(D(a)) + 0.0) for (y, r) in prof[1:-1]]
            f.tube(B3, pts, 0.05, 0.05)
    lathe(x, B2, (0, -0.05, 0), [(-0.8, 0), (-0.5, 0.36), (0.3, 0.42), (0.75, 0)], n=8, lobes=4, dent=0.2, kinds=(B2, B4))
    x.bc(AC, (0, 0.05, 0.42), (0.1, 0.14, 0.06))
    ring_xy(x, R1, 1.32, w=0.07, n=28)
    def bolt(g, i):
        g.st(R1, (-0.14, -0.12, 0), (0.0, 0.02, 0), 0.07); g.st(R1, (0.0, 0.02, 0), (-0.06, 0.08, 0), 0.07); g.st(R1, (-0.06, 0.08, 0), (0.14, 0.2, 0), 0.07)
    ring_dots(x, 2, bolt, 1.32, phase=D(30))


def g_shield(x):                                      # heater-shield seed: rim, boss, leaf emblem
    out = [(-0.85, 0.95), (0.85, 0.95), (0.9, 0.2), (0.6, -0.55), (0, -1.15), (-0.6, -0.55), (-0.9, 0.2)]
    x.hull(B, [(px, py, z) for px, py in out for z in (-0.25, 0.2)])
    x.hull(B, [(px * 0.8, py * 0.8 + 0.02, z) for px, py in out for z in (0.0, 0.34)])
    x.hull(B2, [(px * 1.09, py * 1.05 + 0.02, z) for px, py in out for z in (-0.16, 0.12)])
    x.st(B4, (0, -0.7, 0.36), (0, 0.72, 0.36), 0.12, 0.08)
    for s in (-1, 1): x.st(B4, (0, 0.0, 0.36), (s * 0.45, 0.45, 0.36), 0.1, 0.08)
    puff(x, AC, (0, 0.12, 0.4), 0.22, ry=0.1, n=8, M=FRONT)
    for c in ((-0.62, 0.72), (0.62, 0.72), (-0.55, -0.3), (0.55, -0.3)): x.bc(B2, (c[0], c[1], 0.3), 0.06)
    x.tube(B3, [(0, 0.95, 0), (0.05, 1.2, 0), (0.25, 1.32, 0)], 0.06, 0.04)
    ring_xy(x, R1, 1.34, w=0.07, n=28)
    ring_dots(x, 4, lambda g, i: g.hull(R1, [(px * 0.14, py * 0.14, z) for px, py in out for z in (-0.04, 0.04)]), 1.34, phase=D(45))


def g_turbine(x):                                     # helicopter seed: teardrop + spinner cone + spinning vanes
    lathe(x.sub(SQ(1, 1, 0.8)), B, (0, -0.05, 0), [(-1.0, 0), (-0.85, 0.42), (-0.3, 0.62), (0.3, 0.6), (0.8, 0.38), (1.15, 0)], n=12, lobes=6, dent=0.08, kinds=(B, B2), rot=D(90))
    lathe(x, AC, (0, 0.0, 0.42), [(0, 0.28), (0.38, 0)], n=8, M=FRONT)
    torus(x, B3, (0, 0.0, 0.42), 0.3, 0.05, M=FRONT, n=10, m=5)
    for i in range(3):
        a = D(90 + 120 * i); b = a + D(28)
        x.blade(R1, (0.42 * math.cos(a), 0.42 * math.sin(a), -0.5), (1.36 * math.cos(b), 1.36 * math.sin(b), -0.5), 0.55, th=0.08, up=(0, 0, 1), mid=0.55)
    torus(x, R1, (0, 0, -0.5), 0.42, 0.08, M=FRONT, n=12, m=5)


# ================================================================ GENERIC - Epic (purple / magenta, glow, Ring1)
def g_cascade(x):                                     # three stacked drop tiers with glowing drips
    for i, (y, r) in enumerate(((-0.55, 0.75), (0.25, 0.58), (0.9, 0.4))):
        lathe(x, (B, B2, B)[i], (0, y, 0), [(-r * 0.7, 0), (-r * 0.5, r * 0.85), (0, r), (r * 0.5, r * 0.8), (r * 0.9, r * 0.35), (r * 1.2, 0)], n=12)
        torus(x, B3, (0, y + r * 0.42, 0), r * 0.86, 0.05, n=12, m=5)
        for a in (55, 90, 125, 200, 340):
            puff(x, GL, onb((0, y - r * 0.1, 0), r, r, a, 0, out=0.02), 0.07, ry=0.12, n=6)
    x.taper(AC, (0, 1.36, 0), (0, 1.62, 0), 0.13, 0.03)
    ring_xy(x, R1, 1.3, w=0.06, n=30, skip=3)
    ring_dots(x, 6, lambda g, i: puff(g, R1, (0, 0, 0), 0.09, ry=0.14, n=6), 1.3, phase=D(15))


def g_fracture(x):                                    # geode: lobed shell broken open on glowing crystals
    lathe(x, B, (0, -0.1, 0), [(-0.95, 0), (-0.8, 0.6), (-0.3, 0.9), (0.1, 0.92), (0.35, 0.86)], n=12, lobes=6, dent=0.1, kinds=(B, B3))
    x.cyl(B4, (0, 0.24, 0), 0.8, 0.05, n=12)
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        x.shard(B, (0.8 * math.cos(a), 0.18, 0.8 * math.sin(a)), (0.86 * math.cos(a), 0.5 + 0.18 * (i % 2), 0.86 * math.sin(a)), 0.12, n=4)
    for (bx, bz, tx, ty, tz, r, k) in ((0, 0.1, 0, 1.5, 0.15, 0.2, GL), (-0.3, 0.2, -0.65, 1.1, 0.35, 0.14, B2), (0.3, 0.15, 0.6, 1.2, 0.3, 0.15, GL),
                                       (0.05, -0.3, 0.25, 1.05, -0.4, 0.13, B2), (-0.1, 0.4, -0.2, 0.9, 0.7, 0.11, B2)):
        x.shard(k, (bx, 0.2, bz), (tx, ty, tz), r, n=6, tip=0.3)
    x.bc(AC, (0, -0.35, 0.86), (0.14, 0.12, 0.06))
    ring_xy(x, R1, 1.33, w=0.06, n=30)
    ring_dots(x, 6, lambda g, i: g.shard(R1, (-0.14, 0, 0), (0.14, 0, 0), 0.07, n=4, tip=0.5, btip=0.5), 1.33)


def g_halo(x):                                        # serene round seed, glowing halo, feather wings
    puff(x, B, (0, -0.25, 0), 0.8, ry=0.85, n=12)
    torus(x, GL, (0, 1.0, 0.05), 0.5, 0.07, M=Rx(D(-18)), n=14, m=6)
    for s in (-1, 1):
        for j, (ty, L) in enumerate(((0.55, 0.62), (0.2, 0.55), (-0.15, 0.45))):
            x.blade(B2 if j != 1 else B4, (s * 0.62, -0.05 - 0.12 * j, -0.25), (s * (0.75 + L), ty, -0.3), 0.32, th=0.08, up=(0, 0, 1))
        x.st(DK, (s * 0.15, 0.0, 0.8), (s * 0.42, -0.06, 0.74), 0.07, 0.05, up=(0, 0, 1))
        puff(x, B2, (s * 0.48, -0.3, 0.68), 0.11, ry=0.03, n=6, M=FRONT @ Rx(D(-20)))
    x.bc(AC, (0, -0.68, 0.7), (0.12, 0.12, 0.08))
    ring_xy(x, R1, 1.4, w=0.05, n=32, skip=3)


def g_prism(x):                                       # faceted gem seed, glowing girdle + edges, mini prisms ring
    lathe(x, B, (0, 0, 0), [(-1.2, 0), (0.1, 0.85), (0.35, 0.85), (1.0, 0)], n=6, lobes=6, dent=0.0, kinds=(B, B2), rot=D(90))
    x.ring(GL, (0, 0.22, 0), 0.82, 0.92, 0.14, n=6, rot=0.0)
    for a in (60, 120):
        x.st(GL, (0.88 * math.cos(D(a)), 0.12, 0.88 * math.sin(D(a))), (0, -1.18, 0.02), 0.05, 0.05)
    lathe(x, AC, (0, 0.8, 0), [(0, 0.28), (0.24, 0)], n=6, rot=0.0)
    ring_xy(x, R1, 1.33, w=0.05, n=30, skip=5)
    ring_dots(x, 6, lambda g, i: g.shard(R1, (0, -0.16, 0), (0, 0.16, 0), 0.08, n=4, tip=0.5, btip=0.5), 1.33)


# ================================================================ GENERIC - Legendary (gold / orange, glow, Ring1 + Ring2)
def g_eclipse(x):                                     # gold sun seed half covered by a dark moon disc, corona rings
    puff(x, B, (0, 0, 0), 0.82, n=12)
    puff(x, B3, (-0.2, 0.12, 0.5), 0.7, ry=0.26, n=12, M=FRONT)
    for c in ((-0.4, 0.3), (-0.05, -0.15), (-0.45, -0.2)): puff(x, DK, (c[0], c[1], 0.76), 0.1, ry=0.03, n=6, M=FRONT)
    torus(x, GL, (0, 0, 0), 0.9, 0.05, M=FRONT, n=16, m=5)
    x.bc(AC, (0.55, 0.3, 0.62), (0.1, 0.1, 0.06))
    ring_dots(x, 12, lambda g, i: g.shard(R1, (0.02, 0, 0), (0.3 if i % 2 else 0.18, 0, 0), 0.08, n=4), 1.0)
    ring_xy(x, R2, 1.38, w=0.05, n=32)
    ring_dots(x, 4, lambda g, i: puff(g, R2, (0, 0, 0), 0.08, n=6), 1.38, phase=D(45))


def g_sanctum(x):                                     # seed cradled in a lotus cup, crown + glowing window
    puff(x, B, (0, 0.05, 0), 0.62, ry=0.75, n=12)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        x.sub(Ry(a)).blade(B2 if i % 2 else B4, (0.18, -0.65, 0), (0.92, 0.25, 0), 0.6, th=0.08, up=(0.8, -0.75, 0), mid=0.5)
    x.ring(B4, (0, 0.78, 0), 0.2, 0.34, 0.1, n=8)
    for i in range(5):
        a = 2 * math.pi * i / 5 + D(90); x.shard(B4, (0.27 * math.cos(a), 0.78, 0.27 * math.sin(a)), (0.3 * math.cos(a), 1.12 + 0.08 * (i == 0), 0.3 * math.sin(a)), 0.06, n=4)
    puff(x, AC, (0, 0.95, 0.12), 0.1, n=6)
    torus(x, B3, (0, 0.15, 0.6), 0.24, 0.05, M=FRONT, n=10, m=5)
    puff(x, GL, (0, 0.15, 0.6), 0.2, ry=0.07, n=8, M=FRONT)
    ring_xy(x, R1, 1.22, w=0.05, n=30)
    ring_dots(x, 8, lambda g, i: puff(g, R1, (0, 0, 0), 0.07, n=6), 1.22, phase=D(22.5))
    ring_xy(x, R2, 1.4, w=0.05, n=32, skip=4)


def g_solstice(x):                                    # sun seed with a happy face, sun rays + inner ring
    puff(x, B, (0, 0, 0), 0.75, n=12)
    eyes(x, 0.14, 0.7, dx=0.25, r=0.13, plate=DK, k=GL)
    x.st(DK, (-0.2, -0.22, 0.72), (0, -0.3, 0.74), 0.06, 0.05, up=(0, 0, 1)); x.st(DK, (0, -0.3, 0.74), (0.2, -0.22, 0.72), 0.06, 0.05, up=(0, 0, 1))
    for s in (-1, 1): puff(x, AC, (s * 0.45, -0.12, 0.6), 0.1, ry=0.03, n=6, M=FRONT)
    for a in (75, 90, 105): x.shard(B2, (0.6 * math.cos(D(a)), 0.55, 0), (0.75 * math.cos(D(a)) * 1.4, 1.05 + 0.1 * (a == 90), 0), 0.1, n=4)
    ring_xy(x, R2, 0.92, w=0.07, n=24)
    ring_dots(x, 12, lambda g, i: g.shard(R1, (0, 0, 0), (0.42 if i % 2 else 0.28, 0, 0), 0.1, n=4), 1.0)


GEN = {'case_common_archivist': g_archivist, 'case_common_deskline': g_deskline, 'case_common_ledger': g_ledger,
       'case_common_relay': g_relay, 'case_common_vault': g_vault,
       'case_uncommon_airbox': g_airbox, 'case_uncommon_metro': g_metro, 'case_uncommon_office': g_office,
       'case_uncommon_station': g_station, 'case_uncommon_vector': g_vector,
       'case_rare_grid': g_grid, 'case_rare_razor': g_razor, 'case_rare_rift': g_rift, 'case_rare_shield': g_shield,
       'case_rare_turbine': g_turbine,
       'case_epic_cascade': g_cascade, 'case_epic_fracture': g_fracture, 'case_epic_halo': g_halo, 'case_epic_prism': g_prism,
       'case_legendary_eclipse': g_eclipse, 'case_legendary_sanctum': g_sanctum, 'case_legendary_solstice': g_solstice}


# ================================================================ SPECIAL - Halloween event (spooky-cute) + Tower rewards (premium)
def zap(g, k, s=1.0):                                 # small lightning bolt in the XY plane (frame centre)
    for a, b in (((-0.12, -0.2), (0.04, -0.02)), ((0.04, -0.02), (-0.06, 0.04)), ((-0.06, 0.04), (0.12, 0.22))):
        g.st(k, (a[0] * s, a[1] * s, 0), (b[0] * s, b[1] * s, 0), 0.07 * s, 0.07)


def s_bolts(x):                                       # Frankenstein bean: flat-top hair, neck bolts, scar, spark ring
    lathe(x, B, (0, 0, 0), [(-1.0, 0), (-0.88, 0.55), (-0.3, 0.72), (0.4, 0.7), (0.75, 0.62), (0.9, 0)], n=12)
    x.cyl(DK, (0, 0.78, 0), 0.76, 0.36, n=10)
    for i in range(7):
        a = D(40 + 100 * i / 6); x.shard(DK, (0.66 * math.cos(a), 0.66, 0.66 * math.sin(a)), (0.7 * math.cos(a), 0.36 + 0.08 * (i % 2), 0.7 * math.sin(a)), 0.1, n=4)
    stitches(x, B3, (-0.42, 0.42, 0.66), (0.1, 0.36, 0.7), 4, w=0.14)
    eyes(x, 0.05, 0.64, dx=0.27, r=0.17, plate=DK, k=EY, hl=B4)
    x.st(DK, (-0.25, -0.38, 0.66), (0.25, -0.38, 0.66), 0.06, 0.05, up=(0, 0, 1))
    for i in range(3): x.st(DK, (-0.16 + 0.16 * i, -0.46, 0.66), (-0.16 + 0.16 * i, -0.3, 0.66), 0.04, 0.05, up=(0, 0, 1))
    for s in (-1, 1):
        x.st(B2, (s * 0.6, -0.42, 0), (s * 1.08, -0.42, 0), 0.16)
        x.bc(B2, (s * 1.08, -0.42, 0), (0.07, 0.15, 0.15)); x.bc(GL, (s * 1.18, -0.42, 0), (0.04, 0.08, 0.08))
    ring_xy(x, R1, 1.3, w=0.06, n=24, zig=0.07)
    ring_dots(x, 2, lambda g, i: zap(g, R1, 1.2), 1.3, phase=D(0))


def s_bones(x):                                       # skull seed: cranium, sockets, teeth, sprout, crossbones ring
    puff(x, B, (0, 0.2, 0), 0.8, ry=0.74, n=12)
    puff(x, B, (0, -0.48, 0.12), 0.52, ry=0.38, n=10)
    for s in (-1, 1):
        puff(x, DK, (s * 0.3, 0.12, 0.66), 0.24, ry=0.12, n=8, M=FRONT)
        puff(x, GL, (s * 0.3, 0.12, 0.75), 0.09, n=6)
    x.shard(DK, (0, -0.22, 0.68), (0, -0.04, 0.7), 0.1, n=3, btip=0.0)
    for i in range(5): x.b(B4 if i % 2 == 0 else B2, -0.32 + 0.13 * i, -0.22 + 0.13 * i, -0.62, -0.42, 0.5, 0.6)
    x.st(DK, (-0.36, -0.52, 0.56), (0.36, -0.52, 0.56), 0.03, 0.04, up=(0, 0, 1))
    for a, b in (((0.3, 0.85), (0.42, 0.65)), ((0.42, 0.65), (0.34, 0.5))): x.st(B2, (a[0], a[1], 0.42), (b[0], b[1], 0.52), 0.05)
    x.tube(B3, [(0, 0.9, 0), (0.05, 1.15, 0), (0.0, 1.3, 0)], 0.06, 0.05)
    for s in (-1, 1): x.blade(B3, (0, 1.22, 0), (s * 0.45, 1.42, 0.05), 0.28, th=0.06, up=(0, 0.2, 1))
    def bone(g, a, b):
        g.st(R1, a, b, 0.12, 0.1)
        for p in (a, b):
            d = (Vector(b) - Vector(a)).normalized(); q = Vector((-d.y, d.x, 0)) * 0.07
            puff(g, R1, tuple(Vector(p) + q), 0.08, n=6); puff(g, R1, tuple(Vector(p) - q), 0.08, n=6)
    bone(x, (-1.0, -1.0, -0.55), (1.0, 1.0, -0.55)); bone(x, (-1.0, 1.0, -0.55), (1.0, -1.0, -0.55))
    ring_xy(x, R2, 1.38, w=0.05, n=30, skip=3)
    motes(x, (0, 0.2, 0), 1.05, 6, (GL,), seed=4, size=0.05, yr=0.9)


def s_boo(x):                                         # ghost seed: dome, wavy hem, curl tip, big cute eyes, blush
    lathe(x, B, (0, 0, 0), [(-0.62, 0.78), (0.0, 0.8), (0.5, 0.7), (0.95, 0.38), (1.12, 0)], n=12)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8; puff(x, B, (0.6 * math.cos(a), -0.66 - 0.1 * (i % 2), 0.6 * math.sin(a)), 0.25, n=8)
    horn(x, B, [(0, 1.0, 0), (0.12, 1.32, 0), (0.36, 1.44, -0.04)], 0.16, 0.02, n=6, seg=6)
    eyes(x, 0.22, 0.72, dx=0.28, r=0.21, plate=DK, k=DK, hl=B4, sy=1.25)
    puff(x, DK, (0, -0.18, 0.76), 0.1, ry=0.04, n=6, M=FRONT @ SQ(1, 1, 1.4))
    for s in (-1, 1):
        puff(x, B3, (s * 0.5, -0.06, 0.6), 0.1, ry=0.03, n=6, M=FRONT)
        puff(x, B, (s * 0.85, -0.15, 0.2), 0.16, ry=0.24, n=6)
    x.bc(AC, (0.2, 0.62, 0.62), (0.08, 0.08, 0.05))
    ring_xy(x, R1, 1.36, w=0.05, n=30, skip=3)
    ring_dots(x, 4, lambda g, i: (puff(g, R1, (0, 0, 0), 0.12, n=6), g.shard(R1, (0, -0.05, 0), (-0.05, -0.3, 0), 0.06, n=4)), 1.36, phase=D(45))


def s_candy(x):                                       # candy-corn seed with a vampire smile
    f = x.sub(SQ(1, 1, 0.75))
    lathe(f, B, (0, 0, 0), [(-1.0, 0), (-0.95, 0.72), (-0.45, 0.82), (-0.1, 0.74), (0.3, 0.57), (0.7, 0.38), (1.05, 0.2), (1.3, 0)],
          n=12, kinds=(B2, B2, B, B, B3, B3, B3))
    eyes(x, -0.02, 0.6, dx=0.25, r=0.15, plate=DK, k=DK, hl=B4, sy=1.2)
    x.st(DK, (-0.2, -0.36, 0.6), (0, -0.44, 0.62), 0.06, 0.05, up=(0, 0, 1)); x.st(DK, (0, -0.44, 0.62), (0.2, -0.36, 0.6), 0.06, 0.05, up=(0, 0, 1))
    for s in (-1, 1): x.shard(B4, (s * 0.1, -0.42, 0.62), (s * 0.1, -0.56, 0.63), 0.035, n=3)
    for s in (-1, 1): puff(x, AC, (s * 0.42, -0.22, 0.5), 0.08, ry=0.03, n=6, M=FRONT)
    ring_xy(x, R1, 1.36, w=0.05, n=30, skip=3)
    ring_dots(x, 8, lambda g, i: g.st(R2 if i % 2 else R1, (-0.1, -0.03, 0), (0.1, 0.03, 0), 0.06, 0.06, up=(0, 0, 1)), 1.36, phase=D(22.5))


def s_treat(x):                                       # wrapped sweet: striped candy, twisted pleated wrapper ends
    lathe(x.sub(SQ(1, 0.86, 0.86)), B, (0, 0, 0), [(-0.72, 0), (-0.5, 0.55), (0, 0.7), (0.5, 0.55), (0.72, 0)], n=12, lobes=10, dent=0.06, kinds=(B, B2), M=Rz(D(90)))
    for s in (-1, 1):
        x.taper(B3, (s * 0.58, 0, 0), (s * 0.86, 0, 0), 0.34, 0.16)
        lathe(x, B3, (s * 0.82, 0, 0), [(0, 0.1), (0.2, 0.32), (0.5, 0.52)], n=10, lobes=8, dent=0.25, kinds=(B3, B4), M=Rz(D(-90 * s)))
    eyes(x, 0.08, 0.58, dx=0.22, r=0.13, plate=DK, k=DK, hl=B4, sy=1.2)
    x.st(DK, (-0.12, -0.2, 0.58), (0.12, -0.2, 0.58), 0.05, 0.05, up=(0, 0, 1))
    x.bc(AC, (0, 0.55, 0.3), (0.12, 0.1, 0.06))
    ring_xy(x, R1, 1.38, w=0.05, n=30, skip=3)
    ring_dots(x, 4, lambda g, i: puff(g, R2, (0, 0, 0), 0.1, n=6), 1.38, phase=D(45))


def s_wisp(x):                                        # will-o'-wisp seed: cyan flame body, glowing tongues, orbiting wisps
    puff(x, B, (0, -0.35, 0), 0.72, ry=0.66, n=12)
    lathe(x, B, (0, 0.2, 0), [(0, 0.6), (0.35, 0.42), (0.7, 0.15), (0.9, 0)], n=10)
    puff(x, B2, (0, -0.42, 0.25), 0.5, ry=0.45, n=10)
    horn(x, GL, [(0, 0.6, 0), (0.15, 1.05, 0), (-0.05, 1.52, 0)], 0.24, 0.02, n=6, seg=6)
    for s in (-1, 1): horn(x, GL, [(s * 0.35, 0.3, 0), (s * 0.62, 0.65, 0), (s * 0.5, 1.0, 0)], 0.15, 0.02, n=5, seg=5)
    eyes(x, -0.3, 0.7, dx=0.24, r=0.16, plate=DK, k=B4, sy=1.3)
    x.st(DK, (-0.08, -0.62, 0.72), (0.08, -0.62, 0.72), 0.05, 0.04, up=(0, 0, 1))
    x.bc(AC, (0, -0.95, 0.4), (0.1, 0.08, 0.06))
    orbit(x, (0, -0.2, 0), 1.0, 5, M=Rx(D(15)), kinds=(GL,), size=0.08)
    ring_dots(x, 6, lambda g, i: g.shard(R1, (-0.05, -0.12, 0), (0.02, 0.22, 0), 0.08, n=4), 1.32, phase=D(30))
    ring_xy(x, R1, 1.32, w=0.04, n=30, skip=2)


def s_breach(x):                                      # key seed: ring bow sprouting leaves, shaft, bit, glowing groove
    torus(x, B, (0, 0.62, 0), 0.42, 0.16, M=FRONT, n=12, m=6)
    puff(x, AC, (0, 0.62, 0), 0.2, ry=0.1, n=8, M=FRONT)
    for s in (-1, 1): x.blade(B4, (s * 0.08, 1.05, 0), (s * 0.55, 1.45, 0.05), 0.34, th=0.06, up=(0, 0.2, 1))
    x.cyl(B3, (0, 0.17, 0), 0.2, 0.14, n=8)
    x.cyl(B, (0, -0.4, 0), 0.13, 1.1, n=8)
    for y in (-0.05, -0.2): x.cyl(B3, (0, y, 0), 0.17, 0.06, n=8)
    x.b(B, 0.08, 0.5, -0.95, -0.78, -0.1, 0.1); x.b(B, 0.08, 0.36, -0.68, -0.54, -0.1, 0.1); x.b(B2, 0.08, 0.44, -0.46, -0.36, -0.08, 0.08)
    x.st(GL, (0, -0.85, 0.13), (0, 0.0, 0.13), 0.05, 0.04)
    x.st(B2, (-0.38, 0.6, 0.12), (-0.2, 0.9, 0.12), 0.05, 0.06)
    ring_xy(x, R1, 1.3, w=0.06, n=28)
    def kh(g, i):
        puff(g, R2, (0, 0.04, 0), 0.08, ry=0.03, n=6, M=FRONT); g.taper(R2, (0, 0.02, 0), (0, -0.16, 0), 0.06, 0.12, up=(0, 0, 1), t0=0.06, t1=0.06)
    ring_dots(x, 4, kh, 1.3, phase=D(45))


def s_cipher(x):                                      # padlock nut: hazelnut, steel shackle, keyhole, spinning dial
    puff(x, B, (0, -0.25, 0), 0.82, ry=0.75, n=12)
    lathe(x, B3, (0, 0.2, 0), [(0, 0.72), (0.2, 0.6), (0.35, 0.3), (0.42, 0)], n=12, lobes=8, dent=0.1)
    torus(x, B2, (0, 0.5, 0), 0.48, 0.12, M=FRONT, n=10, m=6, a0=0.0, a1=math.pi)
    for s in (-1, 1): x.cyl(B2, (s * 0.48, 0.38, 0), 0.12, 0.3, n=6)
    puff(x, B4, (0, -0.25, 0.74), 0.32, ry=0.08, n=10, M=FRONT)
    puff(x, DK, (0, -0.18, 0.8), 0.09, ry=0.03, n=6, M=FRONT); x.taper(DK, (0, -0.2, 0.8), (0, -0.42, 0.8), 0.06, 0.12, up=(0, 0, 1), t0=0.05, t1=0.05)
    torus(x, R1, (0, -0.25, 0.8), 0.42, 0.06, M=FRONT, n=14, m=5)
    for i in range(8):
        a = 2 * math.pi * i / 8; x.bc(R1 if i else R2, (0.42 * math.cos(a), -0.25 + 0.42 * math.sin(a), 0.86), 0.05)
    x.st(GL, (-0.6, -0.55, 0.45), (0.6, -0.55, 0.45), 0.04, 0.04)
    for s in (-1, 1): x.bc(AC, (s * 0.7, -0.15, 0.35), (0.06, 0.1, 0.06))


def s_clutch(x):                                      # round controller pod: grip lobes, d-pad, four button-buds, sticks
    f = x.sub(SQ(1, 1, 0.62))
    puff(f, B, (0, 0.05, 0), 0.9, ry=0.66, n=12)
    for s in (-1, 1): puff(f, B, (s * 0.62, -0.5, 0), 0.42, ry=0.46, n=10)
    puff(x, B3, (0, 0.02, 0.5), 0.62, ry=0.06, n=12, M=FRONT @ SQ(1.25, 1, 0.75))
    z = 0.56
    x.b(DK, -0.62, -0.26, 0.04, 0.16, z, z + 0.1); x.b(DK, -0.5, -0.38, -0.08, 0.28, z, z + 0.1)
    for (dx, dy, k) in ((0, 0.17, B4), (0.17, 0.0, B2), (-0.17, 0.0, AC), (0, -0.17, GL)):
        puff(x, k, (0.44 + dx, 0.1 + dy, z + 0.05), 0.1, n=8)
    for s in (-1, 1):
        x.cyl(DK, (s * 0.2, -0.3, z), 0.12, 0.12, n=8, rot=0)
        puff(x, B2, (s * 0.2, -0.3, z + 0.08), 0.11, ry=0.04, n=8, M=FRONT)
    x.b(B2, -0.55, 0.55, 0.5, 0.6, -0.2, 0.2)
    x.tube(B3, [(0, 0.66, 0), (0.08, 0.95, 0), (0.0, 1.15, 0.05)], 0.06, 0.04)
    for s in (-1, 1): x.blade(B4, (0, 1.05, 0.03), (s * 0.42, 1.27, 0.08), 0.26, th=0.05, up=(0, 0.2, 1))
    ring_xy(x, R1, 1.34, w=0.06, n=28)
    ring_dots(x, 4, lambda g, i: g.shard(R2, (-0.12, 0, 0), (0.12, 0, 0), 0.08, n=4, tip=0.5, btip=0.5), 1.34, phase=D(45))


def s_furnace(x):                                     # ember seed: charcoal husk, glowing cracks, flame tips, heatsink fin ring
    lathe(x, B, (0, -0.1, 0), [(-0.95, 0), (-0.78, 0.6), (-0.2, 0.82), (0.35, 0.75), (0.75, 0.42), (0.95, 0)], n=12, lobes=7, dent=0.14, kinds=(B, B3, B))
    for pts in (((-0.3, 0.45), (-0.1, 0.1), (-0.3, -0.2), (-0.1, -0.6)), ((0.25, 0.4), (0.4, 0.0), (0.2, -0.35))):
        x.tube(GL, [(px, py, math.sqrt(max(0.0, 0.8 ** 2 - px * px - (py + 0.05) ** 2 * 0.7)) + 0.02) for px, py in pts], 0.05, 0.05)
    for s in (-1, 1): x.st(B2, (s * 0.55, -0.4, 0.5), (s * 0.4, 0.1, 0.62), 0.06, 0.06)
    for i, (dx, h, k) in enumerate(((0, 1.55, B2), (-0.28, 1.15, B4), (0.28, 1.2, B4), (0.12, 1.35, GL))):
        x.shard(k, (dx, 0.6, 0), (dx * 1.3, h, 0.02), 0.16 - 0.02 * i, n=5, tip=0.5)
    x.bc(AC, (0, -0.68, 0.6), (0.12, 0.1, 0.06))
    ring_xy(x, R1, 1.0, w=0.07, n=24)
    ring_dots(x, 12, lambda g, i: g.b(R1, 0.0, 0.36, -0.03, 0.03, -0.12, 0.12), 1.0)


def s_hash(x):                                        # pickaxe-tipped seed: teardrop, # engraving, ore crystals, crystal ring
    lathe(x.sub(SQ(1, 1, 0.82)), B, (0, -0.2, 0), [(-0.95, 0), (-0.8, 0.5), (-0.2, 0.72), (0.4, 0.62), (0.75, 0.35), (0.9, 0)], n=12)
    x.cyl(B3, (0, 0.78, 0), 0.16, 0.42, n=6)
    for s in (-1, 1):
        x.taper(B2, (0, 1.02, 0), (s * 0.7, 1.05, 0), 0.26, 0.2, up=(0, 0, 1), t0=0.22, t1=0.18)
        x.taper(B2, (s * 0.7, 1.05, 0), (s * 1.3, 0.62, 0), 0.2, 0.03, up=(0, 0, 1), t0=0.18, t1=0.04)
    x.cyl(B3, (0, 1.02, 0), 0.2, 0.32, n=6)
    z = 0.6
    for v in (-0.15, 0.15): x.st(DK, (v - 0.05, -0.55, z), (v + 0.05, 0.1, z), 0.06, 0.05, up=(0, 0, 1))
    for h in (-0.38, -0.1): x.st(DK, (-0.32, h, z), (0.32, h, z), 0.06, 0.05, up=(0, 0, 1))
    for (px, py, a) in ((-0.55, -0.6, 30), (0.5, -0.65, -20), (0.58, 0.05, -40)):
        x.shard(B4, (px, py, 0.35), (px + 0.22 * math.sin(D(-a)), py + 0.3, 0.45), 0.1, n=5)
    x.bc(AC, (0, -0.95, 0.35), (0.1, 0.08, 0.06))
    x.st(GL, (-0.62, 1.05, 0.12), (0.62, 1.05, 0.12), 0.05, 0.04)
    ring_xy(x, R1, 1.38, w=0.05, n=30, skip=3)
    ring_dots(x, 5, lambda g, i: g.shard(R2, (-0.1, -0.06, 0), (0.12, 0.08, 0), 0.08, n=5), 1.38)


def s_omen(x):                                        # eye seed: shell lids, big eyeball, lashes, rune ring
    puff(x, B3, (0, 0, -0.2), 0.86, ry=0.9, n=12)
    eyeball(x, (0, 0.0, 0.2), 0.62, look=(0, -0.05, 1), white=B4, iris=B2, pupil=EY)
    for s in (1, -1):
        torus(x, B, (0, 0.0, 0.1), 0.66, 0.2, M=FRONT, n=10, m=6, a0=D(15 if s > 0 else 195), a1=D(165 if s > 0 else 345))
    for i in range(5):
        a = D(40 + 25 * i); x.shard(DK, (0.82 * math.cos(a), 0.82 * math.sin(a), 0.25), (1.1 * math.cos(a), 1.1 * math.sin(a), 0.3), 0.05, n=4)
    horn(x, B2, [(0, 0.9, -0.2), (0.15, 1.25, -0.2), (0.4, 1.4, -0.15)], 0.12, 0.02, n=5, seg=5)
    x.bc(AC, (0, -0.95, 0.25), (0.12, 0.08, 0.06))
    ring_xy(x, R1, 1.38, w=0.05, n=30)
    def rune(g, i):
        g.st(R2, (0, -0.12, 0), (0, 0.12, 0), 0.05, 0.05, up=(0, 0, 1)); g.st(R2, (0, 0.04 * (i % 3 - 1), 0), (0.1, 0.1, 0), 0.05, 0.05, up=(0, 0, 1))
    ring_dots(x, 6, rune, 1.38, phase=D(30))


def s_patch(x):                                       # stitched patchwork seed: seams, button, plaster, plug tip
    lathe(x, B, (0, -0.1, 0), [(-0.95, 0), (-0.78, 0.6), (-0.2, 0.82), (0.4, 0.72), (0.8, 0.38), (1.0, 0)], n=12, lobes=6, dent=0.05,
          kinds=(B, B2, B, B3, B4, B2), rot=D(60))
    for a in (60, 120):
        pts = [onb((0, -0.1, 0), 0.82, 0.9, a, e, out=0.02) for e in (-50, -20, 10, 40)]
        for p0, p1 in zip(pts[:-1], pts[1:]): stitches(x, DK, p0, p1, 2, w=0.14)
    puff(x, B4, (0.3, 0.15, 0.74), 0.15, ry=0.04, n=8, M=FRONT)
    for d in ((-0.05, -0.05), (0.05, 0.05), (-0.05, 0.05), (0.05, -0.05)): x.bc(DK, (0.3 + d[0], 0.15 + d[1], 0.79), 0.025)
    x.sub(Rz(D(30))).b(B4, -0.3, 0.3, -0.38, -0.24, 0.66, 0.74)
    x.b(B2, -0.12, 0.12, 0.85, 1.12, -0.12, 0.12)
    for s in (-1, 1): x.b(DK, s * 0.06 - 0.025, s * 0.06 + 0.025, 1.1, 1.32, -0.025, 0.025)
    x.bc(AC, (-0.32, 0.25, 0.7), (0.08, 0.08, 0.06))
    ring_xy(x, R1, 1.34, w=0.05, n=36, skip=2)
    ring_dots(x, 2, lambda g, i: g.st(R2, (-0.14, -0.14, 0), (0.14, 0.14, 0), 0.06, 0.06, up=(0, 0, 1)), 1.34, phase=D(45))


def P(b, b2, b3, b4, dk, r1, r2):
    return {'Body': b, 'Body2': b2, 'Body3': b3, 'Body4': b4, 'Dark': dk, 'Ring1': r1, 'Ring2': r2}

INK = (0.1, 0.1, 0.12)
SPEC = {
    'case_bolts': (s_bolts, P((0.45, 0.76, 0.36), (0.72, 0.74, 0.78), (0.28, 0.5, 0.24), (0.96, 0.96, 0.92), INK, (1.0, 0.86, 0.22), (0.72, 0.74, 0.78))),
    'case_bones': (s_bones, P((0.93, 0.9, 0.8), (0.76, 0.72, 0.6), (0.3, 0.82, 0.58), (0.99, 0.98, 0.93), (0.12, 0.11, 0.13), (0.93, 0.9, 0.8), (0.3, 0.82, 0.58))),
    'case_boo': (s_boo, P((0.95, 0.96, 1.0), (0.76, 0.72, 0.96), (1.0, 0.6, 0.76), (1.0, 1.0, 1.0), (0.12, 0.1, 0.16), (0.76, 0.72, 0.96), (0.95, 0.96, 1.0))),
    'case_candy': (s_candy, P((1.0, 0.55, 0.12), (1.0, 0.86, 0.2), (0.98, 0.95, 0.86), (1.0, 1.0, 1.0), (0.15, 0.1, 0.1), (0.98, 0.95, 0.86), (1.0, 0.55, 0.12))),
    'case_treat': (s_treat, P((1.0, 0.45, 0.66), (0.98, 0.96, 0.95), (0.6, 0.36, 0.86), (0.99, 0.84, 0.3), (0.15, 0.1, 0.15), (0.6, 0.36, 0.86), (0.99, 0.84, 0.3))),
    'case_wisp': (s_wisp, P((0.32, 0.82, 0.95), (0.72, 0.98, 1.0), (0.15, 0.5, 0.75), (0.95, 1.0, 1.0), (0.06, 0.08, 0.12), (0.32, 0.82, 0.95), (0.72, 0.98, 1.0))),
    'case_breach': (s_breach, P((0.96, 0.73, 0.2), (1.0, 0.9, 0.5), (0.62, 0.4, 0.1), (0.36, 0.78, 0.32), (0.12, 0.1, 0.1), (0.96, 0.73, 0.2), (1.0, 0.9, 0.5))),
    'case_cipher': (s_cipher, P((0.68, 0.44, 0.22), (0.76, 0.79, 0.84), (0.42, 0.25, 0.12), (0.98, 0.8, 0.3), INK, (0.76, 0.79, 0.84), (0.98, 0.8, 0.3))),
    'case_clutch': (s_clutch, P((0.46, 0.4, 0.92), (0.88, 0.88, 0.97), (0.28, 0.24, 0.6), (1.0, 0.82, 0.22), INK, (0.88, 0.88, 0.97), (1.0, 0.82, 0.22))),
    'case_furnace': (s_furnace, P((0.2, 0.18, 0.19), (1.0, 0.46, 0.1), (0.5, 0.12, 0.07), (1.0, 0.86, 0.3), (0.08, 0.08, 0.09), (0.58, 0.6, 0.65), (1.0, 0.46, 0.1))),
    'case_hash': (s_hash, P((0.3, 0.74, 0.6), (0.74, 0.77, 0.82), (0.56, 0.36, 0.18), (0.42, 0.9, 1.0), INK, (0.42, 0.9, 1.0), (0.74, 0.77, 0.82))),
    'case_omen': (s_omen, P((0.38, 0.16, 0.48), (0.62, 0.26, 0.7), (0.2, 0.08, 0.25), (0.97, 0.95, 0.9), INK, (0.96, 0.76, 0.3), (0.62, 0.26, 0.7))),
    'case_patch': (s_patch, P((0.86, 0.66, 0.42), (0.36, 0.56, 0.86), (0.86, 0.32, 0.3), (0.96, 0.92, 0.8), (0.15, 0.12, 0.12), (0.96, 0.92, 0.8), (0.86, 0.32, 0.3))),
}
