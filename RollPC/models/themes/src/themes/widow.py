# WIDOW — Bluescreen components (rank 20, tier 3), Bluescreen core (Crystal holding a tiny glowing spider; topper "araignee")
# Read: BLACK WIDOW SPIDER — glossy black chitin, red hourglass marks, silver web, 8 red eyes, fangs, jointed spiky legs.
# Head = spider cephalothorax with 8 eyes (2 big + 6 small), curved fangs and palps; pads = two jointed spider legs
# arching up/out from each pad; legs = segmented spiky spider-leg shins on pointed tarsus claws; forearms = chitin
# segments with bristles + fang claws; chest = black carapace with a red hourglass and web lines; back = big spider
# abdomen with the hourglass and spinnerets; wings = radial silver web fan framed by two spider legs.
# Tier 3: glowing hourglass, venom drops, glowing web nodes.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, octax, disc
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'widow', 'core': 'crystal',
    'colors': {'Body': (0.13, 0.12, 0.16), 'Body2': (0.88, 0.08, 0.14), 'Body3': (0.82, 0.84, 0.90),
               'Body4': (0.34, 0.16, 0.44), 'Dark': (0.05, 0.05, 0.07), 'Ring1': (0.88, 0.08, 0.14), 'Ring2': (0.82, 0.84, 0.90)},
}
CHIT, RED, WEB, SHEEN = 'Body', 'Body2', 'Body3', 'Body4'


def hourglass(g, c, h, w, t=0.05, axis='z', kind=RED, glow=False):
    """red hourglass mark: two triangles tip to tip (plane normal = axis; 'z' front, '-z' back)"""
    x, y, z = c
    s = 1 if axis == 'z' else -1
    for sg in (1, -1):
        q = [(-w / 2, sg * h / 2), (w / 2, sg * h / 2), (0.0, sg * 0.02)]
        g.hull(kind, [(x + u, y + v, z + s * tt) for (u, v) in q for tt in (0.0, t)])
    if glow:                                                                      # glowing waist gem
        e = w * 0.16
        g.hull(G, [(x - e, y, z + s * t), (x + e, y, z + s * t), (x, y - e * 1.4, z + s * t), (x, y + e * 1.4, z + s * t),
                   (x, y, z + s * (t + 0.05))])


def spider_leg(g, pts, r0, r1, kind=CHIT, joint=RED, spikes=True, tip=None):
    """jointed spider leg through pts (polyline): chitin segments, red joint bands, bristle spikes"""
    horn(g, kind, pts, r0, r1, n=6)
    for i, p in enumerate(pts[1:-1], 1):
        rr = r0 + (r1 - r0) * i / (len(pts) - 1)
        ball(g, joint, p, rr * 1.18, n=6)
    if spikes:
        for a, b in zip(pts[:-1], pts[1:]):
            a, b = Vector(a), Vector(b)
            m = a.lerp(b, 0.5); d = (b - a).normalized()
            nrm = d.cross(Vector((0, 0, 1)))
            if nrm.length < 0.1: nrm = d.cross(Vector((1, 0, 0)))
            nrm.normalize()
            if nrm.y < 0: nrm = -nrm
            g.spike(D, tuple(m), tuple(m + nrm * 0.20 + d * 0.06), 0.07, 0.07)
    if tip:
        a, b = Vector(pts[-2]), Vector(pts[-1])
        g.spike(tip, tuple(b), tuple(b + (b - a).normalized() * 0.30), 0.12, 0.12)


def web(g, c, r, spokes, rings, a0=0.0, a1=2 * math.pi, t=0.04, w=0.05, kind=WEB, node=None, axis='z'):
    """radial spider web in the plane normal to axis ('z' XY plane, 'x' ZY plane); spokes + polygonal rings"""
    def P(rr, a):
        u, v = rr * math.cos(a), rr * math.sin(a)
        return (c[0] + u, c[1] + v, c[2]) if axis == 'z' else (c[0], c[1] + v, c[2] + u)
    up = (0, 0, 1) if axis == 'z' else (1, 0, 0)
    full = abs(a1 - a0 - 2 * math.pi) < 1e-3
    n = spokes if full else spokes - 1
    angs = [a0 + (a1 - a0) * i / n for i in range(spokes)]
    for a in angs:
        g.st(kind, P(r * 0.08, a), P(r, a), w, t, up=up)
    for k in range(1, rings + 1):
        rr = r * k / (rings + 0.3)
        seq = angs + ([angs[0]] if full else [])
        for a, b in zip(seq[:-1], seq[1:]):
            g.st(kind, P(rr, a), P(rr * 0.96, b), w * 0.8, t * 0.8, up=up)
    if node:
        for a in angs[::2]:
            ball(g, node, P(r * 0.66, a), 0.06, n=4)


