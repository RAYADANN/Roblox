# ARCADE - Blackhat components (rank 14, T2 + extra glow), seed Kernel (rank 12, T2).
# Idea: neon arcade flower. Plant first: a wide starburst flower (magenta petals, cyan neon tips) whose centre is a
# big yellow arcade button with a joystick pistil; fruits = hanging joystick buds (calyx cap + stick + ball),
# leaves = broad leaves dotted with round buttons, frond = petal fan with coin tips, vines = tendrils with coin buds.
# Pot = purple pot with a ring of arcade buttons and a pixel band.
import math
from mathutils import Vector
from pbase import *

PURP, MAG, CYAN, YEL, RED, LEAF, LEAF2, INK, VIO = (0.40, 0.16, 0.78), (1.0, 0.22, 0.66), (0.10, 0.86, 0.95), \
    (1.0, 0.84, 0.12), (0.96, 0.18, 0.22), (0.16, 0.74, 0.50), (0.10, 0.50, 0.42), (0.12, 0.07, 0.22), (0.62, 0.36, 1.0)
THEME = {
    'name': 'arcade', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': CYAN, 'Body4': MAG, 'Dark': INK, 'Ring1': YEL, 'Ring2': RED},
    'slot_colors': {
        'legs': {'Body': PURP, 'Body2': INK, 'Body3': YEL, 'Body4': CYAN},
        'torso': {'Body': PURP, 'Body2': VIO, 'Body3': CYAN, 'Body4': YEL},
        'head': {'Body': MAG, 'Body2': VIO, 'Body3': CYAN, 'Body4': YEL},
        'shoulders': {'Body': LEAF, 'Body2': PURP, 'Body3': RED, 'Body4': YEL},
        'reactor': {'Body': MAG, 'Body2': VIO, 'Body3': CYAN, 'Body4': YEL},
        'wings': {'Body': LEAF, 'Body2': LEAF2, 'Body3': YEL, 'Body4': MAG},
        'core': {'Body': PURP, 'Body2': VIO, 'Body3': RED, 'Body4': YEL},
    },
}


def button(x, k, c, M, r, ring=DK, h=0.14):
    # round arcade button facing local +Y of frame (M, c): dark bezel + domed cap
    f = x.sub(M, c)
    f.cyl(ring, (0, 0, 0), r * 1.25, h, n=10)
    lathe(f, k, (0, h / 2 - 0.01, 0), [(0, r), (0.06, r * 0.92), (0.12, r * 0.6), (0.15, 0.0)], n=10)
    return f


def joystick(x, c, M, L, r, stick=DK, ball=B3, base=B2, glow=False):
    # joystick: base dome, stick along local +Y, round ball
    f = x.sub(M, c)
    puff(f, base, (0, 0, 0), r * 0.9, ry=r * 0.4, n=10)
    f.cyl(stick, (0, L * 0.5, 0), r * 0.22, L, n=6)
    puff(f, ball, (0, L + r * 0.75, 0), r, n=10)
    if glow: f.ring(GL, (0, r * 0.35, 0), r * 0.55, r * 0.75, 0.05, n=10)
    return f


def coin(x, k, c, M, r):
    f = x.sub(M, c)
    f.cyl(k, (0, 0, 0), r, 0.08, n=10)
    f.ring(DK, (0, 0, 0), r * 0.55, r * 0.68, 0.11, n=10)
    return f


def legs(x, R):                                   # POT: purple pot with a ring of arcade buttons + pixel band
    prof = [(0.0, 0.95, B2), (0.25, 1.08, B), (1.6, 1.2, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.45, clumps=B3)
    for i, f in enumerate(x.around(4, -70, 70)):
        button(f, (B3, B4)[i % 2], (1.16, 1.45, 0.0), Rz(D(-90)), 0.18)
    for i in range(10):                                              # pixel band (alternating squares)
        a = -math.pi / 2 + math.pi * (i + 0.5) / 10; r = 1.27
        g = x.sub(Ry(-a))
        g.b((B3, B4)[i % 2] if i % 3 else DK, r - 0.04, r + 0.05, 2.05 + 0.06 * (i % 2), 2.25 + 0.06 * (i % 2), -0.13, 0.13)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.13, 0.9, 0), (0.05, 0.12, 0.05))


