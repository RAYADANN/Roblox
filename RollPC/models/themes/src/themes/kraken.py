# KRAKEN — Firmware components (rank 18, tier 2), Blackhat core (Gyro gate gripped by tentacles, eye heart)
# Read: purple octopus mantle head with big slit-pupil eyes and tentacle beard, pink suckers, tentacles curling off
# shoulders, wings, feet and fists. Tier 2: layered armour, more neon, big curling silhouette.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'kraken', 'core': 'gyro',
    'colors': {'Body': (0.44, 0.20, 0.62), 'Body2': (1.00, 0.60, 0.72), 'Body3': (0.12, 0.58, 0.62),
               'Dark': (0.08, 0.06, 0.12), 'Ring1': (0.12, 0.58, 0.62), 'Ring2': (0.44, 0.20, 0.62)},
}
P, PK, TL = 'Body', 'Body2', 'Body3'


def tentacle(g, pts, r0, r1, suck=(0, -1, 0), kind=P, every=2, glow=False):
    """brick tentacle along pts with pink suckers on the `suck` side (unit-ish direction)"""
    pts = [Vector(p) for p in pts]
    segs = list(zip(pts[:-1], pts[1:]))
    tot = sum((b - a).length for a, b in segs)
    acc = 0.0; k = 0
    sv = Vector(suck).normalized()
    for a, b in segs:
        L = (b - a).length
        st = max(0.07, min(r0, r1) * 1.5)
        m = max(1, int(L / st))
        for i in range(m):
            c = a.lerp(b, (i + 0.5) / m)
            f = (acc + L * (i + 0.5) / m) / tot
            r = r0 + (r1 - r0) * f
            g.b(kind, c.x - r, c.x + r, c.y - r, c.y + r, c.z - r, c.z + r)
            if k % every == 0 and r > 0.05:
                s = r * 0.55; q = c + sv * (r + 0.01)
                h = Vector((s if abs(sv.x) < 0.7 else 0.03, s if abs(sv.y) < 0.7 else 0.03, s if abs(sv.z) < 0.7 else 0.03))
                g.b('Glow' if glow and k % (every * 3) == 0 else PK, q.x - h.x, q.x + h.x, q.y - h.y, q.y + h.y, q.z - h.z, q.z + h.z, flat=True)
            k += 1
        acc += L


def legs(p, g, R):
    def toes(g, R):
        g.b(P, LX - 0.62, LX + 0.62, 0.20, 0.78, -0.86, 1.00)
        for k, dx in ((-1, -0.40), (0, 0.0), (1, 0.40)):
            x = LX + dx
            tentacle(g, [(x, 0.40, 0.90), (x + dx * 0.3, 0.22, 1.30), (x + dx * 0.6, 0.24, 1.62), (x + dx * 0.7, 0.46, 1.74)],
                     0.17, 0.07, suck=(0, -1, 0))
    base.legs(g, R, shell=P, plate=TL, foot=toes)
    # tentacle coiling up the shin
    tentacle(g, [(LX + 0.70, 1.10, 0.30), (LX + 0.40, 1.30, 0.70), (LX - 0.30, 1.50, 0.70), (LX - 0.68, 1.70, 0.20)],
             0.13, 0.10, suck=(0, 0, 1), glow=R.at(2))
    # pink sucker rows on the outer shin
    for v in (1.30, 1.56):
        g.f(PK, 'S', LX + 0.62, 0.30, 0.44, v, v + 0.14, 0, 0.04, flat=True)


def torso(p, g, R):
    base.torso(g, R, shell=P, chest=TL, belly=PK)
    # sucker rows on the pecs
    for sx in (-1, 1):
        for (u, v) in ((0.84, 5.56), (1.06, 5.56), (1.28, 5.56)):
            g.b(PK, sx * u - 0.06, sx * u + 0.06, v - 0.06, v + 0.06, 0.92, 0.97, flat=True)
    # tentacles wrapping the waist
    tentacle(g, [(-1.10, 3.30, 0.50), (-0.60, 3.10, 0.82), (0.20, 3.20, 0.84), (0.80, 3.40, 0.74), (1.12, 3.70, 0.40)],
             0.13, 0.11, suck=(0, 0, 1), glow=R.at(2))
    # ink gland glow on the back
    g.neon(R.at(2), 'K', -1.00, -0.40, 0.40, 4.20, 5.20, t=0.04)


def head(p, g, R):
    base.neck(g, R)
    # face block + mantle bulb
    g.b(P, -0.70, 0.70, 6.12, 7.04, -0.56, 0.56)
    g.vsphere(P, (0.0, 7.36, -0.40), (0.72, 0.70, 0.78), n=4)
    g.b(TL, -0.74, 0.74, 7.00, 7.12, -0.64, 0.60)                                  # brow band
    for j, (x, y, z) in enumerate(((0.30, 7.72, 0.18), (-0.30, 7.66, 0.22), (0.0, 7.98, -0.10), (0.46, 7.40, 0.30), (-0.50, 7.36, 0.28))):
        g.b(G if (R.at(2) and j % 2 == 0) else PK, x - 0.07, x + 0.07, y - 0.07, y + 0.07, z - 0.02, z + 0.06, flat=True)
    # big eyes with horizontal slit pupils
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.10, sx * 0.58))
        g.b(D, x0 - 0.05, x1 + 0.05, 6.52, 7.00, 0.54, 0.60)
        g.b('Eyes', x0, x1, 6.56, 6.96, 0.56, 0.66)
        g.b(D, x0 + 0.06, x1 - 0.06, 6.73, 6.79, 0.66, 0.69, flat=True)
        g.st(TL, (sx * 0.08, 7.08, 0.62), (sx * 0.58, 6.96, 0.62), 0.10, 0.08)  # angry brow
    # tentacle beard
    for (x, ln) in ((-0.42, 0.9), (-0.14, 1.0), (0.14, 1.0), (0.42, 0.9)):
        tentacle(g, [(x, 6.30, 0.56), (x * 1.1, 6.00, 0.74), (x * 1.2, 5.86 + 0.1 * (1 - ln), 0.92), (x * 1.3, 6.02, 1.06)],
                 0.10, 0.05, suck=(0, 0, -1), every=2)
    g.neon(R.at(2), 'F', 0.56, -0.50, 0.50, 6.44, 6.48)
    g.vent('K', -0.56, -0.40, 0.40, 6.30, 6.90, 3, back=G)


