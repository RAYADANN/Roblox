# DRONE - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: DRAGONFLY PLANT WITH PROPELLER SEEDS (plant first: a dragonfly-orchid bloom whose four long veined petals ARE
# dragonfly wings, with big coral compound-eye buds and a segmented tail spike; its fruits are spinning 3-blade rotor
# seeds like Triplaris / dipterocarp). Pot = cobalt pond pot with ripple rings and reed tufts; stem = segmented turquoise
# reed stalk with cobalt nodes; bloom = dragonfly orchid (ice wings with cobalt leading veins, coral wing spots, glowing
# centre veins, coral eyes on the front, tail spike arching back) over a turquoise calyx, orbiting shards (T3);
# leaves = broad reed blades; fruits = hanging 3-blade rotor seeds; frond = giant rotor seed; vines = reed tendrils with
# 2-blade spinner seeds. Seed = coral rotor nut + spinning 3-wing ring.
# Differs from chopper (maple samaras) / turbo (pinwheel): turquoise-ice-coral dragonfly wings + 3-blade rotors.
import math
from mathutils import Vector, Matrix
from pbase import *

TURQ, COBALT, ICE, CORAL = (0.10, 0.74, 0.78), (0.14, 0.30, 0.85), (0.82, 0.94, 1.0), (1.0, 0.50, 0.22)
THEME = {
    'name': 'drone',
    'colors': {'Body': TURQ, 'Body2': COBALT, 'Body3': ICE, 'Body4': CORAL, 'Dark': (0.04, 0.06, 0.14),
               'Ring1': ICE, 'Ring2': COBALT},
    'slot_colors': {
        'legs': {'Body': COBALT, 'Body2': TURQ, 'Body3': ICE, 'Body4': CORAL},
        'core': {'Body': CORAL, 'Body2': COBALT, 'Body3': ICE, 'Body4': TURQ},
    },
}
FACE = Rx(D(90))


def dwing(x, R, base, M, L, W, mem=B3, vein=B2, spot=B4, glow=True, seg=5, th=0.05):
    """dragonfly wing in frame (M, base): along local +X, width along local Y, face local +Z"""
    f = x.sub(M, base)
    def w(t): return W * (0.3 + 0.7 * math.sin(math.pi * (0.08 + 0.84 * t)) ** 0.7)
    for i in range(seg):
        t0, t1 = i / seg, (i + 1) / seg
        f.hull(mem, [(L * t, sg * w(t) / 2 * (1 if sg > 0 else 0.8), dz + 0.003 * (i % 2)) for t in (t0, t1) for sg in (-1, 1) for dz in (-th / 2, th / 2)])
    f.st(vein, (0, w(0) * 0.42, 0.0), (L * 0.97, w(0.97) * 0.42, 0.0), 0.06, th + 0.04)                    # leading edge
    for t in (0.3, 0.55, 0.8): f.st(vein, (L * t, w(t) * 0.42, 0.0), (L * (t + 0.06), -w(t) * 0.35, 0.0), 0.035, th + 0.02)
    f.bc(spot, (L * 0.86, w(0.86) * 0.25, 0.0), (0.1, 0.07, th / 2 + 0.02))
    if glow and R.at(2): f.st(GL, (L * 0.08, 0.0, 0.0), (L * 0.75, 0.0, 0.0), 0.035, th + 0.03)
    return f


def rotor(x, R, c, r, M=None, n=3, L=0.7, W=0.24, k=B4, wk=B3, down=25, vk=B2):
    """rotor seed: nut at c + n wing blades radiating (tilted 'down' deg below the local XZ plane of M)"""
    f = x.sub(M, c)
    lathe(f, k, (0, -r * 1.1, 0), [(0.0, 0.0), (0.3 * r, r * 0.8), (1.1 * r, r), (1.8 * r, r * 0.6), (2.1 * r, 0.05)], n=8, lobes=n, dent=0.04)
    for i in range(n):
        a = 2 * math.pi * i / n + 0.3
        Mb = Ry(-a) @ Rz(D(-down)) @ Rx(D(28))
        dwing(f, R, (r * 0.6 * math.cos(a), r * 0.5, -r * 0.6 * math.sin(a)), Mb, L, W, mem=wk, vein=vk, spot=k, glow=False, seg=3, th=0.04)


