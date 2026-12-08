# BUNNY — Legendary components (rank 4, tier 0), Rare core (Power Cell = carrot battery)
# Read: white fur + pink inner ears / nose / pads, tall ears, buck teeth, cotton tail, carrots everywhere.
# Tier 0: clean blocky build, almost no neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'bunny', 'core': 'cell',
    'colors': {'Body': (0.96, 0.95, 0.93), 'Body2': (1.00, 0.60, 0.72), 'Body3': (1.00, 0.52, 0.12),
               'Body4': (0.36, 0.74, 0.22), 'Dark': (0.24, 0.22, 0.28)},
}
B, PK, OR, GR = 'Body', 'Body2', 'Body3', 'Body4'


def carrot(g, a, b, w, leaves=3, ridges=2):
    """orange carrot from root a (wide, leafy end) to tip b"""
    a, b = Vector(a), Vector(b)
    g.taper(OR, tuple(a), tuple(b), w, w, w * 0.22, w * 0.22)
    d = (b - a)
    for k in range(ridges):
        c = a + d * (0.28 + 0.24 * k)
        ww = w * (1 - 0.78 * (0.28 + 0.24 * k)) + 0.04
        g.taper(D, tuple(c - d * 0.02), tuple(c + d * 0.02), ww, ww, ww, ww)
    up = -d.normalized()
    side = up.cross(Vector((0, 0, 1)))
    if side.length < 1e-3: side = Vector((1, 0, 0))
    side.normalize()
    for k in range(leaves):
        off = (k - (leaves - 1) / 2) * 0.55
        tip = a + up * (0.42 + 0.10 * (k % 2)) + side * off * w
        g.taper(GR, tuple(a + up * 0.02), tuple(tip), w * 0.34, w * 0.30, w * 0.12, w * 0.12)


def legs(p, g, R):
    def paw(g, R):
        g.b(B, LX - 0.62, LX + 0.62, 0.20, 0.70, -0.86, 1.30)                    # long bunny foot
        g.b(B, LX - 0.54, LX + 0.54, 0.70, 0.80, -0.70, 0.90)
        for k in (-1, 0, 1):                                                       # toes + pink pads
            x = LX + k * 0.40
            g.b(B, x - 0.17, x + 0.17, 0.20, 0.62, 1.30, 1.50)
            g.f(PK, 'F', 1.50, x - 0.11, x + 0.11, 0.28, 0.50, 0, 0.05)
        g.f(PK, 'T', 0.80, LX - 0.30, LX + 0.30, 0.20, 0.60, 0, 0.04, flat=True)
    base.legs(g, R, shell=B, plate=PK, foot=paw)
    # big round haunch on the outer thigh
    g.vsphere(B, (LX + 0.52, 2.44, -0.06), (0.24, 0.40, 0.50), n=3)
    g.f(PK, 'S', LX + 0.76, -0.20, 0.20, 2.36, 2.52, 0, 0.04)


def torso(p, g, R):
    base.torso(g, R, shell=B, chest=PK, belly=PK)
    # fur ruff at the collar
    for x, s_ in ((-0.62, 0.20), (-0.22, 0.24), (0.22, 0.24), (0.62, 0.20)):
        g.vsphere(B, (x, 5.86, 0.52), (s_, 0.16, 0.16), n=2)
    # carrot badge on the belt buckle
    carrot(g, (0.0, 3.30, 0.84), (0.0, 2.80, 0.86), 0.22, leaves=3, ridges=1)


def head(p, g, R):
    base.neck(g, R)
    g.b(B, -0.78, 0.78, 6.12, 7.24, -0.64, 0.58)
    g.b(B, -0.66, 0.66, 7.24, 7.38, -0.54, 0.48)
    g.b(D, -0.82, 0.82, 6.08, 6.18, -0.68, 0.62)
    # cheeks + muzzle
    for sx in (-1, 1):
        g.vsphere(B, (sx * 0.40, 6.42, 0.60), (0.28, 0.20, 0.14), n=2)
    g.b(PK, -0.12, 0.12, 6.54, 6.70, 0.68, 0.78)                                  # nose
    g.b(D, -0.02, 0.02, 6.40, 6.56, 0.66, 0.74, flat=True)
    g.b(B, -0.10, -0.01, 6.20, 6.40, 0.60, 0.70)                                   # buck teeth
    g.b(B, 0.01, 0.10, 6.20, 6.40, 0.60, 0.70)
    # big eyes with dark frames
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.16, sx * 0.54))
        g.b(D, x0 - 0.04, x1 + 0.04, 6.70, 7.12, 0.56, 0.62)
        g.b('Eyes', x0, x1, 6.74, 7.08, 0.58, 0.66)
        g.b(B, x0 + 0.04, x0 + 0.13, 6.97, 7.05, 0.66, 0.68)                       # catch-light
    # whiskers
    for k, dy in enumerate((0.06, -0.04)):
        for sx in (-1, 1):
            g.st(D, (sx * 0.62, 6.48 + dy, 0.70), (sx * 1.06, 6.52 + dy * 2.2, 0.66), 0.045, 0.045)
    # ears (outer white, inner pink), leaning out and back
    for sx in (-1, 1):
        a = (sx * 0.36, 7.30, -0.08); b = (sx * 0.58, 8.04, -0.24)
        g.taper(B, a, b, 0.42, 0.20, 0.34, 0.18, up=(0, 0, 1))
        g.taper(PK, (a[0], a[1] + 0.12, a[2] + 0.09), (b[0] * 0.98, b[1] - 0.08, b[2] + 0.09), 0.22, 0.05, 0.15, 0.05)
        g.b(B, b[0] - 0.12, b[0] + 0.12, 8.00, 8.16, b[2] - 0.08, b[2] + 0.06)
        g.b(D, a[0] - 0.24, a[0] + 0.24, 7.36, 7.46, -0.26, 0.10)
    g.vent('K', -0.64, -0.40, 0.40, 6.40, 6.96, 3)