def arms(p, g, R):
    def claw(g, R):
        g.b(D, 1.46, 2.70, 2.36, 2.72, -0.56, 0.56)
        for (x, z, dx, dz) in ((1.70, 0.28, -0.20, 0.30), (2.44, 0.28, 0.20, 0.30), (2.08, -0.32, 0.0, -0.32)):
            tentacle(g, [(x, 2.40, z), (x + dx * 0.5, 2.00, z + dz * 0.6), (x + dx, 1.84, z + dz), (x + dx * 0.6, 1.96, z + dz * 1.5)],
                     0.16, 0.07, suck=(-dx, 0, -dz) if (dx or dz) else (0, 0, 1))
    base.arms(g, R, shell=P, gaunt=TL, fist=claw)
    tentacle(g, [(2.80, 3.90, -0.40), (2.84, 3.60, 0.30), (2.20, 3.30, 0.70), (1.40, 3.06, 0.40)], 0.12, 0.10,
             suck=(1, 0, 0), glow=R.at(2))


def shoulders(p, g, R):
    base.shoulders(g, R, shell=P, layers=2)
    g.b(TL, 1.20, 2.86, 6.36, 6.44, -0.78, 0.78)
    for v in (5.80, 6.10):
        g.f(PK, 'F', 0.76, 1.40, 1.52, v, v + 0.12, 0, 0.04, flat=True)
    # two tentacles curling up and out of the pad
    tentacle(g, [(1.80, 6.74, -0.24), (2.00, 7.20, -0.30), (2.50, 7.50, -0.30), (2.92, 7.40, -0.20), (2.96, 7.12, -0.10)],
             0.18, 0.07, suck=(0, -1, 0), glow=R.at(2))
    tentacle(g, [(2.50, 6.70, 0.30), (2.92, 6.90, 0.40), (3.24, 6.70, 0.40), (3.24, 6.40, 0.30)],
             0.14, 0.06, suck=(0, -1, 0))


def reactor(p, g, R):
    base.reactor(g, R, shell=P)
    # ink tank window
    g.b(D, -0.50, 0.50, 3.90, 5.20, -1.48, -1.38)
    g.b(G, -0.40, 0.40, 4.00, 5.10, -1.50, -1.46)
    for y in (4.30, 4.62, 4.94):
        g.b(D, -0.44, 0.44, y, y + 0.05, -1.54, -1.48, flat=True)
    g.vsphere(TL, (0.0, 5.62, -1.18), (0.56, 0.30, 0.34), n=2)                      # mini mantle top
    # tentacles hanging below
    for (x, dx) in ((-0.56, -0.30), (0.0, 0.0), (0.56, 0.30)):
        tentacle(g, [(x, 3.66, -1.20), (x + dx * 0.4, 3.30, -1.40), (x + dx, 3.10, -1.60), (x + dx * 1.2, 3.26, -1.80)],
                 0.14, 0.06, suck=(0, 0, 1))


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    tentacle(g, [(1.10, 6.00, -1.60), (1.90, 6.90, z), (2.70, 7.50, z), (3.30, 7.46, z), (3.44, 7.10, z), (3.20, 6.94, z)],
             0.24, 0.07, suck=(0, -1, 0), glow=R.at(2))
    tentacle(g, [(1.14, 5.64, -1.62), (2.20, 5.80, z), (3.10, 5.50, z), (3.44, 5.06, z), (3.20, 4.86, z)],
             0.22, 0.07, suck=(0, -1, 0))
    tentacle(g, [(1.10, 5.30, -1.60), (1.70, 4.60, z), (2.40, 4.00, z), (2.92, 4.06, z), (2.94, 4.36, z)],
             0.20, 0.06, suck=(0, 1, 0), glow=R.at(2))


def core(p, g, R):
    import corebase
    def eye(g, R):
        g.vsphere(G, (0, 0, 0), 0.48, n=3)
        g.b(D, -0.36, 0.36, -0.06, 0.06, 0.40, 0.52, flat=True)                     # slit pupil
        g.b(D, -0.50, 0.50, 0.42, 0.50, -0.20, 0.44)                                # eyelid
    corebase.gyro(g, R, body=P, heart=eye)
    corebase.gyro_rings(g, R)
    # tentacles gripping the gate posts
    for sx in (-1, 1):
        tentacle(g, [(sx * 1.40, -1.10, 0.40), (sx * 1.56, -0.40, 0.46), (sx * 1.50, 0.40, 0.46), (sx * 1.20, 0.96, 0.50), (sx * 0.90, 0.80, 0.56)],
                 0.18, 0.08, suck=(-sx, 0, 0))
