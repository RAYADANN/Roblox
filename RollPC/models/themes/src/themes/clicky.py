# CLICKY — Segfault components (rank 19, tier 3), Segfault core (Crystal pedestal, cursor-arrow heart, mouse topper)
# Read: white + pink computer mouse. Mouse-dome head with split buttons + glowing scroll wheel and a USB-cable crest,
# left/right-click chest plates, a whole mouse on each pad, mouse-shaped feet, mouse forearms, giant cursor-arrow
# wings, USB dongle + coiled cable on the back. Tier 3: arrow wings, cable crest, RGB neon everywhere.
import base
from base import D, A, G, LX
from tlib import *
from w2clib import cyl, ring, gear, grid, stripes, bands, path

THEME = {
    'name': 'clicky', 'core': 'crystal',
    'colors': {'Body': (0.95, 0.95, 0.97), 'Body2': (1.00, 0.52, 0.74), 'Body3': (0.70, 0.72, 0.80),
               'Body4': (0.36, 0.38, 0.46), 'Dark': (0.12, 0.12, 0.16), 'Ring1': (1.00, 0.52, 0.74)},
}
WH, PK, GR, SG = 'Body', 'Body2', 'Body3', 'Body4'


def mouse(g, c, L, W, H, wheel=True, R=None, kind=WH, yaw=0.0):
    """computer mouse lying on Y, front towards +Z: stepped dome, button split, pink wheel, grey side grips"""
    x, y, z = c
    hl, hw = L / 2, W / 2
    g.b(kind, x - hw, x + hw, y, y + H * 0.55, z - hl, z + hl * 0.92)
    g.b(kind, x - hw * 0.86, x + hw * 0.86, y + H * 0.55, y + H * 0.85, z - hl * 0.86, z + hl * 0.70)
    g.b(kind, x - hw * 0.60, x + hw * 0.60, y + H * 0.85, y + H, z - hl * 0.60, z + hl * 0.40)
    g.b(GR, x - hw - 0.03, x - hw + 0.04, y + H * 0.10, y + H * 0.45, z - hl * 0.6, z + hl * 0.5)
    g.b(GR, x + hw - 0.04, x + hw + 0.03, y + H * 0.10, y + H * 0.45, z - hl * 0.6, z + hl * 0.5)
    # button split line (front half)
    g.b(D, x - 0.025, x + 0.025, y + H * 0.50, y + H * 0.87, z + hl * 0.10, z + hl * 0.94)
    if wheel:
        g.b(D, x - 0.09, x + 0.09, y + H * 0.80, y + H * 0.90, z + hl * 0.12, z + hl * 0.54)
        g.b(PK, x - 0.06, x + 0.06, y + H * 0.84, y + H * 1.04, z + hl * 0.18, z + hl * 0.48)
        if R is not None and R.at(2):
            g.b(G, x - 0.07, x + 0.07, y + H * 0.84, y + H * 0.90, z + hl * 0.16, z + hl * 0.50)
    g.b(PK, x - hw * 0.70, x + hw * 0.70, y - 0.02, y + 0.06, z - hl * 0.98, z - hl * 0.90)   # rear RGB
    return (x, y + H * 0.4, z - hl)


def arrow(g, kind, c, s, z0, z1, ang=0.0, outline=None, flip=False):
    """mouse-cursor arrow in the XY plane (tip at c, pointing up-left rotated by ang), convex pieces"""
    cx, cy = c[0], c[1]
    def P(u, v):
        u, v = (-u if flip else u) * s, v * s
        return (cx + u * math.cos(ang) - v * math.sin(ang), cy + u * math.sin(ang) + v * math.cos(ang))
    head = [(0, 0), (0, -1.0), (0.26, -0.76), (0.72, -0.72)]
    tail = [(0.22, -0.70), (0.42, -0.70), (0.66, -1.20), (0.50, -1.28)]
    if outline:
        g.hull(outline, [(*P(u * 1.0 - 0.06, v * 1.0 + 0.10), z) for (u, v) in [(0, 0.06), (-0.06, -1.10), (0.30, -0.84), (0.86, -0.78)] for z in (z0 - 0.04, z1 - 0.02)])
        g.hull(outline, [(*P(u, v), z) for (u, v) in [(0.16, -0.66), (0.48, -0.66), (0.74, -1.24), (0.48, -1.38)] for z in (z0 - 0.04, z1 - 0.02)])
    g.hull(kind, [(*P(u, v), z) for (u, v) in head for z in (z0, z1)])
    g.hull(kind, [(*P(u, v), z) for (u, v) in tail for z in (z0, z1)])


def mfoot(g, R):
    mouse(g, (LX, 0.20, 0.24), 2.10, 1.30, 0.62, R=R)
    g.b(D, LX - 0.64, LX + 0.64, 0.0, 0.20, -0.86, 1.20)
    g.neon(True, 'S', LX + 0.66, -0.70, 1.00, 0.06, 0.12)


