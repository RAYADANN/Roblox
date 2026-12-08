# WIDOW - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: BLACK-RED SPIDER LILY (Lycoris radiata - plant first: a crimson lily with strongly recurved narrow petals whose
# long curving stamens ARE spider legs; the flower heart is a black-widow bud with a red hourglass). Pot = black pot
# wrapped in a silver web cage with a red hourglass; stem = leafless black stalk with red bands and a silk spiral;
# bloom = big recurved crimson lily over a wine under-ring, 8 long stamen legs with black anthers, black widow centre
# (hourglass, red eyes), silver web fan behind (layered crown), orbiting red shards (T3); leaves = wine strap leaves
# with silver midlines; fruits = silk egg sacs; frond = silver spider-web fan with dew drops; vines = silk threads with
# dew and mini spider lilies. Seed = black widow seed with hourglass + spinning leg ring.
import math
from mathutils import Vector, Matrix
from pbase import *

CRIMSON, BLACK, SILVER, WINE = (0.90, 0.07, 0.15), (0.08, 0.06, 0.09), (0.88, 0.88, 0.95), (0.48, 0.05, 0.14)
THEME = {
    'name': 'widow',
    'colors': {'Body': CRIMSON, 'Body2': BLACK, 'Body3': SILVER, 'Body4': WINE, 'Dark': (0.03, 0.02, 0.03),
               'Ring1': BLACK, 'Ring2': CRIMSON},
    'slot_colors': {
        'legs': {'Body': BLACK, 'Body2': CRIMSON, 'Body3': SILVER, 'Body4': WINE},
        'torso': {'Body': BLACK, 'Body2': CRIMSON, 'Body3': SILVER, 'Body4': WINE},
        'core': {'Body': BLACK, 'Body2': CRIMSON, 'Body3': SILVER, 'Body4': WINE},
    },
}
FACE = Rx(D(90))


def hourglass(x, k, c, s, z=1.0):
    """red hourglass mark facing +Z: two small triangles tip to tip"""
    for sg in (1, -1):
        x.hull(k, [(c[0], c[1], c[2]), (c[0], c[1], c[2] + 0.04 * z)] +
               [(c[0] + i * s * 0.6, c[1] + sg * s, c[2] + dz) for i in (-1, 1) for dz in (0.0, 0.04 * z)])


def legs_ring(x, k, c, a_list, L, r=0.04, lift=0.4, tipk=None, R=None, knee=None):
    """spider-leg stamens from c along angles (deg, XY plane; or (deg, L) pairs): knee raised toward +Z, tip curving up"""
    for a in a_list:
        a, LL = (a if isinstance(a, tuple) else (a, L)); d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p = Vector(c)
        pts = [p, p + d * LL * 0.4 + Vector((0, 0.12, lift)), p + d * LL * 0.8 + Vector((0, 0.05, lift * 1.1)), p + d * LL + Vector((0, 0.1, lift * 0.9))]
        x.tube(k, [tuple(q) for q in crv(pts, 4)], r, r * 0.7)
        if tipk: puff(x, tipk, tuple(pts[-1] + Vector((0, 0.04, 0))), r * 1.9, ry=r * 1.2, n=6)
        if knee and R is not None and R.at(2): puff(x, knee, tuple(pts[1]), r * 1.4, n=6)


def web(x, k, c, rx_up, rx_dn, ry, rings=3, spokes=10, w=0.035, a0=0, a1=360, dew=None):
    """spider web in the XY plane (face +Z): spokes + polygon rings; ellipse rx_up above c, rx_dn below"""
    def P(a, t):
        rx = rx_up if math.sin(D(a)) >= 0 else rx_dn
        return Vector((c[0] + rx * t * math.cos(D(a)), c[1] + ry * t * math.sin(D(a)), c[2]))
    angs = [a0 + (a1 - a0) * i / (spokes - (0 if a1 - a0 >= 360 else 1)) for i in range(spokes)]
    for a in angs: x.st(k, tuple(P(a, 0.1)), tuple(P(a, 1.0)), w * 1.4, w * 1.4, up=(0, 0, 1))
    for j in range(rings):
        t = 0.4 + 0.6 * j / max(rings - 1, 1)
        for i in range(len(angs) - (0 if a1 - a0 >= 360 else 1)):
            a, b = angs[i], angs[(i + 1) % len(angs)]
            p, q = P(a, t) + Vector((0, 0, 0.012 * (j + 1))), P(b, t) + Vector((0, 0, 0.012 * (j + 1)))
            x.st(k, tuple(p), tuple(q), w, w, up=(0, 0, 1))
            if dew and (i + j) % 3 == 0: puff(x, dew, tuple((p + q) / 2 + Vector((0, 0, 0.04))), 0.05, n=6)


