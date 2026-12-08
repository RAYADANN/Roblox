# base: shared robot chassis per slot (v6 brick style). Keeps every theme mix-and-match compatible:
# the JOINT geometry (hip block, neck collar, shoulder joint, back plate, wing root) and the envelopes are fixed here.
# A theme calls these, then adds its signature shapes. All coords GAME studs; paired parts: left side at +X.
#
# Fixed joints (do not move them in a theme):
#   legs      hip block  x 0.23..1.17, y 2.70..2.88  (leg centre x = 0.70)
#   torso     pelvis y 2.70..3.30, chest 3.92..5.76, collar 5.76..6.00, core bay opening x +-0.72, y 3.98..5.30, z>0.28
#   head      neck y 5.88..6.14, head shell starts at y 6.10, top <= 8.20
#   arms      shoulder ball x 1.48..2.42, y 5.08..5.86; fist bottom >= 1.80
#   shoulders pad x 1.22..2.90, y 5.50..~7.0 (top <= 7.6)
#   reactor   back plate z -0.86 (touches torso back), body x +-0.95, y 3.5..5.8, z >= -1.80
#   wings     root x 0.30..1.16, y 5.1..6.2, z -1.62..-0.95; wing span x <= 3.6, top <= 7.9, z >= -2.0
from tlib import *

D, A, G = 'Dark', 'Accent', 'Glow'
LX = 0.70     # leg centre x


