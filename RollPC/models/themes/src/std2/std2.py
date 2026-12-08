# STD2 — "Standard Issue" non-themed line, part 2: shoulders (storage), reactor (psu), wings (cooling), cores (cases).
# Clean factory mech parts in the v6 brick style. One silhouette family per FORMAT, escalation by rarity rank 0..4:
#   0 Common   plain shell + dark trim
#   1 Uncommon + accent trim, status LED
#   2 Rare     + glow lines/rings, extra panel
#   3 Epic     + bigger, extra layer, more glow
#   4 Legendary+ crest / extra hardware, strongest glow
# Palette is neutral (light steel + gunmetal + graphite) so it mixes with every theme; colour comes from Accent
# (rarity tint at runtime) and Glow (core energy).
import math
import base
from base import D, A, G
from tlib import *
from kitb import octcol, disc, octax
from w5nlib import cyl, ringc, ball, rbox, _map

THEME = {
    'name': 'generic', 'core': 'mixed',
    'colors': {'Body': (0.80, 0.82, 0.85), 'Body2': (0.40, 0.43, 0.48), 'Body3': (0.93, 0.68, 0.16),
               'Dark': (0.13, 0.14, 0.16), 'Ring1': (0.80, 0.82, 0.85), 'Ring2': (0.40, 0.43, 0.48)},
}
B, M, Y = 'Body', 'Body2', 'Body3'     # light steel, gunmetal, safety yellow (tiny tabs only)
PI = math.pi


class RS(Rar):
    """rarity for the generic line: rank 0..4 -> tier 0..3 (legendary = tier 3 + .leg)"""
    def __init__(self, rank):
        super().__init__(rank)
        self.t = min(3, rank)
        self.leg = rank >= 4


# ------------------------------------------------------------------ shared hardware
def fan(g, R, c, r, axis='z', s=-1, nb=7, frame=None, glow_at=2, grille=True, ft=0.10):
    """axial fan facing s*axis. frame: kind of a square frame plate (None = round only)"""
    i = 'xyz'.index(axis)
    def C(o):
        q = list(c); q[i] += o * s; return tuple(q)
    if frame:
        h = [r + 0.10] * 3; h[i] = ft / 2
        g.ob(frame, C(ft / 2), tuple(h))
        for (u, v) in ((1, 1), (1, -1), (-1, 1), (-1, -1)):                    # corner screws
            g.hull(A, [_map(axis, C(ft), u * (r + 0.02) + du, v * (r + 0.02) + dv, w * s)
                       for du in (-0.05, 0.05) for dv in (-0.05, 0.05) for w in (0.0, 0.03)])
    o = ft if frame else 0.0
    cyl(g, D, C(o + 0.02), r, 0.04, axis=axis, n=12)
    if R.at(glow_at):
        ringc(g, G, C(o + 0.045), r * 0.84, r * 0.93, 0.02, axis=axis, n=12)
    for k in range(nb):                                                          # swept blades
        a = 2 * PI * k / nb
        pts = []
        for (rr, da, w) in ((r * 0.26, 0.0, 0.0), (r * 0.26, 0.55, 0.0), (r * 0.84, 0.30, 0.03), (r * 0.84, 0.95, 0.03)):
            for t in (0.0, 0.03):
                pts.append(_map(axis, C(o + 0.05 + t + w), rr * math.cos(a + da), rr * math.sin(a + da), 0))
        g.hull(B if not R.at(3) else M, pts)
    cyl(g, M, C(o + 0.10), r * 0.27, 0.10, axis=axis, n=8)                     # hub + cap
    cyl(g, G if R.at(glow_at) else A, C(o + 0.15), r * 0.12, 0.03, axis=axis, n=6)
    if grille:
        ringc(g, B, C(o + 0.12), r * 0.93, r * 1.02, 0.06, axis=axis, n=12)
        if grille != 'outer':
            ringc(g, B, C(o + 0.13), r * 0.52, r * 0.57, 0.03, axis=axis, n=10)
    return C(o + 0.16)


def led(g, R, face, pl, u, v, sz=0.08):
    if R.at(1):
        g.f(G if R.at(2) else A, face, pl, u - sz / 2, u + sz / 2, v - sz / 2, v + sz / 2, 0, 0.03)


# ================================================================== SHOULDERS (storage)
def pad_mount(g, R):
    g.b(D, 1.34, 2.66, 5.50, 5.62, -0.66, 0.66)                                 # mount (JOINT)
    g.neon(R.at(1), 'S', 2.70, -0.60, 0.60, 5.54, 5.58)


def pad_lip(g, R, yt, x0=2.80, zr=0.74, kind=B, drop=0.46):
    """pauldron lip: armour plate sloping down-out over the arm (silhouette), accent edge from Uncommon"""
    g.hull(kind, [(x0, yt, -zr), (x0, yt, zr), (x0, yt - 0.14, -zr), (x0, yt - 0.14, zr),
                  (x0 + 0.34, yt - drop, -zr + 0.06), (x0 + 0.34, yt - drop, zr - 0.06),
                  (x0 + 0.22, yt - drop - 0.06, -zr + 0.06), (x0 + 0.22, yt - drop - 0.06, zr - 0.06)])
    g.hull(A if R.at(1) else D, [(x0 + 0.30, yt - drop - 0.02, -zr + 0.08), (x0 + 0.30, yt - drop - 0.02, zr - 0.08),
                                (x0 + 0.38, yt - drop + 0.04, -zr + 0.08), (x0 + 0.38, yt - drop + 0.04, zr - 0.08),
                                (x0 + 0.24, yt - drop - 0.10, -zr + 0.08), (x0 + 0.24, yt - drop - 0.10, zr - 0.08),
                                (x0 + 0.32, yt - drop - 0.04, -zr + 0.08), (x0 + 0.32, yt - drop - 0.04, zr - 0.08)])
    if R.at(2):
        g.hull(G, [(x0 + 0.20, yt - 0.20, -0.30), (x0 + 0.20, yt - 0.20, 0.30), (x0 + 0.26, yt - 0.30, -0.30),
                   (x0 + 0.26, yt - 0.30, 0.30), (x0 + 0.23, yt - 0.23, -0.30), (x0 + 0.23, yt - 0.27, 0.30)])


