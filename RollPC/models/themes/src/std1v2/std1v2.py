# STD1 v2 — "Standard Issue" non-themed line, robot slots legs (gpu) / torso (motherboard) / head (cpu) / arms (ram).
# Owner feedback (2026-11-27): v1 robots all read white & identical. v2 rules:
#   * BODY PAINT = RARITY COLOUR (exact Rarities.TINTS); set per item by the build (parts.json) + Studio post-pass.
#   * Every item of a slot is its OWN design from a style family (13 per slot):
#       worker  retro  scout  tank        (Common)
#       sport   lab    military           (Uncommon)
#       scifi   insect jet                (Rare)
#       heavy   knight                    (Epic)
#       vanguard                          (Legendary)
#     The 'std' format always takes worker/sport/scifi/heavy/vanguard so a same-rarity std set is a coherent robot.
#   * Detail escalates with rarity: Common = no glow (eyes only), Uncommon = white trims, Rare = first neon,
#     Epic = bigger silhouette + glow, Legendary = crest / fins / glow cores.
# Kinds: B Body (rarity colour)  W Body2 off-white secondary  GM Body3 gunmetal  Y Body4 hazard yellow
#        D Dark graphite joints  A Accent (rarity tint at runtime: only place it on W/D/GM so it reads)  G Glow  E Eyes
# Joints kept from base.py: leg hip block, torso pelvis/collar/core bay/shoulder mounts/back plate, head neck, arm ball.
import math
from tlib import *
from lib6 import _clip
from base import LX
from kitb import octcol, octcone, octax
from w5nlib import cyl, ringc, ball

THEME = {
    'name': 'generic', 'core': 'cell',
    'colors': {'Body': (0.54, 0.57, 0.61), 'Body2': (0.93, 0.93, 0.91), 'Body3': (0.30, 0.33, 0.38),
               'Body4': (0.98, 0.78, 0.16), 'Dark': (0.13, 0.14, 0.16), 'Ring1': (0.93, 0.93, 0.91), 'Ring2': (0.30, 0.33, 0.38)},
}
B, W, GM, Y, D, A, G, E = 'Body', 'Body2', 'Body3', 'Body4', 'Dark', 'Accent', 'Glow', 'Eyes'
PI = math.pi


class SR:
    def __init__(self, rank):
        self.rank = rank; self.L = max(0, min(4, rank)); self.t = (0, 0, 1, 2, 3)[self.L]

    def at(self, t): return self.t >= t
    def lv(self, n): return self.L >= n
    def pick(self, *v): return v[min(self.t, len(v) - 1)]


# ------------------------------------------------------------------ helpers
def fr(g, k, cx, cz, y0, hx0, hz0, y1, hx1, hz1, dz1=0.0, sym=False):
    """frustum between two axis rects (centre cx,cz at y0; shifted by dz1 at y1)"""
    pts = [(cx + sx * hx0, y0, cz + sz * hz0) for sx in (-1, 1) for sz in (-1, 1)]
    pts += [(cx + sx * hx1, y1, cz + dz1 + sz * hz1) for sx in (-1, 1) for sz in (-1, 1)]
    g.hull(k, pts, sym=sym)


def prof_x(g, k, x0, x1, prof, sym=False):
    """extrude a (z,y) profile polygon along x0..x1"""
    g.hull(k, [(x, y, z) for x in (x0, x1) for (z, y) in prof], sym=sym)


def prof_z(g, k, z0, z1, prof, sym=False):
    """extrude an (x,y) profile polygon along z0..z1"""
    g.hull(k, [(x, y, z) for z in (z0, z1) for (x, y) in prof], sym=sym)


def side_poly(g, k, poly_xz, y0, y1, xmin=0.73, sym=True):
    """horizontal (x,z) polygon clipped to x >= xmin, extruded y0..y1 (torso side shells left of the core bay)"""
    cp = _clip(list(poly_xz), xmin, 9.0)
    g.hull(k, [(x, y, z) for (x, z) in cp for y in (y0, y1)], sym=sym)


def octxz(rx, rz, cz=0.0, cut=0.32):
    return [(rx, cz + rz * (1 - cut)), (rx * (1 - cut), cz + rz), (-rx * (1 - cut), cz + rz), (-rx, cz + rz * (1 - cut)),
            (-rx, cz - rz * (1 - cut)), (-rx * (1 - cut), cz - rz), (rx * (1 - cut), cz - rz), (rx, cz - rz * (1 - cut))]


# ==================================================================================================== LEGS (gpu)
def hip(g, R):
    g.b(D, LX - 0.47, LX + 0.47, 2.70, 2.88, -0.42, 0.42)


def leg_worker(p, g, R):                       # construction: boxy, hazard band, work boots
    hip(g, R)
    g.b(B, LX - 0.56, LX + 0.56, 2.06, 2.72, -0.50, 0.50)
    g.b(D, LX - 0.42, LX + 0.42, 2.20, 2.60, 0.50, 0.55)
    g.rivets(W, 'F', 0.55, LX - 0.30, LX + 0.30, 2.40, 3, sz=0.09)
    g.b(D, LX - 0.48, LX + 0.48, 1.82, 2.08, -0.44, 0.44)                     # knee
    g.b(W, LX - 0.36, LX + 0.36, 1.76, 2.16, 0.44, 0.62)
    g.b(D, LX - 0.22, LX + 0.22, 1.88, 2.04, 0.62, 0.66)
    g.b(B, LX - 0.58, LX + 0.58, 0.88, 1.82, -0.54, 0.54)                     # shin
    g.hazard('F', 0.54, LX - 0.46, LX + 0.46, 1.32, 1.58, 4, k1=Y, k2=D)
    g.vent('S', LX + 0.58, -0.36, 0.36, 1.00, 1.70, 3)
    g.piston((LX - 0.40, 1.78, -0.62), (LX - 0.40, 0.98, -0.62), 0.14, rk=W, ck=D)
    g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.18, -0.92, 1.20)                      # boot
    g.b(B, LX - 0.64, LX + 0.64, 0.18, 0.86, -0.82, 0.78)
    g.b(Y, LX - 0.60, LX + 0.60, 0.18, 0.62, 0.78, 1.16)                      # steel toe
    g.b(W, LX - 0.62, LX + 0.62, 0.78, 0.94, -0.62, 0.62)                     # cuff
    g.b(D, LX - 0.40, LX + 0.40, 0.18, 0.58, -1.00, -0.82)
    for z in (-0.6, 0.0, 0.6):
        g.b(D, LX - 0.72, LX + 0.72, 0.0, 0.06, z - 0.12, z + 0.12)


def leg_scout(p, g, R):                        # light: stick legs, pointed feet
    hip(g, R)
    octcol(g, B, LX, 0.0, 0.30, 2.10, 2.72)
    g.b(W, LX - 0.18, LX + 0.18, 2.22, 2.62, 0.26, 0.34)
    ball(g, D, (LX, 1.98, 0.0), 0.27)
    g.b(B, LX - 0.17, LX + 0.17, 1.86, 2.14, 0.20, 0.40)
    octcol(g, B, LX, -0.04, 0.22, 0.72, 1.86)
    g.b(W, LX - 0.13, LX + 0.13, 1.00, 1.70, 0.14, 0.26)
    g.st(D, (LX, 1.80, -0.22), (LX, 0.84, -0.30), 0.10, 0.10)
    cyl(g, D, (LX, 0.62, 0.0), 0.20, 0.34, axis='x')
    g.taper(B, (LX, 0.22, -0.48), (LX, 0.12, 1.02), 0.62, 0.44, 0.26, 0.24, up=(0, 1, 0))
    g.b(D, LX - 0.30, LX + 0.30, 0.0, 0.05, -0.56, 0.90)
    g.taper(D, (LX, 0.20, -0.50), (LX, 0.08, -0.86), 0.24, 0.26, 0.08, 0.08, up=(0, 1, 0))
    g.b(W, LX - 0.20, LX + 0.20, 0.40, 0.46, -0.30, 0.20)


def leg_retro(p, g, R):                        # tin toy: round tube legs, round flat feet
    hip(g, R)
    cyl(g, B, (LX, 2.40, 0.0), 0.44, 0.60, n=10)
    ringc(g, W, (LX, 2.30, 0.0), 0.42, 0.48, 0.08, axis='y', n=10)
    cyl(g, D, (LX, 2.0, 0.0), 0.30, 0.96, axis='x', n=10)                     # knee drum
    cyl(g, W, (LX + 0.50, 2.0, 0.0), 0.16, 0.06, axis='x', n=8)
    cyl(g, D, (LX, 2.0, 0.0), 0.34, 0.20, n=10)
    cyl(g, B, (LX, 1.34, 0.0), 0.46, 0.96, n=10)
    for y in (1.10, 1.58):
        ringc(g, W, (LX, y, 0.0), 0.44, 0.50, 0.08, axis='y', n=10)
    for i in range(6):                                                         # rivet ring
        a = 2 * PI * i / 6 + 0.3
        c = (LX + 0.47 * math.cos(a), 1.76, 0.47 * math.sin(a))
        g.b(W, c[0] - 0.05, c[0] + 0.05, c[1] - 0.05, c[1] + 0.05, c[2] - 0.05, c[2] + 0.05, flat=True)
    cyl(g, D, (LX, 0.78, 0.0), 0.30, 0.20, n=10)
    cyl(g, B, (LX, 0.40, 0.18), 0.66, 0.46, n=12, r2=0.58)                     # round foot
    cyl(g, D, (LX, 0.08, 0.18), 0.70, 0.16, n=12)
    ringc(g, W, (LX, 0.60, 0.18), 0.56, 0.62, 0.06, axis='y', n=12)


def leg_tank(p, g, R):                         # tread unit instead of a foot
    hip(g, R)
    g.b(B, LX - 0.50, LX + 0.50, 2.10, 2.72, -0.46, 0.46)
    g.b(D, LX - 0.44, LX + 0.44, 1.84, 2.10, -0.40, 0.40)
    fr(g, B, LX, 0.0, 1.84, 0.44, 0.44, 0.96, 0.52, 0.50)
    g.b(W, LX - 0.36, LX + 0.36, 1.30, 1.60, 0.46, 0.54)
    g.b(D, LX - 0.40, LX + 0.40, 0.80, 0.96, -0.34, 0.34)
    # tread
    g.b(GM, LX - 0.40, LX + 0.40, 0.14, 0.66, -0.84, 1.04)
    g.b(D, LX - 0.46, LX + 0.46, 0.66, 0.80, -0.84, 1.04)
    g.b(D, LX - 0.46, LX + 0.46, 0.0, 0.14, -0.84, 1.04)
    for z in (1.04, -0.84):
        cyl(g, D, (LX, 0.40, z), 0.40, 0.92, axis='x', n=8)
    for z in (-0.62, 0.10, 0.82):
        cyl(g, W, (LX + 0.47, 0.40, z), 0.24, 0.06, axis='x', n=8)
        cyl(g, W, (LX - 0.47, 0.40, z), 0.24, 0.06, axis='x', n=8)
        cyl(g, D, (LX + 0.51, 0.40, z), 0.08, 0.04, axis='x', n=6)
    g.b(B, LX - 0.50, LX + 0.50, 0.80, 0.90, -0.70, 1.16)                     # fender
    for z in (-0.5, -0.1, 0.3, 0.7):
        g.b(D, LX - 0.48, LX + 0.48, 0.80, 0.84, z, z + 0.08, flat=True)


