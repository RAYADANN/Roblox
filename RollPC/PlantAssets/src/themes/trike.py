# TRIKE - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: TRICERATOPS-FRILL CYCAD (plant first: a blue cycad whose crown is a triceratops frill). Pot = fossil stone pot
# with embedded bones, a dino footprint and a glowing amber chunk; stem = scaly cycad trunk with leaf-base scales;
# bloom = huge orange frill shield (fan of plates with burgundy spots, bone spikes on the scalloped edge, glowing
# radiating veins) behind a central cycad cone "head" with eyes, two long bone brow horns and a nose horn, a collar
# of short blue cycad fronds, orbiting shards (T3); leaves = blue pinnate cycad fronds; fruits = clusters of round
# orange cycad seeds; frond = back fan of blue fronds; vines = unfurling cycad fiddleheads. Seed = spotted dino egg with
# a mini frill and horns + spinning frill-plate ring.
# Differs from bronto (long-neck cycad) and drake (dragon): frill shield + 3 horns, blue cycad foliage, fossil pot.
import math
from mathutils import Vector
from pbase import *

FRILL, BURG, BONE, BLUE, STONE, STONE2, SEEDO = (0.96, 0.48, 0.18), (0.60, 0.12, 0.20), (0.96, 0.90, 0.74), \
    (0.24, 0.40, 0.82), (0.62, 0.56, 0.48), (0.46, 0.41, 0.35), (1.0, 0.36, 0.12)
THEME = {
    'name': 'trike',
    'colors': {'Body': FRILL, 'Body2': BURG, 'Body3': BONE, 'Body4': BLUE, 'Dark': (0.12, 0.08, 0.06),
               'Ring1': FRILL, 'Ring2': BONE},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': STONE2, 'Body3': BONE, 'Body4': (1.0, 0.62, 0.10)},
        'torso': {'Body': (0.55, 0.36, 0.20), 'Body2': BURG, 'Body3': BONE, 'Body4': BLUE},
        'arms': {'Body': BLUE, 'Body2': (0.16, 0.27, 0.62), 'Body3': BONE, 'Body4': FRILL},
        'shoulders': {'Body': SEEDO, 'Body2': BURG, 'Body3': BONE, 'Body4': BLUE},
        'reactor': {'Body': BLUE, 'Body2': (0.16, 0.27, 0.62), 'Body3': BONE, 'Body4': FRILL},
        'wings': {'Body': BLUE, 'Body2': (0.16, 0.27, 0.62), 'Body3': BONE, 'Body4': FRILL},
    },
}
EGG = [(0.0, 0.0), (0.15, 0.62), (0.4, 0.9), (0.65, 0.88), (0.85, 0.66), (1.0, 0.3), (1.06, 0.0)]


def frill(f, R, rx, ry, n=9, spikes=True, spots=True, glow=True):
    """frill shield in local frame f (local XY plane, face +Z): fan of n plates from the hub, scalloped rim + bone spikes"""
    pts = []
    for i in range(n + 1):
        a = math.pi * i / n; pts.append(Vector((rx * math.cos(a), ry * math.sin(a), 0)))
    for i in range(n):
        p0, p1 = pts[i], pts[i + 1]; m = (p0 + p1) * 0.5 * 1.06
        z0 = 0.004 * (i % 2)
        f.hull(B, [(0, 0, z0 + dz) for dz in (-0.06, 0.06)] +
               [tuple(p + Vector((0, 0, z0 + dz))) for p in (p0 * 0.98, m, p1 * 0.98) for dz in (-0.06, 0.06)])
        f.st(B2, (0, 0, 0.07), tuple(p0 * 0.97 + Vector((0, 0, 0.07))), 0.07, 0.04, up=(0, 0, 1))
        if spikes: f.shard(B3, tuple(m * 0.98), tuple(m * 1.16), 0.09 * max(rx, ry) / 1.5, n=4, tip=0.4)
        if spots: puff(f, B2, tuple(m * 0.62 + Vector((0, 0, 0.06))), 0.13 * max(rx, ry) / 1.5, ry=0.03, n=6, M=Rx(D(90)))
        if glow and R.at(2): f.st(GL, tuple(m * 0.2 + Vector((0, 0, 0.08))), tuple(m * 0.5 + Vector((0, 0, 0.08))), 0.04, 0.03, up=(0, 0, 1))
    f.st(B2, (0, 0, 0.07), tuple(pts[-1] * 0.97 + Vector((0, 0, 0.07))), 0.07, 0.04, up=(0, 0, 1))


