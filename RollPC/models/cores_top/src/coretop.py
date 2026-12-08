# coretop: dedicated cores for (a) the 12 top crates with no case model (Bootloop..Flatline, ranks 26..31) and
# (b) the 13 core-only themes (7 Tower rewards + 6 Halloween exclusives).
# Same structure/kinds as wave-1 cores (corebase): authored at DISPLAY size (origin = core centre, +Z front, +Y up),
# build_cores_top.py shrinks each core into the chest socket. Ring1/Ring2 lie in the XY plane, centred on the core
# axis (n-fold symmetric, so the mesh pivot = core centre) and spin at runtime around the core's Z axis.
import math
from tlib import *
import corebase as cb
from cores7 import gem, octprism, boxA, rotA

D, A, GL, EY = 'Dark', 'Accent', 'Glow', 'Eyes'
B1, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'
R1, R2 = 'Ring1', 'Ring2'
TAU = 2 * math.pi


# ------------------------------------------------------------------ shared helpers
def pol(r, a, y0=0.0):
    return (r * math.cos(a), r * math.sin(a) + y0)


def spikes(g, kind, R, n, L, w, t=0.08, rot=0.0, z=0.0):
    """radial spikes in the XY plane (n-fold symmetric)"""
    for i in range(n):
        a = rot + TAU * i / n
        c, s = math.cos(a), math.sin(a)
        g.spike(kind, (c * R, s * R, z), (c * (R + L), s * (R + L), z), w, t)


def orbs(g, kind, R, n, h, rot=0.0, t=None, z=0.0):
    t = h if t is None else t
    for i in range(n):
        a = rot + TAU * i / n
        g.ob(kind, (R * math.cos(a), R * math.sin(a), z), (h, h, t), rot=(0, 0, a))


def ring2(g, kind, R, w, t, n=16, nodes=None, rot=0.0):
    g.ring(kind, R, w, t, n=n, nodes=nodes, node_kind=kind, rot=rot)


def plinth(g, L, y=-1.35, r=1.05):
    """top-tier floating armoured plinth under the core (layers grow with L)"""
    h = 0.14
    g.hull(D, octprism(y - h, y, r, r))
    g.hull(A, octprism(y - h - 0.06, y - h, r + 0.06, r + 0.06))
    g.hull(D, octprism(y - h - 0.20, y - h - 0.06, r - 0.10, r - 0.18))
    for i in range(8):
        a = math.pi / 8 + TAU * i / 8
        x, z = (r + 0.02) * math.cos(a), (r + 0.02) * math.sin(a)
        g.b(GL, x - 0.06, x + 0.06, y - h + 0.02, y - 0.02, z - 0.06, z + 0.06)
    if L >= 2:
        g.hull(GL, octprism(y - h - 0.26, y - h - 0.20, r - 0.30, r - 0.36))


def crown(g, L, y, r=0.55, kind=A, gem_kind=GL, n=None):
    """spiked crown on top of the core; points grow with L"""
    n = n or (5 if L < 3 else 7)
    g.hull(D, octprism(y, y + 0.10, r + 0.06, r + 0.06))
    g.hull(kind, octprism(y + 0.10, y + 0.22, r, r))
    for i in range(n):
        a = TAU * i / n + math.pi / 2
        x, z = r * 0.86 * math.cos(a), r * 0.86 * math.sin(a)
        hgt = 0.34 + 0.06 * L + (0.18 if i == 0 else 0)
        g.taper(kind, (x, y + 0.20, z), (x * 1.08, y + 0.22 + hgt, z * 1.08), 0.20, 0.10, 0.05, 0.04, up=(math.cos(a), 0, math.sin(a)))
        g.b(gem_kind, x * 1.08 - 0.05, x * 1.08 + 0.05, y + 0.22 + hgt - 0.02, y + 0.30 + hgt, z * 1.08 - 0.05, z * 1.08 + 0.05)
    g.hull(gem_kind, gem(0.16, y + 0.62 + 0.06 * L, y + 0.16, y + 0.30, y + 0.36))


