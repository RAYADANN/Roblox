# vfx-mythicC v1b: кольцо-волна, ноты (атлас 2x2), лента лепестков для Beam. python tex2.py <out>
import sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
out = sys.argv[1]; rng = np.random.default_rng(11)
# 1) кольцо-волна: яркая тонкая кромка + мягкий ореол внутрь (белое, цвет задаёт Color)
N = 256; yy, xx = np.mgrid[0:N, 0:N]; r = np.hypot(xx - N / 2 + 0.5, yy - N / 2 + 0.5) / (N / 2)
a = np.exp(-((r - 0.86) / 0.035) ** 2) + 0.35 * np.exp(-((r - 0.8) / 0.12) ** 2) * (r < 0.86)
a = np.clip(a, 0, 1); img = np.dstack([np.ones_like(a), np.ones_like(a), np.ones_like(a), a]) * 255
Image.fromarray(img.astype(np.uint8), "RGBA").save(f"{out}/ring.png")
# 2) ноты: золото с тёмным контуром и бликом
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 190)
A = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
for i, ch in enumerate(["♪", "♫", "♩", "♬"]):
    m = Image.new("L", (256, 256), 0); d = ImageDraw.Draw(m)
    bb = d.textbbox((0, 0), ch, font=font); w, h = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((256 - w) / 2 - bb[0], (256 - h) / 2 - bb[1]), ch, font=font, fill=255)
    ol = m.filter(ImageFilter.MaxFilter(13))
    cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    cell.paste(Image.new("RGBA", (256, 256), (70, 30, 10, 255)), (0, 0), ol)
    g = np.linspace(1.0, 0.0, 256)[:, None] * np.ones((1, 256))
    fill = np.dstack([255 * np.ones((256, 256)), 200 + 50 * g, 40 + 120 * g, np.full((256, 256), 255)]).astype(np.uint8)
    cell.paste(Image.fromarray(fill, "RGBA"), (0, 0), m)
    A.paste(cell, ((i % 2) * 256, (i // 2) * 256))
A.save(f"{out}/notes.png")
# 3) лента лепестков для Beam (тайлится по X): штрихи ветра + лепестки
W, H = 512, 128; S = 4
im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for k in range(9):  # штрихи ветра
    y = rng.uniform(0.2, 0.8) * H * S; x0 = rng.uniform(0, W * S); L = rng.uniform(0.25, 0.6) * W * S
    for dx in (0, -W * S, W * S):
        d.line([(x0 + dx, y), (x0 + dx + L, y + rng.uniform(-6, 6) * S)], fill=(255, 235, 245, 150), width=int(4 * S))
def petal(cx, cy, L, ang, col):
    pts = []
    for t in np.linspace(0, 2 * math.pi, 40):
        x = L * math.cos(t); y = 0.5 * L * math.sin(t) * (0.6 + 0.4 * math.cos(t))
        if x > 0.75 * L and abs(y) < 0.15 * L: x -= 0.2 * L
        pts.append((cx + x * math.cos(ang) - y * math.sin(ang), cy + x * math.sin(ang) + y * math.cos(ang)))
    return pts
for k in range(9):
    cx = rng.uniform(0, W * S); cy = rng.uniform(0.2, 0.8) * H * S; L = rng.uniform(20, 30) * S; ang = rng.uniform(0, math.pi)
    col = [(255, 170, 205, 255), (255, 205, 225, 255), (255, 140, 190, 255)][k % 3]
    for dx in (0, -W * S, W * S):
        P = petal(cx + dx, cy, L, ang, col)
        d.polygon(P, fill=(150, 50, 100, 255)); d.polygon(petal(cx + dx, cy, L * 0.82, ang, col), fill=col)
im = im.resize((W, H), Image.LANCZOS)
# мягкое затухание к краям по Y
al = np.array(im)[:, :, 3].astype(float); fy = np.sin(np.linspace(0, math.pi, H))[:, None] ** 0.6
arr = np.array(im); arr[:, :, 3] = (al * fy).astype(np.uint8); Image.fromarray(arr).save(f"{out}/petal_beam.png")