def legs(p, g, R):
    base.legs(g, R, shell=WH, plate=WH, foot=mfoot, skip=('shinplate',))
    # shin: grey grip panels + a pink LED stripe + cable running down the back
    g.f(GR, 'F', 0.60, LX - 0.50, LX + 0.50, 1.16, 1.80, 0, 0.08)
    for y in (1.26, 1.42, 1.58):
        g.f(D, 'F', 0.68, LX - 0.42, LX + 0.42, y, y + 0.06, 0, 0.02, flat=True)
    g.f(PK, 'F', 0.68, LX - 0.06, LX + 0.06, 1.16, 1.80, 0, 0.04)
    g.neon(True, 'F', 0.72, LX - 0.03, LX + 0.03, 1.20, 1.76)
    g.cable([(LX - 0.20, 2.70, -0.70), (LX - 0.24, 2.00, -0.76), (LX - 0.20, 1.20, -0.76), (LX - 0.10, 0.50, -1.10)], sz=0.11,
            kinds=(SG, SG, PK))
    # pink scroll-wheel kneecap
    g.b(PK, LX - 0.16, LX + 0.16, 1.82, 2.30, 0.80, 1.04)
    g.b(D, LX - 0.20, LX + 0.20, 1.84, 2.28, 0.78, 0.86)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=GR, skip=('pecs',))
    # left / right click plates over the chest, scroll wheel on the sternum, RGB belly strip
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.06, sx * 1.44))
        g.b(WH, x0, x1, 5.30, 5.80, 0.40, 0.86)
    g.b(WH, 0.74, 1.44, 4.40, 5.30, 0.70, 0.86, sym=True)
    g.b(D, -0.04, 0.04, 5.30, 5.82, 0.70, 0.90)
    g.b(D, -0.16, 0.16, 5.44, 5.82, 0.80, 0.90)
    g.b(PK, -0.10, 0.10, 5.46, 5.90, 0.84, 0.98)
    g.b(G, -0.11, 0.11, 5.52, 5.60, 0.86, 1.00)
    g.b(GR, 0.78, 1.42, 4.40, 4.56, 0.86, 0.90, sym=True)
    for sx in (-1, 1):                                                                 # side DPI buttons
        g.f(GR, 'S' if sx > 0 else 'N', sx * 1.48, 0.10, 0.50, 4.60, 4.74, 0, 0.06)
        g.f(GR, 'S' if sx > 0 else 'N', sx * 1.48, 0.10, 0.50, 4.80, 4.94, 0, 0.06)
    # RGB belt
    g.b(SG, -1.06, 1.06, 3.04, 3.28, -0.66, 0.70)
    g.neon(True, 'F', 0.70, -1.00, 1.00, 3.12, 3.18)
    g.b(PK, -0.26, 0.26, 3.00, 3.32, 0.70, 0.78)


def head(p, g, R):
    base.neck(g, R)
    # big mouse dome (front +Z) as the head, face under the buttons
    g.b(WH, -0.76, 0.76, 6.12, 6.90, -0.86, 0.80)
    g.b(WH, -0.66, 0.66, 6.90, 7.30, -0.76, 0.64)
    g.b(WH, -0.48, 0.48, 7.30, 7.52, -0.56, 0.38)
    g.b(PK, -0.70, -0.04, 6.90, 6.98, 0.30, 0.68); g.b(PK, 0.04, 0.70, 6.90, 6.98, 0.30, 0.68)
    g.b(GR, -0.80, -0.74, 6.30, 6.80, -0.60, 0.50); g.b(GR, 0.74, 0.80, 6.30, 6.80, -0.60, 0.50)
    g.b(D, -0.03, 0.03, 6.86, 7.34, 0.04, 0.70)                                         # button split
    g.b(D, -0.03, 0.03, 6.80, 6.92, 0.60, 0.82)
    g.b(D, -0.12, 0.12, 7.28, 7.44, -0.02, 0.36)                                        # wheel well
    g.b(PK, -0.08, 0.08, 7.34, 7.66, 0.02, 0.32)
    g.b(G, -0.09, 0.09, 7.40, 7.46, 0.00, 0.34)
    # face on the front
    g.b(D, -0.58, 0.58, 6.34, 6.74, 0.80, 0.84)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.12, sx * 0.48))
        g.b('Eyes', x0, x1, 6.42, 6.66, 0.82, 0.88)
    g.b(PK, -0.62, 0.62, 6.20, 6.28, 0.78, 0.84)
    # USB cable crest arcing up from the back + plug
    pts = [(0.0, 7.10, -0.80), (0.0, 7.60, -0.90), (0.20, 7.92, -0.70), (0.46, 8.02, -0.36), (0.64, 7.90, -0.06)]
    g.chain(SG, pts, 0.09, 0.09, step=0.14, kinds=(SG, SG, PK))
    g.b(GR, 0.58, 0.84, 7.62, 7.86, -0.14, 0.10)
    g.b(D, 0.62, 0.80, 7.54, 7.62, -0.10, 0.06)
    g.neon(True, 'S', 0.80, -0.70, 0.40, 6.22, 6.26, sym=True)
    g.vent('K', -0.86, -0.40, 0.40, 6.40, 6.80, 3, back=G)