def fang(g, a, b, r, kind=RED):
    """curved fang hooking inward/down from a to b"""
    a, b = Vector(a), Vector(b)
    m = a.lerp(b, 0.5) + Vector((0, 0, 0.10))
    horn(g, kind, bezier(tuple(a), tuple(m), tuple(b), n=3), r, r * 0.15, n=6)


def drop(g, kind, c, r):
    ball(g, kind, c, (r, r * 1.05, r), n=6)
    g.hull(kind, [(c[0] + r * 0.6 * math.cos(q), c[1] + r * 0.3, c[2] + r * 0.6 * math.sin(q)) for q in [k * math.pi / 3 for k in range(6)]] + [(c[0], c[1] + r * 1.9, c[2])])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # carapace plates + red band
        g.b(CHIT, LX - 0.62, LX + 0.62, 2.18, 2.72, -0.54, 0.54)
        g.b(RED, LX - 0.64, LX + 0.64, 2.40, 2.48, -0.56, 0.56)
        for (y, x) in ((2.62, -0.30), (2.62, 0.30)):
            g.spike(D, (LX + x, y, 0.54), (LX + x * 1.2, y + 0.10, 0.78), 0.12, 0.12)

    def knee(g, R):                                                               # red joint + forward knee spike
        ball(g, RED, (LX, 2.00, 0.46), 0.22, n=6)
        g.spike(CHIT, (LX, 2.04, 0.56), (LX, 2.30, 0.96), 0.20, 0.16)

    def shin(g, R):                                                               # segmented spider-leg greave, spiky
        octcone(g, CHIT, LX, 0.0, 0.40, 0.56, 1.10, 1.50)
        octcone(g, CHIT, LX, 0.0, 0.46, 0.58, 1.50, 1.86)
        octcol(g, RED, LX, 0.0, 0.50, 1.47, 1.55)
        for (y, a) in ((1.30, 0.0), (1.70, 0.0), (1.30, 1.2), (1.70, 1.2)):
            x = LX + 0.50 * math.sin(a); z = 0.50 * math.cos(a)
            g.spike(D, (x, y, z), (x + 0.28 * math.sin(a), y + 0.14, z + 0.28 * math.cos(a)), 0.12, 0.12)
        g.b(SHEEN, LX - 0.04, LX + 0.04, 1.16, 1.80, 0.54, 0.58)                 # gloss highlight
        octcol(g, RED, LX, 0.0, 0.47, 1.14, 1.20)
        g.neon(R.at(2), 'S', LX + 0.56, -0.16, 0.16, 1.66, 1.70, t=0.03)

    def foot(g, R):                                                               # pointed tarsus claws (3 toes + heel)
        g.b(D, LX - 0.50, LX + 0.50, 0.30, 0.78, -0.46, 0.46)
        g.b(CHIT, LX - 0.56, LX + 0.56, 0.10, 0.40, -0.60, 0.50)
        for dx in (-0.36, 0.0, 0.36):
            g.hull(CHIT, [(LX + dx - 0.16, 0.10, 0.40), (LX + dx + 0.16, 0.10, 0.40), (LX + dx - 0.14, 0.42, 0.40),
                          (LX + dx + 0.14, 0.42, 0.40), (LX + dx * 1.3, 0.0, 1.20), (LX + dx * 1.3, 0.06, 1.20)])
            ball(g, RED, (LX + dx, 0.26, 0.48), 0.12, n=6)
        g.spike(CHIT, (LX, 0.24, -0.56), (LX, 0.04, -0.98), 0.30, 0.18)
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.10, -0.60, 0.60)
        g.neon(R.at(1), 'S', LX + 0.56, -0.40, 0.40, 0.26, 0.29, t=0.03)
    leg(g, R, thigh=CHIT, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=CHIT, chest=CHIT, belly=CHIT, skip=('pecs',))
    # glossy carapace pecs with red edge
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.hull(CHIT, [(x0, 4.66, 0.70), (x1, 4.66, 0.70), (x0, 5.62, 0.70), (x1, 5.62, 0.70),
                      (sx * 0.80, 4.76, 0.86), (sx * 1.36, 4.76, 0.82), (sx * 0.80, 5.54, 0.88), (sx * 1.36, 5.54, 0.84)])
        g.b(SHEEN, *sorted((sx * 0.86, sx * 0.96)), 5.00, 5.48, 0.86, 0.90)
        g.b(RED, *sorted((sx * 1.36, sx * 1.46)), 4.66, 5.62, 0.68, 0.84)
    # red hourglass on the belly (glows at tier 3)
    hourglass(g, (0.0, 3.62, 0.48), 0.60, 0.56, t=0.06, kind=RED, glow=R.at(3))
    # silver web threads over the chest corners
    for sx in (-1, 1):
        web(g, (sx * 1.48, 5.76, 0.90), 0.66, 4, 2, a0=math.pi if sx > 0 else -math.pi / 2,
            a1=1.5 * math.pi if sx > 0 else 0.0, t=0.03, w=0.04)
    # small fang clasp at the collar
    for sx in (-1, 1):
        fang(g, (sx * 0.22, 5.86, 0.70), (sx * 0.08, 5.40, 0.92), 0.08)


