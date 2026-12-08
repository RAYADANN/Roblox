# FENNEC - Blackhat components (rank 14, T2 + extra glow: near the top), seed Kernel (rank 12, T2).
# Idea: fox-ear fern. Plant first: a desert fern (fuzzy rhizome stem, pinnate fronds, fiddlehead croziers) whose bloom is a
# fennec-face blossom - cream face puff with big eyes and a black nose inside a ruff of pointed petals, crowned by two
# GIANT fox-ear leaves (orange, veined, pink inner, dark tips) that make the silhouette. Leaves = ear-shaped fern leaves,
# fruits = fluffy fox-tail pods, frond = fern fan, vines = fiddlehead curls. Pot = dune-striped sandstone with paw prints.
import math
from mathutils import Vector
from pbase import *

SAND, FOX, FOX2, CREAM, PINK, FERN, FERN2, DUNE, BROWN, INK = (0.96, 0.78, 0.50), (0.97, 0.52, 0.18), (0.82, 0.36, 0.12), \
    (1.0, 0.94, 0.82), (1.0, 0.62, 0.70), (0.30, 0.70, 0.30), (0.52, 0.84, 0.36), (0.86, 0.52, 0.30), (0.52, 0.32, 0.18), (0.14, 0.09, 0.08)
THEME = {
    'name': 'fennec', 'tierup': (10, 2),
    'colors': {'Body': FERN, 'Body2': FERN2, 'Body3': FOX, 'Body4': CREAM, 'Dark': INK, 'Ring1': FOX, 'Ring2': CREAM},
    'slot_colors': {
        'legs': {'Body': SAND, 'Body2': DUNE, 'Body3': FOX, 'Body4': CREAM},
        'torso': {'Body': BROWN, 'Body2': FOX2, 'Body3': CREAM, 'Body4': FERN},
        'head': {'Body': FOX, 'Body2': CREAM, 'Body3': PINK, 'Body4': SAND},
        'arms': {'Body': FERN, 'Body2': FERN2, 'Body3': FOX, 'Body4': SAND},
        'shoulders': {'Body': FERN, 'Body2': FOX, 'Body3': CREAM, 'Body4': FOX2},
        'core': {'Body': FOX, 'Body2': CREAM, 'Body3': PINK, 'Body4': SAND},
    },
}


def ear(x, k, inner, tipk, base, tip, w, th=0.14, fur=None, back=None, rows=4):
    # big triangular ear / ear leaf: base centre -> tip in its own plane (face +Z), pink inner plate, dark tip,
    # fur tufts along the inner edge, veins on the back
    b = Vector(base); t = Vector(tip); d = (t - b); L = d.length; u = d.normalized(); s = Vector((-u.y, u.x, 0))
    p0 = b - s * w / 2; p1 = b + s * w / 2
    def tri(a, c, e, z0, z1, kk):
        x.hull(kk, [tuple(q + Vector((0, 0, z))) for q in (a, c, e) for z in (z0, z1)])
    m0 = p0.lerp(t, 0.78); m1 = p1.lerp(t, 0.78)
    x.hull(k, [tuple(q + Vector((0, 0, z))) for q in (p0, p1, m1, m0) for z in (-th / 2, th / 2)])
    tri(m0, m1, t, -th / 2 + 0.005, th / 2 - 0.005, tipk)
    ip0 = p0.lerp(t, 0.1) + s * w * 0.14; ip1 = p1.lerp(t, 0.1) - s * w * 0.14; it = b.lerp(t, 0.82)
    tri(ip0, ip1, it, th / 2 - 0.02, th / 2 + 0.05, inner)
    if fur:
        for i in range(rows):
            f_ = 0.2 + 0.15 * i; c = b.lerp(t, f_)
            for sg in (-1, 1):
                q = c + s * sg * w * (0.3 - 0.2 * f_)
                x.shard(fur, tuple(q + Vector((0, 0, th / 2 + 0.03))), tuple(q - s * sg * 0.18 + u * 0.12 + Vector((0, 0, th / 2 + 0.08))), 0.04, n=4, tip=0.6)
    if back:
        x.st(back, tuple(b + Vector((0, 0, -th / 2 - 0.02))), tuple(b.lerp(t, 0.8) + Vector((0, 0, -th / 2 - 0.02))), 0.06, 0.04)


