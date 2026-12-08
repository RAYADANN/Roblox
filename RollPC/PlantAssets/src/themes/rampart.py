# RAMPART - Overmind components (rank 15, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: castle-wall ivy with turret buds. Plant first: a woody ivy vine (twisted bark trunk, dark blue-green ivy leaves
# with light lime rims) whose buds are CASTLE TURRETS: ribbed royal-blue petal towers with a ring of square merlon petals
# and a golden spire cone. Bloom = big central turret bud + two flanking pennant turrets over an ivy-leaf skirt,
# leaves = ivy runners with 5-lobed ivy leaves, fruits = three little turret buds, frond = ivy-covered crenellated
# castle wall with arrow slits and a red banner, vines = ivy tendrils with pennant flags and a bud. Pot = stone tower
# pot with offset brick courses, merlon rim and an arched door. Seed = turret acorn in a spinning merlon ring.
import math
from mathutils import Vector
from pbase import *

STONE, STONE2, IVY, LIME, ROYAL, ROYAL2, GOLD, RED, BARK, INK = (0.70, 0.68, 0.76), (0.50, 0.48, 0.60), \
    (0.10, 0.40, 0.38), (0.62, 0.84, 0.30), (0.28, 0.32, 0.86), (0.48, 0.56, 0.98), (0.99, 0.78, 0.24), \
    (0.86, 0.14, 0.20), (0.40, 0.28, 0.22), (0.15, 0.13, 0.22)
THEME = {
    'name': 'rampart', 'tierup': (10, 2),
    'colors': {'Body': IVY, 'Body2': LIME, 'Body3': ROYAL, 'Body4': GOLD, 'Dark': INK, 'Ring1': STONE, 'Ring2': RED},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': STONE2, 'Body3': IVY, 'Body4': LIME},
        'torso': {'Body': BARK, 'Body2': IVY, 'Body3': LIME, 'Body4': STONE},
        'head': {'Body': ROYAL, 'Body2': ROYAL2, 'Body3': IVY, 'Body4': GOLD},
        'shoulders': {'Body': ROYAL, 'Body2': ROYAL2, 'Body3': IVY, 'Body4': GOLD},
        'reactor': {'Body': STONE, 'Body2': STONE2, 'Body3': IVY, 'Body4': RED},
        'wings': {'Body': IVY, 'Body2': LIME, 'Body3': RED, 'Body4': GOLD},
        'core': {'Body': STONE, 'Body2': STONE2, 'Body3': ROYAL, 'Body4': GOLD},
    },
}


def merlons(f, k, r, y0, y1, n, w=0.12, fill=0.5, rot=0.0):
    """ring of square merlon blocks around local Y (full ring)"""
    hw = math.pi * r / n * fill
    for i in range(n):
        g = f.sub(Ry(-(rot + 2 * math.pi * i / n)))
        g.b(k, r - w, r + w, y0, y1, -hw, hw)


def ivy(x, k, base, M, s, rib=None, tipk=None):
    return lobed_leaf(x, k, base, M, 0.62 * s, 0.42 * s, lobes=5, spread=150, th=0.07, rib=rib, seg=3, droop=0.1, tipk=tipk)


