import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage
R = sys.argv[1]; T = os.path.join(R, "textures"); P = os.path.join(R, "preview")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
f = lambda s, b=False: ImageFont.truetype(FB if b else FONT, s)


def load(n): return np.asarray(Image.open(os.path.join(T, n)).convert("RGBA")).astype(float) / 255


# ---------------- post-process the mockup (bloom + star flares + sparks + white flash core)
m = np.asarray(Image.open(os.path.join(P, "mockup_raw.png")).convert("RGB")).astype(float) / 255
H, W, _ = m.shape
cx, cy = 640, 428
add = np.zeros_like(m)
# white flash core on the ground
yy, xx = np.mgrid[0:H, 0:W]
d = np.hypot((xx - cx) / 1.0, (yy - cy) * 3.2)
add += np.exp(-(d / 70) ** 2)[..., None] * np.array([1, 1, 0.95]) * 0.9
# sparks: radial streaks from impact
rng = np.random.default_rng(5)
spark = Image.new("L", (W, H)); dr = ImageDraw.Draw(spark)
for i in range(46):
    a = rng.uniform(math.pi * 1.02, math.pi * 1.98) if rng.random() < 0.8 else rng.uniform(0, math.pi)
    r0 = rng.uniform(40, 160); ln = rng.uniform(18, 60)
    x0, y0 = cx + math.cos(a) * r0, cy + math.sin(a) * r0 * 0.55
    x1, y1 = cx + math.cos(a) * (r0 + ln), cy + math.sin(a) * (r0 + ln) * 0.55
    dr.line([(x0, y0), (x1, y1)], fill=int(rng.uniform(150, 255)), width=int(rng.integers(2, 4)))
sp = np.asarray(spark).astype(float) / 255
add += sp[..., None] * np.array([1, 0.82, 0.35]) * 1.2
# star flares
star = load("star_flare.png")[..., 3]
for (sx, sy, s, c) in [(560, 395, 150, (1, .9, .6)), (735, 405, 120, (1, .95, .8)), (640, 300, 220, (1, 1, 1)), (520, 450, 90, (1, .8, .4)),
                       (770, 455, 100, (1, .85, .5)), (600, 160, 110, (1, .9, .6)), (700, 120, 80, (1, .95, .8))]:
    st = np.asarray(Image.fromarray((star * 255).astype(np.uint8)).resize((s, s), Image.LANCZOS)).astype(float) / 255
    x0, y0 = sx - s // 2, sy - s // 2
    add[y0:y0 + s, x0:x0 + s] += st[..., None] * np.array(c) * 1.1
m2 = np.clip(m + add, 0, None)
lum = m2.max(2)
bright = np.clip(m2 - 0.65, 0, None)
bloom = ndimage.gaussian_filter(bright, (12, 12, 0)) * 0.9 + ndimage.gaussian_filter(bright, (40, 40, 0)) * 0.6
x_ = m2 + bloom
out = np.clip(x_ / (1 + 0.35 * x_) * 1.25, 0, 1)  # filmic-ish shoulder keeps white core
mock = Image.fromarray((out * 255).astype(np.uint8))
mock.save(os.path.join(P, "mockup_impact.png"))

# ---------------- sheet
BG = (12, 14, 24); PANEL = (20, 23, 38); TXT = (230, 232, 240); SUB = (150, 156, 180); GOLDC = (255, 200, 80)
SW = 2400
sheet = Image.new("RGB", (SW, 2380), BG); d = ImageDraw.Draw(sheet)
d.text((40, 28), "SkyHammer  —  VFX v4, фаза 1: ассеты", font=f(46, True), fill=TXT)
d.text((40, 88), "Эпик · 150 урона · радиус 9 · 0.5 с предупреждения.  Палитра: белое ядро → золото (255,200,70) → красный обод CARD_COL (255,60,45).  Ничего не загружено в Roblox.", font=f(22), fill=SUB)


