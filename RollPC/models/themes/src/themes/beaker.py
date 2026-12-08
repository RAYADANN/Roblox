# BEAKER — Exploit components (rank 13, tier 2), Zero-Day core (Crystal = glowing flask "fiole" on a lab stand)
# Read: lab-white housings, glass-cyan beakers with graduation marks and pour spouts, bright green chemical
# liquid with bubbles, orange rubber stoppers, test tubes, round flasks, goggles. Tier 2: layered, more neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'beaker', 'core': 'crystal',
    'colors': {'Body': (0.93, 0.95, 0.96), 'Body2': (0.55, 0.86, 0.94), 'Body3': (0.42, 0.92, 0.24),
               'Body4': (1.00, 0.46, 0.14), 'Dark': (0.12, 0.16, 0.20), 'Ring1': (0.55, 0.86, 0.94)},
}
WH, GL, LQ, ST = 'Body', 'Body2', 'Body3', 'Body4'


def marks(g, face, pl, u0, v0, v1, n, w=0.16, sym=False):
    """graduation marks: alternating long/short dark ticks up a glass face"""
    for i in range(n):
        v = v0 + (v1 - v0) * (i + 0.5) / n
        ww = w if i % 2 == 0 else w * 0.55
        g.f(D, face, pl, u0, u0 + ww, v - 0.025, v + 0.025, 0, 0.03, sym=sym, flat=True)


def bubbles(g, pts, r=0.07, glow=True):
    for k, (x, y, z) in enumerate(pts):
        rr = r * (1.0 - 0.25 * (k % 2))
        g.b(G if glow else WH, x - rr, x + rr, y - rr, y + rr, z - rr, z + rr)


def beaker(g, x0, x1, y0, y1, z0, z1, fill=0.55, spout=True, face='F'):
    """glass beaker box: cyan glass shell, green liquid band, rim + spout, marks on the front"""
    g.b(GL, x0, x1, y0, y1, z0, z1)
    yl = y0 + (y1 - y0) * fill
    g.b(LQ, x0 - 0.02, x1 + 0.02, y0 + 0.06, yl, z0 - 0.02, z1 + 0.02)
    g.b(WH, x0 - 0.04, x1 + 0.04, y1 - 0.06, y1 + 0.04, z0 - 0.04, z1 + 0.04)
    if spout:
        g.hull(WH, [(x0 - 0.04, y1 - 0.06, z) for z in (z1 - 0.18, z1 + 0.04)] + [(x0 - 0.04, y1 + 0.04, z) for z in (z1 - 0.18, z1 + 0.04)] +
               [(x0 - 0.20, y1 + 0.10, z) for z in (z1 - 0.14, z1)])
    if face == 'F':
        marks(g, 'F', z1 + 0.02, x0 + 0.06, y0 + 0.10, y1 - 0.12, 5)


def tube(g, a, b, w, fill=0.5, stopper=True):
    """test tube from closed end a to mouth b"""
    a, b = Vector(a), Vector(b); d = b - a
    g.taper(GL, tuple(a), tuple(b), w * 0.7, w * 0.7, w, w)
    g.taper(LQ, tuple(a + d * 0.02), tuple(a + d * fill), w * 0.76, w * 0.76, w * 0.86, w * 0.86)
    if stopper:
        g.taper(ST, tuple(b - d * 0.02), tuple(b + d.normalized() * 0.16), w * 1.10, w * 1.10, w * 1.0, w * 1.0)


