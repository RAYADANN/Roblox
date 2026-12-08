# TRIKE — Segfault components (rank 19, tier 3), Segfault core (Crystal pedestal holding a triceratops skull)
# Read: TRICERATOPS — warm orange hide, cream belly, dark-brown stripes, bone-white horns and frill spikes.
# Head = triceratops head: big bony frill shield with edge spikes, two long brow horns + nose horn, parrot beak;
# pads = mini frill shields with spike rims and a horn; legs = stout elephant-like legs with 3 broad hoof-toes;
# forearms = armoured scute bracers with a forward horn; fists = 3 blunt hoof-claws; back = thick tail with
# osteoderm knobs; wings = bony frill fans (spiked fan shields). Tier 3: glowing frill veins, extra horns.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5qlib import cyl, ringc, ball, horn, bezier, rbox, sector

THEME = {
    'name': 'trike', 'core': 'crystal',
    'colors': {'Body': (0.88, 0.50, 0.18), 'Body2': (0.97, 0.86, 0.64), 'Body3': (0.40, 0.21, 0.11),
               'Body4': (0.96, 0.94, 0.86), 'Dark': (0.12, 0.10, 0.09), 'Ring1': (0.97, 0.86, 0.64), 'Ring2': (0.40, 0.21, 0.11)},
}
HIDE, BELLY, STR, BONE = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def bonehorn(g, a, b, r, curve=(0, 0.1, 0)):
    a, b = Vector(a), Vector(b); m = a.lerp(b, 0.5) + Vector(curve)
    horn(g, BONE, [tuple(a), tuple(m), tuple(b)], r, 0.02, n=8)