def leg_sport(p, g, R):                        # sleek racer, sneaker feet, calf fin
    hip(g, R)
    fr(g, B, LX, 0.0, 2.74, 0.53, 0.48, 2.00, 0.42, 0.40)
    g.hull(W, [(LX + 0.47, 2.66, -0.10), (LX + 0.55, 2.66, -0.10), (LX + 0.47, 2.66, 0.10), (LX + 0.55, 2.66, 0.10),
               (LX + 0.37, 2.08, -0.10), (LX + 0.45, 2.08, -0.10), (LX + 0.37, 2.08, 0.10), (LX + 0.45, 2.08, 0.10)])
    g.b(D, LX - 0.40, LX + 0.40, 1.84, 2.06, -0.38, 0.38)
    g.b(W, LX - 0.24, LX + 0.24, 1.84, 2.12, 0.38, 0.52)
    fr(g, B, LX, 0.0, 1.86, 0.42, 0.44, 0.84, 0.30, 0.32)
    g.st(W, (LX - 0.10, 1.80, 0.45), (LX - 0.08, 0.96, 0.33), 0.08, 0.04)
    g.st(W, (LX + 0.10, 1.80, 0.45), (LX + 0.08, 0.96, 0.33), 0.08, 0.04)
    prof_x(g, B, LX - 0.05, LX + 0.05, [(-0.40, 1.80), (-0.34, 1.12), (-0.86, 1.66)])
    g.b(A, LX - 0.05, LX + 0.05, 1.10, 1.30, -0.40, -0.30) if False else None
    g.b(D, LX - 0.30, LX + 0.30, 0.66, 0.90, -0.28, 0.28)
    g.b(W, LX - 0.42, LX + 0.42, 0.06, 0.22, -0.66, 1.00)                     # white midsole
    g.b(D, LX - 0.43, LX + 0.43, 0.0, 0.06, -0.66, 1.02)
    g.hull(B, [(LX + sx * 0.40, 0.22, z) for sx in (-1, 1) for z in (-0.62, 0.96)] +
              [(LX + sx * 0.34, 0.70, z) for sx in (-1, 1) for z in (-0.52, 0.22)])
    g.hull(W, [(LX + 0.39, 0.30, 0.55), (LX + 0.43, 0.30, 0.55), (LX + 0.39, 0.30, -0.30), (LX + 0.43, 0.30, -0.30),
               (LX + 0.36, 0.58, -0.40), (LX + 0.40, 0.58, -0.40)])               # swoosh
    g.b(D, LX - 0.22, LX + 0.22, 0.30, 0.82, -0.68, -0.56)
    g.b(A, LX - 0.12, LX + 0.12, 0.82, 0.94, -0.68, -0.58)


def leg_lab(p, g, R):                          # exposed frame, pistons, cables, 3-toe plate
    hip(g, R)
    cyl(g, GM, (LX, 2.60, 0.0), 0.28, 0.92, axis='x', n=8)
    for x in (-0.40, 0.26):
        g.b(D, LX + x, LX + x + 0.14, 1.95, 2.60, -0.12, 0.12)
    g.piston((LX, 2.60, 0.28), (LX, 2.00, 0.32), 0.16, rk=W, ck=A)
    g.b(B, LX - 0.44, LX + 0.44, 2.10, 2.60, -0.46, -0.18)
    cyl(g, GM, (LX, 1.95, 0.0), 0.32, 1.0, axis='x', n=8)
    cyl(g, A, (LX, 1.95, 0.0), 0.15, 1.06, axis='x', n=6)
    g.b(B, LX - 0.40, LX + 0.40, 1.00, 1.78, 0.18, 0.36)
    g.b(W, LX - 0.30, LX + 0.30, 1.50, 1.70, 0.36, 0.40)
    for x in (-0.44, 0.34):
        g.b(D, LX + x, LX + x + 0.10, 0.90, 1.80, -0.20, 0.20)
    g.piston((LX, 1.80, -0.30), (LX, 0.96, -0.34), 0.16, rk=W, ck=A)
    g.cable([(LX + 0.42, 2.56, -0.30), (LX + 0.52, 2.0, -0.42), (LX + 0.48, 1.30, -0.38), (LX + 0.32, 0.92, -0.20)], sz=0.10)
    cyl(g, GM, (LX, 0.80, 0.0), 0.26, 0.90, axis='x', n=8)
    g.b(D, LX - 0.30, LX + 0.30, 0.26, 0.62, -0.30, 0.30)
    g.b(W, LX - 0.52, LX + 0.52, 0.10, 0.26, -0.70, 0.70)
    g.b(D, LX - 0.52, LX + 0.52, 0.0, 0.10, -0.70, 0.70)
    for k in (-1, 0, 1):
        g.b(B, LX + k * 0.34 - 0.13, LX + k * 0.34 + 0.13, 0.02, 0.30, 0.70, 1.10)
    g.b(B, LX - 0.30, LX + 0.30, 0.02, 0.34, -0.92, -0.70)


def leg_military(p, g, R):                     # angular armour, combat boots
    hip(g, R)
    g.b(B, LX - 0.54, LX + 0.54, 2.10, 2.72, -0.50, 0.50)
    prof_x(g, GM, LX - 0.48, LX + 0.48, [(0.50, 2.68), (0.50, 2.16), (0.70, 2.24), (0.64, 2.62)])
    g.b(D, LX - 0.46, LX + 0.46, 1.84, 2.10, -0.44, 0.44)
    g.hull(GM, [(LX + sx * 0.40, y, 0.40) for sx in (-1, 1) for y in (1.76, 2.24)] + [(LX + sx * 0.16, 2.02, 0.84) for sx in (-1, 1)])
    fr(g, B, LX, 0.0, 1.84, 0.50, 0.48, 0.90, 0.56, 0.52)
    prof_x(g, GM, LX - 0.44, LX + 0.44, [(0.48, 1.80), (0.54, 1.00), (0.70, 1.10), (0.62, 1.70)])
    g.b(W, LX - 0.30, LX + 0.30, 1.56, 1.62, 0.62, 0.68)
    g.b(B, LX + 0.54, LX + 0.66, 1.02, 1.70, -0.40, 0.30)
    g.rivets(D, 'S', LX + 0.66, -0.30, 0.20, 1.60, 3, sz=0.08)
    g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.22, -0.92, 1.16)                      # combat boot
    for z in (-0.6, 0.0, 0.6):
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.05, z - 0.14, z + 0.14)
    g.b(B, LX - 0.60, LX + 0.60, 0.22, 0.90, -0.82, 0.70)
    prof_x(g, GM, LX - 0.56, LX + 0.56, [(0.70, 0.22), (0.70, 0.64), (1.14, 0.42), (1.16, 0.22)])
    g.b(W, LX - 0.62, LX + 0.62, 0.58, 0.68, -0.84, 0.72)
    g.b(A, LX + 0.62, LX + 0.66, 0.54, 0.72, -0.12, 0.12)


def leg_scifi(p, g, R):                        # sleek floating plates over a glowing core, pointed feet
    hip(g, R)
    octcol(g, D, LX, 0.0, 0.26, 0.80, 2.70)
    octcol(g, B, LX, 0.0, 0.50, 2.14, 2.70, rz=0.46, cut=0.36)
    g.neon(True, 'F', 0.46, LX - 0.30, LX + 0.30, 2.08, 2.12, t=0.03)
    ball(g, GM, (LX, 1.97, 0.10), 0.30)
    cyl(g, G, (LX, 1.97, 0.0), 0.18, 0.72, axis='x', n=8)
    prof_x(g, B, LX - 0.40, LX + 0.40, [(0.24, 1.80), (0.20, 1.0), (0.46, 1.0), (0.56, 1.76)])
    prof_x(g, B, LX - 0.40, LX + 0.40, [(-0.22, 1.80), (-0.20, 1.0), (-0.44, 1.10), (-0.50, 1.76)])
    g.b(W, LX - 0.34, LX + 0.34, 1.70, 1.80, 0.40, 0.58)
    for sx in (-1, 1):
        g.b(G, LX + sx * 0.42 - 0.02, LX + sx * 0.42 + 0.02, 1.06, 1.74, -0.14, 0.18)
    g.neon(True, 'F', 0.50, LX - 0.05, LX + 0.05, 1.08, 1.60, t=0.04)
    cyl(g, G, (LX, 0.86, 0.0), 0.30, 0.06, n=8)
    g.taper(B, (LX, 0.24, -0.42), (LX, 0.13, 1.24), 0.66, 0.48, 0.14, 0.22, up=(0, 1, 0))
    g.b(D, LX - 0.32, LX + 0.32, 0.0, 0.05, -0.48, 1.0)
    prof_x(g, W, LX - 0.05, LX + 0.05, [(-0.36, 0.40), (-0.74, 0.92), (-0.86, 0.30)])
    g.st(G, (LX, 0.48, -0.10), (LX, 0.30, 0.86), 0.06, 0.03, up=(0, 1, 0))


def leg_insect(p, g, R):                       # digitigrade (reverse knee) with claws
    hip(g, R)
    octax(g, B, (LX, 2.72, 0.0), (LX, 1.96, 0.55), 0.36, 0.28)
    g.b(W, LX - 0.06, LX + 0.06, 2.20, 2.60, 0.30, 0.46) if False else None
    ball(g, D, (LX, 1.96, 0.55), 0.30)
    g.spike(W, (LX, 2.0, 0.78), (LX, 2.30, 1.02), 0.22, 0.16, up=(1, 0, 0))
    octax(g, B, (LX, 1.96, 0.55), (LX, 0.96, -0.55), 0.26, 0.20)
    prof_x(g, GM, LX - 0.16, LX + 0.16, [(-0.10, 1.70), (-0.52, 1.10), (-0.66, 1.20), (-0.24, 1.84)])
    g.piston((LX + 0.30, 2.50, -0.10), (LX + 0.30, 1.15, -0.45), 0.13, rk=W, ck=A)
    ball(g, D, (LX, 0.96, -0.55), 0.22)
    g.spike(GM, (LX, 0.98, -0.66), (LX, 1.22, -1.02), 0.18, 0.14, up=(1, 0, 0))
    octax(g, B, (LX, 0.96, -0.55), (LX, 0.30, 0.06), 0.20, 0.18)
    cyl(g, D, (LX, 0.18, 0.10), 0.32, 0.30, n=8)
    for k in (-1, 0, 1):
        g.taper(W, (LX + k * 0.20, 0.18, 0.20), (LX + k * 0.30, 0.03, 0.96 - abs(k) * 0.12), 0.20, 0.24, 0.05, 0.06, up=(0, 1, 0))
    g.taper(W, (LX, 0.18, -0.12), (LX, 0.03, -0.56), 0.18, 0.22, 0.05, 0.06, up=(0, 1, 0))
    g.neon(True, 'S', LX + 0.30, -0.08, 0.08, 1.90, 2.02, t=0.03)
    cyl(g, G, (LX, 0.96, -0.55), 0.12, 0.50, axis='x', n=6)


def leg_jet(p, g, R):                          # thruster boots: stands on the nozzle rim
    hip(g, R)
    fr(g, B, LX, 0.0, 2.74, 0.52, 0.48, 2.06, 0.46, 0.44)
    g.b(D, LX - 0.44, LX + 0.44, 1.84, 2.08, -0.42, 0.42)
    g.b(W, LX - 0.30, LX + 0.30, 1.84, 2.16, 0.42, 0.56)
    fr(g, B, LX, 0.0, 1.86, 0.44, 0.44, 1.02, 0.54, 0.54)
    g.st(W, (LX, 1.80, 0.47), (LX, 1.10, 0.57), 0.16, 0.04)
    cyl(g, GM, (LX, 0.62, 0.0), 0.68, 0.80, n=10, r2=0.52)                     # nozzle housing (wide at the bottom)
    ringc(g, D, (LX, 0.08, 0.0), 0.56, 0.74, 0.16, axis='y', n=10)
    cyl(g, G, (LX, 0.10, 0.0), 0.54, 0.05, n=10)
    ringc(g, G, (LX, 0.94, 0.0), 0.50, 0.56, 0.05, axis='y', n=10)
    g.b(D, LX - 0.36, LX + 0.36, 0.98, 1.06, -0.36, 0.36)
    prof_z(g, B, -0.05, 0.05, [(LX + 0.50, 1.70), (LX + 0.56, 1.0), (LX + 1.02, 0.66), (LX + 0.96, 0.92)])
    prof_x(g, B, LX - 0.05, LX + 0.05, [(-0.50, 1.70), (-0.56, 1.0), (-1.02, 0.70), (-0.96, 1.0)])
    g.neon(True, 'S', LX + 0.54, -0.20, 0.20, 1.20, 1.24, t=0.03)


