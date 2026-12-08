# CHOPPER - Hacked components (rank 7, T1), seed Cracked (rank 6, T1).
# Idea: autumn maple with helicopter samara spinners. Signature: big 5-lobed maple leaves + a crossed samara "rotor" on top.
# Pot = wooden sap bucket with a tap spout and an amber drip, stem = grey maple trunk with a knot and a resting samara,
# bloom = red-orange maple-leaf canopy with a samara rotor on top, leaves = branch with big maple leaves,
# fruits = hanging samara pairs, frond = fan of three maple leaves, vines = branch with spinning samaras.
# Seed = twin samara (V) with glowing wing veins.
import math
from pbase import *

RED, ORNG, YEL, BARK, BARK2 = (0.88, 0.22, 0.12), (0.98, 0.52, 0.14), (1.0, 0.78, 0.24), (0.50, 0.44, 0.40), (0.38, 0.33, 0.30)
SAM, SAM2, WOOD, WOOD2, AMBER, SOILC = (0.86, 0.68, 0.42), (0.70, 0.50, 0.28), (0.72, 0.50, 0.28), (0.55, 0.36, 0.20), (1.0, 0.62, 0.15), (0.20, 0.13, 0.10)
THEME = {
    'name': 'chopper',
    'colors': {'Body': RED, 'Body2': ORNG, 'Body3': YEL, 'Body4': SAM, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': WOOD, 'Body2': WOOD2, 'Body3': RED, 'Body4': AMBER},
        'torso': {'Body': BARK, 'Body2': BARK2, 'Body3': ORNG, 'Body4': SAM},
        'shoulders': {'Body': SAM, 'Body2': SAM2, 'Body3': BARK, 'Body4': RED},
        'wings': {'Body': BARK, 'Body2': ORNG, 'Body3': SAM, 'Body4': RED},
        'core': {'Body': SAM, 'Body2': SAM2, 'Body3': RED, 'Body4': ORNG},
    },
}
LOBES = ((90, 1.0), (40, 0.86), (140, 0.86), (-15, 0.5), (195, 0.5))


def maple(x, k, c, s, M=None, vein=None, th=0.08, stalk=None):
    """flat 5-lobed maple leaf in the local XY plane (face +Z), centre c, size s; returns the frame"""
    f = x.sub(M, c)
    f.bc(k, (0, 0.04 * s, 0), (0.3 * s, 0.28 * s, th / 2))
    for (a, l) in LOBES:
        ar = D(a); d = Vector((math.cos(ar), math.sin(ar), 0)); n = Vector((-d.y, d.x, 0)); L = 0.72 * s * l
        f.taper(k, (0, 0, 0), tuple(d * L), 0.62 * s * l, 0.03, up=(0, 0, 1), t0=th, t1=th)
        for sg in (-1, 1):                                                         # side teeth
            p = d * L * 0.5 + n * sg * 0.12 * s * l
            f.taper(k, tuple(p - n * sg * 0.05 * s), tuple(p + d * 0.12 * s * l + n * sg * 0.16 * s * l), 0.12 * s * l, 0.02, up=(0, 0, 1), t0=th, t1=th)
        if vein: f.st(vein, (0, 0, th / 2 + 0.01), tuple(d * L * 0.8 + Vector((0, 0, th / 2 + 0.01))), 0.04, 0.03, up=(0, 0, 1))
    if stalk: f.st(stalk, (0, 0, 0), (0, -0.45 * s, -0.05), 0.06)
    return f


def samara(x, c, L, M=None, nut=B2, wing=B, vein=None, sym=False):
    """single samara: nut at c, wing along local +X (length L), flat in local XZ (thin along Y)"""
    f = x.sub(M, c); w = L * 0.36
    f.ball(nut, (0, 0, 0), (0.16 * L / 0.9, 0.14 * L / 0.9, 0.14 * L / 0.9), n=6)
    f.hull(wing, [(0.08, dy, z) for dy in (-0.03, 0.03) for z in (-0.06, 0.06)] +
           [(L * 0.45, dy, z) for dy in (-0.03, 0.03) for z in (-w * (0.25 if not sym else 0.5), w * 0.55)] +
           [(L, dy, z) for dy in (-0.03, 0.03) for z in (-w * 0.05, w * 0.35)])
    f.st(nut, (0.08, 0.035, -0.02), (L * 0.95, 0.035, w * 0.05), 0.05, 0.02, up=(0, 1, 0))
    if vein:
        for t in (0.35, 0.6, 0.85): f.st(vein, (L * t * 0.7, 0.04, 0.0), (L * t, 0.04, w * 0.45 * (1.1 - t * 0.5)), 0.03, 0.015, up=(0, 1, 0))
    return f


