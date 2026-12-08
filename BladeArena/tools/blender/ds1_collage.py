# Collage "base M Dragon v5 + Grave (kunai v1) + Galaxy (kunai v2) + 5 Dragon skins": hero tiles on top, side views below (same scale). PIL.
# usage: python ds1_collage.py <knives_8_dir> <kunai_skins_dir> <kunai_skins_v2_dir> <dragon_skins_dir>  -> <dragon_dir>/all.png
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageChops
k3, kv1, kv2, ks = sys.argv[1:5]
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
K = [(k3, "M_dragon", "БАЗА  M Dragon v5"), (kv1, "1_grave", "Grave (эталон)"), (kv2, "5_galaxy", "Galaxy (эталон)"),
     (ks, "1_heart", "1  Dragonheart"), (ks, "2_egg", "2  Dragon Egg"), (ks, "3_fire", "3  Dragonfire"), (ks, "4_pearl", "4  Flaming Pearl"), (ks, "5_rune", "5  Dragon Rune")]
REF = ("M_dragon", "1_grave", "5_galaxy")
W = 3000; cols = 4; tw = W // cols; th = 560
H = 100 + th * 2 + 40 + 330 * len(K) + 20
cv = bg(W, H); d = ImageDraw.Draw(cv)
d.text((40, 26), "BladeArena — M Dragon v5, эталоны Grave и Galaxy, 5 скинов Dragon v1 (hero + вид сбоку в одном масштабе)", font=F, fill=(245, 240, 255))
for i, (dr, n, lbl) in enumerate(K):
    im = cut(Image.open(os.path.join(dr, n + "_hero.png")).convert("RGB"))
    r = min((tw - 30) / im.width, (th - 70) / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    x0 = (i % cols) * tw; y0 = 100 + (i // cols) * th
    tile = bg(tw - 12, th - 12); tile.paste(im, ((tile.width - im.width) // 2, 50 + (tile.height - 50 - im.height) // 2), im)
    cv.paste(tile, (x0 + 6, y0 + 6)); d.text((x0 + 24, y0 + 14), lbl, font=f2, fill=(255, 214, 90) if i < 3 else (120, 230, 255))
y = 100 + th * 2 + 40
crops = {n: cut(Image.open(os.path.join(dr, n + "_side.png")).convert("RGB"), 0.0) for dr, n, _ in K}
# all side renders are ortho-framed to their own bbox -> use the base kunai width (0.341 m incl. ring) as reference via LEN file
import json
LEN = json.load(open(os.path.join(ks, "_len.json"))); LEN.update(json.load(open(os.path.join(kv1, "_len.json")))); LEN.update(json.load(open(os.path.join(kv2, "_len.json")))); LEN["M_dragon"] = 0.357
PPM = min(min((W - 520) / max(LEN.values()), 300 / (c.height / c.width * LEN[n])) for n, c in crops.items())
for dr, n, lbl in K:
    im = crops[n]; r = PPM * LEN[n] / im.width
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    row = bg(W - 20, 322, (34, 48, 104), (18, 24, 60))
    row.paste(im, (480 + (W - 500 - im.width) // 2, (row.height - im.height) // 2), im)
    cv.paste(row, (10, y + 4)); d.text((40, y + 140), lbl, font=f2, fill=(255, 214, 90) if n in REF else (120, 230, 255))
    y += 330
cv.save(os.path.join(ks, "all.png")); print("saved", cv.size)