def frill(g, c, r, a0, a1, t, z, n=7, spikes=True, kinds=(HIDE, STR), glow=False, spike_k=BONE):
    """fan-shaped bony frill in the XY plane centred c, from angle a0 to a1, radius r, edge spikes"""
    sector(g, kinds[0], c, 0.0, r, a0, a1, z - t / 2, z + t / 2, n=n)
    sector(g, kinds[1], c, r * 0.62, r * 0.80, a0 + 0.08, a1 - 0.08, z + t / 2, z + t / 2 + 0.04, n=n)
    if glow:
        sector(g, G, c, r * 0.70, r * 0.74, a0 + 0.12, a1 - 0.12, z + t / 2 + 0.04, z + t / 2 + 0.06, n=n)
    if spikes:
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            p0 = (c[0] + r * 0.94 * math.cos(a), c[1] + r * 0.94 * math.sin(a), z)
            p1 = (c[0] + r * 1.22 * math.cos(a), c[1] + r * 1.22 * math.sin(a), z)
            g.spike(spike_k, p0, p1, 0.18, t * 0.9, up=(0, 0, 1))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        ball(g, HIDE, (LX + 0.04, 2.42, -0.02), (0.72, 0.42, 0.66), n=8)
        for y in (2.26, 2.50):
            g.ob(STR, (LX + 0.72, y, -0.10), (0.04, 0.05, 0.34), rot=(0.4, 0, 0))
        g.neon(R.at(3), 'S', LX + 0.76, -0.04, 0.04, 2.28, 2.60, t=0.03)

    def knee(g, R):                                                               # bony knee scute
        g.spike(BONE, (LX, 2.00, 0.50), (LX, 2.10, 0.86), 0.30, 0.20, up=(1, 0, 0))

    def shin(g, R):                                                               # stout elephant shin
        octcone(g, HIDE, LX, 0.0, 0.60, 0.62, 1.10, 1.86)
        for i, y in enumerate((1.20, 1.46)):
            g.b(BELLY, LX - 0.40, LX + 0.40, y, y + 0.20, 0.56, 0.66)
        for y in (1.30, 1.64):
            g.ob(STR, (LX + 0.62, y, -0.10), (0.04, 0.05, 0.34), rot=(0.45, 0, 0))
        for z in (-0.30, 0.0, 0.30):                                              # osteoderm knobs at the back
            ball(g, STR, (LX, 1.60, -0.58 + abs(z) * 0.1), 0.10, n=6)
        g.neon(R.at(2), 'F', 0.66, LX - 0.03, LX + 0.03, 1.70, 1.84, t=0.03)

    def foot(g, R):                                                               # round foot with 3 broad hoof-toes
        cyl(g, HIDE, (LX, 0.42, 0.10), 0.66, 0.70, axis='y', n=10, r2=0.54)
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.10, -0.60, 0.80)
        for dx in (-0.36, 0.0, 0.36):
            rbox(g, BONE, LX + dx - 0.16, LX + dx + 0.16, 0.0, 0.34, 0.62, 0.94, c=0.07)
        g.b(STR, LX - 0.60, LX + 0.60, 0.62, 0.70, -0.50, 0.70)
        g.neon(R.at(1), 'S', LX + 0.64, -0.40, 0.40, 0.40, 0.44, t=0.03)
    leg(g, R, thigh=HIDE, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=HIDE, chest=HIDE, belly=BELLY, skip=('abs', 'pecs'))
    for i, y in enumerate((3.32, 3.50, 3.68)):                                    # ribbed cream belly plates
        w = 0.74 - i * 0.02
        g.b(BELLY, -w, w, y, y + 0.16, 0.44, 0.58)
    for sx in (-1, 1):                                                            # scaly pecs with stripes
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(HIDE, x0, x1, 4.66, 5.62, 0.70, 0.86)
        for k in range(3):
            g.ob(STR, (sx * (0.92 + k * 0.20), 5.14, 0.88), (0.05, 0.36, 0.03), rot=(0, 0, sx * 0.35))
        g.neon(R.at(2), 'F', 0.88, x0 + 0.10, x1 - 0.10, 4.70, 4.73, t=0.02)
    # bony collar frill behind the neck (spiked)
    frill(g, (0.0, 5.70, 0.0), 0.86, 0.50, PI - 0.50, 0.12, -0.72, n=5, glow=R.at(3))
    for sx in (-1, 1):                                                            # side horn studs
        g.spike(BONE, (sx * 1.44, 5.20, 0.40), (sx * 1.74, 5.30, 0.60), 0.18, 0.16, up=(0, 1, 0))
    g.neon(R.at(1), 'F', 0.58, -0.70, 0.70, 3.49, 3.50, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # skull
    g.b(HIDE, -0.58, 0.58, 6.14, 7.04, -0.50, 0.40)
    # big frill shield rising behind the head
    frill(g, (0.0, 6.60, -0.52), 1.00, 0.18, PI - 0.18, 0.12, -0.52, n=8, glow=R.at(3), kinds=(STR, HIDE))
    for sx in (-1, 1):                                                            # frill spots
        ball(g, BELLY, (sx * 0.50, 7.20, -0.44), (0.14, 0.14, 0.06), n=6)
    # snout + parrot beak
    g.taper(HIDE, (0.0, 6.70, 0.30), (0.0, 6.50, 1.18), 0.96, 0.70, 0.56, 0.44, up=(0, 1, 0))
    g.taper(BONE, (0.0, 6.42, 1.06), (0.0, 6.22, 1.40), 0.42, 0.36, 0.10, 0.12, up=(0, 1, 0))
    g.taper(HIDE, (0.0, 6.22, 0.30), (0.0, 6.18, 1.00), 0.80, 0.24, 0.40, 0.18, up=(0, 1, 0))
    g.b(D, -0.30, 0.30, 6.30, 6.36, 0.40, 1.04)                                   # mouth line
    # nose horn + 2 long brow horns
    bonehorn(g, (0.0, 6.80, 0.92), (0.0, 7.22, 1.18), 0.12, curve=(0, 0.06, -0.02))
    for sx in (-1, 1):
        bonehorn(g, (sx * 0.32, 7.00, 0.30), (sx * 0.52, 7.70, 1.16), 0.15, curve=(sx * 0.04, 0.22, -0.06))
        g.b(D, sx * 0.40 - 0.14, sx * 0.40 + 0.14, 6.76, 6.92, 0.36, 0.42)        # eyes
        g.b('Eyes', sx * 0.40 - 0.09, sx * 0.40 + 0.09, 6.79, 6.89, 0.40, 0.44, flat=True)
    for z in (-0.30, 0.0):
        g.b(STR, -0.58, 0.58, 6.94, 7.06, z, z + 0.10)
    if R.at(3):                                                                   # extra frill horns
        for sx in (-1, 1):
            bonehorn(g, (sx * 0.80, 7.40, -0.52), (sx * 1.04, 7.96, -0.60), 0.10)
    g.neon(R.at(1), 'F', 0.40, -0.44, 0.44, 6.18, 6.21, t=0.03)


def arms(p, g, R):
    def upper(g, R):
        for y in (4.46, 4.86):
            g.ob(STR, (2.38, y, 0.0), (0.04, 0.05, 0.36), rot=(0.4, 0, 0))

    def fore(g, R):                                                               # armoured scute bracer + forward horn
        octcone(g, HIDE, 2.09, 0.0, 0.58, 0.66, 2.84, 3.96)
        for y in (2.96, 3.30, 3.64):
            g.b(BELLY, 1.76, 2.42, y, y + 0.24, 0.56, 0.68)
        for y in (3.06, 3.50):
            g.ob(STR, (2.74, y, 0.0), (0.04, 0.05, 0.42), rot=(0.4, 0, 0))
        frill(g, (2.74, 3.40, 0.0), 0.44, -PI / 2 + 0.3, PI / 2 - 0.3, 0.08, 0.0, n=4, kinds=(HIDE, STR))   # side scute fan (XY)
        bonehorn(g, (2.09, 3.70, 0.60), (2.09, 3.86, 1.16), 0.12, curve=(0, 0.10, 0))
        g.neon(R.at(2), 'F', 0.68, 2.04, 2.14, 2.96, 3.86, t=0.03)

    def fist(g, R):                                                               # 3 blunt hoof-claws
        rbox(g, HIDE, 1.52, 2.66, 2.26, 2.72, -0.52, 0.52, c=0.08)
        for z in (-0.32, 0.02, 0.36):
            rbox(g, HIDE, 1.80, 2.38, 1.96, 2.30, z - 0.14, z + 0.14, c=0.05)
            rbox(g, BONE, 1.82, 2.36, 1.86, 2.06, z - 0.02, z + 0.24, c=0.05)
        g.neon(R.at(3), 'F', 0.52, 1.70, 2.50, 2.50, 2.53, t=0.02)
    arm(g, R, upper=HIDE, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=HIDE, layers=1, skip=('front', 'side', 'crest'))
    ball(g, HIDE, (2.06, 6.30, 0.0), (0.84, 0.40, 0.80), n=10)
    # mini frill shield standing up on the pad (faces outward, plane ZY)
    for i in range(7):
        a0 = 0.20 + (PI - 0.40) * i / 7; a1 = 0.20 + (PI - 0.40) * (i + 1) / 7
        pts = []
        for a in (a0, a1):
            for r in (0.0, 0.78):
                for x in (2.24, 2.40):
                    pts.append((x, 6.52 + r * math.sin(a) * 0.80, r * math.cos(a)))
        g.hull(HIDE if i % 2 else STR, pts)
    for i in range(8):
        a = 0.20 + (PI - 0.40) * i / 7
        g.spike(BONE, (2.32, 6.52 + 0.74 * math.sin(a) * 0.80, 0.74 * math.cos(a)),
                (2.32, 6.52 + 0.98 * math.sin(a) * 0.80, 0.98 * math.cos(a)), 0.14, 0.12, up=(1, 0, 0))
    bonehorn(g, (2.70, 6.46, 0.30), (3.10, 6.70, 0.80), 0.13, curve=(0.04, 0.12, 0))
    if R.at(3):
        g.f(G, 'S', 2.40, -0.40, 0.40, 6.90, 6.94, 0, 0.03)
    g.neon(R.at(1), 'F', 0.80, 1.60, 2.50, 6.12, 6.16, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=HIDE)
    for y in (3.90, 4.40, 4.90):
        g.b(STR, -0.92, 0.92, y, y + 0.12, -1.44, -1.40)
    # thick tail sweeping down to the side with osteoderm knobs
    pts = [(0.0, 4.50, -1.36), (0.24, 4.06, -1.60), (0.74, 3.80, -1.72), (1.34, 3.72, -1.72), (1.90, 3.78, -1.60)]
    horn(g, HIDE, pts, 0.46, 0.10, n=8)
    for i in range(1, 4):
        ringc(g, STR, pts[i], 0.30 - i * 0.06, 0.38 - i * 0.07, 0.10, axis='x' if i > 1 else 'y', n=8)
        ball(g, BONE, (pts[i][0], pts[i][1] + 0.38 - i * 0.07, pts[i][2]), 0.09, n=6)
    for k, y in enumerate((4.20, 4.70, 5.20)):                                    # bony back plates
        g.spike(BONE if k % 2 == 0 else STR, (0.0, y, -1.42), (0.0, y + 0.30, -1.80), 0.42, 0.10, up=(1, 0, 0))
    g.neon(R.at(2), 'K', -1.44, -0.50, 0.50, 5.28, 5.32, t=0.03)
    if R.at(3):
        horn(g, G, [(0.0, 4.5, -1.66), (0.6, 3.98, -1.92), (1.3, 3.94, -1.94)], 0.04, 0.03, n=4)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # bony frill fan: spiked fan shield opening out and up from the root
    g.st(HIDE, (0.96, 5.60, z), (1.40, 6.00, z), 0.26, 0.26)
    c = (1.30, 5.90, z)
    frill(g, c, 1.70, -0.15, 1.25, 0.12, z, n=8, glow=R.at(3), kinds=(STR, HIDE))
    for k in range(3):                                                            # bone ribs
        a = 0.10 + k * 0.42
        g.st(BONE, (c[0], c[1], z + 0.10), (c[0] + 1.50 * math.cos(a), c[1] + 1.50 * math.sin(a), z + 0.10), 0.08, 0.04)
    for k in range(3):                                                            # spots
        a = 0.30 + k * 0.40
        ball(g, BELLY, (c[0] + 0.70 * math.cos(a + 0.2), c[1] + 0.70 * math.sin(a + 0.2), z + 0.10), (0.14, 0.14, 0.05), n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # triceratops skull
        sector(g, BONE, (0.0, 0.10, -0.20), 0.0, 0.56, 0.15, PI - 0.15, -0.26, -0.18, n=6)
        g.b(BONE, -0.26, 0.26, -0.34, 0.16, -0.20, 0.20)
        g.taper(BONE, (0.0, -0.10, 0.16), (0.0, -0.30, 0.56), 0.40, 0.30, 0.12, 0.10, up=(0, 1, 0))
        for sx in (-1, 1):
            horn(g, BONE, [(sx * 0.14, 0.08, 0.16), (sx * 0.22, 0.30, 0.40), (sx * 0.24, 0.40, 0.66)], 0.06, 0.01, n=6)
            g.b('Glow', sx * 0.14 - 0.05, sx * 0.14 + 0.05, -0.02, 0.06, 0.18, 0.22)
        horn(g, BONE, [(0.0, -0.06, 0.40), (0.0, 0.10, 0.50)], 0.05, 0.01, n=6)
    corebase.crystal(g, R, body=HIDE, heart=heart)
