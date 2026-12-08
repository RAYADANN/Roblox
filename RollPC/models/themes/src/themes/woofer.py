# WOOFER — Kernel components (rank 12, tier 2), Root core (Power Cell with a tiny speaker; topper "casque_audio")
# Read: BASS SPEAKER / SOUND SYSTEM — matte black cabinets, grey speaker cones with chrome rims and dust caps, orange
# volume knobs and equalizer bars, big over-ear headphones, cables and jacks, sound-wave arcs.
# Head = robot head wearing big over-ear headphones (headband arch + cushioned cups) with an EQ visor; pads = speaker
# cabinets with a front-facing woofer cone; legs = floor-standing speaker towers (woofer + tweeter) on amp-box boots
# with knobs; forearms = speaker columns with side cones; chest = equalizer bars + tweeters; back = amplifier with a big
# rear woofer and bass ports; wings = fans of sound-wave arcs.  Tier 2: glowing EQ, cone rims.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'woofer', 'core': 'cell',
    'colors': {'Body': (0.15, 0.17, 0.22), 'Body2': (0.42, 0.44, 0.50), 'Body3': (0.80, 0.82, 0.86),
               'Body4': (1.00, 0.50, 0.12), 'Dark': (0.06, 0.06, 0.08), 'Ring1': (1.00, 0.50, 0.12), 'Ring2': (0.80, 0.82, 0.86)},
}
CAB, CONE, CHROME, ORG = 'Body', 'Body2', 'Body3', 'Body4'


def speaker(g, c, r, axis='z', glow=False, t=0.10):
    """speaker driver facing +axis ('z' front, '-z' back, 'x' outward side): chrome rim, surround, cone, dust cap"""
    s = -1 if axis.startswith('-') else 1
    ax = axis.lstrip('-')
    def C(o):
        return (c[0] + o * s, c[1], c[2]) if ax == 'x' else (c[0], c[1], c[2] + o * s)
    ringc(g, CHROME, C(t / 2), r * 0.86, r, t, axis=ax, n=10)
    ringc(g, D, C(t * 0.3), r * 0.70, r * 0.87, t * 0.6, axis=ax, n=10)             # rubber surround
    cyl(g, CONE, C(0.0), r * 0.72, t * 0.4, axis=ax, n=10)                          # cone
    cyl(g, D, C(t * 0.25), r * 0.30, t * 0.3, axis=ax, n=10)
    cyl(g, G if glow else CHROME, C(t * 0.45), r * 0.22, t * 0.3, axis=ax, n=10)   # dust cap
    if glow:
        ringc(g, G, C(t + 0.01), r * 0.88, r * 0.94, 0.02, axis=ax, n=10)


def corners(g, x0, x1, y0, y1, z, s=0.14, t=0.06, kind=ORG):
    """orange cabinet corner protectors on a +Z face"""
    for (x, y) in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        ux = 1 if x == x0 else -1; uy = 1 if y == y0 else -1
        g.hull(kind, [(x, y, z - 0.10), (x + ux * s, y, z - 0.10), (x, y + uy * s, z - 0.10),
                      (x, y, z + t), (x + ux * s, y, z + t), (x, y + uy * s, z + t)])


def knob(g, c, r, axis='z', kind=ORG):
    cyl(g, D, c, r * 1.15, 0.04, axis=axis, n=8)
    o = 0.06
    cc = (c[0], c[1], c[2] + o) if axis == 'z' else (c[0] + o, c[1], c[2])
    cyl(g, kind, cc, r, 0.10, axis=axis, n=8)
    if axis == 'z':
        g.b(CHROME, c[0] - 0.015, c[0] + 0.015, c[1], c[1] + r * 0.9, c[2] + 0.10, c[2] + 0.12)
    else:
        g.b(CHROME, c[0] + 0.10, c[0] + 0.12, c[1], c[1] + r * 0.9, c[2] - 0.015, c[2] + 0.015)


def eq(g, x0, x1, y0, heights, z, glow=False, t=0.05):
    """equalizer bars facing +Z: stacked segments, top segment orange (or glow)"""
    n = len(heights); w = (x1 - x0) / n
    for i, h in enumerate(heights):
        a = x0 + i * w + w * 0.12; b = a + w * 0.76
        segs = int(round(h / 0.10))
        for k in range(segs):
            y = y0 + k * 0.10
            top = k == segs - 1
            kind = (G if glow else ORG) if top else (CHROME if k < segs - 2 else ORG)
            g.b(kind, a, b, y, y + 0.07, z, z + t, flat=True)