def face(x, R, c, s, eyes=True):
    # fennec face: sand head puff, cream cheeks + muzzle, black nose, big glossy eyes
    cx, cy, cz = c
    puff(x, B, c, 0.72 * s, ry=0.62 * s, n=12, kinds=(B2, B2, B, B, B, B))
    for sg in (-1, 1): puff(x, B2, (cx + sg * 0.36 * s, cy - 0.2 * s, cz + 0.4 * s), 0.3 * s, ry=0.24 * s, n=8)
    puff(x, B2, (cx, cy - 0.22 * s, cz + 0.55 * s), 0.26 * s, ry=0.2 * s, n=8)
    puff(x, DK, (cx, cy - 0.12 * s, cz + 0.78 * s), 0.09 * s, ry=0.07 * s, n=8)
    if eyes:
        for sg in (-1, 1):
            puff(x, DK, (cx + sg * 0.3 * s, cy + 0.1 * s, cz + 0.6 * s), 0.15 * s, ry=0.17 * s, n=8, M=Rx(D(90)))
            puff(x, B2, (cx + sg * 0.3 * s + 0.05 * s, cy + 0.17 * s, cz + 0.7 * s), 0.055 * s, n=6)
            if R.at(1): puff(x, EY, (cx + sg * 0.3 * s - 0.04 * s, cy + 0.03 * s, cz + 0.7 * s), 0.035 * s, n=6)


def legs(x, R):                                   # POT: dune-striped sandstone pot with paw prints
    prof = [(0.0, 0.92, B2), (0.22, 1.06, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.42, clumps=B4)
    for (y0, amp) in ((0.85, 0.1), (1.55, 0.12), (2.15, 0.08)):                       # dune waves
        q = []
        for i in range(13):
            a = -math.pi / 2 + 0.05 + (math.pi - 0.1) * i / 12; y = y0 + amp * math.sin(i * 1.3); r = 1.08 + 0.1 * y + 0.04
            q.append((r * math.cos(a), y, r * math.sin(a)))
        for p0, p1 in zip(q[:-1], q[1:]): x.st(B2, p0, p1, 0.12, 0.06, up=(p0[0], 0, p0[2]))
    for (yaw, yy) in ((20, 1.2), (62, 1.85)):                                           # paw prints
        g = x.sub(Ry(-D(yaw)))
        puff(g, B3, (1.22, yy, 0.0), 0.15, ry=0.12, n=8, M=Rz(D(-90)))
        for (dy, dz) in ((0.18, -0.12), (0.22, 0.0), (0.18, 0.12)): puff(g, B3, (1.2, yy + dy, dz), 0.055, n=6, M=Rz(D(-90)))
    for (px, pz) in ((0.55, 0.3), (0.7, -0.45)):
        x.tube(FERN if False else B4, [(px, SOIL_Y, pz), (px + 0.1, SOIL_Y + 0.15, pz), (px + 0.05, SOIL_Y + 0.25, pz)], 0.04, 0.03)


def torso(x, R):                                  # STEM: fuzzy fern rhizome with scale tufts and frond bases
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.33, kinds=(B, B2), n=8, collar=B4)
    for j in range(7):
        y = 2.9 + 0.42 * j
        for i in range(5):
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / 5; r = 0.4 - 0.01 * j
            x.shard(B3 if (i + j) % 2 else B2, (r * math.cos(a), y, r * math.sin(a)), ((r + 0.16) * math.cos(a), y + 0.14, (r + 0.16) * math.sin(a)), 0.05, n=4, tip=0.6)
    for (y, a) in ((3.6, 0.5), (4.6, 2.8)):
        palm_frond(x, B4, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), Ry(-a) @ Rz(D(30)), 0.6, 0.22, n=4, rise=0.2, droop=0.25, th=0.05)


def head(x, R):                                   # BLOOM: fennec-face blossom with two giant fox-ear leaves
    neck(x, R, B4)
    f = x.sub(Rx(D(90)), (0, 7.02, -0.3))
    petal_ring(f, (0, 0, 0), None, 12, 0.45, 0.55, 0.4, kinds=(B, B4), th=0.08, cup=0.18, rot=D(15), tipk=B2)   # ruff
    face(x, R, (0, 6.98, 0.0), 1.12)
    for sg in (-1, 1):
        ear(x, B, B3, DK, (sg * 0.5, 7.3, -0.14), (sg * 1.74, 8.16, -0.14), 0.9, th=0.16, fur=B2, back=B4)
    if R.at(2):
        for sg in (-1, 1): x.st(GL, (sg * 0.55, 7.3, -0.22), (sg * 1.45, 8.0, -0.22), 0.05, 0.04)
        motes(x, (0, 7.35, 0), 1.9, 14, (GL, B4, AC), seed=80, size=0.065, yr=0.65, shard=True)