def pair(x, R, c, L, ang, M=None, k=B, nut=B2):
    """helicopter pair: two samaras joined at c, wings at +-ang from local +Y? (V opening upward) in local XY plane"""
    f = x.sub(M, c)
    for sg in (-1, 1):
        a = D(90 + sg * ang)
        samara(f, (sg * 0.06, 0, 0), L, M=Rz(a) @ Rx(D(90)), nut=nut, wing=k, vein=GL if R.at(1) else None)
    return f


def legs(x, R):                                   # POT: wooden sap bucket
    prof = [(0.0, 1.12, B), (0.2, 1.16, B), (2.56, 1.34, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.22, rim_out=0.06, band=1.45, clumps=B4)
    rr = lambda y: 1.16 + 0.18 * (y - 0.2) / 2.36
    for i, f in enumerate(x.around(7, -84, 84)):                                    # staves
        f.b(B2, rr(1.3) - 0.03, rr(1.3) + 0.03, 0.15, 2.5, -0.035, 0.035)
    for y in (0.45, 2.2): x.hring(B3, y - 0.1, y + 0.1, rr(y) - 0.02, rr(y) + 0.05, 12)  # red hoops
    f = x.sub(Ry(-D(58)))                                                          # tap spout + drip
    f.st(B2, (rr(1.9) - 0.05, 1.9, 0), (rr(1.9) + 0.32, 1.86, 0), 0.12, 0.12)
    f.st(B2, (rr(1.9) + 0.3, 1.86, 0), (rr(1.9) + 0.34, 1.72, 0), 0.1, 0.1)
    f.ball(GL if R.at(1) else B4, (rr(1.9) + 0.34, 1.56, 0), (0.07, 0.1, 0.07), n=6)
    maple(x, B3, (rr(1.2) * math.cos(D(22)) + 0.05, 1.2, rr(1.2) * math.sin(D(22)) + 0.02), 0.52, M=Ry(-D(22) + D(90)) @ Rz(D(18)), th=0.05)
    samara(x, (0.55, SOIL_Y + 0.06, 0.35), 0.6, M=Ry(D(30)) @ Rz(D(0)), nut=B2, wing=B4)
    maple(x, B4, (0.8, SOIL_Y + 0.04, -0.4), 0.38, M=Rx(D(-90)) @ Rz(D(30)), th=0.04)


def torso(x, R):                                  # STEM: grey maple trunk with a knot and a twig
    pts = [(0, 2.5, 0), (0.06, 3.5, 0.03), (-0.05, 4.6, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.48, 0.34, kinds=(B, B2, B), n=8, collar=B2)
    for (a, y0, y1) in ((0.5, 2.7, 3.6), (2.0, 3.3, 4.4), (3.7, 2.9, 3.7), (5.2, 4.2, 5.2), (1.2, 4.6, 5.5)):   # bark plates
        r = 0.46 - 0.035 * (y0 - 2.5); x.sub(Ry(-a)).b(B2, r - 0.04, r + 0.05, y0, y1, -0.07, 0.07)
    f = x.sub(Ry(-D(110)))                                                          # knot hole
    f.b(B2, 0.38, 0.5, 3.75, 4.15, -0.17, 0.17); f.b(DK, 0.44, 0.53, 3.82, 4.08, -0.1, 0.1)
    x.tube(B, [(0.3, 4.8, 0.1), (0.5, 5.0, 0.32), (0.55, 5.2, 0.45)], 0.07, 0.05)  # twig with a small leaf
    maple(x, B3, (0.52, 5.42, 0.55), 0.4, M=Rx(D(-15)), th=0.06)
    samara(x, (-0.35, 4.55, 0.35), 0.55, M=Ry(D(-50)) @ Rz(D(70)), nut=B2, wing=B4)


def head(x, R):                                   # BLOOM: maple canopy + samara rotor
    neck(x, R, B4)
    x.cyl(B4, (0, 6.42, 0), 0.32, 0.4, n=8, r2=0.26)
    x.vball(B, (0, 7.05, 0), (0.95, 0.72, 0.95), n=4, kinds=(B, B2, B, B3))
    for i in range(7):                                                             # dome of big maple leaves
        a = 2 * math.pi * (i + 0.25) / 7; ca, sa = math.cos(a), math.sin(a)
        maple(x, (B, B2, B, B3)[i % 4], (1.08 * ca, 6.95 + 0.12 * (i % 2), 1.08 * sa), 1.18, M=Ry(-a + D(90)) @ Rx(D(-12)),
              vein=B3 if i % 4 != 3 else B2, th=0.09)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.4
        maple(x, (B3, B2, B)[i], (0.5 * math.cos(a), 7.5, 0.5 * math.sin(a)), 1.0, M=Ry(-a + D(90)) @ Rx(D(-40)), th=0.08)
    x.cyl(B4, (0, 7.82, 0), 0.08, 0.2, n=6)                                          # rotor hub
    for sg in (0, 1):                                                              # crossed samara rotor
        for sd in (-1, 1):
            samara(x, (sd * 0.1, 7.97, 0.0), 1.75, M=Ry(D(sg * 90 + (0 if sd > 0 else 180) + 20)) @ Rz(D(4)), nut='Body4', wing='Body4',
                   vein=GL if R.at(1) else B2)
    if R.at(1): x.cyl(GL, (0, 7.97, 0), 0.12, 0.06, n=8)


def arms(x, R):                                   # LEAVES: branch with big maple leaves
    to = petiole(x, R, B4, to=(0.9, 5.6, 0.05))
    x.tube(B4, [to, (1.5, 5.45, 0.12), (2.0, 5.0, 0.2)], 0.08, 0.05)
    maple(x, B, (1.95, 4.45, 0.28), 1.3, M=Rz(D(-20)) @ Rx(D(-8)), vein=B2, stalk=B4)
    maple(x, B2, (1.3, 6.0, 0.2), 0.85, M=Rz(D(25)) @ Rx(D(-12)), vein=B3, stalk=B4)
    maple(x, B3, (2.55, 5.55, 0.05), 0.55, M=Rz(D(-50)) @ Ry(D(-25)), vein=B2)
    if R.at(1): x.bc(GL, (1.5, 5.45, 0.24), 0.05)


def shoulders(x, R):                              # FRUITS: hanging samara pairs
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.95, 6.75, 0.1), (2.4, 6.65, 0.12)], 0.07, 0.05)
    for (top, L) in (((1.4, 6.55, 0.08), 1.0), ((2.4, 6.6, 0.14), 0.8)):
        b = hang(x, B3, top, 0.15)
        pair(x, R, (b[0], b[1] - 0.06, b[2] + 0.06), L, 155, M=None, k=B, nut=B2)
    x.bc(B2, (1.95, 6.72, 0.1), (0.1, 0.12, 0.1))


