# Motion hint sheet for the animated parts of the 5 Dragon skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python ds2_motion.py <dragon_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_candy", "1 Sugar Rush", "Lolly — Spin 45°/с (ось Z): спиральный леденец крутится, спираль «гипнотизирует»"),
     ("2_gift", "2 Surprise", "Lid — Float 0..+3 мм по оси клинка (Y), 0,9 Гц: крышка с бантом приподнимается, из коробки бьёт свет"),
     ("3_toxic", "3 Toxic", "Badge — Spin 50°/с (Z): знак радиации;  Bubbles — Float 3 мм вверх, 1,4 Гц;  Iris — Float ±2,2 мм, 0,5 Гц: глаз смотрит по сторонам"),
     ("4_frost", "4 Frost Demon", "Eye — Pulse 1,0→1,10, 0,7 Гц (+ моргание);  Shards — Float ±1,8 мм по Y, 0,8 Гц: ледяные осколки парят"),
     ("5_ghost", "5 Boo", "ArmL / ArmR — Sway ±12° вокруг плеча (ось Z), 1,1 Гц, в противофазе: призрак машет «Бу!»")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов Dragon v2: кадр A → кадр B", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
