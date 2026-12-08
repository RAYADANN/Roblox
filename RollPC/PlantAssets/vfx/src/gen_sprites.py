# Plant VFX sprites (white on transparent, 256px). Run inside Blender: exec this, then save SPRITES via bpy (see build note).

import numpy as np, math
N = 256
y, x = np.mgrid[0:N, 0:N].astype(np.float32)
X = (x + 0.5) / N * 2 - 1
Y = 1 - (y + 0.5) / N * 2
R = np.sqrt(X * X + Y * Y)
A = np.arctan2(Y, X)


def ss(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def aa(d, w=0.015):
    return 1 - ss(-w, w, d)


def rot(x, y, a):
    c, s = math.cos(a), math.sin(a)
    return c * x - s * y, s * x + c * y


def petal_shape(px, py, width, notch=0.0, length=1.84, base=-0.92, belly=0.45):
    v = (py - base) / length
    vc = np.clip(v, 0, 1)
    prof = np.where(vc < belly, np.clip(np.sin(vc / belly * math.pi / 2), 0, 1) ** 0.8, np.clip(np.cos(np.clip((vc - belly) / (1 - belly), 0, 1) * math.pi / 2), 0, 1) ** 0.7)
    w = width * np.nan_to_num(prof)
    d = np.abs(px) - w
    d = np.maximum(d, np.maximum(-v, v - 1) * length)
    if notch > 0:
        nd = np.sqrt(px * px + (py - (base + length) + 0.02) ** 2) - notch
        d = np.maximum(d, -nd)
    return d, vc, w


def petal(width, notch=0.0, belly=0.45):
    d, v, w = petal_shape(X, Y, width, notch, belly=belly)
    a = aa(d, 0.02)
    edge = np.abs(X) / (w + 1e-3)
    lum = 0.72 + 0.28 * ss(0.0, 0.8, v)
    lum -= 0.09 * np.exp(-(X / 0.025) ** 2) * (v < 0.8)
    lum *= 1 - 0.22 * np.clip(edge, 0, 1) ** 3
    return lum, a


def leaf():
    px, py = rot(X, Y, 0.0)
    d, v, w = petal_shape(px, py * 1.0, 0.46, belly=0.4)
    a = aa(d, 0.02)
    st = aa(np.maximum(np.abs(px) - 0.025, np.maximum(py + 0.98, -(py + 0.85)) * 1), 0.01)
    lum = 0.85 + 0.15 * ss(0, 1, v)
    mid = np.exp(-(px / 0.022) ** 2) * (v < 0.92)
    lum = lum - 0.3 * mid
    t = (py - np.abs(px) * 0.9) * 7.0
    vein = np.exp(-((t - np.round(t)) / 0.06) ** 2) * (np.abs(px) < w * 0.85) * (v > 0.08) * (v < 0.85)
    lum = lum - 0.22 * vein
    edge = np.abs(px) / (w + 1e-3)
    lum *= 1 - 0.2 * np.clip(edge, 0, 1) ** 4
    a = np.maximum(a, st)
    return lum, a


def puff():
    rng = np.random.default_rng(7)
    a = np.zeros_like(X)
    for i in range(11):
        ang = i / 11 * 6.283 + rng.uniform(-0.2, 0.2)
        rr = rng.uniform(0.2, 0.34)
        cx, cy = math.cos(ang) * rr, math.sin(ang) * rr
        s = rng.uniform(0.3, 0.42)
        a = np.maximum(a, np.exp(-((X - cx) ** 2 + (Y - cy) ** 2) / (s * s) * 2.2))
    a = np.maximum(a, np.exp(-R * R / 0.25 * 1.5))
    a = ss(0.15, 0.85, a) * (1 - ss(0.82, 0.98, R))
    g = np.zeros_like(X)
    for i in range(40):
        cx, cy = rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6)
        g = np.maximum(g, np.exp(-((X - cx) ** 2 + (Y - cy) ** 2) / 0.0012))
    lum = 0.8 + 0.2 * (1 - R) + 0.2 * g
    a = np.clip(a * 0.85 + g * 0.3 * a, 0, 1)
    return lum, a


