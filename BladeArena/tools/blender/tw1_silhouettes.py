# Silhouette test (skin_rules.md, anti-"incubator"): base L Twin Fang v5 + 5 skins as solid black shapes, same scale (side views).
# usage: python tw1_silhouettes.py <knives_8_dir> <twinfang_skins_v1_dir>  -> <dir>/silhouettes.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops
k8, ks = sys.argv[1:3]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2 = font(40), font(30)
K = [(k8, "L_twin_fang", "БАЗА"), (ks, "1_broom", "1 Witch Broom"), (ks, "2_photon", "2 Photon"), (ks, "3_angeldemon", "3 Angel & Demon"),
     (ks, "4_crystal", "4 Rainbow Crystal"), (ks, "5_pirate", "5 Pirate")]
LEN = json.load(open(os.path.join(ks, "_len.json"))); LEN["L_twin_fang"] = 0.358
def sil(path):
    im = Image.open(path).convert("RGB"); col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    a = ImageChops.difference(im, col).convert("L").point(lambda v: 255 if v > 14 else 0)
    bb = a.getbbox(); a = a.crop(bb)
    out = Image.new("RGBA", a.size, (0, 0, 0, 0)); out.putalpha(a); blk = Image.new("RGBA", a.size, (0, 0, 0, 255)); blk.putalpha(a)
    return blk
W, rowh = 2400, 300
cv = Image.new("RGB", (W, 90 + rowh * len(K)), (236, 236, 240)); d = ImageDraw.Draw(cv)
d.text((30, 24), "Силуэт-тест Twin Fang v1: база + 5 скинов (вид сбоку, один масштаб, заливка чёрным)", font=F, fill=(20, 20, 30))
crops = {n: sil(os.path.join(dr, n + "_side.png")) for dr, n, _ in K}
PPM = min(min((W - 460) / LEN[n], (rowh - 30) / (c.height / c.width * LEN[n])) for n, c in crops.items())
y = 90
for dr, n, lbl in K:
    im = crops[n]; r = PPM * LEN[n] / im.width; im = im.resize((max(1, int(im.width * r)), max(1, int(im.height * r))), Image.LANCZOS)
    cv.paste(im, (420 + (W - 440 - im.width) // 2, y + (rowh - im.height) // 2), im)
    d.text((30, y + rowh // 2 - 18), lbl, font=f2, fill=(20, 20, 30)); d.line([(20, y + rowh - 2), (W - 20, y + rowh - 2)], fill=(200, 200, 210), width=2)
    y += rowh
cv.save(os.path.join(ks, "silhouettes.png")); print("saved", cv.size)
