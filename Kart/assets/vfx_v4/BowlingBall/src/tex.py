import numpy as np, math, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
SS = 2  # supersample


def grid(w, h=None):
    h = h or w
    y, x = np.mgrid[0:h * SS, 0:w * SS].astype(np.float32)
    x = (x + 0.5) / (w * SS) * 2 - 1
    y = (y + 0.5) / (h * SS) * 2 - 1
    return x, y * (h / w)


def down(a, w, h=None):
    h = h or w
    return a.reshape(h, SS, w, SS).mean(axis=(1, 3))


def save_grey(name, alpha, lum=None, w=None, h=None):
    """white/grey tintable texture: RGB = lum, A = alpha"""
    a = np.clip(alpha, 0, 1)
    l = np.ones_like(a) if lum is None else np.clip(lum, 0, 1)
    img = np.dstack([l, l, l, a])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))


def save_rgba(name, rgba):
    Image.fromarray((np.clip(rgba, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def fbm(shape, scale, oct=4, seed=0, wrapx=False):
    r = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp, tot = 1.0, 0.0
    for o in range(oct):
        s = scale * (2 ** o)
        n = r.random((int(shape[0] / s) + 3, int(shape[1] / s) + 3)).astype(np.float32)
        if wrapx:
            n[:, -3:] = n[:, :3]
        yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
        out += amp * map_coordinates(n, [yy / s, xx / s], order=3, mode="wrap" if wrapx else "nearest")
        tot += amp
        amp *= 0.5
    out /= tot
    return (out - out.min()) / (out.max() - out.min() + 1e-6)


# 1. thin crisp ring ---------------------------------------------------------
def ring_thin():
    W = 512
    x, y = grid(W)
    r = np.hypot(x, y)
    d = np.abs(r - 0.86)
    core = 1 - smooth(0.018, 0.026, d)
    glow = np.exp(-d / 0.05) * 0.55
    a = np.maximum(core, glow) * (1 - smooth(0.97, 1.0, r))
    lum = 0.75 + 0.25 * core
    save_grey("ring_thin.png", down(a, W), down(lum, W))


# 2. magic/compass ring (double ring + ticks + 4 diamonds) ---------------------
def ring_magic():
    W = 512
    x, y = grid(W)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    a = np.zeros_like(r)
    for rad, wd in ((0.90, 0.016), (0.80, 0.008), (0.56, 0.010)):
        a = np.maximum(a, 1 - smooth(wd, wd + 0.008, np.abs(r - rad)))
    # dashes between 0.80 and 0.90
    tick = (np.abs(((th / (2 * np.pi) * 48) % 1) - 0.5) < 0.12) & (r > 0.825) & (r < 0.875)
    a = np.maximum(a, tick.astype(np.float32))
    # 4 diamonds on outer ring + small 8 dots on inner
    for k in range(4):
        ang = k * np.pi / 2
        cx, cy = 0.90 * math.cos(ang), 0.90 * math.sin(ang)
        dd = np.abs(x - cx) + np.abs(y - cy)
        a = np.maximum(a, 1 - smooth(0.05, 0.058, dd))
    for k in range(8):
        ang = k * np.pi / 4 + np.pi / 8
        cx, cy = 0.68 * math.cos(ang), 0.68 * math.sin(ang)
        a = np.maximum(a, 1 - smooth(0.018, 0.026, np.hypot(x - cx, y - cy)))
    glow = gaussian_filter(a, 10 * SS) * 1.4
    A = np.clip(np.maximum(a, glow * 0.6), 0, 1) * (1 - smooth(0.98, 1.0, r))
    save_grey("ring_magic.png", down(A, W), down(0.7 + 0.3 * a, W))


# 3. slash / crescent arc ------------------------------------------------------
def slash_arc():
    W = 512
    x, y = grid(W)
    r = np.hypot(x, y)
    th = np.arctan2(-y, x)  # 0 = right
    span = np.deg2rad(115)
    t = (th + span) / (2 * span)  # 0..1 along arc
    inside = (t > 0) & (t < 1)
    tt = np.clip(t, 0, 1)
    wmax = 0.16
    w = wmax * np.sin(np.pi * tt) ** 0.9 * (0.55 + 0.45 * tt)  # thicker at lead end
    r0 = 0.80
    # crescent: hard outer edge at r0, inner edge at r0-w
    outer = 1 - smooth(r0 - 0.004, r0 + 0.004, r)
    inner = smooth(r0 - w - 0.01, r0 - w + 0.05, r)
    m = outer * inner * inside
    # bright rim at outer edge, softer toward inside, brighter toward lead end
    rim = np.exp(-np.abs(r0 - r) / 0.025)
    lum = np.clip(0.55 + 0.45 * rim, 0, 1)
    a = m * (0.45 + 0.55 * rim) * (0.35 + 0.65 * tt)
    save_grey("slash_arc.png", down(a, W), down(lum, W))


# 4. star flare (4+4 points, long lens lines) ---------------------------------
def star_flare():
    W = 512
    x, y = grid(W)
    ax, ay = np.abs(x), np.abs(y)
    astro = (ax ** (2 / 3) + ay ** (2 / 3))
    big = 1 - smooth(0.62, 0.66, astro)  # crisp 4-point star, r ~0.53
    rx, ry = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
    small = (1 - smooth(0.34, 0.38, np.abs(rx) ** (2 / 3) + np.abs(ry) ** (2 / 3))) * 0.6
    lines = np.exp(-ay / 0.006) * (1 - smooth(0.2, 1.0, ax)) + np.exp(-ax / 0.006) * (1 - smooth(0.2, 1.0, ay))
    r = np.hypot(x, y)
    glow = np.exp(-r / 0.12) * 0.7
    core = 1 - smooth(0.05, 0.08, r)
    a = np.clip(np.maximum.reduce([big, small, lines * 0.9, glow, core]), 0, 1)
    lum = np.clip(0.8 + 0.2 * (big + core), 0, 1)
    save_grey("star_flare.png", down(a, W), down(lum, W))


# 5. white-hot core flash with anime rays -------------------------------------
def core_flash():
    W = 512
    x, y = grid(W)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    core = 1 - smooth(0.16, 0.20, r)
    glow = np.exp(-r / 0.18)
    rays = np.zeros_like(r)
    for k in range(14):
        a0 = rng.uniform(-np.pi, np.pi)
        wdt = rng.uniform(0.02, 0.06)
        ln = rng.uniform(0.55, 0.95)
        dth = np.angle(np.exp(1j * (th - a0)))
        rays = np.maximum(rays, (1 - smooth(0, wdt * (1 - r / ln), np.abs(dth))) * (r < ln) * (1 - r / ln))
    a = np.clip(np.maximum.reduce([core, glow * 0.9, rays * 0.8]), 0, 1) * (1 - smooth(0.95, 1, r))
    save_grey("core_flash.png", down(a, W), down(np.ones_like(a), W))


# 6. chromatic shards 2x2 (pre-coloured) --------------------------------------
def shard_poly(cell, seed):
    r = np.random.default_rng(seed)
    cx = cell / 2
    L = cell * r.uniform(0.40, 0.46)
    Wd = cell * r.uniform(0.11, 0.17)
    k = r.uniform(-0.25, 0.25)
    pts = [(cx + k * L * 0.3, cx - L), (cx + Wd, cx + r.uniform(-0.2, 0.1) * L),
           (cx + Wd * 0.3 + k * L * 0.2, cx + L), (cx - Wd * 0.9, cx + r.uniform(-0.1, 0.3) * L)]
    return pts


def shards():
    C = 512
    sheet = np.zeros((C * 2, C * 2, 4), np.float32)
    for i in range(4):
        big = C * SS
        pts = [(px * SS, py * SS) for px, py in shard_poly(C, 100 + i)]
        chans = []
        for off in (-6, 0, 6):  # chromatic split (px at final res)
            im = Image.new("L", (big, big), 0)
            ImageDraw.Draw(im).polygon([(px + off * SS, py - off * SS * 0.5) for px, py in pts], fill=255)
            chans.append(np.asarray(im, np.float32) / 255)
        base = Image.new("L", (big, big), 0)
        ImageDraw.Draw(base).polygon(pts, fill=255)
        m = np.asarray(base, np.float32) / 255
        # facet: one half brighter (two-tone crystal)
        yy, xx = np.mgrid[0:big, 0:big].astype(np.float32)
        (x0, y0), (x2, y2) = pts[0], pts[2]
        side = ((x2 - x0) * (yy - y0) - (y2 - y0) * (xx - x0)) > 0
        tone = np.where(side, 1.0, 0.78)
        # rainbow thin-film along length
        hue = (yy / big * 1.6 + i * 0.25) % 1
        rr = 0.5 + 0.5 * np.cos(2 * np.pi * (hue + 0.0))
        gg = 0.5 + 0.5 * np.cos(2 * np.pi * (hue + 0.33))
        bb = 0.5 + 0.5 * np.cos(2 * np.pi * (hue + 0.67))
        film = 0.35
        R = np.maximum(chans[0], m) * (tone * (1 - film) + film * rr)
        G = np.maximum(chans[1], m) * (tone * (1 - film) + film * gg)
        B = np.maximum(chans[2], m) * (tone * (1 - film) + film * bb)
        # fringes: where only one channel present -> saturated colour
        R = np.where(m > 0.5, R, chans[0] * 1.0)
        G = np.where(m > 0.5, G, chans[1] * 0.9)
        B = np.where(m > 0.5, B, chans[2] * 1.0)
        A = np.clip(np.maximum.reduce([chans[0], chans[1], chans[2]]) * 0.9 + m * 0.1, 0, 1)
        edge = np.clip(gaussian_filter(m, 1.2 * SS) * (1 - m) * 4, 0, 1)  # white hot edge glow
        R, G, B = [np.clip(c + edge, 0, 1) for c in (R, G, B)]
        A = np.clip(A + edge * 0.8, 0, 1)
        cellimg = np.dstack([down(c, C) for c in (R, G, B, A)])
        oy, ox = (i // 2) * C, (i % 2) * C
        sheet[oy:oy + C, ox:ox + C] = cellimg
    save_rgba("shard_chromatic_2x2.png", sheet)


# 7. stylised smoke flipbook 4x4 ---------------------------------------------
def smoke():
    C, N = 256, 4
    W = C * SS
    sheet = np.zeros((C * N, C * N, 4), np.float32)
    nz = fbm((W, W), 18 * SS, 4, seed=3)
    blobs = [(rng.uniform(-0.35, 0.35), rng.uniform(-0.3, 0.3), rng.uniform(0.26, 0.42)) for _ in range(8)]
    y, x = np.mgrid[0:W, 0:W].astype(np.float32)
    x = (x + 0.5) / W * 2 - 1
    y = (y + 0.5) / W * 2 - 1
    x, y = x * 0.62, y * 0.62
    for f in range(N * N):
        t = f / (N * N - 1)
        grow = 0.55 + 0.45 * (1 - (1 - t) ** 2)
        field = np.full_like(x, -1.0)
        light = np.full_like(x, -1.0)
        for (bx, by, br) in blobs:
            bx2, by2 = bx * (0.7 + 0.6 * t), by * (0.7 + 0.6 * t) - 0.12 * t
            R = br * grow
            d = np.hypot(x - bx2, y - by2) / R
            field = np.maximum(field, 1 - d)
            # highlight: offset toward upper-left
            dl = np.hypot(x - bx2 + 0.28 * R, y - by2 + 0.32 * R) / R
            light = np.maximum(light, 1 - dl * 1.15)
        n2 = np.roll(nz, (f * 7 * SS, f * 5 * SS), axis=(0, 1))
        thresh = 0.02 + 0.85 * t ** 1.6  # erosion over life
        body = smooth(thresh, thresh + 0.03, field + (n2 - 0.5) * 0.35 * (0.3 + t))
        lit = smooth(0.0, 0.03, light + (n2 - 0.5) * 0.15)
        lum = 0.62 + 0.38 * lit  # two tones, hard edge
        a = body * (1 - 0.35 * t)
        cell = np.dstack([down(lum, C)] * 3 + [down(a, C)])
        oy, ox = (f // N) * C, (f % N) * C
        sheet[oy:oy + C, ox:ox + C] = cell
    save_rgba("smoke_stylised_4x4.png", sheet)


# 8. shockwave flipbook 8x8 ----------------------------------------------------
def shockwave():
    C, N = 128, 8
    W = C * SS
    sheet = np.zeros((C * N, C * N, 4), np.float32)
    y, x = np.mgrid[0:W, 0:W].astype(np.float32)
    x = (x + 0.5) / W * 2 - 1
    y = (y + 0.5) / W * 2 - 1
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    ang = (th + np.pi) / (2 * np.pi)
    an = fbm((8, 256), 1.0, 3, seed=11, wrapx=True)[4]  # angular noise 256
    angn = an[(ang * 255).astype(int) % 256]
    for f in range(N * N):
        t = f / (N * N - 1)
        e = 1 - (1 - t) ** 3  # fast start, slow tail
        R = 0.12 + 0.83 * e
        wdt = 0.22 * (1 - t) ** 1.3 + 0.012
        d = r - R
        band = (1 - smooth(-wdt, -wdt + 0.02, -d)) if False else None
        ring = smooth(-wdt, -wdt * 0.6, d) * (1 - smooth(-0.004, 0.006, d))  # hard outer edge, soft inner
        fill = (1 - smooth(R - wdt - 0.15, R - wdt, r)) * 0  # no fill
        erode = smooth(t * 1.05 - 0.05, t * 1.05, angn * 0.6 + 0.4 * (1 - smooth(0, 1, t)) + 0.2)
        a = ring * (0.5 + 0.5 * smooth(-0.03, 0, d)) * (erode if t > 0.25 else 1) * (1 - smooth(0.85, 1, t))
        lum = 0.75 + 0.25 * smooth(-0.03, 0, d)
        cell = np.dstack([down(lum, C)] * 3 + [down(a, C)])
        oy, ox = (f // N) * C, (f % N) * C
        sheet[oy:oy + C, ox:ox + C] = cell
    save_rgba("shockwave_8x8.png", sheet)


# 9. wind/swirl streak strip (tileable in U) ---------------------------------
def trail_swirl():
    Wd, H = 512, 128
    Wss, Hss = Wd * SS, H * SS
    yy, xx = np.mgrid[0:Hss, 0:Wss].astype(np.float32)
    u = xx / Wss
    v = yy / Hss
    a = np.zeros_like(u)
    r = np.random.default_rng(21)
    for k in range(9):
        c = r.uniform(0.2, 0.8)
        amp = r.uniform(0.02, 0.08)
        fr = r.integers(1, 3)
        ph = r.uniform(0, 2 * np.pi)
        wdt = r.uniform(0.015, 0.05)
        centre = c + amp * np.sin(2 * np.pi * fr * u + ph)
        seg = 0.5 + 0.5 * np.sin(2 * np.pi * r.integers(1, 4) * u + r.uniform(0, 6.28))
        seg = smooth(0.35, 0.6, seg)
        line = 1 - smooth(wdt * 0.6, wdt, np.abs(v - centre))
        a = np.maximum(a, line * seg * r.uniform(0.55, 1.0))
    edge = smooth(0.0, 0.12, v) * smooth(0.0, 0.12, 1 - v)
    a *= edge
    save_grey("trail_swirl.png", down(a, Wd, H), None)


# 10. spark streak --------------------------------------------------------------
def spark_streak():
    Wd, H = 256, 64
    x, y = grid(Wd, H)
    # tapered: head at right
    t = (x + 1) / 2
    wdt = 0.02 + 0.10 * t ** 2
    core = 1 - smooth(wdt * 0.5, wdt, np.abs(y))
    a = core * smooth(0.0, 0.6, t) * (1 - smooth(0.93, 1.0, t))
    save_grey("spark_streak.png", down(a, Wd, H), None)


# 11. impact ground decal (cracks + ring) -------------------------------------
def impact_decal():
    W = 512
    x, y = grid(W)
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    a = np.zeros_like(r)
    rr = np.random.default_rng(5)
    for k in range(11):
        a0 = rr.uniform(-np.pi, np.pi)
        ln = rr.uniform(0.5, 0.95)
        jag = np.cumsum(rr.normal(0, 0.06, 64))
        idx = np.clip((r / ln * 63).astype(int), 0, 63)
        dth = np.angle(np.exp(1j * (th - a0 - jag[idx] * 0.25)))
        wdt = 0.012 * (1 - r / ln) / np.maximum(r, 0.05)
        a = np.maximum(a, (np.abs(dth) < wdt) * (r < ln) * (r > 0.12))
    ring = 1 - smooth(0.01, 0.02, np.abs(r - 0.32))
    centre = (1 - smooth(0.12, 0.2, r)) * 0.6
    A = np.clip(np.maximum.reduce([a, ring * 0.8, centre]), 0, 1)
    glow = gaussian_filter(A, 6 * SS)
    A = np.clip(np.maximum(A, glow * 0.8), 0, 1) * (1 - smooth(0.9, 1, r))
    save_grey("impact_decal.png", down(A, W), down(0.6 + 0.4 * (A > 0.9), W))


# 12. STRIKE! word (pre-coloured) --------------------------------------------
def strike_word():
    Wd, H = 1024, 320
    S = 2
    big = (Wd * S, H * S)
    font = ImageFont.truetype("/usr/share/fonts/opentype/inter/InterDisplay-BlackItalic.otf", 230 * S)
    txt = "STRIKE!"
    mask = Image.new("L", big, 0)
    d = ImageDraw.Draw(mask)
    bb = d.textbbox((0, 0), txt, font=font)
    tx = (big[0] - (bb[2] - bb[0])) / 2 - bb[0]
    ty = (big[1] - (bb[3] - bb[1])) / 2 - bb[1]
    d.text((tx, ty), txt, font=font, fill=255)
    m = np.asarray(mask, np.float32) / 255
    stroke = np.asarray(mask.filter(ImageFilter.MaxFilter(1 + 2 * 14 * S // 2 * 2 + 1 if False else 29 * S // 2 * 2 + 1)), np.float32) / 255
    outer = np.asarray(mask.filter(ImageFilter.MaxFilter(45 * S // 2 * 2 + 1)), np.float32) / 255
    glow = gaussian_filter(outer, 14 * S)
    yy = np.mgrid[0:big[1], 0:big[0]][0].astype(np.float32)
    ys = np.where(m.any(axis=1))[0]
    v = np.clip((yy - ys.min()) / (ys.max() - ys.min()), 0, 1)
    # gold gradient: white top -> gold -> deep orange bottom, hard band (anime 3 tones)
    c_top = np.array([1.0, 0.98, 0.85]); c_mid = np.array([1.0, 0.82, 0.18]); c_bot = np.array([1.0, 0.52, 0.08])
    band = np.where(v < 0.38, 0, np.where(v < 0.72, 1, 2))
    fill = np.choose(band[..., None].repeat(3, -1), [np.broadcast_to(c, m.shape + (3,)) for c in (c_top, c_mid, c_bot)])
    violet = np.array([0.22, 0.08, 0.48])
    halo = np.array([0.75, 0.55, 1.0])
    rgb = np.zeros(m.shape + (3,), np.float32)
    A = np.zeros(m.shape, np.float32)
    rgb += halo * glow[..., None]; A = np.maximum(A, glow * 0.85)
    rgb = np.where(outer[..., None] > 0.5, np.array([1, 1, 1.0]), rgb); A = np.maximum(A, outer)
    rgb = np.where(stroke[..., None] > 0.5, violet, rgb)
    rgb = np.where(m[..., None] > 0.5, fill, rgb)
    # speed lines behind
    rr = np.random.default_rng(9)
    for k in range(10):
        yc = rr.uniform(0.15, 0.85) * big[1]
        x0, x1 = rr.uniform(0, 0.25) * big[0], rr.uniform(0.75, 1) * big[0]
        th = rr.uniform(2, 6) * S
        xx = np.arange(big[0])
        prof = ((xx > x0) & (xx < x1)) * np.sin(np.clip((xx - x0) / (x1 - x0), 0, 1) * np.pi)
        ln = (np.abs(yy - yc) < th) * prof[None, :]
        add = ln * (A < 0.3)
        rgb = rgb + add[..., None] * 1.0
        A = np.maximum(A, add * 0.7)
    out = np.dstack([np.clip(rgb, 0, 1), np.clip(A, 0, 1)])
    out = out.reshape(H, S, Wd, S, 4).mean(axis=(1, 3))
    save_rgba("strike_word.png", out)


for fn in [globals()[n] for n in sys.argv[2:]]:
    fn(); print("ok", fn.__name__)
