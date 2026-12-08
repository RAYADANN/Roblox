# BURGER — Segfault components (rank 19, tier 3), Segfault core (Cube Vault = burger box with a burger heart)
# Read: toasted sesame buns, brown patties with grill marks, melting cheese with drips, wavy lettuce frills.
# Head = whole burger with a face on the patty + toothpick flag; shoulders = big burgers; shins/forearms = stacked
# burger layers; bun shoes; spatula blade; backpack grill with flames; melted-cheese wings.
# Tier 3: biggest silhouette (burger pads, toothpick crest, cheese wings), layered, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol

THEME = {
    'name': 'burger', 'core': 'cube',
    'colors': {'Body': (0.93, 0.60, 0.26), 'Body2': (0.45, 0.24, 0.13), 'Body3': (0.44, 0.82, 0.22),
               'Body4': (1.00, 0.80, 0.16), 'Dark': (0.16, 0.09, 0.06), 'Ring1': (1.00, 0.80, 0.16)},
}
BUN, PAT, LET, CH = 'Body', 'Body2', 'Body3', 'Body4'


def seeds(g, pts, y, s=0.05):
    """sesame seeds lying on a top surface at height y"""
    for (x, z) in pts:
        g.b(CH, x - s, x + s * 0.6, y, y + 0.03, z - s * 1.4, z + s * 1.4, flat=True)


def lettuce(g, x0, x1, y, z0, z1, t=0.10, out=0.10, n=None):
    """wavy lettuce frill sticking out of a layer"""
    g.b(LET, x0, x1, y, y + t, z0, z1)
    n = n or max(3, int((x1 - x0) / 0.26))
    for i in range(n):
        a = x0 + (x1 - x0) * i / n; b = a + (x1 - x0) / n * 0.6
        dy = -0.06 if i % 2 else 0.0
        g.b(LET, a, b, y + dy, y + t + dy * 0.5, z1, z1 + out)
        g.b(LET, a, b, y + dy, y + t + dy * 0.5, z0 - out, z0)
    m = max(2, int((z1 - z0) / 0.26))
    for i in range(m):
        a = z0 + (z1 - z0) * i / m; b = a + (z1 - z0) / m * 0.6
        dy = -0.06 if i % 2 else 0.0
        g.b(LET, x1, x1 + out, y + dy, y + t + dy * 0.5, a, b)
        g.b(LET, x0 - out, x0, y + dy, y + t + dy * 0.5, a, b)


def cheese(g, x0, x1, y, z0, z1, t=0.08, drips=((0.25, 0.22), (0.70, 0.34))):
    """cheese slice slightly overhanging, drips on the front face (u = fraction across x, length)"""
    g.b(CH, x0 - 0.06, x1 + 0.06, y, y + t, z0 - 0.06, z1 + 0.06)
    for (u, L) in drips:
        x = x0 + (x1 - x0) * u
        g.b(CH, x - 0.08, x + 0.08, y - L, y, z1 + 0.02, z1 + 0.08)
        g.b(CH, x - 0.11, x + 0.11, y - L - 0.06, y - L + 0.08, z1 + 0.02, z1 + 0.10)
    g.b(CH, x1 + 0.02, x1 + 0.08, y - 0.20, y, (z0 + z1) / 2 - 0.08, (z0 + z1) / 2 + 0.08)


def patty(g, x0, x1, y0, y1, z0, z1, marks=True):
    g.b(PAT, x0, x1, y0, y1, z0, z1)
    g.b(D, x0 + 0.03, x1 - 0.03, y0 - 0.02, y0 + 0.04, z0 + 0.03, z1 - 0.03)
    if marks:
        n = max(2, int((x1 - x0) / 0.36))
        for i in range(n):
            x = x0 + (x1 - x0) * (i + 0.5) / n
            g.f(D, 'F', z1, x - 0.035, x + 0.035, y0 + (y1 - y0) * 0.25, y1 - (y1 - y0) * 0.25, 0, 0.02, flat=True)


