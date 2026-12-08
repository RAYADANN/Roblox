# Preview sheet for the Weekly boards: python3 tools/blender/boardsW_sheet.py docs/reports/shots
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boardsW_spec as S
SH = sys.argv[1]; D = os.path.join(SH, "boardsW")
F = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
f1, f2, f3 = ImageFont.truetype(F, 34), ImageFont.truetype(F, 20), ImageFont.truetype(F, 40)
RC = {"Epic": "#A24BFF", "Legendary": "#FF9F1C"}
NOTE = {"WeeklyAurora": "ANIM: snowflake spin+bob · HUE: curtains 8 s", "WeeklyCandy": "ANIM: 2 peppermints ±120°/s · HUE: sprinkles 3 s",
        "WeeklyTiger": "3D: ears, 6 claws, fangs, glowing slashes"}


def bg(w, h):
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None, :]
    top = np.array([34, 40, 70]); bot = np.array([12, 14, 26])
    a = (top[None, None, :] * (1 - y[..., None]) + bot[None, None, :] * y[..., None]) * (1 - 0.25 * (x ** 2))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


order = ["WeeklyAurora", "WeeklyCandy", "WeeklyTiger"]
CW, CH = 800, 560
W = Image.new("RGBA", (CW * 3, 90 + CH + 620)); W.alpha_composite(bg(*W.size)); d = ImageDraw.Draw(W)
d.text((24, 22), "WEEKLY SHOP BOARDS  ·  3 exclusive (Source = Weekly)", font=f3, fill="#FFFFFF")
for i, bid in enumerate(order):
    b = S.BY_ID[bid]; x0 = i * CW; y0 = 90
    im = Image.open(os.path.join(D, bid + "_hero.png")).convert("RGBA").crop((0, 120, 1200, 820)).resize((CW, 467), Image.LANCZOS)
    W.alpha_composite(im, (x0, y0 + 70))
    d.text((x0 + 22, y0 + 6), f'{b["Name"]}   ({bid})', font=f1, fill="#FFFFFF")
    t = b["Rarity"].upper(); w = d.textlength(t, font=f2) + 20
    d.rounded_rectangle([x0 + 24, y0 + 54, x0 + 24 + w, y0 + 84], 6, fill=RC[b["Rarity"]]); d.text((x0 + 34, y0 + 55), t, font=f2, fill="#FFFFFF")
    d.text((x0 + 36 + w, y0 + 55), "WEEKLY", font=f2, fill="#9FB0D8")
    d.text((x0 + 24, y0 + CH - 30), NOTE[bid], font=f2, fill="#7FE8FF")
y1 = 90 + CH + 20
d.text((24, y1), "TOP (silhouette)  /  BASE", font=f1, fill="#FFFFFF")
for i, bid in enumerate(order):
    for k, v in enumerate(("top", "base")):
        im = Image.open(os.path.join(D, f"{bid}_{v}.png")).convert("RGBA").resize((245, 540), Image.LANCZOS)
        W.alpha_composite(im, (i * CW + 120 + k * 300, y1 + 50))
W.convert("RGB").save(os.path.join(SH, "boards_weekly_sheet.png"))
for bid in order:
    im = Image.open(os.path.join(D, bid + "_hero.png")).convert("RGBA"); g = bg(*im.size); g.alpha_composite(im)
    g.convert("RGB").save(os.path.join(D, bid + "_showcase.jpg"), quality=90)
print("ok")
