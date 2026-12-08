# KNIGHT - Exploit components (rank 13, T2: the top of wave 6), seed Zero-Day (T2 via THEME['tierup']).
# Idea: armoured silver thistle. Plant first: a real thistle (spiny pinnatifid leaves, winged spiny stem, globe flower
# heads of overlapping bracts with a purple brush on top) where the bracts are steel armour scales, the globe reads as
# a knight's helm (visor slit with glowing Eyes) and the purple brush is its plume. Top-tier wow: glowing veins on
# bracts/leaves, floating shard bits, gold crest bands. Pot = plated steel pot with crenellated rim and two heater
# shields, stem = spiny-winged stalk with gorget plates, bloom = BIG helm thistle with plume and spiny bract collar,
# leaves = spiny silver thistle leaf + bud, fruits = two helm thistle buds, frond = spear-fan of spiny leaves behind a
# bract shield, vines = tendrils with purple pennant leaves and floating thistle-down. Seed = helm thistle seed with a
# spinning pappus ring (Ring1 steel filaments / Ring2 gold beads).
import math
from mathutils import Vector
from pbase import *

STEEL, STEEL2, PURP, PURP2, LEAF, LEAF2, GOLD, INK = (0.62, 0.68, 0.78), (0.42, 0.48, 0.60), (0.60, 0.22, 0.86), (0.84, 0.46, 1.0), (0.38, 0.58, 0.46), (0.55, 0.72, 0.56), (0.98, 0.76, 0.24), (0.15, 0.14, 0.22)
THEME = {
    'name': 'knight', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': STEEL, 'Body3': PURP, 'Body4': GOLD, 'Dark': INK, 'Ring1': STEEL, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': STEEL2, 'Body2': STEEL, 'Body3': PURP, 'Body4': GOLD},
        'head': {'Body': STEEL, 'Body2': STEEL2, 'Body3': PURP, 'Body4': PURP2},
        'shoulders': {'Body': STEEL, 'Body2': STEEL2, 'Body3': PURP, 'Body4': PURP2},
        'reactor': {'Body': LEAF, 'Body2': STEEL, 'Body3': PURP, 'Body4': GOLD},
        'wings': {'Body': LEAF, 'Body2': PURP, 'Body3': STEEL, 'Body4': PURP2},
        'core': {'Body': STEEL, 'Body2': STEEL2, 'Body3': PURP, 'Body4': PURP2},
    },
}


def helm_thistle(x, R, c, s, M=None, k=B, k2=B2, pl=B3, pl2=B4, visor=True, rows=4, n=9, plume=14, ps=1.0):
    # thistle flower head = knight's helm: globe of overlapping steel bract scales, visor slit, purple brush plume
    f = x.sub(M, c); r = 0.72 * s
    puff(f, k2, (0, 0, 0), r * 0.92, ry=r * 0.86, n=8)
    for j in range(rows):                                                            # bract scales, bottom -> top
        e0 = -0.85 + 1.35 * j / rows; e1 = e0 + 0.62
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / n
            d0 = Vector((math.cos(a) * math.cos(e0), math.sin(e0), math.sin(a) * math.cos(e0)))
            d1 = Vector((math.cos(a) * math.cos(e1), math.sin(e1), math.sin(a) * math.cos(e1)))
            p0 = d0 * r * (1.0 + 0.03 * j); p1 = d1 * r * (1.12 + 0.03 * j) + Vector((0, 0.05 * s, 0))
            nrm = ((d0 + d1) / 2).normalized()
            f.blade(k if (i + j) % 2 else k2, tuple(p0), tuple(p1), 0.42 * s * math.cos((e0 + e1) / 2) + 0.12 * s, th=0.06 + 0.008 * (j % 2),
                    up=tuple(nrm), mid=0.35, base=0.7)
            if R.at(2) and j == rows - 1 and i % 3 == 0: f.st(GL, tuple(p0 * 1.03), tuple(p0.lerp(p1, 0.7) * 1.04), 0.035, 0.035)
    f.ring(k2, (0, r * 0.72, 0), r * 0.62, r * 0.8, 0.1 * s, n=10)  # crest band
    if visor:                                                                        # visor slit (front +Z)
        f.b(DK, -0.46 * r, 0.46 * r, 0.02 * r, 0.24 * r, 0.82 * r, 1.08 * r)
        f.b(EY if R.at(1) else k2, -0.38 * r, 0.38 * r, 0.07 * r, 0.19 * r, 1.0 * r, 1.12 * r)
        f.b(k, -0.06 * r, 0.06 * r, -0.4 * r, 0.28 * r, 1.04 * r, 1.14 * r)            # nasal bar
    for i in range(plume):                                                           # purple brush plume
        a = 2 * math.pi * i / plume; e = D(55 + 25 * ((i * 5) % 3) / 2)
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        b0 = Vector((0, r * 0.7, 0)) + d * r * 0.15
        f.shard(pl if i % 2 else pl2, tuple(b0), tuple(b0 + d * s * ps * (0.62 + 0.18 * ((i * 3) % 4) / 3)), 0.07 * s, n=4, tip=0.5)
    f.shard(pl2, (0, r * 0.75, 0), (0, r * 0.75 + 0.8 * s * ps, 0), 0.09 * s, n=5, tip=0.5)
    return f


