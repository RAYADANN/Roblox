"""Исходные маски для запекания оружия (VM: python3 tools/blender/weapons_src_textures.py assets/models/weapons/src).
seigaiha.png  — гравировка «волны» (белое = канавка), тайл 512
runes.png     — полоса из 6 вымышленных рун (белое = канавка), 1024x192
ito_color.png / ito_height.png — обмотка рукояти (период по длине x окружность), 512x512
"""
import sys, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

out = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(out, exist_ok=True)

# --- seigaiha (тайл) ---
S = 512
img = Image.new("L", (S, S), 0)
d = ImageDraw.Draw(img)
R = S / 4
rows = [(0, 0), (R, R / 2)]
for yi in range(-1, 10):
    for xi in range(-1, 4):
        cx = xi * 2 * R + (R if yi % 2 else 0)
        cy = yi * R / 2
        for k in range(4):
            rr = R * (1 - k * 0.24)
            for ox in (-S, 0, S):
                for oy in (-S, 0, S):
                    d.arc([cx - rr + ox, cy - rr + oy, cx + rr + ox, cy + rr + oy], 180, 360, fill=255, width=6)
# заполнить нижние половинки (перекрытие чешуек): рисуем по рядам сверху вниз с заливкой фона
img2 = Image.new("L", (S, S), 0)
d2 = ImageDraw.Draw(img2)
for yi in range(-2, 12):
    for xi in range(-1, 4):
        cx = xi * 2 * R + (R if yi % 2 else 0)
        cy = yi * R / 2
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                x0, y0 = cx + ox, cy + oy
                d2.pieslice([x0 - R, y0 - R, x0 + R, y0 + R], 180, 360, fill=0)
                for k in range(4):
                    rr = R * (1 - k * 0.24)
                    d2.arc([x0 - rr, y0 - rr, x0 + rr, y0 + rr], 180, 360, fill=255, width=5)
img2 = img2.filter(ImageFilter.GaussianBlur(1.2))
img2.save(os.path.join(out, "seigaiha.png"))

# --- runes ---
W, H = 1024, 192
rimg = Image.new("L", (W, H), 0)
rd = ImageDraw.Draw(rimg)
random.seed(7)
cell = W / 6
for g in range(6):
    x0 = g * cell + cell * 0.18
    w = cell * 0.64
    y0, h = H * 0.12, H * 0.76
    pts = [(x0 + w * a, y0 + h * b) for a in (0, 0.5, 1) for b in (0, 0.33, 0.66, 1)]
    used = set()
    strokes = 0
    # обязательный «ствол» руны
    ax = random.choice([0.5, 0.3, 0.7])
    rd.line([(x0 + w * ax, y0), (x0 + w * ax, y0 + h)], fill=255, width=12)
    while strokes < 4:
        a, b = random.sample(range(len(pts)), 2)
        if (a, b) in used:
            continue
        pa, pb = pts[a], pts[b]
        if abs(pa[0] - pb[0]) < 1 and abs(pa[1] - pb[1]) > h * 0.7:
            continue
        used.add((a, b)); strokes += 1
        rd.line([pa, pb], fill=255, width=10)
    # крюк-полумесяц у каждой второй руны — мотив серии
    if g % 2 == 0:
        cx, cy, rr = x0 + w * 0.5, y0 + h * 0.5, w * 0.36
        rd.arc([cx - rr, cy - rr, cx + rr, cy + rr], 200, 340, fill=255, width=9)
rimg = rimg.filter(ImageFilter.GaussianBlur(1.0))
rimg.save(os.path.join(out, "runes.png"))

# --- ito (обмотка) ---
N = 512
s = (np.arange(N) + 0.5) / N
U, V = np.meshgrid(s, s)  # U вдоль рукояти (1 период), V по окружности
col = np.zeros((N, N, 3), np.float32)
hgt = np.zeros((N, N), np.float32)
diamond = np.zeros((N, N), bool)
for t0 in (0.25, 0.75):
    dd = np.abs(U - 0.5) / 0.34 + np.abs(V - t0) / 0.15
    diamond |= dd < 1.0
# нить ленты: диагональ, направление меняется по сторонам
side = np.where(((V % 0.5) < 0.25), 1.0, -1.0)
thread = 0.5 + 0.5 * np.sin((U * 1.0 + side * V * 2.0) * 2 * np.pi * 14)
# какая лента сверху: две ленты, граница по диагонали
band = ((U + side * (V % 0.5) * 2.0) % 1.0) < 0.5
ito = np.array([0.030, 0.032, 0.045])
ito2 = np.array([0.045, 0.048, 0.066])
c_ito = np.where(band[..., None], ito, ito2) * (0.75 + 0.35 * thread[..., None])
rng = np.random.default_rng(3)
nod = rng.random((N // 8, N // 8))
nod = np.kron(nod, np.ones((8, 8)))
# саме (скат) — светлые узелки
same = np.array([0.42, 0.46, 0.52])
c_same = same * (0.85 + 0.2 * nod[..., None])
col = np.where(diamond[..., None], c_same, c_ito)
hgt = np.where(diamond, 0.15 + 0.15 * nod, 0.7 + 0.25 * thread)
# край ленты — тень
edge = np.zeros_like(hgt)
for t0 in (0.25, 0.75):
    dd = np.abs(U - 0.5) / 0.34 + np.abs(V - t0) / 0.15
    edge = np.maximum(edge, np.clip(1 - np.abs(dd - 1.0) / 0.08, 0, 1))
col = col * (1 - 0.45 * edge[..., None])
Image.fromarray((np.clip(col, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(os.path.join(out, "ito_color.png"))
Image.fromarray((np.clip(hgt, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)).save(os.path.join(out, "ito_height.png"))
print("ok", os.listdir(out))
