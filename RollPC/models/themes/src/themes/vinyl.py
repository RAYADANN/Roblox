# VINYL — Overmind components (rank 15, tier 2), Kernel core (Reactor tube with a stack of spinning records;
# topper "vinyle")
# Read: a retro DJ TURNTABLE rig — cream turntable decks, glossy black vinyl records with red labels, chrome
# tonearms and knobs, speaker cones, faders, sound-wave arcs and music notes.
# Head = turntable deck with a record on the platter, chrome tonearm and big DJ headphones; pads = speaker
# cabinets with woofer + tweeter; legs = fader-panel shins on platform disco boots with knob knees;
# forearms = mixer bracers with a record shield on the outer side; chest = VU meters + crossfader belly;
# back = a big vinyl record with tonearm; wings = sound-wave arcs carrying music notes.  Tier 2: glowing grooves/VU.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring
from w6rlib import cyl, ringc, ball, horn, bezier, rbox, sector, Rot

THEME = {
    'name': 'vinyl', 'core': 'reactor',
    'colors': {'Body': (0.94, 0.88, 0.74), 'Body2': (0.10, 0.10, 0.12), 'Body3': (0.90, 0.22, 0.24),
               'Body4': (0.76, 0.78, 0.82), 'Dark': (0.20, 0.17, 0.16), 'Ring1': (0.10, 0.10, 0.12), 'Ring2': (0.90, 0.22, 0.24)},
}
CREAM, VINYL, LABEL, CHROME = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def record(g, c, r, axis='z', t=0.06, glow=False, grooves=2):
    """vinyl record: black disc, raised groove rings, red label, chrome spindle (normal = axis)"""
    cyl(g, VINYL, c, r, t, axis=axis, n=16)
    for k in range(grooves):
        rr = r * (0.62 + 0.30 * k / max(1, grooves - 1)) if grooves > 1 else r * 0.75
        ringc(g, G if glow and k == 0 else D, c, rr - 0.025, rr, t + 0.02, axis=axis, n=16)
    cyl(g, LABEL, c, r * 0.34, t + 0.03, axis=axis, n=12)
    cyl(g, CHROME, c, r * 0.06 + 0.02, t + 0.10, axis=axis, n=6)


def knob(g, c, r, h, axis='y', kind=CHROME):
    cyl(g, kind, c, r, h, axis=axis, n=8)
    off = {'y': (0, h / 2, 0), 'z': (0, 0, h / 2), 'x': (h / 2, 0, 0)}[axis]
    g.b(LABEL, c[0] + off[0] - 0.02, c[0] + off[0] + 0.02, c[1] + off[1] - (0.0 if axis == 'y' else r * 0.8), c[1] + off[1] + (0.02 if axis == 'y' else 0.0),
        c[2] + off[2] - (r * 0.8 if axis == 'y' else 0.0), c[2] + off[2] + 0.02)


def woofer(g, c, r, axis='z', glow=False):
    ringc(g, CHROME, c, r * 0.86, r, 0.10, axis=axis, n=12)
    cyl(g, VINYL, c, r * 0.88, 0.06, axis=axis, n=12)
    sh = {'z': (0, 0, 0.04), 'x': (0.04, 0, 0)}[axis]
    cyl(g, D, (c[0] + sh[0], c[1], c[2] + sh[2]), r * 0.58, 0.06, axis=axis, n=10)
    cyl(g, G if glow else CHROME, (c[0] + 2 * sh[0], c[1], c[2] + 2 * sh[2]), r * 0.26, 0.06, axis=axis, n=8)