def leg_heavy(p, g, R):                        # massive pillars, hydraulics, huge feet (Epic)
    hip(g, R)
    g.b(B, LX - 0.64, LX + 0.64, 2.04, 2.76, -0.56, 0.56)
    g.panel('F', 0.56, LX - 0.50, LX + 0.50, 2.12, 2.68, fk=D, ik=W, d=0.06, rk=A)
    g.piston((LX + 0.72, 2.70, -0.20), (LX + 0.72, 1.36, -0.26), 0.18, rk=W, ck=A)
    g.b(D, LX - 0.56, LX + 0.56, 1.80, 2.06, -0.50, 0.50)
    g.b(GM, LX - 0.50, LX + 0.50, 1.72, 2.30, 0.44, 0.80)
    g.b(B, LX - 0.32, LX + 0.32, 1.86, 2.20, 0.80, 0.92)
    g.neon(True, 'F', 0.92, LX - 0.20, LX + 0.20, 2.0, 2.06, t=0.03)
    g.b(B, LX - 0.66, LX + 0.66, 0.92, 1.80, -0.60, 0.60)
    g.panel('F', 0.60, LX - 0.50, LX + 0.50, 1.00, 1.72, fk=D, ik=W, d=0.06, rk=A, glow=(0.5, 0.10))
    g.vent('S', LX + 0.66, -0.44, 0.30, 1.04, 1.70, 4, back=G)
    g.b(GM, LX - 0.44, LX + 0.44, 1.06, 1.70, -0.78, -0.60)
    g.b(G, LX - 0.30, LX + 0.30, 1.16, 1.60, -0.82, -0.78)
    g.b(D, LX - 0.80, LX + 0.80, 0.0, 0.22, -1.04, 1.34)
    g.b(B, LX - 0.72, LX + 0.72, 0.22, 0.92, -0.92, 0.80)
    for sx in (-1, 1):
        x0 = LX + sx * 0.38
        g.b(GM, x0 - 0.32, x0 + 0.32, 0.22, 0.66, 0.80, 1.30)
        g.b(W, x0 - 0.28, x0 + 0.28, 0.66, 0.72, 0.84, 1.24)
    g.b(D, LX - 0.50, LX + 0.50, 0.22, 0.70, -1.08, -0.92)
    g.b(W, LX - 0.74, LX + 0.74, 0.80, 0.92, -0.80, 0.70)
    g.neon(True, 'S', LX + 0.72, -0.70, 0.60, 0.44, 0.48, t=0.03)


def leg_knight(p, g, R):                       # plate armour: tassets, poleyn, ridged greave, sabaton (Epic)
    hip(g, R)
    g.b(B, LX - 0.50, LX + 0.50, 2.06, 2.72, -0.48, 0.48)
    for i in range(3):                                                         # tassets (front + outer)
        y1 = 2.86 - i * 0.22
        prof_x(g, B, LX - 0.56, LX + 0.58, [(0.46, y1), (0.46, y1 - 0.26), (0.62 + i * 0.03, y1 - 0.28), (0.60 + i * 0.03, y1)])
        g.b(W, LX - 0.56, LX + 0.58, y1 - 0.30, y1 - 0.24, 0.48, 0.66 + i * 0.03)
    cyl(g, GM, (LX, 1.98, 0.0), 0.32, 1.02, axis='x', n=8)
    g.hull(B, [(LX + sx * 0.42, y, 0.40) for sx in (-1, 1) for y in (1.74, 2.24)] + [(LX, 1.98, 0.88)])
    cyl(g, W, (LX + 0.54, 1.98, 0.0), 0.28, 0.08, axis='x', n=8)
    g.b(G, LX - 0.06, LX + 0.06, 1.92, 2.04, 0.78, 0.84)
    prof_y = [(LX - 0.48, -0.48), (LX + 0.48, -0.48), (LX + 0.48, 0.36), (LX, 0.66), (LX - 0.48, 0.36)]
    g.hull(B, [(x, y, z) for (x, z) in prof_y for y in (0.92, 1.82)])
    g.st(W, (LX, 1.78, 0.67), (LX, 0.96, 0.67), 0.08, 0.05)
    g.b(D, LX - 0.40, LX + 0.40, 0.78, 0.94, -0.40, 0.40)
    g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.14, -0.86, 0.60)
    g.b(B, LX - 0.56, LX + 0.56, 0.14, 0.80, -0.80, 0.40)
    g.hull(B, [(LX + sx * 0.50, y, 0.40) for sx in (-1, 1) for y in (0.0, 0.62)] + [(LX + sx * 0.10, y, 1.34) for sx in (-1, 1) for y in (0.0, 0.20)])
    for i, z in enumerate((0.48, 0.74, 1.0)):
        h = 0.60 - i * 0.16
        g.hull(W, [(LX + sx * (0.48 - i * 0.12), y, zz) for sx in (-1, 1) for y in (h - 0.04, h + 0.04) for zz in (z, z + 0.06)])
    g.spike(GM, (LX, 0.40, -0.82), (LX, 0.30, -1.22), 0.16, 0.16, up=(1, 0, 0))
    g.b(G, LX - 0.06, LX + 0.06, 0.80, 0.92, 0.40, 0.46)


def leg_vanguard(p, g, R):                     # Legendary: armoured sci-fi champion, fins, thrusters, glow cores
    hip(g, R)
    g.neon(True, 'F', 0.42, LX - 0.30, LX + 0.30, 2.76, 2.82, t=0.03)
    fr(g, B, LX, 0.0, 2.74, 0.58, 0.52, 2.04, 0.48, 0.46)
    prof_x(g, W, LX - 0.46, LX + 0.46, [(0.50, 2.70), (0.46, 2.12), (0.64, 2.20), (0.66, 2.62)])
    g.b(A, LX - 0.40, LX + 0.40, 2.40, 2.46, 0.60, 0.68)
    g.neon(True, 'F', 0.66, LX - 0.30, LX + 0.30, 2.28, 2.32, t=0.03)
    prof_z(g, B, -0.05, 0.05, [(LX + 0.52, 2.70), (LX + 0.48, 2.10), (LX + 0.96, 2.88)])
    g.b(D, LX - 0.46, LX + 0.46, 1.84, 2.06, -0.42, 0.42)
    g.hull(GM, [(LX + sx * 0.40, y, 0.38) for sx in (-1, 1) for y in (1.74, 2.26)] + [(LX + sx * 0.16, 2.08, 0.80) for sx in (-1, 1)])
    g.spike(W, (LX, 2.14, 0.66), (LX, 2.62, 0.94), 0.24, 0.14, up=(1, 0, 0))
    ringc(g, G, (LX, 1.95, 0.0), 0.30, 0.36, 0.06, axis='x', n=8)
    fr(g, B, LX, 0.0, 1.86, 0.48, 0.48, 0.92, 0.54, 0.52)
    g.hull(W, [(LX + sx * 0.42, y, 0.46) for sx in (-1, 1) for y in (1.0, 1.80)] + [(LX, y, 0.72) for y in (1.06, 1.74)])
    for sx in (-1, 1):
        g.st(G, (LX + sx * 0.22, 1.74, 0.62), (LX + sx * 0.22, 1.06, 0.62), 0.04, 0.04)
    for i, y in enumerate((1.70, 1.30)):                                       # twin swept calf fins
        prof_z(g, B, -0.05 - 0.15, 0.05 - 0.15, [(LX + 0.52, y), (LX + 0.52, y - 0.30), (LX + 1.02 - i * 0.12, y + 0.18)])
        g.b(A, LX + 0.52, LX + 0.60, y - 0.10, y - 0.02, -0.26, -0.04)
    cyl(g, GM, (LX, 1.30, -0.64), 0.22, 0.56, n=8)
    cyl(g, G, (LX, 1.00, -0.64), 0.16, 0.06, n=8)
    g.b(D, LX - 0.40, LX + 0.40, 0.78, 0.94, -0.40, 0.40)
    g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.18, -0.96, 1.10)
    g.hull(B, [(LX + sx * 0.64, y, z) for sx in (-1, 1) for (y, z) in ((0.18, -0.86), (0.84, -0.80), (0.84, 0.30), (0.18, 0.86))])
    for k in (-1, 0, 1):
        g.taper(GM, (LX + k * 0.36, 0.22, 0.80), (LX + k * 0.42, 0.06, 1.34), 0.28, 0.30, 0.08, 0.08, up=(0, 1, 0))
    g.b(W, LX - 0.66, LX + 0.66, 0.70, 0.80, -0.84, 0.34)
    g.neon(True, 'S', LX + 0.62, -0.60, 0.40, 0.40, 0.46, t=0.03)
    cyl(g, GM, (LX, 0.44, -0.96), 0.18, 0.24, axis='z', n=8)
    cyl(g, G, (LX, 0.44, -1.09), 0.12, 0.04, axis='z', n=8)


# ==================================================================================================== TORSO (motherboard)
def torso_core(g, R, back=B, inner=GM):
    """fixed joints + inner volume. The core bay (x +-0.72, y 3.98..5.30, z > 0.28) stays open."""
    g.b(D, -1.0, 1.0, 2.70, 3.30, -0.60, 0.60)                                  # pelvis (JOINT)
    g.b(D, -0.82, 0.82, 3.30, 3.96, -0.55, 0.45)                                # abdomen
    g.b(inner, -1.10, 1.10, 3.96, 5.72, -0.88, 0.28)                            # chest inner volume / bay back wall
    g.b(D, -0.72, 0.72, 5.18, 5.30, 0.28, 0.74)                                 # bay trim
    g.b(D, -0.72, 0.72, 3.98, 4.10, 0.28, 0.66)
    g.b(D, 0.60, 0.72, 4.10, 5.18, 0.28, 0.74, sym=True)
    g.b(D, -0.92, 0.92, 5.76, 6.00, -0.62, 0.42)                                # collar (JOINT)
    g.b(D, 1.14, 1.50, 5.30, 5.80, -0.48, 0.48, sym=True)                       # shoulder mounts (JOINT)
    g.b(back, -1.12, 1.12, 3.96, 5.56, -1.00, -0.86)                            # back plate (reactor contact)


def torso_worker(p, g, R):                     # boxy industrial, hazard belly band, exhaust stacks
    torso_core(g, R)
    g.b(B, 0.72, 1.40, 3.96, 5.72, -0.88, 0.70, sym=True)
    g.b(B, -0.72, 0.72, 5.30, 5.74, -0.88, 0.70)
    g.b(B, -1.18, 1.18, 3.84, 3.98, -0.88, 0.66)
    g.rivets(W, 'F', 0.70, 0.84, 1.30, 5.56, 3, sz=0.09, sym=True)
    g.panel('F', 0.70, 0.82, 1.32, 4.14, 4.90, fk=D, ik=W, d=0.05, sym=True)
    g.hazard('F', 0.45, -0.80, 0.80, 3.42, 3.66, 6, k1=Y, k2=D)
    g.b(B, -0.42, 0.42, 2.62, 3.12, 0.60, 0.76)
    g.b(B, 0.60, 1.04, 2.76, 3.10, 0.50, 0.66, sym=True)
    for sx in (-1, 1):
        cyl(g, GM, (sx * 0.96, 5.98, -0.66), 0.13, 0.70, n=8)
        cyl(g, D, (sx * 0.96, 6.34, -0.66), 0.15, 0.06, n=8)
    g.vent('S', 1.40, -0.70, 0.30, 4.40, 5.40, 3, sym=True)