def firefly():
    core = np.exp(-(R / 0.09) ** 2)
    halo = np.exp(-(R / 0.38) ** 2) * 0.55
    outer = np.exp(-(R / 0.75) ** 1.5) * 0.18 * (1 - ss(0.85, 1.0, R))
    a = np.clip(core + halo + outer, 0, 1)
    lum = np.clip(0.75 + core, 0, 1)
    return lum, a


def star():
    ax = np.abs(X); ay = np.abs(Y)
    s4 = np.exp(-(ax * ay) * 60) * np.exp(-R * 2.2)
    dx, dy = rot(X, Y, math.pi / 4)
    s8 = np.exp(-(np.abs(dx) * np.abs(dy)) * 160) * np.exp(-R * 4.5) * 0.55
    core = np.exp(-(R / 0.08) ** 2)
    a = np.clip(s4 * 1.3 + s8 + core, 0, 1) * (1 - ss(0.9, 1.0, R))
    a = ss(0.02, 0.9, a)
    lum = np.clip(0.85 + core, 0, 1)
    return lum, a


def dew():
    py = Y + 0.18
    r0 = 0.5
    circ = np.sqrt(X * X + py * py) - r0
    tipy = 0.88
    cone = np.abs(X) - r0 * np.clip((tipy - Y) / (tipy + 0.18), 0, 1) ** 1.15
    cone = np.maximum(cone, Y - tipy)
    cone = np.maximum(cone, -(Y + 0.18))
    d = np.minimum(circ, cone)
    a = aa(d, 0.02)
    inner = np.clip(-d / 0.5, 0, 1)
    lum = 0.55 + 0.35 * (1 - inner)
    hl = np.exp(-(((X + 0.18) / 0.09) ** 2 + ((Y + 0.02) / 0.16) ** 2))
    lum = np.clip(lum + hl * 0.8, 0, 1)
    a = np.clip(a * (0.55 + 0.45 * (1 - inner)) + hl * a, 0, 1)
    return lum, a


def spore():
    core = np.exp(-(R / 0.12) ** 2)
    n = 18
    t = (A / (2 * math.pi) * n) % 1.0
    ray = np.exp(-((t - 0.5) / (0.012 / np.maximum(R, 0.05))) ** 2) * (R < 0.78) * (R > 0.08)
    tuft_ang = np.round(A / (2 * math.pi) * n - 0.5) + 0.5
    ta = tuft_ang / n * 2 * math.pi
    tx, ty = np.cos(ta) * 0.8, np.sin(ta) * 0.8
    tuft = np.exp(-((X - tx) ** 2 + (Y - ty) ** 2) / 0.006)
    a = np.clip(core + ray * 0.8 + tuft * 0.9, 0, 1)
    lum = np.clip(0.8 + core * 0.3, 0, 1)
    return lum, a


def vine():
    a = np.zeros_like(X)
    pts = []
    for i in range(600):
        t = i / 599
        th = t * 2.3 * 2 * math.pi
        r = 0.07 + 0.5 * t
        pts.append((r * math.cos(th), r * math.sin(th), 0.018 + 0.045 * t))
    for (cx, cy, w) in pts[::3]:
        a = np.maximum(a, aa(np.sqrt((X - cx) ** 2 + (Y - cy) ** 2) - w, 0.012))
    for k, t in enumerate((0.45, 0.7, 0.92)):
        th = t * 2.3 * 2 * math.pi; r = 0.07 + 0.5 * t
        cx, cy = r * math.cos(th), r * math.sin(th)
        ang = th + (1 if k % 2 else -1) * 0.9
        lx, ly = rot(X - cx, Y - cy, -ang + math.pi / 2)
        d, v, w = petal_shape(lx, ly, 0.08, length=0.32, base=0.0)
        a = np.maximum(a, aa(d, 0.012))
    lum = 0.9 + 0.1 * R
    return lum, a


