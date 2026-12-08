# JACK - Zero-Day components (rank 11 -> T2 via THEME['tierup']), seed Root (T2).
# Idea: jack-o'-lantern pumpkin plant. Plant first: dark pumpkin vine with big palmate leaves and curly tendrils whose
# bloom IS a big ribbed jack-o'-lantern (lathe lobes) with a glowing carved face (Eyes), small carved / ghost pumpkins
# hanging as fruits. (Differs from gourd: orange ribbed pumpkins + carved glowing faces, spooky dark vine palette.)
# Pot = squat carved pumpkin pot (ribs + glowing grin), stem = dark twisted vine with tendril curls, bloom = big
# jack-o'-lantern on a collar of leaves with a curly stalk, leaves = palmate pumpkin leaves + pumpkin flower,
# fruits = carved mini pumpkin + pale ghost pumpkin, frond = fan of pumpkin leaves with tendrils and a lantern pod,
# vines = curly vines with hanging mini lanterns. Seed = mini jack-o'-lantern seed with a curly stem (tige) and a
# spinning ring of pumpkin seeds (Ring1).
import math
from mathutils import Vector
from pbase import *

ORG, ORG2, VINE, VINE2, STALK, GHOST, NIGHT = (1.0, 0.50, 0.07), (0.90, 0.36, 0.04), (0.18, 0.40, 0.16), (0.32, 0.56, 0.22), (0.42, 0.30, 0.14), (0.95, 0.92, 0.80), (0.14, 0.08, 0.16)
THEME = {
    'name': 'jack', 'tierup': (10, 2),
    'colors': {'Body': VINE, 'Body2': VINE2, 'Body3': ORG, 'Body4': ORG2, 'Dark': NIGHT, 'Ring1': (0.96, 0.88, 0.62)},
    'slot_colors': {
        'legs': {'Body': ORG, 'Body2': ORG2, 'Body3': VINE, 'Body4': STALK},
        'head': {'Body': ORG, 'Body2': ORG2, 'Body3': STALK, 'Body4': VINE},
        'shoulders': {'Body': ORG, 'Body2': ORG2, 'Body3': STALK, 'Body4': GHOST},
        'core': {'Body': ORG, 'Body2': ORG2, 'Body3': STALK, 'Body4': VINE2},
    },
}
PUMP = [(0.0, 0.0), (0.05, 0.45), (0.2, 0.85), (0.45, 1.0), (0.7, 0.92), (0.88, 0.62), (0.96, 0.3), (0.98, 0.0)]


def pumpkin(x, c, h, r, k=B, k2=B2, lobes=8, M=None):
    return lathe(x, k, c, [(y * h, q * r) for (y, q) in PUMP], n=8, M=M, lobes=lobes, dent=0.16, kinds=(k, k2), rot=math.pi / 2)


def tri(x, k, c, w, h, z0, z1, down=False):
    """triangle (eye / nose) in the XY plane at depth z0..z1"""
    s = -1 if down else 1
    x.hull(k, [(c[0] - w / 2, c[1] - s * h / 3, z) for z in (z0, z1)] + [(c[0] + w / 2, c[1] - s * h / 3, z) for z in (z0, z1)] +
           [(c[0], c[1] + s * h * 2 / 3, z) for z in (z0, z1)])


def face(x, c, s, z, half=False):
    """carved jack face on the plane z (front +Z) centred on c, size s. half=True: x >= 0 only (paired parts)"""
    cx, cy = c
    for sg in ((1,) if half else (-1, 1)):
        tri(x, DK, (cx + sg * 0.36 * s, cy + 0.25 * s), 0.42 * s, 0.38 * s, z - 0.05, z + 0.02)
        tri(x, EY, (cx + sg * 0.36 * s, cy + 0.25 * s), 0.3 * s, 0.27 * s, z, z + 0.05)
    x0 = 0.0 if half else cx - 0.6 * s
    x.b(DK, x0, cx + 0.6 * s, cy - 0.42 * s, cy - 0.12 * s, z - 0.05, z + 0.02)
    x.b(EY, x0 if half else cx - 0.52 * s, cx + 0.52 * s, cy - 0.37 * s, cy - 0.17 * s, z, z + 0.05)
    for i, tx in enumerate((0.16, 0.42)):                                              # teeth
        for sg in ((1,) if half else (-1, 1)):
            ty = cy - 0.17 * s if i % 2 == 0 else cy - 0.37 * s
            x.b(DK, cx + sg * tx * s - 0.05 * s, cx + sg * tx * s + 0.05 * s, ty - 0.07 * s, ty + 0.07 * s, z + 0.01, z + 0.07)


def curl(x, k, p, d, s=0.3, r=0.035):
    p = Vector(p); d = Vector(d).normalized(); up = Vector((0, 1, 0))
    q = [p, p + d * s * 0.6 + up * s * 0.2, p + d * s * 0.9 + up * s * 0.7, p + d * s * 0.5 + up * s * 1.0, p + d * s * 0.3 + up * s * 0.6, p + d * s * 0.55 + up * s * 0.45]
    x.tube(k, [tuple(v) for v in q], r, r * 0.7)