def bun_top(g, x0, x1, y0, h, z0, z1, nseeds=True):
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2; rx, rz = (x1 - x0) / 2, (z1 - z0) / 2
    g.b(BUN, x0, x1, y0, y0 + h * 0.40, z0, z1)
    g.b(BUN, cx - rx * 0.86, cx + rx * 0.86, y0 + h * 0.40, y0 + h * 0.75, cz - rz * 0.86, cz + rz * 0.86)
    g.b(BUN, cx - rx * 0.56, cx + rx * 0.56, y0 + h * 0.75, y0 + h, cz - rz * 0.56, cz + rz * 0.56)
    if nseeds:
        seeds(g, [(cx - rx * 0.30, cz + rz * 0.20), (cx + rx * 0.22, cz - rz * 0.25), (cx + rx * 0.05, cz + rz * 0.35)], y0 + h)
        seeds(g, [(cx - rx * 0.62, cz - rz * 0.40), (cx + rx * 0.66, cz + rz * 0.30), (cx + rx * 0.62, cz - rz * 0.60),
                  (cx - rx * 0.70, cz + rz * 0.62)], y0 + h * 0.75)
        for (u, v) in ((-0.5, 0.20), (0.3, 0.30), (0.0, 0.62)):                   # seeds on the front of the dome
            g.b(CH, cx + rx * u - 0.05, cx + rx * u + 0.05, y0 + h * v, y0 + h * v + 0.08, z1, z1 + 0.03, flat=True)


