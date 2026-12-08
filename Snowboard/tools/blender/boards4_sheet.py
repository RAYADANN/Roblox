# Preview sheet for boards v4: python3 tools/blender/boards4_sheet.py docs/reports/shots
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boards4_spec as S
SH = sys.argv[1]; D = os.path.join(SH, "boards4")
F = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
f1, f2, f3 = ImageFont.truetype(F, 34), ImageFont.truetype(F, 20), ImageFont.truetype(F, 40)
RC = {"Epic": "#A24BFF", "Legendary": "#FF9F1C", "Mythic": "#FF3B5C", "Secret": "#FFFFFF"}
SRC = {"Case": "SECRET CASE", "Robux": "ROBUX"}


def bg(w, h):
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None, :]
    top = np.array([34, 40, 70]); bot = np.array([12, 14, 26])
    a = (top[None, None, :] * (1 - y[..., None]) + bot[None, None, :] * y[..., None])
    a = a * (1 - 0.25 * (x ** 2))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


def badge(d, x, y, r):
    t = r.upper(); w = d.textlength(t, font=f2) + 20
    if r == "Secret":
        for i in range(int(w)):
            c = Image.new("RGB", (1, 1)); hue = int(255 * i / w)
            col = tuple(int(v) for v in np.array(Image.new("HSV", (1, 1), (hue, 170, 255)).convert("RGB").getpixel((0, 0))))
            d.line([(x + i, y), (x + i, y + 30)], fill=col)
        d.text((x + 10, y + 1), t, font=f2, fill="#14121E")
    else:
        d.rounded_rectangle([x, y, x + w, y + 30], 6, fill=RC[r]); d.text((x + 10, y + 1), t, font=f2, fill="#FFFFFF")
    return w


order = ["Seraph", "GalaxyWhale", "VoidReaper", "Kraken", "Mecha", "Celestial", "Phantom", "NeonViper"]
CW, CH = 600, 470
W = Image.new("RGBA", (CW * 4, 90 + CH * 2 + 80 + 560), (0, 0, 0, 255)); W.alpha_composite(bg(*W.size))
d = ImageDraw.Draw(W)
d.text((24, 22), "BOARDS v4  ·  SECRET CASE (5)  +  ROBUX (3)", font=f3, fill="#FFFFFF")
for i, bid in enumerate(order):
    b = S.BY_ID[bid]; x0 = (i % 4) * CW; y0 = 90 + (i // 4) * CH
    im = Image.open(os.path.join(D, bid + "_hero.png")).convert("RGBA"); im = im.crop((0, 120, 1200, 820)).resize((CW, 350), Image.LANCZOS)
    W.alpha_composite(im, (x0, y0 + 70))
    d.text((x0 + 22, y0 + 10), b["Name"], font=f1, fill="#FFFFFF")
    bw = badge(d, x0 + 24, y0 + 56, b["Rarity"])
    d.text((x0 + 24 + bw + 12, y0 + 57), SRC[b["Source"]], font=f2, fill="#9FB0D8")
    if bid in S.ANIM: d.text((x0 + 24, y0 + CH - 50), "ANIM: " + ", ".join(S.ANIM[bid].keys()), font=f2, fill="#7FE8FF")
y1 = 90 + CH * 2 + 20
d.text((24, y1), "TOP  (silhouette)", font=f1, fill="#FFFFFF")
for i, bid in enumerate(order):
    im = Image.open(os.path.join(D, bid + "_top.png")).convert("RGBA").resize((227, 500), Image.LANCZOS)
    W.alpha_composite(im, (20 + i * 296, y1 + 50))
W.convert("RGB").save(os.path.join(SH, "boards_v4_sheet.png"))
# base sheet
B = Image.new("RGBA", (8 * 296 + 40, 600)); B.alpha_composite(bg(*B.size)); db = ImageDraw.Draw(B)
db.text((24, 14), "BASE", font=f1, fill="#FFFFFF")
for i, bid in enumerate(order):
    im = Image.open(os.path.join(D, bid + "_base.png")).convert("RGBA").resize((227, 500), Image.LANCZOS)
    B.alpha_composite(im, (20 + i * 296, 70))
B.convert("RGB").save(os.path.join(SH, "boards_v4_base.png"))
for bid in order:  # showcase renders on gradient
    im = Image.open(os.path.join(D, bid + "_hero.png")).convert("RGBA"); g = bg(*im.size); g.alpha_composite(im)
    g.convert("RGB").save(os.path.join(D, bid + "_showcase.jpg"), quality=90)
print("ok")