def lantern(x, R, top, s, carved=True, k=B3, k2=B4):
    """hanging mini jack-o'-lantern under 'top'"""
    b = hang(x, STK, top, 0.15 * s + 0.08, w=0.04) if False else (top[0], top[1] - 0.12, top[2])
    x.st(B, top, b, 0.05, 0.05)
    c = (b[0], b[1] - 0.62 * s, b[2])
    pumpkin(x, c, 0.62 * s, 0.42 * s, k, k2, lobes=6)
    if carved: face(x, (c[0], c[1] + 0.3 * s), 0.42 * s, c[2] + 0.38 * s)


def legs(x, R):                                   # POT: squat carved pumpkin pot
    prof = [(0.0, 0.72, B), (0.2, 1.05, B), (0.7, 1.34, B), (1.5, 1.38, B), (2.2, 1.24, B), (2.56, 1.16, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.35, clumps=B3)
    for f in x.around(4, -67.5, 67.5):                                              # bulging pumpkin ribs
        q = [(0.84, 0.1, 0), (1.22, 0.55, 0), (1.4, 1.2, 0), (1.38, 1.9, 0), (1.22, 2.5, 0)]
        for p0, p1 in zip(q[:-1], q[1:]): f.st(B2, p0, p1, 0.36, 0.08, up=(1, 0, 0))
    face(x, (0.0, 1.45), 1.15, 1.36, half=True)
    for (p, d) in (((0.6, SOIL_Y + 0.05, 0.35), (1, 0, 0.3)), ((0.4, SOIL_Y + 0.05, -0.6), (1, 0, -0.5))): curl(x, B3, p, d, 0.26, 0.05)
    vleaf(x, B3, D(-40), (0.5, SOIL_Y + 0.05, 0.1), 0.6, 0.35, rise=0.12, droop=0.25, n=4, r0=0.0, roll=D(10))
    if R.at(2):
        for f in x.around(3, -60, 30): f.bc(GL, (1.42, RIM_Y - 0.12, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: dark twisted vine with tendril curls
    pts = [(0, 2.5, 0), (0.12, 3.6, 0.05), (-0.1, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.3, kinds=(B, B, B2), n=8, collar=DK)
    q = []
    for i in range(15):
        t = i / 14; a = -t * 2 * math.pi * 1.2 + 1.0; r = 0.36 - 0.06 * t
        q.append((r * math.cos(a), 2.7 + 3.0 * t, r * math.sin(a)))
    x.tube(B2, q, 0.1, 0.07)
    curl(x, B2, (0.34, 3.3, 0.1), (1, 0, 0.4), 0.4)
    curl(x, B2, (-0.32, 4.5, 0.05), (-1, 0, 0.3), 0.35)
    lobed_leaf(x, B2, (-0.3, 3.9, 0.15), Ry(D(200)) @ Rx(D(40)), 0.55, 0.3, lobes=3, spread=80, rib=B)
    lantern(x, R, (0.42, 5.0, 0.2), 0.55)


def head(x, R):                                   # BLOOM: big jack-o'-lantern on a leaf collar
    neck(x, R, B3)
    for i in range(4):                                                              # leaf collar
        a = 2 * math.pi * i / 4 + 0.6
        lobed_leaf(x, B4, (0.25 * math.cos(a), 6.3, 0.25 * math.sin(a)), Ry(-a) @ Rz(D(-15)), 0.85, 0.42, lobes=3, spread=80, rib=B3, droop=0.15)
    pumpkin(x, (0, 6.5, 0), 1.48, 1.55, B, B2, lobes=8)
    face(x, (0.0, 7.25), 1.25, 1.42)
    x.tube(B3, [(0, 7.85, 0), (0.05, 8.0, 0.02), (0.2, 8.06, 0.05)], 0.12, 0.08)
    curl(x, B4, (0.15, 7.86, 0.1), (-1, 0, 0.6), 0.25)
    vleaf(x, B4, D(-20), (0.1, 7.95, 0.0), 0.55, 0.3, rise=0.1, droop=0.15, n=4, r0=0.0, roll=D(10))
    if R.at(1):
        for i in range(6):
            a = 2 * math.pi * (i + 0.5) / 6 + math.pi / 2
            if abs(math.sin(a)) < 0.6: x.st(GL, (1.45 * math.cos(a), 6.75, 1.45 * math.sin(a)), (1.57 * math.cos(a), 7.4, 1.57 * math.sin(a)), 0.06, 0.06)
    if R.at(2): motes(x, (0, 7.4, 0), 1.75, 8, (GL,), seed=41, size=0.05, yr=0.6)


def arms(x, R):                                   # LEAVES: palmate pumpkin leaves + pumpkin flower
    to = petiole(x, R, B, to=(1.0, 5.65, 0.05))
    lobed_leaf(x, B, to, Ry(D(-5)) @ Rz(D(-10)) @ Rx(D(38)), 1.6, 0.74, lobes=5, spread=120, rib=GL if R.at(1) else B2)
    x.tube(B, [(0.5, 5.45, 0.0), (0.85, 5.1, 0.25), (1.15, 4.8, 0.35)], 0.07, 0.06)
    lobed_leaf(x, B2, (1.15, 4.8, 0.35), Ry(D(-30)) @ Rz(D(-25)) @ Rx(D(45)), 1.0, 0.48, lobes=5, spread=110, rib=B)
    bell(x, (1.0, 5.95, -0.35), Rx(D(160)), 0.22, 0.45, k=B3, k2=B4, clap=None, n=8)
    curl(x, B2, (1.0, 5.75, -0.1), (1, 0.3, -0.5), 0.42)
    if R.at(2): motes(x, (2.0, 6.15, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: carved mini pumpkin + ghost pumpkin
    to = twig(x, R, B3, to=(1.4, 6.65, 0.05))
    x.tube(B3, [to, (1.95, 6.85, 0.08), (2.45, 6.7, 0.1)], 0.07, 0.05)
    x.st(B3, (1.4, 6.65, 0.05), (1.4, 6.45, 0.05), 0.08, 0.08)
    c = (1.4, 6.47 - 0.78, 0.05); pumpkin(x, c, 0.78, 0.6, B, B2, lobes=8)
    face(x, (1.4, c[1] + 0.38), 0.52, c[2] + 0.56)
    x.st(B3, (2.45, 6.7, 0.1), (2.45, 6.5, 0.1), 0.07, 0.07)
    pumpkin(x, (2.45, 6.52 - 0.62, 0.1), 0.62, 0.46, B4, B4, lobes=6)
    vleaf(x, B3, D(30), (1.95, 6.8, 0.08), 0.45, 0.25, rise=0.05, droop=0.15, n=4, r0=0.0, roll=D(20))
    if R.at(2): motes(x, (1.9, 5.7, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of pumpkin leaves, tendrils, lantern pod
    frond_mount(x, R, B)
    for (rz, s, k) in ((22, 1.25, B), (0, 1.5, B2), (-22, 1.25, B)):
        p = Vector((0, 4.85, -1.15 - 0.05 * (rz == 0)))
        x.st(B, tuple(p), tuple(p + Vector((-math.sin(D(rz)) * 0.5, 0.5, 0))), 0.08, 0.08)
        lobed_leaf(x, k, tuple(p + Vector((-math.sin(D(rz)) * 0.5, 0.5, 0))), Rz(D(90 + rz)) @ Rx(D(90)), s, s * 0.48, lobes=5, spread=110,
                   rib=GL if R.at(1) else B2, droop=0.05)
    for sg in (-1, 1): curl(x, B2, (sg * 0.5, 5.2, -1.0), (sg, 0.6, 0), 0.4)
    lantern(x, R, (0.0, 5.0, -1.0), 0.55)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: curly vines with hanging mini lanterns
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.2), (2.25, 6.85, -1.45), (3.05, 6.6, -1.55), (3.3, 6.25, -1.6), (3.08, 6.05, -1.6)], 0.09, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.05, 5.0, -1.5), (2.8, 5.05, -1.55)], 0.08, 0.05)
    lantern(x, R, (2.25, 6.8, -1.45), 0.6)
    lantern(x, R, (2.8, 5.0, -1.55), 0.5)
    lobed_leaf(x, B2, (1.4, 6.35, -1.2), Ry(D(-10)) @ Rx(D(60)), 0.75, 0.4, lobes=3, spread=90, rib=B)
    lobed_leaf(x, B2, (1.65, 5.2, -1.4), Ry(D(-40)) @ Rx(D(70)), 0.65, 0.34, lobes=3, spread=90, rib=B)
    bell(x, (3.08, 6.05, -1.6), Rz(D(-20)), 0.18, 0.35, k=B3, k2=B4, clap=None, n=8)
    curl(x, B, (1.85, 6.7, -1.35), (0.3, 1, 0), 0.35)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.4, 5.0, -1.53)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: mini jack-o'-lantern + curly stem + ring of pumpkin seeds
    seed_base(x, R, DK)
    pumpkin(x, (0, -0.72, 0), 1.6, 0.95, B, B2, lobes=8)
    face(x, (0.0, 0.15), 0.85, 0.87)
    x.tube(B3, [(0, 0.82, 0), (0.05, 1.12, 0.02), (0.22, 1.28, 0.05)], 0.12, 0.08)
    curl(x, B4, (0.15, 1.0, 0.1), (-1, 0, 0.6), 0.3, r=0.045)
    vleaf(x, B4, D(-20), (0.1, 1.0, 0.0), 0.5, 0.28, rise=0.15, droop=0.15, n=4, r0=0.0, roll=D(10))
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.22
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(8):                                                              # pumpkin seeds on the ring
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        p = d * 1.22; x.blade('Ring1', tuple(p - sd * 0.14), tuple(p + sd * 0.16), 0.17, th=0.07, up=(0, 0, 1), mid=0.4, base=0.55)
