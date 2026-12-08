# Brick-built robots (Create a Robot Fighter style). All coordinates in GAME studs (robot at 1.6 scale),
# converted to template units (/1.6). Sharp boxes; studs come from the MaterialVariant in Studio.
from lib3 import *
import math
SC = 1 / 1.6

def B(x0, x1, y0, y1, z0, z1):
    return K([(x * SC, y * SC, z * SC) for (x, y, z) in bx(x0, x1, y0, y1, z0, z1)], bw=0)

def ST(a, b, w, t, up=(0, 0, 1)):
    """rotated block from a to b (game studs), width w, thickness t along `up` normal"""
    return K([tuple(c * SC for c in p) for p in strip(a, b, w, t, up)], bw=0)

def Gl(x0, x1, y0, y1, z0, z1):
    return H([(x * SC, y * SC, z * SC) for (x, y, z) in bx(x0, x1, y0, y1, z0, z1)], bw=0)

def GlS(a, b, w, t, up=(0, 0, 1)):
    return H([tuple(c * SC for c in p) for p in strip(a, b, w, t, up)], bw=0)

# ============================================================ ROBOT A — "Crate Buddy" (yellow crate + dark grey blocks)
def legs_A():
    p = Part('robot_legs_A', paired=True, sidename='Leg')
    p.add('Dark', B(0.10, 1.20, 0.0, 0.4, -0.6, 0.9))      # boot
    p.add('Body', B(0.14, 1.14, 0.4, 1.4, -0.5, 0.5))      # shin block
    p.add('Dark', B(0.22, 1.06, 1.4, 1.8, -0.42, 0.42))    # knee joint
    p.add('Body', B(0.14, 1.14, 1.8, 2.8, -0.5, 0.5))      # thigh block
    p.add('Accent', B(0.34, 0.94, 1.3, 1.9, 0.42, 0.62))   # knee plate
    p.add('Glow', Gl(0.40, 0.88, 1.05, 1.15, 0.5, 0.56))   # shin light
    return p

def torso_A():
    p = Part('robot_torso_A')
    p.add('Dark', B(-1.0, 1.0, 2.7, 3.3, -0.6, 0.6))        # pelvis
    p.add('Body', B(-1.25, 1.25, 3.3, 5.7, -0.8, 0.6))      # crate chest
    p.add('Dark', B(-1.27, 1.27, 3.5, 3.75, -0.82, 0.62))   # strap low
    p.add('Dark', B(-1.27, 1.27, 5.25, 5.5, -0.82, 0.62))   # strap high
    p.add('Dark', B(-0.7, 0.7, 5.7, 5.95, -0.5, 0.3))       # collar
    p.sym('Accent', B(0.85, 1.27, 4.0, 4.9, 0.55, 0.66))    # side corner plates
    p.sym('Glow', Gl(0.88, 1.06, 5.0, 5.18, 0.6, 0.66))     # status lights
    return p

def core_A():
    p = Part('robot_core_A')
    p.add('Body', B(-0.56, 0.56, 4.12, 5.16, 0.30, 0.50))   # casing (holds Socket)
    p.add('Dark', B(-0.48, 0.48, 4.20, 5.08, 0.38, 0.64))   # battery frame
    p.add('Glow', Gl(-0.32, 0.32, 4.34, 4.94, 0.56, 0.72))  # energy cell
    p.add('Accent', B(-0.18, 0.18, 5.08, 5.22, 0.42, 0.60)) # + terminal
    return p

def head_A():
    p = Part('robot_head_A')
    p.add('Dark', B(-0.3, 0.3, 5.88, 6.15, -0.3, 0.3))      # neck
    p.add('Body', B(-0.75, 0.75, 6.15, 7.35, -0.65, 0.65))  # box head
    p.add('Dark', B(-0.6, 0.6, 6.5, 7.05, 0.6, 0.72))       # visor
    p.sym('Eyes', Gl(0.14, 0.44, 6.64, 6.92, 0.7, 0.78))    # two eyes
    p.sym('Dark', B(0.75, 0.92, 6.5, 6.9, -0.22, 0.22))     # ear blocks
    p.add('Accent', B(-0.25, 0.25, 7.35, 7.55, -0.25, 0.25))  # lamp base
    p.add('Dark', B(0.38, 0.5, 7.35, 7.95, -0.06, 0.06))    # antenna
    p.add('Glow', Gl(0.34, 0.54, 7.95, 8.15, -0.1, 0.1))    # antenna bulb
    return p