# ======================================================================== LEGS
def legs(g, R, shell='Body', plate='Body', foot='block', wide=1.0, skip=()):
    w = wide
    def X(a): return (LX - a * w, LX + a * w)
    xo = LX + 0.62 * w           # outer side plane (S face)
    xi = LX - 0.62 * w           # inner side plane (N face)
    # sole + foot
    g.b(D, *X(0.72), 0.0, 0.20, -1.00, 1.24)
    if foot == 'block':
        g.b(shell, *X(0.64), 0.20, 0.78, -0.86, 1.10)
        g.b(A, *X(0.56), 0.18, 0.62, 1.10, 1.32)
        g.b(shell, *X(0.44), 0.62, 0.76, 1.10, 1.24)
        for i in range(3):
            x = LX - 0.42 * w + i * 0.30 * w
            g.f(D, 'F', 1.32, x, x + 0.22 * w, 0.24, 0.30, 0, 0.04, flat=True)
    elif foot == 'claw':
        g.b(D, *X(0.64), 0.20, 0.80, -0.86, 1.14)
        for k in (-1, 0, 1):
            x0 = LX + k * 0.45 * w - 0.19 * w; x1 = x0 + 0.38 * w
            g.b(shell, x0, x1, 0.06, 0.40, 1.14, 1.50)
            g.b(A, x0 + 0.03, x1 - 0.03, 0.06, 0.26, 1.50, 1.64)
            g.neon(R.at(1), 'T', 0.40, x0 + 0.08, x1 - 0.08, 1.22, 1.44)
    elif callable(foot):
        foot(g, R)
    g.b(D, *X(0.50), 0.20, 0.70, -1.08, -0.86)                                  # heel
    g.b(A, *X(0.30), 0.30, 0.56, -1.14, -1.08)
    g.rivets(A, 'S', LX + 0.64 * w, -0.70, 0.90, 0.48, 4, sz=0.08)
    # ankle
    g.b(D, *X(0.48), 0.78, 1.10, -0.42, 0.42)
    g.f(A, 'S', LX + 0.48 * w, -0.22, 0.22, 0.84, 1.06, 0, 0.08)
    g.f(D, 'S', LX + 0.56 * w, -0.09, 0.09, 0.89, 1.01, 0, 0.04, flat=True)
    g.neon(R.at(1), 'F', 0.42, LX - 0.30 * w, LX + 0.30 * w, 0.92, 0.96)
    # shin
    g.b(shell, *X(0.62), 1.10, 1.86, -0.60, 0.60)
    for (a, b_) in ((0.57, 0.65),):
        g.b(D, LX + a * w, LX + b_ * w, 1.10, 1.86, 0.48, 0.66)
        g.b(D, LX - b_ * w, LX - a * w, 1.10, 1.86, 0.48, 0.66)
    if 'shinplate' not in skip:
        g.b(plate, *X(0.50), 1.16, 1.90, 0.60, 0.78)
        g.panel('F', 0.78, LX - 0.40 * w, LX + 0.40 * w, 1.24, 1.80, fk=D, ik=plate, d=0.06, rk=A,
                glow=(0.5, 0.14) if R.at(1) else None)
    g.vent('S', xo, -0.42, 0.42, 1.20, 1.76, R.pick(3, 4, 4, 5), back=G if R.at(2) else D)
    g.neon(R.at(2), 'S', xo, 0.46, 0.52, 1.16, 1.80, t=0.04)
    g.neon(R.at(2), 'S', xo, -0.52, -0.46, 1.16, 1.80, t=0.04)
    if R.at(2):                                                                  # calf energy cell
        g.b(D, *X(0.40), 1.18, 1.80, -0.80, -0.60)
        g.b(G, *X(0.28), 1.28, 1.70, -0.86, -0.66)
        for x in (-0.24, 0.0, 0.24):
            g.b(D, LX + x * w - 0.03, LX + x * w + 0.03, 1.22, 1.76, -0.90, -0.84, flat=True)
    else:
        g.rivets(D, 'K', -0.60, LX - 0.40 * w, LX + 0.40 * w, 1.70, 3, sz=0.09)
    # knee
    g.b(D, *X(0.54), 1.86, 2.14, -0.48, 0.48)
    if 'kneecap' not in skip:
        g.b(A, *X(0.44), 1.74, 2.30, 0.48, 0.82)
        g.b(shell, *X(0.28), 1.86, 2.20, 0.82, 0.94)
        g.b(D, *X(0.16), 1.94, 2.12, 0.94, 1.02)
        g.neon(R.at(2), 'F', 0.94, LX - 0.24 * w, LX + 0.24 * w, 1.76, 1.82)
        if R.at(2) and 'spikes' not in skip:
            g.spike(A, (LX, 2.10, 0.96), (LX, 2.46, 1.24), 0.24, 0.16, up=(1, 0, 0))
    g.f(A, 'S', LX + 0.54 * w, -0.16, 0.16, 1.88, 2.12, 0, 0.08)
    g.f(D, 'N', LX - 0.54 * w, -0.16, 0.16, 1.88, 2.12, 0, 0.06)
    # thigh
    g.b(shell, *X(0.60), 2.14, 2.80, -0.55, 0.55)
    g.b(D, *X(0.48), 2.24, 2.76, 0.55, 0.64)
    if R.at(1):
        g.f(G, 'F', 0.64, LX - 0.40 * w, LX + 0.40 * w, 2.36, 2.40, 0, 0.03)
        g.f(G, 'F', 0.64, LX - 0.40 * w, LX + 0.40 * w, 2.56, 2.60, 0, 0.03)
    g.rivets(A, 'F', 0.64, LX - 0.40 * w, LX + 0.40 * w, 2.68, 3, sz=0.07)
    g.panel('S', LX + 0.60 * w, -0.45, 0.45, 2.20, 2.76, fk=D, ik=shell, d=0.06, rk=A if R.at(1) else None)
    if R.at(3):                                                                  # extra outer thigh armour
        g.f(shell, 'S', LX + 0.66 * w, -0.40, 0.40, 2.24, 2.72, 0, 0.10)
        g.f(G, 'S', LX + 0.76 * w, -0.04, 0.04, 2.28, 2.68, 0, 0.03)
    g.piston((LX + 0.72 * w, 2.78, -0.24), (LX + 0.72 * w, 1.96, -0.30), 0.14)
    # hip block (JOINT)
    g.b(D, *X(0.47), 2.70, 2.88, -0.42, 0.42)
    g.vent('K', -0.55, LX - 0.40 * w, LX + 0.40 * w, 2.24, 2.72, 3, back=G if R.at(1) else D)


