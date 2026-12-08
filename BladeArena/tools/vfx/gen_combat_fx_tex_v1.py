"""BladeArena VFX combat v1 — свои текстуры боевых эффектов (белые RGB + альфа/яркость, цвет задаётся в Roblox).
Запуск: python3 gen_combat_fx_tex_v1.py <out_dir>"""
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)
SS = 4  # суперсэмплинг


def poly_mask(size, pts, blur=0.0):
    S = size * SS
    im = Image.new("L", (S, S), 0)
    ImageDraw.Draw(im).polygon([(x * S, y * S) for x, y in pts], fill=255)
    im = im.resize((size, size), Image.LANCZOS)
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(im).astype(np.float32) / 255


def save(name, alpha, lum=None):
    a = np.clip(alpha, 0, 1)
    l = np.ones_like(a) if lum is None else np.clip(lum, 0, 1)
    rgb = (l * 255).astype(np.uint8)
    Image.fromarray(np.dstack([rgb, rgb, rgb, (a * 255).astype(np.uint8)]), "RGBA").save(os.path.join(OUT, name + ".png"))


def grid(n):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    return (x + .5) / n, (y + .5) / n


# 1. Chunk — каменная крошка: неровный многоугольник, 2 тона (свет сверху-слева), тёмная кромка
n = 128
ang = np.sort(rng.uniform(0, 2 * math.pi, 7))
rad = rng.uniform(0.30, 0.44, 7)
pts = [(.5 + r * math.cos(a), .5 + r * math.sin(a)) for a, r in zip(ang, rad)]
a = poly_mask(n, pts)
x, y = grid(n)
lum = np.where((x - .5) + (y - .5) < 0.02, 1.0, 0.62)
edge = np.clip(a - poly_mask(n, [(.5 + (px - .5) * .82, .5 + (py - .5) * .82) for px, py in pts]), 0, 1)
lum = lum * (1 - edge * .45)
save("T_FX_Chunk", a, lum)

# 2. Splinter — щепка: длинная узкая заострённая с рваным концом, волокна
pts = [(.5, .04), (.535, .2), (.56, .55), (.585, .78), (.55, .9), (.52, .83), (.5, .96), (.47, .86), (.44, .92), (.43, .7), (.455, .4), (.475, .18)]
a = poly_mask(n, pts)
lum = 0.75 + 0.25 * (np.sin(x * 140) * 0.5 + 0.5)
lum = np.where(x < .5, lum, lum * .7)
save("T_FX_Splinter", a, lum)

# 3. Puff — стилизованный клуб пыли: объединение кругов, 2 тона, мягко-жёсткий край + эрозия шумом
n = 256
x, y = grid(n)
field = np.zeros_like(x)
for cx, cy, r in [(.5, .55, .26), (.33, .6, .18), (.67, .6, .19), (.42, .4, .19), (.6, .4, .17), (.5, .3, .13)]:
    field = np.maximum(field, 1 - np.hypot(x - cx, y - cy) / r)
noise = np.asarray(Image.fromarray((rng.random((32, 32)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)).astype(np.float32) / 255
a = np.clip((field - 0.08 + (noise - .5) * .12) / 0.08, 0, 1)
a = a * (0.55 + 0.45 * np.clip(field * 3, 0, 1))
shade = np.zeros_like(x)
for cx, cy, r in [(.47, .5, .26), (.3, .56, .18), (.64, .55, .19), (.4, .35, .19), (.57, .35, .17)]:
    shade = np.maximum(shade, 1 - np.hypot(x - cx, y - cy) / r)
lum = np.where(shade > 0.12, 1.0, 0.68)
save("T_FX_Puff", a, lum)

# 4. HitBurst — аниме-удар: звезда с 9 острыми лучами разной длины, белое ядро
pts = []
k = 9
base = rng.uniform(0, 2 * math.pi)
for i in range(k * 2):
    t = base + i * math.pi / k + rng.uniform(-.08, .08)
    r = rng.uniform(.36, .49) if i % 2 == 0 else rng.uniform(.12, .17)
    pts.append((.5 + r * math.cos(t), .5 + r * math.sin(t)))
a = poly_mask(n, pts)
x, y = grid(n)
rr = np.hypot(x - .5, y - .5)
lum = np.where(rr < .2, 1.0, 0.85)
save("T_FX_HitBurst", a, lum)

# 5. Shard — осколок (смерть, растворение): треугольник с яркой гранью
n = 128
pts = [(.5, .06), (.84, .82), (.22, .7)]
a = poly_mask(n, pts)
x, y = grid(n)
lum = np.where(x < .52, 1.0, 0.7)
save("T_FX_Shard", a, lum)

# 6. SpeedLines — короткий веер штрихов «срыва» (вспышка броска), длинные к центру прозрачные
n = 256
x, y = grid(n)
dx, dy = x - .5, y - .5
r = np.hypot(dx, dy) * 2
th = np.arctan2(dy, dx)
lines = np.zeros_like(x)
for t0 in rng.uniform(-math.pi, math.pi, 14):
    w = rng.uniform(.025, .05)
    d = np.abs((th - t0 + math.pi) % (2 * math.pi) - math.pi)
    lines = np.maximum(lines, np.clip(1 - d / w, 0, 1) * (r > rng.uniform(.3, .5)) * (r < rng.uniform(.75, .98)))
save("T_FX_SpeedLines", np.clip(lines * 1.4, 0, 1) * np.clip((r - .25) * 3, 0, 1))

# превью
names = ["T_FX_Chunk", "T_FX_Splinter", "T_FX_Puff", "T_FX_HitBurst", "T_FX_Shard", "T_FX_SpeedLines"]
sheet = Image.new("RGB", (160 * len(names), 160), (40, 40, 48))
for i, nm in enumerate(names):
    im = Image.open(os.path.join(OUT, nm + ".png")).resize((150, 150))
    sheet.paste(im, (i * 160 + 5, 5), im)
sheet.save(os.path.join(OUT, "_preview_sheet.jpg"), quality=90)
print("ok")
