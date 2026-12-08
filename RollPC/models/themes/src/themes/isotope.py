# ISOTOPE — Fatal Error components (rank 16, tier 2), Exploit core (Fusion reactor with an atom nucleus + electron rings)
# Read: radioactive hazmat robot — hazard-yellow + black trefoils, white hazmat suit, lead-grey shielding,
# glowing-green uranium rods and ooze. Head = hazmat hood with round visor, respirator filters and an atom on top;
# pads = lead containment canisters with uranium rods; forearms = Geiger counters; back = two nuclear waste barrels;
# wings = atom orbit loops with electrons. Tier 2: atom silhouette, neon rods.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w3glib import cyl, ringc, ball, horn, trefoil, orbit

THEME = {
    'name': 'isotope', 'core': 'reactor',
    'colors': {'Body': (1.00, 0.80, 0.10), 'Body2': (0.45, 0.96, 0.22), 'Body3': (0.42, 0.46, 0.48),
               'Body4': (0.92, 0.93, 0.88), 'Dark': (0.07, 0.08, 0.07), 'Ring1': (0.45, 0.96, 0.22), 'Ring2': (1.00, 0.80, 0.10)},
}
YEL, URA, LEAD, SUIT = 'Body', 'Body2', 'Body3', 'Body4'


def rod(g, R, c, h, r=0.09, glow_at=2):
    """uranium rod: lead cap + green rod (glows from tier glow_at)"""
    cyl(g, URA, c, r, h, 'y', n=6)
    cyl(g, LEAD, (c[0], c[1] + h / 2, c[2]), r * 1.4, 0.06, 'y', n=6)
    if R.at(glow_at):
        cyl(g, G, (c[0], c[1] + h * 0.15, c[2]), r * 1.12, h * 0.12, 'y', n=6)


def ooze(g, x, ytop, z, L, w=0.08):
    g.b(URA, x - w, x + w, ytop - L, ytop, z, z + 0.06)
    g.b(URA, x - w * 1.4, x + w * 1.4, ytop - L - 0.08, ytop - L + 0.06, z, z + 0.09)


