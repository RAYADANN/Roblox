# Motion hint sheet for the animated parts of the 5 kunai skins v2: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python fs1_motion.py <tanto_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_pixel", "1 Pixel", "Coin — Spin 180°/с вокруг оси ножа (Y): пиксельная монетка под кольцом переворачивается"),
     ("2_geode", "2 Geode", "ShardTop / ShardBot — Float ±2,5 мм по X, 0,6 / 0,75 Гц: осколки аметиста парят у клинка"),
     ("3_raptor", "3 Raptor", "Jaw — Sway ±10° (ось Z) у шарнира, 0,8 Гц: нижняя челюсть щёлкает"),
     ("4_stag", "4 Stag", "ElytraTop / ElytraBot — Sway ±7° (ось Z), 0,7 Гц: надкрылья раскрываются и закрываются"),
     ("5_galaxy", "5 Galaxy", "Core — Pulse 1,00↔1,18, 0,9 Гц: звезда в окне клинка;  Moon — Orbit 100°/с вокруг оси ножа: луна вокруг планеты")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов куная v2: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
