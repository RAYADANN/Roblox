# HYDRA — Bricked components (rank 21, tier 3), Bricked core (Gyro gate around a sea pearl, serpent-scale rings)
# Read: three-headed sea serpent — teal scales, cream belly bands, gold fins and frills, fangs.
# Head = three serpent heads on curving necks; pads = coiled serpent body with a gold fin crest;
# legs = scaled with cream ventral bands + webbed gold claws; forearms = a biting serpent head;
# back = spiny dorsal ridge with a coiled tail; wings = big gold-ribbed sea fins. Tier 3: huge silhouette, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w3glib import cyl, ringc, ball, horn, bezier, _frame

THEME = {
    'name': 'hydra', 'core': 'gyro',
    'colors': {'Body': (0.07, 0.56, 0.48), 'Body2': (0.95, 0.87, 0.60), 'Body3': (0.98, 0.70, 0.14),
               'Body4': (0.10, 0.26, 0.44), 'Dark': (0.04, 0.09, 0.10), 'Ring1': (0.07, 0.56, 0.48), 'Ring2': (0.98, 0.70, 0.14)},
}
SC_, BEL, FIN, DEEP = 'Body', 'Body2', 'Body3', 'Body4'


def snake_head(g, R, p, f, s=1.0, up=(0, 1, 0), crest=True):
    """serpent head: skull from p (back) along forward f, lower jaw open, fangs, glowing eyes, gold horn fins"""
    p = Vector(p); f = Vector(f).normalized(); u = Vector(up); sd = f.cross(u).normalized(); u = sd.cross(f).normalized()
    L, W, H = 0.95 * s, 0.30 * s, 0.22 * s
    def P(a, b, c): return tuple(p + f * a + sd * b + u * c)
    # skull (upper jaw)
    g.hull(SC_, [P(0, b, c) for b in (-W, W) for c in (-H * 0.2, H)] + [P(L * 0.55, b, c) for b in (-W * 0.9, W * 0.9) for c in (-H * 0.1, H * 0.9)]
           + [P(L, b, c) for b in (-W * 0.45, W * 0.45) for c in (-H * 0.1, H * 0.35)])
    # brow ridges (dark) + eyes
    for sg in (-1, 1):
        g.hull(D, [P(a, sg * b, c) for a in (L * 0.22, L * 0.50) for b in (W * 0.55, W * 1.02) for c in (H * 0.80, H * 1.08)])
        g.hull('Eyes', [P(a, sg * b, c) for a in (L * 0.26, L * 0.44) for b in (W * 0.92, W * 1.06) for c in (H * 0.45, H * 0.78)])
    # lower jaw, hinged open
    g.hull(BEL, [P(0.04 * s, b, c) for b in (-W * 0.85, W * 0.85) for c in (-H * 0.7, -H * 0.25)]
           + [P(L * 0.86, b, c) for b in (-W * 0.40, W * 0.40) for c in (-H * 1.35, -H * 1.05)])
    g.hull(D, [P(L * 0.25, b, c) for b in (-W * 0.6, W * 0.6) for c in (-H * 0.35, -H * 0.15)] + [P(L * 0.80, b, c) for b in (-W * 0.3, W * 0.3) for c in (-H * 1.0, -H * 0.85)])
    # fangs
    for sg in (-1, 1):
        a = Vector(P(L * 0.82, sg * W * 0.32, -H * 0.05)); g.spike(BEL, tuple(a), tuple(a - u * 0.20 * s + f * 0.02), 0.07 * s, 0.07 * s)
    # nostril + snout plate
    g.hull(BEL, [P(a, b, c) for a in (L * 0.62, L * 0.98) for b in (-W * 0.30, W * 0.30) for c in (H * 0.35, H * 0.42)])
    if crest:   # gold horn fins sweeping back
        for sg in (-1, 1):
            horn(g, FIN, [P(L * 0.18, sg * W * 0.7, H * 0.9), P(-L * 0.10, sg * W * 1.1, H * 1.6), P(-L * 0.45, sg * W * 1.3, H * 2.0)], 0.07 * s, 0.015)
        g.hull(FIN, [P(L * 0.05, b, H) for b in (-0.02, 0.02)] + [P(-L * 0.40, b, H * 2.1) for b in (-0.02, 0.02)] + [P(-L * 0.30, b, H * 0.6) for b in (-0.02, 0.02)])


