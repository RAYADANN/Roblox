# FENNEC — Blackhat components (rank 14, tier 2), Kernel core (Crystal pedestal with a fennec-head heart)
# Read: desert fox — sand fur with cream bib/muzzle, GIANT pink-lined ears, black-tipped bushy tails (one on the
# back, two fanned kitsune tails as wings), fluffy paws with toe beans and claws, nomad scarf-wrapped shoulder pads.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone
from w3elib import cyl, ball, tuft

THEME = {
    'name': 'fennec', 'core': 'crystal',
    'colors': {'Body': (0.93, 0.70, 0.42), 'Body2': (1.00, 0.95, 0.84), 'Body3': (0.36, 0.22, 0.14),
               'Body4': (1.00, 0.64, 0.62), 'Dark': (0.11, 0.08, 0.07), 'Ring1': (0.93, 0.70, 0.42)},
}
SAND, CRM, BRN, PNK = 'Body', 'Body2', 'Body3', 'Body4'


def _ring(c, r, d, n=8):
    d = Vector(d).normalized(); up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    return [tuple(Vector(c) + (s1 * math.cos(a) + s2 * math.sin(a)) * r) for a in [math.pi / n + 2 * math.pi * k / n for k in range(n)]]


def bushy(g, pts, r0, rmax, tipk=BRN, kind=SAND, crm_side=None, tufts=True, n_tip=None):
    """smooth bushy tail: tube of hull segments along a polyline, swelling to rmax, dark tapered tip (last ~22%)"""
    P = [Vector(p) for p in pts]
    # resample
    segs = list(zip(P[:-1], P[1:])); tot = sum((b - a).length for a, b in segs)
    N = 8
    C = []
    for i in range(N + 1):
        dist = tot * i / N; acc = 0
        for a, b in segs:
            L = (b - a).length
            if acc + L >= dist - 1e-6:
                C.append(a.lerp(b, min(1.0, (dist - acc) / L))); break
            acc += L
    def rad(f):
        if f < 0.55: return r0 + (rmax - r0) * math.sin(f / 0.55 * math.pi / 2)
        return rmax * (1 - ((f - 0.55) / 0.45) ** 1.6) * 0.96 + 0.03
    for i in range(N):
        f0, f1 = i / N, (i + 1) / N
        d = C[i + 1] - C[i]
        k = tipk if f0 >= 0.74 else kind
        g.hull(k, _ring(C[i], rad(f0), d) + _ring(C[i + 1], rad(f1), d))
        if crm_side and 0.2 < f0 < 0.74:                                            # cream underside stripe
            g.hull(crm_side, [tuple(Vector(q) + Vector((0, -0.02, 0.0))) for q in
                              _ring(C[i] + Vector((0, 0, 0.12)), rad(f0) * 0.9, d)[3:6] + _ring(C[i + 1] + Vector((0, 0, 0.12)), rad(f1) * 0.9, d)[3:6]])
        if tufts and 0.15 < f0 < 0.74 and i % 2 == 0:                                # fur notches
            n_ = Vector((-d.y, d.x, 0)).normalized()
            for sgn in (1, -1):
                b0 = C[i] + n_ * sgn * rad(f0) * 0.80
                tuft(g, kind, tuple(b0), tuple(n_ * sgn * 0.6 + d.normalized()), rad(f0) * 0.9, rad(f0) * 0.9)