def spiny_leaf(x, R, base, M, L, W, k=B, sp=B2, lobes=4, th=0.09, droop=0.3, vein=True):
    # thistle leaf: narrow midrib blade + pointed side lobes, each tipped with a steel spine
    f = x.sub(M, base); rise = 0.12
    vleaf(f, k, 0.0, (0, 0, 0), L, W * 0.34, rise=rise, droop=droop, th=th, n=6, r0=0.0)
    for i in range(lobes):
        t = 0.18 + 0.62 * i / max(1, lobes - 1); y = rise * t - droop * t * t; sc = 1.0 - 0.35 * t
        for sg in (-1, 1):
            a = Vector((L * t, y, 0)); b = Vector((L * t + W * 0.32 * sc, y + 0.04, sg * W * 0.62 * sc))
            f.blade(k, tuple(a), tuple(b), W * 0.3 * sc, th=th * (0.85 - 0.08 * (i % 2)), up=(0, 1, 0), mid=0.4, base=0.9)
            dv = (b - a).normalized(); f.shard(sp, tuple(b - dv * 0.03), tuple(b + dv * 0.2 * sc + Vector((0, 0.02, 0))), 0.025, n=4, tip=0.6)
    yt = rise - droop; f.shard(sp, (L - 0.02, yt, 0), (L + 0.25, yt - 0.03, 0), 0.03, n=4, tip=0.6)
    if vein and R.at(2):
        f.st(GL, (0.05, th * 0.5 + 0.01, 0), (L * 0.5, rise * 0.5 - droop * 0.25 + th * 0.5 + 0.01, 0), 0.04, 0.03)
        f.st(GL, (L * 0.5, rise * 0.5 - droop * 0.25 + th * 0.5 + 0.01, 0), (L * 0.85, rise * 0.85 - droop * 0.72 + th * 0.5 + 0.01, 0), 0.035, 0.03)
    return f


def shield(x, k, field, cross, c, M, s):
    # heater shield in the local XY plane (face +Z): steel rim, purple field, gold cross
    f = x.sub(M, c)
    def sh(k_, sc, z0, z1):
        pts = [(-0.5, 0.55), (0.5, 0.55), (0.5, 0.0), (0.32, -0.42), (0.0, -0.66), (-0.32, -0.42), (-0.5, 0.0)]
        f.hull(k_, [(px * s * sc, py * s * sc, z) for (px, py) in pts for z in (z0, z1)])
    sh(k, 1.0, -0.05, 0.03); sh(field, 0.84, 0.0, 0.07)
    f.b(cross, -0.07 * s, 0.07 * s, -0.42 * s, 0.4 * s, 0.05, 0.1)
    f.b(cross, -0.34 * s, 0.34 * s, 0.1 * s, 0.22 * s, 0.05, 0.1)


