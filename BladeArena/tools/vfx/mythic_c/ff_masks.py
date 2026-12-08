# vfx-mythicC: маски ForceField (яркость = проявление узора). numpy+PIL. python ff_masks.py <out>
import sys, numpy as np, math
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]; N = 256; rng = np.random.default_rng(5)
def save(a, name):
    a = np.clip(a, 0, 1); Image.fromarray((np.stack([a, a * 0.8, a * 0.8], -1) * 255).astype(np.uint8)).save(f"{out}/{name}.png")
def heart(d, cx, cy, s, fill):
    pts = []
    for i in range(48):
        t = i / 48 * 2 * math.pi; x = 16 * math.sin(t) ** 3; y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x / 17 * s, cy - y / 17 * s))
    d.polygon(pts, fill=fill)
def tiled(draw_fn, blur):
    im = Image.new("L", (N * 3, N * 3), 0); d = ImageDraw.Draw(im); draw_fn(d)
    big = np.array(im.filter(ImageFilter.GaussianBlur(blur))) / 255.0
    acc = np.zeros((N, N))
    for i in range(3):
        for j in range(3): acc = np.maximum(acc, big[i * N:(i + 1) * N, j * N:(j + 1) * N])
    return acc
pts = rng.random((14, 2)) * N
def hearts(d):
    for k, (x, y) in enumerate(pts):
        s = 18 + 14 * (k % 3)
        for ox in range(3):
            for oy in range(3): heart(d, x + ox * N, y + oy * N, s, 255)
h = tiled(hearts, 2); save(0.12 + 0.88 * h, "ff_hearts")
def bubbles(d):
    for k, (x, y) in enumerate(rng.random((22, 2)) * N):
        r = 8 + 20 * rng.random()
        for ox in range(3):
            for oy in range(3): d.ellipse((x + ox * N - r, y + oy * N - r, x + ox * N + r, y + oy * N + r), outline=255, width=4)
b = tiled(bubbles, 1.5); save(0.15 + 0.85 * b, "ff_bubbles")
def petals(d):
    for k, (x, y) in enumerate(rng.random((18, 2)) * N):
        a = rng.random() * math.pi; L = 16 + 10 * rng.random(); W = L * 0.55
        poly = [(x + L * math.cos(a) * math.cos(t) - W * math.sin(a) * math.sin(t) * abs(math.sin(t)) ** 0.3,
                 y + L * math.sin(a) * math.cos(t) + W * math.cos(a) * math.sin(t) * abs(math.sin(t)) ** 0.3) for t in np.linspace(0, 2 * math.pi, 30)]
        for ox in range(3):
            for oy in range(3): d.polygon([(px + ox * N, py + oy * N) for px, py in poly], fill=255)
p = tiled(petals, 2); save(0.12 + 0.88 * p, "ff_petals")
yy, xx = np.mgrid[0:N, 0:N] / N
st = (np.sin((xx + yy) * 2 * math.pi * 4) > 0.2).astype(float)
st = np.array(Image.fromarray((st * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))) / 255.0
save(0.15 + 0.85 * st, "ff_stripes")
