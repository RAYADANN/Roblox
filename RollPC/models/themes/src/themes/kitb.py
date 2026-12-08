# kitb: wave-2 batch B helpers. Theme-specific LEG and FOREARM frames (wave-1 weakness: legs/forearms looked shared).
# Only the fixed JOINTS from base.py are kept (hip block, knee/ankle cores, shoulder ball, elbow, wrist cuff);
# shin / foot / thigh dressing / forearm / fist are supplied by the theme as callables.
import math
from tlib import *
from base import D, A, G, LX


def octcol(g, kind, cx, cz, r, y0, y1, rz=None, cut=0.30, sym=False, flat=False):
    """octagonal column along Y (reads round in the brick style)"""
    rz = r if rz is None else rz
    pts = []
    for (u, v) in ((r, rz * (1 - cut)), (r * (1 - cut), rz), (-r * (1 - cut), rz), (-r, rz * (1 - cut)),
                   (-r, -rz * (1 - cut)), (-r * (1 - cut), -rz), (r * (1 - cut), -rz), (r, -rz * (1 - cut))):
        for y in (y0, y1):
            pts.append((cx + u, y, cz + v))
    g.hull(kind, pts, sym=sym, flat=flat)


def octcone(g, kind, cx, cz, r0, r1, y0, y1, cut=0.30):
    pts = []
    for (r, y) in ((r0, y0), (r1, y1)):
        for (u, v) in ((r, r * (1 - cut)), (r * (1 - cut), r), (-r * (1 - cut), r), (-r, r * (1 - cut)),
                       (-r, -r * (1 - cut)), (-r * (1 - cut), -r), (r * (1 - cut), -r), (r, -r * (1 - cut))):
            pts.append((cx + u, y, cz + v))
    g.hull(kind, pts)


def octax(g, kind, a, b, r0, r1, cut=0.30):
    """octagonal frustum from point a to point b (any axis)"""
    a, b = Vector(a), Vector(b); d = (b - a).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    pts = []
    for (p, r) in ((a, r0), (b, r1)):
        for (u, v) in ((1, 1 - cut), (1 - cut, 1), (cut - 1, 1), (-1, 1 - cut), (-1, cut - 1), (cut - 1, -1), (1 - cut, -1), (1, cut - 1)):
            pts.append(tuple(p + s1 * u * r + s2 * v * r))
    g.hull(kind, pts)


def disc(g, kind, c, r, t, axis='z', n=8):
    """n-gon disc (wheel/coin) centred c, thickness t along axis"""
    pts = []
    for i in range(n):
        a = math.pi / n + 2 * math.pi * i / n
        u, v = r * math.cos(a), r * math.sin(a)
        for s in (-t / 2, t / 2):
            if axis == 'z': pts.append((c[0] + u, c[1] + v, c[2] + s))
            elif axis == 'x': pts.append((c[0] + s, c[1] + v, c[2] + u))
            else: pts.append((c[0] + u, c[1] + s, c[2] + v))
    g.hull(kind, pts)


def ring(g, kind, c, r0, r1, t, axis='z', n=8):
    for i in range(n):
        a0 = math.pi / n + 2 * math.pi * i / n; a1 = a0 + 2 * math.pi / n
        pts = []
        for a in (a0, a1):
            for r in (r0, r1):
                u, v = r * math.cos(a), r * math.sin(a)
                for s in (-t / 2, t / 2):
                    if axis == 'z': pts.append((c[0] + u, c[1] + v, c[2] + s))
                    elif axis == 'x': pts.append((c[0] + s, c[1] + v, c[2] + u))
                    else: pts.append((c[0] + u, c[1] + s, c[2] + v))
        g.hull(kind, pts)


