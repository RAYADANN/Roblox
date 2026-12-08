# Dragon v2 boards (PIL): all.png = base M Dragon v5 + Grave + Galaxy + Unicorn + 5 skins (hero tiles, then side views in one scale);
# silhouettes.png = the base + 5 skins filled black (side view, same scale) for the anti-incubator silhouette test.
# usage: python ds2_collage.py <weapons_dir>   (reads knives_8, kunai_skins, kunai_skins_v2, masterpiece/unicorn, dragon_skins_v2)
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageOps
WD = sys.argv[1]; ks = os.path.join(WD, "dragon_skins_v2")
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2 = font(44), font(30)
def alpha_of(im):
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    return ImageChops.difference(im, col).convert("L").point(lambda v: max(0, min(255, (v - 6) * 10)))
def cut(im, pad=0.02):
    a = alpha_of(im); rgba = im.convert("RGBA"); rgba.putalpha(a)
    bb = a.point(lambda v: 255 if v > 120 else 0).getbbox()
    p = int(pad * max(im.size)); return rgba.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def bg(w, h, top=(40, 56, 120), bot=(12, 16, 42)):
    t = Image.new("RGB", (w, h)); d = ImageDraw.Draw(t)
    for yy in range(h):
        k = yy / max(1, h - 1); d.line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    return t
J = lambda *a: os.path.join(WD, *a)
K = [(J("knives_8"), "M_dragon", "БАЗА  M Dragon v5"), (J("kunai_skins"), "1_grave", "Grave (эталон)"), (J("kunai_skins_v2"), "5_galaxy", "Galaxy (эталон)"),
     (J("masterpiece", "unicorn"), "unicorn", "Unicorn (эталон)"),
     (ks, "1_candy", "1  Sugar Rush"), (ks, "2_gift", "2  Surprise"), (ks, "3_toxic", "3  Toxic"), (ks, "4_frost", "4  Frost Demon"), (ks, "5_ghost", "5  Boo")]
REF = ("M_dragon", "1_grave", "5_galaxy", "unicorn")
LEN = json.load(open(os.path.join(ks, "_len.json"))); LEN.update({"M_dragon": 0.357, "1_grave": 0.3458, "5_galaxy": 0.3344, "unicorn": 0.361})
sub = sys.argv[2] if len(sys.argv) > 2 else ""          # "_wip" -> use the WIP renders of the 5 skins
def path(dr, n, v):
    if dr == ks and sub: return os.path.join(ks, "_wip", f"{n}_{v}.png")
    return os.path.join(dr, f"{n}_{v}.png")
W = 3000; cols = 5; tw = W // cols; th = 520
H = 100 + th * 2 + 40 + 300 * len(K) + 20
cv = bg(W, H); d = ImageDraw.Draw(cv)
d.text((40, 26), "BladeArena — M Dragon v5, эталоны Grave / Galaxy / Unicorn и 5 скинов Dragon v2 (hero + вид сбоку в одном масштабе)", font=F, fill=(245, 240, 255))
for i, (dr, n, lbl) in enumerate(K):
    im = cut(Image.open(path(dr, n, "hero")).convert("RGB"))
    r = min((tw - 30) / im.width, (th - 70) / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    x0 = (i % cols) * tw; y0 = 100 + (i // cols) * th
    tile = bg(tw - 12, th - 12); tile.paste(im, ((tile.width - im.width) // 2, 50 + (tile.height - 50 - im.height) // 2), im)
    cv.paste(tile, (x0 + 6, y0 + 6)); d.text((x0 + 24, y0 + 14), lbl, font=f2, fill=(255, 214, 90) if n in REF else (120, 230, 255))
y = 100 + th * 2 + 40
crops = {n: cut(Image.open(path(dr, n, "side")).convert("RGB"), 0.0) for dr, n, _ in K}
PPM = min(min((W - 520) / max(LEN[n] for _, n, _ in K), 280 / (c.height / c.width * LEN[n])) for n, c in crops.items())
for dr, n, lbl in K:
    im = crops[n]; r = PPM * LEN[n] / im.width
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    row = bg(W - 20, 292, (34, 48, 104), (18, 24, 60))
    row.paste(im, (480 + (W - 500 - im.width) // 2, (row.height - im.height) // 2), im)
    cv.paste(row, (10, y + 4)); d.text((40, y + 126), lbl, font=f2, fill=(255, 214, 90) if n in REF else (120, 230, 255))
    y += 300
cv.save(os.path.join(ks, "_wip", "all_wip.jpg") if sub else os.path.join(ks, "all.png"), quality=88) if sub else cv.save(os.path.join(ks, "all.png"))
# silhouettes
S = [K[0]] + K[4:]
SW = 2400; rowh = 300; sv = Image.new("RGB", (SW, 100 + rowh * len(S)), (236, 236, 240)); ds = ImageDraw.Draw(sv)
ds.text((30, 24), "Силуэт-тест Dragon v2: база и 5 скинов, залиты чёрным, вид сбоку, один масштаб", font=F, fill=(20, 20, 30))
PPM2 = min(min((SW - 480) / max(LEN[n] for _, n, _ in S), 260 / (crops[n].height / crops[n].width * LEN[n])) for _, n, _ in S)
for i, (dr, n, lbl) in enumerate(S):
    im = crops[n]; m = im.split()[3].point(lambda v: 0 if v > 40 else 255)      # 255 = maybe background
    m = ImageOps.expand(m, 2, 255); ImageDraw.floodfill(m, (0, 0), 128)                  # 128 = background reached from outside
    a = m.point(lambda v: 0 if v == 128 else 255).crop((2, 2, m.width - 2, m.height - 2))   # everything else = solid silhouette
    blk = Image.new("RGBA", im.size, (0, 0, 0, 255)); blk.putalpha(a)
    r = PPM2 * LEN[n] / im.width; blk = blk.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    y0 = 100 + i * rowh
    sv.paste(blk, (440 + (SW - 460 - blk.width) // 2, y0 + (rowh - blk.height) // 2), blk)
    ds.text((30, y0 + rowh // 2 - 18), lbl, font=f2, fill=(20, 20, 30) if i else (150, 90, 0))
sv.save(os.path.join(ks, "_wip", "silhouettes_wip.jpg") if sub else os.path.join(ks, "silhouettes.png"))
print("saved")
