"""BladeArena VFX v2 — генератор собственных текстур эффектов (белые RGB + альфа, цвет задаётся в Roblox).
Запуск: python3 gen_tex.py <out_dir>"""
import sys, os, math
import numpy as np
from PIL import Image, ImageFilter

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def save(name, alpha, lum=None):
    a = np.clip(alpha, 0, 1)
    if lum is None:
        lum = np.ones_like(a)
    l = np.clip(lum, 0, 1)
    rgb = (l * 255).astype(np.uint8)
    img = np.dstack([rgb, rgb, rgb, (a * 255).astype(np.uint8)])
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, name + ".png"))


def grid(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return (x + 0.5) / w, (y + 0.5) / h


def blur(arr, r):
    im = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "L")
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


# 1. Glow — мягкое гало с горячим ядром (ореолы, вспышки)
x, y = grid(256, 256)
r = np.hypot(x - .5, y - .5) * 2
glow = np.exp(-(r / 0.42) ** 2) * 0.75 + np.exp(-(r / 0.12) ** 2) * 0.6
glow *= smooth(1.0, 0.85, r)
save("T_FX_Glow", glow, np.clip(0.75 + 0.25 * np.exp(-(r / 0.2) ** 2), 0, 1))

# 2. BeamHalo — профиль поперёк ширины луча: плотная середина -> длинный мягкий хвост (ореол вокруг силуэта)
x, y = grid(64, 256)
d = np.abs(y - .5) * 2
halo = (np.exp(-(d / 0.55) ** 2) * 0.55 + np.exp(-(d / 0.25) ** 2) * 0.45) * smooth(1.0, 0.9, d)
save("T_FX_BeamHalo", halo)

# 3. BeamCore — тонкая яркая линия + мягкий край (кромки, разряды, блик)
core = np.exp(-(d / 0.08) ** 2) + np.exp(-(d / 0.3) ** 2) * 0.35
core *= smooth(1.0, 0.9, d)
save("T_FX_BeamCore", core, np.clip(0.8 + 0.2 * np.exp(-(d / 0.1) ** 2), 0, 1))

# 4. Flow — бесшовные по горизонтали «потоки энергии»: штрихи разной длины, ближе к центру
W, H = 512, 128
flow = np.zeros((H, W), np.float32)
x, y = grid(W, H)
for i in range(46):
    cy = 0.5 + rng.normal(0, 0.16)
    cx = rng.random()
    ln = rng.uniform(0.06, 0.32)
    th = rng.uniform(0.015, 0.05)
    br = rng.uniform(0.35, 1.0)
    dx = (x - cx + 0.5) % 1.0 - 0.5  # wrap
    head = smooth(-ln, -ln * 0.3, dx) * smooth(0.02, 0.0, dx)  # хвост сзади, острая голова
    flow += br * head * np.exp(-((y - cy) / th) ** 2)
flow = np.clip(flow, 0, 1)
flow = np.maximum(flow, blur(flow, 3) * 1.4)
flow *= smooth(0.5, 0.38, np.abs(y - .5))
save("T_FX_Flow", np.clip(flow, 0, 1))

# 5. Bolt — молния, бесшовная по горизонтали, длинная (4 «экрана»), с ответвлениями; смещение текстуры = новая форма
W, H = 1024, 128
canvas = np.zeros((H, W), np.float32)
from PIL import ImageDraw
im = Image.new("L", (W, H), 0)
dr = ImageDraw.Draw(im)
pts = []
n = 64
ys = 0.0
for i in range(n + 1):
    ys = ys * 0.55 + rng.normal(0, 0.55)
    pts.append((i / n * W, H / 2 + np.clip(ys, -1.6, 1.6) * H * 0.2))
pts[-1] = (W, pts[0][1])  # шов
for i in range(n):
    dr.line([pts[i], pts[i + 1]], fill=255, width=4)
    if rng.random() < 0.18:  # ветка
        bx, by = pts[i]
        L = rng.uniform(25, 70)
        ang = rng.choice([-1, 1]) * rng.uniform(0.4, 1.0)
        ex, ey = bx + L * math.cos(ang) * 0.9, by + L * math.sin(ang) * 0.6
        dr.line([(bx, by), ((bx + ex) / 2 + rng.normal(0, 6), (by + ey) / 2 + rng.normal(0, 6)), (ex, ey)], fill=150, width=2)
b = np.asarray(im).astype(np.float32) / 255
bolt = np.clip(b + blur(b, 4) * 1.6 + blur(b, 12) * 0.9, 0, 1)
lum = np.clip(0.7 + 0.3 * b, 0, 1)
save("T_FX_Bolt", bolt, lum)

# 6. Star4 — 4-лучевая звезда-блик (как вспышки RA при смене оружия)
x, y = grid(256, 256)
dx, dy = (x - .5) * 2, (y - .5) * 2
r = np.hypot(dx, dy)
arm = lambda a, b, w: np.exp(-(np.abs(a) / (w * (1 - np.clip(np.abs(b), 0, 1)) + 1e-4)) ** 2) * (1 - np.clip(np.abs(b), 0, 1)) ** 1.5
star = arm(dx, dy, 0.06) + arm(dy, dx, 0.06)
u, v = (dx + dy) / math.sqrt(2), (dx - dy) / math.sqrt(2)
star += 0.35 * (arm(u, v * 1.8, 0.04) + arm(v, u * 1.8, 0.04))
star += np.exp(-(r / 0.13) ** 2) * 0.9 + np.exp(-(r / 0.35) ** 2) * 0.25
save("T_FX_Star4", np.clip(star, 0, 1))