def neck(g, pts, r0, r1, belly_side=(0, 0, 1)):
    """scaled serpent neck: teal frusta with cream belly bands"""
    horn(g, SC_, pts, r0, r1, n=8, kinds=(SC_, SC_, D))
    bs = Vector(belly_side)
    for a, b in zip(pts[:-1], pts[1:]):
        m = (Vector(a) + Vector(b)) / 2
        g.b(BEL, m.x - r1 * 0.55, m.x + r1 * 0.55, m.y - 0.05, m.y + 0.05, m.z + bs.z * r0 * 0.7, m.z + bs.z * r0 * 1.02, flat=True)


def scales(g, x0, x1, y0, y1, z, rows=3, cols=4, kind=SC_, alt=D):
    """overlapping scale shingles on a front face"""
    w = (x1 - x0) / cols; h = (y1 - y0) / rows
    for j in range(rows):
        off = (w / 2) if j % 2 else 0.0
        for i in range(cols):
            a = x0 + i * w + off
            if a + w > x1 + 1e-3: continue
            y = y1 - (j + 1) * h
            g.hull(kind, [(a, y + h, z), (a + w, y + h, z), (a + w / 2, y, z), (a, y + h, z + 0.08), (a + w, y + h, z + 0.08), (a + w / 2, y, z + 0.08), (a + w / 2, y + h * 0.4, z + 0.12)])
            g.b(alt, a, a + w, y + h - 0.03, y + h, z, z + 0.04, flat=True)


def finfan(g, root, tips, z, t=0.05, mem=DEEP, rib=FIN, glow=False):
    """fin: gold spines from root to tips with membrane panels between neighbours"""
    r = Vector(root)
    for a, b in zip(tips[:-1], tips[1:]):
        g.hull(mem, [(r.x, r.y, z + s) for s in (-t, t)] + [(a[0], a[1], z + s) for s in (-t, t)] + [(b[0], b[1], z + s) for s in (-t, t)]
               + [((a[0] + b[0]) / 2 * 0.95 + r.x * 0.05, (a[1] + b[1]) / 2 * 0.95 + r.y * 0.05, z + s) for s in (-t, t)], flat=True)
    for tp in tips:
        horn(g, rib, [(r.x, r.y, z), ((r.x + tp[0]) / 2, (r.y + tp[1]) / 2, z + 0.02), (tp[0], tp[1], z)], 0.07, 0.02)
        if glow:
            ball(g, G, (tp[0], tp[1], z), 0.05, n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, SC_, LX, 0.0, 0.60, 1.10, 1.86)
        for y in (1.16, 1.40, 1.64):                                               # cream ventral bands at the front
            g.b(BEL, LX - 0.40, LX + 0.40, y, y + 0.18, 0.50, 0.66)
        for (y, L) in ((1.70, 0.42), (1.36, 0.32)):                                # gold fin spikes on the calf
            g.taper(FIN, (LX + 0.30, y, -0.50), (LX + 0.46, y + 0.20, -0.50 - L), 0.10, 0.20, 0.03, 0.04)
        g.neon(R.at(2), 'S', LX + 0.60, -0.40, 0.40, 1.47, 1.50, t=0.03)

    def foot(g, R):                                                                # webbed claw foot
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.90, 0.80)
        g.b(SC_, LX - 0.56, LX + 0.56, 0.16, 0.74, -0.80, 0.70)
        for k in (-1, 0, 1):
            x = LX + k * 0.40
            horn(g, SC_, [(x, 0.36, 0.60), (x + k * 0.12, 0.30, 1.10), (x + k * 0.16, 0.16, 1.40)], 0.16, 0.10)
            g.spike(FIN, (x + k * 0.16, 0.20, 1.36), (x + k * 0.18, 0.04, 1.66), 0.14, 0.12, up=(1, 0, 0))
        g.hull(DEEP, [(LX - 0.40, 0.18, 0.66), (LX + 0.40, 0.18, 0.66), (LX - 0.56, 0.18, 1.36), (LX + 0.56, 0.18, 1.36),
                      (LX - 0.40, 0.24, 0.66), (LX + 0.40, 0.24, 0.66), (LX - 0.56, 0.22, 1.36), (LX + 0.56, 0.22, 1.36)])
        g.b(BEL, LX - 0.40, LX + 0.40, 0.40, 0.66, 0.70, 0.74)
        g.neon(R.at(1), 'S', LX + 0.56, -0.70, 0.60, 0.44, 0.48, t=0.03)

    def knee(g, R):
        g.hull(FIN, [(LX - 0.30, 1.86, 0.50), (LX + 0.30, 1.86, 0.50), (LX, 2.50, 0.66), (LX - 0.30, 1.86, 0.62), (LX + 0.30, 1.86, 0.62), (LX, 1.70, 0.90)])
        g.b(G if R.at(2) else D, LX - 0.06, LX + 0.06, 1.90, 2.30, 0.78, 0.84)

    def thigh(g, R):
        scales(g, LX - 0.56, LX + 0.56, 2.16, 2.72, 0.60, rows=2, cols=4)
    leg(g, R, thigh=SC_, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SC_, chest=SC_, belly=BEL, skip=('pecs', 'abs'))
    for i, y in enumerate((3.32, 3.54, 3.76)):                                     # cream ventral belly plates
        w = 0.70 - i * 0.04
        g.b(BEL, -w, w, y, y + 0.18, 0.45, 0.58)
        g.b(D, -w, w, y + 0.18, y + 0.21, 0.45, 0.56, flat=True)
    for sx in (-1, 1):                                                             # scaled pecs
        scales(g, sx * 0.72 if sx > 0 else -1.44, 1.44 if sx > 0 else -0.72, 4.70, 5.66, 0.70, rows=3, cols=3)
        g.neon(R.at(2), 'F', 0.78, *(sorted((sx * 0.78, sx * 1.38))), 4.64, 4.68, t=0.03)
    # serpent coiling around the waist
    pts = [(-1.10, 3.10, 0.40), (-0.60, 3.30, 0.72), (0.0, 3.20, 0.80), (0.60, 3.30, 0.72), (1.10, 3.10, 0.40)]
    horn(g, SC_, pts, 0.16, 0.16, n=8, kinds=(SC_, D))
    # gold frill around the collar
    for k in range(7):
        x = -0.90 + k * 0.30
        g.taper(FIN, (x, 5.70, 0.30), (x * 1.15, 6.06, 0.56), 0.24, 0.06, 0.06, 0.03)


