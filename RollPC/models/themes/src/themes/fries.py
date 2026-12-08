# FRIES — Segfault components (rank 19, tier 3), Segfault core (Power cell with a fries-carton heart)
# Read: french fries — red cartons with golden fries bursting out, ketchup dip cups, hash-brown boots, a fryer basket
# backpack, and two huge fans of fries as wings (tier 3 silhouette). Ketchup drips + salt grains at the top tier.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone
from w3elib import cyl, ball

THEME = {
    'name': 'fries', 'core': 'cell',
    'colors': {'Body': (0.88, 0.12, 0.12), 'Body2': (1.00, 0.80, 0.26), 'Body3': (0.98, 0.96, 0.90),
               'Body4': (0.66, 0.04, 0.03), 'Dark': (0.10, 0.07, 0.07), 'Ring1': (1.00, 0.80, 0.26)},
}
RED, FRY, PAP, KET = 'Body', 'Body2', 'Body3', 'Body4'


def fry(g, a, b, s=0.15, kind=FRY, tip=True):
    """one french fry: square prism a->b (slightly irregular), darker crispy tip optional"""
    d = Vector(b) - Vector(a)
    up = (0, 0, 1) if abs(d.normalized().z) < 0.8 else (0, 1, 0)
    g.taper(kind, a, b, s, s, s * 0.92, s * 0.92, up=up)


def bundle(g, base_c, spread, n, L0, L1, s=0.15, lean=(0.0, 0.0), seed=0, ymax=None):
    """bunch of fries standing out of a carton opening centred at base_c, footprint spread=(sx, sz)"""
    x, y, z = base_c
    for i in range(n):
        u = ((i * 0.618 + seed * 0.37) % 1.0) * 2 - 1
        v = ((i * 0.381 + seed * 0.23) % 1.0) * 2 - 1
        L = L0 + (L1 - L0) * (((i * 7 + seed * 3) % 5) / 4)
        a = (x + u * spread[0], y - 0.2, z + v * spread[1])
        bx_ = a[0] + u * 0.25 * L + lean[0] * L; bz = a[2] + v * 0.15 * L + lean[1] * L
        by = y + L
        if ymax: by = min(by, ymax)
        fry(g, a, (bx_, by, bz), s)


def carton(g, x0, x1, y0, y1, z0, z1, flare=0.12, kind=RED, dip=0.18):
    """fries carton: box flaring upward, front lip dipped in the middle, white inner liner"""
    pts = []
    for (y, f) in ((y0, 0.0), (y1, flare)):
        for xx in (x0 - f, x1 + f):
            for zz in (z0 - f, z1 + f):
                pts.append((xx, y, zz))
    g.hull(kind, pts)
    g.b(PAP, x0 - flare + 0.06, x1 + flare - 0.06, y1 - 0.06, y1 + 0.02, z0 - flare + 0.06, z1 + flare - 0.06)
    g.b(PAP, (x0 + x1) / 2 - (x1 - x0) * 0.22, (x0 + x1) / 2 + (x1 - x0) * 0.22, y1 - dip, y1 + 0.01, z1 + flare - 0.02, z1 + flare + 0.02, flat=True)


def ketchup_drip(g, x, ytop, z, L, w=0.09, face_z=True):
    g.b(KET, x - w, x + w, ytop - L, ytop, z, z + 0.07)
    g.b(KET, x - w * 1.35, x + w * 1.35, ytop - L - 0.09, ytop - L + 0.06, z, z + 0.10)


