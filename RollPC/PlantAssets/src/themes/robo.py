# ROBO - Kernel components (rank 12, T2), seed Overflow (T1).
# Idea: iron-leaf beanstalk with bolt beans. Plant first (organic, NOT a robot): a twisting green beanstalk with heart
# leaves of blue IRON (riveted midribs), curly coil tendrils and bean pods whose beans are copper "bolt beans" (round
# bean + hex head). Pot = cast-iron cauldron pot with copper rivet band and side lugs, stem = beanstalk of two green
# spirals around a core with iron leaf sheaths, bloom = BIG open bean pod (boat) full of bolt beans with a coil tendril
# and iron heart leaves behind, leaves = iron heart leaves + coil tendril, fruits = closed hanging pod + small open pod,
# frond = fan of iron heart leaves with coil tendrils, vines = coiled tendrils with pods and leaves.
# Seed = big bolt bean (copper bean, hex head) with a spinning ring of hex nuts (Ring1).
import math
from mathutils import Vector
from pbase import *

BEAN, BEAN2, IRON, IRON2, COP, COP2, HEXC = (0.22, 0.60, 0.22), (0.46, 0.78, 0.26), (0.42, 0.50, 0.64), (0.58, 0.66, 0.78), (0.90, 0.48, 0.18), (0.76, 0.32, 0.12), (0.30, 0.32, 0.38)
THEME = {
    'name': 'robo', 'tierup': (10, 2),
    'colors': {'Body': BEAN, 'Body2': BEAN2, 'Body3': IRON, 'Body4': COP, 'Dark': HEXC, 'Ring1': COP},
    'slot_colors': {
        'legs': {'Body': IRON, 'Body2': IRON2, 'Body3': COP, 'Body4': BEAN2},
        'head': {'Body': BEAN, 'Body2': BEAN2, 'Body3': IRON, 'Body4': COP},
        'arms': {'Body': IRON, 'Body2': IRON2, 'Body3': BEAN, 'Body4': COP},
        'reactor': {'Body': IRON, 'Body2': IRON2, 'Body3': BEAN, 'Body4': COP},
        'core': {'Body': COP, 'Body2': COP2, 'Body3': BEAN, 'Body4': BEAN2},
    },
}


def bolt_bean(x, R, c, s, k=B4, M=None):
    # copper kidney bean (elongated along local X) with a graphite hex bolt-head on top and a glow slot (T1)
    f = x.sub(M, c)
    puff(f, k, (0, 0, 0), 0.3 * s, ry=0.46 * s, n=8, M=Rz(D(90)))
    f.cyl(DK, (0, 0.27 * s, 0), 0.19 * s, 0.1 * s, n=6)
    f.b(GL if R.at(1) else k, -0.12 * s, 0.12 * s, 0.31 * s, 0.34 * s, -0.025 * s, 0.025 * s)
    return f


def pod(x, R, c, M, L, W, Dp, k=B, k2=B2, beans=4, bend=0.35, bk=B4):
    # open bean pod (boat) along local X, opening to local +Y; bolt beans inside
    f = x.sub(M, c); N = 8; ang = (-110, -50, 0, 50, 110)
    yc = lambda t: bend * (2 * t - 1) ** 2
    ww = lambda t: max(0.06, max(0.0, math.sin(math.pi * (0.03 + 0.94 * t))) ** 0.6)
    def P(t, a, sh=1.0):
        a = D(a); return (L * (t - 0.5), yc(t) - math.cos(a) * Dp * ww(t) * sh, math.sin(a) * W / 2 * ww(t) * sh)
    for i in range(N):
        t0, t1 = i / N, (i + 1) / N
        for j in range(len(ang) - 1):
            kk = k2 if j in (0, 3) else k
            f.hull(kk, [P(t, a, sh) for t in (t0, t1) for a in (ang[j], ang[j + 1]) for sh in (1.0, 0.8)])
    f.st(k2, P(0.0, 0), P(-0.08, 0), 0.08, 0.08)                                   # stalk end
    for i in range(beans):
        t = 0.2 + 0.6 * i / max(1, beans - 1); p = P(t, 0, 0.45)
        bolt_bean(f, R, (p[0], p[1] + 0.06, 0), W * 0.78, k=bk, M=Ry(D(90)))
    return f


def coil(x, k, a, d, r=0.22, turns=2.5, L=0.9, w=0.05):
    # coiled bean tendril starting at a, axis along d
    a = Vector(a); d = Vector(d).normalized(); u = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))).normalized(); v = d.cross(u)
    q = [a]
    for i in range(1, 19):
        t = i / 18; ang = t * turns * 2 * math.pi; rr = r * (0.4 + 0.6 * t)
        q.append(a + d * L * t + (u * math.cos(ang) + v * math.sin(ang)) * rr - u * rr * (1 - t) * 0)
    x.tube(k, [tuple(p) for p in q], w, w * 0.7)