def legs(x, R):                                   # POT: plated steel pot, crenellated rim, heater shields
    prof = [(0.0, 0.95, B), (0.2, 1.08, B), (1.3, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.45, clumps=B3)
    for (y0, y1, r0) in ((0.65, 0.8, 1.13), (2.05, 2.2, 1.27)): x.hring(B2, y0, y1, r0, r0 + 0.06, 12)
    for i, f in enumerate(x.around(5, -84, 84)):                                     # crenels on the rim
        if i % 2 == 0: f.b(B2, 1.24, 1.44, 2.8, 2.98, -0.16, 0.16)
        f.bc(B4, (1.29, 2.12, 0.0), (0.03, 0.05, 0.05))
    for (yaw, yy) in ((18, 1.35), (64, 1.35)):
        g = x.sub(Ry(-D(yaw)), (0, 0, 0)); shield(g, B2, B3, B4, (1.28, yy, 0), Ry(D(90)), 0.82)
    for (p, M) in (((0.55, SOIL_Y + 0.04, 0.35), Ry(D(20))), ((0.45, SOIL_Y + 0.04, -0.5), Ry(D(-40)))):
        spiny_leaf(x, R, p, M @ Rz(D(25)), 0.55, 0.3, k=B, sp=B2, lobes=2, th=0.07, droop=0.15, vein=False)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.34, 0.72, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: spiny-winged stalk with gorget plates
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B), n=8, collar=B2)
    for i in range(3):                                                               # spiny stem wings
        a = 2 * math.pi * i / 3 + 0.5; ca, sa = math.cos(a), math.sin(a)
        x.hull(B, [(ca * rr, y, sa * rr) for (rr, y) in ((0.3, 2.8), (0.3, 4.9), (0.62, 3.4), (0.56, 4.4)) for _ in (0,)] +
               [(ca * rr - sa * 0.04, y, sa * rr + ca * 0.04) for (rr, y) in ((0.3, 2.8), (0.62, 3.4), (0.56, 4.4), (0.3, 4.9))])
        for y, rr in ((3.3, 0.6), (3.85, 0.64), (4.4, 0.57)):
            x.shard(B2, (ca * rr, y, sa * rr), (ca * (rr + 0.26), y + 0.1, sa * (rr + 0.26)), 0.03, n=4, tip=0.6)
        vein(x, R, [(ca * 0.33, 2.9, sa * 0.33), (ca * 0.55, 3.6, sa * 0.55), (ca * 0.33, 4.8, sa * 0.33)], t=2, w=0.03)
    for (y, r) in ((5.1, 0.42), (5.32, 0.4), (5.54, 0.38)):                          # gorget plates
        x.cyl(B2, (0, y, 0), r, 0.16, n=8, r2=r - 0.06)
    x.cyl(B4, (0, 5.72, 0), 0.37, 0.07, n=8)


def head(x, R):                                   # BLOOM: helm thistle with plume + spiny bract collar
    neck(x, R, B2)
    for i in range(7):
        a = 2 * math.pi * i / 7 + 0.25
        spiny_leaf(x, R, (0.2 * math.cos(a), 6.25, 0.2 * math.sin(a)), Ry(-a) @ Rz(D(22)), 1.05, 0.42, k=B2, sp=B, lobes=2, th=0.07, droop=0.25)
    helm_thistle(x, R, (0, 6.92, 0.0), 1.12, rows=4, n=10, plume=16, ps=0.68)
    if R.at(2):
        motes(x, (0, 7.3, 0), 1.75, 10, (GL, B4), seed=83, size=0.06, yr=0.8, shard=True)
        x.ring(GL, (0, 6.42, 0), 0.5, 0.56, 0.05, n=10)


def arms(x, R):                                   # LEAVES: big spiny silver thistle leaf + bud
    to = petiole(x, R, B, to=(0.95, 5.7, 0.05))
    spiny_leaf(x, R, to, Ry(D(-5)) @ Rz(D(-2)) @ Rx(D(40)), 1.82, 1.0, k=B, sp=B2, lobes=4, droop=0.45)
    x.tube(B, [(0.5, 5.45, 0.0), (0.8, 5.05, 0.25), (1.05, 4.75, 0.35)], 0.07, 0.06)
    spiny_leaf(x, R, (1.05, 4.75, 0.35), Ry(D(-30)) @ Rz(D(-15)) @ Rx(D(45)), 1.2, 0.62, k=B, sp=B2, lobes=3, droop=0.35)
    x.tube(B, [(0.6, 5.5, -0.1), (0.85, 5.85, -0.3), (0.95, 6.0, -0.35)], 0.05, 0.04)
    helm_thistle(x, R, (0.95, 6.15, -0.35), 0.3, k=B2, k2=B2, pl=B3, pl2=B3, visor=False, rows=3, n=7, plume=7)
    if R.at(2): motes(x, (2.0, 6.1, 0.1), 0.5, 5, (GL,), seed=6, size=0.05, yr=0.25, shard=True)