def paw(g, x, y, z, w, kind=CRM, claws=True):
    """front paw tip: 4 toe bumps with claws"""
    for i in range(4):
        tx = x - w * 0.75 + i * w * 0.5
        g.b(kind, tx - w * 0.22, tx + w * 0.22, y, y + 0.26, z, z + 0.24)
        if claws:
            g.spike(D, (tx, y + 0.06, z + 0.20), (tx, y - 0.02, z + 0.42), 0.12, 0.10, up=(1, 0, 0))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, SAND, LX, -0.06, 0.56, 1.10, 1.86, rz=0.58)
        g.b(CRM, LX - 0.40, LX + 0.40, 1.16, 1.80, 0.40, 0.60)                       # cream front fur
        for (y, dx) in ((1.80, -0.24), (1.80, 0.20), (1.60, 0.0)):
            tuft(g, CRM, (LX + dx, y, 0.56), (0, -1, 0.5), 0.30, 0.20)
        g.b(SAND, LX - 0.48, LX + 0.48, 1.20, 1.76, -0.84, -0.56)                    # back hock (digitigrade feel)
        g.neon(R.at(1), 'S', LX + 0.58, -0.20, 0.20, 1.44, 1.48, t=0.03)
        if R.at(2):
            g.b(A, LX - 0.60, LX + 0.60, 1.70, 1.80, -0.62, 0.64)                   # gold anklet band
            g.neon(True, 'F', 0.64, LX - 0.20, LX + 0.20, 1.72, 1.78, t=0.03)

    def foot(g, R):                                                                # fluffy fox paw
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.14, -0.90, 1.20)
        g.b(SAND, LX - 0.60, LX + 0.60, 0.14, 0.74, -0.80, 0.70)
        g.b(CRM, LX - 0.66, LX + 0.66, 0.14, 0.50, 0.40, 1.04)
        for i in range(4):                                                         # toes + claws
            tx = LX - 0.48 + i * 0.32
            g.b(CRM, tx - 0.14, tx + 0.14, 0.14, 0.48, 1.04, 1.22)
            g.b(PNK, tx - 0.09, tx + 0.09, 0.14, 0.22, 1.10, 1.24)
            g.spike(D, (tx, 0.30, 1.18), (tx, 0.16, 1.44), 0.12, 0.10, up=(1, 0, 0))
        tuft(g, CRM, (LX + 0.60, 0.60, 0.0), (1, 0.6, -0.4), 0.32, 0.22)
        tuft(g, CRM, (LX - 0.60, 0.60, 0.0), (-1, 0.6, -0.4), 0.32, 0.22)

    def thigh(g, R):
        g.b(CRM, LX - 0.40, LX + 0.40, 2.20, 2.70, 0.52, 0.62)
        tuft(g, SAND, (LX + 0.58, 2.30, -0.20), (1, -0.4, -0.6), 0.36, 0.24)

    def knee(g, R):
        g.b(SAND, LX - 0.40, LX + 0.40, 1.80, 2.22, 0.46, 0.70)
        g.b(A if R.at(2) else BRN, LX - 0.22, LX + 0.22, 1.90, 2.12, 0.70, 0.78)
    leg(g, R, thigh=SAND, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SAND, chest=CRM, belly=CRM)
    # fluffy cream bib below the collar (zig-zag fringe)
    g.b(CRM, -0.62, 0.62, 5.30, 5.76, 0.70, 0.80)
    for (x, y0) in ((-0.44, 5.06), (0.0, 4.96), (0.44, 5.06)):
        g.b(CRM, x - 0.24, x + 0.24, y0, 5.32, 0.72, 0.82)
    for sx in (-1, 1):                                                             # side fur tufts
        tuft(g, SAND, (sx * 1.46, 5.40, 0.0), (sx, -0.4, -0.3), 0.40, 0.26)
        tuft(g, SAND, (sx * 1.46, 4.90, -0.2), (sx, -0.5, -0.3), 0.34, 0.22)
    # nomad sash across the chest
    g.st(BRN, (-1.30, 5.60, 0.86), (1.30, 4.00, 0.70), 0.26, 0.08)
    g.b(A, 0.86, 1.10, 4.24, 4.48, 0.78, 0.88)
    if R.at(2):
        g.f(G, 'F', 0.88, 0.94, 1.02, 4.32, 4.40, 0, 0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(SAND, -0.68, 0.68, 6.14, 7.06, -0.62, 0.50)
    g.b(SAND, -0.56, 0.56, 7.06, 7.24, -0.52, 0.40)
    g.b(CRM, -0.60, 0.60, 6.08, 6.44, -0.20, 0.54)                                 # cream cheeks / jaw
    for sx in (-1, 1):                                                             # cheek fluff
        tuft(g, CRM, (sx * 0.62, 6.30, 0.20), (sx, -0.3, 0.1), 0.34, 0.26)
    # muzzle + nose
    g.taper(CRM, (0.0, 6.36, 0.46), (0.0, 6.30, 1.08), 0.62, 0.42, 0.28, 0.22, up=(0, 1, 0))
    g.b(D, -0.10, 0.10, 6.36, 6.50, 1.00, 1.12)
    g.b(D, -0.12, 0.12, 6.20, 6.24, 0.80, 0.92)
    # eyes (almond, slanted) with dark eye-liner
    for sx in (-1, 1):
        g.ob(D, (sx * 0.34, 6.72, 0.52), (0.22, 0.12, 0.04), rot=(0, 0, sx * 0.22))
        g.ob('Eyes', (sx * 0.34, 6.72, 0.56), (0.15, 0.08, 0.03), rot=(0, 0, sx * 0.22))
    g.b(BRN, -0.06, 0.06, 6.80, 7.10, 0.50, 0.54)                                  # forehead stripe
    # GIANT ears
    for sx in (-1, 1):
        b0 = Vector((sx * 0.40, 6.92, -0.10)); tip = Vector((sx * 1.18, 8.16, -0.20))
        poly = [(sx * 0.02, 7.00), (sx * 0.86, 6.80), (sx * 1.36, 8.16), (sx * 1.18, 8.18)]
        g.hull(SAND, [(u, v, z) for (u, v) in poly for z in (-0.26, -0.06)])
        poly2 = [(sx * 0.18, 7.04), (sx * 0.76, 6.92), (sx * 1.20, 7.94)]
        g.hull(PNK, [(u, v, z) for (u, v) in poly2 for z in (-0.06, -0.02)])
        g.hull(BRN, [(sx * 1.06, 7.80, z) for z in (-0.28, -0.04)] + [(sx * 1.28, 7.76, z) for z in (-0.28, -0.04)]
               + [(sx * 1.36, 8.16, z) for z in (-0.28, -0.04)] + [(sx * 1.18, 8.18, z) for z in (-0.28, -0.04)])
        for (u, v) in ((0.40, 7.10), (0.52, 7.30)):                                # inner ear fluff
            tuft(g, CRM, (sx * u, v, -0.02), (sx * 0.3, 1, 0.2), 0.30, 0.16)
        if R.at(2):                                                                # gold ear cuffs
            g.ob(A, (sx * 0.72, 7.14, -0.16), (0.10, 0.10, 0.14))
            g.ob(A, (sx * 0.86, 7.40, -0.16), (0.09, 0.09, 0.13))
    g.vent('K', -0.62, -0.36, 0.36, 6.40, 6.90, 3, back=G if R.at(1) else D)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, SAND, 2.09, 0.0, 0.64, 2.84, 3.96, rz=0.62)
        g.b(CRM, 1.62, 2.56, 2.96, 3.84, 0.56, 0.66)
        for (y, z) in ((3.80, -0.50), (3.50, -0.56), (3.20, -0.50)):               # elbow fur ruff
            tuft(g, SAND, (2.70, y, z), (0.6, -0.3, -1), 0.36, 0.22)
        if R.at(2):
            g.b(A, 1.40, 2.78, 3.20, 3.34, -0.66, 0.66)                            # gold bracer
            g.neon(True, 'S', 2.78, -0.30, 0.30, 3.24, 3.30, t=0.03)
        g.neon(R.at(1), 'F', 0.66, 1.80, 2.40, 3.60, 3.63, t=0.03)

    def upper(g, R):
        tuft(g, CRM, (2.36, 4.70, 0.20), (1, -0.6, 0.2), 0.30, 0.20)

    def fist(g, R):
        g.b(SAND, 1.42, 2.74, 2.30, 2.72, -0.60, 0.60)
        g.b(CRM, 1.42, 2.74, 1.90, 2.34, -0.56, 0.40)
        paw(g, 2.08, 1.90, 0.40, 0.30)
        g.b(PNK, 1.80, 2.36, 1.92, 2.20, 0.40, 0.44)
        g.b(CRM, 1.30, 1.44, 2.02, 2.50, -0.02, 0.46)
    arm(g, R, upper=SAND, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SAND, layers=2, skip=('crest', 'front'))
    # nomad scarf wrapped over the pad
    for (y, dz) in ((6.04, 0.0), (6.30, 0.04)):
        g.b(BRN, 1.18, 2.88, y, y + 0.18, -0.80 - dz, 0.80 + dz)
    g.st(BRN, (2.70, 6.10, 0.80), (2.86, 5.30, 1.00), 0.22, 0.08, up=(0, 0, 1))      # loose scarf end
    g.b(A, 2.76, 2.96, 5.24, 5.36, 0.92, 1.08)
    # fur ridge on top
    ball(g, CRM, (2.02, 6.92, -0.02), (0.74, 0.26, 0.56))                         # fluffy fur cushion
    for (x, z) in ((1.58, 0.36), (2.46, -0.40), (2.50, 0.30)):
        ball(g, SAND, (x, 6.90, z), (0.22, 0.14, 0.20))
    if R.at(2):                                                                    # sun amulet
        g.f(A, 'F', 0.80, 1.80, 2.32, 5.92, 6.40, 0, 0.08)
        g.f(G, 'F', 0.88, 1.98, 2.14, 6.08, 6.24, 0, 0.03)
        for k in range(8):
            a = k * math.pi / 4
            g.ob(A, (2.06 + 0.34 * math.cos(a), 6.16 + 0.34 * math.sin(a), 0.86), (0.05, 0.05, 0.04), rot=(0, 0, a))


