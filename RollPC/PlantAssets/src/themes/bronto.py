# BRONTO - Hacked components (rank 7, T1), seed Cracked (rank 6, T1).
# Idea: dino cycad. A real cycad (sago palm) whose trunk is a long scaly dino neck with an orange dorsal crest.
# Pot = fossil stone pot (bone ribs, 3-toe footprint, moss), stem = scaly long-neck trunk with crest plates and a cream belly,
# bloom = cycad crown of arching pinnate fronds around an orange seed cone, leaves = big pinnate frond + coiled fiddlehead,
# fruits = hanging speckled dino-egg seeds, frond = stegosaurus back plates as leaf fan, vines = spiked dino-tail vine.
# Seed = speckled dino egg with a glowing crack and a cycad sprout.
import math
from pbase import *

LEAF, LEAF2, ORNG, TRUNK, SOILC = (0.20, 0.56, 0.26), (0.46, 0.76, 0.30), (0.98, 0.55, 0.14), (0.28, 0.56, 0.46), (0.20, 0.13, 0.10)
STONE, STONE2, BONE, BELLY, EGG = (0.74, 0.67, 0.55), (0.56, 0.49, 0.40), (0.96, 0.93, 0.80), (0.93, 0.86, 0.60), (0.95, 0.90, 0.74)
THEME = {
    'name': 'bronto',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ORNG, 'Body4': TRUNK, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': STONE2, 'Body3': LEAF2, 'Body4': BONE},
        'torso': {'Body': TRUNK, 'Body2': (0.38, 0.66, 0.52), 'Body3': ORNG, 'Body4': BELLY},
        'shoulders': {'Body': EGG, 'Body2': ORNG, 'Body3': TRUNK, 'Body4': LEAF},
        'reactor': {'Body': ORNG, 'Body2': (1.0, 0.76, 0.30), 'Body3': TRUNK, 'Body4': LEAF},
        'wings': {'Body': TRUNK, 'Body2': LEAF2, 'Body3': ORNG, 'Body4': LEAF},
        'core': {'Body': EGG, 'Body2': LEAF, 'Body3': ORNG, 'Body4': LEAF2},
    },
}


def pinnate(x, k, lk, base, yaw, L, rise, droop, n=7, lw=0.45, pitch=0.0, r0=0.07, lk2=None):
    """cycad frond: rachis along local +X (yaw about Y, pitch about Z), leaflet pairs along it"""
    f = x.sub(Ry(yaw) @ Rz(pitch), base)
    P = lambda t: (L * t, L * (rise * t - droop * t * t), 0.0)
    f.tube(k, [P(0), P(0.35), P(0.7), P(1.0)], r0, r0 * 0.45)
    for i in range(n):
        t = 0.18 + 0.8 * i / max(1, n - 1); p = P(t); w = lw * (1 - 0.55 * t)
        for s in (-1, 1):
            kk = lk2 if (lk2 and i % 2) else lk
            f.taper(kk, p, (p[0] + 0.16 + 0.1 * t, p[1] - 0.06, s * w), 0.2, 0.05, up=(0, 1, 0), t0=0.06, t1=0.04)
    return f, P(1.0)


def spots(x, k, c, r, n, seed=0, s=0.07):
    for i in range(n):
        a = 2.399 * i + seed; e = math.sin(1.7 * i + seed) * 0.9
        x.bc(k, (c[0] + r[0] * math.cos(a) * math.cos(e), c[1] + r[1] * math.sin(e), c[2] + r[2] * math.sin(a) * math.cos(e)), s)


def egg(x, R, c, r, k=B, spot=B2, crack=False):
    x.ball(k, c, (r * 0.8, r, r * 0.8), n=10)
    spots(x, spot, c, (r * 0.78, r * 0.95, r * 0.78), 9, seed=c[0], s=r * 0.11)
    if crack and R.at(1):
        for i in range(5):
            a = -0.6 + 0.3 * i; y = c[1] + r * 0.35 + (0.08 if i % 2 else -0.04)
            x.bc(GL, (c[0] + r * 0.62 * math.sin(a), y, c[2] + r * 0.62 * math.cos(a)), (0.06, 0.05, 0.04))