def sh_ssd(p, g, R):
    """2.5" SSD: wide flat slab with a label window; higher = heatsink fins on top"""
    pad_mount(g, R)
    k = R.t
    y1 = 6.10 + 0.06 * k
    rbox(g, B, 1.20, 2.92, 5.60, y1, -0.82, 0.82, c=0.08)
    g.b(D, 1.16, 2.96, 5.74, 5.82, -0.86, 0.86)                                 # seam
    g.f(M, 'T', y1, 1.34, 2.78, -0.68, 0.68, 0, 0.05)                           # top cover
    g.f(D, 'T', y1 + 0.05, 1.52, 2.60, -0.42, 0.30, 0, 0.02, flat=True)         # label
    g.f(A, 'T', y1 + 0.05, 1.52, 2.60, 0.34, 0.46, 0, 0.03)
    for (x, z) in ((1.42, -0.58), (2.70, -0.58), (1.42, 0.58), (2.70, 0.58)):  # corner screws
        g.f(D, 'T', y1 + 0.05, x - 0.05, x + 0.05, z - 0.05, z + 0.05, 0, 0.03, flat=True)
    # back: SATA connector block
    g.f(D, 'K', -0.82, 1.50, 2.50, 5.70, 5.96, 0, 0.06)
    for i in range(5):
        x = 1.60 + i * 0.20
        g.f(A if R.at(1) else M, 'K', -0.88, x - 0.06, x + 0.06, 5.76, 5.90, 0, 0.03, flat=True)
    led(g, R, 'F', 0.82, 2.70, 5.92)
    if R.at(1):
        g.f(A, 'F', 0.82, 1.34, 2.50, 5.66, 5.72, 0, 0.04)
    if R.at(2):                                                                  # heatsink fins
        for i in range(4 + (k >= 3)):
            z = -0.56 + i * (1.12 / (3 + (k >= 3)))
            g.b(M, 1.40, 2.72, y1 + 0.05, y1 + 0.22 + 0.06 * (k - 2), z - 0.05, z + 0.05)
        g.f(G, 'T', y1 + 0.05, 1.48, 2.64, -0.02, 0.02, 0, 0.02)
        g.neon(True, 'S', 2.92, 0.56, 0.62, 5.66, y1 - 0.04, t=0.03)
    pad_lip(g, R, y1 - 0.02, x0=2.86, zr=0.70)
    if R.at(3):                                                                  # epic: crest rail
        g.b(A, 1.56, 2.56, y1 + 0.28, y1 + 0.36, -0.06, 0.06)


def sh_hdd(p, g, R):
    """3.5" HDD: chunky box with the spinning platter + actuator arm on top"""
    pad_mount(g, R)
    k = R.t
    y1 = 6.34 + 0.04 * k
    rbox(g, B, 1.18, 2.94, 5.60, y1, -0.80, 0.80, c=0.10)
    g.b(D, 1.14, 2.98, 5.78, 5.86, -0.84, 0.84)
    g.b(M, 1.26, 2.86, y1 - 0.02, y1 + 0.06, -0.72, 0.72)                       # lid
    cyl(g, D, (2.0, y1 + 0.08, 0.06), 0.62, 0.04, axis='y', n=14)               # platter well
    cyl(g, B, (2.0, y1 + 0.11, 0.06), 0.56, 0.04, axis='y', n=14)               # platter
    if R.at(2):
        ringc(g, G, (2.0, y1 + 0.14, 0.06), 0.40, 0.46, 0.02, axis='y', n=14)
    cyl(g, M, (2.0, y1 + 0.15, 0.06), 0.16, 0.08, axis='y', n=8)                # spindle
    cyl(g, A if R.at(1) else D, (2.0, y1 + 0.20, 0.06), 0.07, 0.04, axis='y', n=6)
    cyl(g, M, (1.40, y1 + 0.12, -0.56), 0.13, 0.12, axis='y', n=8)              # actuator pivot
    g.st(A if R.at(1) else M, (1.40, y1 + 0.17, -0.56), (1.92, y1 + 0.17, -0.12), 0.10, 0.04)
    g.b(D, 1.88, 1.98, y1 + 0.14, y1 + 0.20, -0.16, -0.06)
    for x in (1.32, 2.72):                                                      # lid screws
        for z in (-0.62, 0.62):
            g.f(D, 'T', y1 + 0.06, x - 0.05, x + 0.05, z - 0.05, z + 0.05, 0, 0.03, flat=True)
    g.vent('K', -0.80, 1.40, 2.60, 5.94, y1 - 0.10, 3, back=G if R.at(2) else D)
    led(g, R, 'F', 0.80, 2.70, 6.10)
    if R.at(1):
        g.f(A, 'F', 0.80, 1.30, 2.40, 6.02, 6.10, 0, 0.04)
    pad_lip(g, R, y1 - 0.04, x0=2.88, zr=0.72)
    if R.at(3):                                                                  # epic: armoured rim + crest
        for z in (-0.86, 0.80):
            g.b(M, 1.24, 2.88, 5.70, y1 - 0.06, z, z + 0.06)
        g.b(D, 2.56, 2.80, y1 + 0.06, y1 + 0.40, -0.10, 0.10)
        g.spike(A, (2.68, y1 + 0.36, 0.0), (2.80, y1 + 0.80, -0.20), 0.22, 0.14, up=(1, 0, 0))


