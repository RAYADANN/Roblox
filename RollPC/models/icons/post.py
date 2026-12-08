# Composite colour + emission passes -> final icon with bloom glow and dark outline (transparent bg); build preview sheet.
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, binary_dilation
OUT = sys.argv[1]; NAMES = ['autocollect', 'doublemoney', 'corebundle']

def comp(name):
    c = np.asarray(Image.open(f'{OUT}/{name}_color.png').convert('RGBA')).astype(np.float32) / 255
    g = np.asarray(Image.open(f'{OUT}/{name}_glow.png').convert('RGBA')).astype(np.float32) / 255
    a = c[..., 3:4]; rgb = c[..., :3] * a                                     # premultiplied
    ge = g[..., :3] * g[..., 3:4]
    bloom = sum(w * np.stack([gaussian_filter(ge[..., i], s) for i in range(3)], -1) for s, w in ((3, 0.55), (9, 0.6), (22, 0.5)))
    # dark outline (3 px) behind the subject for 64 px readability
    m = a[..., 0] > 0.35
    ring = binary_dilation(m, iterations=3) & ~m
    ol = gaussian_filter(ring.astype(np.float32), 0.7)[..., None] * 0.9 * (1 - a)
    rgb = rgb + ol * np.array([0.04, 0.04, 0.09]); a = a + ol
    rgb = rgb + bloom * (1 - a * 0.6)
    a2 = np.clip(a + np.clip(bloom.max(-1, keepdims=True), 0, 1) * 0.9, 0, 1)
    out = np.where(a2 > 1e-4, rgb / np.maximum(a2, 1e-4), 0)
    img = np.concatenate([np.clip(out, 0, 1), a2], -1)
    im = Image.fromarray((img * 255 + 0.5).astype(np.uint8), 'RGBA')
    im.save(f'{OUT}/{name}.png'); return im

ims = [comp(n) for n in NAMES]
# preview sheet: dark shop-UI cards at 256 px, plus 64 px row
W, H = 3 * 300 + 40, 440
sheet = Image.new('RGBA', (W, H), (16, 18, 30, 255)); d = ImageDraw.Draw(sheet)
try: f = ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf', 18)
except Exception: f = ImageFont.load_default()
labels = ['Auto Collect - 99 R$', '2x Money - 199 R$', 'Core bundle - 799 R$']
for i, (im, lb) in enumerate(zip(ims, labels)):
    x = 20 + i * 300
    d.rounded_rectangle((x, 16, x + 280, 300), 18, fill=(34, 38, 62), outline=(80, 90, 140), width=3)
    sheet.alpha_composite(im.resize((256, 256), Image.LANCZOS), (x + 12, 20))
    d.text((x + 140, 284), lb, font=f, fill=(230, 232, 255), anchor='ms')
    # 64 px tile (game button size) + 64 px on a lighter card
    d.rounded_rectangle((x + 40, 330, x + 120, 410), 12, fill=(34, 38, 62), outline=(80, 90, 140), width=2)
    sheet.alpha_composite(im.resize((64, 64), Image.LANCZOS), (x + 48, 338))
    d.rounded_rectangle((x + 160, 330, x + 240, 410), 12, fill=(70, 160, 255), outline=(255, 255, 255), width=2)
    sheet.alpha_composite(im.resize((64, 64), Image.LANCZOS), (x + 168, 338))
d.text((W // 2, 432), '256 px cards   |   64 px on dark and light buttons', font=f, fill=(140, 150, 190), anchor='ms')
sheet.convert('RGB').save(f'{OUT}/icons_trial_sheet.png')