def reactor(x, R):                                # FROND: fan of three maple leaves
    b = frond_mount(x, R, B4)
    for (c, s, a, k) in (((0, 5.95, -1.35), 1.25, 0, B), ((-0.5, 4.75, -1.2), 0.75, 35, B2), ((0.5, 4.75, -1.2), 0.75, -35, B3)):
        x.st(B4, (0, b[1], -1.05), (c[0] * 0.7, c[1] - 0.3 * s, c[2] + 0.05), 0.07)
        maple(x, k, c, s, M=Rz(D(a)), vein=B2 if k != B2 else B3)
    if R.at(1): x.bc(GL, (0, 5.95, -1.27), (0.07, 0.07, 0.04))


def wings(x, R):                                  # VINES: branch with spinning samaras
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.3), (2.2, 6.75, -1.5), (2.95, 6.6, -1.65), (3.25, 6.2, -1.75)], 0.1, 0.06)
    x.tube(B, [s, (1.25, 5.35, -1.4), (1.95, 4.95, -1.7), (2.5, 4.75, -1.85)], 0.08, 0.05)
    pair(x, R, (3.25, 6.12, -1.75), 0.75, 150, k=B3, nut=B)
    pair(x, R, (2.5, 4.68, -1.85), 0.65, 150, k=B3, nut=B)
    samara(x, (2.4, 7.3, -1.55), 0.7, M=Rz(D(15)), nut=B, wing=B3, vein=GL if R.at(1) else None)   # spinning free samara
    maple(x, B2, (1.75, 6.75, -1.45), 0.5, M=Rz(D(20)), vein=B4)
    maple(x, B4, (1.6, 5.05, -1.55), 0.45, M=Rz(D(-30)))


def core(x, R):                                   # SEED: twin samara (V) with glowing veins
    seed_base(x, R, DK)
    for sg in (-1, 1):
        a = D(90 + sg * 38)
        samara(x, (sg * 0.28, -0.45, 0), 1.85, M=Rz(a) @ Rx(D(90)), nut=B2, wing=B, vein=GL if R.at(1) else B2)
    x.ball(B2, (0, -0.5, 0), (0.42, 0.34, 0.36), n=8)
    x.st(B3, (0, -0.2, 0), (0, 0.1, 0), 0.08)
    maple(x, B3, (0, 0.32, 0.05), 0.42, th=0.06)