def sh_m2(p, g, R):
    """M.2 stick: a long heat-spread blade riding front-to-back on a low pad"""
    pad_mount(g, R)
    leg = R.leg
    rbox(g, B, 1.22, 2.90, 5.60, 6.02, -0.72, 0.72, c=0.08)
    g.b(D, 1.18, 2.94, 5.74, 5.82, -0.76, 0.76)
    g.vent('S', 2.90, -0.52, 0.52, 5.70, 6.00, 2, back=G)
    def stick(x, y, L, hs=True):
        g.b(D, x - 0.10, x + 0.10, 6.00, y, -0.30, -0.10)                       # standoffs
        g.b(D, x - 0.10, x + 0.10, 6.00, y, 0.30, 0.50)
        g.b(M, x - 0.36, x + 0.36, y, y + 0.06, -L, L)                          # PCB
        for i in range(4):                                                       # gold fingers (front end)
            xx = x - 0.27 + i * 0.18
            g.b(A, xx - 0.06, xx + 0.06, y - 0.01, y + 0.07, L - 0.10, L + 0.02)
        g.b(D, x - 0.20, x + 0.20, y - 0.02, y + 0.09, -L - 0.04, -L + 0.10)    # screw notch
        if hs:                                                                   # finned heatspreader
            rbox(g, B, x - 0.32, x + 0.32, y + 0.06, y + 0.24, -L + 0.18, L - 0.16, c=0.05)
            for j in range(6):
                z = -L + 0.34 + j * (2 * L - 0.66) / 5
                g.b(M, x - 0.30, x + 0.30, y + 0.24, y + 0.36, z - 0.04, z + 0.04)
            g.b(G, x - 0.04, x + 0.04, y + 0.24, y + 0.27, -L + 0.30, L - 0.30)
    stick(2.06, 6.16, 1.00)
    pad_lip(g, R, 6.00, x0=2.86, zr=0.68)
    g.b(A, 1.24, 2.88, 5.62, 5.70, 0.72, 0.78)
    led(g, R, 'F', 0.72, 2.70, 5.90)
    if leg:                                                                      # second stick, stepped outward + fin crest
        stick(2.06, 6.62, 0.80)
        g.b(D, 1.62, 1.72, 6.20, 6.64, -0.10, 0.10)
        g.b(D, 2.40, 2.50, 6.20, 6.64, -0.10, 0.10)
        g.taper(A, (2.06, 7.00, -0.40), (2.06, 7.34, -0.70), 0.12, 0.50, 0.06, 0.20, up=(1, 0, 0))


def sh_ext(p, g, R):
    """rugged external drive: rounded slab with rubber corner bumpers + cable"""
    pad_mount(g, R)
    k = R.t
    rbox(g, B, 1.24, 2.88, 5.62, 6.30, -0.74, 0.74, c=0.16)
    for x in (1.22, 2.70):                                                       # rubber bumpers (4 corners)
        for z in (-0.80, 0.58):
            rbox(g, D, x, x + 0.20, 5.58, 6.36, z, z + 0.22, c=0.05)
    g.b(D, 1.40, 2.70, 6.30, 6.36, -0.56, 0.56)
    g.f(M, 'T', 6.36, 1.50, 2.60, -0.46, 0.46, 0, 0.04)                         # top grip panel
    for i in range(4):
        z = -0.33 + i * 0.22
        g.f(D, 'T', 6.40, 1.60, 2.50, z - 0.04, z + 0.04, 0, 0.02, flat=True)
    g.f(A if R.at(1) else D, 'F', 0.74, 1.50, 2.62, 5.86, 6.04, 0, 0.04)        # band
    led(g, R, 'F', 0.78, 2.50, 5.95, sz=0.10)
    pad_lip(g, R, 6.22, x0=2.84, zr=0.62, kind=D, drop=0.40)
    g.f(D, 'S', 2.88, -0.20, 0.20, 5.80, 6.00, 0, 0.05)                         # USB port + cable loop
    g.cable([(2.95, 5.90, 0.0), (3.10, 5.80, -0.30), (2.98, 5.66, -0.70), (2.60, 5.62, -0.86)], sz=0.08,
            kinds=(D, D, A if R.at(1) else D))
    if R.at(2):
        g.f(G, 'T', 6.40, 1.52, 2.58, 0.52, 0.56, 0, 0.02)
        g.b(M, 1.52, 2.58, 6.40, 6.52, -0.10, 0.10)                              # carry ridge
        g.b(A, 1.70, 2.40, 6.52, 6.58, -0.06, 0.06)


def sh_card(p, g, R):
    """SD card pad: notched plate with contact stripes standing on a small block"""
    pad_mount(g, R)
    rbox(g, B, 1.30, 2.80, 5.60, 5.96, -0.62, 0.62, c=0.08)
    g.b(D, 1.26, 2.84, 5.70, 5.76, -0.66, 0.66)
    poly = [(1.22, -0.86), (2.90, -0.86), (2.90, 0.66), (2.66, 0.90), (1.22, 0.90)]
    g.plate(M, 'XZ', poly, 5.96, 6.08)
    g.plate(B, 'XZ', [(1.36, -0.70), (2.76, -0.70), (2.76, 0.30), (1.36, 0.30)], 6.08, 6.11)   # label
    g.b(D, 1.44, 2.68, 6.11, 6.13, -0.58, -0.40, flat=True)
    for i in range(6):                                                           # contacts at the front
        x = 1.36 + i * 0.22
        g.b(A, x, x + 0.14, 6.06, 6.11, 0.48, 0.82)
    g.b(D, 1.22, 1.34, 5.98, 6.16, -0.30, 0.10)                                  # lock slider
    g.b(Y, 1.18, 1.26, 6.00, 6.14, -0.20, -0.02)


