# Rogue Bots: 7 Outbreak bosses + 7 minions (brick + studs), game studs, origin = model centre (boss pivot).
import math
from mathutils import Vector
from tlib import make, TB
import lib6

B, M, U, D, G, E = 'Body', 'Body2', 'Body3', 'Dark', 'Glow', 'Eyes'   # body / metal / rust / graphite / neon / red eyes

FAM = {  # id: (display hex)
    'botnet': '#FF8A3D', 'cryptojacker': '#F2C230', 'meltdown': '#FF4040', 'memoryleak': '#36D6E7',
    'ransomware': '#B05CFF', 'surge': '#9DFF3A', 'rootkit': '#3DFF9E'}
ORDER = ['botnet', 'cryptojacker', 'meltdown', 'memoryleak', 'ransomware', 'surge', 'rootkit']
COMMON = {M: (0.60, 0.63, 0.68), U: (0.56, 0.29, 0.14), D: (0.14, 0.14, 0.17), E: (1.0, 0.12, 0.10)}


def hexrgb(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def bx(g, k, c, h, sym=False, flat=False):
    g.b(k, c[0] - h[0], c[0] + h[0], c[1] - h[1], c[1] + h[1], c[2] - h[2], c[2] + h[2], sym=sym, flat=flat)


def face(g, cy, z, w, h, eye=0.34, brow=True, kind=D):
    """dark visor plate on a front face at z with two square red eyes + angry brows"""
    bx(g, kind, (0, cy, z + 0.25), (w, h, 0.3))
    es = h * eye * 2
    for sx in (1,):
        ex = w * 0.48
        bx(g, E, (ex, cy - h * 0.08, z + 0.6), (es * 0.62, es * 0.55, 0.18), sym=True)
        bx(g, 'Glow2', (ex - es * 0.22, cy + h * 0.1, z + 0.8), (es * 0.16, es * 0.16, 0.06), sym=True)   # eye glint
        if brow:
            g.ob(D, (ex, cy + h * 0.62, z + 0.7), (es * 0.85, h * 0.13, 0.22), rot=(0, 0, -0.38), sym=True)


def rings_y(g, k, c, r, y0, y1, n, t=0.35):
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        bx(g, k, (c[0], y, c[2]), (r, t / 2, r))


def thruster(g, y_top, r, depth, glow=True):
    g.vcone(D, (0, 0, 0), r * 0.55, r, y_top - depth, y_top, n=3)
    if glow:
        bx(g, G, (0, y_top - depth - 0.25, 0), (r * 0.42, 0.3, r * 0.42))


# ----------------------------------------------------------------------------------------------- bosses
def boss_botnet(g):
    g.vsphere(B, (0, 0, 0), (6.6, 5.6, 5.6), n=4)
    g.panel('F', 5.5, -3.2, 3.2, -3.6, 0.6, fk=D, ik=M, d=0.5, fw=0.5, glow=(0.5, 0.35))
    bx(g, M, (0, 5.6, 0), (4.6, 0.6, 4.2))                                       # collar
    bx(g, B, (0, 8.6, 0.4), (4.2, 3.0, 3.6))                                     # head
    bx(g, U, (3.2, 10.6, -1.0), (1.2, 0.9, 1.6))                                  # rust patch
    face(g, 8.4, 4.0, 3.4, 1.9)
    # satellite dish on the head (tilted cone of slabs) + emitter
    g.ob(M, (-1.6, 12.1, -0.6), (0.5, 0.8, 0.5))
    for i, (r, y) in enumerate(((1.0, 12.6), (2.0, 13.1), (2.9, 13.6), (3.5, 14.1))):
        g.ob(M if i < 3 else D, (-1.6 - 0.3 * i, y, -0.6), (r, 0.28, r), rot=(0.0, 0.0, 0.35))
    g.spike(D, (-2.2, 13.9, -0.6), (-3.4, 16.4, -0.6), 0.55)
    bx(g, G, (-3.5, 16.5, -0.6), (0.45, 0.45, 0.45))
    g.spike(D, (2.6, 11.4, 0.4), (3.4, 14.6, 0.4), 0.4)
    bx(g, E, (3.45, 14.7, 0.4), (0.35, 0.35, 0.35))
    # four node drones on booms (the swarm)
    for i, ang in enumerate((40, 140, 220, 320)):
        a = math.radians(ang)
        dy = 2.6 if i % 2 == 0 else -2.4
        dc = Vector((math.cos(a) * 11.2, dy, math.sin(a) * 9.6 + 1.2))
        root = Vector((math.cos(a) * 5.4, dy * 0.4, math.sin(a) * 4.4))
        g.taper(D, tuple(root), tuple(dc), 1.2, 1.2, 0.7, 0.7, up=(0, 1, 0))
        bx(g, B, tuple(dc), (2.3, 2.0, 2.3))
        bx(g, M, tuple(dc), (2.45, 0.35, 2.45))
        bx(g, D, (dc.x, dc.y + 2.3, dc.z), (0.3, 0.4, 0.3))
        g.ob(M, (dc.x, dc.y + 2.75, dc.z), (2.9, 0.14, 0.4), rot=(0, math.radians(ang), 0))
        g.ob(M, (dc.x, dc.y + 2.75, dc.z), (0.4, 0.14, 2.9), rot=(0, math.radians(ang), 0))
        n = Vector((math.cos(a), 0, math.sin(a)))
        ec = dc + n * 2.35
        bx(g, E, tuple(ec), (0.55 if abs(n.z) > 0.5 else 0.2, 0.5, 0.55 if abs(n.x) > 0.5 else 0.2))
        bx(g, G, (dc.x, dc.y - 2.15, dc.z), (1.0, 0.2, 1.0))
    for sx in (1,):
        bx(g, U, (4.6, -2.6, 3.4), (1.4, 1.0, 1.2), sym=False)
    g.vent('S', 6.2, -1.6, 1.6, -2.2, 2.2, 4, fk=D, sk=M, sym=True)
    g.vent('K', -5.2, -2.4, 2.4, -2.0, 2.4, 4, fk=D, sk=M)
    thruster(g, -5.0, 3.4, 3.6)


def boss_cryptojacker(g):
    bx(g, B, (0, 0, 0), (7.0, 5.4, 5.0))
    bx(g, M, (0, 0, 0.1), (7.3, 1.0, 5.2))                                        # belt
    g.ring_xy(M, 0, 1.4, 2.0, 3.0, 5.0, 5.7)                                      # coin
    bx(g, G, (0, 1.4, 5.35), (1.9, 1.9, 0.3))
    bx(g, U, (0, 1.4, 5.75), (0.35, 1.3, 0.15))
    bx(g, U, (-4.8, -3.4, 5.1), (1.4, 1.2, 0.2))
    bx(g, D, (0, 7.6, 0.8), (3.8, 2.4, 3.2))                                      # head
    face(g, 7.4, 4.0, 3.2, 1.7, kind=M)
    g.vsphere(B, (0, 10.3, 0.6), (4.4, 1.6, 4.0), n=3)                            # hard hat
    bx(g, B, (0, 9.4, 1.4), (4.9, 0.35, 4.4))
    bx(g, G, (0, 10.4, 4.6), (1.0, 0.8, 0.4))                                     # headlamp
    bx(g, M, (0, 10.4, 4.2), (1.4, 1.1, 0.35))
    # drill arm (+x)
    bx(g, M, (8.2, 3.0, 0), (1.8, 1.8, 2.0))
    g.taper(D, (8.6, 1.5, 0.5), (10.0, -1.5, 2.6), 2.2, 2.2, 1.8, 1.8)
    for i in range(3):
        t = i / 3
        c = Vector((10.0, -1.5, 2.6)).lerp(Vector((13.8, -5.6, 7.6)), t * 0.5)
        g.ob(U if i % 2 else M, tuple(c), (2.1 - 0.4 * i, 0.4, 2.1 - 0.4 * i), rot=(math.radians(40), 0, math.radians(28)))
    g.spike(M, (10.3, -1.9, 3.0), (14.0, -6.0, 8.0), 3.6)
    g.spike(U, (10.9, -2.6, 3.9), (13.4, -5.4, 7.3), 3.8, 0.5)
    # pickaxe arm (-x)
    bx(g, M, (-8.2, 3.0, 0), (1.8, 1.8, 2.0))
    g.taper(D, (-8.6, 1.5, 0.5), (-9.8, -1.5, 2.4), 2.2, 2.2, 1.8, 1.8)
    bx(g, B, (-10.0, -2.2, 2.6), (1.4, 1.2, 1.4))
    g.taper(U, (-10.0, -3.6, 2.6), (-11.4, 9.6, 3.0), 0.8, 0.8, 0.7, 0.7)
    g.spike(M, (-11.4, 9.6, 3.0), (-15.8, 6.4, 3.0), 1.6, 1.0, up=(0, 0, 1))
    g.spike(M, (-11.4, 9.6, 3.0), (-7.4, 11.6, 3.0), 1.4, 1.0, up=(0, 0, 1))
    bx(g, D, (-11.4, 9.6, 3.0), (1.0, 1.0, 0.8))
    # tracks
    for sx in (1,):
        bx(g, D, (4.6, -7.6, 0.4), (2.0, 2.2, 5.4), sym=True)
        for z in (-3.6, 0.4, 4.4):
            bx(g, M, (6.7, -7.6, z), (0.2, 1.2, 1.2), sym=True)
    g.vent('S', 7.0, -2.6, 2.6, -4.2, -1.4, 3, fk=D, sk=M, sym=True)
    g.panel('S', 7.0, -3.0, 3.0, 2.0, 4.6, fk=D, ik=U, d=0.3, fw=0.4, sym=True)
    # ore hopper with glowing coins on the back
    bx(g, U, (0, 2.6, -6.2), (4.2, 3.0, 1.6))
    for (x, y) in ((-2.2, 6.0), (0.6, 6.3), (2.6, 5.8), (-0.8, 6.9)):
        g.ob(G, (x, y, -6.2), (0.9, 0.9, 0.25), rot=(0.3, 0.6, 0.2))


def boss_meltdown(g):
    g.vsphere(B, (0, -1.0, 0), (6.2, 7.6, 5.6), n=5)
    bx(g, M, (0, -1.0, 0), (6.6, 0.7, 5.9))                                       # hoop
    bx(g, M, (0, -6.0, 0), (5.8, 0.6, 5.1))
    # furnace mouth
    bx(g, D, (0, -2.6, 5.2), (3.8, 2.4, 0.6))
    bx(g, G, (0, -2.8, 5.5), (3.0, 1.7, 0.45))
    for x in (-2.0, -0.7, 0.7, 2.0):
        bx(g, M, (x, -2.8, 5.95), (0.25, 1.9, 0.2))
    # face (upper body)
    face(g, 3.0, 4.6, 3.4, 1.8)
    g.spike(G, (3.4, 5.4, 1.8), (5.6, 9.6, 1.2), 1.3, sym=True)                   # flame horns
    g.spike(G, (1.4, 6.4, 1.4), (1.8, 9.2, 0.8), 0.9)
    bx(g, M, (0, 6.6, 0), (3.6, 0.6, 3.4))
    # smokestacks with flames
    for sx, h in ((1, 12.0), (-1, 10.6)):
        x = 3.0 * sx
        bx(g, D, (x, 4.8 + (h - 4.8) / 2, -3.0), (1.1, (h - 4.8) / 2, 1.1))
        bx(g, M, (x, h + 0.3, -3.0), (1.4, 0.4, 1.4))
        bx(g, U, (x, 8.0, -3.0), (1.25, 0.35, 1.25))
        g.spike(G, (x, h + 0.6, -3.0), (x + 0.4 * sx, h + 4.2, -3.2), 1.6)
    # stubby arms with mitts
    bx(g, U, (6.6, 2.4, 0), (1.4, 1.2, 2.2), sym=True)
    g.taper(M, (6.6, 1.5, 0.4), (8.8, -2.6, 2.4), 1.6, 1.6, 1.3, 1.3, sym=True)
    bx(g, D, (9.0, -3.4, 2.6), (1.6, 1.6, 1.6), sym=True)
    bx(g, G, (6.2, 2.8, 2.25), (0.9, 0.18, 0.1), sym=True)
    bx(g, G, (6.2, 2.2, 2.25), (0.9, 0.18, 0.1), sym=True)
    g.vent('K', -5.2, -2.4, 2.4, -4.6, 0.6, 4, fk=D, sk=M)
    thruster(g, -8.4, 3.4, 3.4)


def boss_memoryleak(g):
    # head + jaw
    bx(g, B, (0, 6.4, 4.2), (5.0, 2.6, 5.4))
    bx(g, M, (0, 2.4, 4.6), (4.4, 1.0, 4.8))                                       # jaw
    bx(g, D, (0, 3.8, 6.4), (4.2, 0.9, 3.2))                                       # mouth
    for i in range(6):
        x = -3.4 + i * 1.36
        g.spike(M, (x, 4.7, 9.0), (x, 3.5, 9.0), 0.7, 0.6)
        g.spike(M, (x + 0.68, 3.0, 9.0), (x + 0.68, 4.1, 9.0), 0.6, 0.6)
    face(g, 7.2, 9.4, 3.8, 1.6, kind=D)
    for k, z in enumerate((3.0, 0.8, -1.4)):                                       # RAM-stick fins
        bx(g, M, (0, 9.6, z), (0.35, 0.9 + 0.2 * k, 0.9))
        bx(g, G, (0, 9.9 + 0.2 * k, z), (0.45, 0.25, 0.6))
    bx(g, U, (-3.2, 8.6, 1.6), (1.2, 0.5, 1.6))
    # body coil
    pts = [(0, 3.0, -0.6), (3.6, -0.6, -4.4), (7.6, -5.4, -2.4), (6.4, -9.6, 3.0), (0.6, -11.4, 5.0),
           (-5.8, -9.4, 1.6), (-7.6, -4.6, -3.6), (-4.6, -1.4, -7.6)]
    segs = list(zip(pts[:-1], pts[1:]))
    tot = sum((Vector(b) - Vector(a)).length for a, b in segs)
    acc = 0.0; k = 0
    for a, b in segs:
        a, b = Vector(a), Vector(b); L = (b - a).length
        m = max(1, int(L / 2.2))
        for i in range(m):
            c = a.lerp(b, (i + 0.5) / m)
            f = (acc + L * (i + 0.5) / m) / tot
            r = 3.0 + (1.2 - 3.0) * f
            kd = D if k % 3 == 2 else B
            bx(g, kd, tuple(c), (r, r, r))
            if k % 3 == 0:
                bx(g, M, (c.x, c.y + r + 0.4, c.z), (0.3, 0.6, r * 0.6))
                bx(g, G, (c.x, c.y + r + 0.9, c.z), (0.4, 0.2, r * 0.4))
            k += 1
        acc += L
    g.spike(G, (-4.6, -1.4, -7.6), (-3.2, 0.4, -10.6), 1.6)


def boss_ransomware(g):
    bx(g, B, (0, -1.0, 0), (8.0, 6.8, 5.0))
    for x in (-7.2, 7.2):                                                          # metal edges
        bx(g, M, (x, -1.0, 4.9), (0.8, 6.8, 0.4))
    bx(g, M, (0, 5.6, 4.9), (8.0, 0.7, 0.4))
    bx(g, M, (0, -7.6, 4.9), (8.0, 0.7, 0.4))
    # keyhole
    bx(g, D, (0, -2.6, 5.3), (1.8, 1.8, 0.3))
    bx(g, G, (0, -2.4, 5.55), (1.0, 1.0, 0.2))
    bx(g, G, (0, -4.4, 5.55), (0.5, 1.4, 0.2))
    face(g, 2.6, 5.0, 4.6, 1.8)
    bx(g, U, (-5.2, -5.4, 5.2), (1.2, 1.0, 0.2))
    bx(g, U, (5.8, 4.0, -4.9), (1.6, 1.2, 0.4))
    # shackle
    bx(g, M, (5.0, 8.4, 0), (1.5, 2.6, 1.5), sym=True)
    bx(g, M, (0, 12.2, 0), (6.5, 1.4, 1.5))
    bx(g, U, (5.0, 8.0, 0), (1.65, 0.4, 1.65), sym=True)
    bx(g, G, (0, 13.75, 0), (1.2, 0.15, 0.6))
    # clamp arms
    bx(g, D, (9.4, 1.0, 0), (1.6, 2.0, 2.2), sym=True)
    g.taper(D, (10.6, 0.4, 1.0), (12.0, 0.2, 4.6), 2.0, 2.0, 1.6, 1.6, sym=True)
    bx(g, M, (12.0, 0.2, 5.2), (1.6, 2.4, 1.2), sym=True)
    g.taper(M, (12.0, 2.0, 5.6), (12.0, 4.2, 10.4), 1.4, 1.0, 1.0, 0.6, up=(1, 0, 0), sym=True)
    g.taper(M, (12.0, -1.6, 5.6), (12.0, -3.8, 10.4), 1.4, 1.0, 1.0, 0.6, up=(1, 0, 0), sym=True)
    bx(g, G, (12.0, 0.2, 6.4), (0.5, 0.5, 0.2), sym=True)
    g.vent('S', 8.0, -3.0, 3.0, -5.6, -2.4, 3, fk=D, sk=M, sym=True)
    g.panel('K', -5.0, -5.6, 5.6, -6.0, 3.6, fk=M, ik=B, d=0.3, fw=0.6, glow=(0.3, 0.08))
    thruster(g, -7.8, 3.0, 3.0)
    bx(g, D, (5.0, -8.6, 0), (1.4, 1.0, 1.4), sym=True)


def boss_surge(g):
    g.taper(B, (0, -7.0, 0), (0, 4.6, 0), 7.0, 5.6, 13.6, 8.4, up=(0, 0, 1))
    bx(g, M, (0, 5.0, 0), (6.4, 0.6, 3.8))
    # chest lightning bolt
    for a, b in (((1.6, 3.6), (-1.2, -0.2)), ((-1.2, -0.2), (1.4, -0.6)), ((1.4, -0.6), (-0.8, -5.0))):
        g.st(G, (a[0], a[1], 4.6), (b[0], b[1], 4.6), 1.3, 0.5, up=(0, 0, 1))
    bx(g, U, (-4.6, 2.4, 3.9), (1.2, 1.0, 0.2))
    bx(g, D, (0, 7.6, 0.4), (3.2, 2.4, 3.0))                                      # head
    face(g, 7.4, 3.4, 2.8, 1.6, kind=M)
    for sx in (1, -1):                                                             # tesla horns
        for i in range(5):
            x = sx * (3.2 + 0.45 * i); y = 9.6 + 1.1 * i
            bx(g, M if i % 2 == 0 else D, (x, y, 0.2), (1.0 - 0.1 * i, 0.45, 1.0 - 0.1 * i))
        bx(g, D, (sx * 5.2, 14.9, 0.2), (0.45, 0.6, 0.45))
        bx(g, G, (sx * 5.0, 15.9, 0.2), (0.9, 0.9, 0.9))
    # coil arms + spark fists
    for sx in (1, -1):
        bx(g, M, (sx * 7.8, 3.2, 0), (1.6, 1.6, 1.8))
        a = Vector((sx * 8.2, 2.0, 0.5)); b = Vector((sx * 10.6, -3.6, 2.6))
        g.taper(D, tuple(a), tuple(b), 1.4, 1.4, 1.2, 1.2)
        for t in (0.25, 0.5, 0.75):
            c = a.lerp(b, t)
            bx(g, M, tuple(c), (1.0, 0.3, 1.0))
        bx(g, D, (sx * 10.8, -4.6, 2.8), (1.3, 1.0, 1.3))
        bx(g, G, (sx * 10.8, -6.0, 2.8), (1.1, 1.1, 1.1))
    # back reactor
    bx(g, M, (0, 1.0, -4.6), (2.6, 2.6, 0.9))
    bx(g, G, (0, 1.0, -5.6), (1.4, 1.4, 0.3))
    # hover spike
    g.spike(D, (0, -6.8, 0), (0, -11.6, 0), 4.0)
    bx(g, G, (0, -9.4, 0), (1.0, 0.3, 1.0))


def boss_rootkit(g):
    g.vsphere(B, (0, 2.2, -0.6), (7.2, 5.0, 7.0), n=4)
    bx(g, M, (0, 0.2, -0.6), (7.6, 0.7, 7.4))                                     # belt
    # circuit traces on the dome
    for (x0, x1, z0, z1) in ((-4.6, 0.4, -0.4, 0.4), (0.0, 0.6, -5.0, 0.4), (2.0, 5.2, -3.2, -2.6), (-3.0, -2.4, -4.8, -0.4)):
        bx(g, G, ((x0 + x1) / 2, 7.25, (z0 + z1) / 2), ((x1 - x0) / 2, 0.15, (z1 - z0) / 2))
    bx(g, U, (3.8, 5.0, 3.2), (1.6, 1.0, 1.4))
    # head (front)
    bx(g, D, (0, 1.4, 6.6), (3.8, 2.6, 2.2))
    bx(g, B, (0, 3.6, 6.2), (4.0, 0.6, 2.4))
    for (x, y, s) in ((1.5, 1.8, 0.9), (-1.5, 1.8, 0.9), (2.9, 0.3, 0.5), (-2.9, 0.3, 0.5)):
        bx(g, E, (x, y, 8.85), (s, s, 0.2))
    g.ob(D, (1.6, 3.0, 8.95), (1.2, 0.28, 0.2), rot=(0, 0, -0.35))
    g.ob(D, (-1.6, 3.0, 8.95), (1.2, 0.28, 0.2), rot=(0, 0, 0.35))
    for x in (-1.0, 1.0):                                                          # mandibles
        g.spike(M, (x * 1.6, -0.8, 8.2), (x * 0.8, -3.0, 9.8), 0.9)
    # cable tentacles
    for i in range(6):
        a = math.radians(30 + 60 * i)
        cs, sn = math.cos(a), math.sin(a)
        p = [(6.0 * cs, -0.6, 6.0 * sn - 0.6), (10.0 * cs, -4.0, 9.6 * sn - 0.6), (10.4 * cs, -9.2, 10.0 * sn - 0.6),
             (8.2 * cs, -12.6, 8.0 * sn - 0.6)]
        g.chain(D, p, 1.25, 0.6, step=1.5, kinds=[D, D, U])
        q = p[-1]
        bx(g, G, (q[0], q[1] - 0.6, q[2]), (0.55, 0.55, 0.55))
    # antenna roots on top
    for (x, z) in ((-2.4, -3.2), (2.6, -4.0)):
        g.chain(D, [(x, 6.8, z), (x * 1.3, 9.6, z * 1.2), (x * 1.6, 11.6, z * 1.1)], 0.5, 0.3, step=0.8)
        bx(g, G, (x * 1.6, 12.2, z * 1.1), (0.5, 0.5, 0.5))


# ----------------------------------------------------------------------------------------------- minions (~4 studs)
def minion_botnet(g):
    bx(g, B, (0, 0, 0), (1.4, 1.2, 1.3))
    bx(g, D, (0, 0.1, 1.35), (1.1, 0.55, 0.12))
    bx(g, E, (0.48, 0.1, 1.5), (0.3, 0.3, 0.08), sym=True)
    bx(g, D, (0, 1.45, 0), (0.25, 0.3, 0.25))
    bx(g, M, (0, 1.8, 0), (2.0, 0.1, 0.3)); bx(g, M, (0, 1.8, 0), (0.3, 0.1, 2.0))
    bx(g, G, (0, -1.3, 0), (0.7, 0.15, 0.7))
    bx(g, U, (-0.9, 0.7, -1.32), (0.4, 0.3, 0.05))


def minion_cryptojacker(g):
    g.ring_xy(M, 0, 0, 1.25, 1.75, -0.55, 0.55)
    bx(g, B, (0, 0, 0), (1.3, 1.3, 0.5))
    bx(g, D, (0, 0.2, 0.55), (1.0, 0.45, 0.1))
    bx(g, E, (0.42, 0.2, 0.68), (0.28, 0.28, 0.06), sym=True)
    bx(g, G, (0, -0.65, 0.55), (0.6, 0.15, 0.08))
    g.taper(U, (1.4, -0.6, 0), (2.2, 1.4, 0), 0.3, 0.3, 0.3, 0.3)
    g.spike(M, (2.2, 1.4, 0), (1.0, 2.1, 0), 0.5, 0.35, up=(0, 0, 1))
    g.spike(M, (2.2, 1.4, 0), (3.0, 0.7, 0), 0.5, 0.35, up=(0, 0, 1))


def minion_meltdown(g):
    bx(g, B, (0, -0.1, 0), (1.3, 1.3, 1.2))
    bx(g, D, (0, -0.5, 1.22), (0.95, 0.55, 0.1))
    bx(g, G, (0, -0.55, 1.3), (0.7, 0.35, 0.08))
    bx(g, E, (0.5, 0.65, 1.28), (0.28, 0.24, 0.06), sym=True)
    bx(g, D, (0.6, 1.7, -0.5), (0.4, 0.5, 0.4))
    g.spike(G, (0.6, 2.2, -0.5), (0.7, 3.2, -0.5), 0.7)
    bx(g, M, (0, -0.1, 0), (1.4, 0.18, 1.3))


def minion_memoryleak(g):
    bx(g, B, (0, 0.2, 0.9), (1.2, 1.0, 1.2))
    bx(g, D, (0, -0.25, 1.6), (1.0, 0.3, 0.6))
    bx(g, E, (0.5, 0.65, 2.12), (0.28, 0.24, 0.06), sym=True)
    bx(g, B, (0, 0.0, -0.8), (0.9, 0.85, 0.7))
    bx(g, D, (0, -0.1, -2.0), (0.65, 0.6, 0.55))
    g.spike(G, (0, -0.1, -2.5), (0, 0.2, -3.4), 0.6)
    bx(g, M, (0, 1.3, 0.6), (0.15, 0.3, 0.6))
    bx(g, G, (0, 1.05, -0.8), (0.2, 0.2, 0.4))


def minion_ransomware(g):
    bx(g, B, (0, -0.5, 0), (1.4, 1.1, 0.8))
    bx(g, M, (0.95, 0.9, 0), (0.32, 0.6, 0.32), sym=True)
    bx(g, M, (0, 1.65, 0), (1.27, 0.3, 0.32))
    bx(g, D, (0, -0.15, 0.82), (1.05, 0.35, 0.08))
    bx(g, E, (0.5, -0.15, 0.92), (0.26, 0.22, 0.06), sym=True)
    bx(g, G, (0, -1.05, 0.86), (0.22, 0.3, 0.06))


def minion_surge(g):
    g.vsphere(B, (0, 0, 0), (1.3, 1.3, 1.3), n=3)
    bx(g, D, (0, 0.2, 1.25), (1.0, 0.4, 0.12))
    bx(g, E, (0.45, 0.2, 1.4), (0.27, 0.25, 0.06), sym=True)
    for sx in (1, -1):
        g.st(G, (sx * 0.7, 1.0, 0), (sx * 1.3, 1.9, 0), 0.45, 0.4)
        g.st(G, (sx * 1.3, 1.9, 0), (sx * 1.0, 2.1, 0), 0.4, 0.35)
        g.spike(G, (sx * 1.0, 2.1, 0), (sx * 1.7, 3.0, 0), 0.4)
    bx(g, M, (0, -1.25, 0), (0.6, 0.2, 0.6))


def minion_rootkit(g):
    g.vsphere(B, (0, 0.3, 0), (1.4, 0.95, 1.4), n=3)
    bx(g, D, (0, 0.0, 1.35), (0.85, 0.55, 0.3))
    for (x, y, s) in ((0.32, 0.12, 0.2), (-0.32, 0.12, 0.2)):
        bx(g, E, (x, y, 1.68), (s, s, 0.06))
    for i in range(4):
        a = math.radians(45 + 90 * i)
        cs, sn = math.cos(a), math.sin(a)
        g.chain(D, [(1.1 * cs, -0.1, 1.1 * sn), (1.9 * cs, -0.6, 1.9 * sn), (2.0 * cs, -1.6, 2.0 * sn)], 0.26, 0.16, step=0.35)
    bx(g, G, (0, 1.27, 0), (0.5, 0.06, 0.12))


BOSS = {k: globals()['boss_' + k] for k in ORDER}
MINION = {k: globals()['minion_' + k] for k in ORDER}
