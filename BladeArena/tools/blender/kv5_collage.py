# "8 knives" collage: approved A, B v3 + H v4 + 5 new v5 knives (I..M), hero row + side views at real scale (PIL).
# usage: python kv5_collage.py <knife_v3_dir> <knives_7_dir> <knives_8_dir>   -> <knives_8_dir>/all8.png
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageChops
k3, k7, k8 = sys.argv[1:4]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(44), font(28), font(22)
def autocrop(im, pad=0.02):
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    diff = ImageChops.difference(im, col).convert("L").point(lambda v: 255 if v > 18 else 0)
    bb = diff.getbbox()
    if not bb: return im
    p = int(pad * max(im.size)); return im.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def bg(w, h, top=(40, 56, 120), bot=(12, 16, 42)):
    t = Image.new("RGB", (w, h)); d = ImageDraw.Draw(t)
    for yy in range(h):
        k = yy / max(1, h - 1); d.line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    return t
K = [(k3, "A_kunai", "A  Kunai (v3)"), (k3, "B_tactical", "B  Tactical (v3)"), (k7, "H_royal_stiletto", "H  Royal Stiletto (v4)"),
     (k8, "I_hunter", "I  Hunter"), (k8, "J_fang", "J  Fang"), (k8, "K_tanto", "K  Tanto"), (k8, "L_twin_fang", "L  Twin Fang"),
     (k8, "M_dragon", "M  Dragon")]
W = 3000; rowh = 300; heroh = 560; ncol = 8
H = 110 + heroh + 40 + rowh * len(K) + 30
cv = bg(W, H); d = ImageDraw.Draw(cv)
d.text((40, 30), "BladeArena — 8 ножей: утверждённые A, B, H + 5 новых v5 (базовый скин)", font=F, fill=(245, 240, 255))
# hero row (same scale per tile)
cw = W // ncol; y = 110
for i, (dr, n, lbl) in enumerate(K):
    im = autocrop(Image.open(os.path.join(dr, n + "_hero.png")).convert("RGB"))
    r = min((cw - 16) / im.width, (heroh - 50) / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    tile = bg(cw - 10, heroh - 40); tile.paste(im, ((tile.width - im.width) // 2, (tile.height - im.height) // 2))
    cv.paste(tile, (i * cw + 5, y + 36)); d.text((i * cw + 12, y + 2), lbl.split("  ")[0], font=f2, fill=(255, 214, 90))
y += heroh + 40
# side rows: each render is framed to its own length -> rescale to real length (m) so sizes compare honestly
LEN = {"A_kunai": 0.341, "B_tactical": 0.289, "H_royal_stiletto": 0.358, "I_hunter": 0.325, "J_fang": 0.330, "K_tanto": 0.338, "L_twin_fang": 0.358, "M_dragon": 0.357}
CROPS = {n: autocrop(Image.open(os.path.join(dr, n + "_side.png")).convert("RGB"), 0.0) for dr, n, _ in K}
PPM = min(min((W - 540) / 0.36, (rowh - 24) / (c.height / c.width * LEN[n])) for n, c in CROPS.items())   # common px per metre
for dr, n, lbl in K:
    src = Image.open(os.path.join(dr, n + "_side.png")).convert("RGB")
    im = CROPS[n]; r = PPM * LEN[n] / im.width
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    row = Image.new("RGB", (W - 20, rowh - 8)); dd = ImageDraw.Draw(row)
    cy = src.height // 2
    for yy in range(row.height):   # row background = the render's own gradient (no visible tile edges)
        c = src.getpixel((2, max(0, min(src.height - 1, cy - int(im.height / r / 2) + int(yy / row.height * im.height / r)))))
        dd.line([(0, yy), (row.width, yy)], fill=c)
    row.paste(im, (500 + (W - 540 - im.width) // 2, (row.height - im.height) // 2))
    cv.paste(row, (10, y + 4))
    d.text((40, y + rowh // 2 - 18), lbl, font=f2, fill=(255, 214, 90) if "(v" in lbl else (120, 230, 255))
    y += rowh
cv.save(os.path.join(k8, "all8.png"))
print("saved", os.path.join(k8, "all8.png"), cv.size)
