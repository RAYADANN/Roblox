# Motion hint sheet for the animated parts of the 5 Royal Stiletto skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python ss1_motion.py <stiletto_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_bloodmoon", "1 Bloodmoon", "Bats — Orbit вокруг клинка (ось Y) 90°/с: 3 летучие мыши кружат у клинка"),
     ("2_masquerade", "2 Masquerade", "Bow — Sway ±8° (ось Z), 1.2 Гц;  Volto — Spin Y 90°/с: маска-навершие вращается"),
     ("3_pharaoh", "3 Pharaoh", "Flail — Sway ±12° (ось Z), 1.1 Гц: нити бусин цепа;  Capstone — Float ±1 мм + Spin 60°/с"),
     ("4_arcane", "4 Arcane", "RuneStones — Orbit вокруг книги (ось Y) 60°/с: 3 рунных камня"),
     ("5_thornrose", "5 Thornrose", "Bloom — Pulse (масштаб 1.00↔1.06, 0.5 Гц): роза «дышит»;  Petals — Orbit Y 45°/с")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части Royal Stiletto: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