# ================================================================== REACTOR (psu)
def psu_shell(g, R, x, y0, y1, z1, shell=B):
    """common box: back plate (JOINT) + shell from z -0.98 to z1"""
    g.b(D, -x + 0.10, x - 0.10, y0 + 0.10, y1 - 0.10, -0.98, -0.84)
    rbox(g, shell, -x, x, y0, y1, z1, -0.96, c=0.08)
    for sx in (-1, 1):                                                           # side rails
        g.b(D, sx * x - 0.06, sx * x + 0.06, y0 + 0.08, y1 - 0.08, z1 + 0.06, -1.00)


def re_std(p, g, R):
    """ATX PSU: box backpack with one big rear fan; higher = deeper, heat sinks, exhaust stacks"""
    k = R.t; x = 0.92; y0, y1 = 3.60, 5.44 + 0.08 * k
    z1 = -1.38 - 0.06 * k
    psu_shell(g, R, x, y0, y1, z1)
    fan(g, R, (0.0, (y0 + y1) / 2, z1), 0.66 + 0.02 * k, frame=M, glow_at=2)
    g.vent('S', x, -1.30, -1.04, y0 + 0.20, y1 - 0.20, 4, back=G if R.at(2) else D, sym=True)
    g.f(D, 'T', y1, -0.70, 0.70, z1 + 0.10, -1.04, 0, 0.03, flat=True)
    g.b(A if R.at(1) else M, -x - 0.02, x + 0.02, y0 + 0.14, y0 + 0.22, z1 - 0.01, -1.00)     # band
    g.b(D, 0.46, 0.72, y1 - 0.30, y1 - 0.12, z1 - 0.04, z1)                    # power switch
    g.b(Y, 0.52, 0.66, y1 - 0.26, y1 - 0.16, z1 - 0.07, z1 - 0.04)
    if R.at(2):                                                                  # side heatsink fins
        for sx in (-1, 1):
            for i in range(4):
                y = y0 + 0.40 + i * 0.30
                g.b(M, sx * x, sx * (x + 0.14), y, y + 0.08, z1 + 0.10, -1.06)
        g.neon(True, 'K', z1, -0.70, 0.70, y0 + 0.06, y0 + 0.10, t=0.03)
    if R.at(3):                                                                  # twin exhaust stacks
        for sx in (-1, 1):
            cx = sx * 0.56
            octcol(g, M, cx, -1.20, 0.18, y1, y1 + 0.46)
            octcol(g, D, cx, -1.20, 0.22, y1 + 0.46, y1 + 0.58)
            octcol(g, G, cx, -1.20, 0.12, y1 + 0.58, y1 + 0.60)
    if R.leg:                                                                    # legendary: capacitor crown + coil
        octcol(g, D, 0.0, -1.20, 0.26, y1, y1 + 0.20)
        octcol(g, G, 0.0, -1.20, 0.20, y1 + 0.20, y1 + 0.62)
        for yy in (y1 + 0.30, y1 + 0.46):
            octcol(g, A, 0.0, -1.20, 0.24, yy, yy + 0.06)
        octcol(g, M, 0.0, -1.20, 0.22, y1 + 0.62, y1 + 0.74)
        g.spike(A, (0.0, y1 + 0.74, -1.20), (0.0, min(6.78, y1 + 1.10), -1.30), 0.16, 0.16)
        g.f(G, 'S', x, -1.30, -1.04, y0 + 0.30, y0 + 0.34, 0, 0.03)
        g.f(G, 'N', -x, -1.30, -1.04, y0 + 0.30, y0 + 0.34, 0, 0.03)


def re_modular(p, g, R):
    """modular PSU: fan in the upper half, socket bank below with looping cables"""
    k = R.t; x = 0.94; y0, y1 = 3.56, 5.60 + 0.06 * k
    z1 = -1.42 - 0.04 * k
    psu_shell(g, R, x, y0, y1, z1, shell=B)
    fan(g, R, (0.0, y1 - 0.66, z1), 0.54, frame=M, glow_at=2)
    g.b(D, -0.82, 0.82, y0 + 0.10, y0 + 0.62, z1 - 0.06, z1)                    # socket bank
    socks = [(-0.58, 0), (-0.20, 1), (0.20, 1), (0.58, 0)]
    for (sx, big) in socks:
        g.b(M, sx - 0.15, sx + 0.15, y0 + 0.18, y0 + 0.54, z1 - 0.12, z1 - 0.06)
        for yy in (y0 + 0.26, y0 + 0.44):
            g.b(D, sx - 0.10, sx - 0.02, yy - 0.04, yy + 0.04, z1 - 0.14, z1 - 0.12, flat=True)
            g.b(D, sx + 0.02, sx + 0.10, yy - 0.04, yy + 0.04, z1 - 0.14, z1 - 0.12, flat=True)
    ck = (A, D) if R.at(1) else (D, M)
    nloop = 1 + (k >= 2)
    for j in range(nloop):                                                       # sleeved cable loops round the sides
        for sx in (-1, 1):
            xs = sx * (0.58 if j == 0 else 0.20)
            g.cable([(xs, y0 + 0.30, z1 - 0.16), (xs + sx * 0.10, y0 - 0.06 - 0.06 * j, z1 - 0.24),
                     (sx * (x + 0.14 + 0.08 * j), y0 + 0.30, z1 + 0.10), (sx * (x + 0.10), y0 + 0.90 + 0.30 * j, -1.12)],
                    sz=0.09, kinds=ck)
    g.vent('S', x, -1.32, -1.04, y1 - 1.10, y1 - 0.20, 3, back=G if R.at(2) else D, sym=True)
    g.b(A if R.at(1) else M, -x - 0.02, x + 0.02, y1 - 0.18, y1 - 0.10, z1 - 0.01, -1.00)
    if R.at(2):
        g.neon(True, 'K', z1 - 0.06, -0.78, 0.78, y0 + 0.64, y0 + 0.68, t=0.03)
    if R.at(3):                                                                  # epic: top cable crown + gauge
        g.b(M, -0.70, 0.70, y1, y1 + 0.16, -1.36, -1.04)
        for sx in (-0.45, 0.0, 0.45):
            octcol(g, D, sx, -1.20, 0.10, y1 + 0.16, y1 + 0.40)
            octcol(g, G, sx, -1.20, 0.07, y1 + 0.40, y1 + 0.46)