def legs(p, g, R):
    def stand(g, R):
        # lab-stand base: heavy dark plate + white top, rod socket
        g.b(WH, LX - 0.66, LX + 0.66, 0.20, 0.56, -0.86, 1.24)
        g.b(D, LX - 0.70, LX + 0.70, 0.56, 0.64, -0.88, 1.26)
        g.b(ST, LX - 0.50, LX + 0.50, 0.64, 0.76, 0.70, 1.16)
        marks(g, 'S', LX + 0.66, -0.70, 0.26, 0.52, 3, w=0.20)
    base.legs(g, R, shell=WH, plate=GL, foot=stand, skip=('shinplate', 'kneecap'))
    # shin = graduated cylinder full of glowing chemical
    beaker(g, LX - 0.56, LX + 0.56, 1.06, 1.90, 0.40, 0.84, fill=0.62, spout=False)
    bubbles(g, [(LX - 0.20, 1.46, 0.88), (LX + 0.16, 1.58, 0.88), (LX - 0.02, 1.74, 0.88)], glow=R.at(1))
    # knee = rubber stopper cap
    g.b(ST, LX - 0.46, LX + 0.46, 1.90, 2.22, 0.44, 0.84)
    g.b(D, LX - 0.30, LX + 0.30, 2.00, 2.12, 0.84, 0.90)
    # outer side test tube clipped on
    tube(g, (LX + 0.76, 1.12, 0.0), (LX + 0.76, 2.30, 0.0), 0.20, fill=0.6)
    g.b(D, LX + 0.60, LX + 0.90, 1.70, 1.78, -0.14, 0.14)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=GL, belly=WH)
    # chest test-tube rack across the pecs
    g.b(D, -1.40, -0.70, 5.62, 5.72, 0.70, 1.00)
    g.b(D, 0.70, 1.40, 5.62, 5.72, 0.70, 1.00)
    for x in (-1.24, -0.98, 0.98, 1.24):
        tube(g, (x, 4.90, 0.94), (x, 5.84, 0.94), 0.16, fill=0.55)
    # belly = round bottom flask
    g.vsphere(GL, (0.0, 3.56, 0.58), (0.50, 0.34, 0.24), n=3)
    g.b(LQ, -0.46, 0.46, 3.30, 3.56, 0.62, 0.84)
    bubbles(g, [(-0.14, 3.64, 0.84), (0.14, 3.74, 0.82)], r=0.06, glow=True)
    # hazard "toxic" label on the belt
    g.b(ST, -0.30, 0.30, 2.80, 3.06, 0.80, 0.86)
    g.b(D, -0.10, 0.10, 2.86, 3.00, 0.86, 0.89, flat=True)


