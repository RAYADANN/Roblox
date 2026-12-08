# Collage "base Kunai A v3 + 5 Rare+ skins": hero row on top, side views below (same scale). PIL.
# usage: python ks1_collage.py <knife_v3_dir> <kunai_skins_dir>  -> <kunai_skins_dir>/all.png
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageChops
k3, ks = sys.argv[1:3]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2 = font(44), font(30)
def autocrop(im, pad=0.02):
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    bb = ImageChops.difference(im, col).convert("L").point(lambda v: 255 if v > 18 else 0).getbbox()
    if not bb: return im
    p = int(pad * max(im.size)); return im.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def cut(im, pad=0.02):
    """autocrop + alpha from the difference to the render's own background gradient (no tile edges)."""
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    a = ImageChops.difference(im, col).convert("L").point(lambda v: max(0, min(255, (v - 6) * 10)))
    rgba = im.convert("RGBA"); rgba.putalpha(a)
    bb = a.point(lambda v: 255 if v > 120 else 0).getbbox()
    p = int(pad * max(im.size)); return rgba.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def bg(w, h, top=(40, 56, 120), bot=(12, 16, 42)):
    t = Image.new("RGB", (w, h)); d = ImageDraw.Draw(t)
    for yy in range(h):
        k = yy / max(1, h - 1); d.line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    return t
K = [(k3, "A_kunai", "БАЗА  Kunai A v3"), (ks, "1_grave", "1  Grave"), (ks, "2_mecha", "2  Mecha"),
     (ks, "3_abyss", "3  Abyss"), (ks, "4_oni", "4  Oni"), (ks, "5_celestial", "5  Celestial")]
W = 3000; cols = 3; tw = W // cols; th = 620
H = 100 + th * 2 + 40 + 330 * len(K) + 20
cv = bg(W, H); d = ImageDraw.Draw(cv)
d.text((40, 26), "BladeArena — Kunai A v3 и 5 скинов Rare+ (hero + вид сбоку в одном масштабе)", font=F, fill=(245, 240, 255))
for i, (dr, n, lbl) in enumerate(K):
    im = cut(Image.open(os.path.join(dr, n + "_hero.png")).convert("RGB"))
    r = min((tw - 30) / im.width, (th - 70) / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    x0 = (i % cols) * tw; y0 = 100 + (i // cols) * th
    tile = bg(tw - 12, th - 12); tile.paste(im, ((tile.width - im.width) // 2, 50 + (tile.height - 50 - im.height) // 2), im)
    cv.paste(tile, (x0 + 6, y0 + 6)); d.text((x0 + 24, y0 + 14), lbl, font=f2, fill=(255, 214, 90) if i == 0 else (120, 230, 255))
y = 100 + th * 2 + 40
crops = {n: cut(Image.open(os.path.join(dr, n + "_side.png")).convert("RGB"), 0.0) for dr, n, _ in K}
# all side renders are ortho-framed to their own bbox -> use the base kunai width (0.341 m incl. ring) as reference via LEN file
import json
LEN = json.load(open(os.path.join(ks, "_len.json")))
PPM = min(min((W - 520) / max(LEN.values()), 300 / (c.height / c.width * LEN[n])) for n, c in crops.items())
for dr, n, lbl in K:
    im = crops[n]; r = PPM * LEN[n] / im.width
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    row = bg(W - 20, 322, (34, 48, 104), (18, 24, 60))
    row.paste(im, (480 + (W - 500 - im.width) // 2, (row.height - im.height) // 2), im)
    cv.paste(row, (10, y + 4)); d.text((40, y + 140), lbl, font=f2, fill=(255, 214, 90) if n == "A_kunai" else (120, 230, 255))
    y += 330
cv.save(os.path.join(ks, "all.png")); print("saved", cv.size)