def head(p, g, R):
    base.neck(g, R)
    # three necks rising from a shared scaled base
    octcol(g, SC_, 0.0, 0.0, 0.62, 6.10, 6.40, rz=0.52)
    for x in (-0.36, 0.0, 0.36):
        g.b(BEL, x - 0.12, x + 0.12, 6.14, 6.36, 0.50, 0.56, flat=True)
    neck(g, [(0.0, 6.30, -0.05), (0.0, 6.80, -0.10), (0.0, 7.30, -0.05)], 0.30, 0.25)
    snake_head(g, R, (0.0, 7.42, -0.36), (0, -0.12, 1), s=1.25)
    for sx in (-1, 1):
        neck(g, [(sx * 0.30, 6.30, 0.0), (sx * 0.78, 6.60, 0.0), (sx * 1.06, 7.00, 0.05)], 0.24, 0.19)
        snake_head(g, R, (sx * 1.06, 7.04, -0.24), (sx * 0.45, -0.10, 1), s=0.95)
    g.neon(R.at(1), 'F', 0.52, -0.50, 0.50, 6.20, 6.24, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, SC_, 2.09, 0.0, 0.62, 2.84, 3.96)
        for y in (2.92, 3.22, 3.52):
            g.b(BEL, 1.70, 2.48, y, y + 0.18, 0.56, 0.66)
        # serpent head biting forward on the outer side
        horn(g, SC_, [(2.72, 3.86, -0.40), (2.84, 3.70, -0.10), (2.86, 3.52, 0.20)], 0.20, 0.17, n=8, kinds=(SC_, D))
        snake_head(g, R, (2.86, 3.50, 0.10), (0.05, -0.05, 1), s=0.72, crest=R.at(2))
        g.neon(R.at(1), 'F', 0.66, 1.70, 2.48, 3.13, 3.16, t=0.03)

    def upper(g, R):
        scales(g, 1.62, 2.34, 4.34, 5.04, 0.42, rows=2, cols=2)

    def fist(g, R):
        block_fist(g, R, shell=SC_, knuckle=FIN, palm=D)
        for i in range(4):
            x = 1.58 + i * 0.33
            g.spike(FIN, (x, 1.94, 0.62), (x, 1.70, 0.86), 0.10, 0.10, up=(1, 0, 0))
    arm(g, R, upper=SC_, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SC_, layers=2, skip=('front', 'crest'))
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=G if R.at(2) else D)
    # coiled serpent body on top of the pad (3 stacked rings)
    for i, (r, y) in enumerate(((0.62, 6.86), (0.50, 7.06), (0.34, 7.24))):
        ringc(g, SC_ if i != 1 else BEL, (2.03, y, 0.0), r - 0.16, r, 0.18, axis='y', n=10)
    g.b(D, 1.94, 2.12, 6.76, 7.36, -0.09, 0.09)
    # tail tip rising from the coil + gold fin crest fanning backwards
    horn(g, SC_, [(2.03, 7.30, 0.0), (2.06, 7.48, -0.20), (2.10, 7.56, -0.50)], 0.10, 0.02)
    finfan(g, (2.40, 6.60, 0.0), [(2.95, 7.30, 0.0), (3.10, 6.90, 0.0), (3.10, 6.40, 0.0)], 0.0, t=0.04, glow=R.at(3))