def mini_lily(x, R, c, s):
    petal_ring(x, c, FACE, 6, 0.06 * s, 0.4 * s, 0.1 * s, kinds=(B,), th=0.05, cup=-0.15 * s, rot=0.0, seg=2)
    legs_ring(x, B, (c[0], c[1], c[2] + 0.03), (20, 70, 110, 160, 250, 290), 0.55 * s, r=0.022, lift=0.18 * s, tipk=B2)
    puff(x, B2, (c[0], c[1], c[2] + 0.05), 0.07 * s, n=6)


def legs(x, R):                                   # POT: black pot + silver web cage + red hourglass
    prof = [(0.0, 0.95, B), (0.3, 1.12, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.45, clumps=B2)
    for y, r in ((1.0, 1.165), (1.6, 1.185), (2.2, 1.25)): x.hring(B3, y - 0.025, y + 0.025, r - 0.03, r + 0.035, 12)
    for f in x.around(6, -84, 84): f.st(B3, (1.14, 0.55, 0), (1.29, 2.5, 0), 0.05, 0.05, up=(1, 0, 0))
    f = x.around(1, 45, 45)[0]
    hg = f.sub(Ry(D(90)), (1.24, 1.6, 0.0))
    hourglass(hg, GL if R.at(2) else B2, (0, 0, 0.0), 0.2)
    for f in x.around(3, -60, 60): f.shard(B2, (1.28, 2.62, 0), (1.42, 2.95, 0), 0.05, n=4, tip=0.5)


def torso(x, R):                                  # STEM: leafless black stalk, red bands, silk spiral
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B), n=8, collar=B2, veins=False)
    for y in (3.2, 4.3, 5.35): x.ring(B2, (0, y, 0), 0.26, 0.4, 0.12, n=8)
    q = []
    for i in range(25):
        t = i / 24; y = 2.8 + 2.9 * t; r = 0.39 - 0.06 * t; a = t * 2 * math.pi * 1.5
        q.append((r * math.cos(a), y, r * math.sin(a)))
    x.chain(GL if R.at(1) else B3, q, 0.035, 0.035, step=0.07)
    for (sd, y) in ((1, 3.75), (-1, 4.85)):                                  # tiny bracts
        x.blade(B4, (0.25 * sd, y, 0.1), (0.55 * sd, y + 0.4, 0.2), 0.16, th=0.05, up=(0, 0, 1))


