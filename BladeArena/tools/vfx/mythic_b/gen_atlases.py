# vfx-mythicB: тематические атласы 2x2 (512 px, ячейка 256) для Mythic-скинов Hunter/Kunai + маски ForceField.
# Аниме-стиль: плоская заливка 2 тона, тёмный контур, белый блик, мягкий ореол. Запуск: python gen_atlases.py <out_dir>
import sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
S = 1024  # ячейка при отрисовке (x4), итог 256
def C(x, y): return (x * S, y * S)
def blank(): return Image.new("L", (S, S), 0)
def poly(pts, img=None):
    img = img or blank(); ImageDraw.Draw(img).polygon([C(*p) for p in pts], fill=255); return img
def ell(cx, cy, rx, ry, img=None, rot=0):
    img = img or blank()
    if rot == 0: ImageDraw.Draw(img).ellipse([C(cx - rx, cy - ry), C(cx + rx, cy + ry)], fill=255); return img
    pts = [(cx + rx * math.cos(t) * math.cos(rot) - ry * math.sin(t) * math.sin(rot), cy + rx * math.cos(t) * math.sin(rot) + ry * math.sin(t) * math.cos(rot)) for t in np.linspace(0, 2 * math.pi, 64)]
    return poly(pts, img)
def line(pts, w, img=None):
    img = img or blank(); ImageDraw.Draw(img).line([C(*p) for p in pts], fill=255, width=int(w * S), joint="curve")
    for p in (pts[0], pts[-1]): ImageDraw.Draw(img).ellipse([C(p[0] - w / 2, p[1] - w / 2), C(p[0] + w / 2, p[1] + w / 2)], fill=255)
    return img
def U(*ms):
    o = ms[0]
    for m in ms[1:]: o = ImageChops.lighter(o, m)
    return o
def SUB(a, b): return ImageChops.subtract(a, b)
def AND(a, b): return ImageChops.multiply(a, b)
def shift(m, dx, dy): return ImageChops.offset(m, int(dx * S), int(dy * S))
def dil(m, px): return m.filter(ImageFilter.BoxBlur(px)).point(lambda v: 255 if v > 8 else int(v * 30)) if px > 0 else m
def layer(base, mask, col, a=1.0):
    c = Image.new("RGBA", (S, S), col + (0,)); c.putalpha(mask.point(lambda v: int(v * a)))
    return Image.alpha_composite(base, c)
def toon(mask, fill, shade, outline=(25, 12, 30), ow=14, sh=(0.035, 0.035), hl=None, glow=None, ga=0.55, base=None):
    """контур + заливка + тень по смещённой маске + блик + ореол"""
    im = base or Image.new("RGBA", (S, S), (0, 0, 0, 0))
    if glow: im = layer(im, dil(mask, 30).filter(ImageFilter.GaussianBlur(40)), glow, ga)
    im = layer(im, dil(mask, ow), outline)
    im = layer(im, mask, fill)
    im = layer(im, SUB(mask, shift(mask, -sh[0], -sh[1])), shade)
    if hl: im = layer(im, AND(hl, mask), (255, 255, 255), 0.9)
    return im
def drop(cx, cy, r, h):  # капля: круг + острый верх
    m = ell(cx, cy, r, r); return poly([(cx - r * 0.93, cy - r * 0.35), (cx, cy - h), (cx + r * 0.93, cy - r * 0.35)], m)
def bat(cx, cy, w, h):
    pts = [(-0.08, -0.12), (-0.1, -0.24), (-0.04, -0.14), (0.04, -0.14), (0.1, -0.24), (0.08, -0.12), (0.2, -0.16), (0.36, -0.26), (0.5, -0.12),
           (0.42, -0.06), (0.36, 0.08), (0.28, 0.0), (0.2, 0.1), (0.12, 0.02), (0.05, 0.16), (0, 0.2), (-0.05, 0.16), (-0.12, 0.02), (-0.2, 0.1),
           (-0.28, 0.0), (-0.36, 0.08), (-0.42, -0.06), (-0.5, -0.12), (-0.36, -0.26), (-0.2, -0.16)]
    return poly([(cx + x * w, cy + y * h * 2) for x, y in pts])
