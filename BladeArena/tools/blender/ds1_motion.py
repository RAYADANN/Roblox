# Motion hint sheet for the animated parts of the 5 Dragon skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python ds1_motion.py <dragon_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_heart", "1 Dragonheart", "Heart — Pulse 1,0→1,08 (двойной удар «тук-тук»), 1,2 Гц: рубиновое сердце бьётся"),
     ("2_egg", "2 Dragon Egg", "ShellTop / ShellBot — Float ±1,8 мм по X, 0,8 Гц: половинки скорлупы расходятся;  ShardsTop — Float 1,2 мм, 1,1 Гц"),
     ("3_fire", "3 Dragonfire", "RingA — Spin 70°/с (ось Z);  RingB — Spin 110°/с (ось Y): гироскоп вокруг огненного ядра"),
     ("4_pearl", "4 Flaming Pearl", "Flames — Spin 40°/с (ось Z): колесо из 8 языков пламени вокруг жемчужины"),
     ("5_rune", "5 Dragon Rune", "Stone — Spin 60°/с (ось Y): рунный камень вращается;  Seg1 / Seg2 — Float ±0,9 мм по X, 1,3 Гц (в противофазе)")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов Dragon v1: кадр A → кадр B", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