def iron_leaf(x, R, base, M, L, W, k=B, vein=B2, rivets=True, rise=0.3, droop=0.8):
    f = heart(x, k, base, L, W, M, rise=rise, droop=droop, vein=vein, th=0.1, n=7)
    if rivets:
        yv = lambda t: rise * t - droop * t * t + 0.07
        for t in (0.15, 0.35, 0.55, 0.72): f.bc(DK, (L * t, yv(t), 0), (0.05, 0.035, 0.05))
    if R.at(2): f.st(GL, (L * 0.08, 0.08, 0), (L * 0.6, rise * 0.6 - droop * 0.36 + 0.08, 0), 0.04, 0.04)
    return f


def legs(x, R):                                   # POT: cast-iron cauldron pot
    prof = [(0.0, 0.8, B), (0.2, 1.08, B), (0.8, 1.36, B), (1.6, 1.38, B), (2.3, 1.22, B), (2.56, 1.18, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.45, clumps=B4)
    x.hring(B3, 1.5, 1.72, 1.36, 1.42, 12)                                           # copper rivet band
    for f in x.around(6, -85, 85): f.bc(B3, (1.44, 1.61, 0), (0.04, 0.06, 0.06))
    for f in x.around(4, -70, 70): f.b(B2, 1.12, 1.3, 0.7, 1.35, -0.05, 0.05)            # cast ribs
    x.b(B2, 1.15, 1.42, 2.15, 2.27, -0.18, 0.18); x.b(B2, 1.38, 1.46, 1.9, 2.27, -0.18, 0.18)   # side lug
    for (p, d) in (((0.6, SOIL_Y + 0.05, 0.35), (0.2, 1, 0.2)), ((0.45, SOIL_Y + 0.05, -0.55), (0.3, 1, -0.2))):
        coil(x, B4, p, d, r=0.1, turns=1.5, L=0.3, w=0.04)
    bolt_bean(x, R, (0.75, SOIL_Y + 0.06, 0.2), 0.45, k=B3, M=Ry(D(30)))
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.42, 1.05, 0), (0.035, 0.06, 0.06))


def torso(x, R):                                  # STEM: beanstalk, two green spirals around a core
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.3, 0.27, kinds=(B, B), n=8, collar=B3)
    for ph, k in ((0.0, B2), (math.pi, B)):
        q = []
        for i in range(19):
            t = i / 18; a = t * 2 * math.pi * 1.6 + ph; r = 0.33 - 0.04 * t
            q.append((r * math.cos(a), 2.6 + 3.2 * t, r * math.sin(a)))
        x.tube(k, q, 0.15, 0.12)
    for (y, a) in ((3.3, 0.6), (4.4, 2.8), (5.3, 5.0)):                              # iron leaf sheaths
        iron_leaf(x, R, (0.32 * math.cos(a), y, 0.32 * math.sin(a)), Ry(-a) @ Rz(D(30)), 0.62, 0.4, k=B3, vein=None, rivets=False, rise=0.25, droop=0.55)
    coil(x, B2, (0.3, 3.9, 0.2), (1, 0.6, 0.4), r=0.12, turns=1.6, L=0.45, w=0.04)


def head(x, R):                                   # BLOOM: big open bean pod with bolt beans
    neck(x, R, B)
    x.tube(B, [(0, 6.1, 0), (0.05, 6.45, 0.08), (0, 6.75, 0.15)], 0.16, 0.12)
    for (a, k) in ((D(135), B3), (D(90), B3), (D(45), B3)):                          # iron heart leaves behind
        iron_leaf(x, R, (0, 6.8, -0.45 - 0.05 * (a == D(90))), Rz(a) @ Rx(D(90)) @ Rx(D(-15)), 1.5 if a != D(90) else 1.35, 1.0, k=k, vein=B4,
                  rise=0.2, droop=0.25)
    pod(x, R, (0, 6.95, 0.2), Rx(D(38)), 3.0, 1.6, 0.72, beans=4, bend=0.4)
    coil(x, B2, (0.1, 7.3, -0.1), (0, 1, 0), r=0.26, turns=2.2, L=0.75, w=0.06)
    if R.at(2): motes(x, (0, 7.4, 0.1), 1.8, 8, (GL,), seed=63, size=0.05, yr=0.6)


