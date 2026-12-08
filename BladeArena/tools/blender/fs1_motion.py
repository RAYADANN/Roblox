# Motion hint sheet for the animated parts of the 5 Fang skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python fs1_motion.py <fang_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_magma", "1 Magma", "Bombs — Orbit вокруг клинка (ось Y) 90°/с: 3 лавовые бомбы;  Drip — Pulse 1.00↔1.14, 0.8 Гц: капля магмы"),
     ("2_sweettooth", "2 Sweet Tooth", "Lollipop — Spin (ось Z) 120°/с: леденец-спираль крутится в плоскости клинка"),
     ("3_catalyst", "3 Catalyst", "Plunger — Float ±3 мм по Y, 0.8 Гц: поршень качает;  Bubbles — Float ±3.5 мм по Y, 0.55 Гц: пузырьки"),
     ("4_rocket", "4 Rocket", "Flame — Pulse 1.00↔1.15, 4 Гц: пламя двигателя;  Satellite — Orbit вокруг клинка (ось Y) 70°/с"),
     ("5_shredder", "5 Shredder", "Pick — Sway ±18° (ось Z), 1.1 Гц: медиатор на шнурке;  Notes — Float ±3 мм по Y, 0.7 Гц: ноты")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части Fang: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