# ======================================================================== TORSO
def torso(g, R, shell='Body', chest='Body', belly='Body', skip=()):
    # pelvis
    g.b(D, -1.0, 1.0, 2.70, 3.30, -0.60, 0.60)
    g.b(A, -1.04, 1.04, 3.10, 3.24, -0.64, 0.64)
    g.b(shell, -0.36, 0.36, 2.62, 3.10, 0.60, 0.80)
    g.panel('F', 0.80, -0.30, 0.30, 2.68, 3.04, fk=D, ik=belly, d=0.05)
    g.b(shell, 0.62, 1.04, 2.76, 3.08, 0.50, 0.66, sym=True)
    g.neon(R.at(1), 'F', 0.66, 0.66, 1.00, 2.80, 2.84, sym=True)
    # abdomen
    g.b(D, -0.82, 0.82, 3.30, 3.96, -0.55, 0.45)
    if 'abs' not in skip:
        for y0, y1 in ((3.36, 3.60), (3.66, 3.90)):
            g.b(belly, 0.06, 0.42, y0, y1, 0.45, 0.58, sym=True)
        g.b(belly, 0.48, 0.80, 3.40, 3.86, 0.40, 0.54, sym=True)
        g.neon(R.at(1), 'F', 0.45, -0.80, 0.80, 3.61, 3.65, t=0.06)
        g.neon(R.at(2), 'F', 0.45, -0.03, 0.03, 3.34, 3.92, t=0.06)
    # chest frame around the core bay
    g.b(shell, -1.16, 1.16, 3.94, 4.10, -0.82, 0.62)
    g.b(shell, 0.62, 1.20, 4.10, 4.60, -0.82, 0.62, sym=True)
    g.b(shell, 0.62, 1.48, 4.60, 5.76, -0.88, 0.70, sym=True)
    g.b(shell, -0.62, 0.62, 4.10, 5.24, -0.88, 0.30)
    g.b(shell, -0.62, 0.62, 5.24, 5.76, -0.88, 0.70)
    g.b(D, -0.72, 0.72, 5.18, 5.30, 0.28, 0.74)                                  # bay trim
    g.b(D, -0.72, 0.72, 3.98, 4.10, 0.28, 0.66)
    g.b(D, 0.60, 0.72, 4.10, 5.18, 0.28, 0.74, sym=True)
    g.neon(R.at(1), 'F', 0.70, -0.72, 0.72, 5.30, 5.34, t=0.04)
    g.neon(R.at(2), 'F', 0.60, 0.72, 0.76, 4.10, 5.30, t=0.12, sym=True)
    # pecs
    if 'pecs' not in skip:
        g.b(chest, 0.70, 1.42, 4.70, 5.64, 0.70, 0.84, sym=True)
        g.b(A, 0.78, 1.32, 4.82, 5.52, 0.84, 0.92, sym=True)
        g.b(D, 0.90, 1.20, 4.94, 5.40, 0.92, 0.98, sym=True)
        g.neon(R.at(2), 'F', 0.98, 0.98, 1.12, 5.10, 5.24, sym=True)
        g.rivets(D, 'F', 0.92, 0.84, 1.26, 5.58, 2, sz=0.06, sym=True)
    g.panel('F', 0.62, 0.70, 1.16, 4.16, 4.54, fk=D, ik=shell, d=0.06, glow=(0.7, 0.15) if R.at(1) else None, sym=True)
    # sides
    g.vent('S', 1.48, -0.72, 0.10, 4.74, 5.56, R.pick(3, 4, 4, 5), back=G if R.at(2) else D, sym=True)
    g.neon(R.at(1), 'S', 1.48, 0.24, 0.30, 4.70, 5.60, t=0.04, sym=True)
    g.rivets(A, 'S', 1.48, 0.36, 0.64, 5.40, 2, sz=0.07, sym=True)
    # collar + shoulder mounts (JOINT)
    g.b(D, -0.92, 0.92, 5.76, 6.00, -0.62, 0.42)
    g.neon(R.at(1), 'F', 0.42, -0.92, 0.92, 5.76, 5.82, t=0.06)
    g.b(A, -0.30, 0.30, 5.82, 6.10, 0.30, 0.62)
    g.b(D, 1.14, 1.50, 5.30, 5.80, -0.48, 0.48, sym=True)
    g.f(D, 'T', 5.76, 0.80, 1.40, -0.70, 0.46, 0, 0.05, sym=True)
    # back (reactor plate)
    g.b(shell, -1.12, 1.12, 3.96, 5.56, -1.00, -0.86)
    for y in (4.30, 4.70, 5.10):
        g.b(D, 0.95, 1.40, y, y + 0.1, -0.96, -0.88, sym=True)
        g.neon(R.at(2), 'K', -0.96, 1.12, 1.40, y + 0.03, y + 0.07, t=0.02, sym=True)
    g.cable([(1.30, 5.70, -0.80), (1.44, 5.20, -0.95), (1.40, 4.30, -0.95), (1.10, 3.60, -0.70)], sz=0.11)