def arms(x, R):                                   # LEAVES: big ear-shaped fern leaf + small one + fiddlehead
    to = petiole(x, R, B, to=(0.75, 5.5, 0.05))
    f = x.sub(Ry(D(-12)) @ Rx(D(-10)), to)
    ear(f, B, B2, B3, (0.0, 0.0, 0.0), (2.0, 0.55, 0.0), 1.15, th=0.12, fur=B4, back=B2, rows=4)
    g = x.sub(Ry(D(25)) @ Rx(D(10)), (0.6, 5.35, -0.1))
    ear(g, B2, B, B3, (0.0, 0.0, 0.0), (1.3, -0.55, 0.0), 0.72, th=0.1, fur=None, back=B)
    q = [(0.6, 5.5, 0.15), (0.9, 6.0, 0.3)] + [(0.95 + 0.2 * math.cos(t), 6.15 + 0.2 * math.sin(t), 0.3) for t in (3.2, 2.0, 0.8, -0.4, -1.6)]
    x.tube(B, q, 0.06, 0.04, seg=10)
    if R.at(2):
        vein(x, R, [(0.85, 5.55, 0.1), (1.7, 5.75, -0.25), (2.5, 6.0, -0.4)], t=2, w=0.04)
        motes(x, (2.0, 5.8, 0.2), 0.6, 7, (GL, B4), seed=6, size=0.05, yr=0.4, shard=True)


def tail(x, c, s, M=None):
    # fluffy fox-tail pod: lobed lathe teardrop, orange with a cream tip
    f = x.sub(M, c)
    lathe(f, B2, (0, 0, 0), [(0, 0.0), (0.12 * s, 0.14 * s), (0.4 * s, 0.26 * s), (0.75 * s, 0.28 * s), (1.0 * s, 0.2 * s), (1.18 * s, 0.1 * s), (1.3 * s, 0.0)],
          n=8, lobes=8, dent=0.2, kinds=(B2, B4))
    lathe(f, B3, (0, 0, 0), [(1.0 * s, 0.205 * s), (1.18 * s, 0.11 * s), (1.32 * s, 0.0)], n=8, rot=0.2)
    return f


def shoulders(x, R):                              # FRUITS: fluffy fox-tail pods hanging from a twig
    to = twig(x, R, B, to=(1.4, 6.35, 0.05))
    x.tube(B, [to, (1.95, 6.45, 0.08), (2.45, 6.25, 0.1)], 0.06, 0.045)
    for (p, s, a) in (((1.4, 6.35, 0.05), 0.62, 165), ((1.95, 6.45, 0.08), 0.5, 175), ((2.45, 6.25, 0.1), 0.56, 155)):
        tail(x, p, s, M=Rz(D(a)))
    if R.at(2): motes(x, (1.95, 5.6, 0.05), 0.65, 7, (GL, B3), seed=8, size=0.05, yr=0.45, shard=True)


def reactor(x, R):                                # FROND: fan of pinnate fern fronds with orange tips
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((60, 1.35), (75, 1.65), (90, 1.8), (105, 1.65), (120, 1.35))):
        palm_frond(x, B if i % 2 == 0 else B2, (0, 4.95, -1.1 - 0.07 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, 0.55, n=7, rise=0.0, droop=0.15, th=0.07, rib=B, tipk=B3)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.0, -1.3), 0.75, 8, (GL, B3), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: fern runners ending in fiddlehead curls
    s = vine_root(x, R, B)
    for (pts, c, r) in (([s, (1.4, 6.45, -1.2), (2.25, 6.85, -1.4)], (2.6, 6.95, -1.45), 0.32),
                        ([s, (1.3, 5.4, -1.3), (2.05, 5.0, -1.5)], (2.4, 5.1, -1.55), 0.26)):
        q = list(pts) + [(c[0] + r * (1 - 0.12 * k) * math.cos(t), c[1] + r * (1 - 0.12 * k) * math.sin(t), c[2]) for k, t in enumerate([3.3, 2.2, 1.1, 0.0, -1.1, -2.2, -3.3])]
        x.tube(B, q, 0.08, 0.05, seg=14)
        for t in (0.3, 0.55):
            i = int(t * (len(pts) - 1)); p = Vector(pts[i]).lerp(Vector(pts[i + 1]), 0.5)
            for sg in (-1, 1): vleaf(x, B2, 0, tuple(p), 0.4, 0.16, rise=0.1, droop=0.1, th=0.05, n=3, r0=0.0, M=Rz(D(60 * sg)) @ Rx(D(80)))
        puff(x, B3, c, 0.12, n=8)
    ear(x, B3, B4, DK, (2.9, 6.1, -1.55), (3.35, 6.9, -1.55), 0.42, th=0.08)
    if R.at(2): motes(x, (2.2, 6.0, -1.25), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: little fennec head seed + fluffy tail ring
    seed_base(x, R, DK)
    puff(x, B, (0, -0.15, 0), 0.7, ry=0.66, n=12, kinds=(B, B, B, B, B4, B4))
    face(x, R, (0, -0.05, 0.25), 0.62)
    for sg in (-1, 1): ear(x, B, B3, DK, (sg * 0.32, 0.35, 0.0), (sg * 0.95, 1.18, 0.0), 0.5, th=0.12, fur=B2)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(14):
        a = 2 * math.pi * i / 14; d = Vector((math.cos(a), math.sin(a), 0))
        puff(x, 'Ring1' if i % 2 else 'Ring2', tuple(d * 1.2), 0.16, ry=0.12, n=6, M=Rx(D(90)), rot=0.3)