def head(p, g, R):
    base.neck(g, R)
    # head = big beaker: glass shell, liquid in the lower half, rim + pour spout, graduation marks
    g.b(GL, -0.76, 0.76, 6.12, 7.36, -0.64, 0.60)
    g.b(WH, -0.36, -0.20, 6.70, 7.24, 0.60, 0.63, flat=True)                              # glass glint
    g.b(LQ, -0.78, 0.78, 6.18, 6.52, -0.66, 0.62)
    bubbles(g, [(-0.46, 6.36, 0.64), (0.40, 6.30, 0.64), (0.56, 6.44, 0.64)], r=0.05, glow=True)
    g.b(WH, -0.82, 0.82, 7.30, 7.42, -0.70, 0.66)
    g.hull(WH, [(-0.82, 7.30, 0.40), (-0.82, 7.30, 0.66), (-0.82, 7.42, 0.40), (-0.82, 7.42, 0.66), (-1.10, 7.54, 0.46), (-1.10, 7.54, 0.62)])
    marks(g, 'F', 0.62, 0.40, 6.24, 7.24, 6, w=0.22)
    bubbles(g, [(-0.40, 7.46, 0.0), (-0.10, 7.64, -0.12), (0.22, 7.86, 0.04), (0.50, 7.56, -0.20)], r=0.09, glow=True)
    # safety goggles as eyes
    g.b(D, -0.78, 0.78, 6.82, 6.92, 0.58, 0.68)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.08, sx * 0.62))
        g.b(D, x0 - 0.05, x1 + 0.05, 6.66, 7.10, 0.60, 0.70)
        g.b('Eyes', x0, x1, 6.72, 7.04, 0.64, 0.74)
    g.b(D, -0.10, 0.10, 6.80, 6.92, 0.70, 0.76)
    # mouth bubble line inside the liquid
    g.b(D, -0.24, 0.24, 6.34, 6.40, 0.62, 0.66, flat=True)
    # stopper hat with a glass tube on top (tier 2 crest)
    g.b(ST, -0.34, 0.34, 7.42, 7.62, -0.30, 0.30)
    if R.at(2):
        tube(g, (0.0, 7.62, 0.0), (0.0, 8.10, 0.0), 0.18, fill=0.7, stopper=False)
    g.neon(R.at(1), 'S', 0.76, -0.40, 0.40, 6.62, 6.66, sym=True)
    g.vent('K', -0.64, -0.40, 0.40, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    def clamp(g, R):
        # fist = lab clamp jaws holding a test tube
        g.b(D, 1.46, 2.72, 2.40, 2.72, -0.56, 0.56)
        for z in (-0.40, 0.40):
            g.b(WH, 1.52, 2.66, 1.90, 2.44, z - 0.14, z + 0.14)
            g.b(ST, 1.56, 2.62, 1.90, 2.04, z - 0.18, z + 0.18)
        tube(g, (2.09, 1.70, 0.0), (2.09, 2.50, 0.0), 0.22, fill=0.6, stopper=False)
    base.arms(g, R, shell=WH, gaunt=WH, fist=clamp, skip=('gauntside', 'gauntfront'))
    # forearm = beaker sleeve, liquid level + marks on the outside face
    g.b(GL, 2.74, 2.86, 2.94, 3.86, -0.54, 0.54)
    g.b(LQ, 2.86, 2.90, 2.98, 3.40, -0.50, 0.50)
    marks(g, 'S', 2.90, -0.46, 3.00, 3.80, 5, w=0.24)
    beaker(g, 1.56, 2.62, 2.94, 3.80, 0.40, 0.66, fill=0.5, spout=False)
    bubbles(g, [(1.90, 3.30, 0.70), (2.24, 3.44, 0.70)], r=0.06, glow=R.at(1))
    tube(g, (2.94, 3.90, -0.40), (2.94, 4.70, -0.40), 0.18, fill=0.5)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=2, skip=('front',))
    # round-bottom flask with long neck + stopper sitting on each pad
    g.vsphere(GL, (2.04, 7.00, 0.0), (0.52, 0.40, 0.46), n=3)
    g.b(LQ, 1.58, 2.50, 6.66, 6.96, -0.42, 0.42)
    g.b(GL, 1.90, 2.18, 7.30, 7.52, -0.14, 0.14)
    g.b(ST, 1.86, 2.22, 7.44, 7.60, -0.18, 0.18)
    bubbles(g, [(1.80, 7.06, 0.40), (2.26, 7.14, 0.36)], r=0.06, glow=R.at(2))
    marks(g, 'F', 0.76, 1.40, 5.92, 6.32, 3, w=0.30)
    g.neon(R.at(2), 'S', 2.84, -0.60, 0.60, 6.34, 6.38)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    # Bunsen burner + Erlenmeyer flask on a tripod
    g.b(D, -0.30, 0.30, 3.70, 3.80, -1.56, -1.20)
    g.b(D, -0.10, 0.10, 3.80, 4.30, -1.46, -1.30)
    g.vcone(G if R.at(2) else ST, (0.0, 0, -1.38), 0.16, 0.04, 4.30, 4.62, n=3)            # flame
    g.b(D, -0.56, 0.56, 4.62, 4.70, -1.70, -1.10)                                          # tripod ring
    g.vcone(GL, (0.0, 0, -1.40), 0.52, 0.16, 4.70, 5.70, n=4, zs=0.60)                       # Erlenmeyer
    g.b(LQ, -0.46, 0.46, 4.72, 5.00, -1.70, -1.10)
    g.b(GL, -0.12, 0.12, 5.70, 6.10, -1.50, -1.30)
    g.b(ST, -0.16, 0.16, 6.10, 6.30, -1.54, -1.26)
    for sx in (-1, 1):
        tube(g, (sx * 0.80, 3.70, -1.50), (sx * 0.80, 5.10, -1.50), 0.22, fill=0.6)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    # rack of test tubes fanned out like feathers (glass + green liquid + orange stoppers)
    g.b(WH, 1.00, 1.50, 5.10, 6.10, -1.80, -1.56)
    for (ang, L, w) in ((-0.30, 1.90, 0.30), (0.15, 1.96, 0.32), (0.60, 2.10, 0.34), (1.05, 2.00, 0.32)):
        d = Vector((math.cos(ang), math.sin(ang), 0))
        a = Vector((1.30, 5.60, z)) + d * 0.20
        tube(g, tuple(a + d * L), tuple(a), w, fill=0.55, stopper=True)
        if R.at(2):
            q = a + d * L * 0.35
            g.b(G, q.x - 0.05, q.x + 0.05, q.y - 0.05, q.y + 0.05, z + 0.12, z + 0.16)


def core(p, g, R):
    import corebase
    def flask(g, R):
        # glowing round flask ("fiole") with a stoppered neck
        g.vsphere(GL, (0, -0.30, 0), (0.46, 0.40, 0.46), n=3)
        g.b(G, -0.40, 0.40, -0.66, -0.30, -0.40, 0.40)
        g.b(GL, -0.14, 0.14, 0.08, 0.60, -0.14, 0.14)
        g.b(ST, -0.18, 0.18, 0.56, 0.78, -0.18, 0.18)
        for (x, y) in ((-0.16, -0.12), (0.12, -0.02), (0.0, 0.20)):
            g.b(G, x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.40, 0.48)
    corebase.crystal(g, R, body=WH, heart=flask)
    g.ring('Ring1', 1.18, 0.08, 0.10, n=16)