def head(p, g, R):
    base.neck(g, R)
    # cephalothorax: rounded black dome
    ball(g, CHIT, (0.0, 6.76, -0.06), (0.74, 0.66, 0.76), n=8)
    ball(g, SHEEN, (-0.26, 7.10, 0.30), (0.16, 0.10, 0.12), n=6)
    g.b(CHIT, -0.56, 0.56, 6.14, 6.60, -0.54, 0.50)
    g.b(RED, -0.60, 0.60, 6.24, 6.32, -0.56, 0.54)
    # 8 eyes: 2 big front, 2 medium, 4 small on top
    for sx in (-1, 1):
        ball(g, D, (sx * 0.18, 6.80, 0.60), 0.17, n=6)
        ball(g, 'Eyes', (sx * 0.18, 6.80, 0.66), 0.13, n=6)
        ball(g, 'Eyes', (sx * 0.42, 6.94, 0.50), 0.09, n=6)
        ball(g, 'Eyes', (sx * 0.12, 7.12, 0.52), 0.07, n=6)
        ball(g, 'Eyes', (sx * 0.32, 7.20, 0.38), 0.06, n=6)
    # chelicerae + curved fangs, palps
    for sx in (-1, 1):
        g.b(CHIT, sx * 0.20 - 0.14, sx * 0.20 + 0.14, 6.26, 6.56, 0.46, 0.70)
        fang(g, (sx * 0.20, 6.30, 0.68), (sx * 0.06, 5.98, 0.66), 0.08, kind=RED)
        horn(g, CHIT, [(sx * 0.46, 6.40, 0.44), (sx * 0.62, 6.30, 0.70), (sx * 0.54, 6.10, 0.84)], 0.07, 0.04, n=5)
    # hourglass crest on top + spiky ridge
    g.hull(RED, [(-0.16, 7.30, 0.0), (0.16, 7.30, 0.0), (0.0, 7.30, -0.34), (-0.16, 7.30, -0.68), (0.16, 7.30, -0.68),
                 (-0.10, 7.38, -0.10), (0.10, 7.38, -0.10), (0.0, 7.38, -0.34), (-0.10, 7.38, -0.58), (0.10, 7.38, -0.58)])
    for (z, h) in ((-0.10, 0.38), (-0.40, 0.56), (-0.66, 0.34)):
        g.spike(D, (0.0, 7.30, z), (0.0, 7.30 + h, z - 0.16), 0.14, 0.10)
    if R.at(3):
        drop(g, G, (0.06, 5.92, 0.66), 0.05)
        drop(g, G, (-0.06, 5.92, 0.66), 0.05)