def barrel(g, R, c, r, h, tre=True):
    cyl(g, YEL, c, r, h, 'y', n=10)
    for dy in (-h / 2 + 0.06, -h * 0.17, h * 0.17, h / 2 - 0.06):
        ringc(g, D, (c[0], c[1] + dy, c[2]), r - 0.02, r + 0.04, 0.06, axis='y', n=10)
    cyl(g, LEAD, (c[0], c[1] + h / 2 + 0.02, c[2]), r * 0.92, 0.05, 'y', n=10)
    if tre:
        trefoil(g, 'K', c[2] - r + 0.01, c[0], c[1], r * 0.50, k1=YEL, k2=D)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(SUIT, LX - 0.58, LX + 0.58, 1.10, 1.86, -0.58, 0.58)
        g.b(LEAD, LX - 0.50, LX + 0.50, 1.16, 1.82, 0.58, 0.70)                    # lead shin plate with trefoil
        trefoil(g, 'F', 0.70, LX, 1.49, 0.24, k1=YEL, k2=D)
        g.hazard('S', LX + 0.58, -0.50, 0.50, 1.20, 1.34, 5)
        g.neon(R.at(1), 'S', LX + 0.58, -0.50, 0.50, 1.70, 1.73, t=0.03)

    def foot(g, R):                                                                # chunky hazmat boot
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.20, -0.96, 1.20)
        g.b(YEL, LX - 0.62, LX + 0.62, 0.20, 0.80, -0.86, 0.90)
        g.b(YEL, LX - 0.58, LX + 0.58, 0.20, 0.56, 0.90, 1.18)
        g.b(D, LX - 0.60, LX + 0.60, 0.50, 0.58, 0.86, 1.20)
        for i in range(4):
            z = -0.70 + i * 0.44
            g.b(D, LX - 0.72, LX + 0.72, 0.04, 0.14, z, z + 0.18)
        g.neon(R.at(1), 'S', LX + 0.62, -0.70, 0.80, 0.40, 0.44, t=0.03)

    def knee(g, R):
        g.b(YEL, LX - 0.44, LX + 0.44, 1.80, 2.26, 0.46, 0.66)
        g.hazard('F', 0.66, LX - 0.40, LX + 0.40, 1.90, 2.16, 4)

    def thigh(g, R):
        g.b(LEAD, LX - 0.62, LX + 0.62, 2.40, 2.56, -0.56, 0.62)
        rod(g, R, (LX + 0.66, 2.40, -0.20), 0.50, r=0.07)
    leg(g, R, thigh=SUIT, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SUIT, chest=YEL, belly=YEL, skip=('pecs', 'abs'))
    for sx in (-1, 1):                                                             # trefoil pec plates
        x = sx * 1.06
        g.b(YEL, x - 0.38, x + 0.38, 4.76, 5.58, 0.70, 0.80)
        trefoil(g, 'F', 0.80, x, 5.17, 0.30, k1=YEL, k2=D)
    g.hazard('F', 0.45, -0.82, 0.82, 3.34, 3.92, 8)                               # hazard chevrons on the belly
    # lead collar + hose to the back
    g.b(LEAD, -1.00, 1.00, 5.60, 5.78, -0.66, 0.76)
    g.cable([(0.90, 5.70, 0.76), (1.30, 5.20, 0.80), (1.40, 4.40, 0.72), (1.30, 3.80, 0.60)], sz=0.12, kinds=(D, D, YEL))
    for x in (-0.60, 0.60):
        ooze(g, x, 5.60, 0.76, 0.26)
    g.neon(R.at(2), 'F', 0.80, -0.70, 0.70, 5.62, 5.65, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # rounded hazmat hood
    octcol(g, SUIT, 0.0, -0.04, 0.72, 6.12, 7.10, rz=0.64)
    octcone(g, SUIT, 0.0, -0.04, 0.72, 0.46, 7.10, 7.36)
    # big round visor
    disc(g, D, (0.0, 6.70, 0.60), 0.46, 0.10, axis='z', n=10)
    disc(g, 'Eyes', (0.0, 6.70, 0.64), 0.36, 0.06, axis='z', n=10)
    g.b(D, -0.40, 0.40, 6.66, 6.74, 0.66, 0.70)
    ringc(g, YEL, (0.0, 6.70, 0.64), 0.42, 0.52, 0.10, axis='z', n=10)
    # respirator filters on the cheeks
    for sx in (-1, 1):
        cyl(g, YEL, (sx * 0.52, 6.24, 0.62), 0.16, 0.26, 'z', n=8)
        cyl(g, D, (sx * 0.52, 6.24, 0.78), 0.10, 0.06, 'z', n=8)
    g.b(D, -0.30, 0.30, 6.16, 6.32, 0.58, 0.72)
    # atom topper: green nucleus + two orbits with electrons
    ball(g, URA, (0.0, 7.66, -0.04), 0.21, n=8)
    ball(g, G if R.at(1) else URA, (0.10, 7.74, 0.08), 0.11, n=6)
    ball(g, YEL, (-0.10, 7.60, 0.10), 0.10, n=6)
    orbit(g, YEL, (0.0, 7.66, -0.04), 0.48, 0.16, 0.0, w=0.05, n=14, axis_rot=0.5, beads=[0.4] if R.at(1) else None, bead_r=0.07)
    orbit(g, YEL, (0.0, 7.66, -0.04), 0.48, 0.16, 0.0, w=0.05, n=14, axis_rot=-0.5, beads=[3.6] if R.at(1) else None, bead_r=0.07)
    g.b(D, -0.04, 0.04, 7.36, 7.52, -0.08, 0.00)
    g.hazard('K', -0.68, -0.50, 0.50, 6.90, 7.04, 5)


def arms(p, g, R):
    def fore(g, R):
        g.b(SUIT, 1.50, 2.68, 2.84, 3.96, -0.58, 0.58)
        # Geiger counter strapped on the outside: box + dial + wand
        g.b(YEL, 2.68, 3.00, 3.00, 3.80, -0.46, 0.46)
        disc(g, D, (3.02, 3.50, 0.0), 0.22, 0.06, axis='x', n=10)
        disc(g, SUIT, (3.05, 3.50, 0.0), 0.17, 0.04, axis='x', n=10)
        g.st(D, (3.08, 3.40, 0.0), (3.08, 3.60, 0.10), 0.03, 0.02)
        g.b(G if R.at(2) else URA, 3.00, 3.04, 3.10, 3.22, -0.30, 0.30)
        horn(g, D, [(2.84, 3.00, 0.30), (2.90, 2.90, 0.60), (2.86, 2.86, 0.90)], 0.05, 0.05)
        cyl(g, LEAD, (2.86, 2.86, 0.98), 0.08, 0.20, 'z', n=8)
        g.b(LEAD, 1.48, 2.70, 3.30, 3.46, -0.62, 0.62)
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 3.36, 3.40, t=0.03)

    def fist(g, R):
        block_fist(g, R, shell=YEL, knuckle=D, palm=D)

    def upper(g, R):
        g.hazard('S', 2.36, -0.40, 0.40, 4.40, 4.58, 4)
    arm(g, R, upper=SUIT, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=LEAD, layers=1, skip=('crest',))
    # lead containment canister lying on the pad with rods poking out
    cyl(g, LEAD, (2.03, 6.78, 0.0), 0.36, 1.40, 'z', n=10)
    for z in (-0.56, 0.0, 0.56):
        ringc(g, YEL, (2.03, 6.78, z), 0.34, 0.42, 0.14, axis='z', n=10)
    trefoil(g, 'S', 2.39, 0.28, 6.78, 0.16, k1=YEL, k2=D)
    trefoil(g, 'S', 2.39, -0.28, 6.78, 0.16, k1=YEL, k2=D)
    for (x, z, h) in ((1.86, 0.10, 0.50), (2.10, -0.12, 0.64), (2.22, 0.20, 0.40)):
        rod(g, R, (x, 7.08 + h / 2, z), h, r=0.07)
    ooze(g, 2.30, 6.50, 0.76, 0.24)


