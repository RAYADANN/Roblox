# Motion hint sheet for the animated parts of the 5 Tanto v2 skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python tk2_motion.py <tanto_skins_v2_dir>  -> <dir>/motion.png
import sys, os
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_xmas", "1 Xmas", "Star — Spin 60°/с (ось Z): золотая звезда крутится внутри венка"),
     ("2_snowflake", "2 Snowflake", "Flake — Spin 40°/с (ось Z): гигантская снежинка вращается вокруг фиолетового ледяного камня"),
     ("3_angeldemon", "3 Angel & Demon", "AngelWing / DemonWing — Sway ±8°, 0,8 Гц (ось Z), в противофазе: крылья машут"),
     ("4_neon", "4 Neon", "Rotor — Spin 240°/с (ось Z): турбина реактора над светящимся диском"),
     ("5_royal", "5 Royal", "Diamonds — Spin 50°/с (ось Z): кольцо из 8 бриллиантов вокруг сапфира")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов Tanto v2: кадр A → кадр B (0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