def burger(g, x0, x1, y0, z0, z1, scale=1.0, glow=False, R=None):
    """complete burger from y0: bun, lettuce, patty, cheese, domed bun. returns top y"""
    s = scale
    g.b(BUN, x0, x1, y0, y0 + 0.20 * s, z0, z1)
    g.b(D, x0 + 0.02, x1 - 0.02, y0 + 0.20 * s, y0 + 0.22 * s, z0 + 0.02, z1 - 0.02, flat=True)
    lettuce(g, x0 + 0.04, x1 - 0.04, y0 + 0.22 * s, z0 + 0.04, z1 - 0.04, t=0.08 * s)
    patty(g, x0 - 0.02, x1 + 0.02, y0 + 0.30 * s, y0 + 0.58 * s, z0 - 0.02, z1 + 0.02)
    if glow:
        g.f(G, 'F', z1 + 0.02, x0 + 0.10, x1 - 0.10, y0 + 0.42 * s, y0 + 0.46 * s, 0, 0.02)
    cheese(g, x0, x1, y0 + 0.58 * s, z0, z1, t=0.07 * s)
    bun_top(g, x0, x1, y0 + 0.65 * s, 0.52 * s, z0, z1)
    return y0 + 1.17 * s


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # stacked burger shin
        g.b(BUN, LX - 0.62, LX + 0.62, 1.10, 1.30, -0.58, 0.58)
        lettuce(g, LX - 0.58, LX + 0.58, 1.30, -0.54, 0.54, t=0.08, out=0.10)
        patty(g, LX - 0.64, LX + 0.64, 1.38, 1.64, -0.60, 0.60)
        g.neon(R.at(1), 'F', 0.60, LX - 0.50, LX + 0.50, 1.49, 1.53, t=0.03)
        cheese(g, LX - 0.60, LX + 0.60, 1.64, -0.56, 0.56, t=0.06, drips=((0.2, 0.18), (0.78, 0.26)))
        g.b(BUN, LX - 0.60, LX + 0.60, 1.70, 1.86, -0.56, 0.56)
        seeds(g, [(LX - 0.30, 0.30), (LX + 0.24, -0.20)], 1.86)
        g.neon(R.at(2), 'S', LX + 0.64, -0.40, 0.40, 1.49, 1.53, t=0.03)

    def foot(g, R):                                                                # bun shoe
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.16, -0.96, 1.30)
        g.b(BUN, LX - 0.66, LX + 0.66, 0.16, 0.46, -0.90, 1.26)
        g.b(BUN, LX - 0.56, LX + 0.56, 0.46, 0.66, -0.80, 1.12)
        g.b(BUN, LX - 0.40, LX + 0.40, 0.66, 0.78, -0.60, 0.90)
        g.b(D, LX - 0.68, LX + 0.68, 0.30, 0.34, -0.92, 1.28, flat=True)          # toasted seam
        seeds(g, [(LX - 0.30, 0.90), (LX + 0.24, 0.70), (LX - 0.10, 0.40), (LX + 0.30, 1.04)], 0.66)
        g.neon(R.at(1), 'F', 1.26, LX - 0.40, LX + 0.40, 0.22, 0.26, t=0.03)
        g.b(A, LX - 0.30, LX + 0.30, 0.18, 0.56, -0.96, -0.90)

    def thigh(g, R):
        patty(g, LX - 0.62, LX + 0.62, 2.18, 2.56, -0.56, 0.62)
        cheese(g, LX - 0.56, LX + 0.56, 2.56, -0.52, 0.56, t=0.06, drips=((0.3, 0.20), (0.75, 0.14)))

    def knee(g, R):                                                                # cheese slice diamond
        g.ob(CH, (LX, 2.00, 0.58), (0.26, 0.26, 0.06), rot=(0, 0, math.pi / 4))
        g.b(CH, LX - 0.05, LX + 0.05, 1.58, 1.80, 0.60, 0.66)
        g.ob(G if R.at(2) else A, (LX, 2.00, 0.64), (0.10, 0.10, 0.03), rot=(0, 0, math.pi / 4))
    leg(g, R, thigh=BUN, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=BUN, chest=PAT, belly=BUN, skip=('abs',))
    lettuce(g, -0.98, 0.98, 3.30, -0.62, 0.48, t=0.12, out=0.14)                   # lettuce skirt at the waist
    patty(g, -0.80, 0.80, 3.42, 3.94, -0.56, 0.50)
    g.neon(R.at(1), 'F', 0.50, -0.70, 0.70, 3.66, 3.70, t=0.03)
    cheese(g, -1.30, 1.30, 5.66, -0.86, 0.70, t=0.10, drips=((0.10, 0.36), (0.30, 0.20), (0.70, 0.24), (0.90, 0.40)))
    seeds(g, [(0.90, -0.20), (-1.00, 0.10), (1.20, 0.30), (-0.70, -0.50)], 5.76)
    for sx in (-1, 1):                                                             # grill marks on the patty pecs
        for k in range(3):
            x = sx * (0.86 + k * 0.18)
            g.b(D, x - 0.03, x + 0.03, 4.96, 5.40, 0.98, 1.00, flat=True)
    g.neon(R.at(3), 'F', 1.00, -0.04, 0.04, 3.40, 3.94, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(BUN, -0.78, 0.78, 6.10, 6.34, -0.70, 0.66)                                # bottom bun
    lettuce(g, -0.74, 0.74, 6.34, -0.66, 0.62, t=0.10, out=0.12)
    g.b(PAT, -0.84, 0.84, 6.44, 7.00, -0.74, 0.70)                                # patty face
    g.b(D, -0.82, 0.82, 6.42, 6.46, -0.72, 0.68)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.16, sx * 0.56))
        g.b(D, x0 - 0.04, x1 + 0.04, 6.62, 6.92, 0.70, 0.74)
        g.b('Eyes', x0 + 0.02, x1 - 0.02, 6.66, 6.88, 0.72, 0.78)
        g.b(D, sx * 0.40 - 0.05, sx * 0.40 + 0.05, 6.70, 6.84, 0.76, 0.80, flat=True)
    g.b(D, -0.22, 0.22, 6.50, 6.56, 0.70, 0.74)                                   # smile
    g.b(D, -0.30, -0.22, 6.56, 6.62, 0.70, 0.74); g.b(D, 0.22, 0.30, 6.56, 6.62, 0.70, 0.74)
    for x in (-0.66, 0.66):                                                        # grill marks on the cheeks
        g.b(D, x - 0.03, x + 0.03, 6.50, 6.96, 0.70, 0.72, flat=True)
    cheese(g, -0.84, 0.84, 7.00, -0.74, 0.70, t=0.08, drips=((0.06, 0.30), (0.50, 0.10), (0.94, 0.24)))
    bun_top(g, -0.86, 0.86, 7.08, 0.70, -0.78, 0.74)
    # toothpick with olive + flag
    g.b(D, -0.03, 0.03, 7.60, 8.18, -0.20, -0.14)
    g.vsphere(LET, (0.0, 7.88, -0.17), (0.12, 0.10, 0.12), n=2)
    if R.at(3):
        g.b(A, 0.03, 0.62, 7.84, 8.16, -0.19, -0.15)
        g.b(G, 0.10, 0.54, 7.98, 8.02, -0.20, -0.14)
    g.vent('K', -0.74, -0.40, 0.40, 6.50, 6.90, 3, back=G)