# ======================================================================== HEAD
def neck(g, R):
    g.b(D, -0.36, 0.36, 5.88, 6.14, -0.36, 0.36)
    g.b(G if R.at(1) else A, -0.39, 0.39, 5.98, 6.02, -0.39, 0.39)


def head_box(g, R, shell='Body', w=0.70, h=(6.12, 7.30), d=(-0.66, 0.62), visor=True, ears=True):
    """generic robot head block with visor; themes usually replace or wrap it"""
    g.b(shell, -w, w, h[0], h[1], d[0], d[1])
    g.b(D, -w - 0.04, w + 0.04, h[1] - 0.08, h[1] + 0.04, d[0] - 0.04, d[1] + 0.04)
    g.b(D, -w - 0.04, w + 0.04, h[0] - 0.04, h[0] + 0.06, d[0] - 0.04, d[1] + 0.04)
    if visor:
        yv = (h[0] + h[1]) / 2
        g.b(D, -w + 0.10, w - 0.10, yv - 0.22, yv + 0.30, d[1], d[1] + 0.08)
        g.b('Eyes', 0.14, w - 0.20, yv - 0.10, yv + 0.18, d[1] + 0.02, d[1] + 0.12, sym=False)
        g.b('Eyes', -(w - 0.20), -0.14, yv - 0.10, yv + 0.18, d[1] + 0.02, d[1] + 0.12)
        g.b(A, -w + 0.06, w - 0.06, yv + 0.30, yv + 0.40, d[1] - 0.02, d[1] + 0.14)
    if ears:
        g.b(D, w, w + 0.18, 6.40, 6.96, -0.30, 0.30, sym=True)
        g.b(A, w + 0.18, w + 0.24, 6.50, 6.86, -0.20, 0.20, sym=True)
        g.neon(R.at(1), 'S', w + 0.24, -0.08, 0.08, 6.60, 6.76, sym=True)
    g.vent('K', d[0], -0.40, 0.40, 6.40, 7.00, 3, back=G if R.at(1) else D)