def torso(x, R):                                  # STEM: purple neon stem with cyan rings and button nodes
    pts = [(0, 2.5, 0), (0.05, 3.7, 0.02), (-0.03, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B4)
    for y in (3.3, 4.2, 5.1):
        x.ring(B3, (0, y, 0), 0.3, 0.42, 0.1, n=8)
    for (a, y) in ((0.6, 3.75), (2.6, 4.65), (4.4, 3.0)):
        d = Vector((math.cos(a), 0, math.sin(a)))
        vleaf(x, (B3 if a > 2 else B4), -a, (0.3 * d.x, y, 0.3 * d.z), 0.55, 0.28, rise=0.25, droop=0.15, th=0.06, n=4, r0=0.0)


def head(x, R):                                   # BLOOM: neon starburst flower, button centre + joystick pistil
    neck(x, R, B2)
    f = x.sub(Rx(D(38)), (0, 6.98, 0.12))
    petal_ring(f, (0, 0, 0), None, 8, 0.42, 1.24, 0.7, kinds=(B,), th=0.1, cup=0.28, rot=D(22.5), tipk=B3, rib=B4)
    petal_ring(f, (0, 0.1, 0), None, 8, 0.32, 0.78, 0.44, kinds=(B2,), th=0.09, cup=0.42, lift=0.06)
    puff(f, B2, (0, -0.12, 0), 0.5, ry=0.22, n=10)
    button(f, B4, (0, 0.14, 0), None, 0.4, ring=DK, h=0.16)
    joystick(f, (0, 0.32, 0), None, 0.45, 0.2, stick=DK, ball=B3, base=B, glow=R.at(2))
    for i in range(6):                                               # stamen buttons
        a = 2 * math.pi * i / 6 + 0.3; p = (0.62 * math.cos(a), 0.25, 0.62 * math.sin(a))
        f.st(DK, (p[0] * 0.8, 0.1, p[2] * 0.8), p, 0.04, 0.04)
        puff(f, (B3, B4)[i % 2], p, 0.07, n=6)
    if R.at(2):
        f.ring(GL, (0, 0.2, 0), 0.5, 0.58, 0.06, n=12)
        motes(x, (0, 7.3, 0), 1.85, 16, (GL, B3, B4, AC), seed=81, size=0.07, yr=0.7, shard=False)


def arms(x, R):                                   # LEAVES: broad leaf dotted with buttons + small leaf
    to = petiole(x, R, B, to=(0.8, 5.5, 0.05))
    L, W, rise, droop = 1.7, 0.95, 0.35, 0.6
    f = vleaf(x, B, D(-8), to, L, W, rise=rise, droop=droop, th=0.12, n=7, r0=0.05, rib=B2, roll=D(28), tipk=B3)
    for i, (t, z) in enumerate(((0.3, 0.22), (0.45, -0.2), (0.6, 0.18), (0.75, -0.12))):
        y = rise * t - droop * t * t
        puff(f, (B4, B3)[i % 2], (0.05 + L * t, y + 0.07, z), 0.1, ry=0.05, n=8)
    vleaf(x, B2, D(30), (0.6, 5.35, -0.1), 1.15, 0.6, rise=0.1, droop=0.5, th=0.1, n=5, r0=0.0, rib=B, roll=D(-15))
    if R.at(2):
        vein(x, R, [(0.85, 5.6, 0.12), (1.6, 5.75, 0.1), (2.3, 5.55, 0.05)], t=2, w=0.04)
        motes(x, (2.0, 5.9, 0.2), 0.6, 6, (GL, B4), seed=6, size=0.06, yr=0.4)


def shoulders(x, R):                              # FRUITS: hanging joystick buds
    to = twig(x, R, B, to=(1.35, 6.35, 0.05))
    x.tube(B, [to, (1.95, 6.5, 0.08), (2.5, 6.3, 0.1)], 0.06, 0.045)
    for (p, s) in (((1.35, 6.3, 0.05), 1.0), ((1.95, 6.45, 0.08), 0.85), ((2.5, 6.25, 0.1), 0.95)):
        for i in range(3):                                           # sepals
            a = 2 * math.pi * i / 3 + 0.4
            x.shard(B, (p[0] + 0.1 * math.cos(a), p[1] - 0.05, p[2] + 0.1 * math.sin(a)),
                    (p[0] + 0.2 * math.cos(a), p[1] - 0.25, p[2] + 0.2 * math.sin(a)), 0.05, n=4, tip=0.4)
        joystick(x, (p[0], p[1] - 0.12, p[2]), Rz(D(180)), 0.42 * s, 0.24 * s, stick=DK, ball=B3, base=B2, glow=R.at(2))
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.06, yr=0.4)