def re_sfx(p, g, R):
    """SFX mini PSU: compact cube with a carry handle"""
    x = 0.70; y0, y1 = 3.84, 5.22; z1 = -1.52
    psu_shell(g, R, x, y0, y1, z1)
    fan(g, R, (0.0, (y0 + y1) / 2, z1), 0.50, frame=M)
    for sx in (-1, 1):                                                           # handle
        g.b(D, sx * 0.44 - 0.06, sx * 0.44 + 0.06, y1, y1 + 0.26, -1.30, -1.18)
    g.b(M, -0.52, 0.52, y1 + 0.22, y1 + 0.32, -1.32, -1.16)
    g.vent('S', x, -1.42, -1.06, y0 + 0.24, y1 - 0.24, 3, sym=True)
    g.b(Y, 0.42, 0.58, y0 + 0.08, y0 + 0.20, z1 - 0.04, z1)


def re_short(p, g, R):
    """short PSU: low wide box, two small fans, slot vents"""
    k = R.t; x = 0.96; y0, y1 = 3.86, 5.14 + 0.04 * k; z1 = -1.36 - 0.04 * k
    psu_shell(g, R, x, y0, y1, z1)
    for sx in (-1, 1):
        fan(g, R, (sx * 0.46, (y0 + y1) / 2, z1), 0.38, frame=M, nb=6, grille=False)
    g.b(D, -0.04, 0.04, y0 + 0.10, y1 - 0.10, z1 - 0.04, z1)
    for i in range(3):                                                           # slot vents on top
        z = -1.28 + i * 0.10
        g.f(D, 'T', y1, -0.80, 0.80, z, z + 0.04, 0, 0.02, flat=True)
    g.b(A if R.at(1) else M, -x - 0.02, x + 0.02, y0 + 0.10, y0 + 0.18, z1 - 0.01, -1.00)
    if R.at(2):
        g.neon(True, 'K', z1, -0.86, 0.86, y1 - 0.10, y1 - 0.06, t=0.03)
        for sx in (-1, 1):
            g.b(M, sx * x, sx * (x + 0.16), y0 + 0.20, y1 - 0.20, -1.30, -1.06)
            g.f(G, 'S' if sx > 0 else 'N', sx * (x + 0.16), -1.24, -1.12, y0 + 0.30, y1 - 0.30, 0, 0.02)


# ================================================================== WINGS (cooling)
WZ = -1.62      # wing mid plane


def wi_tower(p, g, R):
    """tower cooler: stack of thin fins leaning outward, heat pipes, fan on the back"""
    base.wing_root(g, R)
    k = R.t
    nf = 10 + k
    lean = 0.08
    z0, z1 = -1.80, -1.30
    for i in range(nf):
        y = 5.08 + i * (2.30 / nf)
        xa = 1.12 + lean * i
        L = 1.30 + 0.55 * math.sin(PI * (i + 0.5) / nf) + 0.04 * k
        xb = min(3.52, xa + L)
        g.b(B, xa, xb, y, y + 0.07, z0, z1)
        if R.at(2) and i % 2 == 1:
            g.b(G, xb, xb + 0.04, y, y + 0.07, z0 + 0.10, z1 - 0.10)
    ytop = 5.08 + 2.30
    g.b(M, 1.12 + lean * (nf - 1), 1.12 + lean * (nf - 1) + 1.40, ytop, ytop + 0.10, z0 - 0.02, z1 + 0.02)   # top cap
    if R.at(1):
        g.b(A, 1.30 + lean * (nf - 1), 1.10 + lean * (nf - 1) + 1.30, ytop + 0.10, ytop + 0.15, -1.60, -1.50)
    pk = A if R.at(1) else M
    for dx in (0.30, 0.70):                                                      # heat pipes
        g.st(pk, (1.00 + dx, 5.00, -1.55), (1.00 + dx + lean * nf, ytop + 0.18, -1.55), 0.10, 0.10, up=(0, 0, 1))
        g.st(pk, (1.00 + dx, 5.02, -1.55), (0.95, 5.30, -1.40), 0.10, 0.10)
    fc = (1.12 + lean * nf / 2 + 0.85, 5.08 + 1.15, z0)
    fan(g, R, fc, 0.58 + 0.04 * (k >= 3), frame=M, ft=0.06)
    if R.at(3):                                                                  # epic: front fan + crest
        fan(g, R, (fc[0], fc[1], z1), 0.50, s=1, frame=M, ft=0.06, grille=False)
        g.spike(A, (2.40, ytop + 0.10, -1.55), (2.80, min(7.86, ytop + 0.50), -1.55), 0.30, 0.10)


def _oriented(theta):
    c, s = math.cos(theta), math.sin(theta)
    return (c, s), (-s, c)


