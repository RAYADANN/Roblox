# Builds "RA vs ours" comparison sheet with PIL. usage: python kv2_collage.py <ra_frames_dir> <knife_v2_dir> <out.png>
import sys, os
from PIL import Image, ImageDraw, ImageFont
ra, kv, out = sys.argv[1], sys.argv[2], sys.argv[3]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2 = font(34), font(24)
def autocrop(im, pad=0.05):
    from PIL import ImageChops
    bg = Image.new("RGB", im.size)
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    diff = ImageChops.difference(im, col).convert("L").point(lambda v: 255 if v > 18 else 0)
    bb = diff.getbbox()
    if not bb: return im
    p = int(pad * max(im.size)); return im.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def fit(path, w, h, bg=(14, 16, 30)):
    im = autocrop(Image.open(path).convert("RGB")); r = min(w / im.width, h / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t = Image.new("RGB", (w, h), (0, 0, 0))
    top, bot = im.getpixel((1, 1)), im.getpixel((1, im.height - 2))
    for yy in range(h):
        k = yy / max(1, h - 1); ImageDraw.Draw(t).line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    t.paste(im, ((w - im.width) // 2, (h - im.height) // 2)); return t
def tile(path, w, h):
    im = Image.open(path).convert("RGB"); r = max(w / im.width, h / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    x = (im.width - w) // 2; y = (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))
W = 2400; colw = W // 3; th = 520
canvas = Image.new("RGB", (W, 120 + th * 3 + 60 + 70), (14, 16, 30)); d = ImageDraw.Draw(canvas)
d.text((30, 30), "Revolver Arena (кадры из видео)  vs  BladeArena нож v2", font=F, fill=(240, 240, 255))
ra_imgs = ["02_mecha_karambit.jpg", "01_classic_revolver.jpg", "04_quartz_karambit.jpg"]
ra_lbl = ["RA: Mecha (Legendary Karambit)", "RA: Classic revolver", "RA: Quartz (Rare Karambit)"]
ours = [("A_kunai_hero.png", "Наш A — кунай"), ("B_tactical_hero.png", "Наш B — тактический"), ("C_karambit_hero.png", "Наш C — карамбит")]
y = 100
for row in range(3):
    # left: RA reference; mid+right: ours hero + side
    canvas.paste(tile(os.path.join(ra, ra_imgs[row]), colw - 20, th - 50), (10, y + 40))
    d.text((14, y + 4), ra_lbl[row], font=f2, fill=(255, 210, 90))
    n, lbl = ours[row]
    canvas.paste(fit(os.path.join(kv, n), colw - 20, th - 50), (colw + 10, y + 40))
    canvas.paste(fit(os.path.join(kv, n.replace("_hero", "_side")), colw - 20, th - 50), (2 * colw + 10, y + 40))
    d.text((colw + 14, y + 4), lbl + " (hero)", font=f2, fill=(120, 230, 255))
    d.text((2 * colw + 14, y + 4), lbl + " (сбоку)", font=f2, fill=(120, 230, 255))
    y += th
fp = os.path.join(ra, "06_fp_candycorn.jpg")
d.text((30, y + 20), "Контур: inverted hull 1.1 мм (как обводка RA в FP 2–3 px) + линии стыков в текстуре/геометрии", font=f2, fill=(200, 200, 220))
canvas.save(out)