def turret(x, R, c, M, s, wall=B, wall2=B2, roof=B4, sep=B3, flag=None, glow=True, win=True, lob=8):
    """castle-turret flower bud: ribbed petal tower, merlon petal ring, gold spire; returns its frame"""
    f = x.sub(M, c)
    for i in range(5):                                                       # sepals
        a = 2 * math.pi * (i + 0.3) / 5
        f.shard(sep, (0.25 * s * math.cos(a), 0.0, 0.25 * s * math.sin(a)), (0.72 * s * math.cos(a), 0.55 * s, 0.72 * s * math.sin(a)), 0.12 * s, n=4, tip=0.4)
    lathe(f, wall, (0, 0, 0), [(0.0, 0.3 * s), (0.18 * s, 0.62 * s), (0.5 * s, 0.78 * s), (0.95 * s, 0.8 * s), (1.2 * s, 0.74 * s)],
          n=8, lobes=lob, dent=0.1, kinds=(wall, wall2))
    merlons(f, wall2, 0.82 * s, 1.12 * s, 1.42 * s, lob, w=0.11 * s, fill=0.55)
    f.cyl(wall, (0, 1.18 * s, 0), 0.8 * s, 0.1 * s, n=8)
    lathe(f, roof, (0, 1.15 * s, 0), [(0.0, 0.56 * s), (0.3 * s, 0.44 * s), (0.62 * s, 0.2 * s), (0.85 * s, 0.0)], n=8, lobes=lob, dent=0.12)
    if win:
        g = f.sub(Ry(-D(90)))
        g.b(DK, 0.7 * s, 0.86 * s, 0.45 * s, 0.85 * s, -0.09 * s, 0.09 * s)
        g.b(GL if (glow and R.at(2)) else B4, 0.76 * s, 0.89 * s, 0.5 * s, 0.78 * s, -0.05 * s, 0.05 * s)
    if glow and R.at(2): f.ring(GL, (0, 0.98 * s, 0), 0.76 * s, 0.84 * s, 0.06 * s, n=16)
    if flag is not None:
        top = (0, 2.0 * s + 0.35 * s, 0)
        f.st(DK, (0, 1.9 * s, 0), top, 0.05 * s, 0.05 * s)
        d = flag
        f.blade(B3 if roof != B3 else B2, (0, top[1] - 0.06 * s, 0), (d * 0.55 * s, top[1] - 0.16 * s, 0), 0.26 * s, th=0.05 * s, up=(0, 0, 1), mid=0.15, base=0.9)
    return f


def legs(x, R):                                   # POT: stone tower with offset brick courses, merlon rim, arched door
    prof = [(0.0, 1.16, B2), (0.25, 1.16, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.32, clumps=B3)
    for j in range(5):                                                       # brick courses (offset rows)
        y0 = 0.5 + 0.42 * j; n = 5
        for f in x.around(n, -90 + (18 if j % 2 else 0), 90 + (18 if j % 2 else 0)):
            pass
        sh = 18 if j % 2 else 0
        for i in range(n):
            a = -90 + sh + 180 * (i + 0.5) / n
            if a > 88: continue
            r = 1.16 + 0.14 * (y0 + 0.2) / 2.56
            g = x.sub(Ry(-D(a)))
            g.b(B2 if (i + j) % 2 else B, r - 0.05, r + 0.05, y0 + 0.03, y0 + 0.37, -0.3, 0.3)
    for f in x.around(4, -78, 78):                                           # merlons on the rim
        f.b(B, 1.2, 1.44, 2.78, 3.0, -0.16, 0.16)
    g = x.sub(Ry(-D(90)))                                                    # arched door on the front
    g.b(DK, 1.17, 1.3, 0.12, 0.95, -0.26, 0.0)
    for t in range(4):
        a = math.pi / 2 * t / 3
        g.b(B, 1.2, 1.33, 0.95 + 0.24 * math.sin(a) - 0.04, 0.95 + 0.24 * math.sin(a) + 0.07, -0.26 * math.cos(a) - 0.06, min(0.0, -0.26 * math.cos(a) + 0.06))
    g2 = x.sub(Ry(-D(35)))
    g2.b(DK, 1.24, 1.34, 1.7, 2.15, -0.06, 0.06)
    if R.at(2): g2.b(GL, 1.27, 1.36, 1.75, 2.1, -0.035, 0.035)
    q = [(1.18 + 0.1 * math.sin(i), 0.4 + 0.18 * i, -0.6 + 0.12 * i) for i in range(12)]   # ivy climbing the tower
    x.chain(B3, q, 0.05, 0.05, step=0.08)
    for i, p in enumerate(q[1::3]):
        ivy(x, B3 if i % 2 else B4, (p[0] + 0.02, p[1], p[2]), Ry(D(-10 + 15 * i)) @ Rz(D(-95)), 0.5, tipk=B4)


def torso(x, R):                                  # STEM: twisted woody ivy trunk with ivy leaves
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.03), (-0.05, 4.8, -0.02), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.31, kinds=(B, B), n=8, collar=B4)
    for ph in (0.0, math.pi):
        q = []
        for i in range(25):
            t = i / 24; a = t * 2 * math.pi * 1.3 + ph; r = 0.4 - 0.08 * t
            q.append((r * math.cos(a), 2.75 + 2.9 * t, r * math.sin(a)))
        x.chain(B2, q, 0.08, 0.06, step=0.15)
    merlons(x, B4, 0.42, 5.78, 6.02, 8, w=0.07, fill=0.55)
    for i, (a, y) in enumerate(((0.6, 3.4), (2.9, 4.1), (4.9, 4.8), (1.6, 5.35))):
        ivy(x, B2 if i % 2 else B3, (0.36 * math.cos(a), y, 0.36 * math.sin(a)), Ry(-a) @ Rz(D(25)), 0.85, rib=B3 if i % 2 == 0 else None, tipk=B3)


