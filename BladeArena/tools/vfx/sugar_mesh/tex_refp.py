# Sugar Rush round 2: textures for the "smoky particles" recipe (Embossed Flowers ref). White/grey, colour comes from ParticleEmitter.Color.
import numpy as np, os
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out"); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(21)
S = 256
yy, xx = np.mgrid[0:S, 0:S] / S
def fbm(h, w, oct=4, s=4):
    out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(oct):
        g = rng.random((s * 2 ** o + 1, s * 2 ** o + 1))
        ys = np.linspace(0, s * 2 ** o, h, endpoint=False); xs = np.linspace(0, s * 2 ** o, w, endpoint=False)
        y0 = ys.astype(int); x0 = xs.astype(int); fy = (ys - y0)[:, None]; fx = (xs - x0)[None, :]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        a = g[y0][:, x0]; b = g[y0][:, x0 + 1]; c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x0 + 1]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy); tot += amp; amp *= 0.5
    return out / tot
def wisp(seed):
    # curly smoke wisp: a curved band (S-curve) eroded by noise, soft edges + a few embedded dust dots
    r = np.random.default_rng(seed)
    n = fbm(S, S, 4, 3); n = (n - n.min()) / (n.max() - n.min())
    ph = r.uniform(0, 6.28); amp = r.uniform(0.12, 0.2)
    cx = 0.5 + amp * np.sin(yy * 6.0 + ph) + 0.06 * (n - 0.5)
    d = np.abs(xx - cx)
    w = 0.09 * np.sin(np.pi * np.clip(yy, 0, 1)) ** 0.7 + 0.01
    band = np.clip(1 - d / w, 0, 1) ** 1.4
    a = band * np.clip((n - 0.3) / 0.45, 0, 1)
    a *= np.clip(np.minimum(yy, 1 - yy) / 0.2, 0, 1)
    # inner brighter curl line
    core = np.clip(1 - d / (w * 0.35), 0, 1) ** 2 * 0.5
    a = np.clip(a + core * a, 0, 1)
    img = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2))
    a = np.array(img) / 255.0
    for _ in range(14):
        cy, cx2, rr = r.uniform(0.15, 0.85), r.uniform(0.25, 0.75), r.uniform(0.006, 0.013)
        a = np.maximum(a, np.clip(1 - np.hypot(xx - cx2, yy - cy) / rr, 0, 1) ** 1.5)
    return a
def dust(seed):
    # glitter-dust cloud: 50-80 tiny dots, denser in the middle, faint haze underneath
    r = np.random.default_rng(seed)
    a = np.zeros((S, S))
    hz = np.clip(1 - np.hypot(xx - 0.5, yy - 0.5) / 0.48, 0, 1) ** 2 * 0.18
    n = fbm(S, S, 3, 4); hz *= (0.5 + n)
    a += hz
    for _ in range(r.integers(28, 42)):
        rr = abs(r.normal(0, 0.2)); th = r.uniform(0, 6.28)
        cx, cy = 0.5 + rr * np.cos(th), 0.5 + rr * np.sin(th)
        rad = r.choice([0.012, 0.017, 0.024, 0.034], p=[0.45, 0.3, 0.17, 0.08])
        a = np.maximum(a, np.clip(1 - np.hypot(xx - cx, yy - cy) / rad, 0, 1) ** 1.2 * r.uniform(0.6, 1))
    return np.clip(a * np.clip(1 - np.hypot(xx - 0.5, yy - 0.5) / 0.5, 0, 1) ** 0.3, 0, 1)
def star4(seed):
    # 4-point glint with soft halo (anime twinkle)
    r = np.random.default_rng(seed)
    dx, dy = np.abs(xx - 0.5), np.abs(yy - 0.5)
    ray = np.clip(1 - (dx * dy) ** 0.5 / 0.035, 0, 1) * np.clip(1 - (dx + dy) / 0.48, 0, 1) ** 1.2
    halo = np.clip(1 - np.hypot(dx, dy) / 0.22, 0, 1) ** 2 * 0.45
    core = np.clip(1 - np.hypot(dx, dy) / 0.05, 0, 1)
    return np.clip(ray + halo + core, 0, 1)
def atlas(fn, tiles):
    A = np.zeros((S * 2, S * 2))
    for i, t in enumerate(tiles): A[(i // 2) * S:(i // 2 + 1) * S, (i % 2) * S:(i % 2 + 1) * S] = t
    rgba = np.stack([np.ones_like(A), np.ones_like(A), np.ones_like(A), A], -1)
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, fn))
atlas("sr2_wisp.png", [wisp(s) for s in (1, 2, 3, 4)])
atlas("sr2_dust.png", [dust(s) for s in (5, 6, 7, 8)])
Image.fromarray((np.stack([np.ones((S, S))] * 3 + [star4(0)], -1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "sr2_star4.png"))
print(os.listdir(OUT))