# ======================================================================== LEG FRAME
def leg(g, R, thigh='Body', shin=None, foot=None, knee=None, thigh_deco=None):
    """joints: hip block (fixed), thigh, knee core, ankle core. shin(g,R) fills y 1.10..1.86, foot(g,R) y 0..0.78"""
    # hip block (JOINT, same as base)
    g.b(D, LX - 0.47, LX + 0.47, 2.70, 2.88, -0.42, 0.42)
    # thigh
    g.b(thigh, LX - 0.58, LX + 0.58, 2.14, 2.74, -0.52, 0.52)
    g.b(D, LX - 0.46, LX + 0.46, 2.22, 2.70, 0.52, 0.60)
    g.vent('K', -0.52, LX - 0.36, LX + 0.36, 2.24, 2.66, 3, back=G if R.at(1) else D)
    g.neon(R.at(1), 'F', 0.60, LX - 0.36, LX + 0.36, 2.44, 2.48, t=0.03)
    if R.at(3):
        g.f(thigh, 'S', LX + 0.58, -0.42, 0.42, 2.20, 2.70, 0, 0.10)
        g.f(G, 'S', LX + 0.68, -0.04, 0.04, 2.24, 2.66, 0, 0.03)
    if thigh_deco: thigh_deco(g, R)
    # knee core (JOINT)
    g.b(D, LX - 0.50, LX + 0.50, 1.86, 2.14, -0.46, 0.46)
    g.neon(R.at(2), 'S', LX + 0.50, -0.20, 0.20, 1.96, 2.04, t=0.03)
    if knee: knee(g, R)
    if shin: shin(g, R)
    # ankle core (JOINT)
    g.b(D, LX - 0.44, LX + 0.44, 0.78, 1.10, -0.40, 0.40)
    g.neon(R.at(1), 'F', 0.40, LX - 0.26, LX + 0.26, 0.92, 0.96, t=0.03)
    if foot: foot(g, R)


# ======================================================================== ARM FRAME
def arm(g, R, upper='Body', fore=None, fist=None, elbow=None, upper_deco=None):
    """joints: shoulder ball (fixed), upper arm, elbow, wrist cuff. fore(g,R) fills x 1.44..2.74, y 2.84..3.96;
    fist(g,R) fills y 1.86..2.72"""
    g.b(D, 1.48, 2.42, 5.08, 5.86, -0.48, 0.48)
    g.neon(R.at(1), 'S', 2.42, -0.30, 0.30, 5.20, 5.74, t=0.04)
    g.f(A, 'S', 2.46, -0.18, 0.18, 5.32, 5.62, 0, 0.08)
    g.b(upper, 1.60, 2.36, 4.30, 5.08, -0.42, 0.42)
    g.b(D, 1.56, 2.40, 4.62, 4.70, -0.44, 0.44)
    g.neon(R.at(2), 'S', 2.40, -0.04, 0.04, 4.40, 4.94, t=0.03)
    if upper_deco: upper_deco(g, R)
    g.b(D, 1.62, 2.36, 3.96, 4.30, -0.40, 0.40)
    if elbow: elbow(g, R)
    if fore: fore(g, R)
    g.b(D, 1.46, 2.72, 2.72, 2.86, -0.60, 0.60)                                   # wrist cuff
    g.neon(R.at(2), 'S', 2.72, -0.50, 0.50, 2.77, 2.81, t=0.03)
    if fist: fist(g, R)


def block_fist(g, R, shell='Body', knuckle=A, palm=D):
    g.b(palm, 1.42, 2.74, 2.36, 2.72, -0.60, 0.60)
    g.b(palm, 1.42, 2.74, 1.90, 2.40, -0.60, -0.08)
    for i in range(4):
        x0 = 1.43 + i * 0.33
        g.b(shell, x0, x0 + 0.30, 1.86, 2.40, -0.10, 0.62)
        g.b(knuckle, x0 + 0.02, x0 + 0.28, 2.18, 2.40, 0.62, 0.70)
        g.neon(R.at(3), 'F', 0.70, x0 + 0.06, x0 + 0.24, 2.27, 2.31, t=0.02)
    g.b(shell, 1.30, 1.44, 2.02, 2.52, -0.02, 0.46)
    g.b(knuckle, 1.28, 1.44, 1.96, 2.08, 0.0, 0.40)


def checker(g, plane, u0, u1, v0, v1, nu, nv, pl, t, k1='Body', k2='Dark', wave=None, sym=False):
    """checker tiles on an axis plane: 'XY' (pl=z, thickness +z), 'ZY' (pl=x), 'XZ' (pl=y);
    wave(u,v)->offset along the normal"""
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for i in range(nu):
        for j in range(nv):
            a, b = u0 + i * du, u0 + (i + 1) * du
            c, d = v0 + j * dv, v0 + (j + 1) * dv
            o = wave((a + b) / 2, (c + d) / 2) if wave else 0.0
            k = k1 if (i + j) % 2 == 0 else k2
            if plane == 'XY': g.b(k, a, b, c, d, pl + o, pl + o + t, sym=sym, flat=True)
            elif plane == 'ZY': g.b(k, pl + o, pl + o + t, c, d, a, b, sym=sym, flat=True)
            else: g.b(k, a, b, pl + o, pl + o + t, c, d, sym=sym, flat=True)