def reactor(x, R):                                # FROND: fan of neon petals with coin tips
    b = frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((50, 1.15), (70, 1.45), (90, 1.6), (110, 1.45), (130, 1.15))):
        z = -1.12 - 0.07 * (i % 2)
        vleaf(x, (B, B2)[i % 2], 0, (0, 4.95, z), L, 0.5, rise=0.0, droop=0.0, th=0.08, n=5, r0=0.1, rib=B3, tipk=B3,
              M=Rz(D(a)) @ Rx(D(90)))
        tip = (math.cos(D(a)) * (L + 0.25), 4.95 + math.sin(D(a)) * (L + 0.25), z - 0.05)
        coin(x, B4, tip, Rx(D(90)), 0.15)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.0, -1.35), 0.7, 8, (GL, B4), seed=10, size=0.06, yr=0.8)


def wings(x, R):                                  # VINES: curly tendrils with coin buds and small leaves
    s = vine_root(x, R, B)
    for (pts, c, r) in (([s, (1.4, 6.5, -1.2), (2.3, 6.9, -1.4)], (2.65, 7.0, -1.45), 0.3),
                        ([s, (1.3, 5.4, -1.3), (2.1, 5.0, -1.5)], (2.45, 5.1, -1.55), 0.26)):
        q = list(pts) + [(c[0] + r * (1 - 0.12 * k) * math.cos(t), c[1] + r * (1 - 0.12 * k) * math.sin(t), c[2]) for k, t in enumerate([3.3, 2.2, 1.1, 0.0, -1.1, -2.2])]
        x.tube(B, q, 0.08, 0.05, seg=12)
        p = Vector(pts[1])
        for sg in (-1, 1): vleaf(x, B2, 0, tuple(p), 0.45, 0.2, rise=0.1, droop=0.1, th=0.05, n=3, r0=0.0, M=Rz(D(60 * sg)) @ Rx(D(80)))
        coin(x, B3, c, Rx(D(90)), 0.2)
    joystick(x, (3.05, 6.0, -1.6), Rz(D(-20)), 0.35, 0.18, stick=B2, ball=B4, base=B)
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B3, AC), seed=22, size=0.06, yr=0.9)


def core(x, R):                                   # SEED: round seed with a joystick sprout + ring of buttons
    seed_base(x, R, DK)
    puff(x, B, (0, -0.15, 0), 0.72, ry=0.62, n=12, kinds=(B2, B, B, B, B, B2))
    x.cyl(GL if R.at(2) else B4, (0, -0.15, 0), 0.74, 0.08, n=12)
    for i in range(4):
        a = D(-30 + 20 * i); button(x, (B4, B3)[i % 2], (0.62 * math.sin(a), -0.35 + 0.25 * (i % 2), 0.62 * math.cos(a)), Rx(D(90)) @ Rz(-a), 0.1)
    joystick(x, (0, 0.42, 0), None, 0.5, 0.22, stick=DK, ball=B3, base=B4, glow=R.at(2))
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 9, (GL, AC), seed=4, size=0.05, yr=0.7)
    for i in range(14):
        a = 2 * math.pi * i / 14; d = Vector((math.cos(a), math.sin(a), 0))
        puff(x, 'Ring1' if i % 2 else 'Ring2', tuple(d * 1.2), 0.15, ry=0.1, n=8, M=Rx(D(90)))