def tile(img_rgba, box, label, sub, tint=None, checker=False):
    x, y, w, h = box
    d.rounded_rectangle([x, y, x + w, y + h], 14, fill=PANEL)
    a = img_rgba.copy()
    if tint is not None:
        arr = np.asarray(a).astype(float) / 255
        arr[..., :3] *= np.array(tint)[None, None]
        a = Image.fromarray((arr * 255).astype(np.uint8), "RGBA")
    iw, ih = a.size; s = min((w - 30) / iw, (h - 90) / ih)
    a = a.resize((max(1, int(iw * s)), max(1, int(ih * s))), Image.LANCZOS)
    bg = Image.new("RGBA", a.size, (6, 7, 14, 255)); bg.alpha_composite(a)
    sheet.paste(bg.convert("RGB"), (x + (w - a.size[0]) // 2, y + 15))
    d.text((x + 16, y + h - 68), label, font=f(22, True), fill=TXT)
    d.text((x + 16, y + h - 38), sub, font=f(17), fill=SUB)


I = lambda n: Image.open(os.path.join(T, n)).convert("RGBA")
GT = (1.0, 0.8, 0.35)
y0 = 140
tile(I("magic_circle_gold.png"), (40, y0, 560, 640), "magic_circle_gold.png  1024", "Печать на земле, цвет запечён")
tile(I("magic_circle_white.png"), (620, y0, 560, 640), "magic_circle_white.png  1024", "Та же печать, белая маска — тон через Color3")
tile(I("star_flare.png"), (1200, y0, 360, 310), "star_flare.png  512", "Звёздные блики", tint=(1, .93, .7))
tile(I("ring_thin.png"), (1580, y0, 380, 310), "ring_thin.png  512", "Тонкое кольцо: пульс печати, волна", tint=GT)
tile(I("wind_swirl.png"), (1980, y0, 380, 310), "wind_swirl.png  1024×256", "Ветер: текстура воронки (скролл U)", tint=GT)
tile(I("beam_gold.png"), (1200, y0 + 330, 230, 310), "beam_gold", "Beam, 256×1024")
tile(I("beam_soft.png"), (1450, y0 + 330, 230, 310), "beam_soft", "белое ядро луча")
tile(I("pillar_streaks.png"), (1700, y0 + 330, 300, 310), "pillar_streaks 512", "текстура меша-столба", tint=(1, .9, .6))
tile(I("shockwave_flipbook_4x4.png"), (2020, y0 + 330, 340, 310), "shockwave 4×4", "кольцевая волна, 1024", tint=(1, .9, .65))
y1 = y0 + 660
tile(I("dust_flipbook_8x8.png"), (40, y1, 700, 760), "dust_flipbook_8x8.png  1024 (64 кадра)", "Стилизованная пыль: cel-тон 2 цвета + растворение по шуму", tint=(0.85, 0.78, 0.66))
mr = Image.open(os.path.join(P, "meshes_render.png")).convert("RGBA")
tile(mr, (760, y1, 820, 760), "Меши Blender: SH_Vortex (480 quad) · SH_Pillar (144 quad)", ".fbx/.obj, UV под скролл. Воронка — 1.25 оборота закрутки; столб — расширение у земли")
# phase timeline box
x, y, w, h = 1600, y1, 760, 760
d.rounded_rectangle([x, y, x + w, y + h], 14, fill=PANEL)
d.text((x + 20, y + 16), "План по фазам", font=f(28, True), fill=GOLDC)
lines = [
    ("0.00–0.50 с  ПРЕДУПРЕЖДЕНИЕ", True),
    ("Печать r=9 раскрывается (Back-pop 0.12 с), кольца", False),
    ("крутятся навстречу, руны мерцают чаще к удару.", False),
    ("Красный обод = зона урона. ring_thin пульсирует 3×.", False),
    ("С 0.25 с: воронка ветра в небе над целью, вниз —", False),
    ("тонкий луч-наводка (beam_soft, 0.3 ширины).", False),
    ("0.50 с  УДАР (1–3 кадра)", True),
    ("Столб света: Beam ×2 (gold + белое ядро) + меш", False),
    ("SH_Pillar со скроллом streaks; молния сверху.", False),
    ("Белая вспышка-ядро + PointLight, звёзды-блики 6–8.", False),
    ("Кольцевая волна (flipbook 4×4 + ring_thin, outQuart).", False),
    ("0.50–2.5 с  РАССЕИВАНИЕ", True),
    ("Cel-пыль по кругу (flipbook 8×8, alpha, не glow),", False),
    ("искры по скорости, столб сужается за 0.25 с,", False),
    ("воронка раскручивается и тает, печать гаснет.", False),
    ("Бюджет: ≤200 частиц (~120 план), 2 PointLight.", True),
]
yy = y + 64
for t, b in lines:
    d.text((x + 20, yy), t, font=f(21, b), fill=GOLDC if b else TXT); yy += 40
# mockup
y2 = y1 + 780
mw = 2320; mh = int(mock.height * mw / mock.width) if False else 0
ms = mock.resize((1100, 619), Image.LANCZOS)
d.rounded_rectangle([40, y2, 2360, y2 + 680], 14, fill=PANEL)
sheet.paste(ms, (55, y2 + 15))
ref = Image.open(sys.argv[2]).convert("RGB")
rr = ref.resize((1100, 619), Image.LANCZOS)
sheet.paste(rr, (1245, y2 + 15))
d.text((60, y2 + 640), "Мокап удара (Blender + bloom), камера карта 9.5/4.0, цель ~31 вперёд", font=f(19), fill=SUB)
d.text((1250, y2 + 640), "Рефы v4: Chromatic Opus · Astral Shot · Enuma Elish · Light Moveset", font=f(19), fill=SUB)
sheet = sheet.crop((0, 0, SW, y2 + 700))
sheet.save(os.path.join(P, "sheet.png"))
print(sheet.size)