def salt(g, pts):
    for (x, y, z) in pts:
        g.b(PAP, x - 0.035, x + 0.035, y - 0.035, y + 0.035, z, z + 0.04, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        carton(g, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.52, 0.52, flare=0.08, dip=0.16)
        bundle(g, (LX, 1.90, 0.0), (0.36, 0.30), 6, 0.20, 0.36, s=0.14, seed=1)
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 1.30, 1.34, t=0.03)
        g.f(PAP, 'F', 0.60, LX - 0.44, LX + 0.44, 1.14, 1.24, 0, 0.03)
        if R.at(3):
            ketchup_drip(g, LX + 0.30, 1.86, 0.62, 0.32)

    def foot(g, R):                                                                # hash-brown boot
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.14, -0.94, 1.20)
        g.hull(FRY, [(LX + u * 0.66, y, w) for (u, w) in ((-1, -0.84), (1, -0.84), (-1, 0.80), (1, 0.80),
                                                             (-0.7, 1.24), (0.7, 1.24)) for y in (0.14, 0.70)])
        for (dx, dz) in ((-0.36, 0.20), (0.10, 0.60), (0.40, -0.30), (-0.20, -0.50), (0.30, 0.95)):   # crispy bits
            g.b(D, LX + dx - 0.05, LX + dx + 0.05, 0.70, 0.74, dz - 0.05, dz + 0.05, flat=True)
        for i in range(4):
            g.b(D, LX - 0.50 + i * 0.30, LX - 0.40 + i * 0.30, 0.24, 0.62, 1.22, 1.26, flat=True)

    def thigh(g, R):
        for x in (LX - 0.30, LX, LX + 0.30):
            g.b(PAP, x - 0.06, x + 0.06, 2.20, 2.74, 0.60, 0.64, flat=True)

    def knee(g, R):
        g.b(FRY, LX - 0.40, LX + 0.40, 1.80, 2.20, 0.46, 0.70)
        for x in (LX - 0.26, LX, LX + 0.26):
            g.b(FRY, x - 0.07, x + 0.07, 1.74, 2.30, 0.70, 0.80)
    leg(g, R, thigh=RED, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=PAP)
    for y in (3.44, 3.76):
        g.b(RED, -0.84, 0.84, y, y + 0.08, -0.57, 0.59)
    # carton front panel: white zig-zag liner band + fries bursting from the collar behind the head
    g.b(PAP, -1.20, 1.20, 5.62, 5.76, -0.90, 0.72)
    for i in range(8):
        x = -1.05 + i * 0.30
        g.hull(PAP, [(x, 5.62, 0.72), (x + 0.30, 5.62, 0.72), (x + 0.15, 5.48, 0.72), (x, 5.62, 0.76), (x + 0.30, 5.62, 0.76), (x + 0.15, 5.48, 0.76)])
    bundle(g, (0.0, 5.90, -0.64), (1.00, 0.16), 9, 0.50, 0.90, s=0.15, lean=(0, -0.20), seed=2)
    if R.at(3):
        for x in (-1.0, 0.94):
            ketchup_drip(g, x, 5.62, 0.84, 0.36)
        salt(g, [(-0.30, 4.60, 0.70), (0.40, 4.20, 0.70), (-0.50, 4.00, 0.70)])


def head(p, g, R):
    base.neck(g, R)
    carton(g, -0.60, 0.60, 6.12, 7.24, -0.52, 0.40, flare=0.16, dip=0.24)
    # face on the carton
    for sx in (-1, 1):
        g.b(PAP, sx * 0.12, sx * 0.48, 6.62, 6.98, 0.48, 0.52)
        g.b('Eyes', sx * 0.20, sx * 0.40, 6.68, 6.92, 0.52, 0.56)
        g.b(D, sx * 0.26, sx * 0.34, 6.74, 6.86, 0.56, 0.58)
    g.b(D, -0.24, 0.24, 6.30, 6.38, 0.46, 0.52)
    g.b(D, -0.32, -0.24, 6.38, 6.46, 0.46, 0.52); g.b(D, 0.24, 0.32, 6.38, 6.46, 0.46, 0.52)
    g.b(KET, -0.10, 0.10, 6.22, 6.32, 0.46, 0.50)
    # hair of fries
    bundle(g, (0.0, 7.28, -0.06), (0.62, 0.34), 13, 0.46, 0.84, s=0.17, seed=3, ymax=8.18)
    if R.at(3):
        salt(g, [(-0.40, 7.60, 0.20), (0.30, 7.80, 0.10), (0.06, 7.50, 0.28)])
        ketchup_drip(g, 0.38, 7.24, 0.56, 0.30)


