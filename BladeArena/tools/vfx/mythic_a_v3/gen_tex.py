# vfx-mythicA3: текстуры Mythic A v3 (PIL/numpy). Запуск: python3 gen_tex.py <outdir>
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]
rng = np.random.default_rng(7)
def save(rgb, a, name):
    a = np.clip(a, 0, 1); rgb = np.clip(rgb, 0, 1)
    Image.fromarray((np.dstack([rgb, a]) * 255).astype(np.uint8), "RGBA").save(f"{OUT}/{name}.png")
def ramp(t, stops):  # t 0..1 -> rgb via stops [(pos,(r,g,b))]
    t = np.clip(t, 0, 1); out = np.zeros(t.shape + (3,))
    for c in range(3):
        out[..., c] = np.interp(t, [s[0] for s in stops], [s[1][c] / 255 for s in stops])
    return out
def fbm(h, w, oct=4, seed=0):
    r = np.random.default_rng(seed); acc = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(oct):
        s = 2 ** (o + 2)
        g = r.random((s + 1, s + 1))
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        acc += amp * np.asarray(img) / 255; tot += amp; amp *= 0.5
    return acc / tot

# 1. Язык пламени для Beam (u = длина: 0 основание → 1 кончик), аниме: 3 тона с жёсткими краями
W, H = 512, 128
yy, xx = np.mgrid[0:H, 0:W] / np.array([[H - 1], [W - 1]]).reshape(2, 1, 1)
n = fbm(H, W, 4, 3)
wav = 0.07 * np.sin(xx * 10 + 1.3) * xx + 0.05 * (n - 0.5)
w = 0.42 * (1 - xx) ** 0.9 + 0.01
d = np.abs(yy - 0.5 - wav) / w
body = (d < 1) * (xx < 0.97)
mid = d < 0.62
core = (d < 0.3) * (xx < 0.75)
a = body * np.clip(xx / 0.06, 0, 1) * np.clip((1 - xx) / 0.15, 0, 1) ** 0.5
rgb = np.where(core[..., None], ramp(np.full_like(xx, 0), [(0, (255, 250, 220))]),
      np.where(mid[..., None], ramp(xx, [(0, (255, 200, 60)), (1, (255, 120, 30))]), ramp(xx, [(0, (255, 60, 30)), (1, (150, 0, 30))])))
save(rgb, a, "oni_tongue")