def arcs(g, c, radii, a0, a1, w=0.10, t=0.08, kinds=None, n=6):
    """sound-wave arcs in the XY plane around centre c"""
    for j, r in enumerate(radii):
        k = kinds[j % len(kinds)] if kinds else ORG
        pts = [(c[0] + r * math.cos(a0 + (a1 - a0) * i / n), c[1] + r * math.sin(a0 + (a1 - a0) * i / n), c[2]) for i in range(n + 1)]
        for a, b in zip(pts[:-1], pts[1:]):
            g.st(k, a, b, w, t)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # cabinet thigh with a tweeter
        g.b(CAB, LX - 0.60, LX + 0.60, 2.16, 2.70, -0.54, 0.54)
        g.b(CHROME, LX - 0.62, LX + 0.62, 2.64, 2.72, -0.56, 0.56)
        speaker(g, (LX, 2.42, 0.56), 0.20, glow=False, t=0.06)

    def shin(g, R):                                                               # floor-standing speaker tower
        g.b(CAB, LX - 0.62, LX + 0.62, 1.08, 1.88, -0.56, 0.56)
        g.b(D, LX - 0.64, LX + 0.64, 1.08, 1.14, -0.58, 0.58)
        corners(g, LX - 0.62, LX + 0.62, 1.14, 1.88, 0.56, s=0.14)
        speaker(g, (LX, 1.48, 0.56), 0.36, glow=R.at(2))
        for y in (1.20, 1.76):                                                    # side port slots
            g.b(D, LX + 0.62, LX + 0.66, y - 0.03, y + 0.03, -0.40, 0.40)
        g.neon(R.at(2), 'S', LX + 0.66, -0.30, 0.30, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                               # amp-box boot with knobs + jack
        g.b(CAB, LX - 0.62, LX + 0.62, 0.12, 0.78, -0.70, 0.84)
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.14, -0.76, 0.92)
        g.b(CHROME, LX - 0.60, LX + 0.60, 0.70, 0.78, 0.40, 0.86)
        g.b(D, LX - 0.52, LX + 0.52, 0.22, 0.60, 0.84, 0.88)
        for dx in (-0.30, 0.0, 0.30):
            knob(g, (LX + dx, 0.42, 0.88), 0.10)
        cyl(g, CHROME, (LX + 0.66, 0.40, -0.40), 0.08, 0.10, axis='x', n=8)       # jack
        g.neon(R.at(1), 'F', 0.88, LX - 0.46, LX + 0.46, 0.62, 0.65, t=0.03)
    leg(g, R, thigh=CAB, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=CAB, chest=CAB, belly=CAB, skip=('pecs',))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(CAB, x0, x1, 4.64, 5.64, 0.70, 0.82)
        g.b(D, x0 + 0.04, x1 - 0.04, 4.70, 5.58, 0.82, 0.84, flat=True)
        eq(g, x0 + 0.06, x1 - 0.06, 4.74, (0.4, 0.7, 0.5, 0.8) if sx < 0 else (0.6, 0.3, 0.7, 0.5), 0.84, glow=R.at(2))
        speaker(g, (sx * 1.28, 3.62, 0.46), 0.22, t=0.06)                          # tweeters on the hips of the belly
    # volume knob + chrome belt
    g.b(CHROME, -1.04, 1.04, 3.24, 3.32, -0.66, 0.66)
    knob(g, (0.0, 3.62, 0.46), 0.18)
    for k in range(5):
        a = math.pi * 0.85 - k * math.pi * 0.42
        g.b(ORG if k < 3 else D, 0.30 * math.cos(a) - 0.03, 0.30 * math.cos(a) + 0.03, 3.62 + 0.30 * math.sin(a) - 0.03,
            3.62 + 0.30 * math.sin(a) + 0.03, 0.46, 0.50, flat=True)


def head(p, g, R):
    base.neck(g, R)
    g.b(CAB, -0.56, 0.56, 6.12, 7.12, -0.58, 0.56)
    g.b(D, -0.60, 0.60, 7.06, 7.16, -0.62, 0.60)
    # EQ visor
    g.b(D, -0.46, 0.46, 6.44, 6.92, 0.56, 0.62)
    for i, h in enumerate((0.16, 0.30, 0.40, 0.24, 0.36, 0.20)):
        x = -0.40 + i * 0.14
        g.b('Eyes', x, x + 0.10, 6.50, 6.50 + h, 0.62, 0.65)
    g.b(CHROME, -0.30, 0.30, 6.22, 6.32, 0.56, 0.62)                              # grille mouth
    for x in (-0.20, 0.0, 0.20):
        g.b(D, x - 0.03, x + 0.03, 6.22, 6.32, 0.62, 0.63, flat=True)
    # big over-ear headphones: cups on the sides, padded headband arch over the top
    for sx in (-1, 1):
        cx = sx * 0.72
        cyl(g, D, (cx, 6.66, 0.0), 0.50, 0.14, axis='x', n=10)                    # cushion
        cyl(g, ORG, (sx * 0.87, 6.66, 0.0), 0.52, 0.20, axis='x', n=10)           # cup shell
        cyl(g, CAB, (sx * 0.99, 6.66, 0.0), 0.36, 0.06, axis='x', n=10)
        cyl(g, G if R.at(2) else CHROME, (sx * 1.03, 6.66, 0.0), 0.16, 0.04, axis='x', n=8)
        g.b(CHROME, sx * 0.88 - 0.05, sx * 0.88 + 0.05, 7.10, 7.32, -0.10, 0.10)  # yoke
    pts = [(-0.88, 7.26, 0.0), (-0.74, 7.66, 0.0), (-0.38, 7.90, 0.0), (0.0, 7.96, 0.0), (0.38, 7.90, 0.0), (0.74, 7.66, 0.0), (0.88, 7.26, 0.0)]
    for a, b in zip(pts[:-1], pts[1:]):
        g.st(CHROME, a, b, 0.18, 0.28, up=(0, 0, 1))
    for a, b in zip(pts[1:-2], pts[2:-1]):
        g.st(ORG, (a[0], a[1] - 0.08, a[2]), (b[0], b[1] - 0.08, b[2]), 0.12, 0.30, up=(0, 0, 1))
    # boom mic
    horn(g, D, [(0.92, 6.50, 0.20), (0.80, 6.30, 0.56), (0.40, 6.26, 0.74)], 0.04, 0.03, n=5)
    ball(g, ORG, (0.36, 6.26, 0.76), 0.07, n=6)