def reactor(p, g, R):
    base.reactor(g, R, shell=LEAD)
    cz = -1.48
    barrel(g, R, (-0.46, 4.42, cz), 0.40, 1.30)
    barrel(g, R, (0.46, 4.42, cz), 0.40, 1.30)
    g.b(D, -0.94, 0.94, 4.30, 4.42, -1.92, -1.40)                                  # strap
    rod(g, R, (0.0, 5.50, cz), 0.90, r=0.12, glow_at=1)
    ooze(g, -0.30, 5.08, cz - 0.42, 0.40)
    ooze(g, 0.56, 5.08, cz - 0.42, 0.28)
    g.neon(R.at(1), 'K', -1.40, -0.60, 0.60, 3.70, 3.74, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(YEL, 0.90, 1.28, 5.30, 6.20, -1.84, -1.58)
    c = (2.20, 6.10, -1.76)
    for k, rot in enumerate((0.0, 1.05, -1.05)):
        orbit(g, YEL if k == 0 else LEAD, c, 1.20, 0.40, 0.0, w=0.09, n=18, axis_rot=rot,
              beads=[0.8 + k * 2.0] if R.at(1) else None, bead_kind=G, bead_r=0.11)
    ball(g, URA, c, 0.26, n=8)
    ball(g, G if R.at(2) else URA, (c[0] + 0.10, c[1] + 0.10, c[2] + 0.12), 0.14, n=6)
    g.st(D, (1.10, 5.75, -1.76), (2.00, 6.04, -1.76), 0.10, 0.08)


def core(p, g, R):
    import corebase
    def heart(g, R):
        for (x, y, z, k) in ((0.0, 0.0, 0.0, G), (0.20, 0.16, 0.10, URA), (-0.20, 0.12, 0.08, YEL), (0.14, -0.20, 0.12, YEL),
                             (-0.16, -0.16, 0.10, URA), (0.0, 0.26, -0.06, YEL), (0.0, -0.04, 0.24, URA)):
            ball(g, k, (x, y, z), 0.17, n=6)
    corebase.reactor(g, R, body=YEL, heart=heart)
    # electron orbit rings (spin)
    g.ring('Ring1', 1.06, 0.06, 0.06, n=14)
    g.ring('Ring2', 0.80, 0.05, 0.05, n=12, rot=0.3)
    for a in (0.3, 2.4, 4.5):
        g.ob('Ring1', (1.06 * math.cos(a), 1.06 * math.sin(a), 0.0), (0.12, 0.12, 0.12), rot=(0, 0, a))