def reactor(p, g, R):
    base.reactor(g, R, shell=SC_)
    cz = -1.44
    # scaled hump with a spiny dorsal fin ridge
    g.b(SC_, -0.60, 0.60, 3.72, 5.40, -1.60, -1.40)
    for j, y in enumerate((5.10, 4.70, 4.30, 3.90)):
        g.b(BEL, -0.50, 0.50, y, y + 0.22, -1.66, -1.60)
    tips = [(0.0, 6.70), (0.0, 6.30), (0.0, 5.90), (0.0, 5.50)]
    for k, y0 in enumerate((5.30, 4.90, 4.50, 4.10)):                              # dorsal spines (in the YZ plane)
        L = 0.90 - k * 0.12
        horn(g, FIN, [(0.0, y0, -1.62), (0.0, y0 + 0.30, -1.62 - L * 0.5), (0.0, y0 + 0.50, -1.62 - L)], 0.08, 0.02)
    g.hull(DEEP, [(s, 5.40, -1.62) for s in (-0.04, 0.04)] + [(s, 4.0, -1.62) for s in (-0.04, 0.04)]
           + [(s, 6.00, -1.99) for s in (-0.04, 0.04)] + [(s, 4.40, -1.98) for s in (-0.04, 0.04)], flat=True)
    # coiled tail spiral low on the back
    pts = []
    for i in range(13):
        t = i / 12; a = math.pi * 0.5 + t * 2.0 * math.pi; r = 0.62 * (1 - 0.6 * t)
        pts.append((r * math.cos(a), 4.10 + r * math.sin(a) * 0.55, -1.62 - 0.05 * t))
    horn(g, SC_, pts, 0.14, 0.04, n=6, kinds=(SC_, SC_, D))
    g.neon(R.at(1), 'K', -1.66, -0.40, 0.40, 3.76, 3.80, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(SC_, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    tips = [(1.70, 7.85), (2.60, 7.60), (3.30, 6.90), (3.55, 6.00), (3.30, 5.10), (2.70, 4.50)]
    if not R.at(3): tips = tips[1:]
    finfan(g, (1.10, 5.75), tips, -1.76, t=0.04, glow=R.at(2))
    for tp in tips[1::2]:                                                         # scalloped edge droplets
        ball(g, FIN, (tp[0] * 0.92 + 0.08, tp[1] * 0.92 + 0.46, -1.76), 0.07, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):
        ball(g, BEL, (0.0, 0.0, 0.0), 0.40, n=10)                                 # sea pearl
        ball(g, G, (0.0, 0.04, 0.10), 0.30, n=8)
        for k in range(3):                                                         # three tiny serpent heads guarding
            a = math.pi / 2 + k * 2 * math.pi / 3
            p = Vector((0.58 * math.cos(a), 0.58 * math.sin(a), 0.10))
            snake_head(g, R, tuple(p), tuple(-p.normalized() * 0.4 + Vector((0, 0, 1))), s=0.34, crest=False)
    corebase.gyro(g, R, body=SC_, heart=heart)
    g.ring('Ring1', 0.92, 0.16, 0.14, n=12)
    for k in range(12):                                                            # scale studs on the spinning ring
        a = k * math.pi / 6
        g.ob('Ring2' if k % 3 == 0 else 'Ring1', (1.02 * math.cos(a), 1.02 * math.sin(a), 0.0), (0.06, 0.08, 0.10), rot=(0, 0, a))
    g.ring('Ring2', 0.68, 0.05, 0.06, n=12)