def legs(x, R):                                   # POT: cobalt pond pot + ripple rings + reed tufts
    prof = [(0.0, 0.95, B), (0.3, 1.12, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.55, clumps=B2)
    for y, r in ((1.2, 1.18), (1.6, 1.21), (2.0, 1.24)): x.hring(B3 if y != 1.6 else B2, y - 0.03, y + 0.03, r - 0.03, r + 0.04, 12)
    for f in x.around(3, -60, 60):                                           # reed tufts at the rim
        for dz, h in ((-0.12, 0.28), (0.05, 0.38), (0.18, 0.22)):
            f.blade(B2, (1.18, 2.6, dz), (1.32, 2.6 + h, dz * 1.5), 0.12, th=0.04, up=(1, 0, 0))
    lathe(x, B2, (0.62, SOIL_Y, 0.4), [(0.0, 0.3), (0.06, 0.28), (0.08, 0.0)], n=10)    # lily pad on the soil
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.26, 1.6, 0), (0.05, 0.05, 0.06))


def torso(x, R):                                  # STEM: segmented reed stalk + cobalt nodes
    pts = [(0, 2.5, 0), (0.0, 3.6, 0.0), (0.0, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.35, 0.3, kinds=(B, B), n=8, collar=B2)
    for y in (3.1, 3.7, 4.3, 4.9, 5.5): x.ring(B2, (0, y, 0), 0.24, 0.39, 0.1, n=8)
    for (sd, y) in ((1, 3.4), (-1, 4.6)):
        x.blade(B, (0.28 * sd, y, 0.05), (0.75 * sd, y + 0.75, 0.2), 0.22, th=0.05, up=(0, 0, 1))


def head(x, R):                                   # BLOOM: dragonfly orchid
    neck(x, R, B)
    petal_ring(x, (0, 6.45, -0.05), None, 6, 0.18, 0.6, 0.32, kinds=(B,), th=0.08, cup=0.3, rot=0.3, tipk=B2)
    c = Vector((0, 7.18, 0.0))
    for sd in (1, -1):
        for (a, L, W, dy, dz) in ((24, 1.78, 0.5, 0.12, -0.08), (-2, 1.6, 0.46, -0.06, 0.0)):
            aa = a if sd > 0 else 180 - a
            M = Rx(D(-38)) @ Rz(D(aa))
            dwing(x, R, (0.18 * sd, c.y + dy, dz), M, L, W)
    puff(x, B, tuple(c), 0.3, ry=0.28, n=10)                                 # thorax
    puff(x, B2, tuple(c + Vector((0, 0.05, 0.2))), 0.2, ry=0.16, n=8)
    for sd in (1, -1):                                                       # coral compound eyes on the front
        eyeball(x, (0.19 * sd, c.y + 0.22, 0.38), 0.21, look=(0.15 * sd, 0.05, 1), white=B4, iris=DK, pupil=EY)
    x.st(B2, (-0.1, c.y + 0.05, 0.5), (0.1, c.y + 0.05, 0.5), 0.06, 0.06)
    tail = horn(x, B, [(0, c.y + 0.05, -0.2), (0, c.y + 0.4, -0.55), (0, c.y + 0.75, -1.0), (0, c.y + 0.92, -1.5)], 0.17, 0.06, n=6, seg=8, bands=4, bk=B2)
    x.shard(B4, tuple(tail[-1]), tuple(tail[-1] + Vector((0, 0.05, -0.25))), 0.06, n=4, tip=0.5)
    if R.at(2):
        for i in (2, 4, 6): puff(x, GL, tuple(tail[i] + Vector((0, 0.1, 0))), 0.045, n=6)
    if R.at(3):
        orbit(x, (0, 7.4, -0.2), 1.78, 9, M=Rx(D(12)), kinds=(GL, B4, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: broad reed blades
    petiole(x, R, B, to=(0.7, 5.5, 0.1))
    vleaf(x, B, D(-8), (0.7, 5.5, 0.1), 2.25, 0.62, rise=0.5, droop=1.3, th=0.09, n=8, r0=0.0, rib=B2, roll=D(60))
    vleaf(x, B, D(25), (0.7, 5.5, 0.2), 1.5, 0.42, rise=0.6, droop=1.0, th=0.08, n=6, r0=0.0, rib=B2, roll=D(60), tipk=B4)
    if R.at(2): x.st(GL, (0.8, 5.62, 0.25), (1.75, 5.55, 0.12), 0.04, 0.05)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging 3-blade rotor seeds
    to = twig(x, R, B, to=(1.3, 6.6, 0.0))
    x.tube(B, [to, (1.9, 6.78, 0.05), (2.4, 6.6, 0.05)], 0.07, 0.05)
    for (p, r, L) in (((1.3, 6.6, 0.0), 0.2, 0.62), ((2.4, 6.6, 0.05), 0.17, 0.52)):
        b = hang(x, B, p, 0.14, 0.04)
        rotor(x, R, (b[0], b[1] - r * 1.3, b[2]), r, n=3, L=L, W=0.22, down=-30)
        if R.at(2): puff(x, GL, (b[0], b[1] - r * 2.4, b[2]), 0.05, n=6)
    x.shard(B4, (1.9, 6.8, 0.05), (1.9, 6.98, 0.05), 0.06, n=4, tip=0.4)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: giant rotor seed (3 blades in the XY plane)
    frond_mount(x, R, B)
    hub = Vector((0, 5.65, -1.4))
    x.tube(B, [(0, 4.9, -0.95), (0, 5.3, -1.2), tuple(hub)], 0.09, 0.08)
    for i, a in enumerate((90, 210, 330)):
        L = 1.18 if a == 90 else 0.98
        dwing(x, R, tuple(hub + Vector((0.15 * math.cos(D(a)), 0.15 * math.sin(D(a)), -0.03 * i))), Rz(D(a)) @ Rx(D(14)), L, 0.5)
    puff(x, B4, tuple(hub + Vector((0, 0, 0.08))), 0.24, ry=0.12, n=10, M=FACE)
    x.shard(B2, tuple(hub + Vector((0, 0, 0.15))), tuple(hub + Vector((0, 0, 0.45))), 0.08, n=6, tip=0.5)
    if R.at(3): orbit(x, tuple(hub), 1.0, 7, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: reed tendrils with 2-blade spinner seeds
    s = vine_root(x, R, B)
    for pts in ([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.0, 7.1, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.1, -1.6)]):
        c = crv(pts, 10)
        x.chain(B, [tuple(p) for p in c], 0.08, 0.05, step=0.1)
        for t in (4, 8): puff(x, B2, tuple(c[t]), 0.09, n=6)
        e = c[10] + Vector((0.05, -0.2, 0))
        rotor(x, R, tuple(e), 0.14, n=2, L=0.55, W=0.2, down=-25)
        x.st(B, tuple(c[10]), tuple(e + Vector((0, 0.15, 0))), 0.04, 0.04)
        if R.at(2): puff(x, GL, tuple(c[6] + Vector((0, 0.12, 0))), 0.06, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: coral rotor nut + spinning 3-wing ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.8), (1.3, 0.72), (1.8, 0.42), (2.05, 0.0)], n=12, lobes=3, dent=0.1)
    for i in range(3):
        a = 2 * math.pi * i / 3; x.st(B2, (0.8 * math.cos(a), -0.6, 0.8 * math.sin(a)), (0.7 * math.cos(a), 0.6, 0.7 * math.sin(a)), 0.08, 0.08)
    x.shard(B2, (0, 0.95, 0), (0, 1.35, 0), 0.08, n=6, tip=0.45)
    if R.at(1):
        for a in (0.6, 2.5): puff(x, GL, (0.74 * math.cos(a), 0.05, 0.74 * math.sin(a)), 0.08, n=6)
    for i in range(3):                                                       # Ring1: 3 dragonfly wings in the XY plane
        a = 2 * math.pi * i / 3 + 0.5
        dwing(x, R, (0.85 * math.cos(a), 0.85 * math.sin(a), 0), Rz(a), 0.58, 0.42, mem='Ring1', vein='Ring2', spot='Ring2', glow=False, seg=3)
    torus(x, 'Ring2', (0, 0, 0), 0.88, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