def legs(x, R):                                   # POT: fossil stone pot
    prof = [(0.0, 1.16, B), (0.3, 1.3, B), (2.56, 1.38, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.22, rim_out=0.06, band=0.42, clumps=B3)
    rr = lambda y: 1.3 + 0.08 * (y - 0.3) / 2.26
    for f in x.around(3, -75, 75):                                                 # fossil ribcage
        f.b(B4, rr(1.0) - 0.02, rr(1.0) + 0.07, 0.75, 2.3, -0.06, 0.06)
        for j, y in enumerate((0.95, 1.35, 1.75, 2.12)):
            w = 0.34 - 0.04 * j
            f.tube(B4, [(rr(y), y - 0.12, -w), (rr(y) + 0.05, y + 0.04, 0), (rr(y), y - 0.12, w)], 0.04, 0.035)
    f = x.sub(Ry(-D(52)))                                                          # 3-toe footprint (front side)
    f.b(B2, rr(1.0) - 0.02, rr(1.0) + 0.04, 0.85, 1.12, -0.16, 0.16)
    for a in (-0.5, 0, 0.5): f.st(B2, (rr(1.2), 1.1, 0), (rr(1.4) + 0.02, 1.42, math.sin(a) * 0.3), 0.11, 0.06, up=(1, 0, 0))
    for (a, y, w) in ((20, 2.5, 0.4), (-55, 2.4, 0.3), (60, 0.55, 0.25)):         # moss drips
        x.sub(Ry(-D(a))).b(B3, rr(y) - 0.02, rr(y) + 0.06, y - 0.35, y + 0.12, -w, w)
    x.sub(Ry(-D(-30)), (0.3, SOIL_Y, 0.1)).b(B4, 0.0, 0.5, 0.0, 0.08, -0.06, 0.06)   # bone on the soil
    x.bc(B4, (0.25, SOIL_Y + 0.06, -0.38), (0.08, 0.06, 0.08))


def torso(x, R):                                  # STEM: scaly long dino neck trunk + crest
    pts = [(0, 2.5, 0), (0.08, 3.5, 0.06), (-0.04, 4.6, 0.02), (0, 5.95, 0)]
    stem(x, R, pts, 0.5, 0.34, kinds=(B, B2), n=8, step=0.26, collar=B2, veins=False)
    for i in range(6):                                                             # cream belly scutes (front)
        y = 2.95 + 0.45 * i; r = 0.5 - 0.16 * (y - 2.5) / 3.4
        x.b(B4, -r * 0.55, r * 0.55, y, y + 0.3, r - 0.04, r + 0.06)
    for i in range(7):                                                             # dorsal crest plates (back)
        y = 2.9 + 0.44 * i; r = 0.5 - 0.16 * (y - 2.5) / 3.4; s = 0.42 - 0.035 * i
        x.hull(B3, [(sx, y, -r + 0.05) for sx in (-0.05, 0.05)] + [(sx, y + s * 1.1, -r + 0.05) for sx in (-0.05, 0.05)] +
               [(sx, y + s * 0.75, -r - s) for sx in (-0.04, 0.04)])
        if R.at(1) and i % 2 == 0: x.bc(GL, (0, y + s * 0.6, -r - s * 0.62), (0.06, 0.05, 0.05))
    for (a, y) in ((0.6, 3.3), (2.3, 3.9), (4.0, 3.4), (5.5, 4.4), (1.4, 4.8), (3.4, 5.2)):   # diamond leaf-base scales
        r = 0.5 - 0.16 * (y - 2.5) / 3.4
        x.sub(Ry(-a)).hull(B2, [(r - 0.02, y + dy, dz) for (dy, dz) in ((0.14, 0), (-0.14, 0), (0, 0.12), (0, -0.12))] + [(r + 0.06, y, 0)])
    vleaf(x, B2, D(-30), (0.25, 5.0, 0.1), 0.5, 0.26, rise=0.3, droop=0.2, th=0.06, n=3, r0=0.0)


def head(x, R):                                   # BLOOM: cycad crown around an orange cone
    neck(x, R, B4)
    x.cyl(B4, (0, 6.5, 0), 0.38, 0.5, n=8, r2=0.32)
    for i in range(9):                                                             # arching fronds
        a = 2 * math.pi * (i + 0.3) / 9
        pinnate(x, B, B if i % 2 else B2, (0, 7.0, 0), -a, 1.68, 0.42, 0.75, n=6, lw=0.42, pitch=D(8), lk2=B2)
    for i in range(3):                                                             # young upright fronds
        a = 2 * math.pi * i / 3 + 0.5
        pinnate(x, B2, B2, (0, 7.15, 0), -a, 0.95, 1.0, 0.45, n=4, lw=0.26, pitch=D(30))
    x.cyl(B3, (0, 7.15, 0), 0.34, 0.3, n=8)                                        # seed cone
    x.cyl(B3, (0, 7.42, 0), 0.3, 0.26, n=8, r2=0.2)
    x.cyl(B3, (0, 7.62, 0), 0.18, 0.16, n=8, r2=0.06)
    for j, y in enumerate((7.1, 7.38)):
        for i in range(6):
            a = 2 * math.pi * (i + 0.5 * j) / 6; r = 0.34 - 0.06 * j
            x.bc(GL if (R.at(1) and j == 1 and i % 2) else 'Body2', (r * math.cos(a), y, r * math.sin(a)), 0.05)
    if R.at(1): x.ring(GL, (0, 6.92, 0), 0.3, 0.42, 0.05, n=8)


def arms(x, R):                                   # LEAVES: big pinnate frond + coiled fiddlehead
    to = petiole(x, R, B, to=(0.8, 5.6, 0.05))
    pinnate(x, B, B2, to, D(-12), 2.05, 0.4, 1.05, n=8, lw=0.6, r0=0.09)
    pinnate(x, B2, B, (0.6, 5.5, -0.05), D(38), 1.4, 0.3, 0.9, n=5, lw=0.4)
    c = (0.95, 6.15, 0.2); q = [(0.75, 5.55, 0.15)]                               # fiddlehead coil
    for i in range(13):
        t = i / 12; r = 0.28 * (1 - 0.7 * t); a = math.pi + t * 2 * math.pi * 1.2
        q.append((c[0] + r * math.cos(a) + 0.2, c[1] + r * math.sin(a), c[2]))
    x.chain(B2, q, 0.07, 0.05)
    if R.at(1): x.bc(GL, q[-1], 0.05)


def shoulders(x, R):                              # FRUITS: hanging speckled dino-egg seeds
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.72, 0.1), (2.35, 6.6, 0.12)], 0.07, 0.05)
    for (top, r, cr) in (((1.4, 6.6, 0.05), 0.46, True), ((2.35, 6.6, 0.12), 0.36, False)):
        b = hang(x, B3, top, 0.1)
        x.cyl(B4, (b[0], b[1] - 0.02, b[2]), r * 0.5, 0.1, n=8)                   # green cup
        for i in range(5):
            a = 2 * math.pi * i / 5
            x.taper(B4, (b[0], b[1] - 0.05, b[2]), (b[0] + r * 0.62 * math.cos(a), b[1] - r * 0.5, b[2] + r * 0.62 * math.sin(a)), 0.12, 0.03)
        egg(x, R, (b[0], b[1] - r * 1.05, b[2]), r, k=B, spot=B2, crack=cr)
    x.bc(B2, (1.9, 6.62, 0.1), (0.1, 0.12, 0.1))


