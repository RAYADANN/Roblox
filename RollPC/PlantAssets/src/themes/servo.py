# SERVO - Blackhat components (rank 14, T2 + extra glow), seed Kernel (rank 12, T2).
# Idea: pincer-claw flytrap (organic, NOT mechanical). Plant first: a Venus flytrap whose traps are long curved claw-jaws
# (green outside, crimson inside, cream cilia teeth that interlock, tips hooked inward like a crab pincer). Bloom = one
# huge open claw-trap on a sepal rosette; leaves = winged petioles ending in small traps (real flytrap anatomy),
# fruits = closed hanging trap pods with dew drops, frond = fan of trap-leaves, vines = tendrils with mini pincers.
# Pot = bog peat pot with draping sphagnum moss and sundew sprouts.
import math
from mathutils import Vector
from pbase import *

TRAP, TRAP2, CRIM, CREAM, PEAT, MOSS, VIO, LIME = (0.36, 0.76, 0.22), (0.20, 0.52, 0.18), (0.86, 0.10, 0.20), \
    (0.98, 0.92, 0.72), (0.30, 0.20, 0.14), (0.55, 0.80, 0.30), (0.55, 0.22, 0.88), (0.70, 0.92, 0.30)
THEME = {
    'name': 'servo', 'tierup': (10, 2),
    'colors': {'Body': TRAP, 'Body2': CRIM, 'Body3': CREAM, 'Body4': TRAP2, 'Dark': PEAT, 'Ring1': TRAP, 'Ring2': CRIM},
    'slot_colors': {
        'legs': {'Body': PEAT, 'Body2': MOSS, 'Body3': CRIM, 'Body4': LIME},
        'torso': {'Body': TRAP, 'Body2': TRAP2, 'Body3': CRIM, 'Body4': CREAM},
        'core': {'Body': TRAP, 'Body2': CRIM, 'Body3': CREAM, 'Body4': VIO},
    },
}


def jaw(x, R, c, M, L, W, opn, cup=0.3, teeth=7, k=B, inner=B2, tk=B3, th=0.08, seg=6, hook=0.25, glow=False, bulb=True):
    # pincer-claw trap: hinge along local X at c, two lobes reach along local +Z, opened by 'opn' degrees.
    # lobe = stepped strips (outer k, inner crimson layer), cilia teeth on both edges point into the mouth
    f = x.sub(M, c)
    def pr(t):
        w = W / 2 * max(0.16, math.sin(math.pi * (0.1 + 0.85 * t)))
        y = cup * math.sin(math.pi * t * 0.9) - hook * max(0.0, (t - 0.65) / 0.35) ** 2
        return w, y
    for sg, Ms in ((1, Rx(D(-opn / 2))), (-1, Rx(D(opn / 2)) @ FLIP)):
        g = f.sub(Ms)
        for i in range(seg):
            t0, t1 = i / seg, (i + 1) / seg; q0, q1 = pr(t0), pr(t1); z0, z1 = L * t0 - 0.01, L * t1 + 0.01
            g.hull(k, [(s_ * w, y + dy, z) for (w, y), z in ((q0, z0), (q1, z1)) for s_ in (-1, 1) for dy in (0.0, th)])
            g.hull(inner, [(s_ * w * 0.84, y + dy, z) for (w, y), z in ((q0, z0 + 0.03), (q1, z1 - 0.03)) for s_ in (-1, 1) for dy in (-0.035, 0.02)])
        for i in range(teeth):
            t = 0.08 + 0.86 * (i + 0.5) / teeth; w, y = pr(t); z = L * t
            for s_ in (-1, 1):
                g.shard(tk, (s_ * (w - 0.03), y, z), (s_ * (w + 0.07), y - 0.28 * L / 1.6 - 0.05, z + 0.05), 0.03 + 0.012 * L, n=4, tip=0.15)
        if glow:
            for t in (0.35, 0.6):
                w, y = pr(t); g.shard(GL, (0, y - 0.03, L * t), (0, y - 0.18, L * t + 0.02), 0.03, n=4, tip=0.2)
    if bulb: puff(f, k, (0, 0, 0), W * 0.2, ry=W * 0.16, n=8, M=Rz(D(90)))
    return f


def legs(x, R):                                   # POT: peat bog pot with draping moss and sundew sprouts
    prof = [(0.0, 0.9, B), (0.25, 1.04, B), (1.5, 1.18, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.6, clumps=B4)
    for i, f in enumerate(x.around(6, -80, 80)):                     # draping moss
        puff(f, B2, (1.34, 2.68, 0.0), 0.2, ry=0.14, n=8)
        if i % 2 == 0: puff(f, B4, (1.33, 2.4 - 0.12 * (i % 3), 0.06), 0.12, ry=0.2, n=6)
    for (px, pz, h) in ((0.5, 0.4, 0.24), (0.75, -0.3, 0.2), (0.3, -0.7, 0.22)):
        x.st(B4, (px, SOIL_Y, pz), (px + 0.05, SOIL_Y + h, pz), 0.04)
        puff(x, GL if R.at(2) else B3, (px + 0.05, SOIL_Y + h + 0.04, pz), 0.05, n=6)


def torso(x, R):                                  # STEM: twisted flytrap stem with claw spurs and crimson spots
    pts = [(0, 2.5, 0), (0.07, 3.6, 0.03), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B2), n=8, collar=B3)
    for j in range(5):
        y = 3.0 + 0.55 * j; a = j * 2.3
        r = 0.37 - 0.01 * j; d = Vector((math.cos(a), 0, math.sin(a)))
        x.shard(B3, tuple(d * r + Vector((0, y, 0))), tuple(d * (r + 0.28) + Vector((0, y + 0.18, 0))), 0.07, n=4, tip=0.1)
        puff(x, B2, tuple(Vector((-d.z, 0, d.x)) * r + Vector((0, y + 0.25, 0))), 0.07, n=6)
    for (a, y) in ((0.8, 3.5), (3.7, 4.5)):
        vleaf(x, B4, -a, (0.32 * math.cos(a), y, 0.32 * math.sin(a)), 0.65, 0.3, rise=0.35, droop=0.2, th=0.06, n=4, r0=0.0)