def thorn():
    px, py = rot(X, Y, -0.35)
    bend = 0.18 * (py + 0.9) ** 2
    qx = px + bend - 0.15
    v = (py + 0.85) / 1.75
    w = 0.32 * (1 - np.clip(v, 0, 1)) ** 1.2
    d = np.maximum(np.abs(qx) - w, np.maximum(-v, v - 1) * 1.75)
    a = aa(d, 0.015)
    lum = 0.7 + 0.3 * (qx < 0) + 0.1 * v
    return np.clip(lum, 0, 1), a


def rune_leaf():
    l, a = leaf()
    c = np.abs(np.sqrt(X * X + (Y - 0.05) ** 2) - 0.2) - 0.035
    ln = np.maximum(np.abs(X) - 0.03, np.abs(Y - 0.05) - 0.42)
    cv = np.maximum(np.abs(np.abs(X) - (0.42 - Y) * 0.6) - 0.03, np.maximum(-(Y - 0.22), Y - 0.42))
    g = np.minimum(np.minimum(c, ln), cv)
    gm = aa(g, 0.012)
    a2 = a * (1 - 0.55 * gm)
    l2 = l * (1 - 0.35 * gm)
    rim = aa(np.abs(g) - 0.012, 0.01) * a
    l2 = np.clip(l2 + rim * 0.4, 0, 1)
    return l2, a2


def bark_crack():
    rng = np.random.default_rng(3)
    acc = [np.zeros_like(X)]

    def branch(x0, y0, ang, length, w, depth):
        steps = 24
        cx, cy = x0, y0
        for i in range(steps):
            ang += rng.uniform(-0.35, 0.35)
            nx, ny = cx + math.cos(ang) * length / steps, cy + math.sin(ang) * length / steps
            ww = w * (1 - i / steps * 0.8)
            vx, vy = nx - cx, ny - cy
            L2 = vx * vx + vy * vy
            t = np.clip(((X - cx) * vx + (Y - cy) * vy) / L2, 0, 1)
            dd = np.sqrt((X - cx - t * vx) ** 2 + (Y - cy - t * vy) ** 2) - ww
            acc[0] = np.maximum(acc[0], aa(dd, 0.01))
            if depth < 2 and rng.random() < 0.12:
                branch(nx, ny, ang + rng.choice([-1, 1]) * rng.uniform(0.6, 1.1), length * 0.45, ww * 0.7, depth + 1)
            cx, cy = nx, ny

    for k in range(4):
        ang = k * math.pi / 2 + rng.uniform(-0.4, 0.4)
        branch(0, 0, ang, 0.85, 0.035, 0)
    glow = np.exp(-(R / 0.18) ** 2)
    a = np.clip(np.maximum(acc[0], glow * 0.9), 0, 1) * (1 - ss(0.9, 1.0, R))
    return np.ones_like(X), a


def petal_ring():
    a = np.zeros_like(X)
    lum = np.zeros_like(X) + 0.9
    for i in range(10):
        ang = i / 10 * 2 * math.pi
        lx, ly = rot(X, Y, -ang + math.pi / 2)
        d, v, w = petal_shape(lx, ly, 0.13, length=0.42, base=0.5)
        a = np.maximum(a, aa(d, 0.015))
    ring = np.exp(-((R - 0.55) / 0.05) ** 2) * 0.6
    a = np.clip(np.maximum(a, ring), 0, 1)
    return lum, a


SPRITES = {
    "petal_round": lambda: petal(0.5),
    "petal_sakura": lambda: petal(0.56, notch=0.2, belly=0.55),
    "petal_long": lambda: petal(0.24, belly=0.4),
    "leaf": leaf,
    "pollen_puff": puff,
    "firefly": firefly,
    "sparkle_star": star,
    "dew_drop": dew,
    "spore": spore,
    "vine_swirl": vine,
    "thorn": thorn,
    "rune_leaf": rune_leaf,
    "bark_crack": bark_crack,
    "petal_ring": petal_ring,
}