def heart(cx, cy, s):
    t = np.linspace(0, 2 * math.pi, 120)
    x = 16 * np.sin(t) ** 3; y = -(13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t))
    return poly([(cx + a / 34 * s, cy + b / 34 * s) for a, b in zip(x, y)])
def petal(cx, cy, s, rot):
    t = np.linspace(0, 2 * math.pi, 100); r = 0.5 + 0.5 * np.abs(np.sin(t)) ** 0.6 - 0.12 * np.cos(2 * t)
    x = r * np.cos(t) * 0.75; y = r * np.sin(t) + 0.1 * np.cos(3 * t)
    return poly([(cx + (a * math.cos(rot) - b * math.sin(rot)) * s, cy + (a * math.sin(rot) + b * math.cos(rot)) * s) for a, b in zip(x, y)])
def leaf(cx, cy, s, rot):
    t = np.linspace(-1, 1, 60); w = (1 - t ** 2) ** 0.9 * 0.42
    P = [(w_, t_) for t_, w_ in zip(t, w)] + [(-w_, t_) for t_, w_ in zip(t[::-1], w[::-1])]
    R = lambda a, b: (cx + (a * math.cos(rot) - b * math.sin(rot)) * s, cy + (a * math.sin(rot) + b * math.cos(rot)) * s)
    return poly([R(a, b) for a, b in P]), R
def hexa(cx, cy, r, rot=0): return poly([(cx + r * math.cos(rot + k * math.pi / 3), cy + r * math.sin(rot + k * math.pi / 3)) for k in range(6)])
def stone(cx, cy, r, seed):
    g = np.random.default_rng(seed); n = 7; a = np.sort(g.random(n) * 2 * math.pi)
    return poly([(cx + r * (0.7 + 0.3 * g.random()) * math.cos(t), cy + r * (0.7 + 0.3 * g.random()) * math.sin(t)) for t in a])
def cell(im):  # уменьшить ячейку 1024 → 256
    return im.resize((256, 256), Image.LANCZOS)
