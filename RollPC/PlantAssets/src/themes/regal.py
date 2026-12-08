# REGAL - Encrypted components (rank 8, T1), seed Hacked (rank 7, T1).
# Idea: royal iris wearing a crown. A real bearded iris (3 upright standards + 3 drooping ruffled falls with a gold beard)
# rising out of a gold crown ring with jewel points. Pot = purple velvet pot with an ermine band and gold crenellated rim,
# stem = stem with leaf sheaths and a gold collar, bloom = crowned iris, leaves = arching broad iris leaves with gold edge
# + bud, fruits = hanging jewel buds with gold caps, frond = iris sword-leaf fan with a small iris,
# vines = tendril with gold pearls and a small iris. Seed = iris rhizome bulb wearing a mini crown.
import math
from pbase import *

PURP, VIO2, GOLD, LEAF, LEAF2, WHITE, BLACK = (0.42, 0.18, 0.78), (0.68, 0.46, 0.96), (1.0, 0.78, 0.22), (0.20, 0.52, 0.32), (0.40, 0.70, 0.42), (0.97, 0.96, 0.92), (0.10, 0.10, 0.12)
VELV, SOILC = (0.36, 0.12, 0.52), (0.20, 0.13, 0.10)
THEME = {
    'name': 'regal',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': PURP, 'Body4': GOLD, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': VELV, 'Body2': GOLD, 'Body3': WHITE, 'Body4': BLACK},
        'head': {'Body': PURP, 'Body2': VIO2, 'Body3': GOLD, 'Body4': LEAF},
        'shoulders': {'Body': PURP, 'Body2': VIO2, 'Body3': GOLD, 'Body4': LEAF},
        'reactor': {'Body': LEAF, 'Body2': LEAF2, 'Body3': PURP, 'Body4': GOLD},
        'wings': {'Body': LEAF, 'Body2': PURP, 'Body3': GOLD, 'Body4': VIO2},
        'core': {'Body': (0.62, 0.46, 0.30), 'Body2': PURP, 'Body3': GOLD, 'Body4': LEAF2},
    },
}
strap = lambda t: max(0.25, math.sin(math.pi * (0.1 + 0.85 * t))) ** 0.6
fall = lambda t: max(0.3, math.sin(math.pi * (0.2 + 0.75 * t))) ** 0.5


def iris(x, R, c, s, M=None, std=B2, fl=B, beard=B3, crown=B3, jewel=GL):
    """bearded iris in a local frame (+Y up) at c, scale s; gold crown ring around the standards"""
    f = x.sub(M, c)
    f.cyl(std, (0, 0.05 * s, 0), 0.22 * s, 0.25 * s, n=6)
    for i in range(3):                                                              # falls (drooping, ruffled)
        a = 2 * math.pi * i / 3 + D(90)
        g = vleaf(f, fl, -a, (0, 0.18 * s, 0), 1.05 * s, 1.0 * s, rise=0.3 * s, droop=0.75 * s, th=0.1, n=5, r0=0.12 * s, shape=fall,
                  rib=beard, ribw=0.06)
        for t in (0.45, 0.75):                                                      # ruffle edges
            u = 0.12 * s + 1.05 * s * t; y = 0.3 * s * t - 0.75 * s * t * t; w = 1.0 * s / 2 * fall(t)
            for sg in (-1, 1): g.b(std, u - 0.08 * s, u + 0.08 * s, y - 0.07, y + 0.05, sg * w - 0.06, sg * w + 0.06)
    for i in range(3):                                                              # standards (upright, cupped inward)
        a = 2 * math.pi * i / 3 + D(150)
        g = f.sub(Ry(-a), (0.16 * s * math.cos(a), 0.2 * s, 0.16 * s * math.sin(a)))
        cup_petal(g, std, 0.72 * s, 0.82 * s, 0.2 * s, n=5, th=0.11, tipk=fl)
    f.ring(crown, (0, 0.3 * s, 0), 0.34 * s, 0.46 * s, 0.16 * s, n=10)                  # crown band
    for i in range(5):                                                              # crown points + jewels
        a = 2 * math.pi * i / 5 + D(90); ca, sa = math.cos(a), math.sin(a); r = 0.42 * s
        f.hull(crown, [(r * math.cos(a + d_), 0.36 * s, r * math.sin(a + d_)) for d_ in (-0.3, 0.3)] +
               [(r * 0.92 * math.cos(a + d_), 0.36 * s, r * 0.92 * math.sin(a + d_)) for d_ in (-0.3, 0.3)] + [(r * 1.02 * ca, 0.62 * s, r * 1.02 * sa)])
        f.bc(crown, (r * 1.02 * ca, 0.65 * s, r * 1.02 * sa), 0.04 * s + 0.01)
        f.bc(jewel if R.at(1) else fl, (r * 1.08 * ca, 0.3 * s, r * 1.08 * sa), (0.05 * s, 0.05 * s, 0.05 * s))
    return f


