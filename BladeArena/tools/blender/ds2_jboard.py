# joints.png: before | after, per skin: side (whole knife), top and bottom (zoom on pommel..blade-root zone). PIL.
# usage: python3 ds2_jboard.py <dragon_skins_v2_dir>
import sys, os
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]; J = os.path.join(d, "_wip", "joints")
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2 = font(40), font(26)
S = [("1_candy", "Sugar Rush"), ("2_gift", "Surprise"), ("3_toxic", "Toxic"), ("4_frost", "Frost Demon"), ("5_ghost", "Boo")]
CW = 1380; RH = 250
cv = Image.new("RGB", (60 + CW * 2 + 20, 120 + len(S) * (RH * 3 + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 20), "Dragon v2 — стыки ДО (слева) и ПОСЛЕ (справа): сбоку, сверху, снизу", font=F, fill=(245, 240, 255))
dr.text((60 + CW // 2 - 40, 76), "ДО", font=F, fill=(255, 150, 120)); dr.text((60 + CW + 20 + CW // 2 - 80, 76), "ПОСЛЕ", font=F, fill=(140, 255, 160))
y = 130
for n, lbl in S:
    dr.text((30, y), lbl, font=f2, fill=(255, 214, 90)); y += 40
    for v in ("side", "top", "bottom"):
        for i, lab in enumerate(("before", "after")):
            p = os.path.join(J, f"{n}_{lab}_{v}.png")
            if not os.path.exists(p): continue
            im = Image.open(p).convert("RGB")
            if v != "side": im = im.crop((int(im.width * 0.04), 0, int(im.width * 0.62), im.height))   # pommel .. blade root
            r = min(CW / im.width, RH / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
            cv.paste(im, (60 + i * (CW + 20) + (CW - im.width) // 2, y))
        dr.text((32, y + RH // 2 - 14), {"side": "бок", "top": "верх", "bottom": "низ"}[v], font=f2, fill=(150, 235, 255))
        y += RH
    y += 30
cv.save(os.path.join(d, "joints.png")); print("saved", cv.size)