def arms(p, g, R):
    def fore(g, R):                                                               # chitin segments with bristles
        octcone(g, CHIT, 2.09, 0.0, 0.52, 0.62, 2.86, 3.40)
        octcone(g, CHIT, 2.09, 0.0, 0.58, 0.50, 3.40, 3.96)
        octcol(g, RED, 2.09, 0.0, 0.62, 3.36, 3.44)
        for (y, ax, az) in ((3.10, 1, 0), (3.70, 1, 0), (3.10, 0.4, 0.9), (3.70, 0.4, 0.9), (3.40, 0.0, -1.0)):
            x = 2.09 + 0.58 * ax; z = 0.58 * az
            g.spike(D, (x, y, z), (x + 0.26 * ax, y - 0.06, z + 0.26 * az), 0.12, 0.12)
        hourglass(g, (2.09, 3.66, 0.56), 0.36, 0.30, t=0.04, kind=RED, glow=R.at(3))
        g.neon(R.at(2), 'S', 2.70, -0.06, 0.06, 2.96, 3.30, t=0.03)

    def fist(g, R):                                                               # fang claw: two curved red fangs
        g.b(D, 1.56, 2.62, 2.40, 2.72, -0.50, 0.50)
        g.b(CHIT, 1.62, 2.56, 2.16, 2.44, -0.46, 0.46)
        for sz in (-1, 1):
            horn(g, CHIT, [(2.09, 2.30, sz * 0.24), (2.09, 2.10, sz * 0.50), (2.09, 1.98, sz * 0.40)], 0.15, 0.10, n=6)
            fang(g, (2.09, 2.00, sz * 0.40), (2.09, 1.92, sz * 0.04), 0.09, kind=RED)
        if R.at(3):
            drop(g, G, (2.09, 1.90, 0.24), 0.05)
    arm(g, R, upper=CHIT, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CHIT, layers=2, skip=('front', 'side', 'crest'))
    g.b(RED, 1.34, 2.72, 6.40, 6.46, -0.64, 0.64)
    hourglass(g, (2.06, 6.08, 0.77), 0.48, 0.40, t=0.05, kind=RED, glow=R.at(3))
    # two jointed spider legs arching up and out from the pad (front + back)
    for (z, s) in ((0.36, 1.0), (-0.36, 0.86)):
        pts = [(2.20, 6.70, z), (2.70, 7.40 * s + 6.70 * (1 - s), z * 1.3), (3.20, 7.20 * s + 6.6 * (1 - s), z * 1.5),
               (3.40, 6.40, z * 1.6), (3.30, 5.70, z * 1.6)]
        spider_leg(g, pts, 0.15, 0.07, tip=RED)
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.66, 5.69, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=CHIT)
    # big spider abdomen bulb on the back with the hourglass and spinnerets
    ball(g, CHIT, (0.0, 4.60, -1.66), (0.88, 0.92, 0.36), n=8)
    ball(g, SHEEN, (-0.30, 5.00, -1.86), (0.20, 0.14, 0.12), n=6)
    hourglass(g, (0.0, 4.56, -1.96), 0.92, 0.66, t=0.06, axis='-z', kind=RED, glow=R.at(3))
    for dx in (-0.16, 0.0, 0.16):
        g.spike(CHIT, (dx, 3.84, -1.70), (dx * 1.6, 3.56, -1.86), 0.14, 0.14)
    for (dx, dy) in ((-0.56, 5.10), (0.56, 5.10), (-0.62, 4.10), (0.62, 4.10)):
        ball(g, RED, (dx, dy, -1.90), 0.08, n=6)
    # silk thread trailing down
    g.st(WEB, (0.0, 3.60, -1.86), (0.10, 3.40, -1.90), 0.04, 0.04)
    g.neon(R.at(2), 'K', -1.46, -0.70, 0.70, 3.70, 3.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(CHIT, 0.86, 1.26, 5.30, 6.20, -1.86, -1.56)
    g.b(RED, 0.94, 1.30, 5.70, 5.80, -1.90, -1.52)
    # radial web fan anchored at the root
    web(g, (1.16, 5.80, z), 2.20, 6, 4, a0=-0.50, a1=1.15, t=0.04, w=0.06, node=G if R.at(3) else None)
    # two framing spider legs: upper and lower edge of the fan
    spider_leg(g, [(1.10, 6.10, z - 0.06), (1.90, 7.20, z - 0.10), (2.70, 7.70, z - 0.10), (3.40, 7.30, z - 0.06)],
               0.13, 0.06, tip=RED)
    spider_leg(g, [(1.10, 5.50, z - 0.06), (2.20, 5.20, z - 0.10), (3.10, 4.80, z - 0.10), (3.50, 4.30, z - 0.06)],
               0.13, 0.06, tip=RED)
    squeeze_x(p, 1.2, 3.30)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny black widow on the pedestal
        ball(g, CHIT, (0.0, -0.18, -0.10), (0.34, 0.30, 0.38), n=8)
        ball(g, CHIT, (0.0, -0.30, 0.30), (0.18, 0.14, 0.18), n=6)
        g.hull('Glow', [(-0.10, 0.12, -0.20), (0.10, 0.12, -0.20), (0.0, 0.12, -0.06), (-0.10, 0.12, 0.08), (0.10, 0.12, 0.08),
                        (-0.10, 0.15, -0.20), (0.10, 0.15, -0.20), (0.0, 0.15, -0.06), (-0.10, 0.15, 0.08), (0.10, 0.15, 0.08)])
        for sx in (-1, 1):
            for k, a in enumerate((0.7, 0.25, -0.25, -0.7)):
                ca, sa = math.cos(a), math.sin(a)
                horn(g, CHIT, [(sx * 0.14, -0.30, 0.30 + sa * 0.10), (sx * 0.46, -0.06, 0.26 + sa * 0.44),
                               (sx * 0.62, -0.62, 0.20 + sa * 0.58)], 0.05, 0.025, n=4)
            ball(g, 'Glow', (sx * 0.07, -0.26, 0.47), 0.04, n=4)
    corebase.crystal(g, R, body=CHIT, heart=heart, claws=False)
    g.ring('Ring1', 1.12, 0.08, 0.08, n=8, nodes=0.07)
    if R.at(3):
        g.ring('Ring2', 0.86, 0.05, 0.05, n=8, nodes=0.05, rot=math.pi / 8)