def arms(p, g, R):
    def fore(g, R):                                                               # speaker column with a side cone
        g.b(CAB, 1.46, 2.72, 2.86, 3.96, -0.60, 0.60)
        g.b(CHROME, 1.44, 2.74, 3.88, 3.96, -0.62, 0.62)
        speaker(g, (2.72, 3.36, 0.0), 0.40, axis='x', glow=R.at(2))
        speaker(g, (2.09, 3.56, 0.60), 0.20, t=0.06)
        knob(g, (2.09, 3.08, 0.60), 0.09)

    def fist(g, R):
        block_fist(g, R, shell=CAB, knuckle=ORG)
    arm(g, R, upper=CAB, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CAB, layers=1, skip=('front', 'side', 'crest', 'back'))
    # speaker cabinet sitting on the pad, woofer facing forward, tweeter above
    g.b(CAB, 1.30, 2.80, 6.40, 7.40, -0.60, 0.56)
    g.b(D, 1.26, 2.84, 7.36, 7.46, -0.64, 0.60)
    g.b(D, 1.26, 2.84, 6.36, 6.44, -0.64, 0.60)
    corners(g, 1.30, 2.80, 6.40, 7.40, 0.56, s=0.20)
    speaker(g, (2.04, 6.82, 0.56), 0.40, glow=R.at(2))
    speaker(g, (2.62, 7.20, 0.56), 0.10, t=0.05)
    speaker(g, (2.84, 6.88, 0.0), 0.30, axis='x', t=0.06)
    cyl(g, D, (1.50, 7.20, 0.58), 0.08, 0.06, axis='z', n=8)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.70, 5.90, 5.93, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=CAB)
    # amplifier head: big rear woofer + two bass ports + knob row
    g.b(CAB, -0.84, 0.84, 3.64, 5.60, -1.70, -1.36)
    g.b(CHROME, -0.88, 0.88, 5.52, 5.62, -1.74, -1.32)
    speaker(g, (0.0, 4.40, -1.70), 0.66, axis='-z', glow=R.at(2), t=0.12)
    for sx in (-1, 1):
        ringc(g, CHROME, (sx * 0.62, 5.26, -1.72), 0.08, 0.13, 0.06, axis='z', n=8)
        cyl(g, D, (sx * 0.62, 5.26, -1.70), 0.08, 0.04, axis='z', n=8)
    for dx in (-0.20, 0.0, 0.20):
        cyl(g, ORG, (dx, 5.30, -1.74), 0.06, 0.08, axis='z', n=8)
    g.neon(R.at(2), 'K', -1.74, -0.70, 0.70, 3.70, 3.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(CAB, 0.86, 1.26, 5.30, 6.20, -1.86, -1.56)
    # sound-wave arcs bursting outward from a small horn speaker
    g.hull(CHROME, [(1.06, 5.56, z - 0.20), (1.06, 5.96, z - 0.20), (1.06, 5.56, z + 0.20), (1.06, 5.96, z + 0.20),
                    (1.50, 5.30, z - 0.36), (1.50, 6.22, z - 0.36), (1.50, 5.30, z + 0.36), (1.50, 6.22, z + 0.36)])
    arcs(g, (1.30, 5.76, z), (0.80, 1.30, 1.80, 2.30), -0.95, 0.95, w=0.14, t=0.10,
         kinds=(ORG, CHROME, ORG, CHROME) if not R.at(2) else (ORG, G, ORG, G), n=6)
    squeeze_x(p, 1.2, 3.30)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # mini speaker in the charge window
        speaker(g, (0.0, -0.12, 0.56), 0.44, glow=True, t=0.10)
        for i, h in enumerate((0.12, 0.20, 0.16)):
            x = -0.20 + i * 0.20
            g.b(ORG, x - 0.06, x + 0.06, 0.40, 0.40 + h, 0.56, 0.62)
    corebase.cell(g, R, body=CAB, heart=heart, skip=('terminals',))