def arms(p, g, R):
    def mitten(g, R):
        g.b(B, 1.42, 2.74, 1.86, 2.72, -0.60, 0.62)
        g.b(B, 1.52, 2.64, 1.80, 1.86, -0.50, 0.52)
        for i in range(3):
            x = 1.62 + i * 0.36
            g.f(PK, 'F', 0.62, x, x + 0.24, 2.12, 2.32, 0, 0.05)
            g.f(D, 'F', 0.62, x + 0.29, x + 0.33, 1.90, 2.60, 0, 0.03, flat=True) if i < 2 else None
        g.f(PK, 'F', 0.62, 1.80, 2.36, 1.92, 2.06, 0, 0.05)
        g.b(B, 1.28, 1.44, 2.02, 2.52, -0.02, 0.46)                               # thumb
    base.arms(g, R, shell=B, gaunt=B, fist=mitten)
    carrot(g, (3.02, 3.90, -0.30), (3.02, 3.00, 0.62), 0.32, leaves=3, ridges=2)    # carrot launcher
    g.b(D, 2.80, 3.06, 3.30, 3.50, -0.20, 0.40)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=B)
    g.b(PK, 1.20, 2.86, 5.62, 5.70, -0.78, 0.78)
    # fur tuft + carrot sticking out of a holster
    g.vsphere(B, (1.70, 6.56, 0.10), (0.26, 0.18, 0.30), n=2)
    g.b(D, 2.16, 2.56, 6.40, 6.66, -0.36, 0.04)
    carrot(g, (2.36, 7.30, -0.16), (2.36, 6.56, -0.16), 0.28, leaves=3, ridges=1)


def reactor(p, g, R):
    base.reactor(g, R, shell=B)
    g.vsphere(B, (0.0, 4.36, -1.52), (0.46, 0.46, 0.30), n=3)                     # cotton tail
    g.vsphere(B, (0.0, 4.36, -1.62), (0.30, 0.30, 0.24), n=2)
    for sx in (-1, 1):                                                              # carrot fuel tanks
        carrot(g, (sx * 1.06, 5.30, -1.20), (sx * 1.06, 3.70, -1.20), 0.36, leaves=3, ridges=3)
        g.b(D, sx * 1.06 - 0.24, sx * 1.06 + 0.24, 4.70, 4.80, -1.42, -0.98)


def wings(p, g, R):
    base.wing_root(g, R)
    # two crossed carrots per side, leaves outward
    carrot(g, (2.70, 7.10, -1.76), (1.30, 5.10, -1.76), 0.52, leaves=3, ridges=3)
    carrot(g, (3.00, 5.20, -1.70), (1.40, 5.90, -1.70), 0.40, leaves=3, ridges=2)
    g.b(B, 1.30, 1.90, 5.50, 5.80, -1.96, -1.50)                                   # strap
    g.b(PK, 1.40, 1.80, 5.54, 5.76, -2.00, -1.94)


def core(p, g, R):
    import corebase
    corebase.cell(g, R, body=OR, skip=('terminals', 'handle'))
    # carrot leaves sprouting from the cap
    for k, (x, h) in enumerate(((-0.30, 0.55), (0.0, 0.75), (0.30, 0.55))):
        g.taper(GR, (x, 0.95, 0.0), (x * 1.6, 0.95 + h, -0.05), 0.22, 0.20, 0.08, 0.08)
    # bunny ears on the cap
    for sx in (-1, 1):
        g.taper('Body', (sx * 0.52, 0.94, 0.0), (sx * 0.70, 1.60, -0.10), 0.26, 0.14, 0.18, 0.12)
        g.taper(PK, (sx * 0.52, 1.02, 0.07), (sx * 0.68, 1.52, -0.02), 0.12, 0.05, 0.08, 0.04)