def reactor(p, g, R):
    base.reactor(g, R, shell=SAND, y=(3.70, 5.20), w=0.80)
    g.b(BRN, -0.84, 0.84, 4.30, 4.50, -1.46, -0.96)                                  # bedroll strap
    cyl(g, BRN, (0.0, 4.10, -1.62), 0.26, 1.50, axis='x', n=8)                         # rolled bedroll
    cyl(g, CRM, (0.0, 4.10, -1.62), 0.28, 0.20, axis='x', n=8)
    # big bushy tail curling up the back, black tip
    bushy(g, [(0.0, 3.70, -1.50), (0.30, 4.60, -1.70), (0.20, 5.70, -1.72), (-0.20, 6.60, -1.50)], 0.22, 0.52,
          crm_side=None)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(SAND, 0.88, 1.30, 5.30, 6.10, -1.80, -1.50)
    # two fanned kitsune tails
    bushy(g, [(1.10, 5.90, -1.70), (1.90, 6.60, -1.70), (2.70, 7.20, -1.70), (3.20, 7.56, -1.70)], 0.20, 0.46)
    bushy(g, [(1.10, 5.40, -1.70), (2.00, 5.10, -1.72), (2.90, 5.30, -1.72), (3.34, 5.90, -1.70)], 0.18, 0.40)
    if R.at(2):
        g.b(A, 1.02, 1.36, 5.60, 5.74, -1.90, -1.44)
        g.neon(True, 'K', -1.90, 1.08, 1.30, 5.64, 5.70, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.b(SAND, -0.34, 0.34, -0.64, -0.06, -0.30, 0.26)
        g.b(CRM, -0.30, 0.30, -0.64, -0.36, 0.10, 0.34)
        g.taper(CRM, (0, -0.48, 0.26), (0, -0.52, 0.56), 0.36, 0.24, 0.16, 0.12, up=(0, 1, 0))
        g.b(D, -0.05, 0.05, -0.48, -0.40, 0.52, 0.58)
        for sx in (-1, 1):
            g.b('Glow', sx * 0.10, sx * 0.26, -0.30, -0.22, 0.26, 0.30)
            g.hull(SAND, [(sx * 0.06, -0.08, 0.0), (sx * 0.30, -0.08, 0.0), (sx * 0.52, 0.66, -0.05),
                          (sx * 0.06, -0.08, -0.12), (sx * 0.30, -0.08, -0.12)])
            g.hull(PNK, [(sx * 0.12, -0.04, 0.02), (sx * 0.27, -0.04, 0.02), (sx * 0.46, 0.50, 0.0),
                         (sx * 0.12, -0.04, 0.05), (sx * 0.27, -0.04, 0.05)])
    corebase.crystal(g, R, body=SAND, heart=heart)
    corebase.reactor_ring(g, R, R0=1.10)