def legs(x, R):                                   # POT: fossil stone pot, bones, footprint, amber
    prof = [(0.0, 1.0, B), (0.3, 1.16, B), (1.0, 1.26, B), (1.9, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=10, rim_h=0.24, rim_out=0.1, band=0.55, clumps=B2)
    for i, f in enumerate(x.around(5, -84, 84)):                             # stone blocks
        f.b(B2 if i % 2 else B, 1.18, 1.3, 1.6 + 0.15 * (i % 2), 2.2, -0.24, 0.24)
    for f in x.around(1, -30, -30):                                          # embedded bone (femur)
        f.st(B3, (1.28, 0.95, -0.42), (1.28, 1.35, 0.42), 0.12, 0.1, up=(1, 0, 0))
        for dz in (-0.48, 0.48):
            puff(f, B3, (1.28, 0.93 if dz < 0 else 1.37, dz), 0.1, n=6)
    for f in x.around(1, 45, 45):                                            # three-toed footprint
        f.b(DK, 1.25, 1.29, 0.85, 1.15, -0.12, 0.12)
        for a in (-35, 0, 35):
            f.sub(Rx(D(a)), (1.27, 1.15, 0)).b(DK, -0.02, 0.02, 0.0, 0.3, -0.05, 0.05)
    puff(x, GL if R.at(2) else B4, (0.65, SOIL_Y + 0.1, 0.55), 0.16, n=6)
    x.shard(B3, (0.9, SOIL_Y - 0.05, -0.35), (1.05, SOIL_Y + 0.3, -0.45), 0.08, n=4, tip=0.4)


def torso(x, R):                                  # STEM: scaly cycad trunk with leaf-base scales
    pts = [(0, 2.5, 0), (0.02, 3.6, 0.02), (-0.02, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.46, 0.36, kinds=(B, B), n=8, collar=B2)
    for row in range(7):
        y = 2.85 + 0.42 * row; r = 0.45 - 0.012 * row
        for i in range(6):
            a = 2 * math.pi * (i + 0.5 * (row % 2)) / 6; d = Vector((math.cos(a), 0, math.sin(a)))
            x.shard(B2 if (i + row) % 3 == 0 else B, tuple(d * (r - 0.05) + Vector((0, y - 0.12, 0))), tuple(d * (r + 0.1) + Vector((0, y + 0.1, 0))), 0.09, n=4, tip=0.35)
    if R.at(1): vein(x, R, [(0.0, 3.0, 0.47), (0.03, 4.0, 0.47), (0.0, 5.0, 0.42)], t=1, w=0.05)


def head(x, R):                                   # BLOOM: frill shield + cycad cone head with 3 horns + frond collar
    neck(x, R, B2)
    for i in range(7):                                                       # collar of short blue fronds
        a = D(90 + 360 * (i + 0.5) / 7)
        palm_frond(x, B4, (0.3 * math.cos(a), 6.4, 0.3 * math.sin(a)), Ry(-a) @ Rz(D(18)), 1.05, 0.5, n=4, rise=0.3, droop=0.75, th=0.06, rib=B2)
    frill(x.sub(Rx(D(-16)), (0, 6.75, -0.5)), R, 1.62, 1.16, n=9)
    lathe(x, B, (0, 6.45, 0.05), [(0.0, 0.3), (0.3, 0.55), (0.65, 0.62), (0.95, 0.52), (1.2, 0.3), (1.32, 0.0)], n=10,
          lobes=6, dent=0.1, kinds=(B, B2), M=Rx(D(18)))                       # cycad cone head
    for sd in (1, -1):
        eyeball(x, (0.3 * sd, 7.15, 0.55), 0.15, look=(0.25 * sd, 0.1, 1), white=B3, iris=DK, pupil=EY)
        x.st(B2, (0.14 * sd, 7.32, 0.62), (0.46 * sd, 7.28, 0.5), 0.08, 0.08)
        horn(x, B3, [(0.28 * sd, 7.35, 0.35), (0.42 * sd, 7.75, 0.65), (0.5 * sd, 8.05, 1.15)], 0.13, 0.02, n=6, seg=6)
    horn(x, B3, [(0, 6.75, 0.62), (0, 6.95, 0.92), (0, 7.12, 1.12)], 0.1, 0.02, n=5, seg=4)
    if R.at(3):
        orbit(x, (0, 7.25, -0.2), 1.62, 9, M=Rx(D(14)), kinds=(GL, B3, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: blue pinnate cycad fronds
    petiole(x, R, B2, to=(0.6, 5.45, 0.05))
    palm_frond(x, B, (0.6, 5.45, 0.08), Rz(D(10)) @ Rx(D(62)), 2.45, 0.85, n=8, rise=0.45, droop=1.0, th=0.07,
               rib=GL if R.at(2) else B3, kinds=(B, B2))
    palm_frond(x, B2, (0.6, 5.35, 0.02), Rz(D(-40)) @ Rx(D(70)), 1.85, 0.7, n=6, rise=0.25, droop=0.8, th=0.07, rib=B3)
    if R.at(3): motes(x, (2.0, 5.1, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: clusters of round orange cycad seeds
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, s) in (((1.3, 6.55, 0.0), 0.8), ((2.4, 6.55, 0.05), 0.68)):
        b = Vector(hang(x, B2, p, 0.12, 0.05))
        x.cyl(B4, tuple(b + Vector((0, -0.04, 0))), 0.12 * s, 0.1, n=6)
        for (dx, dy, dz, r) in ((0.0, -0.3, 0.0, 0.24), (0.2, -0.55, 0.08, 0.2), (-0.18, -0.55, 0.06, 0.2), (0.0, -0.78, 0.0, 0.17)):
            c = b + Vector((dx, dy, dz)) * s
            puff(x, B, tuple(c), r * s, n=8)
            puff(x, B2, tuple(c + Vector((0, 0, r * s * 0.9))), r * s * 0.25, ry=0.03, n=6, M=Rx(D(90)))
        if R.at(2): puff(x, GL, tuple(b + Vector((0.05, -0.3, 0.25)) * s), 0.06, n=6)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: back fan of blue cycad fronds
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((58, 1.4), (74, 1.85), (90, 2.1), (106, 1.85), (122, 1.4))):
        palm_frond(x, B if i % 2 == 0 else B2, (0, 4.8, -1.15 - 0.07 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, 0.6, n=6, rise=0.1,
                   droop=0.25, th=0.07, rib=GL if (R.at(2) and i == 2) else B3)
    puff(x, B4, (0, 4.8, -1.05), 0.22, n=8)
    if R.at(3): orbit(x, (0, 5.9, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def fiddle(x, R, pts, r0):
    """unfurling cycad fiddlehead: rachis along pts ending in a crozier spiral, leaflet ticks along it"""
    c = crv(pts, 8); e = c[-1]; d = (c[-1] - c[-2]).normalized(); up = Vector((0, 1, 0))
    side = d.cross(Vector((0, 0, 1))).normalized()
    if side.y < 0: side = -side
    sp = [e + (d * math.sin(t * 5.0) + side * (1 - math.cos(t * 5.0))) * 0.32 * (1 - t * 0.55) for t in [i / 9 for i in range(10)]]
    allp = [tuple(p) for p in c] + [tuple(p) for p in sp[1:]]
    x.chain(B, allp, r0, 0.05, step=0.1)
    for i in range(1, 8):
        a, b = c[i], c[i + 1]; dd = (b - a).normalized(); s2 = dd.cross(Vector((0, 0, 1))).normalized()
        for sg in (1, -1):
            x.taper(B2 if i % 2 else B, tuple(a), tuple(a + (s2 * sg + dd * 0.6).normalized() * (0.42 - 0.03 * i)), 0.14, 0.03,
                    up=(0, 0, 1), t0=0.05 + 0.01 * (i % 2), t1=0.04)
    return sp[-1]


def wings(x, R):                                  # VINES: unfurling cycad fiddleheads
    s = vine_root(x, R, B2)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.75, 7.2, -1.5)], 0.11), ([s, (1.2, 5.1, -1.3), (2.0, 4.5, -1.5), (2.65, 4.1, -1.6)], 0.1)):
        e = fiddle(x, R, pts, r0)
        puff(x, GL if R.at(2) else B4, tuple(e), 0.08, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: spotted dino egg with mini frill + horns, spinning plate ring
    seed_base(x, R, DK)
    lathe(x, B3, (0, -1.0, 0), [(y * 2.15, q * 0.8) for (y, q) in EGG], n=12)
    for i in range(9):
        a = 2 * math.pi * i / 9 + 0.2 * (i % 2); y = -0.55 + 0.4 * (i % 3)
        r = 0.79 if y < 0.1 else 0.7
        puff(x, B2, (r * math.cos(a), y, r * math.sin(a)), 0.1, ry=0.03, n=6, M=Vector((math.cos(a), 0, math.sin(a))).to_track_quat('Y', 'Z').to_matrix())
    frill(x.sub(Rx(D(-10)), (0, 0.75, -0.25)), R, 0.85, 0.62, n=7, spots=False, glow=False)
    for sd in (1, -1): horn(x, B3, [(0.22 * sd, 0.85, 0.35), (0.3 * sd, 1.15, 0.6), (0.33 * sd, 1.35, 0.85)], 0.08, 0.015, n=5, seg=4)
    if R.at(1):
        pts = [(0.0, 0.45, 0.76), (0.15, 0.2, 0.79), (-0.05, -0.05, 0.8), (0.1, -0.3, 0.78)]
        for a, b in zip(pts[:-1], pts[1:]): x.st(GL, a, b, 0.06, 0.06, up=(0, 0, 1))
    for i in range(8):                                                       # Ring1 frill plates, Ring2 spikes (XY plane)
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        x.hull('Ring1', [tuple(d * 1.0 + tg * s1 + Vector((0, 0, z))) for s1 in (-0.22, 0.22) for z in (-0.05, 0.05)] +
               [tuple(d * 1.25 + tg * s1 * 0.6 + Vector((0, 0, z))) for s1 in (-0.22, 0.22) for z in (-0.05, 0.05)])
        x.shard('Ring2', tuple(d * 1.24), tuple(d * 1.44), 0.06, n=4, tip=0.4)
    torus(x, 'Ring1', (0, 0, 0), 1.0, 0.05, M=Rx(D(90)), n=16, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