def arms_A():
    p = Part('robot_arms_A', paired=True, sidename='Arm')
    p.add('Dark', B(1.25, 1.95, 5.15, 5.85, -0.35, 0.35))   # shoulder joint
    p.add('Body', B(1.35, 2.05, 4.25, 5.15, -0.35, 0.35))   # upper arm
    p.add('Dark', B(1.40, 2.00, 3.95, 4.25, -0.30, 0.30))   # elbow
    p.add('Body', B(1.30, 2.10, 3.05, 3.95, -0.40, 0.40))   # forearm
    p.add('Accent', B(1.28, 2.12, 2.92, 3.08, -0.42, 0.42))  # cuff
    p.add('Dark', B(1.25, 2.15, 2.20, 2.92, -0.45, 0.50))   # block fist
    p.add('Glow', Gl(2.10, 2.15, 3.45, 3.70, -0.12, 0.12))  # light
    return p

def shoulders_A():
    p = Part('robot_shoulders_A', paired=True, sidename='Pad')
    p.add('Dark', B(1.25, 2.15, 5.75, 5.86, -0.45, 0.45))
    p.add('Body', B(1.20, 2.20, 5.86, 6.26, -0.50, 0.50))
    p.add('Accent', B(1.40, 2.00, 6.26, 6.38, -0.22, 0.22))
    p.add('Glow', Gl(2.20, 2.25, 5.96, 6.14, -0.12, 0.12))
    return p

def reactor_A():
    p = Part('robot_reactor_A')
    p.add('Body', B(-0.8, 0.8, 3.6, 5.2, -1.3, -0.78))      # backpack crate
    p.add('Dark', B(-0.82, 0.82, 4.2, 4.4, -1.32, -0.76))   # strap
    p.add('Dark', B(0.35, 0.65, 5.2, 6.0, -1.2, -0.9))      # exhaust stack
    p.add('Accent', B(0.30, 0.70, 6.0, 6.14, -1.25, -0.85))
    p.add('Glow', Gl(-0.55, 0.05, 4.6, 4.9, -1.36, -1.28))  # charge window
    return p

def wings_A():
    p = Part('robot_wings_A', paired=True, sidename='Wing')
    p.add('Dark', B(0.20, 0.62, 5.40, 5.80, -1.45, -1.10))  # mount
    p.add('Body', B(0.62, 1.40, 5.45, 5.60, -1.40, -1.20))  # radiator fins
    p.add('Body', B(0.62, 1.25, 5.70, 5.85, -1.40, -1.20))
    p.add('Body', B(0.62, 1.10, 5.95, 6.10, -1.40, -1.20))
    p.add('Accent', B(1.40, 1.56, 5.40, 5.70, -1.42, -1.18))
    p.add('Glow', Gl(0.30, 0.52, 5.50, 5.64, -1.50, -1.45))
    return p

# ============================================================ ROBOT B — "Zero Point" style (black blocks + neon)
def legs_B():
    p = Part('robot_legs_B', paired=True, sidename='Leg')
    p.add('Dark', B(0.00, 1.30, 0.00, 0.50, -0.80, 1.00))   # heavy boot
    p.add('Body', B(0.06, 1.24, 0.08, 0.44, 1.00, 1.28))    # toe cap
    p.add('Glow', Gl(0.10, 1.20, 0.50, 0.58, -0.60, 0.90))  # ankle neon
    p.add('Body', B(0.04, 1.24, 0.58, 1.60, -0.60, 0.60))   # shin
    p.add('Body', B(0.16, 1.12, 0.70, 1.70, 0.60, 0.84))    # shin armour
    p.add('Glow', Gl(0.56, 0.72, 0.85, 1.55, 0.84, 0.90))   # shin neon
    p.add('Dark', B(0.10, 1.18, 1.60, 1.95, -0.50, 0.50))   # knee joint
    p.add('Accent', B(0.26, 1.02, 1.58, 2.08, 0.46, 0.96))  # knee guard
    p.add('Body', B(0.06, 1.22, 1.95, 2.85, -0.55, 0.55))   # thigh
    p.add('Glow', Gl(1.22, 1.27, 2.10, 2.70, -0.10, 0.10))  # thigh neon
    return p