def wi_aio(p, g, R):
    """AIO radiator: long finned panel angled up-out, 2-3 fans on the back, coolant hoses to the root pump"""
    base.wing_root(g, R)
    k = R.t; leg = R.leg
    th = math.radians(38 if not leg else 42)
    L = 2.30 + 0.20 * (k - 2) + (0.15 if leg else 0)
    w = 0.88 if not leg else 0.90
    (dx, dy), (nx, ny) = _oriented(th)
    sx, sy = 1.20, 5.24
    cx, cy = sx + dx * L / 2, sy + dy * L / 2
    zc = -1.68
    g.ob(D, (cx, cy, zc), (L / 2, w / 2 - 0.08, 0.10), rot=(0, 0, th))          # fin core
    for sgn in (-1, 1):                                                          # rails
        g.ob(M, (cx + nx * sgn * (w / 2 - 0.04), cy + ny * sgn * (w / 2 - 0.04), zc), (L / 2 + 0.04, 0.06, 0.14), rot=(0, 0, th))
    for e in (-1, 1):                                                            # end tanks
        g.ob(B, (cx + dx * e * (L / 2 + 0.06), cy + dy * e * (L / 2 + 0.06), zc), (0.10, w / 2 + 0.02, 0.16), rot=(0, 0, th))
    for i in range(int(L / 0.24)):                                               # fin lines (front face)
        t = -L / 2 + 0.14 + i * 0.24
        g.ob(B, (cx + dx * t, cy + dy * t, zc + 0.11), (0.025, w / 2 - 0.10, 0.02), rot=(0, 0, th), flat=True)
    nfan = 3 if leg else 2
    for j in range(nfan):
        t = -L / 2 + L * (j + 0.5) / nfan
        fan(g, R, (cx + dx * t, cy + dy * t, zc - 0.10), min(0.40, L / nfan / 2 - 0.02), frame=None, nb=5, grille='outer')
    if R.at(2):
        for sgn in (-1, 1):
            g.ob(G, (cx + nx * sgn * (w / 2 + 0.03), cy + ny * sgn * (w / 2 + 0.03), zc), (L / 2 - 0.10, 0.02, 0.04), rot=(0, 0, th))
    ex, ey = sx + dx * (L + 0.06), sy + dy * (L + 0.06)
    hk = (A, D) if R.at(1) else (D,)
    g.cable([(1.06, 5.80, -1.40), (1.30, 6.30, -1.52), (sx + dx * 0.3 + nx * 0.36, sy + dy * 0.3 + ny * 0.36, -1.56)], sz=0.10, kinds=hk)
    g.cable([(1.06, 5.50, -1.46), (sx + dx * 0.3 - nx * 0.30, sy + dy * 0.3 - ny * 0.30, -1.56)], sz=0.10, kinds=hk)
    if R.at(3):                                                                  # pump block on the root
        cyl(g, M, (0.80, 5.62, -1.40), 0.24, 0.18, axis='z', n=10)
        cyl(g, G, (0.80, 5.62, -1.50), 0.16, 0.03, axis='z', n=10)
    if leg:                                                                      # tip fin + glow cap
        g.ob(A, (ex + dx * 0.10, ey + dy * 0.10, zc), (0.06, w / 2 + 0.06, 0.20), rot=(0, 0, th))
        g.taper(A, (ex + dx * 0.10 + nx * 0.30, ey + dy * 0.10 + ny * 0.30, zc), (ex + dx * 0.10 + nx * 0.62, ey + dy * 0.10 + ny * 0.42, zc),
                0.28, 0.10, 0.06, 0.04)


def wi_low(p, g, R):
    """low-profile cooler: short horizontal finned blade with a flat top fan"""
    base.wing_root(g, R)
    k = R.t
    x1 = 2.62 + 0.12 * k
    rbox(g, M, 1.10, x1, 5.40, 5.66, -1.86, -1.30, c=0.06)                       # base plate
    nf = 7 + k
    for i in range(nf):                                                          # fins
        x = 1.20 + i * (x1 - 1.30) / (nf - 1)
        g.b(B, x - 0.03, x + 0.03, 5.66, 6.12 + 0.04 * k, -1.82, -1.34)
    fan(g, R, ((1.16 + x1) / 2, 6.14 + 0.04 * k, -1.58), 0.40 + 0.03 * k, axis='y', s=1, frame=None, nb=7)
    g.st(A if R.at(1) else M, (1.10, 5.48, -1.88), (x1, 5.48, -1.88), 0.10, 0.06)
    if R.at(2):
        g.f(G, 'S', x1, -1.76, -1.40, 5.48, 5.52, 0, 0.03)
        g.b(A, x1, x1 + 0.10, 5.40, 6.30, -1.70, -1.46)
        g.spike(A, (x1 + 0.05, 6.30, -1.58), (x1 + 0.24, 6.70, -1.58), 0.16, 0.20)


def wi_passive(p, g, R):
    """passive heatsink: fan of tall aluminium blades from the root, heat pipes, no fan"""
    base.wing_root(g, R)
    pv = (1.06, 5.56)
    angs = [8, 20, 32, 44, 56, 68]
    lens = [2.10, 2.30, 2.40, 2.36, 2.20, 2.00]
    for a, L in zip(angs, lens):
        r = math.radians(a); d = (math.cos(r), math.sin(r))
        a0 = (pv[0] + d[0] * 0.30, pv[1] + d[1] * 0.30, WZ - 0.06)
        a1 = (pv[0] + d[0] * L, pv[1] + d[1] * L, WZ - 0.06)
        g.taper(B, a0, a1, 0.16, 0.34, 0.24, 0.40, up=(0, 0, 1))
        g.b(D, a1[0] - 0.08, a1[0] + 0.08, a1[1] - 0.08, a1[1] + 0.08, WZ - 0.30, WZ + 0.18)
    for rr in (1.10, 1.70):                                                      # heat pipe arcs through the blades
        pts = [(pv[0] + rr * math.cos(math.radians(a)), pv[1] + rr * math.sin(math.radians(a)), WZ - 0.06) for a in range(4, 74, 10)]
        g.cable(pts, sz=0.10, kinds=(M,))
    cyl(g, M, (pv[0], pv[1], WZ - 0.06), 0.34, 0.46, axis='z', n=10)             # hub
    cyl(g, D, (pv[0], pv[1], WZ - 0.30), 0.18, 0.06, axis='z', n=8)