def torso_retro(p, g, R):                      # tin-toy barrel chest with dials and bellows belly
    torso_core(g, R)
    oct_ = octxz(1.44, 0.86, cz=-0.10, cut=0.36)
    side_poly(g, B, oct_, 3.96, 5.70)
    g.hull(B, [(x, y, z) for (x, z) in octxz(1.36, 0.80, cz=-0.10, cut=0.36) for y in (5.30, 5.74)])
    ringc(g, W, (0.0, 5.74, -0.10), 1.10, 1.38, 0.06, axis='y', n=8)
    g.hull(B, [(x, y, z) for (x, z) in octxz(1.30, 0.78, cz=-0.10, cut=0.36) for y in (3.86, 3.98)])
    side_poly(g, W, octxz(1.47, 0.89, cz=-0.10, cut=0.36), 4.50, 4.62)
    for sx in (-1, 1):                                                         # dials
        cyl(g, W, (sx * 1.04, 5.0, 0.62), 0.22, 0.08, axis='z', n=10)
        g.b(D, sx * 1.04 - 0.02, sx * 1.04 + 0.02, 4.98, 5.16, 0.66, 0.68)
        g.rivets(W, 'F', 0.60, sx * 1.04 - 0.20, sx * 1.04 + 0.20, 4.50, 3, sz=0.07)
    for i, y in enumerate((3.42, 3.62, 3.82)):                                  # bellows
        cyl(g, B if i % 2 == 0 else W, (0.0, y, -0.05), 0.80 - 0.02 * i, 0.14, n=10)
    cyl(g, B, (0.0, 2.92, 0.0), 0.86, 0.36, n=10)
    g.b(W, -0.20, 0.20, 2.80, 3.06, 0.80, 0.90)


def torso_scout(p, g, R):                      # slim V chest, exposed spine
    torso_core(g, R)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for (x, y) in ((0.72, 5.72), (1.44, 5.72), (1.40, 5.10), (0.72, 4.0), (0.98, 4.0)) for z in (-0.86, 0.56)])
        g.st(W, (sx * 1.30, 5.60, 0.58), (sx * 0.86, 4.20, 0.58), 0.10, 0.04)
    g.b(B, -0.72, 0.72, 5.30, 5.72, -0.86, 0.56)
    g.b(D, -0.50, 0.50, 3.30, 3.96, -0.40, 0.56)
    for y in (3.40, 3.62, 3.84):
        g.b(W, -0.30, 0.30, y, y + 0.10, 0.50, 0.58)
    g.b(B, -0.40, 0.40, 2.70, 3.14, 0.56, 0.70)
    g.b(GM, -1.00, -0.70, 5.40, 5.90, -0.84, -0.60)
    g.st(D, (-0.86, 5.90, -0.72), (-0.98, 7.10, -0.86), 0.05, 0.05)
    g.b(W, -1.04, -0.92, 7.06, 7.18, -0.92, -0.80)


def torso_tank(p, g, R):                       # sloped hull armour, side skirts, hatch
    torso_core(g, R)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for x in (0.72, 1.46) for (y, z) in ((3.94, -0.88), (3.94, 0.50), (4.90, 0.82), (5.74, 0.40), (5.74, -0.88))])
        g.b(GM, sx * 1.30, sx * 1.50, 3.0, 4.40, -0.80, 0.70)
        g.b(D, sx * 1.30, sx * 1.52, 3.0, 3.12, -0.80, 0.70)
        for z in (-0.50, -0.05, 0.40):
            cyl(g, D, (sx * 1.52, 3.62, z), 0.16, 0.06, axis='x', n=6)
            cyl(g, W, (sx * 1.55, 3.62, z), 0.07, 0.04, axis='x', n=6)
        cyl(g, D, (sx * 1.12, 5.52, 0.66), 0.14, 0.08, axis='z', n=8)
        cyl(g, E, (sx * 1.12, 5.52, 0.71), 0.09, 0.04, axis='z', n=8)
        cyl(g, GM, (sx * 0.80, 5.95, -0.72), 0.12, 0.60, n=6)
    g.hull(B, [(x, y, z) for x in (-0.72, 0.72) for (y, z) in ((5.30, 0.74), (5.74, 0.40), (5.74, -0.88), (5.30, -0.88))])
    cyl(g, W, (0.80, 5.76, -0.30), 0.28, 0.06, n=8) if False else None
    g.b(W, 0.86, 1.30, 5.20, 5.40, 0.70, 0.80)
    g.b(B, -1.10, 1.10, 3.80, 3.96, -0.88, 0.70)
    g.b(D, -0.30, 0.30, 3.40, 3.70, 0.45, 0.62)
    for sx in (-1, 1):
        g.b(D, sx * 0.40 - 0.08, sx * 0.40 + 0.08, 3.84, 3.92, 0.70, 0.86)


def torso_sport(p, g, R):                      # V-taper athlete, racing stripes
    torso_core(g, R)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for (x, y) in ((0.72, 5.74), (1.48, 5.74), (1.46, 5.0), (1.0, 3.96), (0.72, 3.96)) for z in (-0.88, 0.70)])
        g.hull(W, [(sx * x, y, 0.72) for (x, y) in ((1.10, 5.70), (1.24, 5.70), (0.92, 4.10), (0.80, 4.10))] +
                  [(sx * x, y, 0.70) for (x, y) in ((1.10, 5.70), (1.24, 5.70), (0.92, 4.10), (0.80, 4.10))])
    g.b(B, -0.72, 0.72, 5.30, 5.74, -0.88, 0.70)
    for sx in (-1, 1):
        g.b(W, sx * 0.16 - 0.06, sx * 0.16 + 0.06, 5.30, 5.74, 0.70, 0.74)
    for y0, y1 in ((3.36, 3.60), (3.66, 3.90)):
        g.b(B, 0.06, 0.42, y0, y1, 0.45, 0.60, sym=True)
    g.b(W, -0.04, 0.04, 3.34, 3.92, 0.45, 0.58)
    g.b(B, -0.38, 0.38, 2.64, 3.10, 0.60, 0.76)
    g.b(A, -0.30, 0.30, 3.16, 3.24, 0.60, 0.66)


def torso_lab(p, g, R):                        # exposed ribcage, coolant tubes, coil belly
    torso_core(g, R, inner=D)
    for i in range(5):
        y = 4.06 + i * 0.32
        g.b(B, 0.72, 1.40, y, y + 0.16, -0.80, 0.66, sym=True)
    g.b(B, -0.72, 0.72, 5.30, 5.74, -0.88, 0.66)
    g.b(B, 1.20, 1.40, 3.96, 5.72, -0.88, -0.40, sym=True)
    for sx in (-1, 1):
        g.st(W, (sx * 1.0, 5.70, 0.52), (sx * 1.0, 4.00, 0.52), 0.14, 0.14)
        g.b(A, sx * 1.0 - 0.09, sx * 1.0 + 0.09, 4.80, 4.88, 0.43, 0.61)
    g.cable([(-1.30, 5.60, 0.30), (-1.36, 4.80, 0.50), (-1.20, 3.90, 0.40), (-0.70, 3.50, 0.50)], sz=0.10)
    for y in (3.40, 3.60, 3.80):
        ringc(g, W, (0.0, y, -0.05), 0.42, 0.60, 0.10, axis='y', n=8)
    g.b(B, -0.40, 0.40, 2.64, 3.10, 0.60, 0.74)


def torso_military(p, g, R):                   # angular chest plates, ammo pouches
    torso_core(g, R)
    g.b(B, 0.72, 1.40, 3.96, 5.72, -0.88, 0.62, sym=True)
    for sx in (-1, 1):
        g.hull(GM, [(sx * x, y, z) for x in (0.74, 1.46) for (y, z) in ((4.40, 0.62), (5.70, 0.62), (5.60, 0.90), (4.56, 0.82))])
        g.b(W, sx * 0.86, sx * 1.30, 5.36, 5.42, 0.86, 0.92)
    g.hull(B, [(x, y, z) for x in (-0.72, 0.72) for (y, z) in ((5.30, 0.74), (5.74, 0.74), (5.74, -0.88), (5.30, -0.88))])
    g.hull(GM, [(x, 5.74, z) for x in (-0.60, 0.60) for z in (0.40, 0.84)] + [(x, 5.50, 0.92) for x in (-0.50, 0.50)])
    g.b(D, -1.04, 1.04, 3.08, 3.26, -0.64, 0.64)
    for x in (-0.66, -0.22, 0.22, 0.66):                                       # pouches
        g.b(B if abs(x) > 0.4 else W, x - 0.18, x + 0.18, 2.86, 3.28, 0.60, 0.80)
        g.b(D, x - 0.04, x + 0.04, 3.12, 3.20, 0.80, 0.82)
    g.b(B, -1.18, 1.18, 3.84, 3.98, -0.88, 0.62)
    for sx in (-1, 1):
        prof_x(g, GM, sx * 0.62, sx * 0.92, [(0.10, 5.74), (0.56, 5.74), (0.50, 6.16), (0.10, 6.20)])
    g.b(GM, 0.70, 1.06, 5.40, 6.10, -0.84, -0.56)
    g.st(D, (0.94, 6.10, -0.70), (1.0, 6.90, -0.80), 0.05, 0.05)


def torso_scifi(p, g, R):                      # sleek rounded shell, collar fins, glow seams (Rare)
    torso_core(g, R)
    side_poly(g, B, octxz(1.46, 0.80, cz=-0.08, cut=0.42), 4.10, 5.72)
    g.hull(B, [(x, y, z) for (x, z) in octxz(1.04, 0.74, cz=-0.10, cut=0.40) for y in (3.94, 4.10)])
    g.hull(B, [(x, y, z) for (x, z) in octxz(1.30, 0.78, cz=-0.10, cut=0.40) for y in (5.30, 5.74)])
    for sx in (-1, 1):
        prof_x(g, B, sx * 0.94, sx * 1.10, [(-0.30, 5.70), (-0.70, 6.50), (-0.86, 6.40), (-0.70, 5.70)])
        g.b(G, sx * 0.94 - 0.01, sx * 0.94 + 0.01, 5.80, 6.30, -0.70, -0.40) if False else None
        g.hull(W, [(sx * x, y, z) for (x, z) in ((1.30, 0.45), (1.44, 0.20)) for y in (4.30, 5.60)] +
                  [(sx * x, y, z) for (x, z) in ((1.33, 0.48), (1.47, 0.22)) for y in (4.30, 5.60)])
        g.st(G, (sx * 0.82, 5.62, 0.68), (sx * 1.30, 4.20, 0.50), 0.05, 0.03)
    g.neon(True, 'F', 0.66, -0.80, 0.80, 3.62, 3.66, t=0.04)
    g.hull(B, [(x, y, z) for x in (-0.40, 0.40) for (y, z) in ((2.64, 0.60), (3.10, 0.60), (3.10, 0.74), (2.70, 0.80))])
    g.b(W, -0.60, 0.60, 3.18, 3.26, 0.58, 0.66)


def torso_insect(p, g, R):                     # segmented carapace thorax, glowing spiracles (Rare)
    torso_core(g, R)
    for i, (y0, y1, rx, rz) in enumerate(((5.06, 5.74, 1.46, 0.86), (4.50, 5.10, 1.36, 0.80), (3.94, 4.54, 1.22, 0.74))):
        side_poly(g, B, octxz(rx, rz, cz=-0.08, cut=0.40), y0, y1)
        side_poly(g, W, octxz(rx + 0.02, rz + 0.02, cz=-0.08, cut=0.40), y0, y0 + 0.06)
        g.b(G, rx - 0.02, rx + 0.02, (y0 + y1) / 2 - 0.05, (y0 + y1) / 2 + 0.05, -0.10, 0.06, sym=True)
    g.hull(B, [(x, y, z) for (x, z) in octxz(1.30, 0.84, cz=-0.08, cut=0.40) for y in (5.30, 5.74)])
    g.b(W, -0.06, 0.06, 5.30, 5.80, 0.70, 0.80)
    for i, y in enumerate((3.40, 3.62, 3.84)):
        cyl(g, B, (0.0, y, -0.04), 0.74 - i * 0.04 if False else 0.66 + i * 0.06, 0.16, n=8)
    g.hull(B, [(x, y, z) for x in (-0.36, 0.36) for (y, z) in ((2.60, 0.62), (3.12, 0.62), (3.12, 0.76), (2.70, 0.86))])
    g.neon(True, 'F', 0.68, -0.30, 0.30, 3.30, 3.34, t=0.03)