def torso_B():
    p = Part('robot_torso_B')
    p.add('Dark', B(-1.0, 1.0, 2.7, 3.3, -0.6, 0.6))         # pelvis
    p.add('Body', B(-0.35, 0.35, 2.6, 3.3, 0.5, 0.8))        # codpiece
    p.add('Dark', B(-0.85, 0.85, 3.3, 3.9, -0.55, 0.5))      # abs
    p.add('Glow', Gl(-0.7, 0.7, 3.55, 3.65, 0.5, 0.56))      # abs neon
    p.add('Body', B(-1.15, 1.15, 3.9, 4.6, -0.75, 0.6))      # lower chest
    p.add('Body', B(-1.45, 1.45, 4.6, 5.75, -0.85, 0.7))     # upper chest (wide)
    p.sym('Body', B(0.62, 1.38, 4.75, 5.6, 0.7, 0.86))       # pec plates
    p.add('Body', B(-0.62, 0.62, 5.22, 5.6, 0.6, 0.8))       # sternum
    p.sym('Glow', Gl(0.62, 1.38, 4.62, 4.70, 0.6, 0.78))     # pec neon underline
    p.sym('Glow', Gl(1.45, 1.50, 4.8, 5.5, -0.3, 0.3))       # side neon
    p.add('Dark', B(-0.9, 0.9, 5.75, 6.0, -0.6, 0.4))        # collar
    p.add('Glow', Gl(-0.9, 0.9, 5.75, 5.82, 0.4, 0.46))      # collar neon
    p.add('Accent', B(-0.3, 0.3, 5.8, 6.1, 0.3, 0.6))        # collar crest
    p.add('Body', B(-1.1, 1.1, 4.0, 5.5, -1.0, -0.85))       # back plate
    return p

def core_B():
    p = Part('robot_core_B')
    p.add('Body', B(-0.56, 0.56, 4.08, 5.20, 0.30, 0.50))    # bezel (holds Socket)
    p.add('Dark', B(-0.50, 0.50, 4.14, 5.14, 0.40, 0.64))    # frame
    c = 4.64; r = 0.33
    p.add('Glow', H([(x * SC, y * SC, z * SC) for z in (0.58, 0.76) for (x, y) in ((0, c + r), (r, c), (0, c - r), (-r, c))], bw=0))  # diamond cell
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add('Accent', B(sx * 0.5 - 0.09, sx * 0.5 + 0.09, c + sy * 0.5 - 0.09, c + sy * 0.5 + 0.09, 0.5, 0.7))
    return p

def head_B():
    p = Part('robot_head_B')
    p.add('Dark', B(-0.35, 0.35, 5.88, 6.15, -0.35, 0.35))   # neck
    p.add('Body', B(-0.62, 0.62, 6.15, 7.25, -0.60, 0.55))   # helmet
    p.add('Body', B(-0.45, 0.45, 6.05, 6.45, 0.40, 0.72))    # jaw
    p.add('Dark', B(-0.56, 0.56, 6.50, 6.98, 0.50, 0.66))    # visor band
    p.add('Eyes', Gl(-0.46, 0.46, 6.66, 6.82, 0.64, 0.72))   # visor slit
    p.sym('Dark', B(0.62, 0.80, 6.40, 6.95, -0.30, 0.30))    # ear blocks
    p.sym('Glow', Gl(0.80, 0.85, 6.55, 6.80, -0.12, 0.12))   # ear neon
    p.add('Glow', Gl(-0.07, 0.07, 7.25, 7.31, -0.50, 0.45))  # crest neon
    p.sym('Accent', ST((0.32, 7.05, 0.25), (0.85, 7.95, 0.15), 0.2, 0.2))  # V horns
    return p