def wings(g, kind, L, root=(0.95, 0.10, -0.30), n=None, span=1.0, edge=A, tip=GL, up=0.55):
    """feather fan on both sides (authored +X, mirrored); bigger with L"""
    n = n or (3 + L // 2 + 1)
    rx, ry, rz = root
    for k in range(n):
        t = k / max(1, n - 1)
        ang = math.radians(-20 + 85 * t)
        ln = (0.85 + 0.55 * (1 - abs(t - 0.6))) * span
        ex, ey = rx + ln * math.cos(ang), ry + up * t + ln * math.sin(ang)
        z = rz - 0.06 * k
        g.taper(kind, (rx, ry + up * t, z), (ex, ey, z), 0.24, 0.10, 0.10, 0.06, up=(0, 0, 1), sym=True)
        g.taper(edge, (rx + 0.1, ry + up * t - 0.08, z - 0.02), (ex - 0.02, ey - 0.08, z - 0.02), 0.10, 0.08, 0.05, 0.05, up=(0, 0, 1), sym=True)
        if k % 2 == 0 or L >= 4:
            g.b(tip, ex - 0.06, ex + 0.06, ey - 0.06, ey + 0.06, z - 0.05, z + 0.05, sym=True)


def neon_cage(g, R0, y0, y1, n=8):
    for i in range(n):
        a = math.pi / n + TAU * i / n
        x, z = R0 * math.cos(a), R0 * math.sin(a)
        g.b(GL, x - 0.03, x + 0.03, y0, y1, z - 0.03, z + 0.03)


# ======================================================================== TOP-TIER (ranks 26..31)
# L = rank - 26 (0 Bootloop .. 5 Flatline)

def core_waffle(g, R, L):
    """WAFFLE (Bootloop): golden waffle vault, syrup-glow heart, butter crown, waffle-grid + syrup rings"""
    def heart(g, R):
        g.hull(GL, gem(0.44, 0.62, -0.58, -0.10, 0.10, n=4, rot=math.pi / 4))
    cb.cube(g, R, body=B1, heart=heart, skip=('crown',))
    # big front waffle: pocket floor, raised grid ridges, syrup pool + butter pat in the middle
    yc = 0.02
    g.b(B2, -0.80, 0.80, yc - 0.80, yc + 0.80, 0.90, 0.96)
    for k in range(5):
        u = -0.80 + 0.40 * k
        g.b(B1, u - 0.07, u + 0.07, yc - 0.80, yc + 0.80, 0.96, 1.06)
        g.b(B1, -0.80, 0.80, yc + u - 0.07, yc + u + 0.07, 0.96, 1.06)
    g.b(GL, -0.34, 0.34, yc - 0.34, yc + 0.34, 0.96, 1.00)
    g.b(GL, -0.12, 0.12, yc - 0.60, yc + 0.40, 1.04, 1.08)
    g.b(B3, -0.20, 0.20, yc - 0.10, yc + 0.22, 1.06, 1.20)
    g.b(B3, -0.14, 0.14, yc - 0.04, yc + 0.16, 1.20, 1.26)
    top = 0.94
    # stacked waffles with grid
    for j, (y0, r) in enumerate(((top, 0.86), (top + 0.24, 0.74))):
        g.hull(B1, octprism(y0, y0 + 0.20, r, r))
        for k in range(-2, 3):
            u = k * r * 0.34
            g.b(B2, u - 0.04, u + 0.04, y0 + 0.20, y0 + 0.24, -r * 0.82, r * 0.82, flat=True)
            g.b(B2, -r * 0.82, r * 0.82, y0 + 0.20, y0 + 0.24, u - 0.04, u + 0.04, flat=True)
    y = top + 0.48
    g.b(B3, -0.26, 0.26, y, y + 0.16, -0.26, 0.26)                         # butter pat
    g.b(B3, -0.18, 0.18, y + 0.16, y + 0.22, -0.18, 0.18)
    # syrup drips down the front and sides (glow)
    for (x, z, ln) in ((-0.50, 0.88, 0.50), (0.30, 0.88, 0.80), (0.0, 0.88, 0.30), (0.88, 0.30, 0.60), (-0.88, -0.20, 0.70)):
        g.b(GL, x - 0.07, x + 0.07, top + 0.20 - ln, top + 0.22, z - 0.07, z + 0.07)
        g.b(GL, x - 0.10, x + 0.10, top + 0.20 - ln - 0.12, top + 0.20 - ln, z - 0.10, z + 0.10)
    g.b(GL, -0.30, 0.30, y + 0.22, y + 0.26, -0.30, 0.30)
    plinth(g, L, y=-1.33)
    # rings: waffle grid band + syrup/berry orbit
    ring2(g, R1, 1.50, 0.22, 0.14, n=16, nodes=0.09)
    for i in range(8):
        a = TAU * i / 8
        g.ob(R1, (1.50 * math.cos(a), 1.50 * math.sin(a), 0), (0.05, 0.13, 0.10), rot=(0, 0, a))
    ring2(g, R2, 1.22, 0.07, 0.08, n=12)
    orbs(g, R2, 1.22, 6, 0.12, rot=math.pi / 6)


def core_beetle(g, R, L):
    """BEETLE (Bootloop): scarab on a crystal pedestal, rhino horn, emerald shell, leg ring"""
    def heart(g, R):
        # domed scarab shell (two elytra), head + horn
        g.vsphere(B1, (0.0, 0.08, -0.05), (0.74, 0.58, 0.74), n=4)
        g.b(GL, -0.62, 0.62, -0.06, 0.02, -0.66, 0.66)
        g.b(D, -0.03, 0.03, -0.30, 0.68, -0.70, 0.70, flat=True)             # elytra split
        g.b(GL, -0.02, 0.02, 0.10, 0.66, 0.30, 0.72)
        g.b(B2, -0.34, 0.34, -0.20, 0.20, 0.56, 0.86)                        # head
        g.b(EY, 0.18, 0.30, 0.00, 0.12, 0.84, 0.88, sym=True)
        g.taper(B2, (0, 0.10, 0.80), (0, 1.05, 1.16), 0.30, 0.24, 0.07, 0.07, up=(1, 0, 0))   # horn
        g.taper(B3, (0, 1.00, 1.12), (0, 1.32, 0.90), 0.09, 0.07, 0.03, 0.03, up=(1, 0, 0))
        for k in range(3):                                                    # shell spots
            g.b(B3, 0.24 + 0.06 * k, 0.38 + 0.06 * k, 0.38 - 0.16 * k, 0.48 - 0.16 * k, 0.10 - 0.18 * k, 0.24 - 0.18 * k, sym=True)
        for k in range(3):                                                    # legs
            z = 0.36 - 0.36 * k
            g.st(D, (0.50, -0.20, z), (0.86, -0.56, z + 0.12), 0.08, 0.08, sym=True)
    cb.crystal(g, R, body=B3, heart=heart, claws=False)
    # pincer claws as rings: 6 mandible hooks on ring 1, inner chitin ring 2
    ring2(g, R1, 1.42, 0.14, 0.12, n=12, nodes=0.08)
    for i in range(6):
        a = TAU * i / 6
        p0 = pol(1.42, a); p1 = pol(1.80, a + 0.25)
        g.taper(R1, (p0[0], p0[1], 0), (p1[0], p1[1], 0), 0.18, 0.10, 0.04, 0.06)
    ring2(g, R2, 1.16, 0.08, 0.08, n=12)
    orbs(g, R2, 1.16, 6, 0.10)


def core_fiber(g, R, L):
    """FIBER (Burnout): fusion reactor bursting a fan of fibre-optic strands, optic node rings"""
    cb.reactor(g, R, body=B1, skip=('top',))
    y = 1.12
    g.hull(D, octprism(y, y + 0.14, 0.70, 0.56))
    g.hull(B2, octprism(y + 0.14, y + 0.26, 0.42, 0.34))
    # fibre bundle: dark sheath strands with glowing tips fanning up/out
    for i in range(9):
        a = math.radians(-60 + 15 * i)
        ln = 0.95 + 0.15 * math.cos(a * 2)
        tip = (math.sin(a) * ln, y + 0.26 + math.cos(a) * ln, 0.10 * ((i % 3) - 1))
        g.st(B2, (0, y + 0.26, 0), tip, 0.06, 0.06)
        g.b(GL, tip[0] - 0.07, tip[0] + 0.07, tip[1] - 0.07, tip[1] + 0.07, tip[2] - 0.07, tip[2] + 0.07)
    plinth(g, L, y=-1.36)
    # side optic emitters
    for sx in (-1, 1):
        g.b(D, sx * 0.92, sx * 1.14, -0.40, 0.40, -0.18, 0.18)
        g.b(GL, sx * 1.14, sx * 1.18, -0.30, 0.30, -0.10, 0.10)
    ring2(g, R1, 1.52, 0.10, 0.10, n=16, nodes=0.07)
    spikes(g, R1, 1.58, 8, 0.24, 0.09, rot=math.pi / 8)
    ring2(g, R2, 1.28, 0.06, 0.06, n=16)
    orbs(g, R2, 1.28, 8, 0.09, rot=0.0)


def core_bigtop(g, R, L):
    """BIGTOP (Burnout): circus tent reactor, striped canopy, pennant, carousel rings with stars"""
    cb.reactor(g, R, body=B1, skip=('top',))
    y = 1.12
    # striped conical canopy (8 slices alternating red / white)
    for i in range(8):
        a0 = TAU * i / 8 + math.pi / 8; a1 = a0 + TAU / 8
        k = B2 if i % 2 == 0 else B3
        pts = [(1.05 * math.cos(a0), y, 1.05 * math.sin(a0)), (1.05 * math.cos(a1), y, 1.05 * math.sin(a1)),
               (1.05 * math.cos(a0), y + 0.10, 1.05 * math.sin(a0)), (1.05 * math.cos(a1), y + 0.10, 1.05 * math.sin(a1)),
               (0.0, y + 0.85, 0.0)]
        g.hull(k, pts)
    for i in range(8):                                                        # scalloped valance
        a = TAU * i / 8
        g.ob(A, (1.0 * math.cos(a), y - 0.06, 1.0 * math.sin(a)), (0.18, 0.08, 0.05), rot=(0, -a + math.pi / 2, 0))
    g.b(D, -0.04, 0.04, y + 0.80, y + 1.30, -0.04, 0.04)                     # pole + pennant
    g.hull(GL, [(0.04, y + 1.28, 0), (0.04, y + 1.06, 0), (0.46, y + 1.18, 0), (0.04, y + 1.28, 0.03), (0.04, y + 1.06, 0.03)])
    g.b(A, -0.08, 0.08, y + 1.28, y + 1.36, -0.08, 0.08)
    plinth(g, L, y=-1.36)
    # carousel: ring 1 with stars, ring 2 with balls
    ring2(g, R1, 1.50, 0.14, 0.12, n=16, nodes=0.08)
    for i in range(5):
        a = TAU * i / 5 + math.pi / 2
        cx, cy = pol(1.50, a)
        for j in range(5):
            b = a + TAU * j / 5
            g.taper(R1, (cx, cy, 0.08), (cx + 0.22 * math.cos(b), cy + 0.22 * math.sin(b), 0.08), 0.14, 0.08, 0.03, 0.05)
    ring2(g, R2, 1.24, 0.07, 0.07, n=16)
    orbs(g, R2, 1.24, 8, 0.11)


def core_toast(g, R, L):
    """TOAST (Data Loss): chrome toaster power cell with glowing slices popping out, crumb rings, fins"""
    cb.cell(g, R, body=B1, skip=('terminals', 'handle'))
    y = 0.95
    g.b(D, -0.70, 0.70, y, y + 0.06, -0.40, 0.40)
    for x in (-0.36, 0.36):                                                   # two slices popping out
        g.b(D, x - 0.32, x + 0.32, y + 0.06, y + 0.12, -0.16, 0.16)
        g.b(B2, x - 0.30, x + 0.30, y - 0.10, y + 0.96, -0.10, 0.10)          # crust
        g.b(B3, x - 0.25, x + 0.25, y - 0.06, y + 0.92, -0.11, 0.11)          # crumb
        g.vsphere(B2, (x, y + 0.98, 0.0), (0.30, 0.14, 0.10), n=2)
        g.vsphere(B3, (x, y + 0.98, 0.0), (0.25, 0.10, 0.11), n=2)
        g.b(GL, x - 0.16, x + 0.16, y + 0.36, y + 0.70, 0.11, 0.13)           # glowing toast mark
        g.b(GL, x - 0.04, x + 0.04, y + 0.28, y + 0.78, 0.11, 0.13)
        g.b(B4, x - 0.14, x + 0.14, y + 1.06, y + 1.16, -0.12, 0.12)          # butter
    for sx in (-1, 1):                                                        # lever + dial
        g.b(D, sx * 0.80, sx * 0.92, -0.50, 0.40, -0.10, 0.10)
        g.b(A, sx * 0.92, sx * 1.10, 0.20, 0.34, -0.12, 0.12)
    wings(g, B1, L, root=(0.90, -0.10, -0.40), n=3, span=0.8, edge=A, tip=GL, up=0.4)
    plinth(g, L, y=-1.36, r=1.0)
    ring2(g, R1, 1.55, 0.18, 0.12, n=16, nodes=0.08)
    orbs(g, R1, 1.55, 8, 0.12, rot=math.pi / 8, t=0.16)
    ring2(g, R2, 1.26, 0.06, 0.06, n=16)
    spikes(g, R2, 1.20, 12, -0.22, 0.06, rot=0.0)


def core_hornet(g, R, L):
    """HORNET (Data Loss): striped gyro gate, hornet heart with stinger, glowing wings, honeycomb rings"""
    def heart(g, R):
        for k, y in enumerate((-0.36, -0.12, 0.12, 0.36)):
            g.b(B1 if k % 2 == 0 else D, -0.34 + 0.04 * abs(k - 1.5), 0.34 - 0.04 * abs(k - 1.5), y - 0.12, y + 0.12, -0.30, 0.30)
        g.b(B1, -0.24, 0.24, 0.48, 0.74, -0.24, 0.24)                         # head
        g.b(EY, 0.10, 0.24, 0.56, 0.70, 0.22, 0.27, sym=True)
        g.taper(D, (0, -0.48, 0.10), (0, -0.92, 0.28), 0.18, 0.18, 0.03, 0.03, up=(1, 0, 0))   # stinger
        g.b(GL, -0.04, 0.04, -0.98, -0.86, 0.24, 0.32)
    cb.gyro(g, R, body=B1, heart=heart, skip=('top',))
    for x in (-1.20, -0.60, 0.0, 0.60, 1.20):                                 # hazard stripes on the top bar
        g.b(D, x - 0.14, x + 0.14, 1.00, 1.16, -0.40, 0.40)
        g.b(B1, x + 0.14, x + 0.30, 1.00, 1.16, -0.40, 0.40) if x < 1.2 else None
    # glowing veined wings
    for k, (ang, ln) in enumerate(((35, 1.25), (65, 1.05))):
        a = math.radians(ang)
        tip = (0.50 + ln * math.cos(a), 1.10 + ln * math.sin(a), -0.40)
        g.taper(GL, (0.40, 1.10, -0.40), tip, 0.36, 0.04, 0.16, 0.04, sym=True)
        g.taper(D, (0.40, 1.10, -0.36), tip, 0.06, 0.06, 0.03, 0.03, sym=True)
    g.taper(D, (0.0, 1.16, 0.30), (0.0, 1.70, 0.60), 0.06, 0.06, 0.03, 0.03, sym=False)  # antenna
    g.taper(D, (0.10, 1.16, 0.30), (0.32, 1.66, 0.56), 0.05, 0.05, 0.03, 0.03, sym=True)
    plinth(g, L, y=-1.35, r=1.0)
    # honeycomb ring (hex cells) + inner stripe ring
    ring2(g, R1, 1.60, 0.12, 0.10, n=12)
    for i in range(12):
        cx, cy = pol(1.60, TAU * i / 12)
        g.ring_xy(R1, cx, cy, 0.10, 0.16, -0.08, 0.08, n=6, rot=0.0)
    ring2(g, R2, 1.28, 0.10, 0.08, n=12, nodes=0.07)


def core_jester(g, R, L):
    """JESTER (Wipeout): crystal plinth with grinning mask heart, 3-point belled hat, card-suit ring"""
    def heart(g, R):
        g.vsphere(B4, (0.0, 0.10, 0.10), (0.44, 0.50, 0.30), n=3)            # mask
        for sx in (-1, 1):
            g.hull(D, [(sx * 0.10, 0.28, 0.40), (sx * 0.30, 0.22, 0.40), (sx * 0.20, 0.38, 0.40),
                       (sx * 0.10, 0.28, 0.44), (sx * 0.30, 0.22, 0.44), (sx * 0.20, 0.38, 0.44)])
            g.b(EY, sx * 0.14, sx * 0.24, 0.26, 0.32, 0.43, 0.46)
        for k in range(5):                                                    # grin
            x = -0.28 + 0.14 * k
            g.b(D, x - 0.05, x + 0.05, -0.10 + 0.05 * abs(k - 2) ** 1.4, -0.02 + 0.05 * abs(k - 2) ** 1.4, 0.38, 0.43)
        g.b(B2, -0.08, 0.08, 0.50, 0.62, 0.32, 0.40)                          # diamond on forehead
    cb.crystal(g, R, body=B1, heart=heart, claws=True)
    # harlequin diamonds on the pedestal front
    for k in range(4):
        x = -0.54 + 0.36 * k
        g.hull(B2 if k % 2 else B3, [(x, -1.01, 0.87), (x + 0.18, -0.86, 0.87), (x, -0.86 + 0.15 - 0.15, 0.87),
                                    (x, -0.71, 0.87), (x - 0.18, -0.86, 0.87),
                                    (x, -1.01, 0.91), (x + 0.18, -0.86, 0.91), (x, -0.71, 0.91), (x - 0.18, -0.86, 0.91)])
    # three-point jester hat
    y = 0.62
    g.hull(B2, octprism(y, y + 0.16, 0.48, 0.40))
    for i, (dx, col) in enumerate(((-1, B2), (0, B3), (1, B2))):
        a = (y + 0.16)
        tip = (dx * 0.95, a + (0.95 if dx == 0 else 0.55), -0.10 if dx else 0.0)
        mid = (dx * 0.35, a + (0.70 if dx == 0 else 0.55), 0.0)
        g.taper(col, (dx * 0.18, a, 0.0), mid, 0.40, 0.36, 0.26, 0.24, up=(0, 0, 1))
        g.taper(col, mid, tip, 0.26, 0.24, 0.08, 0.08, up=(0, 0, 1))
        g.vsphere(A, tip, 0.13, n=2)
        g.b(GL, tip[0] - 0.05, tip[0] + 0.05, tip[1] - 0.16, tip[1] - 0.12, tip[2] - 0.05, tip[2] + 0.12)
    plinth(g, L, y=-1.35, r=1.0)
    # card-suit ring: 4 pips (hull diamonds) + node ring, inner checker ring
    ring2(g, R1, 1.58, 0.12, 0.10, n=16, nodes=0.07)
    for i in range(4):
        cx, cy = pol(1.58, TAU * i / 4 + math.pi / 4)
        g.hull(R1, [(cx, cy + 0.30, z) for z in (-0.08, 0.08)] + [(cx, cy - 0.30, z) for z in (-0.08, 0.08)] +
                   [(cx + 0.20, cy, z) for z in (-0.08, 0.08)] + [(cx - 0.20, cy, z) for z in (-0.08, 0.08)])
    ring2(g, R2, 1.28, 0.10, 0.08, n=16)
    orbs(g, R2, 1.28, 8, 0.10, rot=math.pi / 8)
    if L >= 3:
        wings(g, B3, L, root=(0.92, -0.30, -0.40), n=3, span=0.75, edge=B2, tip=A, up=0.4)


def core_angler(g, R, L):
    """ANGLER (Wipeout): reactor in an anglerfish jaw, fangs, arching lure with glowing bulb, bubble rings"""
    cb.reactor(g, R, body=B1, skip=('top',))
    # upper jaw / skull cap
    y = 1.12
    g.hull(B1, octprism(y, y + 0.30, 1.0, 0.80))
    g.hull(B2, octprism(y + 0.30, y + 0.44, 0.80, 0.50))
    for i in range(9):                                                        # fangs around the jaw rim (front half)
        a = math.radians(20 + 140 * i / 8)
        x, z = 0.98 * math.cos(a), 0.98 * math.sin(a)
        g.taper(B3, (x, y + 0.04, z), (x * 0.96, y - 0.32 - 0.10 * (i % 2), z * 0.96), 0.12, 0.10, 0.02, 0.02, up=(math.cos(a), 0, math.sin(a)))
    for i in range(9):                                                        # lower fangs pointing up
        a = math.radians(30 + 120 * i / 8)
        x, z = 0.98 * math.cos(a), 0.98 * math.sin(a)
        g.taper(B3, (x, -1.12, z), (x * 0.96, -0.80 - 0.08 * (i % 2), z * 0.96), 0.12, 0.10, 0.02, 0.02, up=(math.cos(a), 0, math.sin(a)))
    for sx in (-1, 1):                                                        # eyes + fins
        g.b(D, sx * 0.40, sx * 0.70, y + 0.18, y + 0.40, 0.60, 0.80)
        g.b(EY, sx * 0.46, sx * 0.64, y + 0.22, y + 0.36, 0.78, 0.84)
        g.hull(B2, [(sx * 0.96, 0.30, -0.10), (sx * 0.96, -0.30, -0.30), (sx * 1.50, 0.50, -0.50), (sx * 1.40, -0.40, -0.60),
                    (sx * 0.96, 0.30, -0.16), (sx * 1.50, 0.50, -0.54)])
    # lure: arching stalk to a big glowing bulb in front-top
    pts = [(0, y + 0.44, -0.20), (0, y + 0.90, -0.10), (0, y + 1.14, 0.30), (0, y + 1.02, 0.70), (0, y + 0.74, 0.90)]
    g.chain(D, pts, 0.07, 0.05)
    g.vsphere(GL, (0, y + 0.56, 0.95), 0.20, n=3)
    g.b(A, -0.10, 0.10, y + 0.74, y + 0.80, 0.85, 1.05)
    plinth(g, L, y=-1.36)
    # bubble ring + inner node ring
    ring2(g, R1, 1.62, 0.08, 0.08, n=16)
    for i in range(10):
        cx, cy = pol(1.62, TAU * i / 10)
        g.vsphere(R1, (cx, cy, 0), 0.12 + 0.05 * (i % 2), n=2)
    ring2(g, R2, 1.32, 0.12, 0.10, n=16, nodes=0.08)
    if L >= 3:
        spikes(g, R2, 1.38, 10, 0.20, 0.08)


def core_coolant(g, R, L):
    """COOLANT (Shutdown): cryo tank with coiled glowing tubes, frost-spike crown, ice wings, snowflake ring"""
    def heart(g, R):
        g.hull(GL, octprism(-0.80, 0.80, 0.40, 0.40))
        for k in range(7):                                                    # coiled tube (helix of bricks)
            for j in range(6):
                t = k * 6 + j
                a = t * TAU / 6
                yy = -0.78 + t * 1.56 / 42
                g.b(B2, 0.52 * math.cos(a) - 0.06, 0.52 * math.cos(a) + 0.06, yy - 0.05, yy + 0.05, 0.52 * math.sin(a) - 0.06, 0.52 * math.sin(a) + 0.06)
    cb.reactor(g, R, body=B1, heart=heart, skip=('top',))
    y = 1.12
    g.hull(D, octprism(y, y + 0.14, 0.86, 0.70))
    # frost-spike crown: ice crystals of different heights
    for i, (x, z, h, r) in enumerate(((0, 0, 1.10, 0.22), (0.42, 0.14, 0.70, 0.15), (-0.40, 0.18, 0.80, 0.16), (0.24, -0.38, 0.62, 0.13),
                                      (-0.26, -0.36, 0.58, 0.12), (0.56, -0.12, 0.44, 0.10), (-0.58, -0.08, 0.48, 0.10))):
        g.hull(B3 if i % 2 else B2, [(x + q[0], q[1], z + q[2]) for q in gem(r, y + 0.14 + h, y + 0.10, y + 0.14 + h * 0.2, y + 0.14 + h * 0.6, n=6, rot=0.3 * i)])
    g.hull(GL, gem(0.10, y + 1.40, y + 1.00, y + 1.12, y + 1.20, n=4))
    wings(g, B3, L, root=(0.95, 0.10, -0.40), n=5, span=1.0, edge=B2, tip=GL, up=0.55)
    plinth(g, L, y=-1.36)
    # snowflake ring: 6 branched arms on ring 1, frost ring 2
    ring2(g, R1, 1.66, 0.12, 0.10, n=12, nodes=0.08)
    for i in range(6):
        a = TAU * i / 6
        c, s = math.cos(a), math.sin(a)
        p0 = (1.66 * c, 1.66 * s); p1 = (2.06 * c, 2.06 * s)
        g.st(R1, (p0[0], p0[1], 0), (p1[0], p1[1], 0), 0.09, 0.08)
        for dv in (-1, 1):
            b = a + dv * 0.6
            q0 = (1.88 * c, 1.88 * s)
            g.st(R1, (q0[0], q0[1], 0), (q0[0] + 0.18 * math.cos(b), q0[1] + 0.18 * math.sin(b), 0), 0.06, 0.06)
    ring2(g, R2, 1.32, 0.08, 0.08, n=12)
    spikes(g, R2, 1.36, 12, 0.18, 0.07, rot=math.pi / 12)


def core_griffin(g, R, L):
    """GRIFFIN (Flatline): royal gold crystal shrine, eagle-head gem, huge feathered wings, lion claws, crown"""
    def heart(g, R):
        g.hull(GL, gem(0.40, 0.95, -0.72, -0.30, 0.30, n=6))
        # eagle head in front of the gem
        g.b(B1, -0.24, 0.24, 0.02, 0.48, 0.30, 0.66)
        g.b(B1, -0.18, 0.18, 0.48, 0.60, 0.30, 0.56)
        g.hull(B4, [(-0.12, 0.30, 0.66), (0.12, 0.30, 0.66), (-0.10, 0.12, 0.66), (0.10, 0.12, 0.66), (0, 0.06, 0.92), (0, 0.24, 0.92)])
        g.b(EY, 0.12, 0.22, 0.30, 0.40, 0.64, 0.68, sym=True)
        for k in range(3):                                                    # crest feathers
            g.taper(B1, (0.0 + 0.10 * (k - 1), 0.56, 0.36), (0.18 * (k - 1), 0.88, 0.16), 0.10, 0.06, 0.03, 0.03)
    cb.crystal(g, R, body=B2, heart=heart, claws=True)
    crown(g, L, 0.98, r=0.48, kind=B4)
    wings(g, B1, L, root=(0.92, 0.0, -0.30), n=6, span=1.20, edge=B4, tip=GL, up=0.80)
    plinth(g, L, y=-1.35)
    for sx in (-1, 1):                                                        # lion paws on the pedestal corners
        g.b(B2, sx * 0.60, sx * 1.02, -1.35, -1.10, 0.62, 1.02)
        for k in range(3):
            x = sx * (0.66 + 0.12 * k)
            g.taper(B4, (x, -1.24, 1.02), (x, -1.32, 1.20), 0.08, 0.08, 0.02, 0.02)
    # sun-ray ring + feather ring
    ring2(g, R1, 1.78, 0.12, 0.12, n=16, nodes=0.09)
    spikes(g, R1, 1.84, 16, 0.30, 0.12, rot=0.0)
    ring2(g, R2, 1.40, 0.10, 0.08, n=16)
    for i in range(8):
        a = TAU * i / 8 + math.pi / 8
        p0 = pol(1.40, a); p1 = pol(1.40, a + 0.35)
        g.taper(R2, (p0[0], p0[1], 0.0), (p1[0] * 0.92, p1[1] * 0.92, 0.0), 0.22, 0.06, 0.04, 0.04)


def core_mecha(g, R, L):
    """MECHA (Flatline): super-robot head vault - V-fin crest, visor eyes, face vents, shoulder armour, gear rings"""
    def heart(g, R):
        g.b(GL, -0.40, 0.40, -0.40, 0.40, -0.40, 0.40)
    cb.cube(g, R, body=B1, heart=heart, skip=('crown',))
    top = 0.94
    # helmet
    g.b(B1, -0.72, 0.72, top, top + 0.26, -0.72, 0.72)
    g.b(B2, -0.18, 0.18, top + 0.26, top + 0.40, -0.60, 0.78)                # crest ridge
    g.b(B3, -0.12, 0.12, top + 0.10, top + 0.46, 0.74, 0.92)                 # forehead jewel
    g.b(GL, -0.07, 0.07, top + 0.18, top + 0.38, 0.90, 0.95)
    for sx in (-1, 1):                                                        # V-fin
        g.taper(B4, (sx * 0.08, top + 0.36, 0.86), (sx * 1.05, top + 1.15, 0.76), 0.18, 0.08, 0.06, 0.05, up=(0, 0, 1))
    g.b(D, -0.70, 0.70, 0.26, 0.48, 0.92, 0.98)                               # visor band
    g.b(EY, -0.58, -0.14, 0.30, 0.42, 0.97, 1.01)
    g.b(EY, 0.14, 0.58, 0.30, 0.42, 0.97, 1.01)
    for k in range(3):                                                        # faceplate vents
        g.b(B2, -0.36, 0.36, -0.30 - 0.14 * k, -0.22 - 0.14 * k, 0.92, 0.98)
    for sx in (-1, 1):                                                        # shoulder armour blocks + thrusters
        g.b(B2, sx * 0.94, sx * 1.36, -0.30, 0.66, -0.50, 0.50)
        g.b(B3, sx * 0.96, sx * 1.40, 0.66, 0.80, -0.54, 0.54)
        g.b(B1, sx * 1.36, sx * 1.46, -0.20, 0.56, -0.36, 0.36)
        g.b(D, sx * 1.00, sx * 1.30, -0.62, -0.30, -0.30, 0.30)
        g.b(GL, sx * 1.04, sx * 1.26, -0.66, -0.62, -0.26, 0.26)
        g.b(A, sx * 1.46, sx * 1.50, 0.0, 0.40, -0.20, 0.20)
    wings(g, B1, L, root=(0.90, 0.30, -0.70), n=5, span=1.0, edge=B3, tip=GL, up=0.6)
    plinth(g, L, y=-1.35)
    # gear ring (teeth) + inner bearing ring
    ring2(g, R1, 1.72, 0.20, 0.14, n=16)
    for i in range(16):
        a = TAU * i / 16
        g.ob(R1, (1.86 * math.cos(a), 1.86 * math.sin(a), 0), (0.09, 0.08, 0.07), rot=(0, 0, a))
    ring2(g, R2, 1.38, 0.10, 0.10, n=12, nodes=0.09)
    spikes(g, R2, 1.30, 6, -0.24, 0.10, rot=math.pi / 6)


def core_chimera(g, R, L):
    """CHIMERA (Flatline, the last crate): lion-mane ring, goat horns, serpent tail, triple-eye heart, crown, bat wings"""
    def heart(g, R):
        g.vsphere(GL, (0, -0.05, 0), 0.44, n=3)
        for (x, y) in ((-0.22, 0.10), (0.22, 0.10), (0.0, -0.22)):            # three slit eyes
            g.b(D, x - 0.04, x + 0.04, y - 0.12, y + 0.12, 0.42, 0.48)
            g.b(B4, x - 0.10, x + 0.10, y - 0.14, y + 0.14, 0.38, 0.42)
    cb.gyro(g, R, body=B1, heart=heart, skip=('top',))
    g.b(D, -1.46, 1.46, 1.00, 1.18, -0.40, 0.40)
    g.b(B2, -1.20, 1.20, 1.18, 1.30, -0.30, 0.30)
    crown(g, L, 1.30, r=0.48, kind=B4)
    for sx in (-1, 1):                                                        # goat horns curling out of the posts
        g.chain(B3, [(sx * 1.25, 1.20, 0.0), (sx * 1.55, 1.55, -0.10), (sx * 1.95, 1.60, -0.10), (sx * 2.10, 1.30, 0.0), (sx * 1.95, 1.05, 0.10)], 0.14, 0.05)
    # serpent tail coiling under the base with a head
    g.chain(B4, [(-1.20, -1.30, -0.40), (-0.60, -1.55, -0.60), (0.20, -1.60, -0.50), (0.90, -1.50, -0.10), (1.30, -1.20, 0.30), (1.40, -0.85, 0.55)], 0.12, 0.08)
    g.b(B4, 1.28, 1.56, -0.86, -0.66, 0.48, 0.80)
    g.b(EY, 1.30, 1.36, -0.78, -0.72, 0.78, 0.82); g.b(EY, 1.48, 1.54, -0.78, -0.72, 0.78, 0.82)
    g.taper(B3, (1.42, -0.86, 0.78), (1.42, -1.02, 0.92), 0.06, 0.06, 0.02, 0.02)
    # bat/dragon wings
    WS = ((5, 1.55), (32, 1.95), (58, 1.80), (82, 1.30))
    tips = []
    for k, (ang, ln) in enumerate(WS):
        a = math.radians(ang)
        tip = (1.0 + ln * math.cos(a), 0.40 + ln * math.sin(a), -0.30)
        tips.append(tip)
        g.st(D, (1.0, 0.40, -0.30), tip, 0.10, 0.10, sym=True)
        g.spike(A, tip, (tip[0] + 0.25 * math.cos(a), tip[1] + 0.25 * math.sin(a), -0.30), 0.12, sym=True)
    for t0, t1 in zip(tips[:-1], tips[1:]):                                   # membrane panels between fingers
        mid = ((t0[0] + t1[0]) / 2 * 0.86 + 0.14, (t0[1] + t1[1]) / 2 * 0.86 + 0.06, -0.34)
        g.hull(B2, [(1.0, 0.40, -0.32), (1.0, 0.40, -0.36), (t0[0], t0[1], -0.32), (t0[0], t0[1], -0.36), (t1[0], t1[1], -0.32),
                    (t1[0], t1[1], -0.36), mid], sym=True)
        g.b(GL, mid[0] - 0.05, mid[0] + 0.05, mid[1] - 0.05, mid[1] + 0.05, -0.31, -0.28, sym=True)
    plinth(g, L, y=-1.35)
    # lion mane ring (big alternating spikes) + inner fang ring
    ring2(g, R1, 1.78, 0.18, 0.14, n=16, nodes=0.09)
    for i in range(16):
        a = TAU * i / 16
        ln = 0.42 if i % 2 == 0 else 0.26
        c, s = math.cos(a), math.sin(a)
        g.spike(R1, (1.84 * c, 1.84 * s, 0), ((1.84 + ln) * c, (1.84 + ln) * s, -0.05), 0.20, 0.10)
    ring2(g, R2, 1.42, 0.10, 0.10, n=12, nodes=0.08)
    spikes(g, R2, 1.36, 12, -0.22, 0.08, rot=math.pi / 12)


# ======================================================================== CORE-ONLY THEMES (ranks 7..12)

def core_patch(g, R, L):
    """PATCH (Tower, Overflow): power cell with a giant connector plug on top + patch cable loop, bandage patch"""
    cb.cell(g, R, body=B1, skip=('terminals', 'handle'))
    y = 0.95
    g.b(D, -0.40, 0.40, y, y + 0.30, -0.26, 0.26)                            # plug housing
    g.b(B2, -0.34, 0.34, y + 0.30, y + 0.56, -0.22, 0.22)
    for x in (-0.18, 0.0, 0.18):                                              # pins
        g.b(A, x - 0.04, x + 0.04, y + 0.56, y + 0.80, -0.04, 0.04)
    g.b(GL, -0.30, 0.30, y + 0.40, y + 0.46, 0.22, 0.24)
    g.cable([(-0.40, y + 0.15, 0.0), (-0.90, y + 0.10, 0.0), (-1.00, 0.30, 0.20), (-0.90, -0.40, 0.40)], sz=0.12, kinds=(B2, B2, D))
    # bandage cross patch on the side
    g.b(B3, 0.78, 0.84, -0.10, 0.50, -0.42, 0.42, flat=True)
    g.b(B3, 0.78, 0.86, -0.26, 0.66, -0.12, 0.12)
    ring2(g, R1, 1.20, 0.08, 0.08, n=12, nodes=0.07)


def core_clutch(g, R, L):
    """CLUTCH (Tower, Root): gyro gate holding a glowing gamepad heart, joystick topper"""
    def heart(g, R):
        g.b(B2, -0.72, 0.72, -0.30, 0.30, -0.20, 0.20)                        # gamepad body
        for sx in (-1, 1):
            g.b(B2, sx * 0.44, sx * 0.86, -0.62, 0.16, -0.20, 0.20)           # grips
            g.b(D, sx * 0.20, sx * 0.40, 0.30, 0.38, -0.12, 0.12)             # bumpers
        g.b(D, -0.53, -0.43, -0.18, 0.18, 0.20, 0.25); g.b(D, -0.66, -0.30, -0.05, 0.05, 0.20, 0.25)   # d-pad
        for (x, y) in ((0.48, 0.13), (0.62, 0.0), (0.48, -0.13), (0.34, 0.0)):
            g.b(GL, x - 0.06, x + 0.06, y - 0.06, y + 0.06, 0.20, 0.26)
        for sx in (-1, 1):
            g.b(D, sx * 0.12 - 0.08, sx * 0.12 + 0.08, -0.24, -0.08, 0.20, 0.26)
    cb.gyro(g, R, body=B1, heart=heart)
    g.b(D, -0.10, 0.10, 1.30, 1.56, -0.10, 0.10)                              # arcade stick topper
    g.vsphere(B3, (0, 1.68, 0), 0.16, n=2)
    cb.gyro_rings(g, R)


def core_breach(g, R, L):
    """BREACH (Tower, Zero-Day): vault cube with a blown-open door and a huge glowing key"""
    def heart(g, R):
        g.b(GL, -0.30, 0.30, -0.30, 0.30, -0.30, 0.30)
    cb.cube(g, R, body=B1, heart=heart, skip=('crown',))
    # cracked open door on front, swung out
    g.hull(B2, [(0.10, -0.64, 0.92), (0.10, 0.64, 0.92), (0.10, -0.64, 1.00), (0.10, 0.64, 1.00),
                (-0.80, -0.60, 1.40), (-0.80, 0.60, 1.40), (-0.86, -0.60, 1.34), (-0.86, 0.60, 1.34)])
    g.b(GL, -0.06, 0.06, -0.60, 0.60, 0.88, 0.92)                            # leak of light
    # key topper
    top = 0.94
    g.ring_xy(A, 0.0, top + 0.86, 0.22, 0.40, -0.08, 0.08, n=8)
    g.b(A, -0.07, 0.07, top + 0.04, top + 0.50, -0.08, 0.08)
    for k, y in enumerate((top + 0.12, top + 0.28)):
        g.b(A, 0.07, 0.26 - 0.06 * k, y - 0.06, y + 0.06, -0.08, 0.08)
    g.b(GL, -0.12, 0.12, top + 0.74, top + 0.98, -0.04, 0.04)
    g.b(D, -0.30, 0.30, top, top + 0.06, -0.30, 0.30)
    ring2(g, R1, 1.30, 0.10, 0.10, n=12, nodes=0.07)


def core_hash(g, R, L):
    """HASH (Tower, Zero-Day): crypto-mining crystal ore on a pedestal, crossed pickaxes, hex chunks"""
    def heart(g, R):
        g.hull(GL, gem(0.36, 0.90, -0.72, -0.30, 0.30))
        for (x, y, z, r) in ((0.36, -0.40, 0.20, 0.18), (-0.34, -0.30, 0.10, 0.20), (0.10, -0.46, -0.36, 0.16)):
            g.hull(B2, [(x + q[0], q[1], z + q[2]) for q in gem(r, y + 0.40, y - 0.14, y, y + 0.10)])
    cb.crystal(g, R, body=B1, heart=heart, claws=False)
    for sx in (-1, 1):                                                        # crossed pickaxes behind
        g.st(B3, (sx * -0.80, -0.80, -0.70), (sx * 0.70, 1.00, -0.70), 0.10, 0.10)
        a, b = (sx * 0.70, 1.00, -0.70), (sx * 0.70, 1.00, -0.70)
        g.taper(D, (sx * 0.70 - 0.40 * sx, 1.18, -0.70), (sx * 0.70 + 0.30 * sx, 0.80, -0.70), 0.12, 0.10, 0.04, 0.06)
        g.taper(D, (sx * 0.70 - 0.40 * sx, 1.18, -0.70), (sx * 0.70 - 0.70 * sx, 1.02, -0.70), 0.12, 0.10, 0.04, 0.06)
    g.f(A, 'F', 0.92, -0.30, -0.22, -1.10, -0.86, 0, 0.04, flat=True); g.f(A, 'F', 0.92, 0.22, 0.30, -1.10, -0.86, 0, 0.04, flat=True)
    ring2(g, R1, 1.22, 0.08, 0.08, n=6, nodes=0.08, rot=math.pi / 6)


def core_furnace(g, R, L):
    """FURNACE (Tower, Zero-Day): reactor turned blast furnace - flame heart, heatsink fin topper, grate"""
    def heart(g, R):
        g.hull(GL, octprism(-0.80, 0.40, 0.42, 0.30))
        for k, (x, h) in enumerate(((-0.18, 0.90), (0.12, 1.10), (0.0, 0.70))):
            g.hull(B3, gem(0.16, 0.30 + h * 0.6, 0.10, 0.20, 0.30, n=4, rot=0.4 * k))
    cb.reactor(g, R, body=B1, heart=heart, skip=('top',))
    y = 1.12
    g.hull(D, octprism(y, y + 0.12, 0.80, 0.70))
    for k in range(7):                                                        # heatsink fins
        x = -0.54 + 0.18 * k
        g.b(B2, x - 0.04, x + 0.04, y + 0.12, y + 0.62 - 0.05 * abs(k - 3), -0.46, 0.46)
    g.b(D, -0.60, 0.60, y + 0.12, y + 0.18, -0.50, 0.50)
    g.b(A, -0.64, 0.64, y + 0.18, y + 0.22, -0.06, 0.06)
    for k in range(3):                                                        # front grate
        g.b(D, -0.40, 0.40, -0.70 + 0.14 * k, -0.64 + 0.14 * k, 0.86, 0.94)
    reactor_ring = cb.reactor_ring
    reactor_ring(g, R, 'Ring1', 1.10)


def core_cipher(g, R, L):
    """CIPHER (Tower, Overflow): vault cube locked with a big padlock heart and a combination dial"""
    cb.cube(g, R, body=B1, skip=('crown',))
    # padlock on the front
    g.ring_xy(B2, 0.0, 0.50, 0.24, 0.36, 0.96, 1.06, n=8)
    g.b(B2, -0.46, 0.46, -0.50, 0.40, 0.94, 1.14)
    g.b(D, -0.08, 0.08, -0.20, 0.10, 1.14, 1.17)
    g.b(GL, -0.04, 0.04, -0.30, -0.14, 1.14, 1.18)
    g.b(A, -0.40, 0.40, 0.30, 0.36, 1.12, 1.16)
    # combination dial topper
    top = 0.94
    g.hull(D, [(x, y, z) for (x, z) in ((0.36 * math.cos(TAU * i / 8), 0.36 * math.sin(TAU * i / 8)) for i in range(8)) for y in (top, top + 0.14)])
    g.hull(A, octprism(top + 0.14, top + 0.24, 0.26, 0.26))
    g.b(GL, -0.04, 0.04, top + 0.24, top + 0.28, 0.0, 0.24)
    ring2(g, R1, 1.30, 0.10, 0.10, n=12)
    for i in range(12):
        cx, cy = pol(1.30, TAU * i / 12)
        g.ob(R1, (cx, cy, 0.0), (0.05, 0.10, 0.08), rot=(0, 0, TAU * i / 12))


def core_omen(g, R, L):
    """OMEN (Tower, Zero-Day): dark crystal shrine with a giant all-seeing eye, thorn crown"""
    def heart(g, R):
        g.vsphere(B2, (0, 0.14, 0), 0.62, n=4)
        g.ring_xy(B3, 0.0, 0.14, 0.26, 0.42, 0.56, 0.63, n=8)
        g.b(GL, -0.20, 0.20, -0.06, 0.34, 0.60, 0.65)
        g.b(D, -0.06, 0.06, -0.02, 0.30, 0.65, 0.67)
        g.b(D, -0.64, 0.64, 0.66, 0.78, -0.36, 0.56)                           # brow lid
    cb.crystal(g, R, body=B1, heart=heart, claws=True)
    for i in range(7):                                                        # thorn crown
        a = TAU * i / 7 + math.pi / 2
        x, z = 0.30 * math.cos(a), 0.30 * math.sin(a)
        g.spike(D, (x, 0.62, z), (x * 1.8, 1.12 + 0.12 * (i % 2), z * 1.8), 0.12)
    ring2(g, R1, 1.20, 0.08, 0.08, n=12, nodes=0.06)
    spikes(g, R1, 1.24, 6, 0.20, 0.08)


def core_treat(g, R, L):
    """TREAT (Halloween, Hacked): pumpkin-orange power cell with a big wrapped candy on top"""
    cb.cell(g, R, body=B1, skip=('terminals', 'handle'))
    y = 1.12
    g.vsphere(B2, (0, y + 0.34, 0), (0.44, 0.34, 0.32), n=3)                 # candy
    for sx in (-1, 1):                                                        # wrapper twists
        g.hull(B3, [(sx * 0.36, y + 0.34, 0), (sx * 0.86, y + 0.66, 0.26), (sx * 0.86, y + 0.02, 0.26),
                    (sx * 0.86, y + 0.66, -0.26), (sx * 0.86, y + 0.02, -0.26), (sx * 0.40, y + 0.40, 0.04)])
    for x in (-0.24, 0.0, 0.24):
        g.b(GL, x - 0.05, x + 0.05, y + 0.06, y + 0.62, 0.30, 0.34)
    ring2(g, R1, 1.16, 0.08, 0.08, n=8, nodes=0.07)


def core_candy(g, R, L):
    """CANDY (Halloween, Encrypted): crystal pedestal holding a giant swirl lollipop, candy-cane posts"""
    def heart(g, R):
        g.b(B4, -0.05, 0.05, -0.72, 0.30, -0.05, 0.05)                        # stick
        g.ring_xy(B2, 0.0, 0.66, 0.0, 0.62, -0.12, 0.12, n=12)                  # lollipop disc
        for k in range(14):                                                   # swirl segments
            a0 = TAU * k / 7; a1 = a0 + TAU / 12
            r0, r1 = 0.10 + 0.034 * k, 0.17 + 0.034 * k
            q = [(r * math.cos(a), 0.66 + r * math.sin(a)) for a in (a0, a1) for r in (r0, r1)]
            g.hull(B3, [(u, v, z) for (u, v) in q for z in (0.12, 0.16)])
        g.b(GL, -0.08, 0.08, 0.58, 0.74, 0.12, 0.17)
    cb.crystal(g, R, body=B1, heart=heart, claws=False)
    for sx in (-1, 1):                                                        # candy-cane posts
        for k in range(6):
            g.b(B2 if k % 2 else B3, sx * 0.80 - 0.07, sx * 0.80 + 0.07, -0.70 + 0.18 * k, -0.52 + 0.18 * k, 0.62, 0.76)
        g.st(B3, (sx * 0.80, 0.38, 0.69), (sx * 0.60, 0.56, 0.69), 0.14, 0.14)
    ring2(g, R1, 1.22, 0.08, 0.08, n=12)
    orbs(g, R1, 1.22, 6, 0.10)


def core_boo(g, R, L):
    """BOO (Halloween, Overflow): gyro gate with a ghost heart (wavy tail, hollow eyes), ghost topper"""
    def ghost(g, c, s, kind=B2):
        x, y, z = c
        g.vsphere(kind, (x, y + 0.10 * s, z), (0.34 * s, 0.30 * s, 0.28 * s), n=3)
        g.b(kind, x - 0.34 * s, x + 0.34 * s, y - 0.30 * s, y + 0.06 * s, z - 0.24 * s, z + 0.24 * s)
        for k in range(3):
            xx = x - 0.24 * s + 0.24 * s * k
            g.b(kind, xx - 0.09 * s, xx + 0.09 * s, y - 0.42 * s, y - 0.30 * s, z - 0.20 * s, z + 0.20 * s)
        for sx in (-1, 1):
            g.b(D, x + sx * 0.10 * s - 0.06 * s, x + sx * 0.10 * s + 0.06 * s, y + 0.08 * s, y + 0.24 * s, z + 0.24 * s, z + 0.30 * s)
        g.b(D, x - 0.06 * s, x + 0.06 * s, y - 0.12 * s, y - 0.02 * s, z + 0.24 * s, z + 0.30 * s)
    def heart(g, R):
        g.vsphere(GL, (0, 0, -0.10), 0.30, n=2)
        ghost(g, (0, 0.0, 0.10), 1.2)
    cb.gyro(g, R, body=B1, heart=heart)
    ghost(g, (0, 1.70, 0), 0.8)
    ring2(g, R1, 1.25, 0.10, 0.10, n=12, nodes=0.07)


def core_wisp(g, R, L):
    """WISP (Halloween, Root): crystal pedestal with a blue flame heart, a ring of floating will-o-wisps"""
    def heart(g, R):
        g.hull(GL, gem(0.36, 1.10, -0.72, -0.30, 0.10, n=6))
        for k, (x, z, h) in enumerate(((0.24, 0.10, 0.70), (-0.22, 0.06, 0.60), (0.0, -0.22, 0.80))):
            g.hull(B2, [(x + q[0], q[1], z + q[2]) for q in gem(0.14, -0.20 + h, -0.50, -0.40, -0.30, n=4, rot=k)])
    cb.crystal(g, R, body=B1, heart=heart, claws=True)
    ring2(g, R1, 1.25, 0.05, 0.05, n=12)
    for i in range(5):                                                        # floating flames on the ring
        cx, cy = pol(1.25, TAU * i / 5 + math.pi / 2)
        g.hull(R1, [(cx + q[0], cy + q[1], q[2]) for q in gem(0.12, 0.30, -0.12, -0.04, 0.04, n=4)])


def core_bolts(g, R, L):
    """BOLTS (Halloween, Zero-Day): Frankenstein reactor - neck bolts, tesla electrodes on top, arc ring"""
    cb.reactor(g, R, body=B1, skip=('top',))
    y = 1.12
    g.hull(D, octprism(y, y + 0.12, 0.70, 0.60))
    for sx in (-1, 1):                                                        # tesla electrodes
        g.b(D, sx * 0.40 - 0.06, sx * 0.40 + 0.06, y + 0.12, y + 0.70, -0.06, 0.06)
        g.vsphere(A, (sx * 0.40, y + 0.82, 0), 0.14, n=2)
        for k in range(3):
            g.b(B2, sx * 0.40 - 0.12, sx * 0.40 + 0.12, y + 0.22 + 0.14 * k, y + 0.28 + 0.14 * k, -0.12, 0.12)
    g.hull(GL, [(-0.30, y + 0.86, 0), (-0.10, y + 1.00, 0), (0.06, y + 0.84, 0), (0.30, y + 0.94, 0),
                (-0.30, y + 0.90, 0.03), (0.30, y + 0.98, 0.03)])                # arc
    for sx in (-1, 1):                                                        # neck bolts on the sides
        g.b(B2, sx * 0.90, sx * 1.30, -0.12, 0.12, -0.12, 0.12)
        g.b(B2, sx * 1.30, sx * 1.42, -0.20, 0.20, -0.20, 0.20)
        g.b(GL, sx * 1.42, sx * 1.45, -0.08, 0.08, -0.08, 0.08)
    ring2(g, R1, 1.24, 0.06, 0.06, n=8)
    for i in range(4):
        a = TAU * i / 4
        p0, p1, p2 = pol(1.24, a), pol(1.40, a + 0.15), pol(1.10, a + 0.30)
        g.st(R1, (p0[0], p0[1], 0), (p1[0], p1[1], 0), 0.06, 0.06)
        g.st(R1, (p1[0], p1[1], 0), (p2[0], p2[1], 0), 0.06, 0.06)


def core_bones(g, R, L):
    """BONES (Halloween, Kernel): vault cube with a skull heart, crossbones on top, rib-cage ring"""
    def heart(g, R):
        g.b(GL, -0.30, 0.30, -0.30, 0.30, -0.30, 0.30)
    cb.cube(g, R, body=B1, skip=('crown',), heart=heart)
    # skull on the front
    g.vsphere(B2, (0, 0.14, 0.98), (0.42, 0.36, 0.14), n=3)
    g.b(B2, -0.28, 0.28, -0.40, -0.10, 0.90, 1.10)
    for sx in (-1, 1):
        g.b(D, sx * 0.08, sx * 0.26, 0.04, 0.24, 1.08, 1.13)
        g.b(GL, sx * 0.13, sx * 0.21, 0.09, 0.19, 1.12, 1.14)
    g.hull(D, [(-0.06, -0.08, 1.10), (0.06, -0.08, 1.10), (0, 0.02, 1.10), (-0.06, -0.08, 1.13), (0.06, -0.08, 1.13), (0, 0.02, 1.13)])
    for k in range(4):
        x = -0.18 + 0.12 * k
        g.b(D, x - 0.02, x + 0.02, -0.38, -0.18, 1.10, 1.12)
    # crossbones on top
    top = 0.94
    for sx in (-1, 1):
        g.st(B2, (-0.70 * sx, top + 0.10, -0.55), (0.70 * sx, top + 0.10, 0.55), 0.12, 0.12, up=(0, 1, 0))
        for e in (-1, 1):
            c = (e * 0.70 * sx, top + 0.10, e * 0.55)
            g.vsphere(B2, (c[0] + 0.06 * sx * e, c[1], c[2] + 0.08 * e), 0.10, n=2)
            g.vsphere(B2, (c[0] - 0.08 * sx * e, c[1], c[2] + 0.02 * e), 0.10, n=2)
    ring2(g, R1, 1.30, 0.08, 0.08, n=12)
    for i in range(8):                                                        # ribs
        a = TAU * i / 8
        p0, p1 = pol(1.30, a), pol(1.30, a + 0.30)
        g.taper(R1, (p0[0], p0[1], 0), (p1[0] * 0.86, p1[1] * 0.86, 0.0), 0.10, 0.08, 0.06, 0.06)
    if R.at(2):
        ring2(g, R2, 1.05, 0.05, 0.05, n=12)
        orbs(g, R2, 1.05, 6, 0.07)


# ======================================================================== registry
# name: (concept, palette). Palette kinds: Body..Body4, Dark, Ring1, Ring2 (Accent/Glow come from rarity)
CORES = {
    # --- top tier (no case model existed) ---
    'waffle':  (core_waffle,  {'Body': (0.92, 0.64, 0.26), 'Body2': (0.58, 0.32, 0.10), 'Body3': (1.00, 0.92, 0.50),
                               'Dark': (0.22, 0.11, 0.06), 'Ring1': (1.00, 0.84, 0.46), 'Ring2': (0.30, 0.36, 0.92)}),
    'beetle':  (core_beetle,  {'Body': (0.06, 0.62, 0.42), 'Body2': (0.10, 0.30, 0.42), 'Body3': (0.95, 0.75, 0.20),
                               'Dark': (0.05, 0.10, 0.09), 'Ring1': (0.10, 0.30, 0.42), 'Ring2': (0.06, 0.62, 0.42)}),
    'fiber':   (core_fiber,   {'Body': (0.90, 0.92, 0.96), 'Body2': (0.18, 0.22, 0.34), 'Body3': (0.30, 0.80, 1.00),
                               'Dark': (0.08, 0.09, 0.14), 'Ring1': (0.90, 0.92, 0.96), 'Ring2': (0.30, 0.80, 1.00)}),
    'bigtop':  (core_bigtop,  {'Body': (0.20, 0.18, 0.48), 'Body2': (0.90, 0.12, 0.16), 'Body3': (0.98, 0.96, 0.92),
                               'Dark': (0.10, 0.08, 0.16), 'Ring1': (1.00, 0.80, 0.20), 'Ring2': (0.90, 0.12, 0.16)}),
    'toast':   (core_toast,   {'Body': (0.80, 0.82, 0.86), 'Body2': (0.62, 0.36, 0.14), 'Body3': (0.96, 0.80, 0.52),
                               'Body4': (1.00, 0.90, 0.40), 'Dark': (0.12, 0.12, 0.15), 'Ring1': (0.96, 0.80, 0.52), 'Ring2': (0.62, 0.36, 0.14)}),
    'hornet':  (core_hornet,  {'Body': (1.00, 0.78, 0.08), 'Body2': (0.40, 0.24, 0.06), 'Dark': (0.07, 0.06, 0.06),
                               'Ring1': (1.00, 0.78, 0.08), 'Ring2': (0.07, 0.06, 0.06)}),
    'jester':  (core_jester,  {'Body': (0.42, 0.16, 0.62), 'Body2': (0.98, 0.20, 0.36), 'Body3': (0.16, 0.70, 0.40),
                               'Body4': (0.98, 0.96, 0.92), 'Dark': (0.08, 0.06, 0.12), 'Ring1': (0.98, 0.20, 0.36), 'Ring2': (0.98, 0.84, 0.20)}),
    'angler':  (core_angler,  {'Body': (0.10, 0.18, 0.36), 'Body2': (0.16, 0.40, 0.62), 'Body3': (0.96, 0.96, 0.88),
                               'Dark': (0.03, 0.05, 0.10), 'Ring1': (0.55, 0.85, 1.00), 'Ring2': (0.16, 0.40, 0.62)}),
    'coolant': (core_coolant, {'Body': (0.86, 0.94, 1.00), 'Body2': (0.30, 0.62, 0.95), 'Body3': (0.62, 0.88, 1.00),
                               'Dark': (0.08, 0.12, 0.22), 'Ring1': (0.70, 0.92, 1.00), 'Ring2': (0.30, 0.62, 0.95)}),
    'griffin': (core_griffin, {'Body': (0.98, 0.96, 0.90), 'Body2': (0.72, 0.46, 0.20), 'Body4': (1.00, 0.78, 0.18),
                               'Dark': (0.16, 0.10, 0.06), 'Ring1': (1.00, 0.78, 0.18), 'Ring2': (0.98, 0.96, 0.90)}),
    'mecha':   (core_mecha,   {'Body': (0.95, 0.96, 0.98), 'Body2': (0.14, 0.30, 0.80), 'Body3': (0.90, 0.12, 0.16),
                               'Body4': (1.00, 0.80, 0.12), 'Dark': (0.10, 0.11, 0.16), 'Ring1': (0.14, 0.30, 0.80), 'Ring2': (1.00, 0.80, 0.12)}),
    'chimera': (core_chimera, {'Body': (0.30, 0.08, 0.20), 'Body2': (0.80, 0.30, 0.10), 'Body3': (0.90, 0.86, 0.74),
                               'Body4': (0.30, 0.70, 0.22), 'Dark': (0.07, 0.03, 0.06), 'Ring1': (0.80, 0.30, 0.10), 'Ring2': (1.00, 0.78, 0.18)}),
    # --- core-only themes (Tower / Halloween) ---
    'patch':   (core_patch,   {'Body': (0.30, 0.34, 0.40), 'Body2': (0.95, 0.55, 0.12), 'Body3': (0.98, 0.86, 0.70),
                               'Dark': (0.08, 0.09, 0.11), 'Ring1': (0.95, 0.55, 0.12)}),
    'clutch':  (core_clutch,  {'Body': (0.18, 0.20, 0.30), 'Body2': (0.92, 0.94, 0.98), 'Body3': (0.92, 0.18, 0.22),
                               'Dark': (0.06, 0.06, 0.10), 'Ring1': (0.92, 0.18, 0.22), 'Ring2': (0.92, 0.94, 0.98)}),
    'breach':  (core_breach,  {'Body': (0.40, 0.42, 0.46), 'Body2': (0.62, 0.64, 0.68), 'Dark': (0.08, 0.08, 0.10),
                               'Ring1': (0.62, 0.64, 0.68)}),
    'hash':    (core_hash,    {'Body': (0.32, 0.26, 0.22), 'Body2': (0.60, 0.92, 1.00), 'Body3': (0.56, 0.36, 0.18),
                               'Dark': (0.10, 0.10, 0.12), 'Ring1': (0.60, 0.92, 1.00)}),
    'furnace': (core_furnace, {'Body': (0.26, 0.24, 0.26), 'Body2': (0.62, 0.62, 0.66), 'Body3': (1.00, 0.46, 0.10),
                               'Dark': (0.08, 0.06, 0.06), 'Ring1': (0.62, 0.62, 0.66)}),
    'cipher':  (core_cipher,  {'Body': (0.12, 0.30, 0.30), 'Body2': (0.95, 0.76, 0.22), 'Dark': (0.04, 0.08, 0.08),
                               'Ring1': (0.95, 0.76, 0.22)}),
    'omen':    (core_omen,    {'Body': (0.20, 0.10, 0.26), 'Body2': (0.96, 0.94, 0.90), 'Body3': (0.80, 0.10, 0.20),
                               'Dark': (0.05, 0.02, 0.06), 'Ring1': (0.20, 0.10, 0.26)}),
    'treat':   (core_treat,   {'Body': (1.00, 0.50, 0.10), 'Body2': (0.60, 0.20, 0.80), 'Body3': (0.36, 0.84, 0.30),
                               'Dark': (0.10, 0.06, 0.10), 'Ring1': (0.60, 0.20, 0.80)}),
    'candy':   (core_candy,   {'Body': (0.98, 0.70, 0.84), 'Body2': (0.98, 0.98, 0.98), 'Body3': (0.90, 0.12, 0.26),
                               'Body4': (0.98, 0.98, 0.98), 'Dark': (0.20, 0.06, 0.14), 'Ring1': (0.98, 0.98, 0.98)}),
    'boo':     (core_boo,     {'Body': (0.26, 0.16, 0.40), 'Body2': (0.94, 0.96, 1.00), 'Dark': (0.06, 0.04, 0.10),
                               'Ring1': (0.94, 0.96, 1.00)}),
    'wisp':    (core_wisp,    {'Body': (0.12, 0.18, 0.30), 'Body2': (0.70, 1.00, 0.95), 'Dark': (0.04, 0.06, 0.10),
                               'Ring1': (0.70, 1.00, 0.95)}),
    'bolts':   (core_bolts,   {'Body': (0.30, 0.52, 0.30), 'Body2': (0.55, 0.58, 0.62), 'Dark': (0.08, 0.10, 0.08),
                               'Ring1': (0.75, 0.95, 1.00)}),
    'bones':   (core_bones,   {'Body': (0.18, 0.16, 0.20), 'Body2': (0.96, 0.94, 0.86), 'Dark': (0.05, 0.04, 0.06),
                               'Ring1': (0.96, 0.94, 0.86), 'Ring2': (0.80, 0.10, 0.20)}),
}
TOP = ['waffle', 'beetle', 'fiber', 'bigtop', 'toast', 'hornet', 'jester', 'angler', 'coolant', 'griffin', 'mecha', 'chimera']
MID = ['treat', 'candy', 'patch', 'cipher', 'boo', 'clutch', 'wisp', 'breach', 'hash', 'furnace', 'omen', 'bolts', 'bones']
