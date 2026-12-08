# Comparison sheets for knife v3 (PIL).
# usage: python kv3_collage.py <ra_frames_dir> <knife_v2_dir> <knife_v3_dir> <out_dir>
# writes compare_RA_vs_v3.png and compare_v2_vs_v3.png
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageChops
ra, k2, k3, out = sys.argv[1:5]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2 = font(34), font(24)
BG = (14, 16, 30)
def autocrop(im, pad=0.04):
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    diff = ImageChops.difference(im, col).convert("L").point(lambda v: 255 if v > 18 else 0)
    bb = diff.getbbox()
    if not bb: return im
    p = int(pad * max(im.size)); return im.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def fit(path, w, h):
    im = autocrop(Image.open(path).convert("RGB")); r = min(w / im.width, h / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t = Image.new("RGB", (w, h)); d = ImageDraw.Draw(t)
    top, bot = im.getpixel((1, 1)), im.getpixel((1, im.height - 2))
    for yy in range(h):
        k = yy / max(1, h - 1); d.line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    t.paste(im, ((w - im.width) // 2, (h - im.height) // 2)); return t
def tile(path, w, h):
    im = Image.open(path).convert("RGB"); r = max(w / im.width, h / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    x = (im.width - w) // 2; y = (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))
def sheet(title, rows, ncol, path, foot):
    W = 2400; colw = W // ncol; th = 520
    cv = Image.new("RGB", (W, 100 + th * len(rows) + 80), BG); d = ImageDraw.Draw(cv)
    d.text((30, 30), title, font=F, fill=(240, 240, 255))
    y = 100
    for row in rows:
        for c, (kind, p, lbl, colr) in enumerate(row):
            img = tile(p, colw - 20, th - 50) if kind == "ra" else fit(p, colw - 20, th - 50)
            cv.paste(img, (c * colw + 10, y + 40)); d.text((c * colw + 14, y + 4), lbl, font=f2, fill=colr)
        y += th
    d.text((30, y + 20), foot, font=f2, fill=(200, 200, 220))
    cv.save(path)
Y, C3, C2 = (255, 210, 90), (120, 230, 255), (170, 170, 200)
K = [("A_kunai", "A — кунай"), ("B_tactical", "B — тактический"), ("C_karambit", "C — карамбит (новый)")]
RA = [("01_classic_revolver.jpg", "RA: Classic revolver"), ("04_quartz_karambit.jpg", "RA: Quartz (Rare Karambit)"), ("02_mecha_karambit.jpg", "RA: Mecha (Legendary Karambit)")]
rows = []
for (rf, rl), (n, l) in zip(RA, K):
    rows.append([("ra", os.path.join(ra, rf), rl, Y), ("v", os.path.join(k3, n + "_hero.png"), "v3 " + l + " (hero)", C3),
                 ("v", os.path.join(k3, n + "_side.png"), "v3 " + l + " (сбоку)", C3)])
sheet("Revolver Arena (кадры из видео)  vs  BladeArena нож v3", rows, 3, os.path.join(out, "compare_RA_vs_v3.png"),
      "v3: крупнее пропорции, крылья/шипы/плавники в силуэте, самоцветы (2-й Neon-меш), энерголинии, rim + яркий edge-highlight")
rows = []
for n, l in K:
    rows.append([("v", os.path.join(k2, n + "_hero.png"), "v2 " + l.split(" (")[0], C2), ("v", os.path.join(k3, n + "_hero.png"), "v3 " + l, C3),
                 ("v", os.path.join(k2, n + "_side.png"), "v2 сбоку", C2), ("v", os.path.join(k3, n + "_side.png"), "v3 сбоку", C3)])
sheet("Нож v2  →  v3 (больше «вау»)", rows, 4, os.path.join(out, "compare_v2_vs_v3.png"),
      "Слева v2, справа v3 в каждой паре. Карамбит C переделан полностью (по RA Mecha/Quartz).")