def legs(x, R):                                   # POT: purple velvet pot, ermine band, gold crown rim
    prof = [(0.0, 1.05, B), (0.2, 1.12, B), (2.3, 1.3, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.08, band=0.45, clumps=B2)
    for f in x.around(6, -84, 84):                                                  # crenellated crown points on the rim
        f.hull(B2, [(1.34, RIM_Y - 0.02, z) for z in (-0.13, 0.13)] + [(1.42, RIM_Y - 0.02, z) for z in (-0.13, 0.13)] + [(1.38, RIM_Y + 0.22, 0)])
    x.hring(B3, 1.75, 2.15, 1.24, 1.33, 12)                                         # ermine band
    for i, f in enumerate(x.around(5, -78, 78)):
        f.b(B4, 1.32, 1.36, 1.86 + 0.08 * (i % 2), 2.04 + 0.08 * (i % 2), -0.04, 0.04)
        f.b(B4, 1.32, 1.36, 1.98 + 0.08 * (i % 2), 2.02 + 0.08 * (i % 2), -0.09, 0.09)
    for i, f in enumerate(x.around(3, -60, 60)):                                    # gold medallions with jewels
        f.b(B2, 1.17, 1.24, 0.85, 1.25, -0.2, 0.2); f.b(GL if R.at(1) else B3, 1.22, 1.28, 0.98, 1.12, -0.07, 0.07)
    x.hring(B2, 0.18, 0.28, 1.1, 1.16, 12)


def torso(x, R):                                  # STEM: stem with leaf sheaths and a gold collar
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    for i in range(3):
        a = 2 * math.pi * i / 3 + D(90)
        vleaf(x, (B, B2, B)[i], -a, (0, 2.7, 0), 1.25, 0.4, rise=1.15, droop=0.05, th=0.08, n=6, r0=0.15, pitch=D(60), shape=strap, rib=B4 if i == 0 else B2)
    x.cyl(B4, (0, 5.55, 0), 0.38, 0.12, n=8)
    for a in (0.5, 2.6, 4.7): x.bc(GL if R.at(1) else B3, (0.4 * math.cos(a), 5.55, 0.4 * math.sin(a)), 0.05)


def head(x, R):                                   # BLOOM: crowned iris
    neck(x, R, B4)
    x.cyl(B4, (0, 6.38, 0), 0.26, 0.3, n=8)
    for sg in (-1, 1): vleaf(x, B4, 0 if sg > 0 else math.pi, (0, 6.3, 0.0), 0.55, 0.22, rise=0.5, droop=0.1, th=0.07, n=3, r0=0.2, pitch=D(30), shape=strap)
    iris(x, R, (0, 6.56, 0), 1.38)


def arms(x, R):                                   # LEAVES: arching broad iris leaves with a gold edge + bud
    to = petiole(x, R, B, to=(0.75, 5.55, 0.05))
    for (yaw, L, dr, k, rl) in ((D(-15), 1.85, 1.2, B, D(28)), (D(20), 1.5, 0.75, B2, D(15)), (D(-55), 1.3, 0.95, B, D(25))):
        vleaf(x, k, yaw, to, L, 0.56, rise=0.7, droop=dr, th=0.1, n=7, r0=0.0, shape=strap, rib=B4 if k == B else B, roll=rl, tipk=B4)
    x.tube(B, [to, (1.1, 6.0, 0.08), (1.3, 6.25, 0.12)], 0.05, 0.04)
    x.sub(None, (1.3, 6.25, 0.12)).cyl(B3, (0, 0.16, 0), 0.13, 0.36, n=6, r2=0.04)
    if R.at(1): x.bc(GL, (1.3, 6.22, 0.26), 0.05)


def shoulders(x, R):                              # FRUITS: hanging jewel buds with gold caps
    to = twig(x, R, B4, to=(1.4, 6.65, 0.05))
    x.tube(B4, [to, (1.95, 6.78, 0.1), (2.4, 6.65, 0.12)], 0.07, 0.05)
    for (top, r, k) in (((1.4, 6.65, 0.05), 0.42, B), ((2.4, 6.65, 0.12), 0.32, B2)):
        b = hang(x, B4, top, 0.12)
        x.cyl(B3, (b[0], b[1] - 0.06, b[2]), r * 0.62, 0.14, n=8)                   # gold cap with points
        for i in range(5):
            a = 2 * math.pi * i / 5; x.taper(B3, (b[0] + r * 0.5 * math.cos(a), b[1] - 0.08, b[2] + r * 0.5 * math.sin(a)),
                                             (b[0] + r * 0.62 * math.cos(a), b[1] - r * 0.6, b[2] + r * 0.62 * math.sin(a)), 0.1, 0.02)
        x.ball(k, (b[0], b[1] - r * 1.0, b[2]), (r * 0.72, r * 0.95, r * 0.72), n=8)
        x.taper(k, (b[0], b[1] - r * 1.6, b[2]), (b[0], b[1] - r * 2.1, b[2]), r * 0.5, 0.03)
        x.bc(GL if R.at(1) else B3, (b[0], b[1] - r * 1.0, b[2] + r * 0.72), (0.07, 0.09, 0.03))


def reactor(x, R):                                # FROND: iris sword-leaf fan + a small iris
    b = frond_mount(x, R, B4)
    fan(x, B, (0, b[1] - 0.1, -1.1), 6, 1.6, 0.4, 62, 118, rib=B2, th=0.1, kinds=(B, B2), tipk=B4)
    x.tube(B, [(0, b[1], -1.25), (0.02, 5.9, -1.35), (0, 6.25, -1.4)], 0.06, 0.05)
    iris(x, R, (0, 6.25, -1.4), 0.62, std=B3, fl=B3, beard=B4, crown=B4)


def wings(x, R):                                  # VINES: tendril with gold pearls and a small iris
    s = vine_root(x, R, B)
    path = [s, (1.4, 6.35, -1.3), (2.2, 6.8, -1.5), (2.75, 6.75, -1.65), (2.98, 6.4, -1.75)]
    x.tube(B, path, 0.1, 0.06)
    for i, t in enumerate((0.25, 0.45, 0.65, 0.85)):
        p = crv(path, 20)[int(t * 20)]; x.ball(B3, tuple(p + Vector((0, 0.15, 0))), 0.09, n=6)
    iris(x, R, (2.98, 6.35, -1.66), 0.55, std=B4, fl=B2, beard=B3, crown=B3)
    x.tube(B, [s, (1.25, 5.35, -1.4), (1.95, 4.95, -1.7), (2.5, 4.8, -1.85)], 0.08, 0.05)
    x.sub(None, (2.5, 4.8, -1.85)).cyl(B2, (0, 0.16, 0), 0.13, 0.36, n=6, r2=0.04)
    for (p, yaw) in (((1.75, 6.6, -1.4), 45), ((1.6, 5.15, -1.5), -35)):
        vleaf(x, B, D(yaw), p, 0.7, 0.26, rise=0.4, droop=0.2, th=0.07, n=4, r0=0.03, shape=strap, tipk=B3)


def core(x, R):                                   # SEED: iris rhizome bulb with a mini crown
    seed_base(x, R, DK)
    x.ball(B, (0, -0.35, 0), (0.95, 0.75, 0.82), n=12)
    for a in (0.3, 1.5, 2.7, 3.9, 5.1):
        ca, sa = math.cos(a), math.sin(a); x.st(DK, (0.9 * ca, -0.45, 0.75 * sa), (0.65 * ca, 0.1, 0.55 * sa), 0.05)
    x.cyl(B3, (0, 0.38, 0), 0.62, 0.3, n=10)
    for i in range(6):
        a = 2 * math.pi * i / 6 + D(90); ca, sa = math.cos(a), math.sin(a)
        x.hull(B3, [(0.6 * math.cos(a + d_), 0.5, 0.6 * math.sin(a + d_)) for d_ in (-0.3, 0.3)] +
               [(0.5 * math.cos(a + d_), 0.5, 0.5 * math.sin(a + d_)) for d_ in (-0.3, 0.3)] + [(0.62 * ca, 0.98, 0.62 * sa)])
        x.bc(B3, (0.62 * ca, 1.0, 0.62 * sa), 0.06)
        x.bc(GL if (R.at(1) and i % 2 == 0) else B2, (0.66 * ca, 0.38, 0.66 * sa), 0.07)
    x.cyl(B2, (0, 0.62, 0), 0.5, 0.2, n=10)
    for sg in (-1, 1): vleaf(x, B4, 0 if sg > 0 else math.pi, (0, 0.6, 0), 0.75, 0.24, rise=0.75, droop=0.1, th=0.06, n=4, r0=0.05, pitch=D(55), shape=strap)