def shoulders(x, R):                              # FRUITS: two helm thistle buds
    to = twig(x, R, B2, to=(1.35, 5.3, 0.05))
    x.tube(B2, [to, (1.9, 5.1, 0.08), (2.38, 4.95, 0.1)], 0.07, 0.05)
    x.cyl(B2, (1.35, 5.38, 0.05), 0.16, 0.18, n=8)
    helm_thistle(x, R, (1.35, 5.85, 0.05), 0.56, rows=3, n=9, plume=10)
    x.cyl(B2, (2.38, 5.04, 0.1), 0.13, 0.16, n=8)
    helm_thistle(x, R, (2.38, 5.42, 0.1), 0.42, rows=3, n=8, plume=8, M=Rz(D(-10)))
    for sg in (-1, 1): x.shard(B2, (1.9, 5.12, 0.08), (1.9 + 0.12 * sg, 5.35, 0.08 + 0.15), 0.03, n=4, tip=0.6)
    if R.at(2): motes(x, (1.9, 5.8, 0.1), 0.7, 6, (GL,), seed=8, size=0.05, yr=0.45, shard=True)


def reactor(x, R):                                # FROND: spear-fan of spiny leaves behind a bract shield
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((58, 1.35), (74, 1.65), (90, 1.8), (106, 1.65), (122, 1.35))):
        spiny_leaf(x, R, (0, 4.95, -1.1 - 0.07 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, 0.5, k=B, sp=B2, lobes=3, droop=0.05)
    shield(x, B2, B3, B4, (0, 5.0, -0.95), None, 1.15)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -0.84, -0.82)
        motes(x, (0, 6.0, -1.4), 0.75, 7, (GL, B4), seed=10, size=0.05, yr=0.75, shard=True)


def pennant(x, k, top, L, W, M=None):
    # swallow-tail banner leaf hanging from 'top' (face +Z)
    f = x.sub(M, top)
    f.hull(k, [(px, py, z) for (px, py) in ((0, 0), (L, 0), (L * 0.75, -W * 0.5), (L, -W), (0, -W)) for z in (-0.04, 0.04)])


def wings(x, R):                                  # VINES: tendrils with pennant leaves + floating thistle-down
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.45, -1.2), (2.2, 7.0, -1.45), (3.0, 7.2, -1.55)], 0.09, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.7, 5.0, -1.55)], 0.08, 0.05)
    for (p, L, W, kk) in (((1.4, 6.45, -1.2), 0.75, 0.55, B2), ((2.2, 7.0, -1.45), 0.7, 0.5, B4), ((2.0, 5.0, -1.5), 0.65, 0.45, B2)):
        pennant(x, kk, p, L, W, M=Ry(D(-8)))
        x.st(B3, (p[0], p[1], p[2]), (p[0] + L, p[1], p[2] + 0.02), 0.05, 0.05)
    spiny_leaf(x, R, (2.7, 5.0, -1.55), Ry(D(-5)) @ Rz(D(-20)) @ Rx(D(70)), 0.75, 0.36, k=B, sp=B3, lobes=2, droop=0.2)
    for i, c in enumerate(((3.05, 7.45, -1.6), (2.5, 7.65, -1.5), (3.15, 5.6, -1.6))):   # floating thistle-down
        for j in range(6):
            a = 2 * math.pi * j / 6 + 0.3 * i; d = Vector((math.cos(a), math.sin(a), 0.2))
            x.shard(GL if R.at(2) else B3, c, tuple(Vector(c) + d * 0.22), 0.015, n=4, tip=0.5)
        x.bc(B3, (c[0], c[1] - 0.12, c[2]), 0.04)
    if R.at(2): motes(x, (2.4, 6.0, -1.4), 0.8, 6, (GL,), seed=22, size=0.05, yr=0.85, shard=True)


def core(x, R):                                   # SEED: helm thistle seed + pappus ring
    seed_base(x, R, DK)
    helm_thistle(x, R, (0, -0.35, 0), 0.85, rows=3, n=9, plume=10)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 8, (GL,), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.22
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.05, 0.05, up=(0, 0, 1))
    for i in range(12):                                                              # pappus filaments + gold beads
        a = 2 * math.pi * i / 12; d = Vector((math.cos(a), math.sin(a), 0))
        x.shard('Ring1', tuple(d * 1.22), tuple(d * 1.44), 0.03, n=4, tip=0.6)
        if i % 2 == 0: x.ball('Ring2', tuple(d * 1.22), 0.07, n=6)