# ======================================================================== ARMS
def arms(g, R, shell='Body', gaunt='Body', fist='block', skip=()):
    # shoulder ball (JOINT)
    g.b(D, 1.48, 2.42, 5.08, 5.86, -0.48, 0.48)
    g.neon(R.at(1), 'S', 2.42, -0.30, 0.30, 5.20, 5.74, t=0.04)
    g.f(A, 'S', 2.46, -0.18, 0.18, 5.32, 5.62, 0, 0.08)
    # upper arm
    g.b(shell, 1.60, 2.36, 4.30, 5.08, -0.42, 0.42)
    g.f(shell, 'S', 2.36, -0.32, 0.32, 4.40, 4.98, 0, 0.06)
    g.b(D, 1.56, 2.40, 4.62, 4.70, -0.44, 0.44)
    g.neon(R.at(2), 'S', 2.42, -0.04, 0.04, 4.46, 4.92)
    g.piston((1.98, 5.02, 0.52), (1.98, 3.86, 0.60), 0.15)
    # elbow
    g.b(D, 1.62, 2.36, 3.96, 4.30, -0.40, 0.40)
    g.b(A, 1.78, 2.20, 3.90, 4.36, -0.58, -0.40)
    g.b(shell, 1.86, 2.12, 3.98, 4.28, -0.74, -0.58)
    # forearm gauntlet
    g.b(gaunt, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
    if 'gauntside' not in skip:
        g.f(gaunt, 'S', 2.74, -0.52, 0.52, 2.94, 3.86, 0, 0.10)
        g.f(A, 'S', 2.84, -0.36, 0.36, 3.04, 3.76, 0, 0.06)
        g.neon(R.at(1), 'S', 2.90, -0.06, 0.06, 3.10, 3.70)
        g.neon(R.at(2), 'S', 2.90, -0.30, 0.30, 3.38, 3.42)
    if 'gauntfront' not in skip:
        g.panel('F', 0.62, 1.56, 2.62, 2.94, 3.86, fk=D, ik=gaunt, d=0.06, rk=A, glow=(0.5, 0.12) if R.at(2) else None)
    g.f(gaunt, 'N', 1.44, -0.40, 0.40, 3.00, 3.80, 0, 0.05)
    g.vent('K', -0.62, 1.60, 2.58, 3.00, 3.80, 3, back=G if R.at(2) else D)
    g.b(G if R.at(1) else A, 1.42, 2.76, 3.90, 3.96, -0.64, 0.64)
    if R.at(2) and 'spikes' not in skip:                                         # elbow spike
        g.spike(A, (2.0, 4.12, -0.70), (2.0, 4.40, -1.16), 0.26, 0.20, up=(1, 0, 0))
    if R.at(3) and 'flare' not in skip:                                          # top-tier gauntlet flare
        g.b(gaunt, 1.38, 2.82, 3.96, 4.08, -0.70, 0.70)
        g.b(D, 2.90, 3.00, 3.00, 3.90, -0.30, 0.30)
    g.b(D, 1.40, 2.78, 2.72, 2.84, -0.66, 0.66)                                 # cuff
    g.neon(R.at(2), 'S', 2.78, -0.60, 0.60, 2.76, 2.80)
    # fist
    if fist == 'block':
        g.b(D, 1.42, 2.74, 2.36, 2.72, -0.60, 0.60)
        g.b(D, 1.42, 2.74, 1.90, 2.40, -0.60, -0.08)
        for i in range(4):
            x0 = 1.43 + i * 0.33
            g.b(shell, x0, x0 + 0.30, 1.86, 2.40, -0.10, 0.62)
            g.b(A, x0 + 0.02, x0 + 0.28, 2.18, 2.40, 0.62, 0.70)
            g.neon(R.at(3), 'F', 0.70, x0 + 0.06, x0 + 0.24, 2.27, 2.31, t=0.02)
        g.b(shell, 1.30, 1.44, 2.02, 2.52, -0.02, 0.46)
        g.b(A, 1.28, 1.44, 1.96, 2.08, 0.0, 0.40)
    elif callable(fist):
        fist(g, R)


# ======================================================================== SHOULDERS
def shoulders(g, R, shell='Body', layers=None, skip=()):
    """skip: 'side' (outer side badge), 'front' (front vent), 'back' (back rivets)"""
    layers = R.pick(1, 2, 2, 3) if layers is None else layers
    g.b(D, 1.34, 2.66, 5.50, 5.62, -0.66, 0.66)                                 # mount (JOINT)
    g.neon(R.at(1), 'S', 2.70, -0.60, 0.60, 5.54, 5.58)
    g.b(shell, 1.22, 2.84, 5.62, 6.40, -0.76, 0.76)
    g.b(D, 1.18, 2.88, 5.80, 5.88, -0.80, 0.80)
    if layers >= 2:
        g.b(shell, 1.36, 2.70, 6.40, 6.70, -0.62, 0.62)
        g.b(A, 1.52, 2.50, 6.70, 6.82, -0.46, 0.46)
        g.neon(R.at(2), 'F', 0.62, 1.40, 2.66, 6.42, 6.46)
    else:
        g.b(A, 1.40, 2.66, 6.40, 6.50, -0.56, 0.56)
    if layers >= 3:
        g.b(D, 1.66, 2.30, 6.82, 6.92, -0.30, 0.30)
        g.b(shell, 2.84, 3.02, 5.70, 6.50, -0.70, 0.70)                          # side skirt
        g.f(G, 'S', 3.02, -0.50, 0.50, 6.00, 6.04, 0, 0.03)
    if 'side' not in skip:
        g.f(D, 'S', 2.84, -0.60, 0.60, 5.76, 6.32, 0, 0.06)
        g.f(A, 'S', 2.90, -0.24, 0.24, 5.92, 6.16, 0, 0.05)
        g.neon(R.at(1), 'S', 2.95, -0.08, 0.08, 6.00, 6.08)
    if 'front' not in skip:
        g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=G if R.at(2) else D)
    if 'back' not in skip:
        g.rivets(A, 'K', -0.76, 1.40, 2.66, 6.18, 4, sz=0.08)
        g.neon(R.at(1), 'K', -0.76, 1.40, 2.66, 5.96, 6.00)
    if R.at(3) and 'crest' not in skip:                                          # top-tier pad crest
        g.b(D, 1.60, 2.40, 6.82 if layers >= 2 else 6.50, 7.02 if layers >= 2 else 6.70, -0.12, 0.12)
        g.spike(A, (2.0, 6.96 if layers >= 2 else 6.64, 0.0), (2.0, 7.50, -0.20), 0.30, 0.18, up=(1, 0, 0))


