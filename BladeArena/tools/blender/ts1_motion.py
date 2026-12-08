# Motion hint sheet for the animated parts of the 5 Tactical skins: frame A | frame B (side view, 0.25 s apart)
# + caption with part / animation. usage: python ts1_motion.py <tactical_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_viper", "1 Viper", "Rattle — Sway ±10° (ось Z), 7 Гц рывками: погремушка трещит"),
     ("2_frostbite", "2 Frostbite", "FrostShards — Orbit вокруг клинка (ось Y) 120°/с;  PommelCrystal — Float ±1.8 мм + Spin 60°/с"),
     ("3_clockwork", "3 Clockwork", "Gears — Spin Z 90°/с;  GearSmall — Spin Z −150°/с (зацепление);  WindKey — Spin Y 180°/с"),
     ("4_stormcaller", "4 Stormcaller", "StormRings — Spin Y 240°/с (гироскоп);  StormOrb — Float ±1.2 мм"),
     ("5_prowler", "5 Prowler", "FangCharm — Sway ±14° (ось Z), 1.4 Гц: амулет качается на шнурке")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов Tactical: кадр A → кадр B (+0.25 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
