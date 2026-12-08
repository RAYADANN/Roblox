"""SkyHammer v4 textures. White/greyscale masks (tint in engine) + pre-coloured variants for decals."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUT = sys.argv[1]
T = os.path.join(OUT, "textures"); os.makedirs(T, exist_ok=True)
rng = np.random.default_rng(7)

GOLD = np.array([255, 196, 64]) / 255
GOLD_HI = np.array([255, 238, 170]) / 255
RED = np.array([255, 60, 45]) / 255


def ss(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid(n):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    x = (x + 0.5) / n * 2 - 1
    y = (y + 0.5) / n * 2 - 1
    return x, y, np.hypot(x, y), np.arctan2(y, x)


def band(r, r0, w, px):
    """crisp anti-aliased band at radius r0 with half-width w (in uv units), px = 1 pixel in uv"""
    return np.clip((w - np.abs(r - r0)) / px + 0.5, 0, 1)


def glow(mask, sigma, k):
    return np.clip(ndimage.gaussian_filter(mask, sigma) * k, 0, 1)


def save_white(name, a, rgb=None):
    a = np.clip(a, 0, 1)
    if rgb is None:
        rgb = np.ones(a.shape + (3,))
    img = np.dstack([np.clip(rgb, 0, 1), a])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(T, name), optimize=True)


def colour(core, glo, tint, core_col=(1, 1, 1)):
    """white-hot crisp core over tinted glow -> rgb, alpha"""
    a = np.clip(core + glo * (1 - core), 0, 1)
    rgb = (np.array(core_col)[None, None] * core[..., None] + tint[None, None] * (glo * (1 - core))[..., None])
    rgb = rgb / np.maximum(a[..., None], 1e-4)
    return rgb, a


def fbm(n, octaves=5, seed=0, tile=True):
    r = np.random.default_rng(seed)
    acc = np.zeros((n, n)); amp = 1; tot = 0
    for o in range(octaves):
        s = 4 * 2 ** o
        g = r.random((s, s))
        up = ndimage.zoom(np.pad(g, ((0, 1), (0, 1)), mode="wrap"), (n + n / s) / (s + 1), order=3)[:n, :n]
        acc += up * amp; tot += amp; amp *= 0.5
    acc /= tot
    return (acc - acc.min()) / (acc.max() - acc.min())


# ------------------------------------------------------------------ 1. magic circle (1024, drawn at 2048)
def magic_circle():
    N = 2048; px = 2 / N
    x, y, r, th = grid(N)
    m = np.zeros((N, N))
    # crisp neon rings (radii in uv: 1 = edge)
    for r0, w in [(0.90, 0.010), (0.855, 0.004), (0.70, 0.006), (0.66, 0.003), (0.42, 0.008), (0.36, 0.003), (0.14, 0.004)]:
        m = np.maximum(m, band(r, r0, w, px))
    # tick marks between 0.855 and 0.90
    ticks = (np.abs(((th / (2 * np.pi) * 72) % 1) - 0.5) > 0.44) & (r > 0.865) & (r < 0.89)
    m = np.maximum(m, ticks.astype(float))
    # dashed ring
    dash = band(r, 0.39, 0.004, px) * (((th / (2 * np.pi) * 36) % 1) < 0.6)
    m = np.maximum(m, dash)
    img = Image.fromarray((m * 255).astype(np.uint8)); d = ImageDraw.Draw(img)
    C = N / 2; S = N / 2
    P = lambda rr, a: (C + math.cos(a) * rr * S, C + math.sin(a) * rr * S)
    # compass star (8 points: 4 long, 4 short) between rings, like Astral Shot
    for i in range(8):
        a = i * math.pi / 4 - math.pi / 2
        L = 0.98 if i % 2 == 0 else 0.62
        W = 0.07 if i % 2 == 0 else 0.045
        pts = [P(0.15, a - W * 1.4), P(L, a), P(0.15, a + W * 1.4), P(0.3, a)]
        d.polygon(pts, outline=255, width=7)
    # hexagram in the inner disc
    for k in range(2):
        pts = [P(0.36, math.pi / 2 * 3 + k * math.pi / 3 + j * 2 * math.pi / 3) for j in range(3)]
        d.polygon(pts, outline=255, width=8)
    # rune belt between 0.70 and 0.855 : 16 procedural glyphs on a 3x4 node lattice
    gr = np.random.default_rng(11)
    nglyph = 16
    for g in range(nglyph):
        a0 = g * 2 * math.pi / nglyph
        nodes = [(u, v) for u in (-1, 0, 1) for v in (-1, -0.33, 0.33, 1)]
        def mp(u, v):
            ang = a0 + u * 0.075
            rr = 0.7775 + v * 0.05
            return P(rr, ang)
        strokes = gr.integers(3, 6)
        cur = nodes[gr.integers(len(nodes))]
        for s in range(strokes):
            nxt = nodes[gr.integers(len(nodes))]
            if nxt == cur:
                continue
            d.line([mp(*cur), mp(*nxt)], fill=255, width=9)
            if gr.random() < 0.6:
                cur = nxt
            else:
                cur = nodes[gr.integers(len(nodes))]
        # a dot accent
        u, v = nodes[gr.integers(len(nodes))]
        cx, cy = mp(u, v)
        d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=255)
    # small orbiting dots on 0.66 ring
    for i in range(12):
        cx, cy = P(0.55, i * math.pi / 6 + math.pi / 12)
        d.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], outline=255, width=6)
    m = np.asarray(img).astype(float) / 255
    m = ndimage.zoom(m, 0.5, order=1)  # -> 1024, AA
    g = glow(m, 9, 2.2) * 0.75 + glow(m, 28, 2.5) * 0.35
    # dark-centre feel of Astral Shot: faint inner fill to sit on ground
    _, _, r2, _ = grid(1024)
    fill = (1 - ss(r2, 0.0, 0.92)) * 0.10
    g = np.clip(g + fill, 0, 1) * (1 - ss(r2, 0.95, 1.0))
    # white mask (tint in engine)
    save_white("magic_circle_white.png", np.clip(m + g * (1 - m), 0, 1))
    # pre-coloured: gold glow, white-gold core, red outer rim glow
    tint = np.where((r2 > 0.82)[..., None], RED[None, None], GOLD[None, None]).astype(float)
    tint = ndimage.gaussian_filter(tint, (12, 12, 0))
    a = np.clip(m + g * (1 - m), 0, 1)
    rgb = (GOLD_HI[None, None] * m[..., None] + tint * (g * (1 - m))[..., None]) / np.maximum(a[..., None], 1e-4)
    save_white("magic_circle_gold.png", a, rgb)
    return m


# ------------------------------------------------------------------ 2. thin ring 512
def ring():
    N = 1024; px = 2 / N
    _, _, r, _ = grid(N)
    m = band(r, 0.86, 0.012, px)
    m = ndimage.zoom(m, 0.5, order=1)
    g = glow(m, 6, 2.5) * 0.8 + glow(m, 18, 2.5) * 0.3
    save_white("ring_thin.png", np.clip(m + g * (1 - m), 0, 1))


# ------------------------------------------------------------------ 3. star flare 512
def star():
    N = 512
    x, y, r, th = grid(N)
    core = np.exp(-(r / 0.06) ** 2)
    halo = np.exp(-(r / 0.22) ** 2) * 0.35
    # 4 long spikes (cross) + 4 short diagonals
    def spike(ax, ay, length, width):
        along = np.abs(ax); across = np.abs(ay)
        return np.clip(1 - along / length, 0, 1) ** 2.2 * np.exp(-(across / (width * (1 - np.clip(along / length, 0, 1)) + 0.002)) ** 2)
    s = spike(x, y, 1.0, 0.035) + spike(y, x, 1.0, 0.035)
    c, sn = math.cos(math.pi / 4), math.sin(math.pi / 4)
    u, v = x * c + y * sn, -x * sn + y * c
    s += 0.55 * (spike(u, v, 0.45, 0.03) + spike(v, u, 0.45, 0.03))
    a = np.clip(core + halo + s, 0, 1) * (1 - ss(r, 0.97, 1.0))
    save_white("star_flare.png", a)


# ------------------------------------------------------------------ 4. stylised dust flipbook 8x8 (128px cells, 1024)
def dust_flipbook():
    cell = 128; G = 8; frames = G * G; S = 2  # supersample
    n = cell * S
    x, y, r, th = grid(n)
    noise = fbm(n, 5, seed=3)
    noise2 = fbm(n, 4, seed=9)
    sheet = np.zeros((G * cell, G * cell, 4))
    # puff = union of 5 blobs
    blobs = [(0.0, 0.08, 0.40), (-0.36, 0.22, 0.28), (0.37, 0.20, 0.29), (-0.14, -0.26, 0.29), (0.22, -0.22, 0.26), (-0.42, -0.02, 0.22), (0.45, -0.02, 0.21)]
    for f in range(frames):
        t = f / (frames - 1)
        grow = 0.55 + 0.6 * (1 - (1 - t) ** 3)  # fast start, slow end
        def sdf_at(ox, oy):
            d0 = np.full((n, n), 9.0)
            for bx, by, br in blobs:
                bx2, by2 = bx * grow, (by - 0.12 * t) * grow
                d0 = np.minimum(d0, np.hypot(x + ox - bx2, y + oy - by2) - br * grow)
            return d0 + (noise - 0.5) * 0.18
        sdf = sdf_at(0, 0)
        shape = np.clip(-sdf / (2 / n) + 0.5, 0, 1)
        thr = ss(np.array(t), 0.4, 1.0) * 0.92
        erode = np.clip((noise2 - thr) / 0.04 + 0.5, 0, 1)
        a = shape * erode
        sh = sdf_at(0.10 * grow, 0.10 * grow)  # light from upper-left: lower-right crescent goes dark
        lit = np.clip(-sh / (2 / n) + 0.5, 0, 1)
        tone = 0.68 + 0.32 * lit
        tone = tone * (1 - 0.15 * t)
        rgb = np.repeat(tone[..., None], 3, 2)
        img = np.dstack([rgb, a])
        img = img.reshape(cell, S, cell, S, 4).mean((1, 3))
        gx0, gy0 = (f % G) * cell, (f // G) * cell
        sheet[gy0:gy0 + cell, gx0:gx0 + cell] = img
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(T, "dust_flipbook_8x8.png"), optimize=True)


# ------------------------------------------------------------------ 5. shockwave flipbook 4x4 (256 cells, 1024)
def shock_flipbook():
    cell = 256; G = 4; frames = 16; S = 2
    n = cell * S; px = 2 / n
    x, y, r, th = grid(n)
    nz = fbm(n, 4, seed=21)
    # angular noise for breakup
    ang = (th + np.pi) / (2 * np.pi)
    streak = fbm(n, 3, seed=5)
    sheet = np.zeros((G * cell, G * cell, 4))
    for f in range(frames):
        t = f / (frames - 1)
        e = 1 - (1 - t) ** 3
        R = 0.12 + 0.82 * e
        w = 0.07 * (1 - t) ** 1.4 + 0.006
        front = np.clip((w - np.abs(r - R)) / px + 0.5, 0, 1)
        trail = np.clip((R - r) / 0.25, 0, 1) * (r < R) * np.exp(-((R - r) / (0.12 + 0.1 * t)) ** 2) * 0.55
        brk = np.clip((nz - (t ** 1.5) * 0.9) / 0.05 + 0.5, 0, 1)
        a = np.clip(front + trail, 0, 1) * brk * (1 - ss(r, 0.97, 1.0))
        a *= (1 - ss(np.array(t), 0.7, 1.0) * 0.6)
        tone = np.clip(front * 1.0 + (1 - front) * 0.78, 0, 1)
        img = np.dstack([np.repeat(tone[..., None], 3, 2), a])
        img = img.reshape(cell, S, cell, S, 4).mean((1, 3))
        gx0, gy0 = (f % G) * cell, (f // G) * cell
        sheet[gy0:gy0 + cell, gx0:gx0 + cell] = img
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(T, "shockwave_flipbook_4x4.png"), optimize=True)


# ------------------------------------------------------------------ 6. beam 256x1024 (vertically tileable)
def beam():
    W, H = 256, 1024
    u = (np.arange(W) + 0.5) / W * 2 - 1
    core = np.exp(-(u / 0.12) ** 2)
    body = np.exp(-(u / 0.42) ** 2) * 0.55
    edge = 1 - ss(np.abs(u), 0.8, 1.0)
    base = np.clip(core + body, 0, 1) * edge
    # vertical streaks: tileable in v by using periodic 1D noise on u and periodic v
    rr = np.random.default_rng(4)
    v = np.arange(H) / H
    streaks = np.zeros((H, W))
    for i in range(26):
        cx = rr.uniform(-0.6, 0.6); wd = rr.uniform(0.01, 0.04)
        ph = rr.uniform(0, 1); ln = rr.uniform(0.15, 0.5); fq = rr.integers(1, 3)
        prof = np.exp(-((u - cx) / wd) ** 2)
        tv = ((v * fq + ph) % 1)
        mod = np.clip(1 - np.abs(tv - 0.5) / (ln / 2), 0, 1) ** 1.5
        streaks += mod[:, None] * prof[None, :] * rr.uniform(0.3, 0.8)
    a = np.clip(base[None, :] * (0.8 + 0.2 * np.clip(streaks, 0, 1)) + streaks * 0.35 * edge[None, :], 0, 1)
    tone = np.clip(0.85 + core[None, :] * 0.15 + streaks * 0.1, 0, 1)
    rgb = np.repeat(np.broadcast_to(tone, (H, W))[..., None], 3, 2)
    save_white("beam_soft.png", a, rgb)
    # pre-coloured gold w/ white core
    tint = GOLD[None, None] * (1 - core[None, :, None]) + np.ones(3)[None, None] * core[None, :, None]
    save_white("beam_gold.png", a, np.broadcast_to(tint, (H, W, 3)))


# ------------------------------------------------------------------ 7. wind swirl strip 1024x256 (tileable in u, for vortex mesh UV scroll)
def wind():
    W, H = 1024, 256
    uu = np.arange(W) / W; vv = (np.arange(H) + 0.5) / H
    rr = np.random.default_rng(12)
    a = np.zeros((H, W))
    for i in range(34):
        v0 = rr.uniform(0.12, 0.88); wd = rr.uniform(0.008, 0.03)
        ph = rr.uniform(0, 1); ln = rr.uniform(0.2, 0.6); slope = rr.uniform(-0.12, 0.12)
        tu = (uu - ph) % 1
        q = np.clip(tu / ln, 0, 1)
        live = tu < ln
        width = wd * np.clip(1 - q, 0, 1) ** 0.8 * np.clip(q / 0.04, 0, 1) ** 0.5  # pointed head, tapered tail
        bright = np.where(live, (1 - q) ** 0.5, 0)
        vc = v0 + slope * np.sin(q * np.pi) * 0.5
        prof = np.clip((width[None, :] - np.abs(vv[:, None] - vc[None, :])) / 0.003 + 0.5, 0, 1)
        a = np.maximum(a, prof * bright[None, :] * rr.uniform(0.55, 1.0))
    fade = ss(vv, 0.0, 0.2) * (1 - ss(vv, 0.8, 1.0))
    a = a * fade[:, None]
    save_white("wind_swirl.png", a)


def pillar_streaks():
    W, H = 512, 512
    uu = (np.arange(W) + 0.5) / W; vv = np.arange(H) / H
    rr = np.random.default_rng(31); a = np.zeros((H, W))
    for i in range(22):
        u0 = rr.uniform(0, 1); wd = rr.uniform(0.004, 0.018); ph = rr.uniform(0, 1); ln = rr.uniform(0.25, 0.7)
        tv = (vv - ph) % 1; q = np.clip(tv / ln, 0, 1)
        width = wd * np.clip(1 - q, 0, 1) ** 0.7 * np.clip(q / 0.05, 0, 1) ** 0.5
        du = np.abs(((uu[None, :] - u0) + 0.5) % 1 - 0.5)
        prof = np.clip((width[:, None] - du) / 0.002 + 0.5, 0, 1)
        a = np.maximum(a, prof * np.where(tv < ln, (1 - q) ** 0.4, 0)[:, None] * rr.uniform(0.5, 1))
    g = ndimage.gaussian_filter(a, (0, 3), mode="wrap") * 0.6
    save_white("pillar_streaks.png", np.clip(a + g, 0, 1))


pillar_streaks(); magic_circle(); ring(); star(); dust_flipbook(); shock_flipbook(); beam(); wind()
print("ok", os.listdir(T))