def torso_jet(p, g, R):                        # aero chest with side air intakes (Rare)
    torso_core(g, R)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for x in (0.72, 1.46) for (y, z) in ((3.96, -0.88), (3.96, 0.50), (5.20, 0.80), (5.72, 0.60), (5.72, -0.88))])
        g.b(D, sx * 1.00, sx * 1.44, 4.12, 4.80, 0.40, 0.68)                  # intake mouth
        g.b(G, sx * 1.04, sx * 1.40, 4.18, 4.74, 0.38, 0.40)
        g.hull(W, [(sx * x, y, z) for x in (0.98, 1.46) for (y, z) in ((4.80, 0.60), (4.80, 0.78), (4.88, 0.78))])
        g.hull(GM, [(sx * x, y, z) for x in (0.96, 1.46) for (y, z) in ((4.06, 0.40), (4.06, 0.70), (4.12, 0.72))])
    g.hull(B, [(x, y, z) for x in (-0.72, 0.72) for (y, z) in ((5.30, 0.76), (5.74, 0.60), (5.74, -0.88), (5.30, -0.88))])
    for sx in (-1, 1):                                                         # chevron stripe
        g.st(W, (sx * 0.06, 5.36, 0.72), (sx * 0.66, 5.66, 0.62), 0.10, 0.04)
    g.b(B, -1.10, 1.10, 3.84, 3.98, -0.88, 0.62)
    g.b(B, -0.40, 0.40, 2.64, 3.10, 0.60, 0.76)
    g.neon(True, 'F', 0.76, -0.24, 0.24, 2.84, 2.88, t=0.03)


def torso_heavy(p, g, R):                      # massive deep chest, layered abs, back stacks (Epic)
    torso_core(g, R)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for x in (0.72, 1.48) for (y, z) in ((3.94, -0.88), (3.94, 0.70), (4.60, 1.04), (5.74, 1.0), (5.74, -0.88))])
        g.hull(W, [(sx * x, y, z) for x in (0.80, 1.40) for (y, z) in ((4.70, 1.04), (5.64, 1.0), (5.64, 1.08), (4.78, 1.12))])
        g.b(A, sx * 0.86, sx * 1.34, 5.66, 5.72, 0.96, 1.06)
    g.vent('S', 1.48, -0.70, 0.40, 4.20, 5.40, 4, back=G, sym=True)
    g.b(B, -0.72, 0.72, 5.30, 5.76, -0.88, 0.98)
    g.b(GM, -0.62, 0.62, 5.76, 6.06, 0.30, 0.70)
    g.b(D, -0.50, 0.50, 5.80, 6.02, 0.70, 0.74)
    for i, y in enumerate((3.36, 3.58, 3.80)):
        g.b(B if i != 1 else W, -0.84, 0.84, y, y + 0.18, 0.45, 0.66 + 0.04 * i)
    g.neon(True, 'F', 0.66, -0.06, 0.06, 3.36, 3.96, t=0.12)
    g.b(B, -1.20, 1.20, 3.80, 3.96, -0.88, 0.72)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for x in (0.30, 1.12) for (y, z) in ((2.50, 0.84), (3.20, 0.70), (3.20, 0.84), (2.56, 0.98))])
        cyl(g, GM, (sx * 0.86, 6.0, -0.70), 0.15, 0.70, n=8)
        cyl(g, G, (sx * 0.86, 6.37, -0.70), 0.10, 0.04, n=8)


def torso_knight(p, g, R):                     # breastplate ridge, faulds skirt, gorget rings, gem (Epic)
    torso_core(g, R)
    side_poly(g, B, [(1.46, -0.88), (1.46, 0.40), (1.0, 0.86), (0.6, 0.98), (0.6, -0.88)], 3.94, 5.74)
    g.hull(B, [(x, y, z) for (x, z) in ((-0.74, -0.88), (0.74, -0.88), (0.74, 0.86), (0.0, 1.08), (-0.74, 0.86)) for y in (5.30, 5.76)])
    g.st(W, (0.0, 5.32, 1.09), (0.0, 5.74, 1.09), 0.08, 0.05)
    for sx in (-1, 1):
        g.st(W, (sx * 1.0, 5.72, 0.88), (sx * 1.0, 3.98, 0.88), 0.06, 0.04)
    for i in range(2):                                                         # gorget rings
        ringc(g, W if i == 0 else B, (0.0, 5.84 + i * 0.12, -0.10), 0.62 - i * 0.06, 0.84 - i * 0.06, 0.10, axis='y', n=8)
    g.b(D, -1.04, 1.04, 3.10, 3.28, -0.64, 0.64)
    g.b(GM, -0.16, 0.16, 3.06, 3.32, 0.62, 0.72)
    g.b(G, -0.08, 0.08, 3.12, 3.26, 0.72, 0.76)
    for i, x in enumerate((-0.70, -0.24, 0.24, 0.70)):                         # faulds
        prof_z(g, B, 0.60, 0.70 + 0.04 * (i % 2), [(x - 0.22, 3.08), (x + 0.22, 3.08), (x + 0.20, 2.56), (x - 0.20, 2.56)])
        g.b(W, x - 0.20, x + 0.20, 2.56, 2.62, 0.60, 0.74 + 0.04 * (i % 2))
    for sx in (-1, 1):
        prof_x(g, B, sx * 1.0, sx * 1.12, [(-0.40, 3.08), (0.40, 3.08), (0.36, 2.60), (-0.36, 2.60)])
    g.b(B, -0.84, 0.84, 3.36, 3.92, 0.45, 0.56)
    g.neon(True, 'F', 0.56, -0.70, 0.70, 3.62, 3.66, t=0.03)


def torso_vanguard(p, g, R):                   # Legendary: layered armour, collar fins, glow core frame
    torso_core(g, R)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for x in (0.72, 1.48) for (y, z) in ((3.94, -0.88), (3.94, 0.66), (4.70, 0.94), (5.74, 0.90), (5.74, -0.88))])
        g.hull(W, [(sx * x, y, z) for x in (0.80, 1.44) for (y, z) in ((4.80, 0.94), (5.66, 0.90), (5.66, 1.00), (4.90, 1.02))])
        g.hull(GM, [(sx * x, y, z) for x in (0.76, 1.40) for (y, z) in ((4.0, 0.68), (4.66, 0.94), (4.66, 1.00), (4.0, 0.76))])
        g.st(G, (sx * 0.84, 5.62, 1.02), (sx * 1.38, 4.92, 1.0), 0.05, 0.03)
        g.b(A, sx * 0.86, sx * 1.36, 4.70, 4.76, 0.92, 1.00)
        prof_x(g, B, sx * 0.94, sx * 1.10, [(-0.20, 5.70), (-0.66, 6.62), (-0.86, 6.52), (-0.70, 5.70)])
        prof_x(g, W, sx * 0.96, sx * 1.08, [(-0.60, 6.42), (-0.66, 6.62), (-0.86, 6.52), (-0.80, 6.36)])
        cyl(g, GM, (sx * 0.70, 5.96, -0.70), 0.13, 0.50, n=8)
        cyl(g, G, (sx * 0.70, 6.22, -0.70), 0.09, 0.04, n=8)
    g.vent('S', 1.48, -0.70, 0.30, 4.20, 5.40, 4, back=G, sym=True)
    g.hull(B, [(x, y, z) for (x, z) in ((-0.74, -0.88), (0.74, -0.88), (0.74, 0.86), (0.0, 1.04), (-0.74, 0.86)) for y in (5.30, 5.76)])
    g.b(G, -0.76, 0.76, 5.26, 5.30, 0.66, 0.80)
    g.b(G, 0.74, 0.78, 4.0, 5.30, 0.60, 0.72, sym=True)
    g.b(GM, -0.56, 0.56, 5.76, 6.04, 0.30, 0.66)
    for i, y in enumerate((3.36, 3.58, 3.80)):
        g.b(B if i != 1 else W, -0.80, 0.80, y, y + 0.18, 0.45, 0.64)
    g.b(G, -0.06, 0.06, 3.34, 3.98, 0.64, 0.68)
    g.b(B, -1.20, 1.20, 3.80, 3.96, -0.88, 0.74)
    g.b(D, -1.04, 1.04, 3.10, 3.28, -0.64, 0.64)
    g.b(W, -0.18, 0.18, 3.06, 3.32, 0.62, 0.72)
    g.b(G, -0.09, 0.09, 3.12, 3.26, 0.72, 0.76)
    for sx in (-1, 1):
        g.hull(B, [(sx * x, y, z) for x in (0.30, 1.12) for (y, z) in ((2.50, 0.84), (3.10, 0.70), (3.10, 0.84), (2.56, 0.98))])
        g.b(A, sx * 0.40, sx * 1.02, 2.56, 2.62, 0.90, 0.98)


# ==================================================================================================== HEAD (cpu)
def neck(g, R):
    g.b(D, -0.36, 0.36, 5.88, 6.14, -0.36, 0.36)


def eyes2(g, x, y, r, z, n=8, ring=None):
    for sx in (-1, 1):
        if ring: cyl(g, ring, (sx * x, y, z - 0.01), r + 0.06, 0.06, axis='z', n=n)
        cyl(g, E, (sx * x, y, z + 0.02), r, 0.06, axis='z', n=n)


def head_worker(p, g, R):                      # hard hat with brim + headlamp, ear muffs
    neck(g, R)
    g.b(W, -0.62, 0.62, 6.12, 7.04, -0.60, 0.58)
    g.b(D, -0.50, 0.50, 6.52, 6.82, 0.58, 0.64)
    g.b(E, -0.40, 0.40, 6.60, 6.74, 0.62, 0.68)
    for x in (-0.24, 0.0, 0.24):
        g.b(D, x - 0.05, x + 0.05, 6.18, 6.40, 0.58, 0.62, flat=True)
    g.b(B, -0.82, 0.82, 6.98, 7.08, -0.74, 0.96)                             # brim
    octcol(g, B, 0.0, 0.0, 0.70, 7.08, 7.36, rz=0.70, cut=0.34)
    octcone(g, B, 0.0, 0.0, 0.62, 0.36, 7.36, 7.62, cut=0.34)
    g.b(B, -0.10, 0.10, 7.36, 7.70, -0.60, 0.60)                              # ridge
    cyl(g, GM, (0.0, 7.22, 0.72), 0.16, 0.12, axis='z', n=8)                   # headlamp
    cyl(g, E, (0.0, 7.22, 0.79), 0.11, 0.04, axis='z', n=8)
    for sx in (-1, 1):
        cyl(g, D, (sx * 0.70, 6.62, 0.0), 0.28, 0.18, axis='x', n=8)


def head_retro(p, g, R):                       # TV box: screen face, round eyes, antenna ball, ear bolts
    neck(g, R)
    g.b(B, -0.72, 0.72, 6.14, 7.34, -0.62, 0.62)
    g.b(D, -0.56, 0.56, 6.30, 7.14, 0.62, 0.66)
    eyes2(g, 0.24, 6.86, 0.13, 0.66, ring=W)
    for i in range(4):
        x = -0.30 + i * 0.20
        g.b(W, x - 0.06, x + 0.06, 6.40, 6.52, 0.66, 0.70, flat=True)
    for sx in (-1, 1):
        cyl(g, W, (sx * 0.78, 6.74, 0.0), 0.18, 0.12, axis='x', n=8)
        cyl(g, D, (sx * 0.86, 6.74, 0.0), 0.08, 0.06, axis='x', n=6)
        for y in (6.24, 7.24):
            g.b(W, sx * 0.62 - 0.05, sx * 0.62 + 0.05, y - 0.05, y + 0.05, 0.62, 0.66, flat=True)
    g.st(D, (0.30, 7.34, 0.0), (0.48, 7.92, -0.10), 0.05, 0.05)
    ball(g, W, (0.48, 7.96, -0.10), 0.10, n=6)


def head_scout(p, g, R):                       # slim wedge, mono slit, swept sensor antennae
    neck(g, R)
    g.hull(B, [(sx * 0.46, y, z) for sx in (-1, 1) for (y, z) in ((6.12, -0.62), (6.12, 0.56), (7.10, 0.30), (7.40, -0.10), (7.30, -0.70))])
    g.hull(D, [(sx * 0.40, y, z) for sx in (-1, 1) for (y, z) in ((6.56, 0.50), (6.76, 0.42), (6.76, 0.52), (6.56, 0.60))])
    g.b(E, -0.32, 0.32, 6.62, 6.70, 0.50, 0.58)
    g.b(W, -0.30, 0.30, 6.14, 6.30, 0.50, 0.60)
    for sx in (-1, 1):
        cyl(g, D, (sx * 0.50, 6.72, -0.10), 0.14, 0.10, axis='x', n=6)
        g.st(D, (sx * 0.52, 6.80, -0.16), (sx * 0.70, 7.40, -0.70), 0.05, 0.05)
        g.b(W, sx * 0.70 - 0.05, sx * 0.70 + 0.05, 7.36, 7.46, -0.76, -0.64)