def wi_stock(p, g, R):
    """stock cooler: round aluminium sink with a fan, on a short arm"""
    base.wing_root(g, R)
    c = (2.26, 6.10, -1.66)
    g.st(M, (1.10, 5.70, -1.50), (c[0], c[1], -1.56), 0.24, 0.20)
    cyl(g, B, c, 0.76, 0.24, axis='z', n=14)
    for i in range(12):                                                          # radial fins on the rim
        a = 2 * PI * i / 12
        g.ob(B, (c[0] + 0.80 * math.cos(a), c[1] + 0.80 * math.sin(a), c[2]), (0.10, 0.03, 0.10), rot=(0, 0, a))
    fan(g, R, (c[0], c[1], c[2] - 0.12), 0.60, frame=None, nb=7)
    cyl(g, D, (c[0], c[1], c[2] + 0.14), 0.56, 0.04, axis='z', n=12)
    g.b(Y, c[0] - 0.08, c[0] + 0.08, c[1] + 0.66, c[1] + 0.80, c[2] + 0.12, c[2] + 0.16)
    if R.at(1):
        ringc(g, A, (c[0], c[1], c[2] + 0.17), 0.60, 0.70, 0.04, axis='z', n=14)
        led(g, R, 'F', c[2] + 0.16, c[0], c[1])


# ================================================================== CORES (cases)
import corebase
from cores7 import gem, octprism, boxA, rotA


def h_bars(g, R):
    pass


def heart_fan(g, R):                                                             # glow turbine blades
    for k in range(6):
        a = 2 * PI * k / 6
        g.hull(G, [(r * math.cos(a + da), r * math.sin(a + da), z) for (r, da) in ((0.08, 0), (0.08, 0.6), (0.40, 0.30), (0.40, 0.9))
                   for z in (-0.04, 0.04)])
    cyl(g, D, (0, 0, 0), 0.12, 0.14, axis='z', n=8)


def heart_split(g, R):                                                           # rift: two glow halves
    for sx in (-1, 1):
        g.hull(G, [(sx * 0.06, -0.40, -0.20), (sx * 0.06, 0.40, -0.20), (sx * 0.06, -0.40, 0.20), (sx * 0.06, 0.40, 0.20),
                   (sx * 0.34, -0.20, 0), (sx * 0.34, 0.20, 0)])
    g.b(D, -0.03, 0.03, -0.44, 0.44, -0.10, 0.10)


def heart_orb(r=0.38):
    def h(g, R):
        g.vsphere(G, (0, 0, 0), r, n=3)
    return h


def heart_grid(g, R):                                                            # 3x3 tiles
    for i in range(3):
        for j in range(3):
            x = -0.22 + i * 0.22; y = -0.20 + j * 0.22
            g.b(G, x - 0.09, x + 0.09, y - 0.09, y + 0.09, -0.24, 0.24)
    g.b(D, -0.30, 0.30, -0.28, 0.30, -0.16, 0.16)


def heart_prism(g, R):
    g.hull(G, gem(0.36, 0.78, -0.70, -0.30, 0.28, n=6))


def heart_shards(g, R):
    from w5nlib import shard
    shard(g, G, (0, -0.60, 0), (0, 1, 0), 1.20, 0.22)
    shard(g, G, (0.06, -0.50, 0.04), (0.5, 1, 0.2), 0.86, 0.14)
    shard(g, G, (-0.06, -0.50, -0.04), (-0.5, 1, -0.2), 0.80, 0.14)
    shard(g, G, (0.0, -0.50, 0.08), (-0.2, 1, 0.6), 0.70, 0.12)


def heart_eclipse(g, R):
    cyl(g, G, (0, 0, 0), 0.46, 0.12, axis='z', n=12)
    cyl(g, D, (0, 0, 0.04), 0.38, 0.14, axis='z', n=12)
    cyl(g, D, (0, 0, -0.04), 0.38, 0.14, axis='z', n=12)


def heart_sun(g, R):
    from w5nlib import star
    star(g, G, (0, 0, 0), 0.48, t=0.10, axis='z', ri=0.50, pts_n=8)
    cyl(g, A, (0, 0, 0), 0.16, 0.18, axis='z', n=8)


def heart_arrow(g, R):
    g.hull(G, gem(0.30, 1.00, -0.70, -0.40, 0.10, n=4, rot=PI / 4))


def shield_emblem(g, R):                                                         # on the cell window (front z 0.56)
    poly = [(-0.36, 0.40), (0.36, 0.40), (0.36, -0.20), (0.0, -0.62), (-0.36, -0.20)]
    g.hull(A, [(u, v, z) for (u, v) in poly for z in (0.56, 0.64)])
    poly2 = [(-0.22, 0.28), (0.22, 0.28), (0.22, -0.14), (0.0, -0.42), (-0.22, -0.14)]
    g.hull(G, [(u, v, z) for (u, v) in poly2 for z in (0.64, 0.68)])


def cell_bands(g, R):
    for y in (-0.62, 0.20):
        g.b(A, -0.82, 0.82, y, y + 0.10, -0.60, 0.60)


def crown_spikes(g, R, y=1.20, r=0.70):
    for k in range(4):
        a = PI / 4 + k * PI / 2
        x, z = r * math.cos(a), r * math.sin(a)
        g.spike(A, (x, y, z), (x * 1.18, y + 0.34, z * 1.18), 0.14, 0.14)
        g.b(G, x - 0.04, x + 0.04, y + 0.02, y + 0.10, z - 0.04, z + 0.04)