# ======================================================================== REACTOR
def reactor(g, R, shell='Body', y=(3.62, 5.42), w=0.90):
    g.b(D, -w + 0.10, w - 0.10, y[0] + 0.10, y[1] - 0.10, -0.98, -0.84)          # back plate (JOINT)
    g.b(shell, -w, w, y[0], y[1], -1.40, -0.98)
    g.b(D, w - 0.12, w + 0.04, y[0] - 0.02, y[1] + 0.02, -1.46, -0.98, sym=True)
    g.b(D, -w - 0.04, w + 0.04, y[0] + 0.16, y[0] + 0.26, -1.46, -0.98)
    g.b(D, -w - 0.04, w + 0.04, y[1] - 0.26, y[1] - 0.16, -1.46, -0.98)
    g.rivets(A, 'K', -1.46, -w + 0.2, w - 0.2, y[1] - 0.21, 5, sz=0.07)
    g.vent('S', w, -1.36, -1.02, y[0] + 0.3, y[1] - 0.3, 4, back=G if R.at(1) else D, sym=True)


# ======================================================================== WINGS
def wing_root(g, R):
    g.b(D, 0.86, 1.16, 5.10, 6.20, -1.62, -0.95)
    g.b(G if R.at(1) else A, 0.90, 1.12, 5.30, 6.00, -1.66, -1.62)
    g.b(D, 0.30, 0.86, 5.46, 5.76, -1.30, -1.10)
    g.b(A, 0.94, 1.12, 5.60, 5.80, -1.70, -1.62)