def head_tank(p, g, R):                        # wide flat turret, periscope, vision slit, hatch
    neck(g, R)
    g.hull(B, [(sx * x, y, z) for sx in (-1, 1) for (x, y, z) in ((0.84, 6.12, -0.66), (0.84, 6.12, 0.52), (0.84, 6.56, 0.70),
                                                                  (0.70, 6.94, 0.40), (0.70, 6.94, -0.66))])
    g.hull(D, [(sx * 0.64, y, z) for sx in (-1, 1) for (y, z) in ((6.48, 0.66), (6.58, 0.70), (6.62, 0.64), (6.52, 0.60))])
    g.b(E, -0.56, 0.56, 6.52, 6.60, 0.62, 0.70)
    cyl(g, W, (-0.30, 6.98, -0.20), 0.26, 0.08, n=8)
    g.b(W, 0.26, 0.46, 6.94, 7.26, -0.10, 0.10)                                # periscope
    g.b(D, 0.28, 0.44, 7.08, 7.20, 0.10, 0.12)
    for sx in (-1, 1):
        g.b(GM, sx * 0.84, sx * 0.94, 6.16, 6.60, -0.50, 0.40)
    g.b(D, -0.50, 0.50, 6.16, 6.30, 0.56, 0.60)


def head_sport(p, g, R):                       # racing helmet: rounded shell, rear spoiler, centre stripe
    neck(g, R)
    octcol(g, B, 0.0, -0.06, 0.68, 6.12, 7.10, rz=0.70, cut=0.36)
    octcone(g, B, 0.0, -0.06, 0.66, 0.40, 7.10, 7.44, cut=0.36)
    g.hull(D, [(sx * x, y, z) for sx in (-1, 1) for (x, z) in ((0.50, 0.66), (0.66, 0.30)) for y in (6.50, 6.92)])
    g.hull(E, [(sx * x, y, z) for sx in (-1, 1) for (x, z) in ((0.46, 0.70), (0.60, 0.36)) for y in (6.60, 6.82)])
    g.b(W, -0.08, 0.08, 7.10, 7.48, -0.74, 0.60)
    g.b(W, -0.08, 0.08, 6.94, 7.10, 0.60, 0.68)
    prof_x(g, B, -0.06, 0.06, [(-0.60, 7.30), (-0.76, 6.90), (-1.06, 7.40), (-0.96, 7.50)])
    g.b(W, -0.40, 0.40, 7.40, 7.48, -1.04, -0.86)
    g.vent('F', 0.62, -0.26, 0.26, 6.16, 6.40, 2)


def head_lab(p, g, R):                         # brain cage: glowing brain in a white bar cage, camera eye
    neck(g, R)
    g.b(B, -0.62, 0.62, 6.12, 6.80, -0.58, 0.58)
    cyl(g, D, (0.0, 6.48, 0.62), 0.20, 0.12, axis='z', n=8)
    cyl(g, E, (0.0, 6.48, 0.68), 0.13, 0.04, axis='z', n=8)
    cyl(g, W, (0.30, 6.30, 0.60), 0.07, 0.06, axis='z', n=6)
    ringc(g, W, (0.0, 6.84, 0.0), 0.54, 0.66, 0.08, axis='y', n=8)
    ball(g, E, (0.0, 7.12, 0.0), (0.46, 0.34, 0.46))
    for i in range(4):
        a = PI / 4 + i * PI / 2
        x, z = 0.58 * math.cos(a), 0.58 * math.sin(a)
        g.st(W, (x, 6.86, z), (x * 0.5, 7.46, z * 0.5), 0.07, 0.07)
    octcone(g, W, 0.0, 0.0, 0.30, 0.12, 7.42, 7.56, cut=0.3)
    for sx in (-1, 1):
        g.b(A, sx * 0.62, sx * 0.70, 6.30, 6.60, -0.20, 0.20)


def head_military(p, g, R):                    # angular helmet, T-visor, cheek plates
    neck(g, R)
    g.hull(B, [(sx * x, y, z) for sx in (-1, 1) for (x, y, z) in ((0.56, 6.12, -0.60), (0.40, 6.12, 0.64), (0.66, 6.70, 0.62),
                                                                  (0.66, 7.20, 0.40), (0.50, 7.40, -0.10), (0.62, 7.10, -0.66))])
    g.b(D, -0.46, 0.46, 6.80, 6.94, 0.50, 0.66)
    g.b(D, -0.10, 0.10, 6.40, 6.94, 0.56, 0.68)
    g.b(E, -0.40, 0.40, 6.84, 6.90, 0.62, 0.68)
    g.b(E, -0.04, 0.04, 6.46, 6.90, 0.64, 0.70)
    for sx in (-1, 1):
        g.hull(GM, [(sx * x, y, z) for (x, y, z) in ((0.62, 6.20, 0.30), (0.70, 6.70, 0.40), (0.70, 6.70, -0.30), (0.62, 6.20, -0.40),
                                                     (0.72, 6.30, 0.20), (0.76, 6.60, 0.10))])
    g.b(W, 0.20, 0.50, 7.14, 7.20, 0.30, 0.42)
    g.st(D, (-0.40, 7.20, -0.40), (-0.50, 7.80, -0.60), 0.05, 0.05)


def head_scifi(p, g, R):                       # cyclops: single big eye in a ring, swept fins (Rare)
    neck(g, R)
    octcol(g, B, 0.0, -0.04, 0.68, 6.12, 7.20, rz=0.66, cut=0.40)
    octcone(g, B, 0.0, -0.04, 0.64, 0.30, 7.20, 7.50, cut=0.40)
    ringc(g, W, (0.0, 6.72, 0.62), 0.24, 0.36, 0.10, axis='z', n=10)
    cyl(g, D, (0.0, 6.72, 0.60), 0.26, 0.06, axis='z', n=10)
    cyl(g, E, (0.0, 6.72, 0.64), 0.20, 0.06, axis='z', n=10)
    for sx in (-1, 1):
        prof_x(g, B, sx * 0.62, sx * 0.72, [(0.10, 6.50), (-0.30, 7.10), (-0.80, 7.70), (-0.60, 6.60)])
        g.st(G, (sx * 0.73, 6.66, -0.05), (sx * 0.73, 7.30, -0.62), 0.04, 0.03, up=(1, 0, 0))
    g.st(G, (0.0, 7.48, 0.10), (0.0, 7.40, -0.40), 0.06, 0.03, up=(0, 1, 0))
    g.b(W, -0.30, 0.30, 6.16, 6.30, 0.56, 0.64)


def head_insect(p, g, R):                      # compound eyes, mandibles, antennae (Rare)
    neck(g, R)
    g.hull(B, [(sx * x, y, z) for sx in (-1, 1) for (x, y, z) in ((0.50, 6.12, -0.56), (0.40, 6.12, 0.50), (0.60, 6.60, 0.56),
                                                                  (0.56, 7.10, 0.20), (0.36, 7.30, -0.30), (0.56, 6.90, -0.66))])
    for sx in (-1, 1):
        ball(g, E, (sx * 0.48, 6.78, 0.40), (0.24, 0.30, 0.24), n=6)
        g.taper(GM, (sx * 0.24, 6.26, 0.50), (sx * 0.06, 6.02, 0.92), 0.16, 0.14, 0.04, 0.04, up=(0, 1, 0))
        g.st(D, (sx * 0.18, 7.20, 0.20), (sx * 0.36, 7.70, 0.40), 0.05, 0.05)
        g.st(D, (sx * 0.36, 7.70, 0.40), (sx * 0.60, 7.90, 0.10), 0.05, 0.05)
        g.b(B, sx * 0.60 - 0.06, sx * 0.60 + 0.06, 7.86, 7.98, 0.04, 0.16)
    for i in range(3):
        g.b(W, -0.30, 0.30, 7.0 - i * 0.02, 7.04 - i * 0.02, -0.66 + i * 0.22, -0.56 + i * 0.22) if False else None
    g.st(W, (0.0, 7.30, -0.20), (0.0, 6.70, 0.56), 0.10, 0.05)
    g.b(G, -0.20, 0.20, 6.18, 6.24, 0.40, 0.48)


def head_jet(p, g, R):                         # pilot helmet, wrap visor, oxygen mask + hoses, swept fins (Rare)
    neck(g, R)
    octcol(g, B, 0.0, -0.06, 0.68, 6.30, 7.16, rz=0.68, cut=0.36)
    octcone(g, B, 0.0, -0.06, 0.66, 0.36, 7.16, 7.46, cut=0.36)
    g.b(B, -0.56, 0.56, 6.12, 6.30, -0.60, 0.40)
    g.hull(D, [(sx * x, y, z) for sx in (-1, 1) for (x, z) in ((0.46, 0.68), (0.66, 0.30), (0.62, 0.0)) for y in (6.62, 7.0)])
    g.hull(E, [(sx * x, y, z) for sx in (-1, 1) for (x, z) in ((0.42, 0.72), (0.62, 0.34)) for y in (6.72, 6.84)])
    g.taper(W, (0.0, 6.40, 0.40), (0.0, 6.32, 0.86), 0.50, 0.40, 0.30, 0.26, up=(0, 1, 0))
    cyl(g, D, (0.0, 6.32, 0.88), 0.10, 0.06, axis='z', n=6)
    for sx in (-1, 1):
        g.cable([(sx * 0.18, 6.30, 0.70), (sx * 0.50, 6.20, 0.50), (sx * 0.66, 6.30, 0.10)], sz=0.08)
    prof_x(g, B, -0.04, 0.04, [(0.0, 7.40), (-0.70, 7.30), (-0.96, 7.86), (-0.60, 7.80)])
    g.b(W, -0.05, 0.05, 7.78, 7.88, -0.96, -0.62)
    g.neon(True, 'K', -0.74, -0.30, 0.30, 6.80, 6.84, t=0.03)
    g.b(W, -0.68, 0.68, 7.00, 7.06, -0.70, 0.40)


def head_heavy(p, g, R):                       # bucket head: thick armour, slit eyes, cheek grilles (Epic)
    neck(g, R)
    g.b(GM, -0.70, 0.70, 5.96, 6.20, -0.62, 0.62)
    g.b(B, -0.80, 0.80, 6.16, 7.36, -0.72, 0.66)
    g.b(B, -0.70, 0.70, 7.36, 7.52, -0.62, 0.56)
    g.b(GM, -0.66, 0.66, 6.40, 7.10, 0.66, 0.76)
    g.b(D, -0.54, 0.54, 6.82, 6.94, 0.76, 0.78)
    g.b(E, -0.50, 0.50, 6.84, 6.92, 0.76, 0.80)
    for sx in (-1, 1):
        g.vent('F', 0.76, sx * 0.38 - 0.18, sx * 0.38 + 0.18, 6.44, 6.74, 3, back=G)
        g.b(W, sx * 0.80, sx * 0.88, 6.30, 7.20, -0.50, 0.40)
        cyl(g, D, (sx * 0.90, 6.90, 0.0), 0.10, 0.06, axis='x', n=6)
    g.b(W, -0.14, 0.14, 7.52, 7.70, -0.50, 0.40)
    g.b(G, -0.04, 0.04, 7.70, 7.74, -0.40, 0.30)
    g.vent('K', -0.72, -0.44, 0.44, 6.40, 7.10, 3, back=G)