def arms(x, R):                                   # LEAVES: iron heart leaves + coil tendril
    to = petiole(x, R, B3, to=(0.95, 5.7, 0.05))
    iron_leaf(x, R, to, Ry(D(-5)) @ Rz(D(12)) @ Rx(D(50)), 2.0, 1.25, k=B, vein=B3, rise=0.4, droop=1.3)
    x.tube(B3, [(0.5, 5.45, 0.0), (0.8, 5.05, 0.2), (1.05, 4.75, 0.3)], 0.07, 0.06)
    iron_leaf(x, R, (1.05, 4.75, 0.3), Ry(D(-28)) @ Rz(D(-5)) @ Rx(D(55)), 1.2, 0.8, k=B2, vein=B3, rise=0.3, droop=0.9)
    coil(x, B3, (0.9, 5.75, -0.2), (0.6, 0.7, -0.2), r=0.16, turns=2.0, L=0.7, w=0.045)
    if R.at(2): motes(x, (2.0, 6.1, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: closed hanging pod + small open pod
    to = twig(x, R, B, to=(1.3, 6.7, 0.05))
    x.tube(B, [to, (1.85, 6.85, 0.08), (2.35, 6.72, 0.1)], 0.07, 0.05)
    prof = [(0.0, 0.0), (0.1, 0.16), (0.4, 0.27), (0.9, 0.3), (1.4, 0.28), (1.75, 0.2), (1.9, 0.08), (1.95, 0.0)]
    lathe(x, B, (1.3, 4.7, 0.05), prof, n=8, M=Rz(D(-6)), kinds=(B2, B, B, B, B, B, B2))
    for i in range(4):                                                               # bean bumps on the closed pod
        y = 5.0 + 0.38 * i; bolt_bean(x, R, (1.3 + 0.02 * i, y, 0.27), 0.42, k=B2, M=Rx(D(90)))
    pod(x, R, (2.35, 5.85, 0.1), Rz(D(-80)) @ Rx(D(15)), 1.3, 0.62, 0.32, beans=3, bend=0.15)
    vleaf(x, B2, D(30), (1.85, 6.82, 0.08), 0.45, 0.28, rise=0.05, droop=0.2, n=4, r0=0.0, roll=D(20))
    if R.at(2): motes(x, (1.9, 5.6, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of iron heart leaves + coil tendrils
    frond_mount(x, R, B3)
    for i, (a, L) in enumerate(((60, 1.5), (90, 2.0), (120, 1.5))):
        iron_leaf(x, R, (0, 4.95, -1.05 - 0.06 * i), Rz(D(a)) @ Rx(D(90)), L, L * 0.62, k=B if i != 1 else B2, vein=B3)
    for sg in (-1, 1): coil(x, B3, (sg * 0.3, 5.0, -1.0), (sg * 0.6, 1, -0.2), r=0.2, turns=2.2, L=1.1, w=0.05)
    bolt_bean(x, R, (0, 4.4, -1.25), 0.7, k=B4)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: coiled tendrils with pods and leaves
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.2), (2.2, 6.8, -1.45), (2.9, 6.6, -1.55)], 0.09, 0.06)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.6, 5.0, -1.55)], 0.08, 0.05)
    coil(x, B2, (2.9, 6.6, -1.55), (0.3, 1, 0), r=0.2, turns=2.5, L=0.9, w=0.05)
    coil(x, B2, (2.6, 5.0, -1.55), (0.6, -0.3, 0), r=0.16, turns=2.0, L=0.7, w=0.045)
    iron_leaf(x, R, (1.4, 6.35, -1.2), Ry(D(-10)) @ Rz(D(25)) @ Rx(D(70)), 0.95, 0.62, k=B3, vein=B2)
    iron_leaf(x, R, (1.7, 5.2, -1.4), Ry(D(-30)) @ Rz(D(-25)) @ Rx(D(70)), 0.8, 0.52, k=B3, vein=B2)
    x.st(B, (2.2, 6.78, -1.45), (2.2, 6.55, -1.45), 0.05, 0.05)
    pod(x, R, (2.2, 5.85, -1.5), Rz(D(-85)) @ Rx(D(10)), 1.3, 0.6, 0.3, beans=3, bend=0.12)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.0, 5.0, -1.5)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: big bolt bean + ring of hex nuts
    seed_base(x, R, DK)
    f = x.sub(None, (0, -0.05, 0))
    puff(f, B, (0, 0, 0), 0.72, ry=0.98, n=10, M=Rz(D(90)), kinds=(B, B2, B, B, B2, B))
    f.cyl(DK, (0, 0.66, 0), 0.5, 0.26, n=6)
    f.cyl(DK, (0, 0.84, 0), 0.38, 0.12, n=6)
    f.b(GL if R.at(1) else B3, -0.3, 0.3, 0.88, 0.94, -0.05, 0.05)
    vleaf(f, B3, D(160), (-0.05, 0.6, 0.3), 0.55, 0.32, rise=0.2, droop=0.15, n=4, r0=0.0, roll=D(-20))
    coil(f, B4, (0.1, 0.9, -0.1), (0.3, 1, 0), r=0.12, turns=1.5, L=0.35, w=0.04)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.24
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.07, 0.07, up=(0, 0, 1))
    for i in range(6):                                                               # hex nuts on the ring
        a = 2 * math.pi * i / 6 + 0.26
        x.sub(Rx(D(90)), (1.24 * math.cos(a), 1.24 * math.sin(a), 0)).ring('Ring1', (0, 0, 0), 0.06, 0.17, 0.12, n=6)