# 7. Flame 2x2 flipbook — стилизованный язык пламени (аниме: жёсткий край, 3 тона по яркости)
S = 256
sheet_a = np.zeros((S * 2, S * 2), np.float32)
sheet_l = np.zeros((S * 2, S * 2), np.float32)
x, y = grid(S, S)
yy = 1 - y
nz = blur(rng.random((S, S)).astype(np.float32), 7)
nz = (nz - nz.min()) / (nz.max() - nz.min())
def tongue(cx0, base, rad, tip, sway, ph):
    # круглое основание + изогнутый острый язык
    h = np.clip((yy - base) / (tip - base), 0, 1)
    cx = cx0 + sway * np.sin(h * 3.4 + ph) * h
    w = rad * (1 - h) ** 1.35
    w = np.where(yy < base, np.sqrt(np.clip(rad ** 2 - (yy - base) ** 2 * 1.4, 0, None)), w)
    d = np.abs(x - cx) / np.maximum(w, 1e-3)
    return d, (d < 1) & (yy < tip)
for f in range(4):
    t = f / 4.0
    ph = t * 6.28
    d1, m1 = tongue(0.5, 0.3, 0.27 * (1 - 0.18 * t), 0.93 - 0.1 * t, 0.12, ph)
    d2, m2 = tongue(0.36 + 0.03 * t, 0.26, 0.13, 0.62 - 0.08 * t, -0.08, ph + 1.5)
    d3, m3 = tongue(0.64 - 0.02 * t, 0.24, 0.12, 0.55 + 0.05 * t, 0.07, ph + 3)
    a = (m1 | m2 | m3).astype(np.float32)
    inner = ((d1 < 0.42) & (yy < (0.93 - 0.1 * t) * 0.62)).astype(np.float32)
    mid = ((d1 < 0.72) & (yy < (0.93 - 0.1 * t) * 0.8)).astype(np.float32)
    if t > 0:  # растворение от краёв по шуму к концу жизни
        field = nz * 0.55 + (1 - np.clip(d1, 0, 1)) * 0.45
        a *= (field > t * 0.62).astype(np.float32)
    a = smooth(0.3, 0.65, blur(a, 1.3))
    lum = 0.42 + 0.28 * blur(mid, 1.5) + 0.30 * blur(inner, 1.5)
    fx, fy = f % 2, f // 2
    sheet_a[fy * S:(fy + 1) * S, fx * S:(fx + 1) * S] = a
    sheet_l[fy * S:(fy + 1) * S, fx * S:(fx + 1) * S] = lum
save("T_FX_Flame2x2", sheet_a, sheet_l)

# 8. Spark — вытянутая искра (VelocityParallel), яркая голова
x, y = grid(64, 256)
dx = np.abs(x - .5) * 2
spark = np.exp(-(dx / (0.18 + 0.25 * (1 - y))) ** 2) * (smooth(0.0, 0.7, 1 - y) ** 0.8) * smooth(1.0, 0.85, 1 - y + 0.15)
spark += np.exp(-(np.hypot(dx * 0.6, (y - 0.12) * 4) / 0.25) ** 2) * 0.8
save("T_FX_Spark", np.clip(spark, 0, 1))

# 9. Crescent — дуга-смаз ветра (как у Mythic Tempest), утончается к концам
x, y = grid(256, 256)
dx, dy = (x - .5) * 2, (y - .5) * 2
r = np.hypot(dx, dy)
ang = np.arctan2(dy, dx)
span = smooth(-2.6, -1.2, ang) * smooth(1.6, 0.4, ang)  # ~ 200° дуга, конец острее
thick = 0.03 + 0.09 * span
band = np.exp(-((r - 0.78) / np.maximum(thick, 1e-3)) ** 2) * span
band += np.exp(-((r - 0.78) / (thick * 2.6 + 1e-3)) ** 2) * span * 0.3
save("T_FX_Crescent", np.clip(band, 0, 1), np.clip(0.7 + 0.3 * span, 0, 1))

# 10. Wisp — клуб тёмного дыма/пустоты (alpha-blend), рваный край по шуму
x, y = grid(256, 256)
r = np.hypot(x - .5, y - .5) * 2
n1 = blur(rng.random((256, 256)).astype(np.float32), 10)
n1 = (n1 - n1.min()) / (n1.max() - n1.min())
n2 = blur(rng.random((256, 256)).astype(np.float32), 3)
n2 = (n2 - n2.min()) / (n2.max() - n2.min())
wisp = smooth(0.95, 0.35, r + (n1 - 0.5) * 0.7) * (0.6 + 0.4 * n2)
save("T_FX_Wisp", np.clip(wisp, 0, 1), 0.6 + 0.4 * n1)

# 11. Ring — тонкое кольцо с мягким свечением (импульсы, орбиты)
ring = np.exp(-((r - 0.82) / 0.035) ** 2) + np.exp(-((r - 0.82) / 0.12) ** 2) * 0.35
ring *= smooth(1.0, 0.95, r)
save("T_FX_Ring", np.clip(ring, 0, 1))

# превью-лист на тёмном фоне (для отчёта)
names = sorted(f for f in os.listdir(OUT) if f.endswith(".png") and f.startswith("T_FX"))
cell = 200
sheet = Image.new("RGB", (cell * 6, cell * 2), (14, 12, 24))
for i, nme in enumerate(names):
    im = Image.open(os.path.join(OUT, nme)).convert("RGBA")
    im.thumbnail((cell - 10, cell - 10))
    bg = Image.new("RGBA", im.size, (14, 12, 24, 255))
    bg.alpha_composite(im)
    sheet.paste(bg.convert("RGB"), ((i % 6) * cell + 5, (i // 6) * cell + 5))
sheet.save(os.path.join(OUT, "_preview_sheet.jpg"), quality=90)
print("\n".join(names))