def arms(p, g, R):
    def fore(g, R):                                                                # stacked burger forearm
        g.b(BUN, 1.46, 2.72, 2.86, 3.06, -0.60, 0.60)
        lettuce(g, 1.50, 2.68, 3.06, -0.56, 0.56, t=0.08, out=0.10)
        patty(g, 1.42, 2.76, 3.14, 3.50, -0.64, 0.64)
        cheese(g, 1.46, 2.72, 3.50, -0.60, 0.60, t=0.07, drips=((0.2, 0.22), (0.8, 0.30)))
        bun_top(g, 1.46, 2.72, 3.57, 0.39, -0.60, 0.60)
        g.neon(R.at(1), 'F', 0.64, 1.56, 2.62, 3.30, 3.34, t=0.03)
        # spatula blade along the outer side
        g.b(D, 2.80, 2.88, 3.00, 4.30, -0.06, 0.06)
        g.b(A, 2.78, 2.90, 4.30, 4.70, -0.08, 0.08)
        g.b(D, 2.82, 2.92, 2.10, 3.00, -0.36, 0.36)
        for z in (-0.20, 0.0, 0.20):
            g.b(G if R.at(2) else BUN, 2.92, 2.94, 2.24, 2.86, z - 0.04, z + 0.04, flat=True)

    def upper(g, R):
        seeds(g, [], 5.08)
        g.f(CH, 'S', 2.36, -0.36, 0.36, 4.76, 4.84, 0, 0.04)
        g.f(CH, 'S', 2.36, -0.08, 0.06, 4.56, 4.76, 0, 0.04)

    def elbow(g, R):
        g.b(PAT, 1.70, 2.28, 3.92, 4.34, -0.56, -0.40)
    arm(g, R, upper=BUN, fore=fore, fist=lambda g, R: block_fist(g, R, shell=BUN), elbow=elbow, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=PAT, layers=1, skip=('side', 'front', 'crest'))
    g.b(D, 1.24, 2.86, 6.40, 6.44, -0.74, 0.74)
    burger(g, 1.18, 2.94, 6.44, -0.80, 0.80, scale=0.94, glow=R.at(2))
    g.neon(R.at(1), 'S', 2.90, -0.50, 0.50, 5.70, 5.74)
    g.f(CH, 'S', 2.84, -0.50, 0.50, 5.80, 6.30, 0, 0.06)
    g.f(A, 'S', 2.90, -0.20, 0.20, 5.92, 6.18, 0, 0.05)


