"""BladeArena Kill FX v2 — лепесток сакуры (flipbook 2x2: анфас -> 3/4 -> ребро -> 3/4 обратной стороной).
Нарисованный градиент (светлое ядро -> розовый -> насыщенный край), тёмно-розовая обводка (читается на светлом небе).
Запуск: python3 gen_killfx_tex_v2.py <out_dir>. Цвет в Roblox — белый."""
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw

OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
N = 128; SS = 4


def petal_pts(sx):
    # лепесток сакуры: яйцевидный, сужается к основанию (низ), маленький вырез в верхушке
    right = []
    for i in range(0, 121):
        u = -1 + 2 * i / 120  # -1 верх, +1 низ
        w = 0.25 * math.sqrt(max(0.0, 1 - u * u)) ** 0.8 * (1 - 0.55 * max(u, 0.0) ** 1.3)
        y = u * 0.42
        if u < -0.8:
            pass
        right.append((w, y))
    left = [(-x, y) for x, y in reversed(right)]
    pts = right + left
    # вырез: опускаем верхние точки около центра
    pts = [(x, y + 0.07 * math.exp(-(x / 0.035) ** 2) * (1 if y < -0.2 else 0)) for x, y in pts]
    return [(0.5 + x * sx, 0.5 + y) for x, y in pts]


def mask(pts, grow=0.0):
    S = N * SS
    im = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(im)
    cx = sum(p[0] for p in pts) / len(pts); cy = sum(p[1] for p in pts) / len(pts)
    pp = [((cx + (x - cx) * (1 + grow)) * S, (cy + (y - cy) * (1 + grow)) * S) for x, y in pts]
    d.polygon(pp, fill=255)
    return np.asarray(im.resize((N, N), Image.LANCZOS)).astype(np.float32) / 255


def col(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)


def cell(sx, back=False):
    pts = petal_pts(sx)
    outer = mask(pts, 0.0)
    inner = mask(pts, -0.16)
    core = mask(pts, -0.55)
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    edge = col("#c8326e"); mid = col("#ff8fbf") if not back else col("#f37aae"); light = col("#ffe3ef")
    rgb = np.broadcast_to(edge, (N, N, 3)).copy()
    rgb = rgb * (1 - inner[..., None]) + mid * inner[..., None]
    # мягкий светлый блик ближе к основанию (нарисованный, 2 тона + переход)
    rgb = rgb * (1 - core[..., None] * 0.85) + light * core[..., None] * 0.85
    # прожилка
    vein = np.exp(-((x - 0.5) / 0.012) ** 2) * (y > 0.3) * (y < 0.8) * 0.35
    rgb = rgb * (1 - vein[..., None]) + edge * vein[..., None]
    a = outer
    return np.dstack([(np.clip(rgb, 0, 1) * 255).astype(np.uint8), (a * 255).astype(np.uint8)])


frames = [cell(1.0), cell(0.6), cell(0.14), cell(0.6, back=True)]
sheet = np.zeros((N * 2, N * 2, 4), np.uint8)
for i, f in enumerate(frames):
    r, c = divmod(i, 2); sheet[r * N:(r + 1) * N, c * N:(c + 1) * N] = f
Image.fromarray(sheet, "RGBA").save(os.path.join(OUT, "T_KFX_Petal2x2.png"))
prev = Image.new("RGB", (N * 4 + 16, N * 2 + 8), (40, 40, 48))
pl = Image.new("RGB", (N * 2, N * 2), (170, 215, 255))
s = Image.fromarray(sheet, "RGBA")
prev.paste(s, (0, 0), s); pl.paste(s, (0, 0), s); prev.paste(pl, (N * 2 + 16, 0))
prev.save(os.path.join(OUT, "_preview_sheet.jpg"))
print("ok")