def reactor(x, R):                                # FROND: stegosaurus back plates as a leaf fan
    b = frond_mount(x, R, B3)
    for (ang, L, w, k) in ((90, 1.95, 0.62, B), (62, 1.45, 0.5, B2), (118, 1.45, 0.5, B2), (38, 1.0, 0.4, B), (142, 1.0, 0.4, B)):
        f = x.sub(Rz(D(ang - 90)), (0, b[1] - 0.15, -1.25))
        f.hull(k, [(0, 0.15, z) for z in (-0.06, 0.06)] + [(sx * w, L * 0.45, z) for sx in (-1, 1) for z in (-0.06, 0.06)] +
               [(sx * w * 0.4, L * 0.88, z) for sx in (-1, 1) for z in (-0.05, 0.05)] + [(0, L, 0)])
        f.hull(B2 if k == B else B, [(0, 0.35, -0.08), (0, 0.35, -0.1)] + [(sx * w * 0.6, L * 0.47, z) for sx in (-1, 1) for z in (-0.08, -0.1)] +
               [(0, L * 0.82, -0.08), (0, L * 0.82, -0.1)])
        f.st(GL if R.at(1) else B3, (0, 0.3, 0.07), (0, L * 0.8, 0.07), 0.05, 0.04)
    pinnate(x, B4, B4, (0, b[1] - 0.2, -1.05), D(90), 1.0, 0.5, 0.9, n=4, lw=0.3, pitch=D(-30))