def note(g, kind, c, s=1.0, t=0.08):
    """eighth note facing +Z: head + stem + flag"""
    x, y, z = c
    ball(g, kind, (x, y, z), (0.20 * s, 0.15 * s, t), n=8)
    g.b(kind, x + 0.13 * s, x + 0.20 * s, y, y + 0.70 * s, z - t / 2, z + t / 2)
    g.hull(kind, [(x + 0.13 * s, y + 0.70 * s, z + w) for w in (-t / 2, t / 2)] + [(x + 0.20 * s, y + 0.70 * s, z + w) for w in (-t / 2, t / 2)]
           + [(x + 0.46 * s, y + 0.40 * s, z + w) for w in (-t / 2, t / 2)] + [(x + 0.40 * s, y + 0.36 * s, z + w) for w in (-t / 2, t / 2)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # fader panel
        g.b(CREAM, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.56, 0.56)
        g.b(D, LX - 0.46, LX + 0.46, 1.16, 1.80, 0.56, 0.60)
        for k, x in enumerate((LX - 0.28, LX, LX + 0.28)):
            g.b(VINYL, x - 0.04, x + 0.04, 1.20, 1.76, 0.60, 0.63)
            yk = 1.30 + ((k * 0.23) % 0.40)
            g.b(CHROME, x - 0.10, x + 0.10, yk, yk + 0.12, 0.60, 0.70)
            g.neon(R.at(2), 'F', 0.70, x - 0.06, x + 0.06, yk + 0.04, yk + 0.08, t=0.02)
        g.vent('S', LX + 0.56, -0.40, 0.40, 1.20, 1.76, 4, sk=CREAM)

    def foot(g, R):                                                                  # platform disco boot
        g.b(VINYL, LX - 0.62, LX + 0.62, 0.0, 0.34, -0.90, 1.16)
        g.b(LABEL, LX - 0.64, LX + 0.64, 0.14, 0.22, -0.92, 1.18)
        rbox(g, CREAM, LX - 0.54, LX + 0.54, 0.34, 0.80, -0.80, 0.60, c=0.10)
        rbox(g, CREAM, LX - 0.48, LX + 0.48, 0.34, 0.62, 0.50, 1.10, c=0.12)
        record(g, (LX + 0.64, 0.50, -0.10), 0.30, axis='x', t=0.04, grooves=1)
        g.neon(R.at(1), 'F', 1.18, LX - 0.40, LX + 0.40, 0.17, 0.20, t=0.03)

    def knee(g, R):
        knob(g, (LX, 2.00, 0.56), 0.26, 0.16, axis='z')

    def thigh(g, R):
        g.b(LABEL, LX - 0.60, LX + 0.60, 2.36, 2.44, -0.54, 0.54)
    leg(g, R, thigh=CREAM, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=CREAM, chest=CREAM, belly=VINYL, skip=('pecs',))
    for sx in (-1, 1):                                                               # VU meters
        x0, x1 = sorted((sx * 0.74, sx * 1.40))
        g.b(D, x0, x1, 4.74, 5.62, 0.70, 0.80)
        g.b(VINYL, x0 + 0.06, x1 - 0.06, 4.80, 5.56, 0.80, 0.82)
        for k in range(4):
            xx = x0 + 0.12 + k * 0.14
            h = (0.30, 0.52, 0.40, 0.62)[k if sx > 0 else 3 - k]
            g.b(G if (R.at(2) and k % 2) else LABEL if h > 0.5 else CHROME, xx, xx + 0.09, 4.86, 4.86 + h, 0.82, 0.85)
    # crossfader on the belly
    g.b(CHROME, -0.50, 0.50, 3.70, 3.76, 0.58, 0.62)
    g.b(LABEL, -0.12, 0.10, 3.64, 3.84, 0.58, 0.70)
    for x in (-0.40, 0.40):
        knob(g, (x, 3.46, 0.60), 0.10, 0.10, axis='z')
    note(g, VINYL, (-1.20, 4.10, 0.66), s=0.55, t=0.06)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, CREAM, -0.62, 0.62, 6.10, 6.80, -0.62, 0.62, c=0.08)                     # turntable deck
    g.b(D, -0.50, 0.50, 6.24, 6.58, 0.60, 0.66)                                      # front display visor
    g.b('Eyes', -0.40, -0.10, 6.32, 6.50, 0.66, 0.70)
    g.b('Eyes', 0.10, 0.40, 6.32, 6.50, 0.66, 0.70)
    # tilted platter top (tips toward the viewer): cream slab, record, tonearm
    t = Rot(g, (0.0, 6.80, -0.40), (0.42, 0, 0))
    rbox(t, CREAM, -0.66, 0.66, 6.70, 6.92, -0.66, 0.68, c=0.06)
    record(t, (-0.08, 6.96, 0.02), 0.56, axis='y', t=0.06, glow=R.at(2), grooves=2)
    cyl(t, CHROME, (0.50, 6.98, -0.50), 0.10, 0.14, axis='y', n=8)
    t.st(CHROME, (0.50, 7.06, -0.50), (0.40, 7.08, 0.34), 0.06, 0.04, up=(0, 1, 0))
    t.b(VINYL, 0.30, 0.50, 7.02, 7.10, 0.30, 0.46)
    knob(t, (0.50, 6.96, 0.52), 0.07, 0.06, axis='y')
    # DJ headphones: band over the top (behind the platter), big ear cups
    pts = [(math.cos(a) * 0.78, 6.66 + math.sin(a) * 1.10, -0.40) for a in [PI * k / 8 for k in range(9)]]
    horn(g, VINYL, pts, 0.07, 0.07, n=5)
    g.b(LABEL, -0.20, 0.20, 7.70, 7.80, -0.46, -0.34)
    for sx in (-1, 1):
        cyl(g, VINYL, (sx * 0.74, 6.56, -0.06), 0.36, 0.24, axis='x', n=10)
        ringc(g, LABEL, (sx * 0.87, 6.56, -0.06), 0.22, 0.30, 0.04, axis='x', n=10)
        cyl(g, CHROME, (sx * 0.62, 6.56, -0.06), 0.40, 0.04, axis='x', n=10)
    g.st(VINYL, (-0.80, 6.40, 0.18), (-0.40, 6.24, 0.70), 0.04, 0.04)                 # mic boom
    ball(g, VINYL, (-0.36, 6.24, 0.72), 0.07, n=6)


def arms(p, g, R):
    def fore(g, R):                                                                  # mixer bracer + record shield
        rbox(g, CREAM, 1.46, 2.72, 2.84, 3.96, -0.62, 0.62, c=0.08)
        g.b(D, 1.56, 2.62, 2.96, 3.84, 0.62, 0.66)
        for x in (1.80, 2.38):
            knob(g, (x, 3.62, 0.68), 0.10, 0.08, axis='z')
        g.b(VINYL, 1.70, 2.48, 3.18, 3.22, 0.66, 0.68)
        g.b(LABEL, 2.00, 2.14, 3.12, 3.28, 0.66, 0.74)
        record(g, (2.80, 3.40, 0.0), 0.66, axis='x', t=0.06, glow=R.at(2), grooves=2)
        g.neon(R.at(2), 'F', 0.66, 1.62, 2.54, 2.98, 3.02, t=0.02)

    def fist(g, R):
        block_fist(g, R, shell=VINYL, knuckle=CHROME, palm=D)
    arm(g, R, upper=CREAM, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CREAM, layers=1, skip=('front', 'side', 'back', 'crest'))
    rbox(g, CREAM, 1.28, 2.86, 6.40, 7.42, -0.70, 0.62, c=0.08)                      # speaker cabinet
    g.b(VINYL, 1.28, 2.86, 6.40, 6.48, -0.70, 0.62)
    woofer(g, (2.06, 6.88, 0.66), 0.46, axis='z', glow=R.at(2))
    woofer(g, (2.90, 6.00, -0.04), 0.40, axis='x', glow=R.at(2))
    g.b(D, 1.28, 2.86, 7.42, 7.48, -0.70, 0.62)
    g.neon(R.at(1), 'F', 0.66, 1.40, 2.72, 6.42, 6.45, t=0.02)


def reactor(p, g, R):
    base.reactor(g, R, shell=CREAM)
    record(g, (0.0, 4.80, -1.62), 1.20, axis='z', t=0.08, glow=R.at(2), grooves=3)
    cyl(g, CHROME, (0.0, 4.80, -1.46), 0.16, 0.30, axis='z', n=8)
    # tonearm resting on the record
    cyl(g, CHROME, (0.98, 6.02, -1.70), 0.14, 0.14, axis='z', n=8)
    g.st(CHROME, (0.98, 6.02, -1.78), (0.40, 4.30, -1.76), 0.07, 0.05)
    g.b(VINYL, 0.30, 0.50, 4.16, 4.40, -1.82, -1.72)
    note(g, LABEL, (-1.10, 6.00, -1.72), s=0.60, t=0.06)


def wings(p, g, R):
    base.wing_root(g, R)
    z0, z1 = -1.70, -1.60
    c = (1.10, 5.66)
    for k, (r0, r1) in enumerate(((0.74, 0.98), (1.34, 1.58), (1.94, 2.18))):
        sector(g, (VINYL, LABEL, CREAM)[k], (c[0], c[1], 0), r0, r1, -0.55, 0.85, z0 - 0.02 * k, z1 + 0.02 * k, n=6 + 2 * k)
        if R.at(2):
            sector(g, G, (c[0], c[1], 0), r0 + 0.06, r1 - 0.06, -0.50, 0.80, z0 - 0.05, z0 - 0.02, n=6 + 2 * k)
    note(g, VINYL, (2.70, 6.76, -1.66), s=0.70, t=0.08)
    note(g, LABEL, (3.00, 5.10, -1.66), s=0.50, t=0.08)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # stack of spinning records
        cyl(g, CHROME, (0.0, 0.0, 0.0), 0.05, 1.50, axis='y', n=6)
        for y in (-0.48, 0.0, 0.48):
            record(g, (0.0, y, 0.0), 0.42, axis='y', t=0.05, glow=True, grooves=1)
    corebase.reactor(g, R, body=CREAM, heart=heart)
    corebase.reactor_ring(g, R)