def head_knight(p, g, R):                      # great helm: cross slit, crown ring, plume crest (Epic)
    neck(g, R)
    octcol(g, B, 0.0, 0.0, 0.68, 6.12, 7.30, rz=0.68, cut=0.30)
    octcone(g, B, 0.0, 0.0, 0.66, 0.44, 7.30, 7.50, cut=0.30)
    g.b(D, -0.50, 0.50, 6.80, 6.92, 0.60, 0.70)
    g.b(D, -0.07, 0.07, 6.30, 7.10, 0.62, 0.70)
    g.b(E, -0.46, 0.46, 6.83, 6.89, 0.66, 0.72)
    for sx in (-1, 1):
        for y in (6.40, 6.56):
            g.b(W, sx * 0.24 - 0.04, sx * 0.24 + 0.04, y - 0.04, y + 0.04, 0.64, 0.70, flat=True)
    ringc(g, W, (0.0, 7.26, 0.0), 0.66, 0.74, 0.10, axis='y', n=8)
    g.b(G, -0.08, 0.08, 7.08, 7.20, 0.66, 0.72)
    for i in range(5):                                                         # plume crest front -> back
        z = 0.36 - i * 0.24; h = 8.12 - abs(i - 1.2) * 0.14
        g.b(W if i % 2 else B, -0.09, 0.09, 7.40, h, z - 0.12, z + 0.12)
    g.b(B, -0.09, 0.09, 7.70, 7.90, -0.96, -0.70)
    g.b(A, -0.10, 0.10, 7.40, 7.48, -0.70, 0.44)


def head_vanguard(p, g, R):                    # Legendary: V-crest, face mask, sharp twin eyes, ear fins, halo light
    neck(g, R)
    g.hull(B, [(sx * x, y, z) for sx in (-1, 1) for (x, y, z) in ((0.56, 6.12, -0.60), (0.46, 6.12, 0.58), (0.66, 6.70, 0.60),
                                                                  (0.62, 7.24, 0.40), (0.44, 7.44, -0.10), (0.62, 7.20, -0.66))])
    g.hull(W, [(sx * x, y, z) for sx in (-1, 1) for (x, y, z) in ((0.36, 6.12, 0.60), (0.48, 6.56, 0.64), (0.10, 6.62, 0.70))] + [(0.0, 6.10, 0.74)])
    for sx in (-1, 1):
        g.hull(E, [(sx * x, y, 0.66) for (x, y) in ((0.10, 6.78), (0.50, 6.88), (0.46, 6.76))] + [(sx * x, y, 0.70) for (x, y) in ((0.10, 6.78), (0.50, 6.88), (0.46, 6.76))])
        g.hull(D, [(sx * x, y, 0.62) for (x, y) in ((0.06, 6.72), (0.56, 6.94), (0.52, 6.70))] + [(sx * x, y, 0.66) for (x, y) in ((0.06, 6.72), (0.56, 6.94), (0.52, 6.70))])
        prof_z(g, W, 0.62, 0.70, [(sx * 0.06, 7.0), (sx * 0.18, 7.0), (sx * 0.86, 7.90), (sx * 0.74, 7.96)])          # V crest
        prof_z(g, A, 0.64, 0.68, [(sx * 0.70, 7.80), (sx * 0.86, 7.90), (sx * 0.74, 7.96)])
        prof_x(g, B, sx * 0.62, sx * 0.72, [(0.10, 6.60), (-0.40, 6.90), (-0.90, 7.50), (-0.60, 6.40)])
        g.st(G, (sx * 0.73, 6.60, -0.10), (sx * 0.73, 7.10, -0.66), 0.04, 0.03, up=(1, 0, 0))
    cyl(g, GM, (0.0, 7.0, 0.66), 0.14, 0.10, axis='z', n=6)
    cyl(g, G, (0.0, 7.0, 0.72), 0.08, 0.04, axis='z', n=6)
    ringc(g, G, (0.0, 7.0, -0.74), 0.50, 0.56, 0.04, axis='z', n=10)
    g.b(GM, -0.08, 0.08, 7.20, 7.56, -0.60, 0.20)


# ==================================================================================================== ARMS (ram)
def shoulder(g, R):
    g.b(D, 1.48, 2.42, 5.08, 5.86, -0.48, 0.48)


def fist_block(g, R, shell=B, knuckle=W, palm=D, x0=1.42, x1=2.74, z=0.60, y0=1.86):
    g.b(palm, x0, x1, 2.36, 2.72, -z, z)
    g.b(palm, x0, x1, y0 + 0.04, 2.40, -z, -0.08)
    n = 4; w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w
        g.b(shell, a + 0.01, a + w - 0.02, y0, 2.40, -0.10, z + 0.02)
        g.b(knuckle, a + 0.03, a + w - 0.04, 2.18, 2.40, z + 0.02, z + 0.10)
    g.b(shell, x0 - 0.12, x0 + 0.02, 2.02, 2.52, -0.02, 0.46)


def arm_worker(p, g, R):                       # chunky work arm, hazard band, big knuckles
    shoulder(g, R)
    g.b(B, 1.58, 2.40, 4.22, 5.08, -0.44, 0.44)
    g.b(D, 1.62, 2.36, 3.94, 4.24, -0.40, 0.40)
    g.b(W, 1.80, 2.18, 3.90, 4.30, -0.62, -0.40)
    g.b(B, 1.42, 2.78, 2.82, 3.96, -0.62, 0.62)
    g.hazard('S', 2.78, -0.50, 0.50, 3.30, 3.56, 4, k1=Y, k2=D)
    g.b(W, 1.40, 2.80, 2.72, 2.86, -0.64, 0.64)
    g.rivets(W, 'F', 0.62, 1.60, 2.60, 3.80, 3, sz=0.08)
    fist_block(g, R)


def arm_retro(p, g, R):                        # tube arm with ring bands and a pincer claw
    shoulder(g, R)
    cyl(g, B, (2.0, 4.62, 0.0), 0.36, 0.92, n=10)
    ringc(g, W, (2.0, 4.70, 0.0), 0.34, 0.40, 0.08, axis='y', n=10)
    ball(g, D, (2.0, 4.08, 0.0), 0.32)
    cyl(g, B, (2.0, 3.34, 0.0), 0.42, 1.0, n=10)
    for y in (3.06, 3.62):
        ringc(g, W, (2.0, y, 0.0), 0.40, 0.46, 0.08, axis='y', n=10)
    cyl(g, D, (2.0, 2.74, 0.0), 0.30, 0.16, n=8)
    cyl(g, W, (2.0, 2.58, 0.0), 0.12, 0.20, axis='x', n=6) if False else None
    for sz in (-1, 1):
        z0, z1 = sorted((sz * 0.16, sz * 0.34))
        g.b(W, 1.82, 2.18, 2.06, 2.68, z0, z1)
        z2, z3 = sorted((sz * 0.06, sz * 0.34))
        g.b(W, 1.82, 2.18, 1.88, 2.06, z2, z3)
    cyl(g, GM, (2.0, 2.56, 0.0), 0.14, 0.76, axis='z', n=6)


def arm_scout(p, g, R):                        # slim arm, three-finger hand
    shoulder(g, R)
    octcol(g, B, 2.0, 0.0, 0.28, 4.20, 5.08)
    ball(g, D, (2.0, 4.04, 0.0), 0.24)
    octcol(g, B, 2.02, 0.0, 0.30, 2.84, 3.92)
    g.b(W, 2.24, 2.36, 3.10, 3.80, -0.20, 0.20)
    g.b(D, 1.70, 2.34, 2.40, 2.84, -0.28, 0.28)
    for k in range(3):
        x = 1.76 + k * 0.20
        g.b(B, x, x + 0.14, 1.90, 2.42, 0.06, 0.26)
    g.b(B, 1.62, 1.74, 2.04, 2.50, -0.20, 0.10)


def arm_tank(p, g, R):                         # arm cannon instead of a hand
    shoulder(g, R)
    g.b(B, 1.60, 2.38, 4.24, 5.08, -0.42, 0.42)
    g.b(D, 1.62, 2.36, 3.94, 4.24, -0.40, 0.40)
    g.b(B, 1.48, 2.66, 2.80, 3.96, -0.56, 0.56)
    g.b(W, 1.46, 2.68, 3.50, 3.62, -0.58, 0.58)
    cyl(g, GM, (2.06, 2.34, 0.0), 0.28, 1.0, n=10)
    ringc(g, D, (2.06, 1.92, 0.0), 0.20, 0.34, 0.14, axis='y', n=10)
    cyl(g, D, (2.06, 1.86, 0.0), 0.20, 0.03, n=10)
    ringc(g, W, (2.06, 2.62, 0.0), 0.28, 0.34, 0.08, axis='y', n=10)
    g.b(D, 2.56, 2.70, 2.90, 3.40, -0.12, 0.12)


def arm_sport(p, g, R):                        # slim tapered arm, striped glove
    shoulder(g, R)
    fr(g, B, 2.0, 0.0, 5.08, 0.38, 0.40, 4.20, 0.32, 0.34)
    g.b(D, 1.70, 2.30, 3.96, 4.22, -0.32, 0.32)
    g.b(W, 1.86, 2.14, 3.92, 4.26, -0.48, -0.32)
    fr(g, B, 2.06, 0.0, 3.96, 0.44, 0.46, 2.84, 0.58, 0.56)
    g.st(W, (2.50, 3.90, 0.0), (2.64, 2.90, 0.0), 0.08, 0.30, up=(1, 0, 0)) if False else None
    g.hull(W, [(x, y, z) for z in (-0.12, 0.12) for (x, y) in ((2.48, 3.92), (2.53, 3.92), (2.67, 2.90), (2.62, 2.90))])
    g.b(D, 1.48, 2.66, 2.74, 2.86, -0.58, 0.58)
    fist_block(g, R, x0=1.50, x1=2.66, z=0.54)
    g.b(W, 1.50, 2.66, 2.40, 2.48, -0.56, 0.58)


def arm_lab(p, g, R):                          # exposed frame, pistons, three-claw manipulator
    shoulder(g, R)
    for z in (-0.30, 0.20):
        g.b(D, 1.80, 2.20, 4.10, 5.08, z, z + 0.10)
    g.piston((2.0, 5.0, 0.40), (2.0, 4.10, 0.44), 0.14, rk=W, ck=A)
    g.b(B, 1.68, 2.32, 4.40, 4.90, -0.40, -0.10)
    cyl(g, GM, (2.0, 4.02, 0.0), 0.28, 0.86, axis='z', n=8)
    cyl(g, A, (2.0, 4.02, 0.0), 0.12, 0.92, axis='z', n=6)
    g.b(B, 1.56, 2.50, 3.0, 3.80, 0.18, 0.40)
    for x in (1.60, 2.36):
        g.b(D, x, x + 0.10, 2.86, 3.90, -0.30, 0.20)
    g.piston((2.0, 3.86, -0.32), (2.0, 2.94, -0.34), 0.14, rk=W, ck=A)
    g.cable([(2.46, 4.90, -0.20), (2.56, 4.0, -0.30), (2.52, 3.0, -0.30)], sz=0.09)
    cyl(g, GM, (2.0, 2.74, 0.0), 0.34, 0.20, n=8)
    for i in range(3):
        a = PI / 2 + i * 2 * PI / 3
        x, z = 2.0 + 0.24 * math.cos(a), 0.24 * math.sin(a)
        g.taper(W, (x, 2.64, z), (2.0 + 0.30 * math.cos(a), 1.92, 0.30 * math.sin(a)), 0.14, 0.14, 0.05, 0.05, up=(0, 0, 1))


def arm_military(p, g, R):                     # forearm shield plate, angular pad
    shoulder(g, R)
    g.b(B, 1.60, 2.36, 4.24, 5.08, -0.42, 0.42)
    prof_z(g, GM, -0.44, 0.44, [(2.36, 4.30), (2.36, 5.0), (2.52, 4.92), (2.52, 4.40)])
    g.b(D, 1.62, 2.36, 3.94, 4.24, -0.40, 0.40)
    g.b(B, 1.46, 2.70, 2.84, 3.96, -0.58, 0.58)
    prof_x(g, GM, 2.70, 2.84, [(-0.60, 2.70), (0.78, 2.84), (0.62, 4.06), (-0.66, 4.10)])
    g.b(W, 2.84, 2.88, 3.36, 3.48, -0.40, 0.50)
    g.b(A, 2.84, 2.88, 3.70, 3.90, -0.10, 0.10)
    g.b(D, 1.46, 2.70, 2.72, 2.86, -0.60, 0.60)
    fist_block(g, R, knuckle=GM)


