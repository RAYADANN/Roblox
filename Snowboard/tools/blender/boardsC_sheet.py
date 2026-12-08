# Preview sheet for the Community board: python3 tools/blender/boardsC_sheet.py docs/reports/shots
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
SH = sys.argv[1]; D = os.path.join(SH, "boardsC")
F = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
f1, f2, f3 = ImageFont.truetype(F, 34), ImageFont.truetype(F, 20), ImageFont.truetype(F, 40)


def bg(w, h):
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None, :]
    top = np.array([34, 40, 70]); bot = np.array([12, 14, 26])
    a = (top[None, None, :] * (1 - y[..., None]) + bot[None, None, :] * y[..., None]) * (1 - 0.25 * (x ** 2))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


W = Image.new("RGBA", (2000, 1260)); W.alpha_composite(bg(*W.size)); d = ImageDraw.Draw(W)
d.text((24, 22), "COMMUNITY REWARD BOARD  ·  Snow Crew (Community)  ·  join group + like", font=f3, fill="#FFFFFF")
d.rounded_rectangle([24, 84, 124, 116], 6, fill="#2E8CFF"); d.text((36, 86), "RARE", font=f2, fill="#FFFFFF")
d.text((140, 86), "Source = Group  ·  110 / 1.12 / 1.20", font=f2, fill="#9FB0D8")
hero = Image.open(os.path.join(D, "Community_hero.png")).convert("RGBA").crop((0, 200, 1200, 760)).resize((1200, 560), Image.LANCZOS)
W.alpha_composite(hero, (0, 130))
crew = Image.open(os.path.join(D, "Community_crew.png")).convert("RGBA").resize((760, 591), Image.LANCZOS)
W.alpha_composite(crew, (0, 660))
d.text((24, 1210), "3D: snowball crew x3 (beanies, faces) · floating ice heart (spin 70°/s, bob) · gold star badge", font=f2, fill="#7FE8FF")
for k, v in enumerate(("top", "base")):
    im = Image.open(os.path.join(D, f"Community_{v}.png")).convert("RGBA").resize((330, 726), Image.LANCZOS)
    W.alpha_composite(im, (1220 + k * 380, 300))
d.text((1240, 250), "TOP (silhouette)        BASE", font=f1, fill="#FFFFFF")
d.text((1240, 1040), "nose: heart notch · tail: 3 snowball lobes", font=f2, fill="#9FB0D8")
W.convert("RGB").save(os.path.join(SH, "board_community_sheet.png"))
im = Image.open(os.path.join(D, "Community_hero.png")).convert("RGBA"); g = bg(*im.size); g.alpha_composite(im)
g.convert("RGB").save(os.path.join(D, "Community_showcase.jpg"), quality=90)
print("ok")