def head(x, R):                                   # BLOOM: huge open claw-trap on a sepal rosette
    neck(x, R, B4)
    petal_ring(x, (0, 6.42, -0.25), None, 7, 0.22, 0.62, 0.36, kinds=(B4, B), th=0.08, cup=0.3, rot=0.2)
    jaw(x, R, (0, 6.95, -0.45), Rx(D(-12)), 1.8, 1.95, 70, cup=0.36, teeth=9, th=0.1, seg=7, hook=0.28, glow=R.at(2))
    if R.at(2):
        for i in range(4):                                           # dew drops on the cilia
            sg = (-1, 1)[i % 2]; puff(x, GL, (sg * 0.98, 7.45 + 0.2 * (i // 2), 0.25 + 0.3 * (i // 2)), 0.05, n=6)
        motes(x, (0, 7.3, 0.2), 1.85, 14, (GL, B3, AC), seed=83, size=0.065, yr=0.7, shard=True)


def arms(x, R):                                   # LEAVES: winged petioles ending in small open traps
    to = petiole(x, R, B, to=(0.7, 5.45, 0.05))
    for (base, yaw, L, W, rise, droop, s, roll) in ((to, D(-12), 1.15, 0.55, 0.3, 0.35, 0.85, D(15)),
                                                     ((0.55, 5.5, -0.05), D(28), 0.8, 0.42, 0.55, 0.1, 0.62, D(-10))):
        f = vleaf(x, B4, yaw, base, L, W, rise=rise, droop=droop, th=0.08, n=5, r0=0.0, rib=B, roll=roll)
        jaw(f, R, (L + 0.05, rise - droop + 0.04, 0), Ry(D(90)) @ Rx(D(-12)), 0.85 * s, 0.8 * s, 58, cup=0.16, teeth=5, th=0.07, seg=5, glow=R.at(2))
    if R.at(2):
        motes(x, (2.0, 5.9, 0.1), 0.6, 6, (GL, B3), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: closed trap pods hanging, dew drop at the tip
    to = twig(x, R, B4, to=(1.35, 6.35, 0.05))
    x.tube(B4, [to, (1.95, 6.55, 0.08), (2.5, 6.35, 0.1)], 0.06, 0.045)
    for (p, s, yw) in (((1.35, 6.3, 0.05), 1.0, 0), ((1.95, 6.5, 0.08), 0.85, 50), ((2.5, 6.3, 0.1), 0.92, -30)):
        jaw(x, R, p, Ry(D(yw)) @ Rx(D(90)), 0.78 * s, 0.56 * s, 6, cup=0.16 * s, teeth=4, th=0.07, seg=5, hook=0.12)
        puff(x, GL if R.at(2) else B3, (p[0], p[1] - 0.8 * s, p[2]), 0.06, n=6)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: fan of upright trap-leaves
    frond_mount(x, R, B4)
    for i, (a, L) in enumerate(((52, 0.95), (76, 1.2), (104, 1.2), (128, 0.95))):
        M = Rz(D(a)) @ Rx(D(90))
        f = vleaf(x, (B4, B)[i % 2], 0, (0, 4.95, -1.1 - 0.07 * (i % 2)), L, 0.42, rise=0.0, droop=0.0, th=0.07, n=4, r0=0.1, rib=B, M=M)
        jaw(f, R, (L + 0.12, 0, 0), Ry(D(90)) @ Rx(D(90)), 0.62, 0.6, 60, cup=0.12, teeth=4, th=0.06, seg=4, glow=R.at(2))
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.0, -1.35), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: tendrils ending in pincer claws
    s = vine_root(x, R, B4)
    for (pts, tipM, sz) in (([s, (1.4, 6.5, -1.2), (2.4, 7.0, -1.4)], Rz(D(-70)), 0.75),
                            ([s, (1.3, 5.4, -1.3), (2.3, 4.9, -1.5)], Rz(D(-110)), 0.62)):
        x.tube(B4, pts, 0.08, 0.05, seg=10)
        p = Vector(pts[1])
        for sg in (-1, 1): vleaf(x, B, 0, tuple(p), 0.45, 0.2, rise=0.1, droop=0.1, th=0.05, n=3, r0=0.0, M=Rz(D(60 * sg)) @ Rx(D(80)))
        jaw(x, R, pts[-1], tipM @ Ry(D(90)) @ Rx(D(-90)) if False else Ry(D(90)) @ Rx(D(-8 if sz > 0.7 else 20)), sz, 0.55 * sz, 50, cup=0.12, teeth=4, th=0.06, seg=4, glow=R.at(2))
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B3, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: claw pod, lobes front/back, interlocked teeth on the side seams
    seed_base(x, R, DK)
    jaw(x, R, (0, -0.62, 0), Rx(D(-90)), 1.6, 1.4, 10, cup=0.5, teeth=6, th=0.1, seg=6, hook=0.18, glow=R.at(2))
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(12):
        a = 2 * math.pi * i / 12; d = Vector((math.cos(a), math.sin(a), 0))
        x.shard('Ring1' if i % 2 else 'Ring2', tuple(d * 1.08), tuple(d * 1.38), 0.1, n=4, tip=0.2)