def reactor(p, g, R):
    base.reactor(g, R, shell=BUN)
    # backpack grill: grate, two patties, flames below
    g.b(D, -0.94, 0.94, 5.42, 5.52, -1.62, -0.98)
    for k in range(7):
        x = -0.84 + k * 0.28
        g.b(D, x - 0.03, x + 0.03, 5.52, 5.56, -1.62, -0.98, flat=True)
    for x in (-0.44, 0.44):
        patty(g, x - 0.36, x + 0.36, 5.56, 5.78, -1.56, -1.04)
        cheese(g, x - 0.32, x + 0.32, 5.78, -1.52, -1.08, t=0.05, drips=((0.3, 0.12),))
    for k in range(5):                                                             # flames under the grill
        x = -0.72 + k * 0.36
        g.spike(G if R.at(1) else A, (x, 5.18, -1.44), (x, 5.44 + (k % 2) * 0.06, -1.44), 0.18, 0.12)
    # mustard + sauce bottles on the sides
    for sx, col in ((-1, CH), (1, A)):
        x = sx * 1.10
        g.b(col, x - 0.18, x + 0.18, 3.70, 4.90, -1.34, -1.00)
        g.b(col, x - 0.10, x + 0.10, 4.90, 5.10, -1.26, -1.08)
        g.b(D, x - 0.04, x + 0.04, 5.10, 5.30, -1.20, -1.14)
        g.b(D, x - 0.20, x + 0.20, 4.20, 4.30, -1.36, -0.98)
    g.neon(R.at(3), 'K', -1.40, -0.60, 0.60, 3.74, 3.78)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(BUN, 0.90, 1.56, 5.40, 6.10, -1.92, -1.58)                                # bun connector
    seeds(g, [(1.10, -1.70), (1.36, -1.80)], 6.10)
    z = -1.84
    for (cx, cy, hs, rot) in ((1.95, 6.40, 0.88, 0.0), (2.70, 5.12, 0.60, 0.25)):
        for k in range(12):                                                                               # lettuce ruffle
            a = rot + k * math.pi / 6
            if math.sin(a - rot) > 0.1: continue
            rr = hs * (1.02 if k % 3 else 1.22)
            g.ob(LET, (cx + rr * math.cos(a), cy + rr * math.sin(a), z - 0.08), (0.22, 0.13 + 0.04 * (k % 2), 0.04),
                 rot=(0, 0, a + math.pi / 2))
        g.ob(CH, (cx, cy, z), (hs, hs, 0.05), rot=(0, 0, math.pi / 4 + rot))                              # cheese slice
        for (dx, L) in ((-0.20, 0.30), (0.18, 0.46)):                                                     # drips
            x = cx + dx; yb = cy - hs * 1.414 + abs(dx) * 1.0
            g.b(CH, x - 0.07, x + 0.07, yb - L, yb + 0.10, z - 0.05, z + 0.05)
            g.b(CH, x - 0.10, x + 0.10, yb - L - 0.06, yb - L + 0.06, z - 0.06, z + 0.06)
        for (dx, dy) in ((-0.30, 0.20), (0.25, -0.10), (0.0, 0.45)):                                      # holes
            g.b(D, cx + dx - 0.07, cx + dx + 0.07, cy + dy - 0.07, cy + dy + 0.07, z + 0.05, z + 0.07, flat=True)
        if R.at(3):
            d = hs * 1.414
            for (a, b) in (((cx, cy + d), (cx + d, cy)), ((cx, cy + d), (cx - d, cy))):
                g.st(G, (a[0], a[1], z + 0.07), (b[0], b[1], z + 0.07), 0.05, 0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):
        burger(g, -0.52, 0.52, -0.56, -0.48, 0.48, scale=0.90, glow=True)
    corebase.cube(g, R, body=BUN, heart=heart, skip=('crown',))
    g.ring('Ring1', 1.30, 0.08, 0.10, n=16)
    for k in range(6):                                                             # orbiting sesame seeds
        a = k * math.pi / 3
        g.ob('Ring1', (1.30 * math.cos(a), 1.30 * math.sin(a), 0.0), (0.16, 0.09, 0.09), rot=(0, 0, a))