def head(x, R):                                   # BLOOM: castle-turret bud with two pennant turrets
    neck(x, R, B3)
    petal_ring(x, (0, 6.33, 0), None, 7, 0.45, 0.8, 0.52, kinds=(B3,), th=0.08, cup=-0.12, rot=0.2, tipk=B4 if False else None, rib=B2)
    turret(x, R, (0, 6.38, 0), None, 0.9)
    for sd in (1, -1):
        x.tube(B3, [(0.3 * sd, 6.7, 0.0), (0.85 * sd, 6.95, 0.05), (1.3 * sd, 7.08, 0.1)], 0.09, 0.07)
        turret(x, R, (1.34 * sd, 7.05, 0.1), Rz(D(-14 * sd)), 0.5, flag=sd, lob=6)
        ivy(x, B3, (1.0 * sd, 7.0, 0.35), Ry(D(-90 if sd > 0 else 90)) @ Rx(D(30)), 0.6, tipk=B4)
    if R.at(2): motes(x, (0, 7.4, 0), 1.9, 14, (GL, B4, AC), seed=15, size=0.065, yr=0.7, shard=True)


def arms(x, R):                                   # LEAVES: ivy runner with 5-lobed ivy leaves
    to = petiole(x, R, B, to=(0.9, 5.55, 0.05))
    run = [to, (1.5, 5.6, 0.15), (2.1, 5.3, 0.2), (2.6, 4.7, 0.25), (2.75, 4.0, 0.2)]
    x.tube(B, run, 0.07, 0.045)
    c = crv(run, 8)
    for i, (j, s, yw) in enumerate(((1, 1.55, 0), (3, 1.3, 20), (5, 1.1, -20), (7, 0.95, 10), (8, 0.8, 40))):
        p = c[j]
        ivy(x, B if i % 2 == 0 else B2, (p.x, p.y + 0.05, p.z + 0.05), Ry(D(yw)) @ Rz(D(-25 - 12 * i)) @ Rx(D(35)), s,
            rib=None, tipk=B2)
    x.chain(B2, [(2.75, 4.0, 0.2), (2.9, 3.6, 0.25), (2.75, 3.35, 0.3), (2.6, 3.5, 0.3)], 0.035, 0.03, step=0.06)
    if R.at(2): motes(x, (2.0, 5.2, 0.2), 0.7, 6, (GL, B2), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: three turret buds
    to = twig(x, R, B3, to=(1.2, 5.95, 0.05))
    x.tube(B3, [to, (1.85, 6.0, 0.05), (2.42, 5.75, 0.05)], 0.07, 0.05)
    for (p, s, a, fl) in (((1.2, 5.95, 0.05), 0.36, -6, None), ((1.85, 6.0, 0.05), 0.33, -12, 1), ((2.42, 5.75, 0.05), 0.35, -14, None)):
        turret(x, R, p, Rz(D(a)), s, flag=fl, lob=6)
    for (p, yw) in (((1.5, 5.98, 0.1), 0), ((2.2, 5.9, 0.1), 40)):
        ivy(x, B3, p, Ry(D(yw)) @ Rz(D(-50)), 0.5)
    if R.at(2): motes(x, (1.85, 5.4, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: ivy-covered crenellated castle wall with a banner
    frond_mount(x, R, B2)
    z0, z1 = -1.62, -1.22
    x.b(B2, -0.98, 0.98, 3.4, 6.1, z0 + 0.04, z1 - 0.04)
    for j in range(7):                                                       # offset brick faces
        y0 = 3.42 + 0.38 * j; sh = 0.25 if j % 2 else 0.0
        for i in range(5):
            xa = -1.0 + sh + 0.5 * i; xb = xa + 0.46
            xa = max(xa, -1.0); xb = min(xb, 1.0)
            if xb - xa < 0.15: continue
            x.b(B if (i + j) % 2 else B2, xa + 0.02, xb - 0.02, y0 + 0.02, y0 + 0.34, z1 - 0.06, z1 + 0.04)
    for i in range(4):                                                       # merlons
        xc = -0.78 + 0.52 * i
        x.b(B, xc - 0.17, xc + 0.17, 6.1, 6.5, z0, z1)
    for xc in (-0.5, 0.5):                                                   # arrow slits
        x.b(DK, xc - 0.07, xc + 0.07, 4.9, 5.5, z1 - 0.02, z1 + 0.08)
        if R.at(2): x.b(GL, xc - 0.035, xc + 0.035, 4.95, 5.45, z1, z1 + 0.1)
    x.b(DK, -0.05, 0.05, 5.6, 6.95, z1 + 0.06, z1 + 0.16)                    # banner pole + banner
    x.blade(B4, (0.0, 6.85, z1 + 0.2), (0.0, 5.3, z1 + 0.2), 0.55, th=0.06, up=(0, 0, 1), mid=0.15, base=0.95)
    x.b(B4 if False else B2, -0.3, 0.3, 6.78, 6.9, z1 + 0.14, z1 + 0.26)
    q = [(-0.9 + 0.15 * i, 6.45 - 0.35 * abs(math.sin(i * 0.7)) - 0.15 * i, z1 + 0.12) for i in range(12)]
    x.chain(B3, q, 0.05, 0.05, step=0.08)
    for i, p in enumerate(q[::2]):
        ivy(x, B3, (p[0], p[1], p[2] + 0.06), Rx(D(80)) @ Ry(D(30 * i)), 0.7)
    if R.at(2): motes(x, (0, 6.6, -1.4), 0.75, 8, (GL, B4), seed=10, size=0.05, yr=0.5, shard=True)


def wings(x, R):                                  # VINES: ivy tendrils with pennants and a turret bud
    s = vine_root(x, R, B)
    for (pts, end, fl) in (([s, (1.3, 6.5, -1.2), (2.3, 7.1, -1.4)], (3.1, 7.4, -1.6), True),
                           ([s, (1.3, 5.3, -1.3), (2.2, 4.7, -1.5)], (2.9, 4.2, -1.6), False)):
        P = list(pts) + [end]
        x.tube(B, P, 0.07, 0.045, seg=10)
        c = crv(P, 10)
        for i in range(2, 10, 2):
            p = c[i]
            ivy(x, B if i % 4 else B2, (p.x, p.y + 0.04, p.z), Ry(D(20 * i)) @ Rz(D(-30)) @ Rx(D(40)), 0.85 - 0.04 * i, tipk=B2)
        if fl:
            x.st(DK, end, (end[0], end[1] + 0.45, end[2]), 0.05, 0.05)
            x.blade(B3, (end[0], end[1] + 0.4, end[2]), (end[0] + 0.5, end[1] + 0.28, end[2] - 0.05), 0.28, th=0.05, up=(0, 0, 1), mid=0.15, base=0.9)
    turret(x, R, (2.9, 4.05, -1.6), Rz(D(170)), 0.35, roof=B4, wall=B4, wall2=B2, sep=B, win=False)
    if R.at(2): motes(x, (2.3, 6.2, -1.4), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: turret acorn in a spinning merlon ring
    seed_base(x, R, DK)
    turret(x, R, (0, -0.55, 0), None, 0.78, wall=B, wall2=B2, roof=B4, sep=B3)
    if R.at(2): puff(x, GL, (0, 1.12, 0), 0.07, n=6)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    f = x.sub(Rx(D(90)))
    torus(f, 'Ring1', (0, 0, 0), 1.15, 0.07, n=16, m=6, kinds=('Ring1',))
    merlons(f, 'Ring1', 1.15, -0.09, 0.09, 8, w=0.12, fill=0.4, rot=math.pi / 8)
    for i in range(4):
        a = 2 * math.pi * i / 4 + math.pi / 4; d = Vector((math.cos(a), math.sin(a), 0)) * 1.15
        x.blade('Ring2', tuple(d * 1.08), tuple(d * 1.3 + Vector((0.0, 0.0, 0.0))), 0.2, th=0.05, up=(0, 0, 1), mid=0.3, base=0.9)