def arms(p, g, R):
    def fore(g, R):
        carton(g, 1.52, 2.66, 2.84, 3.90, -0.56, 0.56, flare=0.06, dip=0.10)
        g.f(PAP, 'S', 2.72, -0.40, 0.40, 3.00, 3.10, 0, 0.03)
        # fries jutting backward past the elbow like blades
        for (dx, dy, L) in ((-0.30, 0.0, 1.10), (0.0, 0.14, 1.36), (0.30, 0.02, 1.00), (0.14, -0.20, 0.80)):
            fry(g, (2.09 + dx, 3.60 + dy, -0.30), (2.09 + dx * 1.4, 3.70 + dy + 0.3, -0.30 - L), 0.15)
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 3.20, 3.24, t=0.03)
        if R.at(3):
            ketchup_drip(g, 1.80, 3.90, 0.62, 0.34)

    def fist(g, R):
        block_fist(g, R, shell=FRY, knuckle=RED, palm=D)
    arm(g, R, upper=RED, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=2, skip=('crest',))
    # ketchup dip cup with dipped fries
    cx, cz = 2.06, 0.0
    octcone(g, PAP, cx, cz, 0.46, 0.58, 6.82, 7.12)
    octcol(g, KET, cx, cz, 0.52, 7.08, 7.14)
    octcol(g, RED, cx, cz, 0.60, 6.86, 6.92)
    for (dx, dz, tx, tz, L) in ((-0.18, 0.10, -0.30, 0.16, 0.46), (0.12, -0.12, 0.40, -0.20, 0.40), (0.20, 0.20, 0.30, 0.40, 0.34)):
        a = (cx + dx, 7.00, cz + dz)
        fry(g, a, (a[0] + tx, min(7.58, 7.00 + L), a[2] + tz), 0.15)
        g.b(KET, a[0] - 0.09, a[0] + 0.09, 7.04, 7.20, a[2] - 0.09, a[2] + 0.09)
    if R.at(3):
        ketchup_drip(g, 1.62, 6.82, 0.62, 0.34); ketchup_drip(g, 2.40, 6.82, 0.62, 0.22)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # fryer basket full of fries + long handle
    zc = -1.56
    for y in (3.80, 4.40, 5.00):                                                   # wire hoops
        g.b(D, -0.78, 0.78, y, y + 0.06, zc - 0.42, zc + 0.42)
    for x in (-0.76, -0.38, 0.0, 0.38, 0.76):
        g.b(D, x - 0.03, x + 0.03, 3.74, 5.06, zc - 0.44, zc - 0.38)
    g.b(D, -0.72, 0.72, 3.70, 3.76, zc - 0.40, zc + 0.40)
    bundle(g, (0.0, 4.10, zc), (0.62, 0.30), 12, 1.00, 1.70, s=0.16, seed=4, ymax=6.70)
    g.st(D, (0.80, 5.00, zc), (0.92, 6.40, zc - 0.20), 0.10, 0.10, up=(0, 0, 1))
    g.b(RED, 0.82, 1.02, 6.20, 6.70, zc - 0.32, zc - 0.10)
    if R.at(3):
        salt(g, [(-0.30, 5.60, zc - 0.50), (0.20, 5.90, zc - 0.50)])


def wings(p, g, R):
    base.wing_root(g, R)
    carton(g, 0.86, 1.40, 5.10, 6.00, -1.90, -1.46, flare=0.16, dip=0.10)
    # huge fan of fries
    n = 9 if R.at(3) else 6
    for i in range(n):
        ang = -0.55 + 1.65 * i / (n - 1)
        L = 2.0 + 0.55 * math.sin(math.pi * i / (n - 1))
        a = (1.12, 5.70, -1.68 - 0.06 * (i % 2))
        b = (min(3.55, 1.12 + L * math.cos(ang)), min(7.85, 5.70 + L * math.sin(ang)), a[2] - 0.04)
        fry(g, a, b, 0.24 if i % 2 else 0.21)
    if R.at(3):
        for (x, y) in ((3.00, 6.90), (3.30, 5.60)):
            g.b(KET, x - 0.11, x + 0.11, y - 0.11, y + 0.11, -1.86, -1.60)


def core(p, g, R):
    import corebase
    def heart(g, R):
        carton(g, -0.30, 0.30, -0.70, 0.02, 0.40, 0.56, flare=0.08, dip=0.10)
        for i, x in enumerate((-0.28, -0.14, 0.0, 0.14, 0.28)):
            g.b(FRY, x - 0.06, x + 0.06, -0.10, 0.36 + 0.10 * (i % 2), 0.44, 0.56)
        g.b('Glow', -0.12, 0.12, -0.46, -0.30, 0.64, 0.68)
    corebase.cell(g, R, body=RED, heart=heart)
    corebase.reactor_ring(g, R, R0=1.10)
