# Preview sheet for the DailyLegend board "Golden Week": python3 tools/blender/boardsD_sheet.py docs/reports/shots
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
SH = sys.argv[1]; D = os.path.join(SH, "boardsD")
F = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
f1, f2, f3 = ImageFont.truetype(F, 34), ImageFont.truetype(F, 20), ImageFont.truetype(F, 40)


def bg(w, h):
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None, :]
    top = np.array([34, 40, 70]); bot = np.array([12, 14, 26])
    a = (top[None, None, :] * (1 - y[..., None]) + bot[None, None, :] * y[..., None]) * (1 - 0.25 * (x ** 2))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


W = Image.new("RGBA", (2000, 1260)); W.alpha_composite(bg(*W.size)); d = ImageDraw.Draw(W)
d.text((24, 22), "DAILY REWARD · DAY 7  ·  Golden Week (DailyLegend)", font=f3, fill="#FFFFFF")
d.rounded_rectangle([24, 84, 184, 116], 6, fill="#FFB020"); d.text((36, 86), "LEGENDARY", font=f2, fill="#FFFFFF")
d.text((200, 86), "Source = Daily  ·  128 / 1.40 / 1.30 (as Hover)", font=f2, fill="#9FB0D8")
hero = Image.open(os.path.join(D, "DailyLegend_hero.png")).convert("RGBA").crop((0, 200, 1200, 760)).resize((1200, 560), Image.LANCZOS)
W.alpha_composite(hero, (0, 130))
crew = Image.open(os.path.join(D, "DailyLegend_close.png")).convert("RGBA").resize((760, 570), Image.LANCZOS)
W.alpha_composite(crew, (0, 660))
d.text((24, 1210), "3D: spinning sun disc (60°/s, nose axis) in gold ring · 7 gold stars (6 days + big 7th) · 5 wing-rays on tail", font=f2, fill="#7FE8FF")
for k, v in enumerate(("top", "base")):
    im = Image.open(os.path.join(D, f"DailyLegend_{v}.png")).convert("RGBA").resize((330, 726), Image.LANCZOS)
    W.alpha_composite(im, (1220 + k * 380, 300))
d.text((1240, 250), "TOP (silhouette)        BASE", font=f1, fill="#FFFFFF")
d.text((1240, 1040), "nose: sun crown (7 points) · tail: 5-ray fan", font=f2, fill="#9FB0D8")
W.convert("RGB").save(os.path.join(SH, "board_dailylegend_sheet.png"))
im = Image.open(os.path.join(D, "DailyLegend_hero.png")).convert("RGBA"); g = bg(*im.size); g.alpha_composite(im)
g.convert("RGB").save(os.path.join(D, "DailyLegend_showcase.jpg"), quality=90)
print("ok")