def atlas(cells, name):
    A = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    for i, c in enumerate(cells): A.paste(cell(c), ((i % 2) * 256, (i // 2) * 256))
    A.save(f"{OUT}/{name}.png"); return A

# ---------- VAMPIRE: летучая мышь, капля крови, лепесток розы, сердце
DK = (22, 6, 14)
v1 = toon(bat(0.5, 0.5, 0.8, 0.32), (52, 22, 58), (24, 8, 30), outline=(140, 10, 30), ow=12, hl=ell(0.5, 0.33, 0.08, 0.04), glow=(230, 30, 60), ga=0.5)
v1 = layer(v1, U(ell(0.46, 0.4, 0.018, 0.018), ell(0.54, 0.4, 0.018, 0.018)), (255, 60, 70))
v2 = toon(drop(0.5, 0.6, 0.2, 0.38), (205, 10, 40), (120, 0, 25), outline=DK, hl=ell(0.43, 0.6, 0.05, 0.08), glow=(255, 30, 60))
v3 = toon(petal(0.5, 0.5, 0.36, 0.5), (190, 15, 50), (110, 0, 30), outline=DK, sh=(0.04, 0.025), hl=ell(0.45, 0.45, 0.06, 0.025, rot=0.5), glow=(255, 40, 80), ga=0.4)
v4 = toon(heart(0.5, 0.52, 0.62), (235, 25, 70), (150, 0, 40), outline=DK, hl=ell(0.38, 0.38, 0.06, 0.035, rot=-0.6), glow=(255, 60, 110))
atlas([v1, v2, v3, v4], "mb_vampire")
# ---------- HONEY: пчела, соты, капля мёда, цветок-пыльца
OL = (45, 25, 5)
body = ell(0.5, 0.55, 0.26, 0.17, rot=-0.25)
b1 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
b1 = layer(b1, dil(U(ell(0.44, 0.33, 0.13, 0.2, rot=-0.5), ell(0.58, 0.31, 0.12, 0.18, rot=0.4)), 10), (60, 40, 20))
b1 = layer(b1, U(ell(0.44, 0.33, 0.13, 0.2, rot=-0.5), ell(0.58, 0.31, 0.12, 0.18, rot=0.4)), (225, 245, 255), 0.85)
stripes = U(*[poly([(0.38 + k * 0.12, 0.2), (0.45 + k * 0.12, 0.2), (0.41 + k * 0.12, 0.9), (0.34 + k * 0.12, 0.9)]) for k in range(3)])
b1 = toon(body, (255, 200, 30), (215, 140, 0), outline=OL, hl=ell(0.42, 0.47, 0.06, 0.03, rot=-0.25), glow=(255, 210, 60), ga=0.35, base=b1)
b1 = layer(b1, AND(stripes, body), (40, 22, 8))
b1 = layer(b1, ell(0.29, 0.6, 0.03, 0.03), (40, 22, 8))
h2 = toon(hexa(0.5, 0.5, 0.36), (255, 185, 20), (210, 120, 0), outline=OL, ow=16, hl=None, glow=(255, 200, 60))
h2 = layer(h2, hexa(0.5, 0.5, 0.25), (255, 225, 110)); h2 = layer(h2, ell(0.43, 0.42, 0.06, 0.035, rot=-0.5), (255, 255, 240))
h3 = toon(drop(0.5, 0.6, 0.2, 0.4), (255, 170, 20), (200, 100, 0), outline=OL, hl=ell(0.43, 0.6, 0.05, 0.08), glow=(255, 190, 40))
fl = U(*[ell(0.5 + 0.17 * math.cos(k * 2 * math.pi / 5 - 1.57), 0.5 + 0.17 * math.sin(k * 2 * math.pi / 5 - 1.57), 0.13, 0.13) for k in range(5)])
h4 = toon(fl, (255, 250, 235), (240, 205, 150), outline=OL, glow=(255, 230, 140), ga=0.4)
h4 = toon(ell(0.5, 0.5, 0.1, 0.1), (255, 190, 30), (220, 130, 0), outline=OL, ow=8, base=h4)
atlas([b1, h2, h3, h4], "mb_honey")
# ---------- ANTLER: лист, лист-светлый, семя одуванчика, светлячок-фея
GO = (10, 40, 30)
def leafimg(fill, shade, rot, glow):
    m, R = leaf(0.5, 0.5, 0.42, rot)
    im = toon(m, fill, shade, outline=GO, ow=12, glow=glow, ga=0.4, hl=None)
    im = layer(im, AND(line([R(0, -0.85), R(0, 0.95)], 0.012), m), shade)
    for k in (-0.4, 0.0, 0.4):
        im = layer(im, AND(U(line([R(0, k), R(0.28, k - 0.3)], 0.008), line([R(0, k), R(-0.28, k - 0.3)], 0.008)), m), shade)
    return im
a1 = leafimg((80, 200, 110), (30, 130, 80), 0.7, (120, 255, 170))
a2 = leafimg((170, 235, 140), (90, 170, 90), -0.5, (200, 255, 170))
a3 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
a3 = layer(a3, dil(line([(0.5, 0.92), (0.5, 0.5)], 0.012), 6), GO); a3 = layer(a3, line([(0.5, 0.92), (0.5, 0.5)], 0.012), (240, 255, 245))
fluff = U(*[line([(0.5, 0.5), (0.5 + 0.32 * math.cos(t), 0.5 - 0.32 * abs(math.sin(t)) - 0.02)], 0.007) for t in np.linspace(0.15, math.pi - 0.15, 13)])
a3 = layer(a3, dil(fluff, 18).filter(ImageFilter.GaussianBlur(20)), (180, 255, 230), 0.7); a3 = layer(a3, fluff, (250, 255, 252))
a3 = layer(a3, ell(0.5, 0.92, 0.03, 0.05), (150, 120, 70))
a4 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
wings = U(ell(0.36, 0.38, 0.15, 0.09, rot=-0.6), ell(0.64, 0.38, 0.15, 0.09, rot=0.6), ell(0.39, 0.58, 0.1, 0.06, rot=0.5), ell(0.61, 0.58, 0.1, 0.06, rot=-0.5))
a4 = layer(a4, dil(wings, 6), (40, 120, 140)); a4 = layer(a4, wings, (190, 250, 255), 0.75)
a4 = layer(a4, ell(0.5, 0.5, 0.2, 0.2).filter(ImageFilter.GaussianBlur(60)), (90, 255, 230), 1.0)
a4 = layer(a4, ell(0.5, 0.5, 0.06, 0.06).filter(ImageFilter.GaussianBlur(10)), (255, 255, 240))
atlas([a1, a2, a3, a4], "mb_antler")
# ---------- GARGOYLE: камень x2, каменная мышь с красными глазами, тлеющий осколок
SO = (20, 22, 35)
g1 = toon(stone(0.5, 0.5, 0.34, 1), (150, 158, 185), (90, 96, 125), outline=SO, sh=(0.06, 0.06), hl=None)
g1 = layer(g1, AND(line([(0.36, 0.45), (0.5, 0.55), (0.62, 0.48)], 0.012), stone(0.5, 0.5, 0.34, 1)), (255, 60, 50))
g2 = toon(stone(0.5, 0.5, 0.3, 5), (120, 126, 155), (75, 80, 108), outline=SO, sh=(0.06, 0.05))
g3 = toon(bat(0.5, 0.5, 0.8, 0.32), (120, 128, 160), (75, 80, 110), outline=SO, ow=12, glow=(255, 50, 40), ga=0.25)
g3 = layer(g3, U(ell(0.46, 0.4, 0.02, 0.02), ell(0.54, 0.4, 0.02, 0.02)).filter(ImageFilter.GaussianBlur(4)), (255, 50, 40))
sh4 = poly([(0.5, 0.12), (0.6, 0.4), (0.56, 0.5), (0.64, 0.88), (0.46, 0.55), (0.5, 0.45), (0.4, 0.3)])
g4 = toon(sh4, (255, 90, 50), (200, 20, 30), outline=(60, 0, 10), ow=10, glow=(255, 40, 30), ga=0.7, hl=line([(0.5, 0.2), (0.52, 0.42)], 0.03))
atlas([g1, g2, g3, g4], "mb_gargoyle")
# ---------- SPIDER: паучок, паутина, капля яда, пузырь яда
SP = (20, 8, 30)
s1 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
legs = blank()
for sgn in (-1, 1):
    for k, a in enumerate((-0.55, -0.2, 0.15, 0.5)):
        x0, y0 = 0.5, 0.5 + a * 0.12
        legs = U(legs, line([(x0, y0), (x0 + sgn * 0.2, y0 - 0.12 + a * 0.1), (x0 + sgn * 0.32, y0 + 0.06 + a * 0.35)], 0.02))
s1 = layer(s1, dil(legs, 8).filter(ImageFilter.GaussianBlur(14)), (190, 80, 255), 0.7)
s1 = layer(s1, legs, (30, 12, 40))
s1 = toon(U(ell(0.5, 0.6, 0.15, 0.17), ell(0.5, 0.38, 0.08, 0.08)), (45, 20, 60), (20, 8, 30), outline=(170, 80, 255), ow=10, hl=ell(0.45, 0.53, 0.04, 0.025, rot=-0.5), base=s1)
s1 = layer(s1, U(poly([(0.46, 0.55), (0.54, 0.55), (0.5, 0.62)]), poly([(0.46, 0.69), (0.54, 0.69), (0.5, 0.62)])), (255, 40, 60))
web = blank()
for k in range(8):
    t = k * math.pi / 4 + 0.2; web = U(web, line([(0.5, 0.5), (0.5 + 0.44 * math.cos(t), 0.5 + 0.44 * math.sin(t))], 0.01))
for r in (0.12, 0.22, 0.32, 0.42):
    pts = []
    for k in range(9):
        t = k * math.pi / 4 + 0.2; pts.append((0.5 + r * math.cos(t), 0.5 + r * math.sin(t)))
    for a, b in zip(pts, pts[1:]):
        mid = ((a[0] + b[0]) / 2 * 0.92 + 0.5 * 0.08, (a[1] + b[1]) / 2 * 0.92 + 0.5 * 0.08)
        web = U(web, line([a, mid, b], 0.007))
s2 = layer(Image.new("RGBA", (S, S), (0, 0, 0, 0)), dil(web, 8).filter(ImageFilter.GaussianBlur(12)), (200, 120, 255), 0.8)
s2 = layer(s2, web, (250, 240, 255))
s3 = toon(drop(0.5, 0.6, 0.2, 0.38), (170, 255, 60), (80, 190, 20), outline=(20, 50, 10), hl=ell(0.43, 0.6, 0.05, 0.08), glow=(170, 255, 80))
s4 = toon(ell(0.5, 0.5, 0.3, 0.3), (150, 60, 230), (90, 25, 160), outline=SP, glow=(190, 100, 255), ga=0.5, hl=ell(0.4, 0.38, 0.08, 0.05, rot=-0.6))
s4 = layer(s4, ell(0.6, 0.62, 0.04, 0.04), (230, 200, 255))
atlas([s1, s2, s3, s4], "mb_spider")

# ---------- маски ForceField 256 (R = порядок проявления)
N = 256; yy, xx = np.mgrid[0:N, 0:N] / N
def noise(sc, seed):
    r = np.random.default_rng(seed); g = r.random((sc + 1, sc + 1)); g[-1] = g[0]; g[:, -1] = g[:, 0]
    x = xx * sc; y = yy * sc; x0 = x.astype(int); y0 = y.astype(int); fx = x - x0; fy = y - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    return g[y0, x0] * (1 - fx) * (1 - fy) + g[y0, x0 + 1] * fx * (1 - fy) + g[y0 + 1, x0] * (1 - fx) * fy + g[y0 + 1, x0 + 1] * fx * fy
def vor(n, seed):
    rng = np.random.default_rng(seed); pts = rng.random((n, 2)); d1 = np.full((N, N), 9.); d2 = np.full((N, N), 9.)
    for px, py in pts:
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                d = np.hypot(xx - px - ox, yy - py - oy); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); d1 = np.where(m, d, d1)
    return d1, d2
def save(a, name): Image.fromarray((np.stack([a, a * 0.8, a * 0.8], -1) * 255).astype(np.uint8)).save(f"{OUT}/{name}.png")
# вены крови: ветвистые жилы по шуму
n = noise(6, 11) * 0.6 + noise(14, 12) * 0.4; veins = np.clip(1 - np.abs(np.sin(n * 18)) / 0.18, 0, 1)
save(np.clip(0.12 + 0.2 * noise(10, 13) + 0.8 * veins ** 1.5, 0, 1), "ff_blood")
# соты: шестиугольная сетка
def hexgrid(sc):
    x = xx * sc; y = yy * sc * 2 / math.sqrt(3); best = np.full((N, N), 9.); sec = np.full((N, N), 9.)
    for j in range(-1, int(sc * 2) + 2):
        for i in range(-1, sc + 2):
            cx = i + (0.5 if j % 2 else 0); cy = j * 0.5 * math.sqrt(3) * 2 / math.sqrt(3) * (math.sqrt(3) / 2)
            d = np.hypot(x - cx, (y - cy * 2 / math.sqrt(3)) * math.sqrt(3) / 2)
            m = d < best; sec = np.where(m, best, np.minimum(sec, d)); best = np.where(m, d, best)
    return np.clip(1 - (sec - best) / 0.09, 0, 1)
save(np.clip(0.15 + 0.85 * hexgrid(6) ** 1.2 + 0.15 * noise(8, 21), 0, 1), "ff_honey")
# лес: прожилки листьев (вороной крупный + шум)
d1, d2 = vor(14, 31); save(np.clip(0.1 + 0.35 * noise(10, 32) + 0.7 * np.clip(1 - (d2 - d1) / 0.03, 0, 1) ** 1.3, 0, 1), "ff_leaf")
# камень: трещины (вороной мелкий) — тёмный камень, светлые трещины
d1, d2 = vor(30, 41); save(np.clip(0.05 + 0.15 * noise(16, 42) + 0.9 * np.clip(1 - (d2 - d1) / 0.02, 0, 1) ** 2, 0, 1), "ff_stone")
# паутина: радиальные нити + кольца (тайлится по UV — паутина на каждом квадрате)
ang = np.arctan2(yy - 0.5, xx - 0.5); r = np.hypot(xx - 0.5, yy - 0.5)
rad = np.clip(1 - np.abs(np.sin(ang * 4)) * r / 0.012, 0, 1)
ring = np.clip(1 - np.abs(np.sin(r * math.pi * 8 / (1 + 0.15 * np.cos(ang * 8)))) / 0.12, 0, 1)
save(np.clip(0.08 + 0.9 * np.maximum(rad, ring * 0.8) + 0.1 * noise(8, 51), 0, 1), "ff_web")
print("ok")
