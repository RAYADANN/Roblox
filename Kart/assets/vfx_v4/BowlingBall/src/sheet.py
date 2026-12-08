import numpy as np, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

O = sys.argv[1]
T = os.path.join(O, "textures")
P = os.path.join(O, "preview")
F = "/usr/share/fonts/opentype/inter/"
fb = lambda s: ImageFont.truetype(F + "Inter-Bold.otf", s)
fr = lambda s: ImageFont.truetype(F + "Inter-Regular.otf", s) if os.path.exists(F + "Inter-Regular.otf") else fb(s)
BG = (14, 11, 22)
VIOLET = (135, 70, 255); LILAC = (204, 173, 255); GOLD = (255, 204, 64); WHITE = (255, 255, 255)

# bloom mockup
raw = np.asarray(Image.open(os.path.join(P, "render_impact_raw.png")).convert("RGB"), np.float32) / 255
lum = raw.max(axis=2)
bright = raw * np.clip((lum - 0.88) / 0.12, 0, 1)[..., None]
bl = np.zeros_like(raw)
for rad, w in ((6, 0.25), (18, 0.2), (48, 0.15)):
    b = Image.fromarray((bright * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad))
    bl += np.asarray(b, np.float32) / 255 * w
mock = np.clip(raw + bl * np.array([0.85, 0.75, 1.0]), 0, 1)
mock = Image.fromarray((mock * 255).astype(np.uint8)).convert("RGBA")
word = Image.open(os.path.join(T, "strike_word.png"))
ww = 620
word = word.resize((ww, int(word.height * ww / word.width)), Image.LANCZOS).rotate(6, expand=True, resample=Image.BICUBIC)
mock.alpha_composite(word, ((mock.width - word.width) // 2 + 20, 30))
mock.save(os.path.join(P, "mockup_strike.png"))

TEXINFO = [
    ("core_flash.png", WHITE, "вспышка-ядро"),
    ("ring_thin.png", LILAC, "тонкое кольцо"),
    ("ring_magic.png", LILAC, "кольцо-печать"),
    ("slash_arc.png", VIOLET, "дуга-слэш"),
    ("star_flare.png", GOLD, "звезда-блик"),
    ("shard_chromatic_2x2.png", None, "хром. осколки 2x2"),
    ("shockwave_8x8.png", LILAC, "ударная волна 8x8"),
    ("smoke_stylised_4x4.png", (190, 180, 220), "аниме-дым 4x4 (alpha)"),
    ("impact_decal.png", VIOLET, "след-трещины"),
    ("trail_swirl.png", LILAC, "вихрь-след (тайл U)"),
    ("spark_streak.png", GOLD, "искра-штрих"),
    ("strike_word.png", None, "надпись STRIKE!"),
]
W = 2200
cols, tile = 6, 340
rows = 2
H = 4000
sheet = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(sheet)
d.text((40, 30), "BowlingBall  ·  VFX v4  ·  фаза 1: ассеты (не загружено в Roblox)", font=fb(44), fill=WHITE)
d.text((40, 86), "Текстуры: ч/б с альфой (тонируются Color эмиттера) · меши Blender · мокап кадра удара (+80 мс)", font=fr(24), fill=(170, 160, 200))
x0, y0 = 40, 140
gap = (W - 80 - cols * tile) // (cols - 1)
for i, (fn, tint, label) in enumerate(TEXINFO):
    im = Image.open(os.path.join(T, fn)).convert("RGBA")
    size = im.size
    a = np.asarray(im, np.float32) / 255
    if tint is not None:
        a[..., :3] *= np.array(tint) / 255
        a[..., :3] = np.clip(a[..., :3] + (a[..., :3].max(axis=2, keepdims=True) > 0.95) * 0.0, 0, 1)
    im = Image.fromarray((a * 255).astype(np.uint8), "RGBA")
    im.thumbnail((tile - 20, tile - 20), Image.LANCZOS)
    cx = x0 + (i % cols) * (tile + gap)
    cy = y0 + (i // cols) * (tile + 60)
    cell = Image.new("RGBA", (tile, tile), (24, 20, 36, 255))
    cell.alpha_composite(im, ((tile - im.width) // 2, (tile - im.height) // 2))
    sheet.paste(cell.convert("RGB"), (cx, cy))
    d.text((cx, cy + tile + 6), f"{fn}", font=fb(19), fill=WHITE)
    d.text((cx, cy + tile + 30), f"{size[0]}×{size[1]} · {label}", font=fr(18), fill=(170, 160, 200))
y = y0 + rows * (tile + 60) + 20
d.text((40, y), "Меши (Blender): BB_SpiralTrail — 384 tris, UV-U ×2 для прокрутки · BB_ShockDome — 720 tris, UV-V от края к макушке", font=fb(26), fill=WHITE)
y += 50
for j, fn in enumerate(("render_spiral.png", "render_dome.png")):
    im = Image.open(os.path.join(P, fn)).convert("RGB")
    im = im.resize((1040, int(im.height * 1040 / im.width)), Image.LANCZOS)
    sheet.paste(im, (40 + j * (1040 + 40), y))
y += 647 + 24
d.text((40, y), "Мокап: STRIKE! — белое ядро, кольца, печать на земле, хром. осколки, звёзды-блики, искры, аниме-дым, кегли", font=fb(26), fill=WHITE)
y += 46
m = Image.open(os.path.join(P, "mockup_strike.png")).convert("RGB")
m = m.resize((W - 80, int(m.height * (W - 80) / m.width)), Image.LANCZOS)
sheet = sheet.crop((0, 0, W, y + m.height + 40))
sheet.paste(m, (40, y))
sheet.save(os.path.join(P, "sheet.png"))
print(sheet.size)
