# Composite colour + glow passes -> final store icons (bloom + 3 px dark outline, transparent 512 PNG),
# gift variants (pass icon + 3D gift box), and contact sheets at 128 / 64 px.
# usage: python3 post_store.py RENDER_DIR OUT_DIR
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, binary_dilation
SRC, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True)
PASSES = ['SkipBuild', 'DoubleMoney', 'AutoCollect', 'AutoBuy', 'OfflinePlus', 'VIP']
PRODUCTS = ['BoostArgent', 'BoostArgent1h', 'ServerMoney', 'ServerLuck', 'SmallCash', 'MediumCash', 'BigCash', 'StarterPack',
            'BuilderPack', 'AllGamepassesBundle', 'LuckyBlockOpen', 'LuckyBlockOpenEpic', 'LuckyBlockOpenLegendary', 'FuseSkip']
GIFTS = ['DoubleMoney', 'AutoCollect', 'OfflinePlus', 'SkipBuild', 'AutoBuy', 'VIP']

def comp(name):
    c = np.asarray(Image.open(f'{SRC}/{name}_color.png').convert('RGBA')).astype(np.float32) / 255
    g = np.asarray(Image.open(f'{SRC}/{name}_glow.png').convert('RGBA')).astype(np.float32) / 255
    a = c[..., 3:4]; rgb = c[..., :3] * a
    ge = g[..., :3] * g[..., 3:4]
    bloom = sum(w * np.stack([gaussian_filter(ge[..., i], s) for i in range(3)], -1) for s, w in ((3, 0.55), (9, 0.6), (22, 0.5)))
    m = a[..., 0] > 0.35
    ring = binary_dilation(m, iterations=3) & ~m
    ol = gaussian_filter(ring.astype(np.float32), 0.7)[..., None] * 0.9 * (1 - a)
    rgb = rgb + ol * np.array([0.04, 0.04, 0.09]); a = a + ol
    rgb = rgb + bloom * (1 - a * 0.6)
    a2 = np.clip(a + np.clip(bloom.max(-1, keepdims=True), 0, 1) * 0.9, 0, 1)
    out = np.where(a2 > 1e-4, rgb / np.maximum(a2, 1e-4), 0)
    return Image.fromarray((np.concatenate([np.clip(out, 0, 1), a2], -1) * 255 + 0.5).astype(np.uint8), 'RGBA')

def outline(im, px=3):
    """extra dark outline around a composite layer (used for the gift box over a pass icon)."""
    a = np.asarray(im)[..., 3] > 90
    ring = binary_dilation(a, iterations=px) & ~a
    o = Image.new('RGBA', im.size, (0, 0, 0, 0)); arr = np.zeros((*im.size[::-1], 4), np.uint8)
    arr[ring] = (10, 10, 24, 235); o = Image.fromarray(arr, 'RGBA'); o.alpha_composite(im); return o

icons = {}
for k in PASSES + PRODUCTS:
    icons[k] = comp(k); icons[k].save(f'{OUT}/{k}.png')
gift = comp('_giftbox')
for k in GIFTS:
    base = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
    p = icons[k].resize((430, 430), Image.LANCZOS); base.alpha_composite(p, (0, 0))
    gb = outline(gift.resize((250, 250), Image.LANCZOS), 4)
    base.alpha_composite(gb, (512 - 250, 512 - 250))
    icons['Gift' + k] = base; base.save(f'{OUT}/Gift{k}.png')

try: F = ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf', 13)
except Exception: F = ImageFont.load_default()

def sheet(keys, path, cols=5):
    cw, ch = 300, 190; rows = (len(keys) + cols - 1) // cols
    sh = Image.new('RGBA', (cols * cw + 20, rows * ch + 20), (16, 18, 30, 255)); d = ImageDraw.Draw(sh)
    for i, k in enumerate(keys):
        x, y = 20 + (i % cols) * cw, 20 + (i // cols) * ch
        d.rounded_rectangle((x, y, x + 140, y + 140), 14, fill=(34, 38, 62), outline=(80, 90, 140), width=2)
        sh.alpha_composite(icons[k].resize((128, 128), Image.LANCZOS), (x + 6, y + 6))
        d.rounded_rectangle((x + 152, y + 30, x + 232, y + 110), 12, fill=(34, 38, 62), outline=(80, 90, 140), width=2)
        sh.alpha_composite(icons[k].resize((64, 64), Image.LANCZOS), (x + 160, y + 38))
        d.text((x, y + 152), k, font=F, fill=(225, 228, 255))
    sh.convert('RGB').save(path)

sheet(PASSES + ['Gift' + k for k in PASSES], f'{OUT}/store_sheet_1.png', cols=6)
sheet(PRODUCTS, f'{OUT}/store_sheet_2.png', cols=5)
print('ok', len(icons))