def wings(x, R):                                  # VINES: spiked dino-tail vine
    s = vine_root(x, R, B)
    tail = [s, (1.35, 6.3, -1.3), (2.25, 6.7, -1.6), (3.05, 6.3, -1.8), (3.35, 5.5, -1.9), (3.0, 4.95, -1.95)]
    c = crv(tail, 12)
    for i in range(12):
        r = 0.17 - 0.11 * i / 11; x.st(B if i % 2 else B4, tuple(c[i]), tuple(c[i + 1]), 2 * r, 2 * r)
        if i % 2 == 0 and i < 10: x.bc(B2, tuple(c[i] + Vector((0, r * 0.9, 0))), (r * 0.5, r * 0.35, r * 0.5))
    for i, t in enumerate((0.75, 0.85, 0.95)):                                      # thagomizer spikes
        p = crv(tail, 20)[int(t * 20)]
        for sgn in (-1, 1):
            x.shard(B3, tuple(p), tuple(p + Vector((0.12, 0.34 * sgn, 0.06))), 0.07, n=4, tip=0.6)
    if R.at(1): x.bc(GL, tuple(c[-1]), 0.06)
    pinnate(x, B2, B2, (1.35, 6.3, -1.3), D(-25), 0.9, 0.9, 0.3, n=4, lw=0.26)
    pinnate(x, B4, B4, (2.25, 6.7, -1.6), D(-5), 0.8, 0.7, 0.4, n=4, lw=0.24)


def core(x, R):                                   # SEED: speckled dino egg with a glowing crack + sprout
    seed_base(x, R, DK)
    for a in range(7):                                                              # stick nest
        t = 2 * math.pi * a / 7
        x.st(B3 if a % 2 else DK, (0.75 * math.cos(t), -0.72, 0.75 * math.sin(t)), (0.75 * math.cos(t + 1.2), -0.62, 0.75 * math.sin(t + 1.2)), 0.08)
    x.ball(B, (0, -0.05, 0), (0.78, 0.98, 0.78), n=12)
    spots(x, B2, (0, -0.05, 0), (0.76, 0.94, 0.76), 12, seed=0.3, s=0.09)
    zz = [(-0.55, 0.45), (-0.3, 0.62), (-0.1, 0.42), (0.12, 0.64), (0.34, 0.44), (0.55, 0.6)]
    for (u0, y0), (u1, y1) in zip(zz[:-1], zz[1:]):
        x.st(GL if R.at(1) else DK, (u0, y0, 0.62), (u1, y1, 0.62), 0.07, 0.06, up=(0, 0, 1))
    x.st(B4, (0, 0.85, 0), (0.05, 1.3, 0), 0.1)
    pinnate(x, B4, B2, (0.05, 1.25, 0), D(-20), 0.5, 0.3, 0.25, n=3, lw=0.22)
    pinnate(x, B4, B2, (0.05, 1.25, 0), D(160), 0.5, 0.3, 0.25, n=3, lw=0.22)