def arms(p, g, R):
    base.arms(g, R, shell=WH, gaunt=GR, skip=('gauntside', 'gauntfront', 'flare'))
    # forearm = a mouse strapped on the outside (front of the mouse points down to the fist)
    x0 = 2.74
    g.b(WH, x0, x0 + 0.30, 2.90, 3.96, -0.56, 0.56)
    g.b(WH, x0 + 0.30, x0 + 0.48, 3.00, 3.86, -0.46, 0.46)
    g.b(WH, x0 + 0.48, x0 + 0.58, 3.16, 3.70, -0.30, 0.30)
    g.b(D, x0 + 0.30, x0 + 0.52, 2.90, 3.40, -0.025, 0.025)                              # split
    g.b(D, x0 + 0.50, x0 + 0.60, 3.08, 3.40, -0.08, 0.08)
    g.b(PK, x0 + 0.54, x0 + 0.66, 3.12, 3.36, -0.05, 0.05)
    g.b(G, x0 + 0.56, x0 + 0.67, 3.16, 3.32, -0.06, 0.06)
    g.f(PK, 'F', 0.62, 1.50, 2.70, 3.80, 3.90, 0, 0.05)
    g.f(WH, 'F', 0.62, 1.56, 2.62, 2.94, 3.76, 0, 0.08)
    g.f(GR, 'F', 0.70, 1.70, 2.48, 3.10, 3.60, 0, 0.04)
    g.neon(True, 'F', 0.74, 1.80, 2.38, 3.33, 3.37)
    # cable coil around the wrist
    g.b(SG, 1.38, 2.80, 2.70, 2.86, -0.68, 0.68)
    g.b(PK, 1.36, 2.82, 2.76, 2.80, -0.70, 0.70)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=3, skip=('crest', 'front'))
    g.b(PK, 1.22, 2.84, 5.62, 5.70, -0.78, 0.78)
    # a full mouse riding on top of the pad, cable trailing back over the edge
    tail = mouse(g, (2.04, 6.82, 0.04), 1.40, 0.92, 0.58, R=R)
    g.chain(SG, [tail, (2.04, 7.00, -0.86), (2.04, 6.60, -0.96), (2.10, 6.10, -0.90)], 0.06, 0.06, step=0.11,
            kinds=(SG, SG, PK))
    g.neon(True, 'F', 0.76, 1.40, 2.66, 6.08, 6.12)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    # USB dongle (big plug) standing up + coiled cable spool
    g.b(WH, -0.42, 0.42, 3.80, 5.30, -1.62, -1.00)
    g.b(GR, -0.34, 0.34, 5.30, 6.10, -1.50, -1.12)
    g.b(D, -0.26, 0.26, 5.70, 5.90, -1.52, -1.10)
    g.b(D, -0.10, -0.02, 5.90, 6.02, -1.52, -1.10); g.b(D, 0.02, 0.10, 5.90, 6.02, -1.52, -1.10)
    g.f(PK, 'K', -1.62, -0.24, 0.24, 4.30, 4.80, 0, 0.04)
    arrow(g, G, (-0.10, 4.76, 0), 0.36, -1.70, -1.66)
    for sx in (-1, 1):
        ring(g, SG, (sx * 0.82, 4.50, -1.40), 0.20, 0.38, 0.20, 'z', n=8)
        ring(g, PK, (sx * 0.82, 4.50, -1.52), 0.24, 0.32, 0.06, 'z', n=8)
    g.neon(True, 'S', 0.42, -1.56, -1.06, 4.00, 4.06, sym=True)


def wings(p, g, R):
    base.wing_root(g, R)
    # giant mouse-cursor arrows (white with dark outline + pink glow edge), big + small
    arrow(g, WH, (2.90, 7.60, 0), 1.86, -1.74, -1.60, ang=0.0, outline=PK, flip=True)
    arrow(g, WH, (3.20, 5.30, 0), 0.90, -1.90, -1.80, ang=0.30, outline=D, flip=True)
    g.b(SG, 1.00, 1.40, 5.40, 6.00, -1.80, -1.56)
    g.b(SG, 1.30, 2.40, 5.60, 5.80, -1.76, -1.66)
    g.taper(G, (2.86, 7.56, -1.58), (2.86, 6.00, -1.58), 0.07, 0.03, 0.07, 0.03)
    g.taper(G, (2.80, 7.52, -1.58), (1.86, 6.50, -1.58), 0.07, 0.03, 0.07, 0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):
        arrow(g, G, (-0.24, 0.80, 0), 1.0, -0.10, 0.10, ang=-0.30)
    corebase.crystal(g, R, body=WH, heart=heart, claws=True)
    # mini mouse topper on the left + cursor ring orbit (Ring1, pink)
    mouse(g, (0.0, 0.98, 0.0), 0.80, 0.56, 0.34, R=R)
    g.ring('Ring1', 1.18, 0.08, 0.08, n=12)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        g.ob('Ring1', (1.18 * math.cos(a), 1.18 * math.sin(a), 0.0), (0.12, 0.18, 0.08), rot=(0, 0, a))