# 2. Печати Они 2x2 (鬼 炎 魔 封) в огненном круге, ячейка 256
S = 512; img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
font = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc", 150, index=0)
for i, ch in enumerate("鬼炎魔封"):
    cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0)); dr = ImageDraw.Draw(cell)
    dr.ellipse((14, 14, 242, 242), outline=(255, 140, 40, 255), width=10)
    dr.ellipse((30, 30, 226, 226), outline=(255, 70, 30, 200), width=3)
    for k in range(12):  # зубцы-язычки по кругу
        ang = k * np.pi / 6
        cx, cy = 128 + 117 * np.cos(ang), 128 + 117 * np.sin(ang)
        dr.polygon([(cx + 9 * np.cos(ang + 1.6), cy + 9 * np.sin(ang + 1.6)), (cx + 9 * np.cos(ang - 1.6), cy + 9 * np.sin(ang - 1.6)),
                    (128 + 135 * np.cos(ang + 0.08), 128 + 135 * np.sin(ang + 0.08))], fill=(255, 120, 40, 255))
    dr.text((128, 122), ch, font=font, fill=(255, 245, 225, 255), anchor="mm")
    glow = cell.filter(ImageFilter.GaussianBlur(7))
    g = np.asarray(glow).astype(float) / 255; g[..., 0] = 1; g[..., 1] = 0.35; g[..., 2] = 0.1; g[..., 3] *= 0.9
    gl = Image.fromarray((g * 255).astype(np.uint8), "RGBA")
    gl.alpha_composite(cell)
    img.paste(gl, ((i % 2) * 256, (i // 2) * 256))
img.save(f"{OUT}/oni_seals.png")

# 3. Аккреционный диск (вид сверху), цвет запечён: белый край у горизонта → фиолет → маджента → тёмный край
N = 512; yy, xx = np.mgrid[0:N, 0:N] / (N - 1); x = xx - 0.5; y = yy - 0.5
r = np.hypot(x, y) * 2; ang = np.arctan2(y, x)
arms = 0.5 + 0.5 * np.sin(ang * 3 + np.log(r + 1e-3) * 10)
fine = 0.5 + 0.5 * np.sin(ang * 13 + np.log(r + 1e-3) * 26)
ring = np.clip((r - 0.3) / 0.03, 0, 1) * np.clip((1 - r) / 0.55, 0, 1) ** 1.2
inner = np.exp(-((r - 0.33) / 0.04) ** 2)
a = np.clip(ring * (0.35 + 0.5 * arms ** 2 + 0.15 * fine) + inner, 0, 1) * (r < 1)
rgb = ramp((r - 0.3) / 0.7, [(0, (255, 255, 255)), (0.12, (255, 210, 255)), (0.35, (200, 90, 255)), (0.7, (140, 30, 200)), (1, (60, 10, 110))])
save(rgb, a, "void_disk")

# 4. Кольцо линзы (тонкое яркое кольцо + мягкий ореол)
a = np.exp(-((r - 0.78) / 0.035) ** 2) + 0.45 * np.exp(-((r - 0.78) / 0.12) ** 2)
rgb = ramp(np.clip(1 - np.exp(-((r - 0.78) / 0.04) ** 2), 0, 1), [(0, (255, 255, 255)), (1, (210, 120, 255))])
save(rgb, np.clip(a, 0, 1) * (r < 1), "void_lens")

# 5. Штрих (голова справа), для частиц VelocityParallel
W, H = 256, 64; yy, xx = np.mgrid[0:H, 0:W] / np.array([[H - 1], [W - 1]]).reshape(2, 1, 1)
s = np.exp(-((yy - 0.5) / (0.04 + 0.12 * xx)) ** 2) * np.clip(xx, 0, 1) ** 1.6 * np.clip((1 - xx) / 0.06, 0, 1)
s = np.maximum(s, np.exp(-(((xx - 0.88) / 0.08) ** 2 + ((yy - 0.5) / 0.2) ** 2)))
img = np.zeros((256, 256)); img[96:160, :] = s
save(np.ones((256, 256, 3)), img, "void_streak")

# 6. Бинт для Beam (u вдоль ленты, тайлится по u): лён, плетение, рваные края, пятна
W, H = 512, 96; yy, xx = np.mgrid[0:H, 0:W] / np.array([[H - 1], [W - 1]]).reshape(2, 1, 1)
n1 = fbm(H, W, 5, 11); n2 = fbm(H, W, 3, 12)
n1 = (n1 + n1[:, ::-1]) / 2  # тайлинг по u
edge = 0.08 + 0.05 * (n1 - 0.5) * 2
a = ((yy > edge) & (yy < 1 - edge)).astype(float)
holes = (n2 > 0.8) * (np.abs(yy - 0.5) > 0.36); a *= 1 - holes
weave = 0.9 + 0.1 * np.sin(xx * W * 0.9) * np.sin(yy * H * 0.9)
band = 0.85 + 0.15 * (np.abs(((yy * 3) % 1) - 0.5) > 0.44)
lum = weave * band * (0.8 + 0.3 * n1)
rgb = ramp(lum, [(0.6, (150, 125, 85)), (0.85, (220, 200, 160)), (1.1, (250, 240, 215))])
stain = 0.6 * np.clip((n2 - 0.6) * 3, 0, 1)[..., None]
rgb = rgb * (1 - 0.35 * stain) + np.array([0.45, 0.7, 0.35]) * 0.35 * stain
save(rgb, a, "mummy_band")

# 7. Звезда-лучи (8 лучей, 4 длинных), золото-белый
N = 512; yy, xx = np.mgrid[0:N, 0:N] / (N - 1); x = (xx - 0.5) * 2; y = (yy - 0.5) * 2; r = np.hypot(x, y)
rays = np.zeros((N, N))
for k in range(8):
    th = k * np.pi / 4; L = 1.0 if k % 2 == 0 else 0.55
    dd = np.abs(-np.sin(th) * x + np.cos(th) * y); al = np.cos(th) * x + np.sin(th) * y
    ww = 0.05 * (1 - np.clip(al / L, 0, 1)) + 0.004
    rays = np.maximum(rays, np.exp(-(dd / ww) ** 2) * (al > 0) * np.clip(1 - al / L, 0, 1) ** 1.1)
a = np.clip(rays + np.exp(-(r / 0.16) ** 2) + 0.35 * np.exp(-(r / 0.4) ** 2), 0, 1)
rgb = ramp(r, [(0, (255, 255, 255)), (0.25, (255, 240, 170)), (1, (255, 190, 40))])
save(rgb, a, "xmas_rays")

# 8. Лампочка-огонёк (белое ядро, мягкий ореол, 4 коротких лучика) — красится ImageColor3/Color
a = np.clip(np.exp(-(r / 0.18) ** 2) + 0.5 * np.exp(-(r / 0.5) ** 2) + 0.4 * (np.exp(-(np.abs(x) / 0.025) ** 2) + np.exp(-(np.abs(y) / 0.025) ** 2)) * np.clip(1 - r, 0, 1) ** 2, 0, 1)
save(np.ones((N, N, 3)), a, "xmas_bulb")
print("ok")