def arm_scifi(p, g, R):                        # smooth arm with swept blade fin and glow (Rare)
    shoulder(g, R)
    g.neon(True, 'S', 2.42, -0.30, 0.30, 5.20, 5.74, t=0.04)
    octcol(g, B, 2.0, 0.0, 0.36, 4.20, 5.08, cut=0.40)
    ball(g, GM, (2.0, 4.04, 0.0), 0.28)
    ringc(g, G, (2.0, 4.04, 0.0), 0.28, 0.32, 0.06, axis='x', n=8)
    octcol(g, B, 2.06, 0.0, 0.52, 2.84, 3.94, rz=0.54, cut=0.40)
    prof_z(g, B, -0.05, 0.05, [(2.50, 2.90), (2.56, 3.80), (2.98, 4.70), (2.84, 4.74), (2.48, 3.90)])
    g.hull(W, [(x, y, z) for z in (-0.06, 0.06) for (x, y) in ((2.94, 4.66), (2.98, 4.70), (2.84, 4.74), (2.82, 4.70))])
    g.st(G, (2.58, 3.0, 0.0), (2.62, 3.80, 0.0), 0.04, 0.12, up=(1, 0, 0))
    g.b(D, 1.52, 2.60, 2.72, 2.86, -0.52, 0.52)
    g.b(G, 1.50, 2.62, 2.76, 2.82, -0.54, 0.54)
    fist_block(g, R, x0=1.52, x1=2.60, z=0.52, knuckle=W)


def arm_insect(p, g, R):                       # segmented limb with a big pincer (Rare)
    shoulder(g, R)
    octax(g, B, (2.0, 5.06, 0.0), (2.0, 4.18, 0.10), 0.36, 0.30)
    ball(g, D, (2.0, 4.06, 0.10), 0.28)
    g.spike(GM, (2.0, 4.10, -0.16), (2.0, 4.30, -0.60), 0.20, 0.16, up=(1, 0, 0))
    for i in range(3):
        y = 3.84 - i * 0.34
        octcol(g, B, 2.04, 0.04, 0.46 - i * 0.04, y - 0.28, y)
        octcol(g, W if i == 1 else D, 2.04, 0.04, 0.42 - i * 0.04, y - 0.34, y - 0.28)
    g.b(G, 2.40, 2.44, 3.20, 3.50, -0.08, 0.08)
    horn_pts = [(2.20, 2.74, 0.10), (2.40, 2.30, 0.30), (2.30, 1.90, 0.50)]
    for a, b in zip(horn_pts[:-1], horn_pts[1:]):
        octax(g, GM, a, b, 0.16, 0.12)
    for a, b in (((1.86, 2.74, 0.10), (1.70, 2.30, 0.30)), ((1.70, 2.30, 0.30), (1.82, 1.90, 0.50))):
        octax(g, GM, a, b, 0.14, 0.10)
    g.b(D, 1.80, 2.30, 2.60, 2.86, -0.20, 0.30)


def arm_jet(p, g, R):                          # forearm thrusters pointing back (Rare)
    shoulder(g, R)
    fr(g, B, 2.0, 0.0, 5.08, 0.40, 0.42, 4.22, 0.36, 0.38)
    g.b(W, 2.34, 2.42, 4.40, 4.90, -0.20, 0.20)
    g.b(D, 1.64, 2.36, 3.94, 4.24, -0.38, 0.38)
    fr(g, B, 2.08, 0.0, 3.96, 0.56, 0.56, 2.84, 0.62, 0.60)
    for x in (1.76, 2.40):
        cyl(g, GM, (x, 3.50, -0.76), 0.20, 0.40, axis='z', n=8, r2=0.16)
        ringc(g, D, (x, 3.50, -0.98), 0.14, 0.22, 0.06, axis='z', n=8)
        cyl(g, G, (x, 3.50, -0.96), 0.14, 0.03, axis='z', n=8)
    g.st(W, (2.08, 3.90, 0.58), (2.08, 2.90, 0.62), 0.30, 0.04)
    g.neon(True, 'S', 2.70, -0.40, 0.40, 3.30, 3.34, t=0.03)
    g.b(D, 1.44, 2.72, 2.72, 2.86, -0.62, 0.62)
    fist_block(g, R)


def arm_heavy(p, g, R):                        # giant gauntlet + giant fist (Epic)
    shoulder(g, R)
    g.b(B, 1.56, 2.44, 4.20, 5.08, -0.46, 0.46)
    g.b(W, 2.44, 2.52, 4.36, 4.94, -0.30, 0.30)
    g.b(GM, 1.60, 2.40, 3.88, 4.26, -0.46, 0.46)
    g.b(B, 1.36, 2.92, 2.76, 3.98, -0.72, 0.72)
    g.panel('F', 0.72, 1.48, 2.80, 2.88, 3.86, fk=D, ik=W, d=0.06, rk=A, glow=(0.5, 0.12))
    g.vent('S', 2.92, -0.56, 0.56, 2.90, 3.84, 4, back=G)
    g.piston((2.80, 4.90, -0.56), (2.80, 3.40, -0.70), 0.16, rk=W, ck=A)
    g.b(D, 1.34, 2.94, 2.66, 2.78, -0.74, 0.74)
    g.b(D, 1.34, 2.94, 2.30, 2.70, -0.74, 0.74)
    g.b(D, 1.34, 2.94, 1.86, 2.34, -0.74, -0.10)
    for i in range(4):
        x0 = 1.36 + i * 0.395
        g.b(B, x0, x0 + 0.36, 1.80, 2.40, -0.12, 0.74)
        g.b(GM, x0 + 0.03, x0 + 0.33, 2.12, 2.42, 0.74, 0.86)
        g.b(G, x0 + 0.10, x0 + 0.26, 2.24, 2.28, 0.86, 0.88)
    g.b(B, 1.20, 1.36, 1.98, 2.56, -0.02, 0.52)


def arm_knight(p, g, R):                       # plate gauntlet: rerebrace bands, couter, ridged vambrace (Epic)
    shoulder(g, R)
    cyl(g, B, (2.0, 4.66, 0.0), 0.40, 0.84, n=8)
    for y in (4.40, 4.66, 4.92):
        ringc(g, W, (2.0, y, 0.0), 0.38, 0.44, 0.05, axis='y', n=8)
    cyl(g, GM, (2.0, 4.06, 0.0), 0.30, 0.80, axis='x', n=8)
    g.hull(B, [(x, y, -0.36) for x in (1.70, 2.30) for y in (3.86, 4.26)] + [(2.0, 4.06, -0.84)])
    g.b(G, 1.96, 2.04, 4.02, 4.10, -0.66, -0.58)
    g.hull(B, [(x, y, z) for y in (2.86, 3.90) for (x, z) in ((1.48, -0.56), (1.48, 0.56), (2.56, 0.56), (2.86, 0.0), (2.56, -0.56))])
    g.st(W, (2.87, 3.86, 0.0), (2.87, 2.90, 0.0), 0.08, 0.06, up=(1, 0, 0))
    prof_y_cuff = [(1.40, -0.66), (1.40, 0.66), (2.66, 0.66), (2.94, 0.0), (2.66, -0.66)]
    g.hull(W, [(x, y, z) for (x, z) in prof_y_cuff for y in (2.66, 2.86)])
    fist_block(g, R, knuckle=GM)
    for i in range(4):
        x = 1.43 + i * 0.33 + 0.14
        g.spike(GM, (x, 2.30, 0.70), (x, 2.30, 0.92), 0.12, 0.12, up=(0, 1, 0))


def arm_vanguard(p, g, R):                     # Legendary: energy gauntlet with glow coils, talon fist, elbow fin
    shoulder(g, R)
    g.neon(True, 'S', 2.42, -0.30, 0.30, 5.20, 5.74, t=0.04)
    fr(g, B, 2.0, 0.0, 5.08, 0.42, 0.44, 4.24, 0.36, 0.38)
    prof_z(g, W, -0.30, 0.30, [(2.38, 4.40), (2.38, 4.98), (2.52, 4.90), (2.52, 4.50)])
    g.b(A, 2.52, 2.56, 4.56, 4.84, -0.16, 0.16)
    ball(g, GM, (2.0, 4.06, 0.0), 0.30)
    prof_x(g, B, 1.96, 2.04, [(-0.30, 4.0), (-0.40, 4.30), (-1.0, 4.70), (-0.80, 4.10)])
    fr(g, B, 2.08, 0.0, 3.96, 0.56, 0.58, 2.84, 0.66, 0.66)
    for y in (3.10, 3.42, 3.74):
        ringc(g, G, (2.08, y, 0.0), 0.56, 0.66, 0.06, axis='y', n=8)
    prof_x(g, W, 2.66, 2.80, [(-0.50, 2.90), (0.50, 2.90), (0.40, 3.90), (-0.40, 3.90)])
    g.b(GM, 2.80, 2.86, 3.20, 3.60, -0.20, 0.20)
    ringc(g, G, (2.08, 2.78, 0.0), 0.54, 0.70, 0.08, axis='y', n=8)
    g.b(D, 1.42, 2.74, 2.36, 2.72, -0.60, 0.60)
    g.b(D, 1.42, 2.74, 1.96, 2.40, -0.60, -0.08)
    for i in range(4):
        x = 1.43 + i * 0.33
        g.b(B, x, x + 0.30, 2.02, 2.40, -0.10, 0.62)
        g.taper(GM, (x + 0.15, 2.10, 0.50), (x + 0.15, 1.84, 0.80), 0.24, 0.20, 0.06, 0.06, up=(0, 0, 1))
        g.b(G, x + 0.06, x + 0.24, 2.27, 2.31, 0.62, 0.64)
    g.b(B, 1.28, 1.44, 2.02, 2.52, -0.02, 0.46)


# ==================================================================================================== dispatch
STYLE = {
    # legs (gpu)
    'gpu_common': leg_worker, 'gpu_compact_common': leg_scout, 'gpu_blower_common': leg_retro, 'gpu_dual_common': leg_tank,
    'gpu_uncommon': leg_sport, 'gpu_blower_uncommon': leg_lab, 'gpu_dual_uncommon': leg_military,
    'gpu_rare': leg_scifi, 'gpu_blower_rare': leg_insect, 'gpu_dual_rare': leg_jet,
    'gpu_epic': leg_heavy, 'gpu_dual_epic': leg_knight, 'gpu_legendary': leg_vanguard,
    # torso (motherboard)
    'motherboard_common': torso_worker, 'motherboard_compact_common': torso_retro, 'motherboard_mini_common': torso_scout,
    'motherboard_extended_common': torso_tank,
    'motherboard_uncommon': torso_sport, 'motherboard_compact_uncommon': torso_lab, 'motherboard_extended_uncommon': torso_military,
    'motherboard_rare': torso_scifi, 'motherboard_compact_rare': torso_insect, 'motherboard_extended_rare': torso_jet,
    'motherboard_epic': torso_heavy, 'motherboard_extended_epic': torso_knight, 'motherboard_legendary': torso_vanguard,
    # head (cpu)
    'cpu_common': head_worker, 'cpu_apu_common': head_retro, 'cpu_oem_common': head_scout, 'cpu_pga_common': head_tank,
    'cpu_uncommon': head_sport, 'cpu_apu_uncommon': head_lab, 'cpu_pga_uncommon': head_military,
    'cpu_rare': head_scifi, 'cpu_apu_rare': head_insect, 'cpu_pga_rare': head_jet,
    'cpu_epic': head_heavy, 'cpu_apu_epic': head_knight, 'cpu_legendary': head_vanguard,
    # arms (ram)
    'ram_common': arm_worker, 'ram_low_common': arm_retro, 'ram_sodimm_common': arm_scout, 'ram_tall_common': arm_tank,
    'ram_uncommon': arm_sport, 'ram_low_uncommon': arm_lab, 'ram_tall_uncommon': arm_military,
    'ram_rare': arm_scifi, 'ram_low_rare': arm_insect, 'ram_tall_rare': arm_jet,
    'ram_epic': arm_heavy, 'ram_tall_epic': arm_knight, 'ram_legendary': arm_vanguard,
}
