# Генератор текстур VFX «Crash» (ч/б + альфа; цвет задаёт ParticleEmitter.Color). python3 gen_textures.py
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(7)

def save(name, alpha, rgb=None):
    a = np.clip(alpha, 0, 1)
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    if rgb is None:
        img[..., :3] = 255
    else:
        img[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)[..., None] if rgb.ndim == 2 else np.clip(rgb*255,0,255).astype(np.uint8)
    img[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, name + ".png"))

def grid(n):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    c = (n - 1) / 2
    return (x - c) / c, (y - c) / c

N = 256
# 1. glow — мягкий круг (ядро вспышки)
x, y = grid(128)
r = np.sqrt(x * x + y * y)
save("glow", np.clip(1 - r, 0, 1) ** 2.2)

# 2. star — 4-лучевая аниме-звезда-блик + маленькие диагональные лучи
x, y = grid(N)
ax, ay = np.abs(x), np.abs(y)
main = np.clip(1 - (ax * 9 + ay) , 0, 1) + np.clip(1 - (ay * 9 + ax), 0, 1)
d1 = np.abs(x - y) / math.sqrt(2); d2 = np.abs(x + y) / math.sqrt(2)
rr = np.sqrt(x*x+y*y)
diag = (np.clip(1 - (d1 * 14 + rr * 1.8), 0, 1) + np.clip(1 - (d2 * 14 + rr * 1.8), 0, 1)) * 0.7
core = np.clip(1 - rr * 4, 0, 1)
save("star", np.clip(main ** 1.2 + diag + core, 0, 1))

# 3. spark — вертикальная черта-искра (яркая голова, хвост), для VelocityParallel
x, y = grid(128)
w = np.clip(1 - np.abs(x) * 7, 0, 1)
tail = np.clip(1 - np.abs(y), 0, 1) ** 0.6
save("spark", (w ** 1.5) * tail)

# 4. ring — чёткое ударное кольцо (жёсткий край снаружи, мягкий внутри)
x, y = grid(N)
r = np.sqrt(x * x + y * y)
ring = np.where(r < 0.92, np.clip((r - 0.62) / 0.30, 0, 1) ** 2.5, np.clip((0.97 - r) / 0.05, 0, 1))
save("ring", ring)

# 5. burst — ударная «звезда-клякса» с острыми шипами (кадр удара, «хрусь»)
img = Image.new("L", (N, N), 0)
d = ImageDraw.Draw(img)
cx = cy = N / 2
pts = []
spikes = 11
for i in range(spikes * 2):
    ang = i * math.pi / spikes + rng.uniform(-0.12, 0.12)
    rad = (N * 0.48 * rng.uniform(0.75, 1.0)) if i % 2 == 0 else N * rng.uniform(0.16, 0.24)
    pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
d.polygon(pts, fill=255)
a = np.asarray(img, np.float32) / 255
# внутри делаем тоньше: кольцо-клякса (внутренняя часть полупрозрачная)
x, y = grid(N)
r = np.sqrt(x * x + y * y)
save("burst", a * np.clip(0.35 + r * 1.4, 0, 1))

# 6. chip — щепка (вытянутый неровный осколок, со светотенью)
def shard(name, n, aspect, seed, shade=True):
    r_ = np.random.default_rng(seed)
    img = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(img)
    c = n / 2
    k = 7
    pts = []
    for i in range(k):
        ang = i / k * 2 * math.pi + r_.uniform(-0.25, 0.25)
        rad = n * 0.45 * r_.uniform(0.55, 1.0)
        pts.append((c + math.cos(ang) * rad * aspect, c + math.sin(ang) * rad))
    d.polygon(pts, fill=255)
    a = np.asarray(img, np.float32) / 255
    x, y = grid(n)
    lum = np.clip(0.75 + 0.35 * (-x - y) / 2, 0.45, 1) if shade else np.ones_like(x)
    save(name, a, lum)
shard("chip", 128, 0.32, 3)
shard("rock", 128, 1.0, 11)

# 7. leaf — лист с прожилкой
n = 128
x, y = grid(n)
leaf = ((x / 0.42) ** 2 + (y / 0.95) ** 2) < (1 - 0.25 * y)
a = leaf.astype(np.float32)
vein = np.clip(1 - np.abs(x) * 30, 0, 1) * (np.abs(y) < 0.85)
lum = np.clip(0.85 - vein * 0.35 + 0.15 * (-x), 0.4, 1)
save("leaf", np.asarray(Image.fromarray((a*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), np.float32)/255, lum)

# 8. puff — пушистый клуб пыли/дыма (несколько кругов + шум)
n = 256
acc = np.zeros((n, n), np.float32)
x, y = grid(n)
for i in range(9):
    ox, oy = rng.uniform(-0.35, 0.35, 2)
    rad = rng.uniform(0.3, 0.5)
    acc = np.maximum(acc, np.clip(1 - np.sqrt((x - ox) ** 2 + (y - oy) ** 2) / rad, 0, 1))
noise = np.asarray(Image.fromarray((rng.random((32, 32)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), np.float32) / 255
a = np.clip(acc ** 0.8 * (0.7 + 0.5 * noise) - 0.05, 0, 1)
lum = np.clip(0.75 + 0.3 * (-y) + 0.15 * noise, 0.5, 1)
save("puff", a, lum)

# 9. speedline — тонкая вертикальная линия для скоростных линий
x, y = grid(128)
save("speedline", np.clip(1 - np.abs(x) * 30, 0, 1) * np.clip(1 - np.abs(y), 0, 1) ** 1.5)

# 10. vignette — для экранной радиальной волны (ImageLabel), прозрачный центр
n = 512
x, y = grid(n)
r = np.sqrt(x * x + y * y)
save("vignette", np.clip((r - 0.55) / 0.6, 0, 1) ** 1.6)

# 11. flame — язык пламени (капля, вверх)
n = 128
x, y = grid(n)
yy = (y + 1) / 2  # 0 верх, 1 низ
width = 0.55 * np.sqrt(np.clip(yy, 0, 1)) * (1 - 0.5 * np.clip(yy - 0.75, 0, 1) * 4)
a = np.clip(1 - np.abs(x) / np.maximum(width, 1e-3), 0, 1) ** 0.8 * np.clip(yy * 3, 0, 1)
save("flame", a)
print(sorted(f for f in os.listdir(OUT) if f.endswith('.png')))