def head(x, R):                                   # BLOOM: recurved spider lily + stamen legs + widow heart + web
    neck(x, R, B2)
    c = (0, 7.2, 0.12)
    x.st(B2, (0, 6.15, 0.0), (0, 7.0, 0.05), 0.2, 0.2)
    web(x, B3, (0, 7.2, -0.55), 1.92, 1.22, 0.95, rings=2, spokes=8, dew=GL if R.at(2) else None)
    petal_ring(x, (0, 7.25, -0.02), FACE, 6, 0.22, 0.7, 0.3, kinds=(B4,), th=0.08, cup=-0.3, rot=D(30), seg=3, tip=0.08)
    petal_ring(x, c, FACE, 6, 0.22, 0.85, 0.32, kinds=(B,), th=0.09, cup=-0.45, rot=0.0, seg=3, tip=0.08, rib=B4)
    legs_ring(x, B, (0, 7.2, 0.3), [(42, 1.15), (20, 1.35), (0, 1.4), (-14, 1.2), (138, 1.15), (160, 1.35), (180, 1.4), (194, 1.2)], 1.3, r=0.045, lift=0.42, tipk=B2, R=R, knee=GL)
    puff(x, B2, (0, 7.18, 0.42), 0.36, ry=0.3, n=10)                         # widow abdomen
    hourglass(x, GL if R.at(1) else B, (0, 7.17, 0.78), 0.16)
    puff(x, B2, (0, 7.55, 0.55), 0.2, ry=0.16, n=8)                          # head
    for sd in (1, -1):
        eyeball(x, (0.08 * sd, 7.6, 0.71), 0.065, look=(0, 0.1, 1), white=B, iris=DK, pupil=EY)
    if R.at(3):
        orbit(x, (0, 7.45, -0.25), 1.75, 9, M=Rx(D(12)), kinds=(GL, B, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: wine strap leaves with silver midline
    petiole(x, R, B4, to=(0.75, 5.5, 0.1))
    vleaf(x, B4, D(-6), (0.75, 5.5, 0.1), 2.15, 0.42, rise=0.55, droop=1.75, th=0.08, n=8, r0=0.0, rib=B3, roll=D(70), ribw=0.05)
    vleaf(x, B, D(22), (0.75, 5.5, 0.2), 1.6, 0.32, rise=0.6, droop=1.4, th=0.07, n=6, r0=0.0, rib=B3, roll=D(70))
    if R.at(2): vleaf(x, GL, D(-6), (0.75, 5.5, 0.1), 1.5, 0.08, rise=0.55 * 0.65, droop=1.75 * 0.43, th=0.11, n=5, r0=0.0, roll=D(70))
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: silk egg sacs
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.9, 0.34), ((2.4, 6.55, 0.05), 0.76, 0.28)):
        b = hang(x, B3, p, 0.15, 0.03)
        lathe(x, B3, (b[0], b[1] - h, b[2]), [(0.0, 0.0), (0.15 * h, r * 0.75), (0.5 * h, r), (0.85 * h, r * 0.6), (h, 0.0)], n=10, lobes=6, dent=0.06)
        x.st(B3, (b[0] - r * 0.9, b[1] - h * 0.3, b[2] + r * 0.2), (b[0] + r * 0.9, b[1] - h * 0.62, b[2] + r * 0.3), 0.04, 0.04)
        puff(x, GL if R.at(2) else B, (b[0], b[1] - h * 0.5, b[2] + r * 0.96), r * 0.14, ry=r * 0.05, n=6, M=FACE)
    lathe(x, B, (1.9, 6.72, 0.05), [(0.0, 0.05), (0.08, 0.1), (0.22, 0.0)], n=6)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: silver spider-web fan with dew drops
    frond_mount(x, R, B2)
    x.tube(B2, [(0, 4.9, -0.95), (0, 4.9, -1.3)], 0.1, 0.1)
    web(x, B3, (0, 4.9, -1.35), 1.04, 1.04, 2.1, rings=3, spokes=7, w=0.04, a0=35, a1=145, dew=GL if R.at(2) else B)
    for sd in (1, -1): x.st(B2, (0, 4.9, -1.3), (0.95 * sd, 4.95, -1.3), 0.06, 0.06)
    puff(x, B, (0, 4.9, -1.25), 0.18, n=8)
    if R.at(3): orbit(x, (0, 5.9, -1.5), 0.85, 6, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: silk threads with dew + mini spider lilies
    s = vine_root(x, R, B2)
    for pts in ([s, (1.4, 6.4, -1.1), (2.3, 6.85, -1.35), (3.0, 6.9, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.1, -1.6)]):
        c = crv(pts, 10)
        x.chain(B2, [tuple(p) for p in c], 0.07, 0.04, step=0.1)
        x.tube(B3, [tuple(c[3] + Vector((0, 0, 0))), tuple(c[3] + Vector((0.1, -0.6, 0.05)))], 0.02, 0.02)
        puff(x, GL if R.at(2) else B3, tuple(c[3] + Vector((0.1, -0.65, 0.05))), 0.07, n=6)
        mini_lily(x, R, tuple(c[10] + Vector((0, 0.05, 0.1))), 0.62)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: black widow seed + hourglass + spinning leg ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.66), (0.75, 0.84), (1.3, 0.76), (1.75, 0.45), (1.95, 0.0)], n=12)
    hourglass(x, GL if R.at(1) else B2, (0, -0.1, 0.8), 0.3)
    puff(x, B, (0, 0.85, 0.35), 0.34, ry=0.24, n=10)
    for sd in (1, -1):
        eyeball(x, (0.13 * sd, 0.92, 0.64), 0.1, look=(0, 0.1, 1), white=B2, iris=DK, pupil=EY)
    petal_ring(x, (0, 0.95, -0.1), None, 6, 0.08, 0.38, 0.12, kinds=(B2,), th=0.05, cup=0.25, rot=0.3, seg=2)   # red lily sprout
    for i in range(8):                                                       # Ring1: 8 bent legs in the XY plane
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        p0 = d * 0.95; p1 = d * 1.25 + tg * 0.12; p2 = d * 1.38 + tg * 0.32
        x.st('Ring1', tuple(p0), tuple(p1), 0.07, 0.07, up=(0, 0, 1)); x.st('Ring1', tuple(p1), tuple(p2), 0.06, 0.06, up=(0, 0, 1))
        puff(x, 'Ring2', tuple(p1), 0.06, n=6)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