def outer_rings(g, R, n=1, R0=1.22, z=1.00):
    """spinning halo rings in FRONT of the core (stay inside the chest bay, never cut through the core body)"""
    ringc(g, 'Ring1', (0, 0, z), R0 - 0.07, R0 + 0.05, 0.10, axis='z', n=12)
    if R.at(3):
        for k in range(4):
            a = PI / 4 + k * PI / 2
            g.b('Ring1', R0 * math.cos(a) - 0.08, R0 * math.cos(a) + 0.08, R0 * math.sin(a) - 0.08, R0 * math.sin(a) + 0.08, z - 0.08, z + 0.08)
    if n >= 2:
        ringc(g, 'Ring2', (0, 0, z - 0.06), R0 + 0.08, R0 + 0.16, 0.07, axis='z', n=12, rot=PI / 12 + PI / 12)
        for k in range(3):
            a = PI / 2 + k * 2 * PI / 3
            g.b('Ring2', (R0 + 0.12) * math.cos(a) - 0.07, (R0 + 0.12) * math.cos(a) + 0.07,
                (R0 + 0.12) * math.sin(a) - 0.07, (R0 + 0.12) * math.sin(a) + 0.07, z - 0.14, z + 0.02)


# id -> (concept, body kind, heart, extras)
CORES = {
    'case_common_archivist':   ('cell', B, None, ()),
    'case_common_deskline':    ('gyro', B, None, ()),
    'case_common_ledger':      ('crystal', B, None, ()),
    'case_common_relay':       ('reactor', B, None, ()),
    'case_common_vault':       ('cube', B, None, ()),
    'case_uncommon_airbox':    ('gyro', B, heart_fan, ()),
    'case_uncommon_metro':     ('cell', B, None, ('bands',)),
    'case_uncommon_office':    ('cube', B, heart_grid, ()),
    'case_uncommon_station':   ('reactor', B, None, ('antenna',)),
    'case_uncommon_vector':    ('crystal', B, heart_arrow, ()),
    'case_rare_grid':          ('cube', M, heart_grid, ('ring',)),
    'case_rare_razor':         ('crystal', M, heart_prism, ('blades',)),
    'case_rare_rift':          ('gyro', M, heart_split, ()),
    'case_rare_shield':        ('cell', M, shield_emblem, ('ring',)),
    'case_rare_turbine':       ('reactor', M, heart_fan, ()),
    'case_epic_cascade':       ('reactor', B, heart_orb(0.40), ('ring2',)),
    'case_epic_fracture':      ('crystal', B, heart_shards, ('ring',)),
    'case_epic_halo':          ('gyro', B, heart_orb(0.36), ('halo',)),
    'case_epic_prism':         ('cube', B, heart_prism, ('ring',)),
    'case_legendary_eclipse':  ('reactor', M, heart_eclipse, ('ring2', 'crown')),
    'case_legendary_sanctum':  ('cube', M, heart_orb(0.36), ('ring2', 'crown', 'pillars')),
    'case_legendary_solstice': ('crystal', M, heart_sun, ('ring2', 'crown')),
}


def core_item(item_id, g, R):
    concept, body, heart, ex = CORES[item_id]
    plain = R.rank == 0
    g.b(B, -0.56, 0.56, -1.42, -1.35, -0.56, 0.56)                              # Body foot plate (PrimaryPart host)
    if concept == 'cell':
        corebase.cell(g, R, body=body, heart=heart, skip=('handle',) if plain else ())
    elif concept == 'gyro':
        corebase.gyro(g, R, body=body, heart=heart, skip=('top',) if plain else ())
        corebase.gyro_rings(g, R)
    elif concept == 'crystal':
        corebase.crystal(g, R, body=body, heart=heart if heart else None, claws=True)
    elif concept == 'reactor':
        corebase.reactor(g, R, body=body, heart=heart, skip=('top',) if plain else ())
        if not plain:
            corebase.reactor_ring(g, R, 'Ring1', 1.00)
    elif concept == 'cube':
        corebase.cube(g, R, body=body, heart=heart, skip=('crown',) if plain else ())
    if 'bands' in ex:
        cell_bands(g, R)
    if 'antenna' in ex:
        g.st(D, (0.40, 1.20, 0.0), (0.56, 1.70, 0.0), 0.06, 0.06)
        ball(g, G, (0.56, 1.74, 0.0), 0.08, n=6)
    if 'blades' in ex:
        for k in range(4):
            a = PI / 4 + k * PI / 2
            g.hull(A, [rotA(q, a) for q in [(0.80, -0.70, -0.04), (0.80, -0.70, 0.04), (0.80, 0.30, -0.04), (0.80, 0.30, 0.04),
                                            (1.10, -0.40, 0.0), (1.02, 0.50, 0.0)]])
    if 'halo' in ex:
        ringc(g, G, (0, 1.42, 0), 0.50, 0.60, 0.05, axis='y', n=12)
        g.b(D, -0.05, 0.05, 1.28, 1.42, -0.05, 0.05)
    if 'pillars' in ex:
        for sx in (-1, 1):
            octcol(g, D, sx * 1.18, 0.0, 0.10, -1.30, 0.90)
            octcol(g, G, sx * 1.18, 0.0, 0.06, 0.90, 1.10)
    if 'ring' in ex:
        outer_rings(g, R, 1)
    if 'ring2' in ex:
        outer_rings(g, R, 2)
    if 'crown' in ex:
        crown_spikes(g, R)


# ================================================================== dispatch by manifest format
def build_item(it, p, g):
    R = RS(it['rarityRank'])
    slot, fmt = it['slot'], it['format']
    if slot == 'shoulders':
        {'ssd': sh_ssd, 'hdd': sh_hdd, 'm2': sh_m2, 'ext': sh_ext, 'card': sh_card}[fmt](p, g, R)
    elif slot == 'reactor':
        {'std': re_std, 'modular': re_modular, 'sfx': re_sfx, 'short': re_short}[fmt](p, g, R)
    elif slot == 'wings':
        {'tower': wi_tower, 'aio': wi_aio, 'low': wi_low, 'passive': wi_passive, 'stock': wi_stock}[fmt](p, g, R)
    elif slot == 'core':
        core_item(it['id'], g, R)