def arms_B():
    p = Part('robot_arms_B', paired=True, sidename='Arm')
    p.add('Dark', B(1.40, 2.20, 5.10, 5.90, -0.42, 0.42))    # shoulder joint
    p.add('Body', B(1.50, 2.20, 4.20, 5.10, -0.38, 0.38))    # upper arm
    p.add('Dark', B(1.50, 2.20, 3.90, 4.20, -0.35, 0.35))    # elbow
    p.add('Body', B(1.30, 2.40, 2.90, 3.90, -0.55, 0.55))    # gauntlet
    p.add('Body', B(2.40, 2.56, 3.00, 3.80, -0.45, 0.45))    # gauntlet plate
    p.add('Glow', Gl(2.56, 2.61, 3.10, 3.70, -0.07, 0.07))   # neon
    p.add('Glow', Gl(1.50, 2.20, 3.40, 3.48, 0.55, 0.60))
    p.add('Accent', B(2.20, 2.50, 3.95, 4.30, -0.15, 0.15))  # elbow spike
    p.add('Dark', B(1.35, 2.35, 2.10, 2.90, -0.50, 0.55))    # fist
    return p

def shoulders_B():
    p = Part('robot_shoulders_B', paired=True, sidename='Pad')
    p.add('Dark', B(1.35, 2.60, 5.50, 5.62, -0.65, 0.65))
    p.add('Glow', Gl(1.25, 2.78, 5.62, 5.70, -0.78, 0.78))   # under-edge neon
    p.add('Body', B(1.25, 2.75, 5.70, 6.50, -0.75, 0.75))    # big pauldron
    p.add('Body', B(1.40, 2.50, 6.50, 6.85, -0.60, 0.60))    # upper layer
    p.add('Accent', B(1.60, 2.30, 6.85, 7.00, -0.30, 0.30))
    p.add('Glow', Gl(2.75, 2.80, 5.85, 6.35, -0.45, -0.30))  # side neon
    p.add('Glow', Gl(2.75, 2.80, 5.85, 6.35, 0.30, 0.45))
    p.add('Dark', ST((2.0, 6.7, 0.0), (2.55, 7.35, 0.0), 0.4, 0.5))  # spike block
    return p

def reactor_B():
    p = Part('robot_reactor_B')
    p.add('Body', B(-1.0, 1.0, 3.6, 5.4, -1.35, -0.85))      # core block
    for s in (-1, 1):
        x0, x1 = (0.3, 0.8) if s > 0 else (-0.8, -0.3)
        p.add('Dark', B(x0, x1, 3.4, 5.6, -1.75, -1.3))       # canister
        p.add('Glow', Gl(x0 - 0.02, x1 + 0.02, 4.2, 4.5, -1.77, -1.28))
        p.add('Glow', Gl(x0 - 0.02, x1 + 0.02, 4.9, 5.05, -1.77, -1.28))
        p.add('Accent', B(x0 + 0.05, x1 - 0.05, 5.6, 5.75, -1.7, -1.35))
    p.add('Glow', Gl(-0.08, 0.08, 3.8, 5.2, -1.40, -1.33))
    return p

def wings_B():
    p = Part('robot_wings_B', paired=True, sidename='Wing')
    p.add('Dark', B(0.20, 0.80, 5.20, 6.10, -1.75, -1.30))   # mount
    blades = [((0.6, 5.95), (2.1, 7.35), 0.8), ((0.7, 5.35), (2.3, 5.0), 0.6)]
    for (x0, y0), (x1, y1), w in blades:
        z = -1.55
        p.add('Body', ST((x0, y0, z), (x1, y1, z), w, 0.32))
        dx, dy = x1 - x0, y1 - y0
        p.add('Glow', GlS((x0 + dx * 0.15, y0 + dy * 0.15, z - 0.18), (x0 + dx * 0.8, y0 + dy * 0.8, z - 0.18), 0.16, 0.05))
        p.add('Glow', GlS((x1 - dx * 0.04, y1 - dy * 0.04, z), (x1 + dx * 0.06, y1 + dy * 0.06, z), w * 0.75, 0.36))
    return p

A = [legs_A, torso_A, core_A, head_A, arms_A, shoulders_A, reactor_A, wings_A]
B_ = [legs_B, torso_B, core_B, head_B, arms_B, shoulders_B, reactor_B, wings_B]
